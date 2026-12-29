# RotaCepte Gereksinim Analizi ve Proje Kapsamı

## 1. Proje Amacı
**RotaCepte**, şehir içi ve kültürel gezilerde turistlerin dil bariyerini aşmasını sağlayan, yapay zekâ destekli saatlik gezi rotası üreten, konum duyarlı çok dilli sesli rehber ve çevrimdışı paket desteği sunan akıllı şehir rehberi platformudur.

## 2. Kullanıcı Rolleri
- **Turist (`turist`):** Mekân arama, AI rota üretme, sesli rehber dinleme, AI asistanla sohbet/çeviri, çevrimdışı paket indirme, yorum/puan/fotoğraf ekleme ve uygunsuz içerik raporlama.
- **İşletme Sahibi (`mod`):** Yalnızca sahibi olduğu mekânın çalışma saatlerini, spesiyallerini güncelleme ve yorumlara işletme yanıtı yazma.
- **Sistem Yöneticisi (`admin`):** Mekân ve ulaşım hatlarını yönetme, kullanıcı rollerini güncelleme, raporları inceleme ve yorumları gizleme/yayınlama.

## 3. Fonksiyonel Gereksinimler
1. **Kimlik ve KVKK:** Argon2 parola özetleme, JWT tabanlı oturum, zorunlu KVKK onay tarihi ve `DELETE /users/me` ile tek adımda tüm kişisel verilerin/fotoğrafların silinmesi.
2. **Keşif ve Ulaşım:** Kategori, bütçe segmenti, konum ve metin aramasıyla mekân listeleme ve yakın toplu taşıma duraklarını görüntüleme.
3. **AI Rota ve Sesli Rehber:** Gün sayısı, bütçe ve ilgi alanlarına göre yapılandırılmış JSON saatlik rota üretimi; mekân/dil bazında önbellekli sesli rehber (TTS) ve sesli soru-cevap (STT).
4. **Çevrimdışı Kullanım:** Üretilen rotanın ve mekân özetlerinin paket olarak indirilmesi ve internetsiz görüntülenmesi.
5. **Sosyal Etkileşim:** 1–5 puan, yorum, JPG/PNG (en fazla 5 MB) fotoğraf yükleme ve ortalama puanın otomatik güncellenmesi.

## 4. Fonksiyonel Olmayan Gereksinimler
- **Performans:** Mekân arama `< 1.5 sn`, AI sohbet `< 2.5 sn`, AI rota üretimi `< 5.0 sn`, çevrimdışı paket açılışı `< 1.0 sn`.
- **Kullanılabilirlik:** Yabancı turist senaryosunda en fazla 3 dokunuşla mekân/rota/AI erişimi, TR/EN çoklu dil desteği.
- **Güvenlik:** Rol tabanlı erişim kontrolü (`yetki.py`), kullanıcılar arası rota izolasyonu, sırların `.env` içinde tutulması.
