const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const swaggerUi = require('swagger-ui-express');
const { authRouter } = require('./modules/auth/auth-routes');
const { userRouter } = require('./modules/users/user-routes');
const { catalogRouter } = require('./modules/catalog/catalog-routes');
const { adminRouter } = require('./modules/admin/admin-routes');
const { createCommerceRouter } = require('./modules/commerce/commerce-routes');
const { healthRouter } = require('./modules/health/health-routes');
const { errorHandler } = require('./middleware/error-handler');
const { AppError } = require('./shared/errors');
const openapi = require('../docs/openapi');

const app = express();
const commerceRouter = createCommerceRouter();
const allowedOrigins = (process.env.CORS_ORIGINS || 'http://localhost:3000,http://localhost:8080')
  .split(',').map((origin) => origin.trim()).filter(Boolean);

app.disable('x-powered-by');
app.set('trust proxy', process.env.TRUST_PROXY === 'true' ? 1 : false);
app.use(helmet({ hsts: process.env.NODE_ENV === 'production' ? { maxAge: 63_072_000 } : false }));
app.use(cors({
  origin(origin, callback) {
    if (!origin || allowedOrigins.includes(origin)) return callback(null, true);
    return callback(new AppError(403, 'CORS_ORIGIN_DENIED', 'Origin is not allowed.'));
  },
  credentials: false,
  methods: ['GET', 'POST', 'PATCH', 'DELETE', 'OPTIONS'],
  allowedHeaders: ['Content-Type', 'Authorization'],
}));
app.use(express.json({ limit: '32kb' }));
app.use(express.urlencoded({ extended: false, limit: '8kb' }));

app.use('/v1/health', healthRouter);
app.use(['/v1/auth', '/v1/users', '/v1/catalog', '/v1/admin', '/v1'], (_request, _response, next) => {
  if (!process.env.DATABASE_URL) return next(new AppError(503, 'DATABASE_NOT_CONFIGURED', 'Database access is unavailable until DATABASE_URL is configured.'));
  return next();
});
app.use('/v1/auth', authRouter);
app.use('/v1/users', userRouter);
app.use('/v1/catalog', catalogRouter);
app.use('/v1/admin', adminRouter);
app.use('/v1', commerceRouter);
app.get('/', (_request, response) => response.redirect('/docs'));
app.get('/docs/openapi.json', (_request, response) => response.json(openapi));
app.use('/docs', helmet.contentSecurityPolicy({ directives: {
  defaultSrc: ["'self'"],
  scriptSrc: ["'self'", "'unsafe-inline'"],
  styleSrc: ["'self'", "'unsafe-inline'"],
  imgSrc: ["'self'", 'data:'],
  connectSrc: ["'self'"],
} }), swaggerUi.serve, swaggerUi.setup(openapi, { explorer: true }));
app.use((_request, response) => response.status(404).json({ error: { code: 'NOT_FOUND', message: 'Route not found.' } }));
app.use(errorHandler);

module.exports = { app };
