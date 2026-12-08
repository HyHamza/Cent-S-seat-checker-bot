"""Sends push notifications through Firebase Cloud Messaging (FCM).

Needs a Firebase service account key file. The path comes from the
FIREBASE_CREDENTIALS value in .env. Setup steps: docs/FCM_SETUP.md

If Firebase is not set up, the bot still runs fine. It just logs
"push skipped" instead of sending.
"""

import logging
import os

log = logging.getLogger("seat-checker")


class PushSender:
    def __init__(self, credentials_path):
        self.ready = False
        if not credentials_path or not os.path.exists(credentials_path):
            log.warning(
                "Firebase key not found (%s). Push notifications are OFF. "
                "See docs/FCM_SETUP.md",
                credentials_path,
            )
            return
        try:
            import firebase_admin
            from firebase_admin import credentials

            if not firebase_admin._apps:
                cred = credentials.Certificate(credentials_path)
                firebase_admin.initialize_app(cred)
            self.ready = True
            log.info("Firebase ready, push notifications are ON")
        except Exception as exc:  # bad key file, missing package, etc.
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
        for token in tokens:
            message = messaging.Message(
                notification=messaging.Notification(title=title, body=body),
                data={k: str(v) for k, v in (data or {}).items()},
                android=messaging.AndroidConfig(
                    priority="high",
                    notification=messaging.AndroidNotification(
                        channel_id="seat_alerts",
                        sound="default",
                    ),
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
