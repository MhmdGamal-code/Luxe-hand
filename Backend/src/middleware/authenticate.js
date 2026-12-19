const jwt = require('jsonwebtoken');
const { pool } = require('../config/database');
const { AppError } = require('../shared/errors');

function getAccessSecret() {
  const secret = process.env.JWT_ACCESS_SECRET;
  if (!secret || Buffer.byteLength(secret) < 32) {
    throw new AppError(503, 'AUTH_NOT_CONFIGURED', 'Authentication is unavailable until JWT_ACCESS_SECRET is configured with at least 32 bytes.');
  }
  return secret;
}

async function authenticate(request, _response, next) {
  const [scheme, token] = (request.get('authorization') || '').split(' ');
  if (scheme !== 'Bearer' || !token) {
    return next(new AppError(401, 'UNAUTHORIZED', 'A valid access token is required.'));
  }

  try {
    const claims = jwt.verify(token, getAccessSecret(), { algorithms: ['HS256'], issuer: 'lux-hand-api', audience: 'lux-hand-app' });
    const result = await pool.query(
      'SELECT id, name, email, phone, role, is_active, email_verified FROM users WHERE id = $1',
      [claims.sub],
    );
    const user = result.rows[0];
    if (!user || !user.is_active || !user.email_verified) {
      throw new AppError(401, 'UNAUTHORIZED', 'This account is unavailable.');
    }
    request.user = user;
    return next();
  } catch (error) {
    if (error instanceof AppError) return next(error);
    return next(new AppError(401, 'INVALID_TOKEN', 'The access token is invalid or expired.'));
  }
}

function requireAdmin(request, _response, next) {
  if (request.user?.role !== 'admin') {
    return next(new AppError(403, 'FORBIDDEN', 'Administrator access is required.'));
  }
  return next();
}

module.exports = { authenticate, getAccessSecret, requireAdmin };
