import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';

import '../../models/habit.dart';
import '../../models/legacy_habit_data.dart';
import '../progress_migration.dart';
import 'firestore_schema.dart';
import 'habit_cloud_codec.dart';
import 'legacy_payload.dart';
import 'misc_cloud_sync.dart';

/// data-model-v2 ЕТАП 2 — syncs the NON-progress collections for a uid:
///   * users/{uid}/habits/{id}  — habit definitions (create/edit/order/soft-delete)
///   * users/{uid}              — pausedDates, achievements, profile, xpBaseline
/// Progress (months/) is handled by CloudProgressRepository + MonthListener.
///
/// Writers push on each local mutation; the watch* streams feed the other
/// devices' changes back into the UI. Last-Writer-Wins is by the per-doc
/// `updatedAt` (habits) / `profileUpdatedAt`; pausedDates and achievements are
/// sets (arrayUnion/arrayRemove) so concurrent additions on two devices both
/// stick.
class CloudDocsSync {
  CloudDocsSync({required this.db, required this.uid})
      : _misc = MiscCloudSync(db: db, uid: uid);

  final FirebaseFirestore db;
  final String uid;
  final MiscCloudSync _misc;

  // Content (sans updatedAt) of each habit as WE last pushed it. A habit is
  // written only when its content changed, so a save triggered by something else
  // (e.g. a check-in) never re-stamps every habit with a fresh updatedAt and
  // clobbers another device's concurrent edit (that would be habit-level LWW the
  // wrong way round). Empty on a fresh uid → the first push sends everything.
  final Map<String, String> _pushedContent = {};

  CollectionReference<Map<String, dynamic>> get _habits =>
      db.collection(FirestoreSchema.habitsPath(uid));

  DocumentReference<Map<String, dynamic>> get _archive =>
      db.doc(FirestoreSchema.metaArchivePath(uid));

  DocumentReference<Map<String, dynamic>> get _userDoc =>
      db.doc(FirestoreSchema.userPath(uid));

  DocumentReference<Map<String, dynamic>> get _schemaDoc =>
      db.doc(FirestoreSchema.metaSchemaPath(uid));

  // ---- legacy blob (pre-v2 streak baselines) -------------------------------
  /// Per-habit legacy data from the OLD `users/{uid}.payload` blob, by id. Empty
  /// when the user never used blob sync. The blob is read-only here and never
  /// deleted (see [LegacyPayload]).
  Future<Map<String, LegacyHabitData>> readLegacyPayload() async =>
      LegacyPayload.parse((await _userDoc.get()).data()?['payload']);

  /// One-time repair for profiles migrated (vc43/44) BEFORE the payload baselines
  /// were carried into the habit docs: for every habit whose `baselineDate` is
  /// null AND the old blob has a `streak > 0` record for the same id, stamp
  /// streakBaseline / baselineDate / goalBaseline from the blob. NEVER overwrites
  /// an existing baseline (`baselineDate != null` → skipped), and leaves a habit
  /// with no payload entry untouched. Idempotent — guarded by the shared flag
  /// `users/{uid}/meta/schema.baselineRepair`, set to [baselineRepairVersion] once
  /// the pass has run.
  ///
  /// VERSIONED: v1 (1.4.16+45) stamped the baselines, but a routine `pushHabits`
  /// (blind full-overwrite, baselines included) then clobbered them back to null
  /// via LWW, so those profiles are stuck at `baselineRepair == 1` with null
  /// baselines. v2 pairs the repair with a baseline-preserving `pushHabits`
  /// (merge, baselines omitted), so the restored baseline now sticks — and the
  /// `< baselineRepairVersion` guard re-runs the repair on v1 profiles.
  static const int baselineRepairVersion = 2;

  Future<void> repairBaselines(DateTime now) async {
    final schemaSnap = await _schemaDoc.get();
    if (((schemaSnap.data()?['baselineRepair'] as num?)?.toInt() ?? 0) >=
        baselineRepairVersion) {
      return; // already repaired at the current repair version
    }
    final payloadById =
        LegacyPayload.parse((await _userDoc.get()).data()?['payload']);
    if (payloadById.isEmpty) {
      // No old blob to recover from → set the flag so we don't re-check forever.
      await _schemaDoc
          .set({'baselineRepair': baselineRepairVersion}, SetOptions(merge: true));
      return;
    }
    final habitsSnap = await _habits.get();
    final batch = db.batch();
    for (final d in habitsSnap.docs) {
      final data = d.data();
      if (data['baselineDate'] != null) continue; // baseline present → never touch
      final p = payloadById[d.id];
      if (p == null || p.streak <= 0) continue;
      final h = HabitCloudCodec.fromDoc(data);
      ProgressMigration.stampBaselines(h, p, now);
      batch.set(
          d.reference,
          {
            'streakBaseline': h.streakBaseline,
            'baselineDate': h.baselineDate,
            'goalBaseline': h.goalBaseline,
            'goalBaselineKey': h.goalBaselineKey,
            'updatedAt': now.toIso8601String(), // LWW → propagate to other devices
          },
          SetOptions(merge: true));
    }
    batch.set(_schemaDoc, {'baselineRepair': baselineRepairVersion},
        SetOptions(merge: true));
    await batch.commit();
  }

  // ---- frozen pre-migration archive (day → %) ------------------------------
  static Map<String, double> _daysOf(Map<String, dynamic>? data) =>
      ((data?['days'] as Map?) ?? const {}).map(
          (k, v) => MapEntry(k.toString(), (v as num?)?.toDouble() ?? 0.0));

  /// The cloud archive's day→% map (one-shot; cache-first).
  Future<Map<String, double>> readArchive() async =>
      _daysOf((await _archive.get()).data());

  /// UNIONS [days] into the cloud archive BY DAY, keeping the EXISTING cloud
  /// value on a conflict. Rationale: the archive is a FROZEN, immutable record of
  /// pre-migration daily success — once in the cloud it is canonical, so a joining
  /// device only adds days the cloud lacks and never rewrites one it already holds.
  /// That makes it deterministic + idempotent (re-running adds nothing), unlike a
  /// max/overwrite rule that could inflate a day by combining two devices' partial
  /// tracking. Transactional so a concurrent writer can't lose days.
  Future<void> mergeArchive(Map<String, double> days) async {
    if (days.isEmpty) return;
    await db.runTransaction<void>((tx) async {
      final snap = await tx.get(_archive);
      final cur = Map<String, double>.from(_daysOf(snap.data()));
      var added = 0;
      days.forEach((day, pct) {
        if (!cur.containsKey(day)) {
          cur[day] = pct;
          added++;
        }
      });
      if (added > 0 || !snap.exists) {
        tx.set(_archive, {'days': cur}, SetOptions(merge: true));
      }
    });
  }

  /// Live day→% archive for this uid (local-cache-first; empty until it exists).
  Stream<Map<String, double>> watchArchive() =>
      _archive.snapshots().map((d) => _daysOf(d.data()));

  // ---- habits --------------------------------------------------------------
  static String _contentOf(Habit h, int order) {
    final m = <String, dynamic>{...h.toJson(), 'order': order};
    // Baselines are NOT synced via routine pushes (migration/repair own them), so
    // a baseline-only difference must not trigger a push — otherwise a device whose
    // local baseline is still null would churn against a repaired cloud doc.
    for (final k in HabitCloudCodec.baselineFields) {
      m.remove(k);
    }
    return jsonEncode(m);
  }

  /// Writes ONLY the habits whose content (fields + order + deletedAt) changed
  /// since this instance last pushed them — with a fresh updatedAt. Soft-deleted
  /// habits ride along as tombstones. Returns the ids actually written.
  Future<Set<String>> pushHabits(List<Habit> habits) async {
    final batch = db.batch();
    final now = DateTime.now();
    final written = <String>{};
    for (var i = 0; i < habits.length; i++) {
      final h = habits[i];
      final content = _contentOf(h, i);
      if (_pushedContent[h.id] == content) continue; // unchanged → don't touch
      // merge + no baseline fields: a routine push updates the habit definition
      // without ever writing streak/goal baselines, so it can neither carry a
      // stale null baseline nor overwrite a repaired one (1.4.16 clobber fix).
      batch.set(
          _habits.doc(h.id),
          HabitCloudCodec.toDoc(h, order: i, updatedAt: now,
              includeBaselines: false),
          SetOptions(merge: true));
      _pushedContent[h.id] = content;
      written.add(h.id);
    }
    if (written.isNotEmpty) await batch.commit();
    return written;
  }

  /// Live habit list, ordered by `order`. Includes soft-deleted habits (the UI
  /// filters them by deletedAt), so a delete on one device removes them here too.
  Stream<List<Habit>> watchHabits() {
    return _habits.snapshots().map((snap) {
      final rows = snap.docs
          .map((d) => (HabitCloudCodec.fromDoc(d.data()),
              HabitCloudCodec.orderOf(d.data())))
          .toList()
        ..sort((a, b) => a.$2.compareTo(b.$2));
      final habits = <Habit>[];
      for (var i = 0; i < rows.length; i++) {
        habits.add(rows[i].$1);
        // Remember the cloud version as "already pushed", so receiving another
        // device's edit doesn't make us re-push (and re-stamp) it.
        _pushedContent[rows[i].$1.id] = _contentOf(rows[i].$1, i);
      }
      return habits;
    });
  }

  // ---- paused / achievements (sets) ---------------------------------------
  Future<void> setPaused(String dayKey, bool paused) =>
      _misc.setPaused(dayKey, paused);

  Future<void> unlockAchievement(String id) => _misc.unlockAchievement(id);

  Future<void> writeProfile(Map<String, dynamic> fields, DateTime updatedAt) =>
      _misc.writeProfile(fields, updatedAt);

  Future<void> setXpBaseline(int xp) => _misc.setXpBaseline(xp);

  /// Live set of paused day-keys from the user doc.
  Stream<Set<String>> watchPaused() => db
      .doc(FirestoreSchema.userPath(uid))
      .snapshots()
      .map((d) => ((d.data()?['pausedDates'] as List?) ?? const [])
          .map((e) => e.toString())
          .toSet());

  /// Live set of unlocked achievement ids from the user doc.
  Stream<Set<String>> watchAchievements() => db
      .doc(FirestoreSchema.userPath(uid))
      .snapshots()
      .map((d) => ((d.data()?['achievements'] as List?) ?? const [])
          .map((e) => e.toString())
          .toSet());

  /// Live profile/settings fields from the user doc (the scalar fields written
  /// by writeProfile; pausedDates/achievements/xpBaseline are excluded).
  Stream<Map<String, dynamic>> watchProfile() => db
      .doc(FirestoreSchema.userPath(uid))
      .snapshots()
      .map((d) {
    final data = Map<String, dynamic>.from(d.data() ?? const {});
    data.removeWhere((k, _) =>
        k == 'pausedDates' || k == 'achievements' || k == 'xpBaseline');
    return data;
  });
}
