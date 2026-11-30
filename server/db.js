// SQLite + tablas + admin semilla
const Database = require('better-sqlite3');
const bcrypt   = require('bcryptjs');

const db = new Database('darkreset.db');
db.pragma('journal_mode = WAL');
db.pragma('foreign_keys = ON');

db.exec(`
CREATE TABLE IF NOT EXISTS keys (
  code         TEXT PRIMARY KEY,
  label        TEXT,
  duration_ms  INTEGER NOT NULL,
  max_devices  INTEGER NOT NULL DEFAULT 1,
  created_at   INTEGER NOT NULL,
  expires_at   INTEGER NOT NULL,
  revoked      INTEGER NOT NULL DEFAULT 0
);
CREATE INDEX IF NOT EXISTS idx_keys_expires ON keys(expires_at);

CREATE TABLE IF NOT EXISTS activations (
  id         INTEGER PRIMARY KEY AUTOINCREMENT,
  code       TEXT NOT NULL REFERENCES keys(code) ON DELETE CASCADE,
  device_id  TEXT NOT NULL,
  last_seen  INTEGER NOT NULL,
  UNIQUE(code, device_id)
);
CREATE INDEX IF NOT EXISTS idx_act_code ON activations(code);

CREATE TABLE IF NOT EXISTS admins (
  user TEXT PRIMARY KEY,
  pass TEXT NOT NULL
);
`);

// admin semilla
const ADMIN_USER = process.env.ADMIN_USER || 'admin';
const ADMIN_PASS = process.env.ADMIN_PASS || 'darkreset2026';
const exists = db.prepare('SELECT 1 FROM admins WHERE user=?').get(ADMIN_USER);
if (!exists) {
  db.prepare('INSERT INTO admins(user,pass) VALUES(?,?)')
    .run(ADMIN_USER, bcrypt.hashSync(ADMIN_PASS, 10));
}

module.exports = { db, bcrypt };