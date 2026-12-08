"""Cent-S seat checker bot — main entry point.

Runs two things together:
1. Checker loop: reads the CISIA calendar every CHECK_INTERVAL_SECONDS.
   When a CENT@HOME seat newly opens, it saves an alert and sends a
   push notification to every registered phone.
2. API server: endpoints for the Flutter app (see api.py).

All settings come from the .env file in the project root.
Copy .env.example to .env and fill it in first.

Run:
    pip install -r requirements.txt
    python main.py
"""

import logging
import os
import sys
import threading
import time
from datetime import datetime
from zoneinfo import ZoneInfo

import uvicorn
from dotenv import load_dotenv

import checker
from api import create_app
from fcm import PushSender
from store import Store

# .env lives in the project root, one level above server/
BASE_DIR = os.path.dirname(os.path.abspath(__file__))
load_dotenv(os.path.join(BASE_DIR, "..", ".env"))

CONFIG = {
    "host": os.getenv("HOST", "0.0.0.0"),
    "port": int(os.getenv("PORT", "8000")),
    "check_interval": int(os.getenv("CHECK_INTERVAL_SECONDS", "60")),
    "calendar_url": os.getenv(
        "CALENDAR_URL",
        "https://testcisia.it/calendario.php?tolc=cents&l=gb&lingua=inglese",
    ),
    "timezone": os.getenv("TIMEZONE", "Asia/Karachi"),
    "firebase_credentials": os.getenv(
        "FIREBASE_CREDENTIALS", "./firebase-service-account.json"
    ),
    "api_key": os.getenv("API_KEY", "").strip(),
}

tz = ZoneInfo(CONFIG["timezone"])


def setup_logging():
    fmt = logging.Formatter("[%(asctime)s] %(message)s", datefmt="%Y-%m-%d %H:%M:%S")
    fmt.converter = lambda *a: datetime.now(tz).timetuple()
    handler = logging.StreamHandler(sys.stdout)
    handler.setFormatter(fmt)
    log = logging.getLogger("seat-checker")
    log.setLevel(logging.INFO)
    log.handlers.clear()
    log.addHandler(handler)
    log.propagate = False
    return log


log = setup_logging()
store = Store()
push = PushSender(CONFIG["firebase_credentials"])


def now_iso():
    return datetime.now(tz).isoformat(timespec="seconds")


def alert_for(row):
    """Build the alert we save and push when a seat opens."""
    return {
        "type": "seat_available",
        "title": "CEnT-S seat available!",
        "body": (
            f"{row['university']} — {row['date']}, "
            f"{row['seats']} seat(s). Book before {row['booking_deadline']}."
        ),
        "university": row["university"],
        "city": row["city"],
        "date": row["date"],
        "seats": row["seats"],
        "booking_deadline": row["booking_deadline"],
        "calendar_url": CONFIG["calendar_url"],
        "created_at": now_iso(),
    }


def check_once():
    """One calendar check. Sends alerts for newly opened seats."""
    html = checker.fetch_calendar_html(CONFIG["calendar_url"])
    if html is None:
        log.error("check failed: could not download the calendar page")
        store.status["last_check_at"] = now_iso()
        store.status["last_check_ok"] = False
        return

    try:
        rows = checker.parse_home_rows(html)
    except ValueError as exc:
        log.error("check failed: %s", exc)
        store.status["last_check_at"] = now_iso()
        store.status["last_check_ok"] = False
        return

    prev = store.state
    new_state = {}
    available_now = [r for r in rows if r["available"]]

    for row in rows:
        key = f"{row['university']}|{row['date']}"
        new_state[key] = {"available": row["available"], "seats": row["seats"]}
        was = prev.get(key)

        if row["available"] and not (was and was.get("available")):
            # seat just opened — this is the moment we exist for
            log.info(
                "SEAT AVAILABLE: %s %s (%d seats)",
                row["university"], row["date"], row["seats"],
            )
            alert = alert_for(row)
            store.add_history(alert)
            sent, bad = push.send(
                store.all_tokens(), alert["title"], alert["body"],
                {"type": "seat_available", "university": row["university"],
                 "date": row["date"]},
            )
            for token in bad:
                store.remove_token(token)
        elif not row["available"] and was and was.get("available"):
            log.info("seat gone: %s %s", row["university"], row["date"])

    store.save_state(new_state)
    store.status.update({
        "last_check_at": now_iso(),
        "last_check_ok": True,
        "home_rows": len(rows),
        "available_count": len(available_now),
        "seats": rows,
    })
    log.info(
        "check done: %d @HOME rows, %d available",
        len(rows), len(available_now),
    )


def checker_loop():
    log.info(
        "checker started, every %d seconds, CENT@HOME only",
        CONFIG["check_interval"],
    )
    while True:
        try:
            check_once()
        except Exception as exc:  # never let the loop die
            log.error("unexpected error in check: %s", exc)
        time.sleep(CONFIG["check_interval"])


if __name__ == "__main__":
    thread = threading.Thread(target=checker_loop, daemon=True)
    thread.start()

    app = create_app(store, push, CONFIG)
    log.info("API running on http://%s:%d", CONFIG["host"], CONFIG["port"])
    uvicorn.run(app, host=CONFIG["host"], port=CONFIG["port"], log_level="warning")
