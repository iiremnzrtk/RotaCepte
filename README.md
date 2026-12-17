# RotaCepte — Akıllı Şehir Rehberi ve İnteraktif Turist Asistanı

**RotaCepte**, yeni bir şehre seyahat eden yerli ve yabancı turistlerin, dijital göçebelerin ve şehir içi gezginlerin ihtiyaçlarını tek bir mobil platformda birleştiren akıllı şehir rehberi ve etkileşimli asistan projesidir. Yeme-içmeden kültürel mekânlara, toplu taşıma ve rota önerilerinden konum duyarlı sesli rehberliğe ve 7/24 yapay zekâ desteğine kadar kapsamlı bir deneyim sunmayı hedefler.

---

## Proje Ekibi ve Görev Dağılımı

| Ekip Üyesi | Rol | Sorumluluk Alanları |
| :--- | :--- | :--- |
| **İrem Nisa Öztürk** | Proje Yöneticisi & Sistem Analisti | Gereksinim analizi, kapsam yönetimi, iş akışı kurgusu, test senaryoları ve akademik rapor dokümantasyonu |
| **Büşra Kayapınar** | Veritabanı, Backend & AI Geliştirici | ER diyagramı, ilişkisel veritabanı tabloları, API uç noktaları, Gemini AI chatbot ve sesli rehber entegrasyonu |
| **Şevval Özer** | UI/UX Tasarımcı & Mobil Geliştirici | Kullanıcı arayüzü (mockup) tasarımları, erişilebilirlik uyumu ve Flutter cross-platform mobil uygulama geliştirme |

---

## Çözülen Problemler ve Temel Özellikler (MVP — Sürüm 1.0)

Dağınık harita/rehber uygulamaları, ulaşım aktarma karmaşası, gözden kaçan yerel noktalar, acil kişisel bakım ihtiyaçları ve anlık sesli/yazılı rehber eksikliği gibi sorunlara karşı aşağıdaki modüller planlanmıştır:

* **Rol Tabanlı Kullanıcı Sistemi:** Turist/Standart Kullanıcı, İşletme Sahibi/İçerik Moderatörü ve Sistem Yöneticisi (Admin) rolleriyle kimlik doğrulama ve yetkilendirme.
* **Gastronomi & Restoran Modülü:** Konum bazlı sıralama, öğün/spesiyal önerileri ve bütçe segmenti filtreleme.
* **Gezi, Kültür & Doğa Modülü:** Simge yapılar, müzeler, mevsimsel rotalar ve otobüs/metro/tren toplu taşıma rehberi.
* **Kişisel Hizmetler Modülü:** Yakındaki berber, kuaför ve bakım salonlarını puan ve yorumlarla listeleme.
* **Konum Duyarlı Sesli Rehber (Voice Guide):** Tarihi ve kültürel noktalara yaklaşıldığında otomatik veya tek dokunuşla sesli anlatım.
* **7/24 İnteraktif AI Chatbot & Çeviri:** Anlık soru-cevap, mekân/rota önerisi ve çoklu dil çeviri desteği.
* **Kişiselleştirilmiş AI Rota Planlayıcı & Çevrimdışı Mod:** Kalınacak gün sayısına, bütçeye ve ilgi alanlarına göre gezi programı oluşturma ve internet bağlantısı olmadan kullanılabilen çevrimdışı paket kaydetme.
* **Sosyal Etkileşim:** 1–5 yıldız puanlama, yorum yazma ve fotoğraf paylaşımı.

---

## Teknik Mimari ve Kullanılan Teknolojiler

* **Mobil İstemci:** Flutter (Dart — Cross-Platform iOS & Android)
* **Backend & API:** Python (FastAPI / Flask) veya Node.js ile RESTful API mimarisi
* **Yapay Zekâ & Ses:** Google Gemini API, TTS (Metinden Sese) ve STT (Sesten Metne) servisleri
* **Harita & Konum:** Google Maps API ve OpenStreetMap
* **Veritabanı & Güvenlik:** PostgreSQL (3NF ilişkisel model), Firebase Firestore, JWT oturum yönetimi, bcrypt/Argon2 parola hashleme ve HTTPS/TLS

---

## Veritabanı Yapısı (Özet)

Sistem; **KULLANICILAR**, **KATEGORILER**, **MEKANLAR**, **YORUM_PUANLAR**, **SEYAHAT_ROTALARI** ve **ULASIM_HATLARI** tabloları üzerine kurgulanmış ilişkisel veri modeline dayanır.

---

## 12 Haftalık Geliştirme Planı

1. **Problem Tanımı ve Gereksinim Analizi (Hafta 1–2):** Kapsam, paydaş ve modül gereksinimlerinin belirlenmesi.
2. **Sistem Analizi ve UI/UX Mockup Tasarımı (Hafta 3–4):** Use Case diyagramları, akışlar ve mobil ekran tasarımları.
3. **Veritabanı Tasarımı ve Kurulumu (Hafta 4–5):** ER diyagramı, PostgreSQL ve Firebase veri modellerinin oluşturulması.
4. **Backend API, AI Chatbot ve Sesli Rehber (Hafta 6–9):** API uç noktaları, Gemini entegrasyonu, sesli rehber ve rota planlayıcı.
5. **Mobil Arayüz (Flutter) ve Harita Entegrasyonu (Hafta 8–11):** Ekran kodlaması, harita servisleri ve çevrimdışı mod.
6. **Test, Hata Düzeltme ve Raporlama (Hafta 11–12):** Konum/saha testleri, çoklu dil ve çevrimdışı kontroller, final dokümantasyonu.

---

## Gizlilik ve Etik Yaklaşım (KVKK)

Platformda veri minimizasyonu ilkesi uygulanır; GPS konum verileri yalnızca yakındaki mekân ve sesli rehber önerileri üretmek amacıyla anlık işlenir ve kullanıcıların geçmiş konum hareketleri kalıcı olarak izlenmez.

---

## Kurum ve Ders Bilgisi

* **Kurum:** T.C. Bartın Üniversitesi — Elektrik ve Otomasyon Bölümü / Yapay Zekâ Operatörlüğü Programı
* **Ders:** Proje Çalışmaları
```[cite: 1]

Bunu kaydettikten sonra 4. ve 5. adımlarla dosyalarınızı yükleyip düzenli commit'lerinizi yapmaya başlayabilirsiniz[cite: 2]. İsterseniz Büşra veya Şevval'in ilk yükleyeceği başlangıç dosyaları (örneğin temel `schema.sql` veya Flutter iskelet yapısı) için de hazır taslak çıkarabilirim.
