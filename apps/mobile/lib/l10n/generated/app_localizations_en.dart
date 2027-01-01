// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get appName => 'SafarBag';

  @override
  String get pushNotificationsTitle => 'Notifications on this device';

  @override
  String get pushNotificationsDescription =>
      'Turn on alerts for your messages and bookings. Previews stay private on your lock screen.';

  @override
  String get pushSetupUnavailable =>
      'Firebase notifications are not configured.';

  @override
  String get pushMessages => 'New messages';

  @override
  String get pushBookingUpdates => 'Requests and bookings';

  @override
  String get pushPrivatePreviewNote =>
      'Notifications do not show message text or personal details on your lock screen.';

  @override
  String get pushPermissionDenied =>
      'Allow notifications in your device settings.';

  @override
  String get pushNotificationUpdateFailed =>
      'Could not update notifications. Please try again.';

  @override
  String get profileTitle => 'Profile';

  @override
  String get navSearch => 'Search';

  @override
  String get navPublish => 'Publish';

  @override
  String get navMessages => 'Messages';

  @override
  String get inboxTitle => 'Inbox';

  @override
  String get loginTitle => 'Sign in with email';

  @override
  String get close => 'Close';

  @override
  String get loginDescription =>
      'Sign in with your email address and password.';

  @override
  String get emailLabel => 'Email address';

  @override
  String get emailRequired => 'Enter a valid email address.';

  @override
  String get sendCode => 'Send code';

  @override
  String codeSent(String email) {
    return 'A sign-in code was sent to $email.';
  }

  @override
  String get codeLabel => '6-digit code';

  @override
  String get verifyCode => 'Sign in';

  @override
  String get changeEmail => 'Change email address';

  @override
  String get authContinueWithEmail => 'Continue with email';

  @override
  String get authNotMember => 'Not a member yet? Sign up';

  @override
  String get authBack => 'Back';

  @override
  String get authNext => 'Continue';

  @override
  String get authPasswordTitle => 'Password';

  @override
  String get authPassword => 'Password';

  @override
  String get authForgotPassword => 'Forgot password?';

  @override
  String get authRegistrationTitle => 'Create an account';

  @override
  String authRegistrationProgress(int current, int total) {
    return 'Step $current of $total';
  }

  @override
  String authRegistrationCodeSent(String email) {
    return 'A verification code was sent to $email.';
  }

  @override
  String get authVerifyEmail => 'Verify email address';

  @override
  String get authRequestCode => 'Send code';

  @override
  String get authNameTitle => 'What is your name?';

  @override
  String get authFirstName => 'First name';

  @override
  String get authLastName => 'Last name';

  @override
  String get authBirthDateTitle => 'What is your date of birth?';

  @override
  String get authBirthDate => 'Date of birth (YYYY-MM-DD)';

  @override
  String get authInvalidBirthDate => 'Enter a valid date of birth.';

  @override
  String get authMinimumAge => 'You must be at least 18 years old.';

  @override
  String get authSalutationTitle => 'How would you like to be addressed?';

  @override
  String get authSalutation => 'Title';

  @override
  String get authMadame => 'Ms.';

  @override
  String get authMonsieur => 'Mr.';

  @override
  String get authPreferNotToSay => 'I prefer not to say';

  @override
  String get authPasswordRules =>
      'Your password must be at least 10 characters long.';

  @override
  String get authPhoneTitle => 'What is your phone number?';

  @override
  String get authPhone => 'Phone number with country code';

  @override
  String get authInvalidPhone =>
      'Enter a valid international number, for example +33612345678.';

  @override
  String get authPhoneUnverified => 'This number is not verified.';

  @override
  String get authRegister => 'Create my account';

  @override
  String get authInvalidCredentials =>
      'The email address or password is incorrect.';

  @override
  String get authResetPassword => 'Password';

  @override
  String get authResetTitle => 'Reset password';

  @override
  String get authResetRequest =>
      'If this address can receive email, a code will be sent to it.';

  @override
  String authResetCodeSent(String email) {
    return 'If this address can receive email, a code was sent to $email.';
  }

  @override
  String get authResetCode => '6-digit code';

  @override
  String get authNewPassword => 'New password';

  @override
  String get authResetSubmit => 'Save password';

  @override
  String get authResetSuccess =>
      'Your password has been updated. You can now sign in.';

  @override
  String get searchTitle => 'Where would you like to go?';

  @override
  String get departureCity => 'Departure city';

  @override
  String get arrivalCity => 'Arrival city';

  @override
  String get citySearchHint => 'Search for a city';

  @override
  String get citySearchPrompt => 'Enter a city or country.';

  @override
  String get citySearchNoResults => 'No cities found.';

  @override
  String get selectCity => 'Choose a city';

  @override
  String get geoNamesAttribution => 'Geographic data: GeoNames (geonames.org).';

  @override
  String get chooseTravelDate => 'Choose a date';

  @override
  String get selectDate => 'Choose';

  @override
  String get travelDate => 'Travel date';

  @override
  String get anyDate => 'Any date';

  @override
  String get weightGrams => 'Desired weight (g)';

  @override
  String get searchTrips => 'Search trips';

  @override
  String get recentSearchesTitle => 'Recent searches';

  @override
  String get clearRecentSearches => 'Clear all';

  @override
  String get removeRecentSearch => 'Remove this search';

  @override
  String get recentSearchLoadFailed => 'Could not load search history.';

  @override
  String get recentSearchSaveFailed =>
      'Could not save search history. Your search will continue.';

  @override
  String get anyWeight => 'Any weight';

  @override
  String get kilogramsUnit => 'kg';

  @override
  String recentSearchDetails(String date, String weight) {
    return 'Date: $date ? Weight: $weight';
  }

  @override
  String get requiredField => 'This field is required.';

  @override
  String get invalidWeight => 'Enter a positive weight in grams.';

  @override
  String get searchResults => 'Available trips';

  @override
  String get noTrips => 'No trips found';

  @override
  String get noTripsDescription =>
      'Try different cities, another date, or a different weight.';

  @override
  String tripDate(String date) {
    return 'Departing $date';
  }

  @override
  String searchSummary(
    String origin,
    String destination,
    String date,
    String weight,
  ) {
    return '$origin ? $destination ? $date ? $weight';
  }

  @override
  String tripCountFound(String count) {
    return '$count trips found';
  }

  @override
  String get today => 'Today';

  @override
  String get tomorrow => 'Tomorrow';

  @override
  String remainingCapacity(String weight) {
    return '$weight available';
  }

  @override
  String pricePerKg(String price) {
    return 'Price: $price / kg';
  }

  @override
  String get holdLuggage => 'Checked baggage';

  @override
  String get cabinLuggage => 'Carry-on';

  @override
  String get backpackLuggage => 'Backpack';

  @override
  String get fullLuggageOption => 'Full bag';

  @override
  String get perKiloLuggageOption => 'By weight';

  @override
  String get enableLuggageOption => 'Offer this option';

  @override
  String get enableAtLeastOneLuggageOption =>
      'Enable at least one baggage option.';

  @override
  String get maxBagWeightKg => 'Maximum allowed weight (kg)';

  @override
  String get availableBagWeightKg => 'Available kilos (kg)';

  @override
  String maxWeightSummary(String weight) {
    return 'Max. $weight kg';
  }

  @override
  String remainingWeightSummary(String weight) {
    return '$weight kg available';
  }

  @override
  String get fullBagPrice => 'Full-bag price';

  @override
  String get bookingLuggageOption => 'Choose a baggage option';

  @override
  String get reserveBooking => 'Book';

  @override
  String get luggageOptionUnavailable => 'This option is no longer available.';

  @override
  String get luggageOptionReserved => 'Reserved';

  @override
  String get bookingQuoteUnavailable =>
      'Could not calculate the price. Check your connection and try again.';

  @override
  String fromPrice(String price) {
    return 'From $price';
  }

  @override
  String get tripDetails => 'Trip details';

  @override
  String get notSpecified => 'Not specified';

  @override
  String get notProvided => 'Not provided';

  @override
  String get arrivalDate => 'Arrival date';

  @override
  String get arrivalTime => 'Arrival time';

  @override
  String get arrivalDateBeforeDeparture =>
      'The arrival date cannot be before the departure date.';

  @override
  String get tripTimesRequired => 'Select departure and arrival times.';

  @override
  String get contactTraveler => 'Contact';

  @override
  String get cannotContactYourself => 'You cannot contact yourself.';

  @override
  String get contactUnavailable =>
      'Contact unavailable. The trip may no longer be accessible, or a block may prevent this exchange.';

  @override
  String get publicTravelerProfile => 'Traveler profile';

  @override
  String get travelerNameUnavailable => 'Traveler';

  @override
  String get newTraveler => 'New';

  @override
  String travelerRating(String rating, String count) {
    return '$rating/5 - $count reviews';
  }

  @override
  String reviewCount(String count) {
    return '$count reviews';
  }

  @override
  String get publicAverageRatingTitle => 'Average rating out of 5';

  @override
  String get publicNoRating => 'No ratings';

  @override
  String get reviewRatingExcellent => 'Excellent';

  @override
  String get reviewRatingGood => 'Good';

  @override
  String get reviewRatingCorrect => 'Fair';

  @override
  String get reviewRatingDisappointing => 'Disappointing';

  @override
  String get reviewRatingVeryDisappointing => 'Very disappointing';

  @override
  String publicProfileAge(int age) {
    return '$age years old';
  }

  @override
  String publicProfileMemberSince(String date) {
    return 'Member since $date';
  }

  @override
  String publicProfileVerifiedTitle(String name) {
    return '$name has a verified profile';
  }

  @override
  String publicProfileUnverifiedTitle(String name) {
    return '$name\'s profile is not verified yet';
  }

  @override
  String publicProfileMeet(String name) {
    return 'Meet $name';
  }

  @override
  String get publicProfileNoDescription => 'No description yet.';

  @override
  String get publicProfileIdentity => 'Identity document';

  @override
  String publicProfileCompletedTrips(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count trips published and completed',
      one: '1 trip published and completed',
      zero: '0 trips published and completed',
    );
    return '$_temp0';
  }

  @override
  String get origin => 'Departure';

  @override
  String get destination => 'Arrival';

  @override
  String get available => 'Kilos available';

  @override
  String get luggageType => 'Baggage type';

  @override
  String get identityDocumentLabel => 'Identity document';

  @override
  String get identityDocumentMissing => 'Missing';

  @override
  String get unverified => 'Not verified';

  @override
  String get pending => 'Under review';

  @override
  String get verified => 'Identity verified';

  @override
  String get rejected => 'Verification rejected';

  @override
  String get signOut => 'Sign out';

  @override
  String get language => 'Language';

  @override
  String get french => 'French';

  @override
  String get arabic => 'Arabic';

  @override
  String get english => 'English';

  @override
  String get loading => 'Loading?';

  @override
  String get genericError =>
      'Something went wrong. Check your connection and try again.';

  @override
  String get rateLimitError =>
      'Too many requests. Please wait before trying again.';

  @override
  String get invalidCode =>
      'The code is invalid or has expired. Request a new one.';

  @override
  String get retry => 'Try again';

  @override
  String get loadMore => 'See more trips';

  @override
  String get notFound => 'Trip not found.';

  @override
  String get requestFailed => 'Could not send the code right now.';

  @override
  String get publishTrip => 'Publish a trip';

  @override
  String get publishStepOriginTitle => 'Where are you departing from?';

  @override
  String get publishStepDestinationTitle => 'Where are you going?';

  @override
  String get publishStepScheduleTitle => 'When are you traveling?';

  @override
  String get publishStepLuggageTitle => 'What baggage can you carry?';

  @override
  String get publishStepFlightTitle => 'What is your flight number?';

  @override
  String get publishStepInstantBookingTitle => 'Do you offer instant booking?';

  @override
  String get publishStepReviewTitle => 'Review your trip';

  @override
  String get myTrips => 'Your trips';

  @override
  String get myBookings => 'Requests';

  @override
  String get travelerRole => 'Traveler';

  @override
  String get senderRole => 'Sender';

  @override
  String get newBookingRequest => 'New request';

  @override
  String get tripListTab => 'Trips';

  @override
  String get upcomingTrips => 'Upcoming';

  @override
  String get pastTrips => 'Past';

  @override
  String get cancelledTrips => 'Cancelled';

  @override
  String get realizedEarnings => 'Realized earnings';

  @override
  String get tripsTotal => 'Total trips';

  @override
  String get noUpcomingTrips => 'You have no upcoming trips.';

  @override
  String get noLuggageReserved => 'No baggage is reserved for this trip.';

  @override
  String get luggageReserved => 'Baggage is reserved for this trip.';

  @override
  String get noPastTrips => 'You have no past trips.';

  @override
  String get noCancelledTrips => 'You have no cancelled trips.';

  @override
  String get searchNextTrip => 'Find your next trip';

  @override
  String get identityRequiredTitle => 'Identity verification required';

  @override
  String get publishIdentityNotice =>
      'Your identity is not verified. Signing in with email only confirms access to your email address, not your identity. You must complete a separate verification to publish a trip.';

  @override
  String get bookingIdentityNotice =>
      'Your identity is not verified. Signing in with email does not verify your identity. You must complete a separate verification to send a booking request.';

  @override
  String get guestPublishNotice =>
      'You can prepare your trip without an account. Sign in to publish it. Verified identity is still required.';

  @override
  String get guestBookingNotice =>
      'You can prepare your request without an account. Sign in to send it. Verified identity is still required.';

  @override
  String get acceptRequiresBothVerified =>
      'To accept a request, both the sender and traveler must have verified identities. Signing in with email is not enough.';

  @override
  String get departureTime => 'Departure time';

  @override
  String publishStepProgress(String current, String total) {
    return 'Step $current of $total';
  }

  @override
  String get publishWizardContinue => 'Continue';

  @override
  String get publishWizardBack => 'Back';

  @override
  String get publishWizardCloseConfirmation => 'Leave trip publishing?';

  @override
  String get publishWizardCloseMessage => 'Your entries will not be saved.';

  @override
  String get publishWizardKeepEditing => 'Keep editing';

  @override
  String get publishWizardDiscard => 'Leave';

  @override
  String get publishWizardReview => 'Trip summary';

  @override
  String get instantBooking => 'Instant booking';

  @override
  String get instantBookingDescription =>
      'The booking is confirmed immediately, and kilos are deducted as soon as it is confirmed.';

  @override
  String get enabled => 'Enabled';

  @override
  String get disabled => 'Disabled';

  @override
  String get publishWizardEditHint => 'Tap a row to edit it.';

  @override
  String get sameCities => 'Departure and arrival cities must be different.';

  @override
  String get flightNumberLabel => 'Flight number';

  @override
  String get flightNumberFormatHint => 'Example: AF1234 or RYR123';

  @override
  String get invalidFlightNumber =>
      'Enter a valid flight number, for example AF1234.';

  @override
  String get totalCapacityGrams => 'Total capacity (grams)';

  @override
  String get pricePerKgLabel => 'Price per kilo';

  @override
  String get travelerPricePerKg => 'Traveler\'s price per kilo';

  @override
  String get invalidPrice =>
      'Enter a non-negative amount with no more than two decimal places.';

  @override
  String get departureMustBeFuture =>
      'The departure date and time must be in the future.';

  @override
  String get tripPublished => 'Trip published.';

  @override
  String get tripPublishFailed =>
      'Could not publish the trip. Check the details and try again.';

  @override
  String get noMyTrips => 'You have not published a trip yet.';

  @override
  String get tripStatus => 'Status';

  @override
  String get tripStatusPublished => 'Published';

  @override
  String get tripStatusCancelled => 'Cancelled';

  @override
  String get tripStatusCompleted => 'Completed';

  @override
  String get tripStatusPaused => 'Paused';

  @override
  String get tripStatusDraft => 'Draft';

  @override
  String get tripStatusUnknown => 'Unknown status';

  @override
  String get cancelTrip => 'Cancel trip';

  @override
  String get cancelTripConfirmation =>
      'Any pending requests and bookings will be cancelled, and the people involved will be notified in the conversation. A trip can no longer be cancelled after a parcel has been picked up.';

  @override
  String get keepTrip => 'Keep trip';

  @override
  String get tripCancelled => 'Trip cancelled.';

  @override
  String tripCancelledPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: 'Trip cancelled. $count people were notified in the conversation.',
      one: 'Trip cancelled. 1 person was notified in the conversation.',
      zero: 'Trip cancelled. No one was notified.',
    );
    return '$_temp0';
  }

  @override
  String get tripHasAcceptedBooking =>
      'This trip has an accepted booking and cannot be cancelled.';

  @override
  String get sentBookings => 'Sent';

  @override
  String get receivedBookings => 'Received';

  @override
  String get noSentBookings => 'You have not sent a request yet.';

  @override
  String get noReceivedBookings => 'You have not received a request yet.';

  @override
  String get loadMoreBookings => 'See more bookings';

  @override
  String get noConversations =>
      'No conversations yet. You can contact a traveler from a trip\'s details.';

  @override
  String get noMessagesYet => 'No messages yet. Start the conversation.';

  @override
  String get conversationTripObsolete =>
      'Your trip may be out of date. Please search again.';

  @override
  String get loadMoreConversations => 'See more conversations';

  @override
  String get loadOlderMessages => 'Load earlier messages';

  @override
  String get messageInputHint => 'Write a message';

  @override
  String get messageContactInfoBlocked =>
      'Messages cannot contain phone numbers, email addresses, or links.';

  @override
  String get messageSafetyTitle => 'Messaging safety tips';

  @override
  String get messageSafetyNotice =>
      'For your safety, keep your conversations on SafarBag. Do not share your phone number, email address, or URLs.';

  @override
  String get sendMessage => 'Send';

  @override
  String get reportConversation => 'Report conversation';

  @override
  String get reportMessage => 'Report this message';

  @override
  String get reportReason => 'Reason (required)';

  @override
  String get reportScam => 'Scam or off-platform payment';

  @override
  String get reportProhibitedItem => 'Prohibited item';

  @override
  String get reportHarassment => 'Insults or harassment';

  @override
  String get reportOther => 'Other';

  @override
  String get reportCommentHint => 'Optional comment';

  @override
  String get reportPrivacyNotice =>
      'Your report is private and will not be shared with the other participant.';

  @override
  String get submitReport => 'Submit report';

  @override
  String get reportSubmitted => 'Your report has been submitted privately.';

  @override
  String get reportDuplicate => 'You have already reported this item.';

  @override
  String get blockTraveler => 'Block this traveler';

  @override
  String get blockTravelerConfirmation =>
      'You will no longer be able to exchange messages with this person.';

  @override
  String get travelerBlocked => 'Traveler blocked. Messaging is disabled.';

  @override
  String get conversationBlocked =>
      'This conversation is blocked. You can read the history but cannot send messages.';

  @override
  String get bookingSummaryTitle => 'Booking summary';

  @override
  String get bookingWeight => 'Weight to carry';

  @override
  String get modify => 'Edit';

  @override
  String forWeight(String amount, String weight) {
    return '$amount for $weight';
  }

  @override
  String get bookingTransport => 'Transport';

  @override
  String bookingServiceFee(String rate) {
    return 'SafarBag fee ($rate%)';
  }

  @override
  String get bookingTotalPrice => 'Total, including fees';

  @override
  String get bookingNoPayment => 'No amount charged.';

  @override
  String get bookingInstantConfirmed => 'Booking confirmed. No amount charged.';

  @override
  String get bookingOptionalMessage => 'Message to the traveler (optional)';

  @override
  String get paymentApplePay => 'Apple Pay';

  @override
  String get paymentCard => 'Credit or debit card';

  @override
  String get paymentPayPal => 'PayPal';

  @override
  String get requestBooking => 'Book';

  @override
  String get sendBookingRequest => 'Send request';

  @override
  String get bookingRequestSent => 'Request sent and awaiting acceptance.';

  @override
  String get bookingRequestFailed =>
      'Could not send the request. Check the details and try again.';

  @override
  String get bookingStatus => 'Status';

  @override
  String bookingSummary(String weight, String amount) {
    return '$weight ? declared value: $amount';
  }

  @override
  String get bookingStatusRequested => 'Pending';

  @override
  String get bookingStatusAccepted => 'Accepted';

  @override
  String get bookingStatusRejected => 'Rejected';

  @override
  String get bookingStatusRefusedAtInspection => 'Rejected at inspection';

  @override
  String get bookingStatusExpired => 'Expired';

  @override
  String get bookingStatusCancelled => 'Cancelled';

  @override
  String get bookingStatusPaid => 'Paid';

  @override
  String get bookingStatusPickedUp => 'Picked up';

  @override
  String get bookingStatusDelivered => 'Delivered';

  @override
  String get bookingStatusTransferred => 'Transferred';

  @override
  String get bookingStatusClosed => 'Closed';

  @override
  String get bookingStatusDisputed => 'Disputed';

  @override
  String get bookingStatusRefunded => 'Refunded';

  @override
  String get recipient => 'Recipient';

  @override
  String get recipientName => 'Recipient name';

  @override
  String get recipientPhoneOptional => 'Recipient phone (optional)';

  @override
  String get invalidEmail => 'Enter a valid email address.';

  @override
  String get phoneInternationalFormat =>
      'International format, for example +33612345678';

  @override
  String get invalidPhone => 'Enter a phone number in international format.';

  @override
  String get parcelWeightGrams => 'Parcel weight (grams)';

  @override
  String invalidBookingWeight(String capacity) {
    return 'Enter a positive weight no greater than $capacity kg.';
  }

  @override
  String get parcelItems => 'Parcel contents';

  @override
  String get parcelItem => 'Item';

  @override
  String get addParcel => 'Add an item';

  @override
  String get removeParcel => 'Remove item';

  @override
  String get parcelDescription => 'Item description';

  @override
  String get parcelCategory => 'Category';

  @override
  String get declaredValue => 'Declared value';

  @override
  String get declaredValueLimit =>
      'The total declared value cannot exceed ?300.';

  @override
  String get prohibitedCategoriesNotice =>
      'Hazardous liquids, medicines, cash, tobacco, alcohol, perishable goods, weapons, narcotics, counterfeit goods, and sealed mail are prohibited. Batteries are not allowed in checked baggage.';

  @override
  String get categoryClothing => 'Clothing';

  @override
  String get categoryBooks => 'Books';

  @override
  String get categoryElectronics => 'Electronics';

  @override
  String get categoryToys => 'Toys';

  @override
  String get categoryPersonalEffects => 'Personal items';

  @override
  String get categoryBatteries => 'Batteries (carry-on only)';

  @override
  String get categoryOther => 'Other';

  @override
  String get acceptBooking => 'Accept';

  @override
  String get rejectBooking => 'Reject';

  @override
  String get cancelBooking => 'Cancel';

  @override
  String get rejectBookingConfirmation =>
      'Are you sure you want to reject this request?';

  @override
  String get cancelBookingConfirmation =>
      'Are you sure you want to cancel this booking? Kilos will be returned if it was accepted.';

  @override
  String get keepBooking => 'Back';

  @override
  String get bookingUpdated => 'Booking updated.';

  @override
  String get bookingActionConflict =>
      'This booking has changed or can no longer be updated. Refresh the list.';

  @override
  String get recipientEmailLabel => 'Recipient email';

  @override
  String get recipientEmailRequired =>
      'The recipient\'s email address is required to send them the delivery code.';

  @override
  String get confirmPickup => 'Confirm pickup';

  @override
  String get refuseAtInspection => 'Reject at inspection';

  @override
  String get refusalReason => 'Reason for rejection';

  @override
  String get inspectionRefusalSaved =>
      'Parcel rejected at inspection. Kilos have been returned.';

  @override
  String get confirmPickupAfterInspection =>
      'Confirm only after inspecting the parcel. A 6-digit code will be sent to the recipient. Once picked up, the parcel cannot simply be cancelled.';

  @override
  String get pickupConfirmed =>
      'Pickup confirmed. The code was sent to the recipient.';

  @override
  String get pickupRequiresRecipientEmail =>
      'The recipient\'s email address is required to confirm pickup.';

  @override
  String get deliveryCodeLabel => 'Recipient\'s 6-digit code';

  @override
  String get verifyDeliveryCode => 'Confirm delivery';

  @override
  String get deliveryConfirmed => 'Delivery confirmed.';

  @override
  String get deliveryCodeInvalid =>
      'Incorrect code. Each error counts toward the 15-attempt limit.';

  @override
  String get sendNewDeliveryCode => 'Send a new code';

  @override
  String get resendDeliveryCodeConfirmation =>
      'A new code will be sent to the recipient and invalidate the old one.';

  @override
  String get deliveryCodeSent => 'A new code was sent to the recipient.';

  @override
  String get deliveryAttemptsExhausted =>
      'All 15 attempts for this booking have been used. Open a dispute to continue.';

  @override
  String get deliverySendsExhausted =>
      'The 10-send limit for this booking has been reached.';

  @override
  String get deliveryActionLimitReached =>
      'Limit reached: check the attempts or sends, or open a dispute.';

  @override
  String get deliveryEmailFailed =>
      'The email could not be sent. Pickup is still recorded; try sending the code again.';

  @override
  String get openDispute => 'Open a dispute';

  @override
  String get disputeReason => 'Dispute reason';

  @override
  String get disputeOpened => 'Dispute opened.';

  @override
  String get profileAboutYou => 'About you';

  @override
  String get profileAccount => 'Account';

  @override
  String get profileVerified => 'Verified profile';

  @override
  String get profileNotVerified => 'Unverified profile';

  @override
  String get savingsToDate => 'Savings so far';

  @override
  String get savingsUnavailable => 'Coming soon';

  @override
  String get personalInformation => 'Personal information';

  @override
  String get editPersonalInformation => 'Edit personal information';

  @override
  String get editProfilePhoto => 'Edit profile photo';

  @override
  String get verification => 'Verification';

  @override
  String get verificationVerified => 'Verified';

  @override
  String get verificationUnverified => 'Not verified';

  @override
  String get identityPending => 'Pending';

  @override
  String get identityRejected => 'Rejected';

  @override
  String get identityPendingHelp => 'Your request is being processed.';

  @override
  String get identityRequest => 'Request verification';

  @override
  String get identityRequestHelp =>
      'Verification is handled manually outside the app. No identity document is sent or stored here.';

  @override
  String get identityRequestFailed =>
      'Could not send the request. Check your connection and try again.';

  @override
  String get shortDescription => 'Short description';

  @override
  String get noDescription => 'Add a few words to introduce yourself.';

  @override
  String get nameLabel => 'Display name';

  @override
  String get phoneLabel => 'Phone';

  @override
  String get postalAddress => 'Postal address';

  @override
  String get save => 'Save';

  @override
  String get profileUpdated => 'Your information has been saved.';

  @override
  String get profileUpdateFailed => 'Could not save your information.';

  @override
  String get photoRequirements =>
      'JPEG or PNG, up to 5 MB. The photo is cropped to a 512 ? 512 square and re-encoded without metadata.';

  @override
  String get choosePhoto => 'Choose a photo';

  @override
  String get removePhoto => 'Remove photo';

  @override
  String get photoTooLarge => 'The photo must be no larger than 5 MB.';

  @override
  String get photoInvalid =>
      'Choose a valid JPEG or PNG image (maximum dimensions: 4096 ? 4096).';

  @override
  String get photoUpdated => 'Profile photo updated.';

  @override
  String get photoRemoved => 'Profile photo removed.';

  @override
  String get communicationPreferences => 'Communication preferences';

  @override
  String get productUpdates => 'Product news and updates';

  @override
  String get promotionalEmails => 'Offers and promotional emails';

  @override
  String get transactionalEmailNote =>
      'These choices do not disable emails needed for sign-in and bookings.';

  @override
  String get theme => 'Theme';

  @override
  String get themeLight => 'Light';

  @override
  String get themeDark => 'Dark';

  @override
  String get themeSystem => 'System';

  @override
  String get reviews => 'Reviews';

  @override
  String get reviewsReceived => 'Reviews received';

  @override
  String get reviewsGiven => 'Reviews given';

  @override
  String get noReviewsYet => 'No reviews yet.';

  @override
  String get reviewBooking => 'Review this booking';

  @override
  String get reviewRating => 'Your rating';

  @override
  String get reviewComment => 'Optional comment';

  @override
  String get reviewCommentHint =>
      'Describe your experience without sharing sensitive information.';

  @override
  String get submitReview => 'Submit my review';

  @override
  String get reviewAlreadySubmitted =>
      'You have already reviewed this booking. A review cannot be changed.';

  @override
  String get reviewPeriodEnded =>
      'The 14-day review period has ended, or the booking has not been delivered.';

  @override
  String get reviewPending =>
      'Waiting for the other participant\'s review or for the 14-day period to end.';

  @override
  String get reviewPublished => 'Review published';

  @override
  String get reviewRemoved => 'Review removed by the administrator';

  @override
  String get reportReview => 'Report this review';

  @override
  String get reviewReportReason => 'Report reason';

  @override
  String get submitReviewReport => 'Submit report';

  @override
  String get reviewReportSent => 'Report sent to the administrator.';

  @override
  String get help => 'Help';

  @override
  String get payoutMethod => 'Payout method';

  @override
  String get payoutStatusNotStarted => 'Set up payout account';

  @override
  String get payoutStatusPending => 'Verification in progress';

  @override
  String get payoutStatusActionRequired => 'More information required';

  @override
  String get payoutStatusActive => 'Active';

  @override
  String get payoutStatusClosed => 'Account closed';

  @override
  String get payoutStatusUnavailable => 'Status unavailable';

  @override
  String get payoutCountryTitle => 'Payout account country';

  @override
  String get payoutCountryLabel => 'Country';

  @override
  String get payoutContinue => 'Continue';

  @override
  String get payoutSetupFailed => 'Could not set up payouts. Please try again.';

  @override
  String get transfersReceived => 'Transfers received';

  @override
  String get paymentMethod => 'Payment method';

  @override
  String get paymentsAndRefunds => 'Payments and refunds';

  @override
  String get comingSoon => 'Coming soon';

  @override
  String get terms => 'Terms and conditions';

  @override
  String get dataProtection => 'Data protection';

  @override
  String get closeMyAccount => 'Close my account';

  @override
  String get closeAccountTitle => 'Close your account?';

  @override
  String get closeAccountWarning =>
      'Closing your account is permanent. Personal data will be deleted or anonymized. Trips and bookings will be kept in anonymized form. You cannot close your account while a booking is accepted, paid, picked up, or disputed.';

  @override
  String get cancel => 'Cancel';

  @override
  String get accountClosed => 'Your account has been closed.';

  @override
  String get accountClosedLocalDataError =>
      'Account closed, but local history could not be cleared.';

  @override
  String get closeAccountBlocked =>
      'Complete or resolve your ongoing bookings before closing your account.';

  @override
  String get closeAccountFailed =>
      'Could not close your account. Please try again.';

  @override
  String get helpBody =>
      'For questions about a booking, use the conversation linked to it. Never send a delivery code or payment information in a message.';

  @override
  String get termsBody =>
      'The full contractual document must be approved and published before the service launches. The booking flow does not currently collect any payments.';

  @override
  String get privacyPolicyBody =>
      'SafarBag uses the data needed for profiles, trips, bookings, and safety. JPEG/PNG photos are re-encoded as 512 ? 512 squares and their metadata is removed. When an account is closed, identifiers are deleted or anonymized; trips, bookings, statuses, and amounts are retained in anonymized form, identifying free-text content is neutralized, and recipient contact details are deleted. Open disputes and unresolved reports are not purged. Once a dispute is closed or a report is handled, they are purged after 365 days (a period configurable by the operator). The full legal policy must be approved before launch.';

  @override
  String get searchByWeight => 'By weight';

  @override
  String get searchFullBag => 'Full bag';

  @override
  String get searchWhatToSend => 'What would you like to send?';

  @override
  String get luggageNothing => 'None';

  @override
  String get luggagePerKilo => 'By weight';

  @override
  String get luggageComplete => 'Full bag';

  @override
  String get luggageSelectionRequired =>
      'Choose at least one item of baggage to send.';

  @override
  String get modifyLuggageSearch => 'Edit baggage';

  @override
  String get confirmLuggageSelection => 'Continue';

  @override
  String bookingPriceChanged(String amount) {
    return 'The price has changed. The new amount is $amount. Would you like to continue?';
  }

  @override
  String luggageSelectionSummary(String selection) {
    return '$selection';
  }

  @override
  String get searchWeightKg => 'Desired weight (kg)';

  @override
  String get chooseFullBagTypes => 'Choose one or more baggage types';

  @override
  String get selectBagType => 'Select at least one baggage type.';

  @override
  String searchWeightSummary(String weight, String unit) {
    return 'By weight: $weight $unit';
  }

  @override
  String searchFullBagSummary(String types) {
    return 'Full bag: $types';
  }

  @override
  String get viewMore => 'See more';

  @override
  String get editTrip => 'Edit trip';

  @override
  String get saveChanges => 'Save';

  @override
  String get tripItinerarySection => 'Itinerary';

  @override
  String get tripDateAndTimesSection => 'Date and times';

  @override
  String get addLuggageOption => 'Add a baggage option';

  @override
  String get activeBookingsLockOption =>
      'This option is committed and cannot be removed.';

  @override
  String get tripLockedFieldsExplanation =>
      'There are requests or bookings: cities, date, times, and flight are locked. You can add an option or increase the available capacity. Existing booking prices will not change.';

  @override
  String capacityCannotDecrease(String minimum) {
    return 'Capacity cannot be less than $minimum kg while this option is committed.';
  }

  @override
  String get unsavedTripChangesTitle => 'Unsaved changes';

  @override
  String get unsavedTripChangesMessage => 'Leave without saving your changes?';

  @override
  String get discardChanges => 'Leave without saving';

  @override
  String get tripUpdated => 'Trip updated.';

  @override
  String get tripUpdateFailed => 'Could not save the trip changes.';

  @override
  String get tripUpdateConflict => 'A request or booking prevents this change.';

  @override
  String get tripRequestsAndBookings => 'Requests and bookings';

  @override
  String get completeLabel => 'Full';

  @override
  String get luggageOptionAvailable => 'Available';

  @override
  String get cancelMyBooking => 'Cancel my booking';

  @override
  String get tripCannotCancelPickedUp =>
      'Cannot cancel this trip: a parcel has already been picked up.';

  @override
  String tripCancellationPeople(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count people will be notified in the conversation.',
      one: '1 person will be notified in the conversation.',
      zero: 'No one will be affected.',
    );
    return '$_temp0';
  }

  @override
  String get arrivalMustFollowDeparture =>
      'The arrival time must be after the departure time.';

  @override
  String get confirm => 'Confirm';
}
