const test = require('node:test');
const assert = require('node:assert/strict');
const fs = require('node:fs/promises');
const path = require('node:path');
const express = require('express');
const { Pool } = require('pg');
const { createCommerceRouter } = require('../src/modules/commerce/commerce-routes');
const { errorHandler } = require('../src/middleware/error-handler');
const { AppError } = require('../src/shared/errors');

const testDatabaseUrl = process.env.TEST_DATABASE_URL;
let databaseName = '';
try {
  databaseName = new URL(testDatabaseUrl).pathname.replace(/^\//, '');
} catch {}
const allowNonTestDatabaseName = process.env.ALLOW_NON_TEST_DATABASE_NAME === 'true';
let testDatabaseConnectionString = testDatabaseUrl;
try {
  const parsedTestDatabaseUrl = new URL(testDatabaseUrl);
  if (['prefer', 'require', 'verify-ca'].includes(parsedTestDatabaseUrl.searchParams.get('sslmode'))) {
    parsedTestDatabaseUrl.searchParams.set('sslmode', 'verify-full');
  }
  testDatabaseConnectionString = parsedTestDatabaseUrl.toString();
} catch {}
const skipReason = !testDatabaseUrl
  ? 'Set TEST_DATABASE_URL to a dedicated disposable database to run commerce integration tests.'
  : testDatabaseUrl === process.env.DATABASE_URL
    ? 'TEST_DATABASE_URL must not be the same connection string as DATABASE_URL.'
    : !/test/i.test(databaseName) && !allowNonTestDatabaseName
      ? 'TEST_DATABASE_URL must target a database whose name includes "test", or ALLOW_NON_TEST_DATABASE_NAME must be explicitly enabled for a dedicated test database.'
      : false;

test('customer cart and order routes persist data and enforce customer ownership', { skip: skipReason }, async (t) => {
  const schema = `commerce_test_${require('node:crypto').randomUUID().replaceAll('-', '')}`;
  const setupPool = new Pool({ connectionString: testDatabaseConnectionString, max: 1, connectionTimeoutMillis: 5000 });
  let isolatedPool;
  let server;

  try {
    await setupPool.query(`CREATE SCHEMA ${schema}`);
    isolatedPool = new Pool({
      connectionString: testDatabaseConnectionString,
      max: 4,
      connectionTimeoutMillis: 5000,
      options: `-c search_path=${schema},public`,
    });
    const migration = await fs.readFile(path.join(__dirname, '../migrations/001_initial_schema.sql'), 'utf8');
    await isolatedPool.query(migration.replace(/CREATE EXTENSION IF NOT EXISTS pgcrypto;\s*/i, ''));

    const firstUser = await isolatedPool.query(
      `INSERT INTO users (name, email, phone, password_hash, email_verified)
       VALUES ('Test Buyer One', 'buyer-one@example.test', '770000001', 'test-hash', true) RETURNING id`,
    );
    const secondUser = await isolatedPool.query(
      `INSERT INTO users (name, email, phone, password_hash, email_verified)
       VALUES ('Test Buyer Two', 'buyer-two@example.test', '770000002', 'test-hash', true) RETURNING id`,
    );
    const category = await isolatedPool.query("INSERT INTO categories (name_ar) VALUES ('اختبار') RETURNING id");
    const product = await isolatedPool.query(
      `INSERT INTO products (category_id, name_ar, price, stock, images)
       VALUES ($1, 'منتج تجريبي', 12.50, 5, ARRAY['https://example.test/product.jpg']) RETURNING id`,
      [category.rows[0].id],
    );

    const usersByToken = new Map([
      ['buyer-one-token', firstUser.rows[0].id],
      ['buyer-two-token', secondUser.rows[0].id],
    ]);
    function testAuthentication(request, _response, next) {
      const token = (request.get('authorization') || '').replace(/^Bearer\s+/, '');
      const id = usersByToken.get(token);
      if (!id) return next(new AppError(401, 'UNAUTHORIZED', 'A valid access token is required.'));
      request.user = { id, role: 'customer', is_active: true, email_verified: true };
      return next();
    }

    const app = express();
    app.use(express.json());
    app.use('/v1', createCommerceRouter({ databasePool: isolatedPool, authenticateMiddleware: testAuthentication }));
    app.use(errorHandler);
    server = app.listen(0, '127.0.0.1');
    await new Promise((resolve, reject) => {
      server.once('listening', resolve);
      server.once('error', reject);
    });
    const baseUrl = `http://127.0.0.1:${server.address().port}/v1`;
    const buyerOneHeaders = { authorization: 'Bearer buyer-one-token', 'content-type': 'application/json' };
    const buyerTwoHeaders = { authorization: 'Bearer buyer-two-token', 'content-type': 'application/json' };
    const productId = product.rows[0].id;

    const emptyCartResponse = await fetch(`${baseUrl}/cart`, { headers: buyerOneHeaders });
    assert.equal(emptyCartResponse.status, 200);
    assert.equal((await emptyCartResponse.json()).data.items.length, 0);

    const addResponse = await fetch(`${baseUrl}/cart/items`, {
      method: 'POST', headers: buyerOneHeaders, body: JSON.stringify({ productId, quantity: 2 }),
    });
    assert.equal(addResponse.status, 200);
    assert.equal((await addResponse.json()).data.subtotal, '25.00');

    const updateResponse = await fetch(`${baseUrl}/cart/items/${productId}`, {
      method: 'PATCH', headers: buyerOneHeaders, body: JSON.stringify({ quantity: 3 }),
    });
    assert.equal(updateResponse.status, 200);
    assert.equal((await updateResponse.json()).data.subtotal, '37.50');

    const removeResponse = await fetch(`${baseUrl}/cart/items/${productId}`, { method: 'DELETE', headers: buyerOneHeaders });
    assert.equal(removeResponse.status, 200);
    assert.equal((await removeResponse.json()).data.items.length, 0);

    const buyerTwoCartResponse = await fetch(`${baseUrl}/cart`, { headers: buyerTwoHeaders });
    assert.equal((await buyerTwoCartResponse.json()).data.items.length, 0);

    const clearResponse = await fetch(`${baseUrl}/cart`, { method: 'DELETE', headers: buyerOneHeaders });
    assert.equal(clearResponse.status, 200);
    assert.equal((await clearResponse.json()).data.subtotal, '0.00');

    const repopulateResponse = await fetch(`${baseUrl}/cart/items`, {
      method: 'POST', headers: buyerOneHeaders, body: JSON.stringify({ productId, quantity: 2 }),
    });
    assert.equal(repopulateResponse.status, 200);

    const orderResponse = await fetch(`${baseUrl}/orders`, {
      method: 'POST',
      headers: buyerOneHeaders,
      body: JSON.stringify({
        address: { fullName: 'Test Buyer', phone: '770000001', governorate: 'Sanaa', district: 'Old City', street: 'Test Street' },
        paymentMethod: 'cash_on_delivery',
      }),
    });
    assert.equal(orderResponse.status, 201);
    const order = (await orderResponse.json()).data;
    assert.equal(order.total, '25.00');
    assert.equal(order.payment_status, 'pending');
    assert.equal(order.items.length, 1);
    assert.equal(order.items[0].quantity, 2);

    const remainingProduct = await isolatedPool.query('SELECT stock FROM products WHERE id = $1', [productId]);
    assert.equal(remainingProduct.rows[0].stock, 3);
    const emptiedCart = await fetch(`${baseUrl}/cart`, { headers: buyerOneHeaders });
    assert.equal((await emptiedCart.json()).data.items.length, 0);

    const ownOrderResponse = await fetch(`${baseUrl}/orders/${order.id}`, { headers: buyerOneHeaders });
    assert.equal(ownOrderResponse.status, 200);
    assert.equal((await ownOrderResponse.json()).data.id, order.id);
    const otherOrderResponse = await fetch(`${baseUrl}/orders/${order.id}`, { headers: buyerTwoHeaders });
    assert.equal(otherOrderResponse.status, 404);

    const ownerOrders = await fetch(`${baseUrl}/orders`, { headers: buyerOneHeaders });
    assert.equal((await ownerOrders.json()).data.length, 1);
    const otherOrders = await fetch(`${baseUrl}/orders`, { headers: buyerTwoHeaders });
    assert.equal((await otherOrders.json()).data.length, 0);

    const unauthorized = await fetch(`${baseUrl}/cart`);
    assert.equal(unauthorized.status, 401);
  } finally {
    if (server) await new Promise((resolve) => server.close(resolve));
    if (isolatedPool) await isolatedPool.end();
    await setupPool.query(`DROP SCHEMA IF EXISTS ${schema} CASCADE`).catch(() => {});
    await setupPool.end();
  }
});
