// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Turkish (`tr`).
class AppLocalizationsTr extends AppLocalizations {
  AppLocalizationsTr([String locale = 'tr']) : super(locale);

  @override
  String get chooseLanguageTitle => 'Dilini seç';

  @override
  String get chooseLanguageBody => 'Bunu daha sonra profilinden değiştirebilirsin.';

  @override
  String get continueAction => 'Devam et';

  @override
  String get loginTitle => 'Giriş yap';

  @override
  String get loginBody => 'Kayıtlı rotaların ve tercihlerin hesabında durur.';

  @override
  String get registerTitle => 'Hesap oluştur';

  @override
  String get name => 'Ad soyad';

  @override
  String get email => 'E-posta';

  @override
  String get password => 'Parola';

  @override
  String get passwordHelp => 'En az 8 karakter';

  @override
  String get showPassword => 'Parolayı göster';

  @override
  String get hidePassword => 'Parolayı gizle';

  @override
  String get noAccount => 'Hesabın yok mu? Kayıt ol';

  @override
  String get haveAccount => 'Hesabın var mı? Giriş yap';

  @override
  String get continueAsGuest => 'Misafir olarak gez';

  @override
  String get errorName => 'Adını ve soyadını yaz.';

  @override
  String get errorEmail => 'Geçerli bir e-posta yaz, örneğin ad@ornek.com.';

  @override
  String get errorPassword => 'Parola en az 8 karakter olmalı.';

  @override
  String get errorKvkk => 'Kayıt olmak için aydınlatma metnini onayla.';

  @override
  String get errorEmailTaken => 'Bu e-postayla bir hesap var. Giriş yapmayı dene.';

  @override
  String get errorCredentials => 'E-posta veya parola hatalı.';

  @override
  String get errorGeneric => 'İşlem tamamlanamadı. Bağlantını kontrol edip yeniden dene.';

  @override
  String get kvkkConsent => 'KVKK Aydınlatma Metni\'ni okudum, onaylıyorum.';

  @override
  String get kvkkRead => 'Metni oku';

  @override
  String get kvkkTitle => 'KVKK Aydınlatma Metni';

  @override
  String get kvkkDraft => 'Taslak. Kesin metin yayımlanmadan önce eklenecek.';

  @override
  String get kvkkBody =>
      'Hesabını oluşturmak için adını, e-postanı ve dil tercihini işleriz. Parolan okunabilir biçimde saklanmaz.\n\nKonumun yalnızca yakınındaki mekânları ve sesli rehberi önermek için anlık kullanılır. Geçmiş konumların kaydedilmez.\n\nAI asistana yazdıkların ve ses kaydın, yanıt üretmek için Google Gemini servisine gönderilir. Uygulama ses kaydını saklamaz.\n\nHesabını Profil ekranından istediğin zaman silebilirsin.';

  @override
  String get tabDiscover => 'Keşfet';

  @override
  String get tabMap => 'Harita & Ulaşım';

  @override
  String get tabAssistant => 'AI Asistan';

  @override
  String get tabProfile => 'Profil';

  @override
  String get homeTitle => 'Bugün nereye?';

  @override
  String get searchHint => 'Mekân veya semt ara';

  @override
  String get clearSearch => 'Aramayı temizle';

  @override
  String get categoryAll => 'Tümü';

  @override
  String get categoryGastronomy => 'Yeme içme';

  @override
  String get categorySights => 'Gezi ve kültür';

  @override
  String get categoryCare => 'Kişisel bakım';

  @override
  String get planWithAi => 'AI Planla';

  @override
  String get emptyTitle => 'Eşleşen mekân yok';

  @override
  String get emptyBody => 'Başka bir kelime dene veya filtreleri kaldır.';

  @override
  String get clearFilters => 'Filtreleri kaldır';

  @override
  String get loadError => 'Mekânlar yüklenemedi.';

  @override
  String get retry => 'Yeniden dene';

  @override
  String get openNow => 'Şu an açık';

  @override
  String get closedNow => 'Şu an kapalı';

  @override
  String get closed => 'Kapalı';

  @override
  String get free => 'Ücretsiz';

  @override
  String get openingHours => 'Çalışma saatleri';

  @override
  String get specials => 'Spesiyaller';

  @override
  String get gettingThere => 'Ulaşım';

  @override
  String get noTransit => 'Yakında kayıtlı durak yok.';

  @override
  String get bus => 'Otobüs';

  @override
  String get metro => 'Metro';

  @override
  String get train => 'Tren';

  @override
  String get audioGuide => 'Sesli rehber';

  @override
  String get audioSample => 'Önizleme: anlatım kaydı henüz eklenmedi.';

  @override
  String get play => 'Oynat';

  @override
  String get pause => 'Duraklat';

  @override
  String get placeNotFound => 'Bu mekân bulunamadı.';

  @override
  String get language => 'Dil';

  @override
  String get savedRoutes => 'Kayıtlı rotalar';

  @override
  String get guestName => 'Misafir';

  @override
  String get guestBody => 'Rota kaydetmek için giriş yap veya hesap oluştur.';

  @override
  String get logout => 'Çıkış yap';

  @override
  String get deleteAccount => 'Hesabı sil';

  @override
  String get deleteTitle => 'Hesabın silinsin mi?';

  @override
  String get deleteBody =>
      'Bilgilerin ve kayıtlı rotaların kalıcı olarak silinir. Bu işlem geri alınamaz.';

  @override
  String get cancel => 'Vazgeç';

  @override
  String ratingLabel(String rating, int count) {
    return '$rating puan, $count yorum';
  }

  @override
  String priceLevelLabel(int level) {
    return 'Fiyat seviyesi 3 üzerinden $level';
  }

  @override
  String walkMinutes(int minutes) {
    return '$minutes dk yürüyüş';
  }

  @override
  String placeCount(int count) {
    return '$count mekân';
  }

  @override
  String routeSummary(int days, int stops) {
    return '$days gün, $stops durak';
  }

  @override
  String mapLabel(int count) {
    return '$count mekânlı harita. Aynı mekânlar aşağıda listelenir.';
  }

  @override
  String get showLocation => 'Konumumu göster';

  @override
  String get hideLocation => 'Konumu kapat';

  @override
  String get locationDenied => 'Konum izni verilmedi. Haritayı konumsuz kullanabilirsin.';

  @override
  String get locationDeniedForever => 'Konum izni kapalı. Uygulama ayarlarından açabilirsin.';

  @override
  String get locationServiceOff => 'Cihazın konum servisi kapalı.';

  @override
  String get openSettings => 'Ayarları aç';

  @override
  String get nearbyGuide => 'Yakındaki sesli rehber';

  @override
  String get nearbyGuideBody =>
      'Tarihi ve kültürel yerlere yaklaşınca haber verir, kaydı varsa anlatımı başlatır.';

  @override
  String nearbyTitle(String place) {
    return '$place yakınındasın';
  }

  @override
  String get nearbyBody => 'Rehberi açmak için dokun.';

  @override
  String get nearbyRunning =>
      'Konumun yalnızca yakındaki yerleri bulmak için kullanılıyor, kaydedilmiyor.';

  @override
  String get nearbyRunningChannel => 'Konum kullanımı';

  @override
  String get showOnMap => 'Haritada göster';

  @override
  String get placeDetails => 'Mekân bilgileri';

  @override
  String get closeSelection => 'Seçimi kapat';

  @override
  String get connectionNote =>
      'Çizgiler bağlantıyı gösterir, gerçek güzergâhı değil. Kesikli çizgi yürüyüş, düz çizgi aktarmadır.';

  @override
  String transferTo(String line) {
    return '$line hattına aktarma';
  }

  @override
  String get offlinePacks => 'Çevrimdışı paketler';

  @override
  String get offlineBody =>
      'Rotanın mekânlarını, haritasını ve varsa sesli rehberini indir, internet olmadan kullan.';

  @override
  String get offlineEmpty => 'İndirilecek kayıtlı rota yok.';

  @override
  String get offlineUnsupported =>
      'Çevrimdışı paketler yalnızca telefon uygulamasında kullanılabilir.';

  @override
  String get download => 'İndir';

  @override
  String downloading(int percent) {
    return 'İndiriliyor, %$percent';
  }

  @override
  String downloaded(String size) {
    return 'İndirildi, $size';
  }

  @override
  String get downloadFailed =>
      'Paket indirilemedi. Bağlantını ve boş alanı kontrol edip yeniden dene.';

  @override
  String get openPack => 'Haritada aç';

  @override
  String get deletePack => 'Paketi sil';

  @override
  String deletePackBody(String route) {
    return '$route cihazından silinir. Bağlantın varken yeniden indirebilirsin.';
  }

  @override
  String get closeRoute => 'Rotayı kapat';

  @override
  String get audioFailed => 'Anlatım çalınamadı. Bağlantını kontrol edip yeniden dene.';

  @override
  String get errorSession => 'Oturumunun süresi doldu. Çıkış yapıp yeniden giriş yap.';

  @override
  String get errorTooMany =>
      'Kısa sürede çok fazla istek gönderdin. Bir dakika sonra yeniden dene.';

  @override
  String get errorAiUnavailable =>
      'Yapay zekâ servisi şu an yanıt vermiyor. Biraz sonra yeniden dene.';

  @override
  String get aiSignInBody => 'Yapay zekâ özellikleri için giriş yap veya hesap oluştur.';

  @override
  String get assistantModeChat => 'Soru sor';

  @override
  String get assistantModeTranslate => 'Çeviri';

  @override
  String get assistantEmpty => 'Şehirle ilgili sorunu yaz veya mikrofona söyle.';

  @override
  String get translateEmpty => 'Çevrilecek metni yaz veya mikrofona söyle.';

  @override
  String get assistantHint => 'Sorunu yaz';

  @override
  String get translateHint => 'Metni yaz';

  @override
  String get translateFrom => 'Çevrilen dil';

  @override
  String get translateTo => 'Hedef dil';

  @override
  String get swapLanguages => 'Dillerin yerini değiştir';

  @override
  String get send => 'Gönder';

  @override
  String get recordVoice => 'Sesle sor';

  @override
  String get cancelRecording => 'Kaydı sil';

  @override
  String get finishRecording => 'Kaydı bitir ve gönder';

  @override
  String recording(String time) {
    return 'Dinleniyor, $time';
  }

  @override
  String get transcribing => 'Sesin yazıya çevriliyor';

  @override
  String get assistantTyping => 'Yanıt hazırlanıyor';

  @override
  String get translating => 'Çevriliyor';

  @override
  String get listen => 'Dinle';

  @override
  String get stopListening => 'Durdur';

  @override
  String get youSaid => 'Sen';

  @override
  String get assistantSaid => 'Asistan';

  @override
  String get microphoneDenied =>
      'Mikrofon açılamadı. Uygulama ayarlarından mikrofon iznini denetle.';

  @override
  String get nothingHeard => 'Konuşma algılanmadı. Mikrofona yaklaşıp yeniden dene.';

  @override
  String get noVoice => 'Bu yanıt seslendirilemedi. Cihazında bu dilin sesi yüklü olmayabilir.';

  @override
  String get sampleData => 'Örnek veri: sunucuya bağlı değil.';

  @override
  String planStep(int step, int total) {
    return 'Adım $step / $total';
  }

  @override
  String get planDaysTitle => 'Kaç gün kalacaksın?';

  @override
  String planDaysValue(int count) {
    return '$count gün';
  }

  @override
  String get fewerDays => 'Bir gün azalt';

  @override
  String get moreDays => 'Bir gün artır';

  @override
  String get planBudgetTitle => 'Bütçen nasıl?';

  @override
  String get budgetLow => 'Ekonomik';

  @override
  String get budgetMedium => 'Orta';

  @override
  String get budgetHigh => 'Yüksek';

  @override
  String get planInterestsTitle => 'Nelerle ilgileniyorsun?';

  @override
  String get planInterestsBody => 'Birden çok seçebilirsin. Seçmezsen genel bir gezi planlanır.';

  @override
  String get interestFood => 'Yerel lezzetler';

  @override
  String get interestHistory => 'Tarih';

  @override
  String get interestMuseums => 'Müzeler';

  @override
  String get interestNature => 'Doğa';

  @override
  String get interestArt => 'Sanat';

  @override
  String get interestShopping => 'Alışveriş';

  @override
  String get interestCare => 'Kişisel bakım';

  @override
  String get back => 'Geri';

  @override
  String get createPlan => 'Rotayı oluştur';

  @override
  String get planLoading => 'Rotan hazırlanıyor. Bu yarım dakika sürebilir.';

  @override
  String get routeTitle => 'Günlük program';

  @override
  String dayTitle(int number) {
    return '$number. gün';
  }

  @override
  String durationMinutes(int minutes) {
    return '$minutes dk';
  }

  @override
  String get routeNotFound => 'Bu rota bulunamadı.';

  @override
  String get routeNoPlan => 'Bu rotanın günlük programı yok.';

  @override
  String get routesLoadError => 'Rotaların yüklenemedi.';

  @override
  String get routesEmpty => 'Henüz rotan yok. AI Planla ile ilk rotanı oluştur.';

  @override
  String get saveOffline => 'Çevrimdışı kaydet';

  @override
  String get viewPlan => 'Programı gör';
}
