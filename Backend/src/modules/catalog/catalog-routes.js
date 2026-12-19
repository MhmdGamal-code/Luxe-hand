const express = require('express');
const { pool } = require('../../config/database');
const { asyncHandler } = require('../../middleware/async-handler');
const { AppError } = require('../../shared/errors');

const router = express.Router();

router.get('/categories', asyncHandler(async (_request, response) => {
  const result = await pool.query(
    `SELECT id, name_ar, name_en, image
       FROM categories WHERE is_active = true ORDER BY sort_order, name_ar`,
  );
  response.json({ data: result.rows });
}));

router.get('/products', asyncHandler(async (request, response) => {
  const page = Math.max(1, Math.min(10_000, Number.parseInt(request.query.page, 10) || 1));
  const limit = Math.max(1, Math.min(50, Number.parseInt(request.query.limit, 10) || 20));
  const categoryId = request.query.categoryId || null;
  const featured = request.query.featured === 'true' ? true : request.query.featured === 'false' ? false : null;
  if (categoryId && !/^[0-9a-f-]{36}$/i.test(categoryId)) throw new AppError(400, 'VALIDATION_ERROR', 'categoryId must be a UUID.');
  const result = await pool.query(
    `SELECT p.id, p.category_id, p.name_ar, p.description_ar, p.price,
            p.stock, p.images, p.is_featured, p.created_at
       FROM products p JOIN categories c ON c.id = p.category_id
      WHERE p.is_active = true AND c.is_active = true
        AND ($1::uuid IS NULL OR p.category_id = $1)
        AND ($2::boolean IS NULL OR p.is_featured = $2)
      ORDER BY p.is_featured DESC, p.created_at DESC
      LIMIT $3 OFFSET $4`,
    [categoryId, featured, limit, (page - 1) * limit],
  );
  response.json({ data: result.rows, pagination: { page, limit, hasMore: result.rows.length === limit } });
}));

router.get('/products/:id', asyncHandler(async (request, response) => {
  if (!/^[0-9a-f-]{36}$/i.test(request.params.id)) throw new AppError(400, 'VALIDATION_ERROR', 'Product id must be a UUID.');
  const result = await pool.query(
    `SELECT p.id, p.category_id, p.name_ar, p.description_ar, p.price,
            p.stock, p.images, p.is_featured, p.created_at
       FROM products p JOIN categories c ON c.id = p.category_id
      WHERE p.id = $1 AND p.is_active = true AND c.is_active = true`,
    [request.params.id],
  );
  if (!result.rows[0]) throw new AppError(404, 'PRODUCT_NOT_FOUND', 'Product not found.');
  response.json({ data: result.rows[0] });
}));

module.exports = { catalogRouter: router };
