from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.middleware.cors import CORSMiddleware
from fastapi.responses import JSONResponse

from app.config import settings
from app.routers import (
    admin,
    ai,
    ai_routes,
    auth,
    business,
    health,
    places,
    places_audio,
    reviews,
    transit,
    users,
)
from app.services.gemini import AIHatasi

app = FastAPI(title="RotaCepte API", version="0.4.0")

if kaynaklar := [k.strip() for k in settings.cors_kaynaklari.split(",") if k.strip()]:
    app.add_middleware(
        CORSMiddleware,
        allow_origins=kaynaklar,
        allow_methods=["*"],
        allow_headers=["Authorization", "Content-Type"],
    )


@app.exception_handler(RequestValidationError)
def dogrulama_hatasi(_: Request, hata: RequestValidationError) -> JSONResponse:
    # FastAPI'nin varsayılan yanıtı gönderilen değeri (ör. parolayı) geri yazar; burada çıkarılır.
    detay = [{"type": e["type"], "loc": e["loc"], "msg": e["msg"]} for e in hata.errors()]
    return JSONResponse({"detail": detay}, status_code=422)


@app.exception_handler(AIHatasi)
def yapay_zeka_hatasi(_: Request, hata: AIHatasi) -> JSONResponse:
    basliklar = {"Retry-After": str(hata.bekle_sn)} if hata.bekle_sn else None
    return JSONResponse({"detail": hata.mesaj}, status_code=hata.kod, headers=basliklar)


app.include_router(health.router)
app.include_router(auth.router)
app.include_router(users.router)
app.include_router(admin.router)
app.include_router(places.router)
app.include_router(transit.router)
app.include_router(ai.router)
app.include_router(ai_routes.router)
app.include_router(places_audio.router)
app.include_router(reviews.router)
app.include_router(business.router)
