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
  String get hostLoadFailed => 'We couldn\'t load this profile.';

  @override
  String get callCalling => 'Calling…';

  @override
  String get callIncomingVideo => 'Incoming video call';

  @override
  String get callIncomingVoice => 'Incoming voice call';

  @override
  String get callConnecting => 'Connecting…';

  @override
  String get callAccept => 'Accept';

  @override
  String get callDecline => 'Decline';

  @override
  String get callCancel => 'Cancel';

  @override
  String get callEnd => 'End call';

  @override
  String get callMute => 'Mute';

  @override
  String get callUnmute => 'Unmute';

  @override
  String get callSpeaker => 'Speaker';

  @override
  String get callFlipCamera => 'Flip camera';

  @override
  String get callNoMedia =>
      'Video and audio need an Agora account. Ringing, the timer and billing are real.';

  @override
  String callCoinsLeft(int coins) {
    return '$coins coins left';
  }

  @override
  String callLowBalance(int seconds) {
    return 'Your coins run out in $seconds seconds.';
  }

  @override
  String get callEnded => 'Call ended';

  @override
  String get callDeclined => 'She can\'t take your call right now.';

  @override
  String get callCancelled => 'The caller hung up.';

  @override
  String get callNoAnswer => 'No answer';

  @override
  String get callMissed => 'Missed call';

  @override
  String get callNoCoinsCaller =>
      'The call ended because you ran out of coins.';

  @override
  String get callNoCoinsHost =>
      'The call ended because the caller ran out of coins.';

  @override
  String get callConnectionLost =>
      'The call dropped because the connection was lost.';

  @override
  String get callFailed => 'The call couldn\'t connect.';

  @override
  String get callDuration => 'Billed time';

  @override
  String callMinutes(int count) {
    return '$count min';
  }

  @override
  String get callCoinsSpent => 'Coins spent';

  @override
  String get callEarned => 'You earned';

  @override
  String get callRateTitle => 'How was your call?';

  @override
  String get callRated => 'Thanks for rating.';

  @override
  String get callDone => 'Done';

  @override
  String get verifyTitle => 'Get verified';

  @override
  String get verifyIntro =>
      'Our team checks every host before she can take calls. Add a selfie and a photo of a government ID such as Aadhaar, PAN, passport or driving licence. Your ID is deleted once we\'ve reviewed it.';

  @override
  String get verifySelfie => 'Selfie';

  @override
  String get verifySelfieHint => 'Your face clearly visible, no filters';

  @override
  String get verifyId => 'Photo ID';

  @override
  String get verifyIdHint => 'All four corners and your name readable';

  @override
  String get verifyAdd => 'Add';

  @override
  String get verifyRetake => 'Retake';

  @override
  String get verifySubmit => 'Submit for review';

  @override
  String get verifyBadType => 'Use a JPG or PNG photo.';

  @override
  String get verifyPendingTitle => 'We\'re checking your details';

  @override
  String get verifyPendingBody =>
      'This usually takes less than a day. You can go online as soon as you\'re approved.';

  @override
  String get verifyApprovedTitle => 'You\'re verified';

  @override
  String get verifyApprovedBody =>
      'Go online from the home screen to start taking calls.';

  @override
  String get verifyRejectedTitle => 'Please try again';

  @override
  String verifyRejectedReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String get homeGetVerified => 'Get verified';

  @override
  String get homeOnline => 'You\'re online';

  @override
  String get homeOnlineHint => 'Men can see you and call you.';

  @override
  String get homeOffline => 'You\'re offline';

  @override
  String get homeOfflineHint => 'Turn on to start taking calls.';

  @override
  String get coinsTitle => 'Buy coins';

  @override
  String get coinsBuy => 'Buy coins';

  @override
  String coinsAdded(int count) {
    return '$count coins added.';
  }

  @override
  String get coinsTestMode =>
      'Test mode: no money is taken, coins are added straight away.';

  @override
  String get coinsStoreSoon =>
      'Coin purchases open once the app is in the App Store and Play Store.';

  @override
  String get homeEarnings => 'Earnings';

  @override
  String get homeVerification => 'Verification';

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
