import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/habit.dart';
import '../models/legacy_habit_data.dart';
import 'habit_service.dart'
    show HabitService, kPrefsHabits, kPrefsHistory, dateKeyFromDate, periodKeyFor;
import 'progress_repository.dart';
import 'progress_service.dart' show ProgressMap;

/// One-time migration from the old per-habit-counter model to the data-model-v2
/// by-date map + per-habit baselines. PURE (clock injected) so it is tested on a
/// fixture of the real habit definitions with known counts — never on the live
/// corrupted cloud blob.
///
/// The old global day-% `history` is kept untouched as a FROZEN archive for the
/// days BEFORE the migration; reads use the archive before migrationDate and the
/// by-date map on/after it, so migrating today's counters never disturbs past
/// percentages.
class ProgressMigration {
  /// Seeds the by-date map from the old counters.
  ///
  /// Daily habit → today's date, count = completedTimes, ONLY when it was
  /// actually completed today (`lastCompletedDate == today`). periodKey is NOT
  /// used as proof: the cold-start bug could stamp periodKey = today without
  /// resetting, so a stale count with yesterday's lastCompletedDate must NOT
  /// land on today. A partial today count (e.g. 3/8, never "completed") is
  /// dropped — accepted.
  ///
  /// Weekly / monthly partial → kept only when its stored periodKey is the
  /// current period, written on migrationDate-1 when that day is still inside
  /// the period (else on migrationDate). That day is read from the archive, so
  /// dayPercent is unchanged, while the period SUM (isCompleted / progress)
  /// stays correct.
  static ProgressMap seedMap(List<LegacyHabitData> legacy, DateTime now) {
    final map = <String, Map<String, int>>{};
    final today = dateKeyFromDate(now);
    final yesterday = DateTime(now.year, now.month, now.day - 1);
    void put(String dayKey, String id, int count) {
      if (count <= 0) return;
      (map[dayKey] ??= <String, int>{})[id] = count;
    }

    for (final l in legacy) {
      if (l.completedTimes <= 0) continue;
      if (l.frequencyUnit == 'day') {
        // Completed today → seed exactly timesPerDay, NOT the raw completedTimes:
        // the corrupted cold-start state can have inflated the counter with
        // yesterday's carry-over. lastCompletedDate == today is only set when the
        // habit actually reached its target, so timesPerDay is the right floor.
        if (l.lastCompletedDate == today) put(today, l.id, l.timesPerDay);
      } else {
        if (l.periodKey == periodKeyFor(l.frequencyUnit, now)) {
          final target = periodKeyFor(l.frequencyUnit, yesterday) ==
                  periodKeyFor(l.frequencyUnit, now)
              ? yesterday // still inside the period → before migrationDate
              : now; // the period starts on migrationDate
          put(dateKeyFromDate(target), l.id, l.completedTimes);
        }
      }
    }
    return map;
  }

  /// Stamps [h]'s baselines from its [legacy] data (mutates [h] in place). The
  /// displayed streak after migration = streakBaseline (= the old streak), so
  /// before = after; it is extended by the map from baselineDate on. goalBaseline
  /// is the old goalCount only when it belongs to the CURRENT goal period, else 0
  /// (a rolled-over period starts the goal from 0); goalBaselineKey records that
  /// current period so ProgressService.goalCount knows when it still applies.
  static void stampBaselines(Habit h, LegacyHabitData? legacy, DateTime now) {
    h.streakBaseline = legacy?.streak ?? 0;
    h.baselineDate = legacy?.lastCompletedDate;
    h.goalBaselineKey = h.goalKeyFor(now);
    h.goalBaseline = (h.hasGoal &&
            legacy != null &&
            legacy.goalPeriodKey == h.goalKeyFor(now))
        ? legacy.goalCount
        : 0;
  }

  /// Fills / corrects each habit's streak baseline from the OLD cloud blob
  /// (`users/{uid}.payload`, parsed to [payloadById]) for a profile user whose
  /// pre-migration streaks live ONLY there — the blob-sync that used to hydrate
  /// local prefs is gone, so [stampBaselines] above saw empty legacy and produced
  /// `streakBaseline=0 / baselineDate=null`. Mutates [habits] in place.
  ///
  /// Rule (per habit id, only when the payload has `streak > 0`):
  ///   * local baseline missing/empty  → take the payload baseline;
  ///   * both present                  → the NEWER `lastCompletedDate` wins
  ///                                      (local `baselineDate` vs payload's).
  /// Never clears a good local baseline in favour of an older payload one.
  static void mergePayloadBaselines(List<Habit> habits,
      Map<String, LegacyHabitData> payloadById, DateTime now) {
    if (payloadById.isEmpty) return;
    for (final h in habits) {
      final p = payloadById[h.id];
      if (p == null || p.streak <= 0) continue;
      final hasLocal = (h.streakBaseline ?? 0) > 0 && h.baselineDate != null;
      var takePayload = !hasLocal;
      if (hasLocal) {
        final localD = DateTime.tryParse(h.baselineDate!);
        final pD = p.lastCompletedDate == null
            ? null
            : DateTime.tryParse(p.lastCompletedDate!);
        if (pD != null && (localD == null || pD.isAfter(localD))) {
          takePayload = true;
        }
      }
      if (takePayload) stampBaselines(h, p, now);
    }
  }

  /// Pref flag holding the completed progress-schema version (data-model-v2 = 2).
  static const String kSchemaVersion = 'progress_schema_version';
  static const int targetVersion = 2;

  /// The local date ("yyyy-MM-dd") the migration ran on. Goal progress counts
  /// map check-ins strictly AFTER this day so the goalBaseline's own day is not
  /// double-counted (see ProgressService.goalCount).
  static const String kMigratedAt = 'progress_migrated_at';

  /// The migration day to use on an already-migrated profile: the EARLIEST of the
  /// cloud's recorded day and this device's own, so no post-migration map day is
  /// ever pushed back into the (frozen, pre-migration) archive. A later local value
  /// is the symptom of the old re-run bug, which re-stamped it with "today" on
  /// every online launch. Null when neither is known.
  static String? resolveMigratedAt(String? cloud, String? local) {
    if (cloud == null) return local;
    if (local == null) return cloud;
    return cloud.compareTo(local) <= 0 ? cloud : local;
  }

  /// Runs the one-time migration if this device has not reached [targetVersion]:
  /// seeds the by-date map from the old habits, stamps the baselines, persists
  /// both, and bumps the flag. Idempotent — a second call is a no-op. Returns
  /// true when it migrated now. (Firestore's transactional/first-writer-wins
  /// version of this lands in ЕТАП 2; here it is local and guarded by the flag.)
  static Future<bool> runIfNeeded(
      SharedPreferences prefs, LocalProgressRepository repo, DateTime now) async {
    if ((prefs.getInt(kSchemaVersion) ?? 1) >= targetVersion) return false;
    // Idempotent: seedMap / stampBaselines are deterministic from the still-
    // intact old fields (completedTimes / streak / lastCompletedDate), which are
    // never cleared here — so an interrupted run (crash before the flag) simply
    // re-runs to the same result. The schema flag is written LAST, so the
    // migration is effectively atomic: either it completes and flips the flag,
    // or the next launch redoes it cleanly.
    // Parse the stored habits RAW: the new Habit (no legacy fields) + the
    // LegacyHabitData (the old counters) — the migration is the only reader of
    // the legacy fields. An imported old backup flows through here too.
    final raw = prefs.getString(kPrefsHabits);
    final list = raw == null
        ? const <dynamic>[]
        : (jsonDecode(raw) as List<dynamic>);
    final habits = list
        .map((e) => Habit.fromJson(e as Map<String, dynamic>))
        .toList();
    final legacy = list
        .map((e) => LegacyHabitData.fromJson(e as Map<String, dynamic>))
        .toList();
    final legacyById = {for (final l in legacy) l.id: l};

    final map = seedMap(legacy, now);
    for (final h in habits) {
      // Never reset a baseline that is ALREADY present. This local migration
      // re-runs after an identity change (login / merge) clears
      // progress_schema_version (see SyncController.clearLocalProfileData), by
      // which point the cloud sync may have already delivered this
      // already-migrated profile's habit docs into prefs — and those docs carry
      // their streak/goal baselines but NO legacy streak fields. Without this
      // guard stampBaselines would see empty legacy and zero a good baseline
      // (streakBaseline=0 / baselineDate=null), wiping the restored streaks
      // locally on every login. Only stamp habits that still lack a baseline
      // (the genuine first-ever local migration).
      if (h.baselineDate != null) continue;
      stampBaselines(h, legacyById[h.id], now);
    }
    await repo.replaceAll(map);
    await HabitService.saveHabits(habits); // persist the baselines (new format)
    await _dropHistoryOn(prefs, dateKeyFromDate(now)); // freeze history < migrationDate
    await prefs.setString(kMigratedAt, dateKeyFromDate(now));
    await prefs.setInt(kSchemaVersion, targetVersion); // flag last
    return true;
  }

  /// Removes the global-history entry for [dayKey] (the migration day): from
  /// migrationDate on, the day percentage comes from the by-date map, so the old
  /// archive value for that day (possibly the corrupted one) must not linger.
  static Future<void> _dropHistoryOn(SharedPreferences prefs, String dayKey) async {
    final s = prefs.getString(kPrefsHistory);
    if (s == null) return;
    try {
      final m = Map<String, dynamic>.from(jsonDecode(s) as Map);
      if (m.remove(dayKey) != null) {
        await prefs.setString(kPrefsHistory, jsonEncode(m));
      }
    } catch (_) {}
  }
}
