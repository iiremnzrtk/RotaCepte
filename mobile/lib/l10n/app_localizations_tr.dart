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
  String get kvkkBody =>
      'Veri sorumlusu: RotaCepte Proje Ekibi\n\n## 1. İşlenen kişisel veriler\n\n• Kimlik ve iletişim bilgileri: Ad soyad, e-posta adresi, tercih edilen uygulama dili.\n\n• Kullanım bilgileri: Seçilen ilgi alanları, oluşturulan seyahat rotaları, mekân puanları, yorumlar ve yüklenen yorum fotoğrafları.\n\n• İşlem güvenliği bilgileri: Oturum belirteçleri, KVKK onay tarihi ve kayıt tarihi.\n\n## 2. İşlenme amaçları\n\n• Kişiselleştirilmiş seyahat rotası ve çok dilli sesli rehber hizmeti sunmak.\n\n• Kullanıcı yorumlarını, puanlamalarını ve içerik güvenliği raporlarını yönetmek.\n\n• Yasal yükümlülükler ve bilgi güvenliği süreçlerini yürütmek.\n\n## 3. Aktarım ve saklama\n\n• Parolan okunabilir biçimde saklanmaz, Argon2 algoritmasıyla özetlenir.\n\n• Yorum fotoğrafları yalnızca sen yüklersen saklanır.\n\n• Yazdığın yorumlar, verdiğin puanlar ve eklediğin fotoğraflar uygulamayı kullanan herkese görünür. Yorumunu istediğin zaman silebilirsin.\n\n## 4. Konum ve yapay zekâ\n\n• Konumun yalnızca yakınındaki mekânları ve sesli rehberi önermek için anlık kullanılır. Geçmiş konumların kaydedilmez.\n\n• Gezi tercihlerin, AI asistana yazdıkların ve ses kaydın, yanıt üretmek için Google Gemini servisine gönderilir. Uygulama bunlara adını ve e-postanı eklemez, ses kaydını saklamaz.\n\n## 5. Hakların ve veri silme (KVKK Madde 11)\n\nHesabını Profil ekranından istediğin zaman kalıcı olarak silebilirsin. Hesabınla birlikte şunlar da silinir:\n\n• Bütün seyahat rotaların\n\n• Bütün yorumların ve bildirimlerin\n\n• Yüklediğin bütün yorum fotoğrafları\n\nYorum yazdığın mekânların puanları yeniden hesaplanır.';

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
  String get serverWaking => 'Sunucu uyanıyor. İlk açılış bir dakika kadar sürebilir.';

  @override
  String get openNow => 'Şu an açık';

  @override
  String get closedNow => 'Şu an kapalı';

  @override
  String get hoursUnknown => 'Çalışma saati bilinmiyor';

  @override
  String get closed => 'Kapalı';

  @override
  String get openAllDay => '24 saat açık';

  @override
  String get notRated => 'Henüz puan yok';

  @override
  String photoCredit(String credit) {
    return 'Fotoğraf: $credit';
  }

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
  String get audioPreparing => 'Anlatım hazırlanıyor. İlk seferde biraz sürebilir.';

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
      'Tarihi ve kültürel yerlere yaklaşınca haber verir, varsa anlatımı başlatır.';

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
  String get planCityTitle => 'Hangi şehir?';

  @override
  String get planStartTitle => 'Hangi gün başlıyorsun?';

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

  @override
  String get errorForbidden => 'Bu işlem için yetkin yok.';

  @override
  String get errorNotFound => 'Kayıt bulunamadı, silinmiş olabilir.';

  @override
  String get errorRejected => 'Sunucu bilgileri kabul etmedi. Alanları kontrol edip yeniden dene.';

  @override
  String get errorRequired => 'Bu alanı doldur.';

  @override
  String get errorNumber => 'Geçerli bir numara yaz.';

  @override
  String get errorPrice => 'Fiyatı 120 veya 120,50 gibi yaz.';

  @override
  String errorCoordinate(int limit) {
    return '-$limit ile $limit arasında bir sayı yaz.';
  }

  @override
  String get edit => 'Düzenle';

  @override
  String get delete => 'Sil';

  @override
  String get saved => 'Kaydedildi.';

  @override
  String get reviews => 'Yorumlar';

  @override
  String get reviewsEmpty => 'Henüz yorum yok.';

  @override
  String get reviewsLoadError => 'Yorumlar yüklenemedi.';

  @override
  String get moreReviews => 'Daha fazla yorum';

  @override
  String get loadingMore => 'Yükleniyor';

  @override
  String get signInToReview => 'Yorum yazmak için giriş yap';

  @override
  String get writeReview => 'Yorum yaz';

  @override
  String get editReview => 'Yorumunu düzenle';

  @override
  String get yourReview => 'Senin yorumun';

  @override
  String get visitor => 'Ziyaretçi';

  @override
  String starsLabel(int count) {
    return '5 üzerinden $count yıldız';
  }

  @override
  String get reviewText => 'Yorumun (isteğe bağlı)';

  @override
  String get chooseRating => 'Önce puan ver';

  @override
  String get publishReview => 'Yorumu yayınla';

  @override
  String get reviewExists =>
      'Bu mekâna daha önce yorum yazmışsın. Listede bulup düzenleyebilirsin; görünmüyorsa yönetici gizlemiş olabilir.';

  @override
  String get deleteReviewTitle => 'Yorumun silinsin mi?';

  @override
  String get deleteReviewBody => 'Puanın ve fotoğrafın da silinir. Bu işlem geri alınamaz.';

  @override
  String get addPhoto => 'Fotoğraf ekle';

  @override
  String get changePhoto => 'Fotoğrafı değiştir';

  @override
  String get removePhoto => 'Seçimi kaldır';

  @override
  String get reviewPhoto => 'Yorum fotoğrafı';

  @override
  String get photoLoadError => 'Fotoğraf yüklenemedi.';

  @override
  String get photoUnsupported => 'Yalnızca JPG veya PNG fotoğraf ekleyebilirsin.';

  @override
  String get photoTooLarge => 'Fotoğraf 5 MB\'tan büyük olamaz.';

  @override
  String get photoPickFailed => 'Fotoğraf açılamadı. Başka bir fotoğraf dene.';

  @override
  String get photoUploadFailed =>
      'Yorumun kaydedildi ama fotoğraf yüklenemedi. Yeniden deneyebilirsin.';

  @override
  String get report => 'Bildir';

  @override
  String get reportTitle => 'Yorumu bildir';

  @override
  String get reportInsult => 'Hakaret veya nefret söylemi';

  @override
  String get reportSpam => 'Reklam veya spam';

  @override
  String get reportPhoto => 'Uygunsuz fotoğraf';

  @override
  String get reportFalse => 'Yanıltıcı bilgi';

  @override
  String get reportOther => 'Başka bir neden';

  @override
  String get reportDetails => 'Açıklama (isteğe bağlı)';

  @override
  String get reportSend => 'Bildirimi gönder';

  @override
  String get reportSent => 'Bildirimin yöneticiye iletildi.';

  @override
  String get reportExists => 'Bu yorumu daha önce bildirmişsin.';

  @override
  String get businessReply => 'İşletmenin yanıtı';

  @override
  String get reply => 'Yanıtla';

  @override
  String get editReply => 'Yanıtı düzenle';

  @override
  String get replyTitle => 'Yoruma yanıt';

  @override
  String get replyText => 'Yanıtın';

  @override
  String get publishReply => 'Yanıtı yayınla';

  @override
  String get businessTitle => 'İşletmem';

  @override
  String businessBody(String id) {
    return 'Düzenlemek için kendi mekânını seç. Mekânın hesabına bağlı değilse yöneticiye hesap numaranı ilet: $id';
  }

  @override
  String get notYourPlace => 'Bu mekân senin hesabına bağlı değil.';

  @override
  String get opensAt => 'Açılış saati';

  @override
  String get closesAt => 'Kapanış saati';

  @override
  String get saveHours => 'Saatleri kaydet';

  @override
  String get copyMondayHours => 'Pazartesi saatlerini her güne uygula';

  @override
  String get editHours => 'Çalışma saatlerini ve spesiyalleri düzenle';

  @override
  String get specialsEmpty => 'Henüz spesiyal yok.';

  @override
  String get specialName => 'Spesiyalin adı';

  @override
  String get specialPrice => 'Fiyat, ₺ (isteğe bağlı)';

  @override
  String get descriptionOptional => 'Açıklama (isteğe bağlı)';

  @override
  String get addSpecial => 'Spesiyal ekle';

  @override
  String get removeSpecial => 'Spesiyali çıkar';

  @override
  String get saveSpecials => 'Spesiyalleri kaydet';

  @override
  String get adminTitle => 'Yönetici paneli';

  @override
  String get adminReports => 'Raporlar';

  @override
  String get adminPlaces => 'Mekânlar';

  @override
  String get reportsEmpty => 'Bildirilen yorum yok.';

  @override
  String get reportsLoadError => 'Raporlar yüklenemedi.';

  @override
  String reviewNumber(String id) {
    return 'Yorum $id';
  }

  @override
  String get reportPending => 'Bekliyor';

  @override
  String get reportReviewed => 'İncelendi';

  @override
  String get reviewVisible => 'yayında';

  @override
  String get reviewHidden => 'gizli';

  @override
  String get showReview => 'Yorumu göster';

  @override
  String get hideReview => 'Gizle';

  @override
  String get keepReview => 'Yayında tut';

  @override
  String get publishAgain => 'Yayınla';

  @override
  String get reviewNotFound =>
      'Yorum yayındakiler arasında bulunamadı, daha önce gizlenmiş olabilir.';

  @override
  String get addPlace => 'Mekân ekle';

  @override
  String get editPlace => 'Mekânı düzenle';

  @override
  String get placeName => 'Mekân adı';

  @override
  String get placeCategory => 'Kategori';

  @override
  String get placeAddress => 'Adres (isteğe bağlı)';

  @override
  String get placeCover => 'Kapak fotoğrafı adresi (isteğe bağlı)';

  @override
  String get placeOwner => 'İşletme sahibinin hesap numarası';

  @override
  String get placeOwnerHelp =>
      'İşletme sahibi numarasını İşletmem ekranında görür. Boş bırakırsan mevcut sahip değişmez.';

  @override
  String get planPriceLevel => 'Fiyat seviyesi';

  @override
  String get latitude => 'Enlem';

  @override
  String get longitude => 'Boylam';

  @override
  String get savePlace => 'Mekânı kaydet';

  @override
  String get deletePlace => 'Mekânı sil';

  @override
  String deletePlaceBody(String name) {
    return '$name; saatleri, spesiyalleri, ulaşım hatları ve bütün yorumlarıyla birlikte kalıcı olarak silinir.';
  }

  @override
  String get transitLines => 'Ulaşım hatları';

  @override
  String get addLine => 'Hat ekle';

  @override
  String get editLine => 'Hattı düzenle';

  @override
  String deleteLine(String code) {
    return '$code hattını sil';
  }

  @override
  String get deleteLineBody => 'Hat bu mekândan kalıcı olarak silinir.';

  @override
  String get lineCode => 'Hat kodu';

  @override
  String get lineStop => 'Durak adı';

  @override
  String get lineTransfer => 'Aktarma bilgisi (isteğe bağlı)';

  @override
  String get saveLine => 'Hattı kaydet';
}
