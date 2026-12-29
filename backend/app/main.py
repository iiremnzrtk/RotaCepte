from fastapi import FastAPI, Request
from fastapi.exceptions import RequestValidationError
from fastapi.responses import JSONResponse

from app.routers import admin, ai_routes, auth, health, places_audio, users

app = FastAPI(title="RotaCepte API", version="0.2.0")


@app.exception_handler(RequestValidationError)
def dogrulama_hatasi(_: Request, hata: RequestValidationError) -> JSONResponse:
    # FastAPI'nin varsayılan yanıtı gönderilen değeri (ör. parolayı) geri yazar; burada çıkarılır.
    detay = [{"type": e["type"], "loc": e["loc"], "msg": e["msg"]} for e in hata.errors()]
    return JSONResponse({"detail": detay}, status_code=422)


app.include_router(health.router)
app.include_router(auth.router)
app.include_router(users.router)
app.include_router(admin.router)
app.include_router(ai_routes.router)
app.include_router(places_audio.router)
