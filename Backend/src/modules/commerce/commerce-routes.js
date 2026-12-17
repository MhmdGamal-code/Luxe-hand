const express = require('express');
const { z } = require('zod');
const { pool } = require('../../config/database');
const { authenticate } = require('../../middleware/authenticate');
const { asyncHandler } = require('../../middleware/async-handler');
const { AppError } = require('../../shared/errors');

function createCommerceRouter({ databasePool = pool, authenticateMiddleware = authenticate } = {}) {
const router = express.Router();
const uuid = z.string().uuid();
const addItemSchema = z.object({ productId: uuid, quantity: z.number().int().min(1).max(99) }).strict();
const quantitySchema = z.object({ quantity: z.number().int().min(1).max(99) }).strict();
const addressSchema = z.object({
  fullName: z.string().trim().min(2).max(100),
  phone: z.string().regex(/^7\d{8}$/),
  governorate: z.string().trim().min(1).max(100),
  district: z.string().trim().min(1).max(100),
  street: z.string().trim().min(1).max(240),
  notes: z.string().trim().max(500).optional().default(''),
}).strict();
const createOrderSchema = z.object({
  address: addressSchema,
  paymentMethod: z.enum(['cash_on_delivery', 'jawali_wallet', 'al_kuraimi']),
}).strict();
const paginationSchema = z.object({
  page: z.coerce.number().int().min(1).max(10000).default(1),
  limit: z.coerce.number().int().min(1).max(100).default(20),
});

function parse(schema, value) {
  const parsed = schema.safeParse(value);
  if (!parsed.success) {
    throw new AppError(400, 'VALIDATION_ERROR', 'Request data is invalid.', parsed.error.issues.map(({ path, message }) => ({ field: path.join('.'), message })));
  }
  return parsed.data;
}

async function getCartId(client, userId) {
  const result = await client.query(
    `INSERT INTO carts (user_id) VALUES ($1)
     ON CONFLICT (user_id) DO UPDATE SET updated_at = now()
     RETURNING id`,
    [userId],
  );
  return result.rows[0].id;
}

async function loadCart(client, cartId) {
  const result = await client.query(
    `SELECT ci.id, ci.product_id, ci.quantity, ci.updated_at,
            p.name_ar, p.price, p.stock, p.images, p.is_active AS product_is_active,
            c.is_active AS category_is_active,
            (p.price * ci.quantity)::numeric(14,2) AS line_total
       FROM cart_items ci JOIN products p ON p.id = ci.product_id
       JOIN categories c ON c.id = p.category_id
      WHERE ci.cart_id = $1 ORDER BY ci.created_at`,
    [cartId],
  );
  const subtotalResult = await client.query(
    'SELECT COALESCE(SUM(p.price * ci.quantity), 0)::numeric(14,2) AS subtotal FROM cart_items ci JOIN products p ON p.id = ci.product_id WHERE ci.cart_id = $1',
    [cartId],
  );
  return { id: cartId, items: result.rows, subtotal: subtotalResult.rows[0].subtotal, currency: 'YER' };
}

router.use(authenticateMiddleware);

router.get('/cart', asyncHandler(async (request, response) => {
  const result = await databasePool.query('SELECT id FROM carts WHERE user_id = $1', [request.user.id]);
  if (!result.rows[0]) return response.json({ data: { id: null, items: [], subtotal: '0.00', currency: 'YER' } });
  const cart = await loadCart(databasePool, result.rows[0].id);
  return response.json({ data: cart });
}));

router.post('/cart/items', asyncHandler(async (request, response) => {
  const input = parse(addItemSchema, request.body);
  const client = await databasePool.connect();
  try {
    await client.query('BEGIN');
    const cartId = await getCartId(client, request.user.id);
    const productResult = await client.query('SELECT p.id, p.stock, p.is_active, c.is_active AS category_is_active FROM products p JOIN categories c ON c.id = p.category_id WHERE p.id = $1 FOR UPDATE OF p', [input.productId]);
    const product = productResult.rows[0];
    if (!product || !product.is_active || !product.category_is_active) throw new AppError(404, 'PRODUCT_NOT_FOUND', 'Product not found.');
    const existing = await client.query('SELECT quantity FROM cart_items WHERE cart_id = $1 AND product_id = $2 FOR UPDATE', [cartId, input.productId]);
    const quantity = (existing.rows[0]?.quantity || 0) + input.quantity;
    if (quantity > 99) throw new AppError(400, 'VALIDATION_ERROR', 'Cart quantity cannot exceed 99 per product.');
    if (quantity > product.stock) throw new AppError(409, 'INSUFFICIENT_STOCK', 'Requested quantity is greater than available stock.');
    await client.query(
      `INSERT INTO cart_items (cart_id, product_id, quantity) VALUES ($1, $2, $3)
       ON CONFLICT (cart_id, product_id) DO UPDATE SET quantity = EXCLUDED.quantity, updated_at = now()`,
      [cartId, input.productId, quantity],
    );
    const cart = await loadCart(client, cartId);
    await client.query('COMMIT');
    response.status(200).json({ data: cart });
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}));

router.patch('/cart/items/:productId', asyncHandler(async (request, response) => {
  if (!uuid.safeParse(request.params.productId).success) throw new AppError(400, 'VALIDATION_ERROR', 'Product id must be a UUID.');
  const { quantity } = parse(quantitySchema, request.body);
  const client = await databasePool.connect();
  try {
    await client.query('BEGIN');
    const cartId = await getCartId(client, request.user.id);
    const product = await client.query('SELECT p.stock, p.is_active, c.is_active AS category_is_active FROM products p JOIN categories c ON c.id = p.category_id WHERE p.id = $1 FOR UPDATE OF p', [request.params.productId]);
    if (!product.rows[0] || !product.rows[0].is_active || !product.rows[0].category_is_active) throw new AppError(404, 'PRODUCT_NOT_FOUND', 'Product not found.');
    if (quantity > product.rows[0].stock) throw new AppError(409, 'INSUFFICIENT_STOCK', 'Requested quantity is greater than available stock.');
    const updated = await client.query(
      'UPDATE cart_items SET quantity = $3, updated_at = now() WHERE cart_id = $1 AND product_id = $2 RETURNING id',
      [cartId, request.params.productId, quantity],
    );
    if (!updated.rows[0]) throw new AppError(404, 'CART_ITEM_NOT_FOUND', 'Cart item not found.');
    const cart = await loadCart(client, cartId);
    await client.query('COMMIT');
    response.json({ data: cart });
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}));

router.delete('/cart/items/:productId', asyncHandler(async (request, response) => {
  if (!uuid.safeParse(request.params.productId).success) throw new AppError(400, 'VALIDATION_ERROR', 'Product id must be a UUID.');
  const client = await databasePool.connect();
  try {
    await client.query('BEGIN');
    const cartId = await getCartId(client, request.user.id);
    const deleted = await client.query('DELETE FROM cart_items WHERE cart_id = $1 AND product_id = $2 RETURNING id', [cartId, request.params.productId]);
    if (!deleted.rows[0]) throw new AppError(404, 'CART_ITEM_NOT_FOUND', 'Cart item not found.');
    const cart = await loadCart(client, cartId);
    await client.query('COMMIT');
    response.json({ data: cart });
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}));

router.delete('/cart', asyncHandler(async (request, response) => {
  const client = await databasePool.connect();
  try {
    await client.query('BEGIN');
    const cartId = await getCartId(client, request.user.id);
    await client.query('DELETE FROM cart_items WHERE cart_id = $1', [cartId]);
    const cart = await loadCart(client, cartId);
    await client.query('COMMIT');
    response.json({ data: cart });
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}));

router.post('/orders', asyncHandler(async (request, response) => {
  const input = parse(createOrderSchema, request.body);
  const client = await databasePool.connect();
  try {
    await client.query('BEGIN');
    const cartResult = await client.query('SELECT id FROM carts WHERE user_id = $1 FOR UPDATE', [request.user.id]);
    if (!cartResult.rows[0]) throw new AppError(400, 'CART_EMPTY', 'Add items to your cart before placing an order.');
    const cartId = cartResult.rows[0].id;
    const cartItems = await client.query('SELECT product_id, quantity FROM cart_items WHERE cart_id = $1 ORDER BY product_id FOR UPDATE', [cartId]);
    if (!cartItems.rows.length) throw new AppError(400, 'CART_EMPTY', 'Add items to your cart before placing an order.');

    const productIds = cartItems.rows.map((item) => item.product_id);
    const products = await client.query(
      `SELECT p.id, p.name_ar, p.price, p.stock, p.is_active, c.is_active AS category_is_active
         FROM products p JOIN categories c ON c.id = p.category_id
        WHERE p.id = ANY($1::uuid[]) ORDER BY p.id FOR UPDATE OF p`,
      [productIds],
    );
    const productById = new Map(products.rows.map((product) => [product.id, product]));
    const missing = cartItems.rows.filter((item) => {
      const product = productById.get(item.product_id);
      return !product || !product.is_active || !product.category_is_active || item.quantity > product.stock;
    });
    if (missing.length) throw new AppError(409, 'CART_REQUIRES_UPDATE', 'One or more items are unavailable or exceed current stock.', missing.map((item) => ({ productId: item.product_id })));

    const totalCents = cartItems.rows.reduce((sum, item) => {
      const cents = BigInt(String(productById.get(item.product_id).price).replace('.', ''));
      return sum + cents * BigInt(item.quantity);
    }, 0n);
    if (totalCents > 999999999999n) throw new AppError(400, 'ORDER_TOTAL_TOO_LARGE', 'Order total exceeds the supported limit.');
    const total = `${totalCents / 100n}.${String(totalCents % 100n).padStart(2, '0')}`;
    const orderResult = await client.query(
      `INSERT INTO orders (user_id, total, currency, status, payment_method, payment_status, address)
       VALUES ($1, $2, 'YER', 'pending', $3, 'pending', $4::jsonb)
       RETURNING id, user_id, total, currency, status, payment_method, payment_status, address, created_at`,
      [request.user.id, total, input.paymentMethod, JSON.stringify(input.address)],
    );
    const order = orderResult.rows[0];
    for (const item of cartItems.rows) {
      const product = productById.get(item.product_id);
      await client.query(
        'INSERT INTO order_items (order_id, product_id, quantity, unit_price) VALUES ($1, $2, $3, $4)',
        [order.id, item.product_id, item.quantity, product.price],
      );
      await client.query('UPDATE products SET stock = stock - $2, updated_at = now() WHERE id = $1', [item.product_id, item.quantity]);
    }
    await client.query('DELETE FROM cart_items WHERE cart_id = $1', [cartId]);
    await client.query('UPDATE carts SET updated_at = now() WHERE id = $1', [cartId]);
    await client.query(
      'INSERT INTO activity_logs (user_id, action, entity, entity_id, metadata) VALUES ($1, $2, $3, $4, $5::jsonb)',
      [request.user.id, 'order.created', 'order', order.id, JSON.stringify({ itemCount: cartItems.rows.length, paymentMethod: input.paymentMethod })],
    );
    await client.query('COMMIT');
    response.status(201).json({ data: { ...order, items: cartItems.rows.map((item) => ({ productId: item.product_id, nameAr: productById.get(item.product_id).name_ar, quantity: item.quantity, unitPrice: productById.get(item.product_id).price })) } });
  } catch (error) {
    await client.query('ROLLBACK');
    throw error;
  } finally {
    client.release();
  }
}));

router.get('/orders', asyncHandler(async (request, response) => {
  const { page, limit } = parse(paginationSchema, request.query);
  const result = await databasePool.query(
    `SELECT id, total, currency, status, payment_method, payment_status, created_at, updated_at
       FROM orders WHERE user_id = $1 ORDER BY created_at DESC LIMIT $2 OFFSET $3`,
    [request.user.id, limit, (page - 1) * limit],
  );
  response.json({ data: result.rows, pagination: { page, limit } });
}));

router.get('/orders/:id', asyncHandler(async (request, response) => {
  if (!uuid.safeParse(request.params.id).success) throw new AppError(400, 'VALIDATION_ERROR', 'Order id must be a UUID.');
  const order = await databasePool.query(
    `SELECT id, total, currency, status, payment_method, payment_status, address, created_at, updated_at
       FROM orders WHERE id = $1 AND user_id = $2`,
    [request.params.id, request.user.id],
  );
  if (!order.rows[0]) throw new AppError(404, 'ORDER_NOT_FOUND', 'Order not found.');
  const items = await databasePool.query(
    `SELECT oi.id, oi.product_id, p.name_ar, oi.quantity, oi.unit_price
       FROM order_items oi JOIN products p ON p.id = oi.product_id
      WHERE oi.order_id = $1 ORDER BY oi.created_at`,
    [request.params.id],
  );
  response.json({ data: { ...order.rows[0], items: items.rows } });
}));

return router;
}

module.exports = { createCommerceRouter };
