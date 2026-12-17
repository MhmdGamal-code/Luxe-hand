# Lux Hand backend architecture

```text
Flutter (GetX MVC, Arabic/RTL)
          │ HTTPS / JSON / JWT
          ▼
Express routes → controllers → services → repositories
          │ parameterized SQL / connection pool
          ▼
      PostgreSQL (Neon)
```

## Initial data model

```text
users 1──* otp_codes
users 1──* refresh_tokens
users 1──1 carts 1──* cart_items *──1 products *──1 categories
users 1──* orders 1──* order_items *──1 products
users 1──* activity_logs
```

`migrations/001_initial_schema.sql` includes the initial tables, foreign keys, constraints, and indexes. It remains unapplied until the project owner explicitly applies it. `activity_logs` is append-oriented audit data; sensitive credentials and OTP plaintext never belong in its metadata.
