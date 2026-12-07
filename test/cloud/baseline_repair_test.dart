import 'dart:convert';

import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habits/models/habit.dart';
import 'package:habits/models/legacy_habit_data.dart';
import 'package:habits/services/cloud/cloud_docs_sync.dart';
import 'package:habits/services/cloud/firestore_schema.dart';
import 'package:habits/services/cloud/habit_cloud_codec.dart';
import 'package:habits/services/progress_migration.dart';
import 'package:habits/services/progress_service.dart';

/// 1.4.16 baseline bug — a profile user's pre-migration streaks lived ONLY in the
/// old blob `users/{uid}.payload`; the v2 migration never read it, so every
/// habit landed with streakBaseline=0 / baselineDate=null. These cover the
/// migration-time merge, the one-time repair of already-migrated profiles, its
/// idempotency, and the "no payload → no change" case.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  // Builds the old `payload` field value: a BackupService.exportJson string whose
  // data.habits is itself the raw habit-list JSON (old per-habit fields).
  String payloadWith(List<Map<String, dynamic>> legacyHabits) => jsonEncode({
        'app': 'navici_backup',
        'version': 1,
        'backupVersion': 1,
        'exportedAt': '2026-12-04T10:00:00.000',
        'data': {'habits': jsonEncode(legacyHabits)},
      });

  Map<String, dynamic> legacy(String id,
          {int streak = 0, String? last, int goalCount = 0, String? goalPk}) =>
      {
        'id': id,
        'name': 'H$id',
        'frequencyUnit': 'day',
        'timesPerDay': 1,
        'completedTimes': 0,
        'streak': streak,
        'lastCompletedDate': last,
        'goalCount': goalCount,
        'goalPeriodKey': goalPk,
      };

  group('mergePayloadBaselines (migration path)', () {
    test('A: empty local baselines + payload → baselines from payload', () {
      final habits = [Habit(id: 'h1', name: 'H1', timesPerDay: 1)];
      // local migration stamped nothing (legacy was empty on this device)
      expect(habits.first.streakBaseline ?? 0, 0);
      expect(habits.first.baselineDate, isNull);

      final payload = {
        'h1': LegacyHabitData.fromJson(
            legacy('h1', streak: 14, last: '2026-12-04'))
      };
      ProgressMigration.mergePayloadBaselines(
          habits, payload, DateTime(2026, 12, 6));

      expect(habits.first.streakBaseline, 14);
      expect(habits.first.baselineDate, '2026-12-04');
    });

    test('both present → the NEWER lastCompletedDate wins', () {
      // local baseline older (ends 2026-11-30), payload newer (2026-12-04) → payload
      final hNewerPayload = Habit(id: 'h1', name: 'H1', timesPerDay: 1)
        ..streakBaseline = 5
        ..baselineDate = '2026-11-30';
      ProgressMigration.mergePayloadBaselines(
          [hNewerPayload],
          {'h1': LegacyHabitData.fromJson(legacy('h1', streak: 14, last: '2026-12-04'))},
          DateTime(2026, 12, 6));
      expect(hNewerPayload.streakBaseline, 14);
      expect(hNewerPayload.baselineDate, '2026-12-04');

      // local baseline newer → payload is NOT applied (good local kept)
      final hNewerLocal = Habit(id: 'h1', name: 'H1', timesPerDay: 1)
        ..streakBaseline = 20
        ..baselineDate = '2026-12-05';
      ProgressMigration.mergePayloadBaselines(
          [hNewerLocal],
          {'h1': LegacyHabitData.fromJson(legacy('h1', streak: 14, last: '2026-12-04'))},
          DateTime(2026, 12, 6));
      expect(hNewerLocal.streakBaseline, 20);
      expect(hNewerLocal.baselineDate, '2026-12-05');
    });

    test('payload with streak<=0, or no entry → no change', () {
      final h = Habit(id: 'h1', name: 'H1', timesPerDay: 1);
      ProgressMigration.mergePayloadBaselines(
          [h], {'h1': LegacyHabitData.fromJson(legacy('h1', streak: 0, last: '2026-12-04'))},
          DateTime(2026, 12, 6));
      expect(h.streakBaseline ?? 0, 0);
      expect(h.baselineDate, isNull);
    });
  });

  group('CloudDocsSync.repairBaselines (already-migrated profiles)', () {
    const uid = 'u';

    Future<FakeFirebaseFirestore> seed({
      required bool withPayload,
      bool alreadyRepaired = false,
    }) async {
      final db = FakeFirebaseFirestore();
      await db.doc(FirestoreSchema.metaSchemaPath(uid)).set({
        'version': 2,
        'migratedAt': '2026-12-05',
        if (alreadyRepaired) 'baselineRepair': 1,
      });
      // migrated habit doc with the BUG state: baseline missing.
      await db.doc(FirestoreSchema.habitDocPath(uid, 'h1')).set(
          HabitCloudCodec.toDoc(Habit(id: 'h1', name: 'Пауза от мрежи', timesPerDay: 1),
              order: 0, updatedAt: DateTime(2026, 12, 5)));
      if (withPayload) {
        await db.doc(FirestoreSchema.userPath(uid)).set({
          'payload': payloadWith([legacy('h1', streak: 14, last: '2026-12-04')]),
        });
      }
      return db;
    }

    test('B: baseline=null + payload streak>0 → streak restored (14 + 5,6,7 = 17)',
        () async {
      final db = await seed(withPayload: true);
      await CloudDocsSync(db: db, uid: uid).repairBaselines(DateTime(2026, 12, 7));

      final doc = await db.doc(FirestoreSchema.habitDocPath(uid, 'h1')).get();
      final h = Habit.fromJson(doc.data()!);
      expect(h.streakBaseline, 14);
      expect(h.baselineDate, '2026-12-04');
      // flag set to the current repair version
      final schema = await db.doc(FirestoreSchema.metaSchemaPath(uid)).get();
      expect((schema.data()!['baselineRepair'] as num).toInt(),
          CloudDocsSync.baselineRepairVersion);

      // The restored baseline (14 ending 2026-12-04) + check-ins 5,6,7 Dec = 17.
      final ProgressMap map = {
        '2026-12-05': {'h1': 1},
        '2026-12-06': {'h1': 1},
        '2026-12-07': {'h1': 1},
      };
      expect(ProgressService.habitStreak(map, h, DateTime(2026, 12, 7)), 17);
    });

    test('C: repeated repair changes nothing (idempotent via flag)', () async {
      final db = await seed(withPayload: true);
      final docs = CloudDocsSync(db: db, uid: uid);
      await docs.repairBaselines(DateTime(2026, 12, 7));
      final first = (await db.doc(FirestoreSchema.habitDocPath(uid, 'h1')).get()).data();

      // Second run: flag is set → must be a no-op (even if payload still there).
      await docs.repairBaselines(DateTime(2026, 12, 9));
      final second = (await db.doc(FirestoreSchema.habitDocPath(uid, 'h1')).get()).data();
      expect(second!['streakBaseline'], 14);
      expect(second['baselineDate'], '2026-12-04');
      expect(second['updatedAt'], first!['updatedAt']); // untouched on the 2nd pass
    });

    test('D: habit without a payload entry → unchanged; flag still set', () async {
      final db = await seed(withPayload: false); // no blob at all
      await CloudDocsSync(db: db, uid: uid).repairBaselines(DateTime(2026, 12, 7));

      final doc = await db.doc(FirestoreSchema.habitDocPath(uid, 'h1')).get();
      expect(doc.data()!['baselineDate'], isNull);
      expect(doc.data()!['streakBaseline'], isNull);
      final schema = await db.doc(FirestoreSchema.metaSchemaPath(uid)).get();
      expect((schema.data()!['baselineRepair'] as num).toInt(),
          CloudDocsSync.baselineRepairVersion); // won't re-check
    });

    test('E: profile stuck at the BUGGY v1 repair (flag=1, null baseline) re-runs',
        () async {
      // The real 1.4.16+45 state: repair ran (flag=1) but pushHabits clobbered
      // the baselines back to null. v2 must re-run and restore them.
      final db = await seed(withPayload: true, alreadyRepaired: true);
      // sanity: flag is the old v1 value and the baseline is null
      expect(
          (await db.doc(FirestoreSchema.metaSchemaPath(uid)).get())
              .data()!['baselineRepair'],
          1);

      await CloudDocsSync(db: db, uid: uid).repairBaselines(DateTime(2026, 12, 7));

      final doc = await db.doc(FirestoreSchema.habitDocPath(uid, 'h1')).get();
      expect(Habit.fromJson(doc.data()!).streakBaseline, 14);
      expect(doc.data()!['baselineDate'], '2026-12-04');
      final schema = await db.doc(FirestoreSchema.metaSchemaPath(uid)).get();
      expect((schema.data()!['baselineRepair'] as num).toInt(),
          CloudDocsSync.baselineRepairVersion); // bumped to 2
    });

    test('F: routine pushHabits never clobbers a repaired cloud baseline',
        () async {
      final db = FakeFirebaseFirestore();
      // Cloud already holds a restored baseline (14 @ 2026-12-04).
      final cloudH = Habit(id: 'h1', name: 'H1', timesPerDay: 1)
        ..streakBaseline = 14
        ..baselineDate = '2026-12-04';
      await db.doc(FirestoreSchema.habitDocPath(uid, 'h1')).set(
          HabitCloudCodec.toDoc(cloudH, order: 0, updatedAt: DateTime(2026, 12, 7)));
      // A device whose LOCAL copy still has a null baseline pushes its habits.
      final localNull = Habit(id: 'h1', name: 'H1', timesPerDay: 1); // baseline null
      await CloudDocsSync(db: db, uid: uid).pushHabits([localNull]);

      final doc = await db.doc(FirestoreSchema.habitDocPath(uid, 'h1')).get();
      expect(doc.data()!['streakBaseline'], 14); // preserved, NOT nulled
      expect(doc.data()!['baselineDate'], '2026-12-04');
    });

    test('never overwrites an EXISTING baseline', () async {
      final db = FakeFirebaseFirestore();
      await db.doc(FirestoreSchema.metaSchemaPath(uid)).set({'version': 2});
      // habit already has a good baseline (10 @ 2026-12-05)
      final good = Habit(id: 'h1', name: 'H1', timesPerDay: 1)
        ..streakBaseline = 10
        ..baselineDate = '2026-12-05';
      await db.doc(FirestoreSchema.habitDocPath(uid, 'h1')).set(
          HabitCloudCodec.toDoc(good, order: 0, updatedAt: DateTime(2026, 12, 5)));
      await db.doc(FirestoreSchema.userPath(uid)).set({
        'payload': payloadWith([legacy('h1', streak: 99, last: '2026-12-01')]),
      });

      await CloudDocsSync(db: db, uid: uid).repairBaselines(DateTime(2026, 12, 7));
      final doc = await db.doc(FirestoreSchema.habitDocPath(uid, 'h1')).get();
      expect(doc.data()!['streakBaseline'], 10); // kept, NOT 99
      expect(doc.data()!['baselineDate'], '2026-12-05');
    });
  });
}
