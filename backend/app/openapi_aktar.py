"""API sözleşmesini docs/api/openapi.json dosyasına yazar: python -m app.openapi_aktar"""

import json

from app.config import BACKEND_DIR
from app.main import app

DOSYA = BACKEND_DIR.parent / "docs" / "api" / "openapi.json"


def sozlesme() -> str:
    return json.dumps(app.openapi(), ensure_ascii=False, indent=2) + "\n"


if __name__ == "__main__":
    DOSYA.parent.mkdir(parents=True, exist_ok=True)
    DOSYA.write_text(sozlesme(), encoding="utf-8", newline="\n")
    print(f"{DOSYA} yazıldı.")
