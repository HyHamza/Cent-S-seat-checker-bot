# CEnT-S Seat Checker — Flutter app

Modern glass UI app for the seat checker bot:

- **Home** — live checker status and current CENT@HOME sessions
- **Alerts** — recent seat notifications from the server
- **Settings** — server address, connection test, test notification

The app registers its FCM token with the server automatically,
so seat alerts arrive as push notifications.

## Run it

```bash
# generate android/ios folders (first time only, keep the package name)
flutter create --org com.hyhamza --project-name cents_seat_checker .

# settings
cp .env.example .env   # set SERVER_URL

flutter pub get
flutter run
```

Before push notifications work, add `google-services.json` to
`android/app/` — full steps in [../docs/FCM_SETUP.md](../docs/FCM_SETUP.md).

## Settings (.env)

| Variable | Example | Meaning |
|---|---|---|
| `SERVER_URL` | `http://192.168.1.10:8000` | Seat checker server address |
| `API_KEY` | empty | Only if set on the server |

The server address can also be changed in the app under Settings.
