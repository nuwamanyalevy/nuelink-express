require('../migrate');
const db = require('../db');

const insert = db.prepare(
  'INSERT INTO activity (user_id, actor, role, action, detail) VALUES (?, ?, ?, ?, ?)'
);

// Works out what a finished request means, or null if it is not worth logging
function describe(req, status) {
  const url = req.originalUrl.split('?')[0];
  const body = req.body || {};
  const productId = (url.match(/^\/api\/products\/(\d+)$/) || [])[1];

  if (req.method === 'POST' && url === '/api/auth/register') {
    return status === 201 ? { action: 'Registered', detail: `${body.email} as ${body.role}` } : null;
  }
  if (req.method === 'POST' && url === '/api/auth/login') {
    if (status === 200) return { action: 'Logged in', detail: body.email };
    if (status === 401) return { action: 'Failed login', detail: body.email };
    if (status === 403) return { action: 'Blocked login (suspended)', detail: body.email };
    return null;
  }
  if (req.method === 'POST' && url === '/api/products' && status === 201) {
    return { action: 'Added product', detail: body.name };
  }
  if (req.method === 'PUT' && productId && status === 200) {
    return { action: 'Updated product', detail: body.name || `#${productId}` };
  }
  if (req.method === 'DELETE' && productId && status === 200) {
    return { action: 'Deleted product', detail: `#${productId}` };
  }
  if (req.method === 'POST' && url === '/api/orders' && status === 201) {
    const n = Array.isArray(body.items) ? body.items.length : 0;
    return { action: 'Placed order', detail: `${n} item(s), paying ${body.phone}` };
  }
  const cancelled = url.match(/^\/api\/orders\/(\d+)\/cancel$/);
  if (req.method === 'POST' && cancelled && status === 200) {
    return { action: 'Cancelled order', detail: `#${cancelled[1]}` };
  }
  return null;
}

module.exports = function activityLogger(req, res, next) {
  res.on('finish', () => {
    try {
      const ev = describe(req, res.statusCode);
      if (!ev) return;
      const body = req.body || {};
      insert.run(
        req.user ? req.user.id : null,
        req.user ? req.user.name : String(body.email || 'Guest'),
        req.user ? req.user.role : null,
        ev.action,
        ev.detail ? String(ev.detail) : null
      );
    } catch (e) {
      console.error('Could not log activity:', e.message);
    }
  });
  next();
};
