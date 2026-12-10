import 'package:flutter_test/flutter_test.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:habits/services/ad_consent_service.dart';

/// UMP / GDPR — "ads only after consent (and never for a payer)". The pure
/// [AdConsentService.adsAllowed] gate is the single rule used by main.dart +
/// the ad loaders; the state tests drive the service off a fake UMP backend.
class _FakeConsent implements ConsentInformation {
  _FakeConsent({
    this.ads = false,
    this.privacy = PrivacyOptionsRequirementStatus.unknown,
  });
  bool ads;
  PrivacyOptionsRequirementStatus privacy;

  @override
  Future<bool> canRequestAds() async => ads;
  @override
  Future<PrivacyOptionsRequirementStatus>
      getPrivacyOptionsRequirementStatus() async => privacy;
  @override
  Future<ConsentStatus> getConsentStatus() async => ConsentStatus.unknown;
  @override
  Future<bool> isConsentFormAvailable() async => false;
  @override
  Future<void> reset() async {}
  @override
  void requestConsentInfoUpdate(
    ConsentRequestParameters params,
    OnConsentInfoUpdateSuccessListener successListener,
    OnConsentInfoUpdateFailureListener failureListener,
  ) =>
      successListener();
}

void main() {
  group('adsAllowed gate', () {
    test('a payer (ad-free) never gets ads — regardless of consent', () {
      expect(AdConsentService.adsAllowed(adFree: true, canRequestAds: true),
          isFalse);
      expect(AdConsentService.adsAllowed(adFree: true, canRequestAds: false),
          isFalse);
    });
    test('non-payer: ads ONLY after UMP consent', () {
      expect(AdConsentService.adsAllowed(adFree: false, canRequestAds: false),
          isFalse);
      expect(AdConsentService.adsAllowed(adFree: false, canRequestAds: true),
          isTrue);
    });
  });

  group('AdConsentService reflects the UMP backend', () {
    test('no consent → canRequestAds=false + privacy button required', () async {
      final s = AdConsentService.instance;
      s.consentInformation = _FakeConsent(
          ads: false, privacy: PrivacyOptionsRequirementStatus.required);
      await s.refreshForTest();
      expect(s.canRequestAds, isFalse);
      expect(s.privacyOptionsRequired.value, isTrue);
    });
    test('consent granted → canRequestAds=true + no privacy button', () async {
      final s = AdConsentService.instance;
      s.consentInformation = _FakeConsent(
          ads: true, privacy: PrivacyOptionsRequirementStatus.notRequired);
      await s.refreshForTest();
      expect(s.canRequestAds, isTrue);
      expect(s.privacyOptionsRequired.value, isFalse);
    });
  });
}
