import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_fa.dart';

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
    Locale('en'),
    Locale('fa'),
  ];

  /// No description provided for @television.
  ///
  /// In en, this message translates to:
  /// **'TV'**
  String get television;

  /// No description provided for @tvChannel.
  ///
  /// In en, this message translates to:
  /// **'University channel'**
  String get tvChannel;

  /// No description provided for @tvNow.
  ///
  /// In en, this message translates to:
  /// **'On air'**
  String get tvNow;

  /// No description provided for @tvUpcoming.
  ///
  /// In en, this message translates to:
  /// **'Up next'**
  String get tvUpcoming;

  /// No description provided for @tvOffAir.
  ///
  /// In en, this message translates to:
  /// **'No programme is on air right now.'**
  String get tvOffAir;

  /// No description provided for @tvUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Channel information is unavailable.'**
  String get tvUnavailable;

  /// No description provided for @tvPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get tvPause;

  /// No description provided for @tvResume.
  ///
  /// In en, this message translates to:
  /// **'Resume'**
  String get tvResume;

  /// No description provided for @tvMute.
  ///
  /// In en, this message translates to:
  /// **'Mute'**
  String get tvMute;

  /// No description provided for @tvUnmute.
  ///
  /// In en, this message translates to:
  /// **'Unmute'**
  String get tvUnmute;

  /// No description provided for @tvFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Full screen'**
  String get tvFullscreen;

  /// No description provided for @tvExitFullscreen.
  ///
  /// In en, this message translates to:
  /// **'Exit full screen'**
  String get tvExitFullscreen;

  /// No description provided for @tvQuality.
  ///
  /// In en, this message translates to:
  /// **'Playback quality'**
  String get tvQuality;

  /// No description provided for @tvAuto.
  ///
  /// In en, this message translates to:
  /// **'Auto'**
  String get tvAuto;

  /// No description provided for @tvConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting to the channel'**
  String get tvConnecting;

  /// No description provided for @tvTestPattern.
  ///
  /// In en, this message translates to:
  /// **'Test pattern'**
  String get tvTestPattern;

  /// No description provided for @tvColourBars.
  ///
  /// In en, this message translates to:
  /// **'Colour bars'**
  String get tvColourBars;

  /// No description provided for @tvPlay.
  ///
  /// In en, this message translates to:
  /// **'Watch channel'**
  String get tvPlay;

  /// No description provided for @tvReturnLive.
  ///
  /// In en, this message translates to:
  /// **'Back to live'**
  String get tvReturnLive;

  /// No description provided for @tvSeek.
  ///
  /// In en, this message translates to:
  /// **'Playback position'**
  String get tvSeek;

  /// No description provided for @tvBackTen.
  ///
  /// In en, this message translates to:
  /// **'Back 10 seconds'**
  String get tvBackTen;

  /// No description provided for @tvForwardTen.
  ///
  /// In en, this message translates to:
  /// **'Forward 10 seconds'**
  String get tvForwardTen;

  /// No description provided for @tvReplay.
  ///
  /// In en, this message translates to:
  /// **'Replay'**
  String get tvReplay;

  /// No description provided for @tvError.
  ///
  /// In en, this message translates to:
  /// **'Unable to play the channel. Please try again.'**
  String get tvError;

  /// No description provided for @tvPaused.
  ///
  /// In en, this message translates to:
  /// **'Playback paused'**
  String get tvPaused;

  /// No description provided for @editPhone.
  ///
  /// In en, this message translates to:
  /// **'Edit phone number'**
  String get editPhone;

  /// No description provided for @appTitle.
  ///
  /// In en, this message translates to:
  /// **'University Messenger'**
  String get appTitle;

  /// No description provided for @appDescription.
  ///
  /// In en, this message translates to:
  /// **'University-verified messaging, services, and academic channels.'**
  String get appDescription;

  /// No description provided for @enableAccessibility.
  ///
  /// In en, this message translates to:
  /// **'Enable accessibility'**
  String get enableAccessibility;

  /// No description provided for @welcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Your university, in one conversation'**
  String get welcomeTitle;

  /// No description provided for @welcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Message classmates and professors with a university-verified identity.'**
  String get welcomeBody;

  /// No description provided for @introductionMessagingTitle.
  ///
  /// In en, this message translates to:
  /// **'Stay in touch after class'**
  String get introductionMessagingTitle;

  /// No description provided for @introductionMessagingBody.
  ///
  /// In en, this message translates to:
  /// **'Plan a group project together or message a classmate or professor directly.'**
  String get introductionMessagingBody;

  /// No description provided for @introductionVerificationTitle.
  ///
  /// In en, this message translates to:
  /// **'A verified university identity'**
  String get introductionVerificationTitle;

  /// No description provided for @introductionVerificationBody.
  ///
  /// In en, this message translates to:
  /// **'Students submit their university details for review. Invited professors confirm their profile.'**
  String get introductionVerificationBody;

  /// No description provided for @introductionChannelsTitle.
  ///
  /// In en, this message translates to:
  /// **'Follow professor channels'**
  String get introductionChannelsTitle;

  /// No description provided for @introductionChannelsBody.
  ///
  /// In en, this message translates to:
  /// **'Get class announcements and updates from the professors you follow.'**
  String get introductionChannelsBody;

  /// No description provided for @introductionReadyTitle.
  ///
  /// In en, this message translates to:
  /// **'Get started with TelePayam'**
  String get introductionReadyTitle;

  /// No description provided for @introductionSkip.
  ///
  /// In en, this message translates to:
  /// **'Skip tour'**
  String get introductionSkip;

  /// No description provided for @introductionNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get introductionNext;

  /// No description provided for @introductionContinueWithPhone.
  ///
  /// In en, this message translates to:
  /// **'Continue with phone'**
  String get introductionContinueWithPhone;

  /// No description provided for @introductionProgress.
  ///
  /// In en, this message translates to:
  /// **'Step {current} of {total}'**
  String introductionProgress(int current, int total);

  /// No description provided for @authBrandName.
  ///
  /// In en, this message translates to:
  /// **'TelePayam'**
  String get authBrandName;

  /// No description provided for @authWelcomeTitle.
  ///
  /// In en, this message translates to:
  /// **'Sign in to TelePayam'**
  String get authWelcomeTitle;

  /// No description provided for @authWelcomeBody.
  ///
  /// In en, this message translates to:
  /// **'Sign in or register with your mobile number.'**
  String get authWelcomeBody;

  /// No description provided for @authRestoringTitle.
  ///
  /// In en, this message translates to:
  /// **'Checking your session'**
  String get authRestoringTitle;

  /// No description provided for @authRestoringBody.
  ///
  /// In en, this message translates to:
  /// **'We’re checking your account so you can pick up where you left off.'**
  String get authRestoringBody;

  /// No description provided for @authRestoreFailedTitle.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t restore your session'**
  String get authRestoreFailedTitle;

  /// No description provided for @continueLabel.
  ///
  /// In en, this message translates to:
  /// **'Continue'**
  String get continueLabel;

  /// No description provided for @persian.
  ///
  /// In en, this message translates to:
  /// **'Persian'**
  String get persian;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @phoneTitle.
  ///
  /// In en, this message translates to:
  /// **'Welcome to University Messenger'**
  String get phoneTitle;

  /// No description provided for @phoneBody.
  ///
  /// In en, this message translates to:
  /// **'Enter your mobile number to get started.'**
  String get phoneBody;

  /// No description provided for @phoneCountryLabel.
  ///
  /// In en, this message translates to:
  /// **'Country'**
  String get phoneCountryLabel;

  /// No description provided for @phoneCountryIran.
  ///
  /// In en, this message translates to:
  /// **'Iran'**
  String get phoneCountryIran;

  /// No description provided for @phoneLabel.
  ///
  /// In en, this message translates to:
  /// **'Mobile number'**
  String get phoneLabel;

  /// No description provided for @phoneHint.
  ///
  /// In en, this message translates to:
  /// **'912 123 4567'**
  String get phoneHint;

  /// No description provided for @sendCode.
  ///
  /// In en, this message translates to:
  /// **'Get verification code'**
  String get sendCode;

  /// No description provided for @invalidPhone.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Iranian mobile number.'**
  String get invalidPhone;

  /// No description provided for @termsNote.
  ///
  /// In en, this message translates to:
  /// **'Sign in securely with your mobile number and a one-time code.'**
  String get termsNote;

  /// No description provided for @otpTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your phone number'**
  String get otpTitle;

  /// No description provided for @otpBody.
  ///
  /// In en, this message translates to:
  /// **'Enter the six-digit verification code for {phone}.'**
  String otpBody(String phone);

  /// No description provided for @codeLabel.
  ///
  /// In en, this message translates to:
  /// **'Verification code'**
  String get codeLabel;

  /// No description provided for @verify.
  ///
  /// In en, this message translates to:
  /// **'Verify and continue'**
  String get verify;

  /// No description provided for @resendIn.
  ///
  /// In en, this message translates to:
  /// **'Send again in {seconds}s'**
  String resendIn(int seconds);

  /// No description provided for @resendCode.
  ///
  /// In en, this message translates to:
  /// **'Send code again'**
  String get resendCode;

  /// No description provided for @developmentCode.
  ///
  /// In en, this message translates to:
  /// **'Development code: {code}'**
  String developmentCode(String code);

  /// No description provided for @invalidCode.
  ///
  /// In en, this message translates to:
  /// **'Enter the complete six-digit code.'**
  String get invalidCode;

  /// No description provided for @changePhone.
  ///
  /// In en, this message translates to:
  /// **'Change phone number'**
  String get changePhone;

  /// No description provided for @studentProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Student registration'**
  String get studentProfileTitle;

  /// No description provided for @studentProfileBody.
  ///
  /// In en, this message translates to:
  /// **'Enter your personal and academic details as they appear in your university records.'**
  String get studentProfileBody;

  /// No description provided for @professorProfileTitle.
  ///
  /// In en, this message translates to:
  /// **'Confirm your professor profile'**
  String get professorProfileTitle;

  /// No description provided for @professorProfileBody.
  ///
  /// In en, this message translates to:
  /// **'Your invitation assigned this account as a professor.'**
  String get professorProfileBody;

  /// No description provided for @firstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get firstName;

  /// No description provided for @lastName.
  ///
  /// In en, this message translates to:
  /// **'Family name'**
  String get lastName;

  /// No description provided for @nationalId.
  ///
  /// In en, this message translates to:
  /// **'National ID'**
  String get nationalId;

  /// No description provided for @nationalIdHint.
  ///
  /// In en, this message translates to:
  /// **'10 digits'**
  String get nationalIdHint;

  /// No description provided for @degree.
  ///
  /// In en, this message translates to:
  /// **'Degree'**
  String get degree;

  /// No description provided for @department.
  ///
  /// In en, this message translates to:
  /// **'Department'**
  String get department;

  /// No description provided for @universityId.
  ///
  /// In en, this message translates to:
  /// **'University ID'**
  String get universityId;

  /// No description provided for @academicTitle.
  ///
  /// In en, this message translates to:
  /// **'Academic title'**
  String get academicTitle;

  /// No description provided for @next.
  ///
  /// In en, this message translates to:
  /// **'Review details'**
  String get next;

  /// No description provided for @requiredField.
  ///
  /// In en, this message translates to:
  /// **'This field is required.'**
  String get requiredField;

  /// No description provided for @invalidNationalId.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Iranian National ID.'**
  String get invalidNationalId;

  /// No description provided for @authPersonalDetails.
  ///
  /// In en, this message translates to:
  /// **'Personal details'**
  String get authPersonalDetails;

  /// No description provided for @authAcademicDetails.
  ///
  /// In en, this message translates to:
  /// **'Academic details'**
  String get authAcademicDetails;

  /// No description provided for @authBackToEdit.
  ///
  /// In en, this message translates to:
  /// **'Go back and edit'**
  String get authBackToEdit;

  /// No description provided for @authMissingDraft.
  ///
  /// In en, this message translates to:
  /// **'There are no details to review yet. Go back to complete the form.'**
  String get authMissingDraft;

  /// No description provided for @reviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Review your details'**
  String get reviewTitle;

  /// No description provided for @studentReviewBody.
  ///
  /// In en, this message translates to:
  /// **'Confirm that these details match your university records before submitting them for review.'**
  String get studentReviewBody;

  /// No description provided for @professorReviewBody.
  ///
  /// In en, this message translates to:
  /// **'Confirm how your profile should appear to students.'**
  String get professorReviewBody;

  /// No description provided for @edit.
  ///
  /// In en, this message translates to:
  /// **'Edit'**
  String get edit;

  /// No description provided for @submitForReview.
  ///
  /// In en, this message translates to:
  /// **'Submit details for review'**
  String get submitForReview;

  /// No description provided for @activateProfile.
  ///
  /// In en, this message translates to:
  /// **'Activate profile'**
  String get activateProfile;

  /// No description provided for @pendingTitle.
  ///
  /// In en, this message translates to:
  /// **'Your request was submitted'**
  String get pendingTitle;

  /// No description provided for @pendingBody.
  ///
  /// In en, this message translates to:
  /// **'Your account details have been sent for review. Once approved, you can use University Messenger.'**
  String get pendingBody;

  /// No description provided for @authPendingApproval.
  ///
  /// In en, this message translates to:
  /// **'Awaiting approval'**
  String get authPendingApproval;

  /// No description provided for @authAutomaticStatusCheck.
  ///
  /// In en, this message translates to:
  /// **'This page checks your account status automatically.'**
  String get authAutomaticStatusCheck;

  /// No description provided for @submitted.
  ///
  /// In en, this message translates to:
  /// **'Submitted'**
  String get submitted;

  /// No description provided for @underReview.
  ///
  /// In en, this message translates to:
  /// **'University review'**
  String get underReview;

  /// No description provided for @decision.
  ///
  /// In en, this message translates to:
  /// **'Messaging access'**
  String get decision;

  /// No description provided for @refreshStatus.
  ///
  /// In en, this message translates to:
  /// **'Check status'**
  String get refreshStatus;

  /// No description provided for @checking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get checking;

  /// No description provided for @lastChecked.
  ///
  /// In en, this message translates to:
  /// **'Last checked at {time}'**
  String lastChecked(String time);

  /// No description provided for @logout.
  ///
  /// In en, this message translates to:
  /// **'Sign out'**
  String get logout;

  /// No description provided for @rejectedTitle.
  ///
  /// In en, this message translates to:
  /// **'Your details need correction'**
  String get rejectedTitle;

  /// No description provided for @rejectedBody.
  ///
  /// In en, this message translates to:
  /// **'Review your profile details and submit them again to continue registration.'**
  String get rejectedBody;

  /// No description provided for @correctSubmission.
  ///
  /// In en, this message translates to:
  /// **'Correct profile details'**
  String get correctSubmission;

  /// No description provided for @authCorrectionNote.
  ///
  /// In en, this message translates to:
  /// **'Note from your university administrator'**
  String get authCorrectionNote;

  /// No description provided for @correctionTitle.
  ///
  /// In en, this message translates to:
  /// **'A correction was requested'**
  String get correctionTitle;

  /// No description provided for @correctionBody.
  ///
  /// In en, this message translates to:
  /// **'Use the administrator’s note to update your details, then submit your profile again.'**
  String get correctionBody;

  /// No description provided for @blockedTitle.
  ///
  /// In en, this message translates to:
  /// **'This account has been blocked'**
  String get blockedTitle;

  /// No description provided for @blockedBody.
  ///
  /// In en, this message translates to:
  /// **'Access to this account is restricted. Contact your university administrator for help.'**
  String get blockedBody;

  /// No description provided for @authUnavailableTitle.
  ///
  /// In en, this message translates to:
  /// **'This account is unavailable'**
  String get authUnavailableTitle;

  /// No description provided for @authUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Registration is unavailable for this account. Contact your university administrator for help.'**
  String get authUnavailableBody;

  /// No description provided for @authAuthenticatorRequired.
  ///
  /// In en, this message translates to:
  /// **'This account requires an authenticator code. Contact your university administrator for help signing in.'**
  String get authAuthenticatorRequired;

  /// No description provided for @homeTitle.
  ///
  /// In en, this message translates to:
  /// **'Identity verified'**
  String get homeTitle;

  /// No description provided for @homeBody.
  ///
  /// In en, this message translates to:
  /// **'Your account is active. Chats will appear here in the next product phase.'**
  String get homeBody;

  /// No description provided for @phoneStep.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get phoneStep;

  /// No description provided for @verifyStep.
  ///
  /// In en, this message translates to:
  /// **'Verification'**
  String get verifyStep;

  /// No description provided for @profileStep.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profileStep;

  /// No description provided for @reviewStep.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get reviewStep;

  /// No description provided for @verificationProgress.
  ///
  /// In en, this message translates to:
  /// **'{step}, step {current} of {total}'**
  String verificationProgress(String step, int current, int total);

  /// No description provided for @statusStep.
  ///
  /// In en, this message translates to:
  /// **'Account status'**
  String get statusStep;

  /// No description provided for @tryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get tryAgain;

  /// No description provided for @genericError.
  ///
  /// In en, this message translates to:
  /// **'Something went wrong. Check your connection and try again.'**
  String get genericError;

  /// No description provided for @otpExpired.
  ///
  /// In en, this message translates to:
  /// **'That code expired. Request a new one.'**
  String get otpExpired;

  /// No description provided for @otpIncorrect.
  ///
  /// In en, this message translates to:
  /// **'That code is not correct.'**
  String get otpIncorrect;

  /// No description provided for @otpLocked.
  ///
  /// In en, this message translates to:
  /// **'Too many attempts. Request a new code.'**
  String get otpLocked;

  /// No description provided for @otpRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many code requests. Wait a little and try again.'**
  String get otpRateLimited;

  /// No description provided for @profileExists.
  ///
  /// In en, this message translates to:
  /// **'This identity is already registered. Contact your university administrator.'**
  String get profileExists;

  /// No description provided for @sessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session expired. Verify your phone again.'**
  String get sessionExpired;

  /// No description provided for @chats.
  ///
  /// In en, this message translates to:
  /// **'Chats'**
  String get chats;

  /// No description provided for @connecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting'**
  String get connecting;

  /// No description provided for @updating.
  ///
  /// In en, this message translates to:
  /// **'Updating'**
  String get updating;

  /// No description provided for @searchChats.
  ///
  /// In en, this message translates to:
  /// **'Search chats and messages'**
  String get searchChats;

  /// No description provided for @noChats.
  ///
  /// In en, this message translates to:
  /// **'No conversations yet'**
  String get noChats;

  /// No description provided for @noChatsBody.
  ///
  /// In en, this message translates to:
  /// **'New conversations will appear here after they are created.'**
  String get noChatsBody;

  /// No description provided for @noSearchResults.
  ///
  /// In en, this message translates to:
  /// **'No matching chats or messages'**
  String get noSearchResults;

  /// No description provided for @newMessage.
  ///
  /// In en, this message translates to:
  /// **'New message'**
  String get newMessage;

  /// No description provided for @messageHint.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get messageHint;

  /// No description provided for @sendMessage.
  ///
  /// In en, this message translates to:
  /// **'Send message'**
  String get sendMessage;

  /// No description provided for @typing.
  ///
  /// In en, this message translates to:
  /// **'typing…'**
  String get typing;

  /// No description provided for @membersCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} member} other{{count} members}}'**
  String membersCount(int count);

  /// No description provided for @channel.
  ///
  /// In en, this message translates to:
  /// **'Channel'**
  String get channel;

  /// No description provided for @group.
  ///
  /// In en, this message translates to:
  /// **'Group'**
  String get group;

  /// No description provided for @directMessage.
  ///
  /// In en, this message translates to:
  /// **'Direct message'**
  String get directMessage;

  /// No description provided for @contacts.
  ///
  /// In en, this message translates to:
  /// **'Contacts'**
  String get contacts;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @viewProfile.
  ///
  /// In en, this message translates to:
  /// **'View profile'**
  String get viewProfile;

  /// No description provided for @profileUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This contact’s profile is unavailable.'**
  String get profileUnavailable;

  /// No description provided for @allMessages.
  ///
  /// In en, this message translates to:
  /// **'All Messages'**
  String get allMessages;

  /// No description provided for @personalMessages.
  ///
  /// In en, this message translates to:
  /// **'Personal Messages'**
  String get personalMessages;

  /// No description provided for @groups.
  ///
  /// In en, this message translates to:
  /// **'Groups'**
  String get groups;

  /// No description provided for @channels.
  ///
  /// In en, this message translates to:
  /// **'Channels'**
  String get channels;

  /// No description provided for @academicChannels.
  ///
  /// In en, this message translates to:
  /// **'Academic Channels'**
  String get academicChannels;

  /// No description provided for @noGroups.
  ///
  /// In en, this message translates to:
  /// **'No groups yet'**
  String get noGroups;

  /// No description provided for @noChannels.
  ///
  /// In en, this message translates to:
  /// **'No channels yet'**
  String get noChannels;

  /// No description provided for @noAcademicChannels.
  ///
  /// In en, this message translates to:
  /// **'No professor channels yet'**
  String get noAcademicChannels;

  /// No description provided for @noGroupsBody.
  ///
  /// In en, this message translates to:
  /// **'Create a group to message classmates.'**
  String get noGroupsBody;

  /// No description provided for @noChannelsBody.
  ///
  /// In en, this message translates to:
  /// **'Public channels appear here once they are created.'**
  String get noChannelsBody;

  /// No description provided for @noAcademicChannelsBody.
  ///
  /// In en, this message translates to:
  /// **'Professor channels appear here when shared by your professors.'**
  String get noAcademicChannelsBody;

  /// No description provided for @online.
  ///
  /// In en, this message translates to:
  /// **'Online'**
  String get online;

  /// No description provided for @lastSeenAt.
  ///
  /// In en, this message translates to:
  /// **'Last seen: {time}'**
  String lastSeenAt(String time);

  /// No description provided for @lastSeenUnknown.
  ///
  /// In en, this message translates to:
  /// **'Last seen recently'**
  String get lastSeenUnknown;

  /// No description provided for @messageFailed.
  ///
  /// In en, this message translates to:
  /// **'Not sent · Tap to retry'**
  String get messageFailed;

  /// No description provided for @messageSending.
  ///
  /// In en, this message translates to:
  /// **'Sending'**
  String get messageSending;

  /// No description provided for @edited.
  ///
  /// In en, this message translates to:
  /// **'edited'**
  String get edited;

  /// No description provided for @loadEarlier.
  ///
  /// In en, this message translates to:
  /// **'Load earlier messages'**
  String get loadEarlier;

  /// No description provided for @selectConversation.
  ///
  /// In en, this message translates to:
  /// **'Select a conversation to start messaging'**
  String get selectConversation;

  /// No description provided for @today.
  ///
  /// In en, this message translates to:
  /// **'Today'**
  String get today;

  /// No description provided for @yesterday.
  ///
  /// In en, this message translates to:
  /// **'Yesterday'**
  String get yesterday;

  /// No description provided for @justNow.
  ///
  /// In en, this message translates to:
  /// **'now'**
  String get justNow;

  /// No description provided for @syncError.
  ///
  /// In en, this message translates to:
  /// **'Could not update chats. Showing saved messages.'**
  String get syncError;

  /// No description provided for @retry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get retry;

  /// No description provided for @adminPanel.
  ///
  /// In en, this message translates to:
  /// **'Admin panel'**
  String get adminPanel;

  /// No description provided for @superAdminPanel.
  ///
  /// In en, this message translates to:
  /// **'Super admin panel'**
  String get superAdminPanel;

  /// No description provided for @studentRequests.
  ///
  /// In en, this message translates to:
  /// **'Student registrations'**
  String get studentRequests;

  /// No description provided for @noStudentRequests.
  ///
  /// In en, this message translates to:
  /// **'No registrations awaiting review.'**
  String get noStudentRequests;

  /// No description provided for @approveStudent.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get approveStudent;

  /// No description provided for @studentApproved.
  ///
  /// In en, this message translates to:
  /// **'Student approved. Their account is now active.'**
  String get studentApproved;

  /// No description provided for @requestAlreadyReviewed.
  ///
  /// In en, this message translates to:
  /// **'This registration is no longer pending.'**
  String get requestAlreadyReviewed;

  /// No description provided for @addAdmin.
  ///
  /// In en, this message translates to:
  /// **'Add admin'**
  String get addAdmin;

  /// No description provided for @createAdmin.
  ///
  /// In en, this message translates to:
  /// **'Create admin'**
  String get createAdmin;

  /// No description provided for @newAdminHint.
  ///
  /// In en, this message translates to:
  /// **'Use an unregistered mobile number. This admin can approve students but cannot add admins.'**
  String get newAdminHint;

  /// No description provided for @adminCreated.
  ///
  /// In en, this message translates to:
  /// **'Admin added. They can now sign in with their SMS code.'**
  String get adminCreated;

  /// No description provided for @phoneAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'This number already belongs to an account.'**
  String get phoneAlreadyRegistered;

  /// No description provided for @adminAccessRequired.
  ///
  /// In en, this message translates to:
  /// **'An active administrator account is required.'**
  String get adminAccessRequired;

  /// No description provided for @refreshRequests.
  ///
  /// In en, this message translates to:
  /// **'Refresh registrations'**
  String get refreshRequests;

  /// No description provided for @myProfile.
  ///
  /// In en, this message translates to:
  /// **'My profile'**
  String get myProfile;

  /// No description provided for @changePhoto.
  ///
  /// In en, this message translates to:
  /// **'Change profile photo'**
  String get changePhoto;

  /// No description provided for @removePhoto.
  ///
  /// In en, this message translates to:
  /// **'Remove photo'**
  String get removePhoto;

  /// No description provided for @photoUpdateError.
  ///
  /// In en, this message translates to:
  /// **'Could not update the photo. Choose a JPG, PNG or WebP image up to 25 MB and retry.'**
  String get photoUpdateError;

  /// No description provided for @photoRemoveError.
  ///
  /// In en, this message translates to:
  /// **'Could not remove the profile photo. Try again.'**
  String get photoRemoveError;

  /// No description provided for @profilePhotos.
  ///
  /// In en, this message translates to:
  /// **'Profile photos'**
  String get profilePhotos;

  /// No description provided for @addProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get addProfilePhoto;

  /// No description provided for @makePrimaryPhoto.
  ///
  /// In en, this message translates to:
  /// **'Set as main photo'**
  String get makePrimaryPhoto;

  /// No description provided for @mainProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Main profile photo'**
  String get mainProfilePhoto;

  /// No description provided for @profilePhotoCount.
  ///
  /// In en, this message translates to:
  /// **'{count} of 20 photos'**
  String profilePhotoCount(int count);

  /// No description provided for @profilePhotoLimit.
  ///
  /// In en, this message translates to:
  /// **'You can keep up to 20 profile photos. Remove one to add another.'**
  String get profilePhotoLimit;

  /// No description provided for @sharedMedia.
  ///
  /// In en, this message translates to:
  /// **'Shared media'**
  String get sharedMedia;

  /// No description provided for @sharedTabPhotos.
  ///
  /// In en, this message translates to:
  /// **'Photos'**
  String get sharedTabPhotos;

  /// No description provided for @sharedTabVideos.
  ///
  /// In en, this message translates to:
  /// **'Videos'**
  String get sharedTabVideos;

  /// No description provided for @sharedTabFiles.
  ///
  /// In en, this message translates to:
  /// **'Files'**
  String get sharedTabFiles;

  /// No description provided for @sharedTabMusic.
  ///
  /// In en, this message translates to:
  /// **'Music'**
  String get sharedTabMusic;

  /// No description provided for @sharedTabLinks.
  ///
  /// In en, this message translates to:
  /// **'Links'**
  String get sharedTabLinks;

  /// No description provided for @sharedTabGifs.
  ///
  /// In en, this message translates to:
  /// **'GIFs'**
  String get sharedTabGifs;

  /// No description provided for @sharedMediaEmpty.
  ///
  /// In en, this message translates to:
  /// **'Nothing here yet'**
  String get sharedMediaEmpty;

  /// No description provided for @sharedMediaLoadError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t load this list.'**
  String get sharedMediaLoadError;

  /// No description provided for @copyUsername.
  ///
  /// In en, this message translates to:
  /// **'Copy username'**
  String get copyUsername;

  /// No description provided for @copyLink.
  ///
  /// In en, this message translates to:
  /// **'Copy link'**
  String get copyLink;

  /// No description provided for @copiedToClipboard.
  ///
  /// In en, this message translates to:
  /// **'Copied'**
  String get copiedToClipboard;

  /// No description provided for @goToMessage.
  ///
  /// In en, this message translates to:
  /// **'Go to message'**
  String get goToMessage;

  /// No description provided for @sharedPhotosCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} photo} other{{count} photos}}'**
  String sharedPhotosCount(int count);

  /// No description provided for @sharedVideosCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} video} other{{count} videos}}'**
  String sharedVideosCount(int count);

  /// No description provided for @sharedFilesCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} file} other{{count} files}}'**
  String sharedFilesCount(int count);

  /// No description provided for @sharedAudioCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} audio file} other{{count} audio files}}'**
  String sharedAudioCount(int count);

  /// No description provided for @sharedLinksCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} link} other{{count} links}}'**
  String sharedLinksCount(int count);

  /// No description provided for @sharedGifsCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} GIF} other{{count} GIFs}}'**
  String sharedGifsCount(int count);

  /// No description provided for @profileBanner.
  ///
  /// In en, this message translates to:
  /// **'Profile banner'**
  String get profileBanner;

  /// No description provided for @changeProfileBanner.
  ///
  /// In en, this message translates to:
  /// **'Change banner'**
  String get changeProfileBanner;

  /// No description provided for @uploadProfileBanner.
  ///
  /// In en, this message translates to:
  /// **'Upload a banner'**
  String get uploadProfileBanner;

  /// No description provided for @removeProfileBanner.
  ///
  /// In en, this message translates to:
  /// **'Remove banner'**
  String get removeProfileBanner;

  /// No description provided for @bannerBlueHour.
  ///
  /// In en, this message translates to:
  /// **'Blue Hour'**
  String get bannerBlueHour;

  /// No description provided for @bannerNightStudy.
  ///
  /// In en, this message translates to:
  /// **'Night Study'**
  String get bannerNightStudy;

  /// No description provided for @bannerTerracotta.
  ///
  /// In en, this message translates to:
  /// **'Terracotta'**
  String get bannerTerracotta;

  /// No description provided for @bannerGarden.
  ///
  /// In en, this message translates to:
  /// **'Campus Garden'**
  String get bannerGarden;

  /// No description provided for @bannerPaper.
  ///
  /// In en, this message translates to:
  /// **'Notebook Paper'**
  String get bannerPaper;

  /// No description provided for @bannerSunset.
  ///
  /// In en, this message translates to:
  /// **'Sunset'**
  String get bannerSunset;

  /// No description provided for @bannerOcean.
  ///
  /// In en, this message translates to:
  /// **'Ocean'**
  String get bannerOcean;

  /// No description provided for @bannerLavender.
  ///
  /// In en, this message translates to:
  /// **'Lavender'**
  String get bannerLavender;

  /// No description provided for @bannerPreview.
  ///
  /// In en, this message translates to:
  /// **'Live preview'**
  String get bannerPreview;

  /// No description provided for @bannerPresets.
  ///
  /// In en, this message translates to:
  /// **'Presets'**
  String get bannerPresets;

  /// No description provided for @bannerPixelArt.
  ///
  /// In en, this message translates to:
  /// **'Pixel art'**
  String get bannerPixelArt;

  /// No description provided for @bannerPixelHint.
  ///
  /// In en, this message translates to:
  /// **'Pick a color, then tap or drag across the grid to paint.'**
  String get bannerPixelHint;

  /// No description provided for @bannerSave.
  ///
  /// In en, this message translates to:
  /// **'Save banner'**
  String get bannerSave;

  /// No description provided for @bannerRedo.
  ///
  /// In en, this message translates to:
  /// **'Redo'**
  String get bannerRedo;

  /// No description provided for @bannerClearCanvas.
  ///
  /// In en, this message translates to:
  /// **'Clear canvas'**
  String get bannerClearCanvas;

  /// No description provided for @bannerColorPalette.
  ///
  /// In en, this message translates to:
  /// **'Colors'**
  String get bannerColorPalette;

  /// No description provided for @bannerToolBrush.
  ///
  /// In en, this message translates to:
  /// **'Brush'**
  String get bannerToolBrush;

  /// No description provided for @bannerToolEraser.
  ///
  /// In en, this message translates to:
  /// **'Eraser'**
  String get bannerToolEraser;

  /// No description provided for @bannerToolFill.
  ///
  /// In en, this message translates to:
  /// **'Fill'**
  String get bannerToolFill;

  /// No description provided for @nextBirthday.
  ///
  /// In en, this message translates to:
  /// **'Next birthday'**
  String get nextBirthday;

  /// No description provided for @profileBirthday.
  ///
  /// In en, this message translates to:
  /// **'Birthday'**
  String get profileBirthday;

  /// No description provided for @addProfileBirthday.
  ///
  /// In en, this message translates to:
  /// **'Add birthday (optional)'**
  String get addProfileBirthday;

  /// No description provided for @removeProfileBirthday.
  ///
  /// In en, this message translates to:
  /// **'Remove birthday'**
  String get removeProfileBirthday;

  /// No description provided for @privacy.
  ///
  /// In en, this message translates to:
  /// **'Privacy'**
  String get privacy;

  /// No description provided for @hidePresence.
  ///
  /// In en, this message translates to:
  /// **'Hide last seen and online status'**
  String get hidePresence;

  /// No description provided for @hidePresenceDescription.
  ///
  /// In en, this message translates to:
  /// **'Other people won’t see when you’re online or when you were last active.'**
  String get hidePresenceDescription;

  /// No description provided for @shareBirthday.
  ///
  /// In en, this message translates to:
  /// **'Share birthday'**
  String get shareBirthday;

  /// No description provided for @shareBirthdayDescription.
  ///
  /// In en, this message translates to:
  /// **'Show the month and day on your profile. Your birth year stays private.'**
  String get shareBirthdayDescription;

  /// No description provided for @shareProfileMedia.
  ///
  /// In en, this message translates to:
  /// **'Share banner and extra photos'**
  String get shareProfileMedia;

  /// No description provided for @shareProfileMediaDescription.
  ///
  /// In en, this message translates to:
  /// **'Anyone who opens your profile can see your banner and gallery. Your main photo stays visible either way.'**
  String get shareProfileMediaDescription;

  /// No description provided for @username.
  ///
  /// In en, this message translates to:
  /// **'Username'**
  String get username;

  /// No description provided for @messengerId.
  ///
  /// In en, this message translates to:
  /// **'Messenger ID'**
  String get messengerId;

  /// No description provided for @copyId.
  ///
  /// In en, this message translates to:
  /// **'Copy ID'**
  String get copyId;

  /// No description provided for @findById.
  ///
  /// In en, this message translates to:
  /// **'Find by ID'**
  String get findById;

  /// No description provided for @searchIdHint.
  ///
  /// In en, this message translates to:
  /// **'Enter at least two username characters or a full Messenger ID.'**
  String get searchIdHint;

  /// No description provided for @noIdMatches.
  ///
  /// In en, this message translates to:
  /// **'No matching people or communities.'**
  String get noIdMatches;

  /// No description provided for @findByPhone.
  ///
  /// In en, this message translates to:
  /// **'Find by phone'**
  String get findByPhone;

  /// No description provided for @directoryIdLabel.
  ///
  /// In en, this message translates to:
  /// **'Username or Messenger ID'**
  String get directoryIdLabel;

  /// No description provided for @searchPhoneHint.
  ///
  /// In en, this message translates to:
  /// **'Enter the full Iranian mobile number.'**
  String get searchPhoneHint;

  /// No description provided for @noPhoneMatches.
  ///
  /// In en, this message translates to:
  /// **'No user found for this number.'**
  String get noPhoneMatches;

  /// No description provided for @directorySearch.
  ///
  /// In en, this message translates to:
  /// **'Search'**
  String get directorySearch;

  /// No description provided for @directorySearchRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many searches. Wait a moment and try again.'**
  String get directorySearchRateLimited;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get settings;

  /// No description provided for @moreNavigation.
  ///
  /// In en, this message translates to:
  /// **'More destinations'**
  String get moreNavigation;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @appearance.
  ///
  /// In en, this message translates to:
  /// **'Appearance'**
  String get appearance;

  /// No description provided for @textSize.
  ///
  /// In en, this message translates to:
  /// **'Text size'**
  String get textSize;

  /// No description provided for @appFont.
  ///
  /// In en, this message translates to:
  /// **'App font'**
  String get appFont;

  /// No description provided for @fontVazirmatn.
  ///
  /// In en, this message translates to:
  /// **'Vazirmatn'**
  String get fontVazirmatn;

  /// No description provided for @fontPeyda.
  ///
  /// In en, this message translates to:
  /// **'Peyda'**
  String get fontPeyda;

  /// No description provided for @fontSample.
  ///
  /// In en, this message translates to:
  /// **'Hello 123'**
  String get fontSample;

  /// No description provided for @experiments.
  ///
  /// In en, this message translates to:
  /// **'Experiments'**
  String get experiments;

  /// No description provided for @experimentsDescription.
  ///
  /// In en, this message translates to:
  /// **'Experimental features that are still in development. They may change or be removed at any time.'**
  String get experimentsDescription;

  /// No description provided for @curvedNavigationBar.
  ///
  /// In en, this message translates to:
  /// **'Curved navigation bar'**
  String get curvedNavigationBar;

  /// No description provided for @curvedNavigationBarDescription.
  ///
  /// In en, this message translates to:
  /// **'Replaces the default navigation island with a curved bottom bar.'**
  String get curvedNavigationBarDescription;

  /// No description provided for @sendMessageAnimation.
  ///
  /// In en, this message translates to:
  /// **'Message send animation'**
  String get sendMessageAnimation;

  /// No description provided for @sendMessageAnimationDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose how outgoing messages appear in the chat.'**
  String get sendMessageAnimationDescription;

  /// No description provided for @sendAnimationOff.
  ///
  /// In en, this message translates to:
  /// **'Off'**
  String get sendAnimationOff;

  /// No description provided for @sendAnimationFromButton.
  ///
  /// In en, this message translates to:
  /// **'Launch from send button'**
  String get sendAnimationFromButton;

  /// No description provided for @sendAnimationFromBar.
  ///
  /// In en, this message translates to:
  /// **'Color shift from chat bar'**
  String get sendAnimationFromBar;

  /// No description provided for @sendAnimationFromSide.
  ///
  /// In en, this message translates to:
  /// **'Swipe in from the side'**
  String get sendAnimationFromSide;

  /// No description provided for @sendAnimationPop.
  ///
  /// In en, this message translates to:
  /// **'Spring pop'**
  String get sendAnimationPop;

  /// No description provided for @replaySendAnimation.
  ///
  /// In en, this message translates to:
  /// **'Replay animation'**
  String get replaySendAnimation;

  /// No description provided for @animationSpeed.
  ///
  /// In en, this message translates to:
  /// **'Animation speed'**
  String get animationSpeed;

  /// No description provided for @uiColorAdjustment.
  ///
  /// In en, this message translates to:
  /// **'Custom theme colors'**
  String get uiColorAdjustment;

  /// No description provided for @uiColorAdjustmentDescription.
  ///
  /// In en, this message translates to:
  /// **'Tune any color to build your own theme. Your first change creates and activates it automatically.'**
  String get uiColorAdjustmentDescription;

  /// No description provided for @themeCustom.
  ///
  /// In en, this message translates to:
  /// **'Custom'**
  String get themeCustom;

  /// No description provided for @colorPrimary.
  ///
  /// In en, this message translates to:
  /// **'Primary'**
  String get colorPrimary;

  /// No description provided for @colorOnPrimary.
  ///
  /// In en, this message translates to:
  /// **'Text on primary'**
  String get colorOnPrimary;

  /// No description provided for @colorAccent.
  ///
  /// In en, this message translates to:
  /// **'Accent'**
  String get colorAccent;

  /// No description provided for @colorOnAccent.
  ///
  /// In en, this message translates to:
  /// **'Text on accent'**
  String get colorOnAccent;

  /// No description provided for @colorBackground.
  ///
  /// In en, this message translates to:
  /// **'Background'**
  String get colorBackground;

  /// No description provided for @colorSurface.
  ///
  /// In en, this message translates to:
  /// **'Cards and surfaces'**
  String get colorSurface;

  /// No description provided for @colorSecondarySurface.
  ///
  /// In en, this message translates to:
  /// **'Secondary surface'**
  String get colorSecondarySurface;

  /// No description provided for @colorForeground.
  ///
  /// In en, this message translates to:
  /// **'Text'**
  String get colorForeground;

  /// No description provided for @colorMutedForeground.
  ///
  /// In en, this message translates to:
  /// **'Secondary text'**
  String get colorMutedForeground;

  /// No description provided for @colorBorder.
  ///
  /// In en, this message translates to:
  /// **'Borders'**
  String get colorBorder;

  /// No description provided for @colorDestructive.
  ///
  /// In en, this message translates to:
  /// **'Error'**
  String get colorDestructive;

  /// No description provided for @colorOnDestructive.
  ///
  /// In en, this message translates to:
  /// **'Text on error'**
  String get colorOnDestructive;

  /// No description provided for @resetCustomTheme.
  ///
  /// In en, this message translates to:
  /// **'Reset custom theme'**
  String get resetCustomTheme;

  /// No description provided for @primaryColor.
  ///
  /// In en, this message translates to:
  /// **'Primary color'**
  String get primaryColor;

  /// No description provided for @accentColor.
  ///
  /// In en, this message translates to:
  /// **'Accent color'**
  String get accentColor;

  /// No description provided for @reset.
  ///
  /// In en, this message translates to:
  /// **'Reset'**
  String get reset;

  /// No description provided for @exportColors.
  ///
  /// In en, this message translates to:
  /// **'Export colors'**
  String get exportColors;

  /// No description provided for @colorsCopied.
  ///
  /// In en, this message translates to:
  /// **'Colors copied to the clipboard.'**
  String get colorsCopied;

  /// No description provided for @colorThemes.
  ///
  /// In en, this message translates to:
  /// **'Color themes'**
  String get colorThemes;

  /// No description provided for @themeBasicBlue.
  ///
  /// In en, this message translates to:
  /// **'Basic Blue'**
  String get themeBasicBlue;

  /// No description provided for @themeBasicPurple.
  ///
  /// In en, this message translates to:
  /// **'Basic Purple'**
  String get themeBasicPurple;

  /// No description provided for @themeBasicGray.
  ///
  /// In en, this message translates to:
  /// **'Basic Gray'**
  String get themeBasicGray;

  /// No description provided for @themeBasicRose.
  ///
  /// In en, this message translates to:
  /// **'Basic Rose'**
  String get themeBasicRose;

  /// No description provided for @themeBasicOrange.
  ///
  /// In en, this message translates to:
  /// **'Basic Orange'**
  String get themeBasicOrange;

  /// No description provided for @themeBasicGreen.
  ///
  /// In en, this message translates to:
  /// **'Basic Green'**
  String get themeBasicGreen;

  /// No description provided for @themeBasicCyan.
  ///
  /// In en, this message translates to:
  /// **'Basic Cyan'**
  String get themeBasicCyan;

  /// No description provided for @themeProfessionalBlue.
  ///
  /// In en, this message translates to:
  /// **'Professional Blue'**
  String get themeProfessionalBlue;

  /// No description provided for @themeProfessionalBlack.
  ///
  /// In en, this message translates to:
  /// **'Professional Black'**
  String get themeProfessionalBlack;

  /// No description provided for @previousTheme.
  ///
  /// In en, this message translates to:
  /// **'Previous theme'**
  String get previousTheme;

  /// No description provided for @nextTheme.
  ///
  /// In en, this message translates to:
  /// **'Next theme'**
  String get nextTheme;

  /// No description provided for @displayMode.
  ///
  /// In en, this message translates to:
  /// **'Display mode'**
  String get displayMode;

  /// No description provided for @chatBackground.
  ///
  /// In en, this message translates to:
  /// **'Chat background'**
  String get chatBackground;

  /// No description provided for @changeChatBackground.
  ///
  /// In en, this message translates to:
  /// **'Change background'**
  String get changeChatBackground;

  /// No description provided for @chatBackgroundDescription.
  ///
  /// In en, this message translates to:
  /// **'Choose a wallpaper or use your own image.'**
  String get chatBackgroundDescription;

  /// No description provided for @chooseCustomBackground.
  ///
  /// In en, this message translates to:
  /// **'Choose custom background'**
  String get chooseCustomBackground;

  /// No description provided for @removeCustomBackground.
  ///
  /// In en, this message translates to:
  /// **'Remove custom background'**
  String get removeCustomBackground;

  /// No description provided for @customBackground.
  ///
  /// In en, this message translates to:
  /// **'Custom background'**
  String get customBackground;

  /// No description provided for @customBackgroundError.
  ///
  /// In en, this message translates to:
  /// **'Could not use that image. Choose a JPG, PNG or WebP image up to 25 MB and retry.'**
  String get customBackgroundError;

  /// No description provided for @previousBackground.
  ///
  /// In en, this message translates to:
  /// **'Previous background'**
  String get previousBackground;

  /// No description provided for @nextBackground.
  ///
  /// In en, this message translates to:
  /// **'Next background'**
  String get nextBackground;

  /// No description provided for @chatPreview.
  ///
  /// In en, this message translates to:
  /// **'Chat preview'**
  String get chatPreview;

  /// No description provided for @chatPreviewIncoming.
  ///
  /// In en, this message translates to:
  /// **'Meet at the library?'**
  String get chatPreviewIncoming;

  /// No description provided for @chatPreviewOutgoing.
  ///
  /// In en, this message translates to:
  /// **'See you there!'**
  String get chatPreviewOutgoing;

  /// No description provided for @systemTheme.
  ///
  /// In en, this message translates to:
  /// **'System default'**
  String get systemTheme;

  /// No description provided for @systemThemeDescription.
  ///
  /// In en, this message translates to:
  /// **'Use your device’s light or dark setting.'**
  String get systemThemeDescription;

  /// No description provided for @lightTheme.
  ///
  /// In en, this message translates to:
  /// **'Light'**
  String get lightTheme;

  /// No description provided for @darkTheme.
  ///
  /// In en, this message translates to:
  /// **'Dark'**
  String get darkTheme;

  /// No description provided for @darkMode.
  ///
  /// In en, this message translates to:
  /// **'Dark mode'**
  String get darkMode;

  /// No description provided for @mediaAndData.
  ///
  /// In en, this message translates to:
  /// **'Media and Data'**
  String get mediaAndData;

  /// No description provided for @mediaAndDataDescription.
  ///
  /// In en, this message translates to:
  /// **'See what chats, profiles, and media are stored on this phone.'**
  String get mediaAndDataDescription;

  /// No description provided for @totalStored.
  ///
  /// In en, this message translates to:
  /// **'Total stored'**
  String get totalStored;

  /// No description provided for @storageBreakdown.
  ///
  /// In en, this message translates to:
  /// **'Storage breakdown'**
  String get storageBreakdown;

  /// No description provided for @storageSavedItems.
  ///
  /// In en, this message translates to:
  /// **'Saved items'**
  String get storageSavedItems;

  /// No description provided for @profileImages.
  ///
  /// In en, this message translates to:
  /// **'Profile images'**
  String get profileImages;

  /// No description provided for @chatMessages.
  ///
  /// In en, this message translates to:
  /// **'Messages'**
  String get chatMessages;

  /// No description provided for @profilesData.
  ///
  /// In en, this message translates to:
  /// **'Profiles'**
  String get profilesData;

  /// No description provided for @otherData.
  ///
  /// In en, this message translates to:
  /// **'Other data'**
  String get otherData;

  /// No description provided for @storageItemCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} item} other{{count} items}}'**
  String storageItemCount(int count);

  /// No description provided for @storageEmpty.
  ///
  /// In en, this message translates to:
  /// **'No local data is stored yet.'**
  String get storageEmpty;

  /// No description provided for @mediaGigabytes.
  ///
  /// In en, this message translates to:
  /// **'{size} GB'**
  String mediaGigabytes(String size);

  /// No description provided for @settingsSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save your settings. Select an option to try again.'**
  String get settingsSaveError;

  /// No description provided for @pageNotFound.
  ///
  /// In en, this message translates to:
  /// **'Page not found'**
  String get pageNotFound;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @cancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get cancel;

  /// No description provided for @close.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get close;

  /// No description provided for @confirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get confirm;

  /// No description provided for @dismiss.
  ///
  /// In en, this message translates to:
  /// **'Dismiss'**
  String get dismiss;

  /// No description provided for @refresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh'**
  String get refresh;

  /// No description provided for @create.
  ///
  /// In en, this message translates to:
  /// **'Create'**
  String get create;

  /// No description provided for @open.
  ///
  /// In en, this message translates to:
  /// **'Open'**
  String get open;

  /// No description provided for @delete.
  ///
  /// In en, this message translates to:
  /// **'Delete'**
  String get delete;

  /// No description provided for @remove.
  ///
  /// In en, this message translates to:
  /// **'Remove'**
  String get remove;

  /// No description provided for @done.
  ///
  /// In en, this message translates to:
  /// **'Done'**
  String get done;

  /// No description provided for @copy.
  ///
  /// In en, this message translates to:
  /// **'Copy'**
  String get copy;

  /// No description provided for @add.
  ///
  /// In en, this message translates to:
  /// **'Add'**
  String get add;

  /// No description provided for @unknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown'**
  String get unknown;

  /// No description provided for @networkError.
  ///
  /// In en, this message translates to:
  /// **'Could not reach the server. Check your connection and try again.'**
  String get networkError;

  /// No description provided for @invalidForm.
  ///
  /// In en, this message translates to:
  /// **'Check the information you entered and try again.'**
  String get invalidForm;

  /// No description provided for @forbiddenError.
  ///
  /// In en, this message translates to:
  /// **'You do not have permission to perform this action.'**
  String get forbiddenError;

  /// No description provided for @callHistory.
  ///
  /// In en, this message translates to:
  /// **'Call history'**
  String get callHistory;

  /// No description provided for @callNoCalls.
  ///
  /// In en, this message translates to:
  /// **'No calls yet'**
  String get callNoCalls;

  /// No description provided for @callNoCallsBody.
  ///
  /// In en, this message translates to:
  /// **'Calls you make or receive will appear here.'**
  String get callNoCallsBody;

  /// No description provided for @callAudioCall.
  ///
  /// In en, this message translates to:
  /// **'Audio call'**
  String get callAudioCall;

  /// No description provided for @callVideoCall.
  ///
  /// In en, this message translates to:
  /// **'Video call'**
  String get callVideoCall;

  /// No description provided for @callIncomingAudioCall.
  ///
  /// In en, this message translates to:
  /// **'Incoming audio call'**
  String get callIncomingAudioCall;

  /// No description provided for @callIncomingVideoCall.
  ///
  /// In en, this message translates to:
  /// **'Incoming video call'**
  String get callIncomingVideoCall;

  /// No description provided for @callUnknownCaller.
  ///
  /// In en, this message translates to:
  /// **'Unknown caller'**
  String get callUnknownCaller;

  /// No description provided for @callIncoming.
  ///
  /// In en, this message translates to:
  /// **'Incoming call'**
  String get callIncoming;

  /// No description provided for @callActive.
  ///
  /// In en, this message translates to:
  /// **'Active call'**
  String get callActive;

  /// No description provided for @callReturn.
  ///
  /// In en, this message translates to:
  /// **'Return to call'**
  String get callReturn;

  /// No description provided for @callOutgoingCall.
  ///
  /// In en, this message translates to:
  /// **'Outgoing call'**
  String get callOutgoingCall;

  /// No description provided for @callCalling.
  ///
  /// In en, this message translates to:
  /// **'Calling…'**
  String get callCalling;

  /// No description provided for @callRinging.
  ///
  /// In en, this message translates to:
  /// **'Ringing…'**
  String get callRinging;

  /// No description provided for @callConnecting.
  ///
  /// In en, this message translates to:
  /// **'Connecting securely…'**
  String get callConnecting;

  /// No description provided for @callReconnecting.
  ///
  /// In en, this message translates to:
  /// **'Reconnecting…'**
  String get callReconnecting;

  /// No description provided for @callConnected.
  ///
  /// In en, this message translates to:
  /// **'Connected'**
  String get callConnected;

  /// No description provided for @callWaitingForAnswer.
  ///
  /// In en, this message translates to:
  /// **'Waiting for an answer'**
  String get callWaitingForAnswer;

  /// No description provided for @callCallEnded.
  ///
  /// In en, this message translates to:
  /// **'Call ended'**
  String get callCallEnded;

  /// No description provided for @callDeclined.
  ///
  /// In en, this message translates to:
  /// **'Declined'**
  String get callDeclined;

  /// No description provided for @callMissed.
  ///
  /// In en, this message translates to:
  /// **'Missed'**
  String get callMissed;

  /// No description provided for @callAnswer.
  ///
  /// In en, this message translates to:
  /// **'Answer'**
  String get callAnswer;

  /// No description provided for @callDecline.
  ///
  /// In en, this message translates to:
  /// **'Decline'**
  String get callDecline;

  /// No description provided for @callEndCall.
  ///
  /// In en, this message translates to:
  /// **'End call'**
  String get callEndCall;

  /// No description provided for @callEnding.
  ///
  /// In en, this message translates to:
  /// **'Ending call…'**
  String get callEnding;

  /// No description provided for @callLeft.
  ///
  /// In en, this message translates to:
  /// **'You left the call'**
  String get callLeft;

  /// No description provided for @callEndFailed.
  ///
  /// In en, this message translates to:
  /// **'The server couldn’t confirm the call ended. Tap End call again to retry.'**
  String get callEndFailed;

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

  /// No description provided for @callVideo.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get callVideo;

  /// No description provided for @callFlipCamera.
  ///
  /// In en, this message translates to:
  /// **'Flip'**
  String get callFlipCamera;

  /// No description provided for @callSpeakerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Speaker switching isn’t available on this device'**
  String get callSpeakerUnavailable;

  /// No description provided for @callMicrophoneOn.
  ///
  /// In en, this message translates to:
  /// **'Mute microphone'**
  String get callMicrophoneOn;

  /// No description provided for @callMicrophoneOff.
  ///
  /// In en, this message translates to:
  /// **'Unmute microphone'**
  String get callMicrophoneOff;

  /// No description provided for @callSpeakerOn.
  ///
  /// In en, this message translates to:
  /// **'Use earpiece'**
  String get callSpeakerOn;

  /// No description provided for @callSpeakerOff.
  ///
  /// In en, this message translates to:
  /// **'Use speaker'**
  String get callSpeakerOff;

  /// No description provided for @callCameraOn.
  ///
  /// In en, this message translates to:
  /// **'Turn camera off'**
  String get callCameraOn;

  /// No description provided for @callCameraOff.
  ///
  /// In en, this message translates to:
  /// **'Turn camera on'**
  String get callCameraOff;

  /// No description provided for @callSwitchCamera.
  ///
  /// In en, this message translates to:
  /// **'Switch camera'**
  String get callSwitchCamera;

  /// No description provided for @callWaitingForVideo.
  ///
  /// In en, this message translates to:
  /// **'Waiting for video'**
  String get callWaitingForVideo;

  /// No description provided for @callIncomingCallEnded.
  ///
  /// In en, this message translates to:
  /// **'This call is no longer ringing.'**
  String get callIncomingCallEnded;

  /// No description provided for @callCallUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Call unavailable'**
  String get callCallUnavailable;

  /// No description provided for @callCallInProgress.
  ///
  /// In en, this message translates to:
  /// **'A call is already in progress.'**
  String get callCallInProgress;

  /// No description provided for @callDirectCallsOnly.
  ///
  /// In en, this message translates to:
  /// **'Calls are available in direct messages only.'**
  String get callDirectCallsOnly;

  /// No description provided for @callDirectCallUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This conversation cannot be called.'**
  String get callDirectCallUnavailable;

  /// No description provided for @callMediaConnectionError.
  ///
  /// In en, this message translates to:
  /// **'Could not connect call audio or video. Check permissions and try again.'**
  String get callMediaConnectionError;

  /// No description provided for @callMediaDeviceError.
  ///
  /// In en, this message translates to:
  /// **'Could not change that device setting. Check device permissions.'**
  String get callMediaDeviceError;

  /// No description provided for @callActiveCallRequired.
  ///
  /// In en, this message translates to:
  /// **'The call has already ended.'**
  String get callActiveCallRequired;

  /// No description provided for @callIdentity.
  ///
  /// In en, this message translates to:
  /// **'{name}, {status}'**
  String callIdentity(String name, String status);

  /// No description provided for @dateAndTime.
  ///
  /// In en, this message translates to:
  /// **'{date}, {time}'**
  String dateAndTime(String date, String time);

  /// No description provided for @chatNavigation.
  ///
  /// In en, this message translates to:
  /// **'Open navigation'**
  String get chatNavigation;

  /// No description provided for @savedMessages.
  ///
  /// In en, this message translates to:
  /// **'Saved messages'**
  String get savedMessages;

  /// No description provided for @messageDeleted.
  ///
  /// In en, this message translates to:
  /// **'Message deleted'**
  String get messageDeleted;

  /// No description provided for @photo.
  ///
  /// In en, this message translates to:
  /// **'Photo'**
  String get photo;

  /// No description provided for @video.
  ///
  /// In en, this message translates to:
  /// **'Video'**
  String get video;

  /// No description provided for @voiceMessage.
  ///
  /// In en, this message translates to:
  /// **'Voice message'**
  String get voiceMessage;

  /// No description provided for @audio.
  ///
  /// In en, this message translates to:
  /// **'Audio'**
  String get audio;

  /// No description provided for @file.
  ///
  /// In en, this message translates to:
  /// **'File'**
  String get file;

  /// No description provided for @document.
  ///
  /// In en, this message translates to:
  /// **'Document'**
  String get document;

  /// No description provided for @album.
  ///
  /// In en, this message translates to:
  /// **'Album'**
  String get album;

  /// No description provided for @poll.
  ///
  /// In en, this message translates to:
  /// **'Poll'**
  String get poll;

  /// No description provided for @sticker.
  ///
  /// In en, this message translates to:
  /// **'Sticker'**
  String get sticker;

  /// No description provided for @gif.
  ///
  /// In en, this message translates to:
  /// **'GIF'**
  String get gif;

  /// No description provided for @attachment.
  ///
  /// In en, this message translates to:
  /// **'Attachment'**
  String get attachment;

  /// No description provided for @attach.
  ///
  /// In en, this message translates to:
  /// **'Attach'**
  String get attach;

  /// No description provided for @media.
  ///
  /// In en, this message translates to:
  /// **'Media'**
  String get media;

  /// No description provided for @profilePhoto.
  ///
  /// In en, this message translates to:
  /// **'Profile photo'**
  String get profilePhoto;

  /// No description provided for @viewProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'View profile photo'**
  String get viewProfilePhoto;

  /// No description provided for @noProfilePhoto.
  ///
  /// In en, this message translates to:
  /// **'No profile photo has been set for this account yet.'**
  String get noProfilePhoto;

  /// No description provided for @retryImage.
  ///
  /// In en, this message translates to:
  /// **'Retry image'**
  String get retryImage;

  /// No description provided for @retryAttachment.
  ///
  /// In en, this message translates to:
  /// **'Retry attachment'**
  String get retryAttachment;

  /// No description provided for @imageAttachment.
  ///
  /// In en, this message translates to:
  /// **'Image attachment'**
  String get imageAttachment;

  /// No description provided for @download.
  ///
  /// In en, this message translates to:
  /// **'Download'**
  String get download;

  /// No description provided for @mediaSavedTo.
  ///
  /// In en, this message translates to:
  /// **'Saved to {path}'**
  String mediaSavedTo(String path);

  /// No description provided for @mediaSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save this attachment. Try again.'**
  String get mediaSaveFailed;

  /// No description provided for @mediaPlaybackUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Playback unavailable. Try downloading the attachment.'**
  String get mediaPlaybackUnavailable;

  /// No description provided for @mediaFormatUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This device cannot play this format. You can still download it.'**
  String get mediaFormatUnavailable;

  /// No description provided for @mediaImageUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not display this image.'**
  String get mediaImageUnavailable;

  /// No description provided for @mediaZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get mediaZoomIn;

  /// No description provided for @mediaResetZoom.
  ///
  /// In en, this message translates to:
  /// **'Reset zoom'**
  String get mediaResetZoom;

  /// No description provided for @mediaOpenInPlayer.
  ///
  /// In en, this message translates to:
  /// **'Open in system player'**
  String get mediaOpenInPlayer;

  /// No description provided for @mediaPlay.
  ///
  /// In en, this message translates to:
  /// **'Play'**
  String get mediaPlay;

  /// No description provided for @mediaPlaybackPosition.
  ///
  /// In en, this message translates to:
  /// **'Playback position'**
  String get mediaPlaybackPosition;

  /// No description provided for @mediaPause.
  ///
  /// In en, this message translates to:
  /// **'Pause'**
  String get mediaPause;

  /// No description provided for @mediaClosePlayer.
  ///
  /// In en, this message translates to:
  /// **'Close player'**
  String get mediaClosePlayer;

  /// No description provided for @mediaBytes.
  ///
  /// In en, this message translates to:
  /// **'{size} B'**
  String mediaBytes(String size);

  /// No description provided for @mediaKilobytes.
  ///
  /// In en, this message translates to:
  /// **'{size} KB'**
  String mediaKilobytes(String size);

  /// No description provided for @mediaMegabytes.
  ///
  /// In en, this message translates to:
  /// **'{size} MB'**
  String mediaMegabytes(String size);

  /// No description provided for @chatAttachmentLimit.
  ///
  /// In en, this message translates to:
  /// **'Choose up to 10 attachments per message.'**
  String get chatAttachmentLimit;

  /// No description provided for @chatUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Upload failed. Check your connection and try again.'**
  String get chatUploadFailed;

  /// No description provided for @chatCreatePoll.
  ///
  /// In en, this message translates to:
  /// **'Create poll'**
  String get chatCreatePoll;

  /// No description provided for @chatPollQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get chatPollQuestion;

  /// No description provided for @chatPollOption.
  ///
  /// In en, this message translates to:
  /// **'Option {number}'**
  String chatPollOption(int number);

  /// No description provided for @chatPollVotes.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, one{{count} vote} other{{count} votes}}'**
  String chatPollVotes(int count);

  /// No description provided for @chatStickerLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load your stickers.'**
  String get chatStickerLoadError;

  /// No description provided for @chatGifLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load your GIFs.'**
  String get chatGifLoadError;

  /// No description provided for @chatStickerUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not add the sticker. Try again.'**
  String get chatStickerUploadFailed;

  /// No description provided for @chatEmoji.
  ///
  /// In en, this message translates to:
  /// **'Emoji'**
  String get chatEmoji;

  /// No description provided for @chatStickers.
  ///
  /// In en, this message translates to:
  /// **'Stickers'**
  String get chatStickers;

  /// No description provided for @chatGifs.
  ///
  /// In en, this message translates to:
  /// **'GIFs'**
  String get chatGifs;

  /// No description provided for @chatAddSticker.
  ///
  /// In en, this message translates to:
  /// **'Add a sticker'**
  String get chatAddSticker;

  /// No description provided for @chatAddGif.
  ///
  /// In en, this message translates to:
  /// **'Add a GIF'**
  String get chatAddGif;

  /// No description provided for @chatSendStickerError.
  ///
  /// In en, this message translates to:
  /// **'Could not send this sticker or GIF. Try again.'**
  String get chatSendStickerError;

  /// No description provided for @chatForwardTo.
  ///
  /// In en, this message translates to:
  /// **'Forward to'**
  String get chatForwardTo;

  /// No description provided for @chatForwardAdded.
  ///
  /// In en, this message translates to:
  /// **'Forward added to chat'**
  String get chatForwardAdded;

  /// No description provided for @chatForwardFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not forward this message. Try again.'**
  String get chatForwardFailed;

  /// No description provided for @chatNoPinned.
  ///
  /// In en, this message translates to:
  /// **'No pinned messages'**
  String get chatNoPinned;

  /// No description provided for @chatFavoriteSticker.
  ///
  /// In en, this message translates to:
  /// **'Favorite sticker'**
  String get chatFavoriteSticker;

  /// No description provided for @chatStickerFavorited.
  ///
  /// In en, this message translates to:
  /// **'Sticker added to favorites.'**
  String get chatStickerFavorited;

  /// No description provided for @chatFavoriteFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not favorite this sticker.'**
  String get chatFavoriteFailed;

  /// No description provided for @chatSaveGif.
  ///
  /// In en, this message translates to:
  /// **'Save GIF'**
  String get chatSaveGif;

  /// No description provided for @chatRemoveSavedGif.
  ///
  /// In en, this message translates to:
  /// **'Remove from saved GIFs'**
  String get chatRemoveSavedGif;

  /// No description provided for @chatGifSaved.
  ///
  /// In en, this message translates to:
  /// **'GIF saved to your library.'**
  String get chatGifSaved;

  /// No description provided for @chatGifSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save this GIF.'**
  String get chatGifSaveFailed;

  /// No description provided for @chatGifRemoveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not remove this GIF from your library.'**
  String get chatGifRemoveFailed;

  /// No description provided for @chatSavedGifs.
  ///
  /// In en, this message translates to:
  /// **'Saved GIFs'**
  String get chatSavedGifs;

  /// No description provided for @chatFeaturedGifs.
  ///
  /// In en, this message translates to:
  /// **'Featured GIFs'**
  String get chatFeaturedGifs;

  /// No description provided for @chatSendGif.
  ///
  /// In en, this message translates to:
  /// **'Send GIF'**
  String get chatSendGif;

  /// No description provided for @chatSendSticker.
  ///
  /// In en, this message translates to:
  /// **'Send sticker'**
  String get chatSendSticker;

  /// No description provided for @chatReply.
  ///
  /// In en, this message translates to:
  /// **'Reply'**
  String get chatReply;

  /// No description provided for @chatSelectMessage.
  ///
  /// In en, this message translates to:
  /// **'Select message'**
  String get chatSelectMessage;

  /// No description provided for @chatSelectedCount.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String chatSelectedCount(int count);

  /// No description provided for @chatDeleteSelected.
  ///
  /// In en, this message translates to:
  /// **'Delete selected messages?'**
  String get chatDeleteSelected;

  /// No description provided for @chatRemoveReaction.
  ///
  /// In en, this message translates to:
  /// **'Remove {emoji} reaction'**
  String chatRemoveReaction(String emoji);

  /// No description provided for @chatReact.
  ///
  /// In en, this message translates to:
  /// **'React'**
  String get chatReact;

  /// No description provided for @chatReactWith.
  ///
  /// In en, this message translates to:
  /// **'React with {emoji}'**
  String chatReactWith(String emoji);

  /// No description provided for @chatForward.
  ///
  /// In en, this message translates to:
  /// **'Forward'**
  String get chatForward;

  /// No description provided for @chatPinMessage.
  ///
  /// In en, this message translates to:
  /// **'Pin message'**
  String get chatPinMessage;

  /// No description provided for @chatUnpinMessage.
  ///
  /// In en, this message translates to:
  /// **'Unpin message'**
  String get chatUnpinMessage;

  /// No description provided for @chatMessageCopied.
  ///
  /// In en, this message translates to:
  /// **'Message copied'**
  String get chatMessageCopied;

  /// No description provided for @chatSeen.
  ///
  /// In en, this message translates to:
  /// **'Seen'**
  String get chatSeen;

  /// No description provided for @chatNotSeenYet.
  ///
  /// In en, this message translates to:
  /// **'Not seen yet'**
  String get chatNotSeenYet;

  /// No description provided for @chatReactions.
  ///
  /// In en, this message translates to:
  /// **'Reactions'**
  String get chatReactions;

  /// No description provided for @chatYou.
  ///
  /// In en, this message translates to:
  /// **'You'**
  String get chatYou;

  /// No description provided for @chatReactedAt.
  ///
  /// In en, this message translates to:
  /// **'Reacted {time}'**
  String chatReactedAt(String time);

  /// No description provided for @chatSeenAt.
  ///
  /// In en, this message translates to:
  /// **'Seen {time}'**
  String chatSeenAt(String time);

  /// No description provided for @chatConversationInfo.
  ///
  /// In en, this message translates to:
  /// **'Conversation info'**
  String get chatConversationInfo;

  /// No description provided for @chatPinnedMessages.
  ///
  /// In en, this message translates to:
  /// **'Pinned messages'**
  String get chatPinnedMessages;

  /// No description provided for @chatArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get chatArchived;

  /// No description provided for @chatArchive.
  ///
  /// In en, this message translates to:
  /// **'Archive chat'**
  String get chatArchive;

  /// No description provided for @chatUnarchive.
  ///
  /// In en, this message translates to:
  /// **'Unarchive chat'**
  String get chatUnarchive;

  /// No description provided for @chatClearHistory.
  ///
  /// In en, this message translates to:
  /// **'Clear history'**
  String get chatClearHistory;

  /// No description provided for @chatDeleteChat.
  ///
  /// In en, this message translates to:
  /// **'Delete chat'**
  String get chatDeleteChat;

  /// No description provided for @chatLeaveChat.
  ///
  /// In en, this message translates to:
  /// **'Leave chat'**
  String get chatLeaveChat;

  /// No description provided for @chatArchiveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Archive this chat? It will be moved to archived chats.'**
  String get chatArchiveConfirm;

  /// No description provided for @chatUnarchiveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Unarchive this chat? It will be moved back to your chats.'**
  String get chatUnarchiveConfirm;

  /// No description provided for @chatClearHistoryConfirm.
  ///
  /// In en, this message translates to:
  /// **'Clear all messages in this chat? This cannot be undone.'**
  String get chatClearHistoryConfirm;

  /// No description provided for @chatDeleteChatConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this chat? This cannot be undone.'**
  String get chatDeleteChatConfirm;

  /// No description provided for @chatLeaveChatConfirm.
  ///
  /// In en, this message translates to:
  /// **'Leave this chat? You will no longer receive messages.'**
  String get chatLeaveChatConfirm;

  /// No description provided for @chatPin.
  ///
  /// In en, this message translates to:
  /// **'Pin chat'**
  String get chatPin;

  /// No description provided for @chatUnpin.
  ///
  /// In en, this message translates to:
  /// **'Unpin chat'**
  String get chatUnpin;

  /// No description provided for @chatPinned.
  ///
  /// In en, this message translates to:
  /// **'Pinned'**
  String get chatPinned;

  /// No description provided for @chatArchivedChats.
  ///
  /// In en, this message translates to:
  /// **'Archived chats'**
  String get chatArchivedChats;

  /// No description provided for @chatArchivedEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'No archived chats'**
  String get chatArchivedEmptyTitle;

  /// No description provided for @chatArchivedEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Chats you archive are kept here and are never deleted.'**
  String get chatArchivedEmptyBody;

  /// No description provided for @chatArchiveDone.
  ///
  /// In en, this message translates to:
  /// **'Moved to archive'**
  String get chatArchiveDone;

  /// No description provided for @chatUnarchiveDone.
  ///
  /// In en, this message translates to:
  /// **'Moved back to your chats'**
  String get chatUnarchiveDone;

  /// No description provided for @chatPinLimit.
  ///
  /// In en, this message translates to:
  /// **'You can pin up to {count} chats.'**
  String chatPinLimit(String count);

  /// No description provided for @chatActionFailed.
  ///
  /// In en, this message translates to:
  /// **'The change could not be saved. Check your connection and try again.'**
  String get chatActionFailed;

  /// No description provided for @chatsSelected.
  ///
  /// In en, this message translates to:
  /// **'{count} selected'**
  String chatsSelected(String count);

  /// No description provided for @chatMoreActions.
  ///
  /// In en, this message translates to:
  /// **'More actions'**
  String get chatMoreActions;

  /// No description provided for @chatDeleteDmConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this conversation? All messages will be permanently removed for you and the other person. This cannot be undone.'**
  String get chatDeleteDmConfirm;

  /// No description provided for @chatDeleteCommunityConfirm.
  ///
  /// In en, this message translates to:
  /// **'Delete this chat for all members? All messages will be permanently removed. This cannot be undone.'**
  String get chatDeleteCommunityConfirm;

  /// No description provided for @chatDeleteManyTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {count} chats?'**
  String chatDeleteManyTitle(String count);

  /// No description provided for @chatDeleteManyConfirm.
  ///
  /// In en, this message translates to:
  /// **'The selected chats and all their messages will be permanently removed for every participant. This cannot be undone.'**
  String get chatDeleteManyConfirm;

  /// No description provided for @undo.
  ///
  /// In en, this message translates to:
  /// **'Undo'**
  String get undo;

  /// No description provided for @chatForwardedMessage.
  ///
  /// In en, this message translates to:
  /// **'Forwarded message'**
  String get chatForwardedMessage;

  /// No description provided for @chatForwardedFrom.
  ///
  /// In en, this message translates to:
  /// **'Forwarded from {name}'**
  String chatForwardedFrom(String name);

  /// No description provided for @chatViewOriginal.
  ///
  /// In en, this message translates to:
  /// **'View original message'**
  String get chatViewOriginal;

  /// No description provided for @chatOriginalMessage.
  ///
  /// In en, this message translates to:
  /// **'Original message'**
  String get chatOriginalMessage;

  /// No description provided for @chatOriginalUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Original message is unavailable.'**
  String get chatOriginalUnavailable;

  /// No description provided for @chatNoStickers.
  ///
  /// In en, this message translates to:
  /// **'No installed stickers'**
  String get chatNoStickers;

  /// No description provided for @chatNoGifs.
  ///
  /// In en, this message translates to:
  /// **'No saved GIFs'**
  String get chatNoGifs;

  /// No description provided for @chatEditingMessage.
  ///
  /// In en, this message translates to:
  /// **'Editing message'**
  String get chatEditingMessage;

  /// No description provided for @chatMessageSent.
  ///
  /// In en, this message translates to:
  /// **'Sent'**
  String get chatMessageSent;

  /// No description provided for @chatStickerFavorites.
  ///
  /// In en, this message translates to:
  /// **'Favorites'**
  String get chatStickerFavorites;

  /// No description provided for @chatStickerRecents.
  ///
  /// In en, this message translates to:
  /// **'Recent stickers'**
  String get chatStickerRecents;

  /// No description provided for @chatAttachments.
  ///
  /// In en, this message translates to:
  /// **'Attachments'**
  String get chatAttachments;

  /// No description provided for @chatBrowseMedia.
  ///
  /// In en, this message translates to:
  /// **'Choose photos and videos'**
  String get chatBrowseMedia;

  /// No description provided for @chatBrowseMusic.
  ///
  /// In en, this message translates to:
  /// **'Choose music'**
  String get chatBrowseMusic;

  /// No description provided for @chatBrowseFiles.
  ///
  /// In en, this message translates to:
  /// **'Browse files'**
  String get chatBrowseFiles;

  /// No description provided for @chatRemoveAttachment.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}'**
  String chatRemoveAttachment(String name);

  /// No description provided for @chatCampusNotes.
  ///
  /// In en, this message translates to:
  /// **'Campus Notes'**
  String get chatCampusNotes;

  /// No description provided for @chatMyStickers.
  ///
  /// In en, this message translates to:
  /// **'My stickers'**
  String get chatMyStickers;

  /// No description provided for @chatServerRequired.
  ///
  /// In en, this message translates to:
  /// **'Connect to the messenger server to start a chat.'**
  String get chatServerRequired;

  /// No description provided for @message.
  ///
  /// In en, this message translates to:
  /// **'Message'**
  String get message;

  /// No description provided for @account.
  ///
  /// In en, this message translates to:
  /// **'Account'**
  String get account;

  /// No description provided for @professor.
  ///
  /// In en, this message translates to:
  /// **'Professor'**
  String get professor;

  /// No description provided for @reportSubmitTitle.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get reportSubmitTitle;

  /// No description provided for @reportSubmitBody.
  ///
  /// In en, this message translates to:
  /// **'Tell the moderation team what happened. Relevant conversation context may be reviewed while the report is open.'**
  String get reportSubmitBody;

  /// No description provided for @reportTarget.
  ///
  /// In en, this message translates to:
  /// **'Report target'**
  String get reportTarget;

  /// No description provided for @reportTargetUnknown.
  ///
  /// In en, this message translates to:
  /// **'Unknown target'**
  String get reportTargetUnknown;

  /// No description provided for @reportReason.
  ///
  /// In en, this message translates to:
  /// **'Reason'**
  String get reportReason;

  /// No description provided for @reportChooseReason.
  ///
  /// In en, this message translates to:
  /// **'Choose a reason'**
  String get reportChooseReason;

  /// No description provided for @reportReasonHarassment.
  ///
  /// In en, this message translates to:
  /// **'Harassment or abuse'**
  String get reportReasonHarassment;

  /// No description provided for @reportReasonSpam.
  ///
  /// In en, this message translates to:
  /// **'Spam or scam'**
  String get reportReasonSpam;

  /// No description provided for @reportReasonHate.
  ///
  /// In en, this message translates to:
  /// **'Hate or discrimination'**
  String get reportReasonHate;

  /// No description provided for @reportReasonImpersonation.
  ///
  /// In en, this message translates to:
  /// **'Impersonation'**
  String get reportReasonImpersonation;

  /// No description provided for @reportReasonViolence.
  ///
  /// In en, this message translates to:
  /// **'Violence or threat'**
  String get reportReasonViolence;

  /// No description provided for @reportReasonOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get reportReasonOther;

  /// No description provided for @reportDescribeReason.
  ///
  /// In en, this message translates to:
  /// **'Describe the reason'**
  String get reportDescribeReason;

  /// No description provided for @reportReasonRequired.
  ///
  /// In en, this message translates to:
  /// **'Choose or enter a reason.'**
  String get reportReasonRequired;

  /// No description provided for @reportReasonTooShort.
  ///
  /// In en, this message translates to:
  /// **'Enter at least 2 characters.'**
  String get reportReasonTooShort;

  /// No description provided for @reportReasonTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use no more than 80 characters for the reason.'**
  String get reportReasonTooLong;

  /// No description provided for @reportNote.
  ///
  /// In en, this message translates to:
  /// **'Additional note (optional)'**
  String get reportNote;

  /// No description provided for @reportNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Add details that can help a moderator understand the report.'**
  String get reportNoteHint;

  /// No description provided for @reportNoteTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use no more than 1,000 characters for the note.'**
  String get reportNoteTooLong;

  /// No description provided for @reportPrivacyNotice.
  ///
  /// In en, this message translates to:
  /// **'Submitting creates a report and a protected evidence snapshot. A moderator only receives conversation access after claiming the report.'**
  String get reportPrivacyNotice;

  /// No description provided for @reportSubmitAction.
  ///
  /// In en, this message translates to:
  /// **'Submit report'**
  String get reportSubmitAction;

  /// No description provided for @reportSubmitting.
  ///
  /// In en, this message translates to:
  /// **'Submitting report'**
  String get reportSubmitting;

  /// No description provided for @reportSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Report submitted'**
  String get reportSubmitted;

  /// No description provided for @reportSubmittedBody.
  ///
  /// In en, this message translates to:
  /// **'You can track its outcome in My reports.'**
  String get reportSubmittedBody;

  /// No description provided for @reportMyReportsTitle.
  ///
  /// In en, this message translates to:
  /// **'My reports'**
  String get reportMyReportsTitle;

  /// No description provided for @reports.
  ///
  /// In en, this message translates to:
  /// **'Reports'**
  String get reports;

  /// No description provided for @reportNoReportsTitle.
  ///
  /// In en, this message translates to:
  /// **'No reports yet'**
  String get reportNoReportsTitle;

  /// No description provided for @reportNoReportsBody.
  ///
  /// In en, this message translates to:
  /// **'Reports you submit and their outcomes will appear here.'**
  String get reportNoReportsBody;

  /// No description provided for @reportLoadingReports.
  ///
  /// In en, this message translates to:
  /// **'Loading reports'**
  String get reportLoadingReports;

  /// No description provided for @reportStatusAssigned.
  ///
  /// In en, this message translates to:
  /// **'Under review'**
  String get reportStatusAssigned;

  /// No description provided for @reportStatusResolved.
  ///
  /// In en, this message translates to:
  /// **'Resolved'**
  String get reportStatusResolved;

  /// No description provided for @reportStatusDismissed.
  ///
  /// In en, this message translates to:
  /// **'Dismissed'**
  String get reportStatusDismissed;

  /// No description provided for @reportOutcomeWarn.
  ///
  /// In en, this message translates to:
  /// **'Warning outcome recorded'**
  String get reportOutcomeWarn;

  /// No description provided for @reportOutcomeMute.
  ///
  /// In en, this message translates to:
  /// **'Mute outcome recorded'**
  String get reportOutcomeMute;

  /// No description provided for @reportOutcomeRemoveContent.
  ///
  /// In en, this message translates to:
  /// **'Reported content removed'**
  String get reportOutcomeRemoveContent;

  /// No description provided for @reportOutcomeBan.
  ///
  /// In en, this message translates to:
  /// **'Eligible account banned'**
  String get reportOutcomeBan;

  /// No description provided for @reportOutcomeEscalate.
  ///
  /// In en, this message translates to:
  /// **'Escalation outcome recorded'**
  String get reportOutcomeEscalate;

  /// No description provided for @reportOutcomeUnknown.
  ///
  /// In en, this message translates to:
  /// **'Outcome recorded'**
  String get reportOutcomeUnknown;

  /// No description provided for @reportModeratorNote.
  ///
  /// In en, this message translates to:
  /// **'Moderator note'**
  String get reportModeratorNote;

  /// No description provided for @reportAwaitingOutcome.
  ///
  /// In en, this message translates to:
  /// **'No outcome has been recorded yet.'**
  String get reportAwaitingOutcome;

  /// No description provided for @reportUnderReview.
  ///
  /// In en, this message translates to:
  /// **'This conversation is under moderator review.'**
  String get reportUnderReview;

  /// No description provided for @reportUnderReviewBody.
  ///
  /// In en, this message translates to:
  /// **'A moderator has temporary access to messages relevant to the report until it is resolved.'**
  String get reportUnderReviewBody;

  /// No description provided for @reportReviewStarted.
  ///
  /// In en, this message translates to:
  /// **'Review started'**
  String get reportReviewStarted;

  /// No description provided for @reportModerationQueue.
  ///
  /// In en, this message translates to:
  /// **'Moderation queue'**
  String get reportModerationQueue;

  /// No description provided for @reportModerationTitle.
  ///
  /// In en, this message translates to:
  /// **'Moderation reports'**
  String get reportModerationTitle;

  /// No description provided for @reportModerationAccessTitle.
  ///
  /// In en, this message translates to:
  /// **'Moderator access required'**
  String get reportModerationAccessTitle;

  /// No description provided for @reportModerationAccessBody.
  ///
  /// In en, this message translates to:
  /// **'This area is only available to moderator accounts.'**
  String get reportModerationAccessBody;

  /// No description provided for @reportNoQueueTitle.
  ///
  /// In en, this message translates to:
  /// **'Queue clear'**
  String get reportNoQueueTitle;

  /// No description provided for @reportNoQueueBody.
  ///
  /// In en, this message translates to:
  /// **'There are no unassigned or claimed reports to review.'**
  String get reportNoQueueBody;

  /// No description provided for @reportLoadingQueue.
  ///
  /// In en, this message translates to:
  /// **'Loading moderation queue'**
  String get reportLoadingQueue;

  /// No description provided for @unassigned.
  ///
  /// In en, this message translates to:
  /// **'Unassigned'**
  String get unassigned;

  /// No description provided for @reportAssignedToYou.
  ///
  /// In en, this message translates to:
  /// **'Assigned to you'**
  String get reportAssignedToYou;

  /// No description provided for @reportOpenReport.
  ///
  /// In en, this message translates to:
  /// **'Open report'**
  String get reportOpenReport;

  /// No description provided for @reportReportDetails.
  ///
  /// In en, this message translates to:
  /// **'Report details'**
  String get reportReportDetails;

  /// No description provided for @reportReportId.
  ///
  /// In en, this message translates to:
  /// **'Report ID'**
  String get reportReportId;

  /// No description provided for @reportConversationId.
  ///
  /// In en, this message translates to:
  /// **'Conversation ID'**
  String get reportConversationId;

  /// No description provided for @reportMessageId.
  ///
  /// In en, this message translates to:
  /// **'Message ID'**
  String get reportMessageId;

  /// No description provided for @reportReporterId.
  ///
  /// In en, this message translates to:
  /// **'Reporter ID'**
  String get reportReporterId;

  /// No description provided for @reportTargetId.
  ///
  /// In en, this message translates to:
  /// **'Target ID'**
  String get reportTargetId;

  /// No description provided for @reportReportNote.
  ///
  /// In en, this message translates to:
  /// **'Reporter note'**
  String get reportReportNote;

  /// No description provided for @reportNoNote.
  ///
  /// In en, this message translates to:
  /// **'No note provided.'**
  String get reportNoNote;

  /// No description provided for @reportClaimReport.
  ///
  /// In en, this message translates to:
  /// **'Claim report'**
  String get reportClaimReport;

  /// No description provided for @reportClaimingReport.
  ///
  /// In en, this message translates to:
  /// **'Claiming report'**
  String get reportClaimingReport;

  /// No description provided for @reportClaimBody.
  ///
  /// In en, this message translates to:
  /// **'Claiming creates temporary, audited access to the conversation evidence for this report.'**
  String get reportClaimBody;

  /// No description provided for @reportAssignedElsewhere.
  ///
  /// In en, this message translates to:
  /// **'This report is assigned to another moderator.'**
  String get reportAssignedElsewhere;

  /// No description provided for @reportEvidenceTitle.
  ///
  /// In en, this message translates to:
  /// **'Report evidence'**
  String get reportEvidenceTitle;

  /// No description provided for @reportEvidenceAccess.
  ///
  /// In en, this message translates to:
  /// **'Reviewing under report'**
  String get reportEvidenceAccess;

  /// No description provided for @reportEvidenceAccessBody.
  ///
  /// In en, this message translates to:
  /// **'Access is read-only, limited to the granted message window, and audited by the server.'**
  String get reportEvidenceAccessBody;

  /// No description provided for @reportEvidenceAfterClaim.
  ///
  /// In en, this message translates to:
  /// **'Claim this report to request access to the relevant messages.'**
  String get reportEvidenceAfterClaim;

  /// No description provided for @reportNoConversationEvidence.
  ///
  /// In en, this message translates to:
  /// **'This report has no conversation evidence to display.'**
  String get reportNoConversationEvidence;

  /// No description provided for @reportLoadingEvidence.
  ///
  /// In en, this message translates to:
  /// **'Loading granted evidence'**
  String get reportLoadingEvidence;

  /// No description provided for @reportEvidenceExpired.
  ///
  /// In en, this message translates to:
  /// **'Access to the report evidence has expired or was revoked.'**
  String get reportEvidenceExpired;

  /// No description provided for @reportNoEvidenceMessages.
  ///
  /// In en, this message translates to:
  /// **'No messages are available in the granted evidence window.'**
  String get reportNoEvidenceMessages;

  /// No description provided for @reportMessageType.
  ///
  /// In en, this message translates to:
  /// **'Message type'**
  String get reportMessageType;

  /// No description provided for @reportSender.
  ///
  /// In en, this message translates to:
  /// **'Sender'**
  String get reportSender;

  /// No description provided for @reportSequence.
  ///
  /// In en, this message translates to:
  /// **'Sequence'**
  String get reportSequence;

  /// No description provided for @reportReportedMessage.
  ///
  /// In en, this message translates to:
  /// **'Reported message'**
  String get reportReportedMessage;

  /// No description provided for @reportResolveReport.
  ///
  /// In en, this message translates to:
  /// **'Resolve report'**
  String get reportResolveReport;

  /// No description provided for @reportResolvingReport.
  ///
  /// In en, this message translates to:
  /// **'Resolving report'**
  String get reportResolvingReport;

  /// No description provided for @reportResolutionNote.
  ///
  /// In en, this message translates to:
  /// **'Resolution note (optional)'**
  String get reportResolutionNote;

  /// No description provided for @reportResolutionNoteHint.
  ///
  /// In en, this message translates to:
  /// **'Add a short note for the audit record.'**
  String get reportResolutionNoteHint;

  /// No description provided for @reportResolutionNoteTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use no more than 500 characters for the resolution note.'**
  String get reportResolutionNoteTooLong;

  /// No description provided for @reportDismissAction.
  ///
  /// In en, this message translates to:
  /// **'Dismiss report'**
  String get reportDismissAction;

  /// No description provided for @reportDismissDescription.
  ///
  /// In en, this message translates to:
  /// **'Close the report without applying an account or content action.'**
  String get reportDismissDescription;

  /// No description provided for @reportRemoveContentAction.
  ///
  /// In en, this message translates to:
  /// **'Remove reported content'**
  String get reportRemoveContentAction;

  /// No description provided for @reportRemoveContentDescription.
  ///
  /// In en, this message translates to:
  /// **'Delete the reported message content.'**
  String get reportRemoveContentDescription;

  /// No description provided for @reportBanAction.
  ///
  /// In en, this message translates to:
  /// **'Ban eligible account'**
  String get reportBanAction;

  /// No description provided for @reportBanDescription.
  ///
  /// In en, this message translates to:
  /// **'Ban the reported student or professor account. The server rejects ineligible targets.'**
  String get reportBanDescription;

  /// No description provided for @reportResolutionFinal.
  ///
  /// In en, this message translates to:
  /// **'Resolving this report is final and revokes access to the evidence.'**
  String get reportResolutionFinal;

  /// No description provided for @reportReportResolved.
  ///
  /// In en, this message translates to:
  /// **'Report resolved'**
  String get reportReportResolved;

  /// No description provided for @reportResolvedBody.
  ///
  /// In en, this message translates to:
  /// **'The report is closed and access to its evidence has been revoked.'**
  String get reportResolvedBody;

  /// No description provided for @reportInvalidTargetError.
  ///
  /// In en, this message translates to:
  /// **'This report target is no longer available.'**
  String get reportInvalidTargetError;

  /// No description provided for @reportMessageRequiredError.
  ///
  /// In en, this message translates to:
  /// **'A reported message is required for this action.'**
  String get reportMessageRequiredError;

  /// No description provided for @reportNotFoundError.
  ///
  /// In en, this message translates to:
  /// **'This report is no longer available.'**
  String get reportNotFoundError;

  /// No description provided for @reportModeratorConflictError.
  ///
  /// In en, this message translates to:
  /// **'You cannot review a report involving your own account.'**
  String get reportModeratorConflictError;

  /// No description provided for @reportAlreadyAssignedError.
  ///
  /// In en, this message translates to:
  /// **'Another moderator has already claimed this report.'**
  String get reportAlreadyAssignedError;

  /// No description provided for @reportClosedError.
  ///
  /// In en, this message translates to:
  /// **'This report has already been closed.'**
  String get reportClosedError;

  /// No description provided for @reportUnsafeBanError.
  ///
  /// In en, this message translates to:
  /// **'This target is not eligible for an account ban.'**
  String get reportUnsafeBanError;

  /// No description provided for @createGroup.
  ///
  /// In en, this message translates to:
  /// **'Create group'**
  String get createGroup;

  /// No description provided for @createChannel.
  ///
  /// In en, this message translates to:
  /// **'Create channel'**
  String get createChannel;

  /// No description provided for @createGroupOrChannel.
  ///
  /// In en, this message translates to:
  /// **'Create group or channel'**
  String get createGroupOrChannel;

  /// No description provided for @discoverCommunities.
  ///
  /// In en, this message translates to:
  /// **'Discover communities'**
  String get discoverCommunities;

  /// No description provided for @universityServices.
  ///
  /// In en, this message translates to:
  /// **'University services'**
  String get universityServices;

  /// No description provided for @services.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get services;

  /// No description provided for @serviceCatalog.
  ///
  /// In en, this message translates to:
  /// **'Service catalog'**
  String get serviceCatalog;

  /// No description provided for @serviceMyRequests.
  ///
  /// In en, this message translates to:
  /// **'My requests'**
  String get serviceMyRequests;

  /// No description provided for @serviceStaffQueue.
  ///
  /// In en, this message translates to:
  /// **'Staff queue'**
  String get serviceStaffQueue;

  /// No description provided for @serviceAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get serviceAvailable;

  /// No description provided for @serviceAssignedToMe.
  ///
  /// In en, this message translates to:
  /// **'Assigned to me'**
  String get serviceAssignedToMe;

  /// No description provided for @serviceSubmitRequest.
  ///
  /// In en, this message translates to:
  /// **'Submit request'**
  String get serviceSubmitRequest;

  /// No description provided for @serviceNewRequest.
  ///
  /// In en, this message translates to:
  /// **'New request'**
  String get serviceNewRequest;

  /// No description provided for @serviceClaimRequest.
  ///
  /// In en, this message translates to:
  /// **'Claim request'**
  String get serviceClaimRequest;

  /// No description provided for @serviceRequestClaimed.
  ///
  /// In en, this message translates to:
  /// **'Request claimed'**
  String get serviceRequestClaimed;

  /// No description provided for @serviceRequestCancelled.
  ///
  /// In en, this message translates to:
  /// **'Request cancelled'**
  String get serviceRequestCancelled;

  /// No description provided for @serviceRequestSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Request submitted'**
  String get serviceRequestSubmitted;

  /// No description provided for @serviceChangeStatus.
  ///
  /// In en, this message translates to:
  /// **'Change status'**
  String get serviceChangeStatus;

  /// No description provided for @serviceUpdateStatus.
  ///
  /// In en, this message translates to:
  /// **'Update status'**
  String get serviceUpdateStatus;

  /// No description provided for @serviceResultDocument.
  ///
  /// In en, this message translates to:
  /// **'Result document'**
  String get serviceResultDocument;

  /// No description provided for @serviceAssociateResult.
  ///
  /// In en, this message translates to:
  /// **'Attach result document'**
  String get serviceAssociateResult;

  /// No description provided for @serviceReplaceResult.
  ///
  /// In en, this message translates to:
  /// **'Replace result document'**
  String get serviceReplaceResult;

  /// No description provided for @serviceTicketChat.
  ///
  /// In en, this message translates to:
  /// **'Request chat'**
  String get serviceTicketChat;

  /// No description provided for @serviceAddAttachment.
  ///
  /// In en, this message translates to:
  /// **'Add attachment'**
  String get serviceAddAttachment;

  /// No description provided for @serviceRemoveAttachment.
  ///
  /// In en, this message translates to:
  /// **'Remove attachment'**
  String get serviceRemoveAttachment;

  /// No description provided for @details.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get details;

  /// No description provided for @documents.
  ///
  /// In en, this message translates to:
  /// **'Documents'**
  String get documents;

  /// No description provided for @review.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get review;

  /// No description provided for @serviceTimeline.
  ///
  /// In en, this message translates to:
  /// **'Timeline'**
  String get serviceTimeline;

  /// No description provided for @serviceRequestDetails.
  ///
  /// In en, this message translates to:
  /// **'Request details'**
  String get serviceRequestDetails;

  /// No description provided for @serviceRequestData.
  ///
  /// In en, this message translates to:
  /// **'Request data'**
  String get serviceRequestData;

  /// No description provided for @serviceRequiredDocuments.
  ///
  /// In en, this message translates to:
  /// **'Required documents'**
  String get serviceRequiredDocuments;

  /// No description provided for @serviceAssigned.
  ///
  /// In en, this message translates to:
  /// **'Assigned'**
  String get serviceAssigned;

  /// No description provided for @status.
  ///
  /// In en, this message translates to:
  /// **'Status'**
  String get status;

  /// No description provided for @lastUpdated.
  ///
  /// In en, this message translates to:
  /// **'Last updated'**
  String get lastUpdated;

  /// No description provided for @serviceEstimatedTime.
  ///
  /// In en, this message translates to:
  /// **'Estimated time: {hours, plural, one{{hours} hour} other{{hours} hours}}'**
  String serviceEstimatedTime(int hours);

  /// No description provided for @serviceOptionalNote.
  ///
  /// In en, this message translates to:
  /// **'Note (optional)'**
  String get serviceOptionalNote;

  /// No description provided for @serviceNote.
  ///
  /// In en, this message translates to:
  /// **'Note'**
  String get serviceNote;

  /// No description provided for @serviceEmail.
  ///
  /// In en, this message translates to:
  /// **'Email'**
  String get serviceEmail;

  /// No description provided for @serviceDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get serviceDate;

  /// No description provided for @serviceFieldIdentifier.
  ///
  /// In en, this message translates to:
  /// **'Field: {identifier}'**
  String serviceFieldIdentifier(String identifier);

  /// No description provided for @invalidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number.'**
  String get invalidNumber;

  /// No description provided for @invalidWholeNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid whole number.'**
  String get invalidWholeNumber;

  /// No description provided for @serviceLoadServicesError.
  ///
  /// In en, this message translates to:
  /// **'Could not load services'**
  String get serviceLoadServicesError;

  /// No description provided for @serviceLoadRequestsError.
  ///
  /// In en, this message translates to:
  /// **'Could not load requests'**
  String get serviceLoadRequestsError;

  /// No description provided for @serviceLoadRequestError.
  ///
  /// In en, this message translates to:
  /// **'Could not load this request'**
  String get serviceLoadRequestError;

  /// No description provided for @serviceLoadMessagesError.
  ///
  /// In en, this message translates to:
  /// **'Could not load request messages'**
  String get serviceLoadMessagesError;

  /// No description provided for @serviceNoServices.
  ///
  /// In en, this message translates to:
  /// **'No services are available'**
  String get serviceNoServices;

  /// No description provided for @serviceNoServicesBody.
  ///
  /// In en, this message translates to:
  /// **'New university services will appear here.'**
  String get serviceNoServicesBody;

  /// No description provided for @serviceNoRequests.
  ///
  /// In en, this message translates to:
  /// **'No requests yet'**
  String get serviceNoRequests;

  /// No description provided for @serviceNoRequestsBody.
  ///
  /// In en, this message translates to:
  /// **'Choose a service to submit your first request.'**
  String get serviceNoRequestsBody;

  /// No description provided for @serviceNoQueue.
  ///
  /// In en, this message translates to:
  /// **'The queue is clear'**
  String get serviceNoQueue;

  /// No description provided for @serviceNoQueueBody.
  ///
  /// In en, this message translates to:
  /// **'New requests for your department will appear here.'**
  String get serviceNoQueueBody;

  /// No description provided for @serviceNoAssigned.
  ///
  /// In en, this message translates to:
  /// **'No assigned requests'**
  String get serviceNoAssigned;

  /// No description provided for @serviceNoAssignedBody.
  ///
  /// In en, this message translates to:
  /// **'Claim a request from the available queue.'**
  String get serviceNoAssignedBody;

  /// No description provided for @serviceNoMessages.
  ///
  /// In en, this message translates to:
  /// **'No request messages yet'**
  String get serviceNoMessages;

  /// No description provided for @serviceNoMessagesBody.
  ///
  /// In en, this message translates to:
  /// **'Messages between the student and assigned staff appear here.'**
  String get serviceNoMessagesBody;

  /// No description provided for @serviceNoTimeline.
  ///
  /// In en, this message translates to:
  /// **'No timeline events are available.'**
  String get serviceNoTimeline;

  /// No description provided for @serviceNoDocuments.
  ///
  /// In en, this message translates to:
  /// **'No documents are attached.'**
  String get serviceNoDocuments;

  /// No description provided for @serviceNoRequestData.
  ///
  /// In en, this message translates to:
  /// **'No additional information was provided.'**
  String get serviceNoRequestData;

  /// No description provided for @serviceFieldHelp.
  ///
  /// In en, this message translates to:
  /// **'Provide the information requested by this service.'**
  String get serviceFieldHelp;

  /// No description provided for @serviceDocumentHelp.
  ///
  /// In en, this message translates to:
  /// **'Upload a file for each required document.'**
  String get serviceDocumentHelp;

  /// No description provided for @serviceReviewHelp.
  ///
  /// In en, this message translates to:
  /// **'Check the information before submitting. You cannot edit a request after submitting it.'**
  String get serviceReviewHelp;

  /// No description provided for @serviceCancellationTitle.
  ///
  /// In en, this message translates to:
  /// **'Cancel this request?'**
  String get serviceCancellationTitle;

  /// No description provided for @serviceCancellationBody.
  ///
  /// In en, this message translates to:
  /// **'You can only cancel before a staff member starts processing it.'**
  String get serviceCancellationBody;

  /// No description provided for @serviceCancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get serviceCancelRequest;

  /// No description provided for @serviceKeepRequest.
  ///
  /// In en, this message translates to:
  /// **'Keep request'**
  String get serviceKeepRequest;

  /// No description provided for @serviceUnsupportedRole.
  ///
  /// In en, this message translates to:
  /// **'Services are not available for this account role.'**
  String get serviceUnsupportedRole;

  /// No description provided for @serviceUnknownService.
  ///
  /// In en, this message translates to:
  /// **'Unknown service'**
  String get serviceUnknownService;

  /// No description provided for @serviceRequest.
  ///
  /// In en, this message translates to:
  /// **'Request'**
  String get serviceRequest;

  /// No description provided for @yes.
  ///
  /// In en, this message translates to:
  /// **'Yes'**
  String get yes;

  /// No description provided for @no.
  ///
  /// In en, this message translates to:
  /// **'No'**
  String get no;

  /// No description provided for @serviceDraft.
  ///
  /// In en, this message translates to:
  /// **'Draft'**
  String get serviceDraft;

  /// No description provided for @serviceInReview.
  ///
  /// In en, this message translates to:
  /// **'In review'**
  String get serviceInReview;

  /// No description provided for @serviceNeedsInfo.
  ///
  /// In en, this message translates to:
  /// **'Needs information'**
  String get serviceNeedsInfo;

  /// No description provided for @serviceApproved.
  ///
  /// In en, this message translates to:
  /// **'Approved'**
  String get serviceApproved;

  /// No description provided for @serviceRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get serviceRejected;

  /// No description provided for @serviceReadyForPickup.
  ///
  /// In en, this message translates to:
  /// **'Ready for pickup'**
  String get serviceReadyForPickup;

  /// No description provided for @serviceDeliveredDigitally.
  ///
  /// In en, this message translates to:
  /// **'Delivered digitally'**
  String get serviceDeliveredDigitally;

  /// No description provided for @serviceCompleted.
  ///
  /// In en, this message translates to:
  /// **'Completed'**
  String get serviceCompleted;

  /// No description provided for @serviceCancelled.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get serviceCancelled;

  /// No description provided for @serviceUnknownStatus.
  ///
  /// In en, this message translates to:
  /// **'Unknown status'**
  String get serviceUnknownStatus;

  /// No description provided for @serviceEventClaimed.
  ///
  /// In en, this message translates to:
  /// **'Request claimed by staff'**
  String get serviceEventClaimed;

  /// No description provided for @serviceEventResultUploaded.
  ///
  /// In en, this message translates to:
  /// **'Result document attached'**
  String get serviceEventResultUploaded;

  /// No description provided for @serviceEventStatusChanged.
  ///
  /// In en, this message translates to:
  /// **'Status changed: {status}'**
  String serviceEventStatusChanged(String status);

  /// No description provided for @serviceUnknownEvent.
  ///
  /// In en, this message translates to:
  /// **'Request updated'**
  String get serviceUnknownEvent;

  /// No description provided for @serviceRequestMissing.
  ///
  /// In en, this message translates to:
  /// **'This service request is no longer available.'**
  String get serviceRequestMissing;

  /// No description provided for @serviceTypeMissing.
  ///
  /// In en, this message translates to:
  /// **'This service is no longer available.'**
  String get serviceTypeMissing;

  /// No description provided for @serviceRequirementsMissing.
  ///
  /// In en, this message translates to:
  /// **'Fill in all required fields and upload the required documents.'**
  String get serviceRequirementsMissing;

  /// No description provided for @serviceDocumentUnavailable.
  ///
  /// In en, this message translates to:
  /// **'A document or attachment is unavailable. Select the file again.'**
  String get serviceDocumentUnavailable;

  /// No description provided for @serviceAlreadyAssigned.
  ///
  /// In en, this message translates to:
  /// **'Another staff member has already claimed this request.'**
  String get serviceAlreadyAssigned;

  /// No description provided for @serviceInvalidTransition.
  ///
  /// In en, this message translates to:
  /// **'That status change is no longer available. Refresh the request and try again.'**
  String get serviceInvalidTransition;

  /// No description provided for @serviceCannotCancel.
  ///
  /// In en, this message translates to:
  /// **'Processing has started. You can no longer cancel this request.'**
  String get serviceCannotCancel;

  /// No description provided for @chooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a file'**
  String get chooseFile;

  /// No description provided for @replace.
  ///
  /// In en, this message translates to:
  /// **'Replace'**
  String get replace;

  /// No description provided for @upload.
  ///
  /// In en, this message translates to:
  /// **'Upload'**
  String get upload;

  /// No description provided for @pdfDocuments.
  ///
  /// In en, this message translates to:
  /// **'PDF documents'**
  String get pdfDocuments;

  /// No description provided for @send.
  ///
  /// In en, this message translates to:
  /// **'Send'**
  String get send;

  /// No description provided for @degreeBachelor.
  ///
  /// In en, this message translates to:
  /// **'Bachelor’s'**
  String get degreeBachelor;

  /// No description provided for @degreeMaster.
  ///
  /// In en, this message translates to:
  /// **'Master’s'**
  String get degreeMaster;

  /// No description provided for @degreeDoctorate.
  ///
  /// In en, this message translates to:
  /// **'Doctorate'**
  String get degreeDoctorate;

  /// No description provided for @degreeOther.
  ///
  /// In en, this message translates to:
  /// **'Other'**
  String get degreeOther;

  /// No description provided for @communityStudentGroup.
  ///
  /// In en, this message translates to:
  /// **'Student group'**
  String get communityStudentGroup;

  /// No description provided for @communityCreateStudentGroup.
  ///
  /// In en, this message translates to:
  /// **'Create student group'**
  String get communityCreateStudentGroup;

  /// No description provided for @communityGroupsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Student groups are unavailable'**
  String get communityGroupsUnavailable;

  /// No description provided for @communityGroupsUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Only students can create student groups.'**
  String get communityGroupsUnavailableBody;

  /// No description provided for @communityChannelsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Channel creation is unavailable'**
  String get communityChannelsUnavailable;

  /// No description provided for @communityChannelsUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Only students and professors can create channels.'**
  String get communityChannelsUnavailableBody;

  /// No description provided for @communityUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Communities are unavailable'**
  String get communityUnavailable;

  /// No description provided for @communityUnavailableBody.
  ///
  /// In en, this message translates to:
  /// **'Only active students and professors can use communities.'**
  String get communityUnavailableBody;

  /// No description provided for @communityCreate.
  ///
  /// In en, this message translates to:
  /// **'Create community'**
  String get communityCreate;

  /// No description provided for @name.
  ///
  /// In en, this message translates to:
  /// **'Name'**
  String get name;

  /// No description provided for @enterName.
  ///
  /// In en, this message translates to:
  /// **'Enter a name.'**
  String get enterName;

  /// No description provided for @descriptionOptional.
  ///
  /// In en, this message translates to:
  /// **'Description (optional)'**
  String get descriptionOptional;

  /// No description provided for @visibility.
  ///
  /// In en, this message translates to:
  /// **'Visibility'**
  String get visibility;

  /// No description provided for @publicVisibility.
  ///
  /// In en, this message translates to:
  /// **'Public'**
  String get publicVisibility;

  /// No description provided for @privateVisibility.
  ///
  /// In en, this message translates to:
  /// **'Private'**
  String get privateVisibility;

  /// No description provided for @handleOptional.
  ///
  /// In en, this message translates to:
  /// **'Username (optional)'**
  String get handleOptional;

  /// No description provided for @communityHandleRequired.
  ///
  /// In en, this message translates to:
  /// **'Public communities need a username.'**
  String get communityHandleRequired;

  /// No description provided for @communityProfessorChannel.
  ///
  /// In en, this message translates to:
  /// **'Professor channel'**
  String get communityProfessorChannel;

  /// No description provided for @communityProfessorChannelHelp.
  ///
  /// In en, this message translates to:
  /// **'This channel will appear under Professor channels.'**
  String get communityProfessorChannelHelp;

  /// No description provided for @communityJoin.
  ///
  /// In en, this message translates to:
  /// **'Join'**
  String get communityJoin;

  /// No description provided for @communityJoinWithInvite.
  ///
  /// In en, this message translates to:
  /// **'Join with an invite'**
  String get communityJoinWithInvite;

  /// No description provided for @communityInviteToken.
  ///
  /// In en, this message translates to:
  /// **'Invite token'**
  String get communityInviteToken;

  /// No description provided for @communityPasteInvite.
  ///
  /// In en, this message translates to:
  /// **'Paste an invite token'**
  String get communityPasteInvite;

  /// No description provided for @communitySearch.
  ///
  /// In en, this message translates to:
  /// **'Search names and usernames'**
  String get communitySearch;

  /// No description provided for @clearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get clearSearch;

  /// No description provided for @communityAllPublic.
  ///
  /// In en, this message translates to:
  /// **'All public'**
  String get communityAllPublic;

  /// No description provided for @communityProfessorChannels.
  ///
  /// In en, this message translates to:
  /// **'Professor channels'**
  String get communityProfessorChannels;

  /// No description provided for @communityLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load communities'**
  String get communityLoadError;

  /// No description provided for @communityNotFoundList.
  ///
  /// In en, this message translates to:
  /// **'No communities found'**
  String get communityNotFoundList;

  /// No description provided for @communityNoPublic.
  ///
  /// In en, this message translates to:
  /// **'There are no public communities in this category yet.'**
  String get communityNoPublic;

  /// No description provided for @communityNoMatches.
  ///
  /// In en, this message translates to:
  /// **'Try a different name or username.'**
  String get communityNoMatches;

  /// No description provided for @communityJoined.
  ///
  /// In en, this message translates to:
  /// **'You joined {name}.'**
  String communityJoined(String name);

  /// No description provided for @communityInfo.
  ///
  /// In en, this message translates to:
  /// **'Community info'**
  String get communityInfo;

  /// No description provided for @communityUnderReview.
  ///
  /// In en, this message translates to:
  /// **'Conversation under review'**
  String get communityUnderReview;

  /// No description provided for @communityUnderReviewBody.
  ///
  /// In en, this message translates to:
  /// **'Some actions may be limited while a report is reviewed.'**
  String get communityUnderReviewBody;

  /// No description provided for @about.
  ///
  /// In en, this message translates to:
  /// **'About'**
  String get about;

  /// No description provided for @members.
  ///
  /// In en, this message translates to:
  /// **'Members'**
  String get members;

  /// No description provided for @created.
  ///
  /// In en, this message translates to:
  /// **'Created'**
  String get created;

  /// No description provided for @manage.
  ///
  /// In en, this message translates to:
  /// **'Manage'**
  String get manage;

  /// No description provided for @communityDetailsAndSettings.
  ///
  /// In en, this message translates to:
  /// **'Details and settings'**
  String get communityDetailsAndSettings;

  /// No description provided for @communityInviteLinks.
  ///
  /// In en, this message translates to:
  /// **'Invite links'**
  String get communityInviteLinks;

  /// No description provided for @communityReport.
  ///
  /// In en, this message translates to:
  /// **'Report community'**
  String get communityReport;

  /// No description provided for @communityDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete community'**
  String get communityDelete;

  /// No description provided for @communityLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave community'**
  String get communityLeave;

  /// No description provided for @communityLeaveTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave {name}?'**
  String communityLeaveTitle(String name);

  /// No description provided for @communityLeaveBody.
  ///
  /// In en, this message translates to:
  /// **'You will need to join again to see new messages.'**
  String get communityLeaveBody;

  /// No description provided for @leave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get leave;

  /// No description provided for @communityDeleteTitle.
  ///
  /// In en, this message translates to:
  /// **'Delete {name}?'**
  String communityDeleteTitle(String name);

  /// No description provided for @communityDeleteBody.
  ///
  /// In en, this message translates to:
  /// **'This permanently deletes the community and its conversation.'**
  String get communityDeleteBody;

  /// No description provided for @communityLoadOneError.
  ///
  /// In en, this message translates to:
  /// **'Could not load this community'**
  String get communityLoadOneError;

  /// No description provided for @communityJoinAction.
  ///
  /// In en, this message translates to:
  /// **'Join community'**
  String get communityJoinAction;

  /// No description provided for @communityCannotJoin.
  ///
  /// In en, this message translates to:
  /// **'You cannot join this community'**
  String get communityCannotJoin;

  /// No description provided for @communityChatUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Conversation unavailable'**
  String get communityChatUnavailable;

  /// No description provided for @communityOpenChat.
  ///
  /// In en, this message translates to:
  /// **'Open conversation'**
  String get communityOpenChat;

  /// No description provided for @communityDetails.
  ///
  /// In en, this message translates to:
  /// **'Community details'**
  String get communityDetails;

  /// No description provided for @communitySaveDetails.
  ///
  /// In en, this message translates to:
  /// **'Save details'**
  String get communitySaveDetails;

  /// No description provided for @communityDetailsSaved.
  ///
  /// In en, this message translates to:
  /// **'Community details saved.'**
  String get communityDetailsSaved;

  /// No description provided for @communityConversationSettings.
  ///
  /// In en, this message translates to:
  /// **'Conversation settings'**
  String get communityConversationSettings;

  /// No description provided for @communitySlowMode.
  ///
  /// In en, this message translates to:
  /// **'Slow mode (seconds)'**
  String get communitySlowMode;

  /// No description provided for @communitySlowModeHelp.
  ///
  /// In en, this message translates to:
  /// **'Use 0 to turn slow mode off.'**
  String get communitySlowModeHelp;

  /// No description provided for @communitySlowModeInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 0 to 86,400 seconds.'**
  String get communitySlowModeInvalid;

  /// No description provided for @communityMembersCanPost.
  ///
  /// In en, this message translates to:
  /// **'Members can post'**
  String get communityMembersCanPost;

  /// No description provided for @communityMembersCanPostHelp.
  ///
  /// In en, this message translates to:
  /// **'Allow regular members to send messages.'**
  String get communityMembersCanPostHelp;

  /// No description provided for @communityMembersCanInvite.
  ///
  /// In en, this message translates to:
  /// **'Members can invite'**
  String get communityMembersCanInvite;

  /// No description provided for @communityMembersCanInviteHelp.
  ///
  /// In en, this message translates to:
  /// **'Allow members to share invite links.'**
  String get communityMembersCanInviteHelp;

  /// No description provided for @communityCommentsEnabled.
  ///
  /// In en, this message translates to:
  /// **'Comments enabled'**
  String get communityCommentsEnabled;

  /// No description provided for @communityCommentsEnabledHelp.
  ///
  /// In en, this message translates to:
  /// **'Allow discussion on channel posts.'**
  String get communityCommentsEnabledHelp;

  /// No description provided for @saveSettings.
  ///
  /// In en, this message translates to:
  /// **'Save settings'**
  String get saveSettings;

  /// No description provided for @communitySettingsSaved.
  ///
  /// In en, this message translates to:
  /// **'Community settings saved.'**
  String get communitySettingsSaved;

  /// No description provided for @communityAddMember.
  ///
  /// In en, this message translates to:
  /// **'Add member'**
  String get communityAddMember;

  /// No description provided for @communityLoadMembersError.
  ///
  /// In en, this message translates to:
  /// **'Could not load members'**
  String get communityLoadMembersError;

  /// No description provided for @communityNoMembers.
  ///
  /// In en, this message translates to:
  /// **'No members'**
  String get communityNoMembers;

  /// No description provided for @communityNoMembersBody.
  ///
  /// In en, this message translates to:
  /// **'No active members were found.'**
  String get communityNoMembersBody;

  /// No description provided for @communityManageMember.
  ///
  /// In en, this message translates to:
  /// **'Manage member'**
  String get communityManageMember;

  /// No description provided for @communityOwnerRole.
  ///
  /// In en, this message translates to:
  /// **'Owner'**
  String get communityOwnerRole;

  /// No description provided for @communityAdminRole.
  ///
  /// In en, this message translates to:
  /// **'Administrator'**
  String get communityAdminRole;

  /// No description provided for @communityMemberRole.
  ///
  /// In en, this message translates to:
  /// **'Member'**
  String get communityMemberRole;

  /// No description provided for @communitySubscriberRole.
  ///
  /// In en, this message translates to:
  /// **'Subscriber'**
  String get communitySubscriberRole;

  /// No description provided for @communityBannedRole.
  ///
  /// In en, this message translates to:
  /// **'Banned'**
  String get communityBannedRole;

  /// No description provided for @communityPromoteMember.
  ///
  /// In en, this message translates to:
  /// **'Promote to administrator'**
  String get communityPromoteMember;

  /// No description provided for @communityDemoteMember.
  ///
  /// In en, this message translates to:
  /// **'Remove administrator role'**
  String get communityDemoteMember;

  /// No description provided for @communityBanMember.
  ///
  /// In en, this message translates to:
  /// **'Ban member'**
  String get communityBanMember;

  /// No description provided for @ban.
  ///
  /// In en, this message translates to:
  /// **'Ban'**
  String get ban;

  /// No description provided for @communityRemoveMember.
  ///
  /// In en, this message translates to:
  /// **'Remove member'**
  String get communityRemoveMember;

  /// No description provided for @communityBanMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Ban {name}?'**
  String communityBanMemberTitle(String name);

  /// No description provided for @communityRemoveMemberTitle.
  ///
  /// In en, this message translates to:
  /// **'Remove {name}?'**
  String communityRemoveMemberTitle(String name);

  /// No description provided for @communityBanMemberBody.
  ///
  /// In en, this message translates to:
  /// **'They will be removed and will not be able to rejoin.'**
  String get communityBanMemberBody;

  /// No description provided for @communityRemoveMemberBody.
  ///
  /// In en, this message translates to:
  /// **'They will be removed from this community.'**
  String get communityRemoveMemberBody;

  /// No description provided for @communityMemberPromoted.
  ///
  /// In en, this message translates to:
  /// **'Member promoted to administrator.'**
  String get communityMemberPromoted;

  /// No description provided for @communityMemberDemoted.
  ///
  /// In en, this message translates to:
  /// **'Administrator role removed.'**
  String get communityMemberDemoted;

  /// No description provided for @communityMemberBanned.
  ///
  /// In en, this message translates to:
  /// **'Member banned.'**
  String get communityMemberBanned;

  /// No description provided for @communityMemberRemoved.
  ///
  /// In en, this message translates to:
  /// **'Member removed.'**
  String get communityMemberRemoved;

  /// No description provided for @communityMemberAdded.
  ///
  /// In en, this message translates to:
  /// **'{name} was added.'**
  String communityMemberAdded(String name);

  /// No description provided for @communityInviteCreated.
  ///
  /// In en, this message translates to:
  /// **'Invite link created'**
  String get communityInviteCreated;

  /// No description provided for @communityCopyInviteHelp.
  ///
  /// In en, this message translates to:
  /// **'Copy this token now. It will not be shown again.'**
  String get communityCopyInviteHelp;

  /// No description provided for @communityInviteCopied.
  ///
  /// In en, this message translates to:
  /// **'Invite token copied.'**
  String get communityInviteCopied;

  /// No description provided for @communityRevokeInvite.
  ///
  /// In en, this message translates to:
  /// **'Revoke invite'**
  String get communityRevokeInvite;

  /// No description provided for @communityRevokeInviteTitle.
  ///
  /// In en, this message translates to:
  /// **'Revoke this invite?'**
  String get communityRevokeInviteTitle;

  /// No description provided for @communityRevokeInviteBody.
  ///
  /// In en, this message translates to:
  /// **'This invite will stop working immediately.'**
  String get communityRevokeInviteBody;

  /// No description provided for @communityInviteRevoked.
  ///
  /// In en, this message translates to:
  /// **'Invite revoked.'**
  String get communityInviteRevoked;

  /// No description provided for @communityCreateInvite.
  ///
  /// In en, this message translates to:
  /// **'Create invite link'**
  String get communityCreateInvite;

  /// No description provided for @communityLoadInvitesError.
  ///
  /// In en, this message translates to:
  /// **'Could not load invites'**
  String get communityLoadInvitesError;

  /// No description provided for @communityNoInvites.
  ///
  /// In en, this message translates to:
  /// **'No invite links'**
  String get communityNoInvites;

  /// No description provided for @communityNoInvitesBody.
  ///
  /// In en, this message translates to:
  /// **'Create an invite for this community.'**
  String get communityNoInvitesBody;

  /// No description provided for @communityActiveInvite.
  ///
  /// In en, this message translates to:
  /// **'Active invite'**
  String get communityActiveInvite;

  /// No description provided for @communityRevokedInvite.
  ///
  /// In en, this message translates to:
  /// **'Revoked invite'**
  String get communityRevokedInvite;

  /// No description provided for @communityExpiredInvite.
  ///
  /// In en, this message translates to:
  /// **'Expired invite'**
  String get communityExpiredInvite;

  /// No description provided for @communityUsedInvite.
  ///
  /// In en, this message translates to:
  /// **'Used invite'**
  String get communityUsedInvite;

  /// No description provided for @communityExpiresAfter.
  ///
  /// In en, this message translates to:
  /// **'Expires after'**
  String get communityExpiresAfter;

  /// No description provided for @communityExpiryOneDay.
  ///
  /// In en, this message translates to:
  /// **'24 hours'**
  String get communityExpiryOneDay;

  /// No description provided for @communityExpiryOneWeek.
  ///
  /// In en, this message translates to:
  /// **'7 days'**
  String get communityExpiryOneWeek;

  /// No description provided for @communityExpiryThirtyDays.
  ///
  /// In en, this message translates to:
  /// **'30 days'**
  String get communityExpiryThirtyDays;

  /// No description provided for @communityNeverExpires.
  ///
  /// In en, this message translates to:
  /// **'No expiry'**
  String get communityNeverExpires;

  /// No description provided for @communityMaxUses.
  ///
  /// In en, this message translates to:
  /// **'Maximum uses (optional)'**
  String get communityMaxUses;

  /// No description provided for @communityMaxUsesInvalid.
  ///
  /// In en, this message translates to:
  /// **'Enter a number from 1 to 10,000.'**
  String get communityMaxUsesInvalid;

  /// No description provided for @communityInviteUses.
  ///
  /// In en, this message translates to:
  /// **'{uses, plural, one{{uses} use} other{{uses} uses}}'**
  String communityInviteUses(int uses);

  /// No description provided for @communityInviteUsesOf.
  ///
  /// In en, this message translates to:
  /// **'{uses} of {maxUses} uses'**
  String communityInviteUsesOf(int uses, int maxUses);

  /// No description provided for @communityInviteExpires.
  ///
  /// In en, this message translates to:
  /// **'Expires {date}'**
  String communityInviteExpires(String date);

  /// No description provided for @communityInvalidHandle.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid username.'**
  String get communityInvalidHandle;

  /// No description provided for @communityHandleTaken.
  ///
  /// In en, this message translates to:
  /// **'This username is already in use.'**
  String get communityHandleTaken;

  /// No description provided for @communityInvalidGroupMember.
  ///
  /// In en, this message translates to:
  /// **'Only students can join student groups.'**
  String get communityInvalidGroupMember;

  /// No description provided for @communityRejoinDenied.
  ///
  /// In en, this message translates to:
  /// **'This account cannot rejoin the community.'**
  String get communityRejoinDenied;

  /// No description provided for @communityMissing.
  ///
  /// In en, this message translates to:
  /// **'This community is no longer available.'**
  String get communityMissing;

  /// No description provided for @communityInviteInvalid.
  ///
  /// In en, this message translates to:
  /// **'This invite is invalid or has expired.'**
  String get communityInviteInvalid;

  /// No description provided for @communityUserMissing.
  ///
  /// In en, this message translates to:
  /// **'No user was found with that username.'**
  String get communityUserMissing;

  /// No description provided for @communityAlreadyMember.
  ///
  /// In en, this message translates to:
  /// **'This user is already a member.'**
  String get communityAlreadyMember;

  /// No description provided for @communityOwnerCannotLeave.
  ///
  /// In en, this message translates to:
  /// **'Transfer ownership or delete the community before leaving.'**
  String get communityOwnerCannotLeave;

  /// No description provided for @communityMemberMissing.
  ///
  /// In en, this message translates to:
  /// **'This person is no longer a member.'**
  String get communityMemberMissing;

  /// No description provided for @communityInvalidMemberRole.
  ///
  /// In en, this message translates to:
  /// **'That role is not available for this community.'**
  String get communityInvalidMemberRole;

  /// No description provided for @communityDmUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This action is unavailable in direct messages.'**
  String get communityDmUnavailable;

  /// No description provided for @communityOfficialDescription.
  ///
  /// In en, this message translates to:
  /// **'Official channel for {name}'**
  String communityOfficialDescription(String name);

  /// No description provided for @mediaInvalidSize.
  ///
  /// In en, this message translates to:
  /// **'Choose a non-empty file of 25 MB or less.'**
  String get mediaInvalidSize;

  /// No description provided for @mediaUnsupportedType.
  ///
  /// In en, this message translates to:
  /// **'Choose a supported file type.'**
  String get mediaUnsupportedType;

  /// No description provided for @mediaInvalidContent.
  ///
  /// In en, this message translates to:
  /// **'The file does not match its format. Choose another file.'**
  String get mediaInvalidContent;

  /// No description provided for @chatDemoStudy.
  ///
  /// In en, this message translates to:
  /// **'Study Group · Algorithms'**
  String get chatDemoStudy;

  /// No description provided for @chatDemoProfessor.
  ///
  /// In en, this message translates to:
  /// **'Professor Rahimi · Data Structures'**
  String get chatDemoProfessor;

  /// No description provided for @chatDemoSara.
  ///
  /// In en, this message translates to:
  /// **'Sara Ahmadi'**
  String get chatDemoSara;

  /// No description provided for @chatDemoStudyOne.
  ///
  /// In en, this message translates to:
  /// **'Does anyone want to review dynamic programming today?'**
  String get chatDemoStudyOne;

  /// No description provided for @chatDemoStudyTwo.
  ///
  /// In en, this message translates to:
  /// **'Yes, after the 2 PM lecture works for me.'**
  String get chatDemoStudyTwo;

  /// No description provided for @chatDemoStudyThree.
  ///
  /// In en, this message translates to:
  /// **'I uploaded the practice set.'**
  String get chatDemoStudyThree;

  /// No description provided for @chatDemoProfessorOne.
  ///
  /// In en, this message translates to:
  /// **'The week six slides are now available.'**
  String get chatDemoProfessorOne;

  /// No description provided for @chatDemoProfessorTwo.
  ///
  /// In en, this message translates to:
  /// **'Office hours moved to 14:30.'**
  String get chatDemoProfessorTwo;

  /// No description provided for @chatDemoSaraPreview.
  ///
  /// In en, this message translates to:
  /// **'See you at the library.'**
  String get chatDemoSaraPreview;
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
      <String>['en', 'fa'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'fa':
      return AppLocalizationsFa();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
