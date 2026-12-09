import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_bg.dart';
import 'app_localizations_en.dart';
import 'app_localizations_nl.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
      : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegate, GlobalCupertinoLocalizations.delegate,
  /// and GlobalWidgetsLocalizations.delegate.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
    delegate,
    GlobalMaterialLocalizations.delegate,
    GlobalCupertinoLocalizations.delegate,
    GlobalWidgetsLocalizations.delegate,
  ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('bg'),
    Locale('en'),
    Locale('nl')
  ];

  /// No description provided for @navToday.
  ///
  /// In bg, this message translates to:
  /// **'Днес'**
  String get navToday;

  /// No description provided for @navCalendar.
  ///
  /// In bg, this message translates to:
  /// **'Календар'**
  String get navCalendar;

  /// No description provided for @navStats.
  ///
  /// In bg, this message translates to:
  /// **'Статистика'**
  String get navStats;

  /// No description provided for @navSettings.
  ///
  /// In bg, this message translates to:
  /// **'Настройки'**
  String get navSettings;

  /// No description provided for @removeAdsCoffee.
  ///
  /// In bg, this message translates to:
  /// **'Премахни рекламите на цената на едно кафе'**
  String get removeAdsCoffee;

  /// No description provided for @removeAdsAction.
  ///
  /// In bg, this message translates to:
  /// **'Премахни'**
  String get removeAdsAction;

  /// No description provided for @widgetTitle.
  ///
  /// In bg, this message translates to:
  /// **'Навици'**
  String get widgetTitle;

  /// No description provided for @widgetDone.
  ///
  /// In bg, this message translates to:
  /// **'{done} / {total} днес'**
  String widgetDone(int done, int total);

  /// No description provided for @widgetStreakLine.
  ///
  /// In bg, this message translates to:
  /// **'🔥 {days} дни серия'**
  String widgetStreakLine(int days);

  /// No description provided for @widgetEmpty.
  ///
  /// In bg, this message translates to:
  /// **'Няма навици още'**
  String get widgetEmpty;

  /// No description provided for @tplWater.
  ///
  /// In bg, this message translates to:
  /// **'Пия вода'**
  String get tplWater;

  /// No description provided for @tplStretch.
  ///
  /// In bg, this message translates to:
  /// **'Разтягане'**
  String get tplStretch;

  /// No description provided for @tplMeditate.
  ///
  /// In bg, this message translates to:
  /// **'Медитация'**
  String get tplMeditate;

  /// No description provided for @tplJournal.
  ///
  /// In bg, this message translates to:
  /// **'Дневник'**
  String get tplJournal;

  /// No description provided for @tplSport.
  ///
  /// In bg, this message translates to:
  /// **'Спорт'**
  String get tplSport;

  /// No description provided for @tplSleep.
  ///
  /// In bg, this message translates to:
  /// **'Сън 8 часа'**
  String get tplSleep;

  /// No description provided for @tplHealthyFood.
  ///
  /// In bg, this message translates to:
  /// **'Здравословна храна'**
  String get tplHealthyFood;

  /// No description provided for @tplWalk.
  ///
  /// In bg, this message translates to:
  /// **'Разходка'**
  String get tplWalk;

  /// No description provided for @tplRead.
  ///
  /// In bg, this message translates to:
  /// **'Четене 30мин'**
  String get tplRead;

  /// No description provided for @tplFocusWork.
  ///
  /// In bg, this message translates to:
  /// **'Фокусирана работа'**
  String get tplFocusWork;

  /// No description provided for @tplStudy.
  ///
  /// In bg, this message translates to:
  /// **'Учене'**
  String get tplStudy;

  /// No description provided for @tplNoPhone.
  ///
  /// In bg, this message translates to:
  /// **'Без телефон 1ч'**
  String get tplNoPhone;

  /// No description provided for @tplJoy.
  ///
  /// In bg, this message translates to:
  /// **'Намирам радост'**
  String get tplJoy;

  /// No description provided for @tplNoSocial.
  ///
  /// In bg, this message translates to:
  /// **'Пауза от мрежи'**
  String get tplNoSocial;

  /// No description provided for @tplCallLovedOne.
  ///
  /// In bg, this message translates to:
  /// **'Обади се на близък'**
  String get tplCallLovedOne;

  /// No description provided for @tplFamilyTime.
  ///
  /// In bg, this message translates to:
  /// **'Време без телефон със семейството'**
  String get tplFamilyTime;

  /// No description provided for @tplThankSomeone.
  ///
  /// In bg, this message translates to:
  /// **'Благодари на някого'**
  String get tplThankSomeone;

  /// No description provided for @tplTrackExpenses.
  ///
  /// In bg, this message translates to:
  /// **'Запиши разходите за деня'**
  String get tplTrackExpenses;

  /// No description provided for @tplTidy.
  ///
  /// In bg, this message translates to:
  /// **'Разтреби 10 минути'**
  String get tplTidy;

  /// No description provided for @tplReviewBudget.
  ///
  /// In bg, this message translates to:
  /// **'Прегледай бюджета'**
  String get tplReviewBudget;

  /// No description provided for @descWater.
  ///
  /// In bg, this message translates to:
  /// **'Хидратацията подобрява енергията, концентрацията и настроението през целия ден.'**
  String get descWater;

  /// No description provided for @descStretch.
  ///
  /// In bg, this message translates to:
  /// **'Кратко разтягане отпуска мускулите и намалява напрежението от седенето.'**
  String get descStretch;

  /// No description provided for @descMeditate.
  ///
  /// In bg, this message translates to:
  /// **'Няколко минути тишина успокояват ума и намаляват стреса и тревожността.'**
  String get descMeditate;

  /// No description provided for @descJournal.
  ///
  /// In bg, this message translates to:
  /// **'Записването на мислите подрежда деня и разтоварва главата преди сън.'**
  String get descJournal;

  /// No description provided for @descSport.
  ///
  /// In bg, this message translates to:
  /// **'Движението укрепва тялото, дава енергия и подобрява съня и настроението.'**
  String get descSport;

  /// No description provided for @descSleep.
  ///
  /// In bg, this message translates to:
  /// **'Достатъчният сън възстановява тялото и ума и пази паметта и фокуса.'**
  String get descSleep;

  /// No description provided for @descHealthyFood.
  ///
  /// In bg, this message translates to:
  /// **'Балансираната храна дава стабилна енергия и подкрепя доброто здраве.'**
  String get descHealthyFood;

  /// No description provided for @descWalk.
  ///
  /// In bg, this message translates to:
  /// **'Разходката раздвижва тялото, проветрява ума и повдига настроението.'**
  String get descWalk;

  /// No description provided for @descRead.
  ///
  /// In bg, this message translates to:
  /// **'Редовното четене разширява знанията и тренира вниманието и въображението.'**
  String get descRead;

  /// No description provided for @descFocusWork.
  ///
  /// In bg, this message translates to:
  /// **'Блок съсредоточена работа без прекъсвания свършва повече за по-малко време.'**
  String get descFocusWork;

  /// No description provided for @descStudy.
  ///
  /// In bg, this message translates to:
  /// **'Малко учене всеки ден трупа умения по-трайно от редките дълги сесии.'**
  String get descStudy;

  /// No description provided for @descNoPhone.
  ///
  /// In bg, this message translates to:
  /// **'Час без телефон връща вниманието към хората и нещата около теб.'**
  String get descNoPhone;

  /// No description provided for @descJoy.
  ///
  /// In bg, this message translates to:
  /// **'Търсенето на малки радости всеки ден подхранва благодарност и добро настроение.'**
  String get descJoy;

  /// No description provided for @descNoSocial.
  ///
  /// In bg, this message translates to:
  /// **'Пауза от социалните мрежи намалява сравненията и връща спокойствието.'**
  String get descNoSocial;

  /// No description provided for @descCallLovedOne.
  ///
  /// In bg, this message translates to:
  /// **'Кратко обаждане поддържа връзките и показва на близките, че мислиш за тях.'**
  String get descCallLovedOne;

  /// No description provided for @descFamilyTime.
  ///
  /// In bg, this message translates to:
  /// **'Време без телефон със семейството създава истинска близост и спомени.'**
  String get descFamilyTime;

  /// No description provided for @descThankSomeone.
  ///
  /// In bg, this message translates to:
  /// **'Изказаната благодарност радва другия и повишава собственото ти щастие.'**
  String get descThankSomeone;

  /// No description provided for @descTrackExpenses.
  ///
  /// In bg, this message translates to:
  /// **'Записването на разходите показва къде отиват парите и къде да спестиш.'**
  String get descTrackExpenses;

  /// No description provided for @descTidy.
  ///
  /// In bg, this message translates to:
  /// **'Десет минути подреждане правят дома по-спокоен и главата по-ясна.'**
  String get descTidy;

  /// No description provided for @descReviewBudget.
  ///
  /// In bg, this message translates to:
  /// **'Редовният поглед над бюджета държи финансите под контрол и без изненади.'**
  String get descReviewBudget;

  /// No description provided for @purchaseUnavailable.
  ///
  /// In bg, this message translates to:
  /// **'Покупката не е налична в момента. Опитай по-късно.'**
  String get purchaseUnavailable;

  /// No description provided for @restorePurchasesBtn.
  ///
  /// In bg, this message translates to:
  /// **'Възстанови покупките'**
  String get restorePurchasesBtn;

  /// No description provided for @restoreChecking.
  ///
  /// In bg, this message translates to:
  /// **'Проверяваме за предишни покупки…'**
  String get restoreChecking;

  /// No description provided for @homeTitle.
  ///
  /// In bg, this message translates to:
  /// **'Днес'**
  String get homeTitle;

  /// No description provided for @templatesTooltip.
  ///
  /// In bg, this message translates to:
  /// **'Готови навици'**
  String get templatesTooltip;

  /// No description provided for @presetsEntry.
  ///
  /// In bg, this message translates to:
  /// **'Готови навици'**
  String get presetsEntry;

  /// No description provided for @greetingMorning.
  ///
  /// In bg, this message translates to:
  /// **'Добро утро'**
  String get greetingMorning;

  /// No description provided for @greetingAfternoon.
  ///
  /// In bg, this message translates to:
  /// **'Добър ден'**
  String get greetingAfternoon;

  /// No description provided for @greetingEvening.
  ///
  /// In bg, this message translates to:
  /// **'Добър вечер'**
  String get greetingEvening;

  /// No description provided for @perfectDayBonus.
  ///
  /// In bg, this message translates to:
  /// **'🏆 Перфектен ден! +50 XP бонус'**
  String get perfectDayBonus;

  /// No description provided for @levelUpTitle.
  ///
  /// In bg, this message translates to:
  /// **'Ниво {level}!'**
  String levelUpTitle(int level);

  /// No description provided for @levelXp.
  ///
  /// In bg, this message translates to:
  /// **'{xp} XP'**
  String levelXp(int xp);

  /// No description provided for @levelUpContinue.
  ///
  /// In bg, this message translates to:
  /// **'Напред!'**
  String get levelUpContinue;

  /// No description provided for @achievementUnlocked.
  ///
  /// In bg, this message translates to:
  /// **'Постижение: {title}!'**
  String achievementUnlocked(String title);

  /// No description provided for @habitsCompletedToday.
  ///
  /// In bg, this message translates to:
  /// **'{completed} / {total} навика завършени днес'**
  String habitsCompletedToday(int completed, int total);

  /// No description provided for @emptyTitle.
  ///
  /// In bg, this message translates to:
  /// **'Нямаш навици още'**
  String get emptyTitle;

  /// No description provided for @emptySubtitle.
  ///
  /// In bg, this message translates to:
  /// **'Добави ръчно или избери готов пакет'**
  String get emptySubtitle;

  /// No description provided for @choosePack.
  ///
  /// In bg, this message translates to:
  /// **'Избери пакет'**
  String get choosePack;

  /// No description provided for @packsTitle.
  ///
  /// In bg, this message translates to:
  /// **'Готови навици — избери от проверени'**
  String get packsTitle;

  /// No description provided for @packsSubtitle.
  ///
  /// In bg, this message translates to:
  /// **'Докосни пакет, за да видиш навиците в него'**
  String get packsSubtitle;

  /// No description provided for @allHabitsAdded.
  ///
  /// In bg, this message translates to:
  /// **'Всички {total} навика са добавени'**
  String allHabitsAdded(int total);

  /// No description provided for @packSomeAdded.
  ///
  /// In bg, this message translates to:
  /// **'{total} навика · {added} вече добавени'**
  String packSomeAdded(int total, int added);

  /// No description provided for @packDescCount.
  ///
  /// In bg, this message translates to:
  /// **'{description} · {total} навика'**
  String packDescCount(String description, int total);

  /// No description provided for @nHabits.
  ///
  /// In bg, this message translates to:
  /// **'{count} навика'**
  String nHabits(int count);

  /// No description provided for @timesPerDayShort.
  ///
  /// In bg, this message translates to:
  /// **'{times}x на ден'**
  String timesPerDayShort(int times);

  /// No description provided for @exitBtn.
  ///
  /// In bg, this message translates to:
  /// **'Изход'**
  String get exitBtn;

  /// No description provided for @allAddedShort.
  ///
  /// In bg, this message translates to:
  /// **'Всички са добавени'**
  String get allAddedShort;

  /// No description provided for @addN.
  ///
  /// In bg, this message translates to:
  /// **'Добави ({count})'**
  String addN(int count);

  /// No description provided for @newHabit.
  ///
  /// In bg, this message translates to:
  /// **'Нов навик'**
  String get newHabit;

  /// No description provided for @habitName.
  ///
  /// In bg, this message translates to:
  /// **'Име на навика'**
  String get habitName;

  /// No description provided for @habitNameHint.
  ///
  /// In bg, this message translates to:
  /// **'Напр. Пия вода'**
  String get habitNameHint;

  /// No description provided for @timesPerDay.
  ///
  /// In bg, this message translates to:
  /// **'Пъти на ден'**
  String get timesPerDay;

  /// No description provided for @iconLabel.
  ///
  /// In bg, this message translates to:
  /// **'Иконка'**
  String get iconLabel;

  /// No description provided for @colorLabel.
  ///
  /// In bg, this message translates to:
  /// **'Цвят'**
  String get colorLabel;

  /// No description provided for @cancel.
  ///
  /// In bg, this message translates to:
  /// **'Отказ'**
  String get cancel;

  /// No description provided for @add.
  ///
  /// In bg, this message translates to:
  /// **'Добави'**
  String get add;

  /// No description provided for @editHabit.
  ///
  /// In bg, this message translates to:
  /// **'Редакция на навик'**
  String get editHabit;

  /// No description provided for @save.
  ///
  /// In bg, this message translates to:
  /// **'Запази'**
  String get save;

  /// No description provided for @deleteHabit.
  ///
  /// In bg, this message translates to:
  /// **'Изтриване на навик'**
  String get deleteHabit;

  /// No description provided for @deleteHabitConfirm.
  ///
  /// In bg, this message translates to:
  /// **'Сигурен ли си, че искаш да изтриеш „{name}“?'**
  String deleteHabitConfirm(String name);

  /// No description provided for @delete.
  ///
  /// In bg, this message translates to:
  /// **'Изтрий'**
  String get delete;

  /// No description provided for @packAlreadyAdded.
  ///
  /// In bg, this message translates to:
  /// **'Навиците от „{name}“ вече са добавени'**
  String packAlreadyAdded(String name);

  /// No description provided for @packAddedCount.
  ///
  /// In bg, this message translates to:
  /// **'Добавени {count} навика от „{name}“'**
  String packAddedCount(int count, String name);

  /// No description provided for @addHabitFab.
  ///
  /// In bg, this message translates to:
  /// **'Навик'**
  String get addHabitFab;

  /// No description provided for @editMenu.
  ///
  /// In bg, this message translates to:
  /// **'Редакция'**
  String get editMenu;

  /// No description provided for @deleteMenu.
  ///
  /// In bg, this message translates to:
  /// **'Изтриване'**
  String get deleteMenu;

  /// No description provided for @advancedSection.
  ///
  /// In bg, this message translates to:
  /// **'Разширени (Атомни навици)'**
  String get advancedSection;

  /// No description provided for @identityLabel.
  ///
  /// In bg, this message translates to:
  /// **'Кой ставаш?'**
  String get identityLabel;

  /// No description provided for @identityHint.
  ///
  /// In bg, this message translates to:
  /// **'напр. здрав човек, четящ'**
  String get identityHint;

  /// No description provided for @identityVoteFeedback.
  ///
  /// In bg, this message translates to:
  /// **'+1 глас за „{identity}“'**
  String identityVoteFeedback(String identity);

  /// No description provided for @identityVotesLine.
  ///
  /// In bg, this message translates to:
  /// **'🗳 {count, plural, one{{count} глас} other{{count} гласа}} за „{identity}“'**
  String identityVotesLine(int count, String identity);

  /// No description provided for @miniVersionLabel.
  ///
  /// In bg, this message translates to:
  /// **'Мини-версия (2 минути)'**
  String get miniVersionLabel;

  /// No description provided for @miniVersionHint.
  ///
  /// In bg, this message translates to:
  /// **'напр. обувам маратонките'**
  String get miniVersionHint;

  /// No description provided for @miniVersionTooltip.
  ///
  /// In bg, this message translates to:
  /// **'Мини-версия — брои се като изпълнение'**
  String get miniVersionTooltip;

  /// No description provided for @stackAfterLabel.
  ///
  /// In bg, this message translates to:
  /// **'След кой навик?'**
  String get stackAfterLabel;

  /// No description provided for @stackAfterNone.
  ///
  /// In bg, this message translates to:
  /// **'Без'**
  String get stackAfterNone;

  /// No description provided for @stackAfterCard.
  ///
  /// In bg, this message translates to:
  /// **'⛓ След „{anchor}“'**
  String stackAfterCard(String anchor);

  /// No description provided for @notifStackTitle.
  ///
  /// In bg, this message translates to:
  /// **'⛓ Твой ред: {habit}'**
  String notifStackTitle(String habit);

  /// No description provided for @notifStackBody.
  ///
  /// In bg, this message translates to:
  /// **'Точно след „{anchor}“ — направи го сега.'**
  String notifStackBody(String anchor);

  /// No description provided for @rewardLabel.
  ///
  /// In bg, this message translates to:
  /// **'След това ще си позволя…'**
  String get rewardLabel;

  /// No description provided for @rewardHint.
  ///
  /// In bg, this message translates to:
  /// **'напр. епизод от сериала'**
  String get rewardHint;

  /// No description provided for @rewardFeedback.
  ///
  /// In bg, this message translates to:
  /// **'🎁 Заслужи си: {reward}'**
  String rewardFeedback(String reward);

  /// No description provided for @rewardCard.
  ///
  /// In bg, this message translates to:
  /// **'🎁 Награда: {reward}'**
  String rewardCard(String reward);

  /// No description provided for @intentionTimeLabel.
  ///
  /// In bg, this message translates to:
  /// **'Час'**
  String get intentionTimeLabel;

  /// No description provided for @intentionPlaceLabel.
  ///
  /// In bg, this message translates to:
  /// **'Място'**
  String get intentionPlaceLabel;

  /// No description provided for @intentionPlaceHint.
  ///
  /// In bg, this message translates to:
  /// **'напр. в кухнята'**
  String get intentionPlaceHint;

  /// No description provided for @intentionPick.
  ///
  /// In bg, this message translates to:
  /// **'Избери час'**
  String get intentionPick;

  /// No description provided for @intentionClear.
  ///
  /// In bg, this message translates to:
  /// **'Изчисти'**
  String get intentionClear;

  /// No description provided for @intentionCard.
  ///
  /// In bg, this message translates to:
  /// **'🕒 в {time}'**
  String intentionCard(String time);

  /// No description provided for @intentionCardPlace.
  ///
  /// In bg, this message translates to:
  /// **'🕒 в {time} · {place}'**
  String intentionCardPlace(String time, String place);

  /// No description provided for @notifIntentionTitle.
  ///
  /// In bg, this message translates to:
  /// **'🕒 Време е: {habit}'**
  String notifIntentionTitle(String habit);

  /// No description provided for @notifIntentionBody.
  ///
  /// In bg, this message translates to:
  /// **'Направи го сега — {place}.'**
  String notifIntentionBody(String place);

  /// No description provided for @notifIntentionBodyNoPlace.
  ///
  /// In bg, this message translates to:
  /// **'Направи го сега.'**
  String get notifIntentionBodyNoPlace;

  /// No description provided for @advancedOptional.
  ///
  /// In bg, this message translates to:
  /// **'по избор'**
  String get advancedOptional;

  /// No description provided for @atomicIntroTitle.
  ///
  /// In bg, this message translates to:
  /// **'Какво са Атомни навици?'**
  String get atomicIntroTitle;

  /// No description provided for @atomicIntro.
  ///
  /// In bg, this message translates to:
  /// **'Малки промени, големи резултати. Вместо да разчиташ на мотивация, направи навика очевиден, лесен, привлекателен и възнаграждаващ. Полетата по-долу са по избор — попълни само каквото ти помага.'**
  String get atomicIntro;

  /// No description provided for @atomicMenu.
  ///
  /// In bg, this message translates to:
  /// **'Атомни навици'**
  String get atomicMenu;

  /// No description provided for @newHabitSubtitle.
  ///
  /// In bg, this message translates to:
  /// **'Стъпка към това кой ставаш'**
  String get newHabitSubtitle;

  /// No description provided for @iconChangeHint.
  ///
  /// In bg, this message translates to:
  /// **'Докосни, за да смениш иконата'**
  String get iconChangeHint;

  /// No description provided for @stickTitle.
  ///
  /// In bg, this message translates to:
  /// **'Затвърди навика'**
  String get stickTitle;

  /// No description provided for @stickSubtitle.
  ///
  /// In bg, this message translates to:
  /// **'Незадължително · по „Атомни навици“'**
  String get stickSubtitle;

  /// No description provided for @stickBanner.
  ///
  /// In bg, this message translates to:
  /// **'💡 Направи този навик по-лесен за спазване →'**
  String get stickBanner;

  /// No description provided for @stickHint.
  ///
  /// In bg, this message translates to:
  /// **'Попълни колкото искаш — и празно е валиден навик.'**
  String get stickHint;

  /// No description provided for @freqHeading.
  ///
  /// In bg, this message translates to:
  /// **'Колко често'**
  String get freqHeading;

  /// No description provided for @freqCountDay.
  ///
  /// In bg, this message translates to:
  /// **'Колко пъти на ден'**
  String get freqCountDay;

  /// No description provided for @freqCountWeek.
  ///
  /// In bg, this message translates to:
  /// **'Колко пъти на седмица'**
  String get freqCountWeek;

  /// No description provided for @freqCountMonth.
  ///
  /// In bg, this message translates to:
  /// **'Колко пъти на месец'**
  String get freqCountMonth;

  /// No description provided for @freqDay.
  ///
  /// In bg, this message translates to:
  /// **'Ден'**
  String get freqDay;

  /// No description provided for @freqWeek.
  ///
  /// In bg, this message translates to:
  /// **'Седмица'**
  String get freqWeek;

  /// No description provided for @freqMonth.
  ///
  /// In bg, this message translates to:
  /// **'Месец'**
  String get freqMonth;

  /// No description provided for @freqWeeklyShort.
  ///
  /// In bg, this message translates to:
  /// **'седмично'**
  String get freqWeeklyShort;

  /// No description provided for @freqMonthlyShort.
  ///
  /// In bg, this message translates to:
  /// **'месечно'**
  String get freqMonthlyShort;

  /// No description provided for @sentBecome.
  ///
  /// In bg, this message translates to:
  /// **'Искам да стана'**
  String get sentBecome;

  /// No description provided for @sentWill.
  ///
  /// In bg, this message translates to:
  /// **'Ще направя'**
  String get sentWill;

  /// No description provided for @sentInTime.
  ///
  /// In bg, this message translates to:
  /// **'в'**
  String get sentInTime;

  /// No description provided for @sentAtPlace.
  ///
  /// In bg, this message translates to:
  /// **'на'**
  String get sentAtPlace;

  /// No description provided for @sentAfter.
  ///
  /// In bg, this message translates to:
  /// **'След като'**
  String get sentAfter;

  /// No description provided for @sentHardDay.
  ///
  /// In bg, this message translates to:
  /// **'Труден ден'**
  String get sentHardDay;

  /// No description provided for @sentThen.
  ///
  /// In bg, this message translates to:
  /// **'После'**
  String get sentThen;

  /// No description provided for @pillIdentityEmpty.
  ///
  /// In bg, this message translates to:
  /// **'идентичност'**
  String get pillIdentityEmpty;

  /// No description provided for @pillNameFallback.
  ///
  /// In bg, this message translates to:
  /// **'това'**
  String get pillNameFallback;

  /// No description provided for @pillTimeEmpty.
  ///
  /// In bg, this message translates to:
  /// **'час'**
  String get pillTimeEmpty;

  /// No description provided for @pillPlaceEmpty.
  ///
  /// In bg, this message translates to:
  /// **'място'**
  String get pillPlaceEmpty;

  /// No description provided for @pillAnchorEmpty.
  ///
  /// In bg, this message translates to:
  /// **'навик'**
  String get pillAnchorEmpty;

  /// No description provided for @pillMiniEmpty.
  ///
  /// In bg, this message translates to:
  /// **'мини-версия'**
  String get pillMiniEmpty;

  /// No description provided for @pillRewardEmpty.
  ///
  /// In bg, this message translates to:
  /// **'награда'**
  String get pillRewardEmpty;

  /// No description provided for @sentGoal.
  ///
  /// In bg, this message translates to:
  /// **'Цел'**
  String get sentGoal;

  /// No description provided for @sentGoalPer.
  ///
  /// In bg, this message translates to:
  /// **'за'**
  String get sentGoalPer;

  /// No description provided for @pillGoalEmpty.
  ///
  /// In bg, this message translates to:
  /// **'число'**
  String get pillGoalEmpty;

  /// No description provided for @goalPeriodYear.
  ///
  /// In bg, this message translates to:
  /// **'Година'**
  String get goalPeriodYear;

  /// No description provided for @goalPeriodMonth.
  ///
  /// In bg, this message translates to:
  /// **'Месец'**
  String get goalPeriodMonth;

  /// No description provided for @goalPeriodOngoing.
  ///
  /// In bg, this message translates to:
  /// **'Общо'**
  String get goalPeriodOngoing;

  /// No description provided for @editGoalTitle.
  ///
  /// In bg, this message translates to:
  /// **'Цел (брой)'**
  String get editGoalTitle;

  /// No description provided for @goalTargetHint.
  ///
  /// In bg, this message translates to:
  /// **'напр. 24'**
  String get goalTargetHint;

  /// No description provided for @editGoalPeriodTitle.
  ///
  /// In bg, this message translates to:
  /// **'За какъв период?'**
  String get editGoalPeriodTitle;

  /// No description provided for @goalCountFromNow.
  ///
  /// In bg, this message translates to:
  /// **'Броенето започва отсега'**
  String get goalCountFromNow;

  /// No description provided for @periodScopeDay.
  ///
  /// In bg, this message translates to:
  /// **'днес'**
  String get periodScopeDay;

  /// No description provided for @periodScopeWeek.
  ///
  /// In bg, this message translates to:
  /// **'тази седмица'**
  String get periodScopeWeek;

  /// No description provided for @periodScopeMonth.
  ///
  /// In bg, this message translates to:
  /// **'този месец'**
  String get periodScopeMonth;

  /// No description provided for @goalCardYear.
  ///
  /// In bg, this message translates to:
  /// **'🎯 Годишна цел: {count} / {target} · {percent}%'**
  String goalCardYear(int count, int target, int percent);

  /// No description provided for @goalCardMonth.
  ///
  /// In bg, this message translates to:
  /// **'🎯 Месечна цел: {count} / {target} · {percent}%'**
  String goalCardMonth(int count, int target, int percent);

  /// No description provided for @goalCardOngoing.
  ///
  /// In bg, this message translates to:
  /// **'🎯 Обща цел: {count} / {target} · {percent}%'**
  String goalCardOngoing(int count, int target, int percent);

  /// No description provided for @goalCardDone.
  ///
  /// In bg, this message translates to:
  /// **'🎯 Целта е постигната: {target} / {target} ✓'**
  String goalCardDone(int target);

  /// No description provided for @goalRaiseHint.
  ///
  /// In bg, this message translates to:
  /// **'Надмина целта — искаш ли по-висока?'**
  String get goalRaiseHint;

  /// No description provided for @goalRaiseAction.
  ///
  /// In bg, this message translates to:
  /// **'Повиши целта'**
  String get goalRaiseAction;

  /// No description provided for @goalRaiseDismiss.
  ///
  /// In bg, this message translates to:
  /// **'Скрий'**
  String get goalRaiseDismiss;

  /// No description provided for @voteBadge.
  ///
  /// In bg, this message translates to:
  /// **'+1 ГЛАС'**
  String get voteBadge;

  /// No description provided for @voteTagText.
  ///
  /// In bg, this message translates to:
  /// **'Всяко отмятане е глас, че си „{identity}“'**
  String voteTagText(String identity);

  /// No description provided for @editIdentityTitle.
  ///
  /// In bg, this message translates to:
  /// **'Кой ставаш?'**
  String get editIdentityTitle;

  /// No description provided for @editPlaceTitle.
  ///
  /// In bg, this message translates to:
  /// **'Къде ще го правиш?'**
  String get editPlaceTitle;

  /// No description provided for @editMiniTitle.
  ///
  /// In bg, this message translates to:
  /// **'Мини-версия за труден ден'**
  String get editMiniTitle;

  /// No description provided for @miniWhy.
  ///
  /// In bg, this message translates to:
  /// **'Смали навика толкова, че да е невъзможно да откажеш.'**
  String get miniWhy;

  /// No description provided for @editRewardTitle.
  ///
  /// In bg, this message translates to:
  /// **'Награда след това'**
  String get editRewardTitle;

  /// No description provided for @rewardWhy.
  ///
  /// In bg, this message translates to:
  /// **'Свържи навика с нещо приятно — така ще ти се иска да го правиш.'**
  String get rewardWhy;

  /// No description provided for @editAnchorTitle.
  ///
  /// In bg, this message translates to:
  /// **'След кой навик?'**
  String get editAnchorTitle;

  /// No description provided for @stackWhy.
  ///
  /// In bg, this message translates to:
  /// **'Закачи новия навик за стар — старият е напомнянето.'**
  String get stackWhy;

  /// No description provided for @stackExample.
  ///
  /// In bg, this message translates to:
  /// **'напр. След сутрешното кафе → 1 страница четене'**
  String get stackExample;

  /// No description provided for @editTimeTitle.
  ///
  /// In bg, this message translates to:
  /// **'Кога?'**
  String get editTimeTitle;

  /// No description provided for @timePickChoose.
  ///
  /// In bg, this message translates to:
  /// **'Избери час'**
  String get timePickChoose;

  /// No description provided for @timeRemove.
  ///
  /// In bg, this message translates to:
  /// **'Премахни часа'**
  String get timeRemove;

  /// No description provided for @editDone.
  ///
  /// In bg, this message translates to:
  /// **'Готово'**
  String get editDone;

  /// No description provided for @atomicIdentityTitle.
  ///
  /// In bg, this message translates to:
  /// **'Идентичност'**
  String get atomicIdentityTitle;

  /// No description provided for @atomicIdentityDesc.
  ///
  /// In bg, this message translates to:
  /// **'Всяко изпълнение е глас за човека, който ставаш.'**
  String get atomicIdentityDesc;

  /// No description provided for @atomicMiniTitle.
  ///
  /// In bg, this message translates to:
  /// **'Лесен старт (2 минути)'**
  String get atomicMiniTitle;

  /// No description provided for @atomicMiniDesc.
  ///
  /// In bg, this message translates to:
  /// **'Смали навика до нещо, което отнема 2 минути.'**
  String get atomicMiniDesc;

  /// No description provided for @atomicWhenTitle.
  ///
  /// In bg, this message translates to:
  /// **'Кога и къде'**
  String get atomicWhenTitle;

  /// No description provided for @atomicWhenDesc.
  ///
  /// In bg, this message translates to:
  /// **'Точен план води до реално напомняне в този час.'**
  String get atomicWhenDesc;

  /// No description provided for @atomicStackTitle.
  ///
  /// In bg, this message translates to:
  /// **'След друг навик'**
  String get atomicStackTitle;

  /// No description provided for @atomicStackDesc.
  ///
  /// In bg, this message translates to:
  /// **'Закачи го веднага след нещо, което вече правиш.'**
  String get atomicStackDesc;

  /// No description provided for @atomicRewardTitle.
  ///
  /// In bg, this message translates to:
  /// **'Награда'**
  String get atomicRewardTitle;

  /// No description provided for @atomicRewardDesc.
  ///
  /// In bg, this message translates to:
  /// **'Дай си малък повод веднага след това.'**
  String get atomicRewardDesc;

  /// No description provided for @intentionSentence.
  ///
  /// In bg, this message translates to:
  /// **'Ще правя това в {time}'**
  String intentionSentence(String time);

  /// No description provided for @intentionSentencePlace.
  ///
  /// In bg, this message translates to:
  /// **'Ще правя това в {time} · {place}'**
  String intentionSentencePlace(String time, String place);

  /// No description provided for @monthSummaryCompleted.
  ///
  /// In bg, this message translates to:
  /// **'завършени'**
  String get monthSummaryCompleted;

  /// No description provided for @monthSummaryBestStreak.
  ///
  /// In bg, this message translates to:
  /// **'най-добра серия'**
  String get monthSummaryBestStreak;

  /// No description provided for @monthSummaryAvg.
  ///
  /// In bg, this message translates to:
  /// **'среден успех'**
  String get monthSummaryAvg;

  /// No description provided for @legendFull.
  ///
  /// In bg, this message translates to:
  /// **'Напълно завършен'**
  String get legendFull;

  /// No description provided for @legendPartial.
  ///
  /// In bg, this message translates to:
  /// **'Частично'**
  String get legendPartial;

  /// No description provided for @legendMissed.
  ///
  /// In bg, this message translates to:
  /// **'Пропуснат'**
  String get legendMissed;

  /// No description provided for @legendPaused.
  ///
  /// In bg, this message translates to:
  /// **'Извън програмата'**
  String get legendPaused;

  /// No description provided for @heatmapPaused.
  ///
  /// In bg, this message translates to:
  /// **'Пауза'**
  String get heatmapPaused;

  /// No description provided for @pauseMarkPeriod.
  ///
  /// In bg, this message translates to:
  /// **'Маркирай период извън програмата'**
  String get pauseMarkPeriod;

  /// No description provided for @pauseMarkDay.
  ///
  /// In bg, this message translates to:
  /// **'Маркирай като извън програмата'**
  String get pauseMarkDay;

  /// No description provided for @pauseRemove.
  ///
  /// In bg, this message translates to:
  /// **'Върни в програмата'**
  String get pauseRemove;

  /// No description provided for @pauseDayIsPaused.
  ///
  /// In bg, this message translates to:
  /// **'Този ден е извън програмата — не се брои за пропуснат.'**
  String get pauseDayIsPaused;

  /// No description provided for @pauseDaySuccess.
  ///
  /// In bg, this message translates to:
  /// **'Успех: {percent}%'**
  String pauseDaySuccess(int percent);

  /// No description provided for @pauseListTitle.
  ///
  /// In bg, this message translates to:
  /// **'Дни извън програмата'**
  String get pauseListTitle;

  /// No description provided for @pauseSettingsHint.
  ///
  /// In bg, this message translates to:
  /// **'Заминаваш в отпуска или си болен? Маркирай дни като „извън програмата“ от Календара — серията не се къса и не се броят за пропуснати.'**
  String get pauseSettingsHint;

  /// No description provided for @commonOk.
  ///
  /// In bg, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @whatsNewTitle.
  ///
  /// In bg, this message translates to:
  /// **'Какво ново'**
  String get whatsNewTitle;

  /// No description provided for @whatsNewGotIt.
  ///
  /// In bg, this message translates to:
  /// **'Разбрах'**
  String get whatsNewGotIt;

  /// No description provided for @whatsNewPauseTitle.
  ///
  /// In bg, this message translates to:
  /// **'Дни извън програмата'**
  String get whatsNewPauseTitle;

  /// No description provided for @whatsNewPauseBody.
  ///
  /// In bg, this message translates to:
  /// **'Заминаваш в отпуска или си болен? Маркирай дни или период от Календара — серията не се къса и тези дни не се броят за пропуснати.'**
  String get whatsNewPauseBody;

  /// No description provided for @whatsNewGoalTitle.
  ///
  /// In bg, this message translates to:
  /// **'Числова цел за навик'**
  String get whatsNewGoalTitle;

  /// No description provided for @whatsNewGoalBody.
  ///
  /// In bg, this message translates to:
  /// **'Задай цел като 24 за година или 12 за месец и следи брояча на живо.'**
  String get whatsNewGoalBody;

  /// No description provided for @whatsNewWidgetTitle.
  ///
  /// In bg, this message translates to:
  /// **'Widget за начален екран'**
  String get whatsNewWidgetTitle;

  /// No description provided for @whatsNewWidgetBody.
  ///
  /// In bg, this message translates to:
  /// **'Виж днешния напредък, броя и серията директно от началния екран.'**
  String get whatsNewWidgetBody;

  /// No description provided for @statsTitle.
  ///
  /// In bg, this message translates to:
  /// **'Статистика'**
  String get statsTitle;

  /// No description provided for @statOverallSuccess.
  ///
  /// In bg, this message translates to:
  /// **'Общ успех'**
  String get statOverallSuccess;

  /// No description provided for @statCurrentStreak.
  ///
  /// In bg, this message translates to:
  /// **'Текущ streak'**
  String get statCurrentStreak;

  /// No description provided for @statLongestStreak.
  ///
  /// In bg, this message translates to:
  /// **'Най-дълъг streak'**
  String get statLongestStreak;

  /// No description provided for @statActiveHabits.
  ///
  /// In bg, this message translates to:
  /// **'Активни навици'**
  String get statActiveHabits;

  /// No description provided for @statDays.
  ///
  /// In bg, this message translates to:
  /// **'{count} дни'**
  String statDays(int count);

  /// No description provided for @last7Days.
  ///
  /// In bg, this message translates to:
  /// **'Последни 7 дни'**
  String get last7Days;

  /// No description provided for @achievementsTitle.
  ///
  /// In bg, this message translates to:
  /// **'Постижения'**
  String get achievementsTitle;

  /// No description provided for @levelAndTitle.
  ///
  /// In bg, this message translates to:
  /// **'Ниво {level} · {title}'**
  String levelAndTitle(int level, String title);

  /// No description provided for @xpToNextLevel.
  ///
  /// In bg, this message translates to:
  /// **'{xp} XP · {remaining} до следващото ниво'**
  String xpToNextLevel(int xp, int remaining);

  /// No description provided for @xpMaxLevel.
  ///
  /// In bg, this message translates to:
  /// **'{xp} XP · Максимално ниво!'**
  String xpMaxLevel(int xp);

  /// No description provided for @settingsTitle.
  ///
  /// In bg, this message translates to:
  /// **'Настройки'**
  String get settingsTitle;

  /// No description provided for @sectionProfile.
  ///
  /// In bg, this message translates to:
  /// **'Профил'**
  String get sectionProfile;

  /// No description provided for @sectionAds.
  ///
  /// In bg, this message translates to:
  /// **'Реклами'**
  String get sectionAds;

  /// No description provided for @sectionAppearance.
  ///
  /// In bg, this message translates to:
  /// **'Визия'**
  String get sectionAppearance;

  /// No description provided for @sectionReminders.
  ///
  /// In bg, this message translates to:
  /// **'Напомняния'**
  String get sectionReminders;

  /// No description provided for @sectionMusic.
  ///
  /// In bg, this message translates to:
  /// **'Музика'**
  String get sectionMusic;

  /// No description provided for @sectionData.
  ///
  /// In bg, this message translates to:
  /// **'Данни'**
  String get sectionData;

  /// No description provided for @sectionStreak.
  ///
  /// In bg, this message translates to:
  /// **'Серия'**
  String get sectionStreak;

  /// No description provided for @sectionLanguage.
  ///
  /// In bg, this message translates to:
  /// **'Език'**
  String get sectionLanguage;

  /// No description provided for @sectionInfo.
  ///
  /// In bg, this message translates to:
  /// **'Информация'**
  String get sectionInfo;

  /// No description provided for @groupAppearance.
  ///
  /// In bg, this message translates to:
  /// **'Външен вид'**
  String get groupAppearance;

  /// No description provided for @groupHabitsStreaks.
  ///
  /// In bg, this message translates to:
  /// **'Навици и серии'**
  String get groupHabitsStreaks;

  /// No description provided for @groupNotifications.
  ///
  /// In bg, this message translates to:
  /// **'Известия'**
  String get groupNotifications;

  /// No description provided for @groupData.
  ///
  /// In bg, this message translates to:
  /// **'Данни'**
  String get groupData;

  /// No description provided for @groupMore.
  ///
  /// In bg, this message translates to:
  /// **'Още'**
  String get groupMore;

  /// No description provided for @crossPromoSectionLabel.
  ///
  /// In bg, this message translates to:
  /// **'Още от 1969'**
  String get crossPromoSectionLabel;

  /// No description provided for @crossPromoTitle.
  ///
  /// In bg, this message translates to:
  /// **'Taskify'**
  String get crossPromoTitle;

  /// No description provided for @crossPromoBody.
  ///
  /// In bg, this message translates to:
  /// **'Задачи и напомняния — другото ни приложение.'**
  String get crossPromoBody;

  /// No description provided for @crossPromoCta.
  ///
  /// In bg, this message translates to:
  /// **'Изтегли'**
  String get crossPromoCta;

  /// No description provided for @crossPromoOpen.
  ///
  /// In bg, this message translates to:
  /// **'Отвори'**
  String get crossPromoOpen;

  /// No description provided for @streakFreeze.
  ///
  /// In bg, this message translates to:
  /// **'Гратисен ден'**
  String get streakFreeze;

  /// No description provided for @streakFreezeSub.
  ///
  /// In bg, this message translates to:
  /// **'Един пропуснат ден не къса серията'**
  String get streakFreezeSub;

  /// No description provided for @heatmapTitle.
  ///
  /// In bg, this message translates to:
  /// **'Активност през годината'**
  String get heatmapTitle;

  /// No description provided for @heatmapLess.
  ///
  /// In bg, this message translates to:
  /// **'По-малко'**
  String get heatmapLess;

  /// No description provided for @heatmapMore.
  ///
  /// In bg, this message translates to:
  /// **'Повече'**
  String get heatmapMore;

  /// No description provided for @profileAdFree.
  ///
  /// In bg, this message translates to:
  /// **'✨ Без реклами'**
  String get profileAdFree;

  /// No description provided for @profileFreePlan.
  ///
  /// In bg, this message translates to:
  /// **'Безплатен план'**
  String get profileFreePlan;

  /// No description provided for @editTooltip.
  ///
  /// In bg, this message translates to:
  /// **'Промени'**
  String get editTooltip;

  /// No description provided for @yourName.
  ///
  /// In bg, this message translates to:
  /// **'Твоето име'**
  String get yourName;

  /// No description provided for @nickname.
  ///
  /// In bg, this message translates to:
  /// **'Псевдоним'**
  String get nickname;

  /// No description provided for @adsRemovedTitle.
  ///
  /// In bg, this message translates to:
  /// **'Рекламите са премахнати'**
  String get adsRemovedTitle;

  /// No description provided for @adsRemovedThanks.
  ///
  /// In bg, this message translates to:
  /// **'Благодарим за подкрепата!'**
  String get adsRemovedThanks;

  /// No description provided for @adFreeShort.
  ///
  /// In bg, this message translates to:
  /// **'Без реклами'**
  String get adFreeShort;

  /// No description provided for @adsRemoveSupport.
  ///
  /// In bg, this message translates to:
  /// **'Подкрепи приложението и махни рекламите завинаги.'**
  String get adsRemoveSupport;

  /// No description provided for @musicHint.
  ///
  /// In bg, this message translates to:
  /// **'Релаксираща музика свири с бутона ♪ горе в лентата.'**
  String get musicHint;

  /// No description provided for @sleepTimer.
  ///
  /// In bg, this message translates to:
  /// **'Таймер за спиране'**
  String get sleepTimer;

  /// No description provided for @timerOff.
  ///
  /// In bg, this message translates to:
  /// **'Изкл'**
  String get timerOff;

  /// No description provided for @timerMinutes.
  ///
  /// In bg, this message translates to:
  /// **'{count} мин'**
  String timerMinutes(int count);

  /// No description provided for @dataHint.
  ///
  /// In bg, this message translates to:
  /// **'Запази навиците и историята си във файл или ги възстанови на друго устройство.'**
  String get dataHint;

  /// No description provided for @backupBtn.
  ///
  /// In bg, this message translates to:
  /// **'Бекъп'**
  String get backupBtn;

  /// No description provided for @restoreBtn.
  ///
  /// In bg, this message translates to:
  /// **'Възстанови'**
  String get restoreBtn;

  /// No description provided for @saveBackupDialog.
  ///
  /// In bg, this message translates to:
  /// **'Запази бекъп'**
  String get saveBackupDialog;

  /// No description provided for @backupSaved.
  ///
  /// In bg, this message translates to:
  /// **'Бекъпът е запазен.'**
  String get backupSaved;

  /// No description provided for @backupError.
  ///
  /// In bg, this message translates to:
  /// **'Грешка при създаване на бекъп.'**
  String get backupError;

  /// No description provided for @restoreSuccess.
  ///
  /// In bg, this message translates to:
  /// **'Данните са възстановени.'**
  String get restoreSuccess;

  /// No description provided for @restoreInvalid.
  ///
  /// In bg, this message translates to:
  /// **'Невалиден файл за възстановяване.'**
  String get restoreInvalid;

  /// No description provided for @restoreTooNew.
  ///
  /// In bg, this message translates to:
  /// **'Този архив е от по-нова версия на приложението. Обнови приложението, за да го възстановиш.'**
  String get restoreTooNew;

  /// No description provided for @restoreConfirmTitle.
  ///
  /// In bg, this message translates to:
  /// **'Възстановяване на данни'**
  String get restoreConfirmTitle;

  /// No description provided for @restoreConfirmBody.
  ///
  /// In bg, this message translates to:
  /// **'Това ще замести текущите ти данни с тези от архива. Действието е необратимо.'**
  String get restoreConfirmBody;

  /// No description provided for @restoreReplace.
  ///
  /// In bg, this message translates to:
  /// **'Замести'**
  String get restoreReplace;

  /// No description provided for @themeDark.
  ///
  /// In bg, this message translates to:
  /// **'Тъмна'**
  String get themeDark;

  /// No description provided for @themeAuto.
  ///
  /// In bg, this message translates to:
  /// **'Авто'**
  String get themeAuto;

  /// No description provided for @themeLight.
  ///
  /// In bg, this message translates to:
  /// **'Светла'**
  String get themeLight;

  /// No description provided for @languageBulgarian.
  ///
  /// In bg, this message translates to:
  /// **'Български'**
  String get languageBulgarian;

  /// No description provided for @languageEnglish.
  ///
  /// In bg, this message translates to:
  /// **'English'**
  String get languageEnglish;

  /// No description provided for @languageDutch.
  ///
  /// In bg, this message translates to:
  /// **'Nederlands'**
  String get languageDutch;

  /// No description provided for @dailyReminder.
  ///
  /// In bg, this message translates to:
  /// **'Ежедневно напомняне'**
  String get dailyReminder;

  /// No description provided for @dailyReminderSub.
  ///
  /// In bg, this message translates to:
  /// **'Фиксиран час всеки ден'**
  String get dailyReminderSub;

  /// No description provided for @reminderTime.
  ///
  /// In bg, this message translates to:
  /// **'Час'**
  String get reminderTime;

  /// No description provided for @smartReminders.
  ///
  /// In bg, this message translates to:
  /// **'Smart напомняния'**
  String get smartReminders;

  /// No description provided for @smartRemindersSub.
  ///
  /// In bg, this message translates to:
  /// **'Проследява прогреса — напомня само при нужда (09:00 / 14:00 / 19:30)'**
  String get smartRemindersSub;

  /// No description provided for @silent.
  ///
  /// In bg, this message translates to:
  /// **'Без звук'**
  String get silent;

  /// No description provided for @silentSub.
  ///
  /// In bg, this message translates to:
  /// **'Smart напомняния — без звук и вибрация'**
  String get silentSub;

  /// No description provided for @remindersUpdated.
  ///
  /// In bg, this message translates to:
  /// **'Напомнянията са обновени.'**
  String get remindersUpdated;

  /// No description provided for @version.
  ///
  /// In bg, this message translates to:
  /// **'Версия'**
  String get version;

  /// No description provided for @infoTagline.
  ///
  /// In bg, this message translates to:
  /// **'Habits — tracker за навици с XP, постижения и smart напомняния.'**
  String get infoTagline;

  /// No description provided for @skip.
  ///
  /// In bg, this message translates to:
  /// **'Пропусни'**
  String get skip;

  /// No description provided for @next.
  ///
  /// In bg, this message translates to:
  /// **'Напред'**
  String get next;

  /// No description provided for @start.
  ///
  /// In bg, this message translates to:
  /// **'Старт!'**
  String get start;

  /// No description provided for @onboardTagline.
  ///
  /// In bg, this message translates to:
  /// **'Изгради по-добри навици.\nПромени живота си.'**
  String get onboardTagline;

  /// No description provided for @onboardFeature1.
  ///
  /// In bg, this message translates to:
  /// **'Проследявай навиците си всеки ден'**
  String get onboardFeature1;

  /// No description provided for @onboardFeature2.
  ///
  /// In bg, this message translates to:
  /// **'Streak и XP система за мотивация'**
  String get onboardFeature2;

  /// No description provided for @onboardFeature3.
  ///
  /// In bg, this message translates to:
  /// **'Постижения за всеки milestone'**
  String get onboardFeature3;

  /// No description provided for @onboardTrackTitle.
  ///
  /// In bg, this message translates to:
  /// **'Проследявай напредъка'**
  String get onboardTrackTitle;

  /// No description provided for @onboardTrackSub.
  ///
  /// In bg, this message translates to:
  /// **'Виж как се подобряваш ден след ден'**
  String get onboardTrackSub;

  /// No description provided for @todayProgress.
  ///
  /// In bg, this message translates to:
  /// **'Днешен прогрес'**
  String get todayProgress;

  /// No description provided for @miniStatDays.
  ///
  /// In bg, this message translates to:
  /// **'дни серия'**
  String get miniStatDays;

  /// No description provided for @miniStatAchievements.
  ///
  /// In bg, this message translates to:
  /// **'постижения'**
  String get miniStatAchievements;

  /// No description provided for @onboardNameTitle.
  ///
  /// In bg, this message translates to:
  /// **'Как да те наричаме?'**
  String get onboardNameTitle;

  /// No description provided for @onboardNameSub.
  ///
  /// In bg, this message translates to:
  /// **'Напиши своето име или псевдоним'**
  String get onboardNameSub;

  /// No description provided for @yourNameHint.
  ///
  /// In bg, this message translates to:
  /// **'Твоето име...'**
  String get yourNameHint;

  /// No description provided for @canSkip.
  ///
  /// In bg, this message translates to:
  /// **'(можеш да пропуснеш)'**
  String get canSkip;

  /// No description provided for @onboardPackTitle.
  ///
  /// In bg, this message translates to:
  /// **'Избери стартов пакет'**
  String get onboardPackTitle;

  /// No description provided for @onboardPackSub.
  ///
  /// In bg, this message translates to:
  /// **'Можеш да добавяш и премахваш навици по-късно'**
  String get onboardPackSub;

  /// No description provided for @paywallFeatureUnlimited.
  ///
  /// In bg, this message translates to:
  /// **'Неограничени навици'**
  String get paywallFeatureUnlimited;

  /// No description provided for @paywallFeatureTemplates.
  ///
  /// In bg, this message translates to:
  /// **'Всички шаблони'**
  String get paywallFeatureTemplates;

  /// No description provided for @paywallFeatureXp.
  ///
  /// In bg, this message translates to:
  /// **'XP система и постижения'**
  String get paywallFeatureXp;

  /// No description provided for @paywallFeatureStats.
  ///
  /// In bg, this message translates to:
  /// **'Детайлна статистика'**
  String get paywallFeatureStats;

  /// No description provided for @paywallFeatureNoAds.
  ///
  /// In bg, this message translates to:
  /// **'Без реклами'**
  String get paywallFeatureNoAds;

  /// No description provided for @planMonthly.
  ///
  /// In bg, this message translates to:
  /// **'Месечен'**
  String get planMonthly;

  /// No description provided for @planYearly.
  ///
  /// In bg, this message translates to:
  /// **'Годишен'**
  String get planYearly;

  /// No description provided for @planLifetime.
  ///
  /// In bg, this message translates to:
  /// **'Lifetime'**
  String get planLifetime;

  /// No description provided for @perMonth.
  ///
  /// In bg, this message translates to:
  /// **'/месец'**
  String get perMonth;

  /// No description provided for @perYear.
  ///
  /// In bg, this message translates to:
  /// **'/година'**
  String get perYear;

  /// No description provided for @oneTime.
  ///
  /// In bg, this message translates to:
  /// **'еднократно'**
  String get oneTime;

  /// No description provided for @popular.
  ///
  /// In bg, this message translates to:
  /// **'Популярен'**
  String get popular;

  /// No description provided for @paywallTagline.
  ///
  /// In bg, this message translates to:
  /// **'Постигни повече всеки ден'**
  String get paywallTagline;

  /// No description provided for @continuePremium.
  ///
  /// In bg, this message translates to:
  /// **'Продължи с Premium'**
  String get continuePremium;

  /// No description provided for @restorePurchase.
  ///
  /// In bg, this message translates to:
  /// **'Възстанови покупка'**
  String get restorePurchase;

  /// No description provided for @cancelAnytime.
  ///
  /// In bg, this message translates to:
  /// **'Анулиране по всяко време от Google Play.'**
  String get cancelAnytime;

  /// No description provided for @purchaseAfterPublish.
  ///
  /// In bg, this message translates to:
  /// **'Покупките ще бъдат активни след публикуване в Play Store.'**
  String get purchaseAfterPublish;

  /// No description provided for @purchasesChecked.
  ///
  /// In bg, this message translates to:
  /// **'Покупките са проверени.'**
  String get purchasesChecked;

  /// No description provided for @stopMusic.
  ///
  /// In bg, this message translates to:
  /// **'Спри музиката'**
  String get stopMusic;

  /// No description provided for @relaxingMusic.
  ///
  /// In bg, this message translates to:
  /// **'Релаксираща музика'**
  String get relaxingMusic;

  /// No description provided for @templateMorningName.
  ///
  /// In bg, this message translates to:
  /// **'Сутрешна рутина'**
  String get templateMorningName;

  /// No description provided for @templateMorningDesc.
  ///
  /// In bg, this message translates to:
  /// **'Започни деня с енергия и фокус'**
  String get templateMorningDesc;

  /// No description provided for @templateHealthName.
  ///
  /// In bg, this message translates to:
  /// **'Здравословен живот'**
  String get templateHealthName;

  /// No description provided for @templateHealthDesc.
  ///
  /// In bg, this message translates to:
  /// **'Тяло и ум в баланс'**
  String get templateHealthDesc;

  /// No description provided for @templateFocusName.
  ///
  /// In bg, this message translates to:
  /// **'Продуктивност'**
  String get templateFocusName;

  /// No description provided for @templateFocusDesc.
  ///
  /// In bg, this message translates to:
  /// **'Постигни повече всеки ден'**
  String get templateFocusDesc;

  /// No description provided for @templateMindfulnessName.
  ///
  /// In bg, this message translates to:
  /// **'Равновесие'**
  String get templateMindfulnessName;

  /// No description provided for @templateMindfulnessDesc.
  ///
  /// In bg, this message translates to:
  /// **'Спокойствие и осъзнатост'**
  String get templateMindfulnessDesc;

  /// No description provided for @templateRelationshipsName.
  ///
  /// In bg, this message translates to:
  /// **'Близки хора'**
  String get templateRelationshipsName;

  /// No description provided for @templateRelationshipsDesc.
  ///
  /// In bg, this message translates to:
  /// **'Поддържай връзките, които значат най-много'**
  String get templateRelationshipsDesc;

  /// No description provided for @templateMoneyOrderName.
  ///
  /// In bg, this message translates to:
  /// **'Пари и ред'**
  String get templateMoneyOrderName;

  /// No description provided for @templateMoneyOrderDesc.
  ///
  /// In bg, this message translates to:
  /// **'Малки навици за спокойни финанси и дом'**
  String get templateMoneyOrderDesc;

  /// No description provided for @goalEnergyBody.
  ///
  /// In bg, this message translates to:
  /// **'Енергия и тяло'**
  String get goalEnergyBody;

  /// No description provided for @goalSleepRest.
  ///
  /// In bg, this message translates to:
  /// **'Сън и почивка'**
  String get goalSleepRest;

  /// No description provided for @goalMindFocus.
  ///
  /// In bg, this message translates to:
  /// **'Ум и фокус'**
  String get goalMindFocus;

  /// No description provided for @goalRelationships.
  ///
  /// In bg, this message translates to:
  /// **'Отношения'**
  String get goalRelationships;

  /// No description provided for @goalMoneyOrder.
  ///
  /// In bg, this message translates to:
  /// **'Пари и ред'**
  String get goalMoneyOrder;

  /// No description provided for @iconWater.
  ///
  /// In bg, this message translates to:
  /// **'Вода'**
  String get iconWater;

  /// No description provided for @iconReading.
  ///
  /// In bg, this message translates to:
  /// **'Четене'**
  String get iconReading;

  /// No description provided for @iconWorkout.
  ///
  /// In bg, this message translates to:
  /// **'Тренировка'**
  String get iconWorkout;

  /// No description provided for @iconWalk.
  ///
  /// In bg, this message translates to:
  /// **'Разходка'**
  String get iconWalk;

  /// No description provided for @iconRun.
  ///
  /// In bg, this message translates to:
  /// **'Бягане'**
  String get iconRun;

  /// No description provided for @iconMeditation.
  ///
  /// In bg, this message translates to:
  /// **'Медитация'**
  String get iconMeditation;

  /// No description provided for @iconSleep.
  ///
  /// In bg, this message translates to:
  /// **'Сън'**
  String get iconSleep;

  /// No description provided for @iconEating.
  ///
  /// In bg, this message translates to:
  /// **'Хранене'**
  String get iconEating;

  /// No description provided for @iconCooking.
  ///
  /// In bg, this message translates to:
  /// **'Готвене'**
  String get iconCooking;

  /// No description provided for @iconNoSmoking.
  ///
  /// In bg, this message translates to:
  /// **'Без цигари'**
  String get iconNoSmoking;

  /// No description provided for @iconSelfCare.
  ///
  /// In bg, this message translates to:
  /// **'Грижа'**
  String get iconSelfCare;

  /// No description provided for @iconCreativity.
  ///
  /// In bg, this message translates to:
  /// **'Творчество'**
  String get iconCreativity;

  /// No description provided for @iconMusic.
  ///
  /// In bg, this message translates to:
  /// **'Музика'**
  String get iconMusic;

  /// No description provided for @iconMind.
  ///
  /// In bg, this message translates to:
  /// **'Ум'**
  String get iconMind;

  /// No description provided for @iconLanguage.
  ///
  /// In bg, this message translates to:
  /// **'Език'**
  String get iconLanguage;

  /// No description provided for @iconFocus.
  ///
  /// In bg, this message translates to:
  /// **'Фокус'**
  String get iconFocus;

  /// No description provided for @iconWork.
  ///
  /// In bg, this message translates to:
  /// **'Работа'**
  String get iconWork;

  /// No description provided for @iconFinance.
  ///
  /// In bg, this message translates to:
  /// **'Финанси'**
  String get iconFinance;

  /// No description provided for @iconCleaning.
  ///
  /// In bg, this message translates to:
  /// **'Чистене'**
  String get iconCleaning;

  /// No description provided for @iconPhone.
  ///
  /// In bg, this message translates to:
  /// **'Телефон'**
  String get iconPhone;

  /// No description provided for @iconHabit.
  ///
  /// In bg, this message translates to:
  /// **'Навик'**
  String get iconHabit;

  /// No description provided for @iconFamily.
  ///
  /// In bg, this message translates to:
  /// **'Семейство'**
  String get iconFamily;

  /// No description provided for @iconPet.
  ///
  /// In bg, this message translates to:
  /// **'Домашен любимец'**
  String get iconPet;

  /// No description provided for @iconOutdoors.
  ///
  /// In bg, this message translates to:
  /// **'Навън'**
  String get iconOutdoors;

  /// No description provided for @achievementFirstStepTitle.
  ///
  /// In bg, this message translates to:
  /// **'Първа стъпка'**
  String get achievementFirstStepTitle;

  /// No description provided for @achievementFirstStepDesc.
  ///
  /// In bg, this message translates to:
  /// **'Добави първия си навик'**
  String get achievementFirstStepDesc;

  /// No description provided for @achievementOnFireTitle.
  ///
  /// In bg, this message translates to:
  /// **'В огъня'**
  String get achievementOnFireTitle;

  /// No description provided for @achievementOnFireDesc.
  ///
  /// In bg, this message translates to:
  /// **'7 поредни дни с ≥80% изпълнение'**
  String get achievementOnFireDesc;

  /// No description provided for @achievementUnstoppableTitle.
  ///
  /// In bg, this message translates to:
  /// **'Неудържим'**
  String get achievementUnstoppableTitle;

  /// No description provided for @achievementUnstoppableDesc.
  ///
  /// In bg, this message translates to:
  /// **'30 поредни дни с ≥80% изпълнение'**
  String get achievementUnstoppableDesc;

  /// No description provided for @achievementPerfectWeekTitle.
  ///
  /// In bg, this message translates to:
  /// **'Перфектна седмица'**
  String get achievementPerfectWeekTitle;

  /// No description provided for @achievementPerfectWeekDesc.
  ///
  /// In bg, this message translates to:
  /// **'100% изпълнение 7 дни подред'**
  String get achievementPerfectWeekDesc;

  /// No description provided for @achievementHabitMasterTitle.
  ///
  /// In bg, this message translates to:
  /// **'Контрол на навиците'**
  String get achievementHabitMasterTitle;

  /// No description provided for @achievementHabitMasterDesc.
  ///
  /// In bg, this message translates to:
  /// **'5 активни навика едновременно'**
  String get achievementHabitMasterDesc;

  /// No description provided for @achievementCenturionTitle.
  ///
  /// In bg, this message translates to:
  /// **'Центурион'**
  String get achievementCenturionTitle;

  /// No description provided for @achievementCenturionDesc.
  ///
  /// In bg, this message translates to:
  /// **'Изпълни навик 100 пъти общо'**
  String get achievementCenturionDesc;

  /// No description provided for @level1.
  ///
  /// In bg, this message translates to:
  /// **'Начинаещ'**
  String get level1;

  /// No description provided for @level2.
  ///
  /// In bg, this message translates to:
  /// **'Новак'**
  String get level2;

  /// No description provided for @level3.
  ///
  /// In bg, this message translates to:
  /// **'Стажант'**
  String get level3;

  /// No description provided for @level4.
  ///
  /// In bg, this message translates to:
  /// **'Ученик'**
  String get level4;

  /// No description provided for @level5.
  ///
  /// In bg, this message translates to:
  /// **'Изследовател'**
  String get level5;

  /// No description provided for @level6.
  ///
  /// In bg, this message translates to:
  /// **'Любознателен'**
  String get level6;

  /// No description provided for @level7.
  ///
  /// In bg, this message translates to:
  /// **'Практик'**
  String get level7;

  /// No description provided for @level8.
  ///
  /// In bg, this message translates to:
  /// **'Занаятчия'**
  String get level8;

  /// No description provided for @level9.
  ///
  /// In bg, this message translates to:
  /// **'Умел'**
  String get level9;

  /// No description provided for @level10.
  ///
  /// In bg, this message translates to:
  /// **'Опитен'**
  String get level10;

  /// No description provided for @level11.
  ///
  /// In bg, this message translates to:
  /// **'Вещ'**
  String get level11;

  /// No description provided for @level12.
  ///
  /// In bg, this message translates to:
  /// **'Специалист'**
  String get level12;

  /// No description provided for @level13.
  ///
  /// In bg, this message translates to:
  /// **'Майстор'**
  String get level13;

  /// No description provided for @level14.
  ///
  /// In bg, this message translates to:
  /// **'Шампион'**
  String get level14;

  /// No description provided for @level15.
  ///
  /// In bg, this message translates to:
  /// **'Елит'**
  String get level15;

  /// No description provided for @level16.
  ///
  /// In bg, this message translates to:
  /// **'Ветеран'**
  String get level16;

  /// No description provided for @level17.
  ///
  /// In bg, this message translates to:
  /// **'Легенда'**
  String get level17;

  /// No description provided for @level18.
  ///
  /// In bg, this message translates to:
  /// **'Митичен'**
  String get level18;

  /// No description provided for @level19.
  ///
  /// In bg, this message translates to:
  /// **'Безсмъртен'**
  String get level19;

  /// No description provided for @level20.
  ///
  /// In bg, this message translates to:
  /// **'Господар на навиците'**
  String get level20;

  /// No description provided for @levelShort.
  ///
  /// In bg, this message translates to:
  /// **'Ниво {level}'**
  String levelShort(int level);

  /// No description provided for @notifDailyTitle.
  ///
  /// In bg, this message translates to:
  /// **'Ежедневен преглед на навиците'**
  String get notifDailyTitle;

  /// No description provided for @notifDailyBody.
  ///
  /// In bg, this message translates to:
  /// **'Маркирай какво изпълни днес.'**
  String get notifDailyBody;

  /// No description provided for @notifMorning.
  ///
  /// In bg, this message translates to:
  /// **'☀️ Добро утро! {pct}% изпълнено'**
  String notifMorning(int pct);

  /// No description provided for @notifMidday.
  ///
  /// In bg, this message translates to:
  /// **'⚡ Обедна проверка — {pct}%'**
  String notifMidday(int pct);

  /// No description provided for @notifEvening.
  ///
  /// In bg, this message translates to:
  /// **'🌙 Вечерен преглед — {pct}%'**
  String notifEvening(int pct);

  /// No description provided for @notifRemaining.
  ///
  /// In bg, this message translates to:
  /// **'{name} — {count, plural, one{остава {count} път} other{остават {count} пъти}}'**
  String notifRemaining(String name, int count);

  /// No description provided for @notifLeadWithCount.
  ///
  /// In bg, this message translates to:
  /// **'{name} ({count})'**
  String notifLeadWithCount(String name, int count);

  /// No description provided for @notifPlusMore.
  ///
  /// In bg, this message translates to:
  /// **'{lead} + {count, plural, one{още {count} навик} other{още {count} навика}}'**
  String notifPlusMore(String lead, int count);

  /// No description provided for @channelSmartLoudName.
  ///
  /// In bg, this message translates to:
  /// **'Умни напомняния (със звук)'**
  String get channelSmartLoudName;

  /// No description provided for @channelSmartSilentName.
  ///
  /// In bg, this message translates to:
  /// **'Умни напомняния (без звук)'**
  String get channelSmartSilentName;

  /// No description provided for @channelSmartLoudDesc.
  ///
  /// In bg, this message translates to:
  /// **'Интелигентни напомняния със звук'**
  String get channelSmartLoudDesc;

  /// No description provided for @channelSmartSilentDesc.
  ///
  /// In bg, this message translates to:
  /// **'Интелигентни напомняния без звук'**
  String get channelSmartSilentDesc;

  /// No description provided for @channelSmartDesc.
  ///
  /// In bg, this message translates to:
  /// **'Интелигентни напомняния за навици'**
  String get channelSmartDesc;

  /// No description provided for @channelDailyName.
  ///
  /// In bg, this message translates to:
  /// **'Ежедневни напомняния за навици'**
  String get channelDailyName;

  /// No description provided for @channelDailyDesc.
  ///
  /// In bg, this message translates to:
  /// **'Ежедневни напомняния за навици'**
  String get channelDailyDesc;

  /// No description provided for @accountSignInRegister.
  ///
  /// In bg, this message translates to:
  /// **'Вход / Регистрация'**
  String get accountSignInRegister;

  /// No description provided for @accountSignInBlurb.
  ///
  /// In bg, this message translates to:
  /// **'Прогресът ти вече се пази в анонимен профил в облака. Влез или се регистрирай, за да го достъпваш и от други устройства и да не го загубиш при преинсталиране. Безплатно, по желание.'**
  String get accountSignInBlurb;

  /// No description provided for @accountSynced.
  ///
  /// In bg, this message translates to:
  /// **'Синхронизиран акаунт'**
  String get accountSynced;

  /// No description provided for @accountSync.
  ///
  /// In bg, this message translates to:
  /// **'Синхронизирай'**
  String get accountSync;

  /// No description provided for @accountLogout.
  ///
  /// In bg, this message translates to:
  /// **'Изход'**
  String get accountLogout;

  /// No description provided for @accountDelete.
  ///
  /// In bg, this message translates to:
  /// **'Изтрий акаунта'**
  String get accountDelete;

  /// No description provided for @accountSignedInSyncing.
  ///
  /// In bg, this message translates to:
  /// **'Влезе успешно. Прогресът се синхронизира.'**
  String get accountSignedInSyncing;

  /// No description provided for @accountSyncing.
  ///
  /// In bg, this message translates to:
  /// **'Синхронизиране…'**
  String get accountSyncing;

  /// No description provided for @accountSyncedDown.
  ///
  /// In bg, this message translates to:
  /// **'Данните са свалени от облака.'**
  String get accountSyncedDown;

  /// No description provided for @accountSyncedUp.
  ///
  /// In bg, this message translates to:
  /// **'Данните са качени в облака.'**
  String get accountSyncedUp;

  /// No description provided for @accountSyncError.
  ///
  /// In bg, this message translates to:
  /// **'Проблем със синхронизацията. Опитай пак.'**
  String get accountSyncError;

  /// No description provided for @accountLoggedOut.
  ///
  /// In bg, this message translates to:
  /// **'Излезе от акаунта. Данните ти са в профила в облака — влез пак, за да ги достъпиш.'**
  String get accountLoggedOut;

  /// No description provided for @accountLoggedOutCloud.
  ///
  /// In bg, this message translates to:
  /// **'Излезе от акаунта. Данните ти са запазени в профила — влез пак, за да ги възстановиш.'**
  String get accountLoggedOutCloud;

  /// No description provided for @accountDeleted.
  ///
  /// In bg, this message translates to:
  /// **'Акаунтът е изтрит.'**
  String get accountDeleted;

  /// No description provided for @accountDeleteTitle.
  ///
  /// In bg, this message translates to:
  /// **'Изтриване на акаунта?'**
  String get accountDeleteTitle;

  /// No description provided for @accountDeleteBody.
  ///
  /// In bg, this message translates to:
  /// **'Това ще изтрие акаунта и всичките ти данни в облака завинаги, включително от това устройство. Действието е необратимо.'**
  String get accountDeleteBody;

  /// No description provided for @accountDeleteConfirm.
  ///
  /// In bg, this message translates to:
  /// **'Изтрий'**
  String get accountDeleteConfirm;

  /// No description provided for @authLoginTitle.
  ///
  /// In bg, this message translates to:
  /// **'Вход'**
  String get authLoginTitle;

  /// No description provided for @authRegisterTitle.
  ///
  /// In bg, this message translates to:
  /// **'Регистрация'**
  String get authRegisterTitle;

  /// No description provided for @authRegisterBlurb.
  ///
  /// In bg, this message translates to:
  /// **'Създай акаунт, за да пазиш прогреса си в облака и да го синхронизираш между устройствата си. Безплатно, по желание.'**
  String get authRegisterBlurb;

  /// No description provided for @authLoginBlurb.
  ///
  /// In bg, this message translates to:
  /// **'Влез, за да синхронизираш прогреса си между устройствата си.'**
  String get authLoginBlurb;

  /// No description provided for @authEmail.
  ///
  /// In bg, this message translates to:
  /// **'Имейл'**
  String get authEmail;

  /// No description provided for @authPassword.
  ///
  /// In bg, this message translates to:
  /// **'Парола'**
  String get authPassword;

  /// No description provided for @authEmailInvalid.
  ///
  /// In bg, this message translates to:
  /// **'Въведи валиден имейл.'**
  String get authEmailInvalid;

  /// No description provided for @authPasswordMin.
  ///
  /// In bg, this message translates to:
  /// **'Минимум 6 символа.'**
  String get authPasswordMin;

  /// No description provided for @authForgot.
  ///
  /// In bg, this message translates to:
  /// **'Забравена парола?'**
  String get authForgot;

  /// No description provided for @authCreateAccount.
  ///
  /// In bg, this message translates to:
  /// **'Създай акаунт'**
  String get authCreateAccount;

  /// No description provided for @authLoginAction.
  ///
  /// In bg, this message translates to:
  /// **'Влез'**
  String get authLoginAction;

  /// No description provided for @authHaveAccount.
  ///
  /// In bg, this message translates to:
  /// **'Вече имаш акаунт? Влез'**
  String get authHaveAccount;

  /// No description provided for @authNoAccount.
  ///
  /// In bg, this message translates to:
  /// **'Нямаш акаунт? Регистрирай се'**
  String get authNoAccount;

  /// No description provided for @authOr.
  ///
  /// In bg, this message translates to:
  /// **'или'**
  String get authOr;

  /// No description provided for @authContinueGoogle.
  ///
  /// In bg, this message translates to:
  /// **'Продължи с Google'**
  String get authContinueGoogle;

  /// No description provided for @authContinueApple.
  ///
  /// In bg, this message translates to:
  /// **'Продължи с Apple'**
  String get authContinueApple;

  /// No description provided for @authForgotNeedEmail.
  ///
  /// In bg, this message translates to:
  /// **'Въведи имейла си, за да ти пратим линк за нова парола.'**
  String get authForgotNeedEmail;

  /// No description provided for @authResetSent.
  ///
  /// In bg, this message translates to:
  /// **'Изпратихме ти имейл за нова парола.'**
  String get authResetSent;

  /// No description provided for @authVerifyTitle.
  ///
  /// In bg, this message translates to:
  /// **'Потвърди имейла си'**
  String get authVerifyTitle;

  /// No description provided for @authVerifyBody.
  ///
  /// In bg, this message translates to:
  /// **'Изпратихме ти писмо. Отвори го и натисни линка, за да активираш акаунта.\n\n⚠️ Провери и папка „Спам“.'**
  String get authVerifyBody;

  /// No description provided for @authVerifiedBtn.
  ///
  /// In bg, this message translates to:
  /// **'Вече потвърдих'**
  String get authVerifiedBtn;

  /// No description provided for @authResend.
  ///
  /// In bg, this message translates to:
  /// **'Изпрати имейла отново'**
  String get authResend;

  /// No description provided for @authNotVerifiedYet.
  ///
  /// In bg, this message translates to:
  /// **'Още не е потвърдено. Натисни линка в имейла и опитай пак.'**
  String get authNotVerifiedYet;

  /// No description provided for @authErrGeneric.
  ///
  /// In bg, this message translates to:
  /// **'Нещо се обърка. Опитай пак.'**
  String get authErrGeneric;

  /// No description provided for @authErrNeedVerify.
  ///
  /// In bg, this message translates to:
  /// **'Първо потвърди имейла си от писмото, което ти изпратихме.\n\n⚠️ Провери и папка „Спам“.'**
  String get authErrNeedVerify;

  /// No description provided for @authErrReauth.
  ///
  /// In bg, this message translates to:
  /// **'От съображения за сигурност влез отново, преди да изтриеш акаунта.'**
  String get authErrReauth;

  /// No description provided for @authErrInvalidEmail.
  ///
  /// In bg, this message translates to:
  /// **'Невалиден имейл адрес.'**
  String get authErrInvalidEmail;

  /// No description provided for @authErrUserDisabled.
  ///
  /// In bg, this message translates to:
  /// **'Този акаунт е деактивиран.'**
  String get authErrUserDisabled;

  /// No description provided for @authErrUserNotFound.
  ///
  /// In bg, this message translates to:
  /// **'Няма акаунт с този имейл.'**
  String get authErrUserNotFound;

  /// No description provided for @authErrWrongPassword.
  ///
  /// In bg, this message translates to:
  /// **'Грешен имейл или парола.'**
  String get authErrWrongPassword;

  /// No description provided for @authErrEmailInUse.
  ///
  /// In bg, this message translates to:
  /// **'Този имейл вече е регистриран.'**
  String get authErrEmailInUse;

  /// No description provided for @authErrWeakPassword.
  ///
  /// In bg, this message translates to:
  /// **'Паролата е твърде слаба (мин. 6 символа).'**
  String get authErrWeakPassword;

  /// No description provided for @authErrTooManyRequests.
  ///
  /// In bg, this message translates to:
  /// **'Твърде много опити. Опитай по-късно.'**
  String get authErrTooManyRequests;

  /// No description provided for @authErrNetwork.
  ///
  /// In bg, this message translates to:
  /// **'Проблем с мрежата. Провери връзката и опитай пак.'**
  String get authErrNetwork;

  /// No description provided for @authErrAccountExists.
  ///
  /// In bg, this message translates to:
  /// **'Вече има акаунт с този имейл, но с друг метод за вход.'**
  String get authErrAccountExists;

  /// No description provided for @streakMilestoneTitle.
  ///
  /// In bg, this message translates to:
  /// **'Ден {n} без прекъсване!'**
  String streakMilestoneTitle(int n);

  /// No description provided for @streakCardDay.
  ///
  /// In bg, this message translates to:
  /// **'Ден {n}'**
  String streakCardDay(int n);

  /// No description provided for @streakCardNoBreak.
  ///
  /// In bg, this message translates to:
  /// **'без прекъсване'**
  String get streakCardNoBreak;

  /// No description provided for @streakCardNoBreakDays.
  ///
  /// In bg, this message translates to:
  /// **'дни без прекъсване'**
  String get streakCardNoBreakDays;

  /// No description provided for @streakCardProgress.
  ///
  /// In bg, this message translates to:
  /// **'{n} от 66 дни до навик'**
  String streakCardProgress(int n);

  /// No description provided for @streakCardBuilt.
  ///
  /// In bg, this message translates to:
  /// **'Навикът е изграден ✓'**
  String get streakCardBuilt;

  /// No description provided for @streakShareBody.
  ///
  /// In bg, this message translates to:
  /// **'Ден {n} без прекъсване с Навици 💪'**
  String streakShareBody(int n);

  /// No description provided for @streakHideName.
  ///
  /// In bg, this message translates to:
  /// **'Скрий името'**
  String get streakHideName;

  /// No description provided for @streakCopyLink.
  ///
  /// In bg, this message translates to:
  /// **'Копирай линк'**
  String get streakCopyLink;

  /// No description provided for @streakLinkCopied.
  ///
  /// In bg, this message translates to:
  /// **'Линкът е копиран'**
  String get streakLinkCopied;

  /// No description provided for @streakShareMenu.
  ///
  /// In bg, this message translates to:
  /// **'Сподели серия'**
  String get streakShareMenu;

  /// No description provided for @commonShare.
  ///
  /// In bg, this message translates to:
  /// **'Сподели'**
  String get commonShare;

  /// No description provided for @commonClose.
  ///
  /// In bg, this message translates to:
  /// **'Затвори'**
  String get commonClose;

  /// No description provided for @whatsNewShareTitle.
  ///
  /// In bg, this message translates to:
  /// **'Споделяне на серия'**
  String get whatsNewShareTitle;

  /// No description provided for @whatsNewShareBody.
  ///
  /// In bg, this message translates to:
  /// **'Сподели серията си с приятели — красива карта за Stories при всяка кръгла серия.'**
  String get whatsNewShareBody;

  /// No description provided for @sectionViewMode.
  ///
  /// In bg, this message translates to:
  /// **'Изглед'**
  String get sectionViewMode;

  /// No description provided for @viewModeStandard.
  ///
  /// In bg, this message translates to:
  /// **'Стандартен'**
  String get viewModeStandard;

  /// No description provided for @viewModeCircles.
  ///
  /// In bg, this message translates to:
  /// **'Кръгове'**
  String get viewModeCircles;

  /// No description provided for @circlesHintTap.
  ///
  /// In bg, this message translates to:
  /// **'Докосни за +1 · задръж за опции'**
  String get circlesHintTap;

  /// No description provided for @circlesHintAtomic.
  ///
  /// In bg, this message translates to:
  /// **'⚛ Двойният пръстен = атомен навик, който гради идентичност'**
  String get circlesHintAtomic;

  /// No description provided for @circlesReduce.
  ///
  /// In bg, this message translates to:
  /// **'Намали (−1)'**
  String get circlesReduce;

  /// No description provided for @circlesHintGotIt.
  ///
  /// In bg, this message translates to:
  /// **'Разбрах'**
  String get circlesHintGotIt;

  /// No description provided for @widgetMsgZero.
  ///
  /// In bg, this message translates to:
  /// **'Навиците няма да се изпълнят сами 👀'**
  String get widgetMsgZero;

  /// No description provided for @widgetMsgPartial.
  ///
  /// In bg, this message translates to:
  /// **'Още малко днес!'**
  String get widgetMsgPartial;

  /// No description provided for @widgetMsgDone.
  ///
  /// In bg, this message translates to:
  /// **'Машина. 💪'**
  String get widgetMsgDone;

  /// No description provided for @whatsNewCirclesTitle.
  ///
  /// In bg, this message translates to:
  /// **'Нов изглед „Кръгове“'**
  String get whatsNewCirclesTitle;

  /// No description provided for @whatsNewCirclesBody.
  ///
  /// In bg, this message translates to:
  /// **'Навиците като цветни кръгове, които се запълват. Докосни кръг за +1, задръж за опции (и връщане −1). Двойният пръстен значи атомен навик. Включи го от Настройки → Външен вид → Изглед.'**
  String get whatsNewCirclesBody;

  /// No description provided for @groupPrivacy.
  ///
  /// In bg, this message translates to:
  /// **'Поверителност'**
  String get groupPrivacy;

  /// No description provided for @analyticsToggle.
  ///
  /// In bg, this message translates to:
  /// **'Анонимна статистика'**
  String get analyticsToggle;

  /// No description provided for @analyticsToggleSub.
  ///
  /// In bg, this message translates to:
  /// **'Помага ни да подобряваме приложението с напълно анонимни данни за употреба. Не събираме имена на навици, бележки или самоличност. Можеш да изключиш по всяко време.'**
  String get analyticsToggleSub;

  /// No description provided for @adConsentTitle.
  ///
  /// In bg, this message translates to:
  /// **'Съгласие за реклами'**
  String get adConsentTitle;

  /// No description provided for @adConsentSub.
  ///
  /// In bg, this message translates to:
  /// **'Промени или оттегли съгласието си за реклами по всяко време.'**
  String get adConsentSub;

  /// No description provided for @inviteTitle.
  ///
  /// In bg, this message translates to:
  /// **'Покани приятел'**
  String get inviteTitle;

  /// No description provided for @inviteSubtitle.
  ///
  /// In bg, this message translates to:
  /// **'Двамата получавате 30 дни Pro'**
  String get inviteSubtitle;

  /// No description provided for @inviteHowTo.
  ///
  /// In bg, this message translates to:
  /// **'Приятелят ти инсталира Навици, влиза в акаунт и въвежда кода ти тук.'**
  String get inviteHowTo;

  /// No description provided for @inviteYourCode.
  ///
  /// In bg, this message translates to:
  /// **'Твоят код'**
  String get inviteYourCode;

  /// No description provided for @inviteShare.
  ///
  /// In bg, this message translates to:
  /// **'Сподели'**
  String get inviteShare;

  /// No description provided for @inviteCopied.
  ///
  /// In bg, this message translates to:
  /// **'Кодът е копиран'**
  String get inviteCopied;

  /// No description provided for @inviteJoined.
  ///
  /// In bg, this message translates to:
  /// **'Присъединени приятели: {count} от {max}'**
  String inviteJoined(int count, int max);

  /// No description provided for @inviteHaveCode.
  ///
  /// In bg, this message translates to:
  /// **'Имаш код от приятел?'**
  String get inviteHaveCode;

  /// No description provided for @inviteEnterCode.
  ///
  /// In bg, this message translates to:
  /// **'Кодът на приятеля'**
  String get inviteEnterCode;

  /// No description provided for @inviteApply.
  ///
  /// In bg, this message translates to:
  /// **'Приложи'**
  String get inviteApply;

  /// No description provided for @inviteSuccess.
  ///
  /// In bg, this message translates to:
  /// **'Готово! Имаш 30 дни Pro.'**
  String get inviteSuccess;

  /// No description provided for @inviteInvalid.
  ///
  /// In bg, this message translates to:
  /// **'Няма такъв код'**
  String get inviteInvalid;

  /// No description provided for @inviteOwn.
  ///
  /// In bg, this message translates to:
  /// **'Това е твоят собствен код'**
  String get inviteOwn;

  /// No description provided for @inviteAlready.
  ///
  /// In bg, this message translates to:
  /// **'Вече си използвал код от приятел'**
  String get inviteAlready;

  /// No description provided for @inviteNotNew.
  ///
  /// In bg, this message translates to:
  /// **'Кодът важи само за акаунти, създадени през последните 30 дни'**
  String get inviteNotNew;

  /// No description provided for @inviteError.
  ///
  /// In bg, this message translates to:
  /// **'Нещо се обърка. Опитай пак.'**
  String get inviteError;

  /// No description provided for @inviteLogin.
  ///
  /// In bg, this message translates to:
  /// **'Влез в акаунт, за да каниш приятели и да получаваш награди.'**
  String get inviteLogin;

  /// No description provided for @inviteSignIn.
  ///
  /// In bg, this message translates to:
  /// **'Вход'**
  String get inviteSignIn;

  /// No description provided for @inviteShareText.
  ///
  /// In bg, this message translates to:
  /// **'Следя навиците си с Навици. Инсталирай го и въведи кода ми {code} в Настройки → Покани приятел — и двамата получаваме 30 дни Pro. {url}'**
  String inviteShareText(String code, String url);

  /// No description provided for @inviteReward.
  ///
  /// In bg, this message translates to:
  /// **'Приятел се присъедини с твоя код: +{days} дни Pro!'**
  String inviteReward(int days);

  /// No description provided for @adFreeUntilLine.
  ///
  /// In bg, this message translates to:
  /// **'Без реклами до {date}'**
  String adFreeUntilLine(String date);

  /// No description provided for @proTitle.
  ///
  /// In bg, this message translates to:
  /// **'Навици Pro'**
  String get proTitle;

  /// No description provided for @proSubtitle.
  ///
  /// In bg, this message translates to:
  /// **'Неограничени навици и без реклами'**
  String get proSubtitle;

  /// No description provided for @proFeatureUnlimited.
  ///
  /// In bg, this message translates to:
  /// **'Неограничен брой навици'**
  String get proFeatureUnlimited;

  /// No description provided for @proFeatureNoAds.
  ///
  /// In bg, this message translates to:
  /// **'Без реклами'**
  String get proFeatureNoAds;

  /// No description provided for @proFeatureSupport.
  ///
  /// In bg, this message translates to:
  /// **'Подкрепяш независим разработчик'**
  String get proFeatureSupport;

  /// No description provided for @proMonthly.
  ///
  /// In bg, this message translates to:
  /// **'Месечен'**
  String get proMonthly;

  /// No description provided for @proYearly.
  ///
  /// In bg, this message translates to:
  /// **'Годишен'**
  String get proYearly;

  /// No description provided for @proLifetime.
  ///
  /// In bg, this message translates to:
  /// **'Завинаги'**
  String get proLifetime;

  /// No description provided for @proPriceMonth.
  ///
  /// In bg, this message translates to:
  /// **'{price} / месец'**
  String proPriceMonth(String price);

  /// No description provided for @proPriceYear.
  ///
  /// In bg, this message translates to:
  /// **'{price} / година'**
  String proPriceYear(String price);

  /// No description provided for @proPriceOnce.
  ///
  /// In bg, this message translates to:
  /// **'{price} еднократно'**
  String proPriceOnce(String price);

  /// No description provided for @proBestValue.
  ///
  /// In bg, this message translates to:
  /// **'Най-изгодно'**
  String get proBestValue;

  /// No description provided for @proContinue.
  ///
  /// In bg, this message translates to:
  /// **'Продължи'**
  String get proContinue;

  /// No description provided for @proGetButton.
  ///
  /// In bg, this message translates to:
  /// **'Вземи Pro'**
  String get proGetButton;

  /// No description provided for @proGetAction.
  ///
  /// In bg, this message translates to:
  /// **'Pro'**
  String get proGetAction;

  /// No description provided for @proUnavailable.
  ///
  /// In bg, this message translates to:
  /// **'Плащанията още не са налични. Опитай по-късно.'**
  String get proUnavailable;

  /// No description provided for @proActiveTitle.
  ///
  /// In bg, this message translates to:
  /// **'Имаш Pro'**
  String get proActiveTitle;

  /// No description provided for @proThanks.
  ///
  /// In bg, this message translates to:
  /// **'Благодарим за подкрепата!'**
  String get proThanks;

  /// No description provided for @proLimitTitle.
  ///
  /// In bg, this message translates to:
  /// **'Достигна {limit} навика'**
  String proLimitTitle(int limit);

  /// No description provided for @proLimitBody.
  ///
  /// In bg, this message translates to:
  /// **'Безплатната версия е до {limit} навика. С Pro добавяш колкото искаш и без реклами.'**
  String proLimitBody(int limit);

  /// No description provided for @proLater.
  ///
  /// In bg, this message translates to:
  /// **'По-късно'**
  String get proLater;

  /// No description provided for @proPromptSnack.
  ///
  /// In bg, this message translates to:
  /// **'Без реклами и без лимит на навиците — вземи Pro'**
  String get proPromptSnack;

  /// No description provided for @proTerms.
  ///
  /// In bg, this message translates to:
  /// **'Абонаментът се подновява автоматично, докато не го спреш от Google Play или App Store. „Завинаги\" е еднократно плащане.'**
  String get proTerms;

  /// No description provided for @proLegacyRemoveAds.
  ///
  /// In bg, this message translates to:
  /// **'Само без реклами · {price}'**
  String proLegacyRemoveAds(String price);

  /// No description provided for @proUntilLine.
  ///
  /// In bg, this message translates to:
  /// **'Pro до {date}'**
  String proUntilLine(String date);

  /// No description provided for @proGrandfathered.
  ///
  /// In bg, this message translates to:
  /// **'Като стар потребител имаш неограничени навици безплатно.'**
  String get proGrandfathered;
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['bg', 'en', 'nl'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'bg':
      return AppLocalizationsBg();
    case 'en':
      return AppLocalizationsEn();
    case 'nl':
      return AppLocalizationsNl();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
