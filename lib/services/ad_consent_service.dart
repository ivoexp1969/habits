import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// GDPR съгласие за реклами чрез Google UMP (User Messaging Platform).
///
/// Ред: [gather] се вика ПРЕДИ `MobileAds.instance.initialize()` и преди всяко
/// зареждане на реклама. Рекламите (банер и interstitial) се зареждат само ако
/// [adsAllowed] е true (не е премиум И UMP е дал съгласие). В ЕС/ЕИП/UK UMP
/// показва формата при първо пускане; извън тях формата не е нужна и
/// [canRequestAds] става true веднага.
///
/// Платците („Премахване на рекламите") изобщо не минават през [gather] —
/// извикващият (main) пропуска и формата, и рекламния SDK за тях.
///
/// Бутонът в Настройки ([showPrivacyOptionsForm]) позволява съгласието да се
/// промени или оттегли по всяко време (GDPR чл. 7(3)); вижда се само когато
/// UMP каже, че е нужен ([privacyOptionsRequired]).
class AdConsentService {
  AdConsentService._();
  static final AdConsentService instance = AdConsentService._();

  bool _canRequestAds = false;
  bool get canRequestAds => _canRequestAds;

  final ValueNotifier<bool> privacyOptionsRequired = ValueNotifier(false);

  /// Единственото правило кога зареждаме реклама: НЕ сме платец И UMP е дал
  /// съгласие. Чист — за да е тестваемо и ползвано едно и също на всички места.
  static bool adsAllowed({required bool adFree, required bool canRequestAds}) =>
      !adFree && canRequestAds;

  /// В DEBUG билд: UMP третира устройството като в ЕИП, за да изскача формата при
  /// тестване. На реален тестов телефон добави хешнатия му ID тук (емулаторите са
  /// автоматично тестови устройства). Никога не влияе на release билда.
  @visibleForTesting
  static List<String> debugTestDeviceIds = const <String>[];

  static bool get _supported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  // Инжектируемо за тестове; в продукция винаги е реалният SDK singleton.
  ConsentInformation _ci = ConsentInformation.instance;
  @visibleForTesting
  set consentInformation(ConsentInformation c) => _ci = c;

  ConsentRequestParameters _params() {
    if (kDebugMode) {
      return ConsentRequestParameters(
        consentDebugSettings: ConsentDebugSettings(
          debugGeography: DebugGeography.debugGeographyEea,
          testIdentifiers: debugTestDeviceIds,
        ),
      );
    }
    return ConsentRequestParameters();
  }

  Future<void>? _gatherFuture;

  /// Обновява състоянието на съгласието и показва формата, ако е нужна.
  /// Безопасно е да се вика многократно — работи само веднъж на старт.
  Future<void> gather() => _gatherFuture ??= _gather();

  Future<void> _gather() async {
    if (!_supported) return;
    final completer = Completer<void>();
    try {
      _ci.requestConsentInfoUpdate(
        _params(),
        () async {
          try {
            await ConsentForm.loadAndShowConsentFormIfRequired((FormError? e) {
              if (e != null) debugPrint('UMP form error: ${e.message}');
              if (!completer.isCompleted) completer.complete();
            });
          } catch (e) {
            debugPrint('UMP loadAndShow error: $e');
            if (!completer.isCompleted) completer.complete();
          }
        },
        (FormError e) {
          debugPrint('UMP update error: ${e.message}');
          if (!completer.isCompleted) completer.complete();
        },
      );
      await completer.future;
    } catch (e) {
      debugPrint('UMP consent error: $e');
    }
    await _refresh();
  }

  /// Отваря формата наново (промяна/оттегляне на съгласието).
  Future<void> showPrivacyOptionsForm() async {
    if (!_supported) return;
    final completer = Completer<void>();
    try {
      await ConsentForm.showPrivacyOptionsForm((FormError? e) {
        if (e != null) debugPrint('UMP privacy options error: ${e.message}');
        if (!completer.isCompleted) completer.complete();
      });
      await completer.future;
    } catch (e) {
      debugPrint('UMP privacy options error: $e');
    }
    await _refresh();
  }

  Future<void> _refresh() async {
    try {
      _canRequestAds = await _ci.canRequestAds();
    } catch (_) {
      // Без отговор от SDK-то не зареждаме реклами (по-безопасно за GDPR).
      _canRequestAds = false;
    }
    try {
      final status = await _ci.getPrivacyOptionsRequirementStatus();
      privacyOptionsRequired.value =
          status == PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      privacyOptionsRequired.value = false;
    }
  }

  /// Тестова кукичка — пуска само обновяването на състоянието от инжектирания
  /// [consentInformation], без да докосва платформените форми.
  @visibleForTesting
  Future<void> refreshForTest() => _refresh();
}
