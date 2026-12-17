const service = require('./auth-service');
const { registerSchema, loginSchema, emailCodeSchema, emailOnlySchema, resetSchema } = require('./auth-validation');
const { AppError } = require('../../shared/errors');

function parse(schema, body) {
  const result = schema.safeParse(body);
  if (!result.success) {
    throw new AppError(400, 'VALIDATION_ERROR', 'Request validation failed.', result.error.issues.map(({ path, message }) => ({ field: path.join('.'), message })));
  }
  return result.data;
}

function refreshTokenFrom(request) {
  const token = request.body?.refreshToken;
  if (typeof token !== 'string' || token.length > 4096) throw new AppError(400, 'INVALID_REFRESH_TOKEN', 'A refresh token is required.');
  return token;
}

const controller = {
  async register(request, response) { response.status(201).json({ data: await service.register(parse(registerSchema, request.body)) }); },
  async verifyOtp(request, response) {
    const input = parse(emailCodeSchema, request.body);
    response.json({ data: await service.verifyOtp({ ...input, purpose: 'verify_email' }) });
  },
  async resendOtp(request, response) {
    const input = parse(emailOnlySchema, request.body);
    response.json({ data: await service.resendOtp(input.email, request.body.purpose || 'verify_email') });
  },
  async login(request, response) { response.json({ data: await service.login(parse(loginSchema, request.body)) }); },
  async refresh(request, response) { response.json({ data: await service.refresh(refreshTokenFrom(request)) }); },
  async logout(request, response) {
    const token = typeof request.body?.refreshToken === 'string' ? request.body.refreshToken : null;
    response.json({ data: await service.logout(token, request.user?.id) });
  },
  async forgotPassword(request, response) {
    const input = parse(emailOnlySchema, request.body);
    response.json({ data: await service.forgotPassword(input.email) });
  },
  async resetPassword(request, response) { response.json({ data: await service.resetPassword(parse(resetSchema, request.body)) }); },
};

module.exports = { controller };
