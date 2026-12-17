-- ============================================================================
-- ROTACEPTE — AKILLI ŞEHİR REHBERİ VE İNTERAKTİF TURİST ASİSTANI
-- Veritabanı Başlangıç Şeması (3NF İlişkisel Model)
-- Ekip: İrem Nisa Öztürk, Büşra Kayapınar, Şevval Özer
-- ============================================================================

CREATE DATABASE IF NOT EXISTS rotacepte_db
CHARACTER SET utf8mb4
COLLATE utf8mb4_unicode_ci;

USE rotacepte_db;

-- ----------------------------------------------------------------------------
-- 1. KATEGORILER (Categories)
-- Gastronomi, Gezi & Kültür, Kişisel Bakım vb. modül kategorileri
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS KATEGORILER (
    kategori_id INT AUTO_INCREMENT PRIMARY KEY,
    kategori_adi VARCHAR(60) NOT NULL,
    modul_turu VARCHAR(50) NOT NULL, -- örn: 'gastronomi', 'gezi_kultur', 'kisisel_bakim'
    ikon_kodu VARCHAR(40),
    aciklama VARCHAR(255),
    aktif_mi BOOLEAN DEFAULT TRUE,
    CONSTRAINT uq_kategori_adi UNIQUE (kategori_adi)
);

-- ----------------------------------------------------------------------------
-- 2. KULLANICILAR (Users)
-- Rol tabanlı erişim (turist, mod, admin) ve KVKK uyumlu temel profil bilgileri
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS KULLANICILAR (
    kullanici_id INT AUTO_INCREMENT PRIMARY KEY,
    ad_soyad VARCHAR(100) NOT NULL,
    eposta VARCHAR(150) NOT NULL,
    sifre_hash VARCHAR(255) NOT NULL, -- bcrypt / Argon2 hash değeri
    tercih_dili VARCHAR(10) NOT NULL DEFAULT 'tr', -- 'tr', 'en', 'de' vb.
    rol ENUM('turist', 'mod', 'admin') NOT NULL DEFAULT 'turist',
    hesap_aktif_mi BOOLEAN DEFAULT TRUE,
    kayit_tarihi DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    son_giris_tarihi DATETIME NULL,
    CONSTRAINT uq_kullanici_eposta UNIQUE (eposta)
);

-- ----------------------------------------------------------------------------
-- 3. MEKANLAR (Places)
-- Restoran, kafe, müze, piknik alanı, berber/kuaför ve sesli rehber kayıtları
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS MEKANLAR (
    mekan_id INT AUTO_INCREMENT PRIMARY KEY,
    kategori_id INT NOT NULL,
    mekan_adi VARCHAR(150) NOT NULL,
    sehir VARCHAR(80) NOT NULL,
    adres VARCHAR(255),
    enlem_boylam VARCHAR(60) NOT NULL, -- örn: '41.6818,32.2393'
    fiyat_segmenti ENUM('1', '2', '3') NOT NULL DEFAULT '2', -- 1: Ekonomik, 2: Orta, 3: Üst Segment
    calisma_saatleri VARCHAR(100),
    spesiyal_bilgi VARCHAR(255),
    ortalama_puan DECIMAL(2,1) NOT NULL DEFAULT 0.0,
    sesli_rehber_url VARCHAR(500),
    sesli_rehber_metni TEXT,
    olusturulma_tarihi DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_mekan_kategori FOREIGN KEY (kategori_id)
        REFERENCES KATEGORILER(kategori_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,
    CONSTRAINT chk_mekan_puan CHECK (ortalama_puan >= 0.0 AND ortalama_puan <= 5.0)
);

-- ----------------------------------------------------------------------------
-- 4. YORUM_PUANLAR (Reviews)
-- Kullanıcıların 1-5 arası puanları, yorumları ve fotoğraf bağlantıları
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS YORUM_PUANLAR (
    yorum_id INT AUTO_INCREMENT PRIMARY KEY,
    mekan_id INT NOT NULL,
    kullanici_id INT NOT NULL,
    puan INT NOT NULL,
    yorum_metni TEXT,
    foto_url VARCHAR(500),
    onay_durumu ENUM('beklemede', 'onaylandi', 'reddedildi') NOT NULL DEFAULT 'onaylandi',
    tarih DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_yorum_mekan FOREIGN KEY (mekan_id)
        REFERENCES MEKANLAR(mekan_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT fk_yorum_kullanici FOREIGN KEY (kullanici_id)
        REFERENCES KULLANICILAR(kullanici_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT chk_yorum_puan CHECK (puan BETWEEN 1 AND 5)
);

-- ----------------------------------------------------------------------------
-- 5. SEYAHAT_ROTALARI (Routes)
-- Yapay zekâ tarafından oluşturulan günlük gezi planları ve çevrimdışı paketler
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS SEYAHAT_ROTALARI (
    rota_id INT AUTO_INCREMENT PRIMARY KEY,
    kullanici_id INT NOT NULL,
    sehir VARCHAR(80) NOT NULL,
    rota_basligi VARCHAR(150) NOT NULL,
    gun_sayisi INT NOT NULL,
    butce_seviyesi ENUM('1', '2', '3') DEFAULT '2',
    ilgi_alanlari VARCHAR(255), -- örn: 'gastronomi,tarih,doga'
    ai_program_json LONGTEXT, -- Günlük saatlik plan JSON çıktısı
    cevrimdisi_paket BOOLEAN NOT NULL DEFAULT FALSE,
    olusturulma_tarihi DATETIME NOT NULL DEFAULT CURRENT_TIMESTAMP,
    CONSTRAINT fk_rota_kullanici FOREIGN KEY (kullanici_id)
        REFERENCES KULLANICILAR(kullanici_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    CONSTRAINT chk_gun_sayisi CHECK (gun_sayisi >= 1 AND gun_sayisi <= 30)
);

-- ----------------------------------------------------------------------------
-- 6. ULASIM_HATLARI (Transit)
-- Mekânlara ulaşım sağlayan otobüs, metro, tramvay/tren ve aktarma bilgileri
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS ULASIM_HATLARI (
    hat_id INT AUTO_INCREMENT PRIMARY KEY,
    mekan_id INT NOT NULL,
    arac_turu ENUM('otobus', 'metro', 'tren') NOT NULL,
    hat_kodu VARCHAR(30) NOT NULL,
    durak_adi VARCHAR(100) NOT NULL,
    yurume_suresi_dk INT DEFAULT 5,
    aktarma_bilgisi VARCHAR(255),
    CONSTRAINT fk_ulasim_mekan FOREIGN KEY (mekan_id)
        REFERENCES MEKANLAR(mekan_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
);

-- ----------------------------------------------------------------------------
-- İNDEKSLER (Arama ve konum/kategori sorgularını hızlandırmak için)
-- ----------------------------------------------------------------------------
CREATE INDEX idx_mekanlar_kategori ON MEKANLAR(kategori_id);
CREATE INDEX idx_mekanlar_sehir_puan ON MEKANLAR(sehir, ortalama_puan);
CREATE INDEX idx_yorumlar_mekan ON YORUM_PUANLAR(mekan_id);
CREATE INDEX idx_rotalar_kullanici ON SEYAHAT_ROTALARI(kullanici_id);
CREATE INDEX idx_ulasim_mekan ON ULASIM_HATLARI(mekan_id);

-- ----------------------------------------------------------------------------
-- BAŞLANGIÇ ÖRNEK VERİLERİ (Test
