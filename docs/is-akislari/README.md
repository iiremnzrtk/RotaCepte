# RotaCepte İş Akışları

## 1. Kayıt ve KVKK Onay Akışı

```mermaid
flowchart LR
    A["Kayıt Ekranı"] --> B{"KVKK Onayı Verildi mi?"}
    B -- Hayır --> C["Kayıt Engellenir (422)"]
    B -- Evet --> D["Argon2 Hash + kvkk_onay_tarihi Kaydı"]
    D --> E["JWT Token ile Oturum Açılır"]
```

## 2. Mekân Arama Akışı

```mermaid
flowchart LR
    A["Keşif Ekranı"] --> B["GET /places (kategori, bütçe, arama, konum)"]
    B --> C["Mekân Listesi + Ortalama Puan"]
    C --> D["Mekân Detayı + Ulaşım Durakları"]
```

## 3. AI Rota Üretimi ve Çevrimdışı Paket Akışı

```mermaid
flowchart LR
    A["Gün, Bütçe, İlgi Alanları"] --> B["POST /ai/routes/generate"]
    B --> C["Saatlik JSON Program + seyahat_rotalari Kaydı"]
    C --> D["GET /routes/{id}?download=true"]
    D --> E["Yerel Çevrimdışı Paket (Uçak Modunda Erişim)"]
```

## 4. Yorum, Puanlama ve Raporlama Akışı

```mermaid
flowchart LR
    A["Turist Yorum + Puan"] --> B["POST /places/{id}/reviews"]
    B --> C["puanlari_yenile() ile Ortalama Puan Güncellenir"]
    C --> D["İsteğe Bağlı JPG/PNG Fotoğraf (<= 5 MB)"]
    C --> E["Raporlama -> Admin İncelemesi (gizle/yayınla)"]
```
