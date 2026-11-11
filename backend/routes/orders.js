const express = require('express');
const db = require('../db');
const { authRequired, requireRole } = require('../middleware/auth');
const { getOrder } = require('../orders-service');
const payments = require('../payments');

const router = express.Router();

// Accepts 0772123456, +256772123456 or 256772123456; works out MTN or Airtel from the prefix
function normalisePhone(raw) {
  const d = String(raw || '').replace(/[\s\-+()]/g, '');
  let n = null;
  if (/^0\d{9}$/.test(d)) n = '256' + d.slice(1);
  else if (/^256\d{9}$/.test(d)) n = d;
  if (!n) return null;
  const prefix = n.slice(3, 5);
  let network = null;
  if (['77', '78', '76', '79', '39'].includes(prefix)) network = 'mtn';
  if (['70', '75', '74', '73', '20'].includes(prefix)) network = 'airtel';
  return network ? { phone: n, network } : null;
}

// Buyer: place an order and start the mobile money payment
router.post('/', authRequired, requireRole('buyer'), (req, res) => {
  const { items, phone } = req.body;
  if (!Array.isArray(items) || items.length === 0) {
    return res.status(400).json({ error: 'Your cart is empty' });
  }
  const pay = normalisePhone(phone);
  if (!pay) {
    return res.status(400).json({ error: 'Enter a valid MTN or Airtel number, for example 0772123456' });
  }

  // Merge duplicate lines
  const wanted = new Map();
  for (const it of items) {
    const id = parseInt(it.product_id);
    const qty = parseInt(it.qty);
    if (!(id > 0) || !(qty > 0)) return res.status(400).json({ error: 'Invalid cart item' });
    wanted.set(id, (wanted.get(id) || 0) + qty);
  }

  // Prices and stock always come from the database, never from the app
  const lines = [];
  let total = 0;
  for (const [id, qty] of wanted) {
    const p = db.prepare('SELECT * FROM products WHERE id = ?').get(id);
    if (!p) return res.status(409).json({ error: 'A product in your cart is no longer available' });
    if (p.stock < qty) {
      return res.status(409).json({ error: `Only ${p.stock} of "${p.name}" left in stock` });
    }
    lines.push({ p, qty });
    total += p.price * qty;
  }

  const create = db.transaction(() => {
    const r = db
      .prepare('INSERT INTO orders (buyer_id, total, phone, network) VALUES (?, ?, ?, ?)')
      .run(req.user.id, total, pay.phone, pay.network);
    const orderId = Number(r.lastInsertRowid);
    const ins = db.prepare(
      'INSERT INTO order_items (order_id, product_id, seller_id, name, price, qty) VALUES (?, ?, ?, ?, ?, ?)'
    );
    for (const { p, qty } of lines) ins.run(orderId, p.id, p.seller_id, p.name, p.price, qty);
    return orderId;
  });

  const order = getOrder(create());
  payments.requestPayment(order);
  res.status(201).json(order);
});

// Buyer: my orders (must come before '/:id')
router.get('/mine', authRequired, requireRole('buyer'), (req, res) => {
  const rows = db
    .prepare('SELECT id FROM orders WHERE buyer_id = ? ORDER BY id DESC LIMIT 100')
    .all(req.user.id);
  res.json(rows.map((r) => getOrder(r.id)));
});

// Seller: paid orders that contain my products (only my own lines)
router.get('/seller', authRequired, requireRole('seller'), (req, res) => {
  const rows = db
    .prepare(
      `SELECT o.id AS order_id, o.created_at, o.paid_at, o.phone AS buyer_phone,
              u.name AS buyer_name, i.product_id, i.name, i.price, i.qty
       FROM order_items i
       JOIN orders o ON o.id = i.order_id
       JOIN users u ON u.id = o.buyer_id
       WHERE i.seller_id = ? AND o.status = 'paid'
       ORDER BY o.id DESC, i.id`
    )
    .all(req.user.id);

  const byOrder = new Map();
  for (const r of rows) {
    if (!byOrder.has(r.order_id)) {
      byOrder.set(r.order_id, {
        order_id: r.order_id,
        created_at: r.created_at,
        paid_at: r.paid_at,
        buyer_name: r.buyer_name,
        buyer_phone: r.buyer_phone,
        items: [],
        subtotal: 0,
      });
    }
    const o = byOrder.get(r.order_id);
    o.items.push({ product_id: r.product_id, name: r.name, price: r.price, qty: r.qty });
    o.subtotal += r.price * r.qty;
  }
  res.json([...byOrder.values()].slice(0, 100));
});

// One order (the app polls this while waiting for the payment)
router.get('/:id', authRequired, (req, res) => {
  const o = getOrder(req.params.id);
  if (!o || (o.buyer_id !== req.user.id && req.user.role !== 'admin')) {
    return res.status(404).json({ error: 'Order not found' });
  }
  res.json(o);
});

// Buyer: stop waiting for a payment
router.post('/:id/cancel', authRequired, requireRole('buyer'), (req, res) => {
  const o = getOrder(req.params.id);
  if (!o || o.buyer_id !== req.user.id) return res.status(404).json({ error: 'Order not found' });
  if (o.status !== 'pending') {
    return res.status(409).json({ error: `This order is already ${o.status}` });
  }
  db.prepare("UPDATE orders SET status = 'cancelled' WHERE id = ? AND status = 'pending'").run(o.id);
  res.json(getOrder(o.id));
});

module.exports = router;
