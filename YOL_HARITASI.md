# RotaCepte - Token Dostu 10 Fazlık Geliştirme Yol Haritası

## Mimari Özet
- **Mobil İstemci:** Flutter (Dart - iOS / Android)
- **Backend:** Python (FastAPI)
- **Veritabanı & Kimlik Doğrulama:** PostgreSQL (3NF İlişkisel, yorumlar dahil), Firebase Storage (yalnızca fotoğraflar), JWT, bcrypt/Argon2
- **Yapay Zekâ & Ses:** Google Gemini API (RAG tabanlı), TTS & STT
- **Harita & Konum:** Google Maps API, OpenStreetMap (Çevrimdışı paketleme)

---

## Faz Özeti

| Faz | Odak Alanı | Kapsam ve Teknik Çıktılar |
| :--- | :--- | :--- |
| **Faz 1** | **Altyapı & Veritabanı** | Git repo kurulumu, Backend iskeleti, PostgreSQL üzerinde 3NF uyumlu 6 temel tablo (`Users`, `Categories`, `Places`, `Reviews`, `Routes`, `Transit`), 3 yardımcı tablo (`OpeningHours`, `Specials`, `ReviewReports`) ve seed veri yüklemesi. |
| **Faz 2** | **Kimlik & Rol Yönetimi (RBAC)** | E-posta/parola kaydı (`bcrypt`/`Argon2`), JWT oturum yapısı, dil tercihi kaydı ve 4 rol yetki katmanı (Misafir, Turist, İşletme/Mod, Admin). |
| **Faz 3** | **Mekân & Ulaşım Çekirdek API** | Konum tabanlı mekân arama, kategori (Gastronomi, Gezi, Bakım) + fiyat segmenti filtreleme (<1.5 sn yanıt) ve otobüs/metro/tren hatları uç noktaları. |
| **Faz 4** | **AI Chatbot & Çeviri Servisi** | Google Gemini API entegrasyonu, halüsinasyonu önlemek için yerel veritabanı kayıtlarıyla sınırlandırılmış (RAG) soru-cevap akışı ve anlık çoklu dil çevirisi. |
| **Faz 5** | **AI Rota & Sesli Rehber (TTS/STT)** | Gün sayısı, bütçe ve ilgi alanına göre JSON formatında kişiselleştirilmiş gezi programı üretimi + konum tetiklemeli çok dilli sesli anlatım servisi. |
| **Faz 6** | **Flutter İskeleti & Keşif Ekranları** | Tema/WCAG 2.1 AA kontrast kuralları, alt gezinme barı (`Keşfet`, `Harita`, `AI Asistan`, `Profil`), Ana Sayfa kart listesi ve Mekân Detay arayüzü. |
| **Faz 7** | **Harita, GPS & Çevrimdışı Mod** | Google Maps / OpenStreetMap entegrasyonu, toplu taşıma durak/aktarma çizimi, geofencing (yakınlık algılama) ve çevrimdışı paket indirme (<1 sn açılış). |
| **Faz 8** | **Mobil AI & Ses Entegrasyonu** | Flutter tarafında `+ AI Planla` akışı, 7/24 sohbet ekranı ve eller serbest gezi için TTS/STT sesli komut-anlatım bağlantıları. |
| **Faz 9** | **Sosyal Etkileşim & Yönetim** | 1-5 yıldız puanlama, yorum/fotoğraf yükleme (PostgreSQL + Firebase Storage), bunların API uç noktaları, işletme profili güncelleme ve Admin içerik/yorum moderasyon ekranları. |
| **Faz 10** | **Uçtan Uca Test & Teslim** | Çevrimdışı mod senaryoları, API yanıt süresi/rate-limit kontrolleri, KVKK aydınlatma/hesap silme doğrulaması ve final sunum/demo hazırlığı. |

---

## Token Tasarrufu Kuralları
1. **İzole Bağlam (Context):** Her faz için ayrı bir Git dalı (`feat/faz-1-db`, `feat/faz-2-auth` vb.) açın ve AI asistanına yalnızca o fazın `TODO_FAZ_X.md` dosyasını verin.
2. **Sözleşme Önce (Contract-First):** Faz 3, 4 ve 5 tamamlandığında OpenAPI/Swagger JSON çıktısını kaydedin. Faz 6-8'de Flutter arayüzünü yazdırırken backend kaynak kodları yerine sadece bu JSON sözleşmesini referans gösterin.
3. **Paralel Geliştirme:** Backend/AI fazları (Faz 1-5) ile statik Flutter arayüz iskeleti (Faz 6) eşzamanlı yürütülebilir.
