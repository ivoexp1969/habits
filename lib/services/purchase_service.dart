import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Всички плащания в Навици — през RevenueCat (като Taskify).
///
/// Три неща:
///  • **Pro** (абонамент месец/година или „завинаги") — entitlement [kProEntitlement].
///    Дава неограничени навици и без реклами.
///  • **Без реклами** (стара еднократна покупка `remove_ads`) — пази се за старите
///    купувачи; RevenueCat я внася при първо пускане ([_syncLegacyOnce]).
///  • **Временен Pro** ([adFreeUntil]) — от „Покани приятел"; Pro до дата.
///
/// **Стари потребители** ([isGrandfathered]): всички, инсталирали ПРЕДИ версията
/// с Pro, запазват неограничените навици безплатно (рекламите остават, освен ако
/// не са купили). Решава се веднъж при старт — [decideGrandfather].
class PurchaseService {
  PurchaseService._();
  static final PurchaseService instance = PurchaseService._();

  /// Стар еднократен продукт „Премахни рекламите" (non-consumable).
  static const String kRemoveAdsProductId = 'remove_ads';

  /// Entitlement в RevenueCat за Pro (месечен, годишен и „завинаги").
  static const String kProEntitlement = 'pro';

  /// Безплатен лимит за нови потребители.
  static const int freeHabitLimit = 5;

  // Публични SDK ключове на приложението „Навици" в RevenueCat (не са тайни).
  // ★ПОПЪЛНИ★ от RevenueCat → Project → Apps → Навици (Android / iOS).
  // Празен ключ = магазинът е изключен (само локалните права работят).
  static const String _rcAndroidKey = '';
  static const String _rcIosKey = '';

  static const String _adsRemovedKey = 'ads_removed';
  static const String _adFreeUntilKey = 'ad_free_until';
  static const String _proCacheKey = 'pro_active_cache';
  static const String _grandfatheredKey = 'pro_grandfathered';
  static const String _grandfatherCheckedKey = 'pro_grandfather_checked';
  static const String _legacySyncedKey = 'rc_legacy_synced';

  // ── Състояние ───────────────────────────────────────────────────
  bool _adFree = false; // купено „без реклами" (или стар premium флаг)
  bool _pro = false; // платен Pro (RevenueCat)
  bool _grandfathered = false;
  DateTime? _adFreeUntil; // временен Pro (покана)
  Timer? _expiryTimer;
  bool _configured = false;
  StoreProduct? _removeAdsProduct;

  /// Сменя се при всяка промяна (банер, бутони, лимит). Стойност = [isAdFree].
  final ValueNotifier<bool> adFreeNotifier = ValueNotifier<bool>(false);

  /// Брояч на промени в правата (Pro/временен/стар) — за екрани, които следят
  /// повече от рекламите.
  final ValueNotifier<int> entitlementTick = ValueNotifier<int>(0);

  bool get _temporaryActive =>
      _adFreeUntil != null && DateTime.now().isBefore(_adFreeUntil!);

  /// Платен Pro (абонамент или „завинаги").
  bool get isPaidPro => _pro;

  /// Pro права сега — платен ИЛИ временен (покана).
  bool get hasPro => _pro || _temporaryActive;

  /// Стар потребител — неограничени навици без Pro.
  bool get isGrandfathered => _grandfathered;

  /// Без реклами сега.
  bool get isAdFree => _adFree || hasPro;

  /// Платено без реклами завинаги (стара покупка или Pro) — за картите.
  bool get isPermanentlyAdFree => _adFree || _pro;

  /// Крайна дата на временния Pro, ако е активен.
  DateTime? get adFreeUntil => _temporaryActive ? _adFreeUntil : null;

  /// Неограничени навици.
  bool get hasUnlimitedHabits => hasPro || _grandfathered;

  /// Може ли да се добавят [adding] навика при [current] активни.
  bool canAddHabits(int current, int adding) =>
      hasUnlimitedHabits || current + adding <= freeHabitLimit;

  /// Цена на старото „без реклами" от магазина, когато е заредена.
  String? get removeAdsPrice => _removeAdsProduct?.priceString;

  /// Останало от стария модел — всички функции са отворени (лимитът е отделно).
  bool get isPremium => true;

  bool get storeAvailable => _configured;

  // ── Стари потребители ───────────────────────────────────────────
  /// Вика се ВЕДНЪЖ при старт, ПРЕДИ брояча на пусканията. Който вече е ползвал
  /// приложението (пускания, навици или минат онбординг), остава с неограничени
  /// навици. Новите инсталации — не.
  static Future<void> decideGrandfather(SharedPreferences prefs,
      {required String habitsKey, required String onboardedKey}) async {
    if (prefs.getBool(_grandfatherCheckedKey) ?? false) return;
    final existing = (prefs.getInt('launch_count') ?? 0) > 0 ||
        prefs.containsKey(habitsKey) ||
        (prefs.getBool(onboardedKey) ?? false);
    await prefs.setBool(_grandfatheredKey, existing);
    await prefs.setBool(_grandfatherCheckedKey, true);
  }

  /// Акаунтът е отбелязан като стар (друг телефон) → приеми го.
  Future<void> adoptGrandfather() async {
    if (_grandfathered) return;
    _grandfathered = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_grandfatheredKey, true);
    _publish();
  }

  // ── Жизнен цикъл ────────────────────────────────────────────────
  Future<void> init() async {
    final prefs = await SharedPreferences.getInstance();
    _readLocal(prefs);
    _publish();
  }

  Future<void> refresh() async {
    final prefs = await SharedPreferences.getInstance();
    _readLocal(prefs);
    _publish();
  }

  void _readLocal(SharedPreferences prefs) {
    _adFree = (prefs.getBool(_adsRemovedKey) ?? false) ||
        (prefs.getBool('is_premium') ?? false);
    _pro = prefs.getBool(_proCacheKey) ?? false; // оптимистично до RevenueCat
    _grandfathered = prefs.getBool(_grandfatheredKey) ?? false;
    final s = prefs.getString(_adFreeUntilKey);
    _adFreeUntil = s == null ? null : DateTime.tryParse(s);
  }

  void _publish() {
    adFreeNotifier.value = isAdFree;
    entitlementTick.value++;
    _expiryTimer?.cancel();
    _expiryTimer = null;
    if (_temporaryActive) {
      _expiryTimer = Timer(
        _adFreeUntil!.difference(DateTime.now()) + const Duration(seconds: 1),
        _publish,
      );
    }
  }

  /// Свързва RevenueCat (след първия кадър). Без ключ / без магазин → тихо нищо.
  Future<void> initIap() async {
    if (_configured || kIsWeb) return;
    final key =
        defaultTargetPlatform == TargetPlatform.iOS ? _rcIosKey : _rcAndroidKey;
    if (key.isEmpty) return;
    try {
      await Purchases.configure(PurchasesConfiguration(key));
      _configured = true;
      Purchases.addCustomerInfoUpdateListener(_apply);
      await _syncLegacyOnce();
      _apply(await Purchases.getCustomerInfo());
      final products = await Purchases.getProducts([kRemoveAdsProductId],
          productCategory: ProductCategory.nonSubscription);
      if (products.isNotEmpty) _removeAdsProduct = products.first;
    } catch (e) {
      if (kDebugMode) debugPrint('RevenueCat init failed: $e');
    }
  }

  /// Еднократно внасяне на покупките отпреди RevenueCat (стария `remove_ads`).
  Future<void> _syncLegacyOnce() async {
    // Само Android: на iOS syncPurchases може да поиска вход в Apple ID —
    // там старите купувачи вече имат локалния флаг или ползват „Възстанови".
    if (defaultTargetPlatform != TargetPlatform.android) return;
    final prefs = await SharedPreferences.getInstance();
    if (prefs.getBool(_legacySyncedKey) ?? false) return;
    try {
      await Purchases.syncPurchasesForResult();
      await prefs.setBool(_legacySyncedKey, true);
    } catch (_) {}
  }

  Future<void> _apply(CustomerInfo info) async {
    final pro = info.entitlements.active.containsKey(kProEntitlement);
    final ownsRemoveAds =
        info.allPurchasedProductIdentifiers.contains(kRemoveAdsProductId);
    final prefs = await SharedPreferences.getInstance();
    if (pro != _pro) {
      _pro = pro;
      await prefs.setBool(_proCacheKey, pro);
    }
    // Покупката „без реклами" е завинаги — никога не я сваляме оттук.
    if (ownsRemoveAds && !_adFree) {
      _adFree = true;
      await prefs.setBool(_adsRemovedKey, true);
    }
    _publish();
  }

  // ── Покупки ─────────────────────────────────────────────────────
  /// Пакетите на Pro (месец/година/завинаги) от текущата оферта в RevenueCat.
  Future<List<Package>> proPackages() async {
    if (!_configured) return const [];
    try {
      final o = await Purchases.getOfferings();
      return o.current?.availablePackages ?? const [];
    } catch (e) {
      if (kDebugMode) debugPrint('RevenueCat offerings failed: $e');
      return const [];
    }
  }

  /// Купува пакет. true = Pro е активен след това.
  Future<bool> buyPackage(Package p) async {
    try {
      final r = await Purchases.purchase(PurchaseParams.package(p));
      await _apply(r.customerInfo);
      return _pro;
    } catch (e) {
      if (kDebugMode) debugPrint('RevenueCat purchase failed/cancelled: $e');
      return false;
    }
  }

  /// Старото „без реклами" (за старите потребители). false = не е налично.
  Future<bool> buyRemoveAds() async {
    final product = _removeAdsProduct;
    if (product == null) return false;
    try {
      final r = await Purchases.purchase(PurchaseParams.storeProduct(product));
      await _apply(r.customerInfo);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// „Възстанови покупки" (изискване на магазините).
  Future<void> restore() async {
    if (!_configured) return;
    try {
      await _apply(await Purchases.restorePurchases());
    } catch (_) {}
  }

  // ── Временен Pro („Покани приятел") ──────────────────────────────
  /// [days] дни Pro, трупат се върху вече активните. Връща крайната дата.
  Future<DateTime> grantAdFreeDays(int days) async {
    final base = _temporaryActive ? _adFreeUntil! : DateTime.now();
    return extendAdFreeUntil(base.add(Duration(days: days)));
  }

  /// Удължава до [until], ако е по-късно (възстановяване от акаунта).
  Future<DateTime> extendAdFreeUntil(DateTime until) async {
    if (_adFreeUntil == null || until.isAfter(_adFreeUntil!)) {
      _adFreeUntil = until;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString(_adFreeUntilKey, until.toIso8601String());
    }
    _publish();
    return _adFreeUntil!;
  }

  /// Само за debug: маха рекламите локално.
  Future<void> debugUnlock() async {
    if (!kDebugMode) return;
    _adFree = true;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_adsRemovedKey, true);
    _publish();
  }

  void dispose() {
    _expiryTimer?.cancel();
  }
}
