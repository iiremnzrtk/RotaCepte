import math

from app.models import Mekan
from app.schemas.ulasim import AracTuru, HatYaniti
from app.services.konum import YURUME_HIZI_M_DK, mesafe_m


def mekan_hatlari(mekan: Mekan, arac_turu: AracTuru | None = None) -> list[HatYaniti]:
    """Mekâna giden hatlar, durağı mekâna en yakın olandan başlayarak."""
    hatlar = []
    for hat in mekan.ulasim_hatlari:
        if arac_turu is not None and hat.arac_turu != arac_turu:
            continue
        mesafe = mesafe_m(hat.durak_enlem, hat.durak_boylam, mekan.enlem, mekan.boylam)
        hatlar.append(
            HatYaniti(
                hat_id=hat.hat_id,
                arac_turu=hat.arac_turu,
                hat_kodu=hat.hat_kodu,
                durak_adi=hat.durak_adi,
                durak_enlem=hat.durak_enlem,
                durak_boylam=hat.durak_boylam,
                aktarma_bilgisi=hat.aktarma_bilgisi,
                durak_mesafe_m=round(mesafe),
                yurume_dakika=max(1, math.ceil(mesafe / YURUME_HIZI_M_DK)),
            )
        )
    return sorted(hatlar, key=lambda h: (h.durak_mesafe_m, h.hat_id))
