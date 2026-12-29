# RotaCepte Uçtan Uca (E2E) Test Senaryoları ve Doğrulama Matrisi

## 1. Performans Test Senaryoları

| Test ID | Senaryo | Hedef Süre | Doğrulama Yöntemi |
| :--- | :--- | :--- | :--- |
| PERF-01 | Mekân arama ve filtreleme (`GET /places`) | `< 1.5 sn` | API yanıt süresi ölçümü |
| PERF-02 | AI chatbot / çeviri yanıtı (`POST /ai/chat`) | `< 2.5 sn` | API yanıt süresi ölçümü |
| PERF-03 | AI saatlik rota üretimi (`POST /ai/routes/generate`) | `< 5.0 sn` | `test_faz10_e2e_qa.py` + canlı API ölçümü |
| PERF-04 | Çevrimdışı paket açılışı ve önbellekten okuma (`GET /routes/{id}?download=true` + mobil `PackStore`) | `< 1.0 sn` | `test_faz10_e2e_qa.py` + `mobile/test/offline_test.dart` |

## 2. Kullanılabilirlik Test Senaryoları (Yabancı Turist - En Fazla 3 Dokunuş)

| Test ID | Akış | Adım Sayısı | Beklenen Sonuç |
| :--- | :--- | :--- | :--- |
| UX-01 | Dil seçimi sonrası restoran/mekân erişimi | 1: Dil seç / Ana ekran -> 2: Kategori/Keşif -> 3: Mekân detayı | En fazla 3 dokunuşla mekân detayına ulaşılır. |
| UX-02 | AI rota oluşturma ekranına erişim | 1: Ana ekran -> 2: Rota/Planlayıcı sekmesi -> 3: Rota üret | En fazla 3 dokunuşla rota üretimi başlatılır. |
| UX-03 | AI asistan / sesli rehber erişimi | 1: Ana ekran -> 2: Mekân/Harita -> 3: Sesli rehber / AI sor | En fazla 3 dokunuşla sesli rehber veya AI asistan açılır. |

## 3. Çevrimdışı Mod (Uçak Modu) Saha Testleri

1. **Paket İndirme:** Kullanıcı `GET /routes/{rota_id}?download=true` ile rotayı ve mekân özetlerini indirir; mobil tarafta `OfflineController` paketi yerel depolamaya kaydeder.
2. **Uçak Modu Geçişi:** Ağ bağlantısı kesilir (uçak modu).
3. **Çevrimdışı Erişim Doğrulaması:**
   - İndirilen rota programı, mekân koordinatları ve çalışma saatleri internet olmadan görüntülenir.
   - Önbelleğe alınmış sesli rehber dosyası (`GET /places/{mekan_id}/audio-guide/file`) ve çevrimdışı harita bölgesi açılır (`< 1 sn`).

## 4. KVKK ve Güvenlik Test Senaryoları

| Test ID | Senaryo | Beklenen Sonuç |
| :--- | :--- | :--- |
| KVKK-01 | Kayıt sırasında KVKK Aydınlatma Metni onayı | `kvkk_onay_tarihi` zorunlu olarak kaydedilir; onaysız kayıt reddedilir. |
| KVKK-02 | Rota erişim izolasyonu | Kullanıcı `GET /routes/{rota_id}` ile başka kullanıcının rotasını açmaya çalışırsa `403 Forbidden` alır. |
| KVKK-03 | Hesap ve veri silme (`DELETE /users/me`) | Kullanıcı kaydı, rotaları, yorumları, raporları ve depolamadaki yorum fotoğrafları kalıcı olarak silinir; mekân puan ortalamaları yenilenir. |
| SEC-01 | Yorum fotoğrafı yükleme sınırı (`POST /reviews/{id}/photo`) | Yalnızca JPG/PNG kabul edilir; `> 5 MB` dosyalar `413` ile reddedilir. |
| SEC-02 | Rol tabanlı yetkilendirme | Turist/Mod rolleri `/admin/*` uç noktalarına erişemez (`403 Forbidden`). |
