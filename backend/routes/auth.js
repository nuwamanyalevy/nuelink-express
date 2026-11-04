const express = require('express');
const bcrypt = require('bcryptjs');
const jwt = require('jsonwebtoken');
const db = require('../db');
const { authRequired } = require('../middleware/auth');

const router = express.Router();

function makeToken(user) {
  return jwt.sign(
    { id: user.id, role: user.role, name: user.name },
    process.env.JWT_SECRET,
    { expiresIn: '7d' }
  );
}

// Anyone can register as buyer or seller. Admin can never self-register.
router.post('/register', (req, res) => {
  const { name, email, phone, password, role } = req.body;

  if (!name || !email || !password || !role) {
    return res.status(400).json({ error: 'name, email, password and role are required' });
  }
  if (!['buyer', 'seller'].includes(role)) {
    return res.status(400).json({ error: 'role must be buyer or seller' });
  }
  if (password.length < 8) {
    return res.status(400).json({ error: 'Password must be at least 8 characters' });
  }

  const cleanEmail = email.trim().toLowerCase();
  if (db.prepare('SELECT id FROM users WHERE email = ?').get(cleanEmail)) {
    return res.status(409).json({ error: 'Email already registered' });
  }

  const result = db
    .prepare('INSERT INTO users (name, email, phone, password_hash, role) VALUES (?, ?, ?, ?, ?)')
    .run(name.trim(), cleanEmail, phone || null, bcrypt.hashSync(password, 10), role);

  const user = { id: Number(result.lastInsertRowid), name: name.trim(), role };
  res.status(201).json({ token: makeToken(user), user });
});

router.post('/login', (req, res) => {
  const { email, password } = req.body;
  if (!email || !password) {
    return res.status(400).json({ error: 'email and password are required' });
  }

  const user = db.prepare('SELECT * FROM users WHERE email = ?').get(email.trim().toLowerCase());
  if (!user || !bcrypt.compareSync(password, user.password_hash)) {
    return res.status(401).json({ error: 'Wrong email or password' });
  }

  if (user.active === 0) {
    return res.status(403).json({ error: 'This account has been suspended. Contact the administrator.' });
  }

  res.json({
    token: makeToken(user),
    user: { id: user.id, name: user.name, role: user.role },
  });
});

router.get('/me', authRequired, (req, res) => {
  const user = db
    .prepare('SELECT id, name, email, phone, role FROM users WHERE id = ?')
    .get(req.user.id);
  res.json(user);
});

module.exports = router;
