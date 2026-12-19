const { pool } = require('../../config/database');

async function findUserByEmail(email) {
  const result = await pool.query(
    `SELECT id, name, email, phone, password_hash, role, is_active, email_verified,
            failed_login_attempts, locked_until
       FROM users WHERE email = $1`,
    [email],
  );
  return result.rows[0] || null;
}

async function createUser({ name, email, phone, passwordHash }) {
  const result = await pool.query(
    `INSERT INTO users (name, email, phone, password_hash)
     VALUES ($1, $2, $3, $4)
     RETURNING id, name, email, phone, role, is_active, email_verified, created_at`,
    [name, email, phone, passwordHash],
  );
  return result.rows[0];
}

async function storeOtp({ userId, codeHash, purpose, expiresAt }) {
  await pool.query(
    `UPDATE otp_codes SET used_at = now()
     WHERE user_id = $1 AND purpose = $2 AND used_at IS NULL`,
    [userId, purpose],
  );
  await pool.query(
    `INSERT INTO otp_codes (user_id, code_hash, purpose, expires_at)
     VALUES ($1, $2, $3, $4)`,
    [userId, codeHash, purpose, expiresAt],
  );
}

async function findUserForOtp(email, purpose) {
  const result = await pool.query(
    `SELECT u.id, u.email_verified, u.is_active, o.id AS otp_id, o.code_hash,
            o.expires_at, o.attempts
       FROM users u
       JOIN LATERAL (
         SELECT id, code_hash, expires_at, attempts
           FROM otp_codes
          WHERE user_id = u.id AND purpose = $2 AND used_at IS NULL
          ORDER BY created_at DESC LIMIT 1
       ) o ON true
      WHERE u.email = $1`,
    [email, purpose],
  );
  return result.rows[0] || null;
}

async function incrementOtpAttempts(id) {
  await pool.query('UPDATE otp_codes SET attempts = attempts + 1 WHERE id = $1', [id]);
}

async function consumeOtpAndVerify({ otpId, userId, purpose }) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const otp = await client.query(
      `UPDATE otp_codes SET used_at = now()
        WHERE id = $1 AND user_id = $2 AND purpose = $3 AND used_at IS NULL
          AND expires_at > now() AND attempts < 5
        RETURNING id`,
      [otpId, userId, purpose],
    );
    if (!otp.rowCount) {
      await client.query('ROLLBACK');
      return false;
    }
    if (purpose === 'verify_email') {
      await client.query('UPDATE users SET email_verified = true, updated_at = now() WHERE id = $1', [userId]);
    }
    await client.query('COMMIT');
    return true;
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}

async function updatePassword({ userId, passwordHash }) {
  await pool.query(
    `UPDATE users SET password_hash = $2, failed_login_attempts = 0,
      locked_until = NULL, updated_at = now() WHERE id = $1`,
    [userId, passwordHash],
  );
  await pool.query('UPDATE refresh_tokens SET revoked_at = now() WHERE user_id = $1 AND revoked_at IS NULL', [userId]);
}

async function recordFailedLogin(userId, attempts, locked) {
  await pool.query(
    `UPDATE users SET failed_login_attempts = $2,
      locked_until = CASE WHEN $3 THEN now() + interval '15 minutes' ELSE locked_until END,
      updated_at = now() WHERE id = $1`,
    [userId, attempts, locked],
  );
}

async function clearFailedLogins(userId) {
  await pool.query('UPDATE users SET failed_login_attempts = 0, locked_until = NULL WHERE id = $1', [userId]);
}

async function saveRefreshToken({ userId, tokenHash, expiresAt }) {
  await pool.query(
    'INSERT INTO refresh_tokens (user_id, token_hash, expires_at) VALUES ($1, $2, $3)',
    [userId, tokenHash, expiresAt],
  );
}

async function rotateRefreshToken({ oldHash, newHash, expiresAt }) {
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const current = await client.query(
      `SELECT rt.id, rt.user_id, u.is_active, u.email_verified
         FROM refresh_tokens rt JOIN users u ON u.id = rt.user_id
        WHERE rt.token_hash = $1 AND rt.revoked_at IS NULL AND rt.expires_at > now()
        FOR UPDATE OF rt`,
      [oldHash],
    );
    const token = current.rows[0];
    if (!token || !token.is_active || !token.email_verified) {
      await client.query('ROLLBACK');
      return null;
    }
    await client.query('UPDATE refresh_tokens SET revoked_at = now() WHERE id = $1', [token.id]);
    await client.query(
      'INSERT INTO refresh_tokens (user_id, token_hash, expires_at) VALUES ($1, $2, $3)',
      [token.user_id, newHash, expiresAt],
    );
    await client.query('COMMIT');
    return token.user_id;
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}

async function revokeRefreshToken(tokenHash) {
  await pool.query(
    'UPDATE refresh_tokens SET revoked_at = now() WHERE token_hash = $1 AND revoked_at IS NULL',
    [tokenHash],
  );
}

async function writeAuditLog({ userId = null, action, entity, entityId = null, metadata = {} }) {
  await pool.query(
    `INSERT INTO activity_logs (user_id, action, entity, entity_id, metadata)
     VALUES ($1, $2, $3, $4, $5::jsonb)`,
    [userId, action, entity, entityId, JSON.stringify(metadata)],
  );
}

module.exports = {
  clearFailedLogins,
  consumeOtpAndVerify,
  createUser,
  findUserByEmail,
  findUserForOtp,
  incrementOtpAttempts,
  recordFailedLogin,
  revokeRefreshToken,
  rotateRefreshToken,
  saveRefreshToken,
  storeOtp,
  updatePassword,
  writeAuditLog,
};
