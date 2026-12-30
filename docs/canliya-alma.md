# Canlıya alma

| Parça | Yer |
| :--- | :--- |
| Web ekranı | GitHub Pages: `https://iiremnzrtk.github.io/RotaCepte/` |
| API | Render, ücretsiz plan (`render.yaml`) |
| Veritabanı | Render, ücretsiz plan (PostgreSQL 17, `render.yaml`) |

## İlk kurulum

1. **Render:** **New > Blueprint** ile bu depoyu seç, sorulan `GEMINI_API_KEY`'i panelde gir. Veritabanı da birlikte açılır, bağlantı bilgileri kendiliğinden bağlanır, tablolar ilk açılışta kurulur.
2. Render'ın verdiği adresin sonuna `/health` ekleyip aç: `{"durum":"ok"}` görünmeli.
3. **GitHub (depo sahibi):** Settings > Pages > Source: **GitHub Actions**. Settings > Secrets and variables > Actions > Variables: `API_BASE_URL` = Render adresi (`https://...`).
4. Actions > **Web yayını** > **Run workflow**.
5. **İlk yönetici:** Kendi bilgisayarındaki `backend/.env` dosyasına Render'daki `rotacepte-db` sayfasından **dış** bağlantının (External) host, port, veritabanı, kullanıcı ve parolasını, bir de `ADMIN_*` değerlerini yaz. Bağlantı şifreli olsun diye `PGSSLMODE=require` ortam değişkeniyle `python -m app.admin_olustur` çalıştır, sonra bu bilgileri `.env` dosyasından sil. Ücretsiz planda sunucu terminali yoktur.

Sonraki `main` birleştirmelerinde ikisi de kendiliğinden yenilenir. Parola ve anahtarlar yalnızca Render panelinde durur, depoya yazılmaz.

## Bilinen sınırlar

- **Ücretsiz veritabanı 30 gün sonra kapanır.** 14 gün içinde ücretli plana geçilmezse içindeki her şeyle birlikte silinir. Ücretsiz devam etmek için süre dolmadan yedek al ve veritabanını yeniden aç.
- Render'ın ücretsiz sunucusu kullanılmayınca uyur, ilk istek yaklaşık bir dakika sürebilir.
- Sunucu diski kalıcı değildir: yorum fotoğrafları ve ses önbelleği yeniden başlatmada silinir.
- Kategoriler ve `backend/veri` içindeki şehirler ilk açılışta yüklenir; diğer mekânları yönetici ekler. Yeni şehir: `python -m app.osm_cek <plaka> <il>`, sonra dosyayı commit et. İşletmelerin açık olduğu yerinde doğrulanmadı, fiyat düzeyleri tahmindir. Veri © OpenStreetMap katkıcıları, ODbL. `python -m app.seed` verisi uydurmadır, gerçek kullanıcıya gösterilmemelidir.
- Web sürümünde çevrimdışı paket indirilemez.
