const dotenv = require('dotenv');
dotenv.config({ path: process.env.ENV_FILE || '.env.development.local' });
dotenv.config();
const { app } = require('./app');

const port = Number.parseInt(process.env.PORT, 10) || 4000;
const server = app.listen(port, '0.0.0.0', () => {
  console.log(`Lux Hand API listening on port ${port}`);
});

function shutdown(signal) {
  console.log(`${signal} received; closing HTTP server.`);
  server.close(() => process.exit(0));
  setTimeout(() => process.exit(1), 10_000).unref();
}

process.on('SIGTERM', () => shutdown('SIGTERM'));
process.on('SIGINT', () => shutdown('SIGINT'));
