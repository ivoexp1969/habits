import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habits/models/habit.dart';
import 'package:habits/services/cloud/firestore_schema.dart';
import 'package:habits/services/cloud/sync_controller.dart';
import 'package:habits/services/progress_migration.dart';
import 'package:habits/services/progress_repository.dart';
import 'package:habits/services/progress_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Regression: an already-migrated profile used to clear progress_schema_version
/// on every online start, so ProgressMigration.runIfNeeded re-ran and re-stamped
/// progress_migrated_at with "today". Every map day before today then fell on the
/// archive side of the boundary (absent → 0%) and out of goal counts.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Future<void> startOnline(FakeFirebaseFirestore db, DateTime now) async {
    SyncController.instance.resetForTest();
    await SyncController.instance.start(
        localMap: const {},
        now: now,
        db: db,
        auth: MockFirebaseAuth(
            signedIn: true, mockUser: MockUser(uid: 'u', isAnonymous: true)));
  }

  group('resolveMigratedAt', () {
    test('earliest of cloud and local wins', () {
      expect(ProgressMigration.resolveMigratedAt('2026-11-16', '2026-12-08'),
          '2026-11-16');
      expect(ProgressMigration.resolveMigratedAt('2026-11-20', '2026-11-16'),
          '2026-11-16');
    });
    test('falls back to whichever is known', () {
      expect(ProgressMigration.resolveMigratedAt(null, '2026-11-16'), '2026-11-16');
      expect(ProgressMigration.resolveMigratedAt('2026-11-16', null), '2026-11-16');
      expect(ProgressMigration.resolveMigratedAt(null, null), isNull);
    });
  });

  test('online start keeps the schema flag and restores the cloud migration day',
      () async {
    // Device already hit by the bug: local boundary drifted to "today".
    SharedPreferences.setMockInitialValues({
      'progress_schema_version': 2,
      'progress_migrated_at': '2026-12-08',
    });
    LocalProgressRepository.instance.resetCache();
    final db = FakeFirebaseFirestore();
    await db
        .doc(FirestoreSchema.metaSchemaPath('u'))
        .set({'version': 2, 'migratedAt': '2026-11-16'});

    await startOnline(db, DateTime(2026, 12, 8));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt(ProgressMigration.kSchemaVersion),
        ProgressMigration.targetVersion);
    expect(prefs.getString(ProgressMigration.kMigratedAt), '2026-11-16');

    // A second online start must not move it again.
    await startOnline(db, DateTime(2026, 12, 9));
    expect(prefs.getInt(ProgressMigration.kSchemaVersion),
        ProgressMigration.targetVersion);
    expect(prefs.getString(ProgressMigration.kMigratedAt), '2026-11-16');
  });

  test('cloud doc without migratedAt and no local day → flag cleared (old path)',
      () async {
    SharedPreferences.setMockInitialValues({'progress_schema_version': 2});
    LocalProgressRepository.instance.resetCache();
    final db = FakeFirebaseFirestore();
    await db.doc(FirestoreSchema.metaSchemaPath('u')).set({'version': 2});

    await startOnline(db, DateTime(2026, 12, 8));

    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getInt(ProgressMigration.kSchemaVersion), isNull);
  });

  test('why it matters: a drifted boundary drops real map days', () {
    final habits = [
      Habit(
          id: 'a',
          name: 'A',
          timesPerDay: 1,
          frequencyUnit: 'day',
          createdAt: DateTime(2026, 1, 1)),
    ];
    final map = {
      '2026-11-20': {'a': 1},
      '2026-12-01': {'a': 1},
    };
    final good = ProgressService.unifiedHistory(const {}, map, habits,
        migratedAt: '2026-11-16');
    final drifted = ProgressService.unifiedHistory(const {}, map, habits,
        migratedAt: '2026-12-08');
    expect(good.keys, containsAll(['2026-11-20', '2026-12-01']));
    expect(drifted.containsKey('2026-11-20'), isFalse);
    expect(drifted.containsKey('2026-12-01'), isFalse);
  });
}
