import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:fake_cloud_firestore/fake_cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:firebase_auth_mocks/firebase_auth_mocks.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:habits/services/purchase_service.dart';
import 'package:habits/services/referral_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late FakeFirebaseFirestore db;
  final now = DateTime.now();

  MockUser user(String uid,
          {bool anon = false, DateTime? created}) =>
      MockUser(
        uid: uid,
        isAnonymous: anon,
        metadata: UserMetadata(
            (created ?? now.subtract(const Duration(days: 1)))
                .millisecondsSinceEpoch,
            now.millisecondsSinceEpoch),
      );

  ReferralService svc(User? u) =>
      ReferralService(db: db, currentUser: () => u);

  setUp(() async {
    db = FakeFirebaseFirestore();
    SharedPreferences.setMockInitialValues({});
    await PurchaseService.instance.init();
  });

  group('newRewards', () {
    test('без покани → 0', () => expect(ReferralService.newRewards(0, 0), 0));
    test('таван', () {
      expect(ReferralService.newRewards(99, 0), ReferralService.maxRewards);
      expect(ReferralService.newRewards(99, ReferralService.maxRewards), 0);
    });
    test('claimed > invited → 0', () => expect(ReferralService.newRewards(1, 4), 0));
  });

  test('анонимен не може да кани', () async {
    expect(await svc(user('a', anon: true)).myCode(), isNull);
    expect(await svc(user('a', anon: true)).redeem('ABCDEFG'),
        ReferralRedeemResult.notSignedIn);
  });

  test('myCode се създава веднъж и после се преизползва', () async {
    final s = svc(user('alice'));
    final c1 = await s.myCode();
    final c2 = await s.myCode();
    expect(c1, isNotNull);
    expect(c1!.length, ReferralService.codeLength);
    expect(c2, c1);
    final doc = await db.doc('referral_codes/$c1').get();
    expect(doc.data()!['uid'], 'alice');
  });

  test('пълен път: bob прилага кода на alice, alice получава награда', () async {
    final code = (await svc(user('alice')).myCode())!;

    final bob = svc(user('bob'));
    expect(await bob.redeem(code.toLowerCase()), ReferralRedeemResult.success);
    expect(PurchaseService.instance.isAdFree, isTrue);
    final bobUntil = PurchaseService.instance.adFreeUntil!;
    expect(bobUntil.difference(now).inDays, closeTo(30, 1));

    // втори опит → вече използван
    expect(await bob.redeem(code), ReferralRedeemResult.alreadyUsed);

    // alice (друг „телефон": чисти prefs)
    SharedPreferences.setMockInitialValues({});
    await PurchaseService.instance.init();
    final alice = svc(user('alice'));
    expect(await alice.syncRewards(), 1);
    expect(alice.invitedCount.value, 1);
    expect(alice.pendingRewardDays.value, 30);
    expect(PurchaseService.instance.isAdFree, isTrue);
    // повторен синхрон не дава още
    expect(await alice.syncRewards(), 0);

    // трети „телефон": датата се възстановява от акаунта без нова награда
    SharedPreferences.setMockInitialValues({});
    await PurchaseService.instance.init();
    expect(PurchaseService.instance.isAdFree, isFalse);
    expect(await svc(user('alice')).syncRewards(), 0);
    expect(PurchaseService.instance.isAdFree, isTrue);
  });

  test('собствен, невалиден и твърде стар акаунт', () async {
    final code = (await svc(user('alice')).myCode())!;
    expect(await svc(user('alice')).redeem(code), ReferralRedeemResult.ownCode);
    expect(await svc(user('carol')).redeem('ZZZZZZZ'),
        ReferralRedeemResult.invalid);
    expect(await svc(user('carol')).redeem('AB'), ReferralRedeemResult.invalid);
    final old = user('dave', created: now.subtract(const Duration(days: 45)));
    expect(await svc(old).redeem(code), ReferralRedeemResult.notNewAccount);
  });

  test("таван maxRewards при 8 поканени", () async {
    final code = (await svc(user('alice')).myCode())!;
    for (var i = 0; i < 8; i++) {
      expect(await svc(user('u$i')).redeem(code), ReferralRedeemResult.success);
    }
    SharedPreferences.setMockInitialValues({});
    await PurchaseService.instance.init();
    final alice = svc(user('alice'));
    expect(await alice.syncRewards(), ReferralService.maxRewards);
    final until = PurchaseService.instance.adFreeUntil!;
    expect(until.difference(now).inDays, closeTo(30 * ReferralService.maxRewards, 1));
    final state = await db.doc('users/alice/meta/referral').get();
    expect(state.data()!['claimed'], ReferralService.maxRewards);
    expect(state.data()!['adFreeUntil'], isA<Timestamp>());
  });

  test('дните се трупат', () async {
    final a = await PurchaseService.instance.grantAdFreeDays(30);
    final b = await PurchaseService.instance.grantAdFreeDays(30);
    expect(b.difference(a).inDays, 30);
  });

  test('изтриване на акаунта чисти кода и записа', () async {
    final code = (await svc(user('alice')).myCode())!;
    await svc(user('bob')).redeem(code);
    await svc(user('alice')).deleteMyReferralData('alice');
    await svc(user('bob')).deleteMyReferralData('bob');
    expect((await db.doc('referral_codes/$code').get()).exists, isFalse);
    expect((await db.doc('referrals/bob').get()).exists, isFalse);
  });
}
