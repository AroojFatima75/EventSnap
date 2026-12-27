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

## Tech stack
- Flutter and Dart (Android and Web)
- Supabase (optional backend)
- QR codes: qr_flutter and mobile_scanner

## Getting started

Requires Flutter 3.44 or newer.

Create a `config.json` file in the project folder:

```json
{ "SUPABASE_URL": "", "SUPABASE_ANON_KEY": "", "WEB_URL": "" }
```

Then run:

```
flutter create --platforms=android,web --project-name eventsnap .
flutter pub get
flutter run --dart-define-from-file=config.json
```

With empty values the app runs in demo mode. Guest code: `ALSR26`
