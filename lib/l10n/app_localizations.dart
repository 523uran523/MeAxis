import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_ru.dart';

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

  static AppLocalizations? of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations);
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
    Locale('ru'),
    Locale('en'),
  ];

  /// Application title
  ///
  /// In ru, this message translates to:
  /// **'MeAxis'**
  String get appTitle;

  /// No description provided for @appTagline.
  ///
  /// In ru, this message translates to:
  /// **'Задачи, время и деньги в одном приложении.'**
  String get appTagline;

  /// No description provided for @commonYes.
  ///
  /// In ru, this message translates to:
  /// **'Да'**
  String get commonYes;

  /// No description provided for @commonNo.
  ///
  /// In ru, this message translates to:
  /// **'Нет'**
  String get commonNo;

  /// No description provided for @commonOk.
  ///
  /// In ru, this message translates to:
  /// **'OK'**
  String get commonOk;

  /// No description provided for @commonCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get commonCancel;

  /// No description provided for @commonSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get commonSave;

  /// No description provided for @commonDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get commonDelete;

  /// No description provided for @commonEdit.
  ///
  /// In ru, this message translates to:
  /// **'Изменить'**
  String get commonEdit;

  /// No description provided for @commonAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить'**
  String get commonAdd;

  /// No description provided for @commonClose.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть'**
  String get commonClose;

  /// No description provided for @commonRetry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get commonRetry;

  /// No description provided for @commonApply.
  ///
  /// In ru, this message translates to:
  /// **'Применить'**
  String get commonApply;

  /// No description provided for @commonContinue.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить'**
  String get commonContinue;

  /// No description provided for @commonSkip.
  ///
  /// In ru, this message translates to:
  /// **'Пропустить'**
  String get commonSkip;

  /// No description provided for @commonSkipAll.
  ///
  /// In ru, this message translates to:
  /// **'Пропустить всё'**
  String get commonSkipAll;

  /// No description provided for @commonFinish.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get commonFinish;

  /// No description provided for @commonSaveAs.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить как'**
  String get commonSaveAs;

  /// No description provided for @commonSearch.
  ///
  /// In ru, this message translates to:
  /// **'Поиск'**
  String get commonSearch;

  /// No description provided for @commonLoading.
  ///
  /// In ru, this message translates to:
  /// **'Загрузка…'**
  String get commonLoading;

  /// No description provided for @commonError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка'**
  String get commonError;

  /// No description provided for @commonSuccess.
  ///
  /// In ru, this message translates to:
  /// **'Успешно'**
  String get commonSuccess;

  /// No description provided for @commonRetryLater.
  ///
  /// In ru, this message translates to:
  /// **'Попробуйте позже'**
  String get commonRetryLater;

  /// No description provided for @commonDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get commonDone;

  /// No description provided for @commonNext.
  ///
  /// In ru, this message translates to:
  /// **'Далее'**
  String get commonNext;

  /// No description provided for @commonPrev.
  ///
  /// In ru, this message translates to:
  /// **'Назад'**
  String get commonPrev;

  /// No description provided for @commonConfirm.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердить'**
  String get commonConfirm;

  /// No description provided for @confirmQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Вы уверены?'**
  String get confirmQuestion;

  /// No description provided for @retry.
  ///
  /// In ru, this message translates to:
  /// **'Повторить'**
  String get retry;

  /// No description provided for @tabTasks.
  ///
  /// In ru, this message translates to:
  /// **'Задачи'**
  String get tabTasks;

  /// No description provided for @tabFinance.
  ///
  /// In ru, this message translates to:
  /// **'Финансы'**
  String get tabFinance;

  /// No description provided for @tabHome.
  ///
  /// In ru, this message translates to:
  /// **'Главная'**
  String get tabHome;

  /// No description provided for @tabInsights.
  ///
  /// In ru, this message translates to:
  /// **'Итоги'**
  String get tabInsights;

  /// No description provided for @tabMore.
  ///
  /// In ru, this message translates to:
  /// **'Ещё'**
  String get tabMore;

  /// No description provided for @tabFocus.
  ///
  /// In ru, this message translates to:
  /// **'Фокус'**
  String get tabFocus;

  /// No description provided for @tabNotes.
  ///
  /// In ru, this message translates to:
  /// **'Заметки'**
  String get tabNotes;

  /// No description provided for @tabHabits.
  ///
  /// In ru, this message translates to:
  /// **'Привычки'**
  String get tabHabits;

  /// No description provided for @tabCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Выполненные'**
  String get tabCompleted;

  /// No description provided for @navSettings.
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get navSettings;

  /// No description provided for @navCategories.
  ///
  /// In ru, this message translates to:
  /// **'Категории'**
  String get navCategories;

  /// No description provided for @navGoals.
  ///
  /// In ru, this message translates to:
  /// **'Цели'**
  String get navGoals;

  /// No description provided for @navMembers.
  ///
  /// In ru, this message translates to:
  /// **'Участники'**
  String get navMembers;

  /// No description provided for @navLoans.
  ///
  /// In ru, this message translates to:
  /// **'Кредиты'**
  String get navLoans;

  /// No description provided for @navDebts.
  ///
  /// In ru, this message translates to:
  /// **'Долги'**
  String get navDebts;

  /// No description provided for @navRecurring.
  ///
  /// In ru, this message translates to:
  /// **'Регулярные платежи'**
  String get navRecurring;

  /// No description provided for @navPermissions.
  ///
  /// In ru, this message translates to:
  /// **'Проверка разрешений'**
  String get navPermissions;

  /// No description provided for @navBackupRestore.
  ///
  /// In ru, this message translates to:
  /// **'Резервные копии'**
  String get navBackupRestore;

  /// No description provided for @navImport.
  ///
  /// In ru, this message translates to:
  /// **'Импорт CSV'**
  String get navImport;

  /// No description provided for @navSnapshotShare.
  ///
  /// In ru, this message translates to:
  /// **'Поделиться снапшотом'**
  String get navSnapshotShare;

  /// No description provided for @navBtSync.
  ///
  /// In ru, this message translates to:
  /// **'Bluetooth синхронизация'**
  String get navBtSync;

  /// No description provided for @navLanSync.
  ///
  /// In ru, this message translates to:
  /// **'LAN синхронизация'**
  String get navLanSync;

  /// No description provided for @navAutoSync.
  ///
  /// In ru, this message translates to:
  /// **'Авто-синхронизация'**
  String get navAutoSync;

  /// No description provided for @navPermissionsHealth.
  ///
  /// In ru, this message translates to:
  /// **'Проверка разрешений'**
  String get navPermissionsHealth;

  /// No description provided for @navPermissionNotification.
  ///
  /// In ru, this message translates to:
  /// **'Уведомления'**
  String get navPermissionNotification;

  /// No description provided for @navPermissionExactAlarm.
  ///
  /// In ru, this message translates to:
  /// **'Точные будильники'**
  String get navPermissionExactAlarm;

  /// No description provided for @navPermissionDnd.
  ///
  /// In ru, this message translates to:
  /// **'Do Not Disturb'**
  String get navPermissionDnd;

  /// No description provided for @navPermissionBattery.
  ///
  /// In ru, this message translates to:
  /// **'Оптимизация батареи'**
  String get navPermissionBattery;

  /// No description provided for @settingsGroupData.
  ///
  /// In ru, this message translates to:
  /// **'Данные'**
  String get settingsGroupData;

  /// No description provided for @settingsGroupAppearance.
  ///
  /// In ru, this message translates to:
  /// **'Внешний вид'**
  String get settingsGroupAppearance;

  /// No description provided for @settingsGroupPermissions.
  ///
  /// In ru, this message translates to:
  /// **'Разрешения'**
  String get settingsGroupPermissions;

  /// No description provided for @settingsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get settingsTitle;

  /// No description provided for @settingsTargetCellWidth.
  ///
  /// In ru, this message translates to:
  /// **'Ширина виджета'**
  String get settingsTargetCellWidth;

  /// No description provided for @financeBalance.
  ///
  /// In ru, this message translates to:
  /// **'Баланс'**
  String get financeBalance;

  /// No description provided for @financeIncome.
  ///
  /// In ru, this message translates to:
  /// **'Доходы'**
  String get financeIncome;

  /// No description provided for @financeExpenses.
  ///
  /// In ru, this message translates to:
  /// **'Расходы'**
  String get financeExpenses;

  /// No description provided for @financeTotalIncome.
  ///
  /// In ru, this message translates to:
  /// **'Всего доходов'**
  String get financeTotalIncome;

  /// No description provided for @financeTotalExpenses.
  ///
  /// In ru, this message translates to:
  /// **'Всего расходов'**
  String get financeTotalExpenses;

  /// No description provided for @financeTransfer.
  ///
  /// In ru, this message translates to:
  /// **'Перевод'**
  String get financeTransfer;

  /// No description provided for @financeAccount.
  ///
  /// In ru, this message translates to:
  /// **'Счёт'**
  String get financeAccount;

  /// No description provided for @financeCategory.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get financeCategory;

  /// No description provided for @financeNewIncome.
  ///
  /// In ru, this message translates to:
  /// **'Новый доход'**
  String get financeNewIncome;

  /// No description provided for @financeNewExpense.
  ///
  /// In ru, this message translates to:
  /// **'Новый расход'**
  String get financeNewExpense;

  /// No description provided for @financeTransaction.
  ///
  /// In ru, this message translates to:
  /// **'Операция'**
  String get financeTransaction;

  /// No description provided for @financeAmount.
  ///
  /// In ru, this message translates to:
  /// **'Сумма'**
  String get financeAmount;

  /// No description provided for @financeNote.
  ///
  /// In ru, this message translates to:
  /// **'Заметка'**
  String get financeNote;

  /// No description provided for @financeDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата'**
  String get financeDate;

  /// No description provided for @financeCushion.
  ///
  /// In ru, this message translates to:
  /// **'Подушка безопасности'**
  String get financeCushion;

  /// No description provided for @financeDebtLoad.
  ///
  /// In ru, this message translates to:
  /// **'Долговая нагрузка'**
  String get financeDebtLoad;

  /// No description provided for @financeGoalsProgress.
  ///
  /// In ru, this message translates to:
  /// **'Прогресс целей'**
  String get financeGoalsProgress;

  /// No description provided for @financeHealthCard.
  ///
  /// In ru, this message translates to:
  /// **'Финансовое здоровье'**
  String get financeHealthCard;

  /// No description provided for @financeCanSpendPerDay.
  ///
  /// In ru, this message translates to:
  /// **'Тратить в день'**
  String get financeCanSpendPerDay;

  /// No description provided for @financeFreeBalance.
  ///
  /// In ru, this message translates to:
  /// **'Свободно'**
  String get financeFreeBalance;

  /// No description provided for @financeSurvivalMode.
  ///
  /// In ru, this message translates to:
  /// **'Режим выживания'**
  String get financeSurvivalMode;

  /// No description provided for @financeSurvivalBanner.
  ///
  /// In ru, this message translates to:
  /// **'Обязательные расходы покрываются с трудом'**
  String get financeSurvivalBanner;

  /// No description provided for @financeArchive.
  ///
  /// In ru, this message translates to:
  /// **'Архив'**
  String get financeArchive;

  /// No description provided for @financeUnpaidBills.
  ///
  /// In ru, this message translates to:
  /// **'Неоплаченные счета'**
  String get financeUnpaidBills;

  /// No description provided for @financeUpcomingPayments.
  ///
  /// In ru, this message translates to:
  /// **'Ближайшие платежи'**
  String get financeUpcomingPayments;

  /// No description provided for @dashboardCanSpendPerDay.
  ///
  /// In ru, this message translates to:
  /// **'Можно тратить в день'**
  String get dashboardCanSpendPerDay;

  /// No description provided for @dashboardFreeBlanceMinor.
  ///
  /// In ru, this message translates to:
  /// **'Свободный баланс'**
  String get dashboardFreeBlanceMinor;

  /// No description provided for @dashboardSummary.
  ///
  /// In ru, this message translates to:
  /// **'Сводка'**
  String get dashboardSummary;

  /// No description provided for @onboardingTitle1.
  ///
  /// In ru, this message translates to:
  /// **'1. Задачи и фокус'**
  String get onboardingTitle1;

  /// No description provided for @onboardingBody1.
  ///
  /// In ru, this message translates to:
  /// **'Канбан, таймер, сессии и привычки — всё для того, чтобы делать важное.'**
  String get onboardingBody1;

  /// No description provided for @onboardingTitle2.
  ///
  /// In ru, this message translates to:
  /// **'2. Деньги'**
  String get onboardingTitle2;

  /// No description provided for @onboardingBody2.
  ///
  /// In ru, this message translates to:
  /// **'Счета, операции, бюджеты и регулярные платежи в одной понятной картине.'**
  String get onboardingBody2;

  /// No description provided for @onboardingTitle3.
  ///
  /// In ru, this message translates to:
  /// **'3. Задачи + деньги'**
  String get onboardingTitle3;

  /// No description provided for @onboardingBody3.
  ///
  /// In ru, this message translates to:
  /// **'Привязывайте суммы к задачам, оплачивайте в один тап и следите за целями.'**
  String get onboardingBody3;

  /// No description provided for @onboardingTitle4.
  ///
  /// In ru, this message translates to:
  /// **'4. Всё под контролем'**
  String get onboardingTitle4;

  /// No description provided for @onboardingBody4.
  ///
  /// In ru, this message translates to:
  /// **'Главная, Задачи, Финансы, Итоги и Ещё. Данные хранятся локально.'**
  String get onboardingBody4;

  /// No description provided for @onboardingModeQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Как вы ведёте дела?'**
  String get onboardingModeQuestion;

  /// No description provided for @onboardingModeDescription.
  ///
  /// In ru, this message translates to:
  /// **'Это только вид по умолчанию — переключить можно в любой момент.'**
  String get onboardingModeDescription;

  /// No description provided for @onboardingIdentityQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Кто вы в семье?'**
  String get onboardingIdentityQuestion;

  /// No description provided for @onboardingIdentityDescription.
  ///
  /// In ru, this message translates to:
  /// **'Это нужно, чтобы «мои задачи» и «мои траты» работали.'**
  String get onboardingIdentityDescription;

  /// No description provided for @onboardingTermsAccepted.
  ///
  /// In ru, this message translates to:
  /// **'Я принимаю условия'**
  String get onboardingTermsAccepted;

  /// No description provided for @onboardingSetupLater.
  ///
  /// In ru, this message translates to:
  /// **'Настрою позже'**
  String get onboardingSetupLater;

  /// No description provided for @paywallTitle.
  ///
  /// In ru, this message translates to:
  /// **'MeAxis Premium'**
  String get paywallTitle;

  /// No description provided for @paywallUnlock.
  ///
  /// In ru, this message translates to:
  /// **'Разблокировать'**
  String get paywallUnlock;

  /// No description provided for @paywallBuyout.
  ///
  /// In ru, this message translates to:
  /// **'Buyout. Offline. Ваши данные остаются у вас.'**
  String get paywallBuyout;

  /// No description provided for @paywallPrice.
  ///
  /// In ru, this message translates to:
  /// **'Цена'**
  String get paywallPrice;

  /// No description provided for @premiumGatePremium.
  ///
  /// In ru, this message translates to:
  /// **'Премиум-функция'**
  String get premiumGatePremium;

  /// No description provided for @backupAutoBackup.
  ///
  /// In ru, this message translates to:
  /// **'Сделать автобэкап сейчас'**
  String get backupAutoBackup;

  /// No description provided for @backupLastCopy.
  ///
  /// In ru, this message translates to:
  /// **'Последняя копия'**
  String get backupLastCopy;

  /// No description provided for @backupEmergency.
  ///
  /// In ru, this message translates to:
  /// **'Аварийная копия'**
  String get backupEmergency;

  /// No description provided for @notificationsOn.
  ///
  /// In ru, this message translates to:
  /// **'Разрешение выдано — напоминания могут приходить.'**
  String get notificationsOn;

  /// No description provided for @notificationsOff.
  ///
  /// In ru, this message translates to:
  /// **'Выключено — напоминания не сработают.'**
  String get notificationsOff;

  /// No description provided for @liveStatusGranted.
  ///
  /// In ru, this message translates to:
  /// **'Выдано'**
  String get liveStatusGranted;

  /// No description provided for @liveStatusNotGranted.
  ///
  /// In ru, this message translates to:
  /// **'Не выдано'**
  String get liveStatusNotGranted;

  /// No description provided for @permBatteryGranted.
  ///
  /// In ru, this message translates to:
  /// **'Приложение не ограничивается системой — напоминания стабильны.'**
  String get permBatteryGranted;

  /// No description provided for @permBatteryNotGranted.
  ///
  /// In ru, this message translates to:
  /// **'Включена оптимизация батареи — могут задерживаться уведомления.'**
  String get permBatteryNotGranted;

  /// No description provided for @permExactAlarmGranted.
  ///
  /// In ru, this message translates to:
  /// **'Разрешение выдано.'**
  String get permExactAlarmGranted;

  /// No description provided for @permExactAlarmNotGranted.
  ///
  /// In ru, this message translates to:
  /// **'Без него напоминания будут неточными.'**
  String get permExactAlarmNotGranted;

  /// No description provided for @loginEmail.
  ///
  /// In ru, this message translates to:
  /// **'Email'**
  String get loginEmail;

  /// No description provided for @loginPassword.
  ///
  /// In ru, this message translates to:
  /// **'Пароль'**
  String get loginPassword;

  /// No description provided for @loginSignIn.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get loginSignIn;

  /// No description provided for @loginSignOut.
  ///
  /// In ru, this message translates to:
  /// **'Выйти'**
  String get loginSignOut;

  /// No description provided for @loginForgot.
  ///
  /// In ru, this message translates to:
  /// **'Забыли пароль?'**
  String get loginForgot;

  /// No description provided for @exportCsv.
  ///
  /// In ru, this message translates to:
  /// **'Экспорт операций (CSV)'**
  String get exportCsv;

  /// No description provided for @exportCsvSaved.
  ///
  /// In ru, this message translates to:
  /// **'CSV файл создан'**
  String get exportCsvSaved;

  /// No description provided for @totalBalanceBase.
  ///
  /// In ru, this message translates to:
  /// **'Совокупный баланс (базовая валюта)'**
  String get totalBalanceBase;

  /// No description provided for @exchangeRates.
  ///
  /// In ru, this message translates to:
  /// **'Курсы валют (USD, EUR)'**
  String get exchangeRates;

  /// No description provided for @autoBackupNever.
  ///
  /// In ru, this message translates to:
  /// **'никогда'**
  String get autoBackupNever;

  /// No description provided for @autoBackupDaysAgo.
  ///
  /// In ru, this message translates to:
  /// **'{days} дн. назад'**
  String autoBackupDaysAgo(Object days);

  /// No description provided for @errorExportLog.
  ///
  /// In ru, this message translates to:
  /// **'Экспорт диагностического лога'**
  String get errorExportLog;

  /// No description provided for @errorLogEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Лог ошибок пока пуст'**
  String get errorLogEmpty;

  /// No description provided for @snapshotPasswordRequired.
  ///
  /// In ru, this message translates to:
  /// **'Пароль нужен'**
  String get snapshotPasswordRequired;

  /// No description provided for @snapshotExportDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get snapshotExportDone;

  /// No description provided for @snapshotImportSuccess.
  ///
  /// In ru, this message translates to:
  /// **'Импорт успешен'**
  String get snapshotImportSuccess;

  /// No description provided for @snapshotDataRestored.
  ///
  /// In ru, this message translates to:
  /// **'Данные восстановлены из снапшота'**
  String get snapshotDataRestored;

  /// No description provided for @snapshotWrongPassword.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка импорта'**
  String get snapshotWrongPassword;

  /// No description provided for @btSync.
  ///
  /// In ru, this message translates to:
  /// **'Bluetooth синхронизация'**
  String get btSync;

  /// No description provided for @btSearch.
  ///
  /// In ru, this message translates to:
  /// **'Найти устройства'**
  String get btSearch;

  /// No description provided for @btSendSnapshot.
  ///
  /// In ru, this message translates to:
  /// **'Отправить мой снапшот'**
  String get btSendSnapshot;

  /// No description provided for @lanSync.
  ///
  /// In ru, this message translates to:
  /// **'LAN синхронизация'**
  String get lanSync;

  /// No description provided for @autoSyncPage.
  ///
  /// In ru, this message translates to:
  /// **'Авто-синхронизация'**
  String get autoSyncPage;

  /// No description provided for @today.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get today;

  /// No description provided for @tomorrow.
  ///
  /// In ru, this message translates to:
  /// **'Завтра'**
  String get tomorrow;

  /// No description provided for @overdue.
  ///
  /// In ru, this message translates to:
  /// **'Просрочено'**
  String get overdue;

  /// No description provided for @noDate.
  ///
  /// In ru, this message translates to:
  /// **'Без даты'**
  String get noDate;

  /// No description provided for @all.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get all;

  /// No description provided for @survivalBannerTitle.
  ///
  /// In ru, this message translates to:
  /// **'Режим выживания'**
  String get survivalBannerTitle;

  /// No description provided for @goalPause.
  ///
  /// In ru, this message translates to:
  /// **'Пауза'**
  String get goalPause;

  /// No description provided for @goalResume.
  ///
  /// In ru, this message translates to:
  /// **'Возобновить'**
  String get goalResume;

  /// No description provided for @goalPaused.
  ///
  /// In ru, this message translates to:
  /// **'На паузе'**
  String get goalPaused;

  /// No description provided for @shareSnapshotWhat.
  ///
  /// In ru, this message translates to:
  /// **'Что это?'**
  String get shareSnapshotWhat;

  /// No description provided for @shareSnapshotSteps.
  ///
  /// In ru, this message translates to:
  /// **'Как пользоваться'**
  String get shareSnapshotSteps;

  /// No description provided for @shareSnapshotWarning.
  ///
  /// In ru, this message translates to:
  /// **'Пароль не сохраняется нигде. Забудете — данные потеряны навсегда.'**
  String get shareSnapshotWarning;

  /// No description provided for @snapshotShareTitle.
  ///
  /// In ru, this message translates to:
  /// **'Поделиться снапшотом'**
  String get snapshotShareTitle;

  /// No description provided for @snapshotFileUnavailableText.
  ///
  /// In ru, this message translates to:
  /// **'Файл недоступен'**
  String get snapshotFileUnavailableText;

  /// No description provided for @snapshotNotMeAxisFile.
  ///
  /// In ru, this message translates to:
  /// **'Файл не является снапшотом MeAxis'**
  String get snapshotNotMeAxisFile;

  /// No description provided for @snapshotImportError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка импорта'**
  String get snapshotImportError;

  /// No description provided for @snapshotWrongPasswordOrCorrupt.
  ///
  /// In ru, this message translates to:
  /// **'Неверный пароль или поврежденные данные'**
  String get snapshotWrongPasswordOrCorrupt;

  /// No description provided for @snapshotPasswordSection.
  ///
  /// In ru, this message translates to:
  /// **'Пароль шифрования'**
  String get snapshotPasswordSection;

  /// No description provided for @snapshotPasswordMin.
  ///
  /// In ru, this message translates to:
  /// **'Пароль (мин. 4 символа)'**
  String get snapshotPasswordMin;

  /// No description provided for @snapshotConfirmPassword.
  ///
  /// In ru, this message translates to:
  /// **'Подтвердите пароль'**
  String get snapshotConfirmPassword;

  /// No description provided for @snapshotCheckConfirmMsg.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте подтверждение пароля'**
  String get snapshotCheckConfirmMsg;

  /// No description provided for @snapshotEnterEncryptMsg.
  ///
  /// In ru, this message translates to:
  /// **'Введите пароль для шифрования файла'**
  String get snapshotEnterEncryptMsg;

  /// No description provided for @snapshotEnterDecryptMsg.
  ///
  /// In ru, this message translates to:
  /// **'Введите пароль для расшифровки файла'**
  String get snapshotEnterDecryptMsg;

  /// No description provided for @snapshotExportDoneMsg.
  ///
  /// In ru, this message translates to:
  /// **'Снапшот отправлен. Передайте файл партнёру вместе с паролем.'**
  String get snapshotExportDoneMsg;

  /// No description provided for @snapshotExportError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка экспорта'**
  String get snapshotExportError;

  /// No description provided for @snapshotPasswordsMismatch.
  ///
  /// In ru, this message translates to:
  /// **'Пароли не совпадают'**
  String get snapshotPasswordsMismatch;

  /// No description provided for @snapshotExportButton.
  ///
  /// In ru, this message translates to:
  /// **'Экспорт и поделиться'**
  String get snapshotExportButton;

  /// No description provided for @snapshotImportButton.
  ///
  /// In ru, this message translates to:
  /// **'Импорт из файла'**
  String get snapshotImportButton;

  /// No description provided for @snapshotShareText.
  ///
  /// In ru, this message translates to:
  /// **'MeAxis зашифрованный снапшот'**
  String get snapshotShareText;

  /// No description provided for @snapshotWhatIs.
  ///
  /// In ru, this message translates to:
  /// **'Что это?'**
  String get snapshotWhatIs;

  /// No description provided for @snapshotInfoBody.
  ///
  /// In ru, this message translates to:
  /// **'Зашифрованный файл со всеми вашими данными: счета, транзакции, категории, цели, долги, кредиты, участники, планы, повторяющиеся платежи. Файл зашифрован AES-256 вашим паролем — без пароля данные не прочитать.'**
  String get snapshotInfoBody;

  /// No description provided for @snapshotHowToUse.
  ///
  /// In ru, this message translates to:
  /// **'Как пользоваться'**
  String get snapshotHowToUse;

  /// No description provided for @snapshotStep1.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите «Экспорт и поделиться», выберите мессенджер/почту/файлы'**
  String get snapshotStep1;

  /// No description provided for @snapshotStep2.
  ///
  /// In ru, this message translates to:
  /// **'Отправьте файл партнёру (через любой канал)'**
  String get snapshotStep2;

  /// No description provided for @snapshotStep3.
  ///
  /// In ru, this message translates to:
  /// **'Сообщите пароль отдельно (звонок, голосовое, лично)'**
  String get snapshotStep3;

  /// No description provided for @snapshotStep4.
  ///
  /// In ru, this message translates to:
  /// **'Партнёр открывает приложение → Настройки → Поделиться снапшотом → «Импорт из файла»'**
  String get snapshotStep4;

  /// No description provided for @snapshotStep5.
  ///
  /// In ru, this message translates to:
  /// **'Выбирает файл, вводит пароль — данные синхронизированы'**
  String get snapshotStep5;

  /// No description provided for @snapshotWrongPasswordTitle.
  ///
  /// In ru, this message translates to:
  /// **'Неверный пароль или поврежденные данные'**
  String get snapshotWrongPasswordTitle;

  /// No description provided for @commonCreate.
  ///
  /// In ru, this message translates to:
  /// **'Создать'**
  String get commonCreate;

  /// No description provided for @commonRestore.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить'**
  String get commonRestore;

  /// No description provided for @commonUndo.
  ///
  /// In ru, this message translates to:
  /// **'Отменить'**
  String get commonUndo;

  /// No description provided for @commonArchive.
  ///
  /// In ru, this message translates to:
  /// **'В архив'**
  String get commonArchive;

  /// No description provided for @commonAllItems.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get commonAllItems;

  /// No description provided for @commonNextCapitalized.
  ///
  /// In ru, this message translates to:
  /// **'Далее'**
  String get commonNextCapitalized;

  /// No description provided for @commonData.
  ///
  /// In ru, this message translates to:
  /// **'Данные'**
  String get commonData;

  /// No description provided for @labelCategory.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get labelCategory;

  /// No description provided for @labelCategories.
  ///
  /// In ru, this message translates to:
  /// **'Категории'**
  String get labelCategories;

  /// No description provided for @labelAccount.
  ///
  /// In ru, this message translates to:
  /// **'Счёт'**
  String get labelAccount;

  /// No description provided for @labelDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата'**
  String get labelDate;

  /// No description provided for @labelAmount.
  ///
  /// In ru, this message translates to:
  /// **'Сумма'**
  String get labelAmount;

  /// No description provided for @labelAmountDesc.
  ///
  /// In ru, this message translates to:
  /// **'Сумма'**
  String get labelAmountDesc;

  /// No description provided for @labelNote.
  ///
  /// In ru, this message translates to:
  /// **'Заметка'**
  String get labelNote;

  /// No description provided for @labelNotes.
  ///
  /// In ru, this message translates to:
  /// **'Заметки'**
  String get labelNotes;

  /// No description provided for @labelPurpose.
  ///
  /// In ru, this message translates to:
  /// **'Название'**
  String get labelPurpose;

  /// No description provided for @labelColor.
  ///
  /// In ru, this message translates to:
  /// **'Цвет'**
  String get labelColor;

  /// No description provided for @labelMonth.
  ///
  /// In ru, this message translates to:
  /// **'Месяц'**
  String get labelMonth;

  /// No description provided for @commonEntry.
  ///
  /// In ru, this message translates to:
  /// **'Запись'**
  String get commonEntry;

  /// No description provided for @commonSuccessWord.
  ///
  /// In ru, this message translates to:
  /// **'Успешно'**
  String get commonSuccessWord;

  /// No description provided for @commonGranted.
  ///
  /// In ru, this message translates to:
  /// **'Выдано'**
  String get commonGranted;

  /// No description provided for @commonNotGranted.
  ///
  /// In ru, this message translates to:
  /// **'Не выдано'**
  String get commonNotGranted;

  /// No description provided for @commonApplyBtn.
  ///
  /// In ru, this message translates to:
  /// **'Применить'**
  String get commonApplyBtn;

  /// No description provided for @commonHideArchive.
  ///
  /// In ru, this message translates to:
  /// **'Скрыть архив'**
  String get commonHideArchive;

  /// No description provided for @budgetCommonLabel.
  ///
  /// In ru, this message translates to:
  /// **'Общий бюджет'**
  String get budgetCommonLabel;

  /// No description provided for @commonLoan.
  ///
  /// In ru, this message translates to:
  /// **'Кредит'**
  String get commonLoan;

  /// No description provided for @commonLoans.
  ///
  /// In ru, this message translates to:
  /// **'Кредиты'**
  String get commonLoans;

  /// No description provided for @entryLoan.
  ///
  /// In ru, this message translates to:
  /// **'Кредиты'**
  String get entryLoan;

  /// No description provided for @labelDebt.
  ///
  /// In ru, this message translates to:
  /// **'Долг'**
  String get labelDebt;

  /// No description provided for @labelDebts.
  ///
  /// In ru, this message translates to:
  /// **'Долги'**
  String get labelDebts;

  /// No description provided for @labelMember.
  ///
  /// In ru, this message translates to:
  /// **'Участник'**
  String get labelMember;

  /// No description provided for @labelMembers.
  ///
  /// In ru, this message translates to:
  /// **'Участники'**
  String get labelMembers;

  /// No description provided for @labelTransactions.
  ///
  /// In ru, this message translates to:
  /// **'Транзакции'**
  String get labelTransactions;

  /// No description provided for @labelRecurring.
  ///
  /// In ru, this message translates to:
  /// **'Регулярные платежи'**
  String get labelRecurring;

  /// No description provided for @commonReminder.
  ///
  /// In ru, this message translates to:
  /// **'Напоминание'**
  String get commonReminder;

  /// No description provided for @commonReminders.
  ///
  /// In ru, this message translates to:
  /// **'Напоминания'**
  String get commonReminders;

  /// No description provided for @btIncomingSnapshot.
  ///
  /// In ru, this message translates to:
  /// **'Входящий снапшот'**
  String get btIncomingSnapshot;

  /// No description provided for @btPasswordForDecrypt.
  ///
  /// In ru, this message translates to:
  /// **'Пароль для расшифровки'**
  String get btPasswordForDecrypt;

  /// No description provided for @btReject.
  ///
  /// In ru, this message translates to:
  /// **'Отклонить'**
  String get btReject;

  /// No description provided for @btAccept.
  ///
  /// In ru, this message translates to:
  /// **'Принять'**
  String get btAccept;

  /// No description provided for @btDecryptingAndImporting.
  ///
  /// In ru, this message translates to:
  /// **'Расшифровка и импорт...'**
  String get btDecryptingAndImporting;

  /// No description provided for @btSearchError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка поиска: {error}'**
  String btSearchError(String error);

  /// No description provided for @btPasswordNeeded.
  ///
  /// In ru, this message translates to:
  /// **'Пароль нужен'**
  String get btPasswordNeeded;

  /// No description provided for @btEnterPasswordEncryptBt.
  ///
  /// In ru, this message translates to:
  /// **'Введите пароль для шифрования'**
  String get btEnterPasswordEncryptBt;

  /// No description provided for @btConnectingTransferring.
  ///
  /// In ru, this message translates to:
  /// **'Подключение и передача...'**
  String get btConnectingTransferring;

  /// No description provided for @btUnknownError.
  ///
  /// In ru, this message translates to:
  /// **'Неизвестная ошибка'**
  String get btUnknownError;

  /// No description provided for @btSyncTitle.
  ///
  /// In ru, this message translates to:
  /// **'Bluetooth синхронизация'**
  String get btSyncTitle;

  /// No description provided for @btSending.
  ///
  /// In ru, this message translates to:
  /// **'Отправка...'**
  String get btSending;

  /// No description provided for @btReceivingData.
  ///
  /// In ru, this message translates to:
  /// **'Прием данных...'**
  String get btReceivingData;

  /// No description provided for @btReadyToSync.
  ///
  /// In ru, this message translates to:
  /// **'Готов к синхронизации по Bluetooth'**
  String get btReadyToSync;

  /// No description provided for @btPasswordSection.
  ///
  /// In ru, this message translates to:
  /// **'Пароль шифрования'**
  String get btPasswordSection;

  /// No description provided for @btPasswordMin.
  ///
  /// In ru, this message translates to:
  /// **'Пароль (мин. 4 символа)'**
  String get btPasswordMin;

  /// No description provided for @btSamePasswordBoth.
  ///
  /// In ru, this message translates to:
  /// **'Один и тот же пароль должен быть на обоих устройствах'**
  String get btSamePasswordBoth;

  /// No description provided for @btFindDevices.
  ///
  /// In ru, this message translates to:
  /// **'Найти устройства'**
  String get btFindDevices;

  /// No description provided for @btFoundDevices.
  ///
  /// In ru, this message translates to:
  /// **'Найденные устройства'**
  String get btFoundDevices;

  /// No description provided for @btSendSnapshotSection.
  ///
  /// In ru, this message translates to:
  /// **'Отправить снапшот'**
  String get btSendSnapshotSection;

  /// No description provided for @btSelected.
  ///
  /// In ru, this message translates to:
  /// **'Выбрано: {selected}'**
  String btSelected(String selected);

  /// No description provided for @btSendMySnapshot.
  ///
  /// In ru, this message translates to:
  /// **'Отправить мой снапшот'**
  String get btSendMySnapshot;

  /// No description provided for @btHowItWorks.
  ///
  /// In ru, this message translates to:
  /// **'Как это работает'**
  String get btHowItWorks;

  /// No description provided for @btInfoStep1.
  ///
  /// In ru, this message translates to:
  /// **'Оба устройства открывают этот экран'**
  String get btInfoStep1;

  /// No description provided for @btInfoStep2.
  ///
  /// In ru, this message translates to:
  /// **'Один нажимает «Найти устройства», выбирает другое'**
  String get btInfoStep2;

  /// No description provided for @btInfoStep3.
  ///
  /// In ru, this message translates to:
  /// **'Вводят одинаковый пароль на обоих устройствах'**
  String get btInfoStep3;

  /// No description provided for @btInfoStep4.
  ///
  /// In ru, this message translates to:
  /// **'Нажимают «Отправить мой снапшот»'**
  String get btInfoStep4;

  /// No description provided for @btInfoStep5.
  ///
  /// In ru, this message translates to:
  /// **'На принимающем устройстве вводят пароль и подтверждают'**
  String get btInfoStep5;

  /// No description provided for @btLeLimitWarning.
  ///
  /// In ru, this message translates to:
  /// **'Bluetooth LE имеет ограничение по скорости. Передача полного снапшота может занять 10–30 секунд. Держите устройства рядом.'**
  String get btLeLimitWarning;

  /// No description provided for @btPeerWantsData.
  ///
  /// In ru, this message translates to:
  /// **'{peerName} хочет передать данные'**
  String btPeerWantsData(String peerName);

  /// No description provided for @btSnapshotSentBytes.
  ///
  /// In ru, this message translates to:
  /// **'Снапшот отправлен ({bytes} байт)'**
  String btSnapshotSentBytes(int bytes);

  /// No description provided for @btSnapshotImported.
  ///
  /// In ru, this message translates to:
  /// **'Снапшот импортирован'**
  String get btSnapshotImported;

  /// No description provided for @btSearchingDevices.
  ///
  /// In ru, this message translates to:
  /// **'Поиск устройств...'**
  String get btSearchingDevices;

  /// No description provided for @lanSyncTitle.
  ///
  /// In ru, this message translates to:
  /// **'LAN синхронизация'**
  String get lanSyncTitle;

  /// No description provided for @lanReadyToSync.
  ///
  /// In ru, this message translates to:
  /// **'Готов к синхронизации по локальной сети'**
  String get lanReadyToSync;

  /// No description provided for @lanSearchingNetwork.
  ///
  /// In ru, this message translates to:
  /// **'Поиск устройств в сети...'**
  String get lanSearchingNetwork;

  /// No description provided for @lanDevicesSameWifi.
  ///
  /// In ru, this message translates to:
  /// **'Устройства должны быть в одной Wi-Fi сети'**
  String get lanDevicesSameWifi;

  /// No description provided for @lanWarningPort.
  ///
  /// In ru, this message translates to:
  /// **'Устройства должны быть в одной локальной сети (Wi-Fi). TCP-порт 53002.'**
  String get lanWarningPort;

  /// No description provided for @commonUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Недоступно'**
  String get commonUnavailable;

  /// No description provided for @commonNever.
  ///
  /// In ru, this message translates to:
  /// **'никогда'**
  String get commonNever;

  /// No description provided for @commonEditCap.
  ///
  /// In ru, this message translates to:
  /// **'Изменить'**
  String get commonEditCap;

  /// No description provided for @dashboardOffline.
  ///
  /// In ru, this message translates to:
  /// **'Оффлайн'**
  String get dashboardOffline;

  /// No description provided for @dashboardLocalMode.
  ///
  /// In ru, this message translates to:
  /// **'Локальный режим'**
  String get dashboardLocalMode;

  /// No description provided for @dashboardNewTask.
  ///
  /// In ru, this message translates to:
  /// **'Новая задача'**
  String get dashboardNewTask;

  /// No description provided for @dashboardWhatToDo.
  ///
  /// In ru, this message translates to:
  /// **'Что нужно сделать?'**
  String get dashboardWhatToDo;

  /// No description provided for @dashboardPayments.
  ///
  /// In ru, this message translates to:
  /// **'Платежи'**
  String get dashboardPayments;

  /// No description provided for @dashboardGoals.
  ///
  /// In ru, this message translates to:
  /// **'Цели'**
  String get dashboardGoals;

  /// No description provided for @dashboardQuickOp.
  ///
  /// In ru, this message translates to:
  /// **'Быстрая операция'**
  String get dashboardQuickOp;

  /// No description provided for @dashboardSimpleModeHint.
  ///
  /// In ru, this message translates to:
  /// **'Простой режим. Расширенный вид — в Настройках.'**
  String get dashboardSimpleModeHint;

  /// No description provided for @dashboardOpenBudget.
  ///
  /// In ru, this message translates to:
  /// **'Открыть бюджет'**
  String get dashboardOpenBudget;

  /// No description provided for @dashboardQuickIncome.
  ///
  /// In ru, this message translates to:
  /// **'Быстрый доход'**
  String get dashboardQuickIncome;

  /// No description provided for @dashboardFreeUntilEom.
  ///
  /// In ru, this message translates to:
  /// **'Свободно до конца месяца'**
  String get dashboardFreeUntilEom;

  /// No description provided for @dashboardOnAccounts.
  ///
  /// In ru, this message translates to:
  /// **'На счетах'**
  String get dashboardOnAccounts;

  /// No description provided for @dashboardIncomeLabel.
  ///
  /// In ru, this message translates to:
  /// **'Доходы'**
  String get dashboardIncomeLabel;

  /// No description provided for @dashboardExpenseLabel.
  ///
  /// In ru, this message translates to:
  /// **'Расходы'**
  String get dashboardExpenseLabel;

  /// No description provided for @dashboardReserveWord.
  ///
  /// In ru, this message translates to:
  /// **'Котёл'**
  String get dashboardReserveWord;

  /// No description provided for @dashboardPersonal.
  ///
  /// In ru, this message translates to:
  /// **'Личное'**
  String get dashboardPersonal;

  /// No description provided for @dashboardExpenseThisMonth.
  ///
  /// In ru, this message translates to:
  /// **'Расход за месяц'**
  String get dashboardExpenseThisMonth;

  /// No description provided for @dashboardNoTasksToday.
  ///
  /// In ru, this message translates to:
  /// **'На сегодня задач нет — можно выдохнуть.'**
  String get dashboardNoTasksToday;

  /// No description provided for @dashboardOverdue.
  ///
  /// In ru, this message translates to:
  /// **'Просрочено'**
  String get dashboardOverdue;

  /// No description provided for @dashboardFocus.
  ///
  /// In ru, this message translates to:
  /// **'Фокус'**
  String get dashboardFocus;

  /// No description provided for @dashboardBudget.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет'**
  String get dashboardBudget;

  /// No description provided for @dashboardAllPaid.
  ///
  /// In ru, this message translates to:
  /// **'всё оплачено'**
  String get dashboardAllPaid;

  /// No description provided for @dashboardUnpaidLabel.
  ///
  /// In ru, this message translates to:
  /// **'не оплачено: {count}'**
  String dashboardUnpaidLabel(String count);

  /// No description provided for @dashboardOverdueDays.
  ///
  /// In ru, this message translates to:
  /// **'просрочено {count} дн.'**
  String dashboardOverdueDays(String count);

  /// No description provided for @dashboardPayButton.
  ///
  /// In ru, this message translates to:
  /// **'Оплатить'**
  String get dashboardPayButton;

  /// No description provided for @dashboardCreateFirstGoal.
  ///
  /// In ru, this message translates to:
  /// **'Поставьте первую цель — финансовую или по задачам.'**
  String get dashboardCreateFirstGoal;

  /// No description provided for @dashboardSurvivalMode.
  ///
  /// In ru, this message translates to:
  /// **'Режим экономии'**
  String get dashboardSurvivalMode;

  /// No description provided for @dashboardNeedsAttention.
  ///
  /// In ru, this message translates to:
  /// **'Требует внимания'**
  String get dashboardNeedsAttention;

  /// No description provided for @dashboardNoData.
  ///
  /// In ru, this message translates to:
  /// **'нет данных'**
  String get dashboardNoData;

  /// No description provided for @dashboardBackupCopies.
  ///
  /// In ru, this message translates to:
  /// **'{count} копий'**
  String dashboardBackupCopies(String count);

  /// No description provided for @dashboardReserveMoreThanYear.
  ///
  /// In ru, this message translates to:
  /// **'запас > года'**
  String get dashboardReserveMoreThanYear;

  /// No description provided for @dashboardReserveDays.
  ///
  /// In ru, this message translates to:
  /// **'запас {count} дн.'**
  String dashboardReserveDays(String count);

  /// No description provided for @dashboardPerDay.
  ///
  /// In ru, this message translates to:
  /// **'день {amount}'**
  String dashboardPerDay(String amount);

  /// No description provided for @dashboardReserveAmount.
  ///
  /// In ru, this message translates to:
  /// **'Запас {amount}'**
  String dashboardReserveAmount(String amount);

  /// No description provided for @dashboardMonthlySpend.
  ///
  /// In ru, this message translates to:
  /// **'Расход за месяц: {amount}'**
  String dashboardMonthlySpend(String amount);

  /// No description provided for @dashboardSurvivalDetailSimple.
  ///
  /// In ru, this message translates to:
  /// **'Свободных средств ({free}) не хватает на обязательные платежи до конца месяца ({mandatory}). Нехватка: {shortfall}.'**
  String dashboardSurvivalDetailSimple(
    String free,
    String mandatory,
    String shortfall,
  );

  /// No description provided for @dashboardMinutesMin.
  ///
  /// In ru, this message translates to:
  /// **'{minutes} мин'**
  String dashboardMinutesMin(String minutes);

  /// No description provided for @dashboardGoalSessions.
  ///
  /// In ru, this message translates to:
  /// **'цель {goal} · {sessions} сессий'**
  String dashboardGoalSessions(String goal, String sessions);

  /// No description provided for @dashboardStreakDays.
  ///
  /// In ru, this message translates to:
  /// **'Серия: {streak} дн.'**
  String dashboardStreakDays(String streak);

  /// No description provided for @dashboardOverdueCount.
  ///
  /// In ru, this message translates to:
  /// **'Просрочено: {count}'**
  String dashboardOverdueCount(String count);

  /// No description provided for @dashboardMinutesSec.
  ///
  /// In ru, this message translates to:
  /// **'Отметить «{title}» выполненной'**
  String dashboardMinutesSec(String title);

  /// No description provided for @dashboardSkippedMissed.
  ///
  /// In ru, this message translates to:
  /// **'Пропущено: {missed}'**
  String dashboardSkippedMissed(String missed);

  /// No description provided for @fhOperations.
  ///
  /// In ru, this message translates to:
  /// **'Операции'**
  String get fhOperations;

  /// No description provided for @fhAccounts.
  ///
  /// In ru, this message translates to:
  /// **'Счета'**
  String get fhAccounts;

  /// No description provided for @fhPlans.
  ///
  /// In ru, this message translates to:
  /// **'Планы'**
  String get fhPlans;

  /// No description provided for @fhPlanMonth.
  ///
  /// In ru, this message translates to:
  /// **'План месяца'**
  String get fhPlanMonth;

  /// No description provided for @fhPlanSub.
  ///
  /// In ru, this message translates to:
  /// **'Доходы, обязательные и лимиты'**
  String get fhPlanSub;

  /// No description provided for @fhBudgetsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Бюджеты'**
  String get fhBudgetsTitle;

  /// No description provided for @fhFinancialGoals.
  ///
  /// In ru, this message translates to:
  /// **'Финансовые цели'**
  String get fhFinancialGoals;

  /// No description provided for @fhSharedGoals.
  ///
  /// In ru, this message translates to:
  /// **'Общие цели'**
  String get fhSharedGoals;

  /// No description provided for @fhObligations.
  ///
  /// In ru, this message translates to:
  /// **'Обязательства'**
  String get fhObligations;

  /// No description provided for @fhLoansTitle.
  ///
  /// In ru, this message translates to:
  /// **'Кредиты'**
  String get fhLoansTitle;

  /// No description provided for @fhDebtsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Долги'**
  String get fhDebtsTitle;

  /// No description provided for @fhRecentOps.
  ///
  /// In ru, this message translates to:
  /// **'Последние операции'**
  String get fhRecentOps;

  /// No description provided for @fhReports.
  ///
  /// In ru, this message translates to:
  /// **'Отчёты и статистика'**
  String get fhReports;

  /// No description provided for @fhSimpleMode.
  ///
  /// In ru, this message translates to:
  /// **'Простой режим. Расширенный вид — в Настройках.'**
  String get fhSimpleMode;

  /// No description provided for @fhTotal.
  ///
  /// In ru, this message translates to:
  /// **'Итог'**
  String get fhTotal;

  /// No description provided for @withoutCategory.
  ///
  /// In ru, this message translates to:
  /// **'Без категории'**
  String get withoutCategory;

  /// No description provided for @lockWrongPin.
  ///
  /// In ru, this message translates to:
  /// **'Неверный код'**
  String get lockWrongPin;

  /// No description provided for @lockEnterPin.
  ///
  /// In ru, this message translates to:
  /// **'Введите код'**
  String get lockEnterPin;

  /// No description provided for @lockBiometricReason.
  ///
  /// In ru, this message translates to:
  /// **'Разблокировать Finance'**
  String get lockBiometricReason;

  /// No description provided for @lockBiometricButton.
  ///
  /// In ru, this message translates to:
  /// **'Войти по биометрии'**
  String get lockBiometricButton;

  /// No description provided for @premiumGateTitle.
  ///
  /// In ru, this message translates to:
  /// **'Возможность Premium'**
  String get premiumGateTitle;

  /// No description provided for @premiumGateDesc.
  ///
  /// In ru, this message translates to:
  /// **'Профессиональные функции доступны в Premium. Во время пробного периода всё работает без ограничений.'**
  String get premiumGateDesc;

  /// No description provided for @premiumExpiredMessage.
  ///
  /// In ru, this message translates to:
  /// **'Срок лицензии истёк. Продлите Premium, чтобы продолжить.'**
  String get premiumExpiredMessage;

  /// No description provided for @premiumOpenLicense.
  ///
  /// In ru, this message translates to:
  /// **'Открыть лицензию'**
  String get premiumOpenLicense;

  /// No description provided for @todayScreenAll.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get todayScreenAll;

  /// No description provided for @fhTotalBalance.
  ///
  /// In ru, this message translates to:
  /// **'Общий баланс'**
  String get fhTotalBalance;

  /// No description provided for @todayBudgetMonth.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет месяца'**
  String get todayBudgetMonth;

  /// No description provided for @accountsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Нет счетов'**
  String get accountsEmpty;

  /// No description provided for @paymentsDue.
  ///
  /// In ru, this message translates to:
  /// **'Подлежат оплате'**
  String get paymentsDue;

  /// No description provided for @transactionsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Нет операций'**
  String get transactionsEmpty;

  /// No description provided for @addFirstTransaction.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте первую транзакцию'**
  String get addFirstTransaction;

  /// No description provided for @addTransactionButton.
  ///
  /// In ru, this message translates to:
  /// **'Добавить операцию'**
  String get addTransactionButton;

  /// No description provided for @onboardingChildLabel.
  ///
  /// In ru, this message translates to:
  /// **'Ребёнок'**
  String get onboardingChildLabel;

  /// No description provided for @onboardingSelfLabel.
  ///
  /// In ru, this message translates to:
  /// **'Я'**
  String get onboardingSelfLabel;

  /// No description provided for @onboardingAdultLabel.
  ///
  /// In ru, this message translates to:
  /// **'Взрослый'**
  String get onboardingAdultLabel;

  /// No description provided for @onboardingStartButton.
  ///
  /// In ru, this message translates to:
  /// **'Начать'**
  String get onboardingStartButton;

  /// No description provided for @nameFieldHintText.
  ///
  /// In ru, this message translates to:
  /// **'Имя (например, Мама)'**
  String get nameFieldHintText;

  /// No description provided for @phPermissionsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Проверка разрешений'**
  String get phPermissionsTitle;

  /// No description provided for @phNotificationsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Уведомления'**
  String get phNotificationsTitle;

  /// No description provided for @phDndTitle.
  ///
  /// In ru, this message translates to:
  /// **'Право на DND-режим'**
  String get phDndTitle;

  /// No description provided for @phDndDesc.
  ///
  /// In ru, this message translates to:
  /// **'Нужно для автоматического включения тишины.'**
  String get phDndDesc;

  /// No description provided for @phExactAlarmTitle.
  ///
  /// In ru, this message translates to:
  /// **'Точный запуск будильников'**
  String get phExactAlarmTitle;

  /// No description provided for @phExactAlarmLabel.
  ///
  /// In ru, this message translates to:
  /// **'Точные будильники (Android 12+)'**
  String get phExactAlarmLabel;

  /// No description provided for @phOpenSettings.
  ///
  /// In ru, this message translates to:
  /// **'Открыть настройки приложения'**
  String get phOpenSettings;

  /// No description provided for @phBatteryTitle.
  ///
  /// In ru, this message translates to:
  /// **'Оптимизация батареи'**
  String get phBatteryTitle;

  /// No description provided for @phBatteryDisable.
  ///
  /// In ru, this message translates to:
  /// **'Отключить оптимизацию (Android)'**
  String get phBatteryDisable;

  /// No description provided for @membersAddMember.
  ///
  /// In ru, this message translates to:
  /// **'Добавить участника'**
  String get membersAddMember;

  /// No description provided for @membersNone.
  ///
  /// In ru, this message translates to:
  /// **'Нет участников'**
  String get membersNone;

  /// No description provided for @membersNoneDesc.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте членов семьи, чтобы разделять расходы.'**
  String get membersNoneDesc;

  /// No description provided for @membersScopeHint.
  ///
  /// In ru, this message translates to:
  /// **'Участника можно указать в любой операции.'**
  String get membersScopeHint;

  /// No description provided for @membersArchiveEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Архив пуст'**
  String get membersArchiveEmpty;

  /// No description provided for @membersNoArchived.
  ///
  /// In ru, this message translates to:
  /// **'Архивных участников нет.'**
  String get membersNoArchived;

  /// No description provided for @membersBackToActive.
  ///
  /// In ru, this message translates to:
  /// **'К активным'**
  String get membersBackToActive;

  /// No description provided for @membersArchiveTitle.
  ///
  /// In ru, this message translates to:
  /// **'Архив участников'**
  String get membersArchiveTitle;

  /// No description provided for @membersFamilyBlock.
  ///
  /// In ru, this message translates to:
  /// **'Участники семьи'**
  String get membersFamilyBlock;

  /// No description provided for @membersWarnArchive.
  ///
  /// In ru, this message translates to:
  /// **'Убрать участника в архив?'**
  String get membersWarnArchive;

  /// No description provided for @membersWarnBody.
  ///
  /// In ru, this message translates to:
  /// **'История операций сохранится, участника можно вернуть.'**
  String get membersWarnBody;

  /// No description provided for @membersInArchive.
  ///
  /// In ru, this message translates to:
  /// **'В архиве'**
  String get membersInArchive;

  /// No description provided for @historyTitle.
  ///
  /// In ru, this message translates to:
  /// **'История'**
  String get historyTitle;

  /// No description provided for @historyNoSessions.
  ///
  /// In ru, this message translates to:
  /// **'Пока нет сессий'**
  String get historyNoSessions;

  /// No description provided for @historyStartTimerToday.
  ///
  /// In ru, this message translates to:
  /// **'Запустите таймер на вкладке «Сегодня».'**
  String get historyStartTimerToday;

  /// No description provided for @historyDeleteSession.
  ///
  /// In ru, this message translates to:
  /// **'Удалить сессию?'**
  String get historyDeleteSession;

  /// No description provided for @historyActionCannotUndo.
  ///
  /// In ru, this message translates to:
  /// **'Действие нельзя отменить.'**
  String get historyActionCannotUndo;

  /// No description provided for @commonDeleteCap.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get commonDeleteCap;

  /// No description provided for @documentsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Документы'**
  String get documentsTitle;

  /// No description provided for @termsOfService.
  ///
  /// In ru, this message translates to:
  /// **'Пользовательское соглашение'**
  String get termsOfService;

  /// No description provided for @categoriesAddCategory.
  ///
  /// In ru, this message translates to:
  /// **'Добавить категорию'**
  String get categoriesAddCategory;

  /// No description provided for @categoriesEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Нет категорий'**
  String get categoriesEmpty;

  /// No description provided for @categoriesAddFirstDesc.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте первую категорию расходов или доходов.'**
  String get categoriesAddFirstDesc;

  /// No description provided for @categoriesArchiveCanBeRestored.
  ///
  /// In ru, this message translates to:
  /// **'Категории можно архивировать и восстанавливать.'**
  String get categoriesArchiveCanBeRestored;

  /// No description provided for @categoriesGroupEmpty.
  ///
  /// In ru, this message translates to:
  /// **'В этой группе пока нет категорий.'**
  String get categoriesGroupEmpty;

  /// No description provided for @categoriesActiveNoneSeeArchive.
  ///
  /// In ru, this message translates to:
  /// **'Активных категорий нет — загляните в архив.'**
  String get categoriesActiveNoneSeeArchive;

  /// No description provided for @categoriesShowArchive.
  ///
  /// In ru, this message translates to:
  /// **'Показать архив'**
  String get categoriesShowArchive;

  /// No description provided for @categoriesExpenseGroup.
  ///
  /// In ru, this message translates to:
  /// **'Категории расходов'**
  String get categoriesExpenseGroup;

  /// No description provided for @categoriesIncomeGroup.
  ///
  /// In ru, this message translates to:
  /// **'Категории доходов'**
  String get categoriesIncomeGroup;

  /// No description provided for @defaultCategoryLabel.
  ///
  /// In ru, this message translates to:
  /// **'По умолчанию'**
  String get defaultCategoryLabel;

  /// No description provided for @emptyGroup.
  ///
  /// In ru, this message translates to:
  /// **'Пусто'**
  String get emptyGroup;

  /// No description provided for @goalsAndSavingsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Цели и накопления'**
  String get goalsAndSavingsTitle;

  /// No description provided for @noGoalsYet.
  ///
  /// In ru, this message translates to:
  /// **'Нет целей'**
  String get noGoalsYet;

  /// No description provided for @addGoalGeneric.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте цель накопления'**
  String get addGoalGeneric;

  /// No description provided for @goalsHelpSave.
  ///
  /// In ru, this message translates to:
  /// **'Цели помогают накопить.'**
  String get goalsHelpSave;

  /// No description provided for @commonCreateAction.
  ///
  /// In ru, this message translates to:
  /// **'Создать'**
  String get commonCreateAction;

  /// No description provided for @actionsWithGoal.
  ///
  /// In ru, this message translates to:
  /// **'Действия с целью'**
  String get actionsWithGoal;

  /// No description provided for @deleteGoalQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Удалить цель?'**
  String get deleteGoalQuestion;

  /// No description provided for @goalNoLongerTracked.
  ///
  /// In ru, this message translates to:
  /// **'«{title}» больше не будет учитываться в накоплениях.'**
  String goalNoLongerTracked(String title);

  /// No description provided for @accountsAddAccount.
  ///
  /// In ru, this message translates to:
  /// **'Добавить счёт'**
  String get accountsAddAccount;

  /// No description provided for @accountsAddFirst.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте первый счёт, чтобы учитывать деньги.'**
  String get accountsAddFirst;

  /// No description provided for @accountsNeededForOps.
  ///
  /// In ru, this message translates to:
  /// **'Счёт нужен для операций и расчёта свободного остатка.'**
  String get accountsNeededForOps;

  /// No description provided for @accountsAllArchived.
  ///
  /// In ru, this message translates to:
  /// **'Все счета в архиве'**
  String get accountsAllArchived;

  /// No description provided for @accountsShowArchiveOrAdd.
  ///
  /// In ru, this message translates to:
  /// **'Показать архив или добавьте новый счёт.'**
  String get accountsShowArchiveOrAdd;

  /// No description provided for @accountsShowArchive.
  ///
  /// In ru, this message translates to:
  /// **'Показать архив'**
  String get accountsShowArchive;

  /// No description provided for @accountsAllAccounts.
  ///
  /// In ru, this message translates to:
  /// **'Все счета'**
  String get accountsAllAccounts;

  /// No description provided for @accountsMine.
  ///
  /// In ru, this message translates to:
  /// **'Мои счета'**
  String get accountsMine;

  /// No description provided for @reconcileBalance.
  ///
  /// In ru, this message translates to:
  /// **'Сверка баланса'**
  String get reconcileBalance;

  /// No description provided for @transactionsDeleteOp.
  ///
  /// In ru, this message translates to:
  /// **'Удалить операцию?'**
  String get transactionsDeleteOp;

  /// No description provided for @commonAllMonths.
  ///
  /// In ru, this message translates to:
  /// **'Все месяцы'**
  String get commonAllMonths;

  /// No description provided for @commonEverything.
  ///
  /// In ru, this message translates to:
  /// **'Всё'**
  String get commonEverything;

  /// No description provided for @allAccountsTx.
  ///
  /// In ru, this message translates to:
  /// **'Все счета'**
  String get allAccountsTx;

  /// No description provided for @allCategoriesTx.
  ///
  /// In ru, this message translates to:
  /// **'Все категории'**
  String get allCategoriesTx;

  /// No description provided for @allMembersTx.
  ///
  /// In ru, this message translates to:
  /// **'Все участники'**
  String get allMembersTx;

  /// No description provided for @allTagsTx.
  ///
  /// In ru, this message translates to:
  /// **'Все теги'**
  String get allTagsTx;

  /// No description provided for @transactionsFilterDesc.
  ///
  /// In ru, this message translates to:
  /// **'Заметка или категория'**
  String get transactionsFilterDesc;

  /// No description provided for @commonMinute.
  ///
  /// In ru, this message translates to:
  /// **'мин'**
  String get commonMinute;

  /// No description provided for @commonHour.
  ///
  /// In ru, this message translates to:
  /// **'ч'**
  String get commonHour;

  /// No description provided for @booksWord1.
  ///
  /// In ru, this message translates to:
  /// **'книга'**
  String get booksWord1;

  /// No description provided for @booksWord2.
  ///
  /// In ru, this message translates to:
  /// **'книги'**
  String get booksWord2;

  /// No description provided for @booksWordMany.
  ///
  /// In ru, this message translates to:
  /// **'книг'**
  String get booksWordMany;

  /// No description provided for @pagesWord1.
  ///
  /// In ru, this message translates to:
  /// **'страница'**
  String get pagesWord1;

  /// No description provided for @pagesWord2.
  ///
  /// In ru, this message translates to:
  /// **'страницы'**
  String get pagesWord2;

  /// No description provided for @pagesWordMany.
  ///
  /// In ru, this message translates to:
  /// **'страниц'**
  String get pagesWordMany;

  /// No description provided for @sessionsWord1.
  ///
  /// In ru, this message translates to:
  /// **'сессия'**
  String get sessionsWord1;

  /// No description provided for @sessionsWord2.
  ///
  /// In ru, this message translates to:
  /// **'сессии'**
  String get sessionsWord2;

  /// No description provided for @sessionsWordMany.
  ///
  /// In ru, this message translates to:
  /// **'сессий'**
  String get sessionsWordMany;

  /// No description provided for @daysWord1.
  ///
  /// In ru, this message translates to:
  /// **'день'**
  String get daysWord1;

  /// No description provided for @daysWord2.
  ///
  /// In ru, this message translates to:
  /// **'дня'**
  String get daysWord2;

  /// No description provided for @daysWordMany.
  ///
  /// In ru, this message translates to:
  /// **'дней'**
  String get daysWordMany;

  /// No description provided for @weeksWord1.
  ///
  /// In ru, this message translates to:
  /// **'неделя'**
  String get weeksWord1;

  /// No description provided for @weeksWord2.
  ///
  /// In ru, this message translates to:
  /// **'недели'**
  String get weeksWord2;

  /// No description provided for @weeksWordMany.
  ///
  /// In ru, this message translates to:
  /// **'недель'**
  String get weeksWordMany;

  /// No description provided for @monthsWord1.
  ///
  /// In ru, this message translates to:
  /// **'месяц'**
  String get monthsWord1;

  /// No description provided for @monthsWord2.
  ///
  /// In ru, this message translates to:
  /// **'месяца'**
  String get monthsWord2;

  /// No description provided for @monthsWordMany.
  ///
  /// In ru, this message translates to:
  /// **'месяцев'**
  String get monthsWordMany;

  /// No description provided for @commonTag.
  ///
  /// In ru, this message translates to:
  /// **'Тег'**
  String get commonTag;

  /// No description provided for @commonReset.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить'**
  String get commonReset;

  /// No description provided for @transactionsEmptyDesc.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте первую операцию или измените фильтры.'**
  String get transactionsEmptyDesc;

  /// No description provided for @transactionsRecordingFast.
  ///
  /// In ru, this message translates to:
  /// **'Запись операции занимает пару секунд.'**
  String get transactionsRecordingFast;

  /// No description provided for @transactionsSelectOne.
  ///
  /// In ru, this message translates to:
  /// **'Выберите операцию'**
  String get transactionsSelectOne;

  /// No description provided for @commonFromAccount.
  ///
  /// In ru, this message translates to:
  /// **'Со счёта'**
  String get commonFromAccount;

  /// No description provided for @commonToAccount.
  ///
  /// In ru, this message translates to:
  /// **'На счёт'**
  String get commonToAccount;

  /// No description provided for @commonTags.
  ///
  /// In ru, this message translates to:
  /// **'Теги'**
  String get commonTags;

  /// No description provided for @commonNote.
  ///
  /// In ru, this message translates to:
  /// **'Заметка'**
  String get commonNote;

  /// No description provided for @commonReceipt.
  ///
  /// In ru, this message translates to:
  /// **'Чек'**
  String get commonReceipt;

  /// No description provided for @receiptUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Чек недоступен'**
  String get receiptUnavailable;

  /// No description provided for @receiptFileMoved.
  ///
  /// In ru, this message translates to:
  /// **'Файл удалён или перемещён.'**
  String get receiptFileMoved;

  /// No description provided for @receiptOpenFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось открыть чек'**
  String get receiptOpenFailed;

  /// No description provided for @commonType.
  ///
  /// In ru, this message translates to:
  /// **'Тип'**
  String get commonType;

  /// No description provided for @recurrNoPayments.
  ///
  /// In ru, this message translates to:
  /// **'Нет регулярных платежей'**
  String get recurrNoPayments;

  /// No description provided for @recurrAddDesc.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте зарплату, подписки, кредиты или коммунальные'**
  String get recurrAddDesc;

  /// No description provided for @recurrIncomeExpenseNote.
  ///
  /// In ru, this message translates to:
  /// **'Здесь регулярные доходы и расходы.'**
  String get recurrIncomeExpenseNote;

  /// No description provided for @commonNothingFound.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не найдено'**
  String get commonNothingFound;

  /// No description provided for @commonChangeQuery.
  ///
  /// In ru, this message translates to:
  /// **'Измените запрос или фильтр типа'**
  String get commonChangeQuery;

  /// No description provided for @commonResetFilter.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить фильтр'**
  String get commonResetFilter;

  /// No description provided for @commonOverdue.
  ///
  /// In ru, this message translates to:
  /// **'Просрочено'**
  String get commonOverdue;

  /// No description provided for @thisWeek.
  ///
  /// In ru, this message translates to:
  /// **'На этой неделе'**
  String get thisWeek;

  /// No description provided for @later.
  ///
  /// In ru, this message translates to:
  /// **'Позже'**
  String get later;

  /// No description provided for @commonUnsubscribe.
  ///
  /// In ru, this message translates to:
  /// **'Отменить подписку'**
  String get commonUnsubscribe;

  /// No description provided for @commonUnsubscribeQuestion.
  ///
  /// In ru, this message translates to:
  /// **'Отменить подписку?'**
  String get commonUnsubscribeQuestion;

  /// No description provided for @commonUnsubscribeDone.
  ///
  /// In ru, this message translates to:
  /// **'Подписка отменена'**
  String get commonUnsubscribeDone;

  /// No description provided for @commonReminderAlready.
  ///
  /// In ru, this message translates to:
  /// **'Напоминание уже создано'**
  String get commonReminderAlready;

  /// No description provided for @commonReminderCreated.
  ///
  /// In ru, this message translates to:
  /// **'Напоминание создано'**
  String get commonReminderCreated;

  /// No description provided for @commonPause.
  ///
  /// In ru, this message translates to:
  /// **'Пауза'**
  String get commonPause;

  /// No description provided for @commonResume.
  ///
  /// In ru, this message translates to:
  /// **'Возобновить'**
  String get commonResume;

  /// No description provided for @commonIncome.
  ///
  /// In ru, this message translates to:
  /// **'Доход'**
  String get commonIncome;

  /// No description provided for @rx_commonExpense.
  ///
  /// In ru, this message translates to:
  /// **'Расход'**
  String get rx_commonExpense;

  /// No description provided for @recurrDeletePayment.
  ///
  /// In ru, this message translates to:
  /// **'Удалить платёж?'**
  String get recurrDeletePayment;

  /// No description provided for @recurrPaymentsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Регулярные платежи'**
  String get recurrPaymentsTitle;

  /// No description provided for @recurrPause.
  ///
  /// In ru, this message translates to:
  /// **'Пауза'**
  String get recurrPause;

  /// No description provided for @recurrResume.
  ///
  /// In ru, this message translates to:
  /// **'Возобновить'**
  String get recurrResume;

  /// No description provided for @commonSubscription.
  ///
  /// In ru, this message translates to:
  /// **'Подписка'**
  String get commonSubscription;

  /// No description provided for @commonPaymentMarkedDone.
  ///
  /// In ru, this message translates to:
  /// **'...'**
  String get commonPaymentMarkedDone;

  /// No description provided for @paymentMarkedDone.
  ///
  /// In ru, this message translates to:
  /// **'...'**
  String get paymentMarkedDone;

  /// No description provided for @postpone1Day.
  ///
  /// In ru, this message translates to:
  /// **'...'**
  String get postpone1Day;

  /// No description provided for @postpone7Days.
  ///
  /// In ru, this message translates to:
  /// **'...'**
  String get postpone7Days;

  /// No description provided for @remindCancelBy.
  ///
  /// In ru, this message translates to:
  /// **'...'**
  String get remindCancelBy;

  /// No description provided for @recurringOverdue.
  ///
  /// In ru, this message translates to:
  /// **'...'**
  String get recurringOverdue;

  /// No description provided for @calTitle.
  ///
  /// In ru, this message translates to:
  /// **'Календарь'**
  String get calTitle;

  /// No description provided for @calPrevMonth.
  ///
  /// In ru, this message translates to:
  /// **'Предыдущий месяц'**
  String get calPrevMonth;

  /// No description provided for @calNextMonth.
  ///
  /// In ru, this message translates to:
  /// **'Следующий месяц'**
  String get calNextMonth;

  /// No description provided for @calMon.
  ///
  /// In ru, this message translates to:
  /// **'пн'**
  String get calMon;

  /// No description provided for @calTue.
  ///
  /// In ru, this message translates to:
  /// **'вт'**
  String get calTue;

  /// No description provided for @calWed.
  ///
  /// In ru, this message translates to:
  /// **'ср'**
  String get calWed;

  /// No description provided for @calThu.
  ///
  /// In ru, this message translates to:
  /// **'чт'**
  String get calThu;

  /// No description provided for @calFri.
  ///
  /// In ru, this message translates to:
  /// **'пт'**
  String get calFri;

  /// No description provided for @calSat.
  ///
  /// In ru, this message translates to:
  /// **'сб'**
  String get calSat;

  /// No description provided for @calSun.
  ///
  /// In ru, this message translates to:
  /// **'вс'**
  String get calSun;

  /// No description provided for @calPlannedIncome.
  ///
  /// In ru, this message translates to:
  /// **'Плановый доход'**
  String get calPlannedIncome;

  /// No description provided for @calTask.
  ///
  /// In ru, this message translates to:
  /// **'Задача'**
  String get calTask;

  /// No description provided for @calGoal.
  ///
  /// In ru, this message translates to:
  /// **'Цель'**
  String get calGoal;

  /// No description provided for @calRecurringPayment.
  ///
  /// In ru, this message translates to:
  /// **'Регулярный платёж'**
  String get calRecurringPayment;

  /// No description provided for @calEvents.
  ///
  /// In ru, this message translates to:
  /// **'События'**
  String get calEvents;

  /// No description provided for @calNoEvents.
  ///
  /// In ru, this message translates to:
  /// **'Нет событий'**
  String get calNoEvents;

  /// No description provided for @insightsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Итоги'**
  String get insightsTitle;

  /// No description provided for @insightsComparePeriod.
  ///
  /// In ru, this message translates to:
  /// **'Сравнение с прошлым периодом'**
  String get insightsComparePeriod;

  /// No description provided for @insightsNoData.
  ///
  /// In ru, this message translates to:
  /// **'За этот период данных нет'**
  String get insightsNoData;

  /// No description provided for @insightsAddOpOrRunFocus.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте операцию или запустите фокус-сессию — '**
  String get insightsAddOpOrRunFocus;

  /// No description provided for @insightsSumsTrendProgress.
  ///
  /// In ru, this message translates to:
  /// **'здесь появятся суммы, динамика и прогресс.'**
  String get insightsSumsTrendProgress;

  /// No description provided for @insightsAddOp.
  ///
  /// In ru, this message translates to:
  /// **'Добавить операцию'**
  String get insightsAddOp;

  /// No description provided for @insightsIncome.
  ///
  /// In ru, this message translates to:
  /// **'Доходы'**
  String get insightsIncome;

  /// No description provided for @insightsExpense.
  ///
  /// In ru, this message translates to:
  /// **'Расходы'**
  String get insightsExpense;

  /// No description provided for @insightsBalance.
  ///
  /// In ru, this message translates to:
  /// **'Остаток'**
  String get insightsBalance;

  /// No description provided for @insightsLast7Days.
  ///
  /// In ru, this message translates to:
  /// **'Последние 7 дней'**
  String get insightsLast7Days;

  /// No description provided for @insightsInProgress.
  ///
  /// In ru, this message translates to:
  /// **'В работе'**
  String get insightsInProgress;

  /// No description provided for @insightsFocus.
  ///
  /// In ru, this message translates to:
  /// **'Фокус'**
  String get insightsFocus;

  /// No description provided for @insightsSessions.
  ///
  /// In ru, this message translates to:
  /// **'Сессии'**
  String get insightsSessions;

  /// No description provided for @insightsStreak.
  ///
  /// In ru, this message translates to:
  /// **'Серия'**
  String get insightsStreak;

  /// No description provided for @insightsFocusDays.
  ///
  /// In ru, this message translates to:
  /// **'дн.'**
  String get insightsFocusDays;

  /// No description provided for @insightsTasksClosed.
  ///
  /// In ru, this message translates to:
  /// **'Задач закрыто'**
  String get insightsTasksClosed;

  /// No description provided for @insightsActive.
  ///
  /// In ru, this message translates to:
  /// **'Активных'**
  String get insightsActive;

  /// No description provided for @insightsWhereMoneyGoes.
  ///
  /// In ru, this message translates to:
  /// **'Куда уходят деньги'**
  String get insightsWhereMoneyGoes;

  /// No description provided for @insightsNoExpensePeriod.
  ///
  /// In ru, this message translates to:
  /// **'Расходов за период не было.'**
  String get insightsNoExpensePeriod;

  /// No description provided for @insightsAddExpense.
  ///
  /// In ru, this message translates to:
  /// **'Добавить расход'**
  String get insightsAddExpense;

  /// No description provided for @insightsTrend.
  ///
  /// In ru, this message translates to:
  /// **'Динамика'**
  String get insightsTrend;

  /// No description provided for @insightsProductivity.
  ///
  /// In ru, this message translates to:
  /// **'Продуктивность'**
  String get insightsProductivity;

  /// No description provided for @insightsTask.
  ///
  /// In ru, this message translates to:
  /// **'задача'**
  String get insightsTask;

  /// No description provided for @insightsTasks2.
  ///
  /// In ru, this message translates to:
  /// **'задачи'**
  String get insightsTasks2;

  /// No description provided for @insightsTasksMany.
  ///
  /// In ru, this message translates to:
  /// **'задач'**
  String get insightsTasksMany;

  /// No description provided for @loansTitle.
  ///
  /// In ru, this message translates to:
  /// **'Кредиты'**
  String get loansTitle;

  /// No description provided for @loansNone.
  ///
  /// In ru, this message translates to:
  /// **'Нет кредитов'**
  String get loansNone;

  /// No description provided for @loansAddDesc.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте кредит или ипотеку'**
  String get loansAddDesc;

  /// No description provided for @loansScheduleCalc.
  ///
  /// In ru, this message translates to:
  /// **'Кредит рассчитает график платежей'**
  String get loansScheduleCalc;

  /// No description provided for @commonCreateLabel.
  ///
  /// In ru, this message translates to:
  /// **'Создать'**
  String get commonCreateLabel;

  /// No description provided for @goalFormNewTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новая цель'**
  String get goalFormNewTitle;

  /// No description provided for @goalFormEditTitle.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать'**
  String get goalFormEditTitle;

  /// No description provided for @goalFormCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get goalFormCancel;

  /// No description provided for @goalFormDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get goalFormDelete;

  /// No description provided for @goalFormDeleteQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить цель?'**
  String get goalFormDeleteQ;

  /// No description provided for @goalFormCannotUndo.
  ///
  /// In ru, this message translates to:
  /// **'Действие нельзя отменить.'**
  String get goalFormCannotUndo;

  /// No description provided for @goalFormSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get goalFormSave;

  /// No description provided for @goalFormNameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название цели'**
  String get goalFormNameLabel;

  /// No description provided for @goalFormTargetAmount.
  ///
  /// In ru, this message translates to:
  /// **'Целевая сумма'**
  String get goalFormTargetAmount;

  /// No description provided for @goalFormAlreadySaved.
  ///
  /// In ru, this message translates to:
  /// **'Уже накоплено'**
  String get goalFormAlreadySaved;

  /// No description provided for @goalFormMonthlyContrib.
  ///
  /// In ru, this message translates to:
  /// **'Ежемесячный взнос'**
  String get goalFormMonthlyContrib;

  /// No description provided for @goalFormTermAccount.
  ///
  /// In ru, this message translates to:
  /// **'Срок и счёт'**
  String get goalFormTermAccount;

  /// No description provided for @goalFormTerm.
  ///
  /// In ru, this message translates to:
  /// **'Срок'**
  String get goalFormTerm;

  /// No description provided for @goalFormNotSpecified.
  ///
  /// In ru, this message translates to:
  /// **'Не указан'**
  String get goalFormNotSpecified;

  /// No description provided for @goalFormAccountLabel.
  ///
  /// In ru, this message translates to:
  /// **'Счёт'**
  String get goalFormAccountLabel;

  /// No description provided for @goalFormNoAccount.
  ///
  /// In ru, this message translates to:
  /// **'Не привязывать'**
  String get goalFormNoAccount;

  /// No description provided for @goalFormAccountUnbound.
  ///
  /// In ru, this message translates to:
  /// **'Счёт (не привязан)'**
  String get goalFormAccountUnbound;

  /// No description provided for @goalFormNote.
  ///
  /// In ru, this message translates to:
  /// **'Заметка'**
  String get goalFormNote;

  /// No description provided for @goalFormTermLabel.
  ///
  /// In ru, this message translates to:
  /// **'Срок цели'**
  String get goalFormTermLabel;

  /// No description provided for @goalFormNameHint.
  ///
  /// In ru, this message translates to:
  /// **'Введите название'**
  String get goalFormNameHint;

  /// No description provided for @goalFormAmountHint.
  ///
  /// In ru, this message translates to:
  /// **'Введите целевую сумму'**
  String get goalFormAmountHint;

  /// No description provided for @accountFormEditTitle.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать счёт'**
  String get accountFormEditTitle;

  /// No description provided for @accountFormNewTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новый счёт'**
  String get accountFormNewTitle;

  /// No description provided for @accountFormRestore.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить'**
  String get accountFormRestore;

  /// No description provided for @accountFormArchive.
  ///
  /// In ru, this message translates to:
  /// **'Архивировать'**
  String get accountFormArchive;

  /// No description provided for @accountFormRestoreQ.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить счёт?'**
  String get accountFormRestoreQ;

  /// No description provided for @accountFormArchiveQ.
  ///
  /// In ru, this message translates to:
  /// **'Архивировать счёт?'**
  String get accountFormArchiveQ;

  /// No description provided for @accountFormWillReturn.
  ///
  /// In ru, this message translates to:
  /// **'Счёт вернётся в списки.'**
  String get accountFormWillReturn;

  /// No description provided for @accountFormWillHide.
  ///
  /// In ru, this message translates to:
  /// **'Он скроется из списков, но останется в истории.'**
  String get accountFormWillHide;

  /// No description provided for @accountFormNameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название счёта'**
  String get accountFormNameLabel;

  /// No description provided for @accountFormTypeLabel.
  ///
  /// In ru, this message translates to:
  /// **'Тип счёта'**
  String get accountFormTypeLabel;

  /// No description provided for @accountTypeCash.
  ///
  /// In ru, this message translates to:
  /// **'Наличные'**
  String get accountTypeCash;

  /// No description provided for @accountTypeCard.
  ///
  /// In ru, this message translates to:
  /// **'Карта'**
  String get accountTypeCard;

  /// No description provided for @accountTypeDeposit.
  ///
  /// In ru, this message translates to:
  /// **'Вклад'**
  String get accountTypeDeposit;

  /// No description provided for @accountTypeSavings.
  ///
  /// In ru, this message translates to:
  /// **'Накоп.'**
  String get accountTypeSavings;

  /// No description provided for @accountFormColor.
  ///
  /// In ru, this message translates to:
  /// **'Цвет'**
  String get accountFormColor;

  /// No description provided for @accountFormIcon.
  ///
  /// In ru, this message translates to:
  /// **'Иконка'**
  String get accountFormIcon;

  /// No description provided for @accountFormBalance.
  ///
  /// In ru, this message translates to:
  /// **'Баланс'**
  String get accountFormBalance;

  /// No description provided for @accountFormCurrency.
  ///
  /// In ru, this message translates to:
  /// **'Валюта'**
  String get accountFormCurrency;

  /// No description provided for @accountFormWhoseLabel.
  ///
  /// In ru, this message translates to:
  /// **'Чей счёт'**
  String get accountFormWhoseLabel;

  /// No description provided for @accountFormPersonalDesc.
  ///
  /// In ru, this message translates to:
  /// **'Личный счёт не попадает в семейный котёл. «Скрытый\" не показывается в семейных отчётах.'**
  String get accountFormPersonalDesc;

  /// No description provided for @accountFormOwner.
  ///
  /// In ru, this message translates to:
  /// **'Владелец'**
  String get accountFormOwner;

  /// No description provided for @accountFormShared.
  ///
  /// In ru, this message translates to:
  /// **'Общий счёт'**
  String get accountFormShared;

  /// No description provided for @accountFormMember.
  ///
  /// In ru, this message translates to:
  /// **'Участник'**
  String get accountFormMember;

  /// No description provided for @accountFormVisibility.
  ///
  /// In ru, this message translates to:
  /// **'Видимость'**
  String get accountFormVisibility;

  /// No description provided for @accountFormNameHint.
  ///
  /// In ru, this message translates to:
  /// **'Введите название'**
  String get accountFormNameHint;

  /// No description provided for @catFormNewTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новая категория'**
  String get catFormNewTitle;

  /// No description provided for @catFormEditTitle.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать'**
  String get catFormEditTitle;

  /// No description provided for @catFormCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get catFormCancel;

  /// No description provided for @catFormRestore.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить'**
  String get catFormRestore;

  /// No description provided for @catFormArchive.
  ///
  /// In ru, this message translates to:
  /// **'Архивировать'**
  String get catFormArchive;

  /// No description provided for @catFormArchiveQ.
  ///
  /// In ru, this message translates to:
  /// **'Архивировать категорию?'**
  String get catFormArchiveQ;

  /// No description provided for @catFormRestoreQ.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить категорию?'**
  String get catFormRestoreQ;

  /// No description provided for @catFormWillHide.
  ///
  /// In ru, this message translates to:
  /// **'Она скроется из списков, но останется в истории.'**
  String get catFormWillHide;

  /// No description provided for @catFormWillShow.
  ///
  /// In ru, this message translates to:
  /// **'Категория снова появится в списках.'**
  String get catFormWillShow;

  /// No description provided for @catFormSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get catFormSave;

  /// No description provided for @catFormNameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название'**
  String get catFormNameLabel;

  /// No description provided for @catTypeExpense.
  ///
  /// In ru, this message translates to:
  /// **'Расход'**
  String get catTypeExpense;

  /// No description provided for @catTypeIncome.
  ///
  /// In ru, this message translates to:
  /// **'Доход'**
  String get catTypeIncome;

  /// No description provided for @catFormColor.
  ///
  /// In ru, this message translates to:
  /// **'Цвет'**
  String get catFormColor;

  /// No description provided for @catFormIcon.
  ///
  /// In ru, this message translates to:
  /// **'Иконка'**
  String get catFormIcon;

  /// No description provided for @catFormNameHint.
  ///
  /// In ru, this message translates to:
  /// **'Введите название'**
  String get catFormNameHint;

  /// No description provided for @debtFormNewTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новый долг'**
  String get debtFormNewTitle;

  /// No description provided for @debtFormEditTitle.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать'**
  String get debtFormEditTitle;

  /// No description provided for @debtFormCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get debtFormCancel;

  /// No description provided for @debtFormSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get debtFormSave;

  /// No description provided for @debtFormNameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название'**
  String get debtFormNameLabel;

  /// No description provided for @debtFormCounterparty.
  ///
  /// In ru, this message translates to:
  /// **'Контрагент'**
  String get debtFormCounterparty;

  /// No description provided for @debtFormDirection.
  ///
  /// In ru, this message translates to:
  /// **'Направление'**
  String get debtFormDirection;

  /// No description provided for @debtIOwe.
  ///
  /// In ru, this message translates to:
  /// **'Я должен'**
  String get debtIOwe;

  /// No description provided for @debtOwedToMe.
  ///
  /// In ru, this message translates to:
  /// **'Мне должны'**
  String get debtOwedToMe;

  /// No description provided for @debtBetweenMembers.
  ///
  /// In ru, this message translates to:
  /// **'Между участниками'**
  String get debtBetweenMembers;

  /// No description provided for @debtFamilyNote.
  ///
  /// In ru, this message translates to:
  /// **'Долг внутри семьи попадёт в сводку «Кто кому должен» и закрывается одним расчётом.'**
  String get debtFamilyNote;

  /// No description provided for @debtWhoOwes.
  ///
  /// In ru, this message translates to:
  /// **'Кто должен'**
  String get debtWhoOwes;

  /// No description provided for @debtToWhom.
  ///
  /// In ru, this message translates to:
  /// **'Кому должен'**
  String get debtToWhom;

  /// No description provided for @debtExternal.
  ///
  /// In ru, this message translates to:
  /// **'Внешний контрагент'**
  String get debtExternal;

  /// No description provided for @debtAmountLabel.
  ///
  /// In ru, this message translates to:
  /// **'Сумма'**
  String get debtAmountLabel;

  /// No description provided for @debtNoteLabel.
  ///
  /// In ru, this message translates to:
  /// **'Заметка'**
  String get debtNoteLabel;

  /// No description provided for @debtTermAccount.
  ///
  /// In ru, this message translates to:
  /// **'Срок и счёт'**
  String get debtTermAccount;

  /// No description provided for @debtTermLabel.
  ///
  /// In ru, this message translates to:
  /// **'Срок'**
  String get debtTermLabel;

  /// No description provided for @debtTermNotSpecified.
  ///
  /// In ru, this message translates to:
  /// **'Не указан'**
  String get debtTermNotSpecified;

  /// No description provided for @debtAccountLabel.
  ///
  /// In ru, this message translates to:
  /// **'Счёт'**
  String get debtAccountLabel;

  /// No description provided for @debtNoAccount.
  ///
  /// In ru, this message translates to:
  /// **'Не привязывать'**
  String get debtNoAccount;

  /// No description provided for @debtAccountUnbound.
  ///
  /// In ru, this message translates to:
  /// **'Счёт (не привязан)'**
  String get debtAccountUnbound;

  /// No description provided for @debtMemberLabel.
  ///
  /// In ru, this message translates to:
  /// **'Участник'**
  String get debtMemberLabel;

  /// No description provided for @debtTermLabel2.
  ///
  /// In ru, this message translates to:
  /// **'Срок долга'**
  String get debtTermLabel2;

  /// No description provided for @debtNameHint.
  ///
  /// In ru, this message translates to:
  /// **'Введите название'**
  String get debtNameHint;

  /// No description provided for @debtAmountHint.
  ///
  /// In ru, this message translates to:
  /// **'Введите сумму'**
  String get debtAmountHint;

  /// No description provided for @memberFormNewTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новый участник'**
  String get memberFormNewTitle;

  /// No description provided for @memberFormEditTitle.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать'**
  String get memberFormEditTitle;

  /// No description provided for @memberFormCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get memberFormCancel;

  /// No description provided for @memberFormDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get memberFormDelete;

  /// No description provided for @memberFormDeleteQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить участника?'**
  String get memberFormDeleteQ;

  /// No description provided for @memberFormCannotUndo.
  ///
  /// In ru, this message translates to:
  /// **'Действие нельзя отменить.'**
  String get memberFormCannotUndo;

  /// No description provided for @memberFormSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get memberFormSave;

  /// No description provided for @memberFormNameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Имя'**
  String get memberFormNameLabel;

  /// No description provided for @memberFormRoleLabel.
  ///
  /// In ru, this message translates to:
  /// **'Роль'**
  String get memberFormRoleLabel;

  /// No description provided for @memberRoleAdult.
  ///
  /// In ru, this message translates to:
  /// **'Взрослый'**
  String get memberRoleAdult;

  /// No description provided for @memberRoleChild.
  ///
  /// In ru, this message translates to:
  /// **'Ребёнок'**
  String get memberRoleChild;

  /// No description provided for @memberFormColor.
  ///
  /// In ru, this message translates to:
  /// **'Цвет'**
  String get memberFormColor;

  /// No description provided for @memberFormNameHint.
  ///
  /// In ru, this message translates to:
  /// **'Введите имя'**
  String get memberFormNameHint;

  /// No description provided for @recurrFormTitle.
  ///
  /// In ru, this message translates to:
  /// **'Регулярные платежи'**
  String get recurrFormTitle;

  /// No description provided for @recurrFormCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get recurrFormCancel;

  /// No description provided for @recurrFormSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get recurrFormSave;

  /// No description provided for @recurrFormKindLabel.
  ///
  /// In ru, this message translates to:
  /// **'Вид'**
  String get recurrFormKindLabel;

  /// No description provided for @recurrFormNameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название'**
  String get recurrFormNameLabel;

  /// No description provided for @recurrFormAmountLabel.
  ///
  /// In ru, this message translates to:
  /// **'Сумма'**
  String get recurrFormAmountLabel;

  /// No description provided for @recurrFormFrequencyLabel.
  ///
  /// In ru, this message translates to:
  /// **'Частота'**
  String get recurrFormFrequencyLabel;

  /// No description provided for @recurrFormAccountCategory.
  ///
  /// In ru, this message translates to:
  /// **'Счёт и категория'**
  String get recurrFormAccountCategory;

  /// No description provided for @recurrFormAccountLabel.
  ///
  /// In ru, this message translates to:
  /// **'Счёт'**
  String get recurrFormAccountLabel;

  /// No description provided for @recurrFormCategoryLabel.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get recurrFormCategoryLabel;

  /// No description provided for @recurrFormSubscription.
  ///
  /// In ru, this message translates to:
  /// **'Подписка'**
  String get recurrFormSubscription;

  /// No description provided for @recurrFormCancelDeadlineNote.
  ///
  /// In ru, this message translates to:
  /// **'Дедлайн отмены считается от даты списания: успейте отменить раньше, иначе спишут сумму.'**
  String get recurrFormCancelDeadlineNote;

  /// No description provided for @recurrFormTrialEnd.
  ///
  /// In ru, this message translates to:
  /// **'Пробный период до'**
  String get recurrFormTrialEnd;

  /// No description provided for @recurrFormNotSpecified.
  ///
  /// In ru, this message translates to:
  /// **'Не указан'**
  String get recurrFormNotSpecified;

  /// No description provided for @recurrFormAutoRenew.
  ///
  /// In ru, this message translates to:
  /// **'Автопродление'**
  String get recurrFormAutoRenew;

  /// No description provided for @recurrFormRemindCancel.
  ///
  /// In ru, this message translates to:
  /// **'Напомнить отменить за N дней'**
  String get recurrFormRemindCancel;

  /// No description provided for @recurrFormRemindExample.
  ///
  /// In ru, this message translates to:
  /// **'Например, 3'**
  String get recurrFormRemindExample;

  /// No description provided for @recurrFormNote.
  ///
  /// In ru, this message translates to:
  /// **'Заметка'**
  String get recurrFormNote;

  /// No description provided for @recurrFormSettings.
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get recurrFormSettings;

  /// No description provided for @recurrFormNextCharge.
  ///
  /// In ru, this message translates to:
  /// **'Следующее списание'**
  String get recurrFormNextCharge;

  /// No description provided for @recurrFormAutoCredit.
  ///
  /// In ru, this message translates to:
  /// **'Автозачисление'**
  String get recurrFormAutoCredit;

  /// No description provided for @recurrFormReminder.
  ///
  /// In ru, this message translates to:
  /// **'Напоминание'**
  String get recurrFormReminder;

  /// No description provided for @recurrFormVerifyPayment.
  ///
  /// In ru, this message translates to:
  /// **'Проверить оплату'**
  String get recurrFormVerifyPayment;

  /// No description provided for @recurrFormVerifyCredit.
  ///
  /// In ru, this message translates to:
  /// **'Проверить зачисление'**
  String get recurrFormVerifyCredit;

  /// No description provided for @recurrFormPaymentEnabled.
  ///
  /// In ru, this message translates to:
  /// **'Оплата включена'**
  String get recurrFormPaymentEnabled;

  /// No description provided for @recurrFormTrialEndLabel.
  ///
  /// In ru, this message translates to:
  /// **'Конец пробного периода'**
  String get recurrFormTrialEndLabel;

  /// No description provided for @recurrFormIncomeKind.
  ///
  /// In ru, this message translates to:
  /// **'Доходный платёж'**
  String get recurrFormIncomeKind;

  /// No description provided for @recurrFormExpenseKind.
  ///
  /// In ru, this message translates to:
  /// **'Расходный платёж'**
  String get recurrFormExpenseKind;

  /// No description provided for @recurrFormAmountHint.
  ///
  /// In ru, this message translates to:
  /// **'Введите сумму'**
  String get recurrFormAmountHint;

  /// No description provided for @budgetsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Бюджеты'**
  String get budgetsTitle;

  /// No description provided for @budgetsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Нет бюджетов'**
  String get budgetsEmpty;

  /// No description provided for @budgetsAddLimitDesc.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте лимит на месяц'**
  String get budgetsAddLimitDesc;

  /// No description provided for @budgetsSetLimitDesc.
  ///
  /// In ru, this message translates to:
  /// **'Установите лимит на месяц.'**
  String get budgetsSetLimitDesc;

  /// No description provided for @budgetsCreate.
  ///
  /// In ru, this message translates to:
  /// **'Создать бюджет'**
  String get budgetsCreate;

  /// No description provided for @budgetsTotal.
  ///
  /// In ru, this message translates to:
  /// **'Общий бюджет'**
  String get budgetsTotal;

  /// No description provided for @budgetsDeleteQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить бюджет?'**
  String get budgetsDeleteQ;

  /// No description provided for @budgetsCannotUndo.
  ///
  /// In ru, this message translates to:
  /// **'Действие нельзя отменить.'**
  String get budgetsCannotUndo;

  /// No description provided for @budgetFormNewTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новый бюджет'**
  String get budgetFormNewTitle;

  /// No description provided for @budgetFormEditTitle.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать'**
  String get budgetFormEditTitle;

  /// No description provided for @budgetFormCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get budgetFormCancel;

  /// No description provided for @budgetFormSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get budgetFormSave;

  /// No description provided for @budgetFormLimitLabel.
  ///
  /// In ru, this message translates to:
  /// **'Лимит'**
  String get budgetFormLimitLabel;

  /// No description provided for @budgetFormPeriodLabel.
  ///
  /// In ru, this message translates to:
  /// **'Период'**
  String get budgetFormPeriodLabel;

  /// No description provided for @budgetFormPeriodMonth.
  ///
  /// In ru, this message translates to:
  /// **'Месяц'**
  String get budgetFormPeriodMonth;

  /// No description provided for @budgetFormPeriodWeek.
  ///
  /// In ru, this message translates to:
  /// **'Неделя'**
  String get budgetFormPeriodWeek;

  /// No description provided for @budgetFormPeriodYear.
  ///
  /// In ru, this message translates to:
  /// **'Год'**
  String get budgetFormPeriodYear;

  /// No description provided for @budgetFormStartLabel.
  ///
  /// In ru, this message translates to:
  /// **'Начало периода'**
  String get budgetFormStartLabel;

  /// No description provided for @budgetFormCarryOver.
  ///
  /// In ru, this message translates to:
  /// **'Переносить остаток'**
  String get budgetFormCarryOver;

  /// No description provided for @budgetFormCarryOverDesc.
  ///
  /// In ru, this message translates to:
  /// **'Неиспользованный лимит переходит в следующий период'**
  String get budgetFormCarryOverDesc;

  /// No description provided for @budgetFormCategoryLabel.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get budgetFormCategoryLabel;

  /// No description provided for @budgetFormNoCategoryDesc.
  ///
  /// In ru, this message translates to:
  /// **'Без категории бюджет считается по всем расходам.'**
  String get budgetFormNoCategoryDesc;

  /// No description provided for @quickEntryTitle.
  ///
  /// In ru, this message translates to:
  /// **'Быстрый ввод'**
  String get quickEntryTitle;

  /// No description provided for @quickEntryAmountError.
  ///
  /// In ru, this message translates to:
  /// **'Введите сумму больше нуля'**
  String get quickEntryAmountError;

  /// No description provided for @quickEntryAddAccount.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте счёт'**
  String get quickEntryAddAccount;

  /// No description provided for @quickEntryRecentPairs.
  ///
  /// In ru, this message translates to:
  /// **'Недавние пары'**
  String get quickEntryRecentPairs;

  /// No description provided for @quickEntryAccountLabel.
  ///
  /// In ru, this message translates to:
  /// **'Счёт'**
  String get quickEntryAccountLabel;

  /// No description provided for @quickEntryNoAccountDesc.
  ///
  /// In ru, this message translates to:
  /// **'Сначала добавьте счёт в разделе «Финансы».'**
  String get quickEntryNoAccountDesc;

  /// No description provided for @quickEntryCategoryLabel.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get quickEntryCategoryLabel;

  /// No description provided for @quickEntryNoCategory.
  ///
  /// In ru, this message translates to:
  /// **'Без категории'**
  String get quickEntryNoCategory;

  /// No description provided for @quickEntrySavedUndo.
  ///
  /// In ru, this message translates to:
  /// **'Сохранено · отменить в течение 5 секунд'**
  String get quickEntrySavedUndo;

  /// No description provided for @quickEntryUndo.
  ///
  /// In ru, this message translates to:
  /// **'Отменить'**
  String get quickEntryUndo;

  /// No description provided for @quickEntryNext.
  ///
  /// In ru, this message translates to:
  /// **'Далее'**
  String get quickEntryNext;

  /// No description provided for @quickEntrySave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get quickEntrySave;

  /// No description provided for @debtsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Долги'**
  String get debtsTitle;

  /// No description provided for @debtsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Нет долгов'**
  String get debtsEmpty;

  /// No description provided for @debtsAddDesc.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте «я должен» или «мне должны»'**
  String get debtsAddDesc;

  /// No description provided for @debtsPartialNote.
  ///
  /// In ru, this message translates to:
  /// **'Долг учитывает частичные погашения'**
  String get debtsPartialNote;

  /// No description provided for @debtsCreate.
  ///
  /// In ru, this message translates to:
  /// **'Создать'**
  String get debtsCreate;

  /// No description provided for @debtsMember.
  ///
  /// In ru, this message translates to:
  /// **'Участник'**
  String get debtsMember;

  /// No description provided for @debtsWhoOwesWhom.
  ///
  /// In ru, this message translates to:
  /// **'Кто кому должен'**
  String get debtsWhoOwesWhom;

  /// No description provided for @debtsAllSettled.
  ///
  /// In ru, this message translates to:
  /// **'Все внутренние расчёты закрыты.'**
  String get debtsAllSettled;

  /// No description provided for @debtsTransfersNeeded.
  ///
  /// In ru, this message translates to:
  /// **'Достаточно \${count} переводов на \${sum}.'**
  String debtsTransfersNeeded(Object count, Object sum);

  /// No description provided for @debtsTransferSingle.
  ///
  /// In ru, this message translates to:
  /// **'перевод'**
  String get debtsTransferSingle;

  /// No description provided for @debtsTransferFew.
  ///
  /// In ru, this message translates to:
  /// **'перевода'**
  String get debtsTransferFew;

  /// No description provided for @debtsTransferMany.
  ///
  /// In ru, this message translates to:
  /// **'переводов'**
  String get debtsTransferMany;

  /// No description provided for @debtsEachCloses.
  ///
  /// In ru, this message translates to:
  /// **'— каждый закрывает разницу целиком.'**
  String get debtsEachCloses;

  /// No description provided for @debtsSettled.
  ///
  /// In ru, this message translates to:
  /// **'Расчёты закрыты'**
  String get debtsSettled;

  /// No description provided for @debtsTransferCloses.
  ///
  /// In ru, this message translates to:
  /// **'Перевод закрывает разницу'**
  String get debtsTransferCloses;

  /// No description provided for @loanDetailDeleteQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить кредит?'**
  String get loanDetailDeleteQ;

  /// No description provided for @loanDetailCannotUndo.
  ///
  /// In ru, this message translates to:
  /// **'Действие нельзя отменить.'**
  String get loanDetailCannotUndo;

  /// No description provided for @loanDetailDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get loanDetailDelete;

  /// No description provided for @loanDetailAmount.
  ///
  /// In ru, this message translates to:
  /// **'Сумма кредита'**
  String get loanDetailAmount;

  /// No description provided for @loanDetailRemaining.
  ///
  /// In ru, this message translates to:
  /// **'Остаток'**
  String get loanDetailRemaining;

  /// No description provided for @loanDetailRate.
  ///
  /// In ru, this message translates to:
  /// **'Ставка'**
  String get loanDetailRate;

  /// No description provided for @loanDetailTerm.
  ///
  /// In ru, this message translates to:
  /// **'Срок'**
  String get loanDetailTerm;

  /// No description provided for @loanDetailMonths.
  ///
  /// In ru, this message translates to:
  /// **'\${months} мес.'**
  String loanDetailMonths(Object months);

  /// No description provided for @loanDetailType.
  ///
  /// In ru, this message translates to:
  /// **'Тип'**
  String get loanDetailType;

  /// No description provided for @loanDetailAnnuity.
  ///
  /// In ru, this message translates to:
  /// **'Аннуитет'**
  String get loanDetailAnnuity;

  /// No description provided for @loanDetailDifferential.
  ///
  /// In ru, this message translates to:
  /// **'Дифференцированный'**
  String get loanDetailDifferential;

  /// No description provided for @loanDetailOverpayment.
  ///
  /// In ru, this message translates to:
  /// **'Переплата (план)'**
  String get loanDetailOverpayment;

  /// No description provided for @loanDetailMarkPayment.
  ///
  /// In ru, this message translates to:
  /// **'Отметить платёж'**
  String get loanDetailMarkPayment;

  /// No description provided for @loanDetailEarlyRepay.
  ///
  /// In ru, this message translates to:
  /// **'Досрочное погашение'**
  String get loanDetailEarlyRepay;

  /// No description provided for @loanDetailSchedule.
  ///
  /// In ru, this message translates to:
  /// **'График'**
  String get loanDetailSchedule;

  /// No description provided for @loanFormNewTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новый кредит'**
  String get loanFormNewTitle;

  /// No description provided for @loanFormEditTitle.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать'**
  String get loanFormEditTitle;

  /// No description provided for @loanFormCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get loanFormCancel;

  /// No description provided for @loanFormSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get loanFormSave;

  /// No description provided for @loanFormNameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название кредита'**
  String get loanFormNameLabel;

  /// No description provided for @loanFormPaymentType.
  ///
  /// In ru, this message translates to:
  /// **'Тип платежа'**
  String get loanFormPaymentType;

  /// No description provided for @loanFormAnnuity.
  ///
  /// In ru, this message translates to:
  /// **'Аннуитет'**
  String get loanFormAnnuity;

  /// No description provided for @loanFormDifferential.
  ///
  /// In ru, this message translates to:
  /// **'Дифф.'**
  String get loanFormDifferential;

  /// No description provided for @loanFormAmountLabel.
  ///
  /// In ru, this message translates to:
  /// **'Сумма кредита'**
  String get loanFormAmountLabel;

  /// No description provided for @loanFormRateLabel.
  ///
  /// In ru, this message translates to:
  /// **'Ставка % годовых'**
  String get loanFormRateLabel;

  /// No description provided for @loanFormTermLabel.
  ///
  /// In ru, this message translates to:
  /// **'Срок (мес.)'**
  String get loanFormTermLabel;

  /// No description provided for @loanFormConditions.
  ///
  /// In ru, this message translates to:
  /// **'Условия'**
  String get loanFormConditions;

  /// No description provided for @loanFormStartLabel.
  ///
  /// In ru, this message translates to:
  /// **'Начало'**
  String get loanFormStartLabel;

  /// No description provided for @loanFormAccountLabel.
  ///
  /// In ru, this message translates to:
  /// **'Счёт'**
  String get loanFormAccountLabel;

  /// No description provided for @loanFormNoAccount.
  ///
  /// In ru, this message translates to:
  /// **'Не привязывать'**
  String get loanFormNoAccount;

  /// No description provided for @listsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Списки'**
  String get listsTitle;

  /// No description provided for @listsCreateList.
  ///
  /// In ru, this message translates to:
  /// **'Создать список'**
  String get listsCreateList;

  /// No description provided for @listsNameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название списка'**
  String get listsNameLabel;

  /// No description provided for @listsCreateBtn.
  ///
  /// In ru, this message translates to:
  /// **'Создать'**
  String get listsCreateBtn;

  /// No description provided for @listsEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Списков пока нет'**
  String get listsEmpty;

  /// No description provided for @listsEmptyDesc.
  ///
  /// In ru, this message translates to:
  /// **'Продукты, сборы в поездку, «хочу купить» — всё в одном месте.'**
  String get listsEmptyDesc;

  /// No description provided for @listsEmptyAction.
  ///
  /// In ru, this message translates to:
  /// **'Отмеченные покупки можно превратить в одну операцию.'**
  String get listsEmptyAction;

  /// No description provided for @listsArchiveEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Архив пуст'**
  String get listsArchiveEmpty;

  /// No description provided for @listsArchiveEmptyDesc.
  ///
  /// In ru, this message translates to:
  /// **'Архивных списков нет.'**
  String get listsArchiveEmptyDesc;

  /// No description provided for @listsToActive.
  ///
  /// In ru, this message translates to:
  /// **'К активным'**
  String get listsToActive;

  /// No description provided for @listsArchive.
  ///
  /// In ru, this message translates to:
  /// **'Архив'**
  String get listsArchive;

  /// No description provided for @listsMyLists.
  ///
  /// In ru, this message translates to:
  /// **'Мои списки'**
  String get listsMyLists;

  /// No description provided for @listsHideArchive.
  ///
  /// In ru, this message translates to:
  /// **'Скрыть архив'**
  String get listsHideArchive;

  /// No description provided for @listsShowArchive.
  ///
  /// In ru, this message translates to:
  /// **'Показать архив ({count})'**
  String listsShowArchive(Object count);

  /// No description provided for @listDetailQty.
  ///
  /// In ru, this message translates to:
  /// **'Количество'**
  String get listDetailQty;

  /// No description provided for @listDetailRename.
  ///
  /// In ru, this message translates to:
  /// **'Переименовать'**
  String get listDetailRename;

  /// No description provided for @listDetailDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get listDetailDelete;

  /// No description provided for @listDetailPrice.
  ///
  /// In ru, this message translates to:
  /// **'Цена'**
  String get listDetailPrice;

  /// No description provided for @listDetailPriceRub.
  ///
  /// In ru, this message translates to:
  /// **'Цена, ₽'**
  String get listDetailPriceRub;

  /// No description provided for @listDetailUnitExample.
  ///
  /// In ru, this message translates to:
  /// **'2 шт, 1 кг'**
  String get listDetailUnitExample;

  /// No description provided for @listDetailNameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название'**
  String get listDetailNameLabel;

  /// No description provided for @listDetailNoAccounts.
  ///
  /// In ru, this message translates to:
  /// **'Нет счетов'**
  String get listDetailNoAccounts;

  /// No description provided for @listDetailNoAccountsDesc.
  ///
  /// In ru, this message translates to:
  /// **'Сначала добавьте счёт, с которого оплачена покупка.'**
  String get listDetailNoAccountsDesc;

  /// No description provided for @listDetailNoAmount.
  ///
  /// In ru, this message translates to:
  /// **'Нет суммы'**
  String get listDetailNoAmount;

  /// No description provided for @listDetailNoAmountDesc.
  ///
  /// In ru, this message translates to:
  /// **'У отмеченных позиций не указана цена.'**
  String get listDetailNoAmountDesc;

  /// No description provided for @listDetailCharge.
  ///
  /// In ru, this message translates to:
  /// **'Списать {amount} со счёта'**
  String listDetailCharge(Object amount);

  /// No description provided for @listDetailCategory.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get listDetailCategory;

  /// No description provided for @listDetailDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get listDetailDone;

  /// No description provided for @listDetailExpenseCreated.
  ///
  /// In ru, this message translates to:
  /// **'Создан расход на {amount}.'**
  String listDetailExpenseCreated(Object amount);

  /// No description provided for @listDetailList.
  ///
  /// In ru, this message translates to:
  /// **'Список'**
  String get listDetailList;

  /// No description provided for @listDetailListDeleted.
  ///
  /// In ru, this message translates to:
  /// **'Список удалён'**
  String get listDetailListDeleted;

  /// No description provided for @listDetailAddItem.
  ///
  /// In ru, this message translates to:
  /// **'Добавить позицию'**
  String get listDetailAddItem;

  /// No description provided for @listDetailEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Список пуст'**
  String get listDetailEmpty;

  /// No description provided for @templatesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Шаблоны'**
  String get templatesTitle;

  /// No description provided for @templatesDesc.
  ///
  /// In ru, this message translates to:
  /// **'Шаблон создаёт задачи, привычки, списки и бюджеты. Его можно применить повторно — дубли не появятся.'**
  String get templatesDesc;

  /// No description provided for @templatesWillCreate.
  ///
  /// In ru, this message translates to:
  /// **'Создастся {count} элементов.'**
  String templatesWillCreate(Object count);

  /// No description provided for @templatesNoDuplicates.
  ///
  /// In ru, this message translates to:
  /// **'Повторное применение ничего не задублирует.'**
  String get templatesNoDuplicates;

  /// No description provided for @templatesApply.
  ///
  /// In ru, this message translates to:
  /// **'Применить'**
  String get templatesApply;

  /// No description provided for @templatesAlreadyApplied.
  ///
  /// In ru, this message translates to:
  /// **'Уже применено'**
  String get templatesAlreadyApplied;

  /// No description provided for @templatesDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get templatesDone;

  /// No description provided for @templatesAllExist.
  ///
  /// In ru, this message translates to:
  /// **'Все элементы этого шаблона уже есть.'**
  String get templatesAllExist;

  /// No description provided for @templatesCreated.
  ///
  /// In ru, this message translates to:
  /// **'Создано {created} из {total}.'**
  String templatesCreated(Object created, Object total);

  /// No description provided for @templatesCancelQ.
  ///
  /// In ru, this message translates to:
  /// **'Отменить применение?'**
  String get templatesCancelQ;

  /// No description provided for @templatesCancelDesc.
  ///
  /// In ru, this message translates to:
  /// **'Будут удалены только элементы, созданные этим шаблоном.'**
  String get templatesCancelDesc;

  /// No description provided for @templatesCancelBtn.
  ///
  /// In ru, this message translates to:
  /// **'Отменить'**
  String get templatesCancelBtn;

  /// No description provided for @templatesUndoLast.
  ///
  /// In ru, this message translates to:
  /// **'Отменить последний шаблон'**
  String get templatesUndoLast;

  /// No description provided for @requestsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Запросы'**
  String get requestsTitle;

  /// No description provided for @requestsCreate.
  ///
  /// In ru, this message translates to:
  /// **'Создать запрос'**
  String get requestsCreate;

  /// No description provided for @requestsApproveTitle.
  ///
  /// In ru, this message translates to:
  /// **'Одобрить запрос'**
  String get requestsApproveTitle;

  /// No description provided for @requestsApprove.
  ///
  /// In ru, this message translates to:
  /// **'Одобрить'**
  String get requestsApprove;

  /// No description provided for @requestsRejectTitle.
  ///
  /// In ru, this message translates to:
  /// **'Отклонить запрос'**
  String get requestsRejectTitle;

  /// No description provided for @requestsReject.
  ///
  /// In ru, this message translates to:
  /// **'Отклонить'**
  String get requestsReject;

  /// No description provided for @requestsCancelTitle.
  ///
  /// In ru, this message translates to:
  /// **'Отменить запрос'**
  String get requestsCancelTitle;

  /// No description provided for @requestsCancelBtn.
  ///
  /// In ru, this message translates to:
  /// **'Отменить'**
  String get requestsCancelBtn;

  /// No description provided for @requestsPending.
  ///
  /// In ru, this message translates to:
  /// **'Ожидает'**
  String get requestsPending;

  /// No description provided for @requestsDecided.
  ///
  /// In ru, this message translates to:
  /// **'Решённые'**
  String get requestsDecided;

  /// No description provided for @requestsNoPending.
  ///
  /// In ru, this message translates to:
  /// **'Ожиданий нет'**
  String get requestsNoPending;

  /// No description provided for @requestsNoPendingDesc.
  ///
  /// In ru, this message translates to:
  /// **'Все запросы решены или ещё не было обращений.'**
  String get requestsNoPendingDesc;

  /// No description provided for @requestsChildCanAsk.
  ///
  /// In ru, this message translates to:
  /// **'Ребёнок может запросить покупку на главной.'**
  String get requestsChildCanAsk;

  /// No description provided for @requestsNoDecided.
  ///
  /// In ru, this message translates to:
  /// **'Решённых запросов пока нет'**
  String get requestsNoDecided;

  /// No description provided for @autoSyncTitle.
  ///
  /// In ru, this message translates to:
  /// **'Авто-синхронизация'**
  String get autoSyncTitle;

  /// No description provided for @autoSyncGeneral.
  ///
  /// In ru, this message translates to:
  /// **'Общее'**
  String get autoSyncGeneral;

  /// No description provided for @autoSyncBackground.
  ///
  /// In ru, this message translates to:
  /// **'Передавать изменения в фоне'**
  String get autoSyncBackground;

  /// No description provided for @autoSyncWifiOnly.
  ///
  /// In ru, this message translates to:
  /// **'Только Wi-Fi'**
  String get autoSyncWifiOnly;

  /// No description provided for @autoSyncNoMobile.
  ///
  /// In ru, this message translates to:
  /// **'Не передавать через мобильную сеть'**
  String get autoSyncNoMobile;

  /// No description provided for @autoSyncInterval.
  ///
  /// In ru, this message translates to:
  /// **'Интервал'**
  String get autoSyncInterval;

  /// No description provided for @autoSyncEvery.
  ///
  /// In ru, this message translates to:
  /// **'Каждые {minutes} минут'**
  String autoSyncEvery(Object minutes);

  /// No description provided for @autoSyncTransports.
  ///
  /// In ru, this message translates to:
  /// **'Транспорты'**
  String get autoSyncTransports;

  /// No description provided for @autoSyncBle.
  ///
  /// In ru, this message translates to:
  /// **'BLE GATT (рядом)'**
  String get autoSyncBle;

  /// No description provided for @autoSyncBleNotConnected.
  ///
  /// In ru, this message translates to:
  /// **'Пока не подключено'**
  String get autoSyncBleNotConnected;

  /// No description provided for @autoSyncFile.
  ///
  /// In ru, this message translates to:
  /// **'Файл'**
  String get autoSyncFile;

  /// No description provided for @autoSyncManual.
  ///
  /// In ru, this message translates to:
  /// **'Ручной экспорт/импорт'**
  String get autoSyncManual;

  /// No description provided for @autoSyncTest.
  ///
  /// In ru, this message translates to:
  /// **'Тест'**
  String get autoSyncTest;

  /// No description provided for @autoSyncSuccess.
  ///
  /// In ru, this message translates to:
  /// **'Успешно'**
  String get autoSyncSuccess;

  /// No description provided for @autoSyncSkipped.
  ///
  /// In ru, this message translates to:
  /// **'Пропущено'**
  String get autoSyncSkipped;

  /// No description provided for @autoSyncError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка'**
  String get autoSyncError;

  /// No description provided for @autoSyncSyncNow.
  ///
  /// In ru, this message translates to:
  /// **'Синхронизировать сейчас'**
  String get autoSyncSyncNow;

  /// No description provided for @autoSyncPriorityNote.
  ///
  /// In ru, this message translates to:
  /// **'Транспорты пробуются по приоритету: LAN → Bluetooth → Yandex.Disk → Файл'**
  String get autoSyncPriorityNote;

  /// No description provided for @shTitle.
  ///
  /// In ru, this message translates to:
  /// **'Настройки'**
  String get shTitle;

  /// No description provided for @shWork.
  ///
  /// In ru, this message translates to:
  /// **'Работа'**
  String get shWork;

  /// No description provided for @shSearch.
  ///
  /// In ru, this message translates to:
  /// **'Поиск'**
  String get shSearch;

  /// No description provided for @shSearchDesc.
  ///
  /// In ru, this message translates to:
  /// **'Задачи, операции и цели'**
  String get shSearchDesc;

  /// No description provided for @shFocusTimer.
  ///
  /// In ru, this message translates to:
  /// **'Фокус-таймер'**
  String get shFocusTimer;

  /// No description provided for @shFocusTimerDesc.
  ///
  /// In ru, this message translates to:
  /// **'Таймер и задачи на сегодня'**
  String get shFocusTimerDesc;

  /// No description provided for @shMissedReminders.
  ///
  /// In ru, this message translates to:
  /// **'Пропущенные напоминания'**
  String get shMissedReminders;

  /// No description provided for @shMissedRemindersDesc.
  ///
  /// In ru, this message translates to:
  /// **'Перенести или отклонить'**
  String get shMissedRemindersDesc;

  /// No description provided for @shHistory.
  ///
  /// In ru, this message translates to:
  /// **'История'**
  String get shHistory;

  /// No description provided for @shHistoryDesc.
  ///
  /// In ru, this message translates to:
  /// **'Сессии по дням'**
  String get shHistoryDesc;

  /// No description provided for @shLists.
  ///
  /// In ru, this message translates to:
  /// **'Списки'**
  String get shLists;

  /// No description provided for @shListsDesc.
  ///
  /// In ru, this message translates to:
  /// **'Продукты, сборы, «хочу купить»'**
  String get shListsDesc;

  /// No description provided for @shTemplates.
  ///
  /// In ru, this message translates to:
  /// **'Шаблоны'**
  String get shTemplates;

  /// No description provided for @shTemplatesDesc.
  ///
  /// In ru, this message translates to:
  /// **'Готовые наборы дел, привычек и бюджетов'**
  String get shTemplatesDesc;

  /// No description provided for @shManagement.
  ///
  /// In ru, this message translates to:
  /// **'Управление'**
  String get shManagement;

  /// No description provided for @shManagementDesc.
  ///
  /// In ru, this message translates to:
  /// **'Проекты, теги, привычки'**
  String get shManagementDesc;

  /// No description provided for @shFinance.
  ///
  /// In ru, this message translates to:
  /// **'Финансы'**
  String get shFinance;

  /// No description provided for @shRequests.
  ///
  /// In ru, this message translates to:
  /// **'Запросы'**
  String get shRequests;

  /// No description provided for @shRequestsDesc.
  ///
  /// In ru, this message translates to:
  /// **'«Можно купить?» — одобрение трат'**
  String get shRequestsDesc;

  /// No description provided for @shMonthlySummary.
  ///
  /// In ru, this message translates to:
  /// **'Итоги месяца'**
  String get shMonthlySummary;

  /// No description provided for @shMonthlySummaryDesc.
  ///
  /// In ru, this message translates to:
  /// **'Закрытие месяца и рекомендации'**
  String get shMonthlySummaryDesc;

  /// No description provided for @shRecurring.
  ///
  /// In ru, this message translates to:
  /// **'Регулярные платежи'**
  String get shRecurring;

  /// No description provided for @shRecurringDesc.
  ///
  /// In ru, this message translates to:
  /// **'Подписки, автоплатежи и регулярные доходы'**
  String get shRecurringDesc;

  /// No description provided for @shApp.
  ///
  /// In ru, this message translates to:
  /// **'Приложение'**
  String get shApp;

  /// No description provided for @shPrivacyNote.
  ///
  /// In ru, this message translates to:
  /// **'Данные хранятся на устройстве. Резервная копия и синхронизация настраиваются в разделе «Настройки».'**
  String get shPrivacyNote;

  /// No description provided for @shSettingsDesc.
  ///
  /// In ru, this message translates to:
  /// **'Тема, блокировка, бэкап, синхронизация'**
  String get shSettingsDesc;

  /// No description provided for @shLicense.
  ///
  /// In ru, this message translates to:
  /// **'Лицензия'**
  String get shLicense;

  /// No description provided for @shLicenseActive.
  ///
  /// In ru, this message translates to:
  /// **'активен'**
  String get shLicenseActive;

  /// No description provided for @shAbout.
  ///
  /// In ru, this message translates to:
  /// **'О MeAxis'**
  String get shAbout;

  /// No description provided for @shDocs.
  ///
  /// In ru, this message translates to:
  /// **'Документы'**
  String get shDocs;

  /// No description provided for @shPrivacyPolicy.
  ///
  /// In ru, this message translates to:
  /// **'Политика и соглашение'**
  String get shPrivacyPolicy;

  /// No description provided for @shLocalFirst.
  ///
  /// In ru, this message translates to:
  /// **'Local-first · данные на устройстве'**
  String get shLocalFirst;

  /// No description provided for @shVersion.
  ///
  /// In ru, this message translates to:
  /// **'Версия {version} ({build}) · local-first'**
  String shVersion(Object build, Object version);

  /// No description provided for @shPremiumActive.
  ///
  /// In ru, this message translates to:
  /// **'Premium активен'**
  String get shPremiumActive;

  /// No description provided for @shExpired.
  ///
  /// In ru, this message translates to:
  /// **'Срок действия истёк'**
  String get shExpired;

  /// No description provided for @shActivationRequired.
  ///
  /// In ru, this message translates to:
  /// **'Требуется активация'**
  String get shActivationRequired;

  /// No description provided for @shTrialLeft.
  ///
  /// In ru, this message translates to:
  /// **'Пробный период · осталось {days} дн.'**
  String shTrialLeft(Object days);

  /// No description provided for @shAboutBody.
  ///
  /// In ru, this message translates to:
  /// **'Единое приложение для задач, времени и денег.\n\nЛокальные данные, без рекламы. Демо-период — 30 дней, дальше — Premium по лицензии.'**
  String get shAboutBody;

  /// No description provided for @shTagline.
  ///
  /// In ru, this message translates to:
  /// **'Задачи, время и деньги в одном месте'**
  String get shTagline;

  /// No description provided for @shDemo.
  ///
  /// In ru, this message translates to:
  /// **'Демо · {days} дн.'**
  String shDemo(Object days);

  /// No description provided for @shActivate.
  ///
  /// In ru, this message translates to:
  /// **'Активировать'**
  String get shActivate;

  /// No description provided for @ugNewGoal.
  ///
  /// In ru, this message translates to:
  /// **'Новая цель'**
  String get ugNewGoal;

  /// No description provided for @ugEditGoal.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать цель'**
  String get ugEditGoal;

  /// No description provided for @ugNameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название'**
  String get ugNameLabel;

  /// No description provided for @ugTargetAmount.
  ///
  /// In ru, this message translates to:
  /// **'Целевая сумма (0 — без суммы)'**
  String get ugTargetAmount;

  /// No description provided for @ugCurrentAmount.
  ///
  /// In ru, this message translates to:
  /// **'Текущая сумма'**
  String get ugCurrentAmount;

  /// No description provided for @ugTaskCountTarget.
  ///
  /// In ru, this message translates to:
  /// **'Цель по числу задач'**
  String get ugTaskCountTarget;

  /// No description provided for @ugNote.
  ///
  /// In ru, this message translates to:
  /// **'Заметка'**
  String get ugNote;

  /// No description provided for @ugCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get ugCancel;

  /// No description provided for @ugSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get ugSave;

  /// No description provided for @ugDeleteQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить цель?'**
  String get ugDeleteQ;

  /// No description provided for @ugCannotUndo.
  ///
  /// In ru, this message translates to:
  /// **'Действие нельзя отменить.'**
  String get ugCannotUndo;

  /// No description provided for @ugDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get ugDelete;

  /// No description provided for @ugGoalsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Цели MeAxis'**
  String get ugGoalsTitle;

  /// No description provided for @ugNoGoals.
  ///
  /// In ru, this message translates to:
  /// **'Нет целей'**
  String get ugNoGoals;

  /// No description provided for @ugCreateFirst.
  ///
  /// In ru, this message translates to:
  /// **'Создайте первую объединённую цель'**
  String get ugCreateFirst;

  /// No description provided for @ugCreateGoal.
  ///
  /// In ru, this message translates to:
  /// **'Создать цель'**
  String get ugCreateGoal;

  /// No description provided for @usSearch.
  ///
  /// In ru, this message translates to:
  /// **'Поиск'**
  String get usSearch;

  /// No description provided for @usHint.
  ///
  /// In ru, this message translates to:
  /// **'Задачи, операции, цели…'**
  String get usHint;

  /// No description provided for @usEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Ищите по всему приложению'**
  String get usEmptyTitle;

  /// No description provided for @usEmptyDesc.
  ///
  /// In ru, this message translates to:
  /// **'Задачи и их описания, заметки к операциям и цели — в одном месте.'**
  String get usEmptyDesc;

  /// No description provided for @usNothingFound.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не найдено'**
  String get usNothingFound;

  /// No description provided for @usTryOther.
  ///
  /// In ru, this message translates to:
  /// **'Попробуйте другой запрос.'**
  String get usTryOther;

  /// No description provided for @usTasks.
  ///
  /// In ru, this message translates to:
  /// **'Задачи'**
  String get usTasks;

  /// No description provided for @usTask.
  ///
  /// In ru, this message translates to:
  /// **'Задача'**
  String get usTask;

  /// No description provided for @usOperations.
  ///
  /// In ru, this message translates to:
  /// **'Операции'**
  String get usOperations;

  /// No description provided for @usIncome.
  ///
  /// In ru, this message translates to:
  /// **'Доход'**
  String get usIncome;

  /// No description provided for @usExpense.
  ///
  /// In ru, this message translates to:
  /// **'Расход'**
  String get usExpense;

  /// No description provided for @usGoals.
  ///
  /// In ru, this message translates to:
  /// **'Цели'**
  String get usGoals;

  /// No description provided for @usGoal.
  ///
  /// In ru, this message translates to:
  /// **'Цель'**
  String get usGoal;

  /// No description provided for @mdNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Участник не найден'**
  String get mdNotFound;

  /// No description provided for @mdChild.
  ///
  /// In ru, this message translates to:
  /// **'Ребёнок'**
  String get mdChild;

  /// No description provided for @mdAdult.
  ///
  /// In ru, this message translates to:
  /// **'Взрослый'**
  String get mdAdult;

  /// No description provided for @mdThisIsMe.
  ///
  /// In ru, this message translates to:
  /// **'Это я'**
  String get mdThisIsMe;

  /// No description provided for @mdSpentThisMonth.
  ///
  /// In ru, this message translates to:
  /// **'Потрачено в этом месяце'**
  String get mdSpentThisMonth;

  /// No description provided for @mdPersonalAccounts.
  ///
  /// In ru, this message translates to:
  /// **'Личные счета'**
  String get mdPersonalAccounts;

  /// No description provided for @mdOpenTasks.
  ///
  /// In ru, this message translates to:
  /// **'Открытые задачи ({count})'**
  String mdOpenTasks(Object count);

  /// No description provided for @mdNoTasks.
  ///
  /// In ru, this message translates to:
  /// **'Задач нет'**
  String get mdNoTasks;

  /// No description provided for @mdRecentOps.
  ///
  /// In ru, this message translates to:
  /// **'Последние операции'**
  String get mdRecentOps;

  /// No description provided for @mdNoOps.
  ///
  /// In ru, this message translates to:
  /// **'Операций нет'**
  String get mdNoOps;

  /// No description provided for @mdOperation.
  ///
  /// In ru, this message translates to:
  /// **'Операция'**
  String get mdOperation;

  /// No description provided for @mdPocketMoney.
  ///
  /// In ru, this message translates to:
  /// **'Карманные'**
  String get mdPocketMoney;

  /// No description provided for @mdSetLimitDesc.
  ///
  /// In ru, this message translates to:
  /// **'Задайте лимит — он будет считать личные траты за месяц.'**
  String get mdSetLimitDesc;

  /// No description provided for @mdLeftOf.
  ///
  /// In ru, this message translates to:
  /// **'Осталось {left} из {limit}.'**
  String mdLeftOf(Object left, Object limit);

  /// No description provided for @mdOverspent.
  ///
  /// In ru, this message translates to:
  /// **'Перерасход {amount}.'**
  String mdOverspent(Object amount);

  /// No description provided for @mdMonthlyLimit.
  ///
  /// In ru, this message translates to:
  /// **'Лимит на месяц'**
  String get mdMonthlyLimit;

  /// No description provided for @mdNotSet.
  ///
  /// In ru, this message translates to:
  /// **'Не задан'**
  String get mdNotSet;

  /// No description provided for @mdAccrue.
  ///
  /// In ru, this message translates to:
  /// **'Начислить'**
  String get mdAccrue;

  /// No description provided for @mdAccrueDesc.
  ///
  /// In ru, this message translates to:
  /// **'Доход на счёт участника'**
  String get mdAccrueDesc;

  /// No description provided for @mdAmount.
  ///
  /// In ru, this message translates to:
  /// **'Сумма'**
  String get mdAmount;

  /// No description provided for @mdCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get mdCancel;

  /// No description provided for @mdOk.
  ///
  /// In ru, this message translates to:
  /// **'ОК'**
  String get mdOk;

  /// No description provided for @mdPocketForMonth.
  ///
  /// In ru, this message translates to:
  /// **'Карманные на месяц'**
  String get mdPocketForMonth;

  /// No description provided for @mdAccrueTo.
  ///
  /// In ru, this message translates to:
  /// **'Начислить {name}'**
  String mdAccrueTo(Object name);

  /// No description provided for @mdNoAccount.
  ///
  /// In ru, this message translates to:
  /// **'Нет счёта'**
  String get mdNoAccount;

  /// No description provided for @mdCreateAccountFirst.
  ///
  /// In ru, this message translates to:
  /// **'Сначала создайте счёт, чтобы записать начисление.'**
  String get mdCreateAccountFirst;

  /// No description provided for @mdPocketTitle.
  ///
  /// In ru, this message translates to:
  /// **'Карманные: {name}'**
  String mdPocketTitle(Object name);

  /// No description provided for @tfNewTitle.
  ///
  /// In ru, this message translates to:
  /// **'Новая операция'**
  String get tfNewTitle;

  /// No description provided for @tfEditTitle.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать'**
  String get tfEditTitle;

  /// No description provided for @tfCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get tfCancel;

  /// No description provided for @tfSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get tfSave;

  /// No description provided for @tfRepeatLast.
  ///
  /// In ru, this message translates to:
  /// **'Повторить последнюю операцию'**
  String get tfRepeatLast;

  /// No description provided for @tfFromAccount.
  ///
  /// In ru, this message translates to:
  /// **'Со счёта'**
  String get tfFromAccount;

  /// No description provided for @tfAccount.
  ///
  /// In ru, this message translates to:
  /// **'Счёт'**
  String get tfAccount;

  /// No description provided for @tfWhere.
  ///
  /// In ru, this message translates to:
  /// **'Куда'**
  String get tfWhere;

  /// No description provided for @tfCategory.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get tfCategory;

  /// No description provided for @tfMember.
  ///
  /// In ru, this message translates to:
  /// **'Участник'**
  String get tfMember;

  /// No description provided for @tfDetails.
  ///
  /// In ru, this message translates to:
  /// **'Детали'**
  String get tfDetails;

  /// No description provided for @tfDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата'**
  String get tfDate;

  /// No description provided for @tfNote.
  ///
  /// In ru, this message translates to:
  /// **'Заметка'**
  String get tfNote;

  /// No description provided for @tfTagsHint.
  ///
  /// In ru, this message translates to:
  /// **'Теги через запятую'**
  String get tfTagsHint;

  /// No description provided for @tfReceipt.
  ///
  /// In ru, this message translates to:
  /// **'Чек'**
  String get tfReceipt;

  /// No description provided for @tfAttachPhoto.
  ///
  /// In ru, this message translates to:
  /// **'Прикрепить фото'**
  String get tfAttachPhoto;

  /// No description provided for @tfPhotoAttached.
  ///
  /// In ru, this message translates to:
  /// **'Фото прикреплено'**
  String get tfPhotoAttached;

  /// No description provided for @tfReceiptHint.
  ///
  /// In ru, this message translates to:
  /// **'Квитанция, снимок экрана'**
  String get tfReceiptHint;

  /// No description provided for @tfTapToReplace.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите, чтобы заменить'**
  String get tfTapToReplace;

  /// No description provided for @tfDeleteReceipt.
  ///
  /// In ru, this message translates to:
  /// **'Удалить чек'**
  String get tfDeleteReceipt;

  /// No description provided for @tfPhotoUnavailable.
  ///
  /// In ru, this message translates to:
  /// **'Фото недоступно'**
  String get tfPhotoUnavailable;

  /// No description provided for @tfSplitReceipt.
  ///
  /// In ru, this message translates to:
  /// **'Разбить чек по категориям'**
  String get tfSplitReceipt;

  /// No description provided for @tfOpDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата операции'**
  String get tfOpDate;

  /// No description provided for @tfNoCategories.
  ///
  /// In ru, this message translates to:
  /// **'Нет категорий'**
  String get tfNoCategories;

  /// No description provided for @tfReceiptSplit.
  ///
  /// In ru, this message translates to:
  /// **'Разбиение чека'**
  String get tfReceiptSplit;

  /// No description provided for @tfDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get tfDone;

  /// No description provided for @tfAmount.
  ///
  /// In ru, this message translates to:
  /// **'Сумма'**
  String get tfAmount;

  /// No description provided for @tfDeleteRow.
  ///
  /// In ru, this message translates to:
  /// **'Удалить строку'**
  String get tfDeleteRow;

  /// No description provided for @tfAddRow.
  ///
  /// In ru, this message translates to:
  /// **'Добавить строку'**
  String get tfAddRow;

  /// No description provided for @tfSelectAccount.
  ///
  /// In ru, this message translates to:
  /// **'Выберите счёт'**
  String get tfSelectAccount;

  /// No description provided for @tfError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка'**
  String get tfError;

  /// No description provided for @tfEnterAmount.
  ///
  /// In ru, this message translates to:
  /// **'Введите сумму'**
  String get tfEnterAmount;

  /// No description provided for @tfSameAccountError.
  ///
  /// In ru, this message translates to:
  /// **'Счёт отправителя и получателя должны различаться'**
  String get tfSameAccountError;

  /// No description provided for @tfSelectCategory.
  ///
  /// In ru, this message translates to:
  /// **'Выберите категорию'**
  String get tfSelectCategory;

  /// No description provided for @pifExpectedIncome.
  ///
  /// In ru, this message translates to:
  /// **'Ожидаемый доход'**
  String get pifExpectedIncome;

  /// No description provided for @pifMandatoryPayment.
  ///
  /// In ru, this message translates to:
  /// **'Обязательный платёж'**
  String get pifMandatoryPayment;

  /// No description provided for @pifCategoryLimit.
  ///
  /// In ru, this message translates to:
  /// **'Лимит категории'**
  String get pifCategoryLimit;

  /// No description provided for @pifSaving.
  ///
  /// In ru, this message translates to:
  /// **'Накопление'**
  String get pifSaving;

  /// No description provided for @pifReserve.
  ///
  /// In ru, this message translates to:
  /// **'Резерв'**
  String get pifReserve;

  /// No description provided for @pifPlanLine.
  ///
  /// In ru, this message translates to:
  /// **'Строка плана'**
  String get pifPlanLine;

  /// No description provided for @pifEdit.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать'**
  String get pifEdit;

  /// No description provided for @pifCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get pifCancel;

  /// No description provided for @pifSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get pifSave;

  /// No description provided for @pifKind.
  ///
  /// In ru, this message translates to:
  /// **'Вид'**
  String get pifKind;

  /// No description provided for @pifName.
  ///
  /// In ru, this message translates to:
  /// **'Название'**
  String get pifName;

  /// No description provided for @pifPlanAmount.
  ///
  /// In ru, this message translates to:
  /// **'Плановая сумма'**
  String get pifPlanAmount;

  /// No description provided for @pifCategory.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get pifCategory;

  /// No description provided for @pifNote.
  ///
  /// In ru, this message translates to:
  /// **'Заметка'**
  String get pifNote;

  /// No description provided for @pifWhoseLine.
  ///
  /// In ru, this message translates to:
  /// **'Чья строка'**
  String get pifWhoseLine;

  /// No description provided for @pifPersonalNote.
  ///
  /// In ru, this message translates to:
  /// **'«Личная» строка не входит в семейный котёл, но видна в вашем плане.'**
  String get pifPersonalNote;

  /// No description provided for @pifMember.
  ///
  /// In ru, this message translates to:
  /// **'Участник'**
  String get pifMember;

  /// No description provided for @pifSharedLine.
  ///
  /// In ru, this message translates to:
  /// **'Общая строка'**
  String get pifSharedLine;

  /// No description provided for @pifVisibility.
  ///
  /// In ru, this message translates to:
  /// **'Видимость'**
  String get pifVisibility;

  /// No description provided for @pifHidden.
  ///
  /// In ru, this message translates to:
  /// **'Скрытое'**
  String get pifHidden;

  /// No description provided for @pifPersonal.
  ///
  /// In ru, this message translates to:
  /// **'Личное'**
  String get pifPersonal;

  /// No description provided for @pifNameHint.
  ///
  /// In ru, this message translates to:
  /// **'Введите название'**
  String get pifNameHint;

  /// No description provided for @pifAmountHint.
  ///
  /// In ru, this message translates to:
  /// **'Введите сумму'**
  String get pifAmountHint;

  /// No description provided for @pifSelectCategory.
  ///
  /// In ru, this message translates to:
  /// **'Выберите категорию'**
  String get pifSelectCategory;

  /// No description provided for @csvColumn.
  ///
  /// In ru, this message translates to:
  /// **'Колонка {n}'**
  String csvColumn(Object n);

  /// No description provided for @csvSelectRequired.
  ///
  /// In ru, this message translates to:
  /// **'Выберите обязательные колонки: дата и сумма'**
  String get csvSelectRequired;

  /// No description provided for @csvDate.
  ///
  /// In ru, this message translates to:
  /// **'дата'**
  String get csvDate;

  /// No description provided for @csvAmount.
  ///
  /// In ru, this message translates to:
  /// **'сумма'**
  String get csvAmount;

  /// No description provided for @csvIncome.
  ///
  /// In ru, this message translates to:
  /// **'доход'**
  String get csvIncome;

  /// No description provided for @csvDoneStats.
  ///
  /// In ru, this message translates to:
  /// **'Готово: {txs} транзакций, ошибок: {errors}'**
  String csvDoneStats(Object errors, Object txs);

  /// No description provided for @csvNothingToImport.
  ///
  /// In ru, this message translates to:
  /// **'Нечего импортировать'**
  String get csvNothingToImport;

  /// No description provided for @csvError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка импорта: {error}'**
  String csvError(Object error);

  /// No description provided for @csvImportedCount.
  ///
  /// In ru, this message translates to:
  /// **'Импортировано {count} транзакций'**
  String csvImportedCount(Object count);

  /// No description provided for @csvCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отменить'**
  String get csvCancel;

  /// No description provided for @csvImportCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Импорт отменён'**
  String get csvImportCancelled;

  /// No description provided for @csvTitle.
  ///
  /// In ru, this message translates to:
  /// **'Импорт CSV'**
  String get csvTitle;

  /// No description provided for @csvSelectFile.
  ///
  /// In ru, this message translates to:
  /// **'Выберите файл CSV'**
  String get csvSelectFile;

  /// No description provided for @csvHasHeader.
  ///
  /// In ru, this message translates to:
  /// **'Есть заголовок'**
  String get csvHasHeader;

  /// No description provided for @csvCheck.
  ///
  /// In ru, this message translates to:
  /// **'Проверка'**
  String get csvCheck;

  /// No description provided for @csvImport.
  ///
  /// In ru, this message translates to:
  /// **'Импортировать'**
  String get csvImport;

  /// No description provided for @csvFreeLimit.
  ///
  /// In ru, this message translates to:
  /// **'Бесплатно: до 30 строк. Обновитесь для полной импорта.'**
  String get csvFreeLimit;

  /// No description provided for @csvPreview.
  ///
  /// In ru, this message translates to:
  /// **'Предпросмотр ({shown}/{total})'**
  String csvPreview(Object shown, Object total);

  /// No description provided for @csvColumnMapping.
  ///
  /// In ru, this message translates to:
  /// **'Сопоставление колонок:'**
  String get csvColumnMapping;

  /// No description provided for @licPremiumActivated.
  ///
  /// In ru, this message translates to:
  /// **'Premium активирован'**
  String get licPremiumActivated;

  /// No description provided for @licThanksAllOpen.
  ///
  /// In ru, this message translates to:
  /// **'Спасибо! Все возможности MeAxis открыты.'**
  String get licThanksAllOpen;

  /// No description provided for @licActivationFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось активировать'**
  String get licActivationFailed;

  /// No description provided for @licDeleteQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить лицензию?'**
  String get licDeleteQ;

  /// No description provided for @licDeleteDesc.
  ///
  /// In ru, this message translates to:
  /// **'Ключ будет удалён с этого устройства. Его можно активировать снова в любой момент.'**
  String get licDeleteDesc;

  /// No description provided for @licDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get licDelete;

  /// No description provided for @licHowToGet.
  ///
  /// In ru, this message translates to:
  /// **'Как получить ключ'**
  String get licHowToGet;

  /// No description provided for @licHowToGetDesc.
  ///
  /// In ru, this message translates to:
  /// **'Ключ выдаётся разработчиком MeAxis. Он выглядит как строка, которая начинается с MEAXIS1. Вставьте ключ в поле выше и нажмите «Активировать». Проверка выполняется офлайн, интернет не нужен.'**
  String get licHowToGetDesc;

  /// No description provided for @licTasksTimeMoney.
  ///
  /// In ru, this message translates to:
  /// **'Задачи, время и деньги'**
  String get licTasksTimeMoney;

  /// No description provided for @licKeyLabel.
  ///
  /// In ru, this message translates to:
  /// **'Лицензионный ключ'**
  String get licKeyLabel;

  /// No description provided for @licKeyOfflineDesc.
  ///
  /// In ru, this message translates to:
  /// **'Ключ проверяется офлайн по подписи Ed25519. Данные устройства никуда не отправляются.'**
  String get licKeyOfflineDesc;

  /// No description provided for @licChecking.
  ///
  /// In ru, this message translates to:
  /// **'Проверяем…'**
  String get licChecking;

  /// No description provided for @licActivate.
  ///
  /// In ru, this message translates to:
  /// **'Активировать'**
  String get licActivate;

  /// No description provided for @licHowToGetQ.
  ///
  /// In ru, this message translates to:
  /// **'Как получить ключ?'**
  String get licHowToGetQ;

  /// No description provided for @licRemoveFromDevice.
  ///
  /// In ru, this message translates to:
  /// **'Удалить лицензию с устройства'**
  String get licRemoveFromDevice;

  /// No description provided for @licContinueDev.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить в режиме разработки'**
  String get licContinueDev;

  /// No description provided for @licTitle.
  ///
  /// In ru, this message translates to:
  /// **'Лицензия'**
  String get licTitle;

  /// No description provided for @licPremiumActive.
  ///
  /// In ru, this message translates to:
  /// **'Premium активен'**
  String get licPremiumActive;

  /// No description provided for @licExpired.
  ///
  /// In ru, this message translates to:
  /// **'Срок лицензии истёк'**
  String get licExpired;

  /// No description provided for @licActivateNewKey.
  ///
  /// In ru, this message translates to:
  /// **'Активируйте новый ключ, чтобы продолжить.'**
  String get licActivateNewKey;

  /// No description provided for @licWasValidUntil.
  ///
  /// In ru, this message translates to:
  /// **'Лицензия действовала до {date}. Активируйте новый ключ, чтобы продолжить.'**
  String licWasValidUntil(Object date);

  /// No description provided for @licTrialEnded.
  ///
  /// In ru, this message translates to:
  /// **'Пробный период завершён'**
  String get licTrialEnded;

  /// No description provided for @licTrialEndedDesc.
  ///
  /// In ru, this message translates to:
  /// **'30 дней демо закончились. Активируйте лицензионный ключ, чтобы продолжить пользоваться MeAxis.'**
  String get licTrialEndedDesc;

  /// No description provided for @licTrial.
  ///
  /// In ru, this message translates to:
  /// **'Пробный период'**
  String get licTrial;

  /// No description provided for @licTrialLeftDesc.
  ///
  /// In ru, this message translates to:
  /// **'Осталось {days} {unit} из 30. Все возможности открыты.'**
  String licTrialLeftDesc(Object days, Object unit);

  /// No description provided for @licActive.
  ///
  /// In ru, this message translates to:
  /// **'Лицензия активна.'**
  String get licActive;

  /// No description provided for @licLifetime.
  ///
  /// In ru, this message translates to:
  /// **'Бессрочная лицензия. Спасибо за поддержку!'**
  String get licLifetime;

  /// No description provided for @licValidUntil.
  ///
  /// In ru, this message translates to:
  /// **'Действует до {date}. Спасибо за поддержку!'**
  String licValidUntil(Object date);

  /// No description provided for @licDay.
  ///
  /// In ru, this message translates to:
  /// **'день'**
  String get licDay;

  /// No description provided for @licDays2.
  ///
  /// In ru, this message translates to:
  /// **'дня'**
  String get licDays2;

  /// No description provided for @licDaysMany.
  ///
  /// In ru, this message translates to:
  /// **'дней'**
  String get licDaysMany;

  /// No description provided for @pwTasks.
  ///
  /// In ru, this message translates to:
  /// **'Задачи'**
  String get pwTasks;

  /// No description provided for @pwTasksFree.
  ///
  /// In ru, this message translates to:
  /// **'до 20 активных, 1 проект'**
  String get pwTasksFree;

  /// No description provided for @pwFocus.
  ///
  /// In ru, this message translates to:
  /// **'Фокус'**
  String get pwFocus;

  /// No description provided for @pwFocusFree.
  ///
  /// In ru, this message translates to:
  /// **'таймер, сессии, статистика'**
  String get pwFocusFree;

  /// No description provided for @pwFinance.
  ///
  /// In ru, this message translates to:
  /// **'Финансы'**
  String get pwFinance;

  /// No description provided for @pwFinanceFree.
  ///
  /// In ru, this message translates to:
  /// **'2 счёта, операции без лимита'**
  String get pwFinanceFree;

  /// No description provided for @pwPayments.
  ///
  /// In ru, this message translates to:
  /// **'Платежи и долги'**
  String get pwPayments;

  /// No description provided for @pwPaymentsFree.
  ///
  /// In ru, this message translates to:
  /// **'5 регулярных, 3 долга'**
  String get pwPaymentsFree;

  /// No description provided for @pwGoals.
  ///
  /// In ru, this message translates to:
  /// **'Цели'**
  String get pwGoals;

  /// No description provided for @pwGoalsFree.
  ///
  /// In ru, this message translates to:
  /// **'1 финансовая цель'**
  String get pwGoalsFree;

  /// No description provided for @pwReminders.
  ///
  /// In ru, this message translates to:
  /// **'Напоминания'**
  String get pwReminders;

  /// No description provided for @pwRemindersFree.
  ///
  /// In ru, this message translates to:
  /// **'до 5 напоминаний'**
  String get pwRemindersFree;

  /// No description provided for @pwHistory.
  ///
  /// In ru, this message translates to:
  /// **'История'**
  String get pwHistory;

  /// No description provided for @pwHistoryFree.
  ///
  /// In ru, this message translates to:
  /// **'последние 30 дней'**
  String get pwHistoryFree;

  /// No description provided for @pwPremiumTasks.
  ///
  /// In ru, this message translates to:
  /// **'Неограниченные задачи, проекты и теги'**
  String get pwPremiumTasks;

  /// No description provided for @pwPremiumKanban.
  ///
  /// In ru, this message translates to:
  /// **'Канбан со всеми колонками и массовыми действиями'**
  String get pwPremiumKanban;

  /// No description provided for @pwPremiumTimer.
  ///
  /// In ru, this message translates to:
  /// **'Все пресеты таймера и свободный режим'**
  String get pwPremiumTimer;

  /// No description provided for @pwPremiumFinance.
  ///
  /// In ru, this message translates to:
  /// **'Неограниченные счета, платежи, долги и цели'**
  String get pwPremiumFinance;

  /// No description provided for @pwPremiumHistory.
  ///
  /// In ru, this message translates to:
  /// **'Вся история и годовые отчёты'**
  String get pwPremiumHistory;

  /// No description provided for @pwPremiumSync.
  ///
  /// In ru, this message translates to:
  /// **'Синхронизация и бэкапы без ограничений'**
  String get pwPremiumSync;

  /// No description provided for @pwLicenseActive.
  ///
  /// In ru, this message translates to:
  /// **'Лицензия активна — все ограничения сняты.'**
  String get pwLicenseActive;

  /// No description provided for @pwRemoveLimits.
  ///
  /// In ru, this message translates to:
  /// **'Снимите ограничения и работайте с полным набором инструментов для задач, времени и денег.'**
  String get pwRemoveLimits;

  /// No description provided for @pwWhatIncluded.
  ///
  /// In ru, this message translates to:
  /// **'Что входит в Premium'**
  String get pwWhatIncluded;

  /// No description provided for @pwFreeForever.
  ///
  /// In ru, this message translates to:
  /// **'Бесплатно навсегда'**
  String get pwFreeForever;

  /// No description provided for @pwExportAlways.
  ///
  /// In ru, this message translates to:
  /// **'Просмотр, экспорт и резервные копии доступны всегда.'**
  String get pwExportAlways;

  /// No description provided for @pwOneTime.
  ///
  /// In ru, this message translates to:
  /// **'разово, без подписки — пожизненная лицензия'**
  String get pwOneTime;

  /// No description provided for @pwBuyOnSite.
  ///
  /// In ru, this message translates to:
  /// **'Купить Premium на сайте'**
  String get pwBuyOnSite;

  /// No description provided for @pwHaveKey.
  ///
  /// In ru, this message translates to:
  /// **'У меня уже есть ключ'**
  String get pwHaveKey;

  /// No description provided for @pwManageLicense.
  ///
  /// In ru, this message translates to:
  /// **'Управление лицензией'**
  String get pwManageLicense;

  /// No description provided for @pwTrialLeft.
  ///
  /// In ru, this message translates to:
  /// **'Пробный период: осталось {days} дн. Всё открыто.'**
  String pwTrialLeft(Object days);

  /// No description provided for @pwTrialEnded.
  ///
  /// In ru, this message translates to:
  /// **'Пробный период закончился. Введите ключ, чтобы снять ограничения.'**
  String get pwTrialEnded;

  /// No description provided for @pwLicenseExpired.
  ///
  /// In ru, this message translates to:
  /// **'Срок лицензии истёк — продлите её новым ключом.'**
  String get pwLicenseExpired;

  /// No description provided for @pwLicenseActiveShort.
  ///
  /// In ru, this message translates to:
  /// **'Лицензия активна.'**
  String get pwLicenseActiveShort;

  /// No description provided for @ftNoAccount.
  ///
  /// In ru, this message translates to:
  /// **'Нет счёта'**
  String get ftNoAccount;

  /// No description provided for @ftCreateAccountFirst.
  ///
  /// In ru, this message translates to:
  /// **'Сначала создайте хотя бы один счёт в финансах.'**
  String get ftCreateAccountFirst;

  /// No description provided for @ftGotIt.
  ///
  /// In ru, this message translates to:
  /// **'Понятно'**
  String get ftGotIt;

  /// No description provided for @ftTaskBudgetNote.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет задачи: {title}'**
  String ftTaskBudgetNote(Object title);

  /// No description provided for @ftCannotEditPaid.
  ///
  /// In ru, this message translates to:
  /// **'Нельзя редактировать оплаченную'**
  String get ftCannotEditPaid;

  /// No description provided for @ftDeleteBudgetQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить бюджет?'**
  String get ftDeleteBudgetQ;

  /// No description provided for @ftDeleteBudgetDesc.
  ///
  /// In ru, this message translates to:
  /// **'Связь с задачей «{title}» будет удалена.'**
  String ftDeleteBudgetDesc(Object title);

  /// No description provided for @ftCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get ftCancel;

  /// No description provided for @ftDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get ftDelete;

  /// No description provided for @ftNoLinkedTask.
  ///
  /// In ru, this message translates to:
  /// **'Без связанной задачи'**
  String get ftNoLinkedTask;

  /// No description provided for @ftTaskHash.
  ///
  /// In ru, this message translates to:
  /// **'Задача #{hash}'**
  String ftTaskHash(Object hash);

  /// No description provided for @ftAccountNotSelected.
  ///
  /// In ru, this message translates to:
  /// **'Счёт не выбран'**
  String get ftAccountNotSelected;

  /// No description provided for @ftNoCategory.
  ///
  /// In ru, this message translates to:
  /// **'Без категории'**
  String get ftNoCategory;

  /// No description provided for @ftTitle.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет задач'**
  String get ftTitle;

  /// No description provided for @ftEmptyTitle.
  ///
  /// In ru, this message translates to:
  /// **'Нет задач с бюджетом'**
  String get ftEmptyTitle;

  /// No description provided for @ftEmptyDesc.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте сумму к задаче — и она появится здесь и на главной.'**
  String get ftEmptyDesc;

  /// No description provided for @ftAddBudget.
  ///
  /// In ru, this message translates to:
  /// **'Добавить бюджет'**
  String get ftAddBudget;

  /// No description provided for @ftCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Выполнена'**
  String get ftCompleted;

  /// No description provided for @ftPaid.
  ///
  /// In ru, this message translates to:
  /// **'Оплачено — расход записан'**
  String get ftPaid;

  /// No description provided for @ftUnpaid.
  ///
  /// In ru, this message translates to:
  /// **'Не оплачено'**
  String get ftUnpaid;

  /// No description provided for @ftAmountMissing.
  ///
  /// In ru, this message translates to:
  /// **'Сумма не указана'**
  String get ftAmountMissing;

  /// No description provided for @ftAmountMissingDesc.
  ///
  /// In ru, this message translates to:
  /// **'Введите сумму больше нуля.'**
  String get ftAmountMissingDesc;

  /// No description provided for @ftOk.
  ///
  /// In ru, this message translates to:
  /// **'Ок'**
  String get ftOk;

  /// No description provided for @ftNewTitle.
  ///
  /// In ru, this message translates to:
  /// **'Бюджетная задача'**
  String get ftNewTitle;

  /// No description provided for @ftEditTitle.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать бюджет'**
  String get ftEditTitle;

  /// No description provided for @ftSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get ftSave;

  /// No description provided for @ftAmountHeader.
  ///
  /// In ru, this message translates to:
  /// **'СУММА'**
  String get ftAmountHeader;

  /// No description provided for @ftAmountHint.
  ///
  /// In ru, this message translates to:
  /// **'Сумма, ₽'**
  String get ftAmountHint;

  /// No description provided for @ftTaskHeader.
  ///
  /// In ru, this message translates to:
  /// **'ЗАДАЧА'**
  String get ftTaskHeader;

  /// No description provided for @ftLinkTask.
  ///
  /// In ru, this message translates to:
  /// **'Связать с задачей'**
  String get ftLinkTask;

  /// No description provided for @ftCreateTask.
  ///
  /// In ru, this message translates to:
  /// **'Создать новую задачу'**
  String get ftCreateTask;

  /// No description provided for @ftTaskNameHint.
  ///
  /// In ru, this message translates to:
  /// **'Название задачи'**
  String get ftTaskNameHint;

  /// No description provided for @ftNoTasks.
  ///
  /// In ru, this message translates to:
  /// **'Задач пока нет — создайте новую.'**
  String get ftNoTasks;

  /// No description provided for @ftAccountCategoryHeader.
  ///
  /// In ru, this message translates to:
  /// **'СЧЁТ И КАТЕГОРИЯ'**
  String get ftAccountCategoryHeader;

  /// No description provided for @ftNoActiveAccounts.
  ///
  /// In ru, this message translates to:
  /// **'Нет активных счетов'**
  String get ftNoActiveAccounts;

  /// No description provided for @yoTitle.
  ///
  /// In ru, this message translates to:
  /// **'Годовой обзор'**
  String get yoTitle;

  /// No description provided for @yoIncome.
  ///
  /// In ru, this message translates to:
  /// **'Доходы'**
  String get yoIncome;

  /// No description provided for @yoExpenses.
  ///
  /// In ru, this message translates to:
  /// **'Расходы'**
  String get yoExpenses;

  /// No description provided for @yoTotal.
  ///
  /// In ru, this message translates to:
  /// **'Итог'**
  String get yoTotal;

  /// No description provided for @yoNoData.
  ///
  /// In ru, this message translates to:
  /// **'За {year} год данных нет'**
  String yoNoData(Object year);

  /// No description provided for @yoNoDataDesc.
  ///
  /// In ru, this message translates to:
  /// **'Выберите другой год или добавьте операции — здесь появятся месячные суммы и разбивка по категориям.'**
  String get yoNoDataDesc;

  /// No description provided for @yoMonths.
  ///
  /// In ru, this message translates to:
  /// **'Месяцы'**
  String get yoMonths;

  /// No description provided for @yoMonthLine.
  ///
  /// In ru, this message translates to:
  /// **'доход {income} · расход {expense}'**
  String yoMonthLine(Object expense, Object income);

  /// No description provided for @yoMonthCategory.
  ///
  /// In ru, this message translates to:
  /// **'Месяц и категория'**
  String get yoMonthCategory;

  /// No description provided for @yoMonthCategoryDesc.
  ///
  /// In ru, this message translates to:
  /// **'Шесть крупнейших категорий года. Прокрутите таблицу по горизонтали.'**
  String get yoMonthCategoryDesc;

  /// No description provided for @yoNoCategory.
  ///
  /// In ru, this message translates to:
  /// **'Без категории'**
  String get yoNoCategory;

  /// No description provided for @yoAvgByCategory.
  ///
  /// In ru, this message translates to:
  /// **'Средние расходы по категориям'**
  String get yoAvgByCategory;

  /// No description provided for @yoPerMonth.
  ///
  /// In ru, this message translates to:
  /// **'в месяц'**
  String get yoPerMonth;

  /// No description provided for @yoMonth.
  ///
  /// In ru, this message translates to:
  /// **'Месяц'**
  String get yoMonth;

  /// No description provided for @yoAll.
  ///
  /// In ru, this message translates to:
  /// **'Всего'**
  String get yoAll;

  /// No description provided for @yoTotalRow.
  ///
  /// In ru, this message translates to:
  /// **'Итого'**
  String get yoTotalRow;

  /// No description provided for @yoAvgPerMonth.
  ///
  /// In ru, this message translates to:
  /// **'Ср./мес'**
  String get yoAvgPerMonth;

  /// No description provided for @rdTitle.
  ///
  /// In ru, this message translates to:
  /// **'Проверить напоминания'**
  String get rdTitle;

  /// No description provided for @rdStatus.
  ///
  /// In ru, this message translates to:
  /// **'Статус'**
  String get rdStatus;

  /// No description provided for @rdNotificationsAllowed.
  ///
  /// In ru, this message translates to:
  /// **'Уведомления разрешены'**
  String get rdNotificationsAllowed;

  /// No description provided for @rdExactAlarms.
  ///
  /// In ru, this message translates to:
  /// **'Точные будильники'**
  String get rdExactAlarms;

  /// No description provided for @rdPossiblyMissed.
  ///
  /// In ru, this message translates to:
  /// **'Возможно пропущено'**
  String get rdPossiblyMissed;

  /// No description provided for @rdEnableNotificationsDesc.
  ///
  /// In ru, this message translates to:
  /// **'Разрешите уведомления в системных настройках, иначе напоминания не будут показаны.'**
  String get rdEnableNotificationsDesc;

  /// No description provided for @rdAllowExactAlarms.
  ///
  /// In ru, this message translates to:
  /// **'Разрешить точные будильники'**
  String get rdAllowExactAlarms;

  /// No description provided for @rdTestReminder.
  ///
  /// In ru, this message translates to:
  /// **'Тест: напоминание через 1 минуту'**
  String get rdTestReminder;

  /// No description provided for @rdDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get rdDone;

  /// No description provided for @rdDoneDesc.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте уведомление через 1 минуту.'**
  String get rdDoneDesc;

  /// No description provided for @rdRefresh.
  ///
  /// In ru, this message translates to:
  /// **'Обновить статус'**
  String get rdRefresh;

  /// No description provided for @rdMissedFound.
  ///
  /// In ru, this message translates to:
  /// **'Найдено {count} просроченных или неподтверждённых напоминаний. Проверьте карточки задач и при необходимости перенесите их.'**
  String rdMissedFound(Object count);

  /// No description provided for @mrTitle.
  ///
  /// In ru, this message translates to:
  /// **'Пропущенные напоминания'**
  String get mrTitle;

  /// No description provided for @mrEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Пропущенных напоминаний нет.'**
  String get mrEmpty;

  /// No description provided for @mrFound.
  ///
  /// In ru, this message translates to:
  /// **'Найдено {count}: эти напоминания уже прошли. Их можно отложить, перенести или удалить.'**
  String mrFound(Object count);

  /// No description provided for @mrSnoozeAll.
  ///
  /// In ru, this message translates to:
  /// **'Отложить все на 10 мин'**
  String get mrSnoozeAll;

  /// No description provided for @mrDeleteAll.
  ///
  /// In ru, this message translates to:
  /// **'Удалить все'**
  String get mrDeleteAll;

  /// No description provided for @mrDeleteQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить напоминания?'**
  String get mrDeleteQ;

  /// No description provided for @mrDeleteDesc.
  ///
  /// In ru, this message translates to:
  /// **'Все пропущенные напоминания будут удалены.'**
  String get mrDeleteDesc;

  /// No description provided for @mrDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get mrDelete;

  /// No description provided for @mrList.
  ///
  /// In ru, this message translates to:
  /// **'Список'**
  String get mrList;

  /// No description provided for @mrTaskDeleted.
  ///
  /// In ru, this message translates to:
  /// **'Задача удалена'**
  String get mrTaskDeleted;

  /// No description provided for @mrWas.
  ///
  /// In ru, this message translates to:
  /// **'Было: {when}'**
  String mrWas(Object when);

  /// No description provided for @mrOpen.
  ///
  /// In ru, this message translates to:
  /// **'Открыть'**
  String get mrOpen;

  /// No description provided for @mrSnooze10.
  ///
  /// In ru, this message translates to:
  /// **'Отложить 10 мин'**
  String get mrSnooze10;

  /// No description provided for @mrSnooze30.
  ///
  /// In ru, this message translates to:
  /// **'Отложить 30 мин'**
  String get mrSnooze30;

  /// No description provided for @mrDiagnostics.
  ///
  /// In ru, this message translates to:
  /// **'Диагностика напоминаний'**
  String get mrDiagnostics;

  /// No description provided for @stTitle.
  ///
  /// In ru, this message translates to:
  /// **'Статистика'**
  String get stTitle;

  /// No description provided for @stToday.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get stToday;

  /// No description provided for @stWeek.
  ///
  /// In ru, this message translates to:
  /// **'За неделю'**
  String get stWeek;

  /// No description provided for @stStreak.
  ///
  /// In ru, this message translates to:
  /// **'Серия'**
  String get stStreak;

  /// No description provided for @stSessions.
  ///
  /// In ru, this message translates to:
  /// **'Сессий'**
  String get stSessions;

  /// No description provided for @stCompleted.
  ///
  /// In ru, this message translates to:
  /// **'завершено {count}'**
  String stCompleted(Object count);

  /// No description provided for @stWeekGoal.
  ///
  /// In ru, this message translates to:
  /// **'Недельная цель'**
  String get stWeekGoal;

  /// No description provided for @stWeekGoalDesc.
  ///
  /// In ru, this message translates to:
  /// **'Цель можно задать в настройках фокуса.'**
  String get stWeekGoalDesc;

  /// No description provided for @stWorked.
  ///
  /// In ru, this message translates to:
  /// **'Отработано'**
  String get stWorked;

  /// No description provided for @stProgressSemantic.
  ///
  /// In ru, this message translates to:
  /// **'Прогресс к недельной цели'**
  String get stProgressSemantic;

  /// No description provided for @stGoalNotSet.
  ///
  /// In ru, this message translates to:
  /// **'Цель не задана'**
  String get stGoalNotSet;

  /// No description provided for @stPercentOfGoal.
  ///
  /// In ru, this message translates to:
  /// **'{percent}% от цели'**
  String stPercentOfGoal(Object percent);

  /// No description provided for @stSessionCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} сессий'**
  String stSessionCount(Object count);

  /// No description provided for @stTopTags.
  ///
  /// In ru, this message translates to:
  /// **'Топ тегов'**
  String get stTopTags;

  /// No description provided for @stSessionHistory.
  ///
  /// In ru, this message translates to:
  /// **'История сессий'**
  String get stSessionHistory;

  /// No description provided for @stNoSessions.
  ///
  /// In ru, this message translates to:
  /// **'Пока нет сессий'**
  String get stNoSessions;

  /// No description provided for @stNoSessionsDesc.
  ///
  /// In ru, this message translates to:
  /// **'Запустите таймер на экране «Сегодня» — сессии появятся здесь.'**
  String get stNoSessionsDesc;

  /// No description provided for @stFocus.
  ///
  /// In ru, this message translates to:
  /// **'Фокус'**
  String get stFocus;

  /// No description provided for @stHiddenSessions.
  ///
  /// In ru, this message translates to:
  /// **'Скрыто {count} {unit}'**
  String stHiddenSessions(Object count, Object unit);

  /// No description provided for @stPremiumHistory.
  ///
  /// In ru, this message translates to:
  /// **'Premium открывает всю историю'**
  String get stPremiumHistory;

  /// No description provided for @rvTipOverdue.
  ///
  /// In ru, this message translates to:
  /// **'Перенесите {count} просроченных дел или разбейте их на маленькие шаги.'**
  String rvTipOverdue(Object count);

  /// No description provided for @rvTipInbox.
  ///
  /// In ru, this message translates to:
  /// **'В inbox {count} неразобранных дел — разберите хотя бы 3.'**
  String rvTipInbox(Object count);

  /// No description provided for @rvTipFocus.
  ///
  /// In ru, this message translates to:
  /// **'Запустите фокус-сессию на 25 минут — даже одна поможет сохранить ритм.'**
  String get rvTipFocus;

  /// No description provided for @rvTipDone.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня уже сделано {count}. Зафиксируйте это как шаг к цели.'**
  String rvTipDone(Object count);

  /// No description provided for @rvTitle.
  ///
  /// In ru, this message translates to:
  /// **'Обзор'**
  String get rvTitle;

  /// No description provided for @rvToday.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get rvToday;

  /// No description provided for @rvDoneTasks.
  ///
  /// In ru, this message translates to:
  /// **'Выполнено задач: {count}'**
  String rvDoneTasks(Object count);

  /// No description provided for @rvOverdue.
  ///
  /// In ru, this message translates to:
  /// **'Просрочено: {count}'**
  String rvOverdue(Object count);

  /// No description provided for @rvInbox.
  ///
  /// In ru, this message translates to:
  /// **'В inbox: {count}'**
  String rvInbox(Object count);

  /// No description provided for @rvFocus.
  ///
  /// In ru, this message translates to:
  /// **'Фокус: {time}'**
  String rvFocus(Object time);

  /// No description provided for @rvMoveOverdue.
  ///
  /// In ru, this message translates to:
  /// **'Перенести просроченное на завтра'**
  String get rvMoveOverdue;

  /// No description provided for @rvDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get rvDone;

  /// No description provided for @rvMovedDesc.
  ///
  /// In ru, this message translates to:
  /// **'Просроченное перенесено.'**
  String get rvMovedDesc;

  /// No description provided for @rvWeek.
  ///
  /// In ru, this message translates to:
  /// **'За неделю'**
  String get rvWeek;

  /// No description provided for @rvWeekFocus.
  ///
  /// In ru, this message translates to:
  /// **'Фокус: {time}'**
  String rvWeekFocus(Object time);

  /// No description provided for @rvWeekDone.
  ///
  /// In ru, this message translates to:
  /// **'Завершено задач: {count}'**
  String rvWeekDone(Object count);

  /// No description provided for @rvRecommendations.
  ///
  /// In ru, this message translates to:
  /// **'Рекомендации'**
  String get rvRecommendations;

  /// No description provided for @rvNoTasksToday.
  ///
  /// In ru, this message translates to:
  /// **'Нет задач с дедлайном на сегодня.'**
  String get rvNoTasksToday;

  /// No description provided for @rvEveningRitual.
  ///
  /// In ru, this message translates to:
  /// **'Вечерний ритуал'**
  String get rvEveningRitual;

  /// No description provided for @rvTomorrow.
  ///
  /// In ru, this message translates to:
  /// **'Завтра'**
  String get rvTomorrow;

  /// No description provided for @rvDiscard.
  ///
  /// In ru, this message translates to:
  /// **'Выбросить'**
  String get rvDiscard;

  /// No description provided for @rvNothingToSort.
  ///
  /// In ru, this message translates to:
  /// **'Нечего разбирать.'**
  String get rvNothingToSort;

  /// No description provided for @rvNothingPlanned.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не запланировано.'**
  String get rvNothingPlanned;

  /// No description provided for @ssServerSaved.
  ///
  /// In ru, this message translates to:
  /// **'Сервер сохранён'**
  String get ssServerSaved;

  /// No description provided for @ssBackendNoSupport.
  ///
  /// In ru, this message translates to:
  /// **'Текущий backend не поддерживает проверку сервера'**
  String get ssBackendNoSupport;

  /// No description provided for @ssServerResponds.
  ///
  /// In ru, this message translates to:
  /// **'Сервер отвечает'**
  String get ssServerResponds;

  /// No description provided for @ssNoResponse.
  ///
  /// In ru, this message translates to:
  /// **'Нет ответа: {error}'**
  String ssNoResponse(Object error);

  /// No description provided for @ssEnterEmailPass.
  ///
  /// In ru, this message translates to:
  /// **'Введите e-mail и пароль'**
  String get ssEnterEmailPass;

  /// No description provided for @ssPassTooShort.
  ///
  /// In ru, this message translates to:
  /// **'Пароль должен быть не короче 6 символов'**
  String get ssPassTooShort;

  /// No description provided for @ssSignOutQ.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из аккаунта?'**
  String get ssSignOutQ;

  /// No description provided for @ssSignOutDesc.
  ///
  /// In ru, this message translates to:
  /// **'Данные останутся на устройстве. Синхронизация остановится до следующего входа.'**
  String get ssSignOutDesc;

  /// No description provided for @ssSignOut.
  ///
  /// In ru, this message translates to:
  /// **'Выйти'**
  String get ssSignOut;

  /// No description provided for @ssNewSpace.
  ///
  /// In ru, this message translates to:
  /// **'Новое пространство'**
  String get ssNewSpace;

  /// No description provided for @ssSpaceHint.
  ///
  /// In ru, this message translates to:
  /// **'Например, Семья'**
  String get ssSpaceHint;

  /// No description provided for @ssCreate.
  ///
  /// In ru, this message translates to:
  /// **'Создать'**
  String get ssCreate;

  /// No description provided for @ssEnterInviteCode.
  ///
  /// In ru, this message translates to:
  /// **'Введите код приглашения'**
  String get ssEnterInviteCode;

  /// No description provided for @ssDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get ssDone;

  /// No description provided for @ssJoinedSpace.
  ///
  /// In ru, this message translates to:
  /// **'Вы присоединились к пространству'**
  String get ssJoinedSpace;

  /// No description provided for @ssSwitchSpaceQ.
  ///
  /// In ru, this message translates to:
  /// **'Переключиться на «{name}»?'**
  String ssSwitchSpaceQ(Object name);

  /// No description provided for @ssSwitchSpaceDesc.
  ///
  /// In ru, this message translates to:
  /// **'Курсор синхронизации сбросится: данные этого пространства загрузятся заново и объединятся с локальными.'**
  String get ssSwitchSpaceDesc;

  /// No description provided for @ssSwitch.
  ///
  /// In ru, this message translates to:
  /// **'Переключить'**
  String get ssSwitch;

  /// No description provided for @ssLeaveSpaceQ.
  ///
  /// In ru, this message translates to:
  /// **'Покинуть «{name}»?'**
  String ssLeaveSpaceQ(Object name);

  /// No description provided for @ssLeaveSpaceDesc.
  ///
  /// In ru, this message translates to:
  /// **'Локальные данные останутся, но изменения перестанут синхронизироваться с этим пространством.'**
  String get ssLeaveSpaceDesc;

  /// No description provided for @ssLeave.
  ///
  /// In ru, this message translates to:
  /// **'Покинуть'**
  String get ssLeave;

  /// No description provided for @ssSyncCompleted.
  ///
  /// In ru, this message translates to:
  /// **'Синхронизация завершена'**
  String get ssSyncCompleted;

  /// No description provided for @ssSyncFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось'**
  String get ssSyncFailed;

  /// No description provided for @ssSyncStats.
  ///
  /// In ru, this message translates to:
  /// **'Отправлено строк: {pushed}\nПолучено строк: {pulled}'**
  String ssSyncStats(Object pulled, Object pushed);

  /// No description provided for @ssUnknownError.
  ///
  /// In ru, this message translates to:
  /// **'Неизвестная ошибка'**
  String get ssUnknownError;

  /// No description provided for @ssCodeCopied.
  ///
  /// In ru, this message translates to:
  /// **'Код скопирован'**
  String get ssCodeCopied;

  /// No description provided for @ssShareCode.
  ///
  /// In ru, this message translates to:
  /// **'Отправьте его тому, кто должен присоединиться: {code}'**
  String ssShareCode(Object code);

  /// No description provided for @ssTitle.
  ///
  /// In ru, this message translates to:
  /// **'Синхронизация'**
  String get ssTitle;

  /// No description provided for @ssExperimental.
  ///
  /// In ru, this message translates to:
  /// **'Синхронизация — экспериментальная функция. Целостность данных не гарантирована, делайте регулярные бэкапы.'**
  String get ssExperimental;

  /// No description provided for @ssServerTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сервер'**
  String get ssServerTitle;

  /// No description provided for @ssServerDesc.
  ///
  /// In ru, this message translates to:
  /// **'Сервер синхронизации работает в вашей сети. Без него приложение остаётся полностью локальным.'**
  String get ssServerDesc;

  /// No description provided for @ssCheck.
  ///
  /// In ru, this message translates to:
  /// **'Проверить'**
  String get ssCheck;

  /// No description provided for @ssSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get ssSave;

  /// No description provided for @ssAccountTitle.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт'**
  String get ssAccountTitle;

  /// No description provided for @ssAccountDesc.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт нужен только для синхронизации между устройствами. Пароль хранится на вашем сервере в виде PBKDF2-хэша.'**
  String get ssAccountDesc;

  /// No description provided for @ssPasswordHint.
  ///
  /// In ru, this message translates to:
  /// **'Пароль'**
  String get ssPasswordHint;

  /// No description provided for @ssSignIn.
  ///
  /// In ru, this message translates to:
  /// **'Войти'**
  String get ssSignIn;

  /// No description provided for @ssCreateAccount.
  ///
  /// In ru, this message translates to:
  /// **'Создать аккаунт'**
  String get ssCreateAccount;

  /// No description provided for @ssAccountConnected.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт подключён'**
  String get ssAccountConnected;

  /// No description provided for @ssSyncEnabled.
  ///
  /// In ru, this message translates to:
  /// **'Синхронизация включена'**
  String get ssSyncEnabled;

  /// No description provided for @ssSync.
  ///
  /// In ru, this message translates to:
  /// **'Синхронизировать'**
  String get ssSync;

  /// No description provided for @ssSpacesTitle.
  ///
  /// In ru, this message translates to:
  /// **'Пространства'**
  String get ssSpacesTitle;

  /// No description provided for @ssNoSpaces.
  ///
  /// In ru, this message translates to:
  /// **'Пока нет пространств'**
  String get ssNoSpaces;

  /// No description provided for @ssNoSpacesDesc.
  ///
  /// In ru, this message translates to:
  /// **'Создайте своё или присоединитесь по коду'**
  String get ssNoSpacesDesc;

  /// No description provided for @ssSpaceInfo.
  ///
  /// In ru, this message translates to:
  /// **'Код: {code} · участников: {members}'**
  String ssSpaceInfo(Object code, Object members);

  /// No description provided for @ssSpaceMembers.
  ///
  /// In ru, this message translates to:
  /// **'Участников: {members}'**
  String ssSpaceMembers(Object members);

  /// No description provided for @ssCreateSpaceTitle.
  ///
  /// In ru, this message translates to:
  /// **'Создать пространство'**
  String get ssCreateSpaceTitle;

  /// No description provided for @ssCreateSpaceSub.
  ///
  /// In ru, this message translates to:
  /// **'Например, для семьи'**
  String get ssCreateSpaceSub;

  /// No description provided for @ssInviteCode.
  ///
  /// In ru, this message translates to:
  /// **'Код приглашения'**
  String get ssInviteCode;

  /// No description provided for @ssInviteCodeHint.
  ///
  /// In ru, this message translates to:
  /// **'Например, RMJANAAC'**
  String get ssInviteCodeHint;

  /// No description provided for @ssJoin.
  ///
  /// In ru, this message translates to:
  /// **'Присоединиться'**
  String get ssJoin;

  /// No description provided for @ssServerData.
  ///
  /// In ru, this message translates to:
  /// **'Данные на сервере'**
  String get ssServerData;

  /// No description provided for @ssRecords.
  ///
  /// In ru, this message translates to:
  /// **'Записей'**
  String get ssRecords;

  /// No description provided for @ssDeleted.
  ///
  /// In ru, this message translates to:
  /// **'Удалённых'**
  String get ssDeleted;

  /// No description provided for @ssVersion.
  ///
  /// In ru, this message translates to:
  /// **'Версия'**
  String get ssVersion;

  /// No description provided for @ssOtherServices.
  ///
  /// In ru, this message translates to:
  /// **'Другие сервисы'**
  String get ssOtherServices;

  /// No description provided for @ssYandexDisk.
  ///
  /// In ru, this message translates to:
  /// **'Яндекс Диск'**
  String get ssYandexDisk;

  /// No description provided for @ssYandexDiskDesc.
  ///
  /// In ru, this message translates to:
  /// **'В разработке'**
  String get ssYandexDiskDesc;

  /// No description provided for @ssAccountConnected2.
  ///
  /// In ru, this message translates to:
  /// **'Аккаунт подключён'**
  String get ssAccountConnected2;

  /// No description provided for @ssSyncOff.
  ///
  /// In ru, this message translates to:
  /// **'Синхронизация выключена'**
  String get ssSyncOff;

  /// No description provided for @ssOn.
  ///
  /// In ru, this message translates to:
  /// **'Вкл'**
  String get ssOn;

  /// No description provided for @ssOff.
  ///
  /// In ru, this message translates to:
  /// **'Выкл'**
  String get ssOff;

  /// No description provided for @ssNoSpaceSelected.
  ///
  /// In ru, this message translates to:
  /// **'Пространство не выбрано'**
  String get ssNoSpaceSelected;

  /// No description provided for @ssSpaceSelected.
  ///
  /// In ru, this message translates to:
  /// **'Пространство: {name}'**
  String ssSpaceSelected(Object name);

  /// No description provided for @ssLocalOnly.
  ///
  /// In ru, this message translates to:
  /// **'Данные хранятся только на устройстве. Подключите сервер, чтобы видеть их на других устройствах.'**
  String get ssLocalOnly;

  /// No description provided for @rpSaved.
  ///
  /// In ru, this message translates to:
  /// **'Сохранено'**
  String get rpSaved;

  /// No description provided for @rpCsvCreated.
  ///
  /// In ru, this message translates to:
  /// **'CSV файл создан'**
  String get rpCsvCreated;

  /// No description provided for @rpError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка'**
  String get rpError;

  /// No description provided for @rpCategory.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get rpCategory;

  /// No description provided for @rpNoCategory.
  ///
  /// In ru, this message translates to:
  /// **'Без категории'**
  String get rpNoCategory;

  /// No description provided for @rpTask.
  ///
  /// In ru, this message translates to:
  /// **'Задача'**
  String get rpTask;

  /// No description provided for @rpTitle.
  ///
  /// In ru, this message translates to:
  /// **'Отчёты'**
  String get rpTitle;

  /// No description provided for @rpIncome.
  ///
  /// In ru, this message translates to:
  /// **'Доходы'**
  String get rpIncome;

  /// No description provided for @rpExpenses.
  ///
  /// In ru, this message translates to:
  /// **'Расходы'**
  String get rpExpenses;

  /// No description provided for @rpBalance.
  ///
  /// In ru, this message translates to:
  /// **'Баланс'**
  String get rpBalance;

  /// No description provided for @rpBudgetRisks.
  ///
  /// In ru, this message translates to:
  /// **'Риски бюджета'**
  String get rpBudgetRisks;

  /// No description provided for @rpForecast30.
  ///
  /// In ru, this message translates to:
  /// **'Прогноз на 30 дней: {amount}'**
  String rpForecast30(Object amount);

  /// No description provided for @rpBudgetOverspend.
  ///
  /// In ru, this message translates to:
  /// **'Превышение бюджета: {amount}'**
  String rpBudgetOverspend(Object amount);

  /// No description provided for @rpIndicators.
  ///
  /// In ru, this message translates to:
  /// **'Показатели'**
  String get rpIndicators;

  /// No description provided for @rpSafeReserve.
  ///
  /// In ru, this message translates to:
  /// **'Безопасный запас на 7 дней'**
  String get rpSafeReserve;

  /// No description provided for @rpSafeReserveDesc.
  ///
  /// In ru, this message translates to:
  /// **'Свободные деньги при текущем прогнозе'**
  String get rpSafeReserveDesc;

  /// No description provided for @rpIncomeVsLast.
  ///
  /// In ru, this message translates to:
  /// **'Доходы к прошлому месяцу'**
  String get rpIncomeVsLast;

  /// No description provided for @rpExpensesVsLast.
  ///
  /// In ru, this message translates to:
  /// **'Расходы к прошлому месяцу'**
  String get rpExpensesVsLast;

  /// No description provided for @rpExpenseGrowth.
  ///
  /// In ru, this message translates to:
  /// **'Рост расходов'**
  String get rpExpenseGrowth;

  /// No description provided for @rpIncomeExpByMonth.
  ///
  /// In ru, this message translates to:
  /// **'Доходы и расходы по месяцам'**
  String get rpIncomeExpByMonth;

  /// No description provided for @rpPlanVsActual.
  ///
  /// In ru, this message translates to:
  /// **'План и факт'**
  String get rpPlanVsActual;

  /// No description provided for @rpPlanStatus.
  ///
  /// In ru, this message translates to:
  /// **'в плане'**
  String get rpPlanStatus;

  /// No description provided for @rpOverspend.
  ///
  /// In ru, this message translates to:
  /// **'перерасход'**
  String get rpOverspend;

  /// No description provided for @rpPlannedIncome.
  ///
  /// In ru, this message translates to:
  /// **'Плановый доход'**
  String get rpPlannedIncome;

  /// No description provided for @rpPlannedExpenses.
  ///
  /// In ru, this message translates to:
  /// **'Плановые расходы'**
  String get rpPlannedExpenses;

  /// No description provided for @rpActualExpenses.
  ///
  /// In ru, this message translates to:
  /// **'Факт расходов'**
  String get rpActualExpenses;

  /// No description provided for @rpFreeToSpend.
  ///
  /// In ru, this message translates to:
  /// **'Свободно к тратам'**
  String get rpFreeToSpend;

  /// No description provided for @rpOverspendTitle.
  ///
  /// In ru, this message translates to:
  /// **'Перерасход'**
  String get rpOverspendTitle;

  /// No description provided for @rpExpensesByCat.
  ///
  /// In ru, this message translates to:
  /// **'Расходы по категориям'**
  String get rpExpensesByCat;

  /// No description provided for @rpBudgets.
  ///
  /// In ru, this message translates to:
  /// **'Бюджеты'**
  String get rpBudgets;

  /// No description provided for @rpTotalBudget.
  ///
  /// In ru, this message translates to:
  /// **'Общий бюджет'**
  String get rpTotalBudget;

  /// No description provided for @rpCommitmentsCal.
  ///
  /// In ru, this message translates to:
  /// **'Календарь обязательств'**
  String get rpCommitmentsCal;

  /// No description provided for @rpExpectedPayments.
  ///
  /// In ru, this message translates to:
  /// **'Ожидаемые платежи'**
  String get rpExpectedPayments;

  /// No description provided for @rpExpectedPaymentsDesc.
  ///
  /// In ru, this message translates to:
  /// **'Регулярные платежи со сроком в этом месяце.'**
  String get rpExpectedPaymentsDesc;

  /// No description provided for @rpExpectedExpenses.
  ///
  /// In ru, this message translates to:
  /// **'Ожидаемые расходы'**
  String get rpExpectedExpenses;

  /// No description provided for @rpExpectedIncome.
  ///
  /// In ru, this message translates to:
  /// **'Ожидаемые доходы'**
  String get rpExpectedIncome;

  /// No description provided for @rpNext30Days.
  ///
  /// In ru, this message translates to:
  /// **'Ближайшие 30 дней'**
  String get rpNext30Days;

  /// No description provided for @rpNext30DaysDesc.
  ///
  /// In ru, this message translates to:
  /// **'Прогноз по активным регулярным платежам.'**
  String get rpNext30DaysDesc;

  /// No description provided for @rpExpectedIncome2.
  ///
  /// In ru, this message translates to:
  /// **'Ожидаемые доходы'**
  String get rpExpectedIncome2;

  /// No description provided for @rpExpectedExpenses2.
  ///
  /// In ru, this message translates to:
  /// **'Ожидаемые расходы'**
  String get rpExpectedExpenses2;

  /// No description provided for @rpTotal.
  ///
  /// In ru, this message translates to:
  /// **'Итог'**
  String get rpTotal;

  /// No description provided for @rpPlanRemainder.
  ///
  /// In ru, this message translates to:
  /// **'Остаток по плану'**
  String get rpPlanRemainder;

  /// No description provided for @rpByMembers.
  ///
  /// In ru, this message translates to:
  /// **'По участникам'**
  String get rpByMembers;

  /// No description provided for @rpMonthAndWeek.
  ///
  /// In ru, this message translates to:
  /// **'За месяц и за последние 7 дней.'**
  String get rpMonthAndWeek;

  /// No description provided for @rpAnomalies.
  ///
  /// In ru, this message translates to:
  /// **'Аномалии'**
  String get rpAnomalies;

  /// No description provided for @rpAnomaliesDesc.
  ///
  /// In ru, this message translates to:
  /// **'Категории, где траты больше среднего за 3 месяца более чем в 1,4 раза.'**
  String get rpAnomaliesDesc;

  /// No description provided for @rpAvgMonthly.
  ///
  /// In ru, this message translates to:
  /// **'Обычно {amount} в месяц'**
  String rpAvgMonthly(Object amount);

  /// No description provided for @rpFocus.
  ///
  /// In ru, this message translates to:
  /// **'Фокус'**
  String get rpFocus;

  /// No description provided for @rpToday.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get rpToday;

  /// No description provided for @rpThisWeek.
  ///
  /// In ru, this message translates to:
  /// **'За неделю'**
  String get rpThisWeek;

  /// No description provided for @rpStreak.
  ///
  /// In ru, this message translates to:
  /// **'Серия'**
  String get rpStreak;

  /// No description provided for @rpSessionsToday.
  ///
  /// In ru, this message translates to:
  /// **'Сессий сегодня'**
  String get rpSessionsToday;

  /// No description provided for @rpMonthlySummary.
  ///
  /// In ru, this message translates to:
  /// **'Итоги месяца'**
  String get rpMonthlySummary;

  /// No description provided for @rpMonthClosing.
  ///
  /// In ru, this message translates to:
  /// **'Закрытие месяца'**
  String get rpMonthClosing;

  /// No description provided for @rpMonthClosingDesc.
  ///
  /// In ru, this message translates to:
  /// **'Неоплаченные платежи, перерасходы и задачи'**
  String get rpMonthClosingDesc;

  /// No description provided for @rpYearlyOverview.
  ///
  /// In ru, this message translates to:
  /// **'Годовой обзор'**
  String get rpYearlyOverview;

  /// No description provided for @rpYearlyOverviewDesc.
  ///
  /// In ru, this message translates to:
  /// **'Месяцы и категории за {year} год'**
  String rpYearlyOverviewDesc(Object year);

  /// No description provided for @rpExportCsv.
  ///
  /// In ru, this message translates to:
  /// **'Экспорт CSV'**
  String get rpExportCsv;

  /// No description provided for @rpExportCsvDesc.
  ///
  /// In ru, this message translates to:
  /// **'Операции за {month}'**
  String rpExportCsvDesc(Object month);

  /// No description provided for @rpWeekSpent.
  ///
  /// In ru, this message translates to:
  /// **'−{week} за неделю · −{month} за месяц'**
  String rpWeekSpent(Object month, Object week);

  /// No description provided for @rpOverspendAmount.
  ///
  /// In ru, this message translates to:
  /// **'Превышение: {amount}'**
  String rpOverspendAmount(Object amount);

  /// No description provided for @mpFreeToSpend.
  ///
  /// In ru, this message translates to:
  /// **'Свободно к трате'**
  String get mpFreeToSpend;

  /// No description provided for @mpExpectedIncome.
  ///
  /// In ru, this message translates to:
  /// **'Ожидаемые доходы'**
  String get mpExpectedIncome;

  /// No description provided for @mpMandatory.
  ///
  /// In ru, this message translates to:
  /// **'Обязательные'**
  String get mpMandatory;

  /// No description provided for @mpCategoryLimits.
  ///
  /// In ru, this message translates to:
  /// **'Лимиты категорий'**
  String get mpCategoryLimits;

  /// No description provided for @mpSavings.
  ///
  /// In ru, this message translates to:
  /// **'Накопления'**
  String get mpSavings;

  /// No description provided for @mpReserves.
  ///
  /// In ru, this message translates to:
  /// **'Резервы'**
  String get mpReserves;

  /// No description provided for @mpRemainingToSpend.
  ///
  /// In ru, this message translates to:
  /// **'Осталось потратить'**
  String get mpRemainingToSpend;

  /// No description provided for @mpCanPerDay.
  ///
  /// In ru, this message translates to:
  /// **'Можно в день'**
  String get mpCanPerDay;

  /// No description provided for @mpOverspend.
  ///
  /// In ru, this message translates to:
  /// **'Перерасход: {amount}'**
  String mpOverspend(Object amount);

  /// No description provided for @mpAddAvgLimits.
  ///
  /// In ru, this message translates to:
  /// **'Добавить лимиты по средним за 6 месяцев'**
  String get mpAddAvgLimits;

  /// No description provided for @mpSaveAsTemplate.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить как шаблон на каждый месяц'**
  String get mpSaveAsTemplate;

  /// No description provided for @mpApplyTemplate.
  ///
  /// In ru, this message translates to:
  /// **'Применить шаблон к этому месяцу'**
  String get mpApplyTemplate;

  /// No description provided for @mpCloseMonth.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть месяц / перенести остаток'**
  String get mpCloseMonth;

  /// No description provided for @mpAddReserve.
  ///
  /// In ru, this message translates to:
  /// **'Добавить резерв (годовая сумма / 12)'**
  String get mpAddReserve;

  /// No description provided for @mpBalanceAccounts.
  ///
  /// In ru, this message translates to:
  /// **'Баланс, счета и последние операции'**
  String get mpBalanceAccounts;

  /// No description provided for @mpExpectedIncomeSec.
  ///
  /// In ru, this message translates to:
  /// **'Ожидаемые доходы'**
  String get mpExpectedIncomeSec;

  /// No description provided for @mpMandatoryPayments.
  ///
  /// In ru, this message translates to:
  /// **'Обязательные платежи'**
  String get mpMandatoryPayments;

  /// No description provided for @mpCategoryLimitsSec.
  ///
  /// In ru, this message translates to:
  /// **'Лимиты по категориям'**
  String get mpCategoryLimitsSec;

  /// No description provided for @mpSavingsSec.
  ///
  /// In ru, this message translates to:
  /// **'Накопления'**
  String get mpSavingsSec;

  /// No description provided for @mpReservesSec.
  ///
  /// In ru, this message translates to:
  /// **'Резервы'**
  String get mpReservesSec;

  /// No description provided for @mpReconciliation.
  ///
  /// In ru, this message translates to:
  /// **'Сверка плана и факта'**
  String get mpReconciliation;

  /// No description provided for @mpIncome.
  ///
  /// In ru, this message translates to:
  /// **'Доходы'**
  String get mpIncome;

  /// No description provided for @mpCategories.
  ///
  /// In ru, this message translates to:
  /// **'Категории'**
  String get mpCategories;

  /// No description provided for @mpSavings2.
  ///
  /// In ru, this message translates to:
  /// **'Накопления'**
  String get mpSavings2;

  /// No description provided for @mpPlanTitle.
  ///
  /// In ru, this message translates to:
  /// **'План {month}'**
  String mpPlanTitle(Object month);

  /// No description provided for @mpNoLines.
  ///
  /// In ru, this message translates to:
  /// **'Нет строк'**
  String get mpNoLines;

  /// No description provided for @mpAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить'**
  String get mpAdd;

  /// No description provided for @mpLineSummary.
  ///
  /// In ru, this message translates to:
  /// **'План: {planned} · Факт: {actual}'**
  String mpLineSummary(Object actual, Object planned);

  /// No description provided for @mpDeleteLineQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить строку плана?'**
  String get mpDeleteLineQ;

  /// No description provided for @mpDeleteLineDesc.
  ///
  /// In ru, this message translates to:
  /// **'Строка плана будет удалена.'**
  String get mpDeleteLineDesc;

  /// No description provided for @mpCopyLastMonth.
  ///
  /// In ru, this message translates to:
  /// **'Копировать прошлый месяц'**
  String get mpCopyLastMonth;

  /// No description provided for @mpRollover.
  ///
  /// In ru, this message translates to:
  /// **'Перенести остаток'**
  String get mpRollover;

  /// No description provided for @mpRolloverDone.
  ///
  /// In ru, this message translates to:
  /// **'Остаток перенесён в следующий месяц'**
  String get mpRolloverDone;

  /// No description provided for @mpNoTemplate.
  ///
  /// In ru, this message translates to:
  /// **'Шаблон не создан'**
  String get mpNoTemplate;

  /// No description provided for @mpNoTemplateDesc.
  ///
  /// In ru, this message translates to:
  /// **'Сначала добавьте строки плана на этот месяц.'**
  String get mpNoTemplateDesc;

  /// No description provided for @mpSaveTemplateQ.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить как шаблон?'**
  String get mpSaveTemplateQ;

  /// No description provided for @mpSaveTemplateDesc.
  ///
  /// In ru, this message translates to:
  /// **'Строки этого месяца будут автоматически применяться к каждому новому месяцу.'**
  String get mpSaveTemplateDesc;

  /// No description provided for @mpTemplateSaved.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет сохранён как шаблон и будет применяться к каждому новому месяцу.'**
  String get mpTemplateSaved;

  /// No description provided for @mpApplyTemplateDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get mpApplyTemplateDone;

  /// No description provided for @mpApplyTemplateResult.
  ///
  /// In ru, this message translates to:
  /// **'Шаблон пуст или все строки уже есть в этом месяце.'**
  String get mpApplyTemplateResult;

  /// No description provided for @mpApplyTemplateAdded.
  ///
  /// In ru, this message translates to:
  /// **'Добавлено строк из шаблона: {added}'**
  String mpApplyTemplateAdded(Object added);

  /// No description provided for @mpAvgLimitsDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get mpAvgLimitsDone;

  /// No description provided for @mpAvgLimitsNone.
  ///
  /// In ru, this message translates to:
  /// **'Новых лимитов не добавлено (уже есть или нет данных)'**
  String get mpAvgLimitsNone;

  /// No description provided for @mpAvgLimitsAdded.
  ///
  /// In ru, this message translates to:
  /// **'Добавлено лимитов: {added}'**
  String mpAvgLimitsAdded(Object added);

  /// No description provided for @mpCloseMonthQ.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть месяц?'**
  String get mpCloseMonthQ;

  /// No description provided for @mpCloseMonthDesc.
  ///
  /// In ru, this message translates to:
  /// **'Свободно: {free}, остаток: {remaining}. Остаток будет перенесён в следующий месяц.'**
  String mpCloseMonthDesc(Object free, Object remaining);

  /// No description provided for @mpMonthClosed.
  ///
  /// In ru, this message translates to:
  /// **'Месяц закрыт'**
  String get mpMonthClosed;

  /// No description provided for @mpMonthClosedDesc.
  ///
  /// In ru, this message translates to:
  /// **'План следующего месяца подготовлен'**
  String get mpMonthClosedDesc;

  /// No description provided for @mpReserveAnnualTitle.
  ///
  /// In ru, this message translates to:
  /// **'Годовая сумма резерва'**
  String get mpReserveAnnualTitle;

  /// No description provided for @mpReserveHint.
  ///
  /// In ru, this message translates to:
  /// **'Например, 120000'**
  String get mpReserveHint;

  /// No description provided for @mpCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get mpCancel;

  /// No description provided for @mpCreate.
  ///
  /// In ru, this message translates to:
  /// **'Создать'**
  String get mpCreate;

  /// No description provided for @mpReserveCreated.
  ///
  /// In ru, this message translates to:
  /// **'Резерв {monthly} будет добавляться автоматически в каждый месяц'**
  String mpReserveCreated(Object monthly);

  /// No description provided for @mcRolloverQ.
  ///
  /// In ru, this message translates to:
  /// **'Перенести остатки?'**
  String get mcRolloverQ;

  /// No description provided for @mcRolloverDesc.
  ///
  /// In ru, this message translates to:
  /// **'В следующий месяц уйдёт {count} {budgetWord} с увеличенным лимитом.'**
  String mcRolloverDesc(Object budgetWord, Object count);

  /// No description provided for @mcRollover.
  ///
  /// In ru, this message translates to:
  /// **'Перенести'**
  String get mcRollover;

  /// No description provided for @mcRolloverDone.
  ///
  /// In ru, this message translates to:
  /// **'Перенос выполнен'**
  String get mcRolloverDone;

  /// No description provided for @mcRolloverAdded.
  ///
  /// In ru, this message translates to:
  /// **'Добавлено {amount} к лимитам следующего месяца.'**
  String mcRolloverAdded(Object amount);

  /// No description provided for @mcRolloverNone.
  ///
  /// In ru, this message translates to:
  /// **'Все лимиты уже перенесены.'**
  String get mcRolloverNone;

  /// No description provided for @mcUnpaidRecurring.
  ///
  /// In ru, this message translates to:
  /// **'Осталось неоплаченных регулярных платежей: {count} на {amount}.'**
  String mcUnpaidRecurring(Object amount, Object count);

  /// No description provided for @mcTotalBudget.
  ///
  /// In ru, this message translates to:
  /// **'общий бюджет'**
  String get mcTotalBudget;

  /// No description provided for @mcBudgetOverspent.
  ///
  /// In ru, this message translates to:
  /// **'Превышен бюджет в категориях: {names}. Сократите траты до конца месяца.'**
  String mcBudgetOverspent(Object names);

  /// No description provided for @mcUnclosedTasks.
  ///
  /// In ru, this message translates to:
  /// **'Не закрыто приоритетных задач: {count}. Сфокусируйтесь на них до окончания месяца.'**
  String mcUnclosedTasks(Object count);

  /// No description provided for @mcIncomeBelowExpenses.
  ///
  /// In ru, this message translates to:
  /// **'Расходы превысили доходы за месяц. Проверьте крупные траты.'**
  String get mcIncomeBelowExpenses;

  /// No description provided for @mcExpensesGrew.
  ///
  /// In ru, this message translates to:
  /// **'Расходы выросли относительно прошлого месяца на {percent}%.'**
  String mcExpensesGrew(Object percent);

  /// No description provided for @mcMonthClosedOk.
  ///
  /// In ru, this message translates to:
  /// **'Месяц закрыт без критических отклонений. Можно переносить план на следующий месяц.'**
  String get mcMonthClosedOk;

  /// No description provided for @mcTitle.
  ///
  /// In ru, this message translates to:
  /// **'Итоги месяца'**
  String get mcTitle;

  /// No description provided for @mcClosingSummary.
  ///
  /// In ru, this message translates to:
  /// **'Сводка закрытия'**
  String get mcClosingSummary;

  /// No description provided for @mcClosingDesc.
  ///
  /// In ru, this message translates to:
  /// **'Неоплаченные платежи, перерасходы, задачи и бюджет vs факт.'**
  String get mcClosingDesc;

  /// No description provided for @mcMoney.
  ///
  /// In ru, this message translates to:
  /// **'Деньги'**
  String get mcMoney;

  /// No description provided for @mcIncome.
  ///
  /// In ru, this message translates to:
  /// **'Доходы'**
  String get mcIncome;

  /// No description provided for @mcExpenses.
  ///
  /// In ru, this message translates to:
  /// **'Расходы'**
  String get mcExpenses;

  /// No description provided for @mcBalance.
  ///
  /// In ru, this message translates to:
  /// **'Баланс'**
  String get mcBalance;

  /// No description provided for @mcIncomeVsLast.
  ///
  /// In ru, this message translates to:
  /// **'Доходы к прошлому месяцу'**
  String get mcIncomeVsLast;

  /// No description provided for @mcExpensesVsLast.
  ///
  /// In ru, this message translates to:
  /// **'Расходы к прошлому месяцу'**
  String get mcExpensesVsLast;

  /// No description provided for @mcBudgetVsActual.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет и факт'**
  String get mcBudgetVsActual;

  /// No description provided for @mcPlanIncome.
  ///
  /// In ru, this message translates to:
  /// **'План доходов'**
  String get mcPlanIncome;

  /// No description provided for @mcPlanExpenses.
  ///
  /// In ru, this message translates to:
  /// **'План расходов'**
  String get mcPlanExpenses;

  /// No description provided for @mcActualExpenses.
  ///
  /// In ru, this message translates to:
  /// **'Факт расходов'**
  String get mcActualExpenses;

  /// No description provided for @mcFreeToSpend.
  ///
  /// In ru, this message translates to:
  /// **'Свободно к тратам'**
  String get mcFreeToSpend;

  /// No description provided for @mcOverspend.
  ///
  /// In ru, this message translates to:
  /// **'Перерасход'**
  String get mcOverspend;

  /// No description provided for @mcUnpaidPayments.
  ///
  /// In ru, this message translates to:
  /// **'Неоплаченные платежи'**
  String get mcUnpaidPayments;

  /// No description provided for @mcBudgetOverspend.
  ///
  /// In ru, this message translates to:
  /// **'Перерасход бюджета'**
  String get mcBudgetOverspend;

  /// No description provided for @mcTotalBudget2.
  ///
  /// In ru, this message translates to:
  /// **'Общий бюджет'**
  String get mcTotalBudget2;

  /// No description provided for @mcUrgent.
  ///
  /// In ru, this message translates to:
  /// **'Срочная'**
  String get mcUrgent;

  /// No description provided for @mcHighPriority.
  ///
  /// In ru, this message translates to:
  /// **'Высокий приоритет'**
  String get mcHighPriority;

  /// No description provided for @mcRecommendations.
  ///
  /// In ru, this message translates to:
  /// **'Рекомендации'**
  String get mcRecommendations;

  /// No description provided for @mcRolloverTitle.
  ///
  /// In ru, this message translates to:
  /// **'Перенос остатков'**
  String get mcRolloverTitle;

  /// No description provided for @mcRolloverDesc2.
  ///
  /// In ru, this message translates to:
  /// **'Бюджеты с включённым переносом получают новый лимит в следующем месяце: обычный плюс неиспользованный остаток. Повторный перенос за тот же месяц ничего не задублирует.'**
  String get mcRolloverDesc2;

  /// No description provided for @mcNothingToRollover.
  ///
  /// In ru, this message translates to:
  /// **'Нечего переносить'**
  String get mcNothingToRollover;

  /// No description provided for @mcNothingToRolloverDesc.
  ///
  /// In ru, this message translates to:
  /// **'Включите «Переносить остаток» в бюджете'**
  String get mcNothingToRolloverDesc;

  /// No description provided for @mcRolloverLine.
  ///
  /// In ru, this message translates to:
  /// **'{type}: {name}\nЛимит {limit}'**
  String mcRolloverLine(Object limit, Object name, Object type);

  /// No description provided for @mcRolloverAction.
  ///
  /// In ru, this message translates to:
  /// **'Перенести {amount}'**
  String mcRolloverAction(Object amount);

  /// No description provided for @tdQuickTask.
  ///
  /// In ru, this message translates to:
  /// **'Быстрое дело'**
  String get tdQuickTask;

  /// No description provided for @tdQuickTaskHint.
  ///
  /// In ru, this message translates to:
  /// **'Что нужно сделать?'**
  String get tdQuickTaskHint;

  /// No description provided for @tdAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить'**
  String get tdAdd;

  /// No description provided for @tdCancelSessionQ.
  ///
  /// In ru, this message translates to:
  /// **'Отменить сессию?'**
  String get tdCancelSessionQ;

  /// No description provided for @tdCancelSessionDesc.
  ///
  /// In ru, this message translates to:
  /// **'Прогресс не будет сохранён.'**
  String get tdCancelSessionDesc;

  /// No description provided for @tdCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отменить'**
  String get tdCancel;

  /// No description provided for @tdSessionTask.
  ///
  /// In ru, this message translates to:
  /// **'Задача для сессии'**
  String get tdSessionTask;

  /// No description provided for @tdNoTask.
  ///
  /// In ru, this message translates to:
  /// **'Без задачи'**
  String get tdNoTask;

  /// No description provided for @tdTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get tdTitle;

  /// No description provided for @tdQuickAction.
  ///
  /// In ru, this message translates to:
  /// **'Быстрое дело'**
  String get tdQuickAction;

  /// No description provided for @tdOverdue.
  ///
  /// In ru, this message translates to:
  /// **'Просрочено · {date}'**
  String tdOverdue(Object date);

  /// No description provided for @tdMove.
  ///
  /// In ru, this message translates to:
  /// **'Перенести'**
  String get tdMove;

  /// No description provided for @tdDueToday.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня ({count})'**
  String tdDueToday(Object count);

  /// No description provided for @tdNoDate.
  ///
  /// In ru, this message translates to:
  /// **'Без даты ({count})'**
  String tdNoDate(Object count);

  /// No description provided for @tdTomorrow.
  ///
  /// In ru, this message translates to:
  /// **'Завтра, 19:00'**
  String get tdTomorrow;

  /// No description provided for @tdDailyGoal.
  ///
  /// In ru, this message translates to:
  /// **'Дневная цель'**
  String get tdDailyGoal;

  /// No description provided for @tdOfGoal.
  ///
  /// In ru, this message translates to:
  /// **'из {goal}'**
  String tdOfGoal(Object goal);

  /// No description provided for @tdProgressBarLabel.
  ///
  /// In ru, this message translates to:
  /// **'Дневная цель'**
  String get tdProgressBarLabel;

  /// No description provided for @tdLoadToday.
  ///
  /// In ru, this message translates to:
  /// **'Нагрузка на сегодня: {hours} ч'**
  String tdLoadToday(Object hours);

  /// No description provided for @tdReminder1.
  ///
  /// In ru, this message translates to:
  /// **'напоминание'**
  String get tdReminder1;

  /// No description provided for @tdReminder2.
  ///
  /// In ru, this message translates to:
  /// **'напоминания'**
  String get tdReminder2;

  /// No description provided for @tdReminderMany.
  ///
  /// In ru, this message translates to:
  /// **'напоминаний'**
  String get tdReminderMany;

  /// No description provided for @tdMissedReminders.
  ///
  /// In ru, this message translates to:
  /// **'Пропущено {count} {word}'**
  String tdMissedReminders(Object count, Object word);

  /// No description provided for @tdCheckForgotten.
  ///
  /// In ru, this message translates to:
  /// **'Проверьте, что не забыли'**
  String get tdCheckForgotten;

  /// No description provided for @tdFocusSession.
  ///
  /// In ru, this message translates to:
  /// **'Сессия фокуса'**
  String get tdFocusSession;

  /// No description provided for @tdParams.
  ///
  /// In ru, this message translates to:
  /// **'Параметры'**
  String get tdParams;

  /// No description provided for @tdTaskLabel.
  ///
  /// In ru, this message translates to:
  /// **'Задача'**
  String get tdTaskLabel;

  /// No description provided for @tdSessionThemeHint.
  ///
  /// In ru, this message translates to:
  /// **'Тема сессии'**
  String get tdSessionThemeHint;

  /// No description provided for @tdSessionTagHint.
  ///
  /// In ru, this message translates to:
  /// **'Тег (например, работа)'**
  String get tdSessionTagHint;

  /// No description provided for @tdSessionNoteHint.
  ///
  /// In ru, this message translates to:
  /// **'Заметка (необязательно)'**
  String get tdSessionNoteHint;

  /// No description provided for @tdFreeMode.
  ///
  /// In ru, this message translates to:
  /// **'Свободный'**
  String get tdFreeMode;

  /// No description provided for @tdTimerMode.
  ///
  /// In ru, this message translates to:
  /// **'Таймер'**
  String get tdTimerMode;

  /// No description provided for @tdMinutes.
  ///
  /// In ru, this message translates to:
  /// **'{minutes} мин'**
  String tdMinutes(Object minutes);

  /// No description provided for @tdStartSession.
  ///
  /// In ru, this message translates to:
  /// **'Начать сессию'**
  String get tdStartSession;

  /// No description provided for @tdFreeModeLabel.
  ///
  /// In ru, this message translates to:
  /// **'Свободный режим'**
  String get tdFreeModeLabel;

  /// No description provided for @tdTimerLabel.
  ///
  /// In ru, this message translates to:
  /// **'{minutes} мин · {task}'**
  String tdTimerLabel(Object minutes, Object task);

  /// No description provided for @tdProgressSemantic.
  ///
  /// In ru, this message translates to:
  /// **'Прогресс сессии'**
  String get tdProgressSemantic;

  /// No description provided for @tdPause.
  ///
  /// In ru, this message translates to:
  /// **'Пауза'**
  String get tdPause;

  /// No description provided for @tdStop.
  ///
  /// In ru, this message translates to:
  /// **'Стоп'**
  String get tdStop;

  /// No description provided for @tdResume.
  ///
  /// In ru, this message translates to:
  /// **'Продолжить'**
  String get tdResume;

  /// No description provided for @tdAbort.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get tdAbort;

  /// No description provided for @tdMoreInTasks.
  ///
  /// In ru, this message translates to:
  /// **'Ещё {hidden} — в разделе «Задачи».'**
  String tdMoreInTasks(Object hidden);

  /// No description provided for @tdDuration.
  ///
  /// In ru, this message translates to:
  /// **'Длительность'**
  String get tdDuration;

  /// No description provided for @tdMarkDone.
  ///
  /// In ru, this message translates to:
  /// **'Отметить выполненной: {title}'**
  String tdMarkDone(Object title);

  /// No description provided for @mcRolloverLimit.
  ///
  /// In ru, this message translates to:
  /// **'Лимит {limit}'**
  String mcRolloverLimit(Object limit);

  /// No description provided for @tdNewTask.
  ///
  /// In ru, this message translates to:
  /// **'Новая задача'**
  String get tdNewTask;

  /// No description provided for @tdDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get tdDone;

  /// No description provided for @tdPriority.
  ///
  /// In ru, this message translates to:
  /// **'Приоритет'**
  String get tdPriority;

  /// No description provided for @tdStatus.
  ///
  /// In ru, this message translates to:
  /// **'Статус'**
  String get tdStatus;

  /// No description provided for @tdProject.
  ///
  /// In ru, this message translates to:
  /// **'Проект'**
  String get tdProject;

  /// No description provided for @tdNoProject.
  ///
  /// In ru, this message translates to:
  /// **'Без проекта'**
  String get tdNoProject;

  /// No description provided for @tdNewProject.
  ///
  /// In ru, this message translates to:
  /// **'Новый проект'**
  String get tdNewProject;

  /// No description provided for @tdNewProjectHint.
  ///
  /// In ru, this message translates to:
  /// **'Название проекта'**
  String get tdNewProjectHint;

  /// No description provided for @tdCreate.
  ///
  /// In ru, this message translates to:
  /// **'Создать'**
  String get tdCreate;

  /// No description provided for @tdAssignee.
  ///
  /// In ru, this message translates to:
  /// **'Ответственный'**
  String get tdAssignee;

  /// No description provided for @tdNoAssignee.
  ///
  /// In ru, this message translates to:
  /// **'Без ответственного'**
  String get tdNoAssignee;

  /// No description provided for @tdParticipantsSummary.
  ///
  /// In ru, this message translates to:
  /// **'Только я'**
  String get tdParticipantsSummary;

  /// No description provided for @tdNoParticipants.
  ///
  /// In ru, this message translates to:
  /// **'Нет участников'**
  String get tdNoParticipants;

  /// No description provided for @tdAddPeopleFirst.
  ///
  /// In ru, this message translates to:
  /// **'Сначала добавьте людей в разделе «Семья».'**
  String get tdAddPeopleFirst;

  /// No description provided for @tdDeadline.
  ///
  /// In ru, this message translates to:
  /// **'Дедлайн'**
  String get tdDeadline;

  /// No description provided for @tdToday.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня, 19:00'**
  String get tdToday;

  /// No description provided for @tdWeek.
  ///
  /// In ru, this message translates to:
  /// **'Через 7 дней'**
  String get tdWeek;

  /// No description provided for @tdClearDeadline.
  ///
  /// In ru, this message translates to:
  /// **'Убрать дедлайн'**
  String get tdClearDeadline;

  /// No description provided for @tdPickDateTime.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать дату и время'**
  String get tdPickDateTime;

  /// No description provided for @tdDeadlineTitle.
  ///
  /// In ru, this message translates to:
  /// **'Дедлайн'**
  String get tdDeadlineTitle;

  /// No description provided for @tdDurationHint.
  ///
  /// In ru, this message translates to:
  /// **'Минуты'**
  String get tdDurationHint;

  /// No description provided for @tdRepeat.
  ///
  /// In ru, this message translates to:
  /// **'Повторение'**
  String get tdRepeat;

  /// No description provided for @tdNone.
  ///
  /// In ru, this message translates to:
  /// **'Не повторяется'**
  String get tdNone;

  /// No description provided for @tdDaily.
  ///
  /// In ru, this message translates to:
  /// **'Ежедневно'**
  String get tdDaily;

  /// No description provided for @tdWeekly.
  ///
  /// In ru, this message translates to:
  /// **'Еженедельно'**
  String get tdWeekly;

  /// No description provided for @tdMonthly.
  ///
  /// In ru, this message translates to:
  /// **'Ежемесячно'**
  String get tdMonthly;

  /// No description provided for @tdYearly.
  ///
  /// In ru, this message translates to:
  /// **'Ежегодно'**
  String get tdYearly;

  /// No description provided for @tdWeekdays.
  ///
  /// In ru, this message translates to:
  /// **'По будням'**
  String get tdWeekdays;

  /// No description provided for @tdEveryNDays.
  ///
  /// In ru, this message translates to:
  /// **'Каждые N дней'**
  String get tdEveryNDays;

  /// No description provided for @tdEveryNDaysTitle.
  ///
  /// In ru, this message translates to:
  /// **'Каждые N дней'**
  String get tdEveryNDaysTitle;

  /// No description provided for @tdDaysHint.
  ///
  /// In ru, this message translates to:
  /// **'Количество дней'**
  String get tdDaysHint;

  /// No description provided for @tdRepeatMode.
  ///
  /// In ru, this message translates to:
  /// **'Режим повторения'**
  String get tdRepeatMode;

  /// No description provided for @tdBySchedule.
  ///
  /// In ru, this message translates to:
  /// **'По расписанию'**
  String get tdBySchedule;

  /// No description provided for @tdAfterCompletion.
  ///
  /// In ru, this message translates to:
  /// **'Через N после выполнения'**
  String get tdAfterCompletion;

  /// No description provided for @tdEnd.
  ///
  /// In ru, this message translates to:
  /// **'Окончание'**
  String get tdEnd;

  /// No description provided for @tdEndDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата'**
  String get tdEndDate;

  /// No description provided for @tdEndCount.
  ///
  /// In ru, this message translates to:
  /// **'Количество'**
  String get tdEndCount;

  /// No description provided for @tdNever.
  ///
  /// In ru, this message translates to:
  /// **'Никогда'**
  String get tdNever;

  /// No description provided for @tdRepeatUntil.
  ///
  /// In ru, this message translates to:
  /// **'Повторять до'**
  String get tdRepeatUntil;

  /// No description provided for @tdRepeatCount.
  ///
  /// In ru, this message translates to:
  /// **'Сколько повторов'**
  String get tdRepeatCount;

  /// No description provided for @tdCountHint.
  ///
  /// In ru, this message translates to:
  /// **'Число'**
  String get tdCountHint;

  /// No description provided for @tdReminder.
  ///
  /// In ru, this message translates to:
  /// **'Напоминание'**
  String get tdReminder;

  /// No description provided for @tdAtDue.
  ///
  /// In ru, this message translates to:
  /// **'В момент срока'**
  String get tdAtDue;

  /// No description provided for @td5Min.
  ///
  /// In ru, this message translates to:
  /// **'За 5 минут'**
  String get td5Min;

  /// No description provided for @td15Min.
  ///
  /// In ru, this message translates to:
  /// **'За 15 минут'**
  String get td15Min;

  /// No description provided for @td30Min.
  ///
  /// In ru, this message translates to:
  /// **'За 30 минут'**
  String get td30Min;

  /// No description provided for @td1Hour.
  ///
  /// In ru, this message translates to:
  /// **'За 1 час'**
  String get td1Hour;

  /// No description provided for @td1Day.
  ///
  /// In ru, this message translates to:
  /// **'За 1 день'**
  String get td1Day;

  /// No description provided for @tdCustomReminder.
  ///
  /// In ru, this message translates to:
  /// **'Своя дата и время'**
  String get tdCustomReminder;

  /// No description provided for @tdRemindAt.
  ///
  /// In ru, this message translates to:
  /// **'Напомнить'**
  String get tdRemindAt;

  /// No description provided for @tdSnooze.
  ///
  /// In ru, this message translates to:
  /// **'Отложить на'**
  String get tdSnooze;

  /// No description provided for @td10Min.
  ///
  /// In ru, this message translates to:
  /// **'10 минут'**
  String get td10Min;

  /// No description provided for @td1HourSnooze.
  ///
  /// In ru, this message translates to:
  /// **'1 час'**
  String get td1HourSnooze;

  /// No description provided for @tdEvening.
  ///
  /// In ru, this message translates to:
  /// **'Вечером'**
  String get tdEvening;

  /// No description provided for @tdTomorrowMorning.
  ///
  /// In ru, this message translates to:
  /// **'Завтра утром'**
  String get tdTomorrowMorning;

  /// No description provided for @tdSubtask.
  ///
  /// In ru, this message translates to:
  /// **'Подзадача'**
  String get tdSubtask;

  /// No description provided for @tdSubtaskHint.
  ///
  /// In ru, this message translates to:
  /// **'Название'**
  String get tdSubtaskHint;

  /// No description provided for @tdRename.
  ///
  /// In ru, this message translates to:
  /// **'Переименовать'**
  String get tdRename;

  /// No description provided for @tdMoveUp.
  ///
  /// In ru, this message translates to:
  /// **'Переместить вверх'**
  String get tdMoveUp;

  /// No description provided for @tdMoveDown.
  ///
  /// In ru, this message translates to:
  /// **'Переместить вниз'**
  String get tdMoveDown;

  /// No description provided for @tdDeleteSubtask.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get tdDeleteSubtask;

  /// No description provided for @tdNewTag.
  ///
  /// In ru, this message translates to:
  /// **'Новый тег'**
  String get tdNewTag;

  /// No description provided for @tdNewTagHint.
  ///
  /// In ru, this message translates to:
  /// **'Название тега'**
  String get tdNewTagHint;

  /// No description provided for @tdDeleteTaskQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить задачу?'**
  String get tdDeleteTaskQ;

  /// No description provided for @tdDeleteTaskDesc.
  ///
  /// In ru, this message translates to:
  /// **'Подзадачи и связи будут удалены.'**
  String get tdDeleteTaskDesc;

  /// No description provided for @tdDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get tdDelete;

  /// No description provided for @tdCopyTitle.
  ///
  /// In ru, this message translates to:
  /// **'{title} (копия)'**
  String tdCopyTitle(Object title);

  /// No description provided for @tdTaskBudget.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет задачи'**
  String get tdTaskBudget;

  /// No description provided for @tdChangeBudget.
  ///
  /// In ru, this message translates to:
  /// **'Изменить бюджет'**
  String get tdChangeBudget;

  /// No description provided for @tdBudgetHint.
  ///
  /// In ru, this message translates to:
  /// **'Сумма'**
  String get tdBudgetHint;

  /// No description provided for @tdDeleteBudgetQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить бюджет задачи?'**
  String get tdDeleteBudgetQ;

  /// No description provided for @tdDeleteBudgetDesc.
  ///
  /// In ru, this message translates to:
  /// **'Сумма перестанет учитываться в бюджете задач.'**
  String get tdDeleteBudgetDesc;

  /// No description provided for @tdNoAccount.
  ///
  /// In ru, this message translates to:
  /// **'Нет счёта'**
  String get tdNoAccount;

  /// No description provided for @tdCreateAccountFirst.
  ///
  /// In ru, this message translates to:
  /// **'Сначала создайте счёт в разделе «Финансы».'**
  String get tdCreateAccountFirst;

  /// No description provided for @tdTaskTitle.
  ///
  /// In ru, this message translates to:
  /// **'Задача'**
  String get tdTaskTitle;

  /// No description provided for @tdBudgetNote.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет задачи: {title}'**
  String tdBudgetNote(Object title);

  /// No description provided for @tdNoDeadline.
  ///
  /// In ru, this message translates to:
  /// **'Нет'**
  String get tdNoDeadline;

  /// No description provided for @tdUntilDate.
  ///
  /// In ru, this message translates to:
  /// **'до {day}.{month}.{year}'**
  String tdUntilDate(Object day, Object month, Object year);

  /// No description provided for @tdRepeatProgress.
  ///
  /// In ru, this message translates to:
  /// **'{done}/{total} повторов'**
  String tdRepeatProgress(Object done, Object total);

  /// No description provided for @tdRepeatInfinite.
  ///
  /// In ru, this message translates to:
  /// **'бесконечно'**
  String get tdRepeatInfinite;

  /// No description provided for @tdSubtaskProgress.
  ///
  /// In ru, this message translates to:
  /// **'{done} из {total}'**
  String tdSubtaskProgress(Object done, Object total);

  /// No description provided for @tdSubtaskActions.
  ///
  /// In ru, this message translates to:
  /// **'Действия с подзадачей'**
  String get tdSubtaskActions;

  /// No description provided for @tdAddSubtask.
  ///
  /// In ru, this message translates to:
  /// **'Новая подзадача'**
  String get tdAddSubtask;

  /// No description provided for @tdDescription.
  ///
  /// In ru, this message translates to:
  /// **'Описание'**
  String get tdDescription;

  /// No description provided for @tdDescriptionHint.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте детали, ссылки или шаги'**
  String get tdDescriptionHint;

  /// No description provided for @tdDescriptionLabel.
  ///
  /// In ru, this message translates to:
  /// **'Описание задачи'**
  String get tdDescriptionLabel;

  /// No description provided for @tdTags.
  ///
  /// In ru, this message translates to:
  /// **'Теги'**
  String get tdTags;

  /// No description provided for @tdTagSearch.
  ///
  /// In ru, this message translates to:
  /// **'Найти или создать тег'**
  String get tdTagSearch;

  /// No description provided for @tdAddTag.
  ///
  /// In ru, this message translates to:
  /// **'Новый тег'**
  String get tdAddTag;

  /// No description provided for @tdBudget.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет'**
  String get tdBudget;

  /// No description provided for @tdNoBudget.
  ///
  /// In ru, this message translates to:
  /// **'Бюджет не задан'**
  String get tdNoBudget;

  /// No description provided for @tdWillEnterBudget.
  ///
  /// In ru, this message translates to:
  /// **'Задача попадёт в бюджет задач'**
  String get tdWillEnterBudget;

  /// No description provided for @tdPaid.
  ///
  /// In ru, this message translates to:
  /// **'Оплачено — расход записан'**
  String get tdPaid;

  /// No description provided for @tdUnpaid.
  ///
  /// In ru, this message translates to:
  /// **'Не оплачено'**
  String get tdUnpaid;

  /// No description provided for @tdRemoveBudget.
  ///
  /// In ru, this message translates to:
  /// **'Удалить бюджет'**
  String get tdRemoveBudget;

  /// No description provided for @tdRepeatSection.
  ///
  /// In ru, this message translates to:
  /// **'Повторение'**
  String get tdRepeatSection;

  /// No description provided for @tdRepeatLabel.
  ///
  /// In ru, this message translates to:
  /// **'Повтор'**
  String get tdRepeatLabel;

  /// No description provided for @tdNextRepeat.
  ///
  /// In ru, this message translates to:
  /// **'Следующий повтор'**
  String get tdNextRepeat;

  /// No description provided for @tdSkipRepeat.
  ///
  /// In ru, this message translates to:
  /// **'Пропустить повтор'**
  String get tdSkipRepeat;

  /// No description provided for @tdReminders.
  ///
  /// In ru, this message translates to:
  /// **'Напоминания'**
  String get tdReminders;

  /// No description provided for @tdRemoveReminder.
  ///
  /// In ru, this message translates to:
  /// **'Удалить напоминание'**
  String get tdRemoveReminder;

  /// No description provided for @tdAddReminder.
  ///
  /// In ru, this message translates to:
  /// **'Добавить напоминание'**
  String get tdAddReminder;

  /// No description provided for @tdSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get tdSave;

  /// No description provided for @tdDuplicate.
  ///
  /// In ru, this message translates to:
  /// **'Дублировать'**
  String get tdDuplicate;

  /// No description provided for @tdArchive.
  ///
  /// In ru, this message translates to:
  /// **'В архив'**
  String get tdArchive;

  /// No description provided for @tdTaskNameHint.
  ///
  /// In ru, this message translates to:
  /// **'Название задачи'**
  String get tdTaskNameHint;

  /// No description provided for @tdTaskNameLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название задачи'**
  String get tdTaskNameLabel;

  /// No description provided for @tdType.
  ///
  /// In ru, this message translates to:
  /// **'Тип'**
  String get tdType;

  /// No description provided for @tdTaskStatus.
  ///
  /// In ru, this message translates to:
  /// **'Статус'**
  String get tdTaskStatus;

  /// No description provided for @tdTaskPriority.
  ///
  /// In ru, this message translates to:
  /// **'Приоритет'**
  String get tdTaskPriority;

  /// No description provided for @tdTaskProject.
  ///
  /// In ru, this message translates to:
  /// **'Проект'**
  String get tdTaskProject;

  /// No description provided for @tdTaskAssignee.
  ///
  /// In ru, this message translates to:
  /// **'Ответственный'**
  String get tdTaskAssignee;

  /// No description provided for @tdUnassigned.
  ///
  /// In ru, this message translates to:
  /// **'Не назначен'**
  String get tdUnassigned;

  /// No description provided for @tdParticipants.
  ///
  /// In ru, this message translates to:
  /// **'Участники'**
  String get tdParticipants;

  /// No description provided for @tdAllDay.
  ///
  /// In ru, this message translates to:
  /// **'Весь день'**
  String get tdAllDay;

  /// No description provided for @tdRemoveDeadline.
  ///
  /// In ru, this message translates to:
  /// **'Убрать дедлайн'**
  String get tdRemoveDeadline;

  /// No description provided for @tdPinned.
  ///
  /// In ru, this message translates to:
  /// **'Закрепить'**
  String get tdPinned;

  /// No description provided for @tdSubtasks.
  ///
  /// In ru, this message translates to:
  /// **'Подзадачи'**
  String get tdSubtasks;

  /// No description provided for @tskProcesses.
  ///
  /// In ru, this message translates to:
  /// **'Процессы'**
  String get tskProcesses;

  /// No description provided for @tskList.
  ///
  /// In ru, this message translates to:
  /// **'Список'**
  String get tskList;

  /// No description provided for @tskCalendar.
  ///
  /// In ru, this message translates to:
  /// **'Календарь'**
  String get tskCalendar;

  /// No description provided for @tskSortManual.
  ///
  /// In ru, this message translates to:
  /// **'Как есть'**
  String get tskSortManual;

  /// No description provided for @tskSortDeadline.
  ///
  /// In ru, this message translates to:
  /// **'По дедлайну'**
  String get tskSortDeadline;

  /// No description provided for @tskSortPriority.
  ///
  /// In ru, this message translates to:
  /// **'По приоритету'**
  String get tskSortPriority;

  /// No description provided for @tskSortProject.
  ///
  /// In ru, this message translates to:
  /// **'По проекту'**
  String get tskSortProject;

  /// No description provided for @tskFilterAll.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get tskFilterAll;

  /// No description provided for @tskFilterToday.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get tskFilterToday;

  /// No description provided for @tskFilterTomorrow.
  ///
  /// In ru, this message translates to:
  /// **'Завтра'**
  String get tskFilterTomorrow;

  /// No description provided for @tskFilterOverdue.
  ///
  /// In ru, this message translates to:
  /// **'Просрочено'**
  String get tskFilterOverdue;

  /// No description provided for @tskFilterNoDate.
  ///
  /// In ru, this message translates to:
  /// **'Без даты'**
  String get tskFilterNoDate;

  /// No description provided for @tskAllStatuses.
  ///
  /// In ru, this message translates to:
  /// **'Все статусы'**
  String get tskAllStatuses;

  /// No description provided for @tskAll.
  ///
  /// In ru, this message translates to:
  /// **'Все'**
  String get tskAll;

  /// No description provided for @tskAdults.
  ///
  /// In ru, this message translates to:
  /// **'Взрослые'**
  String get tskAdults;

  /// No description provided for @tskChildren.
  ///
  /// In ru, this message translates to:
  /// **'Дети'**
  String get tskChildren;

  /// No description provided for @tskFiltersSort.
  ///
  /// In ru, this message translates to:
  /// **'Фильтры и сортировка'**
  String get tskFiltersSort;

  /// No description provided for @tskReset.
  ///
  /// In ru, this message translates to:
  /// **'Сбросить'**
  String get tskReset;

  /// No description provided for @tskFilterStatus.
  ///
  /// In ru, this message translates to:
  /// **'Статус'**
  String get tskFilterStatus;

  /// No description provided for @tskFilterDue.
  ///
  /// In ru, this message translates to:
  /// **'Срок'**
  String get tskFilterDue;

  /// No description provided for @tskFilterAssignee.
  ///
  /// In ru, this message translates to:
  /// **'Ответственный'**
  String get tskFilterAssignee;

  /// No description provided for @tskFilterRole.
  ///
  /// In ru, this message translates to:
  /// **'Роль'**
  String get tskFilterRole;

  /// No description provided for @tskSort.
  ///
  /// In ru, this message translates to:
  /// **'Сортировка'**
  String get tskSort;

  /// No description provided for @tskPriority.
  ///
  /// In ru, this message translates to:
  /// **'Приоритет'**
  String get tskPriority;

  /// No description provided for @tskProjects.
  ///
  /// In ru, this message translates to:
  /// **'Проекты'**
  String get tskProjects;

  /// No description provided for @tskTags.
  ///
  /// In ru, this message translates to:
  /// **'Теги'**
  String get tskTags;

  /// No description provided for @tskDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get tskDone;

  /// No description provided for @tskView.
  ///
  /// In ru, this message translates to:
  /// **'Вид'**
  String get tskView;

  /// No description provided for @tskCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get tskCancel;

  /// No description provided for @tskActionOpen.
  ///
  /// In ru, this message translates to:
  /// **'Открыть'**
  String get tskActionOpen;

  /// No description provided for @tskActionProgress.
  ///
  /// In ru, this message translates to:
  /// **'Взять в работу'**
  String get tskActionProgress;

  /// No description provided for @tskActionDone.
  ///
  /// In ru, this message translates to:
  /// **'Завершить'**
  String get tskActionDone;

  /// No description provided for @tskActionPin.
  ///
  /// In ru, this message translates to:
  /// **'Закрепить'**
  String get tskActionPin;

  /// No description provided for @tskActionUnpin.
  ///
  /// In ru, this message translates to:
  /// **'Открепить'**
  String get tskActionUnpin;

  /// No description provided for @tskActionMove.
  ///
  /// In ru, this message translates to:
  /// **'Переместить'**
  String get tskActionMove;

  /// No description provided for @tskActionDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get tskActionDelete;

  /// No description provided for @tskMoveTask.
  ///
  /// In ru, this message translates to:
  /// **'Переместить задачу'**
  String get tskMoveTask;

  /// No description provided for @tskDeleteTaskQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить задачу?'**
  String get tskDeleteTaskQ;

  /// No description provided for @tskDeleteTaskDesc.
  ///
  /// In ru, this message translates to:
  /// **'«{title}» попадёт в корзину.'**
  String tskDeleteTaskDesc(Object title);

  /// No description provided for @tskDeleteTasksQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить задачи?'**
  String get tskDeleteTasksQ;

  /// No description provided for @tskDeleteTasksDesc.
  ///
  /// In ru, this message translates to:
  /// **'Выбранные задачи попадут в корзину.'**
  String get tskDeleteTasksDesc;

  /// No description provided for @tskNewStatus.
  ///
  /// In ru, this message translates to:
  /// **'Новый статус'**
  String get tskNewStatus;

  /// No description provided for @tskProject.
  ///
  /// In ru, this message translates to:
  /// **'Проект'**
  String get tskProject;

  /// No description provided for @tskNoProject.
  ///
  /// In ru, this message translates to:
  /// **'Без проекта'**
  String get tskNoProject;

  /// No description provided for @tskMergeTasks.
  ///
  /// In ru, this message translates to:
  /// **'Объединить задачи'**
  String get tskMergeTasks;

  /// No description provided for @tskNewTaskName.
  ///
  /// In ru, this message translates to:
  /// **'Название новой задачи'**
  String get tskNewTaskName;

  /// No description provided for @tskNewTask.
  ///
  /// In ru, this message translates to:
  /// **'Новая задача'**
  String get tskNewTask;

  /// No description provided for @tskTaskHint.
  ///
  /// In ru, this message translates to:
  /// **'Что нужно сделать?'**
  String get tskTaskHint;

  /// No description provided for @tskHints.
  ///
  /// In ru, this message translates to:
  /// **'Подсказки: «завтра», «в 18:00», «!!важно», «#дом», «на 30 мин», «каждый день».'**
  String get tskHints;

  /// No description provided for @tskCreate.
  ///
  /// In ru, this message translates to:
  /// **'Создать'**
  String get tskCreate;

  /// No description provided for @tskTitle.
  ///
  /// In ru, this message translates to:
  /// **'Задачи'**
  String get tskTitle;

  /// No description provided for @tskCloseSearch.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть поиск'**
  String get tskCloseSearch;

  /// No description provided for @tskSearch.
  ///
  /// In ru, this message translates to:
  /// **'Поиск'**
  String get tskSearch;

  /// No description provided for @tskExitSelection.
  ///
  /// In ru, this message translates to:
  /// **'Выйти из выбора'**
  String get tskExitSelection;

  /// No description provided for @tskSelectMultiple.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать несколько'**
  String get tskSelectMultiple;

  /// No description provided for @tskNewTaskBtn.
  ///
  /// In ru, this message translates to:
  /// **'Новая задача'**
  String get tskNewTaskBtn;

  /// No description provided for @tskDeletedCount.
  ///
  /// In ru, this message translates to:
  /// **'Удалено: {count}'**
  String tskDeletedCount(Object count);

  /// No description provided for @tskCompletedCount.
  ///
  /// In ru, this message translates to:
  /// **'Завершено: {count}'**
  String tskCompletedCount(Object count);

  /// No description provided for @tskCancelAction.
  ///
  /// In ru, this message translates to:
  /// **'Отменить'**
  String get tskCancelAction;

  /// No description provided for @tskSearchHint.
  ///
  /// In ru, this message translates to:
  /// **'Название, тег или проект'**
  String get tskSearchHint;

  /// No description provided for @tskFiltersLabel.
  ///
  /// In ru, this message translates to:
  /// **'Фильтры'**
  String get tskFiltersLabel;

  /// No description provided for @tskFiltersWithCount.
  ///
  /// In ru, this message translates to:
  /// **'Фильтры · {count}'**
  String tskFiltersWithCount(Object count);

  /// No description provided for @tskTaskCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} {word}'**
  String tskTaskCount(Object count, Object word);

  /// No description provided for @tskSelectedCount.
  ///
  /// In ru, this message translates to:
  /// **'Выбрано: {count}'**
  String tskSelectedCount(Object count);

  /// No description provided for @tskClearSelection.
  ///
  /// In ru, this message translates to:
  /// **'Снять выбор'**
  String get tskClearSelection;

  /// No description provided for @tskApply.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get tskApply;

  /// No description provided for @tskBulkStatus.
  ///
  /// In ru, this message translates to:
  /// **'Статус'**
  String get tskBulkStatus;

  /// No description provided for @tskBulkProject.
  ///
  /// In ru, this message translates to:
  /// **'Проект'**
  String get tskBulkProject;

  /// No description provided for @tskBulkTomorrow.
  ///
  /// In ru, this message translates to:
  /// **'Завтра'**
  String get tskBulkTomorrow;

  /// No description provided for @tskBulkMerge.
  ///
  /// In ru, this message translates to:
  /// **'Объединить'**
  String get tskBulkMerge;

  /// No description provided for @tskBulkDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get tskBulkDelete;

  /// No description provided for @tskNothingFound.
  ///
  /// In ru, this message translates to:
  /// **'Ничего не найдено'**
  String get tskNothingFound;

  /// No description provided for @tskNoTasks.
  ///
  /// In ru, this message translates to:
  /// **'Задач пока нет'**
  String get tskNoTasks;

  /// No description provided for @tskChangeFilters.
  ///
  /// In ru, this message translates to:
  /// **'Измените фильтры или поисковый запрос.'**
  String get tskChangeFilters;

  /// No description provided for @tskAddTaskHint.
  ///
  /// In ru, this message translates to:
  /// **'Добавьте задачу — можно одной фразой: «Позвонить маме завтра в 18:00».'**
  String get tskAddTaskHint;

  /// No description provided for @tskCreateTask.
  ///
  /// In ru, this message translates to:
  /// **'Создать задачу'**
  String get tskCreateTask;

  /// No description provided for @tskDeleteConfirmQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить задачу?'**
  String get tskDeleteConfirmQ;

  /// No description provided for @tskDeleteConfirmDesc.
  ///
  /// In ru, this message translates to:
  /// **'Подзадачи и связи тоже будут удалены.'**
  String get tskDeleteConfirmDesc;

  /// No description provided for @tskKanbanToday.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня'**
  String get tskKanbanToday;

  /// No description provided for @tskKanbanTomorrow.
  ///
  /// In ru, this message translates to:
  /// **'Завтра'**
  String get tskKanbanTomorrow;

  /// No description provided for @tskKanbanLater.
  ///
  /// In ru, this message translates to:
  /// **'Позже'**
  String get tskKanbanLater;

  /// No description provided for @tskEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Пусто'**
  String get tskEmpty;

  /// No description provided for @tskWeekdayNames.
  ///
  /// In ru, this message translates to:
  /// **'пн, вт, ср, чт, пт, сб, вс'**
  String get tskWeekdayNames;

  /// No description provided for @tskStatusNew.
  ///
  /// In ru, this message translates to:
  /// **'Новые'**
  String get tskStatusNew;

  /// No description provided for @tskStatusProgress.
  ///
  /// In ru, this message translates to:
  /// **'В работе'**
  String get tskStatusProgress;

  /// No description provided for @tskStatusReview.
  ///
  /// In ru, this message translates to:
  /// **'Проверка'**
  String get tskStatusReview;

  /// No description provided for @tskStatusDone.
  ///
  /// In ru, this message translates to:
  /// **'Закрытые'**
  String get tskStatusDone;

  /// No description provided for @tskReturnToWork.
  ///
  /// In ru, this message translates to:
  /// **'Вернуть в работу'**
  String get tskReturnToWork;

  /// No description provided for @tskCompleteTask.
  ///
  /// In ru, this message translates to:
  /// **'Завершить задачу'**
  String get tskCompleteTask;

  /// No description provided for @tskWord1.
  ///
  /// In ru, this message translates to:
  /// **'задача'**
  String get tskWord1;

  /// No description provided for @tskWord2.
  ///
  /// In ru, this message translates to:
  /// **'задачи'**
  String get tskWord2;

  /// No description provided for @tskWordMany.
  ///
  /// In ru, this message translates to:
  /// **'задач'**
  String get tskWordMany;

  /// No description provided for @tskPinned.
  ///
  /// In ru, this message translates to:
  /// **'Закреплено'**
  String get tskPinned;

  /// No description provided for @tskOverdue.
  ///
  /// In ru, this message translates to:
  /// **'Просрочено · {date}'**
  String tskOverdue(Object date);

  /// No description provided for @tskSubtasksProgress.
  ///
  /// In ru, this message translates to:
  /// **'{done} из {total}'**
  String tskSubtasksProgress(Object done, Object total);

  /// No description provided for @tskSubtasksLabel.
  ///
  /// In ru, this message translates to:
  /// **'Подзадачи'**
  String get tskSubtasksLabel;

  /// No description provided for @mgWeekdays.
  ///
  /// In ru, this message translates to:
  /// **'пн, вт, ср, чт, пт, сб, вс'**
  String get mgWeekdays;

  /// No description provided for @mgCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get mgCancel;

  /// No description provided for @mgColor.
  ///
  /// In ru, this message translates to:
  /// **'Цвет'**
  String get mgColor;

  /// No description provided for @mgNewProject.
  ///
  /// In ru, this message translates to:
  /// **'Новый проект'**
  String get mgNewProject;

  /// No description provided for @mgCreateProject.
  ///
  /// In ru, this message translates to:
  /// **'Создать'**
  String get mgCreateProject;

  /// No description provided for @mgProjectHint.
  ///
  /// In ru, this message translates to:
  /// **'Например, Работа'**
  String get mgProjectHint;

  /// No description provided for @mgEditProject.
  ///
  /// In ru, this message translates to:
  /// **'Проект'**
  String get mgEditProject;

  /// No description provided for @mgSaveProject.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get mgSaveProject;

  /// No description provided for @mgProjectNameHint.
  ///
  /// In ru, this message translates to:
  /// **'Название проекта'**
  String get mgProjectNameHint;

  /// No description provided for @mgDeleteProjectQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить проект?'**
  String get mgDeleteProjectQ;

  /// No description provided for @mgDeleteProjectDesc.
  ///
  /// In ru, this message translates to:
  /// **'Задачи из «{name}» останутся без проекта.'**
  String mgDeleteProjectDesc(Object name);

  /// No description provided for @mgDeleteProj.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get mgDeleteProj;

  /// No description provided for @mgNoTargetProject.
  ///
  /// In ru, this message translates to:
  /// **'Нет целевого проекта'**
  String get mgNoTargetProject;

  /// No description provided for @mgCreateOtherProject.
  ///
  /// In ru, this message translates to:
  /// **'Создайте другой проект, чтобы объединить с ним «{name}».'**
  String mgCreateOtherProject(Object name);

  /// No description provided for @mgMergeWith.
  ///
  /// In ru, this message translates to:
  /// **'Объединить «{name}» с'**
  String mgMergeWith(Object name);

  /// No description provided for @mgMergeProjectsQ.
  ///
  /// In ru, this message translates to:
  /// **'Объединить проекты?'**
  String get mgMergeProjectsQ;

  /// No description provided for @mgMergeProjectsDesc.
  ///
  /// In ru, this message translates to:
  /// **'Все задачи из «{source}» перейдут в «{target}», а «{source}» будет удалён.'**
  String mgMergeProjectsDesc(Object source, Object target);

  /// No description provided for @mgMerge.
  ///
  /// In ru, this message translates to:
  /// **'Объединить'**
  String get mgMerge;

  /// No description provided for @mgActionEdit.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать'**
  String get mgActionEdit;

  /// No description provided for @mgActionMerge.
  ///
  /// In ru, this message translates to:
  /// **'Объединить с…'**
  String get mgActionMerge;

  /// No description provided for @mgActionUnarchive.
  ///
  /// In ru, this message translates to:
  /// **'Вернуть из архива'**
  String get mgActionUnarchive;

  /// No description provided for @mgActionArchive.
  ///
  /// In ru, this message translates to:
  /// **'В архив'**
  String get mgActionArchive;

  /// No description provided for @mgActionDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get mgActionDelete;

  /// No description provided for @mgNewTag.
  ///
  /// In ru, this message translates to:
  /// **'Новый тег'**
  String get mgNewTag;

  /// No description provided for @mgCreateTag.
  ///
  /// In ru, this message translates to:
  /// **'Создать'**
  String get mgCreateTag;

  /// No description provided for @mgTagHint.
  ///
  /// In ru, this message translates to:
  /// **'Например, Срочно'**
  String get mgTagHint;

  /// No description provided for @mgEditTag.
  ///
  /// In ru, this message translates to:
  /// **'Тег'**
  String get mgEditTag;

  /// No description provided for @mgSaveTag.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get mgSaveTag;

  /// No description provided for @mgTagNameHint.
  ///
  /// In ru, this message translates to:
  /// **'Название тега'**
  String get mgTagNameHint;

  /// No description provided for @mgDeleteTagQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить тег?'**
  String get mgDeleteTagQ;

  /// No description provided for @mgDeleteTagDesc.
  ///
  /// In ru, this message translates to:
  /// **'Тег исчезнет из всех задач.'**
  String get mgDeleteTagDesc;

  /// No description provided for @mgDeleteTag.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get mgDeleteTag;

  /// No description provided for @mgTagActionEdit.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать'**
  String get mgTagActionEdit;

  /// No description provided for @mgTagActionDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get mgTagActionDelete;

  /// No description provided for @mgDeleteHabitQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить привычку?'**
  String get mgDeleteHabitQ;

  /// No description provided for @mgDeleteHabitDesc.
  ///
  /// In ru, this message translates to:
  /// **'Привычка и её отметки будут удалены.'**
  String get mgDeleteHabitDesc;

  /// No description provided for @mgDeleteHabit.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get mgDeleteHabit;

  /// No description provided for @mgHabitActionEdit.
  ///
  /// In ru, this message translates to:
  /// **'Редактировать'**
  String get mgHabitActionEdit;

  /// No description provided for @mgHabitActionUnarchive.
  ///
  /// In ru, this message translates to:
  /// **'Вернуть из архива'**
  String get mgHabitActionUnarchive;

  /// No description provided for @mgHabitActionArchive.
  ///
  /// In ru, this message translates to:
  /// **'В архив'**
  String get mgHabitActionArchive;

  /// No description provided for @mgHabitActionDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get mgHabitActionDelete;

  /// No description provided for @mgDeleteForeverQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить навсегда?'**
  String get mgDeleteForeverQ;

  /// No description provided for @mgDeleteForeverDesc.
  ///
  /// In ru, this message translates to:
  /// **'Задача будет удалена без возможности восстановления.'**
  String get mgDeleteForeverDesc;

  /// No description provided for @mgTabTags.
  ///
  /// In ru, this message translates to:
  /// **'Теги'**
  String get mgTabTags;

  /// No description provided for @mgTabHabits.
  ///
  /// In ru, this message translates to:
  /// **'Привычки'**
  String get mgTabHabits;

  /// No description provided for @mgTabTrash.
  ///
  /// In ru, this message translates to:
  /// **'Корзина'**
  String get mgTabTrash;

  /// No description provided for @mgTabProjects.
  ///
  /// In ru, this message translates to:
  /// **'Проекты'**
  String get mgTabProjects;

  /// No description provided for @mgAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить'**
  String get mgAdd;

  /// No description provided for @mgTasksCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} {word}'**
  String mgTasksCount(Object count, Object word);

  /// No description provided for @mgArchivedTasks.
  ///
  /// In ru, this message translates to:
  /// **'В архиве · {tasks}'**
  String mgArchivedTasks(Object tasks);

  /// No description provided for @mgNoProjects.
  ///
  /// In ru, this message translates to:
  /// **'Нет проектов'**
  String get mgNoProjects;

  /// No description provided for @mgProjectsGroup.
  ///
  /// In ru, this message translates to:
  /// **'Проекты группируют задачи по направлениям.'**
  String get mgProjectsGroup;

  /// No description provided for @mgCreateFirstProject.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите «+», чтобы создать первый проект.'**
  String get mgCreateFirstProject;

  /// No description provided for @mgCreateProjectBtn.
  ///
  /// In ru, this message translates to:
  /// **'Создать проект'**
  String get mgCreateProjectBtn;

  /// No description provided for @mgProjectsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Проекты'**
  String get mgProjectsTitle;

  /// No description provided for @mgProjectActions.
  ///
  /// In ru, this message translates to:
  /// **'Действия с проектом {name}'**
  String mgProjectActions(Object name);

  /// No description provided for @mgNewProjectBtn.
  ///
  /// In ru, this message translates to:
  /// **'Новый проект'**
  String get mgNewProjectBtn;

  /// No description provided for @mgNoTags.
  ///
  /// In ru, this message translates to:
  /// **'Нет тегов'**
  String get mgNoTags;

  /// No description provided for @mgTagsHelp.
  ///
  /// In ru, this message translates to:
  /// **'Теги помогают быстро находить похожие задачи.'**
  String get mgTagsHelp;

  /// No description provided for @mgCreateFirstTag.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите «+», чтобы создать первый тег.'**
  String get mgCreateFirstTag;

  /// No description provided for @mgCreateTagBtn.
  ///
  /// In ru, this message translates to:
  /// **'Создать тег'**
  String get mgCreateTagBtn;

  /// No description provided for @mgTagsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Теги'**
  String get mgTagsTitle;

  /// No description provided for @mgTagNotUsed.
  ///
  /// In ru, this message translates to:
  /// **'Пока не используется'**
  String get mgTagNotUsed;

  /// No description provided for @mgTagUsed1.
  ///
  /// In ru, this message translates to:
  /// **'Используется в 1 задаче'**
  String get mgTagUsed1;

  /// No description provided for @mgTagUsedMany.
  ///
  /// In ru, this message translates to:
  /// **'Используется в {count} задачах'**
  String mgTagUsedMany(Object count);

  /// No description provided for @mgTagActions.
  ///
  /// In ru, this message translates to:
  /// **'Действия с тегом {name}'**
  String mgTagActions(Object name);

  /// No description provided for @mgNewTagBtn.
  ///
  /// In ru, this message translates to:
  /// **'Новый тег'**
  String get mgNewTagBtn;

  /// No description provided for @mgArchive.
  ///
  /// In ru, this message translates to:
  /// **'Архив'**
  String get mgArchive;

  /// No description provided for @mgHabitActions.
  ///
  /// In ru, this message translates to:
  /// **'Действия с привычкой {name}'**
  String mgHabitActions(Object name);

  /// No description provided for @mgNoHabits.
  ///
  /// In ru, this message translates to:
  /// **'Нет привычек'**
  String get mgNoHabits;

  /// No description provided for @mgHabitsHelp.
  ///
  /// In ru, this message translates to:
  /// **'Отмечайте прогресс каждый день, чтобы не потерять ритм.'**
  String get mgHabitsHelp;

  /// No description provided for @mgCreateFirstHabit.
  ///
  /// In ru, this message translates to:
  /// **'Нажмите «+», чтобы завести первую привычку.'**
  String get mgCreateFirstHabit;

  /// No description provided for @mgCreateHabitBtn.
  ///
  /// In ru, this message translates to:
  /// **'Создать привычку'**
  String get mgCreateHabitBtn;

  /// No description provided for @mgHabitsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Привычки'**
  String get mgHabitsTitle;

  /// No description provided for @mgHideArchive.
  ///
  /// In ru, this message translates to:
  /// **'Скрыть архив'**
  String get mgHideArchive;

  /// No description provided for @mgShowArchive.
  ///
  /// In ru, this message translates to:
  /// **'Показать архив ({count})'**
  String mgShowArchive(Object count);

  /// No description provided for @mgNewHabitBtn.
  ///
  /// In ru, this message translates to:
  /// **'Новая привычка'**
  String get mgNewHabitBtn;

  /// No description provided for @mgTrashEmpty.
  ///
  /// In ru, this message translates to:
  /// **'Корзина пуста'**
  String get mgTrashEmpty;

  /// No description provided for @mgTrashHelp.
  ///
  /// In ru, this message translates to:
  /// **'Удалённые задачи будут храниться здесь 30 дней.'**
  String get mgTrashHelp;

  /// No description provided for @mgTrashTitle.
  ///
  /// In ru, this message translates to:
  /// **'Удалённые задачи'**
  String get mgTrashTitle;

  /// No description provided for @mgTrashFooter.
  ///
  /// In ru, this message translates to:
  /// **'Задачи в корзине можно восстановить или удалить навсегда.'**
  String get mgTrashFooter;

  /// No description provided for @mgDeletedAt.
  ///
  /// In ru, this message translates to:
  /// **'Удалено {date}'**
  String mgDeletedAt(Object date);

  /// No description provided for @mgRestoreTask.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить задачу {title}'**
  String mgRestoreTask(Object title);

  /// No description provided for @mgDeleteForeverTask.
  ///
  /// In ru, this message translates to:
  /// **'Удалить задачу {title} навсегда'**
  String mgDeleteForeverTask(Object title);

  /// No description provided for @mgOrganizer.
  ///
  /// In ru, this message translates to:
  /// **'Органайзер'**
  String get mgOrganizer;

  /// No description provided for @mgColorLabel.
  ///
  /// In ru, this message translates to:
  /// **'Цвет {hex}'**
  String mgColorLabel(Object hex);

  /// No description provided for @mgHabitCaption.
  ///
  /// In ru, this message translates to:
  /// **'{caption} {day}, {status}'**
  String mgHabitCaption(Object caption, Object day, Object status);

  /// No description provided for @mgDone.
  ///
  /// In ru, this message translates to:
  /// **'выполнено'**
  String get mgDone;

  /// No description provided for @mgNotMarked.
  ///
  /// In ru, this message translates to:
  /// **'не отмечено'**
  String get mgNotMarked;

  /// No description provided for @fsInvalidValue.
  ///
  /// In ru, this message translates to:
  /// **'Неверное значение'**
  String get fsInvalidValue;

  /// No description provided for @fsPositiveNumbers.
  ///
  /// In ru, this message translates to:
  /// **'Введите числа больше 0.'**
  String get fsPositiveNumbers;

  /// No description provided for @fsSaved.
  ///
  /// In ru, this message translates to:
  /// **'Сохранено'**
  String get fsSaved;

  /// No description provided for @fsGoalsUpdated.
  ///
  /// In ru, this message translates to:
  /// **'Цели обновлены.'**
  String get fsGoalsUpdated;

  /// No description provided for @fsReminderTime.
  ///
  /// In ru, this message translates to:
  /// **'Время напоминания'**
  String get fsReminderTime;

  /// No description provided for @fsDone.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get fsDone;

  /// No description provided for @fsBackupSaved.
  ///
  /// In ru, this message translates to:
  /// **'Резервная копия сохранена.'**
  String get fsBackupSaved;

  /// No description provided for @fsRestoreQ.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить данные?'**
  String get fsRestoreQ;

  /// No description provided for @fsRestoreDesc.
  ///
  /// In ru, this message translates to:
  /// **'Текущие сессии и цели будут заменены.'**
  String get fsRestoreDesc;

  /// No description provided for @fsRestore.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить'**
  String get fsRestore;

  /// No description provided for @fsEmergencyBackupFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось создать аварийную копию'**
  String get fsEmergencyBackupFailed;

  /// No description provided for @fsRestored.
  ///
  /// In ru, this message translates to:
  /// **'Восстановлено сессий: {count}.'**
  String fsRestored(Object count);

  /// No description provided for @fsRestoreError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка восстановления'**
  String get fsRestoreError;

  /// No description provided for @fsRestoreErrorDesc.
  ///
  /// In ru, this message translates to:
  /// **'Данные сохранены. Копия безопасности: {safety}. {error}'**
  String fsRestoreErrorDesc(Object error, Object safety);

  /// No description provided for @fsError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка'**
  String get fsError;

  /// No description provided for @fsCsvSaved.
  ///
  /// In ru, this message translates to:
  /// **'CSV сохранён'**
  String get fsCsvSaved;

  /// No description provided for @fsImportTasks.
  ///
  /// In ru, this message translates to:
  /// **'Импорт задач'**
  String get fsImportTasks;

  /// No description provided for @fsImportCsv.
  ///
  /// In ru, this message translates to:
  /// **'Импорт CSV'**
  String get fsImportCsv;

  /// No description provided for @fsNothingToImport.
  ///
  /// In ru, this message translates to:
  /// **'Нечего импортировать'**
  String get fsNothingToImport;

  /// No description provided for @fsImportedCount.
  ///
  /// In ru, this message translates to:
  /// **'Импортировано {count}'**
  String fsImportedCount(Object count);

  /// No description provided for @fsClearDataQ.
  ///
  /// In ru, this message translates to:
  /// **'Очистить данные?'**
  String get fsClearDataQ;

  /// No description provided for @fsClearDataDesc.
  ///
  /// In ru, this message translates to:
  /// **'Все сессии будут удалены. Действие нельзя отменить.'**
  String get fsClearDataDesc;

  /// No description provided for @fsClear.
  ///
  /// In ru, this message translates to:
  /// **'Очистить'**
  String get fsClear;

  /// No description provided for @fsCleared.
  ///
  /// In ru, this message translates to:
  /// **'Данные очищены.'**
  String get fsCleared;

  /// No description provided for @fsTabReminders.
  ///
  /// In ru, this message translates to:
  /// **'Напоминания'**
  String get fsTabReminders;

  /// No description provided for @fsTabGoals.
  ///
  /// In ru, this message translates to:
  /// **'Цели'**
  String get fsTabGoals;

  /// No description provided for @fsTabFocusMode.
  ///
  /// In ru, this message translates to:
  /// **'Фокус-режим'**
  String get fsTabFocusMode;

  /// No description provided for @fsTabBackup.
  ///
  /// In ru, this message translates to:
  /// **'Автобэкап'**
  String get fsTabBackup;

  /// No description provided for @fsTabData.
  ///
  /// In ru, this message translates to:
  /// **'Данные'**
  String get fsTabData;

  /// No description provided for @fsSettingsGroup.
  ///
  /// In ru, this message translates to:
  /// **'Группа настроек'**
  String get fsSettingsGroup;

  /// No description provided for @fsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Настройки фокуса'**
  String get fsTitle;

  /// No description provided for @fsSection.
  ///
  /// In ru, this message translates to:
  /// **'Раздел'**
  String get fsSection;

  /// No description provided for @fsRemindersTitle.
  ///
  /// In ru, this message translates to:
  /// **'Напоминания'**
  String get fsRemindersTitle;

  /// No description provided for @fsExactAlarmsDesc.
  ///
  /// In ru, this message translates to:
  /// **'Точные будильники нужны, чтобы напоминание приходило минута в минуту, а не с задержкой системы.'**
  String get fsExactAlarmsDesc;

  /// No description provided for @fsDailyReminder.
  ///
  /// In ru, this message translates to:
  /// **'Ежедневное напоминание'**
  String get fsDailyReminder;

  /// No description provided for @fsDailyReminderDesc.
  ///
  /// In ru, this message translates to:
  /// **'Напомнить о цели на день'**
  String get fsDailyReminderDesc;

  /// No description provided for @fsTime.
  ///
  /// In ru, this message translates to:
  /// **'Время'**
  String get fsTime;

  /// No description provided for @fsAllowExactAlarms.
  ///
  /// In ru, this message translates to:
  /// **'Разрешить точные будильники'**
  String get fsAllowExactAlarms;

  /// No description provided for @fsAccessGranted.
  ///
  /// In ru, this message translates to:
  /// **'Доступ есть'**
  String get fsAccessGranted;

  /// No description provided for @fsExactAlarmsAvailable.
  ///
  /// In ru, this message translates to:
  /// **'Точные будильники доступны.'**
  String get fsExactAlarmsAvailable;

  /// No description provided for @fsAccessStatus.
  ///
  /// In ru, this message translates to:
  /// **'{status}'**
  String fsAccessStatus(Object status);

  /// No description provided for @fsExactAlarmsOn.
  ///
  /// In ru, this message translates to:
  /// **'Точные будильники доступны.'**
  String get fsExactAlarmsOn;

  /// No description provided for @fsExactAlarmsOff.
  ///
  /// In ru, this message translates to:
  /// **'Разрешите доступ в системных настройках Android.'**
  String get fsExactAlarmsOff;

  /// No description provided for @fsGoalsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Цели'**
  String get fsGoalsTitle;

  /// No description provided for @fsGoalsFooter.
  ///
  /// In ru, this message translates to:
  /// **'Цель считается по времени в фокусе за день и за неделю.'**
  String get fsGoalsFooter;

  /// No description provided for @fsDayMins.
  ///
  /// In ru, this message translates to:
  /// **'День, мин'**
  String get fsDayMins;

  /// No description provided for @fsWeekMins.
  ///
  /// In ru, this message translates to:
  /// **'Неделя, мин'**
  String get fsWeekMins;

  /// No description provided for @fsSaveGoals.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить цели'**
  String get fsSaveGoals;

  /// No description provided for @fsFocusModeTitle.
  ///
  /// In ru, this message translates to:
  /// **'Фокус-режим'**
  String get fsFocusModeTitle;

  /// No description provided for @fsDNDDuringSession.
  ///
  /// In ru, this message translates to:
  /// **'Не беспокоить во время сессии'**
  String get fsDNDDuringSession;

  /// No description provided for @fsDNDDesc.
  ///
  /// In ru, this message translates to:
  /// **'Android: отключить уведомления'**
  String get fsDNDDesc;

  /// No description provided for @fsCheckAccess.
  ///
  /// In ru, this message translates to:
  /// **'Проверить доступ'**
  String get fsCheckAccess;

  /// No description provided for @fsDNDStatus.
  ///
  /// In ru, this message translates to:
  /// **'{status}'**
  String fsDNDStatus(Object status);

  /// No description provided for @fsDNDOn.
  ///
  /// In ru, this message translates to:
  /// **'Не беспокоить включится автоматически.'**
  String get fsDNDOn;

  /// No description provided for @fsDNDOff.
  ///
  /// In ru, this message translates to:
  /// **'Разрешите доступ в настройках Android.'**
  String get fsDNDOff;

  /// No description provided for @fsNoBackups.
  ///
  /// In ru, this message translates to:
  /// **'Резервных копий нет'**
  String get fsNoBackups;

  /// No description provided for @fsLastBackup.
  ///
  /// In ru, this message translates to:
  /// **'Последняя: {date}'**
  String fsLastBackup(Object date);

  /// No description provided for @fsAutoBackupTitle.
  ///
  /// In ru, this message translates to:
  /// **'Автобэкап'**
  String get fsAutoBackupTitle;

  /// No description provided for @fsAutoBackupDesc.
  ///
  /// In ru, this message translates to:
  /// **'Копия создаётся раз в сутки и хранится на устройстве.'**
  String get fsAutoBackupDesc;

  /// No description provided for @fsDailyBackup.
  ///
  /// In ru, this message translates to:
  /// **'Ежедневный бэкап'**
  String get fsDailyBackup;

  /// No description provided for @fsBackupsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Резервные копии'**
  String get fsBackupsTitle;

  /// No description provided for @fsBackupsFound.
  ///
  /// In ru, this message translates to:
  /// **'Найдено: {count}'**
  String fsBackupsFound(Object count);

  /// No description provided for @fsBackupNow.
  ///
  /// In ru, this message translates to:
  /// **'Выполнить бэкап сейчас'**
  String get fsBackupNow;

  /// No description provided for @fsBackupResult.
  ///
  /// In ru, this message translates to:
  /// **'{result}'**
  String fsBackupResult(Object result);

  /// No description provided for @fsBackupError.
  ///
  /// In ru, this message translates to:
  /// **'Ошибка'**
  String get fsBackupError;

  /// No description provided for @fsBackupSuccess.
  ///
  /// In ru, this message translates to:
  /// **'Готово'**
  String get fsBackupSuccess;

  /// No description provided for @fsFocusData.
  ///
  /// In ru, this message translates to:
  /// **'Данные фокуса'**
  String get fsFocusData;

  /// No description provided for @fsChildProfileExport.
  ///
  /// In ru, this message translates to:
  /// **'В детском профиле доступен только экспорт.'**
  String get fsChildProfileExport;

  /// No description provided for @fsFilesLocal.
  ///
  /// In ru, this message translates to:
  /// **'Файлы сохраняются на устройство и никуда не отправляются.'**
  String get fsFilesLocal;

  /// No description provided for @fsExportJson.
  ///
  /// In ru, this message translates to:
  /// **'Экспорт JSON'**
  String get fsExportJson;

  /// No description provided for @fsRestoreJson.
  ///
  /// In ru, this message translates to:
  /// **'Восстановить JSON'**
  String get fsRestoreJson;

  /// No description provided for @fsExportCsv.
  ///
  /// In ru, this message translates to:
  /// **'Экспорт CSV'**
  String get fsExportCsv;

  /// No description provided for @fsImportCsvTitle.
  ///
  /// In ru, this message translates to:
  /// **'Импорт CSV'**
  String get fsImportCsvTitle;

  /// No description provided for @fsClearDataTitle.
  ///
  /// In ru, this message translates to:
  /// **'Очистить данные'**
  String get fsClearDataTitle;

  /// No description provided for @fsFocusSettingsTitle.
  ///
  /// In ru, this message translates to:
  /// **'Настройки фокуса'**
  String get fsFocusSettingsTitle;

  /// No description provided for @hfResult.
  ///
  /// In ru, this message translates to:
  /// **'Результат формы привычки.'**
  String get hfResult;

  /// No description provided for @hfFormDesc.
  ///
  /// In ru, this message translates to:
  /// **'Форма привычки: имя, цвет, квант («3 раза в неделю», «30 минут в день») и дни недели.'**
  String get hfFormDesc;

  /// No description provided for @hfEveryDay.
  ///
  /// In ru, this message translates to:
  /// **'Каждый день'**
  String get hfEveryDay;

  /// No description provided for @hfPeriodWord.
  ///
  /// In ru, this message translates to:
  /// **'Раз в {period}'**
  String hfPeriodWord(Object period);

  /// No description provided for @hfTargetUnit.
  ///
  /// In ru, this message translates to:
  /// **'{count} {unit} в {period}'**
  String hfTargetUnit(Object count, Object period, Object unit);

  /// No description provided for @hfUnitMinutes.
  ///
  /// In ru, this message translates to:
  /// **'Минуты'**
  String get hfUnitMinutes;

  /// No description provided for @hfUnitTimes.
  ///
  /// In ru, this message translates to:
  /// **'Раз'**
  String get hfUnitTimes;

  /// No description provided for @hfPeriodWeek.
  ///
  /// In ru, this message translates to:
  /// **'Неделя'**
  String get hfPeriodWeek;

  /// No description provided for @hfPeriodMonth.
  ///
  /// In ru, this message translates to:
  /// **'Месяц'**
  String get hfPeriodMonth;

  /// No description provided for @hfPeriodDay.
  ///
  /// In ru, this message translates to:
  /// **'День'**
  String get hfPeriodDay;

  /// No description provided for @hfCancel.
  ///
  /// In ru, this message translates to:
  /// **'Отмена'**
  String get hfCancel;

  /// No description provided for @hfNewHabit.
  ///
  /// In ru, this message translates to:
  /// **'Новая привычка'**
  String get hfNewHabit;

  /// No description provided for @hfEditHabit.
  ///
  /// In ru, this message translates to:
  /// **'Привычка'**
  String get hfEditHabit;

  /// No description provided for @hfAdd.
  ///
  /// In ru, this message translates to:
  /// **'Добавить'**
  String get hfAdd;

  /// No description provided for @hfSave.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить'**
  String get hfSave;

  /// No description provided for @hfNameHint.
  ///
  /// In ru, this message translates to:
  /// **'Например, Зарядка'**
  String get hfNameHint;

  /// No description provided for @hfHowOften.
  ///
  /// In ru, this message translates to:
  /// **'Сколько и как часто'**
  String get hfHowOften;

  /// No description provided for @hfPeriod.
  ///
  /// In ru, this message translates to:
  /// **'Период'**
  String get hfPeriod;

  /// No description provided for @hfUnit.
  ///
  /// In ru, this message translates to:
  /// **'Единица'**
  String get hfUnit;

  /// No description provided for @hfTarget.
  ///
  /// In ru, this message translates to:
  /// **'Цель'**
  String get hfTarget;

  /// No description provided for @hfWeekdays.
  ///
  /// In ru, this message translates to:
  /// **'Дни недели'**
  String get hfWeekdays;

  /// No description provided for @hfFlexibleSchedule.
  ///
  /// In ru, this message translates to:
  /// **'Без выбранных дней — гибкий график.'**
  String get hfFlexibleSchedule;

  /// No description provided for @hfMon.
  ///
  /// In ru, this message translates to:
  /// **'Пн'**
  String get hfMon;

  /// No description provided for @hfTue.
  ///
  /// In ru, this message translates to:
  /// **'Вт'**
  String get hfTue;

  /// No description provided for @hfWed.
  ///
  /// In ru, this message translates to:
  /// **'Ср'**
  String get hfWed;

  /// No description provided for @hfThu.
  ///
  /// In ru, this message translates to:
  /// **'Чт'**
  String get hfThu;

  /// No description provided for @hfFri.
  ///
  /// In ru, this message translates to:
  /// **'Пт'**
  String get hfFri;

  /// No description provided for @hfSat.
  ///
  /// In ru, this message translates to:
  /// **'Сб'**
  String get hfSat;

  /// No description provided for @hfSun.
  ///
  /// In ru, this message translates to:
  /// **'Вс'**
  String get hfSun;

  /// No description provided for @hfColorLabel.
  ///
  /// In ru, this message translates to:
  /// **'Цвет {hex}'**
  String hfColorLabel(Object hex);

  /// No description provided for @rqQuickForm.
  ///
  /// In ru, this message translates to:
  /// **'Быстрая форма «Мама, можно купить?» — создаёт SpendingRequest.'**
  String get rqQuickForm;

  /// No description provided for @rqNoAccount.
  ///
  /// In ru, this message translates to:
  /// **'Не выбран'**
  String get rqNoAccount;

  /// No description provided for @rqNoCategory.
  ///
  /// In ru, this message translates to:
  /// **'Не выбрана'**
  String get rqNoCategory;

  /// No description provided for @rqNewRequest.
  ///
  /// In ru, this message translates to:
  /// **'Новый запрос'**
  String get rqNewRequest;

  /// No description provided for @rqSend.
  ///
  /// In ru, this message translates to:
  /// **'Отправить'**
  String get rqSend;

  /// No description provided for @rqWhatToBuy.
  ///
  /// In ru, this message translates to:
  /// **'Что купить?'**
  String get rqWhatToBuy;

  /// No description provided for @rqBuyHint.
  ///
  /// In ru, this message translates to:
  /// **'Например, шоколадка'**
  String get rqBuyHint;

  /// No description provided for @rqAmount.
  ///
  /// In ru, this message translates to:
  /// **'Сумма'**
  String get rqAmount;

  /// No description provided for @rqComment.
  ///
  /// In ru, this message translates to:
  /// **'Комментарий'**
  String get rqComment;

  /// No description provided for @rqCommentHint.
  ///
  /// In ru, this message translates to:
  /// **'Зачем — необязательно'**
  String get rqCommentHint;

  /// No description provided for @rqAccount.
  ///
  /// In ru, this message translates to:
  /// **'Счёт'**
  String get rqAccount;

  /// No description provided for @rqCategory.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get rqCategory;

  /// No description provided for @rqDecisionAfterSync.
  ///
  /// In ru, this message translates to:
  /// **'Решение появится после синхронизации с устройством взрослого.'**
  String get rqDecisionAfterSync;

  /// No description provided for @tdTaskHash.
  ///
  /// In ru, this message translates to:
  /// **'Задача #{hash}'**
  String tdTaskHash(Object hash);

  /// No description provided for @tdRepeatAfter.
  ///
  /// In ru, this message translates to:
  /// **' после выполнения'**
  String get tdRepeatAfter;

  /// No description provided for @mrSpaceInfo.
  ///
  /// In ru, this message translates to:
  /// **'Код: {code} · участников: {members}'**
  String mrSpaceInfo(Object code, Object members);

  /// No description provided for @mrSpaceMembers.
  ///
  /// In ru, this message translates to:
  /// **'Участников: {members}'**
  String mrSpaceMembers(Object members);

  /// No description provided for @tskPriorityLow.
  ///
  /// In ru, this message translates to:
  /// **'Низкий'**
  String get tskPriorityLow;

  /// No description provided for @tskPriorityNormal.
  ///
  /// In ru, this message translates to:
  /// **'Обычный'**
  String get tskPriorityNormal;

  /// No description provided for @tskPriorityHigh.
  ///
  /// In ru, this message translates to:
  /// **'Высокий'**
  String get tskPriorityHigh;

  /// No description provided for @tskPriorityUrgent.
  ///
  /// In ru, this message translates to:
  /// **'Срочный'**
  String get tskPriorityUrgent;

  /// No description provided for @tskDelete.
  ///
  /// In ru, this message translates to:
  /// **'Удалить'**
  String get tskDelete;

  /// No description provided for @taskKindTask.
  ///
  /// In ru, this message translates to:
  /// **'Задача'**
  String get taskKindTask;

  /// No description provided for @taskKindEvent.
  ///
  /// In ru, this message translates to:
  /// **'Событие'**
  String get taskKindEvent;

  /// No description provided for @taskKindTaskHint.
  ///
  /// In ru, this message translates to:
  /// **'Дело, которое нужно сделать'**
  String get taskKindTaskHint;

  /// No description provided for @taskKindEventHint.
  ///
  /// In ru, this message translates to:
  /// **'Встреча или дата в календаре'**
  String get taskKindEventHint;

  /// No description provided for @fsNotFocusBackup.
  ///
  /// In ru, this message translates to:
  /// **'Это не резервная копия Focus.'**
  String get fsNotFocusBackup;

  /// No description provided for @fsNoVersion.
  ///
  /// In ru, this message translates to:
  /// **'В копии нет номера версии.'**
  String get fsNoVersion;

  /// No description provided for @fsNewerVersion.
  ///
  /// In ru, this message translates to:
  /// **'Копия создана более новой версией приложения.'**
  String get fsNewerVersion;

  /// No description provided for @fsManifestMismatch.
  ///
  /// In ru, this message translates to:
  /// **'Несовпадение manifest для {key}: в файле {raw}, вычислено {computed}'**
  String fsManifestMismatch(Object computed, Object key, Object raw);

  /// No description provided for @fsMissingSection.
  ///
  /// In ru, this message translates to:
  /// **'Отсутствует обязательный раздел резервной копии: {key}'**
  String fsMissingSection(Object key);

  /// No description provided for @fsSectionNotList.
  ///
  /// In ru, this message translates to:
  /// **'Раздел резервной копии должен быть списком: {key}'**
  String fsSectionNotList(Object key);

  /// No description provided for @fsNoVersionInBackup.
  ///
  /// In ru, this message translates to:
  /// **'В резервной копии Focus отсутствует номер версии.'**
  String get fsNoVersionInBackup;

  /// No description provided for @fsUnsupportedVersion.
  ///
  /// In ru, this message translates to:
  /// **'Неподдерживаемая версия резервной копии Focus.'**
  String get fsUnsupportedVersion;

  /// No description provided for @finCash.
  ///
  /// In ru, this message translates to:
  /// **'Наличные'**
  String get finCash;

  /// No description provided for @finCatFood.
  ///
  /// In ru, this message translates to:
  /// **'Еда'**
  String get finCatFood;

  /// No description provided for @finCatTransport.
  ///
  /// In ru, this message translates to:
  /// **'Транспорт'**
  String get finCatTransport;

  /// No description provided for @finCatHousing.
  ///
  /// In ru, this message translates to:
  /// **'Жильё'**
  String get finCatHousing;

  /// No description provided for @finCatFun.
  ///
  /// In ru, this message translates to:
  /// **'Развлечения'**
  String get finCatFun;

  /// No description provided for @finCatHealth.
  ///
  /// In ru, this message translates to:
  /// **'Здоровье'**
  String get finCatHealth;

  /// No description provided for @finCatClothing.
  ///
  /// In ru, this message translates to:
  /// **'Одежда'**
  String get finCatClothing;

  /// No description provided for @finCatComms.
  ///
  /// In ru, this message translates to:
  /// **'Связь'**
  String get finCatComms;

  /// No description provided for @finCatOtherExp.
  ///
  /// In ru, this message translates to:
  /// **'Прочее расходы'**
  String get finCatOtherExp;

  /// No description provided for @finCatSalary.
  ///
  /// In ru, this message translates to:
  /// **'Зарплата'**
  String get finCatSalary;

  /// No description provided for @finCatGifts.
  ///
  /// In ru, this message translates to:
  /// **'Подарки'**
  String get finCatGifts;

  /// No description provided for @finCatInvestments.
  ///
  /// In ru, this message translates to:
  /// **'Инвестиции'**
  String get finCatInvestments;

  /// No description provided for @finCatOtherInc.
  ///
  /// In ru, this message translates to:
  /// **'Прочее доходы'**
  String get finCatOtherInc;

  /// No description provided for @finAutoNote.
  ///
  /// In ru, this message translates to:
  /// **'Автоплатёж: {title}'**
  String finAutoNote(Object title);

  /// No description provided for @finPaymentNote.
  ///
  /// In ru, this message translates to:
  /// **'Оплата: {title}'**
  String finPaymentNote(Object title);

  /// No description provided for @finReserveTitle.
  ///
  /// In ru, this message translates to:
  /// **'Резерв на нерегулярные расходы'**
  String get finReserveTitle;

  /// No description provided for @finReserveNote.
  ///
  /// In ru, this message translates to:
  /// **'Годовая сумма {amount} / 12'**
  String finReserveNote(Object amount);

  /// No description provided for @finCarryoverTitle.
  ///
  /// In ru, this message translates to:
  /// **'Перенос остатка'**
  String get finCarryoverTitle;

  /// No description provided for @finDebtPayNote.
  ///
  /// In ru, this message translates to:
  /// **'Погашение долга: {title}'**
  String finDebtPayNote(Object title);

  /// No description provided for @finMember.
  ///
  /// In ru, this message translates to:
  /// **'участник'**
  String get finMember;

  /// No description provided for @finSettleNote.
  ///
  /// In ru, this message translates to:
  /// **'Расчёт: {from} → {to}'**
  String finSettleNote(Object from, Object to);

  /// No description provided for @finBackupMissingSection.
  ///
  /// In ru, this message translates to:
  /// **'Отсутствует обязательный раздел резервной копии: {key}'**
  String finBackupMissingSection(Object key);

  /// No description provided for @finBackupSectionNotList.
  ///
  /// In ru, this message translates to:
  /// **'Раздел резервной копии должен быть списком: {key}'**
  String finBackupSectionNotList(Object key);

  /// No description provided for @finBackupUnsupportedVersion.
  ///
  /// In ru, this message translates to:
  /// **'Неподдерживаемая версия резервной копии: {version}'**
  String finBackupUnsupportedVersion(Object version);

  /// No description provided for @finNotFinanceBackup.
  ///
  /// In ru, this message translates to:
  /// **'Это не резервная копия Финансов'**
  String get finNotFinanceBackup;

  /// No description provided for @finBackupRestoreCancelled.
  ///
  /// In ru, this message translates to:
  /// **'Восстановление резервной копии отменено: {reason}'**
  String finBackupRestoreCancelled(Object reason);

  /// No description provided for @bkSaveBackup.
  ///
  /// In ru, this message translates to:
  /// **'Сохранить резервную копию'**
  String get bkSaveBackup;

  /// No description provided for @bkPickBackup.
  ///
  /// In ru, this message translates to:
  /// **'Выбрать резервную копию'**
  String get bkPickBackup;

  /// No description provided for @bkInvalidJson.
  ///
  /// In ru, this message translates to:
  /// **'Файл не является корректным JSON'**
  String get bkInvalidJson;

  /// No description provided for @bkNotJsonObj.
  ///
  /// In ru, this message translates to:
  /// **'Корневой элемент файла должен быть объектом JSON'**
  String get bkNotJsonObj;

  /// No description provided for @bkCsvDate.
  ///
  /// In ru, this message translates to:
  /// **'Дата'**
  String get bkCsvDate;

  /// No description provided for @bkCsvType.
  ///
  /// In ru, this message translates to:
  /// **'Тип'**
  String get bkCsvType;

  /// No description provided for @bkCsvAmount.
  ///
  /// In ru, this message translates to:
  /// **'Сумма'**
  String get bkCsvAmount;

  /// No description provided for @bkCsvAccount.
  ///
  /// In ru, this message translates to:
  /// **'Счёт'**
  String get bkCsvAccount;

  /// No description provided for @bkCsvCategory.
  ///
  /// In ru, this message translates to:
  /// **'Категория'**
  String get bkCsvCategory;

  /// No description provided for @bkCsvNote.
  ///
  /// In ru, this message translates to:
  /// **'Заметка'**
  String get bkCsvNote;

  /// No description provided for @bkExportCsv.
  ///
  /// In ru, this message translates to:
  /// **'Экспорт операций'**
  String get bkExportCsv;

  /// No description provided for @bkEmergencyFailed.
  ///
  /// In ru, this message translates to:
  /// **'Не удалось создать аварийную копию'**
  String get bkEmergencyFailed;

  /// No description provided for @bkEmergencyNotFound.
  ///
  /// In ru, this message translates to:
  /// **'Аварийная копия не найдена'**
  String get bkEmergencyNotFound;

  /// No description provided for @bkEmergencyInvalid.
  ///
  /// In ru, this message translates to:
  /// **'Неверный формат файла резервной копии'**
  String get bkEmergencyInvalid;

  /// No description provided for @rpUsuallyMonthly.
  ///
  /// In ru, this message translates to:
  /// **'Обычно {amount} в месяц'**
  String rpUsuallyMonthly(Object amount);

  /// No description provided for @rpMinutes.
  ///
  /// In ru, this message translates to:
  /// **'{count} мин'**
  String rpMinutes(Object count);

  /// No description provided for @rpDays.
  ///
  /// In ru, this message translates to:
  /// **'{count} дн.'**
  String rpDays(Object count);

  /// No description provided for @limitActiveTasks.
  ///
  /// In ru, this message translates to:
  /// **'активных задач'**
  String get limitActiveTasks;

  /// No description provided for @limitProjects.
  ///
  /// In ru, this message translates to:
  /// **'проектов'**
  String get limitProjects;

  /// No description provided for @limitHabits.
  ///
  /// In ru, this message translates to:
  /// **'привычек'**
  String get limitHabits;

  /// No description provided for @limitReminders.
  ///
  /// In ru, this message translates to:
  /// **'напоминаний'**
  String get limitReminders;

  /// No description provided for @limitLists.
  ///
  /// In ru, this message translates to:
  /// **'списков'**
  String get limitLists;

  /// No description provided for @limitRequests.
  ///
  /// In ru, this message translates to:
  /// **'запросов'**
  String get limitRequests;

  /// No description provided for @limitAccounts.
  ///
  /// In ru, this message translates to:
  /// **'счетов'**
  String get limitAccounts;

  /// No description provided for @limitRecurring.
  ///
  /// In ru, this message translates to:
  /// **'регулярных платежей'**
  String get limitRecurring;

  /// No description provided for @limitDebts.
  ///
  /// In ru, this message translates to:
  /// **'долгов'**
  String get limitDebts;

  /// No description provided for @limitGoals.
  ///
  /// In ru, this message translates to:
  /// **'финансовых целей'**
  String get limitGoals;

  /// No description provided for @loanDetailPayment.
  ///
  /// In ru, this message translates to:
  /// **'платёж {amount}'**
  String loanDetailPayment(Object amount);

  /// No description provided for @loanDetailPrincipalInterest.
  ///
  /// In ru, this message translates to:
  /// **'тело {principal} / % {interest}'**
  String loanDetailPrincipalInterest(Object interest, Object principal);

  /// No description provided for @loanDetailMadePayments.
  ///
  /// In ru, this message translates to:
  /// **'Внесённые платежи'**
  String get loanDetailMadePayments;

  /// No description provided for @loanDetailPaidLine.
  ///
  /// In ru, this message translates to:
  /// **'{date}  {amount} (тело {principal}, % {interest})'**
  String loanDetailPaidLine(
    Object amount,
    Object date,
    Object interest,
    Object principal,
  );

  /// No description provided for @loanDetailAmountTooSmall.
  ///
  /// In ru, this message translates to:
  /// **'Сумма слишком мала'**
  String get loanDetailAmountTooSmall;

  /// No description provided for @loanDetailMinAmount.
  ///
  /// In ru, this message translates to:
  /// **'Минимальная сумма: {amount} (проценты за период)'**
  String loanDetailMinAmount(Object amount);

  /// No description provided for @loanDetailAmountPlaceholder.
  ///
  /// In ru, this message translates to:
  /// **'Сумма'**
  String get loanDetailAmountPlaceholder;

  /// No description provided for @lsNotePrefix.
  ///
  /// In ru, this message translates to:
  /// **'Список: '**
  String get lsNotePrefix;

  /// No description provided for @tplKindSolo.
  ///
  /// In ru, this message translates to:
  /// **'Для себя'**
  String get tplKindSolo;

  /// No description provided for @tplKindFamily.
  ///
  /// In ru, this message translates to:
  /// **'Для семьи'**
  String get tplKindFamily;

  /// No description provided for @listKindShopping.
  ///
  /// In ru, this message translates to:
  /// **'Продукты'**
  String get listKindShopping;

  /// No description provided for @listKindPacking.
  ///
  /// In ru, this message translates to:
  /// **'Сборы'**
  String get listKindPacking;

  /// No description provided for @listKindChecklist.
  ///
  /// In ru, this message translates to:
  /// **'Чек-лист'**
  String get listKindChecklist;

  /// No description provided for @listKindWishlist.
  ///
  /// In ru, this message translates to:
  /// **'Хочу купить'**
  String get listKindWishlist;

  /// No description provided for @listKindShoppingDesc.
  ///
  /// In ru, this message translates to:
  /// **'Продукты и бытовые покупки'**
  String get listKindShoppingDesc;

  /// No description provided for @listKindPackingDesc.
  ///
  /// In ru, this message translates to:
  /// **'Собрать сумку, чемодан'**
  String get listKindPackingDesc;

  /// No description provided for @listKindChecklistDesc.
  ///
  /// In ru, this message translates to:
  /// **'Список дел по пунктам'**
  String get listKindChecklistDesc;

  /// No description provided for @listKindWishlistDesc.
  ///
  /// In ru, this message translates to:
  /// **'Желания и подарки'**
  String get listKindWishlistDesc;

  /// No description provided for @rpFreqDaily.
  ///
  /// In ru, this message translates to:
  /// **'Ежедневно'**
  String get rpFreqDaily;

  /// No description provided for @rpFreqWeekly.
  ///
  /// In ru, this message translates to:
  /// **'Еженедельно'**
  String get rpFreqWeekly;

  /// No description provided for @rpFreqMonthly.
  ///
  /// In ru, this message translates to:
  /// **'Ежемесячно'**
  String get rpFreqMonthly;

  /// No description provided for @rpFreqYearly.
  ///
  /// In ru, this message translates to:
  /// **'Ежегодно'**
  String get rpFreqYearly;

  /// No description provided for @rpKindBill.
  ///
  /// In ru, this message translates to:
  /// **'Платёж'**
  String get rpKindBill;

  /// No description provided for @rpKindSubscription.
  ///
  /// In ru, this message translates to:
  /// **'Подписка'**
  String get rpKindSubscription;

  /// No description provided for @rpKindIncome.
  ///
  /// In ru, this message translates to:
  /// **'Доход'**
  String get rpKindIncome;

  /// No description provided for @amInterfaceSimple.
  ///
  /// In ru, this message translates to:
  /// **'Простой'**
  String get amInterfaceSimple;

  /// No description provided for @amInterfaceStandard.
  ///
  /// In ru, this message translates to:
  /// **'Стандартный'**
  String get amInterfaceStandard;

  /// No description provided for @amInterfaceAdvanced.
  ///
  /// In ru, this message translates to:
  /// **'Расширенный'**
  String get amInterfaceAdvanced;

  /// No description provided for @amThemeSystem.
  ///
  /// In ru, this message translates to:
  /// **'Системная'**
  String get amThemeSystem;

  /// No description provided for @amThemeLight.
  ///
  /// In ru, this message translates to:
  /// **'Светлая'**
  String get amThemeLight;

  /// No description provided for @amThemeDark.
  ///
  /// In ru, this message translates to:
  /// **'Тёмная'**
  String get amThemeDark;

  /// No description provided for @amSoloLabel.
  ///
  /// In ru, this message translates to:
  /// **'Только я'**
  String get amSoloLabel;

  /// No description provided for @amSharedLabel.
  ///
  /// In ru, this message translates to:
  /// **'Семья, общий бюджет'**
  String get amSharedLabel;

  /// No description provided for @amSplitLabel.
  ///
  /// In ru, this message translates to:
  /// **'Семья, раздельные деньги'**
  String get amSplitLabel;

  /// No description provided for @amSoloShort.
  ///
  /// In ru, this message translates to:
  /// **'Соло'**
  String get amSoloShort;

  /// No description provided for @amSharedShort.
  ///
  /// In ru, this message translates to:
  /// **'Семья · общий'**
  String get amSharedShort;

  /// No description provided for @amSplitShort.
  ///
  /// In ru, this message translates to:
  /// **'Семья · раздельно'**
  String get amSplitShort;

  /// No description provided for @amSoloDesc.
  ///
  /// In ru, this message translates to:
  /// **'Задачи, привычки, деньги'**
  String get amSoloDesc;

  /// No description provided for @amSharedDesc.
  ///
  /// In ru, this message translates to:
  /// **'Всё общее, видно всем'**
  String get amSharedDesc;

  /// No description provided for @amSplitDesc.
  ///
  /// In ru, this message translates to:
  /// **'Общее + личное у каждого'**
  String get amSplitDesc;

  /// No description provided for @remReadingTitle.
  ///
  /// In ru, this message translates to:
  /// **'Время читать'**
  String get remReadingTitle;

  /// No description provided for @remReadingBody.
  ///
  /// In ru, this message translates to:
  /// **'Пару страниц — и день станет лучше.'**
  String get remReadingBody;

  /// No description provided for @remRemindersChannel.
  ///
  /// In ru, this message translates to:
  /// **'Напоминания'**
  String get remRemindersChannel;

  /// No description provided for @remRemindersChannelDesc.
  ///
  /// In ru, this message translates to:
  /// **'Ежедневное напоминание о чтении'**
  String get remRemindersChannelDesc;

  /// No description provided for @remPaymentsChannel.
  ///
  /// In ru, this message translates to:
  /// **'Платежи'**
  String get remPaymentsChannel;

  /// No description provided for @remPaymentsChannelDesc.
  ///
  /// In ru, this message translates to:
  /// **'Напоминания о регулярных платежах'**
  String get remPaymentsChannelDesc;

  /// No description provided for @remPaymentTitle.
  ///
  /// In ru, this message translates to:
  /// **'Платёж: {title}'**
  String remPaymentTitle(Object title);

  /// No description provided for @remPaymentOverdueBody.
  ///
  /// In ru, this message translates to:
  /// **'Сумма {amount}. Проверьте оплату.'**
  String remPaymentOverdueBody(Object amount);

  /// No description provided for @remPaymentTodayBody.
  ///
  /// In ru, this message translates to:
  /// **'Сегодня платёж {amount}'**
  String remPaymentTodayBody(Object amount);

  /// No description provided for @remDebtsChannel.
  ///
  /// In ru, this message translates to:
  /// **'Долги'**
  String get remDebtsChannel;

  /// No description provided for @remDebtsChannelDesc.
  ///
  /// In ru, this message translates to:
  /// **'Напоминания о долгах'**
  String get remDebtsChannelDesc;

  /// No description provided for @remDebtTitle.
  ///
  /// In ru, this message translates to:
  /// **'Долг: {title}'**
  String remDebtTitle(Object title);

  /// No description provided for @remDebtBody.
  ///
  /// In ru, this message translates to:
  /// **'Срок {date}. Осталось {amount}'**
  String remDebtBody(Object amount, Object date);

  /// No description provided for @budgetFormOverall.
  ///
  /// In ru, this message translates to:
  /// **'Общий'**
  String get budgetFormOverall;

  /// No description provided for @budgetFormWhoseLimit.
  ///
  /// In ru, this message translates to:
  /// **'Чей лимит'**
  String get budgetFormWhoseLimit;

  /// No description provided for @budgetFormWhoseLimitDesc.
  ///
  /// In ru, this message translates to:
  /// **'Личный лимит считает только операции своего участника и не входит в общий бюджет.'**
  String get budgetFormWhoseLimitDesc;

  /// No description provided for @budgetFormMember.
  ///
  /// In ru, this message translates to:
  /// **'Участник'**
  String get budgetFormMember;

  /// No description provided for @budgetFormEnterLimit.
  ///
  /// In ru, this message translates to:
  /// **'Введите лимит'**
  String get budgetFormEnterLimit;

  /// No description provided for @recurrPostponed.
  ///
  /// In ru, this message translates to:
  /// **'Платёж отложен на {days} дн.'**
  String recurrPostponed(Object days);

  /// No description provided for @recurrMarkPaid.
  ///
  /// In ru, this message translates to:
  /// **'Отметить оплаченным'**
  String get recurrMarkPaid;

  /// No description provided for @recurrRemindCancelBy.
  ///
  /// In ru, this message translates to:
  /// **'Напомнить отменить до {date}'**
  String recurrRemindCancelBy(Object date);

  /// No description provided for @recurrUnsubscribeMsg.
  ///
  /// In ru, this message translates to:
  /// **'Подписка «{title}» будет отключена и больше не списывается.'**
  String recurrUnsubscribeMsg(Object title);

  /// No description provided for @recurrCancelTaskTitle.
  ///
  /// In ru, this message translates to:
  /// **'Отменить подписку: {title}'**
  String recurrCancelTaskTitle(Object title);

  /// No description provided for @recurrCancelTaskDesc.
  ///
  /// In ru, this message translates to:
  /// **'Не забудьте отменить подписку до списания.\nСумма: {amount}.\n'**
  String recurrCancelTaskDesc(Object amount);

  /// No description provided for @recurrNextShort.
  ///
  /// In ru, this message translates to:
  /// **'след. {date}'**
  String recurrNextShort(Object date);

  /// No description provided for @recurrCancelBy.
  ///
  /// In ru, this message translates to:
  /// **'Отменить до {date}'**
  String recurrCancelBy(Object date);

  /// No description provided for @freeUntilMonthEnd.
  ///
  /// In ru, this message translates to:
  /// **'до конца месяца'**
  String get freeUntilMonthEnd;

  /// No description provided for @freePerDayLeft.
  ///
  /// In ru, this message translates to:
  /// **'≈ {amount} в день · до конца месяца осталось {days} дн.'**
  String freePerDayLeft(Object amount, Object days);

  /// No description provided for @freeBreakdown.
  ///
  /// In ru, this message translates to:
  /// **'Разбивка'**
  String get freeBreakdown;

  /// No description provided for @freeHowCalculated.
  ///
  /// In ru, this message translates to:
  /// **'Как считается «Свободно»'**
  String get freeHowCalculated;

  /// No description provided for @freeBalanceOnAccounts.
  ///
  /// In ru, this message translates to:
  /// **'Баланс на счетах'**
  String get freeBalanceOnAccounts;

  /// No description provided for @freePlannedIncome.
  ///
  /// In ru, this message translates to:
  /// **'Доходы по плану'**
  String get freePlannedIncome;

  /// No description provided for @freeMandatoryExpenses.
  ///
  /// In ru, this message translates to:
  /// **'Обязательные расходы'**
  String get freeMandatoryExpenses;

  /// No description provided for @freeExplanation.
  ///
  /// In ru, this message translates to:
  /// **'Сумма, которую можно потратить без влияния на обязательные платежи.'**
  String get freeExplanation;

  /// No description provided for @fhMoneySection.
  ///
  /// In ru, this message translates to:
  /// **'Деньги'**
  String get fhMoneySection;

  /// No description provided for @fhRecordsCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} записей'**
  String fhRecordsCount(Object count);

  /// No description provided for @fhActiveCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} активных'**
  String fhActiveCount(Object count);

  /// No description provided for @fhCategoriesCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} категорий'**
  String fhCategoriesCount(Object count);

  /// No description provided for @fhMembersCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} человек'**
  String fhMembersCount(Object count);

  /// No description provided for @fhLimitsCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} лимитов'**
  String fhLimitsCount(Object count);

  /// No description provided for @fhGoalsCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} целей'**
  String fhGoalsCount(Object count);

  /// No description provided for @fhTogetherSub.
  ///
  /// In ru, this message translates to:
  /// **'Деньги и задачи вместе'**
  String get fhTogetherSub;

  /// No description provided for @fhLoansCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} кредитов'**
  String fhLoansCount(Object count);

  /// No description provided for @fhOpenCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} открытых'**
  String fhOpenCount(Object count);

  /// No description provided for @fhAccountsCount.
  ///
  /// In ru, this message translates to:
  /// **'{count} {word}'**
  String fhAccountsCount(Object count, Object word);

  /// No description provided for @fhAccountWord1.
  ///
  /// In ru, this message translates to:
  /// **'счёт'**
  String get fhAccountWord1;

  /// No description provided for @fhAccountWord2.
  ///
  /// In ru, this message translates to:
  /// **'счёта'**
  String get fhAccountWord2;

  /// No description provided for @fhAccountWordMany.
  ///
  /// In ru, this message translates to:
  /// **'счетов'**
  String get fhAccountWordMany;

  /// No description provided for @mcBudgetWord1.
  ///
  /// In ru, this message translates to:
  /// **'бюджет'**
  String get mcBudgetWord1;

  /// No description provided for @mcBudgetWord2.
  ///
  /// In ru, this message translates to:
  /// **'бюджета'**
  String get mcBudgetWord2;

  /// No description provided for @mcBudgetWordMany.
  ///
  /// In ru, this message translates to:
  /// **'бюджетов'**
  String get mcBudgetWordMany;

  /// No description provided for @mcExpensesGrewMoney.
  ///
  /// In ru, this message translates to:
  /// **'Расходы выросли относительно прошлого месяца на {amount}.'**
  String mcExpensesGrewMoney(Object amount);

  /// No description provided for @mcOverspentBy.
  ///
  /// In ru, this message translates to:
  /// **'Превышение: {amount}'**
  String mcOverspentBy(Object amount);

  /// No description provided for @dashboardSyncing.
  ///
  /// In ru, this message translates to:
  /// **'Синхронизация...'**
  String get dashboardSyncing;

  /// No description provided for @dashboardPayMany.
  ///
  /// In ru, this message translates to:
  /// **'Оплатить ({count})'**
  String dashboardPayMany(Object count);

  /// No description provided for @dashboardPayOne.
  ///
  /// In ru, this message translates to:
  /// **'Оплатить: {title}'**
  String dashboardPayOne(Object title);

  /// No description provided for @dashboardDoMany.
  ///
  /// In ru, this message translates to:
  /// **'Выполнить ({count})'**
  String dashboardDoMany(Object count);

  /// No description provided for @dashboardDoOne.
  ///
  /// In ru, this message translates to:
  /// **'Выполнить: {title}'**
  String dashboardDoOne(Object title);

  /// No description provided for @dashboardShortfall.
  ///
  /// In ru, this message translates to:
  /// **'Свободных средств ({free}) не хватает на обязательные платежи до конца месяца ({mandatory}). Нехватка: {shortfall}.'**
  String dashboardShortfall(Object free, Object mandatory, Object shortfall);

  /// No description provided for @dashboardMarkDone.
  ///
  /// In ru, this message translates to:
  /// **'Отметить «{title}» выполненной'**
  String dashboardMarkDone(Object title);

  /// No description provided for @dashboardDueToday.
  ///
  /// In ru, this message translates to:
  /// **'сегодня'**
  String get dashboardDueToday;

  /// No description provided for @dashboardDueTomorrow.
  ///
  /// In ru, this message translates to:
  /// **'завтра'**
  String get dashboardDueTomorrow;

  /// No description provided for @dashboardDueInDays.
  ///
  /// In ru, this message translates to:
  /// **'через {days} дн.'**
  String dashboardDueInDays(Object days);

  /// No description provided for @debtSettleFooter.
  ///
  /// In ru, this message translates to:
  /// **'Достаточно {count} {word} — каждый закрывает разницу целиком.'**
  String debtSettleFooter(Object count, Object word);

  /// No description provided for @debtSettleNoAccount.
  ///
  /// In ru, this message translates to:
  /// **'Нет счёта'**
  String get debtSettleNoAccount;

  /// No description provided for @debtSettleNoAccountMsg.
  ///
  /// In ru, this message translates to:
  /// **'Сначала создайте счёт, чтобы записать расчёт.'**
  String get debtSettleNoAccountMsg;

  /// No description provided for @debtSettleConfirmTitle.
  ///
  /// In ru, this message translates to:
  /// **'Закрыть расчёт?'**
  String get debtSettleConfirmTitle;

  /// No description provided for @debtSettleConfirmMsg.
  ///
  /// In ru, this message translates to:
  /// **'Будет записана одна операция на «{account}» и закрыты все долги этой пары.'**
  String debtSettleConfirmMsg(Object account);

  /// No description provided for @debtSettleAction.
  ///
  /// In ru, this message translates to:
  /// **'Рассчитаться'**
  String get debtSettleAction;

  /// No description provided for @debtPartialPayTitle.
  ///
  /// In ru, this message translates to:
  /// **'Частичное погашение'**
  String get debtPartialPayTitle;

  /// No description provided for @debtReducedMsg.
  ///
  /// In ru, this message translates to:
  /// **'Долг уменьшен на {amount}'**
  String debtReducedMsg(Object amount);

  /// No description provided for @reconcileInvalidAmount.
  ///
  /// In ru, this message translates to:
  /// **'Неверная сумма'**
  String get reconcileInvalidAmount;

  /// No description provided for @reconcileInvalidAmountMsg.
  ///
  /// In ru, this message translates to:
  /// **'Введите число, например 1250,50.'**
  String get reconcileInvalidAmountMsg;

  /// No description provided for @reconcileAdjustNote.
  ///
  /// In ru, this message translates to:
  /// **'Корректировка баланса'**
  String get reconcileAdjustNote;

  /// No description provided for @reconcileSheetTitle.
  ///
  /// In ru, this message translates to:
  /// **'Сверка: {name}'**
  String reconcileSheetTitle(Object name);

  /// No description provided for @reconcileBookedBalance.
  ///
  /// In ru, this message translates to:
  /// **'Учтённый баланс: {money}'**
  String reconcileBookedBalance(Object money);

  /// No description provided for @reconcileActualHint.
  ///
  /// In ru, this message translates to:
  /// **'Фактический баланс'**
  String get reconcileActualHint;

  /// No description provided for @reconcileDateLabel.
  ///
  /// In ru, this message translates to:
  /// **'Дата сверки'**
  String get reconcileDateLabel;

  /// No description provided for @reconcileEnterActual.
  ///
  /// In ru, this message translates to:
  /// **'Введите фактический баланс'**
  String get reconcileEnterActual;

  /// No description provided for @reconcileMatchNote.
  ///
  /// In ru, this message translates to:
  /// **'Баланс совпадает — будет только отмечена дата сверки.'**
  String get reconcileMatchNote;

  /// No description provided for @reconcileAdjustLabel.
  ///
  /// In ru, this message translates to:
  /// **'Корректировка: '**
  String get reconcileAdjustLabel;

  /// No description provided for @reconcileMarkOk.
  ///
  /// In ru, this message translates to:
  /// **'Отметить сверенным'**
  String get reconcileMarkOk;

  /// No description provided for @mgTaskArchived.
  ///
  /// In ru, this message translates to:
  /// **'В архиве · {tasks}'**
  String mgTaskArchived(Object tasks);

  /// No description provided for @listDetailProgress.
  ///
  /// In ru, this message translates to:
  /// **'{done} из {total}'**
  String listDetailProgress(Object done, Object total);

  /// No description provided for @listDetailCreateExpense.
  ///
  /// In ru, this message translates to:
  /// **'Создать расход на {amount}'**
  String listDetailCreateExpense(Object amount);

  /// No description provided for @listDetailTitleLabel.
  ///
  /// In ru, this message translates to:
  /// **'Название списка'**
  String get listDetailTitleLabel;

  /// No description provided for @listActionUnarchive.
  ///
  /// In ru, this message translates to:
  /// **'Вернуть из архива'**
  String get listActionUnarchive;

  /// No description provided for @listActionArchive.
  ///
  /// In ru, this message translates to:
  /// **'В архив'**
  String get listActionArchive;

  /// No description provided for @listDeleteQ.
  ///
  /// In ru, this message translates to:
  /// **'Удалить список?'**
  String get listDeleteQ;

  /// No description provided for @listDeleteDesc.
  ///
  /// In ru, this message translates to:
  /// **'Список и его позиции будут удалены.'**
  String get listDeleteDesc;

  /// No description provided for @insightsAvgDay.
  ///
  /// In ru, this message translates to:
  /// **'Средний день'**
  String get insightsAvgDay;

  /// No description provided for @insightsGoals.
  ///
  /// In ru, this message translates to:
  /// **'Цели'**
  String get insightsGoals;

  /// No description provided for @insightsMoreDetail.
  ///
  /// In ru, this message translates to:
  /// **'Подробнее'**
  String get insightsMoreDetail;

  /// No description provided for @insightsReports.
  ///
  /// In ru, this message translates to:
  /// **'Отчёты'**
  String get insightsReports;

  /// No description provided for @insightsReportsSub.
  ///
  /// In ru, this message translates to:
  /// **'Доходы, расходы и бюджеты по месяцам'**
  String get insightsReportsSub;

  /// No description provided for @insightsFocusStats.
  ///
  /// In ru, this message translates to:
  /// **'Статистика фокуса'**
  String get insightsFocusStats;

  /// No description provided for @insightsFocusStatsSub.
  ///
  /// In ru, this message translates to:
  /// **'Сессии, теги и недельная цель'**
  String get insightsFocusStatsSub;

  /// No description provided for @insightsPeriodDay.
  ///
  /// In ru, this message translates to:
  /// **'День'**
  String get insightsPeriodDay;

  /// No description provided for @insightsPeriodWeek.
  ///
  /// In ru, this message translates to:
  /// **'Неделя'**
  String get insightsPeriodWeek;

  /// No description provided for @insightsPeriodMonth.
  ///
  /// In ru, this message translates to:
  /// **'Месяц'**
  String get insightsPeriodMonth;

  /// No description provided for @insightsPeriodYear.
  ///
  /// In ru, this message translates to:
  /// **'Год'**
  String get insightsPeriodYear;

  /// No description provided for @insightsNew.
  ///
  /// In ru, this message translates to:
  /// **'новое'**
  String get insightsNew;

  /// No description provided for @insightsGoalProgress.
  ///
  /// In ru, this message translates to:
  /// **'{title}, {current} из {target}'**
  String insightsGoalProgress(Object current, Object target, Object title);

  /// No description provided for @insightsYearLabel.
  ///
  /// In ru, this message translates to:
  /// **'{year} год'**
  String insightsYearLabel(Object year);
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
      <String>['en', 'ru'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'ru':
      return AppLocalizationsRu();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
