// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get liveAcquiring => 'Finding a fresh location…';

  @override
  String get livePending => 'Waiting for a location';

  @override
  String get liveMap => 'Traveler map';

  @override
  String get liveMapHint => 'See checked-in travelers who are sharing';

  @override
  String get liveOffer => 'Offer location sharing';

  @override
  String get liveOfferHint =>
      'Optional for travelers. Only available after check-in and during the trip.';

  @override
  String get liveConsent => 'Allow location sharing with the agency';

  @override
  String get liveConsentHint =>
      'Optional. Start from your ticket after check-in during the trip. Only your phone shares, never your companions’ phones. Stop at any time.';

  @override
  String get liveStart => 'Share my location';

  @override
  String get liveExplain =>
      'The agency can see your location even if you lock your phone or swipe Safra away. Stop here or from the notification. Sharing ends with the trip.';

  @override
  String get liveActive => 'Location sharing is on';

  @override
  String get liveNotification => 'Sharing your location with the trip agency';

  @override
  String get liveStop => 'Stop sharing';

  @override
  String get livePermission =>
      'Allow location and notifications to share with a visible Stop button.';

  @override
  String get liveDisabled => 'Turn on your phone’s location services.';

  @override
  String get liveSettings => 'Settings';

  @override
  String get liveBusy => 'Stop sharing on your other trip first.';

  @override
  String get liveError =>
      'Couldn’t start sharing. Refresh your ticket and try again.';

  @override
  String get liveSharing => 'Sharing';

  @override
  String get liveOff => 'Not sharing';

  @override
  String get liveEmpty => 'No one is sharing a recent location yet.';

  @override
  String get liveRosterError =>
      'Couldn’t refresh locations. Check your connection.';

  @override
  String get liveUnavailable =>
      'The map requires an active trip and an active Pro plan.';

  @override
  String get liveRecenter => 'Show everyone';

  @override
  String get liveAsOf => 'Last update';

  @override
  String get liveMeters => 'm';

  @override
  String get tripUseTemplate => 'Use as template';

  @override
  String get tripTemplateError => 'Could not create the draft.';

  @override
  String get tripDatesPending => 'Dates not set';

  @override
  String get tripMapUseCenter => 'Place pin at map center';

  @override
  String get tripMapAdjusted => 'Pin moved';

  @override
  String get reviewsTitle => 'Agency reviews';

  @override
  String get reviewsEmpty => 'No reviews yet';

  @override
  String get reviewAction => 'Rate this agency';

  @override
  String get reviewEdit => 'Edit your review';

  @override
  String get reviewComment => 'Public comment (optional)';

  @override
  String get reviewError => 'Could not load reviews.';

  @override
  String get reviewSaveError => 'Could not save your review.';

  @override
  String get reviewNext => 'Next reviews';

  @override
  String get reviewPrevious => 'Previous reviews';

  @override
  String reviewSummary(String average, String count) {
    return '$average/5 · Reviews: $count';
  }

  @override
  String reviewStars(String count) {
    return '$count out of 5 stars';
  }

  @override
  String get tripMapDeparture => 'Precise departure location';

  @override
  String get tripMapDestination => 'Precise destination location';

  @override
  String get tripMapSelect => 'Select pin on map';

  @override
  String get tripMapEdit => 'Edit pin';

  @override
  String get tripMapRemove => 'Remove pin';

  @override
  String get tripMapConfirm => 'Confirm pin';

  @override
  String get tripMapView => 'View on map';

  @override
  String get tripMapDirections => 'Get directions';

  @override
  String get tripMapProvided => 'Precise location provided';

  @override
  String get tripMapNoPin => 'No pin';

  @override
  String get tripMapLoading => 'Loading map…';

  @override
  String get tripMapUnavailable =>
      'Map tiles are unavailable. Your saved location is preserved.';

  @override
  String get tripMapTapHint => 'Tap the map to place or move the pin.';

  @override
  String get tripMapLaunchFailed => 'Could not open the link.';

  @override
  String get checkinOfflineAvailable => 'Offline check-in available';

  @override
  String get checkinOfflineNotPrepared => 'Not prepared for offline check-in';

  @override
  String get checkinOfflineExpired =>
      'The saved roster is no longer usable. Reconnect to refresh it.';

  @override
  String checkinOfflineRefreshed(String date) {
    return 'Roster refreshed $date';
  }

  @override
  String get checkinOfflinePrepare => 'Prepare offline check-in';

  @override
  String get checkinOfflineRefresh => 'Refresh offline roster';

  @override
  String checkinOfflineRosterCount(int count, int total) {
    return 'Server-confirmed when saved: $count of $total';
  }

  @override
  String get checkinOfflineRecorded => 'Recorded on this device · pending sync';

  @override
  String get checkinOfflineDuplicate =>
      'Already checked in according to this device';

  @override
  String get checkinOfflineUnavailable =>
      'Connect to use live check-in or refresh the offline roster.';

  @override
  String get checkinSyncNow => 'Sync check-ins';

  @override
  String checkinSyncPending(int count) {
    return 'Pending synchronization: $count';
  }

  @override
  String checkinSyncCompleted(int count) {
    return 'Successfully synchronized: $count';
  }

  @override
  String checkinSyncConflicts(int count) {
    return 'Synchronization conflicts: $count';
  }

  @override
  String get checkinSyncRetry =>
      'Synchronization could not finish. Pending check-ins are saved.';

  @override
  String get checkinSyncTripUnavailable =>
      'The trip is no longer available to this account.';

  @override
  String get checkinSyncAttendanceChanged =>
      'Attendance was reversed on the server after this roster was saved.';

  @override
  String get checkinLocalStorageError =>
      'Could not access offline check-in data on this device.';

  @override
  String get publishedCoverCurrent => 'Current cover picture';

  @override
  String get publishedCoverPreview => 'Replacement cover preview';

  @override
  String get publishedCoverChoose => 'Choose cover picture';

  @override
  String get publishedCoverDiscard => 'Discard replacement';

  @override
  String get publishedCoverUploading => 'Uploading cover picture…';

  @override
  String get publishedCoverInvalid =>
      'Choose a valid JPEG, PNG or WebP image up to 10 MB.';

  @override
  String get publishedCoverReview => 'Replace the published cover picture.';

  @override
  String get publishedCoverUploadFailed =>
      'Could not save the cover picture. You can retry with the selected image.';

  @override
  String get publishedTripEdit => 'Edit trip details';

  @override
  String get publishedTripEditHint =>
      'Update this published trip. Prices, seats, reservations and the registration form stay as agreed. Dates and times use Algeria time (UTC+1).';

  @override
  String get publishedTripDescription => 'Trip description';

  @override
  String get publishedTripDeparture => 'Departure date and time';

  @override
  String get publishedTripReturn => 'Return date and time';

  @override
  String get publishedTripDepartureWilaya => 'Departure wilaya';

  @override
  String get publishedTripDepartureCity => 'Departure city';

  @override
  String get publishedTripMeetingPoint => 'Departure meeting point';

  @override
  String get publishedTripDestinationWilaya => 'Destination wilaya';

  @override
  String get publishedTripDestinationCity => 'Destination city';

  @override
  String get publishedTripDestinationLocation => 'Destination location';

  @override
  String get publishedTripReview => 'Review changes';

  @override
  String get publishedTripNotify =>
      'Safra will notify affected travelers about these changes.';

  @override
  String publishedTripPrevious(String value) {
    return 'Before: $value';
  }

  @override
  String publishedTripUpdatedValue(String value) {
    return 'After: $value';
  }

  @override
  String get publishedTripNoChanges => 'There are no changes to save.';

  @override
  String get publishedTripRequired => 'Enter a value.';

  @override
  String get publishedTripDateInvalid =>
      'Choose a future departure and a return at or after departure.';

  @override
  String get publishedTripTooLong =>
      'An expedition can last up to 365 calendar days.';

  @override
  String get publishedTripOffline =>
      'Connect to the internet to edit this trip.';

  @override
  String get publishedTripConflict =>
      'This trip changed while you were editing. Reload it to review the latest details.';

  @override
  String get publishedTripReload => 'Reload trip';

  @override
  String get publishedTripIneligible =>
      'You can only edit an upcoming published trip.';

  @override
  String get publishedTripOperationsLocked =>
      'Dates, times and locations are locked once check-in starts.';

  @override
  String get publishedTripLoadFailed =>
      'Could not load the published trip. Try again when connected.';

  @override
  String get publishedTripSaveFailed =>
      'Could not save the trip update. Try again.';

  @override
  String get publishedTripSaved => 'Trip details updated.';

  @override
  String get publishedTripNotificationTitle => 'Trip updated';

  @override
  String publishedTripNotificationBody(String trip, String fields) {
    return '$trip was updated. Changes: $fields. Open to review the latest details.';
  }

  @override
  String publishedTripNotificationGeneric(String trip) {
    return 'Open to review the latest details for $trip.';
  }

  @override
  String get calendarAdd => 'Add to Google Calendar';

  @override
  String get calendarConnect =>
      'Connect to Safra to verify your reservation before opening Google Calendar.';

  @override
  String get calendarVerifyFailed =>
      'Safra couldn’t verify this reservation. Try again.';

  @override
  String get calendarNoLongerConfirmed =>
      'Only confirmed reservations can be added to Google Calendar.';

  @override
  String get calendarInvalidTrip =>
      'This trip needs a valid departure and return time for Google Calendar.';

  @override
  String get calendarLaunchFailed =>
      'Google Calendar couldn’t be opened. Check that a browser is available and try again.';

  @override
  String calendarTripDetails(String url) {
    return 'Latest trip details on Safra\n$url';
  }

  @override
  String get profilePhotoAdd => 'Add photo';

  @override
  String get profilePhotoChange => 'Change photo';

  @override
  String get profilePhotoCamera => 'Take a photo';

  @override
  String get profilePhotoGallery => 'Choose from gallery';

  @override
  String get profilePhotoRemove => 'Remove uploaded photo';

  @override
  String get profilePhotoUse => 'Use this photo';

  @override
  String get profilePhotoPreview => 'Profile photo preview';

  @override
  String get profilePhotoSaving => 'Saving photo…';

  @override
  String get profilePhotoSaved => 'Profile photo updated';

  @override
  String get profilePhotoRemoved => 'Profile photo removed';

  @override
  String get profilePhotoError =>
      'Could not update your photo. Check your connection and try again.';

  @override
  String get profilePhotoInvalid =>
      'This photo could not be opened. Choose another image.';

  @override
  String get profilePhotoPermission =>
      'Camera or gallery access is unavailable. Check Safra’s permissions in device settings.';

  @override
  String get profilePhotoTooLarge =>
      'This photo is too large. Choose another image.';

  @override
  String get registrationDefaultQuestions => 'Default Questions';

  @override
  String get registrationDefaultQuestionsHelp =>
      'Safra automatically includes these read-only questions. You don’t need to add them again.';

  @override
  String get registrationPrimaryName => 'Primary participant full name';

  @override
  String get registrationPrimaryPhone => 'Primary participant phone number';

  @override
  String get registrationCompanionName => 'Companion full name';

  @override
  String get registrationCompanionRequired => 'Required for companions';

  @override
  String get registrationCustomQuestions => 'Custom Questions';

  @override
  String get registrationCustomQuestionMinimum =>
      'Add at least one custom question to save or publish the form.';

  @override
  String get registrationPreviewHelp =>
      'Try the custom questions here. This preview doesn’t save answers or upload files.';

  @override
  String get registrationBookingQuestions => 'Booking questions';

  @override
  String get registrationPrimaryQuestions => 'Primary participant questions';

  @override
  String get registrationCompanionPreview => 'Companion step';

  @override
  String get registrationCompanionPreviewHelp =>
      'These questions appear for each companion the traveler adds.';

  @override
  String get tripShareTitle => 'Share trip';

  @override
  String get tripShareDescription =>
      'Invite travelers with a link to this trip';

  @override
  String get tripShareFailed => 'Could not share this trip. Try again.';

  @override
  String get reservationConflictActive =>
      'You already have a reservation for this trip.';

  @override
  String get reservationConflictView => 'View existing reservation';

  @override
  String get reservationConflictKey =>
      'This booking attempt belongs to a different trip. Your answers are still here. Return to trip details before starting a new request.';

  @override
  String get reservationConflictState =>
      'Your reservation status changed while you were booking. Check your reservations or try again.';

  @override
  String get recoveryForgotAction => 'Forgot password?';

  @override
  String get recoveryForgotTitle => 'Forgot your password?';

  @override
  String get recoveryForgotInstructions =>
      'Enter the email address you use for Safra.';

  @override
  String get recoverySendLink => 'Send reset link';

  @override
  String get recoverySending => 'Requesting a reset link…';

  @override
  String get recoveryLinkRequested =>
      'If your account is eligible, we’ll send you a password reset email. Check your inbox and spam folder.';

  @override
  String recoveryResendIn(int seconds) {
    return 'Send another link in $seconds s';
  }

  @override
  String get recoveryBackToSignIn => 'Back to sign in';

  @override
  String get recoveryResetTitle => 'Reset your password';

  @override
  String get recoveryResetInstructions =>
      'Choose a new password for your Safra account.';

  @override
  String get recoveryNewPassword => 'New password';

  @override
  String get recoveryConfirmPassword => 'Confirm new password';

  @override
  String get recoveryShowConfirmation => 'Show password confirmation';

  @override
  String get recoveryHideConfirmation => 'Hide password confirmation';

  @override
  String get recoveryResetAction => 'Reset password';

  @override
  String get recoveryResetting => 'Resetting your password…';

  @override
  String get recoveryInvalidLink =>
      'This password reset link is invalid or has expired.';

  @override
  String get recoveryInvalidLinkInstructions =>
      'Request a new link to continue.';

  @override
  String get recoveryRequestNewLink => 'Request a new link';

  @override
  String get recoveryInvalidPassword =>
      'Check your new password and try again.';

  @override
  String get recoveryInvalidInput =>
      'Check the information you entered and try again.';

  @override
  String get recoveryUnavailable =>
      'Password recovery is temporarily unavailable. Try again later.';

  @override
  String get recoveryNetworkError =>
      'Check your internet connection and try again.';

  @override
  String get recoveryFailed => 'We couldn’t complete your request. Try again.';

  @override
  String get recoveryPasswordChanged =>
      'Your password was reset. Sign in with your new password.';

  @override
  String get expeditionArchived => 'Archived';

  @override
  String get expeditionTitle => 'Expedition';

  @override
  String get expeditionCheckInformation => 'Check trip information';

  @override
  String get expeditionOneServicePerLine => 'One service per line';

  @override
  String get expeditionPrepareTitle => 'Prepare Expedition';

  @override
  String get expeditionNewTitle => 'New Expedition';

  @override
  String get expeditionLogistics => 'Trip Logistics & Inclusions';

  @override
  String get expeditionPreparationProgress => 'Preparation progress';

  @override
  String get expeditionPrepareOptions => 'Prepare your expedition';

  @override
  String get expeditionTripInformation => 'Trip information';

  @override
  String get expeditionCoverImage => 'Cover image';

  @override
  String get expeditionRegistrationForm => 'Registration form';

  @override
  String get expeditionComplete => 'Complete';

  @override
  String get expeditionAddCover => 'Upload a public cover image';

  @override
  String get expeditionPublishForm => 'Publish a registration form';

  @override
  String get expeditionReviewed => 'Reviewed';

  @override
  String get expeditionOptional => 'Recommended, optional';

  @override
  String get expeditionReadinessUnavailable =>
      'Could not check publication requirements. Try again.';

  @override
  String get expeditionConnectToPublish =>
      'Connect to the internet to publish.';

  @override
  String get expeditionChecking => 'Checking…';

  @override
  String get expeditionStatusUnavailable => 'Status unavailable';

  @override
  String get expeditionPublishing => 'Publishing…';

  @override
  String get expeditionSaveAndExit => 'Save & exit';

  @override
  String get expeditionParticipantManagement => 'Participant management';

  @override
  String get expeditionManagement => 'Expedition management';

  @override
  String get expeditionUpdateLogistics => 'Review or modify expedition details';

  @override
  String get expeditionCoverImageTitle => 'Cover Image';

  @override
  String get expeditionCoverImageDescription =>
      'Upload or change your expedition image';

  @override
  String get expeditionViewLogistics => 'View saved trip details';

  @override
  String get expeditionPublishFailed =>
      'Could not publish the expedition. Try again.';

  @override
  String get expeditionRequirementsChanged =>
      'Check the cover image and published registration form, then try again.';

  @override
  String get expeditionOccupancyUnavailable => 'Occupancy unavailable. Retry.';

  @override
  String expeditionRoute(String departure, String destination) {
    return '$departure to $destination';
  }

  @override
  String expeditionDateRange(String start, String end, String duration) {
    return '$start – $end · $duration';
  }

  @override
  String expeditionCapacity(int capacity) {
    return 'Capacity $capacity';
  }

  @override
  String expeditionConfirmedSeats(int occupied, int capacity) {
    return '$occupied of $capacity seats confirmed';
  }

  @override
  String expeditionOccupancy(int percent) {
    return 'Occupancy $percent%';
  }

  @override
  String get expeditionDraftPreview =>
      'Unpublished expedition preview. Travelers cannot reserve a place yet.';

  @override
  String get expeditionListingPreview =>
      'Agency preview of the public listing.';

  @override
  String get expeditionReadOnlyLogistics =>
      'Trip details are read-only after the draft stage.';

  @override
  String get expeditionManageCover => 'Manage cover image';

  @override
  String get expeditionCoverUnavailable =>
      'Could not load the cover image. Try again.';

  @override
  String get expeditionUnsavedChanges => 'Unsaved changes';

  @override
  String get expeditionUnsavedChangesBody =>
      'Save your changes before leaving?';

  @override
  String get expeditionContinueEditing => 'Continue editing';

  @override
  String get expeditionDiscardChanges => 'Discard changes';

  @override
  String get expeditionDraftSaved => 'Draft saved';

  @override
  String get language => 'Language';

  @override
  String get useDeviceLanguage => 'Device language';

  @override
  String get english => 'English';

  @override
  String get french => 'Français';

  @override
  String get arabic => 'العربية';

  @override
  String get back => 'Back';

  @override
  String get explore => 'Explore';

  @override
  String get bookings => 'Bookings';

  @override
  String get alerts => 'Alerts';

  @override
  String get profile => 'Profile';

  @override
  String get home => 'Home';

  @override
  String get trips => 'Trips';

  @override
  String get settings => 'Device settings';

  @override
  String get uiThereIsNotEnoughCapacityForThis =>
      ' There is not enough capacity for this request.';

  @override
  String get ui1Day => '1 day';

  @override
  String get ui1Trip => '1 trip';

  @override
  String get uiA => 'A';

  @override
  String get uiActive => 'active';

  @override
  String get uiActiveTrips => 'Active Trips';

  @override
  String get uiActiveTrips2 => 'Active trips';

  @override
  String get uiAddAtLeastOneQuestion => 'Add at least one question.';

  @override
  String get uiAddCompanion => 'Add companion';

  @override
  String get uiAddQuestionField => 'Add question field';

  @override
  String get uiAddress => 'Address';

  @override
  String get uiAgencyName => 'Agency name';

  @override
  String get uiAgencyPortal => 'Agency Portal';

  @override
  String get uiAgencyProfile => 'Agency profile';

  @override
  String get uiAll => 'all';

  @override
  String get uiAll2 => 'All';

  @override
  String get uiAllMyReservations => 'All my reservations';

  @override
  String get uiAllowCompanions => 'Allow companions';

  @override
  String get uiAlreadyHaveAnAccountSignIn => 'Already have an account? Sign in';

  @override
  String get uiAnAgencySessionIsRequired => 'An Agency session is required.';

  @override
  String get uiAnnouncementPublished => 'Announcement published';

  @override
  String get uiAnnouncementTitle => 'Announcement title';

  @override
  String get uiAnnouncementsCouldNotBeLoadedCheckYour =>
      'Announcements could not be loaded. Check your connection and confirmed reservation access.';

  @override
  String get uiAny => 'Any';

  @override
  String get uiAnyDestination => 'Any destination';

  @override
  String get uiAnyWilaya => 'Any wilaya';

  @override
  String get uiAppliesTo => 'Applies to';

  @override
  String get uiApplyFilters => 'Apply filters';

  @override
  String get uiApprove => 'Approve';

  @override
  String get uiApproveCancellation => 'Approve cancellation';

  @override
  String get uiApproveCancellation2 => 'Approve cancellation?';

  @override
  String get uiApproved => 'approved';

  @override
  String get uiApproving => 'Approving...';

  @override
  String get uiApr => 'Apr';

  @override
  String get uiAr => 'ar';

  @override
  String get uiAtLeast12Characters => 'At least 12 characters';

  @override
  String get uiAtLeast6Characters => 'At least 6 characters';

  @override
  String get uiAttachAFile => 'Attach a file';

  @override
  String get uiAug => 'Aug';

  @override
  String get uiAvailable => 'Available';

  @override
  String get uiAvailablePlaces => 'Available places';

  @override
  String get uiBackToWelcome => 'Back to welcome';

  @override
  String get uiBody => 'body';

  @override
  String get uiBooking => 'Booking';

  @override
  String get uiBooking2 => 'booking';

  @override
  String get uiBothStartAndEndDatesAreRequired =>
      'Both start and end dates are required.';

  @override
  String get uiBroadcastAnnouncement => 'Broadcast Announcement';

  @override
  String get uiBroadcastTripAnnouncement => 'Broadcast Trip Announcement';

  @override
  String get uiBuildYourNextExpedition => 'BUILD YOUR NEXT EXPEDITION';

  @override
  String get uiCalculatedAutomaticallyIncludingBothDates =>
      'Calculated automatically, including both dates.';

  @override
  String get uiCancel => 'Cancel';

  @override
  String get uiCancelRequest => 'Cancel request';

  @override
  String get uiCancelTrip => 'Cancel trip';

  @override
  String get uiCancelTrip2 => 'Cancel trip?';

  @override
  String get uiCancellationApproved => 'Cancellation approved';

  @override
  String get uiCancellationRequested => 'Cancellation requested';

  @override
  String get uiCancelled => 'cancelled';

  @override
  String get uiCancelled2 => 'Cancelled';

  @override
  String get uiCapacity => 'capacity';

  @override
  String get uiCapacity2 => 'Capacity';

  @override
  String get uiCapacityRemaining => 'Capacity remaining';

  @override
  String get uiCategories => 'categories';

  @override
  String get uiCategory => 'Category';

  @override
  String get uiCategory2 => 'category';

  @override
  String get uiChangeInformation => 'Change information';

  @override
  String get uiChooseACoverImage => 'Choose a cover image';

  @override
  String get uiChooseADifferentAccountType => 'Choose a different account type';

  @override
  String get uiChooseADifferentImage => 'Choose a different image';

  @override
  String get uiChooseAJpegPngOrWebpImage =>
      'Choose a JPEG, PNG or WEBP image up to 10 MB.';

  @override
  String get uiChooseAPermittedPdfOrImageFile =>
      'Choose a permitted PDF or image file.';

  @override
  String get uiChooseAnAvailableOption => 'Choose an available option.';

  @override
  String get uiChooseAnOption => 'Choose an option';

  @override
  String get uiChooseAvailableOptions => 'Choose available options.';

  @override
  String get uiChooseDate => 'Choose date';

  @override
  String get uiChooseFile => 'Choose file';

  @override
  String get uiChooseImage => 'Choose image';

  @override
  String get uiChooseTheExperienceThatFitsYourJourney =>
      'Choose the experience that fits your journey.';

  @override
  String get uiChooseYourDateOfBirth => 'Choose your date of birth';

  @override
  String get uiChooseYourWilaya => 'Choose your wilaya';

  @override
  String get uiCity => 'city';

  @override
  String get uiCity2 => 'City';

  @override
  String get uiClearSearch => 'Clear search';

  @override
  String get uiCode => 'code';

  @override
  String get uiCompanyDetails => 'Company details';

  @override
  String get uiCompleteTheTripInformationBeforePublishingDrafts =>
      'Complete the trip information before publishing. Drafts can be updated later.';

  @override
  String get uiCompleted => 'completed';

  @override
  String get uiConfigureRequiredAndOptionalTravelerFields =>
      'Configure required and optional traveler fields.';

  @override
  String get uiConfigureTravelerQuestions => 'Configure traveler questions';

  @override
  String get uiConfirm => 'Confirm';

  @override
  String get uiConfirm2 => 'confirm';

  @override
  String get uiConfirmFromWaitingList => 'Confirm from waiting list';

  @override
  String get uiConfirmPassword => 'Confirm password';

  @override
  String get uiConfirmWaitingTraveler => 'Confirm waiting traveler?';

  @override
  String get uiConfirmed => 'confirmed';

  @override
  String get uiConfirmed2 => 'Confirmed';

  @override
  String get uiConfirmedTravelersInRecentReservations => 'Confirmed travelers';

  @override
  String get uiConfirmedTravelersWillBeNotified =>
      'Confirmed travelers will be notified.';

  @override
  String get uiContactEmail => 'Contact email';

  @override
  String get uiContactPhone => 'Contact phone';

  @override
  String get uiContinueToParticipants => 'Continue to participants';

  @override
  String get uiCouldNotSignOutOnDevice =>
      'Could not sign out on this device. Please try again.';

  @override
  String get uiCouldNotLoadTripsCheckYourConnection =>
      'Could not load trips. Check your connection and retry.';

  @override
  String get uiCouldNotMarkNotificationsAsReadPlease =>
      'Could not mark notifications as read. Please try again.';

  @override
  String get uiCouldNotReadTheSelectedImage =>
      'Could not read the selected image.';

  @override
  String get uiCouldNotUpdateReservationReviewRequiredAnswers =>
      'Could not update reservation. Review required answers and retry.';

  @override
  String get uiCoverImageUploaded => 'Cover image uploaded';

  @override
  String get uiCreateANewTrip => 'Create a new trip';

  @override
  String get uiCreateAgencyAccount => 'Create agency account';

  @override
  String get uiCreateAnAccount => 'Create an account';

  @override
  String get uiCreateAnAgencyAccount => 'Create an agency account';

  @override
  String get uiCreateAndPublishExpeditionsReviewReservationsAnd =>
      'Create and publish expeditions, review reservations, and manage travelers.';

  @override
  String get uiCreateDraft => 'Create draft';

  @override
  String get uiCreateNewExpedition => 'Create New Expedition';

  @override
  String get uiCreatePassword => 'Create password';

  @override
  String get uiCreateTravelerAccount => 'Create traveler account';

  @override
  String get uiCreateTrip => 'Create trip';

  @override
  String get uiCreateYourSafraAccount => 'Create your Safra account';

  @override
  String get uiCreateYourTravelerAccountToDiscoverTrips =>
      'Create your traveler account to discover trips and keep every request in one place.';

  @override
  String get uiCurrentTripDetailsUnavailableReservationDetailsAbove =>
      'Current trip details unavailable; reservation details above are still available.';

  @override
  String get uiDate => 'date';

  @override
  String get uiDateOfBirth => 'Date of birth';

  @override
  String get uiDatesPriceAvailability => 'Dates, price & availability';

  @override
  String get uiDec => 'Dec';

  @override
  String get uiDecision => 'decision';

  @override
  String get uiDeparture => 'departure';

  @override
  String get uiDeparture2 => 'Departure';

  @override
  String get uiDepartureWilaya => 'Departure Wilaya';

  @override
  String get uiDepartureWilaya2 => 'Departure wilaya';

  @override
  String get uiDescription => 'description';

  @override
  String get uiDescription2 => 'Description';

  @override
  String get uiDestination => 'destination';

  @override
  String get uiDestination2 => 'Destination';

  @override
  String get uiDestinationWilaya => 'Destination wilaya';

  @override
  String get uiDetails => 'Details';

  @override
  String get uiDiscoverAlgeriaTogether => 'DISCOVER ALGERIA TOGETHER';

  @override
  String get uiDiscoverAndShareYourNextExpedition =>
      'Discover and share your next expedition';

  @override
  String get uiDiscoverExpeditionsBookTripsManageReservationsAnd =>
      'Discover expeditions, book trips, manage reservations, and receive updates.';

  @override
  String get uiDraft => 'draft';

  @override
  String get uiDuration => 'duration';

  @override
  String get uiDuration2 => 'Duration';

  @override
  String get uiDurationInDays => 'Duration in days';

  @override
  String get uiEachParticipant => 'Each participant';

  @override
  String get uiEditFormQuestions => 'Edit form questions';

  @override
  String get uiEditProfile => 'Edit profile';

  @override
  String get uiEditRequest => 'Edit request';

  @override
  String get uiEditTrip => 'Edit trip';

  @override
  String get uiEditTripLogisticsInclusions =>
      'Edit Trip Logistics & Inclusions';

  @override
  String get uiEditingKeepsTheSameParticipantsAndForm =>
      'Editing keeps the same participants and form version. The agency will review your updated details.';

  @override
  String get uiEmail => 'email';

  @override
  String get uiEmailAddress => 'Email address';

  @override
  String get uiEn => 'en';

  @override
  String get uiEndDateMustNotBeBeforeThe =>
      'End date must not be before the start date.';

  @override
  String get uiEnds => 'Ends';

  @override
  String get uiEnterAFullName => 'Enter a full name.';

  @override
  String get uiEnterALongerAnswer => 'Enter a longer answer';

  @override
  String get uiEnterATitleAndMessage => 'Enter a title and message.';

  @override
  String get uiEnterAValidAlgerianPhoneNumber =>
      'Enter a valid Algerian phone number';

  @override
  String get uiEnterAValidEmailAddress => 'Enter a valid email address';

  @override
  String get uiEnterAValidEmailAddress2 => 'Enter a valid email address.';

  @override
  String get uiEnterAValidInternationalPhoneNumber =>
      'Enter a valid international phone number';

  @override
  String get uiEnterAValidNumber => 'Enter a valid number.';

  @override
  String get uiEnterAnAnswer => 'Enter an answer';

  @override
  String get uiEnterValidCapacity => 'Enter a valid capacity.';

  @override
  String get uiEnterYourAgencyName => 'Enter your agency name';

  @override
  String get uiEnterYourFullName => 'Enter your full name.';

  @override
  String get uiEnterYourPassword => 'Enter your password';

  @override
  String get uiError => 'error';

  @override
  String get uiExpeditionsCannotExceed365Days =>
      'Expeditions cannot exceed 365 days.';

  @override
  String get uiExploreAlgeria => 'Explore Algeria';

  @override
  String get uiFeatured => 'featured';

  @override
  String get uiFeb => 'Feb';

  @override
  String get uiFieldType => 'Field type';

  @override
  String get uiFields => 'fields';

  @override
  String get uiFile => 'file';

  @override
  String get uiFilterTrips => 'Filter trips';

  @override
  String get uiFilterTrips2 => 'Filter Trips';

  @override
  String get uiFindAndManageYourExpeditions =>
      'Find and manage your expeditions';

  @override
  String get uiFirstName => 'First name';

  @override
  String get uiFolder => 'folder';

  @override
  String get uiFormBuilder => 'Form Builder';

  @override
  String get uiFormPreview => 'Form Preview';

  @override
  String get uiFormTitle => 'Form title';

  @override
  String get uiFr => 'fr';

  @override
  String get uiFull => 'Full';

  @override
  String get uiFullName => 'Full name';

  @override
  String get uiFullName2 => 'Full name *';

  @override
  String get uiGoodMorning => 'Good morning';

  @override
  String get uiHereIsWhatIsHappeningWithYour =>
      'Here is what is happening with your expeditions.';

  @override
  String get uiHidePassword => 'Hide password';

  @override
  String get uiHomeCity => 'Home city';

  @override
  String get uiHomeCityOptional => 'Home city (optional)';

  @override
  String get uiHowSafraWorks => 'How Safra works';

  @override
  String get uiIConfirmTheseDetailsAreAccurate =>
      'I confirm these details are accurate';

  @override
  String get uiId => 'id';

  @override
  String get uiImage => 'image';

  @override
  String get uiImportantUpdate => 'Important update';

  @override
  String get uiIncluded => 'Included';

  @override
  String get uiIncludedServices => 'Included services';

  @override
  String get uiIndividualReservationsOnly => 'Individual reservations only';

  @override
  String get uiInfo => 'info';

  @override
  String get uiInstructions => 'instructions';

  @override
  String get uiInstructions2 => 'Instructions';

  @override
  String get uiInsufficientCapacity => 'INSUFFICIENT_CAPACITY';

  @override
  String get uiJan => 'Jan';

  @override
  String get uiJoinTheJourney => 'Join the journey';

  @override
  String get uiJpeg => 'jpeg';

  @override
  String get uiJpegPngOrWebpUpTo10 => 'JPEG, PNG or WEBP · up to 10 MB';

  @override
  String get uiJpg => 'jpg';

  @override
  String get uiJul => 'Jul';

  @override
  String get uiJun => 'Jun';

  @override
  String get uiKeepReservation => 'Keep reservation';

  @override
  String get uiKeepReservation2 => 'Keep Reservation';

  @override
  String get uiKeepTravelersInformedWithAClearTrip =>
      'Keep travelers informed with a clear trip announcement.';

  @override
  String get uiKeepTrip => 'Keep trip';

  @override
  String get uiKeepYourExpeditionInformationAndRegistrationForms =>
      'Keep your expedition information and registration forms up to date before publishing.';

  @override
  String get uiLabel => 'label';

  @override
  String get uiLastName => 'Last name';

  @override
  String get uiLeaveWaitingList => 'Leave waiting list';

  @override
  String get uiLetATravelerRegisterAdditionalParticipants =>
      'Let a traveler register additional participants.';

  @override
  String get uiLiveTripServiceIsNotEnabledStart =>
      'Live trip service is not enabled. Start the backend and enable API mode.';

  @override
  String get uiLocalPreferenceForThisAppSessionOnly =>
      'Local preference for this app session only. Does not enable push delivery or change your inbox.';

  @override
  String get uiLogOut => 'Log Out';

  @override
  String get uiLogOut2 => 'Log out';

  @override
  String get uiLogOutOfSafra => 'Log out of Safra?';

  @override
  String get uiManageExpedition => 'Manage Expedition';

  @override
  String get uiMar => 'Mar';

  @override
  String get uiMarkAllAsRead => 'Mark all as read';

  @override
  String get uiMarkAsUrgent => 'Mark as urgent';

  @override
  String get uiMax => 'max';

  @override
  String get uiMaximumParticipantsPerReservation =>
      'Maximum participants per reservation';

  @override
  String get uiMay => 'May';

  @override
  String get uiMessageToAcceptedTravelers => 'Message to accepted travelers';

  @override
  String get uiMin => 'min';

  @override
  String get uiMostAvailable => 'Most available';

  @override
  String get uiMyExpeditions => 'My Expeditions';

  @override
  String get uiMyReservations => 'My Reservations';

  @override
  String get uiName => 'name';

  @override
  String get uiNewQuestion => 'New question';

  @override
  String get uiNewToSafraCreateAnAccount => 'New to Safra? Create an account';

  @override
  String get uiNoAlertsYet => 'No alerts yet.';

  @override
  String get uiNoAnnouncementsHaveBeenPublishedForThis =>
      'No announcements have been published for this trip.';

  @override
  String get uiNoConfirmedParticipantsYet => 'No confirmed participants yet.';

  @override
  String get uiNoPriceRangeAvailableYet => 'No price range available yet';

  @override
  String get uiNoPublishedRegistrationFormIsAvailable =>
      'No published registration form is available.';

  @override
  String get uiNoReservationRequestsFound => 'No reservation requests found.';

  @override
  String get uiNoReservationRequestsYet => 'No reservation requests yet.';

  @override
  String get uiNoReservationsInThisCategoryYet =>
      'No reservations in this category yet.';

  @override
  String get uiNoTripsMatchYourSearch => 'No trips match your search.';

  @override
  String get uiNoTripsYet => 'No trips yet.';

  @override
  String get uiNoTripsYetCreateYourFirstTrip =>
      'No trips yet. Create your first trip.';

  @override
  String get uiNotIncluded => 'Not included';

  @override
  String get uiNotProvided => 'Not provided';

  @override
  String get uiNotificationPreference => 'Notification preference';

  @override
  String get pushCopyTestToken => 'Copy Firebase test token';

  @override
  String get pushTestTokenCopied => 'Firebase test token copied.';

  @override
  String get pushNotifications => 'Push notifications';

  @override
  String get pushReminderTitle => 'Stay up to date with Safra';

  @override
  String get pushReminderAction => 'Enable notifications';

  @override
  String get pushReminderTraveler =>
      'Get notified when an agency responds to your booking or shares a trip update.';

  @override
  String get pushReminderAgency =>
      'Get notified when travelers request a place or ask to cancel a booking.';

  @override
  String get pushNotificationsDescription =>
      'Receive reservation and trip updates on this device.';

  @override
  String get pushPermissionBlocked =>
      'Notifications are blocked. Enable them in your device settings.';

  @override
  String get pushSettingsError =>
      'Could not update notification settings. Try again.';

  @override
  String get uiNotifications => 'Notifications';

  @override
  String get uiNotificationsCouldNotBeLoadedCheckYour =>
      'Notifications could not be loaded. Check your connection and sign-in status.';

  @override
  String get uiNov => 'Nov';

  @override
  String get uiNumber => 'number';

  @override
  String get uiOccupancy0 => 'Occupancy: 0%';

  @override
  String get uiOct => 'Oct';

  @override
  String get uiOfferOpenedSeatsToWaitingTravelersIn =>
      'Offer opened seats to waiting travelers in queue order.';

  @override
  String get uiOfficialOneWayUpdatesFromYourTrip =>
      'Official one-way updates from your trip organizer. No participant identities are shared.';

  @override
  String get uiOpenAnnouncementsFromAConfirmedReservationOr =>
      'Open announcements from a confirmed reservation or a trip notification.';

  @override
  String get uiOptionalReason => 'Optional reason';

  @override
  String get uiParticipant => 'participant';

  @override
  String get uiParticipants => 'participants';

  @override
  String get uiParticipants2 => 'Participants';

  @override
  String get uiParticipantsRoster => 'Participants roster';

  @override
  String get uiParticipantsRoster2 => 'Participants Roster';

  @override
  String get uiPassword => 'Password';

  @override
  String get uiPasswordsMustMatch => 'Passwords must match';

  @override
  String get uiPdf => 'pdf';

  @override
  String get uiPending => 'Pending';

  @override
  String get uiPending2 => 'pending';

  @override
  String get uiPendingRequestsInRecentReservations => 'Pending requests';

  @override
  String get uiPendingReview => 'Pending review';

  @override
  String get uiPhone => 'phone';

  @override
  String get uiPhone213 => 'Phone (+213…)';

  @override
  String get uiPhoneNumber => 'Phone number';

  @override
  String get uiPhoneE164 => 'phone_e164';

  @override
  String get uiPlaceholder => 'placeholder';

  @override
  String get uiPlaces => 'Places';

  @override
  String get uiPlanRequirements => 'Plan & requirements';

  @override
  String get uiPleaseCheckYourConnectionAndTryAgain =>
      'Please check your connection and try again.';

  @override
  String get uiPng => 'png';

  @override
  String get uiPremium => 'premium';

  @override
  String get uiPreview => 'Preview';

  @override
  String get uiPreviewPublicListing => 'Preview public listing';

  @override
  String get uiPrice => 'Price';

  @override
  String get uiPriceDzd => 'Price (DZD)';

  @override
  String get tripPriceRequired => 'Enter a price.';

  @override
  String get tripPriceFormat =>
      'Enter a price like 1500.50, with up to two decimal places.';

  @override
  String get tripPriceNegative => 'The price must be zero or more.';

  @override
  String get tripPriceTooLarge =>
      'The price must be at most 9,999,999,999.99 DZD.';

  @override
  String get uiPricePerPerson => 'Price per person';

  @override
  String get uiPrice2 => 'Price ↑';

  @override
  String get uiPrice3 => 'Price ↓';

  @override
  String get uiPriceHighToLow => 'Price: high to low';

  @override
  String get uiPriceLowToHigh => 'Price: low to high';

  @override
  String get uiPrimaryParticipantFullName => 'Primary participant full name *';

  @override
  String get uiPrimaryTraveler => 'Primary traveler';

  @override
  String get uiProfileDetailsAreUnavailableSignInOr =>
      'Profile details are unavailable. Sign in or check your connection.';

  @override
  String get uiProfileUpdated => 'Profile updated';

  @override
  String get uiProfileWasNotSavedCheckYourConnection =>
      'Profile was not saved. Check your connection and try again.';

  @override
  String get uiPublicCoverImage => 'Public cover image';

  @override
  String get uiPublishAnnouncement => 'Publish announcement';

  @override
  String get uiPublishExpeditionsAndManageEveryTravelerRequest =>
      'Publish expeditions and manage every traveler request in one place.';

  @override
  String get uiPublishRegistrationForm => 'Publish registration form';

  @override
  String get uiPublishTrip => 'Publish trip';

  @override
  String get uiPublished => 'published';

  @override
  String get uiPublishedExpeditions => 'Published expeditions';

  @override
  String get uiPurpose => 'purpose';

  @override
  String get uiQuery => 'query';

  @override
  String get uiQuestionLabel => 'Question label';

  @override
  String get uiRead => 'Read';

  @override
  String get uiReason => 'reason';

  @override
  String get uiReasonForRejection => 'Reason for rejection';

  @override
  String get uiRecentRequests => 'Recent Requests';

  @override
  String get uiRefreshRequests => 'Refresh requests';

  @override
  String get uiRegistrationCouldNotBeCompleted =>
      'Registration could not be completed.';

  @override
  String get uiRegistrationForm => 'Registration form';

  @override
  String get uiRegistrationFormBuilder => 'Registration Form Builder';

  @override
  String get uiRegistrationFormPublished => 'Registration form published';

  @override
  String get uiRegistrationFormSaved => 'Registration form saved';

  @override
  String get uiRegistrationQuestions => 'Registration Questions';

  @override
  String get uiRegisterAsMe => 'Register as me';

  @override
  String get uiReject => 'reject';

  @override
  String get uiReject2 => 'Reject';

  @override
  String get uiRejectWithReason => 'Reject with reason';

  @override
  String get uiRejected => 'Rejected';

  @override
  String get uiRejected2 => 'rejected';

  @override
  String get uiRemoveCompanion => 'Remove companion';

  @override
  String get uiRemoveFile => 'Remove file';

  @override
  String get uiRemoveSelection => 'Remove selection';

  @override
  String get uiReplaceCover => 'Replace cover';

  @override
  String get uiRequestAPlace => 'Request a place';

  @override
  String get uiRequestCancellation => 'Request Cancellation';

  @override
  String get uiRequestCancellation2 => 'Request cancellation';

  @override
  String get uiRequestCancellation3 => 'Request Cancellation?';

  @override
  String get uiRequestSent => 'Request sent';

  @override
  String get uiRequestUpdated => 'Request updated';

  @override
  String get uiRequests => 'Requests';

  @override
  String get uiRequired => 'Required';

  @override
  String get uiRequirements => 'Requirements';

  @override
  String get uiReservationConfirmed => 'Reservation confirmed';

  @override
  String get uiReservationDetails => 'Reservation Details';

  @override
  String get uiReservationNotFound => 'Reservation not found.';

  @override
  String get uiReservationRejected => 'Reservation rejected';

  @override
  String get uiReservationRequest => 'Reservation request';

  @override
  String get uiReservationRequestSent => 'Reservation Request Sent';

  @override
  String get uiReservationStatusUpdated => 'Reservation status updated';

  @override
  String get uiResetAllFilters => 'Reset all filters';

  @override
  String get uiRetry => 'Retry';

  @override
  String get uiRetryLoadingWilayas => 'Retry loading wilayas';

  @override
  String get uiRetryReservationCheck => 'Retry reservation check';

  @override
  String get uiReview => 'Review';

  @override
  String get uiReviewParticipantRequests => 'Review participant requests';

  @override
  String get uiReviewRequestsAndMakeDecisions =>
      'Review requests and make decisions';

  @override
  String get uiReviewReservation => 'Review Reservation';

  @override
  String get uiReviewReservation2 => 'Review reservation';

  @override
  String get uiRoute => 'Route';

  @override
  String get uiSafra => 'Safra';

  @override
  String get uiSaveChanges => 'Save changes';

  @override
  String get uiSaveProfile => 'Save profile';

  @override
  String get uiSaveQuestion => 'Save question';

  @override
  String get uiSaveRegistrationForm => 'Save registration form';

  @override
  String get uiSavedCover => 'Saved cover';

  @override
  String get uiSavedCoverImageCouldNotBeDisplayed =>
      'Saved cover image could not be displayed.';

  @override
  String get uiSaving => 'Saving…';

  @override
  String get uiSchedule => 'Schedule';

  @override
  String get uiScheduleDetails => 'Schedule details';

  @override
  String get uiSearch58Wilayas => 'Search 58 Wilayas';

  @override
  String get uiSearchTravelerName => 'Search traveler name...';

  @override
  String get uiSearchTravelerName2 => 'Search traveler name…';

  @override
  String get uiSearchTrips => 'Search trips';

  @override
  String get uiSearchTripsPlacesOrAgencies =>
      'Search trips, places, or agencies';

  @override
  String get uiSeeReservationDetails => 'See reservation details';

  @override
  String get uiSeeWhatTravelersWillSee => 'See what travelers will see';

  @override
  String get uiSelectACategoryAndBothWilayas =>
      'Select a category and both Wilayas.';

  @override
  String get uiSelectADate => 'Select a date';

  @override
  String get uiSelectStartAndEndDates => 'Select start and end dates';

  @override
  String get uiSelectedCover => 'Selected cover';

  @override
  String get uiSendAnUpdateToConfirmedTravelers =>
      'Send an update to confirmed travelers';

  @override
  String get uiSep => 'Sep';

  @override
  String get uiServices => 'Services';

  @override
  String get uiShowPassword => 'Show password';

  @override
  String get uiSignIn => 'Sign in';

  @override
  String get uiSignInToDiscoverExpeditionsOrManage =>
      'Sign in to discover expeditions or manage the ones you publish.';

  @override
  String get uiSignInToRequestAPlaceOr =>
      'Sign in to request a place or check your reservation.';

  @override
  String get uiSignInToSeeYourReservations =>
      'Sign in to see your reservations.';

  @override
  String get uiSignature => 'signature';

  @override
  String get uiSigningOut => 'Signing out...';

  @override
  String get uiSoonest => 'Soonest';

  @override
  String get uiSoonestDeparture => 'Soonest departure';

  @override
  String get uiSortTrips => 'Sort Trips';

  @override
  String get uiStarts => 'Starts';

  @override
  String get uiStatus => 'status';

  @override
  String get uiStatusHistory => 'Status history';

  @override
  String get uiSubmitReservationRequest => 'Submit Reservation Request';

  @override
  String get uiT => 'T';

  @override
  String get uiTargetExpeditionConfirmedTravelers =>
      'Target expedition · confirmed travelers';

  @override
  String get uiText => 'text';

  @override
  String get uiTextarea => 'textarea';

  @override
  String get uiTheAgencyReviewsWaitlistedRequestsAndChooses =>
      'The agency reviews waitlisted requests and chooses replacements manually. No seat is assigned automatically.';

  @override
  String get uiTheLocalWilayaCatalogIsUnavailableOr =>
      'The local Wilaya catalog is unavailable or incomplete.';

  @override
  String get uiTheRequestCouldNotBeSubmittedCheck =>
      'The request could not be submitted. Check required answers and uploaded files, then try again.';

  @override
  String get uiTheWaitingListIsEmpty => 'The waiting list is empty.';

  @override
  String get uiTheWilayaCatalogCouldNotBeLoaded =>
      'The wilaya catalog could not be loaded.';

  @override
  String get uiThisFileExceedsTheQuestionSizeLimit =>
      'This file exceeds the question size limit.';

  @override
  String get uiThisIsHowTravelersWillSeeAnd =>
      'This is how travelers will see and fill out the form.';

  @override
  String get uiThisReservationWillBeCancelledImmediatelyAnd =>
      'This reservation will be cancelled immediately and cannot be restored.';

  @override
  String get uiThisTripIsNotCurrentlyAvailable =>
      'This trip is not currently available.';

  @override
  String get uiThisWillTriggerAnUrgentNotificationFor =>
      'This will trigger an urgent notification for travelers.';

  @override
  String get uiTimestamp => 'timestamp';

  @override
  String get uiTitle => 'title';

  @override
  String get uiTooManyFiles => 'Too many files.';

  @override
  String get uiTotal => 'Total';

  @override
  String get uiTravelAgency => 'Travel agency';

  @override
  String get uiTravelTogether => 'Travel together';

  @override
  String get uiTraveler => 'Traveler';

  @override
  String get uiTraveler2 => 'traveler';

  @override
  String get uiTravelerProfile => 'Traveler Profile';

  @override
  String get uiTravelerRequest => 'Traveler request';

  @override
  String get uiTravelerViewSimulator => 'Traveler View Simulator';

  @override
  String get uiTravelersDiscoverMemorableTripsAgenciesCreateAnd =>
      'Travelers discover memorable trips. Agencies create and manage them. Safra brings both sides together across Algeria.';

  @override
  String get uiTrip => 'trip';

  @override
  String get uiTrip2 => 'Trip';

  @override
  String get uiTripAnnouncements => 'Trip announcements';

  @override
  String get uiTripAnnouncements2 => 'Trip Announcements';

  @override
  String get uiTripCancelled => 'Trip cancelled';

  @override
  String get uiTripDetails => 'Trip Details';

  @override
  String get uiTripDetailsUnavailable => 'Trip details unavailable';

  @override
  String get uiTripHasStarted => 'Trip has started';

  @override
  String get uiTripManagement => 'Trip management';

  @override
  String get uiTripMedia => 'Trip media';

  @override
  String get uiTripNotFound => 'Trip not found';

  @override
  String get uiTripPublished => 'Trip published';

  @override
  String get uiTripRegistration => 'Trip Registration';

  @override
  String get uiTripTitle => 'Trip title';

  @override
  String get uiTripsPublishedByTravelAgencies =>
      'Trips published by travel agencies';

  @override
  String get uiTryAgain => 'Try again';

  @override
  String get uiUnableToChangeReservationStatusPleaseTry =>
      'Unable to change reservation status. Please try again.';

  @override
  String get uiUnableToLeaveTheWaitingList =>
      'Unable to leave the waiting list.';

  @override
  String get uiUnableToLoadReservationRetry =>
      'Unable to load reservation. Retry';

  @override
  String get uiUnableToLoadReservationsCheckYourConnection =>
      'Unable to load reservations. Check your connection and retry.';

  @override
  String get uiUnableToLoadTheAgencyRegistrationForm =>
      'Unable to load the agency registration form.';

  @override
  String get uiUnableToLoadThisReservationPleaseSign =>
      'Unable to load this reservation. Please sign in or retry.';

  @override
  String get uiUnableToLoadTripFiltersCheckYour =>
      'Unable to load trip filters. Check your connection and retry.';

  @override
  String get uiUnableToSignInPleaseTryAgain =>
      'Unable to sign in. Please try again.';

  @override
  String get uiUnavailable => 'Unavailable';

  @override
  String get uiUnread => 'Unread';

  @override
  String get uiUnverified => 'unverified';

  @override
  String get uiUpdateTripDetails => 'Update trip details';

  @override
  String get uiUploadCover => 'Upload cover';

  @override
  String get uiUploadFailedCheckYourConnectionAndTry =>
      'Upload failed. Check your connection and try again.';

  @override
  String get uiUploading => 'Uploading...';

  @override
  String get uiUrl => 'url';

  @override
  String get uiUseAValidDateInYyyyMm =>
      'Use a valid date in YYYY-MM-DD format.';

  @override
  String get uiUseAtLeast12Characters => 'Use at least 12 characters';

  @override
  String get uiUseAtLeast6Characters => 'Use at least 6 characters';

  @override
  String get uiUse6To128Characters => 'Use 6 to 128 characters';

  @override
  String get uiUseAtMost128Characters => 'Use at most 128 characters';

  @override
  String get uiUseAtMost160CharactersForYour =>
      'Use at most 160 characters for your full name';

  @override
  String get uiUseInternationalFormatForExample213555123456 =>
      'Use international format, for example +213555123456';

  @override
  String get uiUseInternationalFormatForExample2135551234562 =>
      'Use international format, for example +213555123456.';

  @override
  String get uiUseInternationalPhoneFormat => 'Use international phone format.';

  @override
  String get uiValue => 'value';

  @override
  String get uiVerified => 'verified';

  @override
  String get uiViewAll => 'View all';

  @override
  String get uiViewConfirmedTravelers => 'View confirmed travelers';

  @override
  String get uiViewTheFifoWaitingQueue => 'View the FIFO waiting queue';

  @override
  String get uiViewTripReservationDetails => 'View trip & reservation details';

  @override
  String get uiVisibility => 'visibility';

  @override
  String get uiWaitForUploadsToFinish => 'Wait for uploads to finish.';

  @override
  String get uiWaitingList => 'Waiting List';

  @override
  String get uiWaitingListQueue => 'Waiting List Queue';

  @override
  String get uiWaitlisted => 'Waitlisted';

  @override
  String get uiSingleChoice => 'single_choice';

  @override
  String get uiMultipleChoice => 'multiple_choice';

  @override
  String get uiWaitlisted2 => 'waitlisted';

  @override
  String get uiWebp => 'webp';

  @override
  String get uiWebsite => 'Website';

  @override
  String get uiWebsiteUrl => 'Website URL';

  @override
  String get uiWelcomeBack => 'Welcome back';

  @override
  String get uiWhereToBegin => 'Where to begin';

  @override
  String get uiWilaya => 'Wilaya';

  @override
  String get uiWilayaOfResidence => 'Wilaya of residence';

  @override
  String get uiWilayas => 'wilayas';

  @override
  String get uiWithdraw => 'Withdraw';

  @override
  String get uiWithdrawReservation => 'Withdraw Reservation?';

  @override
  String get uiYouHaveNoNotificationsYet => 'You have no notifications yet.';

  @override
  String get uiYouLeftTheWaitingList => 'You left the waiting list';

  @override
  String get uiYouExampleCom => 'you@example.com';

  @override
  String get uiYourRequests => 'Your requests';

  @override
  String get uiYourReservationWillStayConfirmedUntilThe =>
      'Your reservation will stay confirmed until the agency approves your cancellation request.';

  @override
  String get uiYourSafraJourneyStartsHere => 'YOUR SAFRA JOURNEY STARTS HERE';

  @override
  String get uiYourTrip => 'Your trip';

  @override
  String get tripCategorySahara => 'Sahara';

  @override
  String get tripCategoryHiking => 'Hiking';

  @override
  String get tripCategoryCamping => 'Camping';

  @override
  String get tripCategoryCultural => 'Cultural';

  @override
  String get tripCategoryBeach => 'Beach';

  @override
  String get tripCategoryFamily => 'Family';

  @override
  String get tripCategorySchool => 'School';

  @override
  String get tripCategoryOthers => 'Others';

  @override
  String tripCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trips',
      one: '1 trip',
    );
    return '$_temp0';
  }

  @override
  String dayCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String travelerCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count travelers',
      one: '1 traveler',
    );
    return '$_temp0';
  }

  @override
  String participantCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count participants',
      one: '1 participant',
    );
    return '$_temp0';
  }

  @override
  String spotCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count spots',
      one: '1 spot',
    );
    return '$_temp0';
  }

  @override
  String placeCount(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count places',
      one: '1 place',
    );
    return '$_temp0';
  }

  @override
  String availablePlaces(int available, int total) {
    return '$available of $total places available';
  }

  @override
  String pricePerTraveler(String price) {
    return '$price DZD / traveler';
  }

  @override
  String pricePerPerson(String price) {
    return '$price DZD / person';
  }

  @override
  String pricePerTravelerLong(String price) {
    return '$price DZD per traveler';
  }

  @override
  String companionNumber(int number) {
    return 'Companion $number';
  }

  @override
  String goodMorningName(String name) {
    return 'Good morning, $name';
  }

  @override
  String requestCount(int count) {
    return '$count Requests';
  }

  @override
  String confirmedTravelerCount(int count) {
    return '$count Confirmed Travelers';
  }

  @override
  String attachmentCount(int count) {
    return '$count attachment(s) submitted';
  }

  @override
  String reservationReference(String code) {
    return 'Reference: $code';
  }

  @override
  String bookingReference(String code) {
    return 'Booking reference: $code';
  }

  @override
  String reservationStatus(String status) {
    return 'Status: $status';
  }

  @override
  String agencyStatus(String status) {
    return 'Agency status: $status';
  }

  @override
  String departureRoute(String departure, String destination, int days) {
    return '$departure to $destination · $days days';
  }

  @override
  String placeAvailable(int count) {
    return '$count places left';
  }

  @override
  String meetingPoint(String location) {
    return 'Meeting point: $location';
  }

  @override
  String agencyNameLabel(String name) {
    return 'Agency: $name';
  }

  @override
  String destinationLabel(String name) {
    return 'Destination: $name';
  }

  @override
  String startsLabel(String date) {
    return 'Starts: $date';
  }

  @override
  String endsLabel(String date) {
    return 'Ends: $date';
  }

  @override
  String durationLabel(int days) {
    return 'Duration: $days days';
  }

  @override
  String pricePerTravelerLabel(String price) {
    return 'Price per traveler: $price DZD';
  }

  @override
  String fieldRequired(String field) {
    return '$field is required.';
  }

  @override
  String minimumValue(String value) {
    return 'Minimum: $value';
  }

  @override
  String maximumValue(String value) {
    return 'Maximum: $value';
  }

  @override
  String minimumLength(int count) {
    return 'Enter at least $count characters.';
  }

  @override
  String maximumLength(int count) {
    return 'Enter at most $count characters.';
  }

  @override
  String fileLimit(int count) {
    return 'This question allows at most $count file(s).';
  }

  @override
  String enterField(String field) {
    return 'Enter $field';
  }

  @override
  String selectField(String field) {
    return 'Select $field';
  }

  @override
  String uploadedAttachment(int number) {
    return 'Uploaded attachment $number';
  }

  @override
  String get enterFirstName => 'Enter your first name';

  @override
  String get enterLastName => 'Enter your last name';

  @override
  String get newExpeditionStep => 'New Expedition (1/3)';

  @override
  String get helpBody =>
      'Safra connects travelers with domestic trip organizers in Algeria.\n\nReservation requests are reviewed manually by the agency. Pending requests do not hold seats.\n\nConfirmed travelers can read one-way trip announcements. There is no participant chat.\n\nSafra does not process trip payments or refunds in the app.\n\nProfile changes require a connection. Push notifications can be enabled in device settings.';

  @override
  String submittedOn(String date) {
    return 'Submitted $date';
  }

  @override
  String departureCountdown(int days, int hours) {
    return 'Departure in $days days and $hours hours';
  }

  @override
  String requestSentCount(int count) {
    return 'Your request for $count participants has been sent to the agency for manual review.';
  }

  @override
  String requestApprovalSpots(int count) {
    return 'Approve request ($count spots)';
  }

  @override
  String reserveSeats(int count, String code) {
    return 'Reserve $count seats for $code?';
  }

  @override
  String waitQueueSpots(int count) {
    return '$count spots · Waiting queue';
  }

  @override
  String reservationWithStatus(String status) {
    return 'View your $status reservation';
  }

  @override
  String upToTravelers(int count) {
    return 'Up to $count travelers, including you. Each companion answers the same participant questions.';
  }

  @override
  String tripPriceRange(String minimum, String maximum) {
    return 'Published trip prices: $minimum to $maximum DZD';
  }

  @override
  String get uiAlgeria => 'Algeria';

  @override
  String get uiDepartureCity => 'Departure city';

  @override
  String get uiDestinationCity => 'Destination city';

  @override
  String get uiDepartureLocation => 'Departure location';

  @override
  String get uiDestinationLocation => 'Destination location';

  @override
  String get uiDestinationWilaya2 => 'Destination Wilaya';

  @override
  String get uiOptional => 'Optional';

  @override
  String get uiNoPhone => 'No phone';

  @override
  String get uiQuestion => 'Question';

  @override
  String upToParticipantsPerRequest(int count) {
    return 'Up to $count participants per request';
  }

  @override
  String confirmedCapacity(int confirmed, int capacity) {
    return '$confirmed/$capacity confirmed';
  }

  @override
  String participantNumber(int number) {
    return 'Participant $number';
  }

  @override
  String cancelReservedSeats(String code, int count) {
    return 'Cancel $code and release $count reserved seat(s)?';
  }

  @override
  String get nextActionPending =>
      'Wait for agency review. You may edit or withdraw this request.';

  @override
  String get nextActionWaitlisted =>
      'The agency will contact you if a place becomes available.';

  @override
  String get nextActionConfirmed =>
      'Your place is confirmed. Check the meeting details before departure.';

  @override
  String get nextActionCancellation =>
      'Awaiting agency approval of your cancellation.';

  @override
  String get nextActionRejected => 'The agency declined this request.';

  @override
  String get nextActionClosed => 'This reservation is closed.';

  @override
  String get uiUnableVerifySession =>
      'Unable to verify your session. Check your connection.';

  @override
  String get uiSessionExpired => 'Your session has expired.';

  @override
  String get uiSessionRefreshFailed => 'Your session could not be refreshed.';

  @override
  String get uiRequestCouldNotBeCompleted =>
      'The request could not be completed.';

  @override
  String get uiCancellationRequestSubmitted => 'Cancellation request submitted';

  @override
  String get uiReservationCancelled => 'Reservation cancelled';

  @override
  String get uiReservationWaitlisted => 'Reservation waitlisted';

  @override
  String get uiReservationCancellationApproved =>
      'Reservation cancellation approved';

  @override
  String get uiNewReservationRequest => 'New reservation request';

  @override
  String get statusCancelledByTraveler => 'Cancelled by traveler';

  @override
  String get statusCancelledByAgency => 'Cancelled by agency';

  @override
  String notificationTripCancelled(String trip) {
    return 'The trip \'$trip\' has been cancelled by the agency.';
  }

  @override
  String notificationTripCancelledByAgency(String agency, String trip) {
    return '$agency cancelled the trip \'$trip\'.';
  }

  @override
  String notificationTravelerRequest(String traveler, String trip) {
    return '$traveler requested a place on $trip.';
  }

  @override
  String notificationTravelerCancellationRequest(String traveler, String trip) {
    return '$traveler requested to cancel a reservation for $trip.';
  }

  @override
  String notificationAgencyConfirmed(String agency, String trip) {
    return '$agency confirmed your reservation for $trip.';
  }

  @override
  String notificationAgencyDeclined(String agency, String trip) {
    return '$agency declined your reservation for $trip.';
  }

  @override
  String notificationAgencyWaitlisted(String agency, String trip) {
    return '$agency waitlisted your reservation for $trip.';
  }

  @override
  String notificationAgencyCancellationApproved(String agency, String trip) {
    return '$agency approved cancellation of your reservation for $trip.';
  }

  @override
  String notificationReason(String reason) {
    return 'Reason: $reason';
  }

  @override
  String notificationCancellationSubmitted(String trip) {
    return 'A cancellation request was submitted for $trip.';
  }

  @override
  String notificationReservationCancelled(String trip) {
    return 'Your reservation for $trip was cancelled.';
  }

  @override
  String notificationReservationStatus(String trip, String status) {
    return 'Your reservation for $trip is now $status.';
  }

  @override
  String notificationNewRequest(String code, String trip) {
    return '$code was submitted for $trip.';
  }

  @override
  String createAccountType(String type) {
    return 'Create a $type account';
  }

  @override
  String get integrationOffline => 'You\'re offline';

  @override
  String get integrationSavedInformation =>
      'Showing previously saved information.';

  @override
  String get integrationBackendUnavailable => 'Safra can\'t connect right now';

  @override
  String get integrationSynchronizing => 'Synchronizing your information...';

  @override
  String get integrationCacheEmpty =>
      'This information hasn\'t been saved on your device yet. Connect to the internet to load it.';

  @override
  String get integrationCacheMiss =>
      'This information has not been saved on this device. Connect to the internet to load it.';

  @override
  String get integrationBackOnlineUpdated =>
      'You\'re back online. Information updated.';

  @override
  String get integrationBackOnline => 'You\'re back online.';

  @override
  String get integrationOfflineAction =>
      'Connect to the internet to complete this action.';

  @override
  String get integrationAttachmentOffline =>
      'Connect to the internet to open or download this attachment.';

  @override
  String get integrationNoPreview =>
      'No preview is available for this file type. Use Download instead.';

  @override
  String get integrationNoOpenApp =>
      'No app can open this file. Use Download instead.';

  @override
  String get integrationTapToOpen => 'Tap to open';

  @override
  String get integrationDownloadAttachment => 'Download attachment';

  @override
  String get integrationAttachmentForbidden =>
      'You do not have access to this attachment.';

  @override
  String get integrationAttachmentMissing =>
      'This attachment is no longer available.';

  @override
  String get integrationAttachmentError =>
      'Could not open the attachment. Check your connection and try again.';

  @override
  String get integrationPublishChanges =>
      'Publish changes to update questions for new reservations.';

  @override
  String get integrationSaveDraft => 'Save draft';

  @override
  String get integrationAgencyProfileOptional => 'Agency profile (optional)';

  @override
  String get integrationAgencyDescription => 'Agency description';

  @override
  String get integrationPhoneExample => 'Example +213555123456';

  @override
  String get integrationSavedTripWarning =>
      'Saved trip details. Places and prices may have changed. Connect before requesting a place.';

  @override
  String get integrationMarkReadOffline =>
      'Connect to the internet to mark notifications as read.';

  @override
  String get integrationVerifySessionOffline =>
      'Connect to the internet to verify your session or sign in.';

  @override
  String get integrationImageDisplayError =>
      'This image could not be displayed.';

  @override
  String get integrationPushRegistrationPending =>
      'Setting up notifications. Safra will retry automatically.';

  @override
  String integrationLastSynced(String day, String time) {
    return 'Last synchronized $day at $time';
  }

  @override
  String get integrationToday => 'today';

  @override
  String integrationSavedTripCount(int count) {
    return '$count saved trips';
  }

  @override
  String get registrationVerifyTitle => 'Verify your email';

  @override
  String get registrationVerifySubtitle =>
      'Enter the six-digit code to finish creating your Safra account.';

  @override
  String get registrationOtpLabel => 'Six-digit verification code';

  @override
  String get registrationVerifyAction => 'Verify email';

  @override
  String get registrationVerifying => 'Verifying…';

  @override
  String get registrationSending => 'Requesting a code…';

  @override
  String get registrationChecking => 'Checking your registration…';

  @override
  String get registrationResend => 'Resend code';

  @override
  String get registrationSend => 'Send code';

  @override
  String registrationCountdown(int seconds) {
    return 'Resend in $seconds s';
  }

  @override
  String get registrationChangeEmail => 'Change email';

  @override
  String get registrationRestart => 'Start a new registration';

  @override
  String get registrationRefresh => 'Check registration status';

  @override
  String get registrationAccepted =>
      'Check your inbox and spam folder for the code.';

  @override
  String get registrationPending =>
      'Your email request is still being processed. Check its status or request another code when available.';

  @override
  String get registrationDeliveryFailed =>
      'We couldn’t send the code. Request a new one when available.';

  @override
  String get registrationDeliveryUncertain =>
      'Email delivery is unconfirmed. Use the code if it arrives or request another when available.';

  @override
  String get registrationChallengeMissing =>
      'Request a code to continue this registration.';

  @override
  String get registrationOffline =>
      'Connect to the internet to verify or request a code.';

  @override
  String get registrationUnavailable =>
      'Registration is temporarily unavailable. Try again.';

  @override
  String get registrationStorageIssue =>
      'Keep this screen open. Safra couldn’t save your progress on this device.';

  @override
  String get registrationInvalidCode =>
      'This code is incorrect or no longer valid. Check your latest email.';

  @override
  String get registrationNotFound =>
      'This registration is unavailable. Start a new registration.';

  @override
  String get registrationChallengeChanged =>
      'The verification code changed. Check your latest email.';

  @override
  String get registrationExpired =>
      'This registration has expired. Start again to request a new code.';

  @override
  String get registrationCancelled => 'This registration was cancelled.';

  @override
  String get registrationCompleted =>
      'Your account is ready. Sign in to continue.';

  @override
  String get registrationVerified => 'Email verified';

  @override
  String get registrationDuplicate =>
      'An account already uses these contact details. Sign in or check the information you entered.';

  @override
  String get registrationInvalidEmail =>
      'Enter a valid email address to continue.';

  @override
  String get registrationInvalidFields =>
      'Check your registration details and try again.';

  @override
  String get registrationConfirmRequired => 'Enter your password again';

  @override
  String get registrationBirthDateInvalid =>
      'Choose a valid date of birth that is today or earlier';

  @override
  String get registrationTravelerMinimumAge =>
      'You must be at least 12 years old to create an account.';

  @override
  String get registrationAgencyNameTooLong =>
      'Use at most 180 characters for the agency name';

  @override
  String get registrationCityTooLong =>
      'Use at most 120 characters for the city';

  @override
  String get registrationFieldInvalid => 'Check the value you entered';

  @override
  String get registrationAccountInactive => 'This account is not active.';

  @override
  String get registrationWilayaUnselected => 'No wilaya selected';

  @override
  String get registrationRateLimited =>
      'Too many requests. Wait and try again.';

  @override
  String get registrationCooldown => 'Wait for the countdown before resending.';

  @override
  String get registrationExhausted =>
      'No verification attempts remain. Start a new registration.';

  @override
  String get registrationSignIn => 'Sign in';

  @override
  String get uiContinueWithGoogle => 'Continue with Google';

  @override
  String get uiContinueWithEmail => 'Continue with email';

  @override
  String get uiCreateAnAccountWithEmail => 'Create an account with email';

  @override
  String get uiSignInWithEmail => 'Sign in with email';

  @override
  String get uiChooseHowToContinue => 'Choose how you want to continue.';

  @override
  String get uiGoogleSignInCouldNotBeCompleted =>
      'Google sign-in could not be completed.';

  @override
  String get uiSignInWithYourSafraPasswordToLinkGoogle =>
      'Sign in with your Safra password to link Google.';

  @override
  String get uiGoogleSignInExpired =>
      'Google sign-in expired. Please try again.';

  @override
  String get uiVerifiedGoogleRequired =>
      'A verified Google account is required.';

  @override
  String get uiGoogleUnavailable =>
      'Google sign-in is temporarily unavailable.';

  @override
  String get uiGoogleAccountMismatch =>
      'Google account does not match this Safra account.';

  @override
  String get uiGoogleEmailMismatch =>
      'Use the Google account with the same email address.';

  @override
  String get uiGoogleLinkConflict =>
      'This Google account is linked to another Safra account.';

  @override
  String get uiGoogleLinkFailed => 'Google linking could not be completed.';

  @override
  String get uiGoogleLinkUnavailable =>
      'This email already belongs to a Safra account without a password. Contact support to recover it.';

  @override
  String get uiGoogleAlreadyRegistered =>
      'This Google account is already registered.';

  @override
  String get uiChooseGoogleAgain => 'Choose your Google account again.';

  @override
  String get googleMailboxVerificationRequired =>
      'Verify this email with a Safra code first. Then sign in with Google and enter your Safra password to link it.';

  @override
  String get qrPassTitle => 'Trip tickets';

  @override
  String get qrPassOpen => 'View trip tickets';

  @override
  String get qrPassHint => 'Show each person\'s ticket at check-in.';

  @override
  String get qrPassSuspended =>
      'Trip tickets are suspended while cancellation is requested.';

  @override
  String get qrPassExpired => 'These trip tickets expired when the trip ended.';

  @override
  String get qrPassInactive =>
      'Trip tickets are unavailable for this reservation or trip.';

  @override
  String get qrPassSave => 'Save ticket to gallery';

  @override
  String get qrPassShare => 'Share ticket';

  @override
  String get qrPassSaveShort => 'Save';

  @override
  String get qrPassShareShort => 'Share';

  @override
  String get qrPassSaved => 'Ticket saved to your gallery.';

  @override
  String get qrPassSaveFailed =>
      'Could not save this ticket. Check photo access and try again.';

  @override
  String get qrPassShareFailed => 'Could not share this ticket. Try again.';

  @override
  String get qrPassLoadFailed =>
      'Could not load trip tickets. Please try again.';

  @override
  String get qrPassServerUnavailable =>
      'Trip tickets are not available yet. You can still view trip details.';

  @override
  String get qrPassAnnouncementsFailed =>
      'Could not open trip announcements. Try again.';

  @override
  String get qrPassNoCode => 'No QR code is available for this ticket.';

  @override
  String get detailMeetingPoint => 'Meeting point';

  @override
  String get detailPricePerTraveler => 'Price per traveler';

  @override
  String get checkinTitle => 'Trip check-in';

  @override
  String get checkinLoadFailed =>
      'Could not load check-in. Check your connection and try again.';

  @override
  String get checkinActionFailed =>
      'Could not update attendance. Please try again.';

  @override
  String get checkinKeep => 'Keep';

  @override
  String get checkinConfirm => 'Confirm';

  @override
  String get checkinReopen => 'Reopen check-in';

  @override
  String get checkinStart => 'Start check-in';

  @override
  String get checkinScan => 'Scan trip ticket';

  @override
  String get checkinEndConfirm =>
      'End check-in for now? You can reopen it before the trip ends.';

  @override
  String get checkinEnd => 'End check-in';

  @override
  String get checkinRoster => 'Traveler attendance';

  @override
  String get checkinSearch => 'Search traveler name';

  @override
  String get checkinAll => 'All';

  @override
  String get checkinPresent => 'Checked in';

  @override
  String get checkinAbsent => 'Not checked in';

  @override
  String get checkinEmpty => 'No travelers match this view.';

  @override
  String get checkinPrevious => 'Previous';

  @override
  String get checkinNext => 'Next';

  @override
  String get checkinUndo => 'Undo check-in';

  @override
  String get checkinMark => 'Mark checked in';

  @override
  String get checkinUndoConfirm => 'Remove this person\'s check-in?';

  @override
  String get checkinOpen => 'Check-in is open';

  @override
  String get checkinEnded => 'Check-in ended';

  @override
  String get checkinNotStarted => 'Check-in has not started';

  @override
  String get checkinCancelled => 'Trip cancelled';

  @override
  String get checkinExpired => 'Trip ended';

  @override
  String checkinScanSuccess(String name) {
    return '$name checked in';
  }

  @override
  String checkinAlreadyPresent(String name) {
    return '$name is already checked in';
  }

  @override
  String get checkinInvalid =>
      'This ticket is invalid or does not belong to this trip.';

  @override
  String get checkinClosed =>
      'Check-in is closed. Return to the trip to review its status.';

  @override
  String get checkinNetworkError =>
      'Could not verify this ticket. Check your connection and try again.';

  @override
  String get checkinTorch => 'Toggle light';

  @override
  String get checkinSwitchCamera => 'Switch camera';

  @override
  String get checkinCameraError =>
      'Camera is unavailable. Allow camera access in device settings, or use the attendance list to check in manually.';

  @override
  String get checkinAim => 'Place the trip ticket QR code inside the frame.';

  @override
  String get checkinNextScan => 'Scan next ticket';

  @override
  String get checkinTicketStatus => 'Checked in';

  @override
  String get checkinStartHint =>
      'Start when your team is ready, even before departure.';

  @override
  String get checkinEndedHint =>
      'Attendance is paused. You can reopen it before the trip ends.';

  @override
  String get checkinPrimary => 'Primary traveler';

  @override
  String checkinCompanion(int order) {
    return 'Companion $order';
  }

  @override
  String get checkinUseRoster => 'Use attendance list';

  @override
  String get idScanTitle => 'Scan ID card';

  @override
  String get idScanFront => 'Scan the front of your ID';

  @override
  String get idScanBack => 'Now scan the back';

  @override
  String get idScanGuide =>
      'Place the whole card inside the frame. Avoid glare and hold your phone steady.';

  @override
  String get idScanLightOn => 'Turn on camera light';

  @override
  String get idScanLightOff => 'Turn off camera light';

  @override
  String get idScanLightUnavailable =>
      'Camera light is unavailable on this device.';

  @override
  String get idScanOpeningCamera => 'Opening camera…';

  @override
  String get idScanCameraUnavailable =>
      'Camera unavailable. Allow camera access in device settings and try again.';

  @override
  String get idScanReading => 'Reading your card on this device…';

  @override
  String get idScanCapture => 'Capture card';

  @override
  String get idScanRescan => 'Scan again';

  @override
  String get idScanStartOver => 'Start over';

  @override
  String get idScanWrongDocument =>
      'This does not appear to be an Algerian ID card. Scan both sides again.';

  @override
  String get idScanExpired =>
      'This ID card has expired. A valid card is required.';

  @override
  String get idScanInvalidDate =>
      'The birth date could not be checked. Scan the card again.';

  @override
  String get idScanUnreadable =>
      'Some details could not be read. Check the light and scan both sides again.';

  @override
  String get idScanRegister => 'Scan your ID card';

  @override
  String get idScanOwner => 'Scan the agency owner\'s ID';

  @override
  String get idScanPrivacy =>
      'Your card photos stay on this device and are deleted after scanning.';

  @override
  String get idScanNames => 'Name read from ID';

  @override
  String get idScanRequired =>
      'Scan your ID card before creating your account.';

  @override
  String get idScanContinue => 'Continue to owner details';

  @override
  String get idScanBackToAgency => 'Back to agency details';

  @override
  String get agencyVerificationTitle => 'Verify your agency';

  @override
  String get agencyOwnerDetails => 'Agency owner';

  @override
  String get agencyVerificationVerified => 'Your agency is verified.';

  @override
  String get agencyVerificationPending =>
      'Your documents are under review. We will update this status after the review.';

  @override
  String get agencyVerificationRejected =>
      'Your documents need changes. Upload new documents to request another review.';

  @override
  String get agencyVerificationUnverified =>
      'Your trips can be published, but travelers will see that your agency is unverified.';

  @override
  String get agencyVerificationDocumentType => 'Document type';

  @override
  String get agencyVerificationBusinessRegistration => 'Business registration';

  @override
  String get agencyVerificationOperatingLicense => 'Operating license';

  @override
  String get agencyVerificationOther => 'Other supporting document';

  @override
  String get agencyVerificationAddDocument => 'Add a document';

  @override
  String get agencyVerificationDontRemind => 'Don\'t remind me again';

  @override
  String get agencyVerificationRemoveDocument => 'Remove document';

  @override
  String get agencyVerificationSubmit => 'Submit for review';

  @override
  String get agencyVerificationFileInvalid =>
      'Choose a PDF or image of at most 10 MB.';

  @override
  String get agencyVerificationUploadFailed =>
      'Could not upload the document. Check your connection and try again.';

  @override
  String get agencyVerificationSubmitFailed =>
      'Could not submit your documents. Try again.';

  @override
  String get agencyVerificationDocumentInvalid =>
      'This document is no longer available. Remove it and upload it again.';

  @override
  String get registrationAccountTypeTitle => 'Choose an account type';

  @override
  String get registrationTravelerDetails => 'Traveler details';

  @override
  String get registrationAgencyDetails => 'Agency details';

  @override
  String get registrationAgencyOwner => 'Agency owner';

  @override
  String get idScanSectionTitle => 'ID card';

  @override
  String get idScanAction => 'Scan ID';

  @override
  String get memoriesTitle => 'Trip memories';

  @override
  String get memoriesAgencySubtitle =>
      'Share the moments from your finished trip.';

  @override
  String get memoriesTravelerSubtitle =>
      'Photos shared by your trip organizer.';

  @override
  String get memoriesAgencyAction => 'Share trip memories';

  @override
  String get memoriesAgencyHint =>
      'Paste a Google Drive folder link. Photos stay in Drive.';

  @override
  String get memoriesFolderLink => 'Google Drive folder link';

  @override
  String get memoriesMessage => 'A note for travelers (optional)';

  @override
  String get memoriesPublish => 'Share memories';

  @override
  String get memoriesCheckLink => 'Check folder access';

  @override
  String get memoriesClearLink => 'Clear link';

  @override
  String get memoriesCheckError => 'Could not check this folder link.';

  @override
  String get memoriesSharingTip =>
      'For easy access, set the Drive folder to Anyone with the link · Viewer. A restricted folder is allowed, but travelers may need permission.';

  @override
  String get memoriesSave => 'Save changes';

  @override
  String get memoriesRemove => 'Remove shared memories';

  @override
  String get memoriesRemoveConfirm =>
      'Remove this link from Safra? Travelers will no longer find it here.';

  @override
  String get memoriesOpenDrive => 'Open in Google Drive';

  @override
  String get memoriesViewPhotos => 'View photos';

  @override
  String get memoriesRestricted =>
      'This folder may require Google access. Give travelers Viewer access, or choose Anyone with the link.';

  @override
  String get memoriesPublic => 'The folder can be opened with its link.';

  @override
  String get memoriesUnchecked =>
      'We could not verify folder access. Check the link before sharing.';

  @override
  String get memoriesNoPhotos =>
      'No photos are available in the gallery yet. You can still open the folder in Drive.';

  @override
  String get memoriesUnavailable => 'Trip memories have not been shared yet.';

  @override
  String get memoriesLoadError =>
      'Could not load trip memories. Check your connection and try again.';

  @override
  String get memoriesSaveError =>
      'Could not save trip memories. Check the link and try again.';

  @override
  String get memoriesSaved => 'Trip memories are ready for travelers.';

  @override
  String get memoriesRemoved => 'Trip memories were removed.';

  @override
  String get memoriesPhotoError =>
      'Photos could not be loaded. Open the folder in Drive instead.';

  @override
  String get memoriesSavePhoto => 'Save photo';

  @override
  String get memoriesPhotoSaved => 'Photo saved to your gallery.';

  @override
  String get memoriesPhotoSaveFailed => 'Could not save this photo. Try again.';

  @override
  String get memoriesOriginalLoadFailed =>
      'Could not load the full-size photo. Open it in Drive instead.';

  @override
  String get memoriesGalleryUnavailable =>
      'Open the folder in Drive to see the photos.';

  @override
  String get memoriesOpenError => 'Could not open Google Drive on this device.';

  @override
  String get memoriesMore => 'Load more photos';

  @override
  String get memoriesAfterTrip => 'Available after the trip ends';

  @override
  String get memoriesInvalidLink =>
      'Paste a valid Google Drive folder link, not a file link.';

  @override
  String get memoriesTripUnavailable =>
      'This trip could not be found for your agency.';

  @override
  String get memoriesServerUnavailable =>
      'Trip memories are not available from the server yet. Update or restart the backend.';

  @override
  String memoriesNotificationBody(String agencyName, String tripTitle) {
    return '$agencyName shared photos from $tripTitle.';
  }

  @override
  String get billingTitle => 'Safra Pro';

  @override
  String get billingSubtitle => 'Choose how long you want Pro for your agency.';

  @override
  String get billingTestMode => 'Test payment';

  @override
  String get billingManualRenewal =>
      'Renewal is manual. If you pay again now, the selected month or year is added after your current Pro expiry date.';

  @override
  String get billingCurrentPlan => 'Current plan';

  @override
  String get billingSimple => 'Simple';

  @override
  String get billingPro => 'Pro';

  @override
  String billingExpires(String date) {
    return 'Active until $date';
  }

  @override
  String get billingChoosePeriod => 'Choose your period';

  @override
  String get billingMonthly => 'Monthly';

  @override
  String get billingYearly => 'Yearly';

  @override
  String get billingOneMonth =>
      'One month of Pro from the payment date or current expiry.';

  @override
  String get billingOneYear =>
      'One year of Pro from the payment date or current expiry.';

  @override
  String get billingPending =>
      'A payment is pending. Complete it in your browser; your plan updates when you return.';

  @override
  String get billingNotReady =>
      'The test price or payment key has not been configured yet.';

  @override
  String get billingUpgrade => 'Upgrade to Pro';

  @override
  String get billingExtend => 'Renew Pro';

  @override
  String get billingManage => 'View Pro options';

  @override
  String get billingOpening => 'Opening checkout…';

  @override
  String get billingSecureCheckout =>
      'Payment is completed on Chargily Pay\'s secure page.';

  @override
  String get billingReturnHint =>
      'After payment, return here to see your Pro status.';

  @override
  String get billingCheckoutError =>
      'Could not open the payment page. Try again.';

  @override
  String get billingStatusError =>
      'Could not load your plan status. Try again.';

  @override
  String get billingExpiredNotificationTitle => 'Safra Pro has ended';

  @override
  String get billingExpiredNotificationBody =>
      'Your Pro period has ended. Your agency is now on the Simple plan.';

  @override
  String get guestExploreTrips => 'Explore trips';

  @override
  String get guestBrowseHint => 'Browsing as a guest';

  @override
  String get guestSignIn => 'Sign in';

  @override
  String get guestCreateAccount => 'Create an account';

  @override
  String get guestJoinTitle => 'Ready to join this trip?';

  @override
  String get guestJoinDescription =>
      'Sign in or create an account to request your place.';

  @override
  String get guestTripUnavailable =>
      'This trip is no longer available. Explore other trips.';

  @override
  String get contactCall => 'Call';

  @override
  String get contactWhatsApp => 'WhatsApp';

  @override
  String get contactOpenFailed => 'Could not open a calling or messaging app.';

  @override
  String get registrationAge => 'Age';

  @override
  String get publicAgencyTitle => 'Agency profile';

  @override
  String get publicAgencyAbout => 'About the agency';

  @override
  String get publicAgencyPreviousTrips => 'Previous trips';

  @override
  String get publicAgencyNoPreviousTrips => 'No completed trips to show yet.';

  @override
  String get publicAgencySocial => 'Find us online';

  @override
  String get publicAgencyWebsite => 'Website';

  @override
  String get publicAgencyFacebookUrl => 'Facebook profile URL';

  @override
  String get publicAgencyInstagramUrl => 'Instagram profile URL';

  @override
  String get publicAgencyInvalidSocialUrl =>
      'Enter a valid HTTPS link to this platform.';

  @override
  String get publicAgencyLoadMore => 'Show more trips';

  @override
  String get publicAgencyUnavailable => 'Could not load this agency profile.';

  @override
  String get publicAgencyOpenFailed => 'Could not open this link.';

  @override
  String get publicAgencyViewProfile => 'View agency profile';

  @override
  String get publicAgencyCurrentTrips => 'Available trips';

  @override
  String get publicAgencyNoCurrentTrips =>
      'No other available trips right now.';

  @override
  String get publicAgencyDeparture => 'Departure';

  @override
  String get publicAgencyDestination => 'Destination';

  @override
  String get publicAgencyDate => 'Date';

  @override
  String get publicAgencyPricePerTraveler => 'Price per traveler';

  @override
  String get publicAgencyPlaces => 'places';

  @override
  String get publicAgencyViewTrip => 'View trip';

  @override
  String get guideOpenFailed =>
      'Could not open the Safra guide. Check that a browser is available.';

  @override
  String get tripHistoryTitle => 'Previous trips';

  @override
  String get tripHistoryProfileHint => 'Your journeys and shared memories';

  @override
  String get tripHistoryIntro => 'A look back at the trips you joined.';

  @override
  String get tripHistoryLoadError =>
      'Could not load your previous trips. Check your connection and try again.';

  @override
  String get tripHistoryEmptyTitle => 'Your journey is just beginning';

  @override
  String get tripHistoryEmptyBody =>
      'Trips you join will appear here after they end.';

  @override
  String get tripHistoryLoadMore => 'Show more trips';

  @override
  String get tripHistoryLoadingMore => 'Loading more trips…';

  @override
  String get pressBackAgainToExit => 'Press back again to exit Safra';

  @override
  String get agencyReportAction => 'Report this agency';

  @override
  String get agencyReportTitle => 'Report';

  @override
  String get agencyReportIntro =>
      'Tell the Safra team about a problem with this agency.';

  @override
  String get agencyReportCategory => 'What is the issue?';

  @override
  String get agencyReportSafety => 'Safety concern';

  @override
  String get agencyReportMisleading => 'Misleading trip information';

  @override
  String get agencyReportPayment => 'Payment or refund';

  @override
  String get agencyReportConduct => 'Agency conduct';

  @override
  String get agencyReportOther => 'Other concern';

  @override
  String get agencyReportChooseCategory => 'Choose a category.';

  @override
  String get agencyReportDescription => 'Describe what happened';

  @override
  String get agencyReportHint =>
      'Include useful details, such as the trip name, date, and what happened.';

  @override
  String get agencyReportDescriptionShort =>
      'Please provide at least 20 characters.';

  @override
  String get agencyReportPrivacy =>
      'Your report and account details are sent to the Safra team for review. Do not include passwords, payment card details, or identity document numbers.';

  @override
  String get agencyReportSubmit => 'Send report';

  @override
  String get agencyReportSending => 'Sending…';

  @override
  String get agencyReportSentTitle => 'Report received';

  @override
  String get agencyReportSentBody =>
      'Thank you for letting us know. The Safra team will review your report. It is not published on the agency’s profile.';

  @override
  String get agencyReportDone => 'Back to agency';

  @override
  String get agencyReportRetry => 'Try again';

  @override
  String get agencyReportFailed =>
      'Could not send your report. Your text is still here. Check your connection and try again.';

  @override
  String get agencyReportRateLimit =>
      'You have reached today’s report limit. Please try again later.';

  @override
  String get agencyReportOffline =>
      'Connect to the internet to send your report.';

  @override
  String get reminderSettingsTitle => 'Reminders & tips';

  @override
  String get reminderPageTitle => 'Reminders';

  @override
  String get reminderPreviewPageTitle => 'Previews';

  @override
  String get reminderSettingsIntro =>
      'Choose how Safra helps you discover useful features.';

  @override
  String get reminderTipsLabel => 'Tips and trip reminders';

  @override
  String get reminderTipsDescription =>
      'Occasional suggestions in Safra and trip reminder pushes when device notifications are enabled.';

  @override
  String get reminderOffersLabel => 'Pro offers';

  @override
  String get reminderOffersDescription =>
      'Occasional in-app introductions to Safra Pro plans.';

  @override
  String get reminderDiscoveryLabel => 'Trip discovery notifications';

  @override
  String get reminderDiscoveryDescription =>
      'A trip suggestion if you have had an account for at least 50 days without a booking. Push notifications must also be enabled.';

  @override
  String get reminderOperationalNotice =>
      'These choices do not turn off booking decisions, agency announcements, or other account alerts. You can dismiss an individual tip permanently from its message.';

  @override
  String get reminderSettingsFailed =>
      'Could not load or save your reminder settings. Check your connection and try again.';

  @override
  String get reminderPreviewTitle => 'Reminder previews';

  @override
  String get reminderPreviewIntro =>
      'Debug previews use the same design as real reminders. Choose any message to see it immediately. No reminder history is changed and the buttons do not open real actions.';

  @override
  String get reminderPreviewNotice =>
      'Test preview only. Buttons close this preview without changing your trips, preferences, or reminder limits.';

  @override
  String get reminderTestBadge => 'TEST PREVIEW';

  @override
  String get reminderSafraTip => 'A TIP FROM SAFRA';

  @override
  String get reminderClose => 'Close';

  @override
  String get reminderLater => 'Remind me later';

  @override
  String get reminderNeverAgain => 'Don’t show this again';

  @override
  String get reminderRetry => 'Try again';

  @override
  String get reminderDiscoveryTitle => 'Your next journey is waiting';

  @override
  String get reminderDiscoveryBody =>
      'Discover upcoming trips from travel agencies and find a journey that suits you.';

  @override
  String get pricingTitle => 'Trip pricing';

  @override
  String get pricingEntry => 'Plan your trip’s price';

  @override
  String get pricingEntryHint =>
      'Balance your costs, places and profit before you publish.';

  @override
  String get pricingIntro => 'Build a budget. Find your balance.';

  @override
  String get pricingIntroHint =>
      'Adjust the numbers to see what your trip needs to earn.';

  @override
  String get pricingSuggested => 'Suggested price / traveler';

  @override
  String get pricingTarget => 'Target total profit';

  @override
  String get pricingTravelers => 'Paying travelers';

  @override
  String get pricingCapacity => 'Total capacity';

  @override
  String get pricingTravelersHint =>
      'Budget with the number you realistically expect, not just full capacity.';

  @override
  String get pricingCosts => 'Trip costs';

  @override
  String get pricingAddCost => 'Add a cost';

  @override
  String get pricingEditCost => 'Edit cost';

  @override
  String get pricingCostName => 'Cost name';

  @override
  String get pricingFixed => 'Fixed cost';

  @override
  String get pricingPerTraveler => 'Per traveler';

  @override
  String get pricingBasisHint =>
      'Fixed costs are paid once for the trip. Per-traveler costs grow with the number of paying travelers.';

  @override
  String get pricingUnitCost => 'Unit cost (DZD)';

  @override
  String get pricingQuantity => 'Quantity';

  @override
  String get pricingSaveCost => 'Save cost';

  @override
  String get pricingCancel => 'Cancel';

  @override
  String get pricingRemove => 'Remove cost';

  @override
  String get pricingBus => 'Transport';

  @override
  String get pricingMeals => 'Meals';

  @override
  String get pricingBudget => 'Your assumptions';

  @override
  String get pricingAdvanced => 'Reserve, fees & rounding';

  @override
  String get pricingContingency => 'Cost reserve (%)';

  @override
  String get pricingContingencyHint => 'Extra budget for unexpected costs.';

  @override
  String get pricingFee => 'Fees on revenue (%)';

  @override
  String get pricingFeeHint =>
      'Only enter fees you actually pay. This is not a Safra fee.';

  @override
  String get pricingRound => 'Round price up to (DZD)';

  @override
  String get pricingWhatIf => 'Try your own selling price';

  @override
  String get pricingSellingPrice => 'Selling price / traveler (DZD)';

  @override
  String get pricingUseSuggested => 'Use suggested price';

  @override
  String get pricingRevenue => 'Revenue';

  @override
  String get pricingTotalCost => 'Total costs';

  @override
  String get pricingProfit => 'Estimated profit';

  @override
  String get pricingBreakEven => 'Travelers to break even';

  @override
  String get pricingTargetCount => 'Travelers for target profit';

  @override
  String get pricingNotReachable => 'Not achievable';

  @override
  String get pricingScenarioTitle => 'What if fewer places fill?';

  @override
  String get pricingScenarioHint =>
      'Same selling price, different traveler counts. The last figure is the price needed to meet your profit target at that attendance.';

  @override
  String get pricingNeededPrice => 'Price for target profit';

  @override
  String get pricingLossWarning =>
      'This selling price loses money at your expected attendance. Raise the price or reduce costs.';

  @override
  String get pricingUnreachableWarning =>
      'Even a full trip cannot cover costs at this price. Review variable costs, fees or the selling price.';

  @override
  String get pricingTargetWarning =>
      'Your expected profit is below your target. The suggested price shows what is needed at this attendance.';

  @override
  String get pricingDisclosure =>
      'A cost-based estimate, not a guarantee of demand or profit. Include all staff, free places, taxes and discounts in your costs. Budgets are not saved; leaving this page clears them.';

  @override
  String get pricingFixedTotal => 'Fixed costs';

  @override
  String get pricingVariableTotal => 'Variable costs / traveler';

  @override
  String get pricingReserveTotal => 'Cost reserve';

  @override
  String get pricingFeeTotal => 'Revenue fees';

  @override
  String get pricingInvalid =>
      'Check your counts and amounts, including reserve and fees.';

  @override
  String get pricingNumberError => 'Enter a valid amount (up to 2 decimals).';

  @override
  String get pricingWholeError => 'Enter a whole number within the limit.';

  @override
  String get pricingNameError => 'Enter a cost name.';

  @override
  String get pricingRetry => 'Recalculate';

  @override
  String get pricingFailed =>
      'Could not calculate. Your numbers are still here. Please try again.';

  @override
  String get pricingAccessFailed =>
      'Could not verify Pro access. Please try again.';

  @override
  String get pricingChecking => 'Checking access…';

  @override
  String get pricingProOnly =>
      'This calculator is available with an active Pro plan.';

  @override
  String get pricingBack => 'Back to agency home';

  @override
  String get pricingCalculating => 'Calculating…';

  @override
  String get pricingCreateTrip => 'Create a trip with this price';

  @override
  String get pricingDraftNotice =>
      'This only fills the price and capacity of a new draft. Nothing is published.';

  @override
  String get pricingMaxCosts => 'You can add up to 30 cost items.';

  @override
  String get pricingOneCost => 'Keep at least one cost item.';

  @override
  String get pricingRange => 'Travelers: 1–500 · Quantity: 1–1,000';

  @override
  String get pricingDiscardTitle => 'Leave this budget?';

  @override
  String get pricingDiscardBody =>
      'This estimate is not saved. Your budget will be cleared.';

  @override
  String get pricingLeave => 'Leave';

  @override
  String get pricingStay => 'Keep editing';

  @override
  String get pricingPriceLimit =>
      'This selling price exceeds the calculator’s 1,000,000,000 DZD limit. Reduce costs or try a lower selling price before creating a trip.';

  @override
  String get guestAgencyFeatures =>
      'Publish trips, build registration forms, review reservation requests and check in travelers.';

  @override
  String get guestAgencyRegister => 'Register as an agency';

  @override
  String get tripDelete => 'Delete trip';

  @override
  String get tripDeletePrompt =>
      'Delete this trip from your listings? This action cannot be undone.';

  @override
  String get tripDeleteError =>
      'Could not delete this trip. Refresh and try again.';

  @override
  String get tripDeleteConflict =>
      'This trip has started or has activity that must be kept. You can still cancel an eligible trip.';

  @override
  String get tripDeleteOffline => 'Connect to the internet to delete a trip.';

  @override
  String get mapSearch => 'Search places or addresses';

  @override
  String get mapMove => 'Move the map to place the pin';

  @override
  String get mapReview => 'Review location';

  @override
  String get mapConfirm => 'Confirm location';

  @override
  String get mapAgency => 'Use agency address';

  @override
  String get mapReturn => 'Return to starting location';

  @override
  String get mapUnavailable =>
      'Address lookup is unavailable. You can still choose a point on the map.';

  @override
  String get mapNoResults => 'No places found. Try another name.';

  @override
  String get mapManual =>
      'Check the pin and complete the missing address details.';

  @override
  String get mapReconfirm =>
      'The address changed. Select the pin again to save an exact location.';

  @override
  String get mapReference => 'Choose your reference location';

  @override
  String get mapReferenceHint =>
      'Distances use the point you choose on the map. GPS is off.';

  @override
  String get mapReferenceClear => 'Clear reference location';

  @override
  String get mapReferenceChange => 'Change reference location';

  @override
  String get mapNearest => 'Nearest departure';

  @override
  String mapDistance(String km) {
    return 'About $km km to departure';
  }

  @override
  String get mapOffline =>
      'Showing saved pages for this point and these filters. Other trips may be missing.';

  @override
  String get mapDepartTitle => 'Select departure location';

  @override
  String get mapDestTitle => 'Select destination';

  @override
  String get mapSelected => 'Selected point';

  @override
  String get mapZoomIn => 'Zoom in';

  @override
  String get mapZoomOut => 'Zoom out';
}
