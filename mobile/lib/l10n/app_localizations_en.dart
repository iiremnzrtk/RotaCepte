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
  String get kvkkDraft => 'Draft. The final text will be added before release.';

  @override
  String get kvkkBody =>
      'We process your name, email and language preference to create your account. Your password is never stored in readable form.\n\nYour location is used only in the moment, to suggest nearby places and audio guides. Past locations are not recorded.\n\nYou can delete your account at any time from the Profile screen.';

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
  String get openNow => 'Open now';

  @override
  String get closedNow => 'Closed now';

  @override
  String get closed => 'Closed';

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
  String get audioSample => 'Preview: the narration has not been added yet.';

  @override
  String get play => 'Play';

  @override
  String get pause => 'Pause';

  @override
  String get placeNotFound => 'This place could not be found.';

  @override
  String get assistantSoon => 'The assistant is on the way';

  @override
  String get assistantSoonBody => 'You will be able to ask questions about the city here.';

  @override
  String get plannerSoon => 'The route planner is on the way';

  @override
  String get plannerSoonBody =>
      'You will pick your days, budget and interests to get a daily plan.';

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
}
