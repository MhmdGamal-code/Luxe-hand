# Lux Hand API

Node.js + Express REST API for the Lux Hand commerce application. The API uses the connected Neon PostgreSQL database for authentication, the catalog, carts, and orders. The current Neon schema matches `migrations/001_initial_schema.sql`; `migrations/002_seed_catalog.sql` adds idempotent starter categories and products without the placeholder image URLs from the supplied setup script; `migrations/003_admin_performance_indexes.sql` adds indexes for the admin dashboard, order, product, and user listings.

## Stack and layout

- Node.js / Express 5, CommonJS
- PostgreSQL through `pg` and parameterized queries
- Routes → controllers → services → repositories
- JWT access tokens (15 minutes) and rotating, opaque-to-storage refresh tokens (30 days)
- bcrypt password hashing, email OTP verification, lockout and throttling
- Zod validation, Helmet, allowlisted CORS, OpenAPI/Swagger UI

```text
src/
  config/       PostgreSQL pool
  middleware/   authentication, errors, async boundary
  modules/      auth, users, catalog, health
  shared/       application errors
migrations/     SQL schema files (not applied automatically)
docs/           OpenAPI definition
```

## Run locally

1. Install Node.js 20 or newer.
2. Install dependencies with your package manager (`npm install`).
3. Provide runtime configuration in the deployment environment or a local ignored `.env` file. Start from `.env.example` and supply actual secret values securely; do not commit `.env`.
4. The connected Neon database is already provisioned. For a fresh database, apply `migrations/001_initial_schema.sql`, `migrations/002_seed_catalog.sql`, and `migrations/003_admin_performance_indexes.sql` through the approved database migration workflow. **The server does not run migrations or seeds.**
5. Start with `npm start`; run tests with `npm test`. The commerce database integration test is skipped by default. Set `TEST_DATABASE_URL` to a dedicated disposable database whose database name contains `test`. If the dedicated test database has another name, set `ALLOW_NON_TEST_DATABASE_NAME=true` for that test invocation only; the test still refuses to run when `TEST_DATABASE_URL` exactly matches `DATABASE_URL`. The test creates and drops a unique schema and applies the existing migration only inside that schema.

Required for authenticated/database-backed routes: `DATABASE_URL`, `JWT_ACCESS_SECRET`, and `JWT_REFRESH_SECRET`. JWT secrets must each contain at least 32 bytes and be distinct. Email OTP delivery additionally requires SMTP settings (`SMTP_HOST`, `SMTP_PORT`, `SMTP_USER`, `SMTP_PASS`, `SMTP_FROM`). Missing auth keys make auth fail closed; missing email settings returns a service-unavailable error rather than pretending a code was sent. The connected Neon variables may supply the database connection automatically in Vercel, but no credentials are stored in source.

`CORS_ORIGINS` is a comma-separated exact-origin allowlist. Configure only trusted app origins. `TRUST_PROXY=true` should be used only behind a trusted proxy. Production deployments must use HTTPS.

## API

- Health: `GET /v1/health`
- Auth: `/v1/auth/{register,verify-email,resend-otp,login,refresh,logout,forgot-password,reset-password}`
- Profile: `GET /v1/users/me`
- Catalog: `GET /v1/catalog/categories`, `GET /v1/catalog/products`, `GET /v1/catalog/products/:id`
- Customer cart: `GET/DELETE /v1/cart`, `POST /v1/cart/items`, `PATCH/DELETE /v1/cart/items/:productId`
- Customer orders: `POST/GET /v1/orders`, `GET /v1/orders/:id` (all order reads are scoped to the authenticated customer)
- Admin management: `/v1/admin/*`
- OpenAPI: `GET /docs/openapi.json`
- Swagger UI: `/docs`

See `docs/openapi.js` for request shapes and documented responses. Yemeni phone numbers are validated as 9 digits beginning with `7`, without country code. Prices are represented in YER in the schema.

## Security notes

- Passwords use bcrypt cost 12. OTPs and refresh credentials are stored only as SHA-256 digests.
- OTP validity is ten minutes with at most five verification attempts; auth endpoints have IP rate limiting.
- Refresh rotation is transactional and one-time. Password resets revoke existing refresh tokens.
- Account lockout begins after five failed passwords and lasts fifteen minutes.
- Protected requests re-check active/verified account state; roles come from PostgreSQL, not token input.
- SQL values are parameterized. Request bodies are size-limited and validated. Errors omit SQL and credential details.
- No migration, seed, or database script is run by the application.

## Current phase boundaries

Customer cart and order endpoints plus admin management are implemented. Order creation reserves inventory transactionally, snapshots item prices, and records payment as pending; it does not initiate or confirm Jawali or Al-Kuraimi payments. Admin cancellation restores reserved inventory. Payment provider confirmation and account/profile changes beyond the current profile read remain separate work. Admin bootstrap must use a separately authorized workflow and must never be exposed as public self-service registration.
