/// `--dart-define=API_BASE_URL=https://...` verilmezse sahte veri kullanılır.
const apiBaseUrl = String.fromEnvironment('API_BASE_URL');

/// Ücretsiz sunucu kullanılmayınca uyur; ilk yanıt yaklaşık bir dakika sürebilir.
const serverTimeout = Duration(seconds: 75);

/// OpenFreeMap anahtar istemez. Çevrimdışı paket de aynı stili indirir;
/// adres değişirse eski paketlerin haritası açılmaz.
const mapStyleUrl = 'https://tiles.openfreemap.org/styles/bright';

const mapAttribution = 'OpenFreeMap © OpenMapTiles, © OpenStreetMap';

/// OpenFreeMap koşulları uygulamayı tanıtan bir User-Agent ister.
const mapUserAgent = 'RotaCepte/1.0';
