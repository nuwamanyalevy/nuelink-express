require('./migrate');
const db = require('./db');

const log = db.prepare(
  'INSERT INTO activity (user_id, actor, role, action, detail) VALUES (?, ?, ?, ?, ?)'
);

function logFor(buyerId, action, detail) {
  const u = db.prepare('SELECT name FROM users WHERE id = ?').get(buyerId);
  log.run(buyerId, u ? u.name : 'Buyer', 'buyer', action, detail);
}

function loadOrder(id) {
  const o = db.prepare('SELECT * FROM orders WHERE id = ?').get(id);
  if (!o) return null;
  o.items = db
    .prepare('SELECT product_id, name, price, qty FROM order_items WHERE order_id = ?')
    .all(o.id);
  return o;
}

// Takes the stock and marks the order paid, all or nothing
const settleTx = db.transaction((orderId) => {
  const items = db.prepare('SELECT * FROM order_items WHERE order_id = ?').all(orderId);
  const take = db.prepare('UPDATE products SET stock = stock - ? WHERE id = ? AND stock >= ?');
  for (const it of items) {
    if (take.run(it.qty, it.product_id, it.qty).changes === 0) {
      throw new Error(`Out of stock: ${it.name}`);
    }
  }
  db.prepare(
    "UPDATE orders SET status = 'paid', paid_at = CURRENT_TIMESTAMP WHERE id = ? AND status = 'pending'"
  ).run(orderId);
});

function markFailed(orderId, reason) {
  const o = db.prepare('SELECT * FROM orders WHERE id = ?').get(orderId);
  if (!o || o.status !== 'pending') return;
  db.prepare("UPDATE orders SET status = 'failed', reason = ? WHERE id = ?").run(reason, orderId);
  logFor(o.buyer_id, 'Payment failed', `Order #${orderId}: ${reason}`);
}

function markPaid(orderId) {
  const o = db.prepare('SELECT * FROM orders WHERE id = ?').get(orderId);
  if (!o || o.status !== 'pending') return; // cancelled, expired or already settled
  try {
    settleTx(orderId);
    logFor(o.buyer_id, 'Payment received', `Order #${orderId}, UGX ${o.total}`);
  } catch (e) {
    markFailed(orderId, e.message);
  }
}

// Loads an order, giving up on payments that have been waiting over 5 minutes
function getOrder(id) {
  const row = db
    .prepare("SELECT status, (julianday('now') - julianday(created_at)) * 86400 AS age FROM orders WHERE id = ?")
    .get(id);
  if (row && row.status === 'pending' && row.age > 300) markFailed(id, 'Payment timed out');
  return loadOrder(id);
}

module.exports = { loadOrder, getOrder, markPaid, markFailed };
