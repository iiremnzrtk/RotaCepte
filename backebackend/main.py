# ============================================================================
# ROTACEPTE — AKILLI ŞEHİR REHBERİ VE İNTERAKTİF TURİST ASİSTANI
# Backend Başlangıç ve Modüler REST API Uygulaması (FastAPI)
# Ekip: İrem Nisa Öztürk, Büşra Kayapınar, Şevval Özer
# ============================================================================

from datetime import datetime, timezone
import hashlib
import hmac
import json
import math
import os
from typing import Any, Dict, List, Literal, Optional
import uuid

from fastapi import FastAPI, Header, HTTPException, Query, status
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel, Field

# Opsiyonel Google Gemini SDK entegrasyonu (API anahtarı yoksa fallback çalışır)
try:
    from google import genai  # type: ignore
except ImportError:
    genai = None  # type: ignore


# ----------------------------------------------------------------------------
# 1. UYGULAMA VE YAPILANDIRMA AYARLARI
# ----------------------------------------------------------------------------
APP_TITLE = "RotaCepte API — Akıllı Şehir Rehberi ve İnteraktif Turist Asistanı"
APP_VERSION = "1.0.0-mvp"
JWT_SECRET_SIM = os.getenv("ROTACEPTE_JWT_SECRET", "rotacepte-dev-secret-key-change-in-prod")
GEMINI_API_KEY = os.getenv("GEMINI_API_KEY", "")

app = FastAPI(
    title=APP_TITLE,
    version=APP_VERSION,
    description=(
        "RotaCepte mobil uygulaması için mekân keşfi, toplu taşıma rehberi, "
        "konum duyarlı sesli rehber, 7/24 AI chatbot/çeviri, kişiselleştirilmiş "
        "AI rota planlayıcı ve değerlendirme servislerini sunan RESTful API."
    ),
)

app.add_middleware(
    CORSMiddleware,
    allow_origins=["*"],
    allow_credentials=True,
    allow_methods=["*"],
    allow_headers=["*"],
)


# ----------------------------------------------------------------------------
# 2. GÜVENLİK YARDIMCILARI (ŞİFRE HASHLEME, OTURUM TOKEN VE ROL KONTROLÜ)
# ----------------------------------------------------------------------------
def hash_password_demo(plain_password: str) -> str:
    """
    Üretim ortamında bcrypt veya Argon2 kullanılmalıdır.
    Bu başlangıç iskeletinde harici bağımlılık olmadan tuzlu SHA-256 üretir.
    """
    salt = os.urandom(16).hex()
    digest = hashlib.pbkdf2_hmac("sha256", plain_password.encode("utf-8"), salt.encode("utf-8"), 100_000).hex()
    return f"pbkdf2_sha256${salt}${digest}"


def verify_password_demo(plain_password: str, stored_hash: str) -> bool:
    try:
        scheme, salt, digest = stored_hash.split("$", 2)
        if scheme != "pbkdf2_sha256":
            return False
        check = hashlib.pbkdf2_hmac("sha256", plain_password.encode("utf-8"), salt.encode("utf-8"), 100_000).hex()
        return hmac.compare_digest(check, digest)
    except ValueError:
        return False


def create_session_token(user_id: int, role: str) -> str:
    payload = f"{user_id}:{role}:{int(datetime.now(timezone.utc).timestamp())}"
    sig = hmac.new(JWT_SECRET_SIM.encode("utf-8"), payload.encode("utf-8"), hashlib.sha256).hexdigest()[:24]
    return f"rc_tok_{user_id}_{role}_{sig}"


def parse_session_token(authorization: Optional[str]) -> Optional[Dict[str, Any]]:
    """
    Beklenen header: 'Bearer rc_tok_<user_id>_<role>_<sig>'
    Token yoksa None döner (Misafir kullanıcı olarak işlem yapılır).
    """
    if not authorization:
        return None
    parts = authorization.strip().split(" ")
    if len(parts) != 2 or parts[0].lower() != "bearer":
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Geçersiz Authorization başlığı.")
    token = parts[1]
    if not token.startswith("rc_tok_"):
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Geçersiz oturum belirteci.")
    segments = token.split("_")
    if len(segments) < 5:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Bozuk oturum belirteci.")
    try:
        uid = int(segments[2])
    except ValueError:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Geçersiz kullanıcı kimliği.")
    role = segments[3]
    user = USERS_DB.get(uid)
    if not user or not user["hesap_aktif_mi"]:
        raise HTTPException(status_code=status.HTTP_401_UNAUTHORIZED, detail="Kullanıcı bulunamadı veya pasif.")
    return {"kullanici_id": uid, "rol": role, "kullanici": user}


def require_authenticated(session: Optional[Dict[str, Any]]) -> Dict[str, Any]:
    if not session:
        raise HTTPException(
            status_code=status.HTTP_401_UNAUTHORIZED,
            detail="Bu işlem için giriş yapmanız gerekmektedir (Turist / Moderatör / Admin).",
        )
    return session


def require_roles(session: Optional[Dict[str, Any]], allowed_roles: List[str]) -> Dict[str, Any]:
    active = require_authenticated(session)
    if active["rol"] not in allowed_roles:
        raise HTTPException(
            status_code=status.HTTP_403_FORBIDDEN,
            detail=f"Bu işlem için yetkiniz yok. Gerekli roller: {', '.join(allowed_roles)}",
        )
    return active


# ----------------------------------------------------------------------------
# 3. KONUM VE MESAFE HESAPLAMA YARDIMCISI (HAVERSINE)
# ----------------------------------------------------------------------------
def haversine_km(lat1: float, lon1: float, lat2: float, lon2: float) -> float:
    earth_radius_km = 6371.0
    phi1, phi2 = math.radians(lat1), math.radians(lat2)
    d_phi = math.radians(lat2 - lat1)
    d_lambda = math.radians(lon2 - lon1)
    a = math.sin(d_phi / 2) ** 2 + math.cos(phi1) * math.cos(phi2) * math.sin(d_lambda / 2) ** 2
    c = 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a))
    return round(earth_radius_km * c, 3)


# ----------------------------------------------------------------------------
# 4. BAŞLANGIÇ VERİTABANI KOPYASI (RAPORDAKİ 6 TABLO YAPISINA UYGUN)
# ----------------------------------------------------------------------------
CATEGORIES_DB: Dict[int, Dict[str, Any]] = {
    1: {
        "kategori_id": 1,
        "kategori_adi": "Gastronomi & Yöresel Lezzetler",
        "modul_turu": "gastronomi",
        "ikon_kodu": "restaurant",
        "aciklama": "Restoran, kafe ve yöresel mutfak durakları",
    },
    2: {
        "kategori_id": 2,
        "kategori_adi": "Gezi, Kültür & Doğa",
        "modul_turu": "gezi_kultur",
        "ikon_kodu": "museum",
        "aciklama": "Tarihi mekânlar, müzeler, doğal alanlar ve rotalar",
    },
    3: {
        "kategori_id": 3,
        "kategori_adi": "Kişisel Bakım & Hizmet",
        "modul_turu": "kisisel_bakim",
        "ikon_kodu": "content_cut",
        "aciklama": "Berber, kuaför ve kişisel bakım salonları",
    },
}

USERS_DB: Dict[int, Dict[str, Any]] = {
    1: {
        "kullanici_id": 1,
        "ad_soyad": "Örnek Gezgin",
        "eposta": "gezgin@rotacepte.local",
        "sifre_hash": hash_password_demo("RotaCepte123!"),
        "tercih_dili": "tr",
        "rol": "turist",
        "hesap_aktif_mi": True,
        "kvkk_onay": True,
        "kayit_tarihi": "2026-12-01T10:00:00Z",
    },
    2: {
        "kullanici_id": 2,
        "ad_soyad": "İşletme Moderatörü",
        "eposta": "mod@rotacepte.local",
        "sifre_hash": hash_password_demo("ModRota123!"),
        "tercih_dili": "tr",
        "rol": "mod",
        "hesap_aktif_mi": True,
        "kvkk_onay": True,
        "kayit_tarihi": "2026-12-01T10:05:00Z",
    },
    3: {
        "kullanici_id": 3,
        "ad_soyad": "Sistem Yöneticisi",
        "eposta": "admin@rotacepte.local",
        "sifre_hash": hash_password_demo("AdminRota123!"),
        "tercih_dili": "tr",
        "rol": "admin",
        "hesap_aktif_mi": True,
        "kvkk_onay": True,
        "kayit_tarihi": "2026-12-01T10:10:00Z",
    },
}

PLACES_DB: Dict[int, Dict[str, Any]] = {
    101: {
        "mekan_id": 101,
        "kategori_id": 1,
        "mekan_adi": "Tarihi Konak Kahvaltı Evi",
        "sehir": "Bartın",
        "adres": "Merkez Mah. Konak Sok. No:12",
        "enlem": 41.6818,
        "boylam": 32.2393,
        "fiyat_segmenti": "2",
        "calisma_saatleri": "08:00 - 16:00",
        "spesiyal_bilgi": "Serpme kahvaltı ve taş fırın böreği",
        "ortalama_puan": 4.8,
        "sesli_rehber_url": "https://cdn.rotacepte.local/audio/tr/mekan_101.mp3",
        "sesli_rehber_metni": {
            "tr": "Tarihi Konak Kahvaltı Evi, geleneksel konak mimarisinde yöresel kahvaltı ve taş fırın lezzetleri sunar.",
            "en": "Tarihi Konak Breakfast House serves traditional local breakfast and stone-oven pastry in a historic mansion.",
        },
    },
    102: {
        "mekan_id": 102,
        "kategori_id": 2,
        "mekan_adi": "Kent Tarihi Müzesi",
        "sehir": "Bartın",
        "adres": "Müze Cad. No:4",
        "enlem": 41.6805,
        "boylam": 32.2410,
        "fiyat_segmenti": "1",
        "calisma_saatleri": "09:00 - 18:00",
        "spesiyal_bilgi": "Bölge tarihi, ahşap işçiliği ve kültürel miras koleksiyonu",
        "ortalama_puan": 4.9,
        "sesli_rehber_url": "https://cdn.rotacepte.local/audio/tr/mekan_102.mp3",
        "sesli_rehber_metni": {
            "tr": "Kent Tarihi Müzesi, bölgenin geçmiş dönem yaşam kültürünü, el sanatlarını ve tarihi eserlerini sergiler.",
            "en": "City History Museum showcases regional heritage, traditional crafts, and historical artifacts.",
        },
    },
    103: {
        "mekan_id": 103,
        "kategori_id": 3,
        "mekan_adi": "Merkez Erkek Kuaförü",
        "sehir": "Bartın",
        "adres": "Cumhuriyet Cad. No:28",
        "enlem": 41.6822,
        "boylam": 32.2375,
        "fiyat_segmenti": "2",
        "calisma_saatleri": "09:00 - 20:00",
        "spesiyal_bilgi": "Klasik ve modern saç kesimi, sakal bakımı",
        "ortalama_puan": 4.7,
        "sesli_rehber_url": "https://cdn.rotacepte.local/audio/tr/mekan_103.mp3",
        "sesli_rehber_metni": {
            "tr": "Merkez Erkek Kuaförü, şehir merkezinde gezginler için hızlı kişisel bakım ve tıraş hizmeti sunar.",
            "en": "Central Men's Barber offers convenient grooming and haircut services in the city center.",
        },
    },
    104: {
        "mekan_id": 104,
        "kategori_id": 2,
        "mekan_adi": "İnkumu Sahil ve Doğa Yürüyüş Hattı",
        "sehir": "Bartın",
        "adres": "İnkumu Sahil Bandı",
        "enlem": 41.7325,
        "boylam": 32.1980,
        "fiyat_segmenti": "1",
        "calisma_saatleri": "24 Saat Açık",
        "spesiyal_bilgi": "Mevsimsel yürüyüş rotası, gün batımı manzarası ve sahil kafeleri",
        "ortalama_puan": 4.6,
        "sesli_rehber_url": "https://cdn.rotacepte.local/audio/tr/mekan_104.mp3",
        "sesli_rehber_metni": {
            "tr": "İnkumu sahil hattı, Karadeniz kıyısında yürüyüş rotaları ve doğal dinlenme alanlarıyla öne çıkar.",
            "en": "Inkumu coastline features walking trails, scenic sunset views, and coastal relaxation spots.",
        },
    },
}

TRANSIT_DB: List[Dict[str, Any]] = [
    {
        "hat_id": 1,
        "mekan_id": 101,
        "arac_turu": "otobus",
        "hat_kodu": "B1",
        "durak_adi": "Konak Durağı",
        "yurume_suresi_dk": 3,
        "aktarma_bilgisi": "Merkez aktarma durağına 2 dakika yürüme mesafesi",
    },
    {
        "hat_id":
