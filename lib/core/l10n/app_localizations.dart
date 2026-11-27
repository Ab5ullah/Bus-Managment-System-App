import 'dart:ui';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:bus_app/core/l10n/strings_en.dart';
import 'package:bus_app/core/l10n/strings_ur.dart';
import 'package:bus_app/core/storage/preferences_service.dart';

/// Localization lookup supporting English (`en`, LTR) and Urdu (`ur`, RTL).
class AppLocalizations {
  const AppLocalizations(this.locale);

  final Locale locale;

  static const supportedLocales = [
    Locale('en'),
    Locale('ur'),
  ];

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations) ??
        const AppLocalizations(Locale('en'));
  }

  Map<String, String> get _table =>
      locale.languageCode == 'ur' ? stringsUr : stringsEn;

  String text(String key) => _table[key] ?? stringsEn[key] ?? key;

  bool get isRtl => locale.languageCode == 'ur';

  // App & Navigation
  String get appName => text('appName');
  String get navHome => text('navHome');
  String get navRoutes => text('navRoutes');
  String get navMyBookings => text('navMyBookings');
  String get navMore => text('navMore');

  // Onboarding
  String get onboardingSkip => text('onboardingSkip');
  String get onboardingNext => text('onboardingNext');
  String get onboardingGetStarted => text('onboardingGetStarted');
  String get onboardingSlide1Title => text('onboardingSlide1Title');
  String get onboardingSlide1Body => text('onboardingSlide1Body');
  String get onboardingSlide2Title => text('onboardingSlide2Title');
  String get onboardingSlide2Body => text('onboardingSlide2Body');
  String get onboardingSlide3Title => text('onboardingSlide3Title');
  String get onboardingSlide3Body => text('onboardingSlide3Body');

  // Update / Maintenance
  String get updateRequiredTitle => text('updateRequiredTitle');
  String get updateRequiredBody => text('updateRequiredBody');
  String get updateNow => text('updateNow');
  String get maintenanceTitle => text('maintenanceTitle');
  String get maintenanceBody => text('maintenanceBody');

  // Common Buttons & Components
  String get tryAgain => text('tryAgain');
  String get cancel => text('cancel');
  String get close => text('close');
  String get continueText => text('continueText');
  String get logIn => text('logIn');
  String get createAccount => text('createAccount');
  String get logOut => text('logOut');
  String get seatsHeldForYou => text('seatsHeldForYou');
  String get loading => text('loading');
  String get comingSoonModule => text('comingSoonModule');

  // Dialogs
  String get dialogSessionExpiredTitle => text('dialogSessionExpiredTitle');
  String get dialogSessionExpiredBody => text('dialogSessionExpiredBody');
  String get dialogVerifyAccountTitle => text('dialogVerifyAccountTitle');
  String get dialogVerifyAccountBody => text('dialogVerifyAccountBody');
  String get dialogVerifyNow => text('dialogVerifyNow');
  String get dialogLeaveVerificationTitle =>
      text('dialogLeaveVerificationTitle');
  String get dialogLeaveVerificationBody =>
      text('dialogLeaveVerificationBody');
  String get dialogStay => text('dialogStay');
  String get dialogLeave => text('dialogLeave');
  String get dialogReleaseSeatsTitle => text('dialogReleaseSeatsTitle');
  String get dialogReleaseSeatsBody => text('dialogReleaseSeatsBody');
  String get dialogKeepSeats => text('dialogKeepSeats');
  String get dialogRelease => text('dialogRelease');
  String get dialogHoldExpiredTitle => text('dialogHoldExpiredTitle');
  String get dialogHoldExpiredBody => text('dialogHoldExpiredBody');
  String get dialogSelectSeatsAgain => text('dialogSelectSeatsAgain');
  String get dialogLeavePaymentTitle => text('dialogLeavePaymentTitle');
  String get dialogLeavePaymentBody => text('dialogLeavePaymentBody');
  String get dialogCancelBooking => text('dialogCancelBooking');
  String get dialogCancelBookingTitle => text('dialogCancelBookingTitle');
  String get dialogCancelSeatsTitle => text('dialogCancelSeatsTitle');
  String get dialogKeep => text('dialogKeep');
  String get dialogLogoutTitle => text('dialogLogoutTitle');
  String get dialogLogoutBody => text('dialogLogoutBody');
  String get dialogDiscardTitle => text('dialogDiscardTitle');
  String get dialogDiscardBody => text('dialogDiscardBody');
  String get dialogKeepEditing => text('dialogKeepEditing');
  String get dialogDiscard => text('dialogDiscard');
  String get dialogDeletePassengerTitle => text('dialogDeletePassengerTitle');
  String get dialogDelete => text('dialogDelete');

  // Global Errors
  String get errorOffline => text('errorOffline');
  String get errorServer => text('errorServer');
  String get errorTimeout => text('errorTimeout');
  String get errorRateLimit => text('errorRateLimit');
  String get errorWrongCredentials => text('errorWrongCredentials');
  String get errorAccountLocked => text('errorAccountLocked');
  String get errorInvalidOtp => text('errorInvalidOtp');
  String get errorSeatTaken => text('errorSeatTaken');
  String get errorHoldExpired => text('errorHoldExpired');
  String get errorBookingCutoff => text('errorBookingCutoff');
  String get errorBookingExpired => text('errorBookingExpired');
  String get errorInvalidCoupon => text('errorInvalidCoupon');
  String get errorNotFound => text('errorNotFound');
  String get errorForbidden => text('errorForbidden');
  String get errorNonCustomerRole => text('errorNonCustomerRole');
  String get errorConfigLoad => text('errorConfigLoad');

  // Auth Screens
  String get loginTitle => text('loginTitle');
  String get loginWelcome => text('loginWelcome');
  String get loginSubtitle => text('loginSubtitle');
  String get loginSeatHoldBanner => text('loginSeatHoldBanner');
  String get loginSuccess => text('loginSuccess');
  String get logoutSuccess => text('logoutSuccess');
  String get forgotPasswordLink => text('forgotPasswordLink');
  String get noAccountPrompt => text('noAccountPrompt');
  String get alreadyHaveAccountPrompt => text('alreadyHaveAccountPrompt');
  String get phoneOrEmailLabel => text('phoneOrEmailLabel');
  String get phoneOrEmailHint => text('phoneOrEmailHint');
  String get passwordLabel => text('passwordLabel');
  String get confirmPasswordLabel => text('confirmPasswordLabel');
  String get registerTitle => text('registerTitle');
  String get registerHeading => text('registerHeading');
  String get registerSubtitle => text('registerSubtitle');
  String get fullNameLabel => text('fullNameLabel');
  String get phoneLabel => text('phoneLabel');
  String get phoneHint => text('phoneHint');
  String get emailOptionalLabel => text('emailOptionalLabel');
  String get genderLabel => text('genderLabel');
  String get genderMale => text('genderMale');
  String get genderFemale => text('genderFemale');
  String get genderOther => text('genderOther');
  String get termsPrefix => text('termsPrefix');
  String get termsAndPolicyLink => text('termsAndPolicyLink');
  String get registerSuccess => text('registerSuccess');
  String get verifyOtpTitle => text('verifyOtpTitle');
  String get verifyOtpSentPrefix => text('verifyOtpSentPrefix');
  String get verifyButton => text('verifyButton');
  String get resendCodeButton => text('resendCodeButton');
  String get changeNumberLink => text('changeNumberLink');
  String get codeExpiresIn => text('codeExpiresIn');
  String get codeExpired => text('codeExpired');
  String get resendAvailableIn => text('resendAvailableIn');
  String get resendOtpSuccess => text('resendOtpSuccess');
  String get otpVerifiedSuccess => text('otpVerifiedSuccess');
  String get otpTooManyAttempts => text('otpTooManyAttempts');
  String get resetPasswordTitle => text('resetPasswordTitle');
  String get resetPasswordBody => text('resetPasswordBody');
  String get sendCodeButton => text('sendCodeButton');
  String get resetCodeDispatched => text('resetCodeDispatched');
  String get resetCodeError => text('resetCodeError');
  String get setNewPasswordTitle => text('setNewPasswordTitle');
  String get verificationCodeLabel => text('verificationCodeLabel');
  String get newPasswordLabel => text('newPasswordLabel');
  String get resetPasswordButton => text('resetPasswordButton');
  String get resetPasswordSuccess => text('resetPasswordSuccess');
  String get termsPlaceholderBody => text('termsPlaceholderBody');

  // Auth Validation
  String get valInvalidPhoneOrEmail => text('valInvalidPhoneOrEmail');
  String get valEnterPassword => text('valEnterPassword');
  String get valEnterFullName => text('valEnterFullName');
  String get valInvalidMobile => text('valInvalidMobile');
  String get valInvalidEmail => text('valInvalidEmail');
  String get valSelectGender => text('valSelectGender');
  String get valWeakPassword => text('valWeakPassword');
  String get valPasswordsMismatch => text('valPasswordsMismatch');
  String get valAcceptTerms => text('valAcceptTerms');
  String get valDuplicatePhone => text('valDuplicatePhone');
  String get valDuplicateEmail => text('valDuplicateEmail');
  String get valInvalidOtpFormat => text('valInvalidOtpFormat');

  // Home, Search & Filters
  String get selectOrigin => text('selectOrigin');
  String get selectDestination => text('selectDestination');
  String get fromLabel => text('fromLabel');
  String get toLabel => text('toLabel');
  String get dateLabel => text('dateLabel');
  String get anyDate => text('anyDate');
  String get clearDate => text('clearDate');
  String get busClassLabel => text('busClassLabel');
  String get busClassAny => text('busClassAny');
  String get busClassStandardAc => text('busClassStandardAc');
  String get busClassExecutive => text('busClassExecutive');
  String get busClassLuxury => text('busClassLuxury');
  String get busClassSleeper => text('busClassSleeper');
  String get searchBuses => text('searchBuses');
  String get swapLocations => text('swapLocations');
  String get popularRoutes => text('popularRoutes');
  String get upcomingTripsCount => text('upcomingTripsCount');
  String get couldntLoadPopularRoutes => text('couldntLoadPopularRoutes');
  String get trustVerifiedTitle => text('trustVerifiedTitle');
  String get trustVerifiedBody => text('trustVerifiedBody');
  String get trustPaymentsTitle => text('trustPaymentsTitle');
  String get trustPaymentsBody => text('trustPaymentsBody');
  String get trustRefundsTitle => text('trustRefundsTitle');
  String get trustRefundsBody => text('trustRefundsBody');
  String get activeHoldTitle => text('activeHoldTitle');
  String get continueBooking => text('continueBooking');
  String get valSelectFrom => text('valSelectFrom');
  String get valSelectTo => text('valSelectTo');
  String get valSameOriginDest => text('valSameOriginDest');
  String get searchCityOrTerminal => text('searchCityOrTerminal');
  String get recentSearches => text('recentSearches');
  String get allCities => text('allCities');
  String get noLocationsMatch => text('noLocationsMatch');
  String get selectCityTrips => text('selectCityTrips');
  String get tripsFoundSingle => text('tripsFoundSingle');
  String get tripsFoundPlural => text('tripsFoundPlural');
  String get selectSeats => text('selectSeats');
  String get soldOut => text('soldOut');
  String get seatsLeft => text('seatsLeft');
  String get seatLeftSingle => text('seatLeftSingle');
  String get peakPricing => text('peakPricing');
  String get filtersTitle => text('filtersTitle');
  String get sortBy => text('sortBy');
  String get sortEarliest => text('sortEarliest');
  String get sortLatest => text('sortLatest');
  String get sortLowestPrice => text('sortLowestPrice');
  String get sortHighestPrice => text('sortHighestPrice');
  String get sortShortestDuration => text('sortShortestDuration');
  String get busTypeChip => text('busTypeChip');
  String get departureChip => text('departureChip');
  String get departureTimeTitle => text('departureTimeTitle');
  String get depMorning => text('depMorning');
  String get depAfternoon => text('depAfternoon');
  String get depNight => text('depNight');
  String get maxPriceChip => text('maxPriceChip');
  String get anyPrice => text('anyPrice');
  String get apply => text('apply');
  String get reset => text('reset');
  String get clearAll => text('clearAll');
  String get clearFilters => text('clearFilters');
  String get changeSearch => text('changeSearch');
  String get noBusesFoundTitle => text('noBusesFoundTitle');
  String get noBusesFoundBody => text('noBusesFoundBody');
  String get couldntLoadTrips => text('couldntLoadTrips');

  // Routes & Terminals
  String get routesTab => text('routesTab');
  String get terminalsTab => text('terminalsTab');
  String get stopsCount => text('stopsCount');
  String get searchTrips => text('searchTrips');
  String get routeStopsTitle => text('routeStopsTitle');
  String get noRoutesAvailable => text('noRoutesAvailable');
  String get noTerminalsAvailable => text('noTerminalsAvailable');
  String get searchTerminalsHint => text('searchTerminalsHint');
  String get openInMaps => text('openInMaps');

  // Booking Wizard (SCR-030..031)
  String get selectSeatsTitle => text('selectSeatsTitle');
  String get step1Of3 => text('step1Of3');
  String get step2Of3 => text('step2Of3');
  String get selectingSeatsFor => text('selectingSeatsFor');
  String get lowerDeck => text('lowerDeck');
  String get upperDeck => text('upperDeck');
  String get frontEntrance => text('frontEntrance');
  String get driverLabel => text('driverLabel');
  String get seatAvailable => text('seatAvailable');
  String get seatSelected => text('seatSelected');
  String get seatFemaleOnly => text('seatFemaleOnly');
  String get seatBooked => text('seatBooked');
  String get seatBlocked => text('seatBlocked');
  String get femaleAdjacentTooltip => text('femaleAdjacentTooltip');
  String get selectedSeatsHeader => text('selectedSeatsHeader');
  String get seatSelectedSingle => text('seatSelectedSingle');
  String get seatsSelectedPlural => text('seatsSelectedPlural');
  String get holdSeats => text('holdSeats');
  String get minUnit => text('minUnit');
  String get maxSeatsReached => text('maxSeatsReached');
  String get seatsSuffix => text('seatsSuffix');
  String get seatsRemovedGender => text('seatsRemovedGender');
  String get seatsHeldMinutes => text('seatsHeldMinutes');
  String get minutesSuffix => text('minutesSuffix');
  String get seatMapUnavailable => text('seatMapUnavailable');
  String get passengerDetailsTitle => text('passengerDetailsTitle');
  String get primaryContactHeading => text('primaryContactHeading');
  String get seatTitlePrefix => text('seatTitlePrefix');
  String get ageOptionalLabel => text('ageOptionalLabel');
  String get cnicIdLabel => text('cnicIdLabel');
  String get cnicHelper => text('cnicHelper');
  String get fillFromSavedPassenger => text('fillFromSavedPassenger');
  String get noSavedPassengersYet => text('noSavedPassengersYet');
  String get promoCodeLabel => text('promoCodeLabel');
  String get promoHelper => text('promoHelper');
  String get promoAppliedPrefix => text('promoAppliedPrefix');
  String get promoAppliedSuffix => text('promoAppliedSuffix');
  String get removeButton => text('removeButton');
  String get fareSummaryHeading => text('fareSummaryHeading');
  String get fareLabel => text('fareLabel');
  String get discountLabel => text('discountLabel');
  String get taxLabel => text('taxLabel');
  String get serviceFeeLabel => text('serviceFeeLabel');
  String get totalLabel => text('totalLabel');
  String get confirmProceedPayment => text('confirmProceedPayment');
  String get couldntCreateBooking => text('couldntCreateBooking');
  String get valContactName => text('valContactName');
  String get valContactPhone => text('valContactPhone');
  String get valPassengerName => text('valPassengerName');
  String get valAgeRange => text('valAgeRange');
  String get valInvalidCnic => text('valInvalidCnic');
  String get femaleLockedHelper => text('femaleLockedHelper');

  // Payment, Checkout Return & E-Tickets (SCR-032..034)
  String get paymentTitle => text('paymentTitle');
  String get step3Of3 => text('step3Of3');
  String get bookingReferenceLabel => text('bookingReferenceLabel');
  String get pnrCopied => text('pnrCopied');
  String get copyPnrTooltip => text('copyPnrTooltip');
  String get completePaymentWithin => text('completePaymentWithin');
  String get paymentMethodHeading => text('paymentMethodHeading');
  String get stripeLabel => text('stripeLabel');
  String get stripeMethodSubtitle => text('stripeMethodSubtitle');
  String get payWithStripe => text('payWithStripe');
  String get paySandboxDebug => text('paySandboxDebug');
  String get cancelBookingLink => text('cancelBookingLink');
  String get cancelBookingConfirmBody => text('cancelBookingConfirmBody');
  String get bookingCancelledSuccess => text('bookingCancelledSuccess');
  String get couldntStartPayment => text('couldntStartPayment');
  String get couldntOpenCheckout => text('couldntOpenCheckout');
  String get paymentBrowserOpenedTitle => text('paymentBrowserOpenedTitle');
  String get paymentBrowserOpenedBody => text('paymentBrowserOpenedBody');
  String get checkPaymentStatus => text('checkPaymentStatus');
  String get confirmingPaymentTitle => text('confirmingPaymentTitle');
  String get confirmingPaymentBody => text('confirmingPaymentBody');
  String get bookingConfirmedTitle => text('bookingConfirmedTitle');
  String get bookingConfirmedSubtitle => text('bookingConfirmedSubtitle');
  String get boardingPassesHeading => text('boardingPassesHeading');
  String get ticketNumberLabel => text('ticketNumberLabel');
  String get seatLabel => text('seatLabel');
  String get passengerLabel => text('passengerLabel');
  String get downloadPdfPass => text('downloadPdfPass');
  String get downloadingPdf => text('downloadingPdf');
  String get pdfDownloadFailed => text('pdfDownloadFailed');
  String get receiptHeading => text('receiptHeading');
  String get receiptNumberLabel => text('receiptNumberLabel');
  String get totalPaidLabel => text('totalPaidLabel');
  String get paidAtLabel => text('paidAtLabel');
  String get viewReceipt => text('viewReceipt');
  String get viewBooking => text('viewBooking');
  String get doneButton => text('doneButton');
  String get paymentNotCompletedTitle => text('paymentNotCompletedTitle');
  String get notChargedBody => text('notChargedBody');
  String get paymentRetryHint => text('paymentRetryHint');
  String get paymentStillConfirmingTitle => text('paymentStillConfirmingTitle');
  String get paymentStillConfirmingBody => text('paymentStillConfirmingBody');
  String get checkAgain => text('checkAgain');
  String get viewMyBooking => text('viewMyBooking');
  String get bookingExpiredTitle => text('bookingExpiredTitle');
  String get searchAgain => text('searchAgain');
  String get qrUnavailable => text('qrUnavailable');

  // My Bookings, Lookup, Tickets, Cancellation & Refunds (SCR-040..046)
  String get tabAll => text('tabAll');
  String get tabUpcoming => text('tabUpcoming');
  String get tabPast => text('tabPast');
  String get tabPending => text('tabPending');
  String get tabCancelled => text('tabCancelled');
  String get guestBookingsTitle => text('guestBookingsTitle');
  String get guestBookingsBody => text('guestBookingsBody');
  String get noBookingsYetTitle => text('noBookingsYetTitle');
  String get noBookingsYetBody => text('noBookingsYetBody');
  String get noUpcomingBookings => text('noUpcomingBookings');
  String get noPastBookings => text('noPastBookings');
  String get noPendingBookings => text('noPendingBookings');
  String get noCancelledBookings => text('noCancelledBookings');
  String get couldntLoadBookings => text('couldntLoadBookings');
  String get showingOfflineCached => text('showingOfflineCached');
  String get findBookingTitle => text('findBookingTitle');
  String get findBookingButton => text('findBookingButton');
  String get pnrFieldLabel => text('pnrFieldLabel');
  String get pnrFieldHint => text('pnrFieldHint');
  String get valInvalidPnr => text('valInvalidPnr');
  String get bookingNotFoundPnr => text('bookingNotFoundPnr');
  String get bookingNotFound => text('bookingNotFound');
  String get bookingDetailTripHeading => text('bookingDetailTripHeading');
  String get bookingDetailSeatsHeading => text('bookingDetailSeatsHeading');
  String get bookingDetailPaymentHeading => text('bookingDetailPaymentHeading');
  String get bookedOnLabel => text('bookedOnLabel');
  String get coachClassLabel => text('coachClassLabel');
  String get busRegLabel => text('busRegLabel');
  String get payNowButton => text('payNowButton');
  String get viewTicketsButton => text('viewTicketsButton');
  String get cancelSeatsButton => text('cancelSeatsButton');
  String get refundDetailsButton => text('refundDetailsButton');
  String get selectTicketForPdf => text('selectTicketForPdf');
  String get yourTicketsTitle => text('yourTicketsTitle');
  String get noTicketsIssuedYet => text('noTicketsIssuedYet');
  String get ticketCounterPrefix => text('ticketCounterPrefix');
  String get ofWord => text('ofWord');
  String get cancelBookingTitle => text('cancelBookingTitle');
  String get cancelSeatsTitle => text('cancelSeatsTitle');
  String get cancelSelectedSeatsButton => text('cancelSelectedSeatsButton');
  String get keepBookingButton => text('keepBookingButton');
  String get keepSeatsButton => text('keepSeatsButton');
  String get refundEstimateHeading => text('refundEstimateHeading');
  String get policyLabel => text('policyLabel');
  String get refundPercentageLabel => text('refundPercentageLabel');
  String get fareRefundedLabel => text('fareRefundedLabel');
  String get taxRefundedLabel => text('taxRefundedLabel');
  String get cancellationFeeLabel => text('cancellationFeeLabel');
  String get nonRefundableServiceFeeLabel =>
      text('nonRefundableServiceFeeLabel');
  String get youWillReceiveLabel => text('youWillReceiveLabel');
  String get viewRefundPolicyLink => text('viewRefundPolicyLink');
  String get refundPoliciesTitle => text('refundPoliciesTitle');
  String get reasonOptionalLabel => text('reasonOptionalLabel');
  String get reasonHint => text('reasonHint');
  String get couldntCalculateRefund => text('couldntCalculateRefund');
  String get selectAtLeastOneSeat => text('selectAtLeastOneSeat');
  String get allActiveSeatsSelectedNote => text('allActiveSeatsSelectedNote');
  String get cancelDialogRefundPrefix => text('cancelDialogRefundPrefix');
  String get cancelDialogRefundSuffix => text('cancelDialogRefundSuffix');
  String get cancelDialogNonRefundable => text('cancelDialogNonRefundable');
  String get refundIssuedPrefix => text('refundIssuedPrefix');
  String get seatsCancelledSuccess => text('seatsCancelledSuccess');
  String get refundDetailsTitle => text('refundDetailsTitle');
  String get refundHistoryHeading => text('refundHistoryHeading');
  String get noRefundsForBooking => text('noRefundsForBooking');
  String get refundProcessedInfo => text('refundProcessedInfo');
  String get refundNumberLabel => text('refundNumberLabel');

  // Profile, Saved Passengers, Settings & More (SCR-050..054, SCR-070..073)
  String get profileTitle => text('profileTitle');
  String get editProfileTitle => text('editProfileTitle');
  String get dateOfBirthLabel => text('dateOfBirthLabel');
  String get emergencyContactLabel => text('emergencyContactLabel');
  String get selectDatePrompt => text('selectDatePrompt');
  String get saveChangesButton => text('saveChangesButton');
  String get profileUpdatedSuccess => text('profileUpdatedSuccess');
  String get guestProfileTitle => text('guestProfileTitle');
  String get valInvalidEmergencyPhone => text('valInvalidEmergencyPhone');
  String get notProvidedLabel => text('notProvidedLabel');
  String get editTooltip => text('editTooltip');
  String get savedPassengersTitle => text('savedPassengersTitle');
  String get addPassengerTitle => text('addPassengerTitle');
  String get editPassengerTitle => text('editPassengerTitle');
  String get noSavedPassengersBody => text('noSavedPassengersBody');
  String get passengerSavedSuccess => text('passengerSavedSuccess');
  String get savedPassengerDeletedSuccess =>
      text('savedPassengerDeletedSuccess');
  String get deletePassengerPrefix => text('deletePassengerPrefix');
  String get deletePassengerSuffix => text('deletePassengerSuffix');
  String get saveButton => text('saveButton');
  String get yearsSuffix => text('yearsSuffix');
  String get settingsTitle => text('settingsTitle');
  String get languageLabel => text('languageLabel');
  String get languageEnglish => text('languageEnglish');
  String get languageUrdu => text('languageUrdu');
  String get themeLabel => text('themeLabel');
  String get themeSystem => text('themeSystem');
  String get themeLight => text('themeLight');
  String get themeDark => text('themeDark');
  String get aboutLabel => text('aboutLabel');
  String get versionLabel => text('versionLabel');
  String get faqTitle => text('faqTitle');
  String get contactSupportTitle => text('contactSupportTitle');
  String get supportHoursLabel => text('supportHoursLabel');
  String get supportHoursValue => text('supportHoursValue');
  String get callSupportButton => text('callSupportButton');
  String get emailSupportButton => text('emailSupportButton');
  String get supportLaunchUnavailable => text('supportLaunchUnavailable');
  String get termsAndRefundTitle => text('termsAndRefundTitle');
  String get termsHeading => text('termsHeading');
  String get termsFullBody => text('termsFullBody');
  String get refundHoursBeforePrefix => text('refundHoursBeforePrefix');
  String get pressBackAgainToExit => text('pressBackAgainToExit');
  String get faq1Q => text('faq1Q');
  String get faq1A => text('faq1A');
  String get faq2Q => text('faq2Q');
  String get faq2A => text('faq2A');
  String get faq3Q => text('faq3Q');
  String get faq3A => text('faq3A');
  String get faq4Q => text('faq4Q');
  String get faq4A => text('faq4A');

  String busClassDisplay(String busType) {
    return switch (busType.toUpperCase()) {
      'STANDARD_AC' => busClassStandardAc,
      'EXECUTIVE' => busClassExecutive,
      'LUXURY' => busClassLuxury,
      'SLEEPER' => busClassSleeper,
      _ => busType,
    };
  }

  String statusLabel(String status) {
    return switch (status.toUpperCase()) {
      'CONFIRMED' => text('statusConfirmed'),
      'COMPLETED' => text('statusCompleted'),
      'ACTIVE' => text('statusActive'),
      'SUCCESS' => text('statusSuccess'),
      'BOARDED' => text('statusBoarded'),
      'ISSUED' => text('statusIssued'),
      'SCHEDULED' => text('statusScheduled'),
      'PENDING' => text('statusPending'),
      'INITIATED' => text('statusInitiated'),
      'BOARDING' => text('statusBoarding'),
      'PARTIALLY_CANCELLED' => text('statusPartiallyCancelled'),
      'CANCELLED' => text('statusCancelled'),
      'FAILED' => text('statusFailed'),
      'EXPIRED' => text('statusExpired'),
      'NO_SHOW' => text('statusNoShow'),
      'REFUNDED' => text('statusRefunded'),
      'RETIRED' => text('statusRetired'),
      'REQUESTED' => text('statusRequested'),
      'APPROVED' => text('statusApproved'),
      'PROCESSED' => text('statusProcessed'),
      _ => status,
    };
  }
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  bool isSupported(Locale locale) =>
      locale.languageCode == 'en' || locale.languageCode == 'ur';

  @override
  Future<AppLocalizations> load(Locale locale) async =>
      AppLocalizations(locale);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

extension AppLocalizationsContext on BuildContext {
  AppLocalizations get l10n => AppLocalizations.of(this);
}

/// Persisted [Locale] controller defaulting to device locale if supported
/// (`en` or `ur`), otherwise English (Functional Spec SCR-054).
final localeProvider =
    NotifierProvider<LocaleNotifier, Locale>(LocaleNotifier.new);

class LocaleNotifier extends Notifier<Locale> {
  @override
  Locale build() {
    final prefs = ref.watch(preferencesServiceProvider);
    final saved = prefs.getLocaleCode();
    if (saved == 'ur' || saved == 'en') {
      return Locale(saved!);
    }
    final deviceLang = PlatformDispatcher.instance.locale.languageCode;
    return deviceLang == 'ur' ? const Locale('ur') : const Locale('en');
  }

  Future<void> setLocale(Locale locale) async {
    final normalized =
        locale.languageCode == 'ur' ? const Locale('ur') : const Locale('en');
    state = normalized;
    await ref
        .read(preferencesServiceProvider)
        .setLocaleCode(normalized.languageCode);
  }
}
