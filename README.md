# EventSnap

A shared event photo gallery built with Flutter (Android and Web). A host creates an event and gets a QR code. Guests join from the app or a browser, then upload and view photos.

## Features
- Sign up and login
- Create events and share them with a QR code
- Join as a guest
- Upload, view, like and delete photos
- Host approval for uploads and a guest list

## How to run

Requires Flutter 3.44 or newer.

1. Create a `config.json` file in the project folder:

```json
{ "SUPABASE_URL": "", "SUPABASE_ANON_KEY": "", "WEB_URL": "" }
```

2. Run:

```
flutter create --platforms=android,web --project-name eventsnap .
flutter pub get
flutter run --dart-define-from-file=config.json
```

With empty values the app runs in demo mode (guest code: `ALSR26`). To use a real backend, run `supabase/schema.sql` in a Supabase project and add its URL and anon key to `config.json`.
