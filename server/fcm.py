"""Sends push notifications through Firebase Cloud Messaging (FCM).

Needs a Firebase service account key. FIREBASE_CREDENTIALS in .env can be:
- a path to the JSON key file (e.g. ./firebase-service-account.json), OR
- the raw JSON string itself (handy for Coolify / Docker env vars).

Setup steps: docs/FCM_SETUP.md

If Firebase is not set up, the bot still runs fine. It just logs
"push skipped" instead of sending.
"""

import json
import logging
import os

log = logging.getLogger("seat-checker")


class PushSender:
    def __init__(self, credentials_value):
        self.ready = False
        raw = (credentials_value or "").strip()
        if not raw:
            log.warning(
                "FIREBASE_CREDENTIALS is empty. Push notifications are OFF. "
                "See docs/FCM_SETUP.md"
            )
            return

        try:
            import firebase_admin
            from firebase_admin import credentials

            if raw.startswith("{"):
                info = json.loads(raw)
                cred = credentials.Certificate(info)
                source = "env JSON"
            else:
                if not os.path.exists(raw):
                    log.warning(
                        "Firebase key file not found (%s). Push notifications are OFF. "
                        "See docs/FCM_SETUP.md",
                        raw,
                    )
                    return
                cred = credentials.Certificate(raw)
                source = f"file ({raw})"

            if not firebase_admin._apps:
                firebase_admin.initialize_app(cred)
            self.ready = True
            log.info("Firebase ready (%s), push notifications are ON", source)
        except Exception as exc:  # bad key/JSON, missing package, etc.
            log.error("Firebase setup failed: %s", exc)

    def send(self, tokens, title, body, data=None):
        """Send one notification to many phones.

        Returns (sent_count, bad_tokens). Bad tokens are dead phones
        (app uninstalled etc.) and should be removed from the store.
        """
        if not self.ready:
            log.info("push skipped (Firebase off): %s", title)
            return 0, []
        if not tokens:
            log.info("push skipped (no phones registered): %s", title)
            return 0, []

        from firebase_admin import messaging

        sent = 0
        bad_tokens = []
        payload_data = {k: str(v) for k, v in (data or {}).items()}
        payload_data["title"] = str(title)
        payload_data["body"] = str(body)

        for token in tokens:
            # Data-only high-priority message wakes up the Flutter background
            # handler so the app can ring continuously like an incoming call.
            message = messaging.Message(
                data=payload_data,
                android=messaging.AndroidConfig(
                    priority="high",
                    ttl=60,
                ),
                token=token,
            )
            try:
                messaging.send(message)
                sent += 1
            except messaging.UnregisteredError:
                bad_tokens.append(token)  # phone gone, clean it up
            except Exception as exc:
                log.warning("push failed for one phone: %s", exc)
        log.info("push sent to %d phone(s): %s", sent, title)
        return sent, bad_tokens
