import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habits/services/cloud/firestore_schema.dart';
import 'package:habits/services/cloud/sync_controller.dart';
import 'package:habits/services/progress_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// data-model-v2 ЕТАП 2 — writes made on a device BEFORE the cloud repo binds
/// (the first seconds after launch, or an offline session for an already-migrated
/// account) must reach the cloud when it binds, and must NOT double if the bind
/// repeats.
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  MockFirebaseAuth authFor(String uid) => MockFirebaseAuth(
      signedIn: true, mockUser: MockUser(uid: uid, isAnonymous: true));

  Future<void> bind(FakeFirebaseFirestore db) async {
    SyncController.instance.resetForTest();
    await SyncController.instance.start(
        localMap: const {}, now: DateTime(2026, 12, 1), db: db, auth: authFor('u'));
  }

  test('pre-bind check-in + habit reach cloud; repeated bind does NOT double', () async {
    // Device state BEFORE bind: a check-in buffered while unbound + a habit
    // created offline. The cloud is ALREADY migrated (returning user), so start()
    // takes the "adopt cloud" branch that used to just drop the local copy.
    SharedPreferences.setMockInitialValues({
      'progress_pending_v2': '{"2026-12-01":{"h1":1}}',
      'habits': '[{"id":"h1","name":"Вода","timesPerDay":1}]',
    });
    LocalProgressRepository.instance.resetCache();
    LocalProgressRepository.instance.bufferPending = true;

    final db = FakeFirebaseFirestore();
    await db.doc(FirestoreSchema.metaSchemaPath('u')).set({'version': 2});

    await bind(db);

    // The buffered check-in was merged into the month doc by increment…
    final m1 = await db.doc(FirestoreSchema.monthDocPath('u', '2026-12')).get();
    expect((m1.data()?['01'] as Map?)?['h1'], 1,
        reason: 'pre-bind check-in did not reach the cloud');
    // …the pre-bind habit was union-added…
    final h = await db.doc('${FirestoreSchema.habitsPath('u')}/h1').get();
    expect(h.exists, true, reason: 'pre-bind habit did not reach the cloud');
    // …and the buffer was cleared (so a later bind can't re-apply it).
    expect((await LocalProgressRepository.instance.readPending()).isEmpty, true);

    // Repeated bind (e.g. a resume-retry) with the buffer already empty.
    await bind(db);
    final m2 = await db.doc(FirestoreSchema.monthDocPath('u', '2026-12')).get();
    expect((m2.data()?['01'] as Map?)?['h1'], 1,
        reason: 'repeated bind DOUBLED the pre-bind check-in');
  });

  test('first launch (not migrated): migration uploads local + clears the buffer',
      () async {
    SharedPreferences.setMockInitialValues({
      'progress_map_v2': '{"2026-12-02":{"h9":2}}',
      'progress_pending_v2': '{"2026-12-02":{"h9":2}}', // same writes, pre-bind
      'habits': '[{"id":"h9","name":"Сън","timesPerDay":1}]',
      'progress_schema_version': 1,
    });
    LocalProgressRepository.instance.resetCache();
    LocalProgressRepository.instance.bufferPending = true;

    final db = FakeFirebaseFirestore();
    SyncController.instance.resetForTest();
    await SyncController.instance.start(
        localMap: const {
          '2026-12-02': {'h9': 2}
        },
        now: DateTime(2026, 12, 2),
        db: db,
        auth: authFor('u'));

    // migration.run (set-based) wrote the day; the overlapping buffer was dropped
    // (NOT re-incremented), so the count is exactly 2, not 4.
    final m = await db.doc(FirestoreSchema.monthDocPath('u', '2026-12')).get();
    expect((m.data()?['02'] as Map?)?['h9'], 2);
    expect((await LocalProgressRepository.instance.readPending()).isEmpty, true);
  });
}
