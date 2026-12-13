// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appTitle => 'Gold Tracker';

  @override
  String get home => 'Home';

  @override
  String get portfolio => 'Portfolio';

  @override
  String get transactions => 'Transactions';

  @override
  String get analytics => 'Analytics';

  @override
  String get settings => 'Settings';

  @override
  String get details => 'Transaction details';

  @override
  String get storageFailed => 'Unable to open saved records';

  @override
  String get onboardingFirst => 'Step 1 of 2';

  @override
  String get onboardingSecond => 'Step 2 of 2';

  @override
  String get buy => 'Buy gold';

  @override
  String get sell => 'Sell gold';

  @override
  String get dealerBuy => 'Dealer pays you';

  @override
  String get dealerSell => 'You pay the dealer';

  @override
  String get unavailable => 'Price unavailable';

  @override
  String get stale => 'Last known price';

  @override
  String get oversell => 'Insufficient gold on this date';

  @override
  String get realized => 'Realized gain or loss';

  @override
  String get unrealized => 'Unrealized gain or loss';

  @override
  String get empty => 'No gold recorded yet';

  @override
  String get welcome => 'Track your gold in Egyptian pounds';

  @override
  String get storage =>
      'Records stay on this device unless you export them or system backups are enabled. The local database is unencrypted.';

  @override
  String get language => 'Language';

  @override
  String get english => 'English';

  @override
  String get arabic => 'Arabic';

  @override
  String get name => 'Name (optional)';

  @override
  String get profile => 'Profile';

  @override
  String get camera => 'Take photo';

  @override
  String get gallery => 'Choose photo';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get cameraUnavailable => 'Camera unavailable';

  @override
  String get invalidPhoto =>
      'Choose a JPEG or PNG up to 5 MiB and 12 megapixels.';

  @override
  String get skip => 'Skip';

  @override
  String get next => 'Continue';

  @override
  String get save => 'Save';

  @override
  String get cancel => 'Cancel';

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get confirmDelete =>
      'Delete this transaction and recalculate balances?';

  @override
  String get discard => 'Discard changes?';

  @override
  String get karat => 'Karat';

  @override
  String get weight => 'Weight (g)';

  @override
  String get available => 'Available weight';

  @override
  String get perGram => 'Price per gram';

  @override
  String get total => 'Total (EGP)';

  @override
  String get paid => 'Final amount paid including fees';

  @override
  String get received => 'Final proceeds';

  @override
  String get dateTime => 'Date and time';

  @override
  String get note => 'Note (optional)';

  @override
  String get preview => 'Preview';

  @override
  String get invalid => 'Enter a valid positive amount';

  @override
  String get precision =>
      'Use up to two decimals for money and three for grams';

  @override
  String get future => 'Choose a time no later than now';

  @override
  String get overflow => 'Value exceeds the supported limit';

  @override
  String get historyConflict =>
      'This change would leave too little gold for a later sale.';

  @override
  String get cost => 'Remaining cost';

  @override
  String get value => 'Estimated sale value';

  @override
  String get average => 'Average cost per gram';

  @override
  String get combined => 'Total gain or loss';

  @override
  String get purchases => 'Lifetime purchases';

  @override
  String get proceeds => 'Lifetime sale proceeds';

  @override
  String get allocation => 'Cost of gold sold';

  @override
  String get prices => 'Gold prices';

  @override
  String get source => 'Source';

  @override
  String get dealer => 'Dealer';

  @override
  String get updated => 'Market update';

  @override
  String get fetched => 'Retrieved';

  @override
  String get refresh => 'Refresh';

  @override
  String get fresh => 'Recent quote';

  @override
  String get unknown => 'Update time unknown';

  @override
  String get indicative =>
      'Indicative prices only. Confirm with the dealer. This is not financial advice.';

  @override
  String get offline => 'Offline. Saved records remain available.';

  @override
  String get rateLimit => 'Please wait before refreshing again.';

  @override
  String get retry => 'Retry';

  @override
  String get loading => 'Loading';

  @override
  String get failed => 'Could not complete the operation. Try again.';

  @override
  String get noResults => 'No matching transactions';

  @override
  String get clearFilters => 'Clear filters';

  @override
  String get all => 'All';

  @override
  String get week => '7 days';

  @override
  String get month => '30 days';

  @override
  String get noHistory => 'History begins when prices are recorded.';

  @override
  String get theme => 'Theme';

  @override
  String get system => 'System';

  @override
  String get light => 'Light';

  @override
  String get dark => 'Dark';

  @override
  String get hide => 'Hide balances';

  @override
  String get show => 'Show balances';

  @override
  String get hidden => 'Hidden';

  @override
  String get lock => 'App lock';

  @override
  String get unlock => 'Unlock';

  @override
  String get authenticate => 'Verify your identity to access your gold records';

  @override
  String get credential => 'Use device credentials';

  @override
  String get enroll => 'Set up a screen lock in device settings.';

  @override
  String get permission => 'Allow access in device settings.';

  @override
  String get backup => 'Backup and restore';

  @override
  String get exportFile => 'Export encrypted backup';

  @override
  String get restore => 'Restore backup';

  @override
  String get password => 'Passphrase';

  @override
  String get repeatPassword => 'Confirm passphrase';

  @override
  String get mismatch => 'Passphrases do not match';

  @override
  String get loss => 'A lost passphrase cannot be recovered.';

  @override
  String get replace => 'Replace all local records with this backup?';

  @override
  String get badBackup => 'Incorrect passphrase or damaged backup';

  @override
  String get unsupported => 'Unsupported file version';

  @override
  String get tooLarge => 'File exceeds the size limit';

  @override
  String get done => 'Done';

  @override
  String get grams => 'g';

  @override
  String get currency => 'EGP';

  @override
  String get firstBuy => 'Record a purchase before selling';

  @override
  String get changed => 'Records changed. Review again before saving.';

  @override
  String get missingRecord => 'Transaction no longer available';

  @override
  String get invalidTime => 'Choose a valid local time';

  @override
  String get closed => 'Sold in full';

  @override
  String get saved => 'Changes saved';

  @override
  String get noteLimit => 'Maximum 500 characters';

  @override
  String get share => 'Share encrypted file';

  @override
  String get quoteCount => 'Price observations';

  @override
  String get invalidBackup => 'Invalid backup contents';

  @override
  String get passwordLength => 'Enter a passphrase of 1–1024 UTF-8 bytes';

  @override
  String get priceUnit => 'EGP per gram';

  @override
  String get timeout => 'Price update timed out';

  @override
  String get lockFailed => 'Could not read the lock settings';

  @override
  String get noRange => 'No observations in this period';

  @override
  String get chartList => 'View data as a list';
}
