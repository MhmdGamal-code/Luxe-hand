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
  } finally {
    await new Promise((resolve, reject) => server.close((error) => error ? reject(error) : resolve()));
  }
});
