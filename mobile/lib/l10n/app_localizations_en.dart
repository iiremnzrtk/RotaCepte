// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for English (`en`).
class AppLocalizationsEn extends AppLocalizations {
  AppLocalizationsEn([String locale = 'en']) : super(locale);

  @override
  String get chooseLanguageTitle => 'Choose your language';

  @override
  String get chooseLanguageBody => 'You can change this later in your profile.';

  @override
  String get continueAction => 'Continue';

  @override
  String get loginTitle => 'Log in';

  @override
  String get loginBody => 'Your saved routes and preferences live in your account.';

  @override
  String get registerTitle => 'Create account';

  @override
  String get name => 'Full name';

  @override
  String get email => 'Email';

  @override
  String get password => 'Password';

  @override
  String get passwordHelp => 'At least 8 characters';

  @override
  String get showPassword => 'Show password';

  @override
  String get hidePassword => 'Hide password';

  @override
  String get noAccount => 'No account? Sign up';

  @override
  String get haveAccount => 'Have an account? Log in';

  @override
  String get continueAsGuest => 'Browse as a guest';

  @override
  String get errorName => 'Enter your full name.';

  @override
  String get errorEmail => 'Enter a valid email, such as name@example.com.';

  @override
  String get errorPassword => 'The password must be at least 8 characters.';

  @override
  String get errorKvkk => 'Accept the privacy notice to sign up.';

  @override
  String get errorEmailTaken => 'An account already uses this email. Try logging in.';

  @override
  String get errorCredentials => 'The email or password is incorrect.';

  @override
  String get errorGeneric => 'That didn\'t go through. Check your connection and try again.';

  @override
  String get kvkkConsent => 'I have read and accept the KVKK privacy notice.';

  @override
  String get kvkkRead => 'Read the notice';

  @override
  String get kvkkTitle => 'KVKK privacy notice';

  @override
  String get kvkkBody =>
      'Data controller: RotaCepte Project Team\n\n## 1. Personal data we process\n\n• Identity and contact details: Full name, email address, preferred app language.\n\n• Usage information: Selected interests, travel routes you create, place ratings, reviews and uploaded review photos.\n\n• Security information: Session tokens, KVKK consent date and registration date.\n\n## 2. Why we process it\n\n• To provide personalised travel routes and multilingual audio guides.\n\n• To manage user reviews, ratings and content safety reports.\n\n• To meet legal obligations and carry out information security processes.\n\n## 3. Transfer and storage\n\n• Your password is never stored in readable form. It is hashed with the Argon2 algorithm.\n\n• Review photos are stored only if you upload them.\n\n• The reviews, ratings and photos you add are visible to everyone who uses the app. You can delete your review at any time.\n\n## 4. Location and artificial intelligence\n\n• Your location is used only in the moment, to suggest nearby places and audio guides. Past locations are not recorded.\n\n• Your travel preferences, what you write to the AI assistant and your voice recordings are sent to the Google Gemini service to produce an answer. The app does not add your name or email to them and does not keep voice recordings.\n\n## 5. Your rights and data deletion (KVKK Article 11)\n\nYou can permanently delete your account at any time from the Profile screen. The following are deleted with it:\n\n• All your travel routes\n\n• All your reviews and reports\n\n• All review photos you uploaded\n\nThe ratings of the places you reviewed are recalculated.';

  @override
  String get tabDiscover => 'Discover';

  @override
  String get tabMap => 'Map & Transit';

  @override
  String get tabAssistant => 'AI Assistant';

  @override
  String get tabProfile => 'Profile';

  @override
  String get homeTitle => 'Where to today?';

  @override
  String get searchHint => 'Search places or districts';

  @override
  String get clearSearch => 'Clear search';

  @override
  String get categoryAll => 'All';

  @override
  String get categoryGastronomy => 'Food & drink';

  @override
  String get categorySights => 'Sights & culture';

  @override
  String get categoryCare => 'Personal care';

  @override
  String get planWithAi => 'Plan with AI';

  @override
  String get emptyTitle => 'No matching places';

  @override
  String get emptyBody => 'Try another word or remove the filters.';

  @override
  String get clearFilters => 'Remove filters';

  @override
  String get loadError => 'Places could not be loaded.';

  @override
  String get retry => 'Try again';

  @override
  String get serverWaking => 'The server is waking up. The first start can take about a minute.';

  @override
  String get openNow => 'Open now';

  @override
  String get closedNow => 'Closed now';

  @override
  String get hoursUnknown => 'Opening hours unknown';

  @override
  String get closed => 'Closed';

  @override
  String get openAllDay => 'Open 24 hours';

  @override
  String get notRated => 'Not rated yet';

  @override
  String photoCredit(String credit) {
    return 'Photo: $credit';
  }

  @override
  String get free => 'Free';

  @override
  String get openingHours => 'Opening hours';

  @override
  String get specials => 'Specials';

  @override
  String get gettingThere => 'Getting there';

  @override
  String get noTransit => 'No stops listed nearby.';

  @override
  String get bus => 'Bus';

  @override
  String get metro => 'Metro';

  @override
  String get train => 'Train';

  @override
  String get audioGuide => 'Audio guide';

  @override
  String get audioPreparing => 'Preparing the narration. The first time can take a while.';

  @override
  String get audioSample => 'Preview: the narration has not been added yet.';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get placeNotFound => 'This place could not be found.';

  @override
  String get language => 'Language';

  @override
  String get savedRoutes => 'Saved routes';

  @override
  String get guestName => 'Guest';

  @override
  String get guestBody => 'Log in or create an account to save routes.';

  @override
  String get logout => 'Log out';

  @override
  String get deleteAccount => 'Delete account';

  @override
  String get deleteTitle => 'Delete your account?';

  @override
  String get deleteBody =>
      'Your details and saved routes are permanently deleted. This cannot be undone.';

  @override
  String get cancel => 'Cancel';

  @override
  String ratingLabel(String rating, int count) {
    return 'Rated $rating, $count reviews';
  }

  @override
  String priceLevelLabel(int level) {
    return 'Price level $level out of 3';
  }

  @override
  String walkMinutes(int minutes) {
    return '$minutes min walk';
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
  String routeSummary(int days, int stops) {
    String _temp0 = intl.Intl.pluralLogic(
      days,
      locale: localeName,
      other: '$days days',
      one: '1 day',
    );
    return '$_temp0, $stops stops';
  }

  @override
  String mapLabel(int count) {
    return 'Map with $count places. The same places are listed below.';
  }

  @override
  String get showLocation => 'Show my location';

  @override
  String get hideLocation => 'Turn off location';

  @override
  String get locationDenied =>
      'Location permission was not granted. You can use the map without it.';

  @override
  String get locationDeniedForever =>
      'Location permission is off. You can turn it on in the app settings.';

  @override
  String get locationServiceOff => 'Location services are off on this device.';

  @override
  String get openSettings => 'Open settings';

  @override
  String get nearbyGuide => 'Nearby audio guide';

  @override
  String get nearbyGuideBody =>
      'Alerts you near historic and cultural places, and starts the narration if there is one.';

  @override
  String nearbyTitle(String place) {
    return 'You are near $place';
  }

  @override
  String get nearbyBody => 'Tap to open the guide.';

  @override
  String get nearbyRunning => 'Your location is only used to find nearby places and is not saved.';

  @override
  String get nearbyRunningChannel => 'Location use';

  @override
  String get showOnMap => 'Show on map';

  @override
  String get placeDetails => 'Place details';

  @override
  String get closeSelection => 'Clear selection';

  @override
  String get connectionNote =>
      'Lines show connections, not the actual route. Dashed lines are walks, solid lines are transfers.';

  @override
  String transferTo(String line) {
    return 'Transfer to $line';
  }

  @override
  String get offlinePacks => 'Offline packs';

  @override
  String get offlineBody =>
      'Download a route\'s places, map and any audio guides to use without internet.';

  @override
  String get offlineEmpty => 'There are no saved routes to download.';

  @override
  String get offlineUnsupported => 'Offline packs are only available in the phone app.';

  @override
  String get download => 'Download';

  @override
  String downloading(int percent) {
    return 'Downloading, $percent%';
  }

  @override
  String downloaded(String size) {
    return 'Downloaded, $size';
  }

  @override
  String get downloadFailed =>
      'The pack could not be downloaded. Check your connection and free space, then try again.';

  @override
  String get openPack => 'Open on map';

  @override
  String get deletePack => 'Delete pack';

  @override
  String deletePackBody(String route) {
    return '$route will be removed from this device. You can download it again when you are online.';
  }

  @override
  String get closeRoute => 'Close route';

  @override
  String get audioFailed =>
      'The narration could not be played. Check your connection and try again.';

  @override
  String get errorSession => 'Your session has expired. Log out and log in again.';

  @override
  String get errorTooMany => 'Too many requests in a short time. Try again in a minute.';

  @override
  String get errorAiUnavailable => 'The AI service is not responding right now. Try again shortly.';

  @override
  String get aiSignInBody => 'Log in or create an account to use the AI features.';

  @override
  String get assistantModeChat => 'Ask';

  @override
  String get assistantModeTranslate => 'Translate';

  @override
  String get assistantEmpty => 'Type a question about the city or say it aloud.';

  @override
  String get translateEmpty => 'Type the text to translate or say it aloud.';

  @override
  String get assistantHint => 'Type your question';

  @override
  String get translateHint => 'Type your text';

  @override
  String get translateFrom => 'Translate from';

  @override
  String get translateTo => 'Translate to';

  @override
  String get swapLanguages => 'Swap languages';

  @override
  String get send => 'Send';

  @override
  String get recordVoice => 'Speak';

  @override
  String get cancelRecording => 'Discard recording';

  @override
  String get finishRecording => 'Finish and send';

  @override
  String recording(String time) {
    return 'Listening, $time';
  }

  @override
  String get transcribing => 'Turning your speech into text';

  @override
  String get assistantTyping => 'Preparing the answer';

  @override
  String get translating => 'Translating';

  @override
  String get listen => 'Listen';

  @override
  String get stopListening => 'Stop';

  @override
  String get youSaid => 'You';

  @override
  String get assistantSaid => 'Assistant';

  @override
  String get microphoneDenied =>
      'The microphone could not be opened. Check the microphone permission in the app settings.';

  @override
  String get nothingHeard => 'No speech was detected. Move closer to the microphone and try again.';

  @override
  String get noVoice =>
      'This answer could not be read aloud. Your device may not have a voice for this language.';

  @override
  String get sampleData => 'Sample data: not connected to the server.';

  @override
  String planStep(int step, int total) {
    return 'Step $step of $total';
  }

  @override
  String get planCityTitle => 'Which city?';

  @override
  String get planStartTitle => 'Which day do you start?';

  @override
  String get planDaysTitle => 'How many days are you staying?';

  @override
  String planDaysValue(int count) {
    String _temp0 = intl.Intl.pluralLogic(
      count,
      locale: localeName,
      other: '$count days',
      one: '1 day',
    );
    return '$_temp0';
  }

  @override
  String get fewerDays => 'One day less';

  @override
  String get moreDays => 'One day more';

  @override
  String get planBudgetTitle => 'What is your budget?';

  @override
  String get budgetLow => 'Budget';

  @override
  String get budgetMedium => 'Mid-range';

  @override
  String get budgetHigh => 'High';

  @override
  String get planInterestsTitle => 'What are you interested in?';

  @override
  String get planInterestsBody => 'Pick as many as you like. With none, you get a general tour.';

  @override
  String get interestFood => 'Local food';

  @override
  String get interestHistory => 'History';

  @override
  String get interestMuseums => 'Museums';

  @override
  String get interestNature => 'Nature';

  @override
  String get interestArt => 'Art';

  @override
  String get interestShopping => 'Shopping';

  @override
  String get interestCare => 'Personal care';

  @override
  String get back => 'Back';

  @override
  String get createPlan => 'Create route';

  @override
  String get planLoading => 'Preparing your route. This can take half a minute.';

  @override
  String get routeTitle => 'Daily plan';

  @override
  String dayTitle(int number) {
    return 'Day $number';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes min';
  }

  @override
  String get routeNotFound => 'This route could not be found.';

  @override
  String get routeNoPlan => 'This route has no daily plan.';

  @override
  String get routesLoadError => 'Your routes could not be loaded.';

  @override
  String get routesEmpty => 'No routes yet. Create your first one with Plan with AI.';

  @override
  String get saveOffline => 'Save offline';

  @override
  String get viewPlan => 'View plan';

  @override
  String get errorForbidden => 'You do not have permission to do this.';

  @override
  String get errorNotFound => 'The record was not found. It may have been deleted.';

  @override
  String get errorRejected =>
      'The server did not accept the details. Check the fields and try again.';

  @override
  String get errorRequired => 'Fill in this field.';

  @override
  String get errorNumber => 'Enter a valid number.';

  @override
  String get errorPrice => 'Enter the price like 120 or 120.50.';

  @override
  String errorCoordinate(int limit) {
    return 'Enter a number between -$limit and $limit.';
  }

  @override
  String get edit => 'Edit';

  @override
  String get delete => 'Delete';

  @override
  String get saved => 'Saved.';

  @override
  String get reviews => 'Reviews';

  @override
  String get reviewsEmpty => 'No reviews yet.';

  @override
  String get reviewsLoadError => 'The reviews could not be loaded.';

  @override
  String get moreReviews => 'More reviews';

  @override
  String get loadingMore => 'Loading';

  @override
  String get signInToReview => 'Log in to write a review';

  @override
  String get writeReview => 'Write a review';

  @override
  String get editReview => 'Edit your review';

  @override
  String get yourReview => 'Your review';

  @override
  String get visitor => 'Visitor';

  @override
  String starsLabel(int count) {
    return '$count out of 5 stars';
  }

  @override
  String get reviewText => 'Your review (optional)';

  @override
  String get chooseRating => 'Choose a rating first';

  @override
  String get publishReview => 'Publish review';

  @override
  String get reviewExists =>
      'You have already reviewed this place. Find your review in the list to edit it; if it is missing, an administrator may have hidden it.';

  @override
  String get deleteReviewTitle => 'Delete your review?';

  @override
  String get deleteReviewBody => 'Your rating and photo are deleted too. This cannot be undone.';

  @override
  String get addPhoto => 'Add photo';

  @override
  String get changePhoto => 'Change photo';

  @override
  String get removePhoto => 'Remove selection';

  @override
  String get reviewPhoto => 'Review photo';

  @override
  String get photoLoadError => 'The photo could not be loaded.';

  @override
  String get photoUnsupported => 'You can only add JPG or PNG photos.';

  @override
  String get photoTooLarge => 'The photo cannot be larger than 5 MB.';

  @override
  String get photoPickFailed => 'The photo could not be opened. Try another one.';

  @override
  String get photoUploadFailed =>
      'Your review was saved but the photo could not be uploaded. You can try again.';

  @override
  String get report => 'Report';

  @override
  String get reportTitle => 'Report review';

  @override
  String get reportInsult => 'Insult or hate speech';

  @override
  String get reportSpam => 'Advertising or spam';

  @override
  String get reportPhoto => 'Inappropriate photo';

  @override
  String get reportFalse => 'Misleading information';

  @override
  String get reportOther => 'Another reason';

  @override
  String get reportDetails => 'Details (optional)';

  @override
  String get reportSend => 'Send report';

  @override
  String get reportSent => 'Your report was sent to the administrators.';

  @override
  String get reportExists => 'You have already reported this review.';

  @override
  String get businessReply => 'Reply from the business';

  @override
  String get reply => 'Reply';

  @override
  String get editReply => 'Edit reply';

  @override
  String get replyTitle => 'Reply to review';

  @override
  String get replyText => 'Your reply';

  @override
  String get publishReply => 'Publish reply';

  @override
  String get businessTitle => 'My business';

  @override
  String businessBody(String id) {
    return 'Choose your own place to edit it. If it is not linked to your account, give the administrator your account number: $id';
  }

  @override
  String get notYourPlace => 'This place is not linked to your account.';

  @override
  String get opensAt => 'Opening time';

  @override
  String get closesAt => 'Closing time';

  @override
  String get saveHours => 'Save hours';

  @override
  String get copyMondayHours => 'Apply Monday hours to every day';

  @override
  String get editHours => 'Edit opening hours and specials';

  @override
  String get specialsEmpty => 'No specials yet.';

  @override
  String get specialName => 'Name of the special';

  @override
  String get specialPrice => 'Price, ₺ (optional)';

  @override
  String get descriptionOptional => 'Description (optional)';

  @override
  String get addSpecial => 'Add special';

  @override
  String get removeSpecial => 'Remove special';

  @override
  String get saveSpecials => 'Save specials';

  @override
  String get adminTitle => 'Admin panel';

  @override
  String get adminReports => 'Reports';

  @override
  String get adminPlaces => 'Places';

  @override
  String get reportsEmpty => 'No reported reviews.';

  @override
  String get reportsLoadError => 'The reports could not be loaded.';

  @override
  String reviewNumber(String id) {
    return 'Review $id';
  }

  @override
  String get reportPending => 'Pending';

  @override
  String get reportReviewed => 'Reviewed';

  @override
  String get reviewVisible => 'published';

  @override
  String get reviewHidden => 'hidden';

  @override
  String get showReview => 'Show review';

  @override
  String get hideReview => 'Hide';

  @override
  String get keepReview => 'Keep published';

  @override
  String get publishAgain => 'Publish';

  @override
  String get reviewNotFound =>
      'The review is not among the published ones. It may have been hidden earlier.';

  @override
  String get addPlace => 'Add place';

  @override
  String get editPlace => 'Edit place';

  @override
  String get placeName => 'Place name';

  @override
  String get placeCategory => 'Category';

  @override
  String get placeAddress => 'Address (optional)';

  @override
  String get placeCover => 'Cover photo URL (optional)';

  @override
  String get placeOwner => 'Business owner account number';

  @override
  String get placeOwnerHelp =>
      'Owners see their number on the My business screen. Leave empty to keep the current owner.';

  @override
  String get planPriceLevel => 'Price level';

  @override
  String get latitude => 'Latitude';

  @override
  String get longitude => 'Longitude';

  @override
  String get savePlace => 'Save place';

  @override
  String get deletePlace => 'Delete place';

  @override
  String deletePlaceBody(String name) {
    return '$name is permanently deleted with its hours, specials, transit lines and all reviews.';
  }

  @override
  String get transitLines => 'Transit lines';

  @override
  String get addLine => 'Add line';

  @override
  String get editLine => 'Edit line';

  @override
  String deleteLine(String code) {
    return 'Delete line $code';
  }

  @override
  String get deleteLineBody => 'The line is permanently deleted from this place.';

  @override
  String get lineCode => 'Line code';

  @override
  String get lineStop => 'Stop name';

  @override
  String get lineTransfer => 'Transfer note (optional)';

  @override
  String get saveLine => 'Save line';
}
