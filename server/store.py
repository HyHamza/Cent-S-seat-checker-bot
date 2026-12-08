"""Small JSON file store.

Keeps three things on disk so a restart does not lose them:
- tokens:   phone FCM tokens that want notifications
- history:  past seat alerts (shown in the app)
- state:    last known seat state, to spot NEW availability
"""

import json
import os
import threading

DATA_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "data")


class Store:
    def __init__(self):
        os.makedirs(DATA_DIR, exist_ok=True)
        self.lock = threading.Lock()
        self.tokens = self._load("tokens.json", [])      # [{token, device_name, added_at}]
        self.history = self._load("history.json", [])    # [alert, ...] newest first
        self.state = self._load("state.json", {})        # {"uni|date": {available, seats}}
        # live status, memory only (not saved)
        self.status = {
            "last_check_at": None,
            "last_check_ok": False,
            "home_rows": 0,
            "available_count": 0,
            "seats": [],
        }

    # ---- file helpers ----
    def _path(self, name):
        return os.path.join(DATA_DIR, name)

    def _load(self, name, default):
        try:
            with open(self._path(name), encoding="utf-8") as f:
                return json.load(f)
        except (FileNotFoundError, json.JSONDecodeError):
            return default

    def _save(self, name, data):
        tmp = self._path(name) + ".tmp"
        with open(tmp, "w", encoding="utf-8") as f:
            json.dump(data, f, ensure_ascii=False, indent=2)
        os.replace(tmp, self._path(name))

    # ---- tokens ----
    def add_token(self, token, device_name, added_at):
        with self.lock:
            for item in self.tokens:
                if item["token"] == token:
                    item["device_name"] = device_name or item.get("device_name")
                    self._save("tokens.json", self.tokens)
                    return False  # already known
            self.tokens.append({
                "token": token,
                "device_name": device_name or "phone",
                "added_at": added_at,
            })
            self._save("tokens.json", self.tokens)
            return True

    def remove_token(self, token):
        with self.lock:
            before = len(self.tokens)
            self.tokens = [t for t in self.tokens if t["token"] != token]
            if len(self.tokens) != before:
                self._save("tokens.json", self.tokens)
                return True
            return False

    def all_tokens(self):
        with self.lock:
            return [t["token"] for t in self.tokens]

    # ---- history ----
    def add_history(self, alert, keep=100):
        with self.lock:
            self.history.insert(0, alert)
            self.history = self.history[:keep]
            self._save("history.json", self.history)

    # ---- seat state ----
    def save_state(self, state):
        with self.lock:
            self.state = state
            self._save("state.json", self.state)
