"""REST API for the Flutter app.

Endpoints:
  GET  /                       health check
  GET  /api/status             last check info
  GET  /api/seats              current CENT@HOME rows
  GET  /api/history            recent seat alerts
  POST /api/register           save a phone FCM token
  POST /api/unregister         remove a phone FCM token
  POST /api/test-notification  send a test push to all phones
"""

from datetime import datetime
from zoneinfo import ZoneInfo

from fastapi import FastAPI, Header, HTTPException
from fastapi.middleware.cors import CORSMiddleware
from pydantic import BaseModel


class RegisterBody(BaseModel):
    token: str
    device_name: str | None = None


class TokenBody(BaseModel):
    token: str


def create_app(store, push, config):
    app = FastAPI(title="Cent-S Seat Checker API")
    # the app is not a browser, but open CORS keeps testing easy
    app.add_middleware(
        CORSMiddleware,
        allow_origins=["*"],
        allow_methods=["*"],
        allow_headers=["*"],
    )
    tz = ZoneInfo(config["timezone"])

    def now_iso():
        return datetime.now(tz).isoformat(timespec="seconds")

    @app.get("/")
    def health():
        return {"ok": True, "service": "cent-s-seat-checker"}

    @app.get("/api/status")
    def status():
        return {
            "last_check_at": store.status["last_check_at"],
            "last_check_ok": store.status["last_check_ok"],
            "check_interval_seconds": config["check_interval"],
            "home_rows": store.status["home_rows"],
            "available_count": store.status["available_count"],
            "registered_phones": len(store.all_tokens()),
            "push_enabled": push.ready,
            "calendar_url": config["calendar_url"],
        }

    @app.get("/api/seats")
    def seats():
        return {
            "last_check_at": store.status["last_check_at"],
            "seats": store.status["seats"],
        }

    @app.get("/api/history")
    def history(limit: int = 50):
        return {"alerts": store.history[:limit]}

    @app.post("/api/register")
    def register(body: RegisterBody):
        if not body.token.strip():
            raise HTTPException(400, "token is empty")
        is_new = store.add_token(body.token.strip(), body.device_name, now_iso())
        return {"ok": True, "new": is_new}

    @app.post("/api/unregister")
    def unregister(body: TokenBody):
        removed = store.remove_token(body.token.strip())
        return {"ok": True, "removed": removed}

    @app.post("/api/test-notification")
    def test_notification(x_api_key: str | None = Header(default=None)):
        # only check the key if one is set in .env
        if config["api_key"] and x_api_key != config["api_key"]:
            raise HTTPException(401, "wrong or missing X-API-Key")
        sent, bad = push.send(
            store.all_tokens(),
            "Test notification",
            "Seat checker is working. You will get an alert when a seat opens.",
            {"type": "test"},
        )
        for token in bad:
            store.remove_token(token)
        return {"ok": True, "sent": sent, "push_enabled": push.ready}

    return app
