// Where the database and uploaded photos live.
// Locally this is the backend folder. On a host, set DATA_DIR to its persistent disk.
const path = require('path');
const fs = require('fs');

const DATA_DIR = process.env.DATA_DIR ? path.resolve(process.env.DATA_DIR) : __dirname;
const UPLOAD_DIR = path.join(DATA_DIR, 'uploads');
fs.mkdirSync(UPLOAD_DIR, { recursive: true });

module.exports = { DATA_DIR, UPLOAD_DIR, DB_FILE: path.join(DATA_DIR, 'nuelink.db') };
