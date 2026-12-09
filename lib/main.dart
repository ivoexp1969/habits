import 'dart:async';
import 'dart:io';
import 'dart:math';

import 'package:android_alarm_manager_plus/android_alarm_manager_plus.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_app_check/firebase_app_check.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'l10n/app_localizations.dart';
import 'screens/calendar_screen.dart';
import 'screens/home_screen.dart';
import 'screens/onboarding_screen.dart';
import 'screens/settings_screen.dart';
import 'screens/stats_screen.dart';
import 'screens/paywall_screen.dart';
import 'services/ad_consent_service.dart';
import 'services/analytics_service.dart';
import 'services/ui_tick.dart';
import 'services/diag_log.dart';
import 'services/app_clock.dart';
import 'services/habit_service.dart';
import 'services/progress_migration.dart';
import 'services/progress_repository.dart';
import 'services/cloud/sync_controller.dart';
import 'services/progress_service.dart';
import 'services/notification_service.dart';
import 'services/purchase_service.dart';
import 'services/review_prompt_service.dart';
import 'services/theme_service.dart';
import 'services/interstitial_ad_service.dart';
import 'widgets/banner_ad_widget.dart';
import 'widgets/whats_new_dialog.dart';
import 'services/referral_service.dart';

/// Whether to show the "remove ads for a coffee" prompt above the banner this
/// session (set once at startup — every 3rd launch). The banner is independent.
bool _showRemoveAdsPrompt = false;

/// Set by [SplashScreen] when a new-day reset ran, so the post-Home background
/// init knows to reschedule today's smart reminders. That reschedule needs a
/// ready NotificationService, which now inits AFTER the first frame — so the
/// reschedule is deferred with it, off the critical path.
bool _needsReminderReschedule = false;

/// Wall-clock stopwatch from app start, used only to log startup timing
/// (HOME_VISIBLE / SERVICES_READY). Cheap; harmless to leave in.
final Stopwatch _startupSw = Stopwatch();

Future<void> main() async {
  _startupSw.start();
  WidgetsFlutterBinding.ensureInitialized();
  // Firebase powers OPTIONAL accounts (cloud backup + sync). Reads the native
  // config (google-services.json / GoogleService-Info.plist) — no options file
  // needed. Wrapped so a failure never blocks startup; the app works signed-out.
  try {
    await Firebase.initializeApp();
    // data-model-v2 ЕТАП 2: App Check. Real attestation in release (App Attest on
    // iOS, Play Integrity on Android), the debug provider on a simulator/emulator
    // or debug build. Console enforcement stays in MONITORING-only mode until the
    // new build reaches most users, so this never locks out the current app.
    await FirebaseAppCheck.instance.activate(
      appleProvider:
          kDebugMode ? AppleProvider.debug : AppleProvider.appAttest,
      androidProvider:
          kDebugMode ? AndroidProvider.debug : AndroidProvider.playIntegrity,
    );
  } catch (_) {/* accounts optional — continue offline */}
  // Draw first, work later: only the theme + language are loaded before the
  // first frame — they decide how the very first screen looks. The daily reset
  // runs on the (now tiny) critical path in SplashScreen; everything else heavy
  // (notifications, timezone DB, AlarmManager, ads, IAP) runs AFTER Home's
  // first frame in RootNavigation, so the UI is never blocked by startup work.
  // Both read SharedPreferences — run them together, not one after the other.
  await Future.wait([
    loadThemePreference(),
    loadLocalePreference(),
    loadViewModePreference(),
  ]);
  runApp(const HabitApp());
}

/// (Android only) reschedule today's smart reminders. Split off the startup
/// path so the fast critical work can stay on the critical
/// path while this slower work (11 cancels + up to 3 schedules — the ~1.3s
/// that used to live inside the reset) runs after Home is visible. Requires
/// NotificationService().init() to have completed. iOS reschedules reminders
/// on open / habit increment, so this is a no-op there.
Future<void> rescheduleSmartReminders() async {
  if (!Platform.isAndroid) return;
  // scheduleSmartRemindersForToday() clears the whole range first, so an
  // explicit cancel here would be redundant.
  final habits = await HabitService.loadHabits();
  await NotificationService().scheduleSmartRemindersForToday(habits);
}

ThemeData _buildTheme(ColorScheme scheme, AppPalette palette) {
  return ThemeData(
    useMaterial3: true,
    brightness: scheme.brightness,
    colorScheme: scheme,
    fontFamily: 'Manrope',
    scaffoldBackgroundColor: palette.background,
    extensions: [palette],
    appBarTheme: AppBarTheme(
      backgroundColor: Colors.transparent,
      elevation: 0,
      centerTitle: false,
      foregroundColor: scheme.onSurface,
      titleTextStyle: TextStyle(
        fontFamily: 'Manrope',
        color: scheme.onSurface,
        fontSize: 22,
        fontWeight: FontWeight.w800,
        letterSpacing: -0.5,
      ),
    ),
    cardTheme: CardThemeData(
      color: palette.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
    ),
    dialogTheme: DialogThemeData(
      backgroundColor: palette.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: palette.surfaceMuted,
      contentTextStyle: TextStyle(color: scheme.onSurface),
      behavior: SnackBarBehavior.floating,
    ),
    dividerTheme: DividerThemeData(
      color: palette.border,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: palette.backgroundAlt,
      indicatorColor: scheme.primary.withValues(alpha: 0.22),
      labelTextStyle: WidgetStateProperty.resolveWith(
        (states) => TextStyle(
          fontFamily: 'Manrope',
          fontSize: 11,
          letterSpacing: -0.2,
          fontWeight: FontWeight.w600,
          color: states.contains(WidgetState.selected)
              ? scheme.onSurface
              : scheme.onSurfaceVariant,
        ),
      ),
    ),
    popupMenuTheme: PopupMenuThemeData(
      color: palette.card,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
  );
}

class HabitApp extends StatelessWidget {
  const HabitApp({super.key});

  @override
  Widget build(BuildContext context) {
    final darkScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF00E5FF),
      brightness: Brightness.dark,
    ).copyWith(
      primary: const Color(0xFF00E5FF),
      onPrimary: Colors.black,
      secondary: const Color(0xFF7C4DFF),
      onSecondary: Colors.white,
      tertiary: const Color(0xFFFF4081),
      onTertiary: Colors.white,
      surface: const Color(0xFF111318),
      onSurface: Colors.white,
      // Neutral tint — спира M3 от cyan-оцветяване на диалози и контейнери
      surfaceTint: const Color(0xFF050608),
    );

    final lightScheme = ColorScheme.fromSeed(
      seedColor: const Color(0xFF0097A7),
      brightness: Brightness.light,
    ).copyWith(
      surface: const Color(0xFFFFFFFF),
      onSurface: const Color(0xFF14171C),
      surfaceTint: Colors.transparent,
    );

    final darkTheme = _buildTheme(darkScheme, AppPalette.dark);
    final lightTheme = _buildTheme(lightScheme, AppPalette.light);

    return ValueListenableBuilder<ThemeMode>(
      valueListenable: themeNotifier,
      builder: (_, mode, __) => ValueListenableBuilder<Locale>(
        valueListenable: localeNotifier,
        builder: (_, locale, ___) => MaterialApp(
          title: 'Навици',
          debugShowCheckedModeBanner: false,
          themeMode: mode,
          theme: lightTheme,
          darkTheme: darkTheme,
          locale: locale,
          localizationsDelegates: const [
            AppLocalizations.delegate,
            GlobalMaterialLocalizations.delegate,
            GlobalWidgetsLocalizations.delegate,
            GlobalCupertinoLocalizations.delegate,
          ],
          supportedLocales: AppLocalizations.supportedLocales,
          routes: {'/home': (_) => const RootNavigation()},
          home: const SplashScreen(),
        ),
      ),
    );
  }
}

/// Lightweight Flutter splash shown immediately after the first frame. It runs
/// ALL the heavy startup work in a post-frame callback (so the native splash is
/// never frozen), then replaces itself with onboarding or the main app. The
/// business logic below is unchanged from the old `main()` — only WHEN it runs
/// moved (from before `runApp` to after the first frame).
class SplashScreen extends StatefulWidget {
  const SplashScreen({super.key});

  @override
  State<SplashScreen> createState() => _SplashScreenState();
}

class _SplashScreenState extends State<SplashScreen> {
  @override
  void initState() {
    super.initState();
    // Defer heavy init until AFTER this splash's first frame is painted, so the
    // user sees this lightweight Flutter screen instead of a frozen native one.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (kDebugMode) debugPrint('INIT_TIMING: SPLASH_VISIBLE = ${_startupSw.elapsedMilliseconds}ms');
      _initialize();
    });
  }

  /// Critical path only — awaits the bare minimum needed for a correct Home,
  /// then navigates. Everything heavy (notifications, alarms, ads, IAP) is
  /// kicked off AFTER Home's first frame by RootNavigation, not here.
  Future<void> _initialize() async {
    // Needed so DateFormat renders localized dates on Home/Calendar. Init ONLY
    // the active locale (not every locale) — much cheaper on the critical path.
    // A language switch lazily inits the other locale where it's used.
    await initializeDateFormatting(localeNotifier.value.languageCode);
    // data-model-v2: run the one-time progress migration on the critical path so
    // the by-date map is ready before Home's first frame. No daily reset — a new
    // day simply has no map entry yet, so there is nothing to zero.
    final prefs = await SharedPreferences.getInstance();
    await ProgressMigration.runIfNeeded(
        prefs, LocalProgressRepository.instance, AppClock.now());
    _needsReminderReschedule = false;

    final onboarded = prefs.getBool(kPrefsOnboarded) ?? false;
    // The "remove ads for a coffee" prompt pops up (as a SnackBar) roughly once
    // every 2–3 launches — often enough to remind, rare enough not to nag. Each
    // time it fires we schedule the next target a random 2–3 launches ahead.
    // The banner itself always shows (until ad-free).
    // Pro: стар потребител ли е (неограничени навици) — ПРЕДИ брояча по-долу.
    await PurchaseService.decideGrandfather(prefs,
        habitsKey: kPrefsHabits, onboardedKey: kPrefsOnboarded);
    final launchCount = (prefs.getInt('launch_count') ?? 0) + 1;
    await prefs.setInt('launch_count', launchCount);
    final coffeePromptAt = prefs.getInt('coffee_prompt_at') ?? 2;
    if (launchCount >= coffeePromptAt) {
      _showRemoveAdsPrompt = true;
      await prefs.setInt(
          'coffee_prompt_at', launchCount + 2 + Random().nextInt(2));
    }

    if (kDebugMode) debugPrint('INIT_TIMING: CRITICAL_DONE = ${_startupSw.elapsedMilliseconds}ms');
    if (!mounted) return;
    // Instant (no slide/fade) so the splash→Home swap doesn't add a transition
    // delay on top of an already-minimal critical path.
    Navigator.of(context).pushReplacement(
      PageRouteBuilder(
        transitionDuration: Duration.zero,
        pageBuilder: (_, __, ___) =>
            onboarded ? const RootNavigation() : const OnboardingScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final scheme = Theme.of(context).colorScheme;
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [palette.background, palette.backgroundAlt],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 96,
                height: 96,
                decoration: BoxDecoration(
                  color: palette.card,
                  borderRadius: BorderRadius.circular(24),
                ),
                child: Icon(
                  Icons.check_circle_outline,
                  size: 52,
                  color: scheme.primary,
                ),
              ),
              const SizedBox(height: 28),
              SizedBox(
                width: 26,
                height: 26,
                child: CircularProgressIndicator(
                  strokeWidth: 2.6,
                  valueColor: AlwaysStoppedAnimation<Color>(scheme.primary),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class RootNavigation extends StatefulWidget {
  const RootNavigation({super.key});

  @override
  State<RootNavigation> createState() => _RootNavigationState();
}

class _RootNavigationState extends State<RootNavigation>
    with WidgetsBindingObserver {
  int _selectedIndex = 0;
  // Which tabs have been shown at least once. Only Home is built on the first
  // frame; Calendar/Stats/Settings are built lazily when first opened (and then
  // kept alive by the IndexedStack). This keeps the first Home frame cheap —
  // building all four tabs up front was the bulk of the splash→Home delay.
  final Set<int> _built = {0};

  // Fires at the next local midnight while the app is alive, so a day that
  // rolls over WITHOUT a background→foreground transition (app left in the
  // foreground across 00:00 — common for the bedtime "Сън" check-in) still
  // zeroes today's counters and refreshes the UI + widget. iOS has no native
  // midnight job; this is the cross-platform safety net. Rescheduled on every
  // resume (a suspended Timer never fires) and cancelled in dispose.
  Timer? _midnightTimer;
  // The calendar day the three screens were last loaded for. Lets a resume
  // detect a new day (the by-date map simply has no entry yet for the new day)
  // when the in-memory UI still shows yesterday.
  String _lastUiDay = dateKeyFromDate(AppClock.now());

  final GlobalKey<HomeScreenState> _homeKey = GlobalKey<HomeScreenState>();
  final GlobalKey<CalendarScreenState> _calendarKey =
      GlobalKey<CalendarScreenState>();
  final GlobalKey<StatsScreenState> _statsKey = GlobalKey<StatsScreenState>();

  late final List<Widget> _screens = [
    HomeScreen(key: _homeKey),
    CalendarScreen(key: _calendarKey),
    StatsScreen(key: _statsKey),
    const SettingsScreen(),
  ];

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _scheduleMidnightReset();
    // Облачен download (напр. след вход) → презареди екраните, за да се видят
    // синхронизираните навици + прогрес (цял период + днес) без рестарт.
    screenReloadTick.addListener(_onCloudSynced);
    ReferralService.instance.pendingRewardDays.addListener(_onReferralReward);
    // Show Home first, init services after. This fires once the first frame is
    // on screen, so notifications/alarms/ads/IAP never block the UI appearing.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (kDebugMode) debugPrint('INIT_TIMING: HOME_VISIBLE = ${_startupSw.elapsedMilliseconds}ms');
      _initBackgroundServices();
      // One-shot "What's new" announcement after an update (no-op otherwise).
      WhatsNewDialog.maybeShow(context);
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _midnightTimer?.cancel();
    screenReloadTick.removeListener(_onCloudSynced);
    ReferralService.instance.pendingRewardDays
        .removeListener(_onReferralReward);
    super.dispose();
  }

  /// „Покани приятел": приятел използва кода → съобщение с наградата.
  void _onReferralReward() {
    final days = ReferralService.instance.pendingRewardDays.value;
    if (days <= 0 || !mounted) return;
    ReferralService.instance.pendingRewardDays.value = 0;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      duration: const Duration(seconds: 5),
      content: Text(AppLocalizations.of(context).inviteReward(days)),
    ));
  }

  /// (Re)arms [_midnightTimer] for the next local midnight (+5s cushion so the
  /// clock is firmly on the new day). On fire it runs the new-day rollover and
  /// re-arms itself for the following midnight.
  void _scheduleMidnightReset() {
    _midnightTimer?.cancel();
    final now = AppClock.now();
    final nextMidnight = nextLocalMidnight(now);
    _midnightTimer = Timer(nextMidnight.difference(now), () async {
      await _refreshForToday(force: true);
      _scheduleMidnightReset();
    });
  }

  /// data-model-v2: on a day change (midnight timer, or resume onto a new day)
  /// there is NO data reset — a new day simply has no map entry. We just drop the
  /// in-memory streak cache (so streaks recompute for the new "today") and reload
  /// the three screens, which re-read the map and re-push the widget. [force]
  /// reloads regardless — used by the midnight timer firing exactly on the boundary.
  Future<void> _refreshForToday({required bool force}) async {
    final today = dateKeyFromDate(AppClock.now());
    if (!mounted) return;
    if (force || today != _lastUiDay) {
      _lastUiDay = today;
      StreakCache.instance.invalidate();
      _homeKey.currentState?.reload();
      _calendarKey.currentState?.reload();
      _statsKey.currentState?.reload();
      // Reschedule today's reminders (Android-only; no-op on iOS).
      unawaited(rescheduleSmartReminders());
    }
  }

  /// Fired via screenReloadTick — on this branch cloud sync is off, so the only
  /// bumpers are the diagnostics screen (the debug clock-offset buttons + "fix
  /// today"). Re-arm the midnight timer (the offset may have moved the next
  /// midnight) and reload the three screens so they recompute for the new day.
  void _onCloudSynced() {
    if (!mounted) return;
    _scheduleMidnightReset();
    _homeKey.currentState?.reload();
    _calendarKey.currentState?.reload();
    _statsKey.currentState?.reload();
  }

  /// Fire-and-forget init of everything that isn't needed to render Home. Runs
  /// after the first frame; the three groups are independent so they run in
  /// parallel. Order WITHIN a group is preserved where there's a dependency
  /// (alarm scheduling needs AlarmManager init; the reminder reschedule needs
  /// NotificationService init).
  Future<void> _initBackgroundServices() async {
    // data-model-v2 ЕТАП 2: start cloud sync INDEPENDENTLY of the other background
    // services — it must NOT sit behind NotificationService.init (which blocks on
    // the first-run iOS notification-permission prompt) or MobileAds.initialize
    // (seconds on a cold network). Fired unawaited right after the first frame;
    // Firebase.initializeApp already ran in main() before runApp.
    unawaited(_startCloudSync());
    final tasks = <Future<void>>[
      () async {
        await NotificationService().init();
        // On a new day, reschedule today's smart reminders (needs a ready
        // NotificationService, so it runs here after init, off the critical path).
        if (_needsReminderReschedule) {
          _needsReminderReschedule = false;
          await rescheduleSmartReminders();
        }
      }(),
      if (Platform.isAndroid)
        () async {
          await AndroidAlarmManager.initialize();
          await scheduleNextMidnightAlarm();
        }(),
      if (Platform.isAndroid || Platform.isIOS)
        () async {
          // GDPR: UMP съгласие ПРЕДИ MobileAds.initialize() и преди всяка
          // реклама. Без разрешение от UMP рекламите не се зареждат изобщо.
          await AdConsentService.instance.gather();
          if (AdConsentService.instance.canRequestAds) {
            await MobileAds.instance.initialize();
            // Let banners load now that the SDK is ready (see BannerAdWidget).
            adsInitializedNotifier.value = true;
          }
          unawaited(PurchaseService.instance.initIap());
        }(),
      // Privacy-first analytics: init off the critical path. app_open is then
      // collected automatically by the SDK; ad signals stay denied by default.
      AnalyticsService.instance.init(),
      // Reads the ad-free flag → toggles the banner's visibility. Cheap (~60ms);
      // the banner just starts hidden and appears if ads apply.
      PurchaseService.instance.init(),
      // Записва момента на първо стартиране (за 3-дневния праг на молбата за оценка).
      ReviewPromptService.instance.ensureFirstLaunchRecorded(),
    ];
    await Future.wait(tasks);
    if (kDebugMode) debugPrint('INIT_TIMING: SERVICES_READY = ${_startupSw.elapsedMilliseconds}ms');
    // Ad-free state is now loaded (init() finished), so we won't nag a payer.
    if (mounted &&
        _showRemoveAdsPrompt &&
        !PurchaseService.instance.isAdFree) {
      _maybeShowCoffeePrompt();
    }
    // Interstitial: record install date + preload one for non-paying users, so
    // it's ready if they complete their whole daily programme (5+ days in).
    await InterstitialAdService.ensureFirstLaunchRecorded();
    if (!PurchaseService.instance.isAdFree &&
        AdConsentService.instance.canRequestAds) {
      InterstitialAdService.instance.preload();
    }
    // ЕТАП 2: reconciliation is continuous — SyncController's month/habit/profile
    // listeners push remote changes into the UI live, so there is no one-shot
    // pull/push to kick off here.
  }

  /// data-model-v2 ЕТАП 2 — brings up cloud sync on its own, decoupled from the
  /// notification/ads init in [_initBackgroundServices] (see the call site). The
  /// CLOUD_SYNC_READY timing lets us confirm it fires right after the first frame,
  /// not after SERVICES_READY. Errors are logged (never silently swallowed) so a
  /// failed start is diagnosable; it must not crash startup.
  Future<void> _startCloudSync() async {
    try {
      final localMap = await LocalProgressRepository.instance.load();
      await SyncController.instance
          .start(localMap: localMap, now: AppClock.now());
      // „Покани приятел": награди за поканилия + възстановяване от акаунта.
      unawaited(ReferralService.instance.syncRewards());
      if (kDebugMode) {
        debugPrint(
            'INIT_TIMING: CLOUD_SYNC_READY = ${_startupSw.elapsedMilliseconds}ms');
      }
    } catch (e) {
      DiagLog.auth('cloud start failed: $e');
    }
  }

  /// Pop-up "remove ads for a coffee" reminder (fires ~once every 2–3 launches;
  /// see the launch counter in SplashScreen). A SnackBar with a one-tap buy
  /// action — noticeable but dismissible, unlike a blocking dialog.
  void _maybeShowCoffeePrompt() {
    final l10n = AppLocalizations.of(context);
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(
      SnackBar(
        duration: const Duration(seconds: 6),
        // Новите потребители виждат Pro; старите — старото „без реклами".
        content: Text(PurchaseService.instance.isGrandfathered
            ? l10n.removeAdsCoffee
            : l10n.proPromptSnack),
        action: SnackBarAction(
          label: PurchaseService.instance.isGrandfathered
              ? l10n.removeAdsAction
              : l10n.proGetAction,
          onPressed: () async {
            if (!PurchaseService.instance.isGrandfathered) {
              if (mounted) PaywallScreen.open(context, source: 'snack');
              return;
            }
            final started = await PurchaseService.instance.buyRemoveAds();
            if (!started && mounted) {
              messenger.showSnackBar(
                SnackBar(content: Text(l10n.purchaseUnavailable)),
              );
            }
          },
        ),
      ),
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _handleResume();
    }
    // ЕТАП 2: each check-in writes straight to Firestore (offline-buffered), so
    // there is nothing to flush when the app is backgrounded.
  }

  Future<void> _handleResume() async {
    // A Timer does not fire while the app is suspended, so re-arm it for the
    // correct next midnight every time we come back to the foreground.
    _scheduleMidnightReset();
    // ЕТАП 2: if the first-launch cloud start never succeeded (offline / anon
    // sign-in failed → logged in DiagLog.auth), retry now that we're foreground
    // again — the network may have returned. start() is idempotent, so this is a
    // no-op once sync is up.
    if (!SyncController.instance.hasStarted) {
      unawaited(_startCloudSync());
    } else {
      unawaited(ReferralService.instance.syncRewards());
    }
    // Временното „без реклами" може да е изтекло, докато app-ът е спал.
    unawaited(PurchaseService.instance.refresh());
    await _refreshForToday(force: false);
  }

  void _onDestinationSelected(int index) {
    setState(() {
      _built.add(index);
      _selectedIndex = index;
    });
    // Calendar/Stats load only in initState, but IndexedStack keeps them
    // alive — refresh their data when their tab is reopened.
    if (index == 1) {
      _calendarKey.currentState?.reload();
    } else if (index == 2) {
      _statsKey.currentState?.reload();
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final l10n = AppLocalizations.of(context);
    return Scaffold(
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            colors: [palette.background, palette.backgroundAlt],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: IndexedStack(
          index: _selectedIndex,
          children: [
            for (int i = 0; i < _screens.length; i++)
              _built.contains(i) ? _screens[i] : const SizedBox.shrink(),
          ],
        ),
      ),
      bottomNavigationBar: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          ValueListenableBuilder<bool>(
            valueListenable: PurchaseService.instance.adFreeNotifier,
            builder: (context, adFree, _) =>
                adFree ? const SizedBox.shrink() : const _AdBar(),
          ),
          MediaQuery.withClampedTextScaling(
        maxScaleFactor: 1.0,
        child: NavigationBar(
        backgroundColor: palette.backgroundAlt,
        selectedIndex: _selectedIndex,
        onDestinationSelected: _onDestinationSelected,
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.today_outlined),
            selectedIcon: const Icon(Icons.today),
            label: l10n.navToday,
          ),
          NavigationDestination(
            icon: const Icon(Icons.calendar_month_outlined),
            selectedIcon: const Icon(Icons.calendar_month),
            label: l10n.navCalendar,
          ),
          NavigationDestination(
            icon: const Icon(Icons.bar_chart_outlined),
            selectedIcon: const Icon(Icons.bar_chart),
            label: l10n.navStats,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings),
            label: l10n.navSettings,
          ),
        ],
      ),
          ),
        ],
      ),
    );
  }
}

/// Bottom bar shown to non-paying users: just the AdMob banner. The periodic
/// "remove ads for a coffee" reminder is a pop-up SnackBar instead (see
/// RootNavigation._maybeShowCoffeePrompt). Hidden once ads are removed.
class _AdBar extends StatelessWidget {
  const _AdBar();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Material(
      color: palette.backgroundAlt,
      child: const SafeArea(
        top: false,
        bottom: false,
        child: BannerAdWidget(),
      ),
    );
  }
}
