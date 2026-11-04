// Usage: node set-admin.js <email> <password>
// Changes the login of the existing admin account.
const bcrypt = require('bcryptjs');
const db = require('./db');
require('./migrate');

const [email, password] = process.argv.slice(2);
if (!email || !email.includes('@') || !password || password.length < 8) {
  console.error('Usage: node set-admin.js <email> <password of 8+ characters>');
  process.exit(1);
}

const clean = email.trim().toLowerCase();
const admin = db.prepare("SELECT id FROM users WHERE role = 'admin' ORDER BY id LIMIT 1").get();
if (!admin) {
  console.error('No admin account found');
  process.exit(1);
}

const clash = db.prepare('SELECT id FROM users WHERE email = ? AND id != ?').get(clean, admin.id);
if (clash) {
  console.error('That email is already used by another account');
  process.exit(1);
}

db.prepare('UPDATE users SET email = ?, password_hash = ? WHERE id = ?')
  .run(clean, bcrypt.hashSync(password, 10), admin.id);
console.log('Admin login updated:', clean);
