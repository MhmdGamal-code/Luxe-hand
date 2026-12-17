const express = require('express');
const { pool } = require('../../config/database');
const { authenticate } = require('../../middleware/authenticate');
const { asyncHandler } = require('../../middleware/async-handler');
const { AppError } = require('../../shared/errors');

const router = express.Router();
router.get('/me', authenticate, asyncHandler(async (request, response) => {
  const result = await pool.query(
    `SELECT id, name, email, phone, role, is_active, email_verified, created_at
       FROM users WHERE id = $1`,
    [request.user.id],
  );
  if (!result.rows[0]) throw new AppError(404, 'USER_NOT_FOUND', 'Account not found.');
  response.json({ data: result.rows[0] });
}));

module.exports = { userRouter: router };
