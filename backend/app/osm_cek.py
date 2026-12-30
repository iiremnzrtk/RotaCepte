"""Bir ilin mekânlarını OpenStreetMap'ten çekip veri/<il>.json dosyasına yazar.

    python -m app.osm_cek 35 İzmir

Veri © OpenStreetMap katkıcıları, ODbL. Veritabanına dokunmaz; onu app.sehir_yukle yapar.
OSM bir işletmenin kapandığını her zaman bilmez. Bu yüzden işletmelerden yalnızca kaydı
son 12 ayda güncellenmiş veya yerinde kontrol edilmiş olanlar alınır.
"""

import json
import math
import re
import sys
from datetime import UTC, datetime, timedelta
from pathlib import Path

import httpx

VERI_DIZINI = Path(__file__).resolve().parent.parent / "veri"
OVERPASS = "https://overpass-api.de/api/interpreter"

SORGU = """[out:json][timeout:90];
area["ISO3166-2"="TR-{plaka}"][admin_level=4]->.il;
(
  nwr["amenity"~"^(cafe|restaurant|public_bath|theatre|arts_centre)$"]["name"](area.il);
  nwr["shop"~"^(hairdresser|beauty|massage)$"]["name"](area.il);
  nwr["leisure"="spa"]["name"](area.il);
  nwr["tourism"~"^(museum|gallery|attraction|viewpoint)$"]["name"](area.il);
  nwr["historic"]["wikidata"]["name"](area.il);
);
out center meta;
rel["boundary"="administrative"]["admin_level"="6"](area.il);
out geom;"""

GASTRONOMI, GEZI, BAKIM = "Gastronomi", "Gezi & Kültür", "Kişisel Bakım"
# (etiket, değer) -> (kategori, açıklamadaki tür adı). İlk eşleşen geçerlidir.
TURLER = {
    ("tourism", "museum"): (GEZI, "Müze"),
    ("tourism", "gallery"): (GEZI, "Sanat galerisi"),
    ("amenity", "theatre"): (GEZI, "Tiyatro"),
    ("amenity", "arts_centre"): (GEZI, "Kültür ve sanat merkezi"),
    ("amenity", "cafe"): (GASTRONOMI, "Kafe"),
    ("amenity", "restaurant"): (GASTRONOMI, "Restoran"),
    ("amenity", "public_bath"): (BAKIM, "Hamam"),
    ("shop", "hairdresser"): (BAKIM, "Kuaför"),
    ("shop", "beauty"): (BAKIM, "Güzellik salonu"),
    ("shop", "massage"): (BAKIM, "Masaj salonu"),
    ("leisure", "spa"): (BAKIM, "Spa"),
    ("historic", "archaeological_site"): (GEZI, "Arkeolojik alan"),
    ("historic", "castle"): (GEZI, "Tarihi kale"),
    ("historic", "ruins"): (GEZI, "Tarihi kalıntı"),
    ("historic", "monument"): (GEZI, "Anıt"),
    ("historic", "city_gate"): (GEZI, "Tarihi kapı"),
    ("historic", "aqueduct"): (GEZI, "Tarihi su kemeri"),
    ("historic", "tomb"): (GEZI, "Türbe"),
    ("historic", "building"): (GEZI, "Tarihi yapı"),
    ("tourism", "attraction"): (GEZI, "Gezilecek yer"),
    ("tourism", "viewpoint"): (GEZI, "Seyir noktası"),
}
MUTFAKLAR = {
    "coffee_shop": "kahve", "coffee": "kahve", "turkish": "Türk mutfağı", "pizza": "pizza",
    "seafood": "deniz ürünleri", "fish": "balık", "kebab": "kebap", "regional": "yöresel yemekler",
    "local": "yöresel yemekler", "burger": "hamburger", "italian": "İtalyan mutfağı",
    "breakfast": "kahvaltı", "barbecue": "ızgara", "grill": "ızgara", "dessert": "tatlı",
    "cake": "pasta", "soup": "çorba", "french": "Fransız mutfağı", "sushi": "suşi",
    "sandwich": "sandviç", "mediterranean": "Akdeniz mutfağı", "chinese": "Çin mutfağı",
    "waffle": "waffle", "doner": "döner", "chicken": "tavuk", "steak_house": "et",
    "ice_cream": "dondurma", "greek": "Yunan mutfağı", "international": "dünya mutfağı",
    "asian": "Asya mutfağı", "japanese": "Japon mutfağı", "mexican": "Meksika mutfağı",
}  # fmt: skip
KAPALI = re.compile(r"^(disused|abandoned|demolished|removed|was|closed|razed)(:|$)")
# Tek başına yeri anlatmayan adlar ve hatalı etiketlenmiş kayıtlar.
ANLAMSIZ = {
    "tiyatro", "amfi", "amfiteatr", "amfi tiyatro", "stadyum", "gösteri merkezi", "sanat galerisi",
    "umumi tuvaletler", "cafe", "kafe", "restaurant", "restoran", "lokanta", "kuaför", "berber",
    "mng kargo simirna", "tomb of saint luke (misleading)",
}  # fmt: skip
GUNLER = {ad: i for i, ad in enumerate(("Mo", "Tu", "We", "Th", "Fr", "Sa", "Su"), 1)}


def _gun_listesi(metin: str) -> list[int] | None:
    gunler: list[int] = []
    for parca in metin.split(","):
        uclar = [GUNLER.get(u.strip()) for u in parca.split("-")]
        if None in uclar or len(uclar) > 2:
            return None
        bas, son = uclar[0], uclar[-1]
        gunler += [(bas - 1 + i) % 7 + 1 for i in range((son - bas) % 7 + 1)]
    return gunler


def saatleri_coz(metin: str | None) -> list[dict]:
    """opening_hours'ın yalnızca basit biçimlerini çözer; emin olunmayan metinde boş döner."""
    if not metin:
        return []
    if metin.strip() == "24/7":
        metin = "00:00-24:00"
    program: dict[int, tuple[str, str] | None] = {}
    for kural in re.sub(r"(?<=\d),\s*(?=(?:Mo|Tu|We|Th|Fr|Sa|Su)\b)", ";", metin).split(";"):
        if not (kural := kural.strip()):
            continue
        e = re.fullmatch(
            r"(?:([A-Za-z][A-Za-z,\- ]*?)\s+)?(?:(\d{1,2}):(\d\d)\s*-\s*(\d{1,2}):(\d\d)|off|closed)",
            kural,
        )
        if e is None:
            return []
        gunler = list(range(1, 8)) if e[1] is None else _gun_listesi(e[1])
        if gunler is None:
            return []
        saat = None
        if e[2]:
            a, ad, k, kd = map(int, e.groups()[1:])
            if a > 23 or k > 24 or ad > 59 or kd > 59:
                return []
            # Tablo 24:00 tutamaz; gün boyu açık yer 00:00-00:00 olur.
            saat = (f"{a:02d}:{ad:02d}", f"{k % 24:02d}:{kd:02d}")
        for gun in gunler:
            program[gun] = saat
    if not any(program.values()):
        return []
    return [
        {"gun": g, "acilis": s[0], "kapanis": s[1]} if (s := program.get(g)) else {"gun": g}
        for g in range(1, 8)
    ]


def _parcalar(iliski: dict) -> list[tuple[float, float, float, float]]:
    return [
        (a["lat"], a["lon"], b["lat"], b["lon"])
        for uye in iliski["members"]
        if uye["type"] == "way" and uye["role"] in ("outer", "inner", "")
        for a, b in zip(uye.get("geometry", []), uye.get("geometry", [])[1:], strict=False)
    ]


def _icinde(enlem: float, boylam: float, parcalar: list[tuple[float, float, float, float]]) -> bool:
    kesisim = 0
    for e1, b1, e2, b2 in parcalar:
        if (e1 > enlem) != (e2 > enlem):
            kesisim += boylam < b1 + (enlem - e1) * (b2 - b1) / (e2 - e1)
    return kesisim % 2 == 1


def _uzaklik_m(a: dict, b: dict) -> float:
    dx = (a["boylam"] - b["boylam"]) * math.cos(math.radians(a["enlem"]))
    return math.hypot(dx, a["enlem"] - b["enlem"]) * 111_320


def _adres(t: dict, ilce: str | None, il: str) -> str:
    sokak = t.get("addr:street", "").split(";")[0].strip()
    if sokak and (no := t.get("addr:housenumber")):
        sokak += " No:" + re.sub(r"^no\s*[:.]?\s*", "", no, flags=re.IGNORECASE)
    mahalle = t.get("addr:neighbourhood") or t.get("addr:quarter") or ""
    return ", ".join(p for p in (mahalle, sokak, ilce, il) if p)[:255]


def _aciklama(t: dict, tur: str) -> str:
    mutfak = dict.fromkeys(
        MUTFAKLAR[m] for p in t.get("cuisine", "").split(";") if (m := p.strip()) in MUTFAKLAR
    )
    return f"{tur}. Öne çıkanlar: {', '.join(mutfak)}." if mutfak else f"{tur}."


def donustur(ogeler: list[dict], il: str, en_eski: str) -> list[dict]:
    ilceler = [
        (o["tags"]["name"], _parcalar(o))
        for o in ogeler
        if o["tags"].get("admin_level") == "6" and "members" in o
    ]
    mekanlar: list[dict] = []
    for o in ogeler:
        t = o["tags"]
        tur = next((TURLER[k] for k in TURLER if t.get(k[0]) == k[1]), None)
        if tur is None or t.get("admin_level") or any(KAPALI.match(a) for a in t):
            continue
        if t.get("opening_hours", "").strip() in ("off", "closed"):
            continue
        guncelleme = max(o["timestamp"][:10], t.get("check_date", "")[:10])
        if tur[0] != GEZI and guncelleme < en_eski:
            continue
        # Otel lobisindeki heykel gibi kayıtlar: bilinirliği olmayan "gezilecek yer" alınmaz.
        if tur[1] == "Gezilecek yer" and not ({"wikidata", "wikipedia"} & t.keys()):
            continue
        yer = o.get("center", o)
        ad = " ".join((t.get("name:tr") or t["name"]).split())[:150]
        if ad.lower() in ANLAMSIZ:
            continue
        ilce = next((a for a, p in ilceler if _icinde(yer["lat"], yer["lon"], p)), None)
        mekan = {
            "osm": f"{o['type']}/{o['id']}",
            "kategori": tur[0],
            "ad": ad,
            "aciklama": _aciklama(t, tur[1]),
            "adres": _adres(t, ilce, il),
            "enlem": round(yer["lat"], 6),
            "boylam": round(yer["lon"], 6),
            "guncelleme": guncelleme,
            "saatler": saatleri_coz(t.get("opening_hours")),
        }
        if not any(
            m["ad"].casefold() == ad.casefold() and _uzaklik_m(m, mekan) < 200 for m in mekanlar
        ):
            mekanlar.append(mekan)
    return sorted(mekanlar, key=lambda m: (m["kategori"], m["ad"].casefold(), m["osm"]))


def main() -> None:
    plaka, il = sys.argv[1], sys.argv[2]
    yanit = httpx.post(
        OVERPASS,
        data={"data": SORGU.format(plaka=plaka)},
        headers={"User-Agent": "sehir-verisi/1.0"},
        timeout=100,
    )
    yanit.raise_for_status()
    simdi = datetime.now(UTC)
    mekanlar = donustur(yanit.json()["elements"], il, f"{simdi - timedelta(days=365):%Y-%m-%d}")
    if not mekanlar:
        sys.exit("Hiç mekân bulunamadı; plaka kodunu kontrol et.")
    VERI_DIZINI.mkdir(exist_ok=True)
    yol = VERI_DIZINI / f"{plaka}.json"
    # Elle bulunan fotoğraf ve saatler yeniden çekince kaybolmasın.
    if yol.exists():
        eski = {m["osm"]: m for m in json.loads(yol.read_text(encoding="utf-8"))["mekanlar"]}
        for m in mekanlar:
            e = eski.get(m["osm"], {})
            alanlar = ("foto", "saatler", "saat_kaynagi", "eski_saatler")
            m |= {a: e[a] for a in alanlar if a in e and (a != "saatler" or "saat_kaynagi" in e)}
    # Her mekân tek satırda: dosya küçük kalır, değişiklik satır satır görülür.
    satirlar = ",\n".join(json.dumps(m, ensure_ascii=False) for m in mekanlar)
    baslik = json.dumps(
        {"il": il, "tarih": f"{simdi:%Y-%m-%d}", "kaynak": "© OpenStreetMap katkıcıları, ODbL"},
        ensure_ascii=False,
    )
    yol.write_text(f'{baslik[:-1]}, "mekanlar": [\n{satirlar}\n]}}\n', encoding="utf-8")
    print(f"{len(mekanlar)} mekân yazıldı: {yol.name}")


if __name__ == "__main__":
    main()
