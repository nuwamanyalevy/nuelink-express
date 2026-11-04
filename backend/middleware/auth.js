const jwt = require('jsonwebtoken');
const db = require('../db');

function authRequired(req, res, next) {
  const header = req.headers.authorization || '';
  const token = header.startsWith('Bearer ') ? header.slice(7) : null;
  if (!token) return res.status(401).json({ error: 'Login required' });

  let payload;
  try {
    payload = jwt.verify(token, process.env.JWT_SECRET);
  } catch {
    return res.status(401).json({ error: 'Invalid or expired token' });
  }

  // Always check the database, so a suspended user is locked out immediately
  const user = db.prepare('SELECT id, name, role, active FROM users WHERE id = ?').get(payload.id);
  if (!user) return res.status(401).json({ error: 'Account no longer exists' });
  if (user.active === 0) {
    return res.status(403).json({ error: 'This account has been suspended. Contact the administrator.' });
  }

  req.user = { id: user.id, name: user.name, role: user.role };
  next();
}

function requireRole(...roles) {
  return (req, res, next) => {
    if (!req.user || !roles.includes(req.user.role)) {
      return res.status(403).json({ error: 'Not allowed for your role' });
    }
    next();
  };
}

module.exports = { authRequired, requireRole };
