import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habits/services/cloud/account_linker.dart';
import 'package:habits/services/cloud/auth_backend.dart';
import 'package:habits/services/cloud/cloud_docs_sync.dart';
import 'package:habits/services/cloud/cloud_migration.dart';
import 'package:habits/services/cloud/firestore_schema.dart';
import 'package:habits/services/cloud/sync_controller.dart';
import 'package:habits/services/progress_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// data-model-v2 ЕТАП 2 — the frozen pre-migration daily-success archive (day→%)
/// must reach the cloud so a SECOND device renders calendar/heatmap/stats for
/// days before migrationDate. Covers: migration upload, merge union (keep-existing),
/// vc43 backfill at bind, the live listener, and the local cache on sign-out.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  Map<String, double> daysOf(Map<String, dynamic>? d) =>
      ((d?['days'] as Map?) ?? const {})
          .map((k, v) => MapEntry(k.toString(), (v as num).toDouble()));

  test('A: migration.run uploads the archive (days + migrationDate)', () async {
    final db = FakeFirebaseFirestore();
    await CloudMigration(db: db, uid: 'u').run(
        const {}, DateTime(2026, 11, 19),
        archive: {'2026-11-01': 80.0, '2026-11-02': 40.0});
    final doc = await db.doc(FirestoreSchema.metaArchivePath('u')).get();
    expect(daysOf(doc.data()), {'2026-11-01': 80.0, '2026-11-02': 40.0});
    expect(doc.data()!['migrationDate'], '2026-11-19');
  });

  test('B: mergeArchive unions by day, KEEPS existing cloud value, idempotent',
      () async {
    final db = FakeFirebaseFirestore();
    final docs = CloudDocsSync(db: db, uid: 'u');
    await docs.mergeArchive({'2026-11-01': 80.0}); // cloud starts with d1=80
    await docs.mergeArchive({'2026-11-01': 50.0, '2026-11-02': 90.0}); // join
    expect(await docs.readArchive(),
        {'2026-11-01': 80.0, '2026-11-02': 90.0}); // d1 kept (80, not 50)
    // Repeat → no change (idempotent, no overwrite).
    await docs.mergeArchive({'2026-11-01': 50.0, '2026-11-02': 90.0});
    expect(await docs.readArchive(), {'2026-11-01': 80.0, '2026-11-02': 90.0});
  });

  test('C: merge-on-link carries the archive into the target account', () async {
    final db = FakeFirebaseFirestore();
    await CloudDocsSync(db: db, uid: 'target').mergeArchive({'2026-10-01': 70.0});
    final linker = AccountLinker(
        db: db, auth: FirebaseAuthBackend(MockFirebaseAuth(signedIn: true)));
    await linker.mergeBundleInto(
        'target',
        'anon',
        MergeBundle(
            map: const {}, archive: {'2026-10-01': 10.0, '2026-09-15': 55.0}));
    // target's own day kept; the joining device's extra day added.
    expect(await CloudDocsSync(db: db, uid: 'target').readArchive(),
        {'2026-10-01': 70.0, '2026-09-15': 55.0});
  });

  test('D: vc43 backfill — already-migrated device uploads its local archive',
      () async {
    SharedPreferences.setMockInitialValues({
      'history': '{"2026-11-05":60.0,"2026-11-06":100.0}',
    });
    LocalProgressRepository.instance.resetCache();
    final db = FakeFirebaseFirestore();
    await db.doc(FirestoreSchema.metaSchemaPath('u')).set({'version': 2}); // migrated, no archive

    SyncController.instance.resetForTest();
    await SyncController.instance.start(
        localMap: const {},
        now: DateTime(2026, 12, 6),
        db: db,
        auth: MockFirebaseAuth(
            signedIn: true, mockUser: MockUser(uid: 'u', isAnonymous: true)));

    expect(await CloudDocsSync(db: db, uid: 'u').readArchive(),
        {'2026-11-05': 60.0, '2026-11-06': 100.0});
    // Second bind does not duplicate / change anything.
    SyncController.instance.resetForTest();
    await SyncController.instance.start(
        localMap: const {},
        now: DateTime(2026, 12, 6),
        db: db,
        auth: MockFirebaseAuth(
            signedIn: true, mockUser: MockUser(uid: 'u', isAnonymous: true)));
    expect(await CloudDocsSync(db: db, uid: 'u').readArchive(),
        {'2026-11-05': 60.0, '2026-11-06': 100.0});
  });

  test('E: watchArchive streams the cloud day→% (the read source)', () async {
    final db = FakeFirebaseFirestore();
    await CloudDocsSync(db: db, uid: 'u').mergeArchive({'2026-08-01': 33.0});
    // The first snapshot can be an empty cold-cache emit (which _saveArchiveLocal
    // deliberately ignores) — wait for the loaded one.
    final got = await CloudDocsSync(db: db, uid: 'u')
        .watchArchive()
        .firstWhere((m) => m.isNotEmpty)
        .timeout(const Duration(seconds: 5));
    expect(got, {'2026-08-01': 33.0});
  });
}
