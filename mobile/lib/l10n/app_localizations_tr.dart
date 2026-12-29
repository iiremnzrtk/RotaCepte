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
      'Hesabını oluşturmak için adını, e-postanı ve dil tercihini işleriz. Parolan okunabilir biçimde saklanmaz.\n\nKonumun yalnızca yakınındaki mekânları ve sesli rehberi önermek için anlık kullanılır. Geçmiş konumların kaydedilmez.\n\nHesabını Profil ekranından istediğin zaman silebilirsin.';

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
  String get mapSoon => 'Harita ve duraklar hazırlanıyor';

  @override
  String get mapSoonBody => 'Şimdilik durak bilgilerini mekân sayfalarında bulabilirsin.';

  @override
  String get assistantSoon => 'Asistan hazırlanıyor';

  @override
  String get assistantSoonBody => 'Şehirle ilgili sorularını buradan sorabileceksin.';

  @override
  String get plannerSoon => 'Rota planlayıcı hazırlanıyor';

  @override
  String get plannerSoonBody =>
      'Gün sayını, bütçeni ve ilgi alanlarını seçip günlük program alabileceksin.';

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
}
