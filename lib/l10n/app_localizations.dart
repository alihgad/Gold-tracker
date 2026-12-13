import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';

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
    Locale('ar'),
    Locale('en'),
  ];

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'Gold Tracker'**
  String get appTitle;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @portfolio.
  ///
  /// In en, this message translates to:
  /// **'Portfolio'**
  String get portfolio;

  /// No description provided for @transactions.
  ///
  /// In en, this message translates to:
  /// **'Transactions'**
  String get transactions;

  /// No description provided for @analytics.
  ///
  /// In en, this message translates to:
  /// **'Analytics'**
  String get analytics;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Transaction details'**
  String get details;

  /// No description provided for @storageFailed.
  ///
  /// In en, this message translates to:
  /// **'Unable to open saved records'**
  String get storageFailed;

  /// No description provided for @onboardingFirst.
  ///
  /// In en, this message translates to:
  /// **'Step 1 of 2'**
  String get onboardingFirst;

  /// No description provided for @onboardingSecond.
  ///
  /// In en, this message translates to:
  /// **'Step 2 of 2'**
  String get onboardingSecond;

  /// No description provided for @buy.
  ///
  /// In en, this message translates to:
  /// **'Buy gold'**
  String get buy;

  /// No description provided for @sell.
  ///
  /// In en, this message translates to:
  /// **'Sell gold'**
  String get sell;

  /// No description provided for @dealerBuy.
  ///
  /// In en, this message translates to:
  /// **'Dealer pays you'**
  String get dealerBuy;

  /// No description provided for @dealerSell.
  ///
  /// In en, this message translates to:
  /// **'You pay the dealer'**
  String get dealerSell;

  /// No description provided for @unavailable.
  ///
  /// In en, this message translates to:
  /// **'Price unavailable'**
  String get unavailable;

  /// No description provided for @stale.
  ///
  /// In en, this message translates to:
  /// **'Last known price'**
  String get stale;

  /// No description provided for @oversell.
  ///
  /// In en, this message translates to:
  /// **'Insufficient gold on this date'**
  String get oversell;

  /// No description provided for @realized.
  ///
  /// In en, this message translates to:
  /// **'Realized gain or loss'**
  String get realized;

  /// No description provided for @unrealized.
  ///
  /// In en, this message translates to:
  /// **'Unrealized gain or loss'**
  String get unrealized;

  /// No description provided for @empty.
  ///
  /// In en, this message translates to:
  /// **'No gold recorded yet'**
  String get empty;

  /// No description provided for @welcome.
  ///
  /// In en, this message translates to:
  /// **'Track your gold in Egyptian pounds'**
  String get welcome;

  /// No description provided for @storage.
  ///
  /// In en, this message translates to:
  /// **'Records stay on this device unless you export them or system backups are enabled. The local database is unencrypted.'**
  String get storage;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'Arabic'**
  String get arabic;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name (optional)'**
  String get name;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @camera.
  ///
  /// In en, this message translates to:
  /// **'Take photo'**
  String get camera;

  /// No description provided for @gallery.
  ///
  /// In en, this message translates to:
  /// **'Choose photo'**
  String get gallery;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// No description provided for @cameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable'**
  String get cameraUnavailable;

  /// No description provided for @invalidPhoto.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPEG or PNG up to 5 MiB and 12 megapixels.'**
  String get invalidPhoto;

  /// No description provided for @skip.
  ///
  /// In en, this message translates to:
  /// **'Skip'**
  String get skip;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get next;

  /// No description provided for @save.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get save;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @confirmDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete this transaction and recalculate balances?'**
  String get confirmDelete;

  /// No description provided for @discard.
  ///
  /// In en, this message translates to:
  /// **'Discard changes?'**
  String get discard;

  /// No description provided for @karat.
  ///
  /// In en, this message translates to:
  /// **'Karat'**
  String get karat;

  /// No description provided for @weight.
  ///
  /// In en, this message translates to:
  /// **'Weight (g)'**
  String get weight;

  /// No description provided for @available.
  ///
  /// In en, this message translates to:
  /// **'Available weight'**
  String get available;

  /// No description provided for @perGram.
  ///
  /// In en, this message translates to:
  /// **'Price per gram'**
  String get perGram;

  /// No description provided for @total.
  ///
  /// In en, this message translates to:
  /// **'Total (EGP)'**
  String get total;

  /// No description provided for @paid.
  ///
  /// In en, this message translates to:
  /// **'Final amount paid including fees'**
  String get paid;

  /// No description provided for @received.
  ///
  /// In en, this message translates to:
  /// **'Final proceeds'**
  String get received;

  /// No description provided for @dateTime.
  ///
  /// In en, this message translates to:
  /// **'Date and time'**
  String get dateTime;

  /// No description provided for @note.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get note;

  /// No description provided for @preview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get preview;

  /// No description provided for @invalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid positive amount'**
  String get invalid;

  /// No description provided for @precision.
  ///
  /// In en, this message translates to:
  /// **'Use up to two decimals for money and three for grams'**
  String get precision;

  /// No description provided for @future.
  ///
  /// In en, this message translates to:
  /// **'Choose a time no later than now'**
  String get future;

  /// No description provided for @overflow.
  ///
  /// In en, this message translates to:
  /// **'Value exceeds the supported limit'**
  String get overflow;

  /// No description provided for @historyConflict.
  ///
  /// In en, this message translates to:
  /// **'This change would leave too little gold for a later sale.'**
  String get historyConflict;

  /// No description provided for @cost.
  ///
  /// In en, this message translates to:
  /// **'Remaining cost'**
  String get cost;

  /// No description provided for @value.
  ///
  /// In en, this message translates to:
  /// **'Estimated sale value'**
  String get value;

  /// No description provided for @average.
  ///
  /// In en, this message translates to:
  /// **'Average cost per gram'**
  String get average;

  /// No description provided for @combined.
  ///
  /// In en, this message translates to:
  /// **'Total gain or loss'**
  String get combined;

  /// No description provided for @purchases.
  ///
  /// In en, this message translates to:
  /// **'Lifetime purchases'**
  String get purchases;

  /// No description provided for @proceeds.
  ///
  /// In en, this message translates to:
  /// **'Lifetime sale proceeds'**
  String get proceeds;

  /// No description provided for @allocation.
  ///
  /// In en, this message translates to:
  /// **'Cost of gold sold'**
  String get allocation;

  /// No description provided for @prices.
  ///
  /// In en, this message translates to:
  /// **'Gold prices'**
  String get prices;

  /// No description provided for @source.
  ///
  /// In en, this message translates to:
  /// **'Source'**
  String get source;

  /// No description provided for @dealer.
  ///
  /// In en, this message translates to:
  /// **'Dealer'**
  String get dealer;

  /// No description provided for @updated.
  ///
  /// In en, this message translates to:
  /// **'Market update'**
  String get updated;

  /// No description provided for @fetched.
  ///
  /// In en, this message translates to:
  /// **'Retrieved'**
  String get fetched;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @fresh.
  ///
  /// In en, this message translates to:
  /// **'Recent quote'**
  String get fresh;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'Update time unknown'**
  String get unknown;

  /// No description provided for @indicative.
  ///
  /// In en, this message translates to:
  /// **'Indicative prices only. Confirm with the dealer. This is not financial advice.'**
  String get indicative;

  /// No description provided for @offline.
  ///
  /// In en, this message translates to:
  /// **'Offline. Saved records remain available.'**
  String get offline;

  /// No description provided for @rateLimit.
  ///
  /// In en, this message translates to:
  /// **'Please wait before refreshing again.'**
  String get rateLimit;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @loading.
  ///
  /// In en, this message translates to:
  /// **'Loading'**
  String get loading;

  /// No description provided for @failed.
  ///
  /// In en, this message translates to:
  /// **'Could not complete the operation. Try again.'**
  String get failed;

  /// No description provided for @noResults.
  ///
  /// In en, this message translates to:
  /// **'No matching transactions'**
  String get noResults;

  /// No description provided for @clearFilters.
  ///
  /// In en, this message translates to:
  /// **'Clear filters'**
  String get clearFilters;

  /// No description provided for @all.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get all;

  /// No description provided for @week.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get week;

  /// No description provided for @month.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get month;

  /// No description provided for @noHistory.
  ///
  /// In en, this message translates to:
  /// **'History begins when prices are recorded.'**
  String get noHistory;

  /// No description provided for @theme.
  ///
  /// In en, this message translates to:
  /// **'Theme'**
  String get theme;

  /// No description provided for @system.
  ///
  /// In en, this message translates to:
  /// **'System'**
  String get system;

  /// No description provided for @light.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get light;

  /// No description provided for @dark.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get dark;

  /// No description provided for @hide.
  ///
  /// In en, this message translates to:
  /// **'Hide balances'**
  String get hide;

  /// No description provided for @show.
  ///
  /// In en, this message translates to:
  /// **'Show balances'**
  String get show;

  /// No description provided for @hidden.
  ///
  /// In en, this message translates to:
  /// **'Hidden'**
  String get hidden;

  /// No description provided for @lock.
  ///
  /// In en, this message translates to:
  /// **'App lock'**
  String get lock;

  /// No description provided for @unlock.
  ///
  /// In en, this message translates to:
  /// **'Unlock'**
  String get unlock;

  /// No description provided for @authenticate.
  ///
  /// In en, this message translates to:
  /// **'Verify your identity to access your gold records'**
  String get authenticate;

  /// No description provided for @credential.
  ///
  /// In en, this message translates to:
  /// **'Use device credentials'**
  String get credential;

  /// No description provided for @enroll.
  ///
  /// In en, this message translates to:
  /// **'Set up a screen lock in device settings.'**
  String get enroll;

  /// No description provided for @permission.
  ///
  /// In en, this message translates to:
  /// **'Allow access in device settings.'**
  String get permission;

  /// No description provided for @backup.
  ///
  /// In en, this message translates to:
  /// **'Backup and restore'**
  String get backup;

  /// No description provided for @exportFile.
  ///
  /// In en, this message translates to:
  /// **'Export encrypted backup'**
  String get exportFile;

  /// No description provided for @restore.
  ///
  /// In en, this message translates to:
  /// **'Restore backup'**
  String get restore;

  /// No description provided for @password.
  ///
  /// In en, this message translates to:
  /// **'Passphrase'**
  String get password;

  /// No description provided for @repeatPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm passphrase'**
  String get repeatPassword;

  /// No description provided for @mismatch.
  ///
  /// In en, this message translates to:
  /// **'Passphrases do not match'**
  String get mismatch;

  /// No description provided for @loss.
  ///
  /// In en, this message translates to:
  /// **'A lost passphrase cannot be recovered.'**
  String get loss;

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace all local records with this backup?'**
  String get replace;

  /// No description provided for @badBackup.
  ///
  /// In en, this message translates to:
  /// **'Incorrect passphrase or damaged backup'**
  String get badBackup;

  /// No description provided for @unsupported.
  ///
  /// In en, this message translates to:
  /// **'Unsupported file version'**
  String get unsupported;

  /// No description provided for @tooLarge.
  ///
  /// In en, this message translates to:
  /// **'File exceeds the size limit'**
  String get tooLarge;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @grams.
  ///
  /// In en, this message translates to:
  /// **'g'**
  String get grams;

  /// No description provided for @currency.
  ///
  /// In en, this message translates to:
  /// **'EGP'**
  String get currency;

  /// No description provided for @firstBuy.
  ///
  /// In en, this message translates to:
  /// **'Record a purchase before selling'**
  String get firstBuy;

  /// No description provided for @changed.
  ///
  /// In en, this message translates to:
  /// **'Records changed. Review again before saving.'**
  String get changed;

  /// No description provided for @missingRecord.
  ///
  /// In en, this message translates to:
  /// **'Transaction no longer available'**
  String get missingRecord;

  /// No description provided for @invalidTime.
  ///
  /// In en, this message translates to:
  /// **'Choose a valid local time'**
  String get invalidTime;

  /// No description provided for @closed.
  ///
  /// In en, this message translates to:
  /// **'Sold in full'**
  String get closed;

  /// No description provided for @saved.
  ///
  /// In en, this message translates to:
  /// **'Changes saved'**
  String get saved;

  /// No description provided for @noteLimit.
  ///
  /// In en, this message translates to:
  /// **'Maximum 500 characters'**
  String get noteLimit;

  /// No description provided for @share.
  ///
  /// In en, this message translates to:
  /// **'Share encrypted file'**
  String get share;

  /// No description provided for @quoteCount.
  ///
  /// In en, this message translates to:
  /// **'Price observations'**
  String get quoteCount;

  /// No description provided for @invalidBackup.
  ///
  /// In en, this message translates to:
  /// **'Invalid backup contents'**
  String get invalidBackup;

  /// No description provided for @passwordLength.
  ///
  /// In en, this message translates to:
  /// **'Enter a passphrase of 1–1024 UTF-8 bytes'**
  String get passwordLength;

  /// No description provided for @priceUnit.
  ///
  /// In en, this message translates to:
  /// **'EGP per gram'**
  String get priceUnit;

  /// No description provided for @timeout.
  ///
  /// In en, this message translates to:
  /// **'Price update timed out'**
  String get timeout;

  /// No description provided for @lockFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not read the lock settings'**
  String get lockFailed;

  /// No description provided for @noRange.
  ///
  /// In en, this message translates to:
  /// **'No observations in this period'**
  String get noRange;

  /// No description provided for @chartList.
  ///
  /// In en, this message translates to:
  /// **'View data as a list'**
  String get chartList;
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
      <String>['ar', 'en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'ar':
      return AppLocalizationsAr();
    case 'en':
      return AppLocalizationsEn();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
