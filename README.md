# Bazaroo – বাজারু

**আপনার পণ্য, সবার বাজার। · Buy Local. Sell Anywhere.**

A Bangla-first Flutter marketplace for Bangladesh. Anyone can buy and sell: farmers, fishers,
poultry and livestock keepers, home cooks, artisans, shopkeepers, and individual sellers.

> **Phase 1: frontend only.** All data is local mock data behind repository interfaces,
> so a Django REST Framework backend can be connected later without UI changes.

## Run

```bash
flutter pub get
flutter run                      # on a connected Android device / emulator
flutter test                     # 23 unit + widget tests
flutter build apk --release --target-platform android-arm,android-arm64      # shareable APK → build/app/outputs/flutter-apk/app-release.apk
```

Requires Flutter 3.50+ (uses `package:material_ui`), JDK 17+, and the Android SDK (API 36).

### Demo login
| | |
|---|---|
| Ready-made account | mobile **01700000000**, password **123456** |
| OTP for registration / password reset | **123456** (no SMS is sent) |

## Architecture

```
lib/
  core/        config (env), constants, theme, router, services (GPS, image picker),
               storage (SharedPreferences + secure storage), utils (Bangla format,
               distance, validators), errors, shared widgets
  data/        models · repositories/interfaces (abstract) · repositories/mock
               (local implementations) · mock_data (products, sellers, BD locations)
  features/    splash, onboarding, authentication, location, home, categories,
               products, search, sell, favorites, orders, seller_dashboard, chat,
               notifications, profile, services (bookings, shops, parlours),
               community (পোস্ট), shell (bottom navigation)
```

* **State:** Riverpod 3 (`Notifier` / `AsyncNotifier`). **Navigation:** GoRouter with
  `StatefulShellRoute` (each tab keeps its own state).
* **DI:** `data/repositories/repository_providers.dart`. Swap a `Mock…Repository` for an
  API implementation there.
* **Config:** `--dart-define=APP_ENV=production --dart-define=API_BASE_URL=https://…`

## Location
* Real device GPS via Geolocator, after a friendly pre-permission screen. Handles denied,
  permanently denied, GPS-off, timeout, and unavailable. Foreground only; background
  location is never requested.
* Manual selection: বিভাগ → জেলা → উপজেলা → ইউনিয়ন → এলাকা. All 8 divisions and 64
  districts are included, with sample upazilas and unions. Manual picks use **approximate**
  district-centre coordinates, and the UI labels these distances "প্রায়".
* Demo seller coordinates are clearly labelled mock data (`mock_sellers.dart`). They are
  never shown as the user's location.

## Backend integration notes (Django REST Framework)
1. Implement `AuthRepository`, `ProductRepository`, `OrderRepository`, `ChatRepository`,
   `NotificationRepository`, `CategoryRepository`, `SellerRepository`,
   `ServiceRepository`, and `CommunityRepository` with Dio.
   Models already have `toJson` / `fromJson`.
2. Return them from `repository_providers.dart` when `AppConfig.useMockData` is false.
3. Store the JWT in `SessionStore` (flutter_secure_storage).
4. Chat: implement `ChatRepository.incoming` with a WebSocket (e.g. Django Channels).
5. Product images: upload the local file paths from the sell form as multipart data and
   store the returned URLs.
6. Nearby: add a geo query endpoint (PostGIS `ST_DWithin`) and keep `distanceToProduct`
   for display.
