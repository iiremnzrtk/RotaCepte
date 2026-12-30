"""veri/*.json dosyalarındaki şehirleri veritabanına ekler: python -m app.sehir_yukle

Sunucu her açılışta çalıştırır. Bir dosyanın herhangi bir mekânı veritabanındaysa şehir
yüklenmiş sayılır ve yeni mekân eklenmez; yöneticinin sildiği mekân geri gelmez. Yüklenmiş
mekânların yalnızca eksik fotoğrafı ve saatleri tamamlanır, dolu olanlara dokunulmaz.
"""

import json
from datetime import time
from pathlib import Path

from sqlalchemy import select
from sqlalchemy.orm import Session, selectinload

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


def _dosya_bicimi(saatler: list[CalismaSaati]) -> list[dict]:
    return [
        {"gun": s.gun}
        if s.kapali_mi
        else {"gun": s.gun, "acilis": f"{s.acilis:%H:%M}", "kapanis": f"{s.kapanis:%H:%M}"}
        for s in sorted(saatler, key=lambda s: s.gun)
    ]


def eksikleri_tamamla(db: Session, yol: Path) -> int:
    """Yüklenmiş mekânlara dosyaya sonradan eklenen fotoğraf ve saatleri yazar.

    Dolu saat, yalnızca dosyanın eski hâliyle (`eski_saatler`) birebir aynıysa değişir.
    """
    kayitlar = {
        (k["enlem"], k["boylam"], k["ad"]): k
        for k in json.loads(yol.read_text(encoding="utf-8"))["mekanlar"]
        if k.get("foto") or k["saatler"]
    }
    degisen = 0
    sorgu = select(Mekan).options(selectinload(Mekan.calisma_saatleri))
    for mekan in db.scalars(sorgu.where(Mekan.enlem.in_({k[0] for k in kayitlar}))):
        kayit = kayitlar.get((mekan.enlem, mekan.boylam, mekan.mekan_adi))
        if kayit is None:
            continue
        foto = not mekan.kapak_foto_url and bool(kayit.get("foto"))
        if foto:
            mekan.kapak_foto_url = kayit["foto"]
        mevcut = _dosya_bicimi(mekan.calisma_saatleri)
        saat = mevcut != kayit["saatler"] and mevcut in ([], kayit.get("eski_saatler"))
        if saat:
            mekan.calisma_saatleri.clear()
            db.flush()  # Aynı güne yeni satır girmeden eskisi silinsin.
            mekan.calisma_saatleri.extend(_saat(s) for s in kayit["saatler"])
        degisen += foto or saat
    db.flush()
    return degisen


if __name__ == "__main__":
    for dosya in sorted(VERI_DIZINI.glob("*.json")):
        with SessionLocal.begin() as oturum:
            eklenen = sehir_yukle(oturum, dosya)
            degisen = 0 if eklenen else eksikleri_tamamla(oturum, dosya)
            print(f"{dosya.name}: {eklenen} mekân eklendi, {degisen} mekân tamamlandı.")
