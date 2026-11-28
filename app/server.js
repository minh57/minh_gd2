const express = require('express');
const { Pool } = require('pg');

const app = express();
app.use(express.json());

const pool = new Pool({
  host: process.env.DB_HOST || 'db',
  port: 5432,
  user: process.env.DB_USER || 'ai5',
  password: process.env.DB_PASSWORD,
  database: process.env.DB_NAME || 'ai5_exam',
});

const examCode = process.env.EXAM_CODE || 'NOT_SET';
const appVersion = process.env.APP_VERSION || 'dev';
const ensureTable = 'CREATE TABLE IF NOT EXISTS exam_notes (id serial PRIMARY KEY, note text NOT NULL)';

app.get('/api/health', (req, res) => res.json({ ok: true, exam: examCode, version: appVersion }));

app.get('/api/version', (req, res) => res.json({ version: appVersion }));

app.get('/api/db-check', async (req, res) => {
  try {
    const r = await pool.query('SELECT 1 AS ready');
    res.json({ ok: true, db: r.rows[0].ready });
  } catch (e) {
    res.status(503).json({ ok: false, error: 'db_unavailable' });
  }
});

app.post('/api/notes', async (req, res) => {
  const note = String((req.body && req.body.note) || '').trim().slice(0, 120);
  if (!note) return res.status(400).json({ error: 'note_required' });
  try {
    await pool.query(ensureTable);
    const r = await pool.query('INSERT INTO exam_notes(note) VALUES($1) RETURNING id, note', [note]);
    res.status(201).json(r.rows[0]);
  } catch (e) {
    res.status(503).json({ error: 'db_unavailable' });
  }
});

app.get('/api/notes', async (req, res) => {
  try {
    await pool.query(ensureTable);
    const r = await pool.query('SELECT id, note FROM exam_notes ORDER BY id DESC LIMIT 20');
    res.json(r.rows);
  } catch (e) {
    res.status(503).json({ error: 'db_unavailable' });
  }
});

const server = app.listen(3000, '0.0.0.0', () => console.log(`APP_READY ${examCode} ${appVersion}`));

// Tắt êm khi container bị stop/recreate
const shutdown = () => server.close(() => pool.end().then(() => process.exit(0)));
process.on('SIGTERM', shutdown);
process.on('SIGINT', shutdown);
