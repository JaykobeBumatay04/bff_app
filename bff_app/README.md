# BFF: Budget Friendly Food – Eat Big, Spend Small

A Flutter app for finding affordable meals near the University of Santo Tomas.
Users search by craving and budget, browse nearby places on a map, read and
write reviews, save favorites, and contribute new places or price updates that
an administrator reviews before they go live.

- Web version: https://bff-ust.pages.dev
- Android APK: tinyurl.com/2jswmdcf

## Team (Group 1, 3CSD – ICS26011)
| Code | Member | Module |
| --- | --- | --- |
| KB | Jaykobe Kyle Bumatay (lead) | Splash, Login, Register, Location, Home, Notifications, Account |
| RJ | Rjon Artrey Cairo Timpog | Search, Filters, Categories, Establishment details, Saved |
| BR | Bryan Flores | Map, Location, Directions |
| CO | Jysrael Jan Coleen Bacinillo | Ratings and reviews |
| KE | Keith Loise Cabrera | Contributions and My submissions |
| JD | Jowey Deandre Marasigan | Backend (Supabase) and Admin |

## Tech stack
Flutter and Dart · Supabase (PostgreSQL, Auth, Storage, Row Level Security) ·
flutter_map with OpenStreetMap · geolocator · image_picker · url_launcher ·
shared_preferences · google_fonts (Poppins)

## Project structure (MVC)
```
lib/
  main.dart
  models/        data classes (Place, Meal, Review, AppNotification, ...)
  services/      the only code that talks to Supabase
  controllers/   app state and rules (ChangeNotifier)
  views/
    screens/     screens per module (account, home, search, saved, map,
                 reviews, contribute, admin, notifications)
    widgets/     shared widgets (buttons, inputs, cards, chips, ...)
  core/          theme, routes and helpers
supabase/
  schema.sql     database tables, policies and the approve_submission function
test/            widget and flow tests
```

## Run the app
The Supabase URL and publishable key are passed at build time and are not
stored in the source code.

```
flutter pub get
flutter run -d chrome --dart-define=SUPABASE_URL=<url> --dart-define=SUPABASE_ANON_KEY=<publishable key>
flutter build apk --release --dart-define=SUPABASE_URL=<url> --dart-define=SUPABASE_ANON_KEY=<publishable key>
```

Without the keys the app still opens and shows a "Supabase is not configured"
message instead of crashing.

## Tests
```
flutter analyze
flutter test
```
