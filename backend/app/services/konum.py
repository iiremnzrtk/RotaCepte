"""Kuş uçuşu mesafe hesapları (haversine)."""

import math

from sqlalchemy import ColumnElement, and_, func

from app.models import Mekan

DUNYA_YARICAPI_M = 6_371_000
YURUME_HIZI_M_DK = 80


def mesafe_m(enlem1: float, boylam1: float, enlem2: float, boylam2: float) -> float:
    e1, e2 = math.radians(enlem1), math.radians(enlem2)
    a = (
        math.sin((e2 - e1) / 2) ** 2
        + math.cos(e1) * math.cos(e2) * math.sin(math.radians(boylam2 - boylam1) / 2) ** 2
    )
    return 2 * DUNYA_YARICAPI_M * math.asin(math.sqrt(min(1, a)))


def mekan_mesafesi_m(enlem: float, boylam: float) -> ColumnElement[float]:
    """mesafe_m'nin SQL karşılığı: verilen noktadan mekâna metre."""
    a = func.pow(func.sin(func.radians(Mekan.enlem - enlem) / 2), 2) + math.cos(
        math.radians(enlem)
    ) * func.cos(func.radians(Mekan.enlem)) * func.pow(
        func.sin(func.radians(Mekan.boylam - boylam) / 2), 2
    )
    return 2 * DUNYA_YARICAPI_M * func.asin(func.sqrt(func.least(1.0, a)))


def kaba_kutu(enlem: float, boylam: float, yaricap_m: float) -> ColumnElement[bool]:
    """Yarıçapı içine alan dikdörtgen. İndeksi kullandırır, kesin sonucu mesafe belirler."""
    r = yaricap_m * 1.001 / DUNYA_YARICAPI_M  # pay, yuvarlama hatasıyla kenardaki kaybolmasın
    d_enlem = math.degrees(r)
    kosul = Mekan.enlem.between(enlem - d_enlem, enlem + d_enlem)
    oran = math.sin(r) / max(math.cos(math.radians(enlem)), 1e-12)
    if oran < 1:
        d_boylam = math.degrees(math.asin(oran))
        # 180. meridyeni aşan kutuda boylam süzülmez.
        if -180 <= boylam - d_boylam and boylam + d_boylam <= 180:
            return and_(kosul, Mekan.boylam.between(boylam - d_boylam, boylam + d_boylam))
    return kosul
