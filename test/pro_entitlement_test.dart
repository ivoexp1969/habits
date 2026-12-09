import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habits/services/purchase_service.dart';
import 'package:habits/services/referral_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<PurchaseService> fresh(Map<String, Object> prefs) async {
  SharedPreferences.setMockInitialValues(prefs);
  final p = await SharedPreferences.getInstance();
  await PurchaseService.decideGrandfather(p,
      habitsKey: 'habits', onboardedKey: 'onboarded');
  await PurchaseService.instance.init();
  return PurchaseService.instance;
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const limit = PurchaseService.freeHabitLimit;

  test('нова инсталация: лимит, реклами, без Pro', () async {
    final s = await fresh({});
    expect(s.isGrandfathered, isFalse);
    expect(s.hasPro, isFalse);
    expect(s.isAdFree, isFalse);
    expect(s.canAddHabits(limit - 1, 1), isTrue);
    expect(s.canAddHabits(limit, 1), isFalse);
    expect(s.canAddHabits(3, 3), isFalse, reason: 'пакет над лимита');
  });

  test('стар потребител (пускания/навици/онбординг) → без лимит, рекламите остават',
      () async {
    for (final prefs in <Map<String, Object>>[
      {'launch_count': 7},
      {'habits': '[]'},
      {'onboarded': true},
    ]) {
      final s = await fresh(prefs);
      expect(s.isGrandfathered, isTrue, reason: '$prefs');
      expect(s.canAddHabits(40, 1), isTrue);
      expect(s.isAdFree, isFalse);
    }
  });

  test('решението е еднократно (втори старт не го сменя)', () async {
    SharedPreferences.setMockInitialValues({});
    final p = await SharedPreferences.getInstance();
    await PurchaseService.decideGrandfather(p,
        habitsKey: 'habits', onboardedKey: 'onboarded');
    await p.setInt('launch_count', 3);
    await PurchaseService.decideGrandfather(p,
        habitsKey: 'habits', onboardedKey: 'onboarded');
    await PurchaseService.instance.init();
    expect(PurchaseService.instance.isGrandfathered, isFalse);
  });

  test('временен Pro (покана) → без лимит и без реклами, после изтича', () async {
    final s = await fresh({
      'ad_free_until':
          DateTime.now().subtract(const Duration(days: 1)).toIso8601String(),
    });
    expect(s.hasPro, isFalse, reason: 'изтекла дата');
    await s.grantAdFreeDays(30);
    expect(s.hasPro, isTrue);
    expect(s.isAdFree, isTrue);
    expect(s.canAddHabits(99, 1), isTrue);
    expect(s.isPermanentlyAdFree, isFalse);
  });

  test('стара покупка „без реклами" остава, но не дава неограничени навици',
      () async {
    final s = await fresh({'ads_removed': true});
    expect(s.isAdFree, isTrue);
    expect(s.isPermanentlyAdFree, isTrue);
    expect(s.hasUnlimitedHabits, isFalse);
  });

  test('„стар потребител" минава през акаунта към нов телефон', () async {
    final db = FakeFirebaseFirestore();
    final user = MockUser(uid: 'u1');
    // стар телефон
    await fresh({'launch_count': 5});
    await ReferralService(db: db, currentUser: () => user).syncGrandfather('u1');
    expect((await db.doc('users/u1/meta/pro').get()).data()!['grandfathered'],
        isTrue);
    // нов телефон
    final s = await fresh({});
    expect(s.isGrandfathered, isFalse);
    await ReferralService(db: db, currentUser: () => user).syncGrandfather('u1');
    expect(s.isGrandfathered, isTrue);
    expect(s.canAddHabits(20, 1), isTrue);
  });
}
