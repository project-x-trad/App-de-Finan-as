// Camada de dados do Hello.
// Usa PostgreSQL quando DATABASE_URL existe (ex.: Neon ou Supabase, planos gratuitos)
// e SQLite local (arquivo hello.db) caso contrário. As consultas usam "?" como marcador.
const path = require('path');

const SCHEMA = (blob, big) => `
CREATE TABLE IF NOT EXISTS users (
  id TEXT PRIMARY KEY, username TEXT UNIQUE NOT NULL, name TEXT NOT NULL,
  about TEXT DEFAULT 'Olá! Estou usando o Hello.', avatar TEXT, pass_hash TEXT NOT NULL,
  created_at ${big} NOT NULL, last_seen ${big} DEFAULT 0);
CREATE TABLE IF NOT EXISTS sessions (token TEXT PRIMARY KEY, user_id TEXT NOT NULL, created_at ${big} NOT NULL);
CREATE TABLE IF NOT EXISTS chats (
  id TEXT PRIMARY KEY, type TEXT NOT NULL, name TEXT, avatar TEXT, dm_key TEXT UNIQUE,
  created_by TEXT, created_at ${big} NOT NULL);
CREATE TABLE IF NOT EXISTS members (
  chat_id TEXT NOT NULL, user_id TEXT NOT NULL, role TEXT DEFAULT 'member', joined_at ${big} NOT NULL,
  last_read ${big} DEFAULT 0, last_delivered ${big} DEFAULT 0, pinned INTEGER DEFAULT 0,
  muted INTEGER DEFAULT 0, cleared_at ${big} DEFAULT 0, left_at ${big} DEFAULT 0,
  PRIMARY KEY (chat_id, user_id));
CREATE INDEX IF NOT EXISTS members_user ON members(user_id);
CREATE TABLE IF NOT EXISTS messages (
  id TEXT PRIMARY KEY, chat_id TEXT NOT NULL, sender_id TEXT, type TEXT NOT NULL, body TEXT,
  media_id TEXT, media_name TEXT, media_size INTEGER, media_mime TEXT, duration INTEGER,
  reply_to TEXT, created_at ${big} NOT NULL, edited_at ${big}, deleted INTEGER DEFAULT 0);
CREATE INDEX IF NOT EXISTS messages_chat ON messages(chat_id, created_at);
CREATE TABLE IF NOT EXISTS reactions (message_id TEXT NOT NULL, user_id TEXT NOT NULL, emoji TEXT NOT NULL,
  PRIMARY KEY (message_id, user_id));
CREATE TABLE IF NOT EXISTS media (id TEXT PRIMARY KEY, owner_id TEXT, mime TEXT, name TEXT, size INTEGER,
  data ${blob}, created_at ${big} NOT NULL);
CREATE TABLE IF NOT EXISTS calls (id TEXT PRIMARY KEY, chat_id TEXT, caller_id TEXT, callee_id TEXT, kind TEXT,
  status TEXT, started_at ${big}, answered_at ${big}, ended_at ${big});
CREATE INDEX IF NOT EXISTS calls_caller ON calls(caller_id);
CREATE INDEX IF NOT EXISTS calls_callee ON calls(callee_id);
CREATE TABLE IF NOT EXISTS push_subs (endpoint TEXT PRIMARY KEY, user_id TEXT NOT NULL, sub TEXT NOT NULL);
CREATE TABLE IF NOT EXISTS kv (k TEXT PRIMARY KEY, v TEXT);
CREATE TABLE IF NOT EXISTS call_members (call_id TEXT NOT NULL, user_id TEXT NOT NULL, status TEXT, joined_at ${big}, PRIMARY KEY (call_id, user_id));
CREATE TABLE IF NOT EXISTS user_stickers (user_id TEXT NOT NULL, media_id TEXT NOT NULL, created_at ${big} NOT NULL, PRIMARY KEY (user_id, media_id));
`;

// colunas acrescentadas depois da primeira versão (ignora se já existem)
const MIGRATIONS = big => [
  'ALTER TABLE users ADD COLUMN read_receipts INTEGER DEFAULT 1',
  'ALTER TABLE users ADD COLUMN radar_visible INTEGER DEFAULT 1',
  'ALTER TABLE chats ADD COLUMN intent TEXT',
  'ALTER TABLE chats ADD COLUMN lat REAL',
  'ALTER TABLE chats ADD COLUMN lng REAL',
  `ALTER TABLE chats ADD COLUMN expires_at ${big}`,
  'ALTER TABLE members ADD COLUMN saved INTEGER DEFAULT 0',
];

async function open() {
  if (process.env.DATABASE_URL) {
    const { Pool, types } = require('pg');
    types.setTypeParser(20, v => (v === null ? null : Number(v)));
    const pool = new Pool({
      connectionString: process.env.DATABASE_URL,
      ssl: process.env.PGSSL === 'off' ? false : { rejectUnauthorized: false },
      max: 5,
    });
    const conv = sql => { let i = 0; return sql.replace(/\?/g, () => '$' + ++i); };
    await pool.query(SCHEMA('BYTEA', 'BIGINT'));
    for (const m of MIGRATIONS('BIGINT')) await pool.query(m.replace('ADD COLUMN', 'ADD COLUMN IF NOT EXISTS'));
    return {
      kind: 'postgres',
      all: async (sql, p = []) => (await pool.query(conv(sql), p)).rows,
      get: async (sql, p = []) => (await pool.query(conv(sql), p)).rows[0],
      run: async (sql, p = []) => { await pool.query(conv(sql), p); },
    };
  }
  const { DatabaseSync } = require('node:sqlite');
  const file = process.env.SQLITE_FILE || path.join(__dirname, 'data', 'hello.db');
  require('fs').mkdirSync(path.dirname(file), { recursive: true });
  const db = new DatabaseSync(file);
  db.exec('PRAGMA journal_mode = WAL;');
  db.exec(SCHEMA('BLOB', 'INTEGER'));
  for (const m of MIGRATIONS('INTEGER')) { try { db.exec(m); } catch {} }
  const norm = p => p.map(v => (v === undefined ? null : typeof v === 'boolean' ? (v ? 1 : 0) : v));
  const fix = r => {
    if (!r) return r;
    for (const k in r) if (r[k] instanceof Uint8Array) r[k] = Buffer.from(r[k]);
    return r;
  };
  return {
    kind: 'sqlite',
    all: async (sql, p = []) => db.prepare(sql).all(...norm(p)).map(fix),
    get: async (sql, p = []) => fix(db.prepare(sql).get(...norm(p))),
    run: async (sql, p = []) => { db.prepare(sql).run(...norm(p)); },
  };
}

module.exports = { open };
