# İrem Nisa Öztürk: Proje Yöneticisi, Sistem Analisti & Backend (Faz 5 ve 9)

| Sıra | İş | Başlamak için gereken |
| :--- | :--- | :--- |
| 1 | Repo, gereksinim analizi, iş akışları, KVKK metni | Yok |
| 2 | Test senaryoları ve biten fazların denenmesi | Her fazın PR'ı |
| 3 | Faz 5: AI rota ve sesli rehber (`feat/faz-5-ai-route-voice`) | Büşra'nın Faz 1-4'ü `main`'de olmalı |
| 4 | Faz 9: Yorum, işletme ve admin API (`feat/faz-9-social-admin`) | Büşra'nın Faz 1-3'ü `main`'de olmalı |
| 5 | Faz 10: Uçtan uca test, KVKK ve teslim | Bütün fazlar |

Faz 5 bitince Şevval'e haber ver (Faz 7 ve 8 bunu bekliyor), Faz 9 bitince de (Faz 9 ekranları). Faz 4 gecikirse Faz 9'u öne alabilirsin. Kendi PR'larını Büşra inceler. Faz 10'da Faz 5 ve 9 hatalarını sen kapatırsın.

**Kurallar:** `.env`, API anahtarları ve parolalar GitHub'a girmez. Herkes kendi hesabıyla commit atar. Yapay zekâ asistanına bütün dosyayı değil, yalnızca üzerinde çalıştığın fazın bölümünü ver.


---

## Hazırlık ve Proje Yönetimi

Bu bölüm yol haritasında yok, ekip tablosundaki görevlerden çıkarıldı.

- [ ] GitHub'da repoyu aç, Büşra ve Şevval'i davet et (aşağıdaki adımlar).
- [ ] Gereksinim analizini ve proje kapsamını yaz: `docs/gereksinim-analizi.md` (dal: `docs/gereksinim-analizi`).
- [ ] Kayıt, mekân arama, AI rota, çevrimdışı kullanım ve yorum için iş akışlarını çiz: `docs/is-akislari/` (dal: `docs/is-akislari`).
- [ ] KVKK Aydınlatma Metni taslağını yaz: `docs/kvkk-aydinlatma-metni.md` (dal: `docs/kvkk-metni`). Şevval'in kayıt ekranı bunu bekliyor.
- [ ] Faz 1-9 için test senaryolarını yaz: `docs/test-senaryolari.md` (dal: `docs/test-senaryolari`).
- [ ] Her faz bitince PR'ı bu senaryolara göre dene, sonra onayla (Faz 5 ve 9 PR'larını Büşra onaylar).
- [ ] Akademik raporu fazlar ilerledikçe yaz, sona bırakma: `docs/rapor/` (dal: `docs/rapor`).

---

## Antigravity ile çalışma (Faz 5 ve 9)

1. Büşra'nın gereken fazları birleşince `git switch main` ve `git pull` yap, sonra fazın dalını aç.
2. Antigravity'de `rotacepte` klasörünün tamamını aç. Yalnızca `backend/` açılırsa `docs/api/openapi.json` görünmez.
3. Her faz için yeni bir sohbet başlat. Fazın sonundaki komutu, altına o fazın bölümünü ekleyerek yapıştır.
4. Önce planı oku. Yeni tablo veya klasör öneriyorsa Büşra'ya sor, tablolar Faz 1'de tanımlandı.
5. Maddeleri küçük parçalar hâlinde yaptır. Her parçadan sonra backend'i çalıştırıp `/docs` sayfasında uç noktayı dene.
6. Commit'ten önce değişen dosyalara bak: `.env`, Gemini anahtarı veya Firebase servis hesabı dosyası olmamalı.
7. Commit ve push'u kendi hesabınla sen yap.

**Senin hazırlaman gerekenler:** Gemini API anahtarı (Faz 4'te Büşra aldıysa aynı `.env` değişkeni), seçilen TTS/STT servisinin anahtarı ve Faz 9 için Firebase projesi ile Storage. Bunları Antigravity sohbetine yapıştırma, `.env` dosyasına kendin yaz.

---

## Faz 5: AI Rota Planlayıcı & Sesli Rehber (`feat/faz-5-ai-route-voice`)

### Hedef
Kişiselleştirilmiş günlük gezi rotası üretimi ve konum duyarlı çok dilli sesli anlatım servislerini tamamlamak.

### Bağlam Sınırı (AI Oturumu İçin)
- Yalnızca `Routes` modeli, Gemini yapılandırılmış çıktı (JSON) şeması ve TTS/STT servisini bağlama ekle.

### Yapılacaklar (Checklist)
- [ ] `POST /ai/routes/generate` uç noktasını yaz (gün sayısı, bütçe, ilgi alanları -> saatlik JSON seyahat programı).
- [ ] Üretilen rotayı `SEYAHAT_ROTALARI` tablosuna kaydetme ve `GET /routes/{rota_id}` ile çevrimdışı paket formatında indirme desteğini ekle.
- [ ] `GET /routes` ile kullanıcının kendi rotalarını listele. Kullanıcı başkasının rotasını açamasın.
- [ ] Tarihi/kültürel mekânlar için konum duyarlı sesli rehber metni/ses dosyası (`TTS`) uç noktasını (`GET /places/{mekan_id}/audio-guide?lang=...`) yaz. Üretilen sesi mekân ve dil bazında sakla, aynı isteği yeniden üretme.
- [ ] Sesli soru-cevap için `STT` (konuşmadan metne) entegrasyon uç noktasını (`POST /ai/stt`) hazırla.
- [ ] Güncel OpenAPI JSON sözleşmesini `docs/api/openapi.json` olarak kaydet.

### Antigravity'ye verilecek komut
```text
RotaCepte projesinde yalnızca Faz 5'i yapacaksın. Görev bölümü aşağıda.
Önce backend/app içindeki models, schemas, routers ve services klasörlerini
incele, var olan yapıya uy ve aynı işi yapan kodu yeniden yazma.
Gemini istemcisi ve hız sınırlaması Faz 4'te yazıldı, onları kullan.
Bölümdeki "Bağlam Sınırı" dışına çıkma, mobile/ klasörüne dokunma.
API anahtarlarını koda yazma, .env'den oku. Yeni değişkenleri değersiz
olarak .env.example dosyasına ekle.
Önce kısa bir plan çıkar ve onayımı bekle. Sonra maddeleri sırayla yap,
her uç nokta için test yaz ve testleri çalıştır.
Commit atma ve push yapma, onları ben yapacağım.

<bu fazın bölümünü buraya yapıştır>
```

---

## Faz 9 (Backend Bölümü): Sosyal Etkileşim & Yönetim (`feat/faz-9-social-admin`)

### Hedef
Kullanıcı puanlama/yorum/fotoğraf paylaşımı ile İşletme Sahibi ve Admin yönetim akışlarını tamamlamak.

### Bağlam Sınırı (AI Oturumu İçin)
- Yalnızca değerlendirme (Reviews) ve rol bazlı yönetim (Mod/Admin) modüllerini bağlama ekle.
- Flutter kodu üretme, mobil bölüm Şevval'dedir.

### Veri Kararı
- Puan, yorum metni ve raporlar PostgreSQL'de tutulur. Firestore kullanılmaz.
- Fotoğraf dosyası Firebase Storage'da, adresi `foto_url` alanında tutulur. Yüklemeyi backend yapar, Firebase anahtarı uygulamaya konmaz.

### Yapılacaklar (Checklist)

- [ ] `GET /places/{mekan_id}/reviews` (sayfalı, yalnızca `yayinda`) ve `POST /places/{mekan_id}/reviews` (1-5 puan, yorum) uç noktalarını yaz.
- [ ] `PATCH /reviews/{yorum_id}` ve `DELETE /reviews/{yorum_id}` uç noktalarını yaz (yorum sahibi, silmede ayrıca admin).
- [ ] Mekânın `ortalama_puan` ve `yorum_sayisi` değerlerini her yorum değişikliğinde yeniden hesapla.
- [ ] `POST /reviews/{yorum_id}/photo` uç noktasını yaz (yalnızca JPG/PNG, en fazla 5 MB, Firebase Storage'a yükler).
- [ ] `POST /reviews/{yorum_id}/report` uç noktasını yaz (giriş yapmış herkes).
- [ ] İşletme uç noktalarını yaz: `PUT /business/places/{mekan_id}/hours`, `PUT /business/places/{mekan_id}/specials`, `POST /business/reviews/{yorum_id}/reply` (yalnızca kendi mekânı).
- [ ] Admin uç noktalarını yaz: `POST`/`PATCH`/`DELETE` `/admin/places` ve `/admin/transit`, `GET /admin/reports`, `PATCH /admin/reviews/{yorum_id}` (gizle/yayınla).
- [ ] `DELETE /users/me` işlemine kullanıcının Storage'daki fotoğraflarının silinmesini ekle.
- [ ] `docs/api/openapi.json` dosyasını güncelle.

### Antigravity'ye verilecek komut
```text
RotaCepte projesinde yalnızca Faz 9'un backend bölümünü yapacaksın. Görev bölümü aşağıda.
Önce backend/app içindeki models, schemas, routers ve services klasörlerini
incele, var olan yapıya uy ve aynı işi yapan kodu yeniden yazma.
Rol denetimi ve DELETE /users/me Faz 2'de yazıldı, onları kullan ve genişlet.
Bölümdeki "Bağlam Sınırı" dışına çıkma, mobile/ klasörüne dokunma.
API anahtarlarını koda yazma, .env'den oku. Yeni değişkenleri değersiz
olarak .env.example dosyasına ekle.
Önce kısa bir plan çıkar ve onayımı bekle. Sonra maddeleri sırayla yap,
her uç nokta için test yaz ve testleri çalıştır.
Commit atma ve push yapma, onları ben yapacağım.

<bu fazın bölümünü buraya yapıştır>
```

---

## Faz 10: Uçtan Uca Test, KVKK & Final Teslim (`feat/faz-10-qa-release`)

### Hedef
Sistem gereksinimlerini (performans, güvenlik, KVKK, kullanılabilirlik) doğrulamak ve final teslimini hazırlamak.

### Bağlam Sınırı (AI Oturumu İçin)
- Yalnızca test senaryoları, hata kayıtları ve sunum/rapor dokümanları üzerinde çalış.

### Yapılacaklar (Checklist)
- [ ] Performans testlerini doğrula: Mekân arama <1.5 sn, AI chatbot <2.5 sn, AI rota <5 sn, offline paket açılışı <1 sn.
- [ ] Kullanılabilirlik testini doğrula: Yabancı turist senaryosunda en fazla 3 dokunuşla restoran/rota/AI erişimi.
- [ ] Çevrimdışı mod (uçak modu) saha testlerini gerçekleştir.
- [ ] KVKK Aydınlatma Metni onay akışını ve kullanıcı hesap/veri silme işlemini doğrula.
- [ ] Bulunan hataları GitHub Issues'a yaz, modülün sahibine ata ve kapandığını doğrula (Faz 1-4: Büşra, Faz 5 ve 9 backend: İrem, mobil: Şevval).
- [ ] Demo verilerini hazırla ve final proje raporunu/sunumunu tamamla.

---

## Repoyu kurmak (yalnızca İrem, bir kez)

1. GitHub'da `rotacepte` adında boş bir repo aç (README ekleme).
2. **Settings > Collaborators** bölümünden Büşra ve Şevval'i davet et.
3. Bilgisayarında:

```bash
git clone <REPO_ADRESI>
cd rotacepte
git config user.name "Adınız Soyadınız"
git config user.email "github-epostaniz@example.com"
git switch -c main
mkdir gorevler
```

4. Repo köküne `YOL_HARITASI.md` ve `IS_BOLUMU.md` dosyalarını, `gorevler/` içine üç kişinin görev dosyasını kopyala. Kökte, içinde `.env` satırı olan bir `.gitignore` dosyası oluştur.
5. Yükle:

```bash
git add .
git commit -m "Yol haritası ve görev dağılımı"
git push -u origin main
```

## Sonraki işlerde

```bash
git switch main
git pull
git switch -c docs/gereksinim-analizi
# ... dosyayı yaz, bu dosyada biten maddeleri [x] yap ...
git add .
git commit -m "Gereksinim analizi eklendi"
git push -u origin docs/gereksinim-analizi
```

Sonra GitHub'da **Compare & pull request** ile PR aç ve **Merge** et. Sonraki iş için dal adını değiştirip tekrarla.
