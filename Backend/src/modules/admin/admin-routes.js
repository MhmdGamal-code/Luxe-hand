const express = require('express');
const { z } = require('zod');
const { pool } = require('../../config/database');
const { authenticate, requireAdmin } = require('../../middleware/authenticate');
const { asyncHandler } = require('../../middleware/async-handler');
const { AppError } = require('../../shared/errors');

const router = express.Router();
const uuid = z.string().uuid();
const productSchema = z.object({
  categoryId: uuid,
  nameAr: z.string().trim().min(1).max(180),
  descriptionAr: z.string().max(10000).default(''),
  price: z.number().finite().min(0).max(9999999999.99),
  stock: z.number().int().min(0).max(2147483647).default(0),
  images: z.array(z.string().url().max(2048)).max(10).default([]),
  isFeatured: z.boolean().default(false),
  isActive: z.boolean().default(true),
}).strict();
const categorySchema = z.object({
  nameAr: z.string().trim().min(1).max(120),
  nameEn: z.string().trim().max(120).nullable().optional(),
  image: z.string().url().max(2048).nullable().optional(),
  sortOrder: z.number().int().min(-100000).max(100000).default(0),
  isActive: z.boolean().default(true),
}).strict();
const orderStatusSchema = z.object({ status: z.enum(['pending', 'processing', 'shipped', 'delivered', 'cancelled']) }).strict();
const pageSchema = z.object({ page: z.coerce.number().int().min(1).max(10000).default(1), limit: z.coerce.number().int().min(1).max(100).default(20) });

function parse(schema, value) {
  const result = schema.safeParse(value);
  if (!result.success) throw new AppError(400, 'VALIDATION_ERROR', 'Request data is invalid.', result.error.issues.map(({ path, message }) => ({ field: path.join('.'), message })));
  return result.data;
}

function validId(value, label = 'id') {
  if (!uuid.safeParse(value).success) throw new AppError(400, 'VALIDATION_ERROR', `${label} must be a UUID.`);
  return value;
}

async function audit(client, userId, action, entity, entityId, metadata = {}) {
  await client.query(
    'INSERT INTO activity_logs (user_id, action, entity, entity_id, metadata) VALUES ($1, $2, $3, $4, $5::jsonb)',
    [userId, action, entity, entityId || null, JSON.stringify(metadata)],
  );
}

router.use(authenticate, requireAdmin);

router.get('/dashboard', asyncHandler(async (_request, response) => {
  const result = await pool.query(
    `SELECT
       (SELECT json_build_object('total', count(*), 'active', count(*) FILTER (WHERE is_active)) FROM products) AS products,
       (SELECT json_build_object('total', count(*), 'active', count(*) FILTER (WHERE is_active)) FROM categories) AS categories,
       (SELECT json_build_object('total', count(*), 'active', count(*) FILTER (WHERE is_active)) FROM users) AS users,
       (SELECT json_build_object('total', count(*), 'pending', count(*) FILTER (WHERE status = 'pending')) FROM orders) AS orders,
       (SELECT COALESCE(sum(total), 0)::numeric(14,2) FROM orders WHERE payment_status = 'paid') AS "paidRevenue",
       (SELECT COALESCE(json_agg(json_build_object(
          'id', a.id::text, 'action', a.action, 'entity', a.entity, 'entity_id', a.entity_id,
          'metadata', a.metadata, 'created_at', a.created_at) ORDER BY a.created_at DESC), '[]'::json)
          FROM (SELECT id, action, entity, entity_id, metadata, created_at FROM activity_logs ORDER BY created_at DESC LIMIT 10) a) AS "recentActivity"`,
  );
  response.json({ data: result.rows[0] });
}));

router.get('/products', asyncHandler(async (request, response) => {
  const { page, limit } = parse(pageSchema, request.query);
  const result = await pool.query(
    `SELECT p.id, p.category_id, p.name_ar, p.description_ar, p.price, p.stock, p.images,
            p.is_featured, p.is_active, p.created_at, p.updated_at
       FROM products p ORDER BY p.created_at DESC LIMIT $1 OFFSET $2`,
    [limit, (page - 1) * limit],
  );
  response.json({ data: result.rows, pagination: { page, limit } });
}));

router.post('/products', asyncHandler(async (request, response) => {
  const input = parse(productSchema, request.body);
  const result = await pool.query(
    `WITH changed AS (
       INSERT INTO products (category_id, name_ar, description_ar, price, stock, images, is_featured, is_active)
       VALUES ($1, $2, $3, $4, $5, $6, $7, $8)
       RETURNING id, category_id, name_ar, description_ar, price, stock, images, is_featured, is_active, created_at, updated_at
     ), logged AS (
       INSERT INTO activity_logs (user_id, action, entity, entity_id, metadata)
       SELECT $9, 'admin.product.created', 'product', id, $10::jsonb FROM changed
     )
     SELECT * FROM changed`,
    [input.categoryId, input.nameAr, input.descriptionAr, input.price, input.stock, input.images, input.isFeatured, input.isActive, request.user.id, JSON.stringify({ nameAr: input.nameAr })],
  );
  response.status(201).json({ data: result.rows[0] });
}));

router.patch('/products/:id', asyncHandler(async (request, response) => {
  const id = validId(request.params.id, 'Product id');
  const input = parse(productSchema.partial(), request.body);
  if (!Object.keys(input).length) throw new AppError(400, 'VALIDATION_ERROR', 'At least one product field is required.');
  const columns = { categoryId: 'category_id', nameAr: 'name_ar', descriptionAr: 'description_ar', price: 'price', stock: 'stock', images: 'images', isFeatured: 'is_featured', isActive: 'is_active' };
  const values = [id];
  const assignments = Object.entries(input).map(([key, value]) => {
    values.push(value);
    return `${columns[key]} = $${values.length}`;
  });
  values.push(request.user.id, JSON.stringify({ fields: Object.keys(input) }));
  const result = await pool.query(
    `WITH changed AS (
       UPDATE products SET ${assignments.join(', ')}, updated_at = now() WHERE id = $1
       RETURNING id, category_id, name_ar, description_ar, price, stock, images, is_featured, is_active, created_at, updated_at
     ), logged AS (
       INSERT INTO activity_logs (user_id, action, entity, entity_id, metadata)
       SELECT $${values.length - 1}, 'admin.product.updated', 'product', id, $${values.length}::jsonb FROM changed
     )
     SELECT * FROM changed`,
    values,
  );
  if (!result.rows[0]) throw new AppError(404, 'PRODUCT_NOT_FOUND', 'Product not found.');
  response.json({ data: result.rows[0] });
}));

router.delete('/products/:id', asyncHandler(async (request, response) => {
  const id = validId(request.params.id, 'Product id');
  const result = await pool.query(
    `WITH changed AS (
       UPDATE products SET is_active = false, updated_at = now() WHERE id = $1 AND is_active = true RETURNING id
     ), logged AS (
       INSERT INTO activity_logs (user_id, action, entity, entity_id, metadata)
       SELECT $2, 'admin.product.archived', 'product', id, '{}'::jsonb FROM changed
     )
     SELECT id FROM changed`,
    [id, request.user.id],
  );
  if (!result.rows[0]) throw new AppError(404, 'PRODUCT_NOT_FOUND', 'Active product not found.');
  response.status(204).end();
}));

router.get('/categories', asyncHandler(async (_request, response) => {
  const result = await pool.query('SELECT id, name_ar, name_en, image, sort_order, is_active, created_at, updated_at FROM categories ORDER BY sort_order, name_ar');
  response.json({ data: result.rows });
}));

router.post('/categories', asyncHandler(async (request, response) => {
  const input = parse(categorySchema, request.body);
  const result = await pool.query(
    `WITH changed AS (
       INSERT INTO categories (name_ar, name_en, image, sort_order, is_active) VALUES ($1, $2, $3, $4, $5)
       RETURNING id, name_ar, name_en, image, sort_order, is_active, created_at, updated_at
     ), logged AS (
       INSERT INTO activity_logs (user_id, action, entity, entity_id, metadata)
       SELECT $6, 'admin.category.created', 'category', id, $7::jsonb FROM changed
     )
     SELECT * FROM changed`,
    [input.nameAr, input.nameEn ?? null, input.image ?? null, input.sortOrder, input.isActive, request.user.id, JSON.stringify({ nameAr: input.nameAr })],
  );
  response.status(201).json({ data: result.rows[0] });
}));

router.patch('/categories/:id', asyncHandler(async (request, response) => {
  const id = validId(request.params.id, 'Category id');
  const input = parse(categorySchema.partial(), request.body);
  if (!Object.keys(input).length) throw new AppError(400, 'VALIDATION_ERROR', 'At least one category field is required.');
  const columns = { nameAr: 'name_ar', nameEn: 'name_en', image: 'image', sortOrder: 'sort_order', isActive: 'is_active' };
  const values = [id];
  const assignments = Object.entries(input).map(([key, value]) => { values.push(value); return `${columns[key]} = $${values.length}`; });
  values.push(request.user.id, JSON.stringify({ fields: Object.keys(input) }));
  const result = await pool.query(
    `WITH changed AS (
       UPDATE categories SET ${assignments.join(', ')}, updated_at = now() WHERE id = $1
       RETURNING id, name_ar, name_en, image, sort_order, is_active, created_at, updated_at
     ), logged AS (
       INSERT INTO activity_logs (user_id, action, entity, entity_id, metadata)
       SELECT $${values.length - 1}, 'admin.category.updated', 'category', id, $${values.length}::jsonb FROM changed
     )
     SELECT * FROM changed`,
    values,
  );
  if (!result.rows[0]) throw new AppError(404, 'CATEGORY_NOT_FOUND', 'Category not found.');
  response.json({ data: result.rows[0] });
}));

router.delete('/categories/:id', asyncHandler(async (request, response) => {
  const id = validId(request.params.id, 'Category id');
  const result = await pool.query(
    `WITH changed AS (
       UPDATE categories SET is_active = false, updated_at = now() WHERE id = $1 AND is_active = true RETURNING id
     ), logged AS (
       INSERT INTO activity_logs (user_id, action, entity, entity_id, metadata)
       SELECT $2, 'admin.category.archived', 'category', id, '{}'::jsonb FROM changed
     )
     SELECT id FROM changed`,
    [id, request.user.id],
  );
  if (!result.rows[0]) throw new AppError(404, 'CATEGORY_NOT_FOUND', 'Active category not found.');
  response.status(204).end();
}));

router.get('/orders', asyncHandler(async (request, response) => {
  const { page, limit } = parse(pageSchema, request.query);
  const result = await pool.query(
    `SELECT o.id, o.user_id, u.name AS customer_name, u.email AS customer_email, o.total, o.currency,
            o.status, o.payment_method, o.payment_status, o.address, o.created_at, o.updated_at
       FROM orders o JOIN users u ON u.id = o.user_id ORDER BY o.created_at DESC LIMIT $1 OFFSET $2`,
    [limit, (page - 1) * limit],
  );
  response.json({ data: result.rows, pagination: { page, limit } });
}));

router.get('/orders/:id', asyncHandler(async (request, response) => {
  const id = validId(request.params.id, 'Order id');
  const [order, items] = await Promise.all([
    pool.query('SELECT o.*, u.name AS customer_name, u.email AS customer_email, u.phone AS customer_phone FROM orders o JOIN users u ON u.id = o.user_id WHERE o.id = $1', [id]),
    pool.query('SELECT oi.id, oi.product_id, p.name_ar, oi.quantity, oi.unit_price FROM order_items oi JOIN products p ON p.id = oi.product_id WHERE oi.order_id = $1 ORDER BY oi.created_at', [id]),
  ]);
  if (!order.rows[0]) throw new AppError(404, 'ORDER_NOT_FOUND', 'Order not found.');
  response.json({ data: { ...order.rows[0], items: items.rows } });
}));

router.patch('/orders/:id/status', asyncHandler(async (request, response) => {
  const id = validId(request.params.id, 'Order id');
  const { status } = parse(orderStatusSchema, request.body);
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    const current = await client.query('SELECT status FROM orders WHERE id = $1 FOR UPDATE', [id]);
    if (!current.rows[0]) throw new AppError(404, 'ORDER_NOT_FOUND', 'Order not found.');
    const transitions = { pending: ['processing', 'cancelled'], processing: ['shipped', 'cancelled'], shipped: ['delivered'], delivered: [], cancelled: [] };
    if (status !== current.rows[0].status && !(transitions[current.rows[0].status] ?? []).includes(status)) {
      throw new AppError(409, 'INVALID_ORDER_TRANSITION', 'This order cannot transition to the requested status.');
    }
    if (status === 'cancelled' && current.rows[0].status !== 'cancelled') {
      await client.query(
        `UPDATE products p SET stock = p.stock + reserved.quantity, updated_at = now()
           FROM (SELECT product_id, sum(quantity)::int AS quantity FROM order_items WHERE order_id = $1 GROUP BY product_id) reserved
          WHERE p.id = reserved.product_id`,
        [id],
      );
    }
    const updated = await client.query('UPDATE orders SET status = $2, updated_at = now() WHERE id = $1 RETURNING *', [id, status]);
    await audit(client, request.user.id, 'admin.order.status_updated', 'order', id, { from: current.rows[0].status, to: status });
    await client.query('COMMIT');
    response.json({ data: updated.rows[0] });
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}));

router.get('/users', asyncHandler(async (request, response) => {
  const { page, limit } = parse(pageSchema, request.query);
  const result = await pool.query(
    'SELECT id, name, email, phone, role, is_active, email_verified, created_at FROM users ORDER BY created_at DESC LIMIT $1 OFFSET $2',
    [limit, (page - 1) * limit],
  );
  response.json({ data: result.rows, pagination: { page, limit } });
}));

async function updateUserAdminState(request, response, active) {
  const id = validId(request.params.id, 'User id');
  if (id === request.user.id && !active) throw new AppError(409, 'SELF_DEACTIVATION_DENIED', 'You cannot disable your own account.');
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    if (!active) {
      await client.query('SELECT id FROM users WHERE role = $1 AND is_active = true ORDER BY id FOR UPDATE', ['admin']);
      const target = await client.query('SELECT role, is_active FROM users WHERE id = $1', [id]);
      if (!target.rows[0]) throw new AppError(404, 'USER_NOT_FOUND', 'User not found.');
      if (target.rows[0].role === 'admin' && target.rows[0].is_active) {
        const admins = await client.query('SELECT count(*)::int AS count FROM users WHERE role = $1 AND is_active = true', ['admin']);
        if (admins.rows[0].count <= 1) throw new AppError(409, 'LAST_ADMIN', 'The last active administrator cannot be disabled.');
      }
    }
    const result = await client.query('UPDATE users SET is_active = $2, updated_at = now() WHERE id = $1 RETURNING id, name, email, phone, role, is_active, email_verified, created_at', [id, active]);
    if (!result.rows[0]) throw new AppError(404, 'USER_NOT_FOUND', 'User not found.');
    await audit(client, request.user.id, active ? 'admin.user.enabled' : 'admin.user.disabled', 'user', id);
    await client.query('COMMIT');
    response.json({ data: result.rows[0] });
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}

router.patch('/users/:id/status', asyncHandler(async (request, response) => {
  const input = z.object({ isActive: z.boolean() }).strict();
  const { isActive } = parse(input, request.body);
  return updateUserAdminState(request, response, isActive);
}));

router.patch('/users/:id/role', asyncHandler(async (request, response) => {
  const id = validId(request.params.id, 'User id');
  const { role } = parse(z.object({ role: z.enum(['customer', 'admin']) }).strict(), request.body);
  if (id === request.user.id && role !== 'admin') throw new AppError(409, 'SELF_DEMOTION_DENIED', 'You cannot remove your own administrator role.');
  const client = await pool.connect();
  try {
    await client.query('BEGIN');
    if (role === 'customer') {
      await client.query('SELECT id FROM users WHERE role = $1 AND is_active = true ORDER BY id FOR UPDATE', ['admin']);
      const admins = await client.query('SELECT count(*)::int AS count FROM users WHERE role = $1 AND is_active = true', ['admin']);
      if (admins.rows[0].count <= 1) throw new AppError(409, 'LAST_ADMIN', 'The last active administrator cannot be demoted.');
    }
    const result = await client.query('UPDATE users SET role = $2, updated_at = now() WHERE id = $1 RETURNING id, name, email, phone, role, is_active, email_verified, created_at', [id, role]);
    if (!result.rows[0]) throw new AppError(404, 'USER_NOT_FOUND', 'User not found.');
    await audit(client, request.user.id, 'admin.user.role_updated', 'user', id, { role });
    await client.query('COMMIT');
    response.json({ data: result.rows[0] });
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}));

router.get('/activity', asyncHandler(async (request, response) => {
  const { page, limit } = parse(pageSchema, request.query);
  const result = await pool.query(
    `SELECT a.id, a.user_id, u.name AS actor_name, a.action, a.entity, a.entity_id, a.metadata, a.created_at
       FROM activity_logs a LEFT JOIN users u ON u.id = a.user_id
      ORDER BY a.created_at DESC LIMIT $1 OFFSET $2`,
    [limit, (page - 1) * limit],
  );
  response.json({ data: result.rows, pagination: { page, limit } });
}));

module.exports = { adminRouter: router };
