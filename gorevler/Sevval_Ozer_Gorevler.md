# Şevval Özer: UI/UX Tasarımcı & Mobil Geliştirici

| Sıra | Faz | Dal | Başlamak için gereken |
| :--- | :--- | :--- | :--- |
| 1 | Faz 6: Flutter iskeleti ve keşif | `feat/faz-6-flutter-ui` | Yok, repo kurulunca başla |
| 2 | Faz 7: Harita, GPS ve çevrimdışı mod | `feat/faz-7-maps-offline` | Duraklar için Faz 3, sesli rehber ve paket için Faz 5 (İrem) |
| 3 | Faz 8: Mobil AI ve ses | `feat/faz-8-mobile-ai` | Faz 4 (Büşra) ve 5 (İrem). Son maddesi Faz 7'nin paket yöneticisini kullanır |
| 4 | Faz 9: Yorum, işletme ve admin ekranları | `feat/faz-9-social-mobile` | Faz 9 backend bölümü (İrem) |

API hazır olana kadar ekranları sahte veriyle yaz (Faz 1-4 Büşra'da, Faz 5 ve Faz 9 backend İrem'de), `docs/api/openapi.json` gelince bağla. Faz 10'da mobil hataları sen kapatırsın.

**Kurallar:** `.env`, API anahtarları ve parolalar GitHub'a girmez. Herkes kendi hesabıyla commit atar. Yapay zekâ asistanına bütün dosyayı değil, yalnızca üzerinde çalıştığın fazın bölümünü ver.


---

## Faz 6: Flutter İskeleti & Keşif Ekranları (`feat/faz-6-flutter-ui`)

### Hedef
WCAG 2.1 AA erişilebilirlik standartlarına uygun mobil tema, gezinme yapısı ve temel keşif ekranlarını oluşturmak.

### Bağlam Sınırı (AI Oturumu İçin)
- Backend kaynak kodlarını okuma; yalnızca Mockup açıklamaları ve OpenAPI JSON şemasını kullan.

### Yapılacaklar (Checklist)
- [x] Ekranların mockup tasarımlarını hazırla ve `docs/mockup/` klasörüne ekle (ekip tablosundaki görev).
- [x] Flutter proje yapısını, klasör mimarisini ve state management altyapısını kur.
- [x] WCAG 2.1 AA uyumlu (en az 4.5:1 kontrast) renk paleti ve tipografi temasını tanımla.
- [x] Kayıt (KVKK Aydınlatma Metni onayıyla), Giriş ve Dil Seçimi ekranlarını (`FR-01`) kodla. JWT'yi cihazın güvenli deposunda sakla.
- [x] Alt gezinme çubuğunu (`Keşfet`, `Harita & Ulaşım`, `AI Asistan`, `Profil`) oluştur.
- [x] Ana Sayfa (Kategori geçişleri, `+ AI Planla` butonu, arama çubuğu ve mekân kartları) ekranını kodla.
- [x] Mekân Detay ekranını (çalışma saatleri, spesiyaller, ulaşım özeti, sesli rehber kontrolü) kodla.
- [x] Profil ekranını (bilgiler, dil değiştirme, kayıtlı rotalar, çıkış, hesap silme) kodla.

---

## Faz 7: Harita, GPS & Çevrimdışı Mod (`feat/faz-7-maps-offline`)

### Hedef
Canlı konum takibi, toplu taşıma rota çizimi, yakınlık tetiklemeli (geofencing) sesli rehber ve çevrimdışı harita/rota paketlerini entegre etmek.

### Bağlam Sınırı (AI Oturumu İçin)
- Yalnızca harita servisi, yerel depolama (SQLite/Hive) ve ilgili ekran dosyalarını bağlama ekle.

### Yapılacaklar (Checklist)
- [x] Google Maps / OpenStreetMap harita bileşenini `Harita & Ulaşım` sekmesine entegre et.
- [x] Seçilen mekâna ait otobüs/metro/tren duraklarını ve aktarma rotalarını harita üzerinde göster.
- [x] GPS konum izni ve tarihi/kültürel noktalara yaklaşıldığında bildirim/sesli anlatım tetikleyen geofencing mantığını kur. (Cihazda denenecek)
- [x] Seçili şehir rotası, harita katmanı ve sesli rehber dosyalarını cihaza indiren Çevrimdışı (Offline) Paket yöneticisini yaz (<1 sn açılış). (Cihazda denenecek)

---

## Faz 8: Mobil AI & Ses Entegrasyonu (`feat/faz-8-mobile-ai`)

### Hedef
Flutter arayüzünü AI Rota Planlayıcı, 7/24 Chatbot ve TTS/STT sesli asistan servislerine bağlamak.

### Bağlam Sınırı (AI Oturumu İçin)
- Yalnızca AI servis istemcisi ve sohbet/planlayıcı widget'larını bağlama ekle.

### Yapılacaklar (Checklist)
- [x] `+ AI Planla` sihirbaz ekranını (gün sayısı, bütçe, ilgi alanı seçimi) ve günlük program görünümünü bağla.
- [x] `7/24 AI Asistan` sohbet arayüzünü ve anlık dil çevirisi (`TR/EN` vb.) toggle bileşenini bağla.
- [x] Mikrofon butonu ile sesli soru sorma (`STT`) ve yanıtları sesli dinleme (`TTS`) akışını entegre et. (Cihazda denenecek)
- [x] Oluşturulan rotayı tek dokunuşla çevrimdışı paket olarak kaydetme butonunu ekle.

---

## Faz 9 (Mobil Bölümü): Sosyal Etkileşim & Yönetim (`feat/faz-9-social-mobile`)

### Hedef
Kullanıcı puanlama/yorum/fotoğraf paylaşımı ile İşletme Sahibi ve Admin yönetim akışlarını tamamlamak.

### Bağlam Sınırı (AI Oturumu İçin)
- Yalnızca `docs/api/openapi.json` ile yorum, işletme ve admin ekranlarını bağlama ekle.
- Backend kaynak kodlarını okuma, backend bölümü İrem'dedir.

### Veri Kararı
- Puan, yorum metni ve raporlar PostgreSQL'de tutulur. Firestore kullanılmaz.
- Fotoğraf dosyası Firebase Storage'da, adresi `foto_url` alanında tutulur. Yüklemeyi backend yapar, Firebase anahtarı uygulamaya konmaz.

### Yapılacaklar (Checklist)

- [x] Mekân detay altına 1-5 yıldız puanlama, yorum yazma ve fotoğraf yükleme akışını ekle. (Fotoğraf seçme cihazda denenecek)
- [x] Yorum listesini gönderimden sonra ve aşağı çekince yenile, ekran açıkken 30 saniyede bir güncelle.
- [x] İşletme Sahibi / Moderatör ekranını (çalışma saatleri/spesiyal güncelleme, yorum yanıtlama, uygunsuz içerik bildirme) oluştur.
- [x] Sistem Yöneticisi (Admin) panelini (mekân/ulaşım hattı ekleme-düzenleme, raporlanan yorum/fotoğraf moderasyonu) oluştur.

---

## GitHub adımları

İlk giriş (İrem'in davetini kabul ettikten sonra, bir kez):

```bash
git clone <REPO_ADRESI>
cd rotacepte
git config user.name "Adınız Soyadınız"
git config user.email "github-epostaniz@example.com"
```

Her fazda:

```bash
git switch main
git pull
git switch -c feat/faz-6-flutter-ui
# ... işi yap, bu dosyada biten maddeleri [x] yap ...
git add .
git commit -m "Faz 6: mobil iskelet"
git push -u origin feat/faz-6-flutter-ui
```

Sonra GitHub'da **Compare & pull request** ile PR aç. Onaydan sonra **Merge** et, sonraki faz için dal adını değiştirip tekrarla.
