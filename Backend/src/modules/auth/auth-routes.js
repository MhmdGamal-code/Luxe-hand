const express = require('express');
const { rateLimit } = require('express-rate-limit');
const { asyncHandler } = require('../../middleware/async-handler');
const { authenticate } = require('../../middleware/authenticate');
const { controller } = require('./auth-controller');

const router = express.Router();
const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 10,
  standardHeaders: 'draft-8',
  legacyHeaders: false,
  message: { error: { code: 'RATE_LIMITED', message: 'Too many authentication attempts. Try again later.' } },
});

router.post('/register', authLimiter, asyncHandler(controller.register));
router.post('/verify-email', authLimiter, asyncHandler(controller.verifyOtp));
router.post('/resend-otp', authLimiter, asyncHandler(controller.resendOtp));
router.post('/login', authLimiter, asyncHandler(controller.login));
router.post('/refresh', authLimiter, asyncHandler(controller.refresh));
router.post('/logout', authenticate, asyncHandler(controller.logout));
router.post('/forgot-password', authLimiter, asyncHandler(controller.forgotPassword));
router.post('/reset-password', authLimiter, asyncHandler(controller.resetPassword));

module.exports = { authRouter: router };
