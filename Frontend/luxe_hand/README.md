# Lux Hand — Flutter app

Arabic-first Flutter storefront for Lux Hand, a Yemeni handmade-goods business. The app uses GetX for MVC-style routing and state, and connects to the Express API under `Backend/`.

## Run

Resolve the packages listed in `pubspec.yaml` with your Flutter IDE or Flutter SDK, then run the `luxe_hand` app. The default API URL targets a local backend: Android emulator uses `http://10.0.2.2:4000/v1`; Flutter web and iOS simulator use `http://localhost:4000/v1` (iOS may require a local HTTPS endpoint because of App Transport Security).

For a deployed API, configure the public base URL at build time with `LUX_HAND_API_URL` using your Flutter build system. Release builds reject missing or non-HTTPS API URLs. Never put credentials or private keys in the Flutter app.

## Structure

- `lib/app/controllers/` — GetX controllers for authentication, catalog, cart, and preferences.
- `lib/app/data/` — API client, repositories, models, and secure session storage.
- `lib/app/views/` — storefront, authentication, checkout, settings, and admin surfaces.
- `lib/app/routes/` — named GetX routes.

## Backend connection status

The app reads the live catalog from Neon through the Express API. Signed-in customers can sync their cart to the database and submit orders; prices and stock are revalidated by the server. The admin dashboard reads store metrics and orders, and order status changes are authorized by the backend. Access and refresh tokens use platform secure storage; theme and font-size preferences remain device settings.

The connected Neon database is provisioned and has the four starter categories and products from the supplied SQL. Placeholder `.example` image URLs were omitted so the app uses its normal image fallback until real product images are added. The provided SQL creates PostgreSQL roles and RLS policies that do not fit this Neon/API setup, so the existing `customer`/`admin` model and backend authorization are retained. No default administrator or password is created.

For deployed Flutter builds, set `LUX_HAND_API_URL` to the HTTPS API base ending in `/v1`. Flutter Web additionally requires its exact origin in the backend `CORS_ORIGINS` allowlist. Jawali and Al-Kuraimi orders are recorded as pending; this app does not collect or confirm wallet payments.
