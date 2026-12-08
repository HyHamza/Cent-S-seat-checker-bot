# Firebase (FCM) setup for push notifications

You need two files from the same Firebase project:

1. **Server:** `firebase-service-account.json` (private key, never commit it)
2. **App:** `google-services.json` (goes in `app/android/app/`)

## Step 1: Create a Firebase project

1. Go to https://console.firebase.google.com
2. **Add project** → name it anything, e.g. `cent-s-seat-checker`
3. Google Analytics is optional — you can turn it off.

## Step 2: Add the Android app

1. In the project, click the **Android** icon to add an app.
2. Android package name: **`com.hyhamza.cents_seat_checker`**
   (this must match exactly — it is set when you run `flutter create`)
3. Download **`google-services.json`**.
4. Put it in `app/android/app/google-services.json`.

## Step 3: Get the server key

1. Firebase console → gear icon → **Project settings**.
2. Open the **Service accounts** tab.
3. Click **Generate new private key** → download the JSON file.
4. Rename it to `firebase-service-account.json`.
5. Put it in the project root (next to `.env`), or set its path in `.env`:

```
FIREBASE_CREDENTIALS=./firebase-service-account.json
```

## Step 4: Android project tweaks

After `flutter create`, open `app/android/app/build.gradle` (or `build.gradle.kts`)
and make sure the Google services plugin is applied. With recent Flutter
versions you add this line near the top, with the other plugins:

```gradle
id 'com.google.gms.google-services'
```

And in `app/android/build.gradle`, inside `buildscript` dependencies
(or the plugins block, depending on your Flutter version), add:

```gradle
classpath 'com.google.gms:google-services:4.4.2'
```

If `flutter run` complains about a missing plugin, follow the error —
it usually tells you the exact line to add.

## Step 5: Test it

1. Start the server. The log should say:
   `Firebase ready, push notifications are ON`
2. Run the app on your phone and allow notifications.
3. In the app: Settings → **Send test notification**.
4. The push should arrive in a few seconds.

## Common problems

- **"Firebase key not found" in server log** — the path in `.env`
  (`FIREBASE_CREDENTIALS`) is wrong, or the file is not there.
- **App crashes on start / Firebase error** — `google-services.json`
  is missing from `app/android/app/`, or the package name does not match.
- **Test says sent to 0 phones** — the phone never registered.
  Check the app can reach the server (Settings → Test connection),
  then tap **Register this phone again**.
- **No notification in foreground** — the app shows foreground pushes
  itself through a local notification. Make sure notification
  permission is allowed for the app in Android settings.
