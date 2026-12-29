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
| `lib/features/` | Ekranlar ve durumları (`auth`, `discover`, `map`, `location`, `guide`, `offline`, `assistant`, `planner`, `profile`) |
| `lib/l10n/` | `app_tr.arb` ve `app_en.arb`. Metinler burada değişir, `.dart` dosyaları üretilir |

Durum yönetimi Riverpod, gezinme `go_router` ile. Ekran tasarımları `../docs/mockup/` içinde.

## Veri kaynağı

Varsayılan olarak sahte veri kullanılır: mekânlar kurgusaldır, giriş ekranı parolayı denetlemez. Mekân ve durakları backend'den okumak için:

```bash
flutter run --dart-define=API_BASE_URL=http://10.0.2.2:8000
```

`10.0.2.2`, Android emülatöründen bilgisayarın kendisidir. Giriş ve kayıt henüz API'ye bağlı değildir. Backend CORS izni vermediğinden bu seçenek tarayıcıda çalışmaz.

## Harita, konum ve çevrimdışı paket

- Harita `maplibre_gl` ve [OpenFreeMap](https://openfreemap.org) ile çizilir, anahtar gerekmez. Atıf satırı lisans gereğidir, kaldırılmaz.
- API hat güzergâhı vermediği için duraklar mekâna düz çizgiyle bağlanır. Aktarma, `aktarma_bilgisi` metninde aynı mekânın başka bir hat kodu geçiyorsa çizilir.
- Yakındaki sesli rehber, gezi ve kültür mekânlarına 100 m kalınca bir kez haber verir, 160 m uzaklaşınca yeniden hazır olur. Android'de ekran kapalıyken kalıcı bildirimle sürer, iOS'ta yalnızca uygulama açıkken çalışır. Konum kaydedilmez.
- Çevrimdışı paket rotanın mekânlarını, ses kayıtlarını ve haritasını indirir. OpenFreeMap sınırı indirme başına 3.000 karo ve 50 MB'tır. Tarayıcıda paket indirilemez.

Android derlemesi JDK 21, iOS derlemesi en az iOS 15.5 ister.

## Bekleyenler

- GPS, bildirim, ses ve çevrimdışı paket gerçek cihazda veya emülatörde henüz denenmedi.
- KVKK metni taslaktır. `docs/kvkk-aydinlatma-metni.md` gelince `kvkkBody` metni değişir.
- Ses kayıtları Faz 5'ten gelecek. Kaydı olmayan rehberde yalnızca süre ilerler.
- Kayıtlı rotalar örnektir. Gerçek rotalar, AI asistan ve planlayıcı Faz 8'de gelir.
