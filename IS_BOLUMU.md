# RotaCepte: İş Bölümü

| Ekip üyesi | Rol | Fazlar | Madde | Dosya |
| :--- | :--- | :--- | :--- | :--- |
| **İrem Nisa Öztürk** | Proje Yöneticisi, Sistem Analisti & Backend (Faz 5 ve 9) | Hazırlık ve yönetim, 5, 9 (backend), 10 | 28 | `Irem_Nisa_Ozturk_Gorevler.md` |
| **Büşra Kayapınar** | Veritabanı, Backend & AI Geliştirici | 1, 2, 3, 4 | 34 | `Busra_Kayapinar_Gorevler.md` |
| **Şevval Özer** | UI/UX Tasarımcı & Mobil Geliştirici | 6, 7, 8, 9 (mobil) | 20 | `Sevval_Ozer_Gorevler.md` |

## Çalışma sırası

Aynı satırdaki işler aynı anda yürür.

| Aşama | İrem | Büşra | Şevval |
| :--- | :--- | :--- | :--- |
| **1** | Repo, gereksinim analizi | Faz 1: veritabanı | Faz 6: mockup ve iskelet |
| **2** | İş akışları, KVKK metni | Faz 2 ve 3: kimlik, mekân API | Faz 6: keşif ekranları |
| **3** | Test senaryoları, Faz 1-3 testi | Faz 4: chatbot ve çeviri | Faz 7: harita ve duraklar |
| **4** | Faz 5: rota ve sesli rehber, Faz 4 ve 6 testi | Faz 5 PR incelemesi, Faz 1-4 hataları | Faz 7: geofencing |
| **5** | Faz 9: yorum ve admin API, rapor | Faz 9 PR incelemesi, Faz 1-4 hataları | Faz 7: çevrimdışı paket, Faz 8 |
| **6** | Faz 7-9 testi, Faz 5 ve 9 hataları, rapor | Faz 1-4 hataları | Faz 9: ekranlar |
| **7** | Faz 10: son test ve teslim, Faz 5 ve 9 hataları | Faz 1-4 hataları | Mobil hataları |

## Klasör sahipliği

| Yer | Sahibi |
| :--- | :--- |
| `docs/` (mockup, ER diyagramı ve `api/` hariç) | İrem |
| `backend/`, `docs/api/`, ER diyagramı | Büşra. Faz 5 ve 9 dosyalarını İrem ekler, ortak dosya ve tablo değişikliğini Büşra'ya sorar |
| `mobile/`, `docs/mockup/` | Şevval |

## Alınan kararlar

| Konu | Karar | İşlendiği yer |
| :--- | :--- | :--- |
| Backend | FastAPI, SQLAlchemy, Alembic | Faz 1 |
| Yorum ve puanlar | PostgreSQL. Puan ortalaması, moderasyon ve hesap silme tek veritabanında çözülür | Faz 1, 9 |
| Yorum fotoğrafları | Firebase Storage, yüklemeyi backend yapar | Faz 9 |
| Firestore | Kullanılmıyor. Yorum listesi anlık değil, 30 saniyede bir yenilenir | Faz 9 |
| Çalışma saatleri, spesiyaller, yorum raporları | Üç yardımcı tablo | Faz 1 |
| Yorum, işletme ve admin API'leri | Faz 9'un backend bölümü | Faz 9 |
