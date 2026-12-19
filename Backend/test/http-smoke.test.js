const test = require('node:test');
const assert = require('node:assert/strict');
const { app } = require('../src/app');

test('health and OpenAPI endpoints respond without database setup', async () => {
  const server = app.listen(0, '127.0.0.1');
  await new Promise((resolve, reject) => {
    server.once('listening', resolve);
    server.once('error', reject);
  });

  try {
    const { port } = server.address();
    const health = await fetch(`http://127.0.0.1:${port}/v1/health`);
    assert.equal(health.status, 200);
    assert.equal((await health.json()).data.status, 'ok');

    const openapi = await fetch(`http://127.0.0.1:${port}/docs/openapi.json`);
    assert.equal(openapi.status, 200);
    const document = await openapi.json();
    assert.equal(document.openapi, '3.0.3');
    assert.ok(document.paths['/auth/register']);
    assert.ok(document.paths['/cart']);
    assert.ok(document.paths['/cart/items/{productId}']);
    assert.ok(document.paths['/orders']);
    assert.ok(document.paths['/orders/{id}']);

    const databaseUrl = process.env.DATABASE_URL;
    process.env.DATABASE_URL ||= 'postgres://test-only.invalid/not-used';
    try {
      const cart = await fetch(`http://127.0.0.1:${port}/v1/cart`);
      assert.equal(cart.status, 401);
      assert.equal((await cart.json()).error.code, 'UNAUTHORIZED');
    } finally {
      if (!databaseUrl) delete process.env.DATABASE_URL;
    }
  } finally {
    await new Promise((resolve, reject) => server.close((error) => error ? reject(error) : resolve()));
  }
});
