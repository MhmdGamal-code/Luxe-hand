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

Authentication, email verification, password reset, current-user lookup, and public catalog reads target the routes currently present in `Backend/`. Cart items are session-only for now. Checkout/payment and admin actions are intentionally presented as unavailable until their corresponding server routes and server-side authorization are implemented. Product/category content is read from the API; no sample catalog data is embedded in the app.

Theme and font-size preferences are stored on-device. Access and refresh tokens are stored using platform secure storage. Apply database migrations separately when the database owner is ready; this app work does not run migrations or seed data.
