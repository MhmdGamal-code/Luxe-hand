const bcrypt = require('bcryptjs');
const crypto = require('node:crypto');
const jwt = require('jsonwebtoken');
const { pool } = require('../../config/database');
const { AppError } = require('../../shared/errors');
const { getAccessSecret } = require('../../middleware/authenticate');
const { assertEmailConfigured, sendOtp } = require('./email-service');
const repository = require('./auth-repository');

const OTP_TTL_MS = 10 * 60 * 1000;
const REFRESH_TTL_MS = 30 * 24 * 60 * 60 * 1000;
const ACCESS_TTL_SECONDS = 15 * 60;
const OTP_PURPOSES = new Set(['verify_email', 'reset_password']);

function getRefreshSecret() {
  const secret = process.env.JWT_REFRESH_SECRET;
  if (!secret || Buffer.byteLength(secret) < 32 || secret === process.env.JWT_ACCESS_SECRET) {
    throw new AppError(503, 'AUTH_NOT_CONFIGURED', 'Authentication requires a distinct JWT_REFRESH_SECRET of at least 32 bytes.');
  }
  return secret;
}

function hashToken(token) {
  return crypto.createHash('sha256').update(token).digest('hex');
}

function makeOtp() {
  return crypto.randomInt(0, 1_000_000).toString().padStart(6, '0');
}

function hashOtp(code) {
  return crypto.createHmac('sha256', getAccessSecret()).update(code).digest('hex');
}

function issueAccessToken(user) {
  return jwt.sign({}, getAccessSecret(), {
    algorithm: 'HS256',
    subject: user.id,
    issuer: 'lux-hand-api',
    audience: 'lux-hand-app',
    expiresIn: ACCESS_TTL_SECONDS,
  });
}

function createRawRefreshToken(userId) {
  return jwt.sign({ nonce: crypto.randomBytes(32).toString('hex') }, getRefreshSecret(), {
    algorithm: 'HS256',
    subject: userId,
    issuer: 'lux-hand-api',
    audience: 'lux-hand-refresh',
    expiresIn: '30d',
  });
}

async function createOtp({ userId, email, purpose }) {
  getAccessSecret();
  assertEmailConfigured();
  const code = makeOtp();
  await repository.storeOtp({
    userId,
    codeHash: hashOtp(code),
    purpose,
    expiresAt: new Date(Date.now() + OTP_TTL_MS),
  });
  await sendOtp({ email, code, purpose });
}

async function register({ name, email, phone, password }) {
  getAccessSecret();
  getRefreshSecret();
  assertEmailConfigured();
  const passwordHash = await bcrypt.hash(password, 12);
  let user;
  try {
    user = await repository.createUser({ name, email, phone, passwordHash });
  } catch (error) {
    if (error.code === '23505') throw new AppError(409, 'ACCOUNT_EXISTS', 'An account with this email or phone already exists.');
    throw error;
  }
  await createOtp({ userId: user.id, email, purpose: 'verify_email' });
  await repository.writeAuditLog({ userId: user.id, action: 'auth.register', entity: 'user', entityId: user.id });
  return { message: 'A verification code has been sent to your email address.' };
}

async function resendOtp(email, purpose = 'verify_email') {
  if (!OTP_PURPOSES.has(purpose)) throw new AppError(400, 'INVALID_PURPOSE', 'Unsupported verification purpose.');
  const result = await pool.query(
    'SELECT id, email_verified, is_active FROM users WHERE email = $1',
    [email],
  );
  const user = result.rows[0];
  if (user && user.is_active && !(purpose === 'verify_email' && user.email_verified)) {
    await createOtp({ userId: user.id, email, purpose });
  }
  return { message: 'If the account can receive a code, one will be sent shortly.' };
}

async function verifyOtp({ email, code, purpose = 'verify_email' }) {
  if (!OTP_PURPOSES.has(purpose)) throw new AppError(400, 'INVALID_PURPOSE', 'Unsupported verification purpose.');
  const record = await repository.findUserForOtp(email, purpose);
  if (!record || record.attempts >= 5 || new Date(record.expires_at).getTime() <= Date.now()) {
    throw new AppError(400, 'INVALID_CODE', 'The code is invalid or expired.');
  }
  if (!crypto.timingSafeEqual(Buffer.from(record.code_hash), Buffer.from(hashOtp(code)))) {
    await repository.incrementOtpAttempts(record.otp_id);
    throw new AppError(400, 'INVALID_CODE', 'The code is invalid or expired.');
  }
  const consumed = await repository.consumeOtpAndVerify({ otpId: record.otp_id, userId: record.id, purpose });
  if (!consumed) throw new AppError(400, 'INVALID_CODE', 'The code is invalid or expired.');
  if (purpose === 'verify_email') {
    await repository.writeAuditLog({ userId: record.id, action: 'auth.verify_email', entity: 'user', entityId: record.id });
    return { message: 'Email verified. You can now sign in.' };
  }
  return { message: 'Code verified. Submit it with your new password to reset your account.' };
}

async function login({ email, password }) {
  const user = await repository.findUserByEmail(email);
  if (!user || !user.is_active) throw new AppError(401, 'INVALID_CREDENTIALS', 'Email or password is incorrect.');
  if (user.locked_until && new Date(user.locked_until).getTime() > Date.now()) {
    throw new AppError(423, 'ACCOUNT_LOCKED', 'Too many failed attempts. Try again in 15 minutes.');
  }
  const validPassword = await bcrypt.compare(password, user.password_hash);
  if (!validPassword) {
    const attempts = (user.failed_login_attempts || 0) + 1;
    await repository.recordFailedLogin(user.id, attempts, attempts >= 5);
    await repository.writeAuditLog({ userId: user.id, action: 'auth.login_failed', entity: 'user', entityId: user.id });
    throw new AppError(attempts >= 5 ? 423 : 401, attempts >= 5 ? 'ACCOUNT_LOCKED' : 'INVALID_CREDENTIALS', attempts >= 5 ? 'Too many failed attempts. Try again in 15 minutes.' : 'Email or password is incorrect.');
  }
  if (!user.email_verified) throw new AppError(403, 'EMAIL_NOT_VERIFIED', 'Verify your email before signing in.');

  const refreshToken = createRawRefreshToken(user.id);
  await repository.clearFailedLogins(user.id);
  await repository.saveRefreshToken({ userId: user.id, tokenHash: hashToken(refreshToken), expiresAt: new Date(Date.now() + REFRESH_TTL_MS) });
  await repository.writeAuditLog({ userId: user.id, action: 'auth.login', entity: 'user', entityId: user.id });
  return {
    accessToken: issueAccessToken(user),
    refreshToken,
    tokenType: 'Bearer',
    expiresIn: ACCESS_TTL_SECONDS,
    user: { id: user.id, name: user.name, email: user.email, phone: user.phone, role: user.role },
  };
}

async function refresh(rawToken) {
  let claims;
  try {
    claims = jwt.verify(rawToken, getRefreshSecret(), { algorithms: ['HS256'], issuer: 'lux-hand-api', audience: 'lux-hand-refresh' });
  } catch {
    throw new AppError(401, 'INVALID_REFRESH_TOKEN', 'The refresh token is invalid or expired.');
  }
  const nextRefresh = createRawRefreshToken(claims.sub);
  const userId = await repository.rotateRefreshToken({ oldHash: hashToken(rawToken), newHash: hashToken(nextRefresh), expiresAt: new Date(Date.now() + REFRESH_TTL_MS) });
  if (!userId) throw new AppError(401, 'INVALID_REFRESH_TOKEN', 'The refresh token has already been used or revoked.');
  const userResult = await pool.query('SELECT id, name, email, phone, role FROM users WHERE id = $1', [userId]);
  await repository.writeAuditLog({ userId, action: 'auth.refresh', entity: 'user', entityId: userId });
  return { accessToken: issueAccessToken(userResult.rows[0]), refreshToken: nextRefresh, tokenType: 'Bearer', expiresIn: ACCESS_TTL_SECONDS };
}

async function logout(rawToken, userId) {
  if (rawToken) await repository.revokeRefreshToken(hashToken(rawToken));
  if (userId) await repository.writeAuditLog({ userId, action: 'auth.logout', entity: 'user', entityId: userId });
  return { message: 'Signed out.' };
}

async function forgotPassword(email) {
  const user = await repository.findUserByEmail(email);
  if (user && user.is_active) await createOtp({ userId: user.id, email, purpose: 'reset_password' });
  return { message: 'If the account exists, a password reset code will be sent shortly.' };
}

async function resetPassword({ email, code, newPassword }) {
  const record = await repository.findUserForOtp(email, 'reset_password');
  if (!record || record.attempts >= 5 || new Date(record.expires_at).getTime() <= Date.now()) {
    throw new AppError(400, 'INVALID_CODE', 'The code is invalid or expired.');
  }
  if (!crypto.timingSafeEqual(Buffer.from(record.code_hash), Buffer.from(hashOtp(code)))) {
    await repository.incrementOtpAttempts(record.otp_id);
    throw new AppError(400, 'INVALID_CODE', 'The code is invalid or expired.');
  }
  const consumed = await repository.consumeOtpAndVerify({ otpId: record.otp_id, userId: record.id, purpose: 'reset_password' });
  if (!consumed) throw new AppError(400, 'INVALID_CODE', 'The code is invalid or expired.');
  await repository.updatePassword({ userId: record.id, passwordHash: await bcrypt.hash(newPassword, 12) });
  await repository.writeAuditLog({ userId: record.id, action: 'auth.password_reset', entity: 'user', entityId: record.id });
  return { message: 'Password updated. Please sign in again.' };
}

module.exports = { forgotPassword, login, logout, refresh, register, resendOtp, resetPassword, verifyOtp };
