# RotaCepte KVKK Aydınlatma Metni

**Veri Sorumlusu:** RotaCepte Proje Ekibi

## 1. İşlenen Kişisel Veriler
- **Kimlik ve İletişim Bilgileri:** Ad soyad, e-posta adresi, tercih edilen uygulama dili.
- **Konum ve Kullanım Bilgileri:** Seçilen ilgi alanları, oluşturulan seyahat rotaları, mekân puanları, yorumlar ve yüklenen yorum fotoğrafları.
- **İşlem Güvenliği Bilgileri:** Oturum belirteçleri (JWT), KVKK onay tarihi (`kvkk_onay_tarihi`) ve kayıt tarihi.

## 2. Kişisel Verilerin İşlenme Amaçları
- Kişiselleştirilmiş seyahat rotası ve çok dilli sesli rehber hizmeti sunmak.
- Kullanıcı yorumlarını, puanlamalarını ve içerik güvenliği raporlarını yönetmek.
- Yasal yükümlülükler ve bilgi güvenliği süreçlerini yürütmek.

## 3. Verilerin Aktarımı ve Saklanması
- Şifreler Argon2 algoritması ile özetlenerek saklanır; açık metin olarak tutulmaz.
- Yapay zekâ rota ve sohbet isteklerinde yalnızca ilgili gezi tercihleri işlenir; kişisel kimlik verileri paylaşılmaz.
- Yorum fotoğrafları yalnızca kullanıcının açık yüklemesi ile saklanır.

## 4. İlgili Kişinin Hakları ve Veri Silme (KVKK Madde 11)
Kullanıcılar uygulama içinden veya `DELETE /users/me` uç noktası üzerinden hesaplarını tek adımda kalıcı olarak silebilir. Hesap silme işlemi gerçekleştiğinde:
1. Kullanıcı hesabı (`kullanicilar`),
2. Kullanıcıya ait tüm seyahat rotaları (`seyahat_rotalari`),
3. Kullanıcının tüm yorum ve raporları (`yorum_puanlar`, `yorum_raporlari`),
4. Depolamadaki tüm yorum fotoğrafları (`storage/review_photos/{kullanici_id}/`)
kalıcı olarak silinir ve etkilenen mekânların puan özetleri yeniden hesaplanır.
