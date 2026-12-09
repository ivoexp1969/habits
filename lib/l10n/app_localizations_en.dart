// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get navToday => 'Today';

  @override
  String get navCalendar => 'Calendar';

  @override
  String get navStats => 'Stats';

  @override
  String get navSettings => 'Settings';

  @override
  String get removeAdsCoffee => 'Remove ads for the price of a coffee';

  @override
  String get removeAdsAction => 'Remove';

  @override
  String get widgetTitle => 'Habits';

  @override
  String widgetDone(int done, int total) {
    return '$done / $total today';
  }

  @override
  String widgetStreakLine(int days) {
    return '🔥 $days-day streak';
  }

  @override
  String get widgetEmpty => 'No habits yet';

  @override
  String get tplWater => 'Drink water';

  @override
  String get tplStretch => 'Stretch';

  @override
  String get tplMeditate => 'Meditate';

  @override
  String get tplJournal => 'Journal';

  @override
  String get tplSport => 'Exercise';

  @override
  String get tplSleep => 'Sleep 8 hours';

  @override
  String get tplHealthyFood => 'Healthy food';

  @override
  String get tplWalk => 'Walk';

  @override
  String get tplRead => 'Read 30 min';

  @override
  String get tplFocusWork => 'Focused work';

  @override
  String get tplStudy => 'Study';

  @override
  String get tplNoPhone => 'No phone 1h';

  @override
  String get tplJoy => 'Find joy';

  @override
  String get tplNoSocial => 'Social media break';

  @override
  String get tplCallLovedOne => 'Call a loved one';

  @override
  String get tplFamilyTime => 'Phone-free time with family';

  @override
  String get tplThankSomeone => 'Thank someone';

  @override
  String get tplTrackExpenses => 'Log today\'s spending';

  @override
  String get tplTidy => 'Tidy up for 10 minutes';

  @override
  String get tplReviewBudget => 'Review your budget';

  @override
  String get descWater =>
      'Staying hydrated improves your energy, concentration and mood all day.';

  @override
  String get descStretch =>
      'A short stretch relaxes your muscles and eases the tension from sitting.';

  @override
  String get descMeditate =>
      'A few quiet minutes calm the mind and lower stress and anxiety.';

  @override
  String get descJournal =>
      'Writing your thoughts orders the day and clears your head before sleep.';

  @override
  String get descSport =>
      'Moving strengthens the body, boosts energy and improves sleep and mood.';

  @override
  String get descSleep =>
      'Enough sleep restores body and mind and protects memory and focus.';

  @override
  String get descHealthyFood =>
      'Balanced meals give steady energy and support good long-term health.';

  @override
  String get descWalk =>
      'A walk gets you moving, clears the mind and lifts your mood.';

  @override
  String get descRead =>
      'Reading regularly grows your knowledge and trains attention and imagination.';

  @override
  String get descFocusWork =>
      'A block of focused work without interruptions gets more done in less time.';

  @override
  String get descStudy =>
      'A little study every day builds skills more lastingly than rare long sessions.';

  @override
  String get descNoPhone =>
      'An hour without your phone returns your attention to the people around you.';

  @override
  String get descJoy =>
      'Looking for small joys each day feeds gratitude and a good mood.';

  @override
  String get descNoSocial =>
      'A break from social media reduces comparison and restores calm.';

  @override
  String get descCallLovedOne =>
      'A short call keeps bonds strong and shows the people you care about.';

  @override
  String get descFamilyTime =>
      'Phone-free time with family builds real closeness and memories.';

  @override
  String get descThankSomeone =>
      'Expressing thanks brightens the other person and raises your own happiness.';

  @override
  String get descTrackExpenses =>
      'Logging spending shows where the money goes and where to save.';

  @override
  String get descTidy =>
      'Ten minutes of tidying make your home calmer and your head clearer.';

  @override
  String get descReviewBudget =>
      'A regular look at your budget keeps finances under control, no surprises.';

  @override
  String get purchaseUnavailable =>
      'The purchase isn\'t available right now. Try again later.';

  @override
  String get restorePurchasesBtn => 'Restore purchases';

  @override
  String get restoreChecking => 'Checking for previous purchases…';

  @override
  String get homeTitle => 'Today';

  @override
  String get templatesTooltip => 'Ready-made habits';

  @override
  String get presetsEntry => 'Ready-made habits';

  @override
  String get greetingMorning => 'Good morning';

  @override
  String get greetingAfternoon => 'Good afternoon';

  @override
  String get greetingEvening => 'Good evening';

  @override
  String get perfectDayBonus => '🏆 Perfect day! +50 XP bonus';

  @override
  String levelUpTitle(int level) {
    return 'Level $level!';
  }

  @override
  String levelXp(int xp) {
    return '$xp XP';
  }

  @override
  String get levelUpContinue => 'Onward!';

  @override
  String achievementUnlocked(String title) {
    return 'Achievement: $title!';
  }

  @override
  String habitsCompletedToday(int completed, int total) {
    return '$completed / $total habits completed today';
  }

  @override
  String get emptyTitle => 'No habits yet';

  @override
  String get emptySubtitle => 'Add one manually or pick a ready-made pack';

  @override
  String get choosePack => 'Choose a pack';

  @override
  String get packsTitle => 'Ready-made habits — pick from proven ones';

  @override
  String get packsSubtitle => 'Tap a pack to see the habits inside it';

  @override
  String allHabitsAdded(int total) {
    return 'All $total habits added';
  }

  @override
  String packSomeAdded(int total, int added) {
    return '$total habits · $added already added';
  }

  @override
  String packDescCount(String description, int total) {
    return '$description · $total habits';
  }

  @override
  String nHabits(int count) {
    return '$count habits';
  }

  @override
  String timesPerDayShort(int times) {
    return '${times}x per day';
  }

  @override
  String get exitBtn => 'Exit';

  @override
  String get allAddedShort => 'All added';

  @override
  String addN(int count) {
    return 'Add ($count)';
  }

  @override
  String get newHabit => 'New habit';

  @override
  String get habitName => 'Habit name';

  @override
  String get habitNameHint => 'e.g. Drink water';

  @override
  String get timesPerDay => 'Times per day';

  @override
  String get iconLabel => 'Icon';

  @override
  String get colorLabel => 'Color';

  @override
  String get cancel => 'Cancel';

  @override
  String get add => 'Add';

  @override
  String get editHabit => 'Edit habit';

  @override
  String get save => 'Save';

  @override
  String get deleteHabit => 'Delete habit';

  @override
  String deleteHabitConfirm(String name) {
    return 'Are you sure you want to delete “$name”?';
  }

  @override
  String get delete => 'Delete';

  @override
  String packAlreadyAdded(String name) {
    return 'The habits from “$name” are already added';
  }

  @override
  String packAddedCount(int count, String name) {
    return 'Added $count habits from “$name”';
  }

  @override
  String get addHabitFab => 'Habit';

  @override
  String get editMenu => 'Edit';

  @override
  String get deleteMenu => 'Delete';

  @override
  String get advancedSection => 'Advanced (Atomic Habits)';

  @override
  String get identityLabel => 'Who are you becoming?';

  @override
  String get identityHint => 'e.g. a healthy person, a reader';

  @override
  String identityVoteFeedback(String identity) {
    return '+1 vote for “$identity”';
  }

  @override
  String identityVotesLine(int count, String identity) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count votes',
      one: '$count vote',
    );
    return '🗳 $_temp0 for “$identity”';
  }

  @override
  String get miniVersionLabel => 'Mini version (2 minutes)';

  @override
  String get miniVersionHint => 'e.g. put on my running shoes';

  @override
  String get miniVersionTooltip => 'Mini version — counts as a completion';

  @override
  String get stackAfterLabel => 'After which habit?';

  @override
  String get stackAfterNone => 'None';

  @override
  String stackAfterCard(String anchor) {
    return '⛓ After “$anchor”';
  }

  @override
  String notifStackTitle(String habit) {
    return '⛓ Your turn: $habit';
  }

  @override
  String notifStackBody(String anchor) {
    return 'Right after “$anchor” — do it now.';
  }

  @override
  String get rewardLabel => 'Afterwards I\'ll treat myself to…';

  @override
  String get rewardHint => 'e.g. an episode of the show';

  @override
  String rewardFeedback(String reward) {
    return '🎁 You earned it: $reward';
  }

  @override
  String rewardCard(String reward) {
    return '🎁 Reward: $reward';
  }

  @override
  String get intentionTimeLabel => 'Time';

  @override
  String get intentionPlaceLabel => 'Place';

  @override
  String get intentionPlaceHint => 'e.g. in the kitchen';

  @override
  String get intentionPick => 'Pick a time';

  @override
  String get intentionClear => 'Clear';

  @override
  String intentionCard(String time) {
    return '🕒 at $time';
  }

  @override
  String intentionCardPlace(String time, String place) {
    return '🕒 at $time · $place';
  }

  @override
  String notifIntentionTitle(String habit) {
    return '🕒 It\'s time: $habit';
  }

  @override
  String notifIntentionBody(String place) {
    return 'Do it now — $place.';
  }

  @override
  String get notifIntentionBodyNoPlace => 'Do it now.';

  @override
  String get advancedOptional => 'optional';

  @override
  String get atomicIntroTitle => 'What are Atomic Habits?';

  @override
  String get atomicIntro =>
      'Small changes, big results. Instead of relying on motivation, make the habit obvious, easy, attractive and rewarding. The fields below are optional — fill in only what helps you.';

  @override
  String get atomicMenu => 'Atomic Habits';

  @override
  String get newHabitSubtitle => 'A step toward who you\'re becoming';

  @override
  String get iconChangeHint => 'Tap to change the icon';

  @override
  String get stickTitle => 'Make it stick';

  @override
  String get stickSubtitle => 'Optional · from “Atomic Habits”';

  @override
  String get stickBanner => '💡 Make this habit easier to stick to →';

  @override
  String get stickHint =>
      'Fill in as much as you like — empty is a valid habit too.';

  @override
  String get freqHeading => 'How often';

  @override
  String get freqCountDay => 'How many times a day';

  @override
  String get freqCountWeek => 'How many times a week';

  @override
  String get freqCountMonth => 'How many times a month';

  @override
  String get freqDay => 'Day';

  @override
  String get freqWeek => 'Week';

  @override
  String get freqMonth => 'Month';

  @override
  String get freqWeeklyShort => 'weekly';

  @override
  String get freqMonthlyShort => 'monthly';

  @override
  String get sentBecome => 'I want to become';

  @override
  String get sentWill => 'I\'ll do';

  @override
  String get sentInTime => 'at';

  @override
  String get sentAtPlace => 'in';

  @override
  String get sentAfter => 'After';

  @override
  String get sentHardDay => 'Hard day';

  @override
  String get sentThen => 'Then';

  @override
  String get pillIdentityEmpty => 'identity';

  @override
  String get pillNameFallback => 'this';

  @override
  String get pillTimeEmpty => 'time';

  @override
  String get pillPlaceEmpty => 'place';

  @override
  String get pillAnchorEmpty => 'habit';

  @override
  String get pillMiniEmpty => 'mini version';

  @override
  String get pillRewardEmpty => 'reward';

  @override
  String get sentGoal => 'Goal';

  @override
  String get sentGoalPer => 'per';

  @override
  String get pillGoalEmpty => 'number';

  @override
  String get goalPeriodYear => 'Year';

  @override
  String get goalPeriodMonth => 'Month';

  @override
  String get goalPeriodOngoing => 'Total';

  @override
  String get editGoalTitle => 'Goal (count)';

  @override
  String get goalTargetHint => 'e.g. 24';

  @override
  String get editGoalPeriodTitle => 'Over what period?';

  @override
  String get goalCountFromNow => 'Counting starts now';

  @override
  String get periodScopeDay => 'today';

  @override
  String get periodScopeWeek => 'this week';

  @override
  String get periodScopeMonth => 'this month';

  @override
  String goalCardYear(int count, int target, int percent) {
    return '🎯 Yearly goal: $count / $target · $percent%';
  }

  @override
  String goalCardMonth(int count, int target, int percent) {
    return '🎯 Monthly goal: $count / $target · $percent%';
  }

  @override
  String goalCardOngoing(int count, int target, int percent) {
    return '🎯 Total goal: $count / $target · $percent%';
  }

  @override
  String goalCardDone(int target) {
    return '🎯 Goal reached: $target / $target ✓';
  }

  @override
  String get goalRaiseHint => 'You passed your goal — want a higher one?';

  @override
  String get goalRaiseAction => 'Raise goal';

  @override
  String get goalRaiseDismiss => 'Dismiss';

  @override
  String get voteBadge => '+1 VOTE';

  @override
  String voteTagText(String identity) {
    return 'Every check-in is a vote that you\'re “$identity”';
  }

  @override
  String get editIdentityTitle => 'Who are you becoming?';

  @override
  String get editPlaceTitle => 'Where will you do it?';

  @override
  String get editMiniTitle => 'Mini version for a hard day';

  @override
  String get miniWhy => 'Shrink the habit so small it\'s impossible to say no.';

  @override
  String get editRewardTitle => 'Reward afterwards';

  @override
  String get rewardWhy =>
      'Pair the habit with something you enjoy — so you\'ll want to do it.';

  @override
  String get editAnchorTitle => 'After which habit?';

  @override
  String get stackWhy =>
      'Attach the new habit to an old one — the old one is the reminder.';

  @override
  String get stackExample => 'e.g. After my morning coffee → read 1 page';

  @override
  String get editTimeTitle => 'When?';

  @override
  String get timePickChoose => 'Pick a time';

  @override
  String get timeRemove => 'Remove the time';

  @override
  String get editDone => 'Done';

  @override
  String get atomicIdentityTitle => 'Identity';

  @override
  String get atomicIdentityDesc =>
      'Every check-in is a vote for the person you\'re becoming.';

  @override
  String get atomicMiniTitle => 'Easy start (2 minutes)';

  @override
  String get atomicMiniDesc =>
      'Shrink the habit to something that takes 2 minutes.';

  @override
  String get atomicWhenTitle => 'When and where';

  @override
  String get atomicWhenDesc =>
      'A precise plan turns into a real reminder at that time.';

  @override
  String get atomicStackTitle => 'After another habit';

  @override
  String get atomicStackDesc =>
      'Attach it right after something you already do.';

  @override
  String get atomicRewardTitle => 'Reward';

  @override
  String get atomicRewardDesc =>
      'Give yourself a small treat right afterwards.';

  @override
  String intentionSentence(String time) {
    return 'I\'ll do this at $time';
  }

  @override
  String intentionSentencePlace(String time, String place) {
    return 'I\'ll do this at $time · $place';
  }

  @override
  String get monthSummaryCompleted => 'completed';

  @override
  String get monthSummaryBestStreak => 'best streak';

  @override
  String get monthSummaryAvg => 'avg. success';

  @override
  String get legendFull => 'Fully completed';

  @override
  String get legendPartial => 'Partial';

  @override
  String get legendMissed => 'Missed';

  @override
  String get legendPaused => 'Outside the programme';

  @override
  String get heatmapPaused => 'Paused';

  @override
  String get pauseMarkPeriod => 'Mark a period outside the programme';

  @override
  String get pauseMarkDay => 'Mark as outside the programme';

  @override
  String get pauseRemove => 'Bring back into the programme';

  @override
  String get pauseDayIsPaused =>
      'This day is outside the programme — it does not count as missed.';

  @override
  String pauseDaySuccess(int percent) {
    return 'Success: $percent%';
  }

  @override
  String get pauseListTitle => 'Days outside the programme';

  @override
  String get pauseSettingsHint =>
      'Going on holiday or feeling ill? Mark days as “outside the programme” from the Calendar — your streak won\'t break and they won\'t count as missed.';

  @override
  String get commonOk => 'OK';

  @override
  String get whatsNewTitle => 'What\'s new';

  @override
  String get whatsNewGotIt => 'Got it';

  @override
  String get whatsNewPauseTitle => 'Days outside the programme';

  @override
  String get whatsNewPauseBody =>
      'Going on holiday or feeling ill? Mark days or a period from the Calendar — your streak won\'t break and those days won\'t count as missed.';

  @override
  String get whatsNewGoalTitle => 'Numeric habit goal';

  @override
  String get whatsNewGoalBody =>
      'Set a target like 24 per year or 12 per month and track a live counter.';

  @override
  String get whatsNewWidgetTitle => 'Home-screen widget';

  @override
  String get whatsNewWidgetBody =>
      'See today\'s progress, count and streak right from your home screen.';

  @override
  String get statsTitle => 'Stats';

  @override
  String get statOverallSuccess => 'Overall success';

  @override
  String get statCurrentStreak => 'Current streak';

  @override
  String get statLongestStreak => 'Longest streak';

  @override
  String get statActiveHabits => 'Active habits';

  @override
  String statDays(int count) {
    return '$count days';
  }

  @override
  String get last7Days => 'Last 7 days';

  @override
  String get achievementsTitle => 'Achievements';

  @override
  String levelAndTitle(int level, String title) {
    return 'Level $level · $title';
  }

  @override
  String xpToNextLevel(int xp, int remaining) {
    return '$xp XP · $remaining to next level';
  }

  @override
  String xpMaxLevel(int xp) {
    return '$xp XP · Max level!';
  }

  @override
  String get settingsTitle => 'Settings';

  @override
  String get sectionProfile => 'Profile';

  @override
  String get sectionAds => 'Ads';

  @override
  String get sectionAppearance => 'Appearance';

  @override
  String get sectionReminders => 'Reminders';

  @override
  String get sectionMusic => 'Music';

  @override
  String get sectionData => 'Data';

  @override
  String get sectionStreak => 'Streak';

  @override
  String get sectionLanguage => 'Language';

  @override
  String get sectionInfo => 'Information';

  @override
  String get groupAppearance => 'Appearance';

  @override
  String get groupHabitsStreaks => 'Habits & streaks';

  @override
  String get groupNotifications => 'Notifications';

  @override
  String get groupData => 'Data';

  @override
  String get groupMore => 'More';

  @override
  String get crossPromoSectionLabel => 'More from 1969';

  @override
  String get crossPromoTitle => 'Taskify';

  @override
  String get crossPromoBody => 'Tasks & reminders — our other app.';

  @override
  String get crossPromoCta => 'Get';

  @override
  String get crossPromoOpen => 'Open';

  @override
  String get streakFreeze => 'Grace day';

  @override
  String get streakFreezeSub => 'A single missed day won\'t break your streak';

  @override
  String get heatmapTitle => 'Activity this year';

  @override
  String get heatmapLess => 'Less';

  @override
  String get heatmapMore => 'More';

  @override
  String get profileAdFree => '✨ Ad-free';

  @override
  String get profileFreePlan => 'Free plan';

  @override
  String get editTooltip => 'Edit';

  @override
  String get yourName => 'Your name';

  @override
  String get nickname => 'Nickname';

  @override
  String get adsRemovedTitle => 'Ads removed';

  @override
  String get adsRemovedThanks => 'Thanks for your support!';

  @override
  String get adFreeShort => 'Ad-free';

  @override
  String get adsRemoveSupport => 'Support the app and remove the ads forever.';

  @override
  String get musicHint =>
      'Relaxing music plays with the ♪ button in the top bar.';

  @override
  String get sleepTimer => 'Sleep timer';

  @override
  String get timerOff => 'Off';

  @override
  String timerMinutes(int count) {
    return '$count min';
  }

  @override
  String get dataHint =>
      'Save your habits and history to a file, or restore them on another device.';

  @override
  String get backupBtn => 'Backup';

  @override
  String get restoreBtn => 'Restore';

  @override
  String get saveBackupDialog => 'Save backup';

  @override
  String get backupSaved => 'Backup saved.';

  @override
  String get backupError => 'Error creating backup.';

  @override
  String get restoreSuccess => 'Your data has been restored.';

  @override
  String get restoreInvalid => 'Invalid restore file.';

  @override
  String get restoreTooNew =>
      'This backup is from a newer app version. Update the app to restore it.';

  @override
  String get restoreConfirmTitle => 'Restore data';

  @override
  String get restoreConfirmBody =>
      'This will replace your current data with the backup. This can\'t be undone.';

  @override
  String get restoreReplace => 'Replace';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeAuto => 'Auto';

  @override
  String get themeLight => 'Light';

  @override
  String get languageBulgarian => 'Български';

  @override
  String get languageEnglish => 'English';

  @override
  String get languageDutch => 'Nederlands';

  @override
  String get dailyReminder => 'Daily reminder';

  @override
  String get dailyReminderSub => 'A fixed time every day';

  @override
  String get reminderTime => 'Time';

  @override
  String get smartReminders => 'Smart reminders';

  @override
  String get smartRemindersSub =>
      'Tracks your progress — reminds you only when needed (09:00 / 14:00 / 19:30)';

  @override
  String get silent => 'Silent';

  @override
  String get silentSub => 'Smart reminders — no sound or vibration';

  @override
  String get remindersUpdated => 'Reminders updated.';

  @override
  String get version => 'Version';

  @override
  String get infoTagline =>
      'Habits — a habit tracker with XP, achievements and smart reminders.';

  @override
  String get skip => 'Skip';

  @override
  String get next => 'Next';

  @override
  String get start => 'Start!';

  @override
  String get onboardTagline => 'Build better habits.\nChange your life.';

  @override
  String get onboardFeature1 => 'Track your habits every day';

  @override
  String get onboardFeature2 =>
      'Streaks and an XP system to keep you motivated';

  @override
  String get onboardFeature3 => 'Achievements for every milestone';

  @override
  String get onboardTrackTitle => 'Track your progress';

  @override
  String get onboardTrackSub => 'See how you improve day after day';

  @override
  String get todayProgress => 'Today\'s progress';

  @override
  String get miniStatDays => 'day streak';

  @override
  String get miniStatAchievements => 'achievements';

  @override
  String get onboardNameTitle => 'What should we call you?';

  @override
  String get onboardNameSub => 'Enter your name or a nickname';

  @override
  String get yourNameHint => 'Your name...';

  @override
  String get canSkip => '(you can skip this)';

  @override
  String get onboardPackTitle => 'Choose a starter pack';

  @override
  String get onboardPackSub => 'You can add and remove habits later';

  @override
  String get paywallFeatureUnlimited => 'Unlimited habits';

  @override
  String get paywallFeatureTemplates => 'All templates';

  @override
  String get paywallFeatureXp => 'XP system and achievements';

  @override
  String get paywallFeatureStats => 'Detailed statistics';

  @override
  String get paywallFeatureNoAds => 'Ad-free';

  @override
  String get planMonthly => 'Monthly';

  @override
  String get planYearly => 'Yearly';

  @override
  String get planLifetime => 'Lifetime';

  @override
  String get perMonth => '/month';

  @override
  String get perYear => '/year';

  @override
  String get oneTime => 'one-time';

  @override
  String get popular => 'Popular';

  @override
  String get paywallTagline => 'Achieve more every day';

  @override
  String get continuePremium => 'Continue with Premium';

  @override
  String get restorePurchase => 'Restore purchase';

  @override
  String get cancelAnytime => 'Cancel anytime from Google Play.';

  @override
  String get purchaseAfterPublish =>
      'Purchases will become active after publishing to the Play Store.';

  @override
  String get purchasesChecked => 'Purchases have been checked.';

  @override
  String get stopMusic => 'Stop the music';

  @override
  String get relaxingMusic => 'Relaxing music';

  @override
  String get templateMorningName => 'Morning routine';

  @override
  String get templateMorningDesc => 'Start your day with energy and focus';

  @override
  String get templateHealthName => 'Healthy living';

  @override
  String get templateHealthDesc => 'Body and mind in balance';

  @override
  String get templateFocusName => 'Productivity';

  @override
  String get templateFocusDesc => 'Achieve more every day';

  @override
  String get templateMindfulnessName => 'Balance';

  @override
  String get templateMindfulnessDesc => 'Calm and mindfulness';

  @override
  String get templateRelationshipsName => 'Close people';

  @override
  String get templateRelationshipsDesc => 'Nurture the bonds that matter most';

  @override
  String get templateMoneyOrderName => 'Money & order';

  @override
  String get templateMoneyOrderDesc =>
      'Small habits for calmer finances and home';

  @override
  String get goalEnergyBody => 'Energy & body';

  @override
  String get goalSleepRest => 'Sleep & rest';

  @override
  String get goalMindFocus => 'Mind & focus';

  @override
  String get goalRelationships => 'Relationships';

  @override
  String get goalMoneyOrder => 'Money & order';

  @override
  String get iconWater => 'Water';

  @override
  String get iconReading => 'Reading';

  @override
  String get iconWorkout => 'Workout';

  @override
  String get iconWalk => 'Walk';

  @override
  String get iconRun => 'Running';

  @override
  String get iconMeditation => 'Meditation';

  @override
  String get iconSleep => 'Sleep';

  @override
  String get iconEating => 'Eating';

  @override
  String get iconCooking => 'Cooking';

  @override
  String get iconNoSmoking => 'No smoking';

  @override
  String get iconSelfCare => 'Self-care';

  @override
  String get iconCreativity => 'Creativity';

  @override
  String get iconMusic => 'Music';

  @override
  String get iconMind => 'Mind';

  @override
  String get iconLanguage => 'Language';

  @override
  String get iconFocus => 'Focus';

  @override
  String get iconWork => 'Work';

  @override
  String get iconFinance => 'Finance';

  @override
  String get iconCleaning => 'Cleaning';

  @override
  String get iconPhone => 'Phone';

  @override
  String get iconHabit => 'Habit';

  @override
  String get iconFamily => 'Family';

  @override
  String get iconPet => 'Pet';

  @override
  String get iconOutdoors => 'Outdoors';

  @override
  String get achievementFirstStepTitle => 'First step';

  @override
  String get achievementFirstStepDesc => 'Add your first habit';

  @override
  String get achievementOnFireTitle => 'On fire';

  @override
  String get achievementOnFireDesc => '7 days in a row at ≥80% completion';

  @override
  String get achievementUnstoppableTitle => 'Unstoppable';

  @override
  String get achievementUnstoppableDesc =>
      '30 days in a row at ≥80% completion';

  @override
  String get achievementPerfectWeekTitle => 'Perfect week';

  @override
  String get achievementPerfectWeekDesc => '100% completion 7 days in a row';

  @override
  String get achievementHabitMasterTitle => 'Habit master';

  @override
  String get achievementHabitMasterDesc => '5 active habits at once';

  @override
  String get achievementCenturionTitle => 'Centurion';

  @override
  String get achievementCenturionDesc => 'Complete a habit 100 times in total';

  @override
  String get level1 => 'Beginner';

  @override
  String get level2 => 'Novice';

  @override
  String get level3 => 'Trainee';

  @override
  String get level4 => 'Student';

  @override
  String get level5 => 'Explorer';

  @override
  String get level6 => 'Curious';

  @override
  String get level7 => 'Practitioner';

  @override
  String get level8 => 'Craftsman';

  @override
  String get level9 => 'Skilled';

  @override
  String get level10 => 'Seasoned';

  @override
  String get level11 => 'Adept';

  @override
  String get level12 => 'Specialist';

  @override
  String get level13 => 'Master';

  @override
  String get level14 => 'Champion';

  @override
  String get level15 => 'Elite';

  @override
  String get level16 => 'Veteran';

  @override
  String get level17 => 'Legend';

  @override
  String get level18 => 'Mythic';

  @override
  String get level19 => 'Immortal';

  @override
  String get level20 => 'Habit Master';

  @override
  String levelShort(int level) {
    return 'Level $level';
  }

  @override
  String get notifDailyTitle => 'Daily habit review';

  @override
  String get notifDailyBody => 'Mark what you completed today.';

  @override
  String notifMorning(int pct) {
    return '☀️ Good morning! $pct% done';
  }

  @override
  String notifMidday(int pct) {
    return '⚡ Midday check — $pct%';
  }

  @override
  String notifEvening(int pct) {
    return '🌙 Evening review — $pct%';
  }

  @override
  String notifRemaining(String name, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count times left',
      one: '$count time left',
    );
    return '$name — $_temp0';
  }

  @override
  String notifLeadWithCount(String name, int count) {
    return '$name ($count)';
  }

  @override
  String notifPlusMore(String lead, int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count more habits',
      one: '$count more habit',
    );
    return '$lead + $_temp0';
  }

  @override
  String get channelSmartLoudName => 'Smart reminders (loud)';

  @override
  String get channelSmartSilentName => 'Smart reminders (silent)';

  @override
  String get channelSmartLoudDesc => 'Smart reminders with sound';

  @override
  String get channelSmartSilentDesc => 'Smart reminders without sound';

  @override
  String get channelSmartDesc => 'Smart habit reminders';

  @override
  String get channelDailyName => 'Daily habit reminders';

  @override
  String get channelDailyDesc => 'Daily habit reminders';

  @override
  String get accountSignInRegister => 'Sign in / Register';

  @override
  String get accountSignInBlurb =>
      'Your progress is already backed up to an anonymous cloud profile. Sign in or register to reach it on your other devices and keep it if you reinstall. Free, optional.';

  @override
  String get accountSynced => 'Synced account';

  @override
  String get accountSync => 'Sync';

  @override
  String get accountLogout => 'Log out';

  @override
  String get accountDelete => 'Delete account';

  @override
  String get accountSignedInSyncing => 'Signed in. Your progress is syncing.';

  @override
  String get accountSyncing => 'Syncing…';

  @override
  String get accountSyncedDown => 'Data downloaded from the cloud.';

  @override
  String get accountSyncedUp => 'Data uploaded to the cloud.';

  @override
  String get accountSyncError => 'Sync problem. Try again.';

  @override
  String get accountLoggedOut =>
      'Logged out. Your data is in your cloud profile — sign in again to reach it.';

  @override
  String get accountLoggedOutCloud =>
      'Logged out. Your data is safely kept in your profile — sign in again to restore it.';

  @override
  String get accountDeleted => 'Account deleted.';

  @override
  String get accountDeleteTitle => 'Delete account?';

  @override
  String get accountDeleteBody =>
      'This permanently deletes your account and all your cloud data, including from this device. This can\'t be undone.';

  @override
  String get accountDeleteConfirm => 'Delete';

  @override
  String get authLoginTitle => 'Sign in';

  @override
  String get authRegisterTitle => 'Register';

  @override
  String get authRegisterBlurb =>
      'Create an account to keep your progress in the cloud and sync it across your devices. Free, optional.';

  @override
  String get authLoginBlurb =>
      'Sign in to sync your progress across your devices.';

  @override
  String get authEmail => 'Email';

  @override
  String get authPassword => 'Password';

  @override
  String get authEmailInvalid => 'Enter a valid email.';

  @override
  String get authPasswordMin => 'At least 6 characters.';

  @override
  String get authForgot => 'Forgot password?';

  @override
  String get authCreateAccount => 'Create account';

  @override
  String get authLoginAction => 'Sign in';

  @override
  String get authHaveAccount => 'Already have an account? Sign in';

  @override
  String get authNoAccount => 'No account? Register';

  @override
  String get authOr => 'or';

  @override
  String get authContinueGoogle => 'Continue with Google';

  @override
  String get authContinueApple => 'Continue with Apple';

  @override
  String get authForgotNeedEmail =>
      'Enter your email so we can send you a reset link.';

  @override
  String get authResetSent => 'We\'ve sent you a password reset email.';

  @override
  String get authVerifyTitle => 'Verify your email';

  @override
  String get authVerifyBody =>
      'We\'ve sent you an email. Open it and tap the link to activate your account.\n\n⚠️ Check your Spam folder too.';

  @override
  String get authVerifiedBtn => 'I\'ve verified';

  @override
  String get authResend => 'Resend email';

  @override
  String get authNotVerifiedYet =>
      'Not verified yet. Tap the link in the email and try again.';

  @override
  String get authErrGeneric => 'Something went wrong. Try again.';

  @override
  String get authErrNeedVerify =>
      'Please verify your email first, using the message we sent.\n\n⚠️ Check your Spam folder too.';

  @override
  String get authErrReauth =>
      'For security, sign in again before deleting your account.';

  @override
  String get authErrInvalidEmail => 'Invalid email address.';

  @override
  String get authErrUserDisabled => 'This account has been disabled.';

  @override
  String get authErrUserNotFound => 'No account with this email.';

  @override
  String get authErrWrongPassword => 'Wrong email or password.';

  @override
  String get authErrEmailInUse => 'This email is already registered.';

  @override
  String get authErrWeakPassword => 'Password is too weak (min. 6 characters).';

  @override
  String get authErrTooManyRequests => 'Too many attempts. Try again later.';

  @override
  String get authErrNetwork =>
      'Network problem. Check your connection and try again.';

  @override
  String get authErrAccountExists =>
      'There\'s already an account with this email using a different sign-in method.';

  @override
  String streakMilestoneTitle(int n) {
    return 'Day $n in a row!';
  }

  @override
  String streakCardDay(int n) {
    return 'Day $n';
  }

  @override
  String get streakCardNoBreak => 'in a row';

  @override
  String get streakCardNoBreakDays => 'days in a row';

  @override
  String streakCardProgress(int n) {
    return '$n of 66 days to a habit';
  }

  @override
  String get streakCardBuilt => 'Habit formed ✓';

  @override
  String streakShareBody(int n) {
    return 'Day $n in a row with Навици 💪';
  }

  @override
  String get streakHideName => 'Hide name';

  @override
  String get streakCopyLink => 'Copy link';

  @override
  String get streakLinkCopied => 'Link copied';

  @override
  String get streakShareMenu => 'Share streak';

  @override
  String get commonShare => 'Share';

  @override
  String get commonClose => 'Close';

  @override
  String get whatsNewShareTitle => 'Share your streak';

  @override
  String get whatsNewShareBody =>
      'Share your streak with friends — a beautiful Stories card on every milestone.';

  @override
  String get sectionViewMode => 'View';

  @override
  String get viewModeStandard => 'Standard';

  @override
  String get viewModeCircles => 'Circles';

  @override
  String get circlesHintTap => 'Tap to add · hold for options';

  @override
  String get circlesHintAtomic =>
      '⚛ A double ring = an atomic habit that builds identity';

  @override
  String get circlesReduce => 'Reduce (−1)';

  @override
  String get circlesHintGotIt => 'Got it';

  @override
  String get widgetMsgZero => 'Habits won\'t tick themselves 👀';

  @override
  String get widgetMsgPartial => 'Almost there today!';

  @override
  String get widgetMsgDone => 'Beast mode. 💪';

  @override
  String get whatsNewCirclesTitle => 'New ‘Circles’ view';

  @override
  String get whatsNewCirclesBody =>
      'Habits as colourful circles that fill up. Tap a circle for +1, hold for options (and −1). A double ring means an atomic habit. Turn it on in Settings → Appearance → View.';

  @override
  String get groupPrivacy => 'Privacy';

  @override
  String get analyticsToggle => 'Anonymous statistics';

  @override
  String get analyticsToggleSub =>
      'Helps us improve the app with fully anonymous usage data. No habit names, notes or identity are collected. You can turn it off at any time.';

  @override
  String get adConsentTitle => 'Ad consent';

  @override
  String get adConsentSub =>
      'Change or withdraw your consent for ads at any time.';

  @override
  String get inviteTitle => 'Invite a friend';

  @override
  String get inviteSubtitle => 'You both get 30 days of Pro';

  @override
  String get inviteHowTo =>
      'Your friend installs Habits, signs in and enters your code here.';

  @override
  String get inviteYourCode => 'Your code';

  @override
  String get inviteShare => 'Share';

  @override
  String get inviteCopied => 'Code copied';

  @override
  String inviteJoined(int count, int max) {
    return 'Friends joined: $count of $max';
  }

  @override
  String get inviteHaveCode => 'Got a code from a friend?';

  @override
  String get inviteEnterCode => 'Friend\'s code';

  @override
  String get inviteApply => 'Apply';

  @override
  String get inviteSuccess => 'Done! You have 30 days of Pro.';

  @override
  String get inviteInvalid => 'This code doesn\'t exist';

  @override
  String get inviteOwn => 'That\'s your own code';

  @override
  String get inviteAlready => 'You have already used a friend\'s code';

  @override
  String get inviteNotNew =>
      'Friend codes are only for accounts created in the last 30 days';

  @override
  String get inviteError => 'Something went wrong. Please try again.';

  @override
  String get inviteLogin => 'Sign in to invite friends and get rewards.';

  @override
  String get inviteSignIn => 'Sign in';

  @override
  String inviteShareText(String code, String url) {
    return 'I track my habits with Habits. Install it and enter my code $code in Settings → Invite a friend — we both get 30 days of Pro. $url';
  }

  @override
  String inviteReward(int days) {
    return 'A friend joined with your code: +$days days of Pro!';
  }

  @override
  String adFreeUntilLine(String date) {
    return 'No ads until $date';
  }

  @override
  String get proTitle => 'Habits Pro';

  @override
  String get proSubtitle => 'Unlimited habits and no ads';

  @override
  String get proFeatureUnlimited => 'Unlimited number of habits';

  @override
  String get proFeatureNoAds => 'No ads';

  @override
  String get proFeatureSupport => 'You support an independent developer';

  @override
  String get proMonthly => 'Monthly';

  @override
  String get proYearly => 'Yearly';

  @override
  String get proLifetime => 'Lifetime';

  @override
  String proPriceMonth(String price) {
    return '$price / month';
  }

  @override
  String proPriceYear(String price) {
    return '$price / year';
  }

  @override
  String proPriceOnce(String price) {
    return '$price one-time';
  }

  @override
  String get proBestValue => 'Best value';

  @override
  String get proContinue => 'Continue';

  @override
  String get proGetButton => 'Get Pro';

  @override
  String get proGetAction => 'Pro';

  @override
  String get proUnavailable =>
      'Purchases are not available yet. Please try later.';

  @override
  String get proActiveTitle => 'You have Pro';

  @override
  String get proThanks => 'Thank you for your support!';

  @override
  String proLimitTitle(int limit) {
    return 'You reached $limit habits';
  }

  @override
  String proLimitBody(int limit) {
    return 'The free version allows up to $limit habits. With Pro you can add as many as you like, with no ads.';
  }

  @override
  String get proLater => 'Later';

  @override
  String get proPromptSnack => 'No ads and no habit limit — get Pro';

  @override
  String get proTerms =>
      'Subscriptions renew automatically until you cancel them in Google Play or the App Store. Lifetime is a one-time payment.';

  @override
  String proLegacyRemoveAds(String price) {
    return 'Remove ads only · $price';
  }

  @override
  String proUntilLine(String date) {
    return 'Pro until $date';
  }

  @override
  String get proGrandfathered =>
      'As an early user you have unlimited habits for free.';
}
