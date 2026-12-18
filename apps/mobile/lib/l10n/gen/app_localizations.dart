import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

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
/// import 'gen/app_localizations.dart';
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
  static const List<Locale> supportedLocales = <Locale>[Locale('en')];

  /// No description provided for @appName.
  ///
  /// In en, this message translates to:
  /// **'Mindaam'**
  String get appName;

  /// No description provided for @commonContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get commonContinue;

  /// No description provided for @commonCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get commonCancel;

  /// No description provided for @commonRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get commonRetry;

  /// No description provided for @commonSave.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get commonSave;

  /// No description provided for @errorNetwork.
  ///
  /// In en, this message translates to:
  /// **'Can\'t reach the server. Check your internet connection and try again.'**
  String get errorNetwork;

  /// No description provided for @errorGeneric.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Please try again.'**
  String get errorGeneric;

  /// No description provided for @splashCannotConnect.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load your account.'**
  String get splashCannotConnect;

  /// No description provided for @loginTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to Mindaam'**
  String get loginTitle;

  /// No description provided for @loginSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in or create an account with a one-time code.'**
  String get loginSubtitle;

  /// No description provided for @loginMethodPhone.
  ///
  /// In en, this message translates to:
  /// **'Phone'**
  String get loginMethodPhone;

  /// No description provided for @loginMethodEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get loginMethodEmail;

  /// No description provided for @loginPhoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get loginPhoneLabel;

  /// No description provided for @loginPhoneInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid 10-digit Indian mobile number'**
  String get loginPhoneInvalid;

  /// No description provided for @loginEmailLabel.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get loginEmailLabel;

  /// No description provided for @loginEmailInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get loginEmailInvalid;

  /// No description provided for @loginSendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get loginSendCode;

  /// No description provided for @otpTitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the code'**
  String get otpTitle;

  /// No description provided for @otpSentTo.
  ///
  /// In en, this message translates to:
  /// **'We sent a 6-digit code to {destination}.'**
  String otpSentTo(String destination);

  /// No description provided for @otpLabel.
  ///
  /// In en, this message translates to:
  /// **'6-digit code'**
  String get otpLabel;

  /// No description provided for @otpInvalidLength.
  ///
  /// In en, this message translates to:
  /// **'The code has 6 digits'**
  String get otpInvalidLength;

  /// No description provided for @otpVerify.
  ///
  /// In en, this message translates to:
  /// **'Verify'**
  String get otpVerify;

  /// No description provided for @otpResend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get otpResend;

  /// No description provided for @otpResendIn.
  ///
  /// In en, this message translates to:
  /// **'Resend code in {seconds}s'**
  String otpResendIn(int seconds);

  /// No description provided for @otpResent.
  ///
  /// In en, this message translates to:
  /// **'We sent you a new code.'**
  String get otpResent;

  /// No description provided for @otpChangeDestination.
  ///
  /// In en, this message translates to:
  /// **'Change number or email'**
  String get otpChangeDestination;

  /// No description provided for @genderTitle.
  ///
  /// In en, this message translates to:
  /// **'How will you use Mindaam?'**
  String get genderTitle;

  /// No description provided for @genderSubtitle.
  ///
  /// In en, this message translates to:
  /// **'You can only choose this once.'**
  String get genderSubtitle;

  /// No description provided for @genderMale.
  ///
  /// In en, this message translates to:
  /// **'I\'m a man'**
  String get genderMale;

  /// No description provided for @genderMaleDetail.
  ///
  /// In en, this message translates to:
  /// **'Call hosts by video or voice using coins.'**
  String get genderMaleDetail;

  /// No description provided for @genderFemale.
  ///
  /// In en, this message translates to:
  /// **'I\'m a woman'**
  String get genderFemale;

  /// No description provided for @genderFemaleDetail.
  ///
  /// In en, this message translates to:
  /// **'Become a verified host and earn from calls.'**
  String get genderFemaleDetail;

  /// No description provided for @genderConfirmTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm your choice'**
  String get genderConfirmTitle;

  /// No description provided for @genderConfirmBody.
  ///
  /// In en, this message translates to:
  /// **'This can\'t be changed later.'**
  String get genderConfirmBody;

  /// No description provided for @genderConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get genderConfirm;

  /// No description provided for @consentTitle.
  ///
  /// In en, this message translates to:
  /// **'Before you start'**
  String get consentTitle;

  /// No description provided for @consentAge.
  ///
  /// In en, this message translates to:
  /// **'I confirm I am 18 years or older.'**
  String get consentAge;

  /// No description provided for @consentTerms.
  ///
  /// In en, this message translates to:
  /// **'I agree to the Terms of Service and Privacy Policy.'**
  String get consentTerms;

  /// No description provided for @consentTermsLink.
  ///
  /// In en, this message translates to:
  /// **'Read them at {url}'**
  String consentTermsLink(String url);

  /// No description provided for @profileTitle.
  ///
  /// In en, this message translates to:
  /// **'Set up your profile'**
  String get profileTitle;

  /// No description provided for @profileName.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get profileName;

  /// No description provided for @profileNameInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a name between 2 and 40 characters'**
  String get profileNameInvalid;

  /// No description provided for @profileDob.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get profileDob;

  /// No description provided for @profileDobPick.
  ///
  /// In en, this message translates to:
  /// **'Choose your date of birth'**
  String get profileDobPick;

  /// No description provided for @profileDobRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose your date of birth'**
  String get profileDobRequired;

  /// No description provided for @profileLanguages.
  ///
  /// In en, this message translates to:
  /// **'Languages you speak'**
  String get profileLanguages;

  /// No description provided for @profileLanguagesRequired.
  ///
  /// In en, this message translates to:
  /// **'Pick at least one language'**
  String get profileLanguagesRequired;

  /// No description provided for @langEn.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get langEn;

  /// No description provided for @langMl.
  ///
  /// In en, this message translates to:
  /// **'Malayalam'**
  String get langMl;

  /// No description provided for @langTa.
  ///
  /// In en, this message translates to:
  /// **'Tamil'**
  String get langTa;

  /// No description provided for @langTe.
  ///
  /// In en, this message translates to:
  /// **'Telugu'**
  String get langTe;

  /// No description provided for @langKn.
  ///
  /// In en, this message translates to:
  /// **'Kannada'**
  String get langKn;

  /// No description provided for @langHi.
  ///
  /// In en, this message translates to:
  /// **'Hindi'**
  String get langHi;

  /// No description provided for @homeGreeting.
  ///
  /// In en, this message translates to:
  /// **'Hi, {name}'**
  String homeGreeting(String name);

  /// No description provided for @homeCoins.
  ///
  /// In en, this message translates to:
  /// **'Coin balance'**
  String get homeCoins;

  /// No description provided for @homeCoinsValue.
  ///
  /// In en, this message translates to:
  /// **'{count} coins'**
  String homeCoinsValue(int count);

  /// No description provided for @hostsTitle.
  ///
  /// In en, this message translates to:
  /// **'Online now'**
  String get hostsTitle;

  /// No description provided for @hostsAllLanguages.
  ///
  /// In en, this message translates to:
  /// **'All languages'**
  String get hostsAllLanguages;

  /// No description provided for @hostsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No hosts are online right now.'**
  String get hostsEmpty;

  /// No description provided for @hostsEmptyLanguage.
  ///
  /// In en, this message translates to:
  /// **'No hosts who speak {language} are online right now.'**
  String hostsEmptyLanguage(String language);

  /// No description provided for @hostsEmptyHint.
  ///
  /// In en, this message translates to:
  /// **'Pull down to check again.'**
  String get hostsEmptyHint;

  /// No description provided for @hostsLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load the host list.'**
  String get hostsLoadFailed;

  /// No description provided for @hostOnline.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get hostOnline;

  /// No description provided for @hostBusy.
  ///
  /// In en, this message translates to:
  /// **'In a call'**
  String get hostBusy;

  /// No description provided for @hostOffline.
  ///
  /// In en, this message translates to:
  /// **'Offline'**
  String get hostOffline;

  /// No description provided for @hostNameAge.
  ///
  /// In en, this message translates to:
  /// **'{name}, {age}'**
  String hostNameAge(String name, int age);

  /// No description provided for @hostRating.
  ///
  /// In en, this message translates to:
  /// **'{rating} ({count})'**
  String hostRating(String rating, int count);

  /// No description provided for @hostNew.
  ///
  /// In en, this message translates to:
  /// **'New'**
  String get hostNew;

  /// No description provided for @hostCoinsPerMinute.
  ///
  /// In en, this message translates to:
  /// **'{coins} coins/min'**
  String hostCoinsPerMinute(int coins);

  /// No description provided for @hostVideoCall.
  ///
  /// In en, this message translates to:
  /// **'Video call'**
  String get hostVideoCall;

  /// No description provided for @hostVoiceCall.
  ///
  /// In en, this message translates to:
  /// **'Voice call'**
  String get hostVoiceCall;

  /// No description provided for @hostAbout.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get hostAbout;

  /// No description provided for @hostLanguages.
  ///
  /// In en, this message translates to:
  /// **'Speaks'**
  String get hostLanguages;

  /// No description provided for @hostCannotCall.
  ///
  /// In en, this message translates to:
  /// **'You can call her when she\'s online and not in a call.'**
  String get hostCannotCall;

  /// No description provided for @hostNeedCoins.
  ///
  /// In en, this message translates to:
  /// **'You need at least {coins} coins for one minute of this call.'**
  String hostNeedCoins(int coins);

  /// No description provided for @hostLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn\'t load this profile.'**
  String get hostLoadFailed;

  /// No description provided for @callCalling.
  ///
  /// In en, this message translates to:
  /// **'Calling…'**
  String get callCalling;

  /// No description provided for @callIncomingVideo.
  ///
  /// In en, this message translates to:
  /// **'Incoming video call'**
  String get callIncomingVideo;

  /// No description provided for @callIncomingVoice.
  ///
  /// In en, this message translates to:
  /// **'Incoming voice call'**
  String get callIncomingVoice;

  /// No description provided for @callConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting…'**
  String get callConnecting;

  /// No description provided for @callAccept.
  ///
  /// In en, this message translates to:
  /// **'Accept'**
  String get callAccept;

  /// No description provided for @callDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get callDecline;

  /// No description provided for @callCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get callCancel;

  /// No description provided for @callEnd.
  ///
  /// In en, this message translates to:
  /// **'End call'**
  String get callEnd;

  /// No description provided for @callMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get callMute;

  /// No description provided for @callUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get callUnmute;

  /// No description provided for @callSpeaker.
  ///
  /// In en, this message translates to:
  /// **'Speaker'**
  String get callSpeaker;

  /// No description provided for @callFlipCamera.
  ///
  /// In en, this message translates to:
  /// **'Flip camera'**
  String get callFlipCamera;

  /// No description provided for @callNoMedia.
  ///
  /// In en, this message translates to:
  /// **'Video and audio need an Agora account. Ringing, the timer and billing are real.'**
  String get callNoMedia;

  /// No description provided for @callCoinsLeft.
  ///
  /// In en, this message translates to:
  /// **'{coins} coins left'**
  String callCoinsLeft(int coins);

  /// No description provided for @callLowBalance.
  ///
  /// In en, this message translates to:
  /// **'Your coins run out in {seconds} seconds.'**
  String callLowBalance(int seconds);

  /// No description provided for @callEnded.
  ///
  /// In en, this message translates to:
  /// **'Call ended'**
  String get callEnded;

  /// No description provided for @callDeclined.
  ///
  /// In en, this message translates to:
  /// **'She can\'t take your call right now.'**
  String get callDeclined;

  /// No description provided for @callCancelled.
  ///
  /// In en, this message translates to:
  /// **'The caller hung up.'**
  String get callCancelled;

  /// No description provided for @callNoAnswer.
  ///
  /// In en, this message translates to:
  /// **'No answer'**
  String get callNoAnswer;

  /// No description provided for @callMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed call'**
  String get callMissed;

  /// No description provided for @callNoCoinsCaller.
  ///
  /// In en, this message translates to:
  /// **'The call ended because you ran out of coins.'**
  String get callNoCoinsCaller;

  /// No description provided for @callNoCoinsHost.
  ///
  /// In en, this message translates to:
  /// **'The call ended because the caller ran out of coins.'**
  String get callNoCoinsHost;

  /// No description provided for @callConnectionLost.
  ///
  /// In en, this message translates to:
  /// **'The call dropped because the connection was lost.'**
  String get callConnectionLost;

  /// No description provided for @callFailed.
  ///
  /// In en, this message translates to:
  /// **'The call couldn\'t connect.'**
  String get callFailed;

  /// No description provided for @callDuration.
  ///
  /// In en, this message translates to:
  /// **'Billed time'**
  String get callDuration;

  /// No description provided for @callMinutes.
  ///
  /// In en, this message translates to:
  /// **'{count} min'**
  String callMinutes(int count);

  /// No description provided for @callCoinsSpent.
  ///
  /// In en, this message translates to:
  /// **'Coins spent'**
  String get callCoinsSpent;

  /// No description provided for @callEarned.
  ///
  /// In en, this message translates to:
  /// **'You earned'**
  String get callEarned;

  /// No description provided for @callRateTitle.
  ///
  /// In en, this message translates to:
  /// **'How was your call?'**
  String get callRateTitle;

  /// No description provided for @callRated.
  ///
  /// In en, this message translates to:
  /// **'Thanks for rating.'**
  String get callRated;

  /// No description provided for @callDone.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get callDone;

  /// No description provided for @verifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Get verified'**
  String get verifyTitle;

  /// No description provided for @verifyIntro.
  ///
  /// In en, this message translates to:
  /// **'Our team checks every host before she can take calls. Add a selfie and a photo of a government ID such as Aadhaar, PAN, passport or driving licence. Your ID is deleted once we\'ve reviewed it.'**
  String get verifyIntro;

  /// No description provided for @verifySelfie.
  ///
  /// In en, this message translates to:
  /// **'Selfie'**
  String get verifySelfie;

  /// No description provided for @verifySelfieHint.
  ///
  /// In en, this message translates to:
  /// **'Your face clearly visible, no filters'**
  String get verifySelfieHint;

  /// No description provided for @verifyId.
  ///
  /// In en, this message translates to:
  /// **'Photo ID'**
  String get verifyId;

  /// No description provided for @verifyIdHint.
  ///
  /// In en, this message translates to:
  /// **'All four corners and your name readable'**
  String get verifyIdHint;

  /// No description provided for @verifyAdd.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get verifyAdd;

  /// No description provided for @verifyRetake.
  ///
  /// In en, this message translates to:
  /// **'Retake'**
  String get verifyRetake;

  /// No description provided for @verifySubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit for review'**
  String get verifySubmit;

  /// No description provided for @verifyBadType.
  ///
  /// In en, this message translates to:
  /// **'Use a JPG or PNG photo.'**
  String get verifyBadType;

  /// No description provided for @verifyPendingTitle.
  ///
  /// In en, this message translates to:
  /// **'We\'re checking your details'**
  String get verifyPendingTitle;

  /// No description provided for @verifyPendingBody.
  ///
  /// In en, this message translates to:
  /// **'This usually takes less than a day. You can go online as soon as you\'re approved.'**
  String get verifyPendingBody;

  /// No description provided for @verifyApprovedTitle.
  ///
  /// In en, this message translates to:
  /// **'You\'re verified'**
  String get verifyApprovedTitle;

  /// No description provided for @verifyApprovedBody.
  ///
  /// In en, this message translates to:
  /// **'Go online from the home screen to start taking calls.'**
  String get verifyApprovedBody;

  /// No description provided for @verifyRejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Please try again'**
  String get verifyRejectedTitle;

  /// No description provided for @verifyRejectedReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String verifyRejectedReason(String reason);

  /// No description provided for @homeGetVerified.
  ///
  /// In en, this message translates to:
  /// **'Get verified'**
  String get homeGetVerified;

  /// No description provided for @homeOnline.
  ///
  /// In en, this message translates to:
  /// **'You\'re online'**
  String get homeOnline;

  /// No description provided for @homeOnlineHint.
  ///
  /// In en, this message translates to:
  /// **'Men can see you and call you.'**
  String get homeOnlineHint;

  /// No description provided for @homeOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get homeOffline;

  /// No description provided for @homeOfflineHint.
  ///
  /// In en, this message translates to:
  /// **'Turn on to start taking calls.'**
  String get homeOfflineHint;

  /// No description provided for @coinsTitle.
  ///
  /// In en, this message translates to:
  /// **'Buy coins'**
  String get coinsTitle;

  /// No description provided for @coinsBuy.
  ///
  /// In en, this message translates to:
  /// **'Buy coins'**
  String get coinsBuy;

  /// No description provided for @coinsAdded.
  ///
  /// In en, this message translates to:
  /// **'{count} coins added.'**
  String coinsAdded(int count);

  /// No description provided for @coinsTestMode.
  ///
  /// In en, this message translates to:
  /// **'Test mode: no money is taken, coins are added straight away.'**
  String get coinsTestMode;

  /// No description provided for @coinsStoreSoon.
  ///
  /// In en, this message translates to:
  /// **'Coin purchases open once the app is in the App Store and Play Store.'**
  String get coinsStoreSoon;

  /// No description provided for @homeEarnings.
  ///
  /// In en, this message translates to:
  /// **'Earnings'**
  String get homeEarnings;

  /// No description provided for @homeVerification.
  ///
  /// In en, this message translates to:
  /// **'Verification'**
  String get homeVerification;

  /// No description provided for @verificationNotSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Not submitted yet'**
  String get verificationNotSubmitted;

  /// No description provided for @verificationPending.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get verificationPending;

  /// No description provided for @verificationApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get verificationApproved;

  /// No description provided for @verificationRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get verificationRejected;

  /// No description provided for @settingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settingsTitle;

  /// No description provided for @settingsSignedInAs.
  ///
  /// In en, this message translates to:
  /// **'Signed in as {who}'**
  String settingsSignedInAs(String who);

  /// No description provided for @settingsLogout.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get settingsLogout;

  /// No description provided for @settingsDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete account'**
  String get settingsDelete;

  /// No description provided for @settingsDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete your account?'**
  String get settingsDeleteTitle;

  /// No description provided for @settingsDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'Your profile, coins and history will be permanently deleted. This can\'t be undone.'**
  String get settingsDeleteBody;

  /// No description provided for @settingsDeleteConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete permanently'**
  String get settingsDeleteConfirm;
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
      <String>['en'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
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
