import 'dart:async';
import 'dart:convert';

import 'package:confetti/confetti.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../data/achievements.dart';
import '../data/habit_icon_catalog.dart';
import '../data/habit_templates.dart';
import '../l10n/app_localizations.dart';
import '../models/habit.dart';
import '../services/analytics_service.dart';
import '../services/app_clock.dart';
import '../services/habit_service.dart';
import '../services/identity_service.dart';
import '../services/interstitial_ad_service.dart';
import '../services/day_success.dart';
import '../services/notification_service.dart';
import '../services/progress_migration.dart';
import '../services/progress_repository.dart';
import '../services/cloud/sync_controller.dart';
import '../services/progress_service.dart';
import '../services/review_prompt_service.dart';
import '../services/theme_service.dart';
import '../services/widget_service.dart';
import '../services/xp_service.dart';
import '../widgets/habit_circles_view.dart';
import '../widgets/music_toggle_button.dart';
import '../widgets/streak_share.dart';
import '../services/purchase_service.dart';
import 'paywall_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => HomeScreenState();
}

class HomeScreenState extends State<HomeScreen> {
  // ALL habits, including soft-deleted ones (kept so history stays complete and
  // the backup can restore them). Everything the user SEES or that counts toward
  // today/perfect-day/reminders goes through [_active] instead, so a deleted
  // habit never shows up, blocks a perfect day, or fires a reminder.
  List<Habit> _habits = [];
  List<Habit> get _active =>
      ProgressService.activeHabits(_habits, AppClock.now());

  // data-model-v2: the by-date progress map is the single source of truth.
  // count / completed / progress / streak / goal are COMPUTED from it with the
  // live clock on every read — there is no completedTimes cache and no reset.
  ProgressMap _map = {};
  Set<String> _paused = <String>{};
  String? _migratedAt;

  // data-model-v2 ЕТАП 2: read/write go through the ACTIVE repository — the cloud
  // one once signed in (always, via the anonymous profile), falling back to the
  // local repo only in the brief window before the first bind / while offline
  // before Firestore's own cache is warm. _liveSub feeds cross-device updates
  // into _map; LocalProgressRepository is kept only as the widget's cache.
  ProgressRepository get _repo =>
      SyncController.instance.activeRepository(LocalProgressRepository.instance);
  StreamSubscription<ProgressMap>? _liveSub;
  StreamSubscription<List<Habit>>? _habitsSub;
  StreamSubscription<Set<String>>? _pausedSub;
  StreamSubscription<Set<String>>? _achSub;

  // ЕТАП 2 (bug4): subscribe ONCE to SyncController's STABLE streams. The
  // controller swaps the internal source on an identity change and re-emits onto
  // these same streams, so the subscription is never pulled out from under us
  // (and it works even when set up BEFORE start()).
  void _subscribeStreams() {
    if (_liveSub != null) return; // once
    _liveSub = SyncController.instance.progressStream.listen((m) {
      // A remote progress update changes derived streaks → drop the memo so the
      // 🔥 badges recompute (else a cloud sync keeps showing stale streaks).
      StreakCache.instance.invalidate();
      if (mounted) setState(() => _map = m);
    });
    _habitsSub = SyncController.instance.habitsStream.listen((habits) {
      // Habit baselines (streakBaseline/baselineDate) arrive via THIS stream —
      // e.g. the one-time baseline repair — so the streak memo must be dropped
      // too, otherwise a restored streak never shows until a check-in/restart.
      StreakCache.instance.invalidate();
      if (mounted) setState(() => _habits = habits);
    });
    _pausedSub = SyncController.instance.pausedStream.listen((paused) {
      if (mounted) setState(() => _paused = paused);
    });
    _achSub = SyncController.instance.achievementsStream.listen((ids) {
      if (ids.isNotEmpty) AchievementService.mergeUnlocked(ids);
    });
  }

  int _count(Habit h) => ProgressService.periodCount(_map, h, AppClock.now());
  bool _completed(Habit h) => ProgressService.isCompleted(_map, h, AppClock.now());
  double _habitProgress(Habit h) =>
      ProgressService.habitProgress(_map, h, AppClock.now());
  int _streak(Habit h) => StreakCache.instance
      .streak(_map, h, AppClock.now(), pausedKeys: _paused);
  int _goal(Habit h) =>
      ProgressService.goalCount(_map, h, AppClock.now(), migratedAt: _migratedAt);
  double _fabDy = 0.8;
  // Whether the Circles-view first-run coach strip has been dismissed. Starts
  // hidden so it can't flash before the pref loads; set from storage in
  // initState.
  bool _circlesHintSeen = true;
  final ConfettiController _confetti =
      ConfettiController(duration: const Duration(seconds: 2));

  /// Re-reads habits from storage. Called when the day rolls over
  /// (lazy daily reset) while the app is already running.
  void reload() => _loadHabits();

  final TextEditingController _nameController = TextEditingController();
  final TextEditingController _timesPerDayController =
      TextEditingController(text: '1');
  // Optional "Atomic Habits" fields for the add/edit form.
  final TextEditingController _identityController = TextEditingController();
  final TextEditingController _miniController = TextEditingController();
  final TextEditingController _rewardController = TextEditingController();
  final TextEditingController _locationController = TextEditingController();
  // Numeric goal target ("24"); the period lives in a per-dialog notifier.
  final TextEditingController _goalController = TextEditingController();


  Future<void> _refreshSmartReminders() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final profileStr = prefs.getString(kPrefsProfile);
      bool notificationsEnabled = true;
      bool smartEnabled = true;
      if (profileStr != null) {
        try {
          final data = jsonDecode(profileStr) as Map<String, dynamic>;
          notificationsEnabled = data['notificationsEnabled'] as bool? ?? true;
          smartEnabled = data['smartRemindersEnabled'] as bool? ?? true;
        } catch (_) {}
      }
      if (!notificationsEnabled || !smartEnabled) {
        await NotificationService().cancelSmartReminders();
        return;
      }
      await NotificationService().scheduleSmartRemindersForToday(_active);
    } catch (_) {}
  }

  @override
  void initState() {
    super.initState();
    _subscribeStreams(); // once — stable streams, bug4
    _loadHabits();
    // Load the Circles-view coach-strip flag (shown once, until dismissed).
    SharedPreferences.getInstance().then((p) {
      if (!mounted) return;
      setState(() => _circlesHintSeen = p.getBool('circles_hint_seen') ?? false);
    });
    // Refresh the home-screen widget when the app language changes, so it
    // switches to the new language immediately (not only after a habit edit).
    localeNotifier.addListener(_pushWidget);
    // ЕТАП 2: after an identity change (login / merge / logout / delete) drop the
    // old data and re-subscribe to the NEW uid's live streams.
    SyncController.instance.identityTick.addListener(_onIdentityChanged);
  }

  void _onIdentityChanged() {
    if (!mounted) return;
    // Show empty, NOT the previous identity's habits, until the new streams emit.
    StreakCache.instance.invalidate(); // new identity → the old streak memo is void
    setState(() {
      _map = {};
      _habits = [];
      _paused = {};
    });
    // The stable streams deliver the new identity's data (no re-subscribe); also
    // reload the local defs/paused/migratedAt for the new uid.
    _loadHabits();
  }

  Future<void> _dismissCirclesHint() async {
    setState(() => _circlesHintSeen = true);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('circles_hint_seen', true);
  }

  Future<void> _loadHabits() async {
    final prefs = await SharedPreferences.getInstance();

    // Migration v2: clear the 3 old auto-generated default habits
    if ((prefs.getInt('habits_ver') ?? 1) < 2) {
      final old = prefs.getString(kPrefsHabits);
      if (old != null) {
        try {
          final list = (jsonDecode(old) as List)
              .map((e) => Habit.fromJson(e as Map<String, dynamic>))
              .toList();
          const defaults = {'Пия вода', 'Чета', 'Спортувам'};
          if (list.length <= 3 &&
              list.every((h) => defaults.contains(h.name))) {
            await prefs.remove(kPrefsHabits);
          }
        } catch (_) {}
      }
      await prefs.setInt('habits_ver', 2);
    }

    // v3: fix "Сон 8ч" typo + remove duplicate habits by name
    if ((prefs.getInt('habits_ver') ?? 1) < 3) {
      final json3 = prefs.getString(kPrefsHabits);
      if (json3 != null) {
        try {
          final list = (jsonDecode(json3) as List)
              .map((e) => Habit.fromJson(e as Map<String, dynamic>))
              .toList();
          for (final h in list) {
            if (h.name == 'Сон 8ч') h.name = 'Сън 8ч';
          }
          final seen = <String>{};
          final deduped = list.where((h) {
            if (seen.contains(h.name)) return false;
            seen.add(h.name);
            return true;
          }).toList();
          await prefs.setString(kPrefsHabits,
              jsonEncode(deduped.map((h) => h.toJson()).toList()));
        } catch (_) {}
      }
      await prefs.setInt('habits_ver', 3);
    }

    // v4: rename habit names for consistency
    if ((prefs.getInt('habits_ver') ?? 1) < 4) {
      final json4 = prefs.getString(kPrefsHabits);
      if (json4 != null) {
        try {
          final list = (jsonDecode(json4) as List)
              .map((e) => Habit.fromJson(e as Map<String, dynamic>))
              .toList();
          const renames = <String, String>{
            'Здравословна храна': 'Правилна храна',
            'Благодарност': 'Намирам радост',
            'Без соц. мрежи': 'Пауза от мрежи',
            'Deep Work': 'Фокусирана работа',
            'Дълбока работа': 'Фокусирана работа',
          };
          for (final h in list) {
            final n = renames[h.name];
            if (n != null) h.name = n;
          }
          await prefs.setString(
              kPrefsHabits, jsonEncode(list.map((h) => h.toJson()).toList()));
        } catch (_) {}
      }
      await prefs.setInt('habits_ver', 4);
    }

    // data-model-v2: one-time migration (idempotent), then load the by-date map.
    // No resetHabitsForPeriod — a new day simply has no map entry yet.
    await ProgressMigration.runIfNeeded(
        prefs, LocalProgressRepository.instance, AppClock.now());
    _map = await _repo.load();
    _migratedAt = prefs.getString(ProgressMigration.kMigratedAt);
    _paused = _loadPausedDates(prefs);
    StreakCache.instance.invalidate();

    final jsonString = prefs.getString(kPrefsHabits);
    if (jsonString == null) {
      setState(() => _habits = []);
      await _refreshSmartReminders();
      await _pushWidget();
      return;
    }
    try {
      final List<dynamic> data = jsonDecode(jsonString) as List<dynamic>;
      final loaded =
          data.map((e) => Habit.fromJson(e as Map<String, dynamic>)).toList();
      setState(() => _habits = loaded);
    } catch (_) {
      setState(() => _habits = []);
    }
    await _refreshSmartReminders();
    await _pushWidget();
  }

  // Pushes today's progress to the Android home-screen widget. Safe no-op if no
  // widget is placed. Reads the locale from localeNotifier (not the widget tree)
  // so it's correct even when called straight from a language switch, before the
  // tree rebuilds. The native side only paints these already-localized strings.
  Future<void> _pushWidget({String reason = 'load'}) async {
    final locale = localeNotifier.value;
    final l10n = lookupAppLocalizations(locale);
    // Lazily init date symbols for this locale (startup only inits the first).
    await initializeDateFormatting(locale.languageCode);
    final active = _active;
    final done = active.where(_completed).length;
    final total = active.length;
    final maxStreak =
        active.fold<int>(0, (m, h) => _streak(h) > m ? _streak(h) : m);
    final raw =
        DateFormat('EEEE, d MMM', locale.languageCode).format(AppClock.now());
    final date = raw.isEmpty ? raw : raw[0].toUpperCase() + raw.substring(1);
    // Динамичен надпис по СЪЩИЯ дневен процент, който пращаме: ==0 / 1..99 / ==100.
    final pct = (_dayProgress * 100).round();
    final message = pct <= 0
        ? l10n.widgetMsgZero
        : (pct >= 100 ? l10n.widgetMsgDone : l10n.widgetMsgPartial);
    // New-day variants painted by the widget at the next local midnight. These
    // are PERIOD-AWARE: daily habits drop to 0, but weekly/monthly ones keep
    // their progress until their own period rolls over (same rule as
    // maybeResetForNewDay), so the midnight widget isn't wrongly "0 / N".
    final nm = nextLocalMidnight(AppClock.now());
    var doneZero = 0;
    var sumZero = 0.0;
    for (final h in active) {
      final c = ProgressService.periodCount(_map, h, nm);
      if (c >= h.timesPerDay) doneZero++;
      sumZero += h.timesPerDay <= 0 ? 0.0 : (c / h.timesPerDay).clamp(0.0, 1.0);
    }
    final pctZero = total == 0 ? 0 : (sumZero / total * 100).round();
    final messageZero = pctZero <= 0
        ? l10n.widgetMsgZero
        : (pctZero >= 100 ? l10n.widgetMsgDone : l10n.widgetMsgPartial);

    await WidgetService.push(
      title: l10n.widgetTitle,
      date: date,
      countLine: l10n.widgetDone(done, total),
      percent: pct,
      streakLine: maxStreak > 0 ? l10n.widgetStreakLine(maxStreak) : '',
      message: message,
      countLineZero: l10n.widgetDone(doneZero, total),
      percentZero: pctZero,
      messageZero: messageZero,
      reason: reason,
    );
  }

  double get _dayProgress {
    final active = _active;
    if (active.isEmpty) return 0;
    return active.fold<double>(0, (sum, h) => sum + _habitProgress(h)) /
        active.length;
  }

  Set<String> _loadPausedDates(SharedPreferences prefs) {
    final s = prefs.getString(kPrefsPausedDates);
    if (s == null || s.isEmpty) return <String>{};
    try {
      return (jsonDecode(s) as List).map((e) => e.toString()).toSet();
    } catch (_) {
      return <String>{};
    }
  }

  Future<void> _saveHabits() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
        kPrefsHabits, jsonEncode(_habits.map((h) => h.toJson()).toList()));
    // data-model-v2: history is FROZEN from migrationDate — today's percentage
    // now comes from the by-date map, so we no longer write history[today].
    await _pushWidget(reason: 'checkin');
    // ЕТАП 2: push the habit definitions (create / edit / reorder / soft-delete)
    // so the other device converges. (Progress itself is written straight to
    // Firestore by _repo.add; the month listener pushes it back live.)
    unawaited(SyncController.instance.pushHabits(_habits));
  }

  // ── XP + Achievements after increment ───────────────────────────
  Future<void> _onHabitIncremented() async {
    final (newXP, leveledUp) = await XpService.onHabitCompleted();
    bool anyLevelUp = leveledUp;

    if (_active.every(_completed)) {
      final (_, bonusLevelUp, given) = await XpService.onPerfectDay();
      if (given) {
        anyLevelUp = anyLevelUp || bonusLevelUp;
        if (mounted) {
          _confetti.play();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context).perfectDayBonus),
              duration: const Duration(seconds: 2),
            ),
          );
        }
        // Whole daily programme just completed (first time today). After the
        // reward animation, offer the conservative once-a-day interstitial.
        // All eligibility gates (5+ days installed, not already shown today,
        // not ad-free, preloaded) are enforced inside the service; if any
        // fails it is a silent no-op.
        Future.delayed(const Duration(milliseconds: 2200), () {
          InterstitialAdService.instance.maybeShowAfterDailyComplete();
        });
      }
    }

    if (anyLevelUp && mounted) {
      final info = XpService.getLevelInfo(newXP);
      _showLevelUpDialog(info);
    }

    final history = await loadUnifiedHistory();
    final newAch = await AchievementService.check(habits: _active, history: history);
    if (newAch.isNotEmpty && mounted) {
      for (final achId in newAch) {
        final ach = allAchievements.firstWhere(
          (a) => a.id == achId,
          orElse: () => allAchievements.first,
        );
        if (!mounted) break;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(
              children: [
                Icon(ach.icon, color: ach.color, size: 20),
                const SizedBox(width: 8),
                Expanded(
                    child: Text(AppLocalizations.of(context)
                        .achievementUnlocked(
                            achievementTitle(AppLocalizations.of(context), ach.id)))),
              ],
            ),
            duration: const Duration(seconds: 3),
          ),
        );
        await Future.delayed(const Duration(milliseconds: 500));
      }
    }
  }

  void _showLevelUpDialog(LevelInfo info) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(info.emoji, style: const TextStyle(fontSize: 64)),
            const SizedBox(height: 12),
            Text(
              l10n.levelUpTitle(info.level),
              style: TextStyle(
                  fontSize: 28,
                  fontWeight: FontWeight.w900,
                  color: scheme.onSurface),
            ),
            Text(
              levelTitle(l10n, info.level),
              style: TextStyle(
                  fontSize: 18,
                  color: scheme.primary,
                  fontWeight: FontWeight.w600),
            ),
            const SizedBox(height: 8),
            Text(
              l10n.levelXp(info.xp),
              style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 14),
            ),
          ],
        ),
        actions: [
          Center(
            child: FilledButton(
              style: FilledButton.styleFrom(
                backgroundColor: scheme.primary,
                foregroundColor: scheme.onPrimary,
              ),
              onPressed: () => Navigator.pop(ctx),
              child: Text(l10n.levelUpContinue),
            ),
          ),
          const SizedBox(height: 8),
        ],
      ),
    );
  }

  Future<void> _incrementHabit(Habit habit) async {
    final now = AppClock.now();
    final wasCompleted = _completed(habit);
    var counted = false;
    // A goal makes the "+" unlimited: extra check-ins beyond the period target
    // still count toward the goal. Without a goal the period cap holds.
    if (_count(habit) < habit.timesPerDay || habit.hasGoal) {
      await _repo.add(habit.id, now, 1);
      _map = await _repo.load();
      habit.totalCompletions++; // lifetime tally for identity votes (counter)
      StreakCache.instance.invalidate();
      counted = true;
    }
    final becameComplete = !wasCompleted && _completed(habit);
    if (becameComplete) {
      // bestStreak never decreases (streak itself is computed, not stored).
      final s = _streak(habit);
      if (s > habit.bestStreak) habit.bestStreak = s;
      // Habit stacking: completing an anchor cues its dependent habits.
      _fireStackReminders(habit);
    }
    if (mounted) setState(() {});
    await _saveHabits();
    _refreshSmartReminders();
    if (counted) _showCheckInFeedback(habit);
    _onHabitIncremented();
    if (becameComplete) _maybeCelebrateStreak(habit);
    if (counted) {
      AnalyticsService.instance.habitChecked(
        isAtomic: habit.isAtomic,
        streakDays: _streak(habit),
        becameComplete: becameComplete,
      );
    }
  }

  Future<void> _decrementHabit(Habit habit) async {
    final now = AppClock.now();
    if (_count(habit) > 0) {
      await _repo.add(habit.id, now, -1);
      _map = await _repo.load();
      // Mirror the lifetime tally so an undo doesn't inflate votes.
      if (habit.totalCompletions > 0) habit.totalCompletions--;
      StreakCache.instance.invalidate();
    }
    if (mounted) setState(() {});
    await _saveHabits();
    _refreshSmartReminders();
  }

  // A suggested higher goal target once the current one is exceeded: the next
  // multiple of 5 strictly above the current count (e.g. 26 -> 30), and always
  // at least one more than the old target.
  int _suggestRaisedGoal(int count, int oldTarget) {
    final rounded = ((count ~/ 5) + 1) * 5;
    return rounded > oldTarget ? rounded : oldTarget + 1;
  }

  // "Raise goal" action from the over-achievement hint: record the dismissal
  // (so the hint won't nag again for this target even if the user cancels the
  // edit) and open the edit sheet with the Atomic section expanded and the goal
  // target pre-filled with a suggestion.
  void _raiseGoal(Habit habit) {
    if (!habit.hasGoal) return;
    final suggestion =
        _suggestRaisedGoal(_goal(habit), habit.goalTarget!);
    setState(() => habit.goalRaiseDismissedFor = habit.goalTarget);
    _saveHabits();
    _showEditHabitDialog(habit, expandAtomic: true, suggestGoal: suggestion);
  }

  // Dismiss the over-achievement hint. Tied to the current target value so it
  // stays hidden for this goal but re-arms if the user later raises the goal
  // and exceeds the new target. Persisted on the habit.
  void _dismissRaiseHint(Habit habit) {
    setState(() => habit.goalRaiseDismissedFor = habit.goalTarget);
    _saveHabits();
  }

  // Resolves the display name of [habit]'s stacking anchor. Returns null when
  // there is no anchor or the referenced habit no longer exists (dangling id).
  String? _anchorNameFor(Habit habit) {
    final aid = habit.afterHabitId;
    if (aid == null) return null;
    // Only an ACTIVE anchor shows the stacking link — a soft-deleted anchor
    // reads as gone, so the dependent is shown without the "after X" line.
    for (final h in _active) {
      if (h.id == aid) return h.name;
    }
    return null;
  }

  // Habit stacking trigger: when [anchor] is completed, fire a local
  // notification cue for every habit stacked after it that isn't done yet.
  void _fireStackReminders(Habit anchor) {
    for (final h in _active) {
      if (h.afterHabitId == anchor.id && !_completed(h)) {
        NotificationService().showStackReminder(h, anchor);
      }
    }
  }

  // Brief SnackBar shown on a counted check-in: the identity "vote" line and/or
  // the temptation-bundling reward, whichever the habit has set.
  void _showCheckInFeedback(Habit habit) {
    if (!mounted) return;
    final l10n = AppLocalizations.of(context);
    final lines = <String>[];
    final identity = habit.identity;
    if (identity != null) lines.add(l10n.identityVoteFeedback(identity));
    final reward = habit.rewardAfter;
    if (reward != null) lines.add(l10n.rewardFeedback(reward));
    if (lines.isEmpty) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(
        content: Text(lines.join('\n')),
        duration: const Duration(milliseconds: 1600),
      ));
  }

  /// При точно кръгла серия на ТОЗИ навик (7,14,21,30,50,66,100,+50) → milestone
  /// bottom sheet с името на навика; при серия >= 7, но НЕ кръгла → само молба за
  /// оценка. Никога и двете едновременно. Серията е ИЗЧИСЛЕНА от картата.
  Future<void> _maybeCelebrateStreak(Habit habit) async {
    final s = _streak(habit);
    if (s < 7) return;
    if (isStreakMilestone(s)) {
      await Future.delayed(const Duration(milliseconds: 900));
      if (!mounted) return;
      await showStreakMilestoneSheet(context, streak: s, habitName: habit.name);
    } else {
      await ReviewPromptService.instance.maybeRequestReview(currentStreak: s);
    }
  }

  int get _completedCount => _active.where(_completed).length;

  String _greetingText(AppLocalizations l10n) {
    final h = AppClock.now().hour;
    if (h < 12) return l10n.greetingMorning;
    if (h < 18) return l10n.greetingAfternoon;
    return l10n.greetingEvening;
  }

  // ── Templates bottom sheet ──────────────────────────────────────
  void _showTemplates() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (listCtx) {
        final maxH = MediaQuery.of(listCtx).size.height * 0.78;
        final bottomPad = MediaQuery.of(listCtx).viewPadding.bottom;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: SingleChildScrollView(
            child: _TemplatesSheet(
              bottomPad: bottomPad,
              existingNames: _active.map((h) => _normName(h.name)).toSet(),
              onOpen: (template) => _showTemplateDetail(listCtx, template),
            ),
          ),
        );
      },
    );
  }

  // Detail sheet for one pack: lists its habits (marking ones already added),
  // then offers Добави / Изход.
  void _showTemplateDetail(BuildContext listCtx, HabitTemplate template) {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (detailCtx) {
        final maxH = MediaQuery.of(detailCtx).size.height * 0.82;
        final bottomPad = MediaQuery.of(detailCtx).viewPadding.bottom;
        return ConstrainedBox(
          constraints: BoxConstraints(maxHeight: maxH),
          child: _TemplateDetailSheet(
            template: template,
            existingNames: _active.map((h) => h.name).toSet(),
            bottomPad: bottomPad,
            onExit: () => Navigator.pop(detailCtx),
            onAdd: () {
              Navigator.pop(detailCtx);
              Navigator.pop(listCtx);
              _addTemplate(template);
            },
          ),
        );
      },
    );
  }

  // Adds a pack's habits, skipping any already present (dedup by normalized name).
  Future<void> _addTemplate(HabitTemplate template) async {
    final l10n = AppLocalizations.of(context);
    final all = template.buildHabits(l10n);
    final existing = _active.map((h) => _normName(h.name)).toSet();
    final toAdd =
        all.where((h) => !existing.contains(_normName(h.name))).toList();

    if (toAdd.isEmpty) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text(l10n.packAlreadyAdded(templateName(l10n, template.id))),
      ));
      return;
    }

    if (!mounted) return;
    if (!await _ensureCanAdd(toAdd.length)) return;
    if (!mounted) return;
    setState(() => _habits.addAll(toAdd));
    _saveHabits();
    for (final h in toAdd) {
      AnalyticsService.instance.habitCreated(
        isAtomic: h.isAtomic,
        habitCount: _active.length,
        source: 'pack',
      );
    }
    _refreshSmartReminders();
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content:
          Text(l10n.packAddedCount(toAdd.length, templateName(l10n, template.id))),
    ));
    _checkAchievementsAfterAdd();
  }

  Future<void> _checkAchievementsAfterAdd() async {
    final history = await loadUnifiedHistory();
    final newAch = await AchievementService.check(habits: _active, history: history);
    if (newAch.isNotEmpty && mounted) {
      for (final achId in newAch) {
        final ach = allAchievements.firstWhere(
          (a) => a.id == achId,
          orElse: () => allAchievements.first,
        );
        if (!mounted) break;
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Row(children: [
              Icon(ach.icon, color: ach.color, size: 20),
              const SizedBox(width: 8),
              Expanded(
                  child: Text(AppLocalizations.of(context).achievementUnlocked(
                      achievementTitle(AppLocalizations.of(context), ach.id)))),
            ]),
            duration: const Duration(seconds: 3),
          ),
        );
        await Future.delayed(const Duration(milliseconds: 500));
      }
    }
  }

  /// Pro: безплатно до [PurchaseService.freeHabitLimit] активни навика (старите
  /// потребители и Pro — без лимит). Над лимита → обяснение + екран за Pro.
  Future<bool> _ensureCanAdd(int adding) async {
    final store = PurchaseService.instance;
    if (store.canAddHabits(_active.length, adding)) return true;
    AnalyticsService.instance.logHabitLimitHit(_active.length);
    final l10n = AppLocalizations.of(context);
    const limit = PurchaseService.freeHabitLimit;
    final goPro = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.proLimitTitle(limit)),
        content: Text(l10n.proLimitBody(limit)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.proLater),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.proGetButton),
          ),
        ],
      ),
    );
    if (goPro == true && mounted) {
      await PaywallScreen.open(context, source: 'limit');
    }
    return mounted && store.canAddHabits(_active.length, adding);
  }

  // ── Add / Edit / Delete dialogs ─────────────────────────────────
  Future<void> _showAddHabitDialog() async {
    if (!await _ensureCanAdd(1)) return;
    _nameController.clear();
    _timesPerDayController.text = '1';
    _identityController.clear();
    _miniController.clear();
    _rewardController.clear();
    _locationController.clear();
    _goalController.clear();
    final afterNotifier = ValueNotifier<String?>(null);
    final intentionNotifier = ValueNotifier<int?>(null);
    final freqUnitNotifier = ValueNotifier<String>('day');
    final goalPeriodNotifier = ValueNotifier<String?>(null);
    final l10n = AppLocalizations.of(context);

    await _showHabitSheet(
      title: l10n.newHabit,
      subtitle: l10n.newHabitSubtitle,
      submitLabel: l10n.add,
      initialIconIndex: 0,
      initiallyExpandedAtomic: false,
      stackCandidates: _active,
      identitySuggestions: distinctIdentities(_active),
      afterNotifier: afterNotifier,
      intentionNotifier: intentionNotifier,
      freqUnitNotifier: freqUnitNotifier,
      goalPeriodNotifier: goalPeriodNotifier,
      onSubmit: (iconIndex, color) {
        final name = _nameController.text.trim();
        if (name.isEmpty) return false;
        final parsed = int.tryParse(_timesPerDayController.text) ?? 1;
        final times = parsed < 1 ? 1 : parsed;
        final opt = habitIconOptions[iconIndex];
        final unit = freqUnitNotifier.value;
        // Goal: a positive number → a goal (period defaults to 'year' when the
        // user typed a number but never picked a period); otherwise no goal.
        final goalT = int.tryParse(_goalController.text.trim());
        final hasGoal = goalT != null && goalT > 0;
        final newHabit = Habit(
          name: name,
          timesPerDay: times,
          frequencyUnit: unit,
          color: color,
          icon: opt.icon,
          identity: _identityController.text,
          miniVersion: _miniController.text,
          afterHabitId: afterNotifier.value,
          rewardAfter: _rewardController.text,
          location: _locationController.text,
          intentionMinutes: intentionNotifier.value,
          goalTarget: hasGoal ? goalT : null,
          goalPeriod: hasGoal ? (goalPeriodNotifier.value ?? 'year') : null,
        );
        setState(() => _habits.add(newHabit));
        _saveHabits();
        AnalyticsService.instance.habitCreated(
          isAtomic: newHabit.isAtomic,
          habitCount: _active.length,
          source: 'manual',
        );
        _refreshSmartReminders();
        NotificationService().scheduleIntentionReminder(newHabit);
        _checkAchievementsAfterAdd();
        return true;
      },
    );
    afterNotifier.dispose();
    intentionNotifier.dispose();
    freqUnitNotifier.dispose();
    goalPeriodNotifier.dispose();
  }

  // Shared add/edit form as a BOTTOM SHEET styled after the "new habit" mockup:
  // a paper background with an "essentials" card (icon + name + times/day
  // stepper) on top, then the collapsible "Make it stick" sentence section.
  // Anchors to the bottom, lifts above the keyboard (viewInsets padding),
  // scrolls its body, and pins the action buttons — the whole form is always
  // reachable regardless of the keyboard.
  Future<void> _showHabitSheet({
    required String title,
    String? subtitle,
    required String submitLabel,
    required int initialIconIndex,
    Color? initialColor,
    required bool initiallyExpandedAtomic,
    required List<Habit> stackCandidates,
    required List<String> identitySuggestions,
    required ValueNotifier<String?> afterNotifier,
    required ValueNotifier<int?> intentionNotifier,
    required ValueNotifier<String> freqUnitNotifier,
    required ValueNotifier<String?> goalPeriodNotifier,
    required bool Function(int selectedIconIndex, Color color) onSubmit,
  }) async {
    int selectedIconIndex = initialIconIndex;
    // null = follow the icon's default colour; a value = user override.
    Color? selectedColor = initialColor;
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: context.palette.background,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return StatefulBuilder(
          builder: (context, setSheet) {
            final l10n = AppLocalizations.of(context);
            final scheme = Theme.of(context).colorScheme;
            final palette = context.palette;
            // Icon/color shown in the essentials square. The icon follows the
            // picked option; the colour is the user's override, else the icon's
            // default colour. Editable in both add and edit modes.
            final opt = habitIconOptions[selectedIconIndex];
            final dispIcon = opt.icon;
            final dispColor = selectedColor ?? opt.color;
            int timesVal = int.tryParse(_timesPerDayController.text) ?? 1;
            if (timesVal < 1) timesVal = 1;

            return Padding(
              padding: EdgeInsets.only(
                  bottom: MediaQuery.of(context).viewInsets.bottom),
              child: ConstrainedBox(
                constraints: BoxConstraints(
                  maxHeight: MediaQuery.of(context).size.height * 0.92,
                ),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    // Drag handle.
                    Container(
                      width: 40,
                      height: 4,
                      margin: const EdgeInsets.only(top: 10, bottom: 8),
                      decoration: BoxDecoration(
                        color: scheme.onSurfaceVariant.withValues(alpha: 0.3),
                        borderRadius: BorderRadius.circular(2),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 0, 20, 12),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            title,
                            style: Theme.of(context)
                                .textTheme
                                .titleLarge
                                ?.copyWith(fontWeight: FontWeight.w800),
                          ),
                          if (subtitle != null) ...[
                            const SizedBox(height: 2),
                            Text(
                              subtitle,
                              style: TextStyle(
                                fontSize: 12.5,
                                color:
                                    scheme.onSurfaceVariant.withValues(alpha: .8),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    // Scrollable form body.
                    Flexible(
                      child: SingleChildScrollView(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 12),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // ── Essentials card ─────────────────────────────
                            Container(
                              padding: const EdgeInsets.all(18),
                              decoration: BoxDecoration(
                                color: palette.card,
                                borderRadius: BorderRadius.circular(22),
                                border: Border.all(color: palette.border),
                              ),
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Row(
                                    crossAxisAlignment:
                                        CrossAxisAlignment.center,
                                    children: [
                                      // Icon square (tap to change — add & edit).
                                      _IconSquare(
                                        icon: dispIcon,
                                        color: dispColor,
                                        onTap: () async {
                                          final picked = await _pickHabitIcon(
                                              selectedIconIndex);
                                          if (picked != null) {
                                            setSheet(() =>
                                                selectedIconIndex = picked);
                                          }
                                        },
                                      ),
                                      const SizedBox(width: 14),
                                      Expanded(
                                        child: Column(
                                          crossAxisAlignment:
                                              CrossAxisAlignment.start,
                                          children: [
                                            TextField(
                                              controller: _nameController,
                                              textCapitalization:
                                                  TextCapitalization.sentences,
                                              style: const TextStyle(
                                                fontSize: 18,
                                                fontWeight: FontWeight.w600,
                                              ),
                                              decoration: InputDecoration(
                                                isDense: true,
                                                border: InputBorder.none,
                                                contentPadding:
                                                    EdgeInsets.zero,
                                                hintText: l10n.habitName,
                                              ),
                                            ),
                                            Text(
                                              l10n.iconChangeHint,
                                              style: TextStyle(
                                                fontSize: 12,
                                                color: scheme
                                                    .onSurfaceVariant
                                                    .withValues(alpha: .7),
                                              ),
                                            ),
                                          ],
                                        ),
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 16),
                                  // Colour picker (optional). No selection =
                                  // the icon's default colour; a tap overrides.
                                  Text(
                                    l10n.colorLabel,
                                    style: TextStyle(
                                      fontSize: 12,
                                      fontWeight: FontWeight.w700,
                                      letterSpacing: .4,
                                      color: scheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(height: 8),
                                  Wrap(
                                    spacing: 10,
                                    runSpacing: 10,
                                    children: [
                                      for (final c in habitColorPalette)
                                        GestureDetector(
                                          onTap: () => setSheet(
                                              () => selectedColor = c),
                                          child: Container(
                                            width: 34,
                                            height: 34,
                                            decoration: BoxDecoration(
                                              color: c,
                                              shape: BoxShape.circle,
                                              border: Border.all(
                                                color: selectedColor == c
                                                    ? scheme.onSurface
                                                    : Colors.transparent,
                                                width: 2.5,
                                              ),
                                            ),
                                            child: selectedColor == c
                                                ? Icon(
                                                    Icons.check,
                                                    size: 18,
                                                    color: ThemeData
                                                                .estimateBrightnessForColor(
                                                                    c) ==
                                                            Brightness.dark
                                                        ? Colors.white
                                                        : Colors.black87,
                                                  )
                                                : null,
                                          ),
                                        ),
                                    ],
                                  ),
                                  const SizedBox(height: 18),
                                  // "How often": count stepper + day/week/month
                                  // unit. The label reflects the chosen unit.
                                  Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          _freqCountLabel(
                                              l10n, freqUnitNotifier.value),
                                          style: TextStyle(
                                            fontSize: 12,
                                            fontWeight: FontWeight.w700,
                                            letterSpacing: .4,
                                            color: scheme.onSurfaceVariant,
                                          ),
                                        ),
                                      ),
                                      _Stepper(
                                        value: timesVal,
                                        onChanged: (v) {
                                          _timesPerDayController.text =
                                              v.toString();
                                          setSheet(() {});
                                        },
                                      ),
                                    ],
                                  ),
                                  const SizedBox(height: 12),
                                  _FreqUnitSegment(
                                    value: freqUnitNotifier.value,
                                    onChanged: (u) {
                                      freqUnitNotifier.value = u;
                                      setSheet(() {});
                                    },
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(height: 14),
                            // ── "Make it stick" sentence section ────────────
                            _StickSection(
                              identityController: _identityController,
                              miniController: _miniController,
                              rewardController: _rewardController,
                              locationController: _locationController,
                              intentionMinutes: intentionNotifier,
                              goalController: _goalController,
                              goalPeriod: goalPeriodNotifier,
                              suggestions: identitySuggestions,
                              otherHabits: stackCandidates,
                              afterHabitId: afterNotifier,
                              initiallyExpanded: initiallyExpandedAtomic,
                            ),
                          ],
                        ),
                      ),
                    ),
                    // Pinned action buttons (primary = violet CTA).
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 12),
                      child: Row(
                        children: [
                          Expanded(
                            child: OutlinedButton(
                              onPressed: () => Navigator.of(context).pop(),
                              child: Text(l10n.cancel),
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            flex: 2,
                            child: FilledButton(
                              style: FilledButton.styleFrom(
                                backgroundColor: palette.accentViolet,
                                foregroundColor: Colors.white,
                                padding:
                                    const EdgeInsets.symmetric(vertical: 15),
                                shape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(18),
                                ),
                              ),
                              onPressed: () {
                                final color = selectedColor ??
                                    habitIconOptions[selectedIconIndex].color;
                                if (onSubmit(selectedIconIndex, color)) {
                                  Navigator.of(context).pop();
                                }
                              },
                              child: Text(submitLabel),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  // Index of [icon] in the catalog, matched by codePoint (icons are rebuilt
  // from a codePoint on load, so identity comparison won't do). Falls back to 0
  // when absent, so the edit sheet always opens on a valid icon.
  int _iconIndexFor(IconData? icon) {
    if (icon == null) return 0;
    for (var i = 0; i < habitIconOptions.length; i++) {
      if (habitIconOptions[i].icon.codePoint == icon.codePoint) return i;
    }
    return 0;
  }

  // Nested bottom sheet: the 24-icon grid. Returns the chosen index (or null if
  // dismissed). Reuses habitIconOptions (icon + coupled color).
  Future<int?> _pickHabitIcon(int current) {
    return showModalBottomSheet<int>(
      context: context,
      backgroundColor: context.palette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        final scheme = Theme.of(context).colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.iconLabel,
                  style: Theme.of(context)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
                const SizedBox(height: 14),
                Wrap(
                  spacing: 10,
                  runSpacing: 10,
                  children:
                      List.generate(habitIconOptions.length, (index) {
                    final isSelected = index == current;
                    final opt = habitIconOptions[index];
                    return Tooltip(
                      message: habitIconLabel(l10n, opt.labelKey),
                      child: GestureDetector(
                        onTap: () => Navigator.of(context).pop(index),
                        child: Container(
                          width: 46,
                          height: 46,
                          decoration: BoxDecoration(
                            shape: BoxShape.circle,
                            color: isSelected
                                ? opt.color.withValues(alpha: 0.2)
                                : context.palette.cardAlt,
                            border: Border.all(
                              color: isSelected
                                  ? opt.color
                                  : scheme.outlineVariant,
                              width: isSelected ? 2 : 1,
                            ),
                          ),
                          child: Icon(
                            opt.icon,
                            size: 22,
                            color: isSelected
                                ? opt.color
                                : scheme.onSurfaceVariant,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _showEditHabitDialog(Habit habit,
      {bool expandAtomic = false, int? suggestGoal}) async {
    _nameController.text = habit.name;
    _timesPerDayController.text = habit.timesPerDay.toString();
    _identityController.text = habit.identity ?? '';
    _miniController.text = habit.miniVersion ?? '';
    _rewardController.text = habit.rewardAfter ?? '';
    _locationController.text = habit.location ?? '';
    // When opened from the "raise goal" hint, pre-fill a suggested higher
    // target; otherwise show the habit's current goal.
    _goalController.text =
        (suggestGoal ?? habit.goalTarget)?.toString() ?? '';
    final afterNotifier = ValueNotifier<String?>(habit.afterHabitId);
    final intentionNotifier = ValueNotifier<int?>(habit.intentionMinutes);
    final freqUnitNotifier = ValueNotifier<String>(habit.frequencyUnit);
    final goalPeriodNotifier = ValueNotifier<String?>(habit.goalPeriod);
    final l10n = AppLocalizations.of(context);
    final others = _active.where((h) => h != habit).toList();

    await _showHabitSheet(
      title: l10n.editHabit,
      submitLabel: l10n.save,
      // Icon + colour are now editable: start on the habit's current icon and
      // its saved colour.
      initialIconIndex: _iconIndexFor(habit.icon),
      initialColor: habit.color,
      initiallyExpandedAtomic: expandAtomic,
      stackCandidates: others,
      identitySuggestions: distinctIdentities(others),
      afterNotifier: afterNotifier,
      intentionNotifier: intentionNotifier,
      freqUnitNotifier: freqUnitNotifier,
      goalPeriodNotifier: goalPeriodNotifier,
      onSubmit: (iconIndex, color) {
        final name = _nameController.text.trim();
        if (name.isEmpty) return false;
        final parsed = int.tryParse(_timesPerDayController.text) ?? 1;
        final times = parsed < 1 ? 1 : parsed;
        final identity = _identityController.text.trim();
        final mini = _miniController.text.trim();
        final reward = _rewardController.text.trim();
        final location = _locationController.text.trim();
        final unit = freqUnitNotifier.value;
        setState(() {
          habit.name = name;
          habit.icon = habitIconOptions[iconIndex].icon;
          habit.color = color;
          habit.timesPerDay = times;
          // data-model-v2: no counter to reset — periodCount is derived from the
          // by-date map against the (possibly new) frequencyUnit at read time.
          habit.frequencyUnit = unit;
          habit.identity = identity.isEmpty ? null : identity;
          habit.miniVersion = mini.isEmpty ? null : mini;
          habit.afterHabitId = afterNotifier.value;
          habit.rewardAfter = reward.isEmpty ? null : reward;
          habit.location = location.isEmpty ? null : location;
          habit.intentionMinutes = intentionNotifier.value;
          // Goal. A positive number sets it (period defaults to 'year'); an
          // empty/zero value clears it. goalCount/goalPeriodKey are left as-is:
          // a changed period is handled by the period-key mismatch at read time
          // (the count simply reads 0 until the new period starts accruing).
          final goalT = int.tryParse(_goalController.text.trim());
          final hasGoal = goalT != null && goalT > 0;
          habit.goalTarget = hasGoal ? goalT : null;
          habit.goalPeriod = hasGoal ? (goalPeriodNotifier.value ?? 'year') : null;
        });
        _saveHabits();
        _refreshSmartReminders();
        // Re-schedule (or clear) this habit's intention reminder to match the
        // edited time/place.
        NotificationService().scheduleIntentionReminder(habit);
        return true;
      },
    );
    afterNotifier.dispose();
    intentionNotifier.dispose();
    freqUnitNotifier.dispose();
    goalPeriodNotifier.dispose();
  }

  Future<void> _confirmDeleteHabit(Habit habit) async {
    await showDialog<void>(
      context: context,
      builder: (context) {
        final l10n = AppLocalizations.of(context);
        return AlertDialog(
          title: Text(l10n.deleteHabit),
          content: Text(l10n.deleteHabitConfirm(habit.name)),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l10n.cancel),
            ),
            FilledButton(
              onPressed: () {
                // Soft delete (data-model-v2): keep the record so a PAST day's
                // percentage still counts the habits active then, and the backup
                // stays complete. [_active] hides it everywhere it matters.
                setState(() => habit.deletedAt = AppClock.now());
                _saveHabits();
                _refreshSmartReminders();
                // Drop the deleted habit's implementation-intention reminder.
                NotificationService().cancelIntentionReminder(habit);
                Navigator.of(context).pop();
              },
              child: Text(l10n.delete),
            ),
          ],
        );
      },
    );
  }

  @override
  void dispose() {
    SyncController.instance.identityTick.removeListener(_onIdentityChanged);
    _liveSub?.cancel();
    _habitsSub?.cancel();
    _pausedSub?.cancel();
    _achSub?.cancel();
    localeNotifier.removeListener(_pushWidget);
    _nameController.dispose();
    _timesPerDayController.dispose();
    _identityController.dispose();
    _miniController.dispose();
    _rewardController.dispose();
    _locationController.dispose();
    _goalController.dispose();
    _confetti.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    final date = AppClock.now();
    final day = date.day.toString().padLeft(2, '0');
    final month = date.month.toString().padLeft(2, '0');
    final year = date.year.toString();

    return LayoutBuilder(
      builder: (context, constraints) {
        const fabSize = 56.0;
        final availableHeight =
            (constraints.maxHeight - fabSize - 24).clamp(1.0, double.infinity);
        final fabTop = 8 + _fabDy * availableHeight;

        return Scaffold(
          appBar: AppBar(
            title: Text(l10n.homeTitle),
            actions: [
              PopupMenuButton<String>(
                icon: const Icon(Icons.language),
                tooltip: l10n.sectionLanguage,
                onSelected: (code) {
                  saveLocalePreference(code);
                  if (mounted) setState(() {});
                },
                itemBuilder: (_) => const [
                  PopupMenuItem(value: 'bg', child: Text('BG · Български')),
                  PopupMenuItem(value: 'en', child: Text('EN · English')),
                  PopupMenuItem(value: 'nl', child: Text('NL · Nederlands')),
                ],
              ),
              const MusicToggleButton(),
              // Labelled entry (not a bare icon) so „Готови навици" is obvious.
              TextButton.icon(
                onPressed: _showTemplates,
                icon: const Icon(Icons.dashboard_customize_outlined, size: 20),
                label: Text(l10n.presetsEntry, overflow: TextOverflow.ellipsis),
                style: TextButton.styleFrom(
                  visualDensity: VisualDensity.compact,
                  padding: const EdgeInsets.symmetric(horizontal: 8),
                ),
              ),
            ],
          ),
          body: Stack(
            children: [
              // Celebration confetti — fired on a perfect day (all habits done).
              Align(
                alignment: Alignment.topCenter,
                child: ConfettiWidget(
                  confettiController: _confetti,
                  blastDirectionality: BlastDirectionality.explosive,
                  emissionFrequency: 0.05,
                  numberOfParticles: 20,
                  maxBlastForce: 18,
                  minBlastForce: 8,
                  gravity: 0.25,
                  colors: const [
                    Color(0xFF00E5FF),
                    Color(0xFF7C4DFF),
                    Color(0xFFFF2D95),
                    Color(0xFFFFC107),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: context.palette.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: context.palette.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      _greetingText(l10n),
                                      style: TextStyle(
                                        fontSize: 19,
                                        fontWeight: FontWeight.w800,
                                        letterSpacing: -0.3,
                                        color: scheme.onSurface,
                                      ),
                                    ),
                                    const SizedBox(height: 2),
                                    Text(
                                      '$day.$month.$year',
                                      style: TextStyle(
                                        fontSize: 13,
                                        color: scheme.onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              ShaderMask(
                                shaderCallback: (r) => LinearGradient(
                                  colors: [
                                    scheme.primary,
                                    scheme.secondary,
                                    scheme.tertiary,
                                  ],
                                ).createShader(r),
                                child: Text(
                                  '${(_dayProgress * 100).round()}%',
                                  style: const TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.w900,
                                    letterSpacing: -1.5,
                                    color: Colors.white,
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          GradientProgressBar(value: _dayProgress, height: 12),
                          const SizedBox(height: 8),
                          Text(
                            l10n.habitsCompletedToday(
                                _completedCount, _active.length),
                            style: TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                              color: scheme.onSurfaceVariant,
                            ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Expanded(
                      child: _active.isEmpty
                          ? _EmptyState(
                              onAdd: _showAddHabitDialog,
                              onTemplate: _showTemplates)
                          : ValueListenableBuilder<HabitViewMode>(
                              valueListenable: viewModeNotifier,
                              builder: (context, viewMode, _) {
                                // Same habit data, two presentations. BOTH call
                                // the SAME shared check-in / undo handlers —
                                // the logic is never duplicated per view.
                                if (viewMode == HabitViewMode.circles) {
                                  return HabitCirclesView(
                                    habits: _active,
                                    onIncrement: _incrementHabit,
                                    onDecrement: _decrementHabit,
                                    onEdit: (h) => _showEditHabitDialog(h),
                                    onAtomic: (h) => _showEditHabitDialog(h,
                                        expandAtomic: true),
                                    onDelete: (h) => _confirmDeleteHabit(h),
                                    onShareStreak: (h) => showStreakSharePreview(
                                        context,
                                        streak: _streak(h),
                                        habitName: h.name),
                                    count: _count,
                                    completed: _completed,
                                    progress: _habitProgress,
                                    streak: _streak,
                                    showHint: !_circlesHintSeen,
                                    onDismissHint: _dismissCirclesHint,
                                  );
                                }
                                return ListView.separated(
                                  padding: const EdgeInsets.only(bottom: 80),
                                  itemCount: _active.length,
                                  separatorBuilder: (_, __) =>
                                      const SizedBox(height: 8),
                                  itemBuilder: (context, index) {
                                    final habit = _active[index];
                                    return HabitRow(
                                      habit: habit,
                                      onIncrement: () => _incrementHabit(habit),
                                      onDecrement: () => _decrementHabit(habit),
                                      onEdit: () => _showEditHabitDialog(habit),
                                      onAtomic: () => _showEditHabitDialog(habit,
                                          expandAtomic: true),
                                      onRaiseGoal: () => _raiseGoal(habit),
                                      onDismissRaiseHint: () =>
                                          _dismissRaiseHint(habit),
                                      onDelete: () => _confirmDeleteHabit(habit),
                                      onShareStreak: () => showStreakSharePreview(
                                          context,
                                          streak: _streak(habit),
                                          habitName: habit.name),
                                      count: _count(habit),
                                      completed: _completed(habit),
                                      progress: _habitProgress(habit),
                                      streak: _streak(habit),
                                      goalCount: _goal(habit),
                                      identityVotes: habit.identity != null
                                          ? votesForIdentity(
                                              habit.identity!, _active)
                                          : 0,
                                      anchorName: _anchorNameFor(habit),
                                    );
                                  },
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),
              Positioned(
                right: 16,
                top: fabTop,
                child: GestureDetector(
                  onPanUpdate: (details) {
                    setState(() {
                      final h = availableHeight;
                      final newTop =
                          (_fabDy * h + details.delta.dy).clamp(0.0, h);
                      _fabDy = newTop / h;
                    });
                  },
                  child: FloatingActionButton.extended(
                    onPressed: _showAddHabitDialog,
                    icon: const Icon(Icons.add),
                    label: Text(l10n.addHabitFab),
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

// ── Empty state ──────────────────────────────────────────────────
class _EmptyState extends StatelessWidget {
  const _EmptyState({required this.onAdd, required this.onTemplate});
  final VoidCallback onAdd;
  final VoidCallback onTemplate;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.emoji_nature_outlined,
              size: 64, color: scheme.onSurfaceVariant.withValues(alpha: 0.5)),
          const SizedBox(height: 16),
          Text(
            l10n.emptyTitle,
            style: TextStyle(
                color: scheme.onSurface,
                fontSize: 16,
                fontWeight: FontWeight.w600),
          ),
          const SizedBox(height: 8),
          Text(
            l10n.emptySubtitle,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onTemplate,
            icon: const Icon(Icons.dashboard_customize_outlined),
            label: Text(l10n.presetsEntry),
          ),
        ],
      ),
    );
  }
}

// Normalizes a habit name for duplicate detection (case/space-insensitive).
String _normName(String s) => s.trim().toLowerCase();

// ── Templates bottom sheet ───────────────────────────────────────
class _TemplatesSheet extends StatelessWidget {
  const _TemplatesSheet({
    required this.onOpen,
    required this.existingNames,
    this.bottomPad = 0,
  });
  final void Function(HabitTemplate) onOpen;
  final Set<String> existingNames;
  final double bottomPad;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomPad),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: SizedBox(
              width: 36,
              height: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.palette.border,
                  borderRadius: const BorderRadius.all(Radius.circular(2)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.packsTitle,
            style: TextStyle(
                color: scheme.onSurface,
                fontSize: 18,
                fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            l10n.packsSubtitle,
            style: TextStyle(color: scheme.onSurfaceVariant, fontSize: 13),
          ),
          const SizedBox(height: 16),
          // Packs grouped under their goal headers (energy/sleep/mind/…).
          ...habitGoalOrder.expand<Widget>((goal) {
            final packs =
                habitTemplates.where((t) => t.goal == goal).toList();
            if (packs.isEmpty) return const <Widget>[];
            return [
              Padding(
                padding: const EdgeInsets.only(top: 6, bottom: 8, left: 2),
                child: Text(
                  goalName(l10n, goal).toUpperCase(),
                  style: TextStyle(
                    color: scheme.primary,
                    fontSize: 11,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1.0,
                  ),
                ),
              ),
              ...packs.map((t) {
                final habits = t.buildHabits(l10n);
                final added = habits
                    .where((h) => existingNames.contains(_normName(h.name)))
                    .length;
                return _TemplateRow(
                  t: t,
                  total: habits.length,
                  added: added,
                  onOpen: () => onOpen(t),
                );
              }),
            ];
          }),
        ],
      ),
    );
  }
}

class _TemplateRow extends StatelessWidget {
  const _TemplateRow({
    required this.t,
    required this.total,
    required this.added,
    required this.onOpen,
  });
  final HabitTemplate t;
  final int total;
  final int added;
  final VoidCallback onOpen;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final l10n = AppLocalizations.of(context);
    final allAdded = added == total;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Material(
        color: context.palette.cardAlt,
        borderRadius: BorderRadius.circular(16),
        child: InkWell(
          onTap: onOpen,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: context.palette.border),
            ),
            child: ListTile(
              contentPadding:
                  const EdgeInsets.symmetric(horizontal: 14, vertical: 4),
              leading: Container(
                width: 42,
                height: 42,
                decoration: BoxDecoration(
                  color: t.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(t.icon, color: t.color, size: 24),
              ),
              title: Text(templateName(l10n, t.id),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      color: scheme.onSurface,
                      fontWeight: FontWeight.w600,
                      fontSize: 14)),
              subtitle: Text(
                allAdded
                    ? l10n.allHabitsAdded(total)
                    : added > 0
                        ? l10n.packSomeAdded(total, added)
                        : l10n.packDescCount(
                            templateDescription(l10n, t.id), total),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                    color: allAdded ? t.color : scheme.onSurfaceVariant,
                    fontSize: 12),
              ),
              trailing: allAdded
                  ? Icon(Icons.check_circle, color: t.color, size: 22)
                  : Icon(Icons.chevron_right,
                      color: scheme.onSurfaceVariant, size: 22),
            ),
          ),
        ),
      ),
    );
  }
}

// ── Template detail sheet (lists a pack's habits + Add/Exit) ──────
class _TemplateDetailSheet extends StatelessWidget {
  const _TemplateDetailSheet({
    required this.template,
    required this.existingNames,
    required this.onAdd,
    required this.onExit,
    this.bottomPad = 0,
  });
  final HabitTemplate template;
  final Set<String> existingNames;
  final VoidCallback onAdd;
  final VoidCallback onExit;
  final double bottomPad;

  @override
  Widget build(BuildContext context) {
    final scheme = context.scheme;
    final l10n = AppLocalizations.of(context);
    final habits = template.buildHabits(l10n);
    final toAdd =
        habits.where((h) => !existingNames.contains(_normName(h.name))).length;

    return Padding(
      padding: EdgeInsets.fromLTRB(16, 16, 16, 16 + bottomPad),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Center(
            child: SizedBox(
              width: 36,
              height: 4,
              child: DecoratedBox(
                decoration: BoxDecoration(
                  color: context.palette.border,
                  borderRadius: const BorderRadius.all(Radius.circular(2)),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: template.color.withValues(alpha: 0.15),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(template.icon, color: template.color, size: 26),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(templateName(l10n, template.id),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: scheme.onSurface,
                            fontSize: 18,
                            fontWeight: FontWeight.w700)),
                    Text(templateDescription(l10n, template.id),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                            color: scheme.onSurfaceVariant, fontSize: 13)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                children: template.presets.map((p) {
                  final h = p.build(l10n);
                  final desc = p.description(l10n);
                  final already = existingNames.contains(_normName(h.name));
                  final c = h.color ?? scheme.primary;
                  return Padding(
                    padding: const EdgeInsets.only(bottom: 8),
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 12, vertical: 10),
                      decoration: BoxDecoration(
                        color: context.palette.cardAlt,
                        borderRadius: BorderRadius.circular(14),
                        border: Border.all(color: context.palette.border),
                      ),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: c.withValues(alpha: 0.15),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Icon(h.icon ?? Icons.check_circle,
                                color: c, size: 18),
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(h.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: scheme.onSurface,
                                        fontSize: 14,
                                        fontWeight: FontWeight.w600)),
                                const SizedBox(height: 3),
                                // 2-line „why it helps".
                                Text(desc,
                                    maxLines: 2,
                                    overflow: TextOverflow.ellipsis,
                                    style: TextStyle(
                                        color: scheme.onSurfaceVariant,
                                        fontSize: 11.5,
                                        height: 1.25)),
                                const SizedBox(height: 4),
                                // Suggested frequency.
                                Text(l10n.timesPerDayShort(h.timesPerDay),
                                    style: TextStyle(
                                        color: c,
                                        fontSize: 11,
                                        fontWeight: FontWeight.w700)),
                              ],
                            ),
                          ),
                          if (already)
                            Icon(Icons.check_circle,
                                color: c.withValues(alpha: 0.9), size: 20),
                        ],
                      ),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: OutlinedButton(
                  onPressed: onExit,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: scheme.onSurfaceVariant,
                    side: BorderSide(color: context.palette.border),
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(l10n.exitBtn),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                flex: 2,
                child: FilledButton(
                  onPressed: toAdd == 0 ? null : onAdd,
                  style: FilledButton.styleFrom(
                    backgroundColor: template.color,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12)),
                  ),
                  child: Text(
                    toAdd == 0 ? l10n.allAddedShort : l10n.addN(toAdd),
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

// ── "Make it stick" sentence section ─────────────────────────────
// The optional "Atomic Habits" fields, presented as a fill-in-the-blank
// sentence of tappable pills (mockup: navici-create-habit-mockup.html).
// Collapsed by default; each pill opens the appropriate editor (text + chips,
// time picker, or anchor list). Empty pills are dashed "+" placeholders and a
// null value stays valid. No model fields are added here — it only restyles
// the existing controllers/notifiers passed down from the sheet.
class _StickSection extends StatefulWidget {
  const _StickSection({
    required this.identityController,
    required this.miniController,
    required this.rewardController,
    required this.locationController,
    required this.intentionMinutes,
    required this.goalController,
    required this.goalPeriod,
    required this.suggestions,
    required this.otherHabits,
    required this.afterHabitId,
    this.initiallyExpanded = false,
  });

  final TextEditingController identityController;
  final TextEditingController miniController;
  final TextEditingController rewardController;
  final TextEditingController locationController;
  final ValueNotifier<int?> intentionMinutes;
  // Numeric goal: the target number lives in [goalController], the period
  // ('year'|'month'|'ongoing', or null for no goal) in [goalPeriod].
  final TextEditingController goalController;
  final ValueNotifier<String?> goalPeriod;
  final List<String> suggestions;
  final List<Habit> otherHabits;
  final ValueNotifier<String?> afterHabitId;
  final bool initiallyExpanded;

  @override
  State<_StickSection> createState() => _StickSectionState();
}

class _StickSectionState extends State<_StickSection> {
  late bool _open = widget.initiallyExpanded;

  void _refresh() {
    if (mounted) setState(() {});
  }

  String? get _anchorName {
    final id = widget.afterHabitId.value;
    if (id == null) return null;
    for (final h in widget.otherHabits) {
      if (h.id == id) return h.name;
    }
    return null;
  }

  // True when NONE of the optional "stick" fields are filled. Drives the
  // invite banner, which should only nudge an untouched, collapsed section.
  bool get _allPillsEmpty =>
      widget.identityController.text.trim().isEmpty &&
      widget.miniController.text.trim().isEmpty &&
      widget.rewardController.text.trim().isEmpty &&
      widget.locationController.text.trim().isEmpty &&
      widget.intentionMinutes.value == null &&
      widget.afterHabitId.value == null &&
      (int.tryParse(widget.goalController.text.trim()) ?? 0) <= 0;

  // Gentle, on-brand nudge shown above the collapsed "stick" header so
  // first-time users discover the optional Atomic-Habits fields. Tapping it
  // expands the section (same action as tapping the header).
  Widget _buildInviteBanner(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final scheme = Theme.of(context).colorScheme;
    const cyan = Color(0xFF00E5FF);
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () {
          if (!_open) AnalyticsService.instance.atomicSectionOpened();
          setState(() => _open = true);
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 9),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: [
                cyan.withValues(alpha: 0.16),
                cyan.withValues(alpha: 0.05),
              ],
            ),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: cyan.withValues(alpha: 0.35)),
          ),
          child: Text(
            l10n.stickBanner,
            style: TextStyle(
              fontSize: 12.5,
              fontWeight: FontWeight.w600,
              color: scheme.onSurface,
            ),
          ),
        ),
      ),
    );
  }

  // Nested bottom sheet with a text field (+ optional identity chips).
  Future<void> _editText(
    String title,
    TextEditingController controller, {
    String? hint,
    String? why,
    List<String> chips = const [],
    bool numeric = false,
  }) async {
    // Bind directly to the caller's controller (owned by HomeScreenState). A
    // throwaway controller disposed right after the await would repeat the
    // ROUND-3 crash (clearComposing on a disposed controller during the sheet's
    // exit). The sheet always commits on close, so there is no cancel to lose.
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final l10n = AppLocalizations.of(ctx);
        return Padding(
          padding:
              EdgeInsets.only(bottom: MediaQuery.of(ctx).viewInsets.bottom),
          child: StatefulBuilder(
            builder: (ctx, setLocal) {
              return Padding(
                padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: Theme.of(ctx)
                          .textTheme
                          .titleMedium
                          ?.copyWith(fontWeight: FontWeight.w700),
                    ),
                    // Optional one-line "why" under the title (Atomic-Habits
                    // rationale), only for the dialogs that pass it.
                    if (why != null) ...[
                      const SizedBox(height: 6),
                      Text(
                        why,
                        style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                              color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                    const SizedBox(height: 14),
                    TextField(
                      controller: controller,
                      autofocus: true,
                      keyboardType:
                          numeric ? TextInputType.number : TextInputType.text,
                      inputFormatters: numeric
                          ? [FilteringTextInputFormatter.digitsOnly]
                          : null,
                      textCapitalization: numeric
                          ? TextCapitalization.none
                          : TextCapitalization.sentences,
                      decoration: InputDecoration(hintText: hint),
                      onSubmitted: (_) => Navigator.of(ctx).pop(),
                    ),
                    if (chips.isNotEmpty) ...[
                      const SizedBox(height: 12),
                      Wrap(
                        spacing: 8,
                        runSpacing: 6,
                        children: [
                          for (final c in chips)
                            ActionChip(
                              label: Text(c),
                              onPressed: () {
                                controller.text = c;
                                controller.selection =
                                    TextSelection.collapsed(offset: c.length);
                                setLocal(() {});
                              },
                            ),
                        ],
                      ),
                    ],
                    const SizedBox(height: 18),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton(
                        style: FilledButton.styleFrom(
                          backgroundColor: context.palette.accentViolet,
                          foregroundColor: Colors.white,
                        ),
                        onPressed: () => Navigator.of(ctx).pop(),
                        child: Text(l10n.editDone),
                      ),
                    ),
                  ],
                ),
              );
            },
          ),
        );
      },
    );
    controller.text = controller.text.trim();
    _refresh();
  }

  // Time pill: choose (reuses showTimePicker) or remove.
  Future<void> _editTime() async {
    final l10n = AppLocalizations.of(context);
    final cur = widget.intentionMinutes.value;
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.palette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                leading: const Icon(Icons.schedule),
                title: Text(l10n.timePickChoose),
                onTap: () async {
                  Navigator.of(ctx).pop();
                  final initial = cur != null
                      ? TimeOfDay(hour: cur ~/ 60, minute: cur % 60)
                      : TimeOfDay.now();
                  final picked = await showTimePicker(
                    context: context,
                    initialTime: initial,
                  );
                  if (picked != null) {
                    widget.intentionMinutes.value =
                        picked.hour * 60 + picked.minute;
                    _refresh();
                  }
                },
              ),
              if (cur != null)
                ListTile(
                  leading: const Icon(Icons.close),
                  title: Text(l10n.timeRemove),
                  onTap: () {
                    widget.intentionMinutes.value = null;
                    Navigator.of(ctx).pop();
                    _refresh();
                  },
                ),
            ],
          ),
        );
      },
    );
  }

  // Anchor pill: pick one of the other habits (keeps ID) or "none".
  Future<void> _editAnchor() async {
    final l10n = AppLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final current = widget.afterHabitId.value;
        return SafeArea(
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(ctx).size.height * 0.6,
            ),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 8),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 8),
                  child: Text(
                    l10n.editAnchorTitle,
                    style: Theme.of(ctx)
                        .textTheme
                        .titleMedium
                        ?.copyWith(fontWeight: FontWeight.w700),
                  ),
                ),
                // Why habit stacking works + a concrete worked example, shown
                // as helper text above the real choice list (list unchanged).
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 10),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.stackWhy,
                        style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                              color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                            ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        l10n.stackExample,
                        style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                              color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                              fontStyle: FontStyle.italic,
                            ),
                      ),
                    ],
                  ),
                ),
                ListTile(
                  title: Text(l10n.stackAfterNone),
                  trailing: current == null
                      ? Icon(Icons.check, color: context.palette.accentViolet)
                      : null,
                  onTap: () {
                    widget.afterHabitId.value = null;
                    Navigator.of(ctx).pop();
                    _refresh();
                  },
                ),
                for (final h in widget.otherHabits)
                  ListTile(
                    title: Text(h.name, overflow: TextOverflow.ellipsis),
                    trailing: current == h.id
                        ? Icon(Icons.check,
                            color: context.palette.accentViolet)
                        : null,
                    onTap: () {
                      widget.afterHabitId.value = h.id;
                      Navigator.of(ctx).pop();
                      _refresh();
                    },
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  // Numeric goal target editor. Keeps target and period consistent: a valid
  // positive number defaults the period to 'year' when none is picked; an
  // empty/invalid value clears both so there is no half-set goal.
  Future<void> _editGoalTarget() async {
    final l10n = AppLocalizations.of(context);
    await _editText(
      l10n.editGoalTitle,
      widget.goalController,
      hint: l10n.goalTargetHint,
      numeric: true,
    );
    final n = int.tryParse(widget.goalController.text.trim());
    if (n != null && n > 0) {
      widget.goalPeriod.value ??= 'year';
    } else {
      widget.goalController.text = '';
      widget.goalPeriod.value = null;
    }
    _refresh();
  }

  // Goal period picker: Year / Month / Total (ongoing).
  Future<void> _editGoalPeriod() async {
    final l10n = AppLocalizations.of(context);
    await showModalBottomSheet<void>(
      context: context,
      backgroundColor: context.palette.card,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (ctx) {
        final current = widget.goalPeriod.value;
        Widget tile(String value, String label) => ListTile(
              title: Text(label),
              trailing: current == value
                  ? Icon(Icons.check, color: context.palette.accentViolet)
                  : null,
              onTap: () {
                widget.goalPeriod.value = value;
                Navigator.of(ctx).pop();
                _refresh();
              },
            );
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
                child: Text(
                  l10n.editGoalPeriodTitle,
                  style: Theme.of(ctx)
                      .textTheme
                      .titleMedium
                      ?.copyWith(fontWeight: FontWeight.w700),
                ),
              ),
              tile('year', l10n.goalPeriodYear),
              tile('month', l10n.goalPeriodMonth),
              tile('ongoing', l10n.goalPeriodOngoing),
            ],
          ),
        );
      },
    );
  }

  // Display label for the period pill; falls back to 'Year' as the default.
  String _goalPeriodLabel(AppLocalizations l10n) {
    switch (widget.goalPeriod.value) {
      case 'month':
        return l10n.goalPeriodMonth;
      case 'ongoing':
        return l10n.goalPeriodOngoing;
      default:
        return l10n.goalPeriodYear;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final scheme = Theme.of(context).colorScheme;
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    final anim =
        reduceMotion ? Duration.zero : const Duration(milliseconds: 250);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        // Invite banner: only while collapsed AND nothing filled yet.
        if (!_open && _allPillsEmpty) _buildInviteBanner(context),
        InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: () {
            final willOpen = !_open;
            if (willOpen) AnalyticsService.instance.atomicSectionOpened();
            setState(() => _open = willOpen);
          },
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
            child: Row(
              children: [
                Container(
                  width: 8,
                  height: 8,
                  decoration: BoxDecoration(
                    color: palette.accentGold,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.stickTitle,
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: scheme.onSurface,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        l10n.stickSubtitle,
                        style: TextStyle(
                          fontSize: 12,
                          color: scheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
                AnimatedRotation(
                  turns: _open ? 0.5 : 0,
                  duration: anim,
                  child: Icon(Icons.keyboard_arrow_down,
                      color: scheme.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ),
        AnimatedSize(
          duration: anim,
          curve: Curves.easeOutCubic,
          alignment: Alignment.topCenter,
          child: _open
              ? _sentenceCard(context)
              : const SizedBox(width: double.infinity),
        ),
      ],
    );
  }

  Widget _sentenceCard(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final scheme = Theme.of(context).colorScheme;

    final identity = widget.identityController.text.trim();
    final place = widget.locationController.text.trim();
    final mini = widget.miniController.text.trim();
    final reward = widget.rewardController.text.trim();
    final mins = widget.intentionMinutes.value;
    final anchor = _anchorName;
    final goalRaw = int.tryParse(widget.goalController.text.trim());
    final goalTarget = (goalRaw != null && goalRaw > 0) ? goalRaw : null;
    final goalPeriodVal = widget.goalPeriod.value;

    return Padding(
      padding: const EdgeInsets.only(top: 10),
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(18),
        decoration: BoxDecoration(
          color: palette.card,
          borderRadius: BorderRadius.circular(22),
          border: Border.all(color: palette.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _line([
              _lead(l10n.sentBecome, scheme),
              _Pill(
                label: identity.isEmpty ? l10n.pillIdentityEmpty : identity,
                kind: _PillKind.gold,
                empty: identity.isEmpty,
                onTap: () => _editText(
                  l10n.editIdentityTitle,
                  widget.identityController,
                  hint: l10n.identityHint,
                  chips: widget.suggestions,
                ),
              ),
            ]),
            _line([
              _lead(l10n.sentWill, scheme),
              // "това" — refers to the habit; deliberately plain, not a pill,
              // so it reads as a sentence and isn't tappable.
              _plain(l10n.pillNameFallback, scheme),
              _plain(l10n.sentInTime, scheme),
              _Pill(
                label: mins != null ? _fmtMinutes(mins) : l10n.pillTimeEmpty,
                kind: _PillKind.violet,
                empty: mins == null,
                onTap: _editTime,
              ),
              _plain(l10n.sentAtPlace, scheme),
              _Pill(
                label: place.isEmpty ? l10n.pillPlaceEmpty : place,
                kind: _PillKind.violet,
                empty: place.isEmpty,
                onTap: () => _editText(
                  l10n.editPlaceTitle,
                  widget.locationController,
                  hint: l10n.intentionPlaceHint,
                ),
              ),
            ]),
            if (widget.otherHabits.isNotEmpty)
              _line([
                _lead(l10n.sentAfter, scheme),
                _Pill(
                  label: anchor ?? l10n.pillAnchorEmpty,
                  kind: _PillKind.violet,
                  empty: anchor == null,
                  onTap: _editAnchor,
                ),
              ]),
            _line([
              _lead(l10n.sentHardDay, scheme),
              _Pill(
                label: mini.isEmpty ? l10n.pillMiniEmpty : mini,
                kind: _PillKind.green,
                empty: mini.isEmpty,
                onTap: () => _editText(
                  l10n.editMiniTitle,
                  widget.miniController,
                  hint: l10n.miniVersionHint,
                  why: l10n.miniWhy,
                ),
              ),
            ]),
            _line([
              _lead(l10n.sentThen, scheme),
              _Pill(
                label: reward.isEmpty ? l10n.pillRewardEmpty : reward,
                kind: _PillKind.violet,
                empty: reward.isEmpty,
                onTap: () => _editText(
                  l10n.editRewardTitle,
                  widget.rewardController,
                  hint: l10n.rewardHint,
                  why: l10n.rewardWhy,
                ),
              ),
            ]),
            // Quantitative goal: "GOAL [24] per [Year]". Distinct from the
            // qualitative identity vote above.
            _line([
              _lead(l10n.sentGoal, scheme),
              _Pill(
                label: goalTarget != null ? '$goalTarget' : l10n.pillGoalEmpty,
                kind: _PillKind.violet,
                empty: goalTarget == null,
                onTap: _editGoalTarget,
              ),
              _plain(l10n.sentGoalPer, scheme),
              _Pill(
                label: _goalPeriodLabel(l10n),
                kind: _PillKind.violet,
                empty: goalTarget == null,
                onTap: _editGoalPeriod,
              ),
            ]),
            // For a calendar-period goal, warn up front that counting starts
            // now so an existing habit showing "0 / N" doesn't look like lost
            // data.
            if (goalTarget != null &&
                (goalPeriodVal == 'year' || goalPeriodVal == 'month'))
              Padding(
                padding: const EdgeInsets.only(left: 4, top: 2, bottom: 2),
                child: Text(
                  l10n.goalCountFromNow,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontStyle: FontStyle.italic,
                    color: scheme.onSurfaceVariant,
                  ),
                ),
              ),
            if (identity.isNotEmpty) ...[
              const SizedBox(height: 14),
              Container(
                padding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 11),
                decoration: BoxDecoration(
                  color: palette.accentGoldSoft,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 8, vertical: 3),
                      decoration: BoxDecoration(
                        color: palette.accentGold,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: Text(
                        l10n.voteBadge,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 11,
                          fontWeight: FontWeight.w800,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        l10n.voteTagText(identity),
                        style: TextStyle(
                          fontSize: 13,
                          color: palette.accentGold,
                          fontWeight: FontWeight.w600,
                          height: 1.35,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 14),
            Text(
              l10n.stickHint,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 12,
                height: 1.4,
                color: scheme.onSurfaceVariant.withValues(alpha: 0.9),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _line(List<Widget> children) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 3),
        child: Wrap(
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: 6,
          runSpacing: 6,
          children: children,
        ),
      );

  Widget _lead(String text, ColorScheme scheme) => Text(
        text.toUpperCase(),
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w700,
          letterSpacing: 0.6,
          color: scheme.onSurfaceVariant,
        ),
      );

  Widget _plain(String text, ColorScheme scheme) => Text(
        text,
        style: TextStyle(fontSize: 16, color: scheme.onSurface),
      );
}

enum _PillKind { violet, gold, green }

// A sentence "blank": a filled accent pill when it has a value, or a dashed
// "+" placeholder when empty (a null value stays valid). Tapping opens the
// field's editor.
class _Pill extends StatelessWidget {
  const _Pill({
    required this.label,
    required this.kind,
    required this.empty,
    this.onTap,
  });

  final String label;
  final _PillKind kind;
  final bool empty;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final scheme = Theme.of(context).colorScheme;
    final faint = scheme.onSurfaceVariant.withValues(alpha: 0.6);

    if (empty) {
      return GestureDetector(
        onTap: onTap,
        child: CustomPaint(
          painter: _DashedRectPainter(color: faint),
          child: Container(
            constraints: const BoxConstraints(minHeight: 36),
            alignment: Alignment.center,
            padding:
                const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.add, size: 16, color: faint),
                const SizedBox(width: 2),
                Text(label, style: TextStyle(fontSize: 15, color: faint)),
              ],
            ),
          ),
        ),
      );
    }

    late final Color bg;
    late final Color fg;
    switch (kind) {
      case _PillKind.violet:
        bg = palette.accentVioletSoft;
        fg = palette.accentViolet;
        break;
      case _PillKind.gold:
        bg = palette.accentGoldSoft;
        fg = palette.accentGold;
        break;
      case _PillKind.green:
        bg = palette.accentGreenSoft;
        fg = palette.accentGreen;
        break;
    }
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(11),
      child: InkWell(
        borderRadius: BorderRadius.circular(11),
        onTap: onTap,
        child: Container(
          constraints: const BoxConstraints(minHeight: 36),
          alignment: Alignment.center,
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
          child: Text(
            label,
            style: TextStyle(
              fontSize: 16,
              fontWeight: kind == _PillKind.gold
                  ? FontWeight.w700
                  : FontWeight.w600,
              color: fg,
            ),
          ),
        ),
      ),
    );
  }
}

// The essentials icon in a rounded, soft-tinted square. Tappable on add to open
// the icon picker; static (non-editable) on edit.
class _IconSquare extends StatelessWidget {
  const _IconSquare({required this.icon, required this.color, this.onTap});

  final IconData icon;
  final Color color;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final square = Container(
      width: 56,
      height: 56,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Icon(icon, size: 26, color: color),
    );
    if (onTap == null) return square;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        borderRadius: BorderRadius.circular(18),
        onTap: onTap,
        child: square,
      ),
    );
  }
}

// Compact −/value/+ stepper for timesPerDay (min 1). 44px tap targets.
class _Stepper extends StatelessWidget {
  const _Stepper({required this.value, required this.onChanged});

  final int value;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final scheme = Theme.of(context).colorScheme;
    Widget btn(IconData ic, VoidCallback? onTap) => InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            width: 44,
            height: 44,
            child: Icon(
              ic,
              size: 20,
              color: onTap == null
                  ? scheme.onSurface.withValues(alpha: 0.25)
                  : scheme.onSurface,
            ),
          ),
        );
    return Material(
      color: palette.surfaceMuted,
      borderRadius: BorderRadius.circular(14),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          btn(Icons.remove, value > 1 ? () => onChanged(value - 1) : null),
          SizedBox(
            width: 28,
            child: Text(
              '$value',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w700,
                color: scheme.onSurface,
              ),
            ),
          ),
          btn(Icons.add, () => onChanged(value + 1)),
        ],
      ),
    );
  }
}

// Label above the count stepper, worded for the chosen frequency unit.
String _freqCountLabel(AppLocalizations l10n, String unit) {
  switch (unit) {
    case 'week':
      return l10n.freqCountWeek;
    case 'month':
      return l10n.freqCountMonth;
    default:
      return l10n.freqCountDay;
  }
}

// Short period word appended to a habit-row counter for non-daily habits
// (e.g. "2 / 3 седмично"). Empty for daily habits.
String _freqSuffix(AppLocalizations l10n, String unit) {
  switch (unit) {
    case 'week':
      return ' ${l10n.freqWeeklyShort}';
    case 'month':
      return ' ${l10n.freqMonthlyShort}';
    default:
      return '';
  }
}

// Scope word for a habit's current-period counter ("днес"/"тази седмица"/
// "този месец"), shown next to it when a goal is set so the recurring rhythm
// reads distinctly from the cumulative goal.
String _periodScopeLabel(AppLocalizations l10n, String unit) {
  switch (unit) {
    case 'week':
      return l10n.periodScopeWeek;
    case 'month':
      return l10n.periodScopeMonth;
    default:
      return l10n.periodScopeDay;
  }
}

// Segmented day/week/month picker for a habit's frequency unit, styled like the
// mockup: a muted track with the selected segment raised in the card colour.
class _FreqUnitSegment extends StatelessWidget {
  const _FreqUnitSegment({required this.value, required this.onChanged});

  final String value;
  final ValueChanged<String> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final palette = context.palette;
    final scheme = Theme.of(context).colorScheme;
    final items = <(String, String)>[
      ('day', l10n.freqDay),
      ('week', l10n.freqWeek),
      ('month', l10n.freqMonth),
    ];
    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: palette.surfaceMuted,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          for (final (unit, label) in items)
            Expanded(
              child: GestureDetector(
                onTap: () => onChanged(unit),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  height: 40,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: unit == value ? palette.card : Colors.transparent,
                    borderRadius: BorderRadius.circular(11),
                    boxShadow: unit == value
                        ? [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.08),
                              blurRadius: 6,
                              offset: const Offset(0, 2),
                            ),
                          ]
                        : null,
                  ),
                  child: Text(
                    label,
                    style: TextStyle(
                      fontSize: 13.5,
                      fontWeight: FontWeight.w600,
                      color: unit == value
                          ? palette.accentViolet
                          : scheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

// Dashed rounded-rect border for the empty ("+") pills.
class _DashedRectPainter extends CustomPainter {
  _DashedRectPainter({required this.color});

  final Color color;
  static const double radius = 11;
  static const double dash = 4;
  static const double gap = 3;
  static const double strokeWidth = 1.5;

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    final rrect =
        RRect.fromRectAndRadius(Offset.zero & size, Radius.circular(radius));
    final source = Path()..addRRect(rrect);
    final dashed = Path();
    for (final metric in source.computeMetrics()) {
      var d = 0.0;
      while (d < metric.length) {
        final remaining = metric.length - d;
        final len = remaining < dash ? remaining : dash;
        dashed.addPath(metric.extractPath(d, d + len), Offset.zero);
        d += dash + gap;
      }
    }
    canvas.drawPath(dashed, paint);
  }

  @override
  bool shouldRepaint(covariant _DashedRectPainter old) => old.color != color;
}

// Formats minutes-since-midnight as a zero-padded HH:mm clock time.
String _fmtMinutes(int minutes) {
  final h = (minutes ~/ 60).toString().padLeft(2, '0');
  final m = (minutes % 60).toString().padLeft(2, '0');
  return '$h:$m';
}

class HabitRow extends StatelessWidget {
  const HabitRow({
    super.key,
    required this.habit,
    required this.onIncrement,
    required this.onDecrement,
    required this.onEdit,
    required this.onDelete,
    required this.onAtomic,
    required this.onRaiseGoal,
    required this.onDismissRaiseHint,
    required this.onShareStreak,
    required this.count,
    required this.completed,
    required this.progress,
    required this.streak,
    required this.goalCount,
    this.identityVotes = 0,
    this.anchorName,
  });

  final Habit habit;
  // data-model-v2: progress is computed from the by-date map by the parent and
  // passed in — HabitRow never reads a completedTimes counter or a stored streak.
  final int count; // today's period count
  final bool completed; // isCompleted for the period
  final double progress; // 0..1
  final int streak; // computed per-habit streak
  final int goalCount; // goal progress (0 when no goal)
  final VoidCallback onIncrement;
  final VoidCallback onDecrement;
  final VoidCallback onEdit;
  final VoidCallback onDelete;
  final VoidCallback onShareStreak;
  // Opens the edit dialog with the "Atomic Habits" section expanded.
  final VoidCallback onAtomic;
  // Over-achievement hint actions: raise the goal (opens edit focused on the
  // goal, pre-filled with a suggestion) / dismiss the hint for this target.
  final VoidCallback onRaiseGoal;
  final VoidCallback onDismissRaiseHint;
  // Live-computed votes for this habit's identity (sum across matching habits).
  final int identityVotes;
  // Resolved name of the stacking anchor, or null if none / anchor deleted.
  final String? anchorName;

  // A brighter, MORE saturated variant of [c] used for the vivid fill stop.
  // Shifting lightness up via HSL (instead of mixing toward white) keeps the
  // colour vivid rather than washed-out.
  static Color _vivid(Color c) {
    final h = HSLColor.fromColor(c);
    return h
        .withSaturation((h.saturation + 0.25).clamp(0.0, 1.0))
        .withLightness((h.lightness + 0.12).clamp(0.0, 1.0))
        .toColor();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final l10n = AppLocalizations.of(context);
    // A goal keeps "+" enabled past the period target (extra check-ins count
    // toward the goal). Without a goal the period cap disables it.
    final canIncrement = count < habit.timesPerDay || habit.hasGoal;
    final canDecrement = count > 0;
    final baseColor = habit.color ?? colorScheme.primary;
    final p = progress;
    final isCompleted = completed;

    return Container(
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCompleted
              ? baseColor.withValues(alpha: 0.55)
              : context.palette.border,
          width: isCompleted ? 1.5 : 1.0,
        ),
      ),
      child: Stack(
        children: [
          // Whole rectangle always carries the habit's colour …
          Positioned.fill(
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: baseColor.withValues(alpha: 0.14),
                borderRadius: BorderRadius.circular(16),
              ),
            ),
          ),
          // … and a vivid gradient fills it left→right as the habit progresses.
          Positioned.fill(
            child: ClipRRect(
              borderRadius: BorderRadius.circular(16),
              child: Align(
                alignment: Alignment.centerLeft,
                child: FractionallySizedBox(
                  widthFactor: p == 0 ? 0.001 : p,
                  child: AnimatedContainer(
                    duration: const Duration(milliseconds: 300),
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        colors: [
                          baseColor.withValues(alpha: 0.55),
                          _vivid(baseColor).withValues(alpha: 0.85),
                        ],
                        begin: Alignment.centerLeft,
                        end: Alignment.centerRight,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 10, 6, 10),
            child: Row(
              children: [
                Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    // "Standard" view = the pre-7d385d7 card design: a soft,
                    // translucent same-hue tile with the glyph in the habit
                    // colour. (The solid-tile variant lives on in git history.)
                    color: baseColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    habit.icon ?? Icons.check_circle,
                    size: 18,
                    color: baseColor,
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Text(
                        habit.name,
                        style: TextStyle(
                          fontSize: 13,
                          fontWeight: FontWeight.w600,
                          color: colorScheme.onSurface,
                          height: 1.25,
                        ),
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                      ),
                      const SizedBox(height: 3),
                      Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Flexible(
                            child: Text(
                              // With a goal set, tag the counter with its period
                              // scope ("днес"/"тази седмица"/"този месец") so it
                              // reads as the recurring rhythm, distinct from the
                              // cumulative "🎯 goal" line below.
                              // Always tag a weekly/monthly habit with its period
                              // scope ("· тази седмица" / "· този месец") so a
                              // habit that's done for the WEEK doesn't read like a
                              // stale daily checkmark left over from yesterday.
                              habit.frequencyUnit != 'day'
                                  ? '$count / ${habit.timesPerDay}'
                                      ' · ${_periodScopeLabel(l10n, habit.frequencyUnit)}'
                                  : '$count / ${habit.timesPerDay}'
                                      '${_freqSuffix(l10n, habit.frequencyUnit)}',
                              style: TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color:
                                    colorScheme.onSurface.withValues(alpha: 0.8),
                              ),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                            ),
                          ),
                          if (streak > 0) ...[
                            const SizedBox(width: 8),
                            Text(
                              '🔥 $streak',
                              style: const TextStyle(
                                fontSize: 12,
                                fontWeight: FontWeight.w700,
                                color: Color(0xFFF57C00),
                              ),
                            ),
                          ],
                        ],
                      ),
                      // 2-minute rule: an easy tappable option shown only while
                      // the habit is unfinished. Tapping counts as a normal
                      // check-in (same as "+"), keeping the streak alive.
                      if (habit.miniVersion != null && !isCompleted) ...[
                        const SizedBox(height: 5),
                        Tooltip(
                          message: l10n.miniVersionTooltip,
                          child: InkWell(
                            onTap: onIncrement,
                            borderRadius: BorderRadius.circular(8),
                            child: Container(
                              padding: const EdgeInsets.symmetric(
                                  horizontal: 8, vertical: 3),
                              decoration: BoxDecoration(
                                color: baseColor.withValues(alpha: 0.16),
                                borderRadius: BorderRadius.circular(8),
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Icon(Icons.bolt, size: 13, color: baseColor),
                                  const SizedBox(width: 3),
                                  Flexible(
                                    child: Text(
                                      habit.miniVersion!,
                                      style: TextStyle(
                                        fontSize: 11,
                                        fontWeight: FontWeight.w600,
                                        color: colorScheme.onSurface
                                            .withValues(alpha: 0.75),
                                      ),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ],
                      // "Гласувал си N пъти за 'identity'" — the habit's identity
                      // detail, shown on the card only when an identity is set.
                      if (habit.identity != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          l10n.identityVotesLine(identityVotes, habit.identity!),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      // "След „anchor“" — habit stacking link (only when the
                      // anchor still exists).
                      if (anchorName != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          l10n.stackAfterCard(anchorName!),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      // "🎁 Награда: …" — temptation bundling reward, shown on
                      // the card only when a reward is set.
                      if (habit.rewardAfter != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          l10n.rewardCard(habit.rewardAfter!),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      // "🕒 в HH:mm · място" — implementation intention time
                      // (and place), shown when a time is set.
                      if (habit.intentionMinutes != null) ...[
                        const SizedBox(height: 3),
                        Text(
                          habit.location != null
                              ? l10n.intentionCardPlace(
                                  _fmtMinutes(habit.intentionMinutes!),
                                  habit.location!)
                              : l10n.intentionCard(
                                  _fmtMinutes(habit.intentionMinutes!)),
                          style: TextStyle(
                            fontSize: 11,
                            fontWeight: FontWeight.w600,
                            color: colorScheme.onSurface.withValues(alpha: 0.6),
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                      // Quantitative goal: "n / target · %" + progress bar,
                      // shown only when a goal is set. A fresh year/month goal
                      // (count still 0) carries a discrete "counting starts
                      // now" note so it doesn't read as lost data.
                      if (habit.hasGoal) ...[
                        const SizedBox(height: 6),
                        Builder(
                          builder: (context) {
                            final count = goalCount;
                            final target = habit.goalTarget!;
                            final prog =
                                target > 0 ? (count / target).clamp(0.0, 1.0) : 0.0;
                            final pct = (prog * 100).round();
                            final reached = count >= target;
                            final fresh = count == 0 &&
                                (habit.goalPeriod == 'year' ||
                                    habit.goalPeriod == 'month');
                            return Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              mainAxisSize: MainAxisSize.min,
                              children: [
                                Text(
                                  // Once the target is met the line reads
                                  // "target / target ✓ — reached" (the count is
                                  // capped in the label, though check-ins keep
                                  // counting up underneath). Otherwise a
                                  // period-aware label so the goal is never
                                  // mistaken for the daily/weekly/monthly count.
                                  reached
                                      ? l10n.goalCardDone(target)
                                      : habit.goalPeriod == 'month'
                                          ? l10n.goalCardMonth(
                                              count, target, pct)
                                          : habit.goalPeriod == 'ongoing'
                                              ? l10n.goalCardOngoing(
                                                  count, target, pct)
                                              : l10n.goalCardYear(
                                                  count, target, pct),
                                  style: TextStyle(
                                    fontSize: 11,
                                    fontWeight: FontWeight.w700,
                                    color: reached
                                        ? baseColor
                                        : colorScheme.onSurface
                                            .withValues(alpha: 0.7),
                                  ),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                ),
                                const SizedBox(height: 4),
                                // Progress is already clamped to 0..1, so the
                                // bar sits at 100% once the goal is reached.
                                GradientProgressBar(value: prog, height: 6),
                                if (fresh) ...[
                                  const SizedBox(height: 3),
                                  Text(
                                    l10n.goalCountFromNow,
                                    style: TextStyle(
                                      fontSize: 10.5,
                                      fontStyle: FontStyle.italic,
                                      color: colorScheme.onSurfaceVariant
                                          .withValues(alpha: 0.9),
                                    ),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ],
                                // One-time "you passed your goal — raise it?"
                                // hint: a quiet inline strip (NOT a dialog/
                                // SnackBar), shown only while the goal is
                                // strictly exceeded and not yet dismissed for
                                // this target. Dismiss persists on the habit, so
                                // it never re-appears on re-open for this target.
                                if (count > target &&
                                    habit.goalRaiseDismissedFor !=
                                        habit.goalTarget) ...[
                                  const SizedBox(height: 8),
                                  _GoalRaiseHint(
                                    accent: baseColor,
                                    onRaise: onRaiseGoal,
                                    onDismiss: onDismissRaiseHint,
                                  ),
                                ],
                              ],
                            );
                          },
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    InkWell(
                      onTap: canDecrement ? onDecrement : null,
                      borderRadius: BorderRadius.circular(14),
                      child: SizedBox(
                        width: 26,
                        height: 34,
                        child: Icon(
                          Icons.remove,
                          size: 15,
                          color: canDecrement
                              ? colorScheme.onSurfaceVariant
                              : colorScheme.onSurface.withValues(alpha: 0.25),
                        ),
                      ),
                    ),
                    InkWell(
                      onTap: canIncrement ? onIncrement : null,
                      borderRadius: BorderRadius.circular(10),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        width: 34,
                        height: 34,
                        decoration: BoxDecoration(
                          color: isCompleted
                              ? baseColor.withValues(alpha: 0.25)
                              : canIncrement
                                  ? baseColor.withValues(alpha: 0.15)
                                  : Colors.transparent,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          // A completed goal habit keeps a "+" (not a check) so
                          // it stays obvious you can add more toward the goal.
                          (isCompleted && !habit.hasGoal)
                              ? Icons.check
                              : Icons.add,
                          size: 18,
                          color: (isCompleted && !habit.hasGoal)
                              ? baseColor
                              : canIncrement
                                  ? colorScheme.onSurface
                                  : colorScheme.onSurface.withValues(alpha: 0.25),
                        ),
                      ),
                    ),
                  ],
                ),
                PopupMenuButton<String>(
                  padding: EdgeInsets.zero,
                  onSelected: (value) {
                    if (value == 'edit') onEdit();
                    else if (value == 'atomic') onAtomic();
                    else if (value == 'share') onShareStreak();
                    else if (value == 'delete') onDelete();
                  },
                  itemBuilder: (context) => [
                    PopupMenuItem(value: 'edit', child: Text(l10n.editMenu)),
                    PopupMenuItem(
                      value: 'share',
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.ios_share,
                              size: 16, color: colorScheme.primary),
                          const SizedBox(width: 8),
                          Text(l10n.streakShareMenu),
                        ],
                      ),
                    ),
                    PopupMenuItem(
                      value: 'atomic',
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(Icons.auto_awesome,
                              size: 16, color: colorScheme.primary),
                          const SizedBox(width: 8),
                          Text(l10n.atomicMenu),
                        ],
                      ),
                    ),
                    PopupMenuItem(value: 'delete', child: Text(l10n.deleteMenu)),
                  ],
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(2, 8, 2, 8),
                    child: Icon(Icons.more_vert, size: 18, color: colorScheme.onSurfaceVariant),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// A quiet inline strip shown on a goal card when the goal has been exceeded,
// suggesting the user raise the target. Deliberately NOT a dialog or SnackBar:
// it is part of the card, gated by a persisted per-target dismiss flag, so it
// never pops up on app open — it simply renders (or not) from saved state.
class _GoalRaiseHint extends StatelessWidget {
  const _GoalRaiseHint({
    required this.accent,
    required this.onRaise,
    required this.onDismiss,
  });

  final Color accent;
  final VoidCallback onRaise;
  final VoidCallback onDismiss;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final colorScheme = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 6, 8),
      decoration: BoxDecoration(
        color: accent.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: accent.withValues(alpha: 0.35)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Icon(Icons.trending_up, size: 15, color: accent),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  l10n.goalRaiseHint,
                  style: TextStyle(
                    fontSize: 11,
                    fontWeight: FontWeight.w600,
                    color: colorScheme.onSurface.withValues(alpha: 0.85),
                  ),
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                ),
              ),
              // Dismiss (×) — persists so the hint won't return for this target.
              InkWell(
                onTap: onDismiss,
                borderRadius: BorderRadius.circular(12),
                child: Tooltip(
                  message: l10n.goalRaiseDismiss,
                  child: Padding(
                    padding: const EdgeInsets.all(4),
                    child: Icon(Icons.close,
                        size: 15, color: colorScheme.onSurfaceVariant),
                  ),
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerLeft,
            child: TextButton(
              onPressed: onRaise,
              style: TextButton.styleFrom(
                minimumSize: Size.zero,
                padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                foregroundColor: accent,
              ),
              child: Text(
                l10n.goalRaiseAction,
                style: const TextStyle(
                    fontSize: 11.5, fontWeight: FontWeight.w700),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
