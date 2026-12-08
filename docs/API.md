# API details

Base URL is wherever the server runs, for example `http://192.168.1.10:8000`.
All responses are JSON.

## GET /

Health check.

```json
{ "ok": true, "service": "cent-s-seat-checker" }
```

## GET /api/status

Live checker status. The app Home screen uses this.

```json
{
  "last_check_at": "2026-12-08T23:20:00+05:00",
  "last_check_ok": true,
  "check_interval_seconds": 60,
  "home_rows": 5,
  "available_count": 0,
  "registered_phones": 1,
  "push_enabled": true,
  "calendar_url": "https://testcisia.it/calendario.php?tolc=cents&l=gb&lingua=inglese"
}
```

## GET /api/seats

Current CENT@HOME rows from the last check.

```json
{
  "last_check_at": "2026-12-08T23:20:00+05:00",
  "seats": [
    {
      "university": "Sapienza Università di Roma",
      "city": "Roma",
      "booking_deadline": "06/01/2027",
      "seats": 0,
      "state": "NOT LONGER AVAILABLE",
      "date": "12/01/2027",
      "available": false
    }
  ]
}
```

## GET /api/history?limit=50

Recent seat alerts, newest first. The app Alerts screen uses this.

```json
{
  "alerts": [
    {
      "type": "seat_available",
      "title": "CEnT-S seat available!",
      "body": "Università degli studi di Padova — 17/12/2026, 60 seat(s). Book before 11/12/2026.",
      "university": "Università degli studi di Padova",
      "city": "Padova",
      "date": "17/12/2026",
      "seats": 60,
      "booking_deadline": "11/12/2026",
      "calendar_url": "https://testcisia.it/calendario.php?tolc=cents&l=gb&lingua=inglese",
      "created_at": "2026-12-04T18:28:00+05:00"
    }
  ]
}
```

## POST /api/register

Save a phone's FCM token so it gets seat alerts.
The app calls this automatically on start and when the token changes.

Request:

```json
{ "token": "<fcm-token>", "device_name": "Android phone" }
```

Response:

```json
{ "ok": true, "new": true }
```

`new` is `false` if the token was already known.

## POST /api/unregister

Remove a phone's FCM token.

Request:

```json
{ "token": "<fcm-token>" }
```

Response:

```json
{ "ok": true, "removed": true }
```

## POST /api/test-notification

Send a test push to every registered phone.
If `API_KEY` is set in the server `.env`, send it as a header:

```
X-API-Key: your-key
```

Response:

```json
{ "ok": true, "sent": 1, "push_enabled": true }
```

`sent` is how many phones got it. `push_enabled` is `false` when
Firebase is not configured on the server.
