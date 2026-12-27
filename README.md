# EventSnap

A shared event photo gallery built with Flutter (Android and Web). A host creates an event and gets a QR code. Guests join from the app or a browser, then upload and view photos.

## Features
- Splash, onboarding, sign up and login
- Event list: Live, Upcoming and Past
- Event creation with house rules
- QR ticket, QR scanner and guest join
- Gallery: All, Top liked and My uploads
- Upload from camera or gallery, with progress
- Likes and delete
- Host approval queue, guest list and profile

## Getting started (demo mode, no account needed)

Requires Flutter 3.44 or newer (`flutter --version`, or `flutter upgrade`).

`config.json` is not included in the repository. Create it in the project folder:

```json
{ "SUPABASE_URL": "", "SUPABASE_ANON_KEY": "", "WEB_URL": "" }
```

Then run:

```
flutter create --platforms=android,web --project-name eventsnap .
flutter pub get
flutter run --dart-define-from-file=config.json
```

In demo mode:
- Log in with the details already filled in on the form.
- Guest code: `ALSR26`
- Data is kept in memory only. It resets when the app closes and is not shared between devices.

## Using a real backend (Supabase)

1. Create a project on supabase.com.
2. In the SQL Editor, paste the contents of `supabase/schema.sql` and click **Run** (once only).
3. In the Authentication settings:
   - **Allow anonymous sign-ins**: ON (required for guests)
   - **Confirm email**: OFF (makes testing easier)
4. Copy the Project URL and the anon (public) key into `config.json`. Never put the `service_role` key in the app.
5. Run again: `flutter run --dart-define-from-file=config.json`

## Web guest join and QR

```
flutter build web --release --dart-define-from-file=config.json
```

Upload the `build/web` folder to a web host such as Netlify. Put the resulting link in `WEB_URL` in `config.json`, then build both the web app and the APK again:

```
flutter build web --release --dart-define-from-file=config.json
flutter build apk --release --dart-define-from-file=config.json
```

Scanning the QR code with a phone camera now opens the join page in the browser. If `WEB_URL` is empty, the QR code only works with the in-app scanner.

## Not included yet
- Google login, Alerts screen, ZIP download of a full album, auto-close and dark mode
- "Allow downloads" only shows or hides a button that copies the photo link (Supabase mode)
- The gallery refreshes every 8 seconds instead of using a realtime connection

## Project structure
- `lib/screens/`: app screens
- `lib/data/repo.dart`: data interface
- `lib/data/demo_repo.dart`: sample data
- `lib/data/supabase_repo.dart`: Supabase backend
- `supabase/schema.sql`: tables, security rules and storage
- `test/widget_test.dart`: tests (`flutter test`)

## Troubleshooting
Run `flutter clean`, then `flutter pub get`.
