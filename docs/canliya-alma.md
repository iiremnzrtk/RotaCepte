# Canlıya alma

| Parça | Yer |
| :--- | :--- |
| Web ekranı | GitHub Pages: `https://iiremnzrtk.github.io/RotaCepte/` |
| API | Render, ücretsiz plan (`render.yaml`) |
| Veritabanı | Neon, ücretsiz plan (PostgreSQL 17) |

## İlk kurulum

1. **Neon:** Hesap aç, PostgreSQL 17 ile Frankfurt bölgesinde proje oluştur. Bağlantı bilgisinde "Connection pooling" kapalıyken host, veritabanı, kullanıcı ve parolayı al.
2. **Render:** Hesap aç, **New > Blueprint** ile bu depoyu seç. Sorulan `POSTGRES_*` değerlerini ve `GEMINI_API_KEY`'i panelde gir. Tablolar ilk açılışta kurulur.
3. Render'ın verdiği adresin sonuna `/health` ekleyip aç: `{"durum":"ok"}` görünmeli.
4. **GitHub (depo sahibi):** Settings > Pages > Source: **GitHub Actions**. Settings > Secrets and variables > Actions > Variables: `API_BASE_URL` = Render adresi (`https://...`).
5. Actions > **Web yayını** > **Run workflow**.

Sonraki `main` birleştirmelerinde ikisi de kendiliğinden yenilenir. Parola ve anahtarlar yalnızca Render panelinde durur, depoya yazılmaz.

## Bilinen sınırlar

- Render'ın ücretsiz sunucusu kullanılmayınca uyur, ilk istek yaklaşık bir dakika sürebilir.
- Sunucu diski kalıcı değildir: yorum fotoğrafları ve ses önbelleği yeniden başlatmada silinir.
- Veritabanı boş başlar. `python -m app.seed` verisi uydurmadır, gerçek kullanıcıya gösterilmemelidir.
- Web sürümünde çevrimdışı paket indirilemez.
