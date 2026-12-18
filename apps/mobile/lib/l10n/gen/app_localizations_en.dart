// ignore: unused_import
import 'package:intl/intl.dart' as intl;
import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'Mindaam';

  @override
  String get commonContinue => 'Continue';

  @override
  String get commonCancel => 'Cancel';

  @override
  String get commonRetry => 'Try again';

  @override
  String get commonSave => 'Save';

  @override
  String get errorNetwork =>
      'Can\'t reach the server. Check your internet connection and try again.';

  @override
  String get errorGeneric => 'Something went wrong. Please try again.';

  @override
  String get splashCannotConnect => 'We couldn\'t load your account.';

  @override
  String get loginTitle => 'Welcome to Mindaam';

  @override
  String get loginSubtitle =>
      'Sign in or create an account with a one-time code.';

  @override
  String get loginMethodPhone => 'Phone';

  @override
  String get loginMethodEmail => 'Email';

  @override
  String get loginPhoneLabel => 'Mobile number';

  @override
  String get loginPhoneInvalid => 'Enter a valid 10-digit Indian mobile number';

  @override
  String get loginEmailLabel => 'Email address';

  @override
  String get loginEmailInvalid => 'Enter a valid email address';

  @override
  String get loginSendCode => 'Send code';

  @override
  String get otpTitle => 'Enter the code';

  @override
  String otpSentTo(String destination) {
    return 'We sent a 6-digit code to $destination.';
  }

  @override
  String get otpLabel => '6-digit code';

  @override
  String get otpInvalidLength => 'The code has 6 digits';

  @override
  String get otpVerify => 'Verify';

  @override
  String get otpResend => 'Resend code';

  @override
  String otpResendIn(int seconds) {
    return 'Resend code in ${seconds}s';
  }

  @override
  String get otpResent => 'We sent you a new code.';

  @override
  String get otpChangeDestination => 'Change number or email';

  @override
  String get genderTitle => 'How will you use Mindaam?';

  @override
  String get genderSubtitle => 'You can only choose this once.';

  @override
  String get genderMale => 'I\'m a man';

  @override
  String get genderMaleDetail => 'Call hosts by video or voice using coins.';

  @override
  String get genderFemale => 'I\'m a woman';

  @override
  String get genderFemaleDetail =>
      'Become a verified host and earn from calls.';

  @override
  String get genderConfirmTitle => 'Confirm your choice';

  @override
  String get genderConfirmBody => 'This can\'t be changed later.';

  @override
  String get genderConfirm => 'Confirm';

  @override
  String get consentTitle => 'Before you start';

  @override
  String get consentAge => 'I confirm I am 18 years or older.';

  @override
  String get consentTerms =>
      'I agree to the Terms of Service and Privacy Policy.';

  @override
  String consentTermsLink(String url) {
    return 'Read them at $url';
  }

  @override
  String get profileTitle => 'Set up your profile';

  @override
  String get profileName => 'Name';

  @override
  String get profileNameInvalid => 'Enter a name between 2 and 40 characters';

  @override
  String get profileDob => 'Date of birth';

  @override
  String get profileDobPick => 'Choose your date of birth';

  @override
  String get profileDobRequired => 'Choose your date of birth';

  @override
  String get profileLanguages => 'Languages you speak';

  @override
  String get profileLanguagesRequired => 'Pick at least one language';

  @override
  String get langEn => 'English';

  @override
  String get langMl => 'Malayalam';

  @override
  String get langTa => 'Tamil';

  @override
  String get langTe => 'Telugu';

  @override
  String get langKn => 'Kannada';

  @override
  String get langHi => 'Hindi';

  @override
  String homeGreeting(String name) {
    return 'Hi, $name';
  }

  @override
  String get homeCoins => 'Coin balance';

  @override
  String homeCoinsValue(int count) {
    return '$count coins';
  }

  @override
  String get hostsTitle => 'Online now';

  @override
  String get hostsAllLanguages => 'All languages';

  @override
  String get hostsEmpty => 'No hosts are online right now.';

  @override
  String hostsEmptyLanguage(String language) {
    return 'No hosts who speak $language are online right now.';
  }

  @override
  String get hostsEmptyHint => 'Pull down to check again.';

  @override
  String get hostsLoadFailed => 'We couldn\'t load the host list.';

  @override
  String get hostOnline => 'Online';

  @override
  String get hostBusy => 'In a call';

  @override
  String get hostOffline => 'Offline';

  @override
  String hostNameAge(String name, int age) {
    return '$name, $age';
  }

  @override
  String hostRating(String rating, int count) {
    return '$rating ($count)';
  }

  @override
  String get hostNew => 'New';

  @override
  String hostCoinsPerMinute(int coins) {
    return '$coins coins/min';
  }

  @override
  String get hostVideoCall => 'Video call';

  @override
  String get hostVoiceCall => 'Voice call';

  @override
  String get hostAbout => 'About';

  @override
  String get hostLanguages => 'Speaks';

  @override
  String get hostCannotCall =>
      'You can call her when she\'s online and not in a call.';

  @override
  String hostNeedCoins(int coins) {
    return 'You need at least $coins coins for one minute of this call.';
  }

  @override
  String get hostCallingNext => 'Calling arrives in the next build.';

  @override
  String get hostLoadFailed => 'We couldn\'t load this profile.';

  @override
  String get homeEarnings => 'Earnings';

  @override
  String get homeVerification => 'Verification';

  @override
  String get homeHostNext =>
      'Selfie and ID verification are coming in the next build.';

  @override
  String get verificationNotSubmitted => 'Not submitted yet';

  @override
  String get verificationPending => 'Under review';

  @override
  String get verificationApproved => 'Approved';

  @override
  String get verificationRejected => 'Rejected';

  @override
  String get settingsTitle => 'Settings';

  @override
  String settingsSignedInAs(String who) {
    return 'Signed in as $who';
  }

  @override
  String get settingsLogout => 'Log out';

  @override
  String get settingsDelete => 'Delete account';

  @override
  String get settingsDeleteTitle => 'Delete your account?';

  @override
  String get settingsDeleteBody =>
      'Your profile, coins and history will be permanently deleted. This can\'t be undone.';

  @override
  String get settingsDeleteConfirm => 'Delete permanently';
}
