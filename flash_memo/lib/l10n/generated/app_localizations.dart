import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_zh.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'generated/app_localizations.dart';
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
    Locale('en'),
    Locale('zh'),
    Locale.fromSubtags(languageCode: 'zh', scriptCode: 'Hant')
  ];

  /// No description provided for @appTitle.
  ///
  /// In zh, this message translates to:
  /// **'FlashMemo'**
  String get appTitle;

  /// No description provided for @tabStudy.
  ///
  /// In zh, this message translates to:
  /// **'学习'**
  String get tabStudy;

  /// No description provided for @tabDeck.
  ///
  /// In zh, this message translates to:
  /// **'单词本'**
  String get tabDeck;

  /// No description provided for @tabStats.
  ///
  /// In zh, this message translates to:
  /// **'统计'**
  String get tabStats;

  /// No description provided for @tabSettings.
  ///
  /// In zh, this message translates to:
  /// **'设置'**
  String get tabSettings;

  /// No description provided for @settingsTheme.
  ///
  /// In zh, this message translates to:
  /// **'主题'**
  String get settingsTheme;

  /// No description provided for @settingsAccentColor.
  ///
  /// In zh, this message translates to:
  /// **'强调色'**
  String get settingsAccentColor;

  /// No description provided for @settingsAnimationStyle.
  ///
  /// In zh, this message translates to:
  /// **'动画风格'**
  String get settingsAnimationStyle;

  /// No description provided for @settingsDailyGoal.
  ///
  /// In zh, this message translates to:
  /// **'每日目标'**
  String get settingsDailyGoal;

  /// No description provided for @settingsNotification.
  ///
  /// In zh, this message translates to:
  /// **'通知'**
  String get settingsNotification;

  /// No description provided for @settingsData.
  ///
  /// In zh, this message translates to:
  /// **'数据管理'**
  String get settingsData;

  /// No description provided for @themeLight.
  ///
  /// In zh, this message translates to:
  /// **'明亮'**
  String get themeLight;

  /// No description provided for @themeDark.
  ///
  /// In zh, this message translates to:
  /// **'暗黑'**
  String get themeDark;

  /// No description provided for @themeSystem.
  ///
  /// In zh, this message translates to:
  /// **'跟随系统'**
  String get themeSystem;

  /// No description provided for @animationBasic.
  ///
  /// In zh, this message translates to:
  /// **'基础'**
  String get animationBasic;

  /// No description provided for @animationFancy.
  ///
  /// In zh, this message translates to:
  /// **'华丽'**
  String get animationFancy;

  /// No description provided for @startStudy.
  ///
  /// In zh, this message translates to:
  /// **'开始学习'**
  String get startStudy;

  /// No description provided for @addWord.
  ///
  /// In zh, this message translates to:
  /// **'添加单词'**
  String get addWord;

  /// No description provided for @importCsv.
  ///
  /// In zh, this message translates to:
  /// **'导入 CSV'**
  String get importCsv;

  /// No description provided for @exportCsv.
  ///
  /// In zh, this message translates to:
  /// **'导出 CSV'**
  String get exportCsv;

  /// No description provided for @delete.
  ///
  /// In zh, this message translates to:
  /// **'删除'**
  String get delete;

  /// No description provided for @edit.
  ///
  /// In zh, this message translates to:
  /// **'编辑'**
  String get edit;

  /// No description provided for @save.
  ///
  /// In zh, this message translates to:
  /// **'保存'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In zh, this message translates to:
  /// **'取消'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In zh, this message translates to:
  /// **'确认'**
  String get confirm;

  /// No description provided for @search.
  ///
  /// In zh, this message translates to:
  /// **'搜索'**
  String get search;

  /// No description provided for @word.
  ///
  /// In zh, this message translates to:
  /// **'单词'**
  String get word;

  /// No description provided for @phonetic.
  ///
  /// In zh, this message translates to:
  /// **'音标'**
  String get phonetic;

  /// No description provided for @definition.
  ///
  /// In zh, this message translates to:
  /// **'释义'**
  String get definition;

  /// No description provided for @example.
  ///
  /// In zh, this message translates to:
  /// **'例句'**
  String get example;

  /// No description provided for @deckName.
  ///
  /// In zh, this message translates to:
  /// **'单词本名称'**
  String get deckName;

  /// No description provided for @deckDescription.
  ///
  /// In zh, this message translates to:
  /// **'描述'**
  String get deckDescription;

  /// No description provided for @newDeck.
  ///
  /// In zh, this message translates to:
  /// **'新建单词本'**
  String get newDeck;

  /// No description provided for @defaultDeck.
  ///
  /// In zh, this message translates to:
  /// **'默认单词本'**
  String get defaultDeck;

  /// No description provided for @ratingAgain.
  ///
  /// In zh, this message translates to:
  /// **'完全不会'**
  String get ratingAgain;

  /// No description provided for @ratingHard.
  ///
  /// In zh, this message translates to:
  /// **'模糊'**
  String get ratingHard;

  /// No description provided for @ratingGood.
  ///
  /// In zh, this message translates to:
  /// **'记得'**
  String get ratingGood;

  /// No description provided for @ratingEasy.
  ///
  /// In zh, this message translates to:
  /// **'完美掌握'**
  String get ratingEasy;

  /// No description provided for @studyComplete.
  ///
  /// In zh, this message translates to:
  /// **'学习完成'**
  String get studyComplete;

  /// No description provided for @wordsStudied.
  ///
  /// In zh, this message translates to:
  /// **'已学单词'**
  String get wordsStudied;

  /// No description provided for @studyTime.
  ///
  /// In zh, this message translates to:
  /// **'学习时长'**
  String get studyTime;

  /// No description provided for @accuracy.
  ///
  /// In zh, this message translates to:
  /// **'正确率'**
  String get accuracy;

  /// No description provided for @streakDays.
  ///
  /// In zh, this message translates to:
  /// **'连续打卡'**
  String get streakDays;

  /// No description provided for @days.
  ///
  /// In zh, this message translates to:
  /// **'天'**
  String get days;

  /// No description provided for @notificationTime.
  ///
  /// In zh, this message translates to:
  /// **'提醒时间'**
  String get notificationTime;

  /// No description provided for @notificationEnabled.
  ///
  /// In zh, this message translates to:
  /// **'开启提醒'**
  String get notificationEnabled;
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
      <String>['en', 'zh'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when language+script codes are specified.
  switch (locale.languageCode) {
    case 'zh':
      {
        switch (locale.scriptCode) {
          case 'Hant':
            return AppLocalizationsZhHant();
        }
        break;
      }
  }

  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'zh':
      return AppLocalizationsZh();
  }

  throw FlutterError(
      'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
      'an issue with the localizations generation tool. Please file an issue '
      'on GitHub with a reproducible sample app and the gen-l10n configuration '
      'that was used.');
}
