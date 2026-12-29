# ER Diyagramı

6 temel tablo (kullanicilar, kategoriler, mekanlar, yorum_puanlar, seyahat_rotalari, ulasim_hatlari) ve 3 yardımcı tablo (calisma_saatleri, spesiyaller, yorum_raporlari).

```mermaid
erDiagram
    kategoriler ||--o{ mekanlar : "içerir"
    kullanicilar |o--o{ mekanlar : "sahibidir"
    mekanlar ||--o{ calisma_saatleri : "açıktır"
    mekanlar ||--o{ spesiyaller : "sunar"
    mekanlar ||--o{ ulasim_hatlari : "ulaşılır"
    mekanlar ||--o{ yorum_puanlar : "alır"
    kullanicilar ||--o{ yorum_puanlar : "yazar"
    yorum_puanlar ||--o{ yorum_raporlari : "raporlanır"
    kullanicilar ||--o{ yorum_raporlari : "raporlar"
    kullanicilar ||--o{ seyahat_rotalari : "oluşturur"

    kullanicilar {
        int kullanici_id PK
        varchar ad_soyad
        varchar eposta UK "büyük/küçük harf duyarsız"
        varchar sifre_hash
        varchar tercih_dili
        varchar rol "turist, mod, admin"
        timestamptz kvkk_onay_tarihi
        timestamptz kayit_tarihi
    }
    kategoriler {
        int kategori_id PK
        varchar kategori_adi UK
        varchar modul_turu
        varchar ikon_kodu "boş olabilir"
    }
    mekanlar {
        int mekan_id PK
        int kategori_id FK
        int sahip_id FK "boş olabilir"
        varchar mekan_adi
        text aciklama "boş olabilir"
        varchar adres "boş olabilir"
        double enlem
        double boylam
        varchar fiyat_segmenti "1, 2, 3"
        varchar kapak_foto_url "boş olabilir"
        numeric ortalama_puan "yorumlardan hesaplanır"
        int yorum_sayisi "yorumlardan hesaplanır"
        varchar sesli_rehber_url "boş olabilir"
    }
    calisma_saatleri {
        int saat_id PK
        int mekan_id FK "gun ile birlikte tekil"
        smallint gun "1 Pazartesi - 7 Pazar"
        time acilis "kapalıysa boş"
        time kapanis "kapalıysa boş"
        boolean kapali_mi
    }
    spesiyaller {
        int spesiyal_id PK
        int mekan_id FK
        varchar ad
        varchar aciklama "boş olabilir"
        numeric fiyat "boş olabilir"
    }
    yorum_puanlar {
        int yorum_id PK
        int mekan_id FK "kullanici_id ile birlikte tekil"
        int kullanici_id FK
        smallint puan "1-5"
        text yorum_metni "boş olabilir"
        varchar foto_url "boş olabilir"
        timestamptz tarih
        varchar durum "yayinda, gizli"
        text isletme_yaniti "boş olabilir"
        timestamptz yanit_tarihi "boş olabilir"
    }
    yorum_raporlari {
        int rapor_id PK
        int yorum_id FK "raporlayan_id ile birlikte tekil"
        int raporlayan_id FK
        varchar sebep
        varchar durum "beklemede, incelendi"
        timestamptz tarih
    }
    seyahat_rotalari {
        int rota_id PK
        int kullanici_id FK
        varchar rota_basligi
        int gun_sayisi "1-30"
        varchar butce "1, 2, 3"
        varchar[] ilgi_alanlari
        jsonb ai_program_json
        boolean cevrimdisi_paket
        timestamptz olusturma_tarihi
    }
    ulasim_hatlari {
        int hat_id PK
        int mekan_id FK
        varchar arac_turu "otobus, metro, tren"
        varchar hat_kodu
        varchar durak_adi
        double durak_enlem
        double durak_boylam
        varchar aktarma_bilgisi "boş olabilir"
    }
```

## Silme kuralları

- Kullanıcı silinince yorumları, raporları ve rotaları silinir. Sahibi olduğu mekânlar kalır, `sahip_id` boşalır.
- Mekân silinince çalışma saatleri, spesiyalleri, yorumları ve ulaşım hatları silinir.
- Mekânı olan kategori silinemez.

## 3NF notu

`ortalama_puan` ve `yorum_sayisi`, yorumlardan hesaplanabilen değerlerdir. Listeleme hızlı olsun diye bilerek `mekanlar` tablosunda tutulur; her yorum değişikliğinde yeniden hesaplanır (Faz 9).
