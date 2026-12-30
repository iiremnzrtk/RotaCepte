# RotaCepte mobil

Flutter 3.50 ile yazılmış iOS ve Android istemcisi. Web hedefi yalnızca geliştirirken önizleme içindir.

```bash
flutter pub get
flutter run -d chrome
flutter analyze
flutter test
```

## Klasörler

| Yer | İçerik |
| :--- | :--- |
| `lib/core/` | Tema, yönlendirme, güvenli depo, dil ayarı |
| `lib/features/` | Ekranlar ve durumları (`auth`, `discover`, `map`, `location`, `guide`, `offline`, `assistant`, `planner`, `reviews`, `manage`, `profile`) |
| `lib/l10n/` | `app_tr.arb` ve `app_en.arb`. Metinler burada değişir, `.dart` dosyaları üretilir |

Durum yönetimi Riverpod, gezinme `go_router` ile. Ekran tasarımları `../docs/mockup/` içinde.

## Veri kaynağı

Varsayılan olarak sahte veri kullanılır: mekânlar kurgusaldır, giriş ekranı parolayı denetlemez. Backend'e bağlanmak için:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

`10.0.2.2`, Android emülatöründen bilgisayarın kendisidir. Giriş, mekânlar, rotalar ve asistan bu adresi kullanır. Rota ve ses uçları Faz 5 backend'ini, sohbet ve çeviri Faz 4 backend'ini ister. Açılışta sunucuya ulaşılamazsa oturum silinmez, uygulama misafir olarak açılır. Backend CORS izni vermediğinden bu seçenek tarayıcıda çalışmaz.

## Harita, konum ve çevrimdışı paket

- Harita `maplibre_gl` ve [OpenFreeMap](https://openfreemap.org) ile çizilir, anahtar gerekmez. Atıf satırı lisans gereğidir, kaldırılmaz.
- API hat güzergâhı vermediği için duraklar mekâna düz çizgiyle bağlanır. Aktarma, `aktarma_bilgisi` metninde aynı mekânın başka bir hat kodu geçiyorsa çizilir.
- Yakındaki sesli rehber, gezi ve kültür mekânlarına 100 m kalınca bir kez haber verir, 160 m uzaklaşınca yeniden hazır olur. Android'de ekran kapalıyken kalıcı bildirimle sürer, iOS'ta yalnızca uygulama açıkken çalışır. Konum kaydedilmez.
- Çevrimdışı paket rotanın mekânlarını, ses kayıtlarını ve haritasını indirir. OpenFreeMap sınırı indirme başına 3.000 karo ve 50 MB'tır. Tarayıcıda paket indirilemez.

Android derlemesi JDK 21, iOS derlemesi en az iOS 15.5 ister.

## Yapay zekâ ve ses

- Planlayıcı ve asistan giriş ister, uçlar JWT ile korunur. Sohbet yalnızca bellekte tutulur, çıkışta silinir.
- Sesli soru 16 kHz WAV olarak `POST /ai/stt` ucuna gider, en çok 60 saniyedir ve cihaza yazılmaz. Sunucunun `yerel_yedek` yanıtı konuşma metni olmadığından hata sayılır.
- Yanıtlar cihazın kendi sesiyle okunur (`flutter_tts`); API'de serbest metin seslendirme ucu yoktur. Sesle sorulan sorunun yanıtı kendiliğinden okunur.
- Sohbete konum yalnızca haritada konum açıkken eklenir.

## Yorumlar ve yönetim

- Mekân sayfası açıkken yorumlar 30 saniyede bir yenilenir. Uygulama arka plandayken veya üstte başka bir ekran varken istek gitmez.
- Fotoğraf yüklenmeden önce küçültülür, türü ve 5 MB sınırı uygulamada da denetlenir. Dosyayı backend saklar, uygulamada Firebase anahtarı yoktur.
- Profildeki `İşletmem` yalnızca `mod`, `Yönetici paneli` yalnızca `admin` rolünde görünür. Sahte veride `isletme@` ve `admin@` ile başlayan e-postalar bu rolleri açar.
- API mekânın sahibini bildirmez. `İşletmem` bu yüzden bütün mekânları listeler; başkasının mekânını kaydetmek sunucudan 403 alır. Yönetici, mekânı işletme sahibine hesap numarasıyla bağlar.
- Rapor yanıtında yorumun metni ve mekânı yoktur. `Yorumu göster`, yorumu olan mekânları sırayla tarar; mekân sayısı artınca yavaşlar. Gizlenmiş yorumun içeriği okunamaz.
- Yorum yanıtında kullanıcı adı yoktur, başkalarının yorumları `Ziyaretçi` olarak görünür.

## Bekleyenler

- Galeriden fotoğraf seçme, mikrofon, seslendirme, GPS, bildirim, ses ve çevrimdışı paket gerçek cihazda veya emülatörde henüz denenmedi.
- KVKK ekranı `docs/kvkk-aydinlatma-metni.md` metnine dayanır. Belgede konum, ses kaydı ve Google Gemini'ye aktarım yazmıyor; uygulama bunları ayrı bir bölümde anlatır. Belge değişirse `kvkkBody` de güncellenir.
- Yapay zekâ, yorum, işletme ve yönetici ekranları sözleşmeye göre sahte yanıtlarla test edildi, çalışan backend ile henüz denenmedi.
- Sesli rehber `GET /places/{id}/audio-guide` ile uygulamanın dilinde hazırlatılır; gerçek ses üretimi (Gemini anahtarıyla) henüz denenmedi. Çevrimdışı pakete, indirildiği andaki dilin kaydı girer; sunucunun hazırlayamadığı kayıt pakette olmaz. Sahte veride yalnızca süre ilerler.
