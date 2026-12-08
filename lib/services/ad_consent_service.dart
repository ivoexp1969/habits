import 'dart:async';
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// GDPR съгласие за реклами чрез Google UMP (User Messaging Platform).
///
/// Ред: [gather] се вика ПРЕДИ `MobileAds.instance.initialize()` и преди всяко
/// зареждане на реклама. Рекламите (банер и interstitial) се зареждат само ако
/// [canRequestAds] е true. В ЕС/ЕИП/UK UMP показва формата при първо пускане;
/// извън тях формата не е нужна и [canRequestAds] става true веднага.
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

  static bool get _supported =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void>? _gatherFuture;

  /// Обновява състоянието на съгласието и показва формата, ако е нужна.
  /// Безопасно е да се вика многократно — работи само веднъж на старт.
  Future<void> gather() => _gatherFuture ??= _gather();

  Future<void> _gather() async {
    if (!_supported) return;
    final completer = Completer<void>();
    try {
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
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
      _canRequestAds = await ConsentInformation.instance.canRequestAds();
    } catch (_) {
      // Без отговор от SDK-то не зареждаме реклами (по-безопасно за GDPR).
      _canRequestAds = false;
    }
    try {
      final status =
          await ConsentInformation.instance.getPrivacyOptionsRequirementStatus();
      privacyOptionsRequired.value =
          status == PrivacyOptionsRequirementStatus.required;
    } catch (_) {
      privacyOptionsRequired.value = false;
    }
  }
}
