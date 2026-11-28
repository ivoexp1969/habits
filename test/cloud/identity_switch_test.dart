import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habits/models/habit.dart';
import 'package:habits/services/cloud/cloud_docs_sync.dart';
import 'package:habits/services/cloud/cloud_sync_config.dart';
import 'package:habits/services/cloud/sync_controller.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// ЕТАП 2 bug4 — the screens subscribe ONCE to SyncController's STABLE streams.
/// On an identity change the controller swaps the internal source and re-emits
/// onto the SAME stream, so a subscriber set up BEFORE the bind still gets the
/// data (and gets the new uid's data after a switch, empty after sign-out).
void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    SharedPreferences.setMockInitialValues({});
    CloudSyncV2.enabled = true;
  });
  tearDown(() => CloudSyncV2.enabled = false);

  Habit h(String id, String name) =>
      Habit(id: id, name: name, timesPerDay: 1, createdAt: DateTime(2026, 1, 1));

  Future<void> rebindTo(FakeFirebaseFirestore db, String? uid) =>
      SyncController.instance.rebindAfterAuth(
          db: db,
          auth: uid == null
              ? MockFirebaseAuth()
              : MockFirebaseAuth(
                  signedIn: true,
                  mockUser: MockUser(uid: uid, isAnonymous: false)));

  test('subscribed first → bind A delivers; switch B → B,C; sign-out → empty', () async {
    final db = FakeFirebaseFirestore();
    await CloudDocsSync(db: db, uid: 'A').pushHabits([h('A', 'Вода')]);
    await CloudDocsSync(db: db, uid: 'B')
        .pushHabits([h('B', 'Сън'), h('C', 'Спорт')]);

    // Subscribe to the STABLE stream BEFORE any bind (like a screen's initState).
    final seen = <Set<String>>[];
    final sub = SyncController.instance.habitsStream
        .listen((hs) => seen.add(hs.map((e) => e.id).toSet()));
    addTearDown(sub.cancel);

    Future<void> until(bool Function() cond) async {
      for (var i = 0; i < 100; i++) {
        if (cond()) return;
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      fail('condition not met; seen=$seen');
    }

    await rebindTo(db, 'A');
    await until(() => seen.isNotEmpty && seen.last.contains('A'));

    await rebindTo(db, 'B');
    await until(() => seen.last.containsAll({'B', 'C'}) && !seen.last.contains('A'));

    await rebindTo(db, null); // sign-out
    await until(() => seen.last.isEmpty);
  });

  test('bug3: sign-out wipes EVERY local copy so the next profile cannot inherit', () async {
    SharedPreferences.setMockInitialValues({
      'habits': '[{"id":"A","name":"Вода","timesPerDay":1}]',
      'paused_dates': '["2026-11-20"]',
      'xp': 500,
      'achievements': '["centurion"]',
      'profile': '{"name":"A"}',
      'progress_map_v2': '{"2026-11-24":{"A":2}}',
      'progress_schema_version': 2,
    });
    final db = FakeFirebaseFirestore();
    await SyncController.instance
        .rebindAfterAuth(db: db, auth: MockFirebaseAuth()); // signed out

    final prefs = await SharedPreferences.getInstance();
    for (final k in [
      'habits',
      'paused_dates',
      'xp',
      'achievements',
      'profile',
      'progress_map_v2',
      'progress_schema_version',
    ]) {
      expect(prefs.get(k), isNull, reason: 'local "$k" should be cleared on sign-out');
    }
  });

  test('registration (same-uid link) does NOT clear local; a real switch DOES', () async {
    final db = FakeFirebaseFirestore();
    await rebindTo(db, 'X'); // bind X (_boundUid = X)
    final prefs = await SharedPreferences.getInstance();
    // Offline data the anon accrued but hasn't uploaded yet (X's cloud is empty).
    await prefs.setString('profile', '{"name":"offline"}');

    // Registration links the anon IN PLACE → same uid X → must NOT clear.
    await rebindTo(db, 'X');
    expect(prefs.getString('profile'), '{"name":"offline"}',
        reason: 'same-uid link must keep un-uploaded local data');

    // An actual switch to a different profile DOES clear.
    await rebindTo(db, 'Y');
    expect(prefs.getString('profile'), isNull,
        reason: 'switch to a different uid clears the old profile data');
  });
}
