const nodemailer = require('nodemailer');
const { AppError } = require('../../shared/errors');

let transporter;

function assertEmailConfigured() {
  const { SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASS, SMTP_FROM } = process.env;
  if (!SMTP_HOST || !SMTP_PORT || !SMTP_USER || !SMTP_PASS || !SMTP_FROM) {
    throw new AppError(503, 'EMAIL_NOT_CONFIGURED', 'Email delivery is unavailable until SMTP settings are configured.');
  }
}

function getTransporter() {
  assertEmailConfigured();
  const { SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASS } = process.env;
  if (!transporter) {
    transporter = nodemailer.createTransport({
      host: SMTP_HOST,
      port: Number(SMTP_PORT),
      secure: Number(SMTP_PORT) === 465,
      auth: { user: SMTP_USER, pass: SMTP_PASS },
    });
  }
  return transporter;
}

async function sendOtp({ email, code, purpose }) {
  const subject = purpose === 'verify_email' ? 'Lux Hand email verification' : 'Lux Hand password reset';
  await getTransporter().sendMail({
    from: process.env.SMTP_FROM,
    to: email,
    subject,
    text: `Your Lux Hand verification code is ${code}. It expires in 10 minutes. If you did not request this, you can ignore this message.`,
  });
}

module.exports = { assertEmailConfigured, sendOtp };
