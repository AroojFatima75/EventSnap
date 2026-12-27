# EventSnap

Flutter app (Android + Web). Host event banata hai, QR milta hai, guests app ya browser se join karke photos upload aur dekhte hain.

## 1. Pehli baar chalana (demo data, koi account nahi chahiye)

Flutter 3.44 ya us se naya chahiye (`flutter --version`; purana ho to `flutter upgrade`).
Is folder mein terminal kholo:

    flutter create --platforms=android,web --project-name eventsnap .
    flutter pub get
    flutter run --dart-define-from-file=config.json

Pehli command Android aur Web ki baqi files banati hai, aap ka code nahi badalti.

Demo mode mein:
- Login: jo form mein pehle se likha hai, woh chalega.
- Guest code: `ALSR26`
- Data sirf isi device ki memory mein rehta hai. App band karne par reset ho jata hai, aur doosre phone ko nazar nahi aata.

## 2. Asli data (Supabase, free)

1. supabase.com par project banao.
2. SQL Editor mein `supabase/schema.sql` ka poora text paste karke **Run** karo (sirf ek baar).
3. Authentication settings mein:
   - **Allow anonymous sign-ins**: ON (guests ke liye zaroori)
   - **Confirm email**: OFF (testing asaan rehti hai)
4. Project settings se Project URL aur anon (public) key copy karke `config.json` mein dalo.
   `service_role` key kabhi app mein mat dalna.
5. Dobara chalao: `flutter run --dart-define-from-file=config.json`

## 3. Web guest join + QR

    flutter build web --release --dart-define-from-file=config.json

`build/web` folder ko kisi host par daalo (jaise Netlify, drag and drop). Jo link mile usay
`config.json` mein `WEB_URL` mein likho, phir web aur APK **dono dobara build** karo:

    flutter build web --release --dart-define-from-file=config.json
    flutter build apk --release --dart-define-from-file=config.json

Ab QR phone ke normal camera se scan karne par browser mein join page kholta hai.
`WEB_URL` khali ho to QR sirf app ke andar wale scanner se chalta hai.

## Features
Splash, onboarding, sign up / login, events (Live, Upcoming, Past), event banana + house rules,
QR ticket, QR scanner, guest join, gallery (All, Top liked, My uploads), camera/gallery upload
with progress, likes, delete, host approval queue, guest list, profile.

## Canva design se farq (abhi shamil nahi)
- Google login, Alerts screen, poora album ZIP download, Auto-close, Dark mode.
- "Allow downloads" sirf photo ka link copy karne ka button dikhata/chupata hai (Supabase mode).
- Gallery har 8 second mein refresh hoti hai (realtime socket nahi).

## Code ka naqsha
- `lib/screens/` screens
- `lib/data/repo.dart` data ka interface; `demo_repo.dart` sample data; `supabase_repo.dart` asli backend
- `supabase/schema.sql` tables, security rules, storage
- `test/widget_test.dart` chhote tests: `flutter test`

## Agar error aaye
`flutter clean`, phir `flutter pub get`. Phir bhi aaye to poora error message copy karke bhejo.
