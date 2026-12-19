const express = require('express');
const router = express.Router();

router.get('/', (_request, response) => {
  response.json({ data: { status: 'ok', service: 'lux-hand-api', timestamp: new Date().toISOString() } });
});

module.exports = { healthRouter: router };
