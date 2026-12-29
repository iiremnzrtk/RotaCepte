# Büşra Kayapınar: Veritabanı, Backend & AI Geliştirici

| Sıra | Faz | Dal | Bitince |
| :--- | :--- | :--- | :--- |
| 1 | Faz 1: Altyapı ve veritabanı | `feat/faz-1-db` | Faz 2'ye geç |
| 2 | Faz 2: Kimlik ve roller | `feat/faz-2-auth` | Faz 3'e geç |
| 3 | Faz 3: Mekân ve ulaşım API | `feat/faz-3-places-transit` | `openapi.json` yükle, Şevval'e (Faz 7 duraklar) ve İrem'e (Faz 9) haber ver |
| 4 | Faz 4: AI chatbot ve çeviri | `feat/faz-4-ai-chat` | `openapi.json` güncelle, İrem'e (Faz 5) ve Şevval'e (Faz 8) haber ver |

Bu fazlar birbirine bağlı, sırayla ilerle. Faz 5 ve Faz 9'un backend bölümü İrem'dedir ve senin kodunun üstüne yazılır, bu yüzden biten fazı bekletmeden `main`'e al. İrem'in Faz 5 ve 9 PR'larını sen incele. Faz 10'da Faz 1-4 hatalarını sen kapatırsın.

**Kurallar:** `.env`, API anahtarları ve parolalar GitHub'a girmez. Herkes kendi hesabıyla commit atar. Yapay zekâ asistanına bütün dosyayı değil, yalnızca üzerinde çalıştığın fazın bölümünü ver.


---

## Faz 1: Altyapı & Veritabanı (`feat/faz-1-db`)

### Hedef
Proje dizin yapısını kurmak, backend iskeletini ayağa kaldırmak ve PostgreSQL üzerinde 3NF uyumlu 6 temel ve 3 yardımcı tabloyu oluşturmak.

### Bağlam Sınırı (AI Oturumu İçin)
- Yalnızca veritabanı şeması ve ORM modelleri üzerinde çalış.
- Frontend veya AI servisleri hakkında kod üretme.

### Yapılacaklar (Checklist)
- [x] İrem'in açtığı repoda `.gitignore` dosyasını Python projesine göre tamamla.
- [x] ER diyagramını çiz ve `docs/er-diyagrami` olarak ekle (ekip tablosundaki görev).
- [x] FastAPI proje iskeletini (`backend/app/`: `models`, `schemas`, `routers`, `services`) ve `.env.example` yapısını kur.
- [x] PostgreSQL bağlantısını SQLAlchemy ile yapılandır, tablo değişiklikleri için Alembic kur.
- [x] `KULLANICILAR (Users)` tablosunu oluştur (`kullanici_id`, `ad_soyad`, `eposta`, `sifre_hash`, `tercih_dili`, `rol`, `kvkk_onay_tarihi`, `kayit_tarihi`). `rol` değerleri: `turist`, `mod`, `admin`. Misafir, giriş yapmamış kullanıcıdır, tabloda tutulmaz.
- [x] `KATEGORILER (Categories)` tablosunu oluştur (`kategori_id`, `kategori_adi`, `modul_turu`, `ikon_kodu`).
- [x] `MEKANLAR (Places)` tablosunu oluştur (`mekan_id`, `kategori_id`, `sahip_id`, `mekan_adi`, `aciklama`, `adres`, `enlem`, `boylam`, `fiyat_segmenti`, `kapak_foto_url`, `ortalama_puan`, `yorum_sayisi`, `sesli_rehber_url`). `sahip_id` işletme sahibinin `kullanici_id` değeridir, boş olabilir.
- [x] `CALISMA_SAATLERI (OpeningHours)` tablosunu oluştur (`saat_id`, `mekan_id`, `gun`, `acilis`, `kapanis`, `kapali_mi`).
- [x] `SPESIYALLER (Specials)` tablosunu oluştur (`spesiyal_id`, `mekan_id`, `ad`, `aciklama`, `fiyat`).
- [x] `YORUM_PUANLAR (Reviews)` tablosunu oluştur (`yorum_id`, `mekan_id`, `kullanici_id`, `puan`, `yorum_metni`, `foto_url`, `tarih`, `durum`, `isletme_yaniti`, `yanit_tarihi`). `durum`: `yayinda` veya `gizli`. Bir kullanıcı bir mekâna tek yorum yazabilir.
- [x] `YORUM_RAPORLARI (ReviewReports)` tablosunu oluştur (`rapor_id`, `yorum_id`, `raporlayan_id`, `sebep`, `durum`, `tarih`).
- [x] `SEYAHAT_ROTALARI (Routes)` tablosunu oluştur (`rota_id`, `kullanici_id`, `rota_basligi`, `gun_sayisi`, `butce`, `ilgi_alanlari`, `ai_program_json`, `cevrimdisi_paket`, `olusturma_tarihi`).
- [x] `ULASIM_HATLARI (Transit)` tablosunu oluştur (`hat_id`, `mekan_id`, `arac_turu`, `hat_kodu`, `durak_adi`, `durak_enlem`, `durak_boylam`, `aktarma_bilgisi`).
- [x] Test amaçlı örnek (seed) kategori, mekân (çalışma saati ve spesiyallerle) ve ulaşım hattı verilerini ekle.

---

## Faz 2: Kimlik & Rol Yönetimi - RBAC (`feat/faz-2-auth`)

### Hedef
Güvenli kullanıcı kayıt/giriş altyapısını, dil tercihini ve rol tabanlı erişim kontrolünü (RBAC) tamamlamak.

### Bağlam Sınırı (AI Oturumu İçin)
- Yalnızca `Users` modeli ve `auth` router/controller dosyalarını bağlama ekle.

### Yapılacaklar (Checklist)
- [x] Parola hashleme servisini (`bcrypt` veya `Argon2`) yaz.
- [x] `POST /auth/register` uç noktasını oluştur (ad_soyad, eposta, parola, tercih_dili, kvkk_onay). Onay yoksa kaydı reddet, rol her zaman `turist` olsun.
- [x] `POST /auth/login` uç noktasını ve JWT token üretimini oluştur.
- [x] `GET /users/me` profil uç noktasını ekle.
- [x] Kullanıcı dil tercihi güncelleme uç noktasını (`PATCH /users/me/language`) ekle.
- [x] Rol tabanlı yetkilendirme middleware/dependency katmanını kur (`misafir`, `turist`, `mod`, `admin`). `mod` yalnızca `sahip_id` değeri kendisi olan mekânı yönetebilsin.
- [x] İlk admin hesabını `.env` bilgileriyle açan betiği ve `PATCH /admin/users/{kullanici_id}/role` uç noktasını (yalnızca admin) yaz.
- [x] KVKK kapsamında hesap ve veri silme uç noktasını (`DELETE /users/me`) ekle. Kullanıcının rota, yorum ve raporları da silinsin, puan ortalamaları yeniden hesaplansın, sahip olduğu mekânların `sahip_id` alanı boşalsın.

---

## Faz 3: Mekân & Ulaşım Çekirdek API (`feat/faz-3-places-transit`)

### Hedef
Konum tabanlı mekân arama, filtreleme ve toplu taşıma rehberi uç noktalarını yüksek performansla (<1.5 sn) sunmak.

### Bağlam Sınırı (AI Oturumu İçin)
- Yalnızca `Places`, `OpeningHours`, `Specials`, `Categories` ve `Transit` tablolarını bağlama ekle.

### Yapılacaklar (Checklist)
- [x] `GET /categories` uç noktasını yaz (Gastronomi, Gezi & Kültür, Kişisel Bakım).
- [x] `GET /places` konum (enlem/boylam + yarıçap), kategori, bütçe segmenti (`1`, `2`, `3`) ve anahtar kelime filtreli arama uç noktasını yaz.
- [x] Sorgu performansını optimize et (<1.5 sn yanıt süresi): `enlem`, `boylam`, `kategori_id` ve `fiyat_segmenti` için indeks, sonuçlarda sayfalama.
- [x] `GET /places/{mekan_id}` detay uç noktasını yaz (mekân bilgileri + çalışma saatleri + spesiyaller + ortalama puan + bağlı `ULASIM_HATLARI` listesi).
- [x] `GET /transit/route` hedef mekâna göre otobüs, metro, tren hat ve aktarma bilgilerini dönen servisi yaz.
- [x] Faz sonunda OpenAPI/Swagger JSON şemasını `docs/api/openapi.json` olarak dışa aktar.

---

## Faz 4: AI Chatbot & Çeviri Servisi (`feat/faz-4-ai-chat`)

### Hedef
Google Gemini API ile veritabanı kayıtlarına dayalı (RAG) 7/24 turist asistanı ve anlık dil çevirisi geliştirmek.

### Bağlam Sınırı (AI Oturumu İçin)
- Yalnızca Gemini API istemcisi ve mekân/ulaşım okuma servisini bağlama ekle.

### Yapılacaklar (Checklist)
- [x] Google Gemini API istemci modülünü yapılandır.
- [x] Halüsinasyonu önlemek için kullanıcının konumuna ve sorusuna uygun yerel veritabanı mekân/ulaşım kayıtlarını çeken bağlam (RAG) fonksiyonunu yaz.
- [ ] `POST /ai/chat` uç noktasını geliştir (ortalama <2.5 sn yanıt hedefi, kaynak mekân referanslı öneri).
- [x] `POST /ai/translate` anlık yazılı/sesli metin çeviri uç noktasını (`tercih_dili` destekli) ekle.
- [x] İstek hız sınırlaması (rate limiting) ve hata yakalama katmanını ekle.
- [x] `docs/api/openapi.json` dosyasını güncelle.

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
git switch -c feat/faz-1-db
# ... işi yap, bu dosyada biten maddeleri [x] yap ...
git add .
git commit -m "Faz 1: veritabanı tabloları"
git push -u origin feat/faz-1-db
```

Sonra GitHub'da **Compare & pull request** ile PR aç. Onaydan sonra **Merge** et, sonraki faz için dal adını değiştirip tekrarla.
