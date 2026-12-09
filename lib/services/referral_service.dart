import 'dart:async';
import 'dart:math';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/foundation.dart';

import 'analytics_service.dart';
import 'purchase_service.dart';

/// Резултат от прилагане на код за покана.
enum ReferralRedeemResult {
  success,
  notSignedIn,
  invalid,
  ownCode,
  alreadyUsed,
  notNewAccount,
  error,
}

/// „Покани приятел": и двамата получават [rewardDays] дни без реклами.
///
/// Firestore (виж firestore.rules):
///  • `referral_codes/{code}` → { uid, createdAt } — кодът на поканилия.
///  • `referrals/{inviteeUid}` → { referrerUid, code, createdAt } — по ЕДИН на
///    поканен (id = uid → втори код не може да се приложи).
///  • `users/{uid}/meta/referral` → { code, claimed, adFreeUntil } — собственият
///    код, колко награди са взети и докога е „без реклами" (за друг телефон).
///
/// Иска истински акаунт (не анонимен) — иначе преинсталация = нов uid = безкрайни
/// покани. Наградата на поканилия се взима от НЕГОВИЯ клиент ([syncRewards]).
class ReferralService {
  ReferralService({FirebaseFirestore? db, User? Function()? currentUser})
      : _dbOverride = db,
        _currentUser = currentUser;

  static final ReferralService instance = ReferralService();

  static const int rewardDays = 30;
  static const int maxRewards = 2;

  /// Кодът важи само за акаунти, създадени преди най-много толкова дни.
  static const int newAccountWindowDays = 30;

  static const String _alphabet = 'ABCDEFGHJKMNPQRSTUVWXYZ23456789';
  static const int codeLength = 7;

  final FirebaseFirestore? _dbOverride;
  final User? Function()? _currentUser;

  /// Колко приятели са използвали кода (за екрана).
  final ValueNotifier<int> invitedCount = ValueNotifier<int>(0);

  /// Нови дни за поканилия, още непоказани. Слуша се от главния екран.
  final ValueNotifier<int> pendingRewardDays = ValueNotifier<int>(0);

  Future<int>? _syncing;

  FirebaseFirestore get _db => _dbOverride ?? FirebaseFirestore.instance;

  User? get _user {
    final u = _currentUser != null
        ? _currentUser()
        : FirebaseAuth.instance.currentUser;
    return (u == null || u.isAnonymous) ? null : u;
  }

  bool get canInvite => !kIsWeb && _user != null;

  DocumentReference<Map<String, dynamic>> _stateRef(String uid) =>
      _db.doc('users/$uid/meta/referral');

  static String normalize(String raw) =>
      raw.toUpperCase().replaceAll(RegExp(r'[^A-Z0-9]'), '');

  static String _randomCode(Random rnd) => List.generate(
      codeLength, (_) => _alphabet[rnd.nextInt(_alphabet.length)]).join();

  /// Колко нови награди се полагат: [invited] покани, [claimed] вече взети.
  static int newRewards(int invited, int claimed) {
    final eligible = min(invited, maxRewards);
    return eligible > claimed ? eligible - claimed : 0;
  }

  /// Собственият код (създава го при първо извикване). null без акаунт.
  Future<String?> myCode() async {
    final u = _user;
    if (u == null) return null;
    try {
      final state = await _stateRef(u.uid).get();
      final existing = state.data()?['code'];
      if (existing is String && existing.isNotEmpty) return existing;

      final rnd = Random.secure();
      for (var i = 0; i < 5; i++) {
        final code = _randomCode(rnd);
        final ref = _db.collection('referral_codes').doc(code);
        final created = await _db.runTransaction<bool>((tx) async {
          final snap = await tx.get(ref);
          if (snap.exists) return false;
          tx.set(ref, {
            'uid': u.uid,
            'createdAt': FieldValue.serverTimestamp(),
          });
          return true;
        });
        if (created) {
          await _stateRef(u.uid).set({'code': code}, SetOptions(merge: true));
          return code;
        }
      }
    } catch (e) {
      debugPrint('ReferralService.myCode error: $e');
    }
    return null;
  }

  /// Поканеният прилага кода на приятел → [rewardDays] дни без реклами.
  Future<ReferralRedeemResult> redeem(String raw) async {
    final u = _user;
    if (u == null) return ReferralRedeemResult.notSignedIn;
    final code = normalize(raw);
    if (code.length != codeLength) return ReferralRedeemResult.invalid;

    final created = u.metadata.creationTime;
    if (created != null &&
        DateTime.now().difference(created).inDays > newAccountWindowDays) {
      return ReferralRedeemResult.notNewAccount;
    }

    try {
      final mine = _db.collection('referrals').doc(u.uid);
      if ((await mine.get()).exists) return ReferralRedeemResult.alreadyUsed;

      final codeSnap = await _db.collection('referral_codes').doc(code).get();
      if (!codeSnap.exists) return ReferralRedeemResult.invalid;
      final referrer = codeSnap.data()?['uid'];
      if (referrer is! String || referrer.isEmpty) {
        return ReferralRedeemResult.invalid;
      }
      if (referrer == u.uid) return ReferralRedeemResult.ownCode;

      await mine.set({
        'referrerUid': referrer,
        'code': code,
        'createdAt': FieldValue.serverTimestamp(),
      });

      final until = await PurchaseService.instance.grantAdFreeDays(rewardDays);
      await _saveUntil(u.uid, until);
      AnalyticsService.instance.logReferralRedeemed();
      return ReferralRedeemResult.success;
    } on FirebaseException catch (e) {
      debugPrint('ReferralService.redeem: ${e.code} ${e.message}');
      return e.code == 'permission-denied'
          ? ReferralRedeemResult.alreadyUsed
          : ReferralRedeemResult.error;
    } catch (e) {
      debugPrint('ReferralService.redeem error: $e');
      return ReferralRedeemResult.error;
    }
  }

  Future<void> _saveUntil(String uid, DateTime until) async {
    try {
      await _stateRef(uid).set(
          {'adFreeUntil': Timestamp.fromDate(until)}, SetOptions(merge: true));
    } catch (e) {
      debugPrint('ReferralService._saveUntil error: $e');
    }
  }

  /// Поканилият взима полагащите му се награди + възстановява „без реклами"
  /// от акаунта (друг телефон / преинсталация). Връща броя НОВИ награди.
  Future<int> syncRewards() {
    return _syncing ??= _doSync().whenComplete(() => _syncing = null);
  }

  Future<int> _doSync() async {
    final u = _user;
    if (u == null) return 0;
    try {
      final stateRef = _stateRef(u.uid);
      await syncGrandfather(u.uid);

      // Възстановяване: датата от акаунта, ако е по-късна от локалната.
      final saved = (await stateRef.get()).data()?['adFreeUntil'];
      if (saved is Timestamp && saved.toDate().isAfter(DateTime.now())) {
        await PurchaseService.instance.extendAdFreeUntil(saved.toDate());
      }

      final q = await _db
          .collection('referrals')
          .where('referrerUid', isEqualTo: u.uid)
          .limit(100)
          .get();
      final invited = q.docs.length;
      invitedCount.value = invited;
      if (invited == 0) return 0;

      final fresh = await _db.runTransaction<int>((tx) async {
        final snap = await tx.get(stateRef);
        final claimed = (snap.data()?['claimed'] as num?)?.toInt() ?? 0;
        final n = newRewards(invited, claimed);
        if (n > 0) {
          tx.set(stateRef, {'claimed': claimed + n}, SetOptions(merge: true));
        }
        return n;
      });

      if (fresh > 0) {
        final until =
            await PurchaseService.instance.grantAdFreeDays(rewardDays * fresh);
        await _saveUntil(u.uid, until);
        AnalyticsService.instance.logReferralRewarded(fresh);
        pendingRewardDays.value += rewardDays * fresh;
      }
      return fresh;
    } catch (e) {
      debugPrint('ReferralService.syncRewards error: $e');
      return 0;
    }
  }

  /// Pro: „стар потребител" следва акаунта (users/{uid}/meta/pro), за да не
  /// загуби неограничените навици на нов телефон / след преинсталация.
  Future<void> syncGrandfather(String uid) async {
    final store = PurchaseService.instance;
    final ref = _db.doc('users/$uid/meta/pro');
    try {
      final remote = (await ref.get()).data()?['grandfathered'] == true;
      if (store.isGrandfathered && !remote) {
        await ref.set({'grandfathered': true}, SetOptions(merge: true));
      } else if (!store.isGrandfathered && remote) {
        await store.adoptGrandfather();
      }
    } catch (e) {
      debugPrint('ReferralService.syncGrandfather error: $e');
    }
  }

  /// При изтриване на акаунта: собственият код и записът „кой ме покани".
  /// `meta/referral` се трие заедно с останалото `meta`.
  Future<void> deleteMyReferralData(String uid) async {
    try {
      final code = (await _stateRef(uid).get()).data()?['code'];
      if (code is String && code.isNotEmpty) {
        await _db.collection('referral_codes').doc(code).delete();
      }
    } catch (_) {}
    try {
      await _db.collection('referrals').doc(uid).delete();
    } catch (_) {}
  }
}
