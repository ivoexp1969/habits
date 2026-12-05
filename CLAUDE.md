# Habits — finish-cleanup progress (handoff)

## ⛔ ЗАДЪЛЖИТЕЛНА ПРЕД-РЕЛИЙЗ СТЪПКА (data-model-v2 ЕТАП 2)
Преди ПЪРВИЯ production релийз с `CloudSyncV2.enabled = true`: прогресът трябва да
има **ЕДИН източник** — Firestore (+ локално копие на картата САМО за уиджета).
Днес, със `CloudSyncV2.enabled = false`, `LocalProgressRepository` е източникът и
всичко минава през `SyncController.instance.activeRepository(local)` (home_screen
`_repo`, `day_success.loadUnifiedHistory`). За релийза:
1. Махни `LocalProgressRepository` като ЧЕТИМ източник — четенето/писането да е само
   през cloud repo-то; локалната карта остава единствено като кеш за `_pushWidget`.
2. Виж всяко `activeRepository(LocalProgressRepository.instance)` и `_repo` — да няма
   четене от локалното, когато cloud-ът е активен.
3. Тествай на двата телефона с ТЕСТОВИ профили (НЕ личните), после включи флага в prod.
Клон: `data-model-v2`. Rules deploy — само ръчно, непосредствено преди теста.

### 📌 ЗАДАЧА ЗА ПО-КЪСНО (ЕТАП 2, не сега): почистване на изоставени анонимни профили
Преинсталация / `pm clear` / изчистени данни създават нов анонимен uid всеки път →
старите анонимни акаунти (и техните `users/{uid}` поддокументи в Firestore) се трупат
необратимо (анонимен акаунт не може да се достъпи повторно). Трябва автоматично
почистване — напр. Cloud Function по график, което трие анонимни Auth потребители без
активност от N дни + техните Firestore поддървета. НЕ се прави сега; само записано.
(Забележка: самото приложение вече НЕ орфанизира данни при „Изход" — signOut върху
анонимен е no-op; това тук е за акаунти, изоставени извън контрола на приложението.)

### 📌 ЗАДАЧА ЗА СЛЕДВАЩ РЕЛИЙЗ: UMP (Google User Messaging Platform) за ЕИП + смяна на съгласие
Рекламите вече са **неперсонализирани** на двете платформи (`AdRequest(nonPersonalizedAds: true)`
в `banner_ad_widget.dart` + `interstitial_ad_service.dart`), затова **няма ATT** и Device ID е
`tracking=No`. Но за **ЕИП/UK** (GDPR) трябва **UMP consent flow**:
- Интегрирай `UserMessagingPlatform` (pod-ът `GoogleUserMessagingPlatform` вече е в `ios/Podfile.lock`;
  за Android добави зависимостта) — покажи consent форма при старт за ЕИП потребители, преди първата
  реклама; без съгласие → продължи с неперсонализирани.
- **Бутон „Промени съгласието за реклами"** в Настройки → Поверителност (до „Анонимна статистика"),
  който пуска UMP формата отново (`resetConsent` / `showPrivacyOptionsForm`).
- Ако по-късно се мине към **персонализирани** реклами → тогава и ATT (`NSUserTrackingUsageDescription`
  + промпт) + Device ID `tracking=Yes` в `ios/fastlane/app_privacy_details.json`.
НЕ се прави сега; само записано.


Cross-platform habit tracker (Flutter, Android + iOS), package `com.ivoexp.habits`.
Flutter installed: **3.41.6 stable** (≥3.27, so `withValues` is available).

## 🟢 ACTIVE BRANCH = `atomic-ux` (origin HEAD `ee7b460`; **Android vc32/1.4.12 LIVE в Play production 100%**; iOS 1.4.10 build 30 LIVE; iOS 1.4.11 build 31 WAITING_FOR_REVIEW; iOS НЯМА билд с Analytics още)

## ✅ ГОТОВО (PC, 2026-10-28): Навици 1.4.12 (vc32) — Firebase Analytics (privacy-first) на Google Play production 100%
Добавен `firebase_analytics` (резолвна се **11.6.0**, съвместим с firebase_core ^3.13.0). Изцяло cross-platform
Dart + малко native конфиг за поверителност. Качен **vc32 → production, completed (100%)** през
`tools/play_upload.py` (най-висок предишен vc = 30, проверено през Play Developer API — НЕ по памет).
Пътека: качен в **internal** (vc32) → тестван на Note 9 в DebugView → промотиран в **production** след като
Иво обнови **Data safety** формата. Commits на `atomic-ux`: `c735e90` (функция) + `ee7b460` (bump 1.4.11+31→
**1.4.12+32**), push-нати.
- **`lib/services/analytics_service.dart`** (нов) — тънък wrapper; init-ва се СЛЕД първия кадър (в
  `RootNavigation._initBackgroundServices`, извън startup critical path; safe no-op ако Firebase падне).
- **Събития (само агрегирани — БЕЗ PII: без имена на навици/бележки/идентичност):** `app_open` (авто),
  `habit_created` (is_atomic/habit_count/source), `habit_checked` (is_atomic/streak_days/became_complete),
  `streak_card_shown` (streak_days), `streak_card_shared` (streak_days/share_target), `atomic_section_opened`.
  FA параметрите приемат само String/num → bool-овете се пращат като 1/0.
- **Поверителност:** рекламните сигнали (`ad_storage`/`ad_user_data`/`ad_personalization`) са **denied по
  подразбиране** през `google_analytics_default_*` meta-data в AndroidManifest + Info.plist И повторно през
  `setConsent` при init; само `analytics_storage` е granted. Android AAID изключен
  (`google_analytics_adid_collection_enabled=false`); iOS под е **WithoutAdIdSupport**
  (`$FirebaseAnalyticsWithoutAdIdSupport = true` в `ios/Podfile`) → **ATT prompt НЕ е нужен**.
- **UMP НЯМА** в приложението → превключвател **„Анонимна статистика"** (Настройки → **Поверителност**, ВКЛ.
  по подразбиране) е контролът за analytics_storage consent: pref `analytics_enabled`; при промяна вика
  `AnalyticsService.setEnabled` → `setAnalyticsCollectionEnabled` + `setConsent` на живо, и персистира. l10n
  добавен за **bg/en/nl** (`groupPrivacy`, `analyticsToggle`, `analyticsToggleSub`).
- **Проверено на Note 9 (DebugView):** ВКЛ → събития качват (код 204), ad сигнали denied, `non_personalized_ads=1`;
  ИЗКЛ → `analytics_storage=denied` + на следващ старт нула събития (персистира нативно); пак ВКЛ → възобновени.
  После `adb shell setprop debug.firebase.analytics.app .none`.
- **⚠️ iOS Analytics билд (Мас):** `flutter pub get` → `cd ios && pod install` (ЗАДЪЛЖИТЕЛНО заради новия Podfile
  флаг) → `flutter build ipa`. App Store App Privacy: Usage Data → Product Interaction → Analytics, not linked,
  not tracking (ATT не е нужен).
- **По избор (сайт, НЕ деплойнато):** `taskify1969.com/n` изхвърля UTM-ите — не подава Play `referrer=`. Готов
  JS пач (добавя `&referrer=utm_source%3D...` към Play URL-а) е даден на Иво, но е отделна промяна по сайта.

## ℹ️ iOS 1.4.11 (build 31, 2026-10-11) = САМО refresh на App Store screenshots — БЕЗ кодови промени
Мас направи **6 нови App Store кадъра** (1290×2796, Manrope, бг текст; генератор
`scratchpad/gen_navici_shots.py` от 12 чисти iPhone кадъра) и ги качи в en-GB 6.7" сет (замени старите 4),
после bump 1.4.10→**1.4.11+31** + submit за ревю. Причина: пуска се **Apple Search Ads** → рекламата
показва live screenshots, затова новите трябваше да станат live (не на изчакване за следваща версия).
**⚠️ Android НЕ се нуждае от нов релийз** за това — 1.4.11 е код-идентична на live 1.4.10 (vc30). Play
остава на vc30. **По избор:** същите 6 маркетингови кадъра могат да се адаптират и за Google Play
listing-а (Play screenshots са ОТДЕЛНИ; произволно портрет съотношение) — ако Иво поиска. Иначе няма
Android работа тук.

## ✅ ГОТОВО (PC, 2026-10-09): Android настигна Мас — Навици 1.4.10 (vc30) на Google Play production 100%
PC дръпна `atomic-ux` (HEAD `1001c74`, pubspec `1.4.10+30`), `flutter pub get` (qr_flutter падна),
`flutter analyze` чист (2 intentional issues), построи release AAB (`--no-tree-shake-icons`, 55.0MB) и
качи **vc30 → production, status=completed (100%)** през `tools/play_upload.py` с bg/en описания (от
`--notes-*-file`). vc30 > предишното vc24 → без `--build-number` override. Бел.: тази сесия sandbox-ът
НЕ блокира build/upload — всичко се пусна директно (за разлика от предишни сесии с `!`-префикс).
Остава само Мас → App Store review за iOS 1.4.10 build 30 (вече подаден).

## ▶️ (изпълнено) Android → догони Навици 1.4.10 в Google Play
Какво съдържа 1.4.10 (натрупано от 1.4.9 нататък, всичко на `atomic-ux`):
- **streak-share**: махнат QR от картата + добавен бутон **„Копирай линк"** (линкът не влиза в
  споделената картинка/текст — Stories отказва PNG с линк; картинката е само 1080×1920).
- **„Кръгове" изглед редизайн**: живи празни кръгове (цветен радиален градиент + наситен контур +
  цветна икона), **атомно отличие = двоен контур** (старата светеща точка махната), **2 кръга на
  ред** (по-големи), **тап навсякъде = +1** (−1 през long-press менюто), коригирана инструкция.
- **Настройки**: секция „Профил" вече е колапсираща група (като другите).
- **„Какво ново" диалог** (_version=3): нов елемент НАЙ-ОТГОРЕ, обясняващ „Кръгове" изгледа + как се
  ползва — ще изскочи при ъпдейт (вкл. на Android). Play release notes да го споменат.
- (от 1.4.9) widget SF Rounded + надпис, sync при вход, nl език, taskify:// детекция.
**Play release notes (≤500) BG:** „Нов изглед „Кръгове“ — навиците като цветни кръгове, които се
запълват. Докосни за +1, задръж за опции. Двоен пръстен = атомен навик. Включи го от Настройки →
Външен вид. Сподели серията си с изчистена карта + бутон „Копирай линк“."
**(EN):** „New ‘Circles’ view — habits as colourful circles that fill up. Tap to add, hold for
options. A double ring = an atomic habit. Turn it on in Settings → Appearance. Share your streak
as a clean card + a copy-link button."
Play notes ≤500. Пази `USE_FULL_SCREEN_INTENT`. ⚠️ Google вход в release иска SHA-1 във Firebase
(`navici-1969`, upload key + Play App Signing key) — иначе гърми в production.

## ▶️ NEXT (2026-10-07 от PC): Мас → вземи streak-share/QR fix в СЛЕДВАЩИЯ iOS билд
PC поправи streak-sharing-а и го push-на на `atomic-ux` (`25a77a3`), тестван на Note 9. **НЕ е в
build 25** (той бе подаден преди този commit) — влиза в следващия iOS билд. Чист cross-platform Dart,
`qr_flutter` е pure-Dart (няма iOS plugin → без pod промени). Какво съдържа:
- Instagram/FB Stories отказваше споделената PNG картинка („Link cannot be shared to your story"),
  защото `Share.shareXFiles` подаваше URL в `text:`. Fix: споделя се само надписът (`streakShareBody`),
  без линк; разпространението е през **QR код, нарисуван ВЪРХУ картата** (вътре в RepaintBoundary →
  влиза в PNG-то, долу вдясно, бяла подложка). QR → `taskify1969.com/n?utm_source=streak_card` →
  iOS App Store `id6806278691` / Android Play `com.ivoexp.habits` (smart redirect, работи).
- Добавен `qr_flutter: ^4.1.0` в pubspec.
Когато Мас прави следващия билд:
```bash
git fetch origin && git checkout atomic-ux && git pull --rebase origin atomic-ux   # до 25a77a3+
flutter pub get        # дърпа qr_flutter (pure Dart; iOS pod install НЕ е нужен)
# после bump на build номера (>25) и flutter build ipa --release както обикновено
```
**⚠️ Да се качи и в СЛЕДВАЩАТА Google Play версия (Android все още няма този fix — vc24 е без него).**

## ✅ ГОТОВО (Mac, 2026-10-05): iOS 1.4.9 (build 25) — подадена за App Store review + TestFlight
Мас обедини atomic-habits (widget SF Rounded + надпис, sync при вход cloudSyncTick, споделяне на серия,
taskify://) в atomic-ux чрез merge (`0cfe21f`) — atomic-ux нямаше тази 1.4.8 работа. Конфликти само в
l10n (union) + pubspec (→1.4.9+**25**, защото build 24 вече бе зает от iOS 1.4.8). analyze 0 нови.
Build 25 качен, compliance зададен, в TestFlight; версия 1.4.9 **WAITING_FOR_REVIEW** (What's New по-долу).
(Историческите стъпки по-долу са изпълнени.)

## ▶️ NEXT (обновено 2026-10-05 от PC): Мас → iOS 1.4.9, обединяващ 1.4.8 + 1.4.9 в ЕДИН билд
**Контекст:** iOS е 1 билд назад — в App Store е **1.4.7**; Android вече е на **1.4.8** (vc23 LIVE) и PC
току-що направи **1.4.9+24** (двата изгледа). Значи следващият iOS билд на Мас трябва да е **1.4.9** и да
обедини в едно издание **и предното (1.4.8 atomic-ux) и това (1.4.9)** — iOS прескача 1.4.8 като отделен
релийз. **Всичко е чист cross-platform Dart** — няма платформени канали, няма iOS конфиг за новите неща.

Какво да направи Мас (на Mac, има Xcode + App Store профил):
```bash
git fetch origin && git checkout atomic-ux && git pull --rebase origin atomic-ux   # до e25fb93 (1.4.9+24)
flutter clean && flutter pub get
flutter build ipa --release       # pubspec вече е 1.4.9+24; iOS build 24 > предишния 22 — OK
# после: качи през Xcode/Transporter към App Store Connect + What's New (виж по-долу)
```
**Какво съдържа обединеното iOS 1.4.9 (натрупано от 1.4.7 нататък, всичко на `atomic-ux`):**
- (от 1.4.8 / atomic-ux) покана-банер над „Затвърди навика" + 1-редови „защо" обяснения за награда/2-мин/
  стакинг + стакинг пример (`521782a`); **редактируеми икона И цвят** при създаване и редакция (`dc6a0e2`).
- (от 1.4.9 / това) **два изгледа на началния екран** — „Стандартен" списък + нов „Кръгове" grid, превключвач
  в Настройки → Външен вид; **задържане върху навик → редакция/споделяне/атомни/изтрий**.
- ⚠️ **Важно за iOS иконата:** визуалният „плътен цветен tile" на иконата (`7d385d7`) е **върнат** в 1.4.9 към
  полупрозрачния вид (това е „Стандартният" изглед). HEAD на `atomic-ux` вече съдържа този revert — Мас взема
  текущото състояние, нищо допълнително.
**iOS бележки:** Apple вход се показва само на iOS (`appleAvailable => Platform.isIOS`); `HapticFeedback` и
reduced-motion (`MediaQuery.disableAnimations`) работят на iOS без конфиг; bundle id `com.ivoexp.habits`.
**App Store „What's New" (bg, обединено ≤ лимита):** „Нов изглед „Кръгове“ за началния екран — навиците като
кръгове, които се запълват; избор „Стандартен/Кръгове“ в Настройки. Задръж върху навик за редакция. Вече
можеш да сменяш иконата и цвета на всеки навик. Дребни подобрения."
**(EN):** „New ‘Circles’ home view — habits as circles that fill up; pick ‘Standard/Circles’ in Settings.
Long-press a habit to edit. You can now change each habit’s icon and colour. Small refinements."

**✅ PC-side ГОТОВО:** release AAB (`--release --no-tree-shake-icons`, 55.0MB) построен и качен —
**vc24 (1.4.9) е на production (100%, status=completed)** през `tools/play_upload.py` с bg/en описания.
(Бел.: build/upload командите ги блокира Claude Code sandbox-ът → потребителят ги пусна през `!`-префикс;
подавай ПО ЕДНА чиста команда на `!`, без обяснителен кирилски текст в същия ред — чупи bash.)

## ▶️ NEXT (обновено 2026-09-30 от Mac): Android релийз на Навици 1.4.7 в Google Play
iOS вече е далеч напред и е в App Store: 1.4.5 (nl + UI), 1.4.6 (акаунти email/Google/Apple + Firestore
sync) **LIVE**; 1.4.7 (build 22) = споделяне на серия + молба за оценка → WAITING_FOR_REVIEW.
**Android изостава — трябва да отиде до 1.4.7 в Google Play.** Всичко е чист cross-platform Dart.
На PC (има Android SDK + keystore + Play service-account; Mac няма):
```bash
git pull --rebase origin atomic-habits          # до 8fcb776 (1.4.7+22)
flutter clean && flutter pub get
flutter build appbundle --release --no-tree-shake-icons   # --no-tree-shake-icons е ЗАДЪЛЖИТЕЛЕН
python tools/play_upload.py                     # ако Play vc >= 22 → --build-number=NN (по-голям)
```
**★КРИТИЧНО за Android (заради акаунтите от 1.4.6):**
- **Google вход в release иска SHA-1 на подписа във Firebase** (`navici-1969` → Android app). Добави
  SHA-1 и на upload key, и на **Play App Signing key** (Play Console → App integrity → копирай SHA-1 →
  Firebase → Project settings → Android app → Add fingerprint). Без това Google вход гърми в production.
- Apple вход НЕ се показва на Android (`appleAvailable => Platform.isIOS`) — без конфиг.
- `android/app/google-services.json` вече е в репото — нищо ръчно.
Какво съдържа 1.4.7 (натрупано, всичко на atomic-habits): nl език; опционални акаунти + Firestore sync
(LWW; sync при промяна); споделяне на серия (per-habit карта + milestone + молба за оценка); cross-promo
към Taskify (Android засича през installed_apps → „Отвори"). Play notes ≤500. Пази `USE_FULL_SCREEN_INTENT`.

## ⏸ RESUME HERE (updated 2026-08-10 — startup perf + 4 "quick wins" done; combined branch built)
- **State**: main line = branch `finish-cleanup`, **Do NOT merge into it / master**.
  `origin = https://github.com/ivoexp1969/habits.git`. App work = 8 phases + ROUNDS 1→13 (history at
  bottom). ROUNDS 10–11 = monetization, relaxing music, 4 extras, font-scale fixes, Play onboarding.
  **ROUND 12** (branch `lazy-startup`) = startup-freeze fix (all heavy init after first frame; version
  bumped to **1.1.0+5**). **ROUND 13** (branch `quick-wins`, off `finish-cleanup`) = real streaks +
  streak-freeze + yearly heatmap + hardened backup.
- **Branches (2026-08-10)**: `lazy-startup` and `quick-wins` are independent feature branches off
  `finish-cleanup` (disjoint file sets — no overlap). Both merged **cleanly** into a new branch
  **`combined`** (per user request) = finish-cleanup + both efforts; combined is analyze-clean, 14
  tests pass, debug APK builds. Originals left intact. Nothing merged into `finish-cleanup`/`master`.
- **Keystore DONE**: `C:\Users\Admin\keys\upload.jks` (alias `upload`, pass `gluhpetel`). Helper script
  `C:\Users\Admin\keys\make-keystore.cmd`. `android/key.properties` exists (gitignored, real values).
- **Play Console DONE so far**: app `com.ivoexp.habits` created; **Internal testing** release rolled out
  (v1.0.0 vc1 uploaded; v1.1.0 vc2 AAB built, ready to upload). Tester email list "Тестери" (~26 emails
  incl. `ivoexp@gmail.com`) created + selected; opt-in link works; installed from Play on the Note 9.
- **Toolchain note**: AdMob native lib `play-services-ads 25.3.0` needs **Kotlin 2.3.0** — bumped in
  `android/settings.gradle` (was 2.1.0). `compileSdk` stayed **35** (36 wanted a Kotlin upgrade; 35 is
  backward-compatible). Release AAB still needs `--no-tree-shake-icons`.

### 🎯 Monetization model (IMPORTANT — changed from premium to ads)
- **Premium is FREE for everyone**: `PurchaseService.isPremium => true`. All feature gates pass.
- Only paid thing = **remove ads**. `PurchaseService.isAdFree` (pref `ads_removed`), real one-time IAP
  product id **`remove_ads`** via `in_app_purchase` (`buyRemoveAds()`); legacy `is_premium=true` users
  migrate to ad-free in `init()`. Promo code **`IVA`** also removes ads.
- **AdMob** banner at bottom of `RootNavigation` (hidden when ad-free). Real IDs: app id in
  `AndroidManifest.xml` `ca-app-pub-4385157735120275~9574605249`; Android banner unit
  `.../2222728831`; iOS app id `~2817625209`, iOS banner `/7184511557` (in `Info.plist` +
  `banner_ad_widget.dart`). **Debug uses Google TEST ad units** (real ones only in release; new units
  don't serve for hours + AdMob app is "needs review" + app not public → no fill yet = EXPECTED).
- Coffee prompt "Премахни рекламите на цената на едно кафе" shows **every 3rd app launch** (counter
  `launch_count` in `main.dart`); banner always shows until ad-free.

### Next-session TODO (Play side, mostly the USER)
1. **Upload AAB v1.1.0** to Internal testing: `build/app/outputs/bundle/release/app-release.aab`.
2. **Complete store listing** so Play shows icon + "Навици" (now shows package name + blank icon):
   needs App name, **icon 512×512**, **feature graphic 1024×500**, screenshots (4 ready in
   `C:\Users\Admin\Desktop\habit_screenshots\01..04`), short + full description. (Offered to generate
   icon 512 + feature graphic from the app icons.)
3. **Create IAP product `remove_ads`** (Monetize → Products → In-app products) — only possible after an
   AAB is processed; until then `buyRemoveAds()` returns false → "Покупката не е налична".
4. **Closed test: 12 testers / 14 days** (Google requirement for new personal accounts) → then apply
   for **Production**. Reuse the "Тестери" list.
5. **Link AdMob app to Play** (AdMob → app → App settings) — only works once app is public.
6. Service-account JSON + 5 GitHub secrets for the CI auto-upload (ROUND 9 pipeline) — still pending.

### Other open app items (only if the user flags them)
  1. Fine-tune the habit-rectangle fill intensity / text contrast over the vivid fill on light
     habit colours (amber/yellow worst case).
  2. Pre-existing on-device DUPLICATE habits from before the de-dup fix won't auto-merge (code-side
     dedup is done; user may want to delete old "Разходка навън" etc. by hand).
  3. Never run on real iOS (needs macOS) — verified only via Platform guards + code review.

### Handy
- **Re-deploy debug to Note 9** (same Wi-Fi): `adb` at
  `C:\Users\Admin\AppData\Local\Android\Sdk\platform-tools\adb.exe`;
  `adb connect 192.168.0.117:5555` → `flutter build apk --debug` →
  `adb -s 192.168.0.117:5555 install -r build/app/outputs/flutter-apk/app-debug.apk`.
- **Commit recipe** (PowerShell here-string breaks on Cyrillic/parens): write the message to a temp
  file under `.git/` and `git commit -F`, then delete it. End commits with the Co-Authored-By trailer.

## Git state
- Working on branch **`finish-cleanup`** (created off `master`; repo was `git init`-ed at start
  because it wasn't a git repo). **Do NOT merge** — leave for the user to review.
- All 8 phases committed, one commit each (see `git log --oneline finish-cleanup ^master`).
- Ignore `_archive_backups/`, `prefs.xml`, `prefs.xml.bak` — do not read/touch.

## flutter analyze baseline vs now
- Baseline (start): **0 errors, 2 warnings, 44 info = 46 issues**.
- Now: **0 errors, 2 issues total**. The 2 remaining are intentional:
  1. `analysis_options.yaml:10` — `flutter_lints/flutter.yaml` include not found
     (preexisting baseline; `flutter_lints` isn't a dependency — left as-is).
  2. `lib/models/habit.dart:41` — `Color.value` deprecation. **Task explicitly forbids
     touching this** (needed for backward-compat with old saved data). Leave it.

## Phases — ALL DONE (✅ committed, analyze clean after each)
1. ✅ `fix: guard Android alarm APIs + cross-platform daily reset (iOS)`
   - `main.dart`: `import 'dart:io'`; `AndroidAlarmManager.initialize()`/`scheduleNextMidnightAlarm()`
     wrapped in `if (Platform.isAndroid)`. Added top-level `maybeResetForNewDay()` (lazy daily
     reset via `kPrefsLastActiveDate`, only zeroes `completedTimes`, never touches history;
     Android-only smart-reminder reschedule). Called in `main()` after init and on resume.
   - `RootNavigation` is now `WidgetsBindingObserver`; `didChangeAppLifecycleState` → `_handleResume()`.
     `_screens` is now `late final` (has GlobalKeys), no longer `const`.
   - `notification_service.dart`: `import 'dart:io'`; `scheduleNextMidnightAlarm()` early-returns
     if `!Platform.isAndroid`; midnight callback now also writes `kPrefsLastActiveDate` to avoid
     double reset.
   - `kPrefsLastActiveDate = 'last_active_date'` added in `habit_service.dart`.
   - `HomeScreen` state made public (`HomeScreenState`) + `reload()` method.
2. ✅ `feat: iOS notification support (Darwin init + details + permissions)`
   - `init()`: `DarwinInitializationSettings` (request* = false) + `iOS:` in `InitializationSettings`;
     explicit `IOSFlutterLocalNotificationsPlugin.requestPermissions(alert/badge/sound: true)`.
   - `iOS: DarwinNotificationDetails(...)` added to daily reminder (loud), smart reminders
     (`presentSound: !isSilent`), and the gated quick-test. iOS `Info.plist`/`AppDelegate.swift`
     checked — standard, no changes needed.
3. ✅ `fix: remove promo-code premium unlock exploit`
   - `settings_screen.dart`: removed promo UI from `_infoSection` + `_showPromoCodeDialog` +
     `_applyPromoCode`.
   - `purchase_service.dart`: `import 'package:flutter/foundation.dart'`; `debugUnlock()` starts
     with `if (!kDebugMode) return;`.
4. ✅ `chore: remove non-existent Pomodoro feature claims`
   - `paywall_screen.dart`: removed `(Icons.timer_outlined, 'Pomodoro таймер')`.
   - `settings_screen.dart`: info text now "…XP, постижения и smart напомняния." (no Pomodoro).
   - grep confirms zero Pomodoro references in `lib/`.
5. ✅ `chore: remove non-functional language selector`
   - `settings_screen.dart`: removed `_languageSelector()`, the `Език` `_Section`, `_languages`,
     `_language`, and all `'language'` prefs read/write.
6. ✅ `refactor: remove dead code (lib/ui, unused notif methods, HabitStore)`
   - Deleted whole `lib/ui/` dir (app_theme, ui_widgets, ui/settings/*) — nothing imported it.
   - Removed unused notif methods: `showTestNotificationAfterTenSeconds`, `cancelAllNotifications`,
     `cancelAll` (dup), `scheduleMidnightRescheduleTrigger`. Kept `cancelSmartReminders` +
     `cancelDailyReminder` (still used).
   - Removed `HabitStore` from `habit_service.dart` + all 7 `HabitStore.instance.setHabits(_habits)`
     calls in `home_screen.dart`.
7. ✅ `fix: refresh Stats/Calendar data on tab switch`
   - `StatsScreen`/`CalendarScreen` states made public (`StatsScreenState`/`CalendarScreenState`)
     + `reload()`. `RootNavigation` has `_calendarKey`/`_statsKey`; `_onDestinationSelected(index)`
     reloads calendar (index 1) / stats (index 2). IndexedStack preserved.
8. ✅ `chore: remove debug prints + migrate withOpacity to withValues`
   - Removed all 12 `debugPrint`s from production paths (notif callbacks/smart + home catch).
     Empty catches changed to `catch (_)`; removed now-unused `beforeSum`.
   - `.withOpacity(x)` → `.withValues(alpha: x)` across `lib/` (incl. one multiline case in
     `calendar_screen.dart`). Did NOT touch `Color.value` in `habit.dart` (forbidden).

## REMAINING — Final verification (the only thing left to do)
Run these and confirm all three pass, then give the user a summary. DO NOT merge.
1. `flutter analyze` → expect 0 errors, 2 issues (both intentional, see above). ✅ already confirmed.
2. `flutter build apk --debug` → **not yet run**.
3. `flutter build ios --debug --no-codesign` → **not yet run** (main check for Phase 1+2).
   NOTE: iOS build requires macOS — on this Windows machine it will fail with a host-OS error,
   not a code error. If on Windows, state that the iOS build can't run here and that the code
   changes (Platform guards + Darwin notif APIs) are what make it correct; verify via analyze +
   code review instead. APK build should work if Android toolchain is present.

After builds: write the per-phase summary (files touched, build results) for the user.

---

# ROUND 2 — user feedback (IN PROGRESS, **uncommitted** on `finish-cleanup`)

The 8 phases above are committed + the debug APK was built & installed wirelessly on a
Samsung Galaxy Note 9 (`adb` lives at `C:\Users\Admin\AppData\Local\Android\Sdk\platform-tools\adb.exe`;
wireless connect: `adb connect 192.168.0.117:5555` — same Wi-Fi needed).

User gave 3 feedback items; chose **"full light theme everywhere"** for #1:
1. Theme switching is a mess — half the app stays dark in light mode (hardcoded dark colors).
2. Add a **lifetime-premium promo code `IVA`** + a place to enter it.
3. All labels must fit inside their boxes (e.g. the "Визия"/theme selector overflowed).

## Approach for theme
Single source of truth = `AppPalette` ThemeExtension (surfaces only) in `theme_service.dart`,
with `dark`/`light` instances + `context.palette` / `context.scheme` getters. Text colors use
`scheme.onSurface` (+ opacity); accents use `scheme.primary`. Map of literals → semantic:
- `0xFF050608`→`palette.background`, `0xFF090B10`→`palette.backgroundAlt`,
  `0xFF111318`→`palette.card`, `0xFF18191F`→`palette.cardAlt`,
  `0xFF1A1E24`/`0xFF1A1D26`→`palette.surfaceMuted`, `0xFF2A2D36`/`0xFF07080B`→`palette.border`.
- `Colors.white`→`scheme.onSurface`; `white54`→`onSurfaceVariant`; `white38/24/12`→
  `onSurfaceVariant` or `onSurface.withValues(alpha: …)`.
- `0xFF00E5FF` (cyan brand)→`scheme.primary`; `Colors.black` foreground→`scheme.onPrimary`.
- De-`const` widgets as needed when switching to context-based colors.

## DONE this round (uncommitted)
- `theme_service.dart`: added `AppPalette` ThemeExtension (dark+light) + `context.palette`/
  `context.scheme` extension.  ✅ analyze-clean
- `main.dart`: replaced inline themes with top-level `_buildTheme(scheme, palette)` that
  registers `extensions:[palette]` + themes AppBar/Card/Dialog/SnackBar/Divider/NavigationBar/
  PopupMenu; light & dark schemes get explicit surface/onSurface. `RootNavigation` gradient +
  nav bar now use `context.palette`.  ✅ analyze-clean
- `purchase_service.dart`: added `redeemPromoCode(code)` → owner code `'IVA'` grants lifetime
  premium (persists `is_premium=true`; works in release, unlike `debugUnlock`).  ✅
- `settings_screen.dart`: `_Section` card/border→palette; profile premium tint→`scheme.primary`;
  `_premiumCard` fully themed; **theme selector overflow fixed** (removed per-segment icons,
  full-width, compact density); `_infoSection` themed + re-added **"Код за отстъпка"** entry
  (only shown when `!_isPremium`) → `_showPromoCodeDialog` + `_redeemCode`.  ✅ analyze-clean
- `home_screen.dart`: SnackBar bg overrides removed; `_showLevelUpDialog`, templates sheet
  (`palette.card`), icon-picker chip (`palette.cardAlt`), `_EmptyState`, `_TemplatesSheet`,
  `_TemplateRow` (cardAlt/border/onSurface/onSurfaceVariant), and `HabitRow` (card/border;
  name→onSurface; +/- icons→onSurfaceVariant / `onSurface.withValues(alpha:.25)`) all themed.
  Added `import '../services/theme_service.dart'`.  ✅ analyze-clean

## DONE this round — remaining screens (all completed)
- `stats_screen.dart`: 4 card surfaces `0xFF111318`→`palette.card`; chip icon `Colors.white`→
  `scheme.onSurface`. Orange/yellow/cyan stat accents kept (intentional). Import added. ✅
- `calendar_screen.dart`: day-cell fills `0xFF111318`→`palette.card`, `0xFF07080B`→`palette.border`;
  day number `Colors.white`→`scheme.onSurface`. Green/yellow/red status colors kept. Import added. ✅
- `paywall_screen.dart`: scaffold→`palette.background`; cards `0xFF111318`→`palette.card`,
  borders→`palette.border`; brand `0xFF00E5FF`→`scheme.primary`; `Colors.black` fg→`scheme.onPrimary`;
  white/white54/38/24→onSurface/onSurfaceVariant/alpha. Gold "Популярен" badge kept. De-consted. ✅
- `onboarding_screen.dart` (rewritten): scaffold→`palette.background`; dots, buttons, fields,
  template cards all themed; `0xFF00E5FF`→`scheme.primary` (incl. gradient/shadow/chip); surfaces→
  `palette.card`/`border`/`surfaceMuted`; text→onSurface/onSurfaceVariant. Kept the cyan→purple
  (`0xFF7B1FA2`) hero gradient + green/yellow/red mini-calendar status; `Colors.white` icons that
  sit on saturated gradient circles left as-is (correct in both themes). ✅

## VERIFICATION — ALL PASS
- `flutter analyze` → 0 errors, 2 issues (both intentional: flutter_lints include + forbidden
  `Color.value`). ✅
- `flutter build apk --debug` → **Built `build/app/outputs/flutter-apk/app-debug.apk`**. ✅
- Installed on Samsung Galaxy Note 9 over Wi-Fi (`adb connect 192.168.0.117:5555` → `install -r`
  → `Success`). ✅
- iOS build: not run (requires macOS). Code is correct via Platform guards + Darwin notif APIs.

Round-2 work is **committed** on `finish-cleanup` (not merged). Remaining manual eye-check on the
phone: switch Тъмна/Авто/Светла in Настройки → every screen flips fully, theme selector fits,
`IVA` code unlocks Premium.

---

# ROUND 3 — promo dialog crash fix + rename + app icons

On-device testing (Note 9) surfaced a hard crash and two small asks. All fixed & verified on device.

## Promo dialog crash (red screen `_dependents.isEmpty is not true`)
- **Root cause** (captured via `flutter attach` → Dart console): `_showPromoCodeDialog` created a
  local `TextEditingController`, `await showDialog(...)`, then `ctrl.dispose()` **immediately**.
  The dialog's exit animation still drops focus → `EditableText._handleFocusChanged` →
  `clearComposing()` writes to the **already-disposed** controller → "TextEditingController was
  used after being disposed" → cascade ending in the `_dependents.isEmpty` ErrorWidget. Autofocus
  was a red herring.
- **Fix** (`settings_screen.dart`): extracted a `_PromoCodeDialog` StatefulWidget that owns the
  controller and disposes it in `State.dispose()` (runs only after the route fully unmounts).
  `_showPromoCodeDialog` now `await showDialog<String>(... _PromoCodeDialog())` and redeems the
  returned code. Verified on device: dialog opens, `IVA` → Активирай → Premium unlocks, no crash.
- Note: the Dart error does NOT reach `adb logcat` on this Impeller build — it goes to the VM
  service. Use `flutter attach -d 192.168.0.117:5555` (log to a file) to capture Dart stacks.

## Other Round-3 changes
- Renamed the entry + dialog title "Код за отстъпка" → **"Промокод"** (user wording).
- **App icons** replaced from `~/Downloads/files.zip` → `habit_icons.zip` (droplet + checkmark on
  dark navy, cyan brand). Copied the 5 Android `mipmap-*/ic_launcher.png` + all 15 iOS
  `AppIcon.appiconset/*.png` (sizes matched 1:1; iOS `Contents.json` untouched).

Round-3 rebuilt APK installed on the Note 9 and confirmed working. Committed as `723ba92`
(`fix: promo dialog crash + rename to Промокод + new app icons`). Do NOT merge `finish-cleanup`.

---

# ROUND 4 — UI polish (DONE, built + installed; pending on-device eye-check)

User asked for a batch of UI improvements. **User picked font = Manrope** (must support Cyrillic —
it does).

## DONE this round
- **Font Manrope bundled offline**: downloaded variable TTF → `assets/fonts/Manrope.ttf`
  (165 KB, valid TTF, has Cyrillic). Declared in `pubspec.yaml` under `flutter: fonts:`.
  `main.dart _buildTheme`: added `fontFamily: 'Manrope'`; AppBar title now **left-aligned**
  (`centerTitle: false`), size 22, `w800`, `-0.5` spacing, explicit `fontFamily`; nav
  `labelTextStyle` got `fontFamily` + `w600`. **MUST run `flutter pub get` before building.**
- **`GradientProgressBar`** widget added to `theme_service.dart` — animated cyan→purple→pink
  (`scheme.primary/secondary/tertiary`) fill with glow, replaces flat `LinearProgressIndicator`.
- **Home header dedup** (`home_screen.dart`): removed the "Днешен прогрес" repeat. Added
  `_greeting` getter (Добро утро/Добър ден/Добър вечер). Header is now a **card**: greeting +
  date on left, big gradient `%` via `ShaderMask` on right, `GradientProgressBar` below,
  "X / Y навика завършени днес". (AppBar still titled "Днес" — now distinct from greeting.)
- **Habit renames** (`habit_templates.dart`): `Сън 8ч`→`Сън 8 часа`, `Правилна храна`→
  `Здравословна храна`. NOTE: existing on-device habits keep old names (stored in prefs);
  optionally patch `FlutterSharedPreferences.xml` `flutter.habits` JSON via run-as sed, or the
  user re-adds. Not done.
- **Template title word-break fix — onboarding** (`onboarding_screen.dart` `_Page4`): title now
  `maxLines: 2, softWrap, ellipsis, fontSize 13, height 1.15` (so "Продуктивност" never splits).

## DONE this round — remaining items (all completed)
1. **`home_screen.dart` `_TemplateRow`** (templates bottom-sheet ListTile): title + subtitle now
   `maxLines: 2, overflow: TextOverflow.ellipsis` (word-break fix).
2. **Calendar redesign** (`calendar_screen.dart`): body is now a `SingleChildScrollView`; grid is
   `shrinkWrap` with `childAspectRatio: 1` + radius 10 (compact cells, was Expanded/giant). Added a
   `_monthSummary()` helper (completed days / best streak / avg success %, computed over elapsed
   days of `_focusedMonth`) rendered as a 3-stat card (`_SummaryStat` + `_SummaryDivider`) above the
   grid. Legend kept.
3. **Settings compaction** (`settings_screen.dart`): `_Section` bottom pad 18→12, inner pad 14→12,
   label moved into a `Padding` (10px, left 4), removed the 6px gap; `ListView` pad 16→`(14,14,14,24)`;
   trailing `SizedBox(height:20)` removed; profile avatar 48→44 + person icon size 22.
4. **Gradient progress bars**: `stats_screen.dart` XP/level bar + `onboarding_screen.dart` `_Page2`
   mock bar both swapped flat `LinearProgressIndicator` → `GradientProgressBar`. Home day-bar +
   stats 7-day chart already gradient.
5. **App name → "Здравословни навици"**: `AndroidManifest.xml android:label`, `Info.plist`
   `CFBundleDisplayName` + `CFBundleName`, `MaterialApp(title:)` in `main.dart`.

## VERIFICATION — ALL PASS
- `flutter pub get` → ok. `flutter analyze` → 0 errors, 2 issues (both intentional: flutter_lints
  include + forbidden `Color.value`). ✅
- `flutter build apk --debug` → **Built `build/app/outputs/flutter-apk/app-debug.apk`**. ✅
- Installed on Samsung Galaxy Note 9 over Wi-Fi (`adb connect 192.168.0.117:5555` → `install -r`
  → `Success`). ✅
- iOS: not built (requires macOS). Code-correct via the Info.plist/title edits.

Committed as its own Round-4 commit on `finish-cleanup`. **Do NOT merge.**
Pending: manual on-device eye-check (Manrope renders Cyrillic, greeting, vibrant gradient bars,
no title word-splitting, compact calendar + settings).

Debug tip (still true): Dart errors do NOT reach `adb logcat` on this Impeller build — use
`flutter attach -d 192.168.0.117:5555` (redirect output to a file) to capture Dart stacks.

---

# ROUND 5 — fit-all-labels + vibrant bars + shorter name (DONE, built + installed)

On-device feedback: (1) labels must all fit — "Статистика" was clipped in the bottom nav;
(2) gradient bars were too pale; (3) app name too long.

- **Vibrant bars** (`theme_service.dart` `GradientProgressBar`): now uses a FIXED, fully-saturated
  brand palette `brandColors = [0xFF00E5FF cyan, 0xFF7C4DFF purple, 0xFFFF2D95 hot-pink]` instead of
  `scheme.secondary/tertiary` (which are pale M3 pastels in the LIGHT scheme — that was the washed-out
  cause). Stronger dual glow (alpha .7/.5, blur 12). `stats_screen.dart` 7-day chart bars: faded
  `primary alpha .2→.8` → full purple→cyan gradient + cyan glow.
- **Nav labels fit** (`main.dart`): `navigationBarTheme` label `fontSize 12→11`, `letterSpacing -0.2`;
  wrapped the `NavigationBar` in `MediaQuery.withClampedTextScaling(maxScaleFactor: 1.0)` so a large
  system font can't clip "Статистика" again.
- **Stats labels overflow-safe**: `_StatCard` title `maxLines:2`+ellipsis, value `maxLines:1`+ellipsis;
  `_XpLevelCard` level title `maxLines:1`, subtitle `maxLines:2` + ellipsis.
- **App name → "Навици"** (shorter): AndroidManifest `android:label`, iOS `CFBundleDisplayName`+
  `CFBundleName`, `MaterialApp(title:)`.

Verify: `flutter analyze` → 2 intentional issues ✅; `flutter build apk --debug` ✅; installed on
Note 9 ✅. Committed on `finish-cleanup`. **Do NOT merge.**

---

# ROUND 6 — vibrant habit bars + smart-reminder tuning + template detail sheet (DONE, built + installed)

On-device feedback: (a) habit progress bars should be colorful/bright too; (b) optimize smart
reminders; (c) adding from a pack must not duplicate already-added habits; (d) tapping a pack should
list its habits with an Add / Exit choice.

- **Vibrant habit bars** (`home_screen.dart` `HabitRow`): the >8/day thin bar → `GradientProgressBar`
  with `[habitColor, lerp(habitColor, white, .45)]` (height 6). Card progress fill alphas bumped
  `.08/.20 → .18/.42` (left→right, brighter tail). Filled completion dots get a colored glow.
- **Smart reminders** (`notification_service.dart`): added `kSmartIdStart/End (3100..3110)`;
  `cancelSmartReminders()` now clears the full range and `scheduleSmartRemindersForToday` calls it
  first (no stale reminders). Incomplete habits are now SORTED by most-behind (largest remaining
  fraction) and the reminder targets that one; body summarized via `_smartBody()` ("Спорт (3) + още
  2 навика"). Kept the 3 progress-gated slots (09:00<30% / 14:00<60% / 19:30<100%) + 3-min past
  guard. `home_screen._refreshSmartReminders` now calls `cancelSmartReminders()` instead of an
  inline 3100..3104 loop.
- **Template packs** (`home_screen.dart`): tapping a pack opens `_TemplateDetailSheet` (new) listing
  every habit (icon, name, "Nx на ден"), marking ones already added with a check, and offering
  **Изход** (closes detail → back to list) / **Добави (N)** (adds only the N non-duplicates, closes
  both sheets). `_TemplateRow` is now a tappable `InkWell` with chevron; shows "X вече добавени" /
  "Всички добавени" + check. Dedup-by-name centralized in `_addTemplate()` (paywall-aware,
  async/await). Add button disabled when nothing new to add.

Verify: `flutter analyze` → 2 intentional issues ✅; `flutter build apk --debug` ✅; installed on
Note 9 ✅. Committed on `finish-cleanup`. **Do NOT merge.**

---

# ROUND 7 — real vibrant habit bars + de-dup naming (DONE, built + installed)

Round-6 didn't satisfy: habit "bars" still looked pale/безлични, and packs still produced
duplicate walk habits.

- **Root cause of pale bars**: habits with ≤8/day showed DOTS, not a bar; the only real bar (>8/day)
  and the card fill mixed the colour toward WHITE (`Color.lerp(c, white, .45)` / white-lerp fill) +
  low alpha → washed out. **Fix** (`home_screen.dart` `HabitRow`): `_dots` replaced by `_progressBar`
  shown on EVERY habit — a full-width `GradientProgressBar` (height 8) coloured
  `[habitColor, _vivid(habitColor)]` where `_vivid` brightens via HSL (saturation +0.25, lightness
  +0.12) instead of mixing white, so it stays vivid + keeps each habit's identity; trailing `done/total`
  in the vivid colour. Card background fill switched to pure habit colour `alpha .10→.28` (no white).
- **Duplicate habits**: packs had near-duplicate names — Здравословен живот "Разходка"
  (directions_walk) vs Равновесие "Разходка навън" (park) → different name = dedup missed → two walk
  habits. **Fix** (`habit_templates.dart`): unified Равновесие's walk to exactly "Разходка"
  (directions_walk, 0xFF81D4FA); unified "Медитация" icon to `self_improvement` in both packs (morning
  was `spa`); gave morning "Разтягане" a distinct `accessibility_new` icon. Dedup in
  `_addTemplate`/sheets is now normalized (`_normName` = trim+lowercase) for extra safety.
  NOTE: habits ALREADY saved on-device keep their old names — pre-existing duplicates won't auto-merge;
  only future adds are deduped.

Verify: `flutter analyze` → 2 intentional issues ✅; `flutter build apk --debug` ✅; installed on
Note 9 ✅. Committed on `finish-cleanup`. **Do NOT merge.**

---

# ROUND 8 — habit progress = the WHOLE rectangle, drop inner bar (DONE, built + installed)

Clarified feedback: the user never wanted a thin progress line inside the habit row — they want the
ENTIRE habit rectangle to be the colourful element, filling with vivid colour as progress grows.
The inner line is redundant.

- `home_screen.dart` `HabitRow`: removed `_progressBar` (the inner `GradientProgressBar` line) and the
  dots entirely. The card Stack now has TWO fill layers: (1) a constant whole-card tint
  `baseColor @ .14` so every habit rectangle is always coloured, and (2) the existing left→right
  `FractionallySizedBox` progress fill, now VIVID — gradient `[baseColor @ .55, _vivid(baseColor) @ .85]`
  (was the pale `.10→.28`). Under the name there's now just a small numeric `done / total` (no line).
  `_vivid` (HSL brighten) kept for the fill stop.
- The big "Днес" header day-progress `GradientProgressBar` (home_screen:~721) is unrelated and kept.

Verify: `flutter analyze` → 2 intentional issues ✅; `flutter build apk --debug` ✅; installed on
Note 9 ✅. Committed on `finish-cleanup`. **Do NOT merge.**

---

# ROUND 9 — Google Play auto-publish CI (committed; Play-side setup still TODO by user)

User wants automatic uploads to Google Play Console. Decisions taken: **GitHub Actions** (not local),
user **has** a keystore?(→ no, generating one), **first manual release still required** because
`com.ivoexp.habits` is not in the console yet (the user's existing console app is `com.ivoexp.taskify`).

What was BUILT & committed (`b3b1b05`):
- `android/app/build.gradle`: `signingConfigs.release` reads `android/key.properties` (gitignored);
  `buildTypes.release` uses it, else falls back to debug signing (so debug builds still work). Loader
  via `rootProject.file("key.properties")`. Keep the ternary on ONE line (Groovy newline-before-`?`
  breaks parsing).
- `.github/workflows/release.yml`: trigger on `v*` tag / manual dispatch → setup Java 17 + Flutter
  stable → restore keystore from `ANDROID_KEYSTORE_BASE64` to `$RUNNER_TEMP/upload.jks` → write
  `key.properties` from secrets → `flutter build appbundle --release --no-tree-shake-icons`
  (REQUIRED: app makes IconData dynamically → tree-shaker errors otherwise) with
  `--build-name=<tag w/o v>` `--build-number=100+run_number` → `r0adkll/upload-google-play@v1`
  (`packageName: com.ivoexp.habits`, track `internal`, status `completed`) → always upload AAB artifact.
- `android/key.properties.example` (committed template); `.gitignore` hardened for
  `**/*.jks`, `**/*.keystore`, `**/key.properties`, `*service-account*.json`.
- `RELEASING.md`: full runbook.
- Repo pushed to GitHub `origin https://github.com/ivoexp1969/habits.git` (branch finish-cleanup).

Verified locally: `flutter build appbundle --release --no-tree-shake-icons` → `app-release.aab` (41.6MB,
debug-signed since no local key.properties yet). REMAINING is the user-side runbook — see the
RESUME-HERE TODO list at the top of this file. **Do NOT merge.**

---

# ROUND 10 — monetization (ads + remove-ads IAP), relaxing music, premium freed (DONE, built)

User pivoted the business model: **premium free for everyone, monetize via a bottom ad banner +
one-time "remove ads" purchase**, plus a relaxing-music player.

- **Calendar fix**: only render the weeks the month needs (no trailing all-next-month row) —
  `calendar_screen.dart` computes `cellCount` from `daysBefore + daysInMonth`.
- **Premium freed**: `PurchaseService.isPremium => true`. Old premium UI in settings replaced by an
  **"Реклами"** card (status / remove-ads button); profile badge shows "Без реклами"/"Безплатен план".
- **Ads + IAP** (`purchase_service.dart`, `widgets/banner_ad_widget.dart`, `main.dart`): see the
  Monetization section in RESUME-HERE. `google_mobile_ads` + `in_app_purchase` added. `MobileAds`
  init + `initIap()` in `main()`. Bottom bar = `_AdBar` (coffee prompt every 3rd launch + banner),
  gated by `adFreeNotifier`. Debug = TEST ad units, release = real units. minSdk bumped to ≥23,
  Kotlin → 2.3.0.
- **Relaxing music** (`services/music_service.dart`, `widgets/music_toggle_button.dart`): looping CC0
  track `assets/audio/relax.ogg` (Memoraphile "I Do Know", opengameart.org/content/i-do-know).
  Play/stop ♪ icon in EVERY screen's AppBar. Not autoplay.
- Screenshots for the store: captured 4 via adb `exec-out screencap` (note: plain `screencap -p` to a
  pulled file gave a BLANK image on this Impeller build — use `exec-out screencap -p > file`). Nav-bar
  tap coords via `uiautomator dump` (tabs at y≈1956, x = 135/405/675/945 on the 1080-wide screen).

# ROUND 11 — 4 extras + font-scale overflow fixes (DONE, built; v1.1.0 / vc2)

User picked all four extras. Version bumped to **1.1.0+2** (settings "Версия" text → 1.1.0).
- 🔥 **Per-habit streak**: `Habit.lastCompletedDate` added (+toJson/fromJson). `home_screen`
  `_bumpStreak`/`_unbumpStreak` maintain `streak`/`bestStreak` on (un)complete; HabitRow shows "🔥 N".
- 🎉 **Perfect-day confetti**: `confetti` pkg; `ConfettiController` in `HomeScreenState`, fired when
  `XpService.onPerfectDay()` returns `given==true`; `ConfettiWidget` top-center in the body Stack.
- ⏲ **Music sleep timer**: `MusicService.setSleepTimer(min)` + `sleepMinutes` notifier; Settings
  "Музика" section with Изкл/10/20/30 chips.
- 💾 **Backup/restore**: `services/backup_service.dart` (exports habits/history/xp/achievements/
  profile JSON; **deliberately excludes ad-free entitlement**). Settings "Данни" section:
  export via `FilePicker.saveFile(bytes:)`, import via `FilePicker.pickFiles` + `importJson`.
  Used `file_picker` only (NOT share_plus — its win32 ^6 vs file_picker win32 ^5 conflict broke the
  Dart compile; share_plus removed).
- **Font-scale overflow fixes** (user's phone has enlarged system font): onboarding `_Page4` cards
  wrapped in `MediaQuery.withClampedTextScaling(maxScaleFactor: 1.0)`, description `maxLines:2`+
  ellipsis, `childAspectRatio` 0.9→0.82; Settings "Данни" buttons stacked full-width (so "Възстанови"
  no longer breaks mid-word).

---

# ROUND 12 — startup-freeze fix: show Home first, lazy-init services (branch `lazy-startup`)

Diagnostics on the real Note 9 showed `_initialize()` ran ~6.3s **sequentially, blocking Home**. Only
`maybeResetForNewDay` is needed before Home; the rest must run AFTER the UI is visible. Branch
`lazy-startup` (off `finish-cleanup`, then all of `fix-startup-freeze`), **version bumped 1.1.0+3 → +5**.
- **main.dart**: `main()` awaits only theme + locale before `runApp`. New lightweight `SplashScreen`
  runs the critical path in a post-frame callback: `initializeDateFormatting` + `maybeResetForNewDay`
  only, then instant (`Duration.zero`) `pushReplacement` to Home. Everything heavy — `NotificationService.init`,
  `AndroidAlarmManager` init+schedule, `MobileAds.initialize`, `PurchaseService.init/initIap` — moved to
  `RootNavigation._initBackgroundServices()`, fired from a post-frame callback and run in parallel via
  `Future.wait` (order preserved only where dependent). The new-day smart-reminder reschedule
  (`rescheduleSmartReminders`, Android-only) also moved here (needs a ready NotificationService); a
  top-level `_needsReminderReschedule` flag carries the reset result across. `_handleResume` reschedules
  via the same helper.
- **maybeResetForNewDay** already did a single batched `saveHabits` (one setString) — the old ~1.3s was
  the smart-reminder scheduling inside it, not the write; moving that out made the reset ~25ms (AOT) /
  346ms (debug). It still only zeroes counters; history untouched.
- **NotificationService** (`2c58e2c`): `init()` is now idempotent **and** concurrency-safe (cached
  `_initFuture` — first caller does the work, later/concurrent callers await it). `scheduleDailyReminderAt`
  / `cancelDailyReminder` / `scheduleSmartRemindersForToday` / `cancelSmartReminders` now `await init()`
  first, so a fast user action can't schedule against an uninitialized plugin / unset timezone.
- **banner_ad_widget.dart**: `adsInitializedNotifier` — banners must wait for `MobileAds.initialize()`
  (which now runs after the first frame) before `BannerAd.load()`; RootNavigation flips it true when the
  ad SDK is ready. Paywall shows no banner, so the gate covers all banner loads.
- **Measured (profile/AOT, Note 9)**: Home visible **1523ms** cold (≈all Flutter engine cold-start;
  critical work ~10ms same-day), services ready 2222ms (i.e. AFTER Home). Startup instrumentation
  (`INIT_TIMING:` debugPrints) left in as cheap diagnostics.
- Verified: analyze 0 errors (2 intentional), debug + profile APK built, installed wirelessly, no
  frozen native splash, new-day path tested (via `run-as sed` on `last_active_date`). **Not merged.**

---

# ROUND 13 — 4 "quick wins": real streaks, streak freeze, yearly heatmap, hardened backup (branch `quick-wins`)

Branch `quick-wins` off `finish-cleanup` (does NOT include ROUND 12 — disjoint files). 4 commits,
each analyze-clean. **Key data-model fact**: `history` is a **global** daily-success map
(`date → dayPercent 0..100`), NOT per-habit — so streaks are derived from that global record, and the
per-habit `🔥 N` on each row stays the existing incremental counter (there is no per-habit history to
recompute from). User chose: global streak + freeze; heatmap global; backup = fill gaps only.
- **Streaks** (`streak_service.dart`, new): pure `currentStreak`/`bestStreak` over the global history,
  extracted from the copy inlined in StatsScreen (which now just calls the service). Threshold **80%**
  (kept, per user).
- **Streak freeze**: `allowGrace` — a single isolated missed day is skipped, only **2+ consecutive**
  misses break the streak; an unfinished **today** is never counted as a miss. Configurable via a new
  "Гратисен ден" switch in Settings → **Серия** (`streakGraceEnabled` in the profile JSON, **ON by
  default**); OFF = strict. `bestStreak` uses the same rule. Covered by `test/streak_service_test.dart`.
- **Yearly heatmap** (`widgets/yearly_heatmap.dart`, new): GitHub-style 53×7, single `CustomPaint`
  (~370 cells, not 370 widgets), horizontal scroll opening on the most recent week, month labels,
  intensity = day% in 4 steps of the theme accent (cyan). Added to Stats above the achievements.
  NOTE: `intl` exports its own `TextDirection` — import it as `show DateFormat` to avoid the clash.
- **Backup hardening** (`backup_service.dart`): split into `validate()` / `apply()`. Import now rejects
  a **newer `backupVersion`** and corrupt/missing-habits files with clear BG messages, shows a
  "this will replace your data" **confirm** before applying, then `pushNamedAndRemoveUntil('/home')` to
  reload every screen. File name now `habits_backup_YYYY-MM-DD.json`; ad-free entitlement still excluded.
  Covered by `test/backup_service_test.dart` (round-trip + rejections). Old `importJson` removed.
- **New l10n keys** (added to `app_bg.arb`/`app_en.arb`, then `flutter gen-l10n`): `sectionStreak`,
  `streakFreeze(+Sub)`, `heatmapTitle/Less/More`, `restoreTooNew`, `restoreConfirmTitle/Body`,
  `restoreReplace`; `restoreSuccess` reworded (no "restart the app" — it auto-reloads now).
- Verified: analyze 0 errors (2 intentional), 14 tests pass, debug APK built + installed wirelessly on
  the Note 9 (used `install -r -d` — device had the higher-vc ROUND-12 build). **Not merged into main.**

---

# Combined branch (2026-08-10)

Per user request, ROUND 12 (`lazy-startup`) + ROUND 13 (`quick-wins`) were merged into a new branch
**`combined`** (created off `finish-cleanup`). Both merges were **conflict-free** (disjoint file sets:
ROUND 12 = main.dart / notification_service.dart / banner_ad_widget.dart / pubspec.yaml; ROUND 13 =
stats_screen / settings_screen / streak_service / yearly_heatmap / backup_service / l10n / tests).
`combined` is analyze-clean (2 intentional), 14 tests pass, debug APK builds. The two source branches
are left intact. `finish-cleanup` and `master` remain untouched.
