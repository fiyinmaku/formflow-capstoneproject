const express = require('express');
const { Pool } = require('pg');

const app = express();
app.use(express.json());

// All settings come from environment variables. Nothing is hardcoded.
const pool = new Pool({
  host: process.env.DB_HOST || 'db',
  port: 5432,
  user: process.env.POSTGRES_USER || 'formflow',
  password: process.env.POSTGRES_PASSWORD,
  database: process.env.POSTGRES_DB || 'formflow',
});

// Baked into the image at build time (see Dockerfile in Step 4)
const VERSION = process.env.GIT_SHA || 'unknown';

app.get('/api/version', (req, res) => {
  res.json({ service: 'formflow-backend', version: VERSION });
});

app.get('/api/health', async (req, res) => {
  try {
    await pool.query('SELECT 1');
    res.json({ status: 'ok', db: 'connected' });
  } catch (err) {
    res.status(500).json({ status: 'error', db: 'unreachable' });
  }
});

app.post('/api/submissions', async (req, res) => {
  const { name, email, message } = req.body || {};
  if (!name || !email || !message) {
    return res.status(400).json({ error: 'name, email and message are required' });
  }
  try {
    const result = await pool.query(
      'INSERT INTO submissions (name, email, message) VALUES ($1, $2, $3) RETURNING id',
      [name, email, message]
    );
    res.status(201).json({ id: result.rows[0].id });
  } catch (err) {
    console.error('Insert failed:', err.message);
    res.status(500).json({ error: 'could not save submission' });
  }
});

app.get('/api/submissions', async (req, res) => {
  try {
    const result = await pool.query(
      'SELECT id, name, email, message, created_at FROM submissions ORDER BY id DESC LIMIT 10'
    );
    res.json(result.rows);
  } catch (err) {
    console.error('Query failed:', err.message);
    res.status(500).json({ error: 'could not load submissions' });
  }
});

app.listen(3000, () => console.log(`FormFlow backend ${VERSION} listening on 3000`));
