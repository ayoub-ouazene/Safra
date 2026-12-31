import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:intl/intl.dart' as intl;

import 'app_localizations_ar.dart';
import 'app_localizations_en.dart';
import 'app_localizations_fr.dart';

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
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[
    Locale('ar'),
    Locale('en'),
    Locale('fr'),
  ];

  /// No description provided for @liveAcquiring.
  ///
  /// In en, this message translates to:
  /// **'Finding a fresh location…'**
  String get liveAcquiring;

  /// No description provided for @livePending.
  ///
  /// In en, this message translates to:
  /// **'Waiting for a location'**
  String get livePending;

  /// No description provided for @liveMap.
  ///
  /// In en, this message translates to:
  /// **'Traveler map'**
  String get liveMap;

  /// No description provided for @liveMapHint.
  ///
  /// In en, this message translates to:
  /// **'See checked-in travelers who are sharing'**
  String get liveMapHint;

  /// No description provided for @liveOffer.
  ///
  /// In en, this message translates to:
  /// **'Offer location sharing'**
  String get liveOffer;

  /// No description provided for @liveOfferHint.
  ///
  /// In en, this message translates to:
  /// **'Optional for travelers. Only available after check-in and during the trip.'**
  String get liveOfferHint;

  /// No description provided for @liveConsent.
  ///
  /// In en, this message translates to:
  /// **'Allow location sharing with the agency'**
  String get liveConsent;

  /// No description provided for @liveConsentHint.
  ///
  /// In en, this message translates to:
  /// **'Optional. Start from your ticket after check-in during the trip. Only your phone shares, never your companions’ phones. Stop at any time.'**
  String get liveConsentHint;

  /// No description provided for @liveStart.
  ///
  /// In en, this message translates to:
  /// **'Share my location'**
  String get liveStart;

  /// No description provided for @liveExplain.
  ///
  /// In en, this message translates to:
  /// **'The agency can see your location even if you lock your phone or swipe Safra away. Stop here or from the notification. Sharing ends with the trip.'**
  String get liveExplain;

  /// No description provided for @liveActive.
  ///
  /// In en, this message translates to:
  /// **'Location sharing is on'**
  String get liveActive;

  /// No description provided for @liveNotification.
  ///
  /// In en, this message translates to:
  /// **'Sharing your location with the trip agency'**
  String get liveNotification;

  /// No description provided for @liveStop.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing'**
  String get liveStop;

  /// No description provided for @livePermission.
  ///
  /// In en, this message translates to:
  /// **'Allow location and notifications to share with a visible Stop button.'**
  String get livePermission;

  /// No description provided for @liveDisabled.
  ///
  /// In en, this message translates to:
  /// **'Turn on your phone’s location services.'**
  String get liveDisabled;

  /// No description provided for @liveSettings.
  ///
  /// In en, this message translates to:
  /// **'Settings'**
  String get liveSettings;

  /// No description provided for @liveBusy.
  ///
  /// In en, this message translates to:
  /// **'Stop sharing on your other trip first.'**
  String get liveBusy;

  /// No description provided for @liveError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t start sharing. Refresh your ticket and try again.'**
  String get liveError;

  /// No description provided for @liveSharing.
  ///
  /// In en, this message translates to:
  /// **'Sharing'**
  String get liveSharing;

  /// No description provided for @liveOff.
  ///
  /// In en, this message translates to:
  /// **'Not sharing'**
  String get liveOff;

  /// No description provided for @liveEmpty.
  ///
  /// In en, this message translates to:
  /// **'No one is sharing a recent location yet.'**
  String get liveEmpty;

  /// No description provided for @liveRosterError.
  ///
  /// In en, this message translates to:
  /// **'Couldn’t refresh locations. Check your connection.'**
  String get liveRosterError;

  /// No description provided for @liveUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The map requires an active trip and an active Pro plan.'**
  String get liveUnavailable;

  /// No description provided for @liveRecenter.
  ///
  /// In en, this message translates to:
  /// **'Show everyone'**
  String get liveRecenter;

  /// No description provided for @liveAsOf.
  ///
  /// In en, this message translates to:
  /// **'Last update'**
  String get liveAsOf;

  /// No description provided for @liveMeters.
  ///
  /// In en, this message translates to:
  /// **'m'**
  String get liveMeters;

  /// No description provided for @tripUseTemplate.
  ///
  /// In en, this message translates to:
  /// **'Use as template'**
  String get tripUseTemplate;

  /// No description provided for @tripTemplateError.
  ///
  /// In en, this message translates to:
  /// **'Could not create the draft.'**
  String get tripTemplateError;

  /// No description provided for @tripDatesPending.
  ///
  /// In en, this message translates to:
  /// **'Dates not set'**
  String get tripDatesPending;

  /// No description provided for @tripMapUseCenter.
  ///
  /// In en, this message translates to:
  /// **'Place pin at map center'**
  String get tripMapUseCenter;

  /// No description provided for @tripMapAdjusted.
  ///
  /// In en, this message translates to:
  /// **'Pin moved'**
  String get tripMapAdjusted;

  /// No description provided for @reviewsTitle.
  ///
  /// In en, this message translates to:
  /// **'Agency reviews'**
  String get reviewsTitle;

  /// No description provided for @reviewsEmpty.
  ///
  /// In en, this message translates to:
  /// **'No reviews yet'**
  String get reviewsEmpty;

  /// No description provided for @reviewAction.
  ///
  /// In en, this message translates to:
  /// **'Rate this agency'**
  String get reviewAction;

  /// No description provided for @reviewEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit your review'**
  String get reviewEdit;

  /// No description provided for @reviewComment.
  ///
  /// In en, this message translates to:
  /// **'Public comment (optional)'**
  String get reviewComment;

  /// No description provided for @reviewError.
  ///
  /// In en, this message translates to:
  /// **'Could not load reviews.'**
  String get reviewError;

  /// No description provided for @reviewSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save your review.'**
  String get reviewSaveError;

  /// No description provided for @reviewNext.
  ///
  /// In en, this message translates to:
  /// **'Next reviews'**
  String get reviewNext;

  /// No description provided for @reviewPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous reviews'**
  String get reviewPrevious;

  /// No description provided for @reviewSummary.
  ///
  /// In en, this message translates to:
  /// **'{average}/5 · Reviews: {count}'**
  String reviewSummary(String average, String count);

  /// No description provided for @reviewStars.
  ///
  /// In en, this message translates to:
  /// **'{count} out of 5 stars'**
  String reviewStars(String count);

  /// No description provided for @tripMapDeparture.
  ///
  /// In en, this message translates to:
  /// **'Precise departure location'**
  String get tripMapDeparture;

  /// No description provided for @tripMapDestination.
  ///
  /// In en, this message translates to:
  /// **'Precise destination location'**
  String get tripMapDestination;

  /// No description provided for @tripMapSelect.
  ///
  /// In en, this message translates to:
  /// **'Select pin on map'**
  String get tripMapSelect;

  /// No description provided for @tripMapEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit pin'**
  String get tripMapEdit;

  /// No description provided for @tripMapRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove pin'**
  String get tripMapRemove;

  /// No description provided for @tripMapConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm pin'**
  String get tripMapConfirm;

  /// No description provided for @tripMapView.
  ///
  /// In en, this message translates to:
  /// **'View on map'**
  String get tripMapView;

  /// No description provided for @tripMapDirections.
  ///
  /// In en, this message translates to:
  /// **'Get directions'**
  String get tripMapDirections;

  /// No description provided for @tripMapProvided.
  ///
  /// In en, this message translates to:
  /// **'Precise location provided'**
  String get tripMapProvided;

  /// No description provided for @tripMapNoPin.
  ///
  /// In en, this message translates to:
  /// **'No pin'**
  String get tripMapNoPin;

  /// No description provided for @tripMapLoading.
  ///
  /// In en, this message translates to:
  /// **'Loading map…'**
  String get tripMapLoading;

  /// No description provided for @tripMapUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Map tiles are unavailable. Your saved location is preserved.'**
  String get tripMapUnavailable;

  /// No description provided for @tripMapTapHint.
  ///
  /// In en, this message translates to:
  /// **'Tap the map to place or move the pin.'**
  String get tripMapTapHint;

  /// No description provided for @tripMapLaunchFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the link.'**
  String get tripMapLaunchFailed;

  /// No description provided for @checkinOfflineAvailable.
  ///
  /// In en, this message translates to:
  /// **'Offline check-in available'**
  String get checkinOfflineAvailable;

  /// No description provided for @checkinOfflineNotPrepared.
  ///
  /// In en, this message translates to:
  /// **'Not prepared for offline check-in'**
  String get checkinOfflineNotPrepared;

  /// No description provided for @checkinOfflineExpired.
  ///
  /// In en, this message translates to:
  /// **'The saved roster is no longer usable. Reconnect to refresh it.'**
  String get checkinOfflineExpired;

  /// No description provided for @checkinOfflineRefreshed.
  ///
  /// In en, this message translates to:
  /// **'Roster refreshed {date}'**
  String checkinOfflineRefreshed(String date);

  /// No description provided for @checkinOfflinePrepare.
  ///
  /// In en, this message translates to:
  /// **'Prepare offline check-in'**
  String get checkinOfflinePrepare;

  /// No description provided for @checkinOfflineRefresh.
  ///
  /// In en, this message translates to:
  /// **'Refresh offline roster'**
  String get checkinOfflineRefresh;

  /// No description provided for @checkinOfflineRosterCount.
  ///
  /// In en, this message translates to:
  /// **'Server-confirmed when saved: {count} of {total}'**
  String checkinOfflineRosterCount(int count, int total);

  /// No description provided for @checkinOfflineRecorded.
  ///
  /// In en, this message translates to:
  /// **'Recorded on this device · pending sync'**
  String get checkinOfflineRecorded;

  /// No description provided for @checkinOfflineDuplicate.
  ///
  /// In en, this message translates to:
  /// **'Already checked in according to this device'**
  String get checkinOfflineDuplicate;

  /// No description provided for @checkinOfflineUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Connect to use live check-in or refresh the offline roster.'**
  String get checkinOfflineUnavailable;

  /// No description provided for @checkinSyncNow.
  ///
  /// In en, this message translates to:
  /// **'Sync check-ins'**
  String get checkinSyncNow;

  /// No description provided for @checkinSyncPending.
  ///
  /// In en, this message translates to:
  /// **'Pending synchronization: {count}'**
  String checkinSyncPending(int count);

  /// No description provided for @checkinSyncCompleted.
  ///
  /// In en, this message translates to:
  /// **'Successfully synchronized: {count}'**
  String checkinSyncCompleted(int count);

  /// No description provided for @checkinSyncConflicts.
  ///
  /// In en, this message translates to:
  /// **'Synchronization conflicts: {count}'**
  String checkinSyncConflicts(int count);

  /// No description provided for @checkinSyncRetry.
  ///
  /// In en, this message translates to:
  /// **'Synchronization could not finish. Pending check-ins are saved.'**
  String get checkinSyncRetry;

  /// No description provided for @checkinSyncTripUnavailable.
  ///
  /// In en, this message translates to:
  /// **'The trip is no longer available to this account.'**
  String get checkinSyncTripUnavailable;

  /// No description provided for @checkinSyncAttendanceChanged.
  ///
  /// In en, this message translates to:
  /// **'Attendance was reversed on the server after this roster was saved.'**
  String get checkinSyncAttendanceChanged;

  /// No description provided for @checkinLocalStorageError.
  ///
  /// In en, this message translates to:
  /// **'Could not access offline check-in data on this device.'**
  String get checkinLocalStorageError;

  /// No description provided for @publishedCoverCurrent.
  ///
  /// In en, this message translates to:
  /// **'Current cover picture'**
  String get publishedCoverCurrent;

  /// No description provided for @publishedCoverPreview.
  ///
  /// In en, this message translates to:
  /// **'Replacement cover preview'**
  String get publishedCoverPreview;

  /// No description provided for @publishedCoverChoose.
  ///
  /// In en, this message translates to:
  /// **'Choose cover picture'**
  String get publishedCoverChoose;

  /// No description provided for @publishedCoverDiscard.
  ///
  /// In en, this message translates to:
  /// **'Discard replacement'**
  String get publishedCoverDiscard;

  /// No description provided for @publishedCoverUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading cover picture…'**
  String get publishedCoverUploading;

  /// No description provided for @publishedCoverInvalid.
  ///
  /// In en, this message translates to:
  /// **'Choose a valid JPEG, PNG or WebP image up to 10 MB.'**
  String get publishedCoverInvalid;

  /// No description provided for @publishedCoverReview.
  ///
  /// In en, this message translates to:
  /// **'Replace the published cover picture.'**
  String get publishedCoverReview;

  /// No description provided for @publishedCoverUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the cover picture. You can retry with the selected image.'**
  String get publishedCoverUploadFailed;

  /// No description provided for @publishedTripEdit.
  ///
  /// In en, this message translates to:
  /// **'Edit trip details'**
  String get publishedTripEdit;

  /// No description provided for @publishedTripEditHint.
  ///
  /// In en, this message translates to:
  /// **'Update this published trip. Prices, seats, reservations and the registration form stay as agreed. Dates and times use Algeria time (UTC+1).'**
  String get publishedTripEditHint;

  /// No description provided for @publishedTripDescription.
  ///
  /// In en, this message translates to:
  /// **'Trip description'**
  String get publishedTripDescription;

  /// No description provided for @publishedTripDeparture.
  ///
  /// In en, this message translates to:
  /// **'Departure date and time'**
  String get publishedTripDeparture;

  /// No description provided for @publishedTripReturn.
  ///
  /// In en, this message translates to:
  /// **'Return date and time'**
  String get publishedTripReturn;

  /// No description provided for @publishedTripDepartureWilaya.
  ///
  /// In en, this message translates to:
  /// **'Departure wilaya'**
  String get publishedTripDepartureWilaya;

  /// No description provided for @publishedTripDepartureCity.
  ///
  /// In en, this message translates to:
  /// **'Departure city'**
  String get publishedTripDepartureCity;

  /// No description provided for @publishedTripMeetingPoint.
  ///
  /// In en, this message translates to:
  /// **'Departure meeting point'**
  String get publishedTripMeetingPoint;

  /// No description provided for @publishedTripDestinationWilaya.
  ///
  /// In en, this message translates to:
  /// **'Destination wilaya'**
  String get publishedTripDestinationWilaya;

  /// No description provided for @publishedTripDestinationCity.
  ///
  /// In en, this message translates to:
  /// **'Destination city'**
  String get publishedTripDestinationCity;

  /// No description provided for @publishedTripDestinationLocation.
  ///
  /// In en, this message translates to:
  /// **'Destination location'**
  String get publishedTripDestinationLocation;

  /// No description provided for @publishedTripReview.
  ///
  /// In en, this message translates to:
  /// **'Review changes'**
  String get publishedTripReview;

  /// No description provided for @publishedTripNotify.
  ///
  /// In en, this message translates to:
  /// **'Safra will notify affected travelers about these changes.'**
  String get publishedTripNotify;

  /// No description provided for @publishedTripPrevious.
  ///
  /// In en, this message translates to:
  /// **'Before: {value}'**
  String publishedTripPrevious(String value);

  /// No description provided for @publishedTripUpdatedValue.
  ///
  /// In en, this message translates to:
  /// **'After: {value}'**
  String publishedTripUpdatedValue(String value);

  /// No description provided for @publishedTripNoChanges.
  ///
  /// In en, this message translates to:
  /// **'There are no changes to save.'**
  String get publishedTripNoChanges;

  /// No description provided for @publishedTripRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a value.'**
  String get publishedTripRequired;

  /// No description provided for @publishedTripDateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Choose a future departure and a return at or after departure.'**
  String get publishedTripDateInvalid;

  /// No description provided for @publishedTripTooLong.
  ///
  /// In en, this message translates to:
  /// **'An expedition can last up to 365 calendar days.'**
  String get publishedTripTooLong;

  /// No description provided for @publishedTripOffline.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to edit this trip.'**
  String get publishedTripOffline;

  /// No description provided for @publishedTripConflict.
  ///
  /// In en, this message translates to:
  /// **'This trip changed while you were editing. Reload it to review the latest details.'**
  String get publishedTripConflict;

  /// No description provided for @publishedTripReload.
  ///
  /// In en, this message translates to:
  /// **'Reload trip'**
  String get publishedTripReload;

  /// No description provided for @publishedTripIneligible.
  ///
  /// In en, this message translates to:
  /// **'You can only edit an upcoming published trip.'**
  String get publishedTripIneligible;

  /// No description provided for @publishedTripOperationsLocked.
  ///
  /// In en, this message translates to:
  /// **'Dates, times and locations are locked once check-in starts.'**
  String get publishedTripOperationsLocked;

  /// No description provided for @publishedTripLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the published trip. Try again when connected.'**
  String get publishedTripLoadFailed;

  /// No description provided for @publishedTripSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save the trip update. Try again.'**
  String get publishedTripSaveFailed;

  /// No description provided for @publishedTripSaved.
  ///
  /// In en, this message translates to:
  /// **'Trip details updated.'**
  String get publishedTripSaved;

  /// No description provided for @publishedTripNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip updated'**
  String get publishedTripNotificationTitle;

  /// No description provided for @publishedTripNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'{trip} was updated. Changes: {fields}. Open to review the latest details.'**
  String publishedTripNotificationBody(String trip, String fields);

  /// No description provided for @publishedTripNotificationGeneric.
  ///
  /// In en, this message translates to:
  /// **'Open to review the latest details for {trip}.'**
  String publishedTripNotificationGeneric(String trip);

  /// No description provided for @calendarAdd.
  ///
  /// In en, this message translates to:
  /// **'Add to Google Calendar'**
  String get calendarAdd;

  /// No description provided for @calendarConnect.
  ///
  /// In en, this message translates to:
  /// **'Connect to Safra to verify your reservation before opening Google Calendar.'**
  String get calendarConnect;

  /// No description provided for @calendarVerifyFailed.
  ///
  /// In en, this message translates to:
  /// **'Safra couldn’t verify this reservation. Try again.'**
  String get calendarVerifyFailed;

  /// No description provided for @calendarNoLongerConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Only confirmed reservations can be added to Google Calendar.'**
  String get calendarNoLongerConfirmed;

  /// No description provided for @calendarInvalidTrip.
  ///
  /// In en, this message translates to:
  /// **'This trip needs a valid departure and return time for Google Calendar.'**
  String get calendarInvalidTrip;

  /// No description provided for @calendarLaunchFailed.
  ///
  /// In en, this message translates to:
  /// **'Google Calendar couldn’t be opened. Check that a browser is available and try again.'**
  String get calendarLaunchFailed;

  /// No description provided for @calendarTripDetails.
  ///
  /// In en, this message translates to:
  /// **'Latest trip details on Safra\n{url}'**
  String calendarTripDetails(String url);

  /// No description provided for @profilePhotoAdd.
  ///
  /// In en, this message translates to:
  /// **'Add photo'**
  String get profilePhotoAdd;

  /// No description provided for @profilePhotoChange.
  ///
  /// In en, this message translates to:
  /// **'Change photo'**
  String get profilePhotoChange;

  /// No description provided for @profilePhotoCamera.
  ///
  /// In en, this message translates to:
  /// **'Take a photo'**
  String get profilePhotoCamera;

  /// No description provided for @profilePhotoGallery.
  ///
  /// In en, this message translates to:
  /// **'Choose from gallery'**
  String get profilePhotoGallery;

  /// No description provided for @profilePhotoRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove uploaded photo'**
  String get profilePhotoRemove;

  /// No description provided for @profilePhotoUse.
  ///
  /// In en, this message translates to:
  /// **'Use this photo'**
  String get profilePhotoUse;

  /// No description provided for @profilePhotoPreview.
  ///
  /// In en, this message translates to:
  /// **'Profile photo preview'**
  String get profilePhotoPreview;

  /// No description provided for @profilePhotoSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving photo…'**
  String get profilePhotoSaving;

  /// No description provided for @profilePhotoSaved.
  ///
  /// In en, this message translates to:
  /// **'Profile photo updated'**
  String get profilePhotoSaved;

  /// No description provided for @profilePhotoRemoved.
  ///
  /// In en, this message translates to:
  /// **'Profile photo removed'**
  String get profilePhotoRemoved;

  /// No description provided for @profilePhotoError.
  ///
  /// In en, this message translates to:
  /// **'Could not update your photo. Check your connection and try again.'**
  String get profilePhotoError;

  /// No description provided for @profilePhotoInvalid.
  ///
  /// In en, this message translates to:
  /// **'This photo could not be opened. Choose another image.'**
  String get profilePhotoInvalid;

  /// No description provided for @profilePhotoPermission.
  ///
  /// In en, this message translates to:
  /// **'Camera or gallery access is unavailable. Check Safra’s permissions in device settings.'**
  String get profilePhotoPermission;

  /// No description provided for @profilePhotoTooLarge.
  ///
  /// In en, this message translates to:
  /// **'This photo is too large. Choose another image.'**
  String get profilePhotoTooLarge;

  /// No description provided for @registrationDefaultQuestions.
  ///
  /// In en, this message translates to:
  /// **'Default Questions'**
  String get registrationDefaultQuestions;

  /// No description provided for @registrationDefaultQuestionsHelp.
  ///
  /// In en, this message translates to:
  /// **'Safra automatically includes these read-only questions. You don’t need to add them again.'**
  String get registrationDefaultQuestionsHelp;

  /// No description provided for @registrationPrimaryName.
  ///
  /// In en, this message translates to:
  /// **'Primary participant full name'**
  String get registrationPrimaryName;

  /// No description provided for @registrationPrimaryPhone.
  ///
  /// In en, this message translates to:
  /// **'Primary participant phone number'**
  String get registrationPrimaryPhone;

  /// No description provided for @registrationCompanionName.
  ///
  /// In en, this message translates to:
  /// **'Companion full name'**
  String get registrationCompanionName;

  /// No description provided for @registrationCompanionRequired.
  ///
  /// In en, this message translates to:
  /// **'Required for companions'**
  String get registrationCompanionRequired;

  /// No description provided for @registrationCustomQuestions.
  ///
  /// In en, this message translates to:
  /// **'Custom Questions'**
  String get registrationCustomQuestions;

  /// No description provided for @registrationCustomQuestionMinimum.
  ///
  /// In en, this message translates to:
  /// **'Add at least one custom question to save or publish the form.'**
  String get registrationCustomQuestionMinimum;

  /// No description provided for @registrationPreviewHelp.
  ///
  /// In en, this message translates to:
  /// **'Try the custom questions here. This preview doesn’t save answers or upload files.'**
  String get registrationPreviewHelp;

  /// No description provided for @registrationBookingQuestions.
  ///
  /// In en, this message translates to:
  /// **'Booking questions'**
  String get registrationBookingQuestions;

  /// No description provided for @registrationPrimaryQuestions.
  ///
  /// In en, this message translates to:
  /// **'Primary participant questions'**
  String get registrationPrimaryQuestions;

  /// No description provided for @registrationCompanionPreview.
  ///
  /// In en, this message translates to:
  /// **'Companion step'**
  String get registrationCompanionPreview;

  /// No description provided for @registrationCompanionPreviewHelp.
  ///
  /// In en, this message translates to:
  /// **'These questions appear for each companion the traveler adds.'**
  String get registrationCompanionPreviewHelp;

  /// No description provided for @tripShareTitle.
  ///
  /// In en, this message translates to:
  /// **'Share trip'**
  String get tripShareTitle;

  /// No description provided for @tripShareDescription.
  ///
  /// In en, this message translates to:
  /// **'Invite travelers with a link to this trip'**
  String get tripShareDescription;

  /// No description provided for @tripShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not share this trip. Try again.'**
  String get tripShareFailed;

  /// No description provided for @reservationConflictActive.
  ///
  /// In en, this message translates to:
  /// **'You already have a reservation for this trip.'**
  String get reservationConflictActive;

  /// No description provided for @reservationConflictView.
  ///
  /// In en, this message translates to:
  /// **'View existing reservation'**
  String get reservationConflictView;

  /// No description provided for @reservationConflictKey.
  ///
  /// In en, this message translates to:
  /// **'This booking attempt belongs to a different trip. Your answers are still here. Return to trip details before starting a new request.'**
  String get reservationConflictKey;

  /// No description provided for @reservationConflictState.
  ///
  /// In en, this message translates to:
  /// **'Your reservation status changed while you were booking. Check your reservations or try again.'**
  String get reservationConflictState;

  /// No description provided for @recoveryForgotAction.
  ///
  /// In en, this message translates to:
  /// **'Forgot password?'**
  String get recoveryForgotAction;

  /// No description provided for @recoveryForgotTitle.
  ///
  /// In en, this message translates to:
  /// **'Forgot your password?'**
  String get recoveryForgotTitle;

  /// No description provided for @recoveryForgotInstructions.
  ///
  /// In en, this message translates to:
  /// **'Enter the email address you use for Safra.'**
  String get recoveryForgotInstructions;

  /// No description provided for @recoverySendLink.
  ///
  /// In en, this message translates to:
  /// **'Send reset link'**
  String get recoverySendLink;

  /// No description provided for @recoverySending.
  ///
  /// In en, this message translates to:
  /// **'Requesting a reset link…'**
  String get recoverySending;

  /// No description provided for @recoveryLinkRequested.
  ///
  /// In en, this message translates to:
  /// **'If your account is eligible, we’ll send you a password reset email. Check your inbox and spam folder.'**
  String get recoveryLinkRequested;

  /// No description provided for @recoveryResendIn.
  ///
  /// In en, this message translates to:
  /// **'Send another link in {seconds} s'**
  String recoveryResendIn(int seconds);

  /// No description provided for @recoveryBackToSignIn.
  ///
  /// In en, this message translates to:
  /// **'Back to sign in'**
  String get recoveryBackToSignIn;

  /// No description provided for @recoveryResetTitle.
  ///
  /// In en, this message translates to:
  /// **'Reset your password'**
  String get recoveryResetTitle;

  /// No description provided for @recoveryResetInstructions.
  ///
  /// In en, this message translates to:
  /// **'Choose a new password for your Safra account.'**
  String get recoveryResetInstructions;

  /// No description provided for @recoveryNewPassword.
  ///
  /// In en, this message translates to:
  /// **'New password'**
  String get recoveryNewPassword;

  /// No description provided for @recoveryConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm new password'**
  String get recoveryConfirmPassword;

  /// No description provided for @recoveryShowConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Show password confirmation'**
  String get recoveryShowConfirmation;

  /// No description provided for @recoveryHideConfirmation.
  ///
  /// In en, this message translates to:
  /// **'Hide password confirmation'**
  String get recoveryHideConfirmation;

  /// No description provided for @recoveryResetAction.
  ///
  /// In en, this message translates to:
  /// **'Reset password'**
  String get recoveryResetAction;

  /// No description provided for @recoveryResetting.
  ///
  /// In en, this message translates to:
  /// **'Resetting your password…'**
  String get recoveryResetting;

  /// No description provided for @recoveryInvalidLink.
  ///
  /// In en, this message translates to:
  /// **'This password reset link is invalid or has expired.'**
  String get recoveryInvalidLink;

  /// No description provided for @recoveryInvalidLinkInstructions.
  ///
  /// In en, this message translates to:
  /// **'Request a new link to continue.'**
  String get recoveryInvalidLinkInstructions;

  /// No description provided for @recoveryRequestNewLink.
  ///
  /// In en, this message translates to:
  /// **'Request a new link'**
  String get recoveryRequestNewLink;

  /// No description provided for @recoveryInvalidPassword.
  ///
  /// In en, this message translates to:
  /// **'Check your new password and try again.'**
  String get recoveryInvalidPassword;

  /// No description provided for @recoveryInvalidInput.
  ///
  /// In en, this message translates to:
  /// **'Check the information you entered and try again.'**
  String get recoveryInvalidInput;

  /// No description provided for @recoveryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Password recovery is temporarily unavailable. Try again later.'**
  String get recoveryUnavailable;

  /// No description provided for @recoveryNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Check your internet connection and try again.'**
  String get recoveryNetworkError;

  /// No description provided for @recoveryFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t complete your request. Try again.'**
  String get recoveryFailed;

  /// No description provided for @recoveryPasswordChanged.
  ///
  /// In en, this message translates to:
  /// **'Your password was reset. Sign in with your new password.'**
  String get recoveryPasswordChanged;

  /// No description provided for @expeditionArchived.
  ///
  /// In en, this message translates to:
  /// **'Archived'**
  String get expeditionArchived;

  /// No description provided for @expeditionTitle.
  ///
  /// In en, this message translates to:
  /// **'Expedition'**
  String get expeditionTitle;

  /// No description provided for @expeditionCheckInformation.
  ///
  /// In en, this message translates to:
  /// **'Check trip information'**
  String get expeditionCheckInformation;

  /// No description provided for @expeditionOneServicePerLine.
  ///
  /// In en, this message translates to:
  /// **'One service per line'**
  String get expeditionOneServicePerLine;

  /// No description provided for @expeditionPrepareTitle.
  ///
  /// In en, this message translates to:
  /// **'Prepare Expedition'**
  String get expeditionPrepareTitle;

  /// No description provided for @expeditionNewTitle.
  ///
  /// In en, this message translates to:
  /// **'New Expedition'**
  String get expeditionNewTitle;

  /// No description provided for @expeditionLogistics.
  ///
  /// In en, this message translates to:
  /// **'Trip Logistics & Inclusions'**
  String get expeditionLogistics;

  /// No description provided for @expeditionPreparationProgress.
  ///
  /// In en, this message translates to:
  /// **'Preparation progress'**
  String get expeditionPreparationProgress;

  /// No description provided for @expeditionPrepareOptions.
  ///
  /// In en, this message translates to:
  /// **'Prepare your expedition'**
  String get expeditionPrepareOptions;

  /// No description provided for @expeditionTripInformation.
  ///
  /// In en, this message translates to:
  /// **'Trip information'**
  String get expeditionTripInformation;

  /// No description provided for @expeditionCoverImage.
  ///
  /// In en, this message translates to:
  /// **'Cover image'**
  String get expeditionCoverImage;

  /// No description provided for @expeditionRegistrationForm.
  ///
  /// In en, this message translates to:
  /// **'Registration form'**
  String get expeditionRegistrationForm;

  /// No description provided for @expeditionComplete.
  ///
  /// In en, this message translates to:
  /// **'Complete'**
  String get expeditionComplete;

  /// No description provided for @expeditionAddCover.
  ///
  /// In en, this message translates to:
  /// **'Upload a public cover image'**
  String get expeditionAddCover;

  /// No description provided for @expeditionPublishForm.
  ///
  /// In en, this message translates to:
  /// **'Publish a registration form'**
  String get expeditionPublishForm;

  /// No description provided for @expeditionReviewed.
  ///
  /// In en, this message translates to:
  /// **'Reviewed'**
  String get expeditionReviewed;

  /// No description provided for @expeditionOptional.
  ///
  /// In en, this message translates to:
  /// **'Recommended, optional'**
  String get expeditionOptional;

  /// No description provided for @expeditionReadinessUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not check publication requirements. Try again.'**
  String get expeditionReadinessUnavailable;

  /// No description provided for @expeditionConnectToPublish.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to publish.'**
  String get expeditionConnectToPublish;

  /// No description provided for @expeditionChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking…'**
  String get expeditionChecking;

  /// No description provided for @expeditionStatusUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Status unavailable'**
  String get expeditionStatusUnavailable;

  /// No description provided for @expeditionPublishing.
  ///
  /// In en, this message translates to:
  /// **'Publishing…'**
  String get expeditionPublishing;

  /// No description provided for @expeditionSaveAndExit.
  ///
  /// In en, this message translates to:
  /// **'Save & exit'**
  String get expeditionSaveAndExit;

  /// No description provided for @expeditionParticipantManagement.
  ///
  /// In en, this message translates to:
  /// **'Participant management'**
  String get expeditionParticipantManagement;

  /// No description provided for @expeditionManagement.
  ///
  /// In en, this message translates to:
  /// **'Expedition management'**
  String get expeditionManagement;

  /// No description provided for @expeditionUpdateLogistics.
  ///
  /// In en, this message translates to:
  /// **'Review or modify expedition details'**
  String get expeditionUpdateLogistics;

  /// No description provided for @expeditionCoverImageTitle.
  ///
  /// In en, this message translates to:
  /// **'Cover Image'**
  String get expeditionCoverImageTitle;

  /// No description provided for @expeditionCoverImageDescription.
  ///
  /// In en, this message translates to:
  /// **'Upload or change your expedition image'**
  String get expeditionCoverImageDescription;

  /// No description provided for @expeditionViewLogistics.
  ///
  /// In en, this message translates to:
  /// **'View saved trip details'**
  String get expeditionViewLogistics;

  /// No description provided for @expeditionPublishFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not publish the expedition. Try again.'**
  String get expeditionPublishFailed;

  /// No description provided for @expeditionRequirementsChanged.
  ///
  /// In en, this message translates to:
  /// **'Check the cover image and published registration form, then try again.'**
  String get expeditionRequirementsChanged;

  /// No description provided for @expeditionOccupancyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Occupancy unavailable. Retry.'**
  String get expeditionOccupancyUnavailable;

  /// No description provided for @expeditionRoute.
  ///
  /// In en, this message translates to:
  /// **'{departure} to {destination}'**
  String expeditionRoute(String departure, String destination);

  /// No description provided for @expeditionDateRange.
  ///
  /// In en, this message translates to:
  /// **'{start} – {end} · {duration}'**
  String expeditionDateRange(String start, String end, String duration);

  /// No description provided for @expeditionCapacity.
  ///
  /// In en, this message translates to:
  /// **'Capacity {capacity}'**
  String expeditionCapacity(int capacity);

  /// No description provided for @expeditionConfirmedSeats.
  ///
  /// In en, this message translates to:
  /// **'{occupied} of {capacity} seats confirmed'**
  String expeditionConfirmedSeats(int occupied, int capacity);

  /// No description provided for @expeditionOccupancy.
  ///
  /// In en, this message translates to:
  /// **'Occupancy {percent}%'**
  String expeditionOccupancy(int percent);

  /// No description provided for @expeditionDraftPreview.
  ///
  /// In en, this message translates to:
  /// **'Unpublished expedition preview. Travelers cannot reserve a place yet.'**
  String get expeditionDraftPreview;

  /// No description provided for @expeditionListingPreview.
  ///
  /// In en, this message translates to:
  /// **'Agency preview of the public listing.'**
  String get expeditionListingPreview;

  /// No description provided for @expeditionReadOnlyLogistics.
  ///
  /// In en, this message translates to:
  /// **'Trip details are read-only after the draft stage.'**
  String get expeditionReadOnlyLogistics;

  /// No description provided for @expeditionManageCover.
  ///
  /// In en, this message translates to:
  /// **'Manage cover image'**
  String get expeditionManageCover;

  /// No description provided for @expeditionCoverUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not load the cover image. Try again.'**
  String get expeditionCoverUnavailable;

  /// No description provided for @expeditionUnsavedChanges.
  ///
  /// In en, this message translates to:
  /// **'Unsaved changes'**
  String get expeditionUnsavedChanges;

  /// No description provided for @expeditionUnsavedChangesBody.
  ///
  /// In en, this message translates to:
  /// **'Save your changes before leaving?'**
  String get expeditionUnsavedChangesBody;

  /// No description provided for @expeditionContinueEditing.
  ///
  /// In en, this message translates to:
  /// **'Continue editing'**
  String get expeditionContinueEditing;

  /// No description provided for @expeditionDiscardChanges.
  ///
  /// In en, this message translates to:
  /// **'Discard changes'**
  String get expeditionDiscardChanges;

  /// No description provided for @expeditionDraftSaved.
  ///
  /// In en, this message translates to:
  /// **'Draft saved'**
  String get expeditionDraftSaved;

  /// No description provided for @language.
  ///
  /// In en, this message translates to:
  /// **'Language'**
  String get language;

  /// No description provided for @useDeviceLanguage.
  ///
  /// In en, this message translates to:
  /// **'Device language'**
  String get useDeviceLanguage;

  /// No description provided for @english.
  ///
  /// In en, this message translates to:
  /// **'English'**
  String get english;

  /// No description provided for @french.
  ///
  /// In en, this message translates to:
  /// **'Français'**
  String get french;

  /// No description provided for @arabic.
  ///
  /// In en, this message translates to:
  /// **'العربية'**
  String get arabic;

  /// No description provided for @back.
  ///
  /// In en, this message translates to:
  /// **'Back'**
  String get back;

  /// No description provided for @explore.
  ///
  /// In en, this message translates to:
  /// **'Explore'**
  String get explore;

  /// No description provided for @bookings.
  ///
  /// In en, this message translates to:
  /// **'Bookings'**
  String get bookings;

  /// No description provided for @alerts.
  ///
  /// In en, this message translates to:
  /// **'Alerts'**
  String get alerts;

  /// No description provided for @profile.
  ///
  /// In en, this message translates to:
  /// **'Profile'**
  String get profile;

  /// No description provided for @home.
  ///
  /// In en, this message translates to:
  /// **'Home'**
  String get home;

  /// No description provided for @trips.
  ///
  /// In en, this message translates to:
  /// **'Trips'**
  String get trips;

  /// No description provided for @settings.
  ///
  /// In en, this message translates to:
  /// **'Device settings'**
  String get settings;

  /// No description provided for @uiThereIsNotEnoughCapacityForThis.
  ///
  /// In en, this message translates to:
  /// **' There is not enough capacity for this request.'**
  String get uiThereIsNotEnoughCapacityForThis;

  /// No description provided for @ui1Day.
  ///
  /// In en, this message translates to:
  /// **'1 day'**
  String get ui1Day;

  /// No description provided for @ui1Trip.
  ///
  /// In en, this message translates to:
  /// **'1 trip'**
  String get ui1Trip;

  /// No description provided for @uiA.
  ///
  /// In en, this message translates to:
  /// **'A'**
  String get uiA;

  /// No description provided for @uiActive.
  ///
  /// In en, this message translates to:
  /// **'active'**
  String get uiActive;

  /// No description provided for @uiActiveTrips.
  ///
  /// In en, this message translates to:
  /// **'Active Trips'**
  String get uiActiveTrips;

  /// No description provided for @uiActiveTrips2.
  ///
  /// In en, this message translates to:
  /// **'Active trips'**
  String get uiActiveTrips2;

  /// No description provided for @uiAddAtLeastOneQuestion.
  ///
  /// In en, this message translates to:
  /// **'Add at least one question.'**
  String get uiAddAtLeastOneQuestion;

  /// No description provided for @uiAddCompanion.
  ///
  /// In en, this message translates to:
  /// **'Add companion'**
  String get uiAddCompanion;

  /// No description provided for @uiAddQuestionField.
  ///
  /// In en, this message translates to:
  /// **'Add question field'**
  String get uiAddQuestionField;

  /// No description provided for @uiAddress.
  ///
  /// In en, this message translates to:
  /// **'Address'**
  String get uiAddress;

  /// No description provided for @uiAgencyName.
  ///
  /// In en, this message translates to:
  /// **'Agency name'**
  String get uiAgencyName;

  /// No description provided for @uiAgencyPortal.
  ///
  /// In en, this message translates to:
  /// **'Agency Portal'**
  String get uiAgencyPortal;

  /// No description provided for @uiAgencyProfile.
  ///
  /// In en, this message translates to:
  /// **'Agency profile'**
  String get uiAgencyProfile;

  /// No description provided for @uiAll.
  ///
  /// In en, this message translates to:
  /// **'all'**
  String get uiAll;

  /// No description provided for @uiAll2.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get uiAll2;

  /// No description provided for @uiAllMyReservations.
  ///
  /// In en, this message translates to:
  /// **'All my reservations'**
  String get uiAllMyReservations;

  /// No description provided for @uiAllowCompanions.
  ///
  /// In en, this message translates to:
  /// **'Allow companions'**
  String get uiAllowCompanions;

  /// No description provided for @uiAlreadyHaveAnAccountSignIn.
  ///
  /// In en, this message translates to:
  /// **'Already have an account? Sign in'**
  String get uiAlreadyHaveAnAccountSignIn;

  /// No description provided for @uiAnAgencySessionIsRequired.
  ///
  /// In en, this message translates to:
  /// **'An Agency session is required.'**
  String get uiAnAgencySessionIsRequired;

  /// No description provided for @uiAnnouncementPublished.
  ///
  /// In en, this message translates to:
  /// **'Announcement published'**
  String get uiAnnouncementPublished;

  /// No description provided for @uiAnnouncementTitle.
  ///
  /// In en, this message translates to:
  /// **'Announcement title'**
  String get uiAnnouncementTitle;

  /// No description provided for @uiAnnouncementsCouldNotBeLoadedCheckYour.
  ///
  /// In en, this message translates to:
  /// **'Announcements could not be loaded. Check your connection and confirmed reservation access.'**
  String get uiAnnouncementsCouldNotBeLoadedCheckYour;

  /// No description provided for @uiAny.
  ///
  /// In en, this message translates to:
  /// **'Any'**
  String get uiAny;

  /// No description provided for @uiAnyDestination.
  ///
  /// In en, this message translates to:
  /// **'Any destination'**
  String get uiAnyDestination;

  /// No description provided for @uiAnyWilaya.
  ///
  /// In en, this message translates to:
  /// **'Any wilaya'**
  String get uiAnyWilaya;

  /// No description provided for @uiAppliesTo.
  ///
  /// In en, this message translates to:
  /// **'Applies to'**
  String get uiAppliesTo;

  /// No description provided for @uiApplyFilters.
  ///
  /// In en, this message translates to:
  /// **'Apply filters'**
  String get uiApplyFilters;

  /// No description provided for @uiApprove.
  ///
  /// In en, this message translates to:
  /// **'Approve'**
  String get uiApprove;

  /// No description provided for @uiApproveCancellation.
  ///
  /// In en, this message translates to:
  /// **'Approve cancellation'**
  String get uiApproveCancellation;

  /// No description provided for @uiApproveCancellation2.
  ///
  /// In en, this message translates to:
  /// **'Approve cancellation?'**
  String get uiApproveCancellation2;

  /// No description provided for @uiApproved.
  ///
  /// In en, this message translates to:
  /// **'approved'**
  String get uiApproved;

  /// No description provided for @uiApproving.
  ///
  /// In en, this message translates to:
  /// **'Approving...'**
  String get uiApproving;

  /// No description provided for @uiApr.
  ///
  /// In en, this message translates to:
  /// **'Apr'**
  String get uiApr;

  /// No description provided for @uiAr.
  ///
  /// In en, this message translates to:
  /// **'ar'**
  String get uiAr;

  /// No description provided for @uiAtLeast12Characters.
  ///
  /// In en, this message translates to:
  /// **'At least 12 characters'**
  String get uiAtLeast12Characters;

  /// No description provided for @uiAtLeast6Characters.
  ///
  /// In en, this message translates to:
  /// **'At least 6 characters'**
  String get uiAtLeast6Characters;

  /// No description provided for @uiAttachAFile.
  ///
  /// In en, this message translates to:
  /// **'Attach a file'**
  String get uiAttachAFile;

  /// No description provided for @uiAug.
  ///
  /// In en, this message translates to:
  /// **'Aug'**
  String get uiAug;

  /// No description provided for @uiAvailable.
  ///
  /// In en, this message translates to:
  /// **'Available'**
  String get uiAvailable;

  /// No description provided for @uiAvailablePlaces.
  ///
  /// In en, this message translates to:
  /// **'Available places'**
  String get uiAvailablePlaces;

  /// No description provided for @uiBackToWelcome.
  ///
  /// In en, this message translates to:
  /// **'Back to welcome'**
  String get uiBackToWelcome;

  /// No description provided for @uiBody.
  ///
  /// In en, this message translates to:
  /// **'body'**
  String get uiBody;

  /// No description provided for @uiBooking.
  ///
  /// In en, this message translates to:
  /// **'Booking'**
  String get uiBooking;

  /// No description provided for @uiBooking2.
  ///
  /// In en, this message translates to:
  /// **'booking'**
  String get uiBooking2;

  /// No description provided for @uiBothStartAndEndDatesAreRequired.
  ///
  /// In en, this message translates to:
  /// **'Both start and end dates are required.'**
  String get uiBothStartAndEndDatesAreRequired;

  /// No description provided for @uiBroadcastAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Broadcast Announcement'**
  String get uiBroadcastAnnouncement;

  /// No description provided for @uiBroadcastTripAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Broadcast Trip Announcement'**
  String get uiBroadcastTripAnnouncement;

  /// No description provided for @uiBuildYourNextExpedition.
  ///
  /// In en, this message translates to:
  /// **'BUILD YOUR NEXT EXPEDITION'**
  String get uiBuildYourNextExpedition;

  /// No description provided for @uiCalculatedAutomaticallyIncludingBothDates.
  ///
  /// In en, this message translates to:
  /// **'Calculated automatically, including both dates.'**
  String get uiCalculatedAutomaticallyIncludingBothDates;

  /// No description provided for @uiCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get uiCancel;

  /// No description provided for @uiCancelRequest.
  ///
  /// In en, this message translates to:
  /// **'Cancel request'**
  String get uiCancelRequest;

  /// No description provided for @uiCancelTrip.
  ///
  /// In en, this message translates to:
  /// **'Cancel trip'**
  String get uiCancelTrip;

  /// No description provided for @uiCancelTrip2.
  ///
  /// In en, this message translates to:
  /// **'Cancel trip?'**
  String get uiCancelTrip2;

  /// No description provided for @uiCancellationApproved.
  ///
  /// In en, this message translates to:
  /// **'Cancellation approved'**
  String get uiCancellationApproved;

  /// No description provided for @uiCancellationRequested.
  ///
  /// In en, this message translates to:
  /// **'Cancellation requested'**
  String get uiCancellationRequested;

  /// No description provided for @uiCancelled.
  ///
  /// In en, this message translates to:
  /// **'cancelled'**
  String get uiCancelled;

  /// No description provided for @uiCancelled2.
  ///
  /// In en, this message translates to:
  /// **'Cancelled'**
  String get uiCancelled2;

  /// No description provided for @uiCapacity.
  ///
  /// In en, this message translates to:
  /// **'capacity'**
  String get uiCapacity;

  /// No description provided for @uiCapacity2.
  ///
  /// In en, this message translates to:
  /// **'Capacity'**
  String get uiCapacity2;

  /// No description provided for @uiCapacityRemaining.
  ///
  /// In en, this message translates to:
  /// **'Capacity remaining'**
  String get uiCapacityRemaining;

  /// No description provided for @uiCategories.
  ///
  /// In en, this message translates to:
  /// **'categories'**
  String get uiCategories;

  /// No description provided for @uiCategory.
  ///
  /// In en, this message translates to:
  /// **'Category'**
  String get uiCategory;

  /// No description provided for @uiCategory2.
  ///
  /// In en, this message translates to:
  /// **'category'**
  String get uiCategory2;

  /// No description provided for @uiChangeInformation.
  ///
  /// In en, this message translates to:
  /// **'Change information'**
  String get uiChangeInformation;

  /// No description provided for @uiChooseACoverImage.
  ///
  /// In en, this message translates to:
  /// **'Choose a cover image'**
  String get uiChooseACoverImage;

  /// No description provided for @uiChooseADifferentAccountType.
  ///
  /// In en, this message translates to:
  /// **'Choose a different account type'**
  String get uiChooseADifferentAccountType;

  /// No description provided for @uiChooseADifferentImage.
  ///
  /// In en, this message translates to:
  /// **'Choose a different image'**
  String get uiChooseADifferentImage;

  /// No description provided for @uiChooseAJpegPngOrWebpImage.
  ///
  /// In en, this message translates to:
  /// **'Choose a JPEG, PNG or WEBP image up to 10 MB.'**
  String get uiChooseAJpegPngOrWebpImage;

  /// No description provided for @uiChooseAPermittedPdfOrImageFile.
  ///
  /// In en, this message translates to:
  /// **'Choose a permitted PDF or image file.'**
  String get uiChooseAPermittedPdfOrImageFile;

  /// No description provided for @uiChooseAnAvailableOption.
  ///
  /// In en, this message translates to:
  /// **'Choose an available option.'**
  String get uiChooseAnAvailableOption;

  /// No description provided for @uiChooseAnOption.
  ///
  /// In en, this message translates to:
  /// **'Choose an option'**
  String get uiChooseAnOption;

  /// No description provided for @uiChooseAvailableOptions.
  ///
  /// In en, this message translates to:
  /// **'Choose available options.'**
  String get uiChooseAvailableOptions;

  /// No description provided for @uiChooseDate.
  ///
  /// In en, this message translates to:
  /// **'Choose date'**
  String get uiChooseDate;

  /// No description provided for @uiChooseFile.
  ///
  /// In en, this message translates to:
  /// **'Choose file'**
  String get uiChooseFile;

  /// No description provided for @uiChooseImage.
  ///
  /// In en, this message translates to:
  /// **'Choose image'**
  String get uiChooseImage;

  /// No description provided for @uiChooseTheExperienceThatFitsYourJourney.
  ///
  /// In en, this message translates to:
  /// **'Choose the experience that fits your journey.'**
  String get uiChooseTheExperienceThatFitsYourJourney;

  /// No description provided for @uiChooseYourDateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Choose your date of birth'**
  String get uiChooseYourDateOfBirth;

  /// No description provided for @uiChooseYourWilaya.
  ///
  /// In en, this message translates to:
  /// **'Choose your wilaya'**
  String get uiChooseYourWilaya;

  /// No description provided for @uiCity.
  ///
  /// In en, this message translates to:
  /// **'city'**
  String get uiCity;

  /// No description provided for @uiCity2.
  ///
  /// In en, this message translates to:
  /// **'City'**
  String get uiCity2;

  /// No description provided for @uiClearSearch.
  ///
  /// In en, this message translates to:
  /// **'Clear search'**
  String get uiClearSearch;

  /// No description provided for @uiCode.
  ///
  /// In en, this message translates to:
  /// **'code'**
  String get uiCode;

  /// No description provided for @uiCompanyDetails.
  ///
  /// In en, this message translates to:
  /// **'Company details'**
  String get uiCompanyDetails;

  /// No description provided for @uiCompleteTheTripInformationBeforePublishingDrafts.
  ///
  /// In en, this message translates to:
  /// **'Complete the trip information before publishing. Drafts can be updated later.'**
  String get uiCompleteTheTripInformationBeforePublishingDrafts;

  /// No description provided for @uiCompleted.
  ///
  /// In en, this message translates to:
  /// **'completed'**
  String get uiCompleted;

  /// No description provided for @uiConfigureRequiredAndOptionalTravelerFields.
  ///
  /// In en, this message translates to:
  /// **'Configure required and optional traveler fields.'**
  String get uiConfigureRequiredAndOptionalTravelerFields;

  /// No description provided for @uiConfigureTravelerQuestions.
  ///
  /// In en, this message translates to:
  /// **'Configure traveler questions'**
  String get uiConfigureTravelerQuestions;

  /// No description provided for @uiConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get uiConfirm;

  /// No description provided for @uiConfirm2.
  ///
  /// In en, this message translates to:
  /// **'confirm'**
  String get uiConfirm2;

  /// No description provided for @uiConfirmFromWaitingList.
  ///
  /// In en, this message translates to:
  /// **'Confirm from waiting list'**
  String get uiConfirmFromWaitingList;

  /// No description provided for @uiConfirmPassword.
  ///
  /// In en, this message translates to:
  /// **'Confirm password'**
  String get uiConfirmPassword;

  /// No description provided for @uiConfirmWaitingTraveler.
  ///
  /// In en, this message translates to:
  /// **'Confirm waiting traveler?'**
  String get uiConfirmWaitingTraveler;

  /// No description provided for @uiConfirmed.
  ///
  /// In en, this message translates to:
  /// **'confirmed'**
  String get uiConfirmed;

  /// No description provided for @uiConfirmed2.
  ///
  /// In en, this message translates to:
  /// **'Confirmed'**
  String get uiConfirmed2;

  /// No description provided for @uiConfirmedTravelersInRecentReservations.
  ///
  /// In en, this message translates to:
  /// **'Confirmed travelers'**
  String get uiConfirmedTravelersInRecentReservations;

  /// No description provided for @uiConfirmedTravelersWillBeNotified.
  ///
  /// In en, this message translates to:
  /// **'Confirmed travelers will be notified.'**
  String get uiConfirmedTravelersWillBeNotified;

  /// No description provided for @uiContactEmail.
  ///
  /// In en, this message translates to:
  /// **'Contact email'**
  String get uiContactEmail;

  /// No description provided for @uiContactPhone.
  ///
  /// In en, this message translates to:
  /// **'Contact phone'**
  String get uiContactPhone;

  /// No description provided for @uiContinueToParticipants.
  ///
  /// In en, this message translates to:
  /// **'Continue to participants'**
  String get uiContinueToParticipants;

  /// No description provided for @uiCouldNotSignOutOnDevice.
  ///
  /// In en, this message translates to:
  /// **'Could not sign out on this device. Please try again.'**
  String get uiCouldNotSignOutOnDevice;

  /// No description provided for @uiCouldNotLoadTripsCheckYourConnection.
  ///
  /// In en, this message translates to:
  /// **'Could not load trips. Check your connection and retry.'**
  String get uiCouldNotLoadTripsCheckYourConnection;

  /// No description provided for @uiCouldNotMarkNotificationsAsReadPlease.
  ///
  /// In en, this message translates to:
  /// **'Could not mark notifications as read. Please try again.'**
  String get uiCouldNotMarkNotificationsAsReadPlease;

  /// No description provided for @uiCouldNotReadTheSelectedImage.
  ///
  /// In en, this message translates to:
  /// **'Could not read the selected image.'**
  String get uiCouldNotReadTheSelectedImage;

  /// No description provided for @uiCouldNotUpdateReservationReviewRequiredAnswers.
  ///
  /// In en, this message translates to:
  /// **'Could not update reservation. Review required answers and retry.'**
  String get uiCouldNotUpdateReservationReviewRequiredAnswers;

  /// No description provided for @uiCoverImageUploaded.
  ///
  /// In en, this message translates to:
  /// **'Cover image uploaded'**
  String get uiCoverImageUploaded;

  /// No description provided for @uiCreateANewTrip.
  ///
  /// In en, this message translates to:
  /// **'Create a new trip'**
  String get uiCreateANewTrip;

  /// No description provided for @uiCreateAgencyAccount.
  ///
  /// In en, this message translates to:
  /// **'Create agency account'**
  String get uiCreateAgencyAccount;

  /// No description provided for @uiCreateAnAccount.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get uiCreateAnAccount;

  /// No description provided for @uiCreateAnAgencyAccount.
  ///
  /// In en, this message translates to:
  /// **'Create an agency account'**
  String get uiCreateAnAgencyAccount;

  /// No description provided for @uiCreateAndPublishExpeditionsReviewReservationsAnd.
  ///
  /// In en, this message translates to:
  /// **'Create and publish expeditions, review reservations, and manage travelers.'**
  String get uiCreateAndPublishExpeditionsReviewReservationsAnd;

  /// No description provided for @uiCreateDraft.
  ///
  /// In en, this message translates to:
  /// **'Create draft'**
  String get uiCreateDraft;

  /// No description provided for @uiCreateNewExpedition.
  ///
  /// In en, this message translates to:
  /// **'Create New Expedition'**
  String get uiCreateNewExpedition;

  /// No description provided for @uiCreatePassword.
  ///
  /// In en, this message translates to:
  /// **'Create password'**
  String get uiCreatePassword;

  /// No description provided for @uiCreateTravelerAccount.
  ///
  /// In en, this message translates to:
  /// **'Create traveler account'**
  String get uiCreateTravelerAccount;

  /// No description provided for @uiCreateTrip.
  ///
  /// In en, this message translates to:
  /// **'Create trip'**
  String get uiCreateTrip;

  /// No description provided for @uiCreateYourSafraAccount.
  ///
  /// In en, this message translates to:
  /// **'Create your Safra account'**
  String get uiCreateYourSafraAccount;

  /// No description provided for @uiCreateYourTravelerAccountToDiscoverTrips.
  ///
  /// In en, this message translates to:
  /// **'Create your traveler account to discover trips and keep every request in one place.'**
  String get uiCreateYourTravelerAccountToDiscoverTrips;

  /// No description provided for @uiCurrentTripDetailsUnavailableReservationDetailsAbove.
  ///
  /// In en, this message translates to:
  /// **'Current trip details unavailable; reservation details above are still available.'**
  String get uiCurrentTripDetailsUnavailableReservationDetailsAbove;

  /// No description provided for @uiDate.
  ///
  /// In en, this message translates to:
  /// **'date'**
  String get uiDate;

  /// No description provided for @uiDateOfBirth.
  ///
  /// In en, this message translates to:
  /// **'Date of birth'**
  String get uiDateOfBirth;

  /// No description provided for @uiDatesPriceAvailability.
  ///
  /// In en, this message translates to:
  /// **'Dates, price & availability'**
  String get uiDatesPriceAvailability;

  /// No description provided for @uiDec.
  ///
  /// In en, this message translates to:
  /// **'Dec'**
  String get uiDec;

  /// No description provided for @uiDecision.
  ///
  /// In en, this message translates to:
  /// **'decision'**
  String get uiDecision;

  /// No description provided for @uiDeparture.
  ///
  /// In en, this message translates to:
  /// **'departure'**
  String get uiDeparture;

  /// No description provided for @uiDeparture2.
  ///
  /// In en, this message translates to:
  /// **'Departure'**
  String get uiDeparture2;

  /// No description provided for @uiDepartureWilaya.
  ///
  /// In en, this message translates to:
  /// **'Departure Wilaya'**
  String get uiDepartureWilaya;

  /// No description provided for @uiDepartureWilaya2.
  ///
  /// In en, this message translates to:
  /// **'Departure wilaya'**
  String get uiDepartureWilaya2;

  /// No description provided for @uiDescription.
  ///
  /// In en, this message translates to:
  /// **'description'**
  String get uiDescription;

  /// No description provided for @uiDescription2.
  ///
  /// In en, this message translates to:
  /// **'Description'**
  String get uiDescription2;

  /// No description provided for @uiDestination.
  ///
  /// In en, this message translates to:
  /// **'destination'**
  String get uiDestination;

  /// No description provided for @uiDestination2.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get uiDestination2;

  /// No description provided for @uiDestinationWilaya.
  ///
  /// In en, this message translates to:
  /// **'Destination wilaya'**
  String get uiDestinationWilaya;

  /// No description provided for @uiDetails.
  ///
  /// In en, this message translates to:
  /// **'Details'**
  String get uiDetails;

  /// No description provided for @uiDiscoverAlgeriaTogether.
  ///
  /// In en, this message translates to:
  /// **'DISCOVER ALGERIA TOGETHER'**
  String get uiDiscoverAlgeriaTogether;

  /// No description provided for @uiDiscoverAndShareYourNextExpedition.
  ///
  /// In en, this message translates to:
  /// **'Discover and share your next expedition'**
  String get uiDiscoverAndShareYourNextExpedition;

  /// No description provided for @uiDiscoverExpeditionsBookTripsManageReservationsAnd.
  ///
  /// In en, this message translates to:
  /// **'Discover expeditions, book trips, manage reservations, and receive updates.'**
  String get uiDiscoverExpeditionsBookTripsManageReservationsAnd;

  /// No description provided for @uiDraft.
  ///
  /// In en, this message translates to:
  /// **'draft'**
  String get uiDraft;

  /// No description provided for @uiDuration.
  ///
  /// In en, this message translates to:
  /// **'duration'**
  String get uiDuration;

  /// No description provided for @uiDuration2.
  ///
  /// In en, this message translates to:
  /// **'Duration'**
  String get uiDuration2;

  /// No description provided for @uiDurationInDays.
  ///
  /// In en, this message translates to:
  /// **'Duration in days'**
  String get uiDurationInDays;

  /// No description provided for @uiEachParticipant.
  ///
  /// In en, this message translates to:
  /// **'Each participant'**
  String get uiEachParticipant;

  /// No description provided for @uiEditFormQuestions.
  ///
  /// In en, this message translates to:
  /// **'Edit form questions'**
  String get uiEditFormQuestions;

  /// No description provided for @uiEditProfile.
  ///
  /// In en, this message translates to:
  /// **'Edit profile'**
  String get uiEditProfile;

  /// No description provided for @uiEditRequest.
  ///
  /// In en, this message translates to:
  /// **'Edit request'**
  String get uiEditRequest;

  /// No description provided for @uiEditTrip.
  ///
  /// In en, this message translates to:
  /// **'Edit trip'**
  String get uiEditTrip;

  /// No description provided for @uiEditTripLogisticsInclusions.
  ///
  /// In en, this message translates to:
  /// **'Edit Trip Logistics & Inclusions'**
  String get uiEditTripLogisticsInclusions;

  /// No description provided for @uiEditingKeepsTheSameParticipantsAndForm.
  ///
  /// In en, this message translates to:
  /// **'Editing keeps the same participants and form version. The agency will review your updated details.'**
  String get uiEditingKeepsTheSameParticipantsAndForm;

  /// No description provided for @uiEmail.
  ///
  /// In en, this message translates to:
  /// **'email'**
  String get uiEmail;

  /// No description provided for @uiEmailAddress.
  ///
  /// In en, this message translates to:
  /// **'Email address'**
  String get uiEmailAddress;

  /// No description provided for @uiEn.
  ///
  /// In en, this message translates to:
  /// **'en'**
  String get uiEn;

  /// No description provided for @uiEndDateMustNotBeBeforeThe.
  ///
  /// In en, this message translates to:
  /// **'End date must not be before the start date.'**
  String get uiEndDateMustNotBeBeforeThe;

  /// No description provided for @uiEnds.
  ///
  /// In en, this message translates to:
  /// **'Ends'**
  String get uiEnds;

  /// No description provided for @uiEnterAFullName.
  ///
  /// In en, this message translates to:
  /// **'Enter a full name.'**
  String get uiEnterAFullName;

  /// No description provided for @uiEnterALongerAnswer.
  ///
  /// In en, this message translates to:
  /// **'Enter a longer answer'**
  String get uiEnterALongerAnswer;

  /// No description provided for @uiEnterATitleAndMessage.
  ///
  /// In en, this message translates to:
  /// **'Enter a title and message.'**
  String get uiEnterATitleAndMessage;

  /// No description provided for @uiEnterAValidAlgerianPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid Algerian phone number'**
  String get uiEnterAValidAlgerianPhoneNumber;

  /// No description provided for @uiEnterAValidEmailAddress.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address'**
  String get uiEnterAValidEmailAddress;

  /// No description provided for @uiEnterAValidEmailAddress2.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address.'**
  String get uiEnterAValidEmailAddress2;

  /// No description provided for @uiEnterAValidInternationalPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid international phone number'**
  String get uiEnterAValidInternationalPhoneNumber;

  /// No description provided for @uiEnterAValidNumber.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid number.'**
  String get uiEnterAValidNumber;

  /// No description provided for @uiEnterAnAnswer.
  ///
  /// In en, this message translates to:
  /// **'Enter an answer'**
  String get uiEnterAnAnswer;

  /// No description provided for @uiEnterValidCapacity.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid capacity.'**
  String get uiEnterValidCapacity;

  /// No description provided for @uiEnterYourAgencyName.
  ///
  /// In en, this message translates to:
  /// **'Enter your agency name'**
  String get uiEnterYourAgencyName;

  /// No description provided for @uiEnterYourFullName.
  ///
  /// In en, this message translates to:
  /// **'Enter your full name.'**
  String get uiEnterYourFullName;

  /// No description provided for @uiEnterYourPassword.
  ///
  /// In en, this message translates to:
  /// **'Enter your password'**
  String get uiEnterYourPassword;

  /// No description provided for @uiError.
  ///
  /// In en, this message translates to:
  /// **'error'**
  String get uiError;

  /// No description provided for @uiExpeditionsCannotExceed365Days.
  ///
  /// In en, this message translates to:
  /// **'Expeditions cannot exceed 365 days.'**
  String get uiExpeditionsCannotExceed365Days;

  /// No description provided for @uiExploreAlgeria.
  ///
  /// In en, this message translates to:
  /// **'Explore Algeria'**
  String get uiExploreAlgeria;

  /// No description provided for @uiFeatured.
  ///
  /// In en, this message translates to:
  /// **'featured'**
  String get uiFeatured;

  /// No description provided for @uiFeb.
  ///
  /// In en, this message translates to:
  /// **'Feb'**
  String get uiFeb;

  /// No description provided for @uiFieldType.
  ///
  /// In en, this message translates to:
  /// **'Field type'**
  String get uiFieldType;

  /// No description provided for @uiFields.
  ///
  /// In en, this message translates to:
  /// **'fields'**
  String get uiFields;

  /// No description provided for @uiFile.
  ///
  /// In en, this message translates to:
  /// **'file'**
  String get uiFile;

  /// No description provided for @uiFilterTrips.
  ///
  /// In en, this message translates to:
  /// **'Filter trips'**
  String get uiFilterTrips;

  /// No description provided for @uiFilterTrips2.
  ///
  /// In en, this message translates to:
  /// **'Filter Trips'**
  String get uiFilterTrips2;

  /// No description provided for @uiFindAndManageYourExpeditions.
  ///
  /// In en, this message translates to:
  /// **'Find and manage your expeditions'**
  String get uiFindAndManageYourExpeditions;

  /// No description provided for @uiFirstName.
  ///
  /// In en, this message translates to:
  /// **'First name'**
  String get uiFirstName;

  /// No description provided for @uiFolder.
  ///
  /// In en, this message translates to:
  /// **'folder'**
  String get uiFolder;

  /// No description provided for @uiFormBuilder.
  ///
  /// In en, this message translates to:
  /// **'Form Builder'**
  String get uiFormBuilder;

  /// No description provided for @uiFormPreview.
  ///
  /// In en, this message translates to:
  /// **'Form Preview'**
  String get uiFormPreview;

  /// No description provided for @uiFormTitle.
  ///
  /// In en, this message translates to:
  /// **'Form title'**
  String get uiFormTitle;

  /// No description provided for @uiFr.
  ///
  /// In en, this message translates to:
  /// **'fr'**
  String get uiFr;

  /// No description provided for @uiFull.
  ///
  /// In en, this message translates to:
  /// **'Full'**
  String get uiFull;

  /// No description provided for @uiFullName.
  ///
  /// In en, this message translates to:
  /// **'Full name'**
  String get uiFullName;

  /// No description provided for @uiFullName2.
  ///
  /// In en, this message translates to:
  /// **'Full name *'**
  String get uiFullName2;

  /// No description provided for @uiGoodMorning.
  ///
  /// In en, this message translates to:
  /// **'Good morning'**
  String get uiGoodMorning;

  /// No description provided for @uiHereIsWhatIsHappeningWithYour.
  ///
  /// In en, this message translates to:
  /// **'Here is what is happening with your expeditions.'**
  String get uiHereIsWhatIsHappeningWithYour;

  /// No description provided for @uiHidePassword.
  ///
  /// In en, this message translates to:
  /// **'Hide password'**
  String get uiHidePassword;

  /// No description provided for @uiHomeCity.
  ///
  /// In en, this message translates to:
  /// **'Home city'**
  String get uiHomeCity;

  /// No description provided for @uiHomeCityOptional.
  ///
  /// In en, this message translates to:
  /// **'Home city (optional)'**
  String get uiHomeCityOptional;

  /// No description provided for @uiHowSafraWorks.
  ///
  /// In en, this message translates to:
  /// **'How Safra works'**
  String get uiHowSafraWorks;

  /// No description provided for @uiIConfirmTheseDetailsAreAccurate.
  ///
  /// In en, this message translates to:
  /// **'I confirm these details are accurate'**
  String get uiIConfirmTheseDetailsAreAccurate;

  /// No description provided for @uiId.
  ///
  /// In en, this message translates to:
  /// **'id'**
  String get uiId;

  /// No description provided for @uiImage.
  ///
  /// In en, this message translates to:
  /// **'image'**
  String get uiImage;

  /// No description provided for @uiImportantUpdate.
  ///
  /// In en, this message translates to:
  /// **'Important update'**
  String get uiImportantUpdate;

  /// No description provided for @uiIncluded.
  ///
  /// In en, this message translates to:
  /// **'Included'**
  String get uiIncluded;

  /// No description provided for @uiIncludedServices.
  ///
  /// In en, this message translates to:
  /// **'Included services'**
  String get uiIncludedServices;

  /// No description provided for @uiIndividualReservationsOnly.
  ///
  /// In en, this message translates to:
  /// **'Individual reservations only'**
  String get uiIndividualReservationsOnly;

  /// No description provided for @uiInfo.
  ///
  /// In en, this message translates to:
  /// **'info'**
  String get uiInfo;

  /// No description provided for @uiInstructions.
  ///
  /// In en, this message translates to:
  /// **'instructions'**
  String get uiInstructions;

  /// No description provided for @uiInstructions2.
  ///
  /// In en, this message translates to:
  /// **'Instructions'**
  String get uiInstructions2;

  /// No description provided for @uiInsufficientCapacity.
  ///
  /// In en, this message translates to:
  /// **'INSUFFICIENT_CAPACITY'**
  String get uiInsufficientCapacity;

  /// No description provided for @uiJan.
  ///
  /// In en, this message translates to:
  /// **'Jan'**
  String get uiJan;

  /// No description provided for @uiJoinTheJourney.
  ///
  /// In en, this message translates to:
  /// **'Join the journey'**
  String get uiJoinTheJourney;

  /// No description provided for @uiJpeg.
  ///
  /// In en, this message translates to:
  /// **'jpeg'**
  String get uiJpeg;

  /// No description provided for @uiJpegPngOrWebpUpTo10.
  ///
  /// In en, this message translates to:
  /// **'JPEG, PNG or WEBP · up to 10 MB'**
  String get uiJpegPngOrWebpUpTo10;

  /// No description provided for @uiJpg.
  ///
  /// In en, this message translates to:
  /// **'jpg'**
  String get uiJpg;

  /// No description provided for @uiJul.
  ///
  /// In en, this message translates to:
  /// **'Jul'**
  String get uiJul;

  /// No description provided for @uiJun.
  ///
  /// In en, this message translates to:
  /// **'Jun'**
  String get uiJun;

  /// No description provided for @uiKeepReservation.
  ///
  /// In en, this message translates to:
  /// **'Keep reservation'**
  String get uiKeepReservation;

  /// No description provided for @uiKeepReservation2.
  ///
  /// In en, this message translates to:
  /// **'Keep Reservation'**
  String get uiKeepReservation2;

  /// No description provided for @uiKeepTravelersInformedWithAClearTrip.
  ///
  /// In en, this message translates to:
  /// **'Keep travelers informed with a clear trip announcement.'**
  String get uiKeepTravelersInformedWithAClearTrip;

  /// No description provided for @uiKeepTrip.
  ///
  /// In en, this message translates to:
  /// **'Keep trip'**
  String get uiKeepTrip;

  /// No description provided for @uiKeepYourExpeditionInformationAndRegistrationForms.
  ///
  /// In en, this message translates to:
  /// **'Keep your expedition information and registration forms up to date before publishing.'**
  String get uiKeepYourExpeditionInformationAndRegistrationForms;

  /// No description provided for @uiLabel.
  ///
  /// In en, this message translates to:
  /// **'label'**
  String get uiLabel;

  /// No description provided for @uiLastName.
  ///
  /// In en, this message translates to:
  /// **'Last name'**
  String get uiLastName;

  /// No description provided for @uiLeaveWaitingList.
  ///
  /// In en, this message translates to:
  /// **'Leave waiting list'**
  String get uiLeaveWaitingList;

  /// No description provided for @uiLetATravelerRegisterAdditionalParticipants.
  ///
  /// In en, this message translates to:
  /// **'Let a traveler register additional participants.'**
  String get uiLetATravelerRegisterAdditionalParticipants;

  /// No description provided for @uiLiveTripServiceIsNotEnabledStart.
  ///
  /// In en, this message translates to:
  /// **'Live trip service is not enabled. Start the backend and enable API mode.'**
  String get uiLiveTripServiceIsNotEnabledStart;

  /// No description provided for @uiLocalPreferenceForThisAppSessionOnly.
  ///
  /// In en, this message translates to:
  /// **'Local preference for this app session only. Does not enable push delivery or change your inbox.'**
  String get uiLocalPreferenceForThisAppSessionOnly;

  /// No description provided for @uiLogOut.
  ///
  /// In en, this message translates to:
  /// **'Log Out'**
  String get uiLogOut;

  /// No description provided for @uiLogOut2.
  ///
  /// In en, this message translates to:
  /// **'Log out'**
  String get uiLogOut2;

  /// No description provided for @uiLogOutOfSafra.
  ///
  /// In en, this message translates to:
  /// **'Log out of Safra?'**
  String get uiLogOutOfSafra;

  /// No description provided for @uiManageExpedition.
  ///
  /// In en, this message translates to:
  /// **'Manage Expedition'**
  String get uiManageExpedition;

  /// No description provided for @uiMar.
  ///
  /// In en, this message translates to:
  /// **'Mar'**
  String get uiMar;

  /// No description provided for @uiMarkAllAsRead.
  ///
  /// In en, this message translates to:
  /// **'Mark all as read'**
  String get uiMarkAllAsRead;

  /// No description provided for @uiMarkAsUrgent.
  ///
  /// In en, this message translates to:
  /// **'Mark as urgent'**
  String get uiMarkAsUrgent;

  /// No description provided for @uiMax.
  ///
  /// In en, this message translates to:
  /// **'max'**
  String get uiMax;

  /// No description provided for @uiMaximumParticipantsPerReservation.
  ///
  /// In en, this message translates to:
  /// **'Maximum participants per reservation'**
  String get uiMaximumParticipantsPerReservation;

  /// No description provided for @uiMay.
  ///
  /// In en, this message translates to:
  /// **'May'**
  String get uiMay;

  /// No description provided for @uiMessageToAcceptedTravelers.
  ///
  /// In en, this message translates to:
  /// **'Message to accepted travelers'**
  String get uiMessageToAcceptedTravelers;

  /// No description provided for @uiMin.
  ///
  /// In en, this message translates to:
  /// **'min'**
  String get uiMin;

  /// No description provided for @uiMostAvailable.
  ///
  /// In en, this message translates to:
  /// **'Most available'**
  String get uiMostAvailable;

  /// No description provided for @uiMyExpeditions.
  ///
  /// In en, this message translates to:
  /// **'My Expeditions'**
  String get uiMyExpeditions;

  /// No description provided for @uiMyReservations.
  ///
  /// In en, this message translates to:
  /// **'My Reservations'**
  String get uiMyReservations;

  /// No description provided for @uiName.
  ///
  /// In en, this message translates to:
  /// **'name'**
  String get uiName;

  /// No description provided for @uiNewQuestion.
  ///
  /// In en, this message translates to:
  /// **'New question'**
  String get uiNewQuestion;

  /// No description provided for @uiNewToSafraCreateAnAccount.
  ///
  /// In en, this message translates to:
  /// **'New to Safra? Create an account'**
  String get uiNewToSafraCreateAnAccount;

  /// No description provided for @uiNoAlertsYet.
  ///
  /// In en, this message translates to:
  /// **'No alerts yet.'**
  String get uiNoAlertsYet;

  /// No description provided for @uiNoAnnouncementsHaveBeenPublishedForThis.
  ///
  /// In en, this message translates to:
  /// **'No announcements have been published for this trip.'**
  String get uiNoAnnouncementsHaveBeenPublishedForThis;

  /// No description provided for @uiNoConfirmedParticipantsYet.
  ///
  /// In en, this message translates to:
  /// **'No confirmed participants yet.'**
  String get uiNoConfirmedParticipantsYet;

  /// No description provided for @uiNoPriceRangeAvailableYet.
  ///
  /// In en, this message translates to:
  /// **'No price range available yet'**
  String get uiNoPriceRangeAvailableYet;

  /// No description provided for @uiNoPublishedRegistrationFormIsAvailable.
  ///
  /// In en, this message translates to:
  /// **'No published registration form is available.'**
  String get uiNoPublishedRegistrationFormIsAvailable;

  /// No description provided for @uiNoReservationRequestsFound.
  ///
  /// In en, this message translates to:
  /// **'No reservation requests found.'**
  String get uiNoReservationRequestsFound;

  /// No description provided for @uiNoReservationRequestsYet.
  ///
  /// In en, this message translates to:
  /// **'No reservation requests yet.'**
  String get uiNoReservationRequestsYet;

  /// No description provided for @uiNoReservationsInThisCategoryYet.
  ///
  /// In en, this message translates to:
  /// **'No reservations in this category yet.'**
  String get uiNoReservationsInThisCategoryYet;

  /// No description provided for @uiNoTripsMatchYourSearch.
  ///
  /// In en, this message translates to:
  /// **'No trips match your search.'**
  String get uiNoTripsMatchYourSearch;

  /// No description provided for @uiNoTripsYet.
  ///
  /// In en, this message translates to:
  /// **'No trips yet.'**
  String get uiNoTripsYet;

  /// No description provided for @uiNoTripsYetCreateYourFirstTrip.
  ///
  /// In en, this message translates to:
  /// **'No trips yet. Create your first trip.'**
  String get uiNoTripsYetCreateYourFirstTrip;

  /// No description provided for @uiNotIncluded.
  ///
  /// In en, this message translates to:
  /// **'Not included'**
  String get uiNotIncluded;

  /// No description provided for @uiNotProvided.
  ///
  /// In en, this message translates to:
  /// **'Not provided'**
  String get uiNotProvided;

  /// No description provided for @uiNotificationPreference.
  ///
  /// In en, this message translates to:
  /// **'Notification preference'**
  String get uiNotificationPreference;

  /// No description provided for @pushCopyTestToken.
  ///
  /// In en, this message translates to:
  /// **'Copy Firebase test token'**
  String get pushCopyTestToken;

  /// No description provided for @pushTestTokenCopied.
  ///
  /// In en, this message translates to:
  /// **'Firebase test token copied.'**
  String get pushTestTokenCopied;

  /// No description provided for @pushNotifications.
  ///
  /// In en, this message translates to:
  /// **'Push notifications'**
  String get pushNotifications;

  /// No description provided for @pushReminderTitle.
  ///
  /// In en, this message translates to:
  /// **'Stay up to date with Safra'**
  String get pushReminderTitle;

  /// No description provided for @pushReminderAction.
  ///
  /// In en, this message translates to:
  /// **'Enable notifications'**
  String get pushReminderAction;

  /// No description provided for @pushReminderTraveler.
  ///
  /// In en, this message translates to:
  /// **'Get notified when an agency responds to your booking or shares a trip update.'**
  String get pushReminderTraveler;

  /// No description provided for @pushReminderAgency.
  ///
  /// In en, this message translates to:
  /// **'Get notified when travelers request a place or ask to cancel a booking.'**
  String get pushReminderAgency;

  /// No description provided for @pushNotificationsDescription.
  ///
  /// In en, this message translates to:
  /// **'Receive reservation and trip updates on this device.'**
  String get pushNotificationsDescription;

  /// No description provided for @pushPermissionBlocked.
  ///
  /// In en, this message translates to:
  /// **'Notifications are blocked. Enable them in your device settings.'**
  String get pushPermissionBlocked;

  /// No description provided for @pushSettingsError.
  ///
  /// In en, this message translates to:
  /// **'Could not update notification settings. Try again.'**
  String get pushSettingsError;

  /// No description provided for @uiNotifications.
  ///
  /// In en, this message translates to:
  /// **'Notifications'**
  String get uiNotifications;

  /// No description provided for @uiNotificationsCouldNotBeLoadedCheckYour.
  ///
  /// In en, this message translates to:
  /// **'Notifications could not be loaded. Check your connection and sign-in status.'**
  String get uiNotificationsCouldNotBeLoadedCheckYour;

  /// No description provided for @uiNov.
  ///
  /// In en, this message translates to:
  /// **'Nov'**
  String get uiNov;

  /// No description provided for @uiNumber.
  ///
  /// In en, this message translates to:
  /// **'number'**
  String get uiNumber;

  /// No description provided for @uiOccupancy0.
  ///
  /// In en, this message translates to:
  /// **'Occupancy: 0%'**
  String get uiOccupancy0;

  /// No description provided for @uiOct.
  ///
  /// In en, this message translates to:
  /// **'Oct'**
  String get uiOct;

  /// No description provided for @uiOfferOpenedSeatsToWaitingTravelersIn.
  ///
  /// In en, this message translates to:
  /// **'Offer opened seats to waiting travelers in queue order.'**
  String get uiOfferOpenedSeatsToWaitingTravelersIn;

  /// No description provided for @uiOfficialOneWayUpdatesFromYourTrip.
  ///
  /// In en, this message translates to:
  /// **'Official one-way updates from your trip organizer. No participant identities are shared.'**
  String get uiOfficialOneWayUpdatesFromYourTrip;

  /// No description provided for @uiOpenAnnouncementsFromAConfirmedReservationOr.
  ///
  /// In en, this message translates to:
  /// **'Open announcements from a confirmed reservation or a trip notification.'**
  String get uiOpenAnnouncementsFromAConfirmedReservationOr;

  /// No description provided for @uiOptionalReason.
  ///
  /// In en, this message translates to:
  /// **'Optional reason'**
  String get uiOptionalReason;

  /// No description provided for @uiParticipant.
  ///
  /// In en, this message translates to:
  /// **'participant'**
  String get uiParticipant;

  /// No description provided for @uiParticipants.
  ///
  /// In en, this message translates to:
  /// **'participants'**
  String get uiParticipants;

  /// No description provided for @uiParticipants2.
  ///
  /// In en, this message translates to:
  /// **'Participants'**
  String get uiParticipants2;

  /// No description provided for @uiParticipantsRoster.
  ///
  /// In en, this message translates to:
  /// **'Participants roster'**
  String get uiParticipantsRoster;

  /// No description provided for @uiParticipantsRoster2.
  ///
  /// In en, this message translates to:
  /// **'Participants Roster'**
  String get uiParticipantsRoster2;

  /// No description provided for @uiPassword.
  ///
  /// In en, this message translates to:
  /// **'Password'**
  String get uiPassword;

  /// No description provided for @uiPasswordsMustMatch.
  ///
  /// In en, this message translates to:
  /// **'Passwords must match'**
  String get uiPasswordsMustMatch;

  /// No description provided for @uiPdf.
  ///
  /// In en, this message translates to:
  /// **'pdf'**
  String get uiPdf;

  /// No description provided for @uiPending.
  ///
  /// In en, this message translates to:
  /// **'Pending'**
  String get uiPending;

  /// No description provided for @uiPending2.
  ///
  /// In en, this message translates to:
  /// **'pending'**
  String get uiPending2;

  /// No description provided for @uiPendingRequestsInRecentReservations.
  ///
  /// In en, this message translates to:
  /// **'Pending requests'**
  String get uiPendingRequestsInRecentReservations;

  /// No description provided for @uiPendingReview.
  ///
  /// In en, this message translates to:
  /// **'Pending review'**
  String get uiPendingReview;

  /// No description provided for @uiPhone.
  ///
  /// In en, this message translates to:
  /// **'phone'**
  String get uiPhone;

  /// No description provided for @uiPhone213.
  ///
  /// In en, this message translates to:
  /// **'Phone (+213…)'**
  String get uiPhone213;

  /// No description provided for @uiPhoneNumber.
  ///
  /// In en, this message translates to:
  /// **'Phone number'**
  String get uiPhoneNumber;

  /// No description provided for @uiPhoneE164.
  ///
  /// In en, this message translates to:
  /// **'phone_e164'**
  String get uiPhoneE164;

  /// No description provided for @uiPlaceholder.
  ///
  /// In en, this message translates to:
  /// **'placeholder'**
  String get uiPlaceholder;

  /// No description provided for @uiPlaces.
  ///
  /// In en, this message translates to:
  /// **'Places'**
  String get uiPlaces;

  /// No description provided for @uiPlanRequirements.
  ///
  /// In en, this message translates to:
  /// **'Plan & requirements'**
  String get uiPlanRequirements;

  /// No description provided for @uiPleaseCheckYourConnectionAndTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Please check your connection and try again.'**
  String get uiPleaseCheckYourConnectionAndTryAgain;

  /// No description provided for @uiPng.
  ///
  /// In en, this message translates to:
  /// **'png'**
  String get uiPng;

  /// No description provided for @uiPremium.
  ///
  /// In en, this message translates to:
  /// **'premium'**
  String get uiPremium;

  /// No description provided for @uiPreview.
  ///
  /// In en, this message translates to:
  /// **'Preview'**
  String get uiPreview;

  /// No description provided for @uiPreviewPublicListing.
  ///
  /// In en, this message translates to:
  /// **'Preview public listing'**
  String get uiPreviewPublicListing;

  /// No description provided for @uiPrice.
  ///
  /// In en, this message translates to:
  /// **'Price'**
  String get uiPrice;

  /// No description provided for @uiPriceDzd.
  ///
  /// In en, this message translates to:
  /// **'Price (DZD)'**
  String get uiPriceDzd;

  /// No description provided for @tripPriceRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter a price.'**
  String get tripPriceRequired;

  /// No description provided for @tripPriceFormat.
  ///
  /// In en, this message translates to:
  /// **'Enter a price like 1500.50, with up to two decimal places.'**
  String get tripPriceFormat;

  /// No description provided for @tripPriceNegative.
  ///
  /// In en, this message translates to:
  /// **'The price must be zero or more.'**
  String get tripPriceNegative;

  /// No description provided for @tripPriceTooLarge.
  ///
  /// In en, this message translates to:
  /// **'The price must be at most 9,999,999,999.99 DZD.'**
  String get tripPriceTooLarge;

  /// No description provided for @uiPricePerPerson.
  ///
  /// In en, this message translates to:
  /// **'Price per person'**
  String get uiPricePerPerson;

  /// No description provided for @uiPrice2.
  ///
  /// In en, this message translates to:
  /// **'Price ↑'**
  String get uiPrice2;

  /// No description provided for @uiPrice3.
  ///
  /// In en, this message translates to:
  /// **'Price ↓'**
  String get uiPrice3;

  /// No description provided for @uiPriceHighToLow.
  ///
  /// In en, this message translates to:
  /// **'Price: high to low'**
  String get uiPriceHighToLow;

  /// No description provided for @uiPriceLowToHigh.
  ///
  /// In en, this message translates to:
  /// **'Price: low to high'**
  String get uiPriceLowToHigh;

  /// No description provided for @uiPrimaryParticipantFullName.
  ///
  /// In en, this message translates to:
  /// **'Primary participant full name *'**
  String get uiPrimaryParticipantFullName;

  /// No description provided for @uiPrimaryTraveler.
  ///
  /// In en, this message translates to:
  /// **'Primary traveler'**
  String get uiPrimaryTraveler;

  /// No description provided for @uiProfileDetailsAreUnavailableSignInOr.
  ///
  /// In en, this message translates to:
  /// **'Profile details are unavailable. Sign in or check your connection.'**
  String get uiProfileDetailsAreUnavailableSignInOr;

  /// No description provided for @uiProfileUpdated.
  ///
  /// In en, this message translates to:
  /// **'Profile updated'**
  String get uiProfileUpdated;

  /// No description provided for @uiProfileWasNotSavedCheckYourConnection.
  ///
  /// In en, this message translates to:
  /// **'Profile was not saved. Check your connection and try again.'**
  String get uiProfileWasNotSavedCheckYourConnection;

  /// No description provided for @uiPublicCoverImage.
  ///
  /// In en, this message translates to:
  /// **'Public cover image'**
  String get uiPublicCoverImage;

  /// No description provided for @uiPublishAnnouncement.
  ///
  /// In en, this message translates to:
  /// **'Publish announcement'**
  String get uiPublishAnnouncement;

  /// No description provided for @uiPublishExpeditionsAndManageEveryTravelerRequest.
  ///
  /// In en, this message translates to:
  /// **'Publish expeditions and manage every traveler request in one place.'**
  String get uiPublishExpeditionsAndManageEveryTravelerRequest;

  /// No description provided for @uiPublishRegistrationForm.
  ///
  /// In en, this message translates to:
  /// **'Publish registration form'**
  String get uiPublishRegistrationForm;

  /// No description provided for @uiPublishTrip.
  ///
  /// In en, this message translates to:
  /// **'Publish trip'**
  String get uiPublishTrip;

  /// No description provided for @uiPublished.
  ///
  /// In en, this message translates to:
  /// **'published'**
  String get uiPublished;

  /// No description provided for @uiPublishedExpeditions.
  ///
  /// In en, this message translates to:
  /// **'Published expeditions'**
  String get uiPublishedExpeditions;

  /// No description provided for @uiPurpose.
  ///
  /// In en, this message translates to:
  /// **'purpose'**
  String get uiPurpose;

  /// No description provided for @uiQuery.
  ///
  /// In en, this message translates to:
  /// **'query'**
  String get uiQuery;

  /// No description provided for @uiQuestionLabel.
  ///
  /// In en, this message translates to:
  /// **'Question label'**
  String get uiQuestionLabel;

  /// No description provided for @uiRead.
  ///
  /// In en, this message translates to:
  /// **'Read'**
  String get uiRead;

  /// No description provided for @uiReason.
  ///
  /// In en, this message translates to:
  /// **'reason'**
  String get uiReason;

  /// No description provided for @uiReasonForRejection.
  ///
  /// In en, this message translates to:
  /// **'Reason for rejection'**
  String get uiReasonForRejection;

  /// No description provided for @uiRecentRequests.
  ///
  /// In en, this message translates to:
  /// **'Recent Requests'**
  String get uiRecentRequests;

  /// No description provided for @uiRefreshRequests.
  ///
  /// In en, this message translates to:
  /// **'Refresh requests'**
  String get uiRefreshRequests;

  /// No description provided for @uiRegistrationCouldNotBeCompleted.
  ///
  /// In en, this message translates to:
  /// **'Registration could not be completed.'**
  String get uiRegistrationCouldNotBeCompleted;

  /// No description provided for @uiRegistrationForm.
  ///
  /// In en, this message translates to:
  /// **'Registration form'**
  String get uiRegistrationForm;

  /// No description provided for @uiRegistrationFormBuilder.
  ///
  /// In en, this message translates to:
  /// **'Registration Form Builder'**
  String get uiRegistrationFormBuilder;

  /// No description provided for @uiRegistrationFormPublished.
  ///
  /// In en, this message translates to:
  /// **'Registration form published'**
  String get uiRegistrationFormPublished;

  /// No description provided for @uiRegistrationFormSaved.
  ///
  /// In en, this message translates to:
  /// **'Registration form saved'**
  String get uiRegistrationFormSaved;

  /// No description provided for @uiRegistrationQuestions.
  ///
  /// In en, this message translates to:
  /// **'Registration Questions'**
  String get uiRegistrationQuestions;

  /// No description provided for @uiRegisterAsMe.
  ///
  /// In en, this message translates to:
  /// **'Register as me'**
  String get uiRegisterAsMe;

  /// No description provided for @uiReject.
  ///
  /// In en, this message translates to:
  /// **'reject'**
  String get uiReject;

  /// No description provided for @uiReject2.
  ///
  /// In en, this message translates to:
  /// **'Reject'**
  String get uiReject2;

  /// No description provided for @uiRejectWithReason.
  ///
  /// In en, this message translates to:
  /// **'Reject with reason'**
  String get uiRejectWithReason;

  /// No description provided for @uiRejected.
  ///
  /// In en, this message translates to:
  /// **'Rejected'**
  String get uiRejected;

  /// No description provided for @uiRejected2.
  ///
  /// In en, this message translates to:
  /// **'rejected'**
  String get uiRejected2;

  /// No description provided for @uiRemoveCompanion.
  ///
  /// In en, this message translates to:
  /// **'Remove companion'**
  String get uiRemoveCompanion;

  /// No description provided for @uiRemoveFile.
  ///
  /// In en, this message translates to:
  /// **'Remove file'**
  String get uiRemoveFile;

  /// No description provided for @uiRemoveSelection.
  ///
  /// In en, this message translates to:
  /// **'Remove selection'**
  String get uiRemoveSelection;

  /// No description provided for @uiReplaceCover.
  ///
  /// In en, this message translates to:
  /// **'Replace cover'**
  String get uiReplaceCover;

  /// No description provided for @uiRequestAPlace.
  ///
  /// In en, this message translates to:
  /// **'Request a place'**
  String get uiRequestAPlace;

  /// No description provided for @uiRequestCancellation.
  ///
  /// In en, this message translates to:
  /// **'Request Cancellation'**
  String get uiRequestCancellation;

  /// No description provided for @uiRequestCancellation2.
  ///
  /// In en, this message translates to:
  /// **'Request cancellation'**
  String get uiRequestCancellation2;

  /// No description provided for @uiRequestCancellation3.
  ///
  /// In en, this message translates to:
  /// **'Request Cancellation?'**
  String get uiRequestCancellation3;

  /// No description provided for @uiRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Request sent'**
  String get uiRequestSent;

  /// No description provided for @uiRequestUpdated.
  ///
  /// In en, this message translates to:
  /// **'Request updated'**
  String get uiRequestUpdated;

  /// No description provided for @uiRequests.
  ///
  /// In en, this message translates to:
  /// **'Requests'**
  String get uiRequests;

  /// No description provided for @uiRequired.
  ///
  /// In en, this message translates to:
  /// **'Required'**
  String get uiRequired;

  /// No description provided for @uiRequirements.
  ///
  /// In en, this message translates to:
  /// **'Requirements'**
  String get uiRequirements;

  /// No description provided for @uiReservationConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Reservation confirmed'**
  String get uiReservationConfirmed;

  /// No description provided for @uiReservationDetails.
  ///
  /// In en, this message translates to:
  /// **'Reservation Details'**
  String get uiReservationDetails;

  /// No description provided for @uiReservationNotFound.
  ///
  /// In en, this message translates to:
  /// **'Reservation not found.'**
  String get uiReservationNotFound;

  /// No description provided for @uiReservationRejected.
  ///
  /// In en, this message translates to:
  /// **'Reservation rejected'**
  String get uiReservationRejected;

  /// No description provided for @uiReservationRequest.
  ///
  /// In en, this message translates to:
  /// **'Reservation request'**
  String get uiReservationRequest;

  /// No description provided for @uiReservationRequestSent.
  ///
  /// In en, this message translates to:
  /// **'Reservation Request Sent'**
  String get uiReservationRequestSent;

  /// No description provided for @uiReservationStatusUpdated.
  ///
  /// In en, this message translates to:
  /// **'Reservation status updated'**
  String get uiReservationStatusUpdated;

  /// No description provided for @uiResetAllFilters.
  ///
  /// In en, this message translates to:
  /// **'Reset all filters'**
  String get uiResetAllFilters;

  /// No description provided for @uiRetry.
  ///
  /// In en, this message translates to:
  /// **'Retry'**
  String get uiRetry;

  /// No description provided for @uiRetryLoadingWilayas.
  ///
  /// In en, this message translates to:
  /// **'Retry loading wilayas'**
  String get uiRetryLoadingWilayas;

  /// No description provided for @uiRetryReservationCheck.
  ///
  /// In en, this message translates to:
  /// **'Retry reservation check'**
  String get uiRetryReservationCheck;

  /// No description provided for @uiReview.
  ///
  /// In en, this message translates to:
  /// **'Review'**
  String get uiReview;

  /// No description provided for @uiReviewParticipantRequests.
  ///
  /// In en, this message translates to:
  /// **'Review participant requests'**
  String get uiReviewParticipantRequests;

  /// No description provided for @uiReviewRequestsAndMakeDecisions.
  ///
  /// In en, this message translates to:
  /// **'Review requests and make decisions'**
  String get uiReviewRequestsAndMakeDecisions;

  /// No description provided for @uiReviewReservation.
  ///
  /// In en, this message translates to:
  /// **'Review Reservation'**
  String get uiReviewReservation;

  /// No description provided for @uiReviewReservation2.
  ///
  /// In en, this message translates to:
  /// **'Review reservation'**
  String get uiReviewReservation2;

  /// No description provided for @uiRoute.
  ///
  /// In en, this message translates to:
  /// **'Route'**
  String get uiRoute;

  /// No description provided for @uiSafra.
  ///
  /// In en, this message translates to:
  /// **'Safra'**
  String get uiSafra;

  /// No description provided for @uiSaveChanges.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get uiSaveChanges;

  /// No description provided for @uiSaveProfile.
  ///
  /// In en, this message translates to:
  /// **'Save profile'**
  String get uiSaveProfile;

  /// No description provided for @uiSaveQuestion.
  ///
  /// In en, this message translates to:
  /// **'Save question'**
  String get uiSaveQuestion;

  /// No description provided for @uiSaveRegistrationForm.
  ///
  /// In en, this message translates to:
  /// **'Save registration form'**
  String get uiSaveRegistrationForm;

  /// No description provided for @uiSavedCover.
  ///
  /// In en, this message translates to:
  /// **'Saved cover'**
  String get uiSavedCover;

  /// No description provided for @uiSavedCoverImageCouldNotBeDisplayed.
  ///
  /// In en, this message translates to:
  /// **'Saved cover image could not be displayed.'**
  String get uiSavedCoverImageCouldNotBeDisplayed;

  /// No description provided for @uiSaving.
  ///
  /// In en, this message translates to:
  /// **'Saving…'**
  String get uiSaving;

  /// No description provided for @uiSchedule.
  ///
  /// In en, this message translates to:
  /// **'Schedule'**
  String get uiSchedule;

  /// No description provided for @uiScheduleDetails.
  ///
  /// In en, this message translates to:
  /// **'Schedule details'**
  String get uiScheduleDetails;

  /// No description provided for @uiSearch58Wilayas.
  ///
  /// In en, this message translates to:
  /// **'Search 58 Wilayas'**
  String get uiSearch58Wilayas;

  /// No description provided for @uiSearchTravelerName.
  ///
  /// In en, this message translates to:
  /// **'Search traveler name...'**
  String get uiSearchTravelerName;

  /// No description provided for @uiSearchTravelerName2.
  ///
  /// In en, this message translates to:
  /// **'Search traveler name…'**
  String get uiSearchTravelerName2;

  /// No description provided for @uiSearchTrips.
  ///
  /// In en, this message translates to:
  /// **'Search trips'**
  String get uiSearchTrips;

  /// No description provided for @uiSearchTripsPlacesOrAgencies.
  ///
  /// In en, this message translates to:
  /// **'Search trips, places, or agencies'**
  String get uiSearchTripsPlacesOrAgencies;

  /// No description provided for @uiSeeReservationDetails.
  ///
  /// In en, this message translates to:
  /// **'See reservation details'**
  String get uiSeeReservationDetails;

  /// No description provided for @uiSeeWhatTravelersWillSee.
  ///
  /// In en, this message translates to:
  /// **'See what travelers will see'**
  String get uiSeeWhatTravelersWillSee;

  /// No description provided for @uiSelectACategoryAndBothWilayas.
  ///
  /// In en, this message translates to:
  /// **'Select a category and both Wilayas.'**
  String get uiSelectACategoryAndBothWilayas;

  /// No description provided for @uiSelectADate.
  ///
  /// In en, this message translates to:
  /// **'Select a date'**
  String get uiSelectADate;

  /// No description provided for @uiSelectStartAndEndDates.
  ///
  /// In en, this message translates to:
  /// **'Select start and end dates'**
  String get uiSelectStartAndEndDates;

  /// No description provided for @uiSelectedCover.
  ///
  /// In en, this message translates to:
  /// **'Selected cover'**
  String get uiSelectedCover;

  /// No description provided for @uiSendAnUpdateToConfirmedTravelers.
  ///
  /// In en, this message translates to:
  /// **'Send an update to confirmed travelers'**
  String get uiSendAnUpdateToConfirmedTravelers;

  /// No description provided for @uiSep.
  ///
  /// In en, this message translates to:
  /// **'Sep'**
  String get uiSep;

  /// No description provided for @uiServices.
  ///
  /// In en, this message translates to:
  /// **'Services'**
  String get uiServices;

  /// No description provided for @uiShowPassword.
  ///
  /// In en, this message translates to:
  /// **'Show password'**
  String get uiShowPassword;

  /// No description provided for @uiSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get uiSignIn;

  /// No description provided for @uiSignInToDiscoverExpeditionsOrManage.
  ///
  /// In en, this message translates to:
  /// **'Sign in to discover expeditions or manage the ones you publish.'**
  String get uiSignInToDiscoverExpeditionsOrManage;

  /// No description provided for @uiSignInToRequestAPlaceOr.
  ///
  /// In en, this message translates to:
  /// **'Sign in to request a place or check your reservation.'**
  String get uiSignInToRequestAPlaceOr;

  /// No description provided for @uiSignInToSeeYourReservations.
  ///
  /// In en, this message translates to:
  /// **'Sign in to see your reservations.'**
  String get uiSignInToSeeYourReservations;

  /// No description provided for @uiSignature.
  ///
  /// In en, this message translates to:
  /// **'signature'**
  String get uiSignature;

  /// No description provided for @uiSigningOut.
  ///
  /// In en, this message translates to:
  /// **'Signing out...'**
  String get uiSigningOut;

  /// No description provided for @uiSoonest.
  ///
  /// In en, this message translates to:
  /// **'Soonest'**
  String get uiSoonest;

  /// No description provided for @uiSoonestDeparture.
  ///
  /// In en, this message translates to:
  /// **'Soonest departure'**
  String get uiSoonestDeparture;

  /// No description provided for @uiSortTrips.
  ///
  /// In en, this message translates to:
  /// **'Sort Trips'**
  String get uiSortTrips;

  /// No description provided for @uiStarts.
  ///
  /// In en, this message translates to:
  /// **'Starts'**
  String get uiStarts;

  /// No description provided for @uiStatus.
  ///
  /// In en, this message translates to:
  /// **'status'**
  String get uiStatus;

  /// No description provided for @uiStatusHistory.
  ///
  /// In en, this message translates to:
  /// **'Status history'**
  String get uiStatusHistory;

  /// No description provided for @uiSubmitReservationRequest.
  ///
  /// In en, this message translates to:
  /// **'Submit Reservation Request'**
  String get uiSubmitReservationRequest;

  /// No description provided for @uiT.
  ///
  /// In en, this message translates to:
  /// **'T'**
  String get uiT;

  /// No description provided for @uiTargetExpeditionConfirmedTravelers.
  ///
  /// In en, this message translates to:
  /// **'Target expedition · confirmed travelers'**
  String get uiTargetExpeditionConfirmedTravelers;

  /// No description provided for @uiText.
  ///
  /// In en, this message translates to:
  /// **'text'**
  String get uiText;

  /// No description provided for @uiTextarea.
  ///
  /// In en, this message translates to:
  /// **'textarea'**
  String get uiTextarea;

  /// No description provided for @uiTheAgencyReviewsWaitlistedRequestsAndChooses.
  ///
  /// In en, this message translates to:
  /// **'The agency reviews waitlisted requests and chooses replacements manually. No seat is assigned automatically.'**
  String get uiTheAgencyReviewsWaitlistedRequestsAndChooses;

  /// No description provided for @uiTheLocalWilayaCatalogIsUnavailableOr.
  ///
  /// In en, this message translates to:
  /// **'The local Wilaya catalog is unavailable or incomplete.'**
  String get uiTheLocalWilayaCatalogIsUnavailableOr;

  /// No description provided for @uiTheRequestCouldNotBeSubmittedCheck.
  ///
  /// In en, this message translates to:
  /// **'The request could not be submitted. Check required answers and uploaded files, then try again.'**
  String get uiTheRequestCouldNotBeSubmittedCheck;

  /// No description provided for @uiTheWaitingListIsEmpty.
  ///
  /// In en, this message translates to:
  /// **'The waiting list is empty.'**
  String get uiTheWaitingListIsEmpty;

  /// No description provided for @uiTheWilayaCatalogCouldNotBeLoaded.
  ///
  /// In en, this message translates to:
  /// **'The wilaya catalog could not be loaded.'**
  String get uiTheWilayaCatalogCouldNotBeLoaded;

  /// No description provided for @uiThisFileExceedsTheQuestionSizeLimit.
  ///
  /// In en, this message translates to:
  /// **'This file exceeds the question size limit.'**
  String get uiThisFileExceedsTheQuestionSizeLimit;

  /// No description provided for @uiThisIsHowTravelersWillSeeAnd.
  ///
  /// In en, this message translates to:
  /// **'This is how travelers will see and fill out the form.'**
  String get uiThisIsHowTravelersWillSeeAnd;

  /// No description provided for @uiThisReservationWillBeCancelledImmediatelyAnd.
  ///
  /// In en, this message translates to:
  /// **'This reservation will be cancelled immediately and cannot be restored.'**
  String get uiThisReservationWillBeCancelledImmediatelyAnd;

  /// No description provided for @uiThisTripIsNotCurrentlyAvailable.
  ///
  /// In en, this message translates to:
  /// **'This trip is not currently available.'**
  String get uiThisTripIsNotCurrentlyAvailable;

  /// No description provided for @uiThisWillTriggerAnUrgentNotificationFor.
  ///
  /// In en, this message translates to:
  /// **'This will trigger an urgent notification for travelers.'**
  String get uiThisWillTriggerAnUrgentNotificationFor;

  /// No description provided for @uiTimestamp.
  ///
  /// In en, this message translates to:
  /// **'timestamp'**
  String get uiTimestamp;

  /// No description provided for @uiTitle.
  ///
  /// In en, this message translates to:
  /// **'title'**
  String get uiTitle;

  /// No description provided for @uiTooManyFiles.
  ///
  /// In en, this message translates to:
  /// **'Too many files.'**
  String get uiTooManyFiles;

  /// No description provided for @uiTotal.
  ///
  /// In en, this message translates to:
  /// **'Total'**
  String get uiTotal;

  /// No description provided for @uiTravelAgency.
  ///
  /// In en, this message translates to:
  /// **'Travel agency'**
  String get uiTravelAgency;

  /// No description provided for @uiTravelTogether.
  ///
  /// In en, this message translates to:
  /// **'Travel together'**
  String get uiTravelTogether;

  /// No description provided for @uiTraveler.
  ///
  /// In en, this message translates to:
  /// **'Traveler'**
  String get uiTraveler;

  /// No description provided for @uiTraveler2.
  ///
  /// In en, this message translates to:
  /// **'traveler'**
  String get uiTraveler2;

  /// No description provided for @uiTravelerProfile.
  ///
  /// In en, this message translates to:
  /// **'Traveler Profile'**
  String get uiTravelerProfile;

  /// No description provided for @uiTravelerRequest.
  ///
  /// In en, this message translates to:
  /// **'Traveler request'**
  String get uiTravelerRequest;

  /// No description provided for @uiTravelerViewSimulator.
  ///
  /// In en, this message translates to:
  /// **'Traveler View Simulator'**
  String get uiTravelerViewSimulator;

  /// No description provided for @uiTravelersDiscoverMemorableTripsAgenciesCreateAnd.
  ///
  /// In en, this message translates to:
  /// **'Travelers discover memorable trips. Agencies create and manage them. Safra brings both sides together across Algeria.'**
  String get uiTravelersDiscoverMemorableTripsAgenciesCreateAnd;

  /// No description provided for @uiTrip.
  ///
  /// In en, this message translates to:
  /// **'trip'**
  String get uiTrip;

  /// No description provided for @uiTrip2.
  ///
  /// In en, this message translates to:
  /// **'Trip'**
  String get uiTrip2;

  /// No description provided for @uiTripAnnouncements.
  ///
  /// In en, this message translates to:
  /// **'Trip announcements'**
  String get uiTripAnnouncements;

  /// No description provided for @uiTripAnnouncements2.
  ///
  /// In en, this message translates to:
  /// **'Trip Announcements'**
  String get uiTripAnnouncements2;

  /// No description provided for @uiTripCancelled.
  ///
  /// In en, this message translates to:
  /// **'Trip cancelled'**
  String get uiTripCancelled;

  /// No description provided for @uiTripDetails.
  ///
  /// In en, this message translates to:
  /// **'Trip Details'**
  String get uiTripDetails;

  /// No description provided for @uiTripDetailsUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Trip details unavailable'**
  String get uiTripDetailsUnavailable;

  /// No description provided for @uiTripHasStarted.
  ///
  /// In en, this message translates to:
  /// **'Trip has started'**
  String get uiTripHasStarted;

  /// No description provided for @uiTripManagement.
  ///
  /// In en, this message translates to:
  /// **'Trip management'**
  String get uiTripManagement;

  /// No description provided for @uiTripMedia.
  ///
  /// In en, this message translates to:
  /// **'Trip media'**
  String get uiTripMedia;

  /// No description provided for @uiTripNotFound.
  ///
  /// In en, this message translates to:
  /// **'Trip not found'**
  String get uiTripNotFound;

  /// No description provided for @uiTripPublished.
  ///
  /// In en, this message translates to:
  /// **'Trip published'**
  String get uiTripPublished;

  /// No description provided for @uiTripRegistration.
  ///
  /// In en, this message translates to:
  /// **'Trip Registration'**
  String get uiTripRegistration;

  /// No description provided for @uiTripTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip title'**
  String get uiTripTitle;

  /// No description provided for @uiTripsPublishedByTravelAgencies.
  ///
  /// In en, this message translates to:
  /// **'Trips published by travel agencies'**
  String get uiTripsPublishedByTravelAgencies;

  /// No description provided for @uiTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get uiTryAgain;

  /// No description provided for @uiUnableToChangeReservationStatusPleaseTry.
  ///
  /// In en, this message translates to:
  /// **'Unable to change reservation status. Please try again.'**
  String get uiUnableToChangeReservationStatusPleaseTry;

  /// No description provided for @uiUnableToLeaveTheWaitingList.
  ///
  /// In en, this message translates to:
  /// **'Unable to leave the waiting list.'**
  String get uiUnableToLeaveTheWaitingList;

  /// No description provided for @uiUnableToLoadReservationRetry.
  ///
  /// In en, this message translates to:
  /// **'Unable to load reservation. Retry'**
  String get uiUnableToLoadReservationRetry;

  /// No description provided for @uiUnableToLoadReservationsCheckYourConnection.
  ///
  /// In en, this message translates to:
  /// **'Unable to load reservations. Check your connection and retry.'**
  String get uiUnableToLoadReservationsCheckYourConnection;

  /// No description provided for @uiUnableToLoadTheAgencyRegistrationForm.
  ///
  /// In en, this message translates to:
  /// **'Unable to load the agency registration form.'**
  String get uiUnableToLoadTheAgencyRegistrationForm;

  /// No description provided for @uiUnableToLoadThisReservationPleaseSign.
  ///
  /// In en, this message translates to:
  /// **'Unable to load this reservation. Please sign in or retry.'**
  String get uiUnableToLoadThisReservationPleaseSign;

  /// No description provided for @uiUnableToLoadTripFiltersCheckYour.
  ///
  /// In en, this message translates to:
  /// **'Unable to load trip filters. Check your connection and retry.'**
  String get uiUnableToLoadTripFiltersCheckYour;

  /// No description provided for @uiUnableToSignInPleaseTryAgain.
  ///
  /// In en, this message translates to:
  /// **'Unable to sign in. Please try again.'**
  String get uiUnableToSignInPleaseTryAgain;

  /// No description provided for @uiUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Unavailable'**
  String get uiUnavailable;

  /// No description provided for @uiUnread.
  ///
  /// In en, this message translates to:
  /// **'Unread'**
  String get uiUnread;

  /// No description provided for @uiUnverified.
  ///
  /// In en, this message translates to:
  /// **'unverified'**
  String get uiUnverified;

  /// No description provided for @uiUpdateTripDetails.
  ///
  /// In en, this message translates to:
  /// **'Update trip details'**
  String get uiUpdateTripDetails;

  /// No description provided for @uiUploadCover.
  ///
  /// In en, this message translates to:
  /// **'Upload cover'**
  String get uiUploadCover;

  /// No description provided for @uiUploadFailedCheckYourConnectionAndTry.
  ///
  /// In en, this message translates to:
  /// **'Upload failed. Check your connection and try again.'**
  String get uiUploadFailedCheckYourConnectionAndTry;

  /// No description provided for @uiUploading.
  ///
  /// In en, this message translates to:
  /// **'Uploading...'**
  String get uiUploading;

  /// No description provided for @uiUrl.
  ///
  /// In en, this message translates to:
  /// **'url'**
  String get uiUrl;

  /// No description provided for @uiUseAValidDateInYyyyMm.
  ///
  /// In en, this message translates to:
  /// **'Use a valid date in YYYY-MM-DD format.'**
  String get uiUseAValidDateInYyyyMm;

  /// No description provided for @uiUseAtLeast12Characters.
  ///
  /// In en, this message translates to:
  /// **'Use at least 12 characters'**
  String get uiUseAtLeast12Characters;

  /// No description provided for @uiUseAtLeast6Characters.
  ///
  /// In en, this message translates to:
  /// **'Use at least 6 characters'**
  String get uiUseAtLeast6Characters;

  /// No description provided for @uiUse6To128Characters.
  ///
  /// In en, this message translates to:
  /// **'Use 6 to 128 characters'**
  String get uiUse6To128Characters;

  /// No description provided for @uiUseAtMost128Characters.
  ///
  /// In en, this message translates to:
  /// **'Use at most 128 characters'**
  String get uiUseAtMost128Characters;

  /// No description provided for @uiUseAtMost160CharactersForYour.
  ///
  /// In en, this message translates to:
  /// **'Use at most 160 characters for your full name'**
  String get uiUseAtMost160CharactersForYour;

  /// No description provided for @uiUseInternationalFormatForExample213555123456.
  ///
  /// In en, this message translates to:
  /// **'Use international format, for example +213555123456'**
  String get uiUseInternationalFormatForExample213555123456;

  /// No description provided for @uiUseInternationalFormatForExample2135551234562.
  ///
  /// In en, this message translates to:
  /// **'Use international format, for example +213555123456.'**
  String get uiUseInternationalFormatForExample2135551234562;

  /// No description provided for @uiUseInternationalPhoneFormat.
  ///
  /// In en, this message translates to:
  /// **'Use international phone format.'**
  String get uiUseInternationalPhoneFormat;

  /// No description provided for @uiValue.
  ///
  /// In en, this message translates to:
  /// **'value'**
  String get uiValue;

  /// No description provided for @uiVerified.
  ///
  /// In en, this message translates to:
  /// **'verified'**
  String get uiVerified;

  /// No description provided for @uiViewAll.
  ///
  /// In en, this message translates to:
  /// **'View all'**
  String get uiViewAll;

  /// No description provided for @uiViewConfirmedTravelers.
  ///
  /// In en, this message translates to:
  /// **'View confirmed travelers'**
  String get uiViewConfirmedTravelers;

  /// No description provided for @uiViewTheFifoWaitingQueue.
  ///
  /// In en, this message translates to:
  /// **'View the FIFO waiting queue'**
  String get uiViewTheFifoWaitingQueue;

  /// No description provided for @uiViewTripReservationDetails.
  ///
  /// In en, this message translates to:
  /// **'View trip & reservation details'**
  String get uiViewTripReservationDetails;

  /// No description provided for @uiVisibility.
  ///
  /// In en, this message translates to:
  /// **'visibility'**
  String get uiVisibility;

  /// No description provided for @uiWaitForUploadsToFinish.
  ///
  /// In en, this message translates to:
  /// **'Wait for uploads to finish.'**
  String get uiWaitForUploadsToFinish;

  /// No description provided for @uiWaitingList.
  ///
  /// In en, this message translates to:
  /// **'Waiting List'**
  String get uiWaitingList;

  /// No description provided for @uiWaitingListQueue.
  ///
  /// In en, this message translates to:
  /// **'Waiting List Queue'**
  String get uiWaitingListQueue;

  /// No description provided for @uiWaitlisted.
  ///
  /// In en, this message translates to:
  /// **'Waitlisted'**
  String get uiWaitlisted;

  /// No description provided for @uiSingleChoice.
  ///
  /// In en, this message translates to:
  /// **'single_choice'**
  String get uiSingleChoice;

  /// No description provided for @uiMultipleChoice.
  ///
  /// In en, this message translates to:
  /// **'multiple_choice'**
  String get uiMultipleChoice;

  /// No description provided for @uiWaitlisted2.
  ///
  /// In en, this message translates to:
  /// **'waitlisted'**
  String get uiWaitlisted2;

  /// No description provided for @uiWebp.
  ///
  /// In en, this message translates to:
  /// **'webp'**
  String get uiWebp;

  /// No description provided for @uiWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get uiWebsite;

  /// No description provided for @uiWebsiteUrl.
  ///
  /// In en, this message translates to:
  /// **'Website URL'**
  String get uiWebsiteUrl;

  /// No description provided for @uiWelcomeBack.
  ///
  /// In en, this message translates to:
  /// **'Welcome back'**
  String get uiWelcomeBack;

  /// No description provided for @uiWhereToBegin.
  ///
  /// In en, this message translates to:
  /// **'Where to begin'**
  String get uiWhereToBegin;

  /// No description provided for @uiWilaya.
  ///
  /// In en, this message translates to:
  /// **'Wilaya'**
  String get uiWilaya;

  /// No description provided for @uiWilayaOfResidence.
  ///
  /// In en, this message translates to:
  /// **'Wilaya of residence'**
  String get uiWilayaOfResidence;

  /// No description provided for @uiWilayas.
  ///
  /// In en, this message translates to:
  /// **'wilayas'**
  String get uiWilayas;

  /// No description provided for @uiWithdraw.
  ///
  /// In en, this message translates to:
  /// **'Withdraw'**
  String get uiWithdraw;

  /// No description provided for @uiWithdrawReservation.
  ///
  /// In en, this message translates to:
  /// **'Withdraw Reservation?'**
  String get uiWithdrawReservation;

  /// No description provided for @uiYouHaveNoNotificationsYet.
  ///
  /// In en, this message translates to:
  /// **'You have no notifications yet.'**
  String get uiYouHaveNoNotificationsYet;

  /// No description provided for @uiYouLeftTheWaitingList.
  ///
  /// In en, this message translates to:
  /// **'You left the waiting list'**
  String get uiYouLeftTheWaitingList;

  /// No description provided for @uiYouExampleCom.
  ///
  /// In en, this message translates to:
  /// **'you@example.com'**
  String get uiYouExampleCom;

  /// No description provided for @uiYourRequests.
  ///
  /// In en, this message translates to:
  /// **'Your requests'**
  String get uiYourRequests;

  /// No description provided for @uiYourReservationWillStayConfirmedUntilThe.
  ///
  /// In en, this message translates to:
  /// **'Your reservation will stay confirmed until the agency approves your cancellation request.'**
  String get uiYourReservationWillStayConfirmedUntilThe;

  /// No description provided for @uiYourSafraJourneyStartsHere.
  ///
  /// In en, this message translates to:
  /// **'YOUR SAFRA JOURNEY STARTS HERE'**
  String get uiYourSafraJourneyStartsHere;

  /// No description provided for @uiYourTrip.
  ///
  /// In en, this message translates to:
  /// **'Your trip'**
  String get uiYourTrip;

  /// No description provided for @tripCategorySahara.
  ///
  /// In en, this message translates to:
  /// **'Sahara'**
  String get tripCategorySahara;

  /// No description provided for @tripCategoryHiking.
  ///
  /// In en, this message translates to:
  /// **'Hiking'**
  String get tripCategoryHiking;

  /// No description provided for @tripCategoryCamping.
  ///
  /// In en, this message translates to:
  /// **'Camping'**
  String get tripCategoryCamping;

  /// No description provided for @tripCategoryCultural.
  ///
  /// In en, this message translates to:
  /// **'Cultural'**
  String get tripCategoryCultural;

  /// No description provided for @tripCategoryBeach.
  ///
  /// In en, this message translates to:
  /// **'Beach'**
  String get tripCategoryBeach;

  /// No description provided for @tripCategoryFamily.
  ///
  /// In en, this message translates to:
  /// **'Family'**
  String get tripCategoryFamily;

  /// No description provided for @tripCategorySchool.
  ///
  /// In en, this message translates to:
  /// **'School'**
  String get tripCategorySchool;

  /// No description provided for @tripCategoryOthers.
  ///
  /// In en, this message translates to:
  /// **'Others'**
  String get tripCategoryOthers;

  /// No description provided for @tripCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 trip} other{{count} trips}}'**
  String tripCount(int count);

  /// No description provided for @dayCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 day} other{{count} days}}'**
  String dayCount(int count);

  /// No description provided for @travelerCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 traveler} other{{count} travelers}}'**
  String travelerCount(int count);

  /// No description provided for @participantCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 participant} other{{count} participants}}'**
  String participantCount(int count);

  /// No description provided for @spotCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 spot} other{{count} spots}}'**
  String spotCount(int count);

  /// No description provided for @placeCount.
  ///
  /// In en, this message translates to:
  /// **'{count, plural, =1{1 place} other{{count} places}}'**
  String placeCount(int count);

  /// No description provided for @availablePlaces.
  ///
  /// In en, this message translates to:
  /// **'{available} of {total} places available'**
  String availablePlaces(int available, int total);

  /// No description provided for @pricePerTraveler.
  ///
  /// In en, this message translates to:
  /// **'{price} DZD / traveler'**
  String pricePerTraveler(String price);

  /// No description provided for @pricePerPerson.
  ///
  /// In en, this message translates to:
  /// **'{price} DZD / person'**
  String pricePerPerson(String price);

  /// No description provided for @pricePerTravelerLong.
  ///
  /// In en, this message translates to:
  /// **'{price} DZD per traveler'**
  String pricePerTravelerLong(String price);

  /// No description provided for @companionNumber.
  ///
  /// In en, this message translates to:
  /// **'Companion {number}'**
  String companionNumber(int number);

  /// No description provided for @goodMorningName.
  ///
  /// In en, this message translates to:
  /// **'Good morning, {name}'**
  String goodMorningName(String name);

  /// No description provided for @requestCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Requests'**
  String requestCount(int count);

  /// No description provided for @confirmedTravelerCount.
  ///
  /// In en, this message translates to:
  /// **'{count} Confirmed Travelers'**
  String confirmedTravelerCount(int count);

  /// No description provided for @attachmentCount.
  ///
  /// In en, this message translates to:
  /// **'{count} attachment(s) submitted'**
  String attachmentCount(int count);

  /// No description provided for @reservationReference.
  ///
  /// In en, this message translates to:
  /// **'Reference: {code}'**
  String reservationReference(String code);

  /// No description provided for @bookingReference.
  ///
  /// In en, this message translates to:
  /// **'Booking reference: {code}'**
  String bookingReference(String code);

  /// No description provided for @reservationStatus.
  ///
  /// In en, this message translates to:
  /// **'Status: {status}'**
  String reservationStatus(String status);

  /// No description provided for @agencyStatus.
  ///
  /// In en, this message translates to:
  /// **'Agency status: {status}'**
  String agencyStatus(String status);

  /// No description provided for @departureRoute.
  ///
  /// In en, this message translates to:
  /// **'{departure} to {destination} · {days} days'**
  String departureRoute(String departure, String destination, int days);

  /// No description provided for @placeAvailable.
  ///
  /// In en, this message translates to:
  /// **'{count} places left'**
  String placeAvailable(int count);

  /// No description provided for @meetingPoint.
  ///
  /// In en, this message translates to:
  /// **'Meeting point: {location}'**
  String meetingPoint(String location);

  /// No description provided for @agencyNameLabel.
  ///
  /// In en, this message translates to:
  /// **'Agency: {name}'**
  String agencyNameLabel(String name);

  /// No description provided for @destinationLabel.
  ///
  /// In en, this message translates to:
  /// **'Destination: {name}'**
  String destinationLabel(String name);

  /// No description provided for @startsLabel.
  ///
  /// In en, this message translates to:
  /// **'Starts: {date}'**
  String startsLabel(String date);

  /// No description provided for @endsLabel.
  ///
  /// In en, this message translates to:
  /// **'Ends: {date}'**
  String endsLabel(String date);

  /// No description provided for @durationLabel.
  ///
  /// In en, this message translates to:
  /// **'Duration: {days} days'**
  String durationLabel(int days);

  /// No description provided for @pricePerTravelerLabel.
  ///
  /// In en, this message translates to:
  /// **'Price per traveler: {price} DZD'**
  String pricePerTravelerLabel(String price);

  /// No description provided for @fieldRequired.
  ///
  /// In en, this message translates to:
  /// **'{field} is required.'**
  String fieldRequired(String field);

  /// No description provided for @minimumValue.
  ///
  /// In en, this message translates to:
  /// **'Minimum: {value}'**
  String minimumValue(String value);

  /// No description provided for @maximumValue.
  ///
  /// In en, this message translates to:
  /// **'Maximum: {value}'**
  String maximumValue(String value);

  /// No description provided for @minimumLength.
  ///
  /// In en, this message translates to:
  /// **'Enter at least {count} characters.'**
  String minimumLength(int count);

  /// No description provided for @maximumLength.
  ///
  /// In en, this message translates to:
  /// **'Enter at most {count} characters.'**
  String maximumLength(int count);

  /// No description provided for @fileLimit.
  ///
  /// In en, this message translates to:
  /// **'This question allows at most {count} file(s).'**
  String fileLimit(int count);

  /// No description provided for @enterField.
  ///
  /// In en, this message translates to:
  /// **'Enter {field}'**
  String enterField(String field);

  /// No description provided for @selectField.
  ///
  /// In en, this message translates to:
  /// **'Select {field}'**
  String selectField(String field);

  /// No description provided for @uploadedAttachment.
  ///
  /// In en, this message translates to:
  /// **'Uploaded attachment {number}'**
  String uploadedAttachment(int number);

  /// No description provided for @enterFirstName.
  ///
  /// In en, this message translates to:
  /// **'Enter your first name'**
  String get enterFirstName;

  /// No description provided for @enterLastName.
  ///
  /// In en, this message translates to:
  /// **'Enter your last name'**
  String get enterLastName;

  /// No description provided for @newExpeditionStep.
  ///
  /// In en, this message translates to:
  /// **'New Expedition (1/3)'**
  String get newExpeditionStep;

  /// No description provided for @helpBody.
  ///
  /// In en, this message translates to:
  /// **'Safra connects travelers with domestic trip organizers in Algeria.\n\nReservation requests are reviewed manually by the agency. Pending requests do not hold seats.\n\nConfirmed travelers can read one-way trip announcements. There is no participant chat.\n\nSafra does not process trip payments or refunds in the app.\n\nProfile changes require a connection. Push notifications can be enabled in device settings.'**
  String get helpBody;

  /// No description provided for @submittedOn.
  ///
  /// In en, this message translates to:
  /// **'Submitted {date}'**
  String submittedOn(String date);

  /// No description provided for @departureCountdown.
  ///
  /// In en, this message translates to:
  /// **'Departure in {days} days and {hours} hours'**
  String departureCountdown(int days, int hours);

  /// No description provided for @requestSentCount.
  ///
  /// In en, this message translates to:
  /// **'Your request for {count} participants has been sent to the agency for manual review.'**
  String requestSentCount(int count);

  /// No description provided for @requestApprovalSpots.
  ///
  /// In en, this message translates to:
  /// **'Approve request ({count} spots)'**
  String requestApprovalSpots(int count);

  /// No description provided for @reserveSeats.
  ///
  /// In en, this message translates to:
  /// **'Reserve {count} seats for {code}?'**
  String reserveSeats(int count, String code);

  /// No description provided for @waitQueueSpots.
  ///
  /// In en, this message translates to:
  /// **'{count} spots · Waiting queue'**
  String waitQueueSpots(int count);

  /// No description provided for @reservationWithStatus.
  ///
  /// In en, this message translates to:
  /// **'View your {status} reservation'**
  String reservationWithStatus(String status);

  /// No description provided for @upToTravelers.
  ///
  /// In en, this message translates to:
  /// **'Up to {count} travelers, including you. Each companion answers the same participant questions.'**
  String upToTravelers(int count);

  /// No description provided for @tripPriceRange.
  ///
  /// In en, this message translates to:
  /// **'Published trip prices: {minimum} to {maximum} DZD'**
  String tripPriceRange(String minimum, String maximum);

  /// No description provided for @uiAlgeria.
  ///
  /// In en, this message translates to:
  /// **'Algeria'**
  String get uiAlgeria;

  /// No description provided for @uiDepartureCity.
  ///
  /// In en, this message translates to:
  /// **'Departure city'**
  String get uiDepartureCity;

  /// No description provided for @uiDestinationCity.
  ///
  /// In en, this message translates to:
  /// **'Destination city'**
  String get uiDestinationCity;

  /// No description provided for @uiDepartureLocation.
  ///
  /// In en, this message translates to:
  /// **'Departure location'**
  String get uiDepartureLocation;

  /// No description provided for @uiDestinationLocation.
  ///
  /// In en, this message translates to:
  /// **'Destination location'**
  String get uiDestinationLocation;

  /// No description provided for @uiDestinationWilaya2.
  ///
  /// In en, this message translates to:
  /// **'Destination Wilaya'**
  String get uiDestinationWilaya2;

  /// No description provided for @uiOptional.
  ///
  /// In en, this message translates to:
  /// **'Optional'**
  String get uiOptional;

  /// No description provided for @uiNoPhone.
  ///
  /// In en, this message translates to:
  /// **'No phone'**
  String get uiNoPhone;

  /// No description provided for @uiQuestion.
  ///
  /// In en, this message translates to:
  /// **'Question'**
  String get uiQuestion;

  /// No description provided for @upToParticipantsPerRequest.
  ///
  /// In en, this message translates to:
  /// **'Up to {count} participants per request'**
  String upToParticipantsPerRequest(int count);

  /// No description provided for @confirmedCapacity.
  ///
  /// In en, this message translates to:
  /// **'{confirmed}/{capacity} confirmed'**
  String confirmedCapacity(int confirmed, int capacity);

  /// No description provided for @participantNumber.
  ///
  /// In en, this message translates to:
  /// **'Participant {number}'**
  String participantNumber(int number);

  /// No description provided for @cancelReservedSeats.
  ///
  /// In en, this message translates to:
  /// **'Cancel {code} and release {count} reserved seat(s)?'**
  String cancelReservedSeats(String code, int count);

  /// No description provided for @nextActionPending.
  ///
  /// In en, this message translates to:
  /// **'Wait for agency review. You may edit or withdraw this request.'**
  String get nextActionPending;

  /// No description provided for @nextActionWaitlisted.
  ///
  /// In en, this message translates to:
  /// **'The agency will contact you if a place becomes available.'**
  String get nextActionWaitlisted;

  /// No description provided for @nextActionConfirmed.
  ///
  /// In en, this message translates to:
  /// **'Your place is confirmed. Check the meeting details before departure.'**
  String get nextActionConfirmed;

  /// No description provided for @nextActionCancellation.
  ///
  /// In en, this message translates to:
  /// **'Awaiting agency approval of your cancellation.'**
  String get nextActionCancellation;

  /// No description provided for @nextActionRejected.
  ///
  /// In en, this message translates to:
  /// **'The agency declined this request.'**
  String get nextActionRejected;

  /// No description provided for @nextActionClosed.
  ///
  /// In en, this message translates to:
  /// **'This reservation is closed.'**
  String get nextActionClosed;

  /// No description provided for @uiUnableVerifySession.
  ///
  /// In en, this message translates to:
  /// **'Unable to verify your session. Check your connection.'**
  String get uiUnableVerifySession;

  /// No description provided for @uiSessionExpired.
  ///
  /// In en, this message translates to:
  /// **'Your session has expired.'**
  String get uiSessionExpired;

  /// No description provided for @uiSessionRefreshFailed.
  ///
  /// In en, this message translates to:
  /// **'Your session could not be refreshed.'**
  String get uiSessionRefreshFailed;

  /// No description provided for @uiRequestCouldNotBeCompleted.
  ///
  /// In en, this message translates to:
  /// **'The request could not be completed.'**
  String get uiRequestCouldNotBeCompleted;

  /// No description provided for @uiCancellationRequestSubmitted.
  ///
  /// In en, this message translates to:
  /// **'Cancellation request submitted'**
  String get uiCancellationRequestSubmitted;

  /// No description provided for @uiReservationCancelled.
  ///
  /// In en, this message translates to:
  /// **'Reservation cancelled'**
  String get uiReservationCancelled;

  /// No description provided for @uiReservationWaitlisted.
  ///
  /// In en, this message translates to:
  /// **'Reservation waitlisted'**
  String get uiReservationWaitlisted;

  /// No description provided for @uiReservationCancellationApproved.
  ///
  /// In en, this message translates to:
  /// **'Reservation cancellation approved'**
  String get uiReservationCancellationApproved;

  /// No description provided for @uiNewReservationRequest.
  ///
  /// In en, this message translates to:
  /// **'New reservation request'**
  String get uiNewReservationRequest;

  /// No description provided for @statusCancelledByTraveler.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by traveler'**
  String get statusCancelledByTraveler;

  /// No description provided for @statusCancelledByAgency.
  ///
  /// In en, this message translates to:
  /// **'Cancelled by agency'**
  String get statusCancelledByAgency;

  /// No description provided for @notificationTripCancelled.
  ///
  /// In en, this message translates to:
  /// **'The trip \'{trip}\' has been cancelled by the agency.'**
  String notificationTripCancelled(String trip);

  /// No description provided for @notificationTripCancelledByAgency.
  ///
  /// In en, this message translates to:
  /// **'{agency} cancelled the trip \'{trip}\'.'**
  String notificationTripCancelledByAgency(String agency, String trip);

  /// No description provided for @notificationTravelerRequest.
  ///
  /// In en, this message translates to:
  /// **'{traveler} requested a place on {trip}.'**
  String notificationTravelerRequest(String traveler, String trip);

  /// No description provided for @notificationTravelerCancellationRequest.
  ///
  /// In en, this message translates to:
  /// **'{traveler} requested to cancel a reservation for {trip}.'**
  String notificationTravelerCancellationRequest(String traveler, String trip);

  /// No description provided for @notificationAgencyConfirmed.
  ///
  /// In en, this message translates to:
  /// **'{agency} confirmed your reservation for {trip}.'**
  String notificationAgencyConfirmed(String agency, String trip);

  /// No description provided for @notificationAgencyDeclined.
  ///
  /// In en, this message translates to:
  /// **'{agency} declined your reservation for {trip}.'**
  String notificationAgencyDeclined(String agency, String trip);

  /// No description provided for @notificationAgencyWaitlisted.
  ///
  /// In en, this message translates to:
  /// **'{agency} waitlisted your reservation for {trip}.'**
  String notificationAgencyWaitlisted(String agency, String trip);

  /// No description provided for @notificationAgencyCancellationApproved.
  ///
  /// In en, this message translates to:
  /// **'{agency} approved cancellation of your reservation for {trip}.'**
  String notificationAgencyCancellationApproved(String agency, String trip);

  /// No description provided for @notificationReason.
  ///
  /// In en, this message translates to:
  /// **'Reason: {reason}'**
  String notificationReason(String reason);

  /// No description provided for @notificationCancellationSubmitted.
  ///
  /// In en, this message translates to:
  /// **'A cancellation request was submitted for {trip}.'**
  String notificationCancellationSubmitted(String trip);

  /// No description provided for @notificationReservationCancelled.
  ///
  /// In en, this message translates to:
  /// **'Your reservation for {trip} was cancelled.'**
  String notificationReservationCancelled(String trip);

  /// No description provided for @notificationReservationStatus.
  ///
  /// In en, this message translates to:
  /// **'Your reservation for {trip} is now {status}.'**
  String notificationReservationStatus(String trip, String status);

  /// No description provided for @notificationNewRequest.
  ///
  /// In en, this message translates to:
  /// **'{code} was submitted for {trip}.'**
  String notificationNewRequest(String code, String trip);

  /// No description provided for @createAccountType.
  ///
  /// In en, this message translates to:
  /// **'Create a {type} account'**
  String createAccountType(String type);

  /// No description provided for @integrationOffline.
  ///
  /// In en, this message translates to:
  /// **'You\'re offline'**
  String get integrationOffline;

  /// No description provided for @integrationSavedInformation.
  ///
  /// In en, this message translates to:
  /// **'Showing previously saved information.'**
  String get integrationSavedInformation;

  /// No description provided for @integrationBackendUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Safra can\'t connect right now'**
  String get integrationBackendUnavailable;

  /// No description provided for @integrationSynchronizing.
  ///
  /// In en, this message translates to:
  /// **'Synchronizing your information...'**
  String get integrationSynchronizing;

  /// No description provided for @integrationCacheEmpty.
  ///
  /// In en, this message translates to:
  /// **'This information hasn\'t been saved on your device yet. Connect to the internet to load it.'**
  String get integrationCacheEmpty;

  /// No description provided for @integrationCacheMiss.
  ///
  /// In en, this message translates to:
  /// **'This information has not been saved on this device. Connect to the internet to load it.'**
  String get integrationCacheMiss;

  /// No description provided for @integrationBackOnlineUpdated.
  ///
  /// In en, this message translates to:
  /// **'You\'re back online. Information updated.'**
  String get integrationBackOnlineUpdated;

  /// No description provided for @integrationBackOnline.
  ///
  /// In en, this message translates to:
  /// **'You\'re back online.'**
  String get integrationBackOnline;

  /// No description provided for @integrationOfflineAction.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to complete this action.'**
  String get integrationOfflineAction;

  /// No description provided for @integrationAttachmentOffline.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to open or download this attachment.'**
  String get integrationAttachmentOffline;

  /// No description provided for @integrationNoPreview.
  ///
  /// In en, this message translates to:
  /// **'No preview is available for this file type. Use Download instead.'**
  String get integrationNoPreview;

  /// No description provided for @integrationNoOpenApp.
  ///
  /// In en, this message translates to:
  /// **'No app can open this file. Use Download instead.'**
  String get integrationNoOpenApp;

  /// No description provided for @integrationTapToOpen.
  ///
  /// In en, this message translates to:
  /// **'Tap to open'**
  String get integrationTapToOpen;

  /// No description provided for @integrationDownloadAttachment.
  ///
  /// In en, this message translates to:
  /// **'Download attachment'**
  String get integrationDownloadAttachment;

  /// No description provided for @integrationAttachmentForbidden.
  ///
  /// In en, this message translates to:
  /// **'You do not have access to this attachment.'**
  String get integrationAttachmentForbidden;

  /// No description provided for @integrationAttachmentMissing.
  ///
  /// In en, this message translates to:
  /// **'This attachment is no longer available.'**
  String get integrationAttachmentMissing;

  /// No description provided for @integrationAttachmentError.
  ///
  /// In en, this message translates to:
  /// **'Could not open the attachment. Check your connection and try again.'**
  String get integrationAttachmentError;

  /// No description provided for @integrationPublishChanges.
  ///
  /// In en, this message translates to:
  /// **'Publish changes to update questions for new reservations.'**
  String get integrationPublishChanges;

  /// No description provided for @integrationSaveDraft.
  ///
  /// In en, this message translates to:
  /// **'Save draft'**
  String get integrationSaveDraft;

  /// No description provided for @integrationAgencyProfileOptional.
  ///
  /// In en, this message translates to:
  /// **'Agency profile (optional)'**
  String get integrationAgencyProfileOptional;

  /// No description provided for @integrationAgencyDescription.
  ///
  /// In en, this message translates to:
  /// **'Agency description'**
  String get integrationAgencyDescription;

  /// No description provided for @integrationPhoneExample.
  ///
  /// In en, this message translates to:
  /// **'Example +213555123456'**
  String get integrationPhoneExample;

  /// No description provided for @integrationSavedTripWarning.
  ///
  /// In en, this message translates to:
  /// **'Saved trip details. Places and prices may have changed. Connect before requesting a place.'**
  String get integrationSavedTripWarning;

  /// No description provided for @integrationMarkReadOffline.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to mark notifications as read.'**
  String get integrationMarkReadOffline;

  /// No description provided for @integrationVerifySessionOffline.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to verify your session or sign in.'**
  String get integrationVerifySessionOffline;

  /// No description provided for @integrationImageDisplayError.
  ///
  /// In en, this message translates to:
  /// **'This image could not be displayed.'**
  String get integrationImageDisplayError;

  /// No description provided for @integrationPushRegistrationPending.
  ///
  /// In en, this message translates to:
  /// **'Setting up notifications. Safra will retry automatically.'**
  String get integrationPushRegistrationPending;

  /// No description provided for @integrationLastSynced.
  ///
  /// In en, this message translates to:
  /// **'Last synchronized {day} at {time}'**
  String integrationLastSynced(String day, String time);

  /// No description provided for @integrationToday.
  ///
  /// In en, this message translates to:
  /// **'today'**
  String get integrationToday;

  /// No description provided for @integrationSavedTripCount.
  ///
  /// In en, this message translates to:
  /// **'{count} saved trips'**
  String integrationSavedTripCount(int count);

  /// No description provided for @registrationVerifyTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your email'**
  String get registrationVerifyTitle;

  /// No description provided for @registrationVerifySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Enter the six-digit code to finish creating your Safra account.'**
  String get registrationVerifySubtitle;

  /// No description provided for @registrationOtpLabel.
  ///
  /// In en, this message translates to:
  /// **'Six-digit verification code'**
  String get registrationOtpLabel;

  /// No description provided for @registrationVerifyAction.
  ///
  /// In en, this message translates to:
  /// **'Verify email'**
  String get registrationVerifyAction;

  /// No description provided for @registrationVerifying.
  ///
  /// In en, this message translates to:
  /// **'Verifying…'**
  String get registrationVerifying;

  /// No description provided for @registrationSending.
  ///
  /// In en, this message translates to:
  /// **'Requesting a code…'**
  String get registrationSending;

  /// No description provided for @registrationChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking your registration…'**
  String get registrationChecking;

  /// No description provided for @registrationResend.
  ///
  /// In en, this message translates to:
  /// **'Resend code'**
  String get registrationResend;

  /// No description provided for @registrationSend.
  ///
  /// In en, this message translates to:
  /// **'Send code'**
  String get registrationSend;

  /// No description provided for @registrationCountdown.
  ///
  /// In en, this message translates to:
  /// **'Resend in {seconds} s'**
  String registrationCountdown(int seconds);

  /// No description provided for @registrationChangeEmail.
  ///
  /// In en, this message translates to:
  /// **'Change email'**
  String get registrationChangeEmail;

  /// No description provided for @registrationRestart.
  ///
  /// In en, this message translates to:
  /// **'Start a new registration'**
  String get registrationRestart;

  /// No description provided for @registrationRefresh.
  ///
  /// In en, this message translates to:
  /// **'Check registration status'**
  String get registrationRefresh;

  /// No description provided for @registrationAccepted.
  ///
  /// In en, this message translates to:
  /// **'Check your inbox and spam folder for the code.'**
  String get registrationAccepted;

  /// No description provided for @registrationPending.
  ///
  /// In en, this message translates to:
  /// **'Your email request is still being processed. Check its status or request another code when available.'**
  String get registrationPending;

  /// No description provided for @registrationDeliveryFailed.
  ///
  /// In en, this message translates to:
  /// **'We couldn’t send the code. Request a new one when available.'**
  String get registrationDeliveryFailed;

  /// No description provided for @registrationDeliveryUncertain.
  ///
  /// In en, this message translates to:
  /// **'Email delivery is unconfirmed. Use the code if it arrives or request another when available.'**
  String get registrationDeliveryUncertain;

  /// No description provided for @registrationChallengeMissing.
  ///
  /// In en, this message translates to:
  /// **'Request a code to continue this registration.'**
  String get registrationChallengeMissing;

  /// No description provided for @registrationOffline.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to verify or request a code.'**
  String get registrationOffline;

  /// No description provided for @registrationUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Registration is temporarily unavailable. Try again.'**
  String get registrationUnavailable;

  /// No description provided for @registrationStorageIssue.
  ///
  /// In en, this message translates to:
  /// **'Keep this screen open. Safra couldn’t save your progress on this device.'**
  String get registrationStorageIssue;

  /// No description provided for @registrationInvalidCode.
  ///
  /// In en, this message translates to:
  /// **'This code is incorrect or no longer valid. Check your latest email.'**
  String get registrationInvalidCode;

  /// No description provided for @registrationNotFound.
  ///
  /// In en, this message translates to:
  /// **'This registration is unavailable. Start a new registration.'**
  String get registrationNotFound;

  /// No description provided for @registrationChallengeChanged.
  ///
  /// In en, this message translates to:
  /// **'The verification code changed. Check your latest email.'**
  String get registrationChallengeChanged;

  /// No description provided for @registrationExpired.
  ///
  /// In en, this message translates to:
  /// **'This registration has expired. Start again to request a new code.'**
  String get registrationExpired;

  /// No description provided for @registrationCancelled.
  ///
  /// In en, this message translates to:
  /// **'This registration was cancelled.'**
  String get registrationCancelled;

  /// No description provided for @registrationCompleted.
  ///
  /// In en, this message translates to:
  /// **'Your account is ready. Sign in to continue.'**
  String get registrationCompleted;

  /// No description provided for @registrationVerified.
  ///
  /// In en, this message translates to:
  /// **'Email verified'**
  String get registrationVerified;

  /// No description provided for @registrationDuplicate.
  ///
  /// In en, this message translates to:
  /// **'An account already uses these contact details. Sign in or check the information you entered.'**
  String get registrationDuplicate;

  /// No description provided for @registrationInvalidEmail.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid email address to continue.'**
  String get registrationInvalidEmail;

  /// No description provided for @registrationInvalidFields.
  ///
  /// In en, this message translates to:
  /// **'Check your registration details and try again.'**
  String get registrationInvalidFields;

  /// No description provided for @registrationConfirmRequired.
  ///
  /// In en, this message translates to:
  /// **'Enter your password again'**
  String get registrationConfirmRequired;

  /// No description provided for @registrationBirthDateInvalid.
  ///
  /// In en, this message translates to:
  /// **'Choose a valid date of birth that is today or earlier'**
  String get registrationBirthDateInvalid;

  /// No description provided for @registrationTravelerMinimumAge.
  ///
  /// In en, this message translates to:
  /// **'You must be at least 12 years old to create an account.'**
  String get registrationTravelerMinimumAge;

  /// No description provided for @registrationAgencyNameTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use at most 180 characters for the agency name'**
  String get registrationAgencyNameTooLong;

  /// No description provided for @registrationCityTooLong.
  ///
  /// In en, this message translates to:
  /// **'Use at most 120 characters for the city'**
  String get registrationCityTooLong;

  /// No description provided for @registrationFieldInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check the value you entered'**
  String get registrationFieldInvalid;

  /// No description provided for @registrationAccountInactive.
  ///
  /// In en, this message translates to:
  /// **'This account is not active.'**
  String get registrationAccountInactive;

  /// No description provided for @registrationWilayaUnselected.
  ///
  /// In en, this message translates to:
  /// **'No wilaya selected'**
  String get registrationWilayaUnselected;

  /// No description provided for @registrationRateLimited.
  ///
  /// In en, this message translates to:
  /// **'Too many requests. Wait and try again.'**
  String get registrationRateLimited;

  /// No description provided for @registrationCooldown.
  ///
  /// In en, this message translates to:
  /// **'Wait for the countdown before resending.'**
  String get registrationCooldown;

  /// No description provided for @registrationExhausted.
  ///
  /// In en, this message translates to:
  /// **'No verification attempts remain. Start a new registration.'**
  String get registrationExhausted;

  /// No description provided for @registrationSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get registrationSignIn;

  /// No description provided for @uiContinueWithGoogle.
  ///
  /// In en, this message translates to:
  /// **'Continue with Google'**
  String get uiContinueWithGoogle;

  /// No description provided for @uiContinueWithEmail.
  ///
  /// In en, this message translates to:
  /// **'Continue with email'**
  String get uiContinueWithEmail;

  /// No description provided for @uiCreateAnAccountWithEmail.
  ///
  /// In en, this message translates to:
  /// **'Create an account with email'**
  String get uiCreateAnAccountWithEmail;

  /// No description provided for @uiSignInWithEmail.
  ///
  /// In en, this message translates to:
  /// **'Sign in with email'**
  String get uiSignInWithEmail;

  /// No description provided for @uiChooseHowToContinue.
  ///
  /// In en, this message translates to:
  /// **'Choose how you want to continue.'**
  String get uiChooseHowToContinue;

  /// No description provided for @uiGoogleSignInCouldNotBeCompleted.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in could not be completed.'**
  String get uiGoogleSignInCouldNotBeCompleted;

  /// No description provided for @uiSignInWithYourSafraPasswordToLinkGoogle.
  ///
  /// In en, this message translates to:
  /// **'Sign in with your Safra password to link Google.'**
  String get uiSignInWithYourSafraPasswordToLinkGoogle;

  /// No description provided for @uiGoogleSignInExpired.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in expired. Please try again.'**
  String get uiGoogleSignInExpired;

  /// No description provided for @uiVerifiedGoogleRequired.
  ///
  /// In en, this message translates to:
  /// **'A verified Google account is required.'**
  String get uiVerifiedGoogleRequired;

  /// No description provided for @uiGoogleUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Google sign-in is temporarily unavailable.'**
  String get uiGoogleUnavailable;

  /// No description provided for @uiGoogleAccountMismatch.
  ///
  /// In en, this message translates to:
  /// **'Google account does not match this Safra account.'**
  String get uiGoogleAccountMismatch;

  /// No description provided for @uiGoogleEmailMismatch.
  ///
  /// In en, this message translates to:
  /// **'Use the Google account with the same email address.'**
  String get uiGoogleEmailMismatch;

  /// No description provided for @uiGoogleLinkConflict.
  ///
  /// In en, this message translates to:
  /// **'This Google account is linked to another Safra account.'**
  String get uiGoogleLinkConflict;

  /// No description provided for @uiGoogleLinkFailed.
  ///
  /// In en, this message translates to:
  /// **'Google linking could not be completed.'**
  String get uiGoogleLinkFailed;

  /// No description provided for @uiGoogleLinkUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This email already belongs to a Safra account without a password. Contact support to recover it.'**
  String get uiGoogleLinkUnavailable;

  /// No description provided for @uiGoogleAlreadyRegistered.
  ///
  /// In en, this message translates to:
  /// **'This Google account is already registered.'**
  String get uiGoogleAlreadyRegistered;

  /// No description provided for @uiChooseGoogleAgain.
  ///
  /// In en, this message translates to:
  /// **'Choose your Google account again.'**
  String get uiChooseGoogleAgain;

  /// No description provided for @googleMailboxVerificationRequired.
  ///
  /// In en, this message translates to:
  /// **'Verify this email with a Safra code first. Then sign in with Google and enter your Safra password to link it.'**
  String get googleMailboxVerificationRequired;

  /// No description provided for @qrPassTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip tickets'**
  String get qrPassTitle;

  /// No description provided for @qrPassOpen.
  ///
  /// In en, this message translates to:
  /// **'View trip tickets'**
  String get qrPassOpen;

  /// No description provided for @qrPassHint.
  ///
  /// In en, this message translates to:
  /// **'Show each person\'s ticket at check-in.'**
  String get qrPassHint;

  /// No description provided for @qrPassSuspended.
  ///
  /// In en, this message translates to:
  /// **'Trip tickets are suspended while cancellation is requested.'**
  String get qrPassSuspended;

  /// No description provided for @qrPassExpired.
  ///
  /// In en, this message translates to:
  /// **'These trip tickets expired when the trip ended.'**
  String get qrPassExpired;

  /// No description provided for @qrPassInactive.
  ///
  /// In en, this message translates to:
  /// **'Trip tickets are unavailable for this reservation or trip.'**
  String get qrPassInactive;

  /// No description provided for @qrPassSave.
  ///
  /// In en, this message translates to:
  /// **'Save ticket to gallery'**
  String get qrPassSave;

  /// No description provided for @qrPassShare.
  ///
  /// In en, this message translates to:
  /// **'Share ticket'**
  String get qrPassShare;

  /// No description provided for @qrPassSaveShort.
  ///
  /// In en, this message translates to:
  /// **'Save'**
  String get qrPassSaveShort;

  /// No description provided for @qrPassShareShort.
  ///
  /// In en, this message translates to:
  /// **'Share'**
  String get qrPassShareShort;

  /// No description provided for @qrPassSaved.
  ///
  /// In en, this message translates to:
  /// **'Ticket saved to your gallery.'**
  String get qrPassSaved;

  /// No description provided for @qrPassSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save this ticket. Check photo access and try again.'**
  String get qrPassSaveFailed;

  /// No description provided for @qrPassShareFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not share this ticket. Try again.'**
  String get qrPassShareFailed;

  /// No description provided for @qrPassLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load trip tickets. Please try again.'**
  String get qrPassLoadFailed;

  /// No description provided for @qrPassServerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Trip tickets are not available yet. You can still view trip details.'**
  String get qrPassServerUnavailable;

  /// No description provided for @qrPassAnnouncementsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open trip announcements. Try again.'**
  String get qrPassAnnouncementsFailed;

  /// No description provided for @qrPassNoCode.
  ///
  /// In en, this message translates to:
  /// **'No QR code is available for this ticket.'**
  String get qrPassNoCode;

  /// No description provided for @detailMeetingPoint.
  ///
  /// In en, this message translates to:
  /// **'Meeting point'**
  String get detailMeetingPoint;

  /// No description provided for @detailPricePerTraveler.
  ///
  /// In en, this message translates to:
  /// **'Price per traveler'**
  String get detailPricePerTraveler;

  /// No description provided for @checkinTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip check-in'**
  String get checkinTitle;

  /// No description provided for @checkinLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load check-in. Check your connection and try again.'**
  String get checkinLoadFailed;

  /// No description provided for @checkinActionFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not update attendance. Please try again.'**
  String get checkinActionFailed;

  /// No description provided for @checkinKeep.
  ///
  /// In en, this message translates to:
  /// **'Keep'**
  String get checkinKeep;

  /// No description provided for @checkinConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm'**
  String get checkinConfirm;

  /// No description provided for @checkinReopen.
  ///
  /// In en, this message translates to:
  /// **'Reopen check-in'**
  String get checkinReopen;

  /// No description provided for @checkinStart.
  ///
  /// In en, this message translates to:
  /// **'Start check-in'**
  String get checkinStart;

  /// No description provided for @checkinScan.
  ///
  /// In en, this message translates to:
  /// **'Scan trip ticket'**
  String get checkinScan;

  /// No description provided for @checkinEndConfirm.
  ///
  /// In en, this message translates to:
  /// **'End check-in for now? You can reopen it before the trip ends.'**
  String get checkinEndConfirm;

  /// No description provided for @checkinEnd.
  ///
  /// In en, this message translates to:
  /// **'End check-in'**
  String get checkinEnd;

  /// No description provided for @checkinRoster.
  ///
  /// In en, this message translates to:
  /// **'Traveler attendance'**
  String get checkinRoster;

  /// No description provided for @checkinSearch.
  ///
  /// In en, this message translates to:
  /// **'Search traveler name'**
  String get checkinSearch;

  /// No description provided for @checkinAll.
  ///
  /// In en, this message translates to:
  /// **'All'**
  String get checkinAll;

  /// No description provided for @checkinPresent.
  ///
  /// In en, this message translates to:
  /// **'Checked in'**
  String get checkinPresent;

  /// No description provided for @checkinAbsent.
  ///
  /// In en, this message translates to:
  /// **'Not checked in'**
  String get checkinAbsent;

  /// No description provided for @checkinEmpty.
  ///
  /// In en, this message translates to:
  /// **'No travelers match this view.'**
  String get checkinEmpty;

  /// No description provided for @checkinPrevious.
  ///
  /// In en, this message translates to:
  /// **'Previous'**
  String get checkinPrevious;

  /// No description provided for @checkinNext.
  ///
  /// In en, this message translates to:
  /// **'Next'**
  String get checkinNext;

  /// No description provided for @checkinUndo.
  ///
  /// In en, this message translates to:
  /// **'Undo check-in'**
  String get checkinUndo;

  /// No description provided for @checkinMark.
  ///
  /// In en, this message translates to:
  /// **'Mark checked in'**
  String get checkinMark;

  /// No description provided for @checkinUndoConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove this person\'s check-in?'**
  String get checkinUndoConfirm;

  /// No description provided for @checkinOpen.
  ///
  /// In en, this message translates to:
  /// **'Check-in is open'**
  String get checkinOpen;

  /// No description provided for @checkinEnded.
  ///
  /// In en, this message translates to:
  /// **'Check-in ended'**
  String get checkinEnded;

  /// No description provided for @checkinNotStarted.
  ///
  /// In en, this message translates to:
  /// **'Check-in has not started'**
  String get checkinNotStarted;

  /// No description provided for @checkinCancelled.
  ///
  /// In en, this message translates to:
  /// **'Trip cancelled'**
  String get checkinCancelled;

  /// No description provided for @checkinExpired.
  ///
  /// In en, this message translates to:
  /// **'Trip ended'**
  String get checkinExpired;

  /// No description provided for @checkinScanSuccess.
  ///
  /// In en, this message translates to:
  /// **'{name} checked in'**
  String checkinScanSuccess(String name);

  /// No description provided for @checkinAlreadyPresent.
  ///
  /// In en, this message translates to:
  /// **'{name} is already checked in'**
  String checkinAlreadyPresent(String name);

  /// No description provided for @checkinInvalid.
  ///
  /// In en, this message translates to:
  /// **'This ticket is invalid or does not belong to this trip.'**
  String get checkinInvalid;

  /// No description provided for @checkinClosed.
  ///
  /// In en, this message translates to:
  /// **'Check-in is closed. Return to the trip to review its status.'**
  String get checkinClosed;

  /// No description provided for @checkinNetworkError.
  ///
  /// In en, this message translates to:
  /// **'Could not verify this ticket. Check your connection and try again.'**
  String get checkinNetworkError;

  /// No description provided for @checkinTorch.
  ///
  /// In en, this message translates to:
  /// **'Toggle light'**
  String get checkinTorch;

  /// No description provided for @checkinSwitchCamera.
  ///
  /// In en, this message translates to:
  /// **'Switch camera'**
  String get checkinSwitchCamera;

  /// No description provided for @checkinCameraError.
  ///
  /// In en, this message translates to:
  /// **'Camera is unavailable. Allow camera access in device settings, or use the attendance list to check in manually.'**
  String get checkinCameraError;

  /// No description provided for @checkinAim.
  ///
  /// In en, this message translates to:
  /// **'Place the trip ticket QR code inside the frame.'**
  String get checkinAim;

  /// No description provided for @checkinNextScan.
  ///
  /// In en, this message translates to:
  /// **'Scan next ticket'**
  String get checkinNextScan;

  /// No description provided for @checkinTicketStatus.
  ///
  /// In en, this message translates to:
  /// **'Checked in'**
  String get checkinTicketStatus;

  /// No description provided for @checkinStartHint.
  ///
  /// In en, this message translates to:
  /// **'Start when your team is ready, even before departure.'**
  String get checkinStartHint;

  /// No description provided for @checkinEndedHint.
  ///
  /// In en, this message translates to:
  /// **'Attendance is paused. You can reopen it before the trip ends.'**
  String get checkinEndedHint;

  /// No description provided for @checkinPrimary.
  ///
  /// In en, this message translates to:
  /// **'Primary traveler'**
  String get checkinPrimary;

  /// No description provided for @checkinCompanion.
  ///
  /// In en, this message translates to:
  /// **'Companion {order}'**
  String checkinCompanion(int order);

  /// No description provided for @checkinUseRoster.
  ///
  /// In en, this message translates to:
  /// **'Use attendance list'**
  String get checkinUseRoster;

  /// No description provided for @idScanTitle.
  ///
  /// In en, this message translates to:
  /// **'Scan ID card'**
  String get idScanTitle;

  /// No description provided for @idScanFront.
  ///
  /// In en, this message translates to:
  /// **'Scan the front of your ID'**
  String get idScanFront;

  /// No description provided for @idScanBack.
  ///
  /// In en, this message translates to:
  /// **'Now scan the back'**
  String get idScanBack;

  /// No description provided for @idScanGuide.
  ///
  /// In en, this message translates to:
  /// **'Place the whole card inside the frame. Avoid glare and hold your phone steady.'**
  String get idScanGuide;

  /// No description provided for @idScanLightOn.
  ///
  /// In en, this message translates to:
  /// **'Turn on camera light'**
  String get idScanLightOn;

  /// No description provided for @idScanLightOff.
  ///
  /// In en, this message translates to:
  /// **'Turn off camera light'**
  String get idScanLightOff;

  /// No description provided for @idScanLightUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera light is unavailable on this device.'**
  String get idScanLightUnavailable;

  /// No description provided for @idScanOpeningCamera.
  ///
  /// In en, this message translates to:
  /// **'Opening camera…'**
  String get idScanOpeningCamera;

  /// No description provided for @idScanCameraUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Camera unavailable. Allow camera access in device settings and try again.'**
  String get idScanCameraUnavailable;

  /// No description provided for @idScanReading.
  ///
  /// In en, this message translates to:
  /// **'Reading your card on this device…'**
  String get idScanReading;

  /// No description provided for @idScanCapture.
  ///
  /// In en, this message translates to:
  /// **'Capture card'**
  String get idScanCapture;

  /// No description provided for @idScanRescan.
  ///
  /// In en, this message translates to:
  /// **'Scan again'**
  String get idScanRescan;

  /// No description provided for @idScanStartOver.
  ///
  /// In en, this message translates to:
  /// **'Start over'**
  String get idScanStartOver;

  /// No description provided for @idScanWrongDocument.
  ///
  /// In en, this message translates to:
  /// **'This does not appear to be an Algerian ID card. Scan both sides again.'**
  String get idScanWrongDocument;

  /// No description provided for @idScanExpired.
  ///
  /// In en, this message translates to:
  /// **'This ID card has expired. A valid card is required.'**
  String get idScanExpired;

  /// No description provided for @idScanInvalidDate.
  ///
  /// In en, this message translates to:
  /// **'The birth date could not be checked. Scan the card again.'**
  String get idScanInvalidDate;

  /// No description provided for @idScanUnreadable.
  ///
  /// In en, this message translates to:
  /// **'Some details could not be read. Check the light and scan both sides again.'**
  String get idScanUnreadable;

  /// No description provided for @idScanRegister.
  ///
  /// In en, this message translates to:
  /// **'Scan your ID card'**
  String get idScanRegister;

  /// No description provided for @idScanOwner.
  ///
  /// In en, this message translates to:
  /// **'Scan the agency owner\'s ID'**
  String get idScanOwner;

  /// No description provided for @idScanPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Your card photos stay on this device and are deleted after scanning.'**
  String get idScanPrivacy;

  /// No description provided for @idScanNames.
  ///
  /// In en, this message translates to:
  /// **'Name read from ID'**
  String get idScanNames;

  /// No description provided for @idScanRequired.
  ///
  /// In en, this message translates to:
  /// **'Scan your ID card before creating your account.'**
  String get idScanRequired;

  /// No description provided for @idScanContinue.
  ///
  /// In en, this message translates to:
  /// **'Continue to owner details'**
  String get idScanContinue;

  /// No description provided for @idScanBackToAgency.
  ///
  /// In en, this message translates to:
  /// **'Back to agency details'**
  String get idScanBackToAgency;

  /// No description provided for @agencyVerificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Verify your agency'**
  String get agencyVerificationTitle;

  /// No description provided for @agencyOwnerDetails.
  ///
  /// In en, this message translates to:
  /// **'Agency owner'**
  String get agencyOwnerDetails;

  /// No description provided for @agencyVerificationVerified.
  ///
  /// In en, this message translates to:
  /// **'Your agency is verified.'**
  String get agencyVerificationVerified;

  /// No description provided for @agencyVerificationPending.
  ///
  /// In en, this message translates to:
  /// **'Your documents are under review. We will update this status after the review.'**
  String get agencyVerificationPending;

  /// No description provided for @agencyVerificationRejected.
  ///
  /// In en, this message translates to:
  /// **'Your documents need changes. Upload new documents to request another review.'**
  String get agencyVerificationRejected;

  /// No description provided for @agencyVerificationUnverified.
  ///
  /// In en, this message translates to:
  /// **'Your trips can be published, but travelers will see that your agency is unverified.'**
  String get agencyVerificationUnverified;

  /// No description provided for @agencyVerificationDocumentType.
  ///
  /// In en, this message translates to:
  /// **'Document type'**
  String get agencyVerificationDocumentType;

  /// No description provided for @agencyVerificationBusinessRegistration.
  ///
  /// In en, this message translates to:
  /// **'Business registration'**
  String get agencyVerificationBusinessRegistration;

  /// No description provided for @agencyVerificationOperatingLicense.
  ///
  /// In en, this message translates to:
  /// **'Operating license'**
  String get agencyVerificationOperatingLicense;

  /// No description provided for @agencyVerificationOther.
  ///
  /// In en, this message translates to:
  /// **'Other supporting document'**
  String get agencyVerificationOther;

  /// No description provided for @agencyVerificationAddDocument.
  ///
  /// In en, this message translates to:
  /// **'Add a document'**
  String get agencyVerificationAddDocument;

  /// No description provided for @agencyVerificationDontRemind.
  ///
  /// In en, this message translates to:
  /// **'Don\'t remind me again'**
  String get agencyVerificationDontRemind;

  /// No description provided for @agencyVerificationRemoveDocument.
  ///
  /// In en, this message translates to:
  /// **'Remove document'**
  String get agencyVerificationRemoveDocument;

  /// No description provided for @agencyVerificationSubmit.
  ///
  /// In en, this message translates to:
  /// **'Submit for review'**
  String get agencyVerificationSubmit;

  /// No description provided for @agencyVerificationFileInvalid.
  ///
  /// In en, this message translates to:
  /// **'Choose a PDF or image of at most 10 MB.'**
  String get agencyVerificationFileInvalid;

  /// No description provided for @agencyVerificationUploadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not upload the document. Check your connection and try again.'**
  String get agencyVerificationUploadFailed;

  /// No description provided for @agencyVerificationSubmitFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not submit your documents. Try again.'**
  String get agencyVerificationSubmitFailed;

  /// No description provided for @agencyVerificationDocumentInvalid.
  ///
  /// In en, this message translates to:
  /// **'This document is no longer available. Remove it and upload it again.'**
  String get agencyVerificationDocumentInvalid;

  /// No description provided for @registrationAccountTypeTitle.
  ///
  /// In en, this message translates to:
  /// **'Choose an account type'**
  String get registrationAccountTypeTitle;

  /// No description provided for @registrationTravelerDetails.
  ///
  /// In en, this message translates to:
  /// **'Traveler details'**
  String get registrationTravelerDetails;

  /// No description provided for @registrationAgencyDetails.
  ///
  /// In en, this message translates to:
  /// **'Agency details'**
  String get registrationAgencyDetails;

  /// No description provided for @registrationAgencyOwner.
  ///
  /// In en, this message translates to:
  /// **'Agency owner'**
  String get registrationAgencyOwner;

  /// No description provided for @idScanSectionTitle.
  ///
  /// In en, this message translates to:
  /// **'ID card'**
  String get idScanSectionTitle;

  /// No description provided for @idScanAction.
  ///
  /// In en, this message translates to:
  /// **'Scan ID'**
  String get idScanAction;

  /// No description provided for @memoriesTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip memories'**
  String get memoriesTitle;

  /// No description provided for @memoriesAgencySubtitle.
  ///
  /// In en, this message translates to:
  /// **'Share the moments from your finished trip.'**
  String get memoriesAgencySubtitle;

  /// No description provided for @memoriesTravelerSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Photos shared by your trip organizer.'**
  String get memoriesTravelerSubtitle;

  /// No description provided for @memoriesAgencyAction.
  ///
  /// In en, this message translates to:
  /// **'Share trip memories'**
  String get memoriesAgencyAction;

  /// No description provided for @memoriesAgencyHint.
  ///
  /// In en, this message translates to:
  /// **'Paste a Google Drive folder link. Photos stay in Drive.'**
  String get memoriesAgencyHint;

  /// No description provided for @memoriesFolderLink.
  ///
  /// In en, this message translates to:
  /// **'Google Drive folder link'**
  String get memoriesFolderLink;

  /// No description provided for @memoriesMessage.
  ///
  /// In en, this message translates to:
  /// **'A note for travelers (optional)'**
  String get memoriesMessage;

  /// No description provided for @memoriesPublish.
  ///
  /// In en, this message translates to:
  /// **'Share memories'**
  String get memoriesPublish;

  /// No description provided for @memoriesCheckLink.
  ///
  /// In en, this message translates to:
  /// **'Check folder access'**
  String get memoriesCheckLink;

  /// No description provided for @memoriesClearLink.
  ///
  /// In en, this message translates to:
  /// **'Clear link'**
  String get memoriesClearLink;

  /// No description provided for @memoriesCheckError.
  ///
  /// In en, this message translates to:
  /// **'Could not check this folder link.'**
  String get memoriesCheckError;

  /// No description provided for @memoriesSharingTip.
  ///
  /// In en, this message translates to:
  /// **'For easy access, set the Drive folder to Anyone with the link · Viewer. A restricted folder is allowed, but travelers may need permission.'**
  String get memoriesSharingTip;

  /// No description provided for @memoriesSave.
  ///
  /// In en, this message translates to:
  /// **'Save changes'**
  String get memoriesSave;

  /// No description provided for @memoriesRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove shared memories'**
  String get memoriesRemove;

  /// No description provided for @memoriesRemoveConfirm.
  ///
  /// In en, this message translates to:
  /// **'Remove this link from Safra? Travelers will no longer find it here.'**
  String get memoriesRemoveConfirm;

  /// No description provided for @memoriesOpenDrive.
  ///
  /// In en, this message translates to:
  /// **'Open in Google Drive'**
  String get memoriesOpenDrive;

  /// No description provided for @memoriesViewPhotos.
  ///
  /// In en, this message translates to:
  /// **'View photos'**
  String get memoriesViewPhotos;

  /// No description provided for @memoriesRestricted.
  ///
  /// In en, this message translates to:
  /// **'This folder may require Google access. Give travelers Viewer access, or choose Anyone with the link.'**
  String get memoriesRestricted;

  /// No description provided for @memoriesPublic.
  ///
  /// In en, this message translates to:
  /// **'The folder can be opened with its link.'**
  String get memoriesPublic;

  /// No description provided for @memoriesUnchecked.
  ///
  /// In en, this message translates to:
  /// **'We could not verify folder access. Check the link before sharing.'**
  String get memoriesUnchecked;

  /// No description provided for @memoriesNoPhotos.
  ///
  /// In en, this message translates to:
  /// **'No photos are available in the gallery yet. You can still open the folder in Drive.'**
  String get memoriesNoPhotos;

  /// No description provided for @memoriesUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Trip memories have not been shared yet.'**
  String get memoriesUnavailable;

  /// No description provided for @memoriesLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load trip memories. Check your connection and try again.'**
  String get memoriesLoadError;

  /// No description provided for @memoriesSaveError.
  ///
  /// In en, this message translates to:
  /// **'Could not save trip memories. Check the link and try again.'**
  String get memoriesSaveError;

  /// No description provided for @memoriesSaved.
  ///
  /// In en, this message translates to:
  /// **'Trip memories are ready for travelers.'**
  String get memoriesSaved;

  /// No description provided for @memoriesRemoved.
  ///
  /// In en, this message translates to:
  /// **'Trip memories were removed.'**
  String get memoriesRemoved;

  /// No description provided for @memoriesPhotoError.
  ///
  /// In en, this message translates to:
  /// **'Photos could not be loaded. Open the folder in Drive instead.'**
  String get memoriesPhotoError;

  /// No description provided for @memoriesSavePhoto.
  ///
  /// In en, this message translates to:
  /// **'Save photo'**
  String get memoriesSavePhoto;

  /// No description provided for @memoriesPhotoSaved.
  ///
  /// In en, this message translates to:
  /// **'Photo saved to your gallery.'**
  String get memoriesPhotoSaved;

  /// No description provided for @memoriesPhotoSaveFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not save this photo. Try again.'**
  String get memoriesPhotoSaveFailed;

  /// No description provided for @memoriesOriginalLoadFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load the full-size photo. Open it in Drive instead.'**
  String get memoriesOriginalLoadFailed;

  /// No description provided for @memoriesGalleryUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Open the folder in Drive to see the photos.'**
  String get memoriesGalleryUnavailable;

  /// No description provided for @memoriesOpenError.
  ///
  /// In en, this message translates to:
  /// **'Could not open Google Drive on this device.'**
  String get memoriesOpenError;

  /// No description provided for @memoriesMore.
  ///
  /// In en, this message translates to:
  /// **'Load more photos'**
  String get memoriesMore;

  /// No description provided for @memoriesAfterTrip.
  ///
  /// In en, this message translates to:
  /// **'Available after the trip ends'**
  String get memoriesAfterTrip;

  /// No description provided for @memoriesInvalidLink.
  ///
  /// In en, this message translates to:
  /// **'Paste a valid Google Drive folder link, not a file link.'**
  String get memoriesInvalidLink;

  /// No description provided for @memoriesTripUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This trip could not be found for your agency.'**
  String get memoriesTripUnavailable;

  /// No description provided for @memoriesServerUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Trip memories are not available from the server yet. Update or restart the backend.'**
  String get memoriesServerUnavailable;

  /// No description provided for @memoriesNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'{agencyName} shared photos from {tripTitle}.'**
  String memoriesNotificationBody(String agencyName, String tripTitle);

  /// No description provided for @billingTitle.
  ///
  /// In en, this message translates to:
  /// **'Safra Pro'**
  String get billingTitle;

  /// No description provided for @billingSubtitle.
  ///
  /// In en, this message translates to:
  /// **'Choose how long you want Pro for your agency.'**
  String get billingSubtitle;

  /// No description provided for @billingTestMode.
  ///
  /// In en, this message translates to:
  /// **'Test payment'**
  String get billingTestMode;

  /// No description provided for @billingManualRenewal.
  ///
  /// In en, this message translates to:
  /// **'Renewal is manual. If you pay again now, the selected month or year is added after your current Pro expiry date.'**
  String get billingManualRenewal;

  /// No description provided for @billingCurrentPlan.
  ///
  /// In en, this message translates to:
  /// **'Current plan'**
  String get billingCurrentPlan;

  /// No description provided for @billingSimple.
  ///
  /// In en, this message translates to:
  /// **'Simple'**
  String get billingSimple;

  /// No description provided for @billingPro.
  ///
  /// In en, this message translates to:
  /// **'Pro'**
  String get billingPro;

  /// No description provided for @billingExpires.
  ///
  /// In en, this message translates to:
  /// **'Active until {date}'**
  String billingExpires(String date);

  /// No description provided for @billingChoosePeriod.
  ///
  /// In en, this message translates to:
  /// **'Choose your period'**
  String get billingChoosePeriod;

  /// No description provided for @billingMonthly.
  ///
  /// In en, this message translates to:
  /// **'Monthly'**
  String get billingMonthly;

  /// No description provided for @billingYearly.
  ///
  /// In en, this message translates to:
  /// **'Yearly'**
  String get billingYearly;

  /// No description provided for @billingOneMonth.
  ///
  /// In en, this message translates to:
  /// **'One month of Pro from the payment date or current expiry.'**
  String get billingOneMonth;

  /// No description provided for @billingOneYear.
  ///
  /// In en, this message translates to:
  /// **'One year of Pro from the payment date or current expiry.'**
  String get billingOneYear;

  /// No description provided for @billingPending.
  ///
  /// In en, this message translates to:
  /// **'A payment is pending. Complete it in your browser; your plan updates when you return.'**
  String get billingPending;

  /// No description provided for @billingNotReady.
  ///
  /// In en, this message translates to:
  /// **'The test price or payment key has not been configured yet.'**
  String get billingNotReady;

  /// No description provided for @billingUpgrade.
  ///
  /// In en, this message translates to:
  /// **'Upgrade to Pro'**
  String get billingUpgrade;

  /// No description provided for @billingExtend.
  ///
  /// In en, this message translates to:
  /// **'Renew Pro'**
  String get billingExtend;

  /// No description provided for @billingManage.
  ///
  /// In en, this message translates to:
  /// **'View Pro options'**
  String get billingManage;

  /// No description provided for @billingOpening.
  ///
  /// In en, this message translates to:
  /// **'Opening checkout…'**
  String get billingOpening;

  /// No description provided for @billingSecureCheckout.
  ///
  /// In en, this message translates to:
  /// **'Payment is completed on Chargily Pay\'s secure page.'**
  String get billingSecureCheckout;

  /// No description provided for @billingReturnHint.
  ///
  /// In en, this message translates to:
  /// **'After payment, return here to see your Pro status.'**
  String get billingReturnHint;

  /// No description provided for @billingCheckoutError.
  ///
  /// In en, this message translates to:
  /// **'Could not open the payment page. Try again.'**
  String get billingCheckoutError;

  /// No description provided for @billingStatusError.
  ///
  /// In en, this message translates to:
  /// **'Could not load your plan status. Try again.'**
  String get billingStatusError;

  /// No description provided for @billingExpiredNotificationTitle.
  ///
  /// In en, this message translates to:
  /// **'Safra Pro has ended'**
  String get billingExpiredNotificationTitle;

  /// No description provided for @billingExpiredNotificationBody.
  ///
  /// In en, this message translates to:
  /// **'Your Pro period has ended. Your agency is now on the Simple plan.'**
  String get billingExpiredNotificationBody;

  /// No description provided for @guestExploreTrips.
  ///
  /// In en, this message translates to:
  /// **'Explore trips'**
  String get guestExploreTrips;

  /// No description provided for @guestBrowseHint.
  ///
  /// In en, this message translates to:
  /// **'Browsing as a guest'**
  String get guestBrowseHint;

  /// No description provided for @guestSignIn.
  ///
  /// In en, this message translates to:
  /// **'Sign in'**
  String get guestSignIn;

  /// No description provided for @guestCreateAccount.
  ///
  /// In en, this message translates to:
  /// **'Create an account'**
  String get guestCreateAccount;

  /// No description provided for @guestJoinTitle.
  ///
  /// In en, this message translates to:
  /// **'Ready to join this trip?'**
  String get guestJoinTitle;

  /// No description provided for @guestJoinDescription.
  ///
  /// In en, this message translates to:
  /// **'Sign in or create an account to request your place.'**
  String get guestJoinDescription;

  /// No description provided for @guestTripUnavailable.
  ///
  /// In en, this message translates to:
  /// **'This trip is no longer available. Explore other trips.'**
  String get guestTripUnavailable;

  /// No description provided for @contactCall.
  ///
  /// In en, this message translates to:
  /// **'Call'**
  String get contactCall;

  /// No description provided for @contactWhatsApp.
  ///
  /// In en, this message translates to:
  /// **'WhatsApp'**
  String get contactWhatsApp;

  /// No description provided for @contactOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open a calling or messaging app.'**
  String get contactOpenFailed;

  /// No description provided for @registrationAge.
  ///
  /// In en, this message translates to:
  /// **'Age'**
  String get registrationAge;

  /// No description provided for @publicAgencyTitle.
  ///
  /// In en, this message translates to:
  /// **'Agency profile'**
  String get publicAgencyTitle;

  /// No description provided for @publicAgencyAbout.
  ///
  /// In en, this message translates to:
  /// **'About the agency'**
  String get publicAgencyAbout;

  /// No description provided for @publicAgencyPreviousTrips.
  ///
  /// In en, this message translates to:
  /// **'Previous trips'**
  String get publicAgencyPreviousTrips;

  /// No description provided for @publicAgencyNoPreviousTrips.
  ///
  /// In en, this message translates to:
  /// **'No completed trips to show yet.'**
  String get publicAgencyNoPreviousTrips;

  /// No description provided for @publicAgencySocial.
  ///
  /// In en, this message translates to:
  /// **'Find us online'**
  String get publicAgencySocial;

  /// No description provided for @publicAgencyWebsite.
  ///
  /// In en, this message translates to:
  /// **'Website'**
  String get publicAgencyWebsite;

  /// No description provided for @publicAgencyFacebookUrl.
  ///
  /// In en, this message translates to:
  /// **'Facebook profile URL'**
  String get publicAgencyFacebookUrl;

  /// No description provided for @publicAgencyInstagramUrl.
  ///
  /// In en, this message translates to:
  /// **'Instagram profile URL'**
  String get publicAgencyInstagramUrl;

  /// No description provided for @publicAgencyInvalidSocialUrl.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid HTTPS link to this platform.'**
  String get publicAgencyInvalidSocialUrl;

  /// No description provided for @publicAgencyLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Show more trips'**
  String get publicAgencyLoadMore;

  /// No description provided for @publicAgencyUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Could not load this agency profile.'**
  String get publicAgencyUnavailable;

  /// No description provided for @publicAgencyOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open this link.'**
  String get publicAgencyOpenFailed;

  /// No description provided for @publicAgencyViewProfile.
  ///
  /// In en, this message translates to:
  /// **'View agency profile'**
  String get publicAgencyViewProfile;

  /// No description provided for @publicAgencyCurrentTrips.
  ///
  /// In en, this message translates to:
  /// **'Available trips'**
  String get publicAgencyCurrentTrips;

  /// No description provided for @publicAgencyNoCurrentTrips.
  ///
  /// In en, this message translates to:
  /// **'No other available trips right now.'**
  String get publicAgencyNoCurrentTrips;

  /// No description provided for @publicAgencyDeparture.
  ///
  /// In en, this message translates to:
  /// **'Departure'**
  String get publicAgencyDeparture;

  /// No description provided for @publicAgencyDestination.
  ///
  /// In en, this message translates to:
  /// **'Destination'**
  String get publicAgencyDestination;

  /// No description provided for @publicAgencyDate.
  ///
  /// In en, this message translates to:
  /// **'Date'**
  String get publicAgencyDate;

  /// No description provided for @publicAgencyPricePerTraveler.
  ///
  /// In en, this message translates to:
  /// **'Price per traveler'**
  String get publicAgencyPricePerTraveler;

  /// No description provided for @publicAgencyPlaces.
  ///
  /// In en, this message translates to:
  /// **'places'**
  String get publicAgencyPlaces;

  /// No description provided for @publicAgencyViewTrip.
  ///
  /// In en, this message translates to:
  /// **'View trip'**
  String get publicAgencyViewTrip;

  /// No description provided for @guideOpenFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not open the Safra guide. Check that a browser is available.'**
  String get guideOpenFailed;

  /// No description provided for @tripHistoryTitle.
  ///
  /// In en, this message translates to:
  /// **'Previous trips'**
  String get tripHistoryTitle;

  /// No description provided for @tripHistoryProfileHint.
  ///
  /// In en, this message translates to:
  /// **'Your journeys and shared memories'**
  String get tripHistoryProfileHint;

  /// No description provided for @tripHistoryIntro.
  ///
  /// In en, this message translates to:
  /// **'A look back at the trips you joined.'**
  String get tripHistoryIntro;

  /// No description provided for @tripHistoryLoadError.
  ///
  /// In en, this message translates to:
  /// **'Could not load your previous trips. Check your connection and try again.'**
  String get tripHistoryLoadError;

  /// No description provided for @tripHistoryEmptyTitle.
  ///
  /// In en, this message translates to:
  /// **'Your journey is just beginning'**
  String get tripHistoryEmptyTitle;

  /// No description provided for @tripHistoryEmptyBody.
  ///
  /// In en, this message translates to:
  /// **'Trips you join will appear here after they end.'**
  String get tripHistoryEmptyBody;

  /// No description provided for @tripHistoryLoadMore.
  ///
  /// In en, this message translates to:
  /// **'Show more trips'**
  String get tripHistoryLoadMore;

  /// No description provided for @tripHistoryLoadingMore.
  ///
  /// In en, this message translates to:
  /// **'Loading more trips…'**
  String get tripHistoryLoadingMore;

  /// No description provided for @pressBackAgainToExit.
  ///
  /// In en, this message translates to:
  /// **'Press back again to exit Safra'**
  String get pressBackAgainToExit;

  /// No description provided for @agencyReportAction.
  ///
  /// In en, this message translates to:
  /// **'Report this agency'**
  String get agencyReportAction;

  /// No description provided for @agencyReportTitle.
  ///
  /// In en, this message translates to:
  /// **'Report'**
  String get agencyReportTitle;

  /// No description provided for @agencyReportIntro.
  ///
  /// In en, this message translates to:
  /// **'Tell the Safra team about a problem with this agency.'**
  String get agencyReportIntro;

  /// No description provided for @agencyReportCategory.
  ///
  /// In en, this message translates to:
  /// **'What is the issue?'**
  String get agencyReportCategory;

  /// No description provided for @agencyReportSafety.
  ///
  /// In en, this message translates to:
  /// **'Safety concern'**
  String get agencyReportSafety;

  /// No description provided for @agencyReportMisleading.
  ///
  /// In en, this message translates to:
  /// **'Misleading trip information'**
  String get agencyReportMisleading;

  /// No description provided for @agencyReportPayment.
  ///
  /// In en, this message translates to:
  /// **'Payment or refund'**
  String get agencyReportPayment;

  /// No description provided for @agencyReportConduct.
  ///
  /// In en, this message translates to:
  /// **'Agency conduct'**
  String get agencyReportConduct;

  /// No description provided for @agencyReportOther.
  ///
  /// In en, this message translates to:
  /// **'Other concern'**
  String get agencyReportOther;

  /// No description provided for @agencyReportChooseCategory.
  ///
  /// In en, this message translates to:
  /// **'Choose a category.'**
  String get agencyReportChooseCategory;

  /// No description provided for @agencyReportDescription.
  ///
  /// In en, this message translates to:
  /// **'Describe what happened'**
  String get agencyReportDescription;

  /// No description provided for @agencyReportHint.
  ///
  /// In en, this message translates to:
  /// **'Include useful details, such as the trip name, date, and what happened.'**
  String get agencyReportHint;

  /// No description provided for @agencyReportDescriptionShort.
  ///
  /// In en, this message translates to:
  /// **'Please provide at least 20 characters.'**
  String get agencyReportDescriptionShort;

  /// No description provided for @agencyReportPrivacy.
  ///
  /// In en, this message translates to:
  /// **'Your report and account details are sent to the Safra team for review. Do not include passwords, payment card details, or identity document numbers.'**
  String get agencyReportPrivacy;

  /// No description provided for @agencyReportSubmit.
  ///
  /// In en, this message translates to:
  /// **'Send report'**
  String get agencyReportSubmit;

  /// No description provided for @agencyReportSending.
  ///
  /// In en, this message translates to:
  /// **'Sending…'**
  String get agencyReportSending;

  /// No description provided for @agencyReportSentTitle.
  ///
  /// In en, this message translates to:
  /// **'Report received'**
  String get agencyReportSentTitle;

  /// No description provided for @agencyReportSentBody.
  ///
  /// In en, this message translates to:
  /// **'Thank you for letting us know. The Safra team will review your report. It is not published on the agency’s profile.'**
  String get agencyReportSentBody;

  /// No description provided for @agencyReportDone.
  ///
  /// In en, this message translates to:
  /// **'Back to agency'**
  String get agencyReportDone;

  /// No description provided for @agencyReportRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get agencyReportRetry;

  /// No description provided for @agencyReportFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not send your report. Your text is still here. Check your connection and try again.'**
  String get agencyReportFailed;

  /// No description provided for @agencyReportRateLimit.
  ///
  /// In en, this message translates to:
  /// **'You have reached today’s report limit. Please try again later.'**
  String get agencyReportRateLimit;

  /// No description provided for @agencyReportOffline.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to send your report.'**
  String get agencyReportOffline;

  /// No description provided for @reminderSettingsTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders & tips'**
  String get reminderSettingsTitle;

  /// No description provided for @reminderPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminders'**
  String get reminderPageTitle;

  /// No description provided for @reminderPreviewPageTitle.
  ///
  /// In en, this message translates to:
  /// **'Previews'**
  String get reminderPreviewPageTitle;

  /// No description provided for @reminderSettingsIntro.
  ///
  /// In en, this message translates to:
  /// **'Choose how Safra helps you discover useful features.'**
  String get reminderSettingsIntro;

  /// No description provided for @reminderTipsLabel.
  ///
  /// In en, this message translates to:
  /// **'Tips and trip reminders'**
  String get reminderTipsLabel;

  /// No description provided for @reminderTipsDescription.
  ///
  /// In en, this message translates to:
  /// **'Occasional suggestions in Safra and trip reminder pushes when device notifications are enabled.'**
  String get reminderTipsDescription;

  /// No description provided for @reminderOffersLabel.
  ///
  /// In en, this message translates to:
  /// **'Pro offers'**
  String get reminderOffersLabel;

  /// No description provided for @reminderOffersDescription.
  ///
  /// In en, this message translates to:
  /// **'Occasional in-app introductions to Safra Pro plans.'**
  String get reminderOffersDescription;

  /// No description provided for @reminderDiscoveryLabel.
  ///
  /// In en, this message translates to:
  /// **'Trip discovery notifications'**
  String get reminderDiscoveryLabel;

  /// No description provided for @reminderDiscoveryDescription.
  ///
  /// In en, this message translates to:
  /// **'A trip suggestion if you have had an account for at least 50 days without a booking. Push notifications must also be enabled.'**
  String get reminderDiscoveryDescription;

  /// No description provided for @reminderOperationalNotice.
  ///
  /// In en, this message translates to:
  /// **'These choices do not turn off booking decisions, agency announcements, or other account alerts. You can dismiss an individual tip permanently from its message.'**
  String get reminderOperationalNotice;

  /// No description provided for @reminderSettingsFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not load or save your reminder settings. Check your connection and try again.'**
  String get reminderSettingsFailed;

  /// No description provided for @reminderPreviewTitle.
  ///
  /// In en, this message translates to:
  /// **'Reminder previews'**
  String get reminderPreviewTitle;

  /// No description provided for @reminderPreviewIntro.
  ///
  /// In en, this message translates to:
  /// **'Debug previews use the same design as real reminders. Choose any message to see it immediately. No reminder history is changed and the buttons do not open real actions.'**
  String get reminderPreviewIntro;

  /// No description provided for @reminderPreviewNotice.
  ///
  /// In en, this message translates to:
  /// **'Test preview only. Buttons close this preview without changing your trips, preferences, or reminder limits.'**
  String get reminderPreviewNotice;

  /// No description provided for @reminderTestBadge.
  ///
  /// In en, this message translates to:
  /// **'TEST PREVIEW'**
  String get reminderTestBadge;

  /// No description provided for @reminderSafraTip.
  ///
  /// In en, this message translates to:
  /// **'A TIP FROM SAFRA'**
  String get reminderSafraTip;

  /// No description provided for @reminderClose.
  ///
  /// In en, this message translates to:
  /// **'Close'**
  String get reminderClose;

  /// No description provided for @reminderLater.
  ///
  /// In en, this message translates to:
  /// **'Remind me later'**
  String get reminderLater;

  /// No description provided for @reminderNeverAgain.
  ///
  /// In en, this message translates to:
  /// **'Don’t show this again'**
  String get reminderNeverAgain;

  /// No description provided for @reminderRetry.
  ///
  /// In en, this message translates to:
  /// **'Try again'**
  String get reminderRetry;

  /// No description provided for @reminderDiscoveryTitle.
  ///
  /// In en, this message translates to:
  /// **'Your next journey is waiting'**
  String get reminderDiscoveryTitle;

  /// No description provided for @reminderDiscoveryBody.
  ///
  /// In en, this message translates to:
  /// **'Discover upcoming trips from travel agencies and find a journey that suits you.'**
  String get reminderDiscoveryBody;

  /// No description provided for @pricingTitle.
  ///
  /// In en, this message translates to:
  /// **'Trip pricing'**
  String get pricingTitle;

  /// No description provided for @pricingEntry.
  ///
  /// In en, this message translates to:
  /// **'Plan your trip’s price'**
  String get pricingEntry;

  /// No description provided for @pricingEntryHint.
  ///
  /// In en, this message translates to:
  /// **'Balance your costs, places and profit before you publish.'**
  String get pricingEntryHint;

  /// No description provided for @pricingIntro.
  ///
  /// In en, this message translates to:
  /// **'Build a budget. Find your balance.'**
  String get pricingIntro;

  /// No description provided for @pricingIntroHint.
  ///
  /// In en, this message translates to:
  /// **'Adjust the numbers to see what your trip needs to earn.'**
  String get pricingIntroHint;

  /// No description provided for @pricingSuggested.
  ///
  /// In en, this message translates to:
  /// **'Suggested price / traveler'**
  String get pricingSuggested;

  /// No description provided for @pricingTarget.
  ///
  /// In en, this message translates to:
  /// **'Target total profit'**
  String get pricingTarget;

  /// No description provided for @pricingTravelers.
  ///
  /// In en, this message translates to:
  /// **'Paying travelers'**
  String get pricingTravelers;

  /// No description provided for @pricingCapacity.
  ///
  /// In en, this message translates to:
  /// **'Total capacity'**
  String get pricingCapacity;

  /// No description provided for @pricingTravelersHint.
  ///
  /// In en, this message translates to:
  /// **'Budget with the number you realistically expect, not just full capacity.'**
  String get pricingTravelersHint;

  /// No description provided for @pricingCosts.
  ///
  /// In en, this message translates to:
  /// **'Trip costs'**
  String get pricingCosts;

  /// No description provided for @pricingAddCost.
  ///
  /// In en, this message translates to:
  /// **'Add a cost'**
  String get pricingAddCost;

  /// No description provided for @pricingEditCost.
  ///
  /// In en, this message translates to:
  /// **'Edit cost'**
  String get pricingEditCost;

  /// No description provided for @pricingCostName.
  ///
  /// In en, this message translates to:
  /// **'Cost name'**
  String get pricingCostName;

  /// No description provided for @pricingFixed.
  ///
  /// In en, this message translates to:
  /// **'Fixed cost'**
  String get pricingFixed;

  /// No description provided for @pricingPerTraveler.
  ///
  /// In en, this message translates to:
  /// **'Per traveler'**
  String get pricingPerTraveler;

  /// No description provided for @pricingBasisHint.
  ///
  /// In en, this message translates to:
  /// **'Fixed costs are paid once for the trip. Per-traveler costs grow with the number of paying travelers.'**
  String get pricingBasisHint;

  /// No description provided for @pricingUnitCost.
  ///
  /// In en, this message translates to:
  /// **'Unit cost (DZD)'**
  String get pricingUnitCost;

  /// No description provided for @pricingQuantity.
  ///
  /// In en, this message translates to:
  /// **'Quantity'**
  String get pricingQuantity;

  /// No description provided for @pricingSaveCost.
  ///
  /// In en, this message translates to:
  /// **'Save cost'**
  String get pricingSaveCost;

  /// No description provided for @pricingCancel.
  ///
  /// In en, this message translates to:
  /// **'Cancel'**
  String get pricingCancel;

  /// No description provided for @pricingRemove.
  ///
  /// In en, this message translates to:
  /// **'Remove cost'**
  String get pricingRemove;

  /// No description provided for @pricingBus.
  ///
  /// In en, this message translates to:
  /// **'Transport'**
  String get pricingBus;

  /// No description provided for @pricingMeals.
  ///
  /// In en, this message translates to:
  /// **'Meals'**
  String get pricingMeals;

  /// No description provided for @pricingBudget.
  ///
  /// In en, this message translates to:
  /// **'Your assumptions'**
  String get pricingBudget;

  /// No description provided for @pricingAdvanced.
  ///
  /// In en, this message translates to:
  /// **'Reserve, fees & rounding'**
  String get pricingAdvanced;

  /// No description provided for @pricingContingency.
  ///
  /// In en, this message translates to:
  /// **'Cost reserve (%)'**
  String get pricingContingency;

  /// No description provided for @pricingContingencyHint.
  ///
  /// In en, this message translates to:
  /// **'Extra budget for unexpected costs.'**
  String get pricingContingencyHint;

  /// No description provided for @pricingFee.
  ///
  /// In en, this message translates to:
  /// **'Fees on revenue (%)'**
  String get pricingFee;

  /// No description provided for @pricingFeeHint.
  ///
  /// In en, this message translates to:
  /// **'Only enter fees you actually pay. This is not a Safra fee.'**
  String get pricingFeeHint;

  /// No description provided for @pricingRound.
  ///
  /// In en, this message translates to:
  /// **'Round price up to (DZD)'**
  String get pricingRound;

  /// No description provided for @pricingWhatIf.
  ///
  /// In en, this message translates to:
  /// **'Try your own selling price'**
  String get pricingWhatIf;

  /// No description provided for @pricingSellingPrice.
  ///
  /// In en, this message translates to:
  /// **'Selling price / traveler (DZD)'**
  String get pricingSellingPrice;

  /// No description provided for @pricingUseSuggested.
  ///
  /// In en, this message translates to:
  /// **'Use suggested price'**
  String get pricingUseSuggested;

  /// No description provided for @pricingRevenue.
  ///
  /// In en, this message translates to:
  /// **'Revenue'**
  String get pricingRevenue;

  /// No description provided for @pricingTotalCost.
  ///
  /// In en, this message translates to:
  /// **'Total costs'**
  String get pricingTotalCost;

  /// No description provided for @pricingProfit.
  ///
  /// In en, this message translates to:
  /// **'Estimated profit'**
  String get pricingProfit;

  /// No description provided for @pricingBreakEven.
  ///
  /// In en, this message translates to:
  /// **'Travelers to break even'**
  String get pricingBreakEven;

  /// No description provided for @pricingTargetCount.
  ///
  /// In en, this message translates to:
  /// **'Travelers for target profit'**
  String get pricingTargetCount;

  /// No description provided for @pricingNotReachable.
  ///
  /// In en, this message translates to:
  /// **'Not achievable'**
  String get pricingNotReachable;

  /// No description provided for @pricingScenarioTitle.
  ///
  /// In en, this message translates to:
  /// **'What if fewer places fill?'**
  String get pricingScenarioTitle;

  /// No description provided for @pricingScenarioHint.
  ///
  /// In en, this message translates to:
  /// **'Same selling price, different traveler counts. The last figure is the price needed to meet your profit target at that attendance.'**
  String get pricingScenarioHint;

  /// No description provided for @pricingNeededPrice.
  ///
  /// In en, this message translates to:
  /// **'Price for target profit'**
  String get pricingNeededPrice;

  /// No description provided for @pricingLossWarning.
  ///
  /// In en, this message translates to:
  /// **'This selling price loses money at your expected attendance. Raise the price or reduce costs.'**
  String get pricingLossWarning;

  /// No description provided for @pricingUnreachableWarning.
  ///
  /// In en, this message translates to:
  /// **'Even a full trip cannot cover costs at this price. Review variable costs, fees or the selling price.'**
  String get pricingUnreachableWarning;

  /// No description provided for @pricingTargetWarning.
  ///
  /// In en, this message translates to:
  /// **'Your expected profit is below your target. The suggested price shows what is needed at this attendance.'**
  String get pricingTargetWarning;

  /// No description provided for @pricingDisclosure.
  ///
  /// In en, this message translates to:
  /// **'A cost-based estimate, not a guarantee of demand or profit. Include all staff, free places, taxes and discounts in your costs. Budgets are not saved; leaving this page clears them.'**
  String get pricingDisclosure;

  /// No description provided for @pricingFixedTotal.
  ///
  /// In en, this message translates to:
  /// **'Fixed costs'**
  String get pricingFixedTotal;

  /// No description provided for @pricingVariableTotal.
  ///
  /// In en, this message translates to:
  /// **'Variable costs / traveler'**
  String get pricingVariableTotal;

  /// No description provided for @pricingReserveTotal.
  ///
  /// In en, this message translates to:
  /// **'Cost reserve'**
  String get pricingReserveTotal;

  /// No description provided for @pricingFeeTotal.
  ///
  /// In en, this message translates to:
  /// **'Revenue fees'**
  String get pricingFeeTotal;

  /// No description provided for @pricingInvalid.
  ///
  /// In en, this message translates to:
  /// **'Check your counts and amounts, including reserve and fees.'**
  String get pricingInvalid;

  /// No description provided for @pricingNumberError.
  ///
  /// In en, this message translates to:
  /// **'Enter a valid amount (up to 2 decimals).'**
  String get pricingNumberError;

  /// No description provided for @pricingWholeError.
  ///
  /// In en, this message translates to:
  /// **'Enter a whole number within the limit.'**
  String get pricingWholeError;

  /// No description provided for @pricingNameError.
  ///
  /// In en, this message translates to:
  /// **'Enter a cost name.'**
  String get pricingNameError;

  /// No description provided for @pricingRetry.
  ///
  /// In en, this message translates to:
  /// **'Recalculate'**
  String get pricingRetry;

  /// No description provided for @pricingFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not calculate. Your numbers are still here. Please try again.'**
  String get pricingFailed;

  /// No description provided for @pricingAccessFailed.
  ///
  /// In en, this message translates to:
  /// **'Could not verify Pro access. Please try again.'**
  String get pricingAccessFailed;

  /// No description provided for @pricingChecking.
  ///
  /// In en, this message translates to:
  /// **'Checking access…'**
  String get pricingChecking;

  /// No description provided for @pricingProOnly.
  ///
  /// In en, this message translates to:
  /// **'This calculator is available with an active Pro plan.'**
  String get pricingProOnly;

  /// No description provided for @pricingBack.
  ///
  /// In en, this message translates to:
  /// **'Back to agency home'**
  String get pricingBack;

  /// No description provided for @pricingCalculating.
  ///
  /// In en, this message translates to:
  /// **'Calculating…'**
  String get pricingCalculating;

  /// No description provided for @pricingCreateTrip.
  ///
  /// In en, this message translates to:
  /// **'Create a trip with this price'**
  String get pricingCreateTrip;

  /// No description provided for @pricingDraftNotice.
  ///
  /// In en, this message translates to:
  /// **'This only fills the price and capacity of a new draft. Nothing is published.'**
  String get pricingDraftNotice;

  /// No description provided for @pricingMaxCosts.
  ///
  /// In en, this message translates to:
  /// **'You can add up to 30 cost items.'**
  String get pricingMaxCosts;

  /// No description provided for @pricingOneCost.
  ///
  /// In en, this message translates to:
  /// **'Keep at least one cost item.'**
  String get pricingOneCost;

  /// No description provided for @pricingRange.
  ///
  /// In en, this message translates to:
  /// **'Travelers: 1–500 · Quantity: 1–1,000'**
  String get pricingRange;

  /// No description provided for @pricingDiscardTitle.
  ///
  /// In en, this message translates to:
  /// **'Leave this budget?'**
  String get pricingDiscardTitle;

  /// No description provided for @pricingDiscardBody.
  ///
  /// In en, this message translates to:
  /// **'This estimate is not saved. Your budget will be cleared.'**
  String get pricingDiscardBody;

  /// No description provided for @pricingLeave.
  ///
  /// In en, this message translates to:
  /// **'Leave'**
  String get pricingLeave;

  /// No description provided for @pricingStay.
  ///
  /// In en, this message translates to:
  /// **'Keep editing'**
  String get pricingStay;

  /// No description provided for @pricingPriceLimit.
  ///
  /// In en, this message translates to:
  /// **'This selling price exceeds the calculator’s 1,000,000,000 DZD limit. Reduce costs or try a lower selling price before creating a trip.'**
  String get pricingPriceLimit;

  /// No description provided for @guestAgencyFeatures.
  ///
  /// In en, this message translates to:
  /// **'Publish trips, build registration forms, review reservation requests and check in travelers.'**
  String get guestAgencyFeatures;

  /// No description provided for @guestAgencyRegister.
  ///
  /// In en, this message translates to:
  /// **'Register as an agency'**
  String get guestAgencyRegister;

  /// No description provided for @tripDelete.
  ///
  /// In en, this message translates to:
  /// **'Delete trip'**
  String get tripDelete;

  /// No description provided for @tripDeletePrompt.
  ///
  /// In en, this message translates to:
  /// **'Delete this trip from your listings? This action cannot be undone.'**
  String get tripDeletePrompt;

  /// No description provided for @tripDeleteError.
  ///
  /// In en, this message translates to:
  /// **'Could not delete this trip. Refresh and try again.'**
  String get tripDeleteError;

  /// No description provided for @tripDeleteConflict.
  ///
  /// In en, this message translates to:
  /// **'This trip has started or has activity that must be kept. You can still cancel an eligible trip.'**
  String get tripDeleteConflict;

  /// No description provided for @tripDeleteOffline.
  ///
  /// In en, this message translates to:
  /// **'Connect to the internet to delete a trip.'**
  String get tripDeleteOffline;

  /// No description provided for @mapSearch.
  ///
  /// In en, this message translates to:
  /// **'Search places or addresses'**
  String get mapSearch;

  /// No description provided for @mapMove.
  ///
  /// In en, this message translates to:
  /// **'Move the map to place the pin'**
  String get mapMove;

  /// No description provided for @mapReview.
  ///
  /// In en, this message translates to:
  /// **'Review location'**
  String get mapReview;

  /// No description provided for @mapConfirm.
  ///
  /// In en, this message translates to:
  /// **'Confirm location'**
  String get mapConfirm;

  /// No description provided for @mapAgency.
  ///
  /// In en, this message translates to:
  /// **'Use agency address'**
  String get mapAgency;

  /// No description provided for @mapReturn.
  ///
  /// In en, this message translates to:
  /// **'Return to starting location'**
  String get mapReturn;

  /// No description provided for @mapUnavailable.
  ///
  /// In en, this message translates to:
  /// **'Address lookup is unavailable. You can still choose a point on the map.'**
  String get mapUnavailable;

  /// No description provided for @mapNoResults.
  ///
  /// In en, this message translates to:
  /// **'No places found. Try another name.'**
  String get mapNoResults;

  /// No description provided for @mapManual.
  ///
  /// In en, this message translates to:
  /// **'Check the pin and complete the missing address details.'**
  String get mapManual;

  /// No description provided for @mapReconfirm.
  ///
  /// In en, this message translates to:
  /// **'The address changed. Select the pin again to save an exact location.'**
  String get mapReconfirm;

  /// No description provided for @mapReference.
  ///
  /// In en, this message translates to:
  /// **'Choose your reference location'**
  String get mapReference;

  /// No description provided for @mapReferenceHint.
  ///
  /// In en, this message translates to:
  /// **'Distances use the point you choose on the map. GPS is off.'**
  String get mapReferenceHint;

  /// No description provided for @mapReferenceClear.
  ///
  /// In en, this message translates to:
  /// **'Clear reference location'**
  String get mapReferenceClear;

  /// No description provided for @mapReferenceChange.
  ///
  /// In en, this message translates to:
  /// **'Change reference location'**
  String get mapReferenceChange;

  /// No description provided for @mapNearest.
  ///
  /// In en, this message translates to:
  /// **'Nearest departure'**
  String get mapNearest;

  /// No description provided for @mapDistance.
  ///
  /// In en, this message translates to:
  /// **'About {km} km to departure'**
  String mapDistance(String km);

  /// No description provided for @mapOffline.
  ///
  /// In en, this message translates to:
  /// **'Showing saved pages for this point and these filters. Other trips may be missing.'**
  String get mapOffline;

  /// No description provided for @mapDepartTitle.
  ///
  /// In en, this message translates to:
  /// **'Select departure location'**
  String get mapDepartTitle;

  /// No description provided for @mapDestTitle.
  ///
  /// In en, this message translates to:
  /// **'Select destination'**
  String get mapDestTitle;

  /// No description provided for @mapSelected.
  ///
  /// In en, this message translates to:
  /// **'Selected point'**
  String get mapSelected;

  /// No description provided for @mapZoomIn.
  ///
  /// In en, this message translates to:
  /// **'Zoom in'**
  String get mapZoomIn;

  /// No description provided for @mapZoomOut.
  ///
  /// In en, this message translates to:
  /// **'Zoom out'**
  String get mapZoomOut;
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
      <String>['ar', 'en', 'fr'].contains(locale.languageCode);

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
    case 'fr':
      return AppLocalizationsFr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
