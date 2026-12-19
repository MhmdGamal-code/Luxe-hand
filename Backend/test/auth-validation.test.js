const test = require('node:test');
const assert = require('node:assert/strict');
const { registerSchema, loginSchema, emailCodeSchema } = require('../src/modules/auth/auth-validation');

test('registration accepts a Yemeni 9-digit mobile without country code', () => {
  const result = registerSchema.safeParse({ name: 'مالك', email: 'OWNER@example.com', phone: '770030074', password: 'StrongPass1!' });
  assert.equal(result.success, true);
  assert.equal(result.data.email, 'owner@example.com');
});

test('registration rejects international phone numbers and weak passwords', () => {
  assert.equal(registerSchema.safeParse({ name: 'مالك', email: 'owner@example.com', phone: '+967770030074', password: 'StrongPass1!' }).success, false);
  assert.equal(registerSchema.safeParse({ name: 'مالك', email: 'owner@example.com', phone: '770030074', password: 'password' }).success, false);
});

test('authentication inputs reject extra fields and malformed OTPs', () => {
  assert.equal(loginSchema.safeParse({ email: 'owner@example.com', password: 'x', isAdmin: true }).success, false);
  assert.equal(emailCodeSchema.safeParse({ email: 'owner@example.com', code: '123' }).success, false);
});
