import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_en.dart';
import 'app_localizations_tr.dart';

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
  AppLocalizations(String locale) : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate = _AppLocalizationsDelegate();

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
      <LocalizationsDelegate<dynamic>>[delegate, ...GlobalMaterialLocalizations.delegates];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('en'), Locale('tr')];

  /// No description provided for @chooseLanguageTitle.
  ///
  /// In tr, this message translates to:
  /// **'Dilini seç'**
  String get chooseLanguageTitle;

  /// No description provided for @chooseLanguageBody.
  ///
  /// In tr, this message translates to:
  /// **'Bunu daha sonra profilinden değiştirebilirsin.'**
  String get chooseLanguageBody;

  /// No description provided for @continueAction.
  ///
  /// In tr, this message translates to:
  /// **'Devam et'**
  String get continueAction;

  /// No description provided for @loginTitle.
  ///
  /// In tr, this message translates to:
  /// **'Giriş yap'**
  String get loginTitle;

  /// No description provided for @loginBody.
  ///
  /// In tr, this message translates to:
  /// **'Kayıtlı rotaların ve tercihlerin hesabında durur.'**
  String get loginBody;

  /// No description provided for @registerTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hesap oluştur'**
  String get registerTitle;

  /// No description provided for @name.
  ///
  /// In tr, this message translates to:
  /// **'Ad soyad'**
  String get name;

  /// No description provided for @email.
  ///
  /// In tr, this message translates to:
  /// **'E-posta'**
  String get email;

  /// No description provided for @password.
  ///
  /// In tr, this message translates to:
  /// **'Parola'**
  String get password;

  /// No description provided for @passwordHelp.
  ///
  /// In tr, this message translates to:
  /// **'En az 8 karakter'**
  String get passwordHelp;

  /// No description provided for @showPassword.
  ///
  /// In tr, this message translates to:
  /// **'Parolayı göster'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In tr, this message translates to:
  /// **'Parolayı gizle'**
  String get hidePassword;

  /// No description provided for @noAccount.
  ///
  /// In tr, this message translates to:
  /// **'Hesabın yok mu? Kayıt ol'**
  String get noAccount;

  /// No description provided for @haveAccount.
  ///
  /// In tr, this message translates to:
  /// **'Hesabın var mı? Giriş yap'**
  String get haveAccount;

  /// No description provided for @continueAsGuest.
  ///
  /// In tr, this message translates to:
  /// **'Misafir olarak gez'**
  String get continueAsGuest;

  /// No description provided for @errorName.
  ///
  /// In tr, this message translates to:
  /// **'Adını ve soyadını yaz.'**
  String get errorName;

  /// No description provided for @errorEmail.
  ///
  /// In tr, this message translates to:
  /// **'Geçerli bir e-posta yaz, örneğin ad@ornek.com.'**
  String get errorEmail;

  /// No description provided for @errorPassword.
  ///
  /// In tr, this message translates to:
  /// **'Parola en az 8 karakter olmalı.'**
  String get errorPassword;

  /// No description provided for @errorKvkk.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt olmak için aydınlatma metnini onayla.'**
  String get errorKvkk;

  /// No description provided for @errorEmailTaken.
  ///
  /// In tr, this message translates to:
  /// **'Bu e-postayla bir hesap var. Giriş yapmayı dene.'**
  String get errorEmailTaken;

  /// No description provided for @errorCredentials.
  ///
  /// In tr, this message translates to:
  /// **'E-posta veya parola hatalı.'**
  String get errorCredentials;

  /// No description provided for @errorGeneric.
  ///
  /// In tr, this message translates to:
  /// **'İşlem tamamlanamadı. Bağlantını kontrol edip yeniden dene.'**
  String get errorGeneric;

  /// No description provided for @kvkkConsent.
  ///
  /// In tr, this message translates to:
  /// **'KVKK Aydınlatma Metni\'ni okudum, onaylıyorum.'**
  String get kvkkConsent;

  /// No description provided for @kvkkRead.
  ///
  /// In tr, this message translates to:
  /// **'Metni oku'**
  String get kvkkRead;

  /// No description provided for @kvkkTitle.
  ///
  /// In tr, this message translates to:
  /// **'KVKK Aydınlatma Metni'**
  String get kvkkTitle;

  /// No description provided for @kvkkBody.
  ///
  /// In tr, this message translates to:
  /// **'Veri sorumlusu: RotaCepte Proje Ekibi\n\n## 1. İşlenen kişisel veriler\n\n• Kimlik ve iletişim bilgileri: Ad soyad, e-posta adresi, tercih edilen uygulama dili.\n\n• Kullanım bilgileri: Seçilen ilgi alanları, oluşturulan seyahat rotaları, mekân puanları, yorumlar ve yüklenen yorum fotoğrafları.\n\n• İşlem güvenliği bilgileri: Oturum belirteçleri, KVKK onay tarihi ve kayıt tarihi.\n\n## 2. İşlenme amaçları\n\n• Kişiselleştirilmiş seyahat rotası ve çok dilli sesli rehber hizmeti sunmak.\n\n• Kullanıcı yorumlarını, puanlamalarını ve içerik güvenliği raporlarını yönetmek.\n\n• Yasal yükümlülükler ve bilgi güvenliği süreçlerini yürütmek.\n\n## 3. Aktarım ve saklama\n\n• Parolan okunabilir biçimde saklanmaz, Argon2 algoritmasıyla özetlenir.\n\n• Yorum fotoğrafları yalnızca sen yüklersen saklanır.\n\n• Yazdığın yorumlar, verdiğin puanlar ve eklediğin fotoğraflar uygulamayı kullanan herkese görünür. Yorumunu istediğin zaman silebilirsin.\n\n## 4. Konum ve yapay zekâ\n\n• Konumun yalnızca yakınındaki mekânları ve sesli rehberi önermek için anlık kullanılır. Geçmiş konumların kaydedilmez.\n\n• Gezi tercihlerin, AI asistana yazdıkların ve ses kaydın, yanıt üretmek için Google Gemini servisine gönderilir. Uygulama bunlara adını ve e-postanı eklemez, ses kaydını saklamaz.\n\n## 5. Hakların ve veri silme (KVKK Madde 11)\n\nHesabını Profil ekranından istediğin zaman kalıcı olarak silebilirsin. Hesabınla birlikte şunlar da silinir:\n\n• Bütün seyahat rotaların\n\n• Bütün yorumların ve bildirimlerin\n\n• Yüklediğin bütün yorum fotoğrafları\n\nYorum yazdığın mekânların puanları yeniden hesaplanır.'**
  String get kvkkBody;

  /// No description provided for @tabDiscover.
  ///
  /// In tr, this message translates to:
  /// **'Keşfet'**
  String get tabDiscover;

  /// No description provided for @tabMap.
  ///
  /// In tr, this message translates to:
  /// **'Harita & Ulaşım'**
  String get tabMap;

  /// No description provided for @tabAssistant.
  ///
  /// In tr, this message translates to:
  /// **'AI Asistan'**
  String get tabAssistant;

  /// No description provided for @tabProfile.
  ///
  /// In tr, this message translates to:
  /// **'Profil'**
  String get tabProfile;

  /// No description provided for @homeTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bugün nereye?'**
  String get homeTitle;

  /// No description provided for @searchHint.
  ///
  /// In tr, this message translates to:
  /// **'Mekân veya semt ara'**
  String get searchHint;

  /// No description provided for @clearSearch.
  ///
  /// In tr, this message translates to:
  /// **'Aramayı temizle'**
  String get clearSearch;

  /// No description provided for @categoryAll.
  ///
  /// In tr, this message translates to:
  /// **'Tümü'**
  String get categoryAll;

  /// No description provided for @categoryGastronomy.
  ///
  /// In tr, this message translates to:
  /// **'Yeme içme'**
  String get categoryGastronomy;

  /// No description provided for @categorySights.
  ///
  /// In tr, this message translates to:
  /// **'Gezi ve kültür'**
  String get categorySights;

  /// No description provided for @categoryCare.
  ///
  /// In tr, this message translates to:
  /// **'Kişisel bakım'**
  String get categoryCare;

  /// No description provided for @planWithAi.
  ///
  /// In tr, this message translates to:
  /// **'AI Planla'**
  String get planWithAi;

  /// No description provided for @emptyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Eşleşen mekân yok'**
  String get emptyTitle;

  /// No description provided for @emptyBody.
  ///
  /// In tr, this message translates to:
  /// **'Başka bir kelime dene veya filtreleri kaldır.'**
  String get emptyBody;

  /// No description provided for @clearFilters.
  ///
  /// In tr, this message translates to:
  /// **'Filtreleri kaldır'**
  String get clearFilters;

  /// No description provided for @loadError.
  ///
  /// In tr, this message translates to:
  /// **'Mekânlar yüklenemedi.'**
  String get loadError;

  /// No description provided for @retry.
  ///
  /// In tr, this message translates to:
  /// **'Yeniden dene'**
  String get retry;

  /// No description provided for @serverWaking.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu uyanıyor. İlk açılış bir dakika kadar sürebilir.'**
  String get serverWaking;

  /// No description provided for @openNow.
  ///
  /// In tr, this message translates to:
  /// **'Şu an açık'**
  String get openNow;

  /// No description provided for @closedNow.
  ///
  /// In tr, this message translates to:
  /// **'Şu an kapalı'**
  String get closedNow;

  /// No description provided for @hoursUnknown.
  ///
  /// In tr, this message translates to:
  /// **'Çalışma saati bilinmiyor'**
  String get hoursUnknown;

  /// No description provided for @closed.
  ///
  /// In tr, this message translates to:
  /// **'Kapalı'**
  String get closed;

  /// No description provided for @openAllDay.
  ///
  /// In tr, this message translates to:
  /// **'24 saat açık'**
  String get openAllDay;

  /// No description provided for @notRated.
  ///
  /// In tr, this message translates to:
  /// **'Henüz puan yok'**
  String get notRated;

  /// No description provided for @photoCredit.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf: {credit}'**
  String photoCredit(String credit);

  /// No description provided for @free.
  ///
  /// In tr, this message translates to:
  /// **'Ücretsiz'**
  String get free;

  /// No description provided for @openingHours.
  ///
  /// In tr, this message translates to:
  /// **'Çalışma saatleri'**
  String get openingHours;

  /// No description provided for @specials.
  ///
  /// In tr, this message translates to:
  /// **'Spesiyaller'**
  String get specials;

  /// No description provided for @gettingThere.
  ///
  /// In tr, this message translates to:
  /// **'Ulaşım'**
  String get gettingThere;

  /// No description provided for @noTransit.
  ///
  /// In tr, this message translates to:
  /// **'Yakında kayıtlı durak yok.'**
  String get noTransit;

  /// No description provided for @bus.
  ///
  /// In tr, this message translates to:
  /// **'Otobüs'**
  String get bus;

  /// No description provided for @metro.
  ///
  /// In tr, this message translates to:
  /// **'Metro'**
  String get metro;

  /// No description provided for @train.
  ///
  /// In tr, this message translates to:
  /// **'Tren'**
  String get train;

  /// No description provided for @audioGuide.
  ///
  /// In tr, this message translates to:
  /// **'Sesli rehber'**
  String get audioGuide;

  /// No description provided for @audioPreparing.
  ///
  /// In tr, this message translates to:
  /// **'Anlatım hazırlanıyor. İlk seferde biraz sürebilir.'**
  String get audioPreparing;

  /// No description provided for @audioSample.
  ///
  /// In tr, this message translates to:
  /// **'Önizleme: anlatım kaydı henüz eklenmedi.'**
  String get audioSample;

  /// No description provided for @play.
  ///
  /// In tr, this message translates to:
  /// **'Oynat'**
  String get play;

  /// No description provided for @pause.
  ///
  /// In tr, this message translates to:
  /// **'Duraklat'**
  String get pause;

  /// No description provided for @placeNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Bu mekân bulunamadı.'**
  String get placeNotFound;

  /// No description provided for @language.
  ///
  /// In tr, this message translates to:
  /// **'Dil'**
  String get language;

  /// No description provided for @savedRoutes.
  ///
  /// In tr, this message translates to:
  /// **'Kayıtlı rotalar'**
  String get savedRoutes;

  /// No description provided for @guestName.
  ///
  /// In tr, this message translates to:
  /// **'Misafir'**
  String get guestName;

  /// No description provided for @guestBody.
  ///
  /// In tr, this message translates to:
  /// **'Rota kaydetmek için giriş yap veya hesap oluştur.'**
  String get guestBody;

  /// No description provided for @logout.
  ///
  /// In tr, this message translates to:
  /// **'Çıkış yap'**
  String get logout;

  /// No description provided for @deleteAccount.
  ///
  /// In tr, this message translates to:
  /// **'Hesabı sil'**
  String get deleteAccount;

  /// No description provided for @deleteTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hesabın silinsin mi?'**
  String get deleteTitle;

  /// No description provided for @deleteBody.
  ///
  /// In tr, this message translates to:
  /// **'Bilgilerin ve kayıtlı rotaların kalıcı olarak silinir. Bu işlem geri alınamaz.'**
  String get deleteBody;

  /// No description provided for @cancel.
  ///
  /// In tr, this message translates to:
  /// **'Vazgeç'**
  String get cancel;

  /// No description provided for @ratingLabel.
  ///
  /// In tr, this message translates to:
  /// **'{rating} puan, {count} yorum'**
  String ratingLabel(String rating, int count);

  /// No description provided for @priceLevelLabel.
  ///
  /// In tr, this message translates to:
  /// **'Fiyat seviyesi 3 üzerinden {level}'**
  String priceLevelLabel(int level);

  /// No description provided for @walkMinutes.
  ///
  /// In tr, this message translates to:
  /// **'{minutes} dk yürüyüş'**
  String walkMinutes(int minutes);

  /// No description provided for @placeCount.
  ///
  /// In tr, this message translates to:
  /// **'{count} mekân'**
  String placeCount(int count);

  /// No description provided for @routeSummary.
  ///
  /// In tr, this message translates to:
  /// **'{days} gün, {stops} durak'**
  String routeSummary(int days, int stops);

  /// No description provided for @mapLabel.
  ///
  /// In tr, this message translates to:
  /// **'{count} mekânlı harita. Aynı mekânlar aşağıda listelenir.'**
  String mapLabel(int count);

  /// No description provided for @showLocation.
  ///
  /// In tr, this message translates to:
  /// **'Konumumu göster'**
  String get showLocation;

  /// No description provided for @hideLocation.
  ///
  /// In tr, this message translates to:
  /// **'Konumu kapat'**
  String get hideLocation;

  /// No description provided for @locationDenied.
  ///
  /// In tr, this message translates to:
  /// **'Konum izni verilmedi. Haritayı konumsuz kullanabilirsin.'**
  String get locationDenied;

  /// No description provided for @locationDeniedForever.
  ///
  /// In tr, this message translates to:
  /// **'Konum izni kapalı. Uygulama ayarlarından açabilirsin.'**
  String get locationDeniedForever;

  /// No description provided for @locationServiceOff.
  ///
  /// In tr, this message translates to:
  /// **'Cihazın konum servisi kapalı.'**
  String get locationServiceOff;

  /// No description provided for @openSettings.
  ///
  /// In tr, this message translates to:
  /// **'Ayarları aç'**
  String get openSettings;

  /// No description provided for @nearbyGuide.
  ///
  /// In tr, this message translates to:
  /// **'Yakındaki sesli rehber'**
  String get nearbyGuide;

  /// No description provided for @nearbyGuideBody.
  ///
  /// In tr, this message translates to:
  /// **'Tarihi ve kültürel yerlere yaklaşınca haber verir, varsa anlatımı başlatır.'**
  String get nearbyGuideBody;

  /// No description provided for @nearbyTitle.
  ///
  /// In tr, this message translates to:
  /// **'{place} yakınındasın'**
  String nearbyTitle(String place);

  /// No description provided for @nearbyBody.
  ///
  /// In tr, this message translates to:
  /// **'Rehberi açmak için dokun.'**
  String get nearbyBody;

  /// No description provided for @nearbyRunning.
  ///
  /// In tr, this message translates to:
  /// **'Konumun yalnızca yakındaki yerleri bulmak için kullanılıyor, kaydedilmiyor.'**
  String get nearbyRunning;

  /// No description provided for @nearbyRunningChannel.
  ///
  /// In tr, this message translates to:
  /// **'Konum kullanımı'**
  String get nearbyRunningChannel;

  /// No description provided for @showOnMap.
  ///
  /// In tr, this message translates to:
  /// **'Haritada göster'**
  String get showOnMap;

  /// No description provided for @placeDetails.
  ///
  /// In tr, this message translates to:
  /// **'Mekân bilgileri'**
  String get placeDetails;

  /// No description provided for @closeSelection.
  ///
  /// In tr, this message translates to:
  /// **'Seçimi kapat'**
  String get closeSelection;

  /// No description provided for @connectionNote.
  ///
  /// In tr, this message translates to:
  /// **'Çizgiler bağlantıyı gösterir, gerçek güzergâhı değil. Kesikli çizgi yürüyüş, düz çizgi aktarmadır.'**
  String get connectionNote;

  /// No description provided for @transferTo.
  ///
  /// In tr, this message translates to:
  /// **'{line} hattına aktarma'**
  String transferTo(String line);

  /// No description provided for @offlinePacks.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışı paketler'**
  String get offlinePacks;

  /// No description provided for @offlineBody.
  ///
  /// In tr, this message translates to:
  /// **'Rotanın mekânlarını, haritasını ve varsa sesli rehberini indir, internet olmadan kullan.'**
  String get offlineBody;

  /// No description provided for @offlineEmpty.
  ///
  /// In tr, this message translates to:
  /// **'İndirilecek kayıtlı rota yok.'**
  String get offlineEmpty;

  /// No description provided for @offlineUnsupported.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışı paketler yalnızca telefon uygulamasında kullanılabilir.'**
  String get offlineUnsupported;

  /// No description provided for @download.
  ///
  /// In tr, this message translates to:
  /// **'İndir'**
  String get download;

  /// No description provided for @downloading.
  ///
  /// In tr, this message translates to:
  /// **'İndiriliyor, %{percent}'**
  String downloading(int percent);

  /// No description provided for @downloaded.
  ///
  /// In tr, this message translates to:
  /// **'İndirildi, {size}'**
  String downloaded(String size);

  /// No description provided for @downloadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Paket indirilemedi. Bağlantını ve boş alanı kontrol edip yeniden dene.'**
  String get downloadFailed;

  /// No description provided for @openPack.
  ///
  /// In tr, this message translates to:
  /// **'Haritada aç'**
  String get openPack;

  /// No description provided for @deletePack.
  ///
  /// In tr, this message translates to:
  /// **'Paketi sil'**
  String get deletePack;

  /// No description provided for @deletePackBody.
  ///
  /// In tr, this message translates to:
  /// **'{route} cihazından silinir. Bağlantın varken yeniden indirebilirsin.'**
  String deletePackBody(String route);

  /// No description provided for @closeRoute.
  ///
  /// In tr, this message translates to:
  /// **'Rotayı kapat'**
  String get closeRoute;

  /// No description provided for @audioFailed.
  ///
  /// In tr, this message translates to:
  /// **'Anlatım çalınamadı. Bağlantını kontrol edip yeniden dene.'**
  String get audioFailed;

  /// No description provided for @errorSession.
  ///
  /// In tr, this message translates to:
  /// **'Oturumunun süresi doldu. Çıkış yapıp yeniden giriş yap.'**
  String get errorSession;

  /// No description provided for @errorTooMany.
  ///
  /// In tr, this message translates to:
  /// **'Kısa sürede çok fazla istek gönderdin. Bir dakika sonra yeniden dene.'**
  String get errorTooMany;

  /// No description provided for @errorAiUnavailable.
  ///
  /// In tr, this message translates to:
  /// **'Yapay zekâ servisi şu an yanıt vermiyor. Biraz sonra yeniden dene.'**
  String get errorAiUnavailable;

  /// No description provided for @aiSignInBody.
  ///
  /// In tr, this message translates to:
  /// **'Yapay zekâ özellikleri için giriş yap veya hesap oluştur.'**
  String get aiSignInBody;

  /// No description provided for @assistantModeChat.
  ///
  /// In tr, this message translates to:
  /// **'Soru sor'**
  String get assistantModeChat;

  /// No description provided for @assistantModeTranslate.
  ///
  /// In tr, this message translates to:
  /// **'Çeviri'**
  String get assistantModeTranslate;

  /// No description provided for @assistantEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Şehirle ilgili sorunu yaz veya mikrofona söyle.'**
  String get assistantEmpty;

  /// No description provided for @translateEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Çevrilecek metni yaz veya mikrofona söyle.'**
  String get translateEmpty;

  /// No description provided for @assistantHint.
  ///
  /// In tr, this message translates to:
  /// **'Sorunu yaz'**
  String get assistantHint;

  /// No description provided for @translateHint.
  ///
  /// In tr, this message translates to:
  /// **'Metni yaz'**
  String get translateHint;

  /// No description provided for @translateFrom.
  ///
  /// In tr, this message translates to:
  /// **'Çevrilen dil'**
  String get translateFrom;

  /// No description provided for @translateTo.
  ///
  /// In tr, this message translates to:
  /// **'Hedef dil'**
  String get translateTo;

  /// No description provided for @swapLanguages.
  ///
  /// In tr, this message translates to:
  /// **'Dillerin yerini değiştir'**
  String get swapLanguages;

  /// No description provided for @send.
  ///
  /// In tr, this message translates to:
  /// **'Gönder'**
  String get send;

  /// No description provided for @recordVoice.
  ///
  /// In tr, this message translates to:
  /// **'Sesle sor'**
  String get recordVoice;

  /// No description provided for @cancelRecording.
  ///
  /// In tr, this message translates to:
  /// **'Kaydı sil'**
  String get cancelRecording;

  /// No description provided for @finishRecording.
  ///
  /// In tr, this message translates to:
  /// **'Kaydı bitir ve gönder'**
  String get finishRecording;

  /// No description provided for @recording.
  ///
  /// In tr, this message translates to:
  /// **'Dinleniyor, {time}'**
  String recording(String time);

  /// No description provided for @transcribing.
  ///
  /// In tr, this message translates to:
  /// **'Sesin yazıya çevriliyor'**
  String get transcribing;

  /// No description provided for @assistantTyping.
  ///
  /// In tr, this message translates to:
  /// **'Yanıt hazırlanıyor'**
  String get assistantTyping;

  /// No description provided for @translating.
  ///
  /// In tr, this message translates to:
  /// **'Çevriliyor'**
  String get translating;

  /// No description provided for @listen.
  ///
  /// In tr, this message translates to:
  /// **'Dinle'**
  String get listen;

  /// No description provided for @stopListening.
  ///
  /// In tr, this message translates to:
  /// **'Durdur'**
  String get stopListening;

  /// No description provided for @youSaid.
  ///
  /// In tr, this message translates to:
  /// **'Sen'**
  String get youSaid;

  /// No description provided for @assistantSaid.
  ///
  /// In tr, this message translates to:
  /// **'Asistan'**
  String get assistantSaid;

  /// No description provided for @microphoneDenied.
  ///
  /// In tr, this message translates to:
  /// **'Mikrofon açılamadı. Uygulama ayarlarından mikrofon iznini denetle.'**
  String get microphoneDenied;

  /// No description provided for @nothingHeard.
  ///
  /// In tr, this message translates to:
  /// **'Konuşma algılanmadı. Mikrofona yaklaşıp yeniden dene.'**
  String get nothingHeard;

  /// No description provided for @noVoice.
  ///
  /// In tr, this message translates to:
  /// **'Bu yanıt seslendirilemedi. Cihazında bu dilin sesi yüklü olmayabilir.'**
  String get noVoice;

  /// No description provided for @sampleData.
  ///
  /// In tr, this message translates to:
  /// **'Örnek veri: sunucuya bağlı değil.'**
  String get sampleData;

  /// No description provided for @planStep.
  ///
  /// In tr, this message translates to:
  /// **'Adım {step} / {total}'**
  String planStep(int step, int total);

  /// No description provided for @planCityTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hangi şehir?'**
  String get planCityTitle;

  /// No description provided for @planStartTitle.
  ///
  /// In tr, this message translates to:
  /// **'Hangi gün başlıyorsun?'**
  String get planStartTitle;

  /// No description provided for @planDaysTitle.
  ///
  /// In tr, this message translates to:
  /// **'Kaç gün kalacaksın?'**
  String get planDaysTitle;

  /// No description provided for @planDaysValue.
  ///
  /// In tr, this message translates to:
  /// **'{count} gün'**
  String planDaysValue(int count);

  /// No description provided for @fewerDays.
  ///
  /// In tr, this message translates to:
  /// **'Bir gün azalt'**
  String get fewerDays;

  /// No description provided for @moreDays.
  ///
  /// In tr, this message translates to:
  /// **'Bir gün artır'**
  String get moreDays;

  /// No description provided for @planBudgetTitle.
  ///
  /// In tr, this message translates to:
  /// **'Bütçen nasıl?'**
  String get planBudgetTitle;

  /// No description provided for @budgetLow.
  ///
  /// In tr, this message translates to:
  /// **'Ekonomik'**
  String get budgetLow;

  /// No description provided for @budgetMedium.
  ///
  /// In tr, this message translates to:
  /// **'Orta'**
  String get budgetMedium;

  /// No description provided for @budgetHigh.
  ///
  /// In tr, this message translates to:
  /// **'Yüksek'**
  String get budgetHigh;

  /// No description provided for @planInterestsTitle.
  ///
  /// In tr, this message translates to:
  /// **'Nelerle ilgileniyorsun?'**
  String get planInterestsTitle;

  /// No description provided for @planInterestsBody.
  ///
  /// In tr, this message translates to:
  /// **'Birden çok seçebilirsin. Seçmezsen genel bir gezi planlanır.'**
  String get planInterestsBody;

  /// No description provided for @interestFood.
  ///
  /// In tr, this message translates to:
  /// **'Yerel lezzetler'**
  String get interestFood;

  /// No description provided for @interestHistory.
  ///
  /// In tr, this message translates to:
  /// **'Tarih'**
  String get interestHistory;

  /// No description provided for @interestMuseums.
  ///
  /// In tr, this message translates to:
  /// **'Müzeler'**
  String get interestMuseums;

  /// No description provided for @interestNature.
  ///
  /// In tr, this message translates to:
  /// **'Doğa'**
  String get interestNature;

  /// No description provided for @interestArt.
  ///
  /// In tr, this message translates to:
  /// **'Sanat'**
  String get interestArt;

  /// No description provided for @interestShopping.
  ///
  /// In tr, this message translates to:
  /// **'Alışveriş'**
  String get interestShopping;

  /// No description provided for @interestCare.
  ///
  /// In tr, this message translates to:
  /// **'Kişisel bakım'**
  String get interestCare;

  /// No description provided for @back.
  ///
  /// In tr, this message translates to:
  /// **'Geri'**
  String get back;

  /// No description provided for @createPlan.
  ///
  /// In tr, this message translates to:
  /// **'Rotayı oluştur'**
  String get createPlan;

  /// No description provided for @planLoading.
  ///
  /// In tr, this message translates to:
  /// **'Rotan hazırlanıyor. Bu yarım dakika sürebilir.'**
  String get planLoading;

  /// No description provided for @routeTitle.
  ///
  /// In tr, this message translates to:
  /// **'Günlük program'**
  String get routeTitle;

  /// No description provided for @dayTitle.
  ///
  /// In tr, this message translates to:
  /// **'{number}. gün'**
  String dayTitle(int number);

  /// No description provided for @durationMinutes.
  ///
  /// In tr, this message translates to:
  /// **'{minutes} dk'**
  String durationMinutes(int minutes);

  /// No description provided for @routeNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Bu rota bulunamadı.'**
  String get routeNotFound;

  /// No description provided for @routeNoPlan.
  ///
  /// In tr, this message translates to:
  /// **'Bu rotanın günlük programı yok.'**
  String get routeNoPlan;

  /// No description provided for @routesLoadError.
  ///
  /// In tr, this message translates to:
  /// **'Rotaların yüklenemedi.'**
  String get routesLoadError;

  /// No description provided for @routesEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz rotan yok. AI Planla ile ilk rotanı oluştur.'**
  String get routesEmpty;

  /// No description provided for @saveOffline.
  ///
  /// In tr, this message translates to:
  /// **'Çevrimdışı kaydet'**
  String get saveOffline;

  /// No description provided for @viewPlan.
  ///
  /// In tr, this message translates to:
  /// **'Programı gör'**
  String get viewPlan;

  /// No description provided for @errorForbidden.
  ///
  /// In tr, this message translates to:
  /// **'Bu işlem için yetkin yok.'**
  String get errorForbidden;

  /// No description provided for @errorNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Kayıt bulunamadı, silinmiş olabilir.'**
  String get errorNotFound;

  /// No description provided for @errorRejected.
  ///
  /// In tr, this message translates to:
  /// **'Sunucu bilgileri kabul etmedi. Alanları kontrol edip yeniden dene.'**
  String get errorRejected;

  /// No description provided for @errorRequired.
  ///
  /// In tr, this message translates to:
  /// **'Bu alanı doldur.'**
  String get errorRequired;

  /// No description provided for @errorNumber.
  ///
  /// In tr, this message translates to:
  /// **'Geçerli bir numara yaz.'**
  String get errorNumber;

  /// No description provided for @errorPrice.
  ///
  /// In tr, this message translates to:
  /// **'Fiyatı 120 veya 120,50 gibi yaz.'**
  String get errorPrice;

  /// No description provided for @errorCoordinate.
  ///
  /// In tr, this message translates to:
  /// **'-{limit} ile {limit} arasında bir sayı yaz.'**
  String errorCoordinate(int limit);

  /// No description provided for @edit.
  ///
  /// In tr, this message translates to:
  /// **'Düzenle'**
  String get edit;

  /// No description provided for @delete.
  ///
  /// In tr, this message translates to:
  /// **'Sil'**
  String get delete;

  /// No description provided for @saved.
  ///
  /// In tr, this message translates to:
  /// **'Kaydedildi.'**
  String get saved;

  /// No description provided for @reviews.
  ///
  /// In tr, this message translates to:
  /// **'Yorumlar'**
  String get reviews;

  /// No description provided for @reviewsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz yorum yok.'**
  String get reviewsEmpty;

  /// No description provided for @reviewsLoadError.
  ///
  /// In tr, this message translates to:
  /// **'Yorumlar yüklenemedi.'**
  String get reviewsLoadError;

  /// No description provided for @moreReviews.
  ///
  /// In tr, this message translates to:
  /// **'Daha fazla yorum'**
  String get moreReviews;

  /// No description provided for @loadingMore.
  ///
  /// In tr, this message translates to:
  /// **'Yükleniyor'**
  String get loadingMore;

  /// No description provided for @signInToReview.
  ///
  /// In tr, this message translates to:
  /// **'Yorum yazmak için giriş yap'**
  String get signInToReview;

  /// No description provided for @writeReview.
  ///
  /// In tr, this message translates to:
  /// **'Yorum yaz'**
  String get writeReview;

  /// No description provided for @editReview.
  ///
  /// In tr, this message translates to:
  /// **'Yorumunu düzenle'**
  String get editReview;

  /// No description provided for @yourReview.
  ///
  /// In tr, this message translates to:
  /// **'Senin yorumun'**
  String get yourReview;

  /// No description provided for @visitor.
  ///
  /// In tr, this message translates to:
  /// **'Ziyaretçi'**
  String get visitor;

  /// No description provided for @starsLabel.
  ///
  /// In tr, this message translates to:
  /// **'5 üzerinden {count} yıldız'**
  String starsLabel(int count);

  /// No description provided for @reviewText.
  ///
  /// In tr, this message translates to:
  /// **'Yorumun (isteğe bağlı)'**
  String get reviewText;

  /// No description provided for @chooseRating.
  ///
  /// In tr, this message translates to:
  /// **'Önce puan ver'**
  String get chooseRating;

  /// No description provided for @publishReview.
  ///
  /// In tr, this message translates to:
  /// **'Yorumu yayınla'**
  String get publishReview;

  /// No description provided for @reviewExists.
  ///
  /// In tr, this message translates to:
  /// **'Bu mekâna daha önce yorum yazmışsın. Listede bulup düzenleyebilirsin; görünmüyorsa yönetici gizlemiş olabilir.'**
  String get reviewExists;

  /// No description provided for @deleteReviewTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yorumun silinsin mi?'**
  String get deleteReviewTitle;

  /// No description provided for @deleteReviewBody.
  ///
  /// In tr, this message translates to:
  /// **'Puanın ve fotoğrafın da silinir. Bu işlem geri alınamaz.'**
  String get deleteReviewBody;

  /// No description provided for @addPhoto.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf ekle'**
  String get addPhoto;

  /// No description provided for @changePhoto.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğrafı değiştir'**
  String get changePhoto;

  /// No description provided for @removePhoto.
  ///
  /// In tr, this message translates to:
  /// **'Seçimi kaldır'**
  String get removePhoto;

  /// No description provided for @reviewPhoto.
  ///
  /// In tr, this message translates to:
  /// **'Yorum fotoğrafı'**
  String get reviewPhoto;

  /// No description provided for @photoLoadError.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf yüklenemedi.'**
  String get photoLoadError;

  /// No description provided for @photoUnsupported.
  ///
  /// In tr, this message translates to:
  /// **'Yalnızca JPG veya PNG fotoğraf ekleyebilirsin.'**
  String get photoUnsupported;

  /// No description provided for @photoTooLarge.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf 5 MB\'tan büyük olamaz.'**
  String get photoTooLarge;

  /// No description provided for @photoPickFailed.
  ///
  /// In tr, this message translates to:
  /// **'Fotoğraf açılamadı. Başka bir fotoğraf dene.'**
  String get photoPickFailed;

  /// No description provided for @photoUploadFailed.
  ///
  /// In tr, this message translates to:
  /// **'Yorumun kaydedildi ama fotoğraf yüklenemedi. Yeniden deneyebilirsin.'**
  String get photoUploadFailed;

  /// No description provided for @report.
  ///
  /// In tr, this message translates to:
  /// **'Bildir'**
  String get report;

  /// No description provided for @reportTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yorumu bildir'**
  String get reportTitle;

  /// No description provided for @reportInsult.
  ///
  /// In tr, this message translates to:
  /// **'Hakaret veya nefret söylemi'**
  String get reportInsult;

  /// No description provided for @reportSpam.
  ///
  /// In tr, this message translates to:
  /// **'Reklam veya spam'**
  String get reportSpam;

  /// No description provided for @reportPhoto.
  ///
  /// In tr, this message translates to:
  /// **'Uygunsuz fotoğraf'**
  String get reportPhoto;

  /// No description provided for @reportFalse.
  ///
  /// In tr, this message translates to:
  /// **'Yanıltıcı bilgi'**
  String get reportFalse;

  /// No description provided for @reportOther.
  ///
  /// In tr, this message translates to:
  /// **'Başka bir neden'**
  String get reportOther;

  /// No description provided for @reportDetails.
  ///
  /// In tr, this message translates to:
  /// **'Açıklama (isteğe bağlı)'**
  String get reportDetails;

  /// No description provided for @reportSend.
  ///
  /// In tr, this message translates to:
  /// **'Bildirimi gönder'**
  String get reportSend;

  /// No description provided for @reportSent.
  ///
  /// In tr, this message translates to:
  /// **'Bildirimin yöneticiye iletildi.'**
  String get reportSent;

  /// No description provided for @reportExists.
  ///
  /// In tr, this message translates to:
  /// **'Bu yorumu daha önce bildirmişsin.'**
  String get reportExists;

  /// No description provided for @businessReply.
  ///
  /// In tr, this message translates to:
  /// **'İşletmenin yanıtı'**
  String get businessReply;

  /// No description provided for @reply.
  ///
  /// In tr, this message translates to:
  /// **'Yanıtla'**
  String get reply;

  /// No description provided for @editReply.
  ///
  /// In tr, this message translates to:
  /// **'Yanıtı düzenle'**
  String get editReply;

  /// No description provided for @replyTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yoruma yanıt'**
  String get replyTitle;

  /// No description provided for @replyText.
  ///
  /// In tr, this message translates to:
  /// **'Yanıtın'**
  String get replyText;

  /// No description provided for @publishReply.
  ///
  /// In tr, this message translates to:
  /// **'Yanıtı yayınla'**
  String get publishReply;

  /// No description provided for @businessTitle.
  ///
  /// In tr, this message translates to:
  /// **'İşletmem'**
  String get businessTitle;

  /// No description provided for @businessBody.
  ///
  /// In tr, this message translates to:
  /// **'Düzenlemek için kendi mekânını seç. Mekânın hesabına bağlı değilse yöneticiye hesap numaranı ilet: {id}'**
  String businessBody(String id);

  /// No description provided for @notYourPlace.
  ///
  /// In tr, this message translates to:
  /// **'Bu mekân senin hesabına bağlı değil.'**
  String get notYourPlace;

  /// No description provided for @opensAt.
  ///
  /// In tr, this message translates to:
  /// **'Açılış saati'**
  String get opensAt;

  /// No description provided for @closesAt.
  ///
  /// In tr, this message translates to:
  /// **'Kapanış saati'**
  String get closesAt;

  /// No description provided for @saveHours.
  ///
  /// In tr, this message translates to:
  /// **'Saatleri kaydet'**
  String get saveHours;

  /// No description provided for @copyMondayHours.
  ///
  /// In tr, this message translates to:
  /// **'Pazartesi saatlerini her güne uygula'**
  String get copyMondayHours;

  /// No description provided for @editHours.
  ///
  /// In tr, this message translates to:
  /// **'Çalışma saatlerini ve spesiyalleri düzenle'**
  String get editHours;

  /// No description provided for @specialsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Henüz spesiyal yok.'**
  String get specialsEmpty;

  /// No description provided for @specialName.
  ///
  /// In tr, this message translates to:
  /// **'Spesiyalin adı'**
  String get specialName;

  /// No description provided for @specialPrice.
  ///
  /// In tr, this message translates to:
  /// **'Fiyat, ₺ (isteğe bağlı)'**
  String get specialPrice;

  /// No description provided for @descriptionOptional.
  ///
  /// In tr, this message translates to:
  /// **'Açıklama (isteğe bağlı)'**
  String get descriptionOptional;

  /// No description provided for @addSpecial.
  ///
  /// In tr, this message translates to:
  /// **'Spesiyal ekle'**
  String get addSpecial;

  /// No description provided for @removeSpecial.
  ///
  /// In tr, this message translates to:
  /// **'Spesiyali çıkar'**
  String get removeSpecial;

  /// No description provided for @saveSpecials.
  ///
  /// In tr, this message translates to:
  /// **'Spesiyalleri kaydet'**
  String get saveSpecials;

  /// No description provided for @adminTitle.
  ///
  /// In tr, this message translates to:
  /// **'Yönetici paneli'**
  String get adminTitle;

  /// No description provided for @adminReports.
  ///
  /// In tr, this message translates to:
  /// **'Raporlar'**
  String get adminReports;

  /// No description provided for @adminPlaces.
  ///
  /// In tr, this message translates to:
  /// **'Mekânlar'**
  String get adminPlaces;

  /// No description provided for @reportsEmpty.
  ///
  /// In tr, this message translates to:
  /// **'Bildirilen yorum yok.'**
  String get reportsEmpty;

  /// No description provided for @reportsLoadError.
  ///
  /// In tr, this message translates to:
  /// **'Raporlar yüklenemedi.'**
  String get reportsLoadError;

  /// No description provided for @reviewNumber.
  ///
  /// In tr, this message translates to:
  /// **'Yorum {id}'**
  String reviewNumber(String id);

  /// No description provided for @reportPending.
  ///
  /// In tr, this message translates to:
  /// **'Bekliyor'**
  String get reportPending;

  /// No description provided for @reportReviewed.
  ///
  /// In tr, this message translates to:
  /// **'İncelendi'**
  String get reportReviewed;

  /// No description provided for @reviewVisible.
  ///
  /// In tr, this message translates to:
  /// **'yayında'**
  String get reviewVisible;

  /// No description provided for @reviewHidden.
  ///
  /// In tr, this message translates to:
  /// **'gizli'**
  String get reviewHidden;

  /// No description provided for @showReview.
  ///
  /// In tr, this message translates to:
  /// **'Yorumu göster'**
  String get showReview;

  /// No description provided for @hideReview.
  ///
  /// In tr, this message translates to:
  /// **'Gizle'**
  String get hideReview;

  /// No description provided for @keepReview.
  ///
  /// In tr, this message translates to:
  /// **'Yayında tut'**
  String get keepReview;

  /// No description provided for @publishAgain.
  ///
  /// In tr, this message translates to:
  /// **'Yayınla'**
  String get publishAgain;

  /// No description provided for @reviewNotFound.
  ///
  /// In tr, this message translates to:
  /// **'Yorum yayındakiler arasında bulunamadı, daha önce gizlenmiş olabilir.'**
  String get reviewNotFound;

  /// No description provided for @addPlace.
  ///
  /// In tr, this message translates to:
  /// **'Mekân ekle'**
  String get addPlace;

  /// No description provided for @editPlace.
  ///
  /// In tr, this message translates to:
  /// **'Mekânı düzenle'**
  String get editPlace;

  /// No description provided for @placeName.
  ///
  /// In tr, this message translates to:
  /// **'Mekân adı'**
  String get placeName;

  /// No description provided for @placeCategory.
  ///
  /// In tr, this message translates to:
  /// **'Kategori'**
  String get placeCategory;

  /// No description provided for @placeAddress.
  ///
  /// In tr, this message translates to:
  /// **'Adres (isteğe bağlı)'**
  String get placeAddress;

  /// No description provided for @placeCover.
  ///
  /// In tr, this message translates to:
  /// **'Kapak fotoğrafı adresi (isteğe bağlı)'**
  String get placeCover;

  /// No description provided for @placeOwner.
  ///
  /// In tr, this message translates to:
  /// **'İşletme sahibinin hesap numarası'**
  String get placeOwner;

  /// No description provided for @placeOwnerHelp.
  ///
  /// In tr, this message translates to:
  /// **'İşletme sahibi numarasını İşletmem ekranında görür. Boş bırakırsan mevcut sahip değişmez.'**
  String get placeOwnerHelp;

  /// No description provided for @planPriceLevel.
  ///
  /// In tr, this message translates to:
  /// **'Fiyat seviyesi'**
  String get planPriceLevel;

  /// No description provided for @latitude.
  ///
  /// In tr, this message translates to:
  /// **'Enlem'**
  String get latitude;

  /// No description provided for @longitude.
  ///
  /// In tr, this message translates to:
  /// **'Boylam'**
  String get longitude;

  /// No description provided for @savePlace.
  ///
  /// In tr, this message translates to:
  /// **'Mekânı kaydet'**
  String get savePlace;

  /// No description provided for @deletePlace.
  ///
  /// In tr, this message translates to:
  /// **'Mekânı sil'**
  String get deletePlace;

  /// No description provided for @deletePlaceBody.
  ///
  /// In tr, this message translates to:
  /// **'{name}; saatleri, spesiyalleri, ulaşım hatları ve bütün yorumlarıyla birlikte kalıcı olarak silinir.'**
  String deletePlaceBody(String name);

  /// No description provided for @transitLines.
  ///
  /// In tr, this message translates to:
  /// **'Ulaşım hatları'**
  String get transitLines;

  /// No description provided for @addLine.
  ///
  /// In tr, this message translates to:
  /// **'Hat ekle'**
  String get addLine;

  /// No description provided for @editLine.
  ///
  /// In tr, this message translates to:
  /// **'Hattı düzenle'**
  String get editLine;

  /// No description provided for @deleteLine.
  ///
  /// In tr, this message translates to:
  /// **'{code} hattını sil'**
  String deleteLine(String code);

  /// No description provided for @deleteLineBody.
  ///
  /// In tr, this message translates to:
  /// **'Hat bu mekândan kalıcı olarak silinir.'**
  String get deleteLineBody;

  /// No description provided for @lineCode.
  ///
  /// In tr, this message translates to:
  /// **'Hat kodu'**
  String get lineCode;

  /// No description provided for @lineStop.
  ///
  /// In tr, this message translates to:
  /// **'Durak adı'**
  String get lineStop;

  /// No description provided for @lineTransfer.
  ///
  /// In tr, this message translates to:
  /// **'Aktarma bilgisi (isteğe bağlı)'**
  String get lineTransfer;

  /// No description provided for @saveLine.
  ///
  /// In tr, this message translates to:
  /// **'Hattı kaydet'**
  String get saveLine;
}

class _AppLocalizationsDelegate extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) => <String>['en', 'tr'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'en':
      return AppLocalizationsEn();
    case 'tr':
      return AppLocalizationsTr();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
