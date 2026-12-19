BEGIN;

CREATE INDEX IF NOT EXISTS orders_created_idx ON orders (created_at DESC);
CREATE INDEX IF NOT EXISTS orders_paid_total_idx ON orders (total) WHERE payment_status = 'paid';
CREATE INDEX IF NOT EXISTS products_created_idx ON products (created_at DESC);
CREATE INDEX IF NOT EXISTS users_created_idx ON users (created_at DESC);

COMMIT;
