const express = require('express');
const multer = require('multer');
const path = require('path');
const fs = require('fs');
const crypto = require('crypto');
const db = require('../db');
const { authRequired, requireRole } = require('../middleware/auth');

const router = express.Router();
const { UPLOAD_DIR } = require('../config');
const ALLOWED = { 'image/jpeg': '.jpg', 'image/png': '.png', 'image/webp': '.webp' };

const upload = multer({
  storage: multer.diskStorage({
    destination: UPLOAD_DIR,
    filename: (req, file, cb) =>
      cb(null, crypto.randomBytes(16).toString('hex') + ALLOWED[file.mimetype]),
  }),
  limits: { fileSize: 5 * 1024 * 1024 }, // 5 MB
  fileFilter: (req, file, cb) =>
    ALLOWED[file.mimetype] ? cb(null, true) : cb(new Error('Only JPG, PNG or WEBP images allowed')),
});

// Turns upload errors into clean JSON instead of a crash page
function handleUpload(req, res, next) {
  upload.single('image')(req, res, (err) => {
    if (err) return res.status(400).json({ error: err.message });
    next();
  });
}

function removeFile(filename) {
  if (!filename) return;
  fs.unlink(path.join(UPLOAD_DIR, filename), () => {});
}

function shape(p) {
  return { ...p, image_url: p.image ? `/uploads/${p.image}` : null };
}

const SELECT = `
  SELECT p.*, u.name AS seller_name
  FROM products p JOIN users u ON u.id = p.seller_id
`;

// Public: list and search   GET /api/products?q=shoes&page=1
router.get('/', (req, res) => {
  const q = (req.query.q || '').trim();
  const page = Math.max(parseInt(req.query.page) || 1, 1);
  const limit = 20;
  const rows = db
    .prepare(`${SELECT} WHERE p.stock > 0 AND (p.name LIKE ? OR p.description LIKE ?)
              ORDER BY p.created_at DESC, p.id DESC LIMIT ? OFFSET ?`)
    .all(`%${q}%`, `%${q}%`, limit, (page - 1) * limit);
  res.json(rows.map(shape));
});

// Seller: my own products (must come before '/:id')
router.get('/mine/list', authRequired, requireRole('seller'), (req, res) => {
  const rows = db.prepare(`${SELECT} WHERE p.seller_id = ? ORDER BY p.id DESC`).all(req.user.id);
  res.json(rows.map(shape));
});

router.get('/:id', (req, res) => {
  const p = db.prepare(`${SELECT} WHERE p.id = ?`).get(req.params.id);
  if (!p) return res.status(404).json({ error: 'Product not found' });
  res.json(shape(p));
});

// Seller: create   (multipart form: name, description, price, stock, image)
router.post('/', authRequired, requireRole('seller'), handleUpload, (req, res) => {
  const { name, description } = req.body;
  const price = parseInt(req.body.price);
  const stock = req.body.stock === undefined ? 1 : parseInt(req.body.stock);

  if (!name || !name.trim() || !(price > 0) || !(stock >= 0)) {
    if (req.file) removeFile(req.file.filename);
    return res.status(400).json({ error: 'name, a positive price and a valid stock are required' });
  }

  const result = db
    .prepare('INSERT INTO products (seller_id, name, description, price, stock, image) VALUES (?, ?, ?, ?, ?, ?)')
    .run(req.user.id, name.trim(), description || '', price, stock, req.file ? req.file.filename : null);

  const p = db.prepare(`${SELECT} WHERE p.id = ?`).get(result.lastInsertRowid);
  res.status(201).json(shape(p));
});

// Seller (owner): update. A new image replaces the old one.
router.put('/:id', authRequired, requireRole('seller'), handleUpload, (req, res) => {
  const old = db.prepare('SELECT * FROM products WHERE id = ?').get(req.params.id);
  if (!old || old.seller_id !== req.user.id) {
    if (req.file) removeFile(req.file.filename);
    return res.status(404).json({ error: 'Product not found' });
  }

  const name = (req.body.name ?? old.name).trim();
  const description = req.body.description ?? old.description;
  const price = req.body.price !== undefined ? parseInt(req.body.price) : old.price;
  const stock = req.body.stock !== undefined ? parseInt(req.body.stock) : old.stock;

  if (!name || !(price > 0) || !(stock >= 0)) {
    if (req.file) removeFile(req.file.filename);
    return res.status(400).json({ error: 'Invalid name, price or stock' });
  }

  const image = req.file ? req.file.filename : old.image;
  db.prepare('UPDATE products SET name=?, description=?, price=?, stock=?, image=? WHERE id=?')
    .run(name, description, price, stock, image, old.id);
  if (req.file) removeFile(old.image);

  res.json(shape(db.prepare(`${SELECT} WHERE p.id = ?`).get(old.id)));
});

// Owner seller or admin: delete
router.delete('/:id', authRequired, requireRole('seller', 'admin'), (req, res) => {
  const p = db.prepare('SELECT * FROM products WHERE id = ?').get(req.params.id);
  if (!p || (req.user.role !== 'admin' && p.seller_id !== req.user.id)) {
    return res.status(404).json({ error: 'Product not found' });
  }
  db.prepare('DELETE FROM products WHERE id = ?').run(p.id);
  removeFile(p.image);
  res.json({ deleted: true });
});

module.exports = router;
