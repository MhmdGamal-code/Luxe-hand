const { AppError } = require('../shared/errors');

function errorHandler(error, _request, response, _next) {
  if (error?.type === 'entity.parse.failed') {
    return response.status(400).json({ error: { code: 'INVALID_JSON', message: 'Request body must be valid JSON.' } });
  }

  if (error instanceof AppError) {
    return response.status(error.statusCode).json({
      error: {
        code: error.code,
        message: error.message,
        ...(error.details ? { details: error.details } : {}),
      },
    });
  }

  if (error?.code === '23505') {
    return response.status(409).json({ error: { code: 'CONFLICT', message: 'A record with these details already exists.' } });
  }

  if (error?.code === '23503' || error?.code === '23514') {
    return response.status(400).json({ error: { code: 'INVALID_REFERENCE', message: 'The request conflicts with current data.' } });
  }

  console.error('Unhandled API error:', error?.message || 'Unknown error');
  return response.status(500).json({ error: { code: 'INTERNAL_ERROR', message: 'An unexpected error occurred.' } });
}

module.exports = { errorHandler };
