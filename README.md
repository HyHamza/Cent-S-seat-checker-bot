# Cent-S Seat Checker Bot

Checks the CISIA CEnT-S calendar every minute and sends a phone notification the moment a **CENT@HOME** seat opens. Seats vanish within minutes, so the bot watches for you.

## What it does

- Checks the official CEnT-S calendar every 60 seconds (configurable).
- Watches **CENT@HOME** rows only. In-person (CENT@UNI) rows are ignored.
- When a seat becomes available, it sends an **FCM push notification** to every registered phone.
- Small REST API so the Flutter app can show live status, current seats and notification history.
- Flutter app with a modern glass UI: live status, seat list, recent notifications, settings.

## Project structure

```
Cent-S-seat-checker-bot/
├── server/            Python bot + API (FastAPI)
│   ├── main.py        starts the checker loop and the API
│   ├── checker.py     fetches and reads the CISIA calendar
│   ├── fcm.py         sends push notifications
│   ├── store.py       saves tokens, history and state (JSON files)
│   └── api.py         REST endpoints for the app
├── app/               Flutter app (Android)
│   └── lib/           screens, services, widgets
├── docs/
│   ├── SETUP.md       full setup guide (server + app)
│   ├── API.md         API endpoint details
│   └── FCM_SETUP.md   Firebase setup for notifications
├── .env.example       server settings template
└── README.md
```

## Quick start

### Server

```bash
cd server
pip install -r requirements.txt
cp ../.env.example ../.env   # then edit .env
python main.py
```

The API runs on `http://localhost:8000` by default. Open it in a browser to see the status JSON.

### App

```bash
cd app
flutter create --org com.hyhamza --project-name cents_seat_checker .
cp .env.example .env         # set SERVER_URL to your server address
flutter pub get
flutter run
```

Full steps, including Firebase setup, are in [docs/SETUP.md](docs/SETUP.md) and [docs/FCM_SETUP.md](docs/FCM_SETUP.md).

## Settings (.env)

Everything is picked from the `.env` file. Copy `.env.example` to `.env` and fill it in.

| Variable | Default | Meaning |
|---|---|---|
| `HOST` | `0.0.0.0` | API bind address |
| `PORT` | `8000` | API port |
| `CHECK_INTERVAL_SECONDS` | `60` | How often to check the calendar |
| `CALENDAR_URL` | CISIA CEnT-S calendar | Page to watch |
| `TIMEZONE` | `Asia/Karachi` | Timezone used in logs |
| `FIREBASE_CREDENTIALS` | `./firebase-service-account.json` | Firebase service account key file |
| `API_KEY` | empty | Optional key to protect the test-notification endpoint |

The app has its own `.env` in `app/` with `SERVER_URL` (and `API_KEY` if you set one on the server).

## API summary

| Method | Endpoint | What it does |
|---|---|---|
| GET | `/` | Health check |
| GET | `/api/status` | Last check time, interval, available count |
| GET | `/api/seats` | Current CENT@HOME rows |
| GET | `/api/history` | Recent seat alerts |
| POST | `/api/register` | Register a phone FCM token |
| POST | `/api/unregister` | Remove a phone FCM token |
| POST | `/api/test-notification` | Send a test push to all phones |

Details and examples: [docs/API.md](docs/API.md).

## Notes

- Never commit your real `.env` or `firebase-service-account.json`. Both are in `.gitignore`.
- If Firebase is not configured, the bot still runs and logs alerts — it just cannot send pushes.
- Be kind to the CISIA server: 60 seconds is already fast. Do not lower it much.
