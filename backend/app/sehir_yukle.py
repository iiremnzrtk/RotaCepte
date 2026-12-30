"""veri/*.json dosyalarındaki şehirleri veritabanına ekler: python -m app.sehir_yukle

Sunucu her açılışta çalıştırır. Bir dosyanın herhangi bir mekânı veritabanındaysa şehir
yüklenmiş sayılır ve atlanır; yöneticinin sildiği veya düzelttiği mekân geri gelmez.
"""

import json
from datetime import time
from pathlib import Path

from sqlalchemy import select
from sqlalchemy.orm import Session

from app.database import SessionLocal
from app.models import CalismaSaati, Kategori, Mekan
from app.osm_cek import GEZI, VERI_DIZINI


def _saat(s: dict) -> CalismaSaati:
    if "acilis" not in s:
        return CalismaSaati(gun=s["gun"], kapali_mi=True)
    return CalismaSaati(
        gun=s["gun"],
        kapali_mi=False,
        acilis=time.fromisoformat(s["acilis"]),
        kapanis=time.fromisoformat(s["kapanis"]),
    )


def sehir_yukle(db: Session, yol: Path) -> int:
    """Eklenen mekân sayısını döndürür. Commit çağırana aittir."""
    kayitlar = json.loads(yol.read_text(encoding="utf-8"))["mekanlar"]
    mevcut = {tuple(s) for s in db.execute(select(Mekan.enlem, Mekan.boylam))}
    if any((k["enlem"], k["boylam"]) in mevcut for k in kayitlar):
        return 0
    kategoriler = {k.kategori_adi: k.kategori_id for k in db.scalars(select(Kategori))}
    db.add_all(
        Mekan(
            kategori_id=kategoriler[k["kategori"]],
            mekan_adi=k["ad"],
            aciklama=k["aciklama"],
            adres=k["adres"],
            enlem=k["enlem"],
            boylam=k["boylam"],
            # OSM fiyat düzeyi vermez: gezi yerleri 1, işletmeler orta düzey (2) sayılır.
            fiyat_segmenti="1" if k["kategori"] == GEZI else "2",
            kapak_foto_url=k.get("foto"),
            calisma_saatleri=[_saat(s) for s in k["saatler"]],
        )
        for k in kayitlar
    )
    db.flush()
    return len(kayitlar)


if __name__ == "__main__":
    for dosya in sorted(VERI_DIZINI.glob("*.json")):
        with SessionLocal.begin() as oturum:
            print(f"{dosya.name}: {sehir_yukle(oturum, dosya)} mekân eklendi.")
