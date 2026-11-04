require('../migrate');
const express = require('express');
const db = require('../db');
const { authRequired, requireRole } = require('../middleware/auth');

const router = express.Router();
router.use(authRequired, requireRole('admin'));

const log = db.prepare(
  'INSERT INTO activity (user_id, actor, role, action, detail) VALUES (?, ?, ?, ?, ?)'
);
const count = (sql) => db.prepare(sql).get().n;

router.get('/stats', (req, res) => {
  res.json({
    buyers: count("SELECT COUNT(*) AS n FROM users WHERE role = 'buyer'"),
    sellers: count("SELECT COUNT(*) AS n FROM users WHERE role = 'seller'"),
    suspended: count('SELECT COUNT(*) AS n FROM users WHERE active = 0'),
    products: count('SELECT COUNT(*) AS n FROM products'),
    outOfStock: count('SELECT COUNT(*) AS n FROM products WHERE stock = 0'),
    activity24h: count("SELECT COUNT(*) AS n FROM activity WHERE created_at >= datetime('now', '-1 day')"),
  });
});

router.get('/users', (req, res) => {
  const rows = db
    .prepare(
      `SELECT id, name, email, phone, role, active, created_at,
              (SELECT COUNT(*) FROM products p WHERE p.seller_id = users.id) AS product_count
       FROM users ORDER BY id DESC`
    )
    .all();
  res.json(rows);
});

// Suspend or reactivate: { "active": false }
router.patch('/users/:id', (req, res) => {
  const user = db.prepare('SELECT id, name, role FROM users WHERE id = ?').get(req.params.id);
  if (!user) return res.status(404).json({ error: 'User not found' });
  if (user.role === 'admin') {
    return res.status(400).json({ error: 'The administrator account cannot be suspended' });
  }

  const active = req.body.active === true ? 1 : 0;
  db.prepare('UPDATE users SET active = ? WHERE id = ?').run(active, user.id);
  log.run(req.user.id, req.user.name, 'admin', active ? 'Reactivated user' : 'Suspended user', `${user.name} (#${user.id})`);
  res.json({ id: user.id, active: active === 1 });
});

// All products from all sellers, including sold-out ones
router.get('/products', (req, res) => {
  const rows = db
    .prepare(
      `SELECT p.*, u.name AS seller_name
       FROM products p JOIN users u ON u.id = p.seller_id
       ORDER BY p.id DESC`
    )
    .all();
  res.json(rows.map((p) => ({ ...p, image_url: p.image ? `/uploads/${p.image}` : null })));
});

router.get('/orders', (req, res) => {
  const { loadOrder } = require('../orders-service');
  const rows = db
    .prepare(
      `SELECT o.id, u.name AS buyer_name
       FROM orders o JOIN users u ON u.id = o.buyer_id
       ORDER BY o.id DESC LIMIT 200`
    )
    .all();
  res.json(rows.map((r) => ({ ...loadOrder(r.id), buyer_name: r.buyer_name })));
});

router.get('/activity', (req, res) => {
  const limit = Math.min(parseInt(req.query.limit) || 100, 300);
  res.json(db.prepare('SELECT * FROM activity ORDER BY id DESC LIMIT ?').all(limit));
});

module.exports = router;
