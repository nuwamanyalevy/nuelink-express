require('dotenv').config(); // must be first, db.js reads the admin settings

const express = require('express');
const cors = require('cors');
const helmet = require('helmet');
const { rateLimit } = require('express-rate-limit');
const { UPLOAD_DIR } = require('./config');
require('./db');
require('./migrate');

const app = express();
app.set('trust proxy', 1); // hosts put a proxy in front of the server
app.use(helmet({ contentSecurityPolicy: false, crossOriginResourcePolicy: { policy: 'cross-origin' } }));
app.use(cors(process.env.CORS_ORIGIN ? { origin: process.env.CORS_ORIGIN.split(',') } : undefined));
app.use(express.json({ limit: '100kb' }));
app.use(require('./middleware/activity'));
app.use('/uploads', express.static(UPLOAD_DIR));
// the web version of the app, built from the Flutter project
app.use(express.static(require('path').join(__dirname, 'public')));

// slow down password guessing
const authLimiter = rateLimit({
  windowMs: 15 * 60 * 1000,
  limit: 30,
  standardHeaders: true,
  legacyHeaders: false,
  message: { error: 'Too many attempts. Please wait a few minutes and try again.' },
});
app.use('/api/auth/login', authLimiter);
app.use('/api/auth/register', authLimiter);

app.get('/api/health', (req, res) => res.json({ app: 'NueLink Express API', status: 'running' }));
app.get('/', (req, res) => res.json({ app: 'NueLink Express API', status: 'running' }));
app.use('/api/auth', require('./routes/auth'));
app.use('/api/products', require('./routes/products'));
app.use('/api/orders', require('./routes/orders'));
app.use('/api/admin', require('./routes/admin'));

const port = process.env.PORT || 3000;
app.listen(port, () => console.log(`NueLink API running on http://localhost:${port}`));
