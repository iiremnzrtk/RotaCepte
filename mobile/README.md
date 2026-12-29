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
| `lib/features/` | Ekranlar ve durumları (`auth`, `discover`, `map`, `assistant`, `planner`, `profile`) |
| `lib/l10n/` | `app_tr.arb` ve `app_en.arb`. Metinler burada değişir, `.dart` dosyaları üretilir |

Durum yönetimi Riverpod, gezinme `go_router` ile. Ekran tasarımları `../docs/mockup/` içinde.

## Sahte veri

Backend hazır olana kadar `MockAuthRepository` ve `MockPlaceRepository` kullanılır. Mekânlar kurgusaldır, giriş ekranı parolayı denetlemez. `docs/api/openapi.json` gelince aynı arayüzlerin HTTP sürümü yazılıp `authRepositoryProvider` ve `placeRepositoryProvider` içinde değiştirilir.

## Bekleyenler

- KVKK metni taslaktır. `docs/kvkk-aydinlatma-metni.md` gelince `kvkkBody` metni değişir.
- Sesli rehberde yalnızca süre ilerler, ses kaydı Faz 5'ten gelecek.
- Harita (Faz 7), AI asistan ve planlayıcı (Faz 8) ekranları yer tutucudur.
