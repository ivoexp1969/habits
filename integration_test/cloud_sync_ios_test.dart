// data-model-v2 ЕТАП 2 — iOS integration test driving the REAL app by Key/text
// (never by screen coordinates), against the REAL Firebase project navici-1969.
//
// Run per simulator, picking the scenario + passing the test password WITHOUT
// hard-coding it (it lives only in .test_credentials.local on the machine):
//
//   PASS=$(grep '^password=' .test_credentials.local | cut -d= -f2-)
//   flutter test integration_test/cloud_sync_ios_test.dart -d <SIM_UDID> \
//     --dart-define=CLOUD_SYNC_V2=true \
//     --dart-define=SCENARIO=register \
//     --dart-define=TEST_PASSWORD="$PASS"
//
// SCENARIOS:
//   register  — sim 1: anon with habit "h1" → register navicitest5 → SAME uid,
//               data kept (anon linked in place).
//   login     — sim 2: anon with habit "h2" → log in to navicitest5 → switch +
//               MERGE (both habits present, no doubling).
//   signout   — sign out of a real account → local wiped (empty) + widget 0/0.
//
// The test asserts the Auth + Firestore state from inside the app (the app's own
// FirebaseAuth / FirebaseFirestore). The shell wrapper additionally reads
// Firestore before/after for the ✓/✗ report.
import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:habits/main.dart' as app;

const String kEmail = 'ivoexp+navicitest5@gmail.com';
const String kPass = String.fromEnvironment('TEST_PASSWORD');
const String kScenario = String.fromEnvironment('SCENARIO', defaultValue: 'register');

/// Pumps real time forward WITHOUT waiting for the tree to go idle —
/// pumpAndSettle would hang forever on the app's perpetual animations
/// (gradient bars, ad banner, confetti controllers).
Future<void> pumpFor(WidgetTester t, Duration d) async {
  final end = DateTime.now().add(d);
  while (DateTime.now().isBefore(end)) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

/// Pumps until [cond] is true or [timeout] elapses; returns the final value.
Future<bool> waitUntil(WidgetTester t, bool Function() cond,
    {Duration timeout = const Duration(seconds: 40)}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    if (cond()) return true;
    await t.pump(const Duration(milliseconds: 200));
  }
  return cond();
}

Future<void> tapKey(WidgetTester t, String key) async {
  final f = find.byKey(ValueKey(key));
  expect(f, findsOneWidget, reason: 'missing key "$key"');
  await t.tap(f);
  await pumpFor(t, const Duration(milliseconds: 600));
}

Map<String, dynamic> habit(String id, String name) => {
      'id': id,
      'name': name,
      'timesPerDay': 1,
      'frequencyUnit': 'day',
      'createdAt': '2026-01-01T00:00:00.000',
    };

Future<void> seedAnon(String habitId, String habitName, String day) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setBool('onboarded', true);
  await prefs.setInt('whats_new_seen_version', 3); // skip the "What's new" dialog
  await prefs.setString('habits', jsonEncode([habit(habitId, habitName)]));
  await prefs.setString('progress_map_v2', jsonEncode({
    day: {habitId: 1}
  }));
  await prefs.setInt('progress_schema_version', 2);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('ЕТАП 2 iOS [$kScenario]', (tester) async {
    expect(kPass.isNotEmpty, true, reason: 'pass --dart-define=TEST_PASSWORD');

    // ── Seed the device BEFORE main() reads prefs ─────────────────────────
    // Always skip onboarding + the "What's new" dialog so the nav bar is present
    // (flutter test reinstalls per run, resetting prefs; the Firebase keychain
    // session survives, so a signed-in account can land on onboarding otherwise).
    final prefs0 = await SharedPreferences.getInstance();
    await prefs0.setBool('onboarded', true);
    await prefs0.setInt('whats_new_seen_version', 3);
    if (kScenario == 'register') {
      await seedAnon('h1', 'Сутрешна вода', '2026-12-01');
    } else if (kScenario == 'login') {
      await seedAnon('h2', 'Вечерна разходка', '2026-12-02');
    }

    app.main();
    await pumpFor(tester, const Duration(seconds: 6));

    // Wait for the anonymous sign-in (network + App Check) to land.
    final gotUid = await waitUntil(
        tester, () => FirebaseAuth.instance.currentUser != null);
    expect(gotUid, true, reason: 'anonymous sign-in never completed');
    final uidBefore = FirebaseAuth.instance.currentUser!.uid;
    final wasAnon = FirebaseAuth.instance.currentUser!.isAnonymous;
    debugPrint('IT_RESULT: scenario=$kScenario uidBefore=$uidBefore anon=$wasAnon');

    if (kScenario == 'signout') {
      // Already a real account from a prior run → sign out, expect local wipe.
      await tester.tap(find.byIcon(Icons.settings_outlined));
      await pumpFor(tester, const Duration(seconds: 1));
      await tapKey(tester, 'group-profile');
      await tapKey(tester, 'account-logout');
      await pumpFor(tester, const Duration(seconds: 4));
      final prefs = await SharedPreferences.getInstance();
      debugPrint('IT_RESULT: after signout habits=${prefs.getString('habits')} '
          'map=${prefs.getString('progress_map_v2')}');
      return;
    }

    // ── Navigate: Settings → Profile group → open auth ─────────────────────
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await pumpFor(tester, const Duration(seconds: 1));
    await tapKey(tester, 'group-profile');
    await tapKey(tester, 'account-open-auth');
    await pumpFor(tester, const Duration(seconds: 1));

    // register → flip to the "create account" mode first; login stays as-is.
    if (kScenario == 'register') {
      await tapKey(tester, 'auth-toggle');
    }
    await tester.enterText(find.byKey(const ValueKey('auth-email')), kEmail);
    await pumpFor(tester, const Duration(milliseconds: 300));
    await tester.enterText(find.byKey(const ValueKey('auth-pass')), kPass);
    await pumpFor(tester, const Duration(milliseconds: 300));
    await tapKey(tester, 'auth-submit');

    // The anon link / switch+merge happens before any email-verification gate.
    final linked = await waitUntil(
        tester, () => FirebaseAuth.instance.currentUser?.isAnonymous == false,
        timeout: const Duration(seconds: 40));
    final uidAfter = FirebaseAuth.instance.currentUser?.uid;
    final email = FirebaseAuth.instance.currentUser?.email;
    debugPrint('IT_RESULT: linked=$linked uidAfter=$uidAfter email=$email '
        'sameUid=${uidAfter == uidBefore}');
    expect(linked, true, reason: 'account link/sign-in never completed');

    // Give the cloud writes (merge) a moment, then read habit defs back.
    await pumpFor(tester, const Duration(seconds: 5));
    final habitsSnap = await FirebaseFirestore.instance
        .collection('users/$uidAfter/habits')
        .get();
    final names = habitsSnap.docs.map((d) => d.data()['name']).toList();
    debugPrint('IT_RESULT: cloud habits(${names.length})=$names');

    if (kScenario == 'register') {
      // Register LINKS the anon in place → the uid must be unchanged.
      expect(uidAfter, uidBefore, reason: 'register must KEEP the anon uid');
      expect(names.contains('Сутрешна вода'), true);
    } else if (kScenario == 'login') {
      // Login to an existing account → switch + MERGE: both habits, no doubling.
      expect(names.contains('Сутрешна вода'), true, reason: 'sim1 habit missing after merge');
      expect(names.contains('Вечерна разходка'), true, reason: 'sim2 habit missing after merge');
      expect(names.length, names.toSet().length, reason: 'merge DOUBLED a habit');
    }
  });
}
