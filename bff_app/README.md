# BFF: Budget Friendly Food – Eat Big, Spend Small

Flutter app for finding affordable meals near campus within your budget.

## Team
| Code | Member | Builds |
| --- | --- | --- |
| KB | Kobe (lead) | Splash, Login, Register, Location, Home, Notifications, Account |
| RJ | Rjon | Search, Filters, Establishment details, Saved |
| BR | Bryan | Map, Location, Directions |
| CO | Coleen | Ratings & reviews |
| KE | Keith | Contributions and My submissions |
| JD | JD | Admin and back end |

## Run the app
```
flutter pub get
flutter run -d chrome     # quick test in the browser
flutter run               # on an Android phone or emulator
```

## Folders
- `lib/core/theme` – colors, text styles, theme (use these, no hard-coded colors or fonts)
- `lib/core/widgets` – shared widgets
- `lib/core/routes.dart` – every route name
- `lib/features/<module>` – each member's screens
- `lib/data` – Supabase, models and services

## Git rules
1. Work only on your branch: `feature/kb`, `feature/rj`, `feature/br`, `feature/co`, `feature/ke`, `feature/jd`.
2. Every morning: Fetch origin, then Branch → Update from main.
3. Commit small with clear messages, then Push origin.
4. When a screen is done, open a Pull Request to `main`. Kobe reviews and merges.
5. Never commit Supabase keys.
