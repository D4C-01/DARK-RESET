require('dotenv').config?.();
const express  = require('express');
const session  = require('express-session');
const path     = require('path');
const { customAlphabet } = require('nanoid');
const { db, bcrypt }     = require('./db');

const app = express();
const nano = customAlphabet('ABCDEFGHJKLMNPQRSTUVWXYZ23456789', 12);
const DAY  = 86_400_000;
const HOUR = 3_600_000;

app.set('view engine', 'ejs');
app.set('views', path.join(__dirname, 'views'));
app.use(express.urlencoded({ extended: true }));
app.use(express.json());
app.use(express.static(path.join(__dirname, 'public')));
app.use(session({
  secret: process.env.SESSION_SECRET || 'dark-reset-secret-2026-cambiar',
  resave: false,
  saveUninitialized: false,
  cookie: { httpOnly: true, sameSite: 'lax', maxAge: 12 * 3600 * 1000 }
}));

const requireAuth = (req, res, next) => {
  if (req.session.user) return next();
  res.redirect('/login');
};

/* ------------------ AUTH ------------------ */

app.get('/login', (req, res) => res.render('login', { error: null }));

app.post('/login', (req, res) => {
  const user = (req.body.user || '').trim();
  const pass = req.body.pass || '';
  const row = db.prepare('SELECT * FROM admins WHERE user=?').get(user);
  if (!row || !bcrypt.compareSync(pass, row.pass))
    return res.render('login', { error: 'Credenciales incorrectas' });
  req.session.user = row.user;
  res.redirect('/');
});

app.post('/logout', (req, res) => req.session.destroy(() => res.redirect('/login')));

/* ------------------ DASHBOARD ------------------ */

app.get('/', requireAuth, (req, res) => {
  const now = Date.now();
  const keys = db.prepare('SELECT * FROM keys ORDER BY created_at DESC').all();
  const stats = {
    total:    keys.length,
    activas:  keys.filter(k => !k.revoked && k.expires_at > now).length,
    vencidas: keys.filter(k =>  k.revoked || k.expires_at <= now).length
  };
  const devicesByKey = {};
  db.prepare('SELECT code, COUNT(*) n FROM activations GROUP BY code')
    .all().forEach(r => devicesByKey[r.code] = r.n);
  res.render('dashboard', { keys, stats, devicesByKey, now });
});

/* ------------------ CREAR KEY ------------------ */

app.post('/keys', requireAuth, (req, res) => {
  const days      = Math.max(0, parseInt(req.body.days  || '0', 10));
  const hours     = Math.max(0, parseInt(req.body.hours || '0', 10));
  const maxDev    = Math.max(1, parseInt(req.body.maxDevices || '1', 10));
  const label     = String(req.body.label || '').slice(0, 80);
  const duration  = days * DAY + hours * HOUR;

  if (duration <= 0) return res.redirect('/');
  if (duration > 3650 * DAY) return res.redirect('/'); // max ~10 años

  const code = 'DR-' + nano();
  const now  = Date.now();

  db.prepare(`
    INSERT INTO keys(code,label,duration_ms,max_devices,created_at,expires_at)
    VALUES(?,?,?,?,?,?)
  `).run(code, label, duration, maxDev, now, now + duration);

  res.redirect('/key/' + code);
});

/* ------------------ DETALLE KEY ------------------ */

app.get('/key/:code', requireAuth, (req, res) => {
  const key = db.prepare('SELECT * FROM keys WHERE code=?').get(req.params.code);
  if (!key) return res.status(404).send('Key no encontrada');
  const devices = db.prepare('SELECT * FROM activations WHERE code=? ORDER BY last_seen DESC').all(key.code);
  res.render('key', { key, devices, now: Date.now() });
});

/* ------------------ ACCIONES ------------------ */

app.post('/key/:code/delete', requireAuth, (req, res) => {
  db.prepare('DELETE FROM keys WHERE code=?').run(req.params.code);
  res.redirect('/');
});

app.post('/key/:code/reset-devices', requireAuth, (req, res) => {
  db.prepare('DELETE FROM activations WHERE code=?').run(req.params.code);
  res.redirect('/key/' + req.params.code);
});

app.post('/key/:code/reset-days', requireAuth, (req, res) => {
  const k = db.prepare('SELECT * FROM keys WHERE code=?').get(req.params.code);
  if (!k) return res.redirect('/');
  const days  = Math.max(0, parseInt(req.body.days  || '0', 10));
  const hours = Math.max(0, parseInt(req.body.hours || '0', 10));
  const newDur = days * DAY + hours * HOUR;
  if (newDur > 0) {
    db.prepare('UPDATE keys SET expires_at=?, revoked=0 WHERE code=?')
      .run(Date.now() + newDur, k.code);
  }
  res.redirect('/key/' + k.code);
});

app.post('/key/:code/revoke', requireAuth, (req, res) => {
  db.prepare('UPDATE keys SET revoked=1 WHERE code=?').run(req.params.code);
  res.redirect('/key/' + req.params.code);
});

/* ------------------ API (IPA) ------------------ */

app.post('/api/activate', (req, res) => {
  const { code, deviceId } = req.body || {};
  if (!code || !deviceId) return res.status(400).json({ ok: false, error: 'missing' });

  const norm = String(code).trim().toUpperCase();
  const key  = db.prepare('SELECT * FROM keys WHERE code=?').get(norm);
  if (!key || key.revoked)         return res.json({ ok: false, error: 'invalid' });
  if (Date.now() > key.expires_at) return res.json({ ok: false, error: 'expired', expiresAt: key.expires_at });

  const devs = db.prepare('SELECT device_id FROM activations WHERE code=?').all(key.code);
  const already = devs.some(d => d.device_id === deviceId);
  if (!already && devs.length >= key.max_devices) {
    return res.json({
      ok: false,
      error: 'device_limit',
      maxDevices: key.max_devices,
      usedDevices: devs.length
    });
  }

  db.prepare(`
    INSERT INTO activations(code,device_id,last_seen) VALUES(?,?,?)
    ON CONFLICT(code,device_id) DO UPDATE SET last_seen=excluded.last_seen
  `).run(key.code, deviceId, Date.now());

  res.json({
    ok: true,
    expiresAt: key.expires_at,
    maxDevices: key.max_devices,
    label: key.label,
    remainingDays: Math.ceil((key.expires_at - Date.now()) / DAY)
  });
});

app.post('/api/validate', (req, res) => {
  const { code, deviceId } = req.body || {};
  if (!code || !deviceId) return res.status(400).json({ ok: false, error: 'missing' });

  const key = db.prepare('SELECT * FROM keys WHERE code=?').get(code);
  if (!key || key.revoked)         return res.json({ ok: false, error: 'invalid' });
  if (Date.now() > key.expires_at) return res.json({ ok: false, error: 'expired', expiresAt: key.expires_at });

  const dev = db.prepare('SELECT 1 FROM activations WHERE code=? AND device_id=?')
                .get(code, deviceId);
  if (!dev) return res.json({ ok: false, error: 'device_not_registered' });

  db.prepare('UPDATE activations SET last_seen=? WHERE code=? AND device_id=?')
    .run(Date.now(), code, deviceId);

  res.json({
    ok: true,
    expiresAt: key.expires_at,
    remainingDays: Math.ceil((key.expires_at - Date.now()) / DAY)
  });
});

/* ------------------ START ------------------ */

const PORT = process.env.PORT || 3000;
app.listen(PORT, () => console.log(`▶ DARK RESET panel en http://localhost:${PORT}`));