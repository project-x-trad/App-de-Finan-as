// Servidor do Hello: API REST + Socket.IO (mensagens em tempo real e sinalização de chamadas WebRTC)
const express = require('express');
const http = require('http');
const path = require('path');
const crypto = require('crypto');
const { Server } = require('socket.io');
const webpush = require('web-push');
const { open } = require('./db');

const PORT = process.env.PORT || 3000;
const MAX_MEDIA = 16 * 1024 * 1024;
const RING_TIMEOUT = 45000;
const now = () => Date.now();
const uid = (n = 12) => crypto.randomBytes(n).toString('base64url');

let db;
const app = express();
const server = http.createServer(app);
const io = new Server(server, { maxHttpBufferSize: 1e6, cors: { origin: false } });

app.disable('x-powered-by');
app.set('trust proxy', 1);
app.use((req, res, next) => {
  res.setHeader('X-Content-Type-Options', 'nosniff');
  res.setHeader('Referrer-Policy', 'same-origin');
  res.setHeader('Permissions-Policy', 'camera=(self), microphone=(self), display-capture=(self)');
  next();
});

// ---------- utilidades ----------
function hashPassword(pw) {
  const salt = crypto.randomBytes(16);
  const h = crypto.scryptSync(pw, salt, 64);
  return salt.toString('hex') + ':' + h.toString('hex');
}
function checkPassword(pw, stored) {
  const [s, h] = String(stored).split(':');
  if (!s || !h) return false;
  const calc = crypto.scryptSync(pw, Buffer.from(s, 'hex'), 64);
  return crypto.timingSafeEqual(calc, Buffer.from(h, 'hex'));
}
const clean = (s, max) => String(s ?? '').replace(/[\u0000-\u0008\u000B\u000C\u000E-\u001F]/g, '').trim().slice(0, max);
const publicUser = u => u && ({
  id: u.id, username: u.username, name: u.name, about: u.about, avatar: u.avatar,
  lastSeen: u.last_seen || 0, online: online.has(u.id),
});
const selfUser = u => u && ({ ...publicUser(u), readReceipts: u.read_receipts !== 0, radarVisible: u.radar_visible !== 0 });
const RADAR_TTL = 6 * 3600 * 1000;
function distanceKm(a, b, c, d) {
  const R = 6371, toR = x => x * Math.PI / 180;
  const h = Math.sin(toR(c - a) / 2) ** 2 + Math.cos(toR(a)) * Math.cos(toR(c)) * Math.sin(toR(d - b) / 2) ** 2;
  return 2 * R * Math.asin(Math.sqrt(h));
}

// presença: userId -> Set(socketId)
const online = new Map();
const toUser = (userId, ev, data) => io.to('u:' + userId).emit(ev, data);

async function userFromToken(token) {
  if (!token) return null;
  const s = await db.get('SELECT user_id FROM sessions WHERE token = ?', [token]);
  if (!s) return null;
  return db.get('SELECT * FROM users WHERE id = ?', [s.user_id]);
}
const auth = async (req, res, next) => {
  try {
    const t = (req.headers.authorization || '').replace(/^Bearer /, '');
    const u = await userFromToken(t);
    if (!u) return res.status(401).json({ error: 'Sessão expirada. Entre novamente.' });
    req.user = u; req.token = t; next();
  } catch (e) { next(e); }
};
const wrap = fn => (req, res, next) => Promise.resolve(fn(req, res, next)).catch(next);

async function membership(chatId, userId) {
  return db.get('SELECT * FROM members WHERE chat_id = ? AND user_id = ? AND left_at = 0', [chatId, userId]);
}
async function activeMemberIds(chatId) {
  return (await db.all('SELECT user_id FROM members WHERE chat_id = ? AND left_at = 0', [chatId])).map(r => r.user_id);
}
async function contactIds(userId) {
  const rows = await db.all(
    `SELECT DISTINCT m2.user_id FROM members m1 JOIN members m2 ON m1.chat_id = m2.chat_id
     WHERE m1.user_id = ? AND m2.user_id <> ?`, [userId, userId]);
  return rows.map(r => r.user_id);
}

async function messageOut(m) {
  if (!m) return null;
  const reactions = await db.all('SELECT user_id, emoji FROM reactions WHERE message_id = ?', [m.id]);
  let reply = null;
  if (m.reply_to) {
    const r = await db.get('SELECT id, sender_id, type, body, deleted FROM messages WHERE id = ?', [m.reply_to]);
    if (r) reply = { id: r.id, senderId: r.sender_id, type: r.type, body: r.deleted ? '' : r.body, deleted: !!r.deleted };
  }
  return {
    id: m.id, chatId: m.chat_id, senderId: m.sender_id, type: m.type,
    body: m.deleted ? '' : m.body, mediaId: m.deleted ? null : m.media_id,
    mediaName: m.deleted ? null : m.media_name, mediaSize: m.media_size, mediaMime: m.media_mime,
    duration: m.duration, replyTo: reply, createdAt: m.created_at, editedAt: m.edited_at,
    deleted: !!m.deleted, reactions,
  };
}

async function chatOut(chat, me) {
  const mem = await db.all(
    `SELECT m.user_id, m.role, m.last_read, m.last_delivered, m.left_at, u.username, u.name, u.about, u.avatar, u.last_seen, u.read_receipts
     FROM members m JOIN users u ON u.id = m.user_id WHERE m.chat_id = ?`, [chat.id]);
  const iSeeReads = me.read_receipts !== 0;
  const mine = mem.find(x => x.user_id === me.id);
  const myRow = await db.get('SELECT * FROM members WHERE chat_id = ? AND user_id = ?', [chat.id, me.id]);
  const last = await db.get(
    `SELECT * FROM messages WHERE chat_id = ? AND created_at > ? ORDER BY created_at DESC LIMIT 1`,
    [chat.id, myRow.cleared_at]);
  const unread = await db.get(
    `SELECT COUNT(*) AS n FROM messages WHERE chat_id = ? AND created_at > ? AND created_at > ?
     AND (sender_id IS NULL OR sender_id <> ?) AND deleted = 0 AND type <> 'system'`,
    [chat.id, myRow.last_read, myRow.cleared_at, me.id]);
  return {
    id: chat.id, type: chat.type, name: chat.name, avatar: chat.avatar, createdAt: chat.created_at,
    createdBy: chat.created_by,
    members: mem.map(x => ({
      id: x.user_id, role: x.role, left: !!x.left_at, lastDelivered: x.last_delivered,
      lastRead: x.user_id === me.id || (iSeeReads && x.read_receipts !== 0) ? x.last_read : 0,
      username: x.username, name: x.name, about: x.about, avatar: x.avatar, lastSeen: x.last_seen, online: online.has(x.user_id),
    })),
    me: { role: mine?.role, pinned: !!myRow.pinned, muted: !!myRow.muted, left: !!myRow.left_at, clearedAt: myRow.cleared_at, saved: !!myRow.saved },
    intent: chat.intent, expiresAt: chat.expires_at,
    lastMessage: await messageOut(last),
    unread: Number(unread?.n || 0),
  };
}

async function broadcastChat(chatId, extraUserIds = []) {
  const chat = await db.get('SELECT * FROM chats WHERE id = ?', [chatId]);
  const ids = new Set([...(await db.all('SELECT user_id FROM members WHERE chat_id = ?', [chatId])).map(r => r.user_id), ...extraUserIds]);
  for (const id of ids) {
    const u = await db.get('SELECT * FROM users WHERE id = ?', [id]);
    const m = await db.get('SELECT 1 AS x FROM members WHERE chat_id = ? AND user_id = ?', [chatId, id]);
    if (u && m) toUser(id, 'chat:update', await chatOut(chat, u));
  }
}

async function insertMessage({ chatId, senderId, type, body = null, mediaId = null, mediaName = null, mediaSize = null, mediaMime = null, duration = null, replyTo = null }) {
  const id = uid();
  const t = now();
  await db.run(
    `INSERT INTO messages (id, chat_id, sender_id, type, body, media_id, media_name, media_size, media_mime, duration, reply_to, created_at)
     VALUES (?,?,?,?,?,?,?,?,?,?,?,?)`,
    [id, chatId, senderId, type, body, mediaId, mediaName, mediaSize, mediaMime, duration, replyTo, t]);
  if (senderId) await db.run('UPDATE members SET last_read = ?, last_delivered = ? WHERE chat_id = ? AND user_id = ?', [t, t, chatId, senderId]);
  const msg = await messageOut(await db.get('SELECT * FROM messages WHERE id = ?', [id]));
  for (const m of await activeMemberIds(chatId)) toUser(m, 'msg:new', msg);
  notifyMessage(msg).catch(() => {});
  return msg;
}

// ---------- notificações push (Web Push, gratuito, chaves VAPID geradas automaticamente) ----------
let vapidPublic = null;
async function setupPush() {
  let pub = process.env.VAPID_PUBLIC_KEY, priv = process.env.VAPID_PRIVATE_KEY;
  if (!pub || !priv) {
    const row = await db.get("SELECT v FROM kv WHERE k = 'vapid'");
    if (row) ({ pub, priv } = JSON.parse(row.v));
    else {
      const k = webpush.generateVAPIDKeys();
      pub = k.publicKey; priv = k.privateKey;
      await db.run("INSERT INTO kv (k, v) VALUES ('vapid', ?)", [JSON.stringify({ pub, priv })]);
    }
  }
  webpush.setVapidDetails(process.env.VAPID_SUBJECT || 'mailto:admin@hello.app', pub, priv);
  vapidPublic = pub;
}
async function pushTo(userId, payload, opts = {}) {
  const subs = await db.all('SELECT * FROM push_subs WHERE user_id = ?', [userId]);
  await Promise.all(subs.map(async s => {
    try { await webpush.sendNotification(JSON.parse(s.sub), JSON.stringify(payload), { TTL: opts.ttl ?? 3600, urgency: opts.urgency || 'high' }); }
    catch (e) { if (e.statusCode === 404 || e.statusCode === 410) await db.run('DELETE FROM push_subs WHERE endpoint = ?', [s.endpoint]); }
  }));
}
const PREVIEW = { image: '📷 Foto', video: '🎥 Vídeo', audio: '🎤 Mensagem de voz', file: '📄 Documento', sticker: '💟 Figurinha', nudge: '📳 chamou sua atenção!' };
async function notifyMessage(msg) {
  if (msg.type === 'system' || msg.type === 'call' || !msg.senderId) return;
  const chat = await db.get('SELECT * FROM chats WHERE id = ?', [msg.chatId]);
  const sender = await db.get('SELECT name FROM users WHERE id = ?', [msg.senderId]);
  const rows = await db.all('SELECT user_id, muted FROM members WHERE chat_id = ? AND left_at = 0 AND user_id <> ?', [msg.chatId, msg.senderId]);
  const text = msg.type === 'text' ? msg.body : (PREVIEW[msg.type] || 'Nova mensagem');
  for (const r of rows) {
    if (r.muted || online.has(r.user_id)) continue;
    await pushTo(r.user_id, {
      kind: 'message', chatId: msg.chatId,
      title: chat.type !== 'dm' ? chat.name : sender.name,
      body: chat.type !== 'dm' ? `${sender.name}: ${text}` : text,
    });
  }
}

// ---------- API ----------
const api = express.Router();
api.use(express.json({ limit: '200kb' }));

const loginHits = new Map();
function rateLimit(key, max = 20, windowMs = 10 * 60 * 1000) {
  const t = now();
  const arr = (loginHits.get(key) || []).filter(x => t - x < windowMs);
  arr.push(t); loginHits.set(key, arr);
  return arr.length > max;
}

api.post('/register', wrap(async (req, res) => {
  if (rateLimit('r:' + req.ip)) return res.status(429).json({ error: 'Muitas tentativas. Aguarde alguns minutos.' });
  const username = clean(req.body.username, 24).toLowerCase().replace(/^@/, '');
  const name = clean(req.body.name, 40);
  const password = String(req.body.password || '');
  if (!/^[a-z0-9._]{3,24}$/.test(username)) return res.status(400).json({ error: 'Usuário deve ter 3 a 24 caracteres: letras, números, ponto ou _.' });
  if (!name) return res.status(400).json({ error: 'Informe seu nome.' });
  if (password.length < 6) return res.status(400).json({ error: 'A senha precisa ter pelo menos 6 caracteres.' });
  if (await db.get('SELECT 1 AS x FROM users WHERE username = ?', [username])) return res.status(409).json({ error: 'Esse usuário já existe. Escolha outro.' });
  const id = uid(9);
  await db.run('INSERT INTO users (id, username, name, pass_hash, created_at, last_seen) VALUES (?,?,?,?,?,?)',
    [id, username, name, hashPassword(password), now(), now()]);
  const token = uid(32);
  await db.run('INSERT INTO sessions (token, user_id, created_at) VALUES (?,?,?)', [token, id, now()]);
  res.json({ token, user: selfUser(await db.get('SELECT * FROM users WHERE id = ?', [id])) });
}));

api.post('/login', wrap(async (req, res) => {
  if (rateLimit('l:' + req.ip, 30)) return res.status(429).json({ error: 'Muitas tentativas. Aguarde alguns minutos.' });
  const username = clean(req.body.username, 24).toLowerCase().replace(/^@/, '');
  const u = await db.get('SELECT * FROM users WHERE username = ?', [username]);
  if (!u || !checkPassword(String(req.body.password || ''), u.pass_hash)) return res.status(401).json({ error: 'Usuário ou senha incorretos.' });
  const token = uid(32);
  await db.run('INSERT INTO sessions (token, user_id, created_at) VALUES (?,?,?)', [token, u.id, now()]);
  res.json({ token, user: selfUser(u) });
}));

api.use(auth);

api.post('/logout', wrap(async (req, res) => {
  await db.run('DELETE FROM sessions WHERE token = ?', [req.token]);
  if (req.body.endpoint) await db.run('DELETE FROM push_subs WHERE endpoint = ?', [req.body.endpoint]);
  res.json({ ok: true });
}));

api.get('/me', (req, res) => res.json(selfUser(req.user)));

api.get('/me/storage', wrap(async (req, res) => {
  const r = await db.get('SELECT COUNT(*) AS n, COALESCE(SUM(size), 0) AS bytes FROM media WHERE owner_id = ?', [req.user.id]);
  res.json({ files: Number(r.n), bytes: Number(r.bytes) });
}));

// Apagar conta: anonimiza o perfil, sai de todas as conversas e remove fotos, sessões e notificações
api.delete('/me', wrap(async (req, res) => {
  const u = req.user;
  if (!checkPassword(String(req.body?.password || ''), u.pass_hash)) return res.status(403).json({ error: 'Senha incorreta.' });
  const t = now();
  const chats = await db.all('SELECT chat_id FROM members WHERE user_id = ? AND left_at = 0', [u.id]);
  await db.run('UPDATE members SET left_at = ?, role = ? WHERE user_id = ? AND left_at = 0', [t, 'member', u.id]);
  await db.run("UPDATE chats SET expires_at = ? WHERE type = 'room' AND created_by = ? AND expires_at > ?", [t, u.id, t]);
  await db.run('DELETE FROM media WHERE owner_id = ?', [u.id]);
  await db.run('DELETE FROM sessions WHERE user_id = ?', [u.id]);
  await db.run('DELETE FROM push_subs WHERE user_id = ?', [u.id]);
  await db.run(`UPDATE users SET username = ?, name = 'Conta apagada', about = '', avatar = NULL, pass_hash = ?, radar_visible = 0 WHERE id = ?`,
    ['apagado_' + u.id.toLowerCase().replace(/[^a-z0-9]/g, ''), hashPassword(crypto.randomBytes(24).toString('hex')), u.id]);
  for (const c of chats) await broadcastChat(c.chat_id).catch(() => {});
  io.in('u:' + u.id).disconnectSockets(true);
  io.emit('radar:changed');
  res.json({ ok: true });
}));

api.post('/logout-others', wrap(async (req, res) => {
  await db.run('DELETE FROM sessions WHERE user_id = ? AND token <> ?', [req.user.id, req.token]);
  res.json({ ok: true });
}));

api.patch('/me', wrap(async (req, res) => {
  const u = req.user;
  const name = req.body.name !== undefined ? clean(req.body.name, 40) || u.name : u.name;
  const about = req.body.about !== undefined ? clean(req.body.about, 140) : u.about;
  const avatar = req.body.avatar !== undefined ? (req.body.avatar ? clean(req.body.avatar, 40) : null) : u.avatar;
  await db.run('UPDATE users SET name = ?, about = ?, avatar = ? WHERE id = ?', [name, about, avatar, u.id]);
  if (req.body.readReceipts !== undefined) await db.run('UPDATE users SET read_receipts = ? WHERE id = ?', [req.body.readReceipts ? 1 : 0, u.id]);
  if (req.body.radarVisible !== undefined) await db.run('UPDATE users SET radar_visible = ? WHERE id = ?', [req.body.radarVisible ? 1 : 0, u.id]);
  if (req.body.password) {
    if (String(req.body.password).length < 6) return res.status(400).json({ error: 'A senha precisa ter pelo menos 6 caracteres.' });
    await db.run('UPDATE users SET pass_hash = ? WHERE id = ?', [hashPassword(String(req.body.password)), u.id]);
  }
  const out = publicUser(await db.get('SELECT * FROM users WHERE id = ?', [u.id]));
  for (const c of await contactIds(u.id)) toUser(c, 'user:update', out);
  const mine = selfUser(await db.get('SELECT * FROM users WHERE id = ?', [u.id]));
  toUser(u.id, 'user:update', mine);
  res.json(mine);
}));

api.get('/users/search', wrap(async (req, res) => {
  const q = clean(req.query.q, 30).toLowerCase().replace(/^@/, '');
  if (!q) return res.json([]);
  const like = '%' + q.replace(/[%_]/g, '') + '%';
  const rows = await db.all(
    'SELECT * FROM users WHERE id <> ? AND (LOWER(username) LIKE ? OR LOWER(name) LIKE ?) ORDER BY username LIMIT 25',
    [req.user.id, like, like]);
  res.json(rows.map(publicUser));
}));

api.get('/users/:id', wrap(async (req, res) => {
  const u = await db.get('SELECT * FROM users WHERE id = ?', [req.params.id]);
  if (!u) return res.status(404).json({ error: 'Usuário não encontrado.' });
  res.json(publicUser(u));
}));

api.get('/chats', wrap(async (req, res) => {
  const chats = await db.all('SELECT c.* FROM chats c JOIN members m ON m.chat_id = c.id WHERE m.user_id = ?', [req.user.id]);
  const out = [];
  for (const c of chats) out.push(await chatOut(c, req.user));
  res.json(out);
}));

api.post('/chats/dm', wrap(async (req, res) => {
  const other = await db.get('SELECT * FROM users WHERE id = ?', [String(req.body.userId || '')]);
  if (!other || other.id === req.user.id) return res.status(400).json({ error: 'Contato inválido.' });
  const key = [req.user.id, other.id].sort().join(':');
  let chat = await db.get('SELECT * FROM chats WHERE dm_key = ?', [key]);
  if (!chat) {
    const id = uid(9);
    await db.run('INSERT INTO chats (id, type, dm_key, created_by, created_at) VALUES (?,?,?,?,?)', [id, 'dm', key, req.user.id, now()]);
    for (const u of [req.user.id, other.id]) await db.run('INSERT INTO members (chat_id, user_id, joined_at) VALUES (?,?,?)', [id, u, now()]);
    chat = await db.get('SELECT * FROM chats WHERE id = ?', [id]);
  }
  res.json(await chatOut(chat, req.user));
}));

api.post('/chats/group', wrap(async (req, res) => {
  const name = clean(req.body.name, 50);
  if (!name) return res.status(400).json({ error: 'Dê um nome ao grupo.' });
  const ids = [...new Set((req.body.memberIds || []).map(String))].filter(x => x !== req.user.id).slice(0, 255);
  const id = uid(9);
  await db.run('INSERT INTO chats (id, type, name, avatar, created_by, created_at) VALUES (?,?,?,?,?,?)',
    [id, 'group', name, req.body.avatar ? clean(req.body.avatar, 40) : null, req.user.id, now()]);
  await db.run('INSERT INTO members (chat_id, user_id, role, joined_at) VALUES (?,?,?,?)', [id, req.user.id, 'admin', now()]);
  for (const u of ids) if (await db.get('SELECT 1 AS x FROM users WHERE id = ?', [u]))
    await db.run('INSERT INTO members (chat_id, user_id, joined_at) VALUES (?,?,?)', [id, u, now()]);
  await insertMessage({ chatId: id, senderId: null, type: 'system', body: `${req.user.name} criou o grupo "${name}"` });
  await broadcastChat(id);
  res.json(await chatOut(await db.get('SELECT * FROM chats WHERE id = ?', [id]), req.user));
}));

api.patch('/chats/:id', wrap(async (req, res) => {
  const m = await membership(req.params.id, req.user.id);
  const chat = await db.get('SELECT * FROM chats WHERE id = ?', [req.params.id]);
  if (!m || !chat || chat.type !== 'group') return res.status(403).json({ error: 'Sem permissão.' });
  const name = req.body.name !== undefined ? clean(req.body.name, 50) || chat.name : chat.name;
  const avatar = req.body.avatar !== undefined ? (req.body.avatar ? clean(req.body.avatar, 40) : null) : chat.avatar;
  await db.run('UPDATE chats SET name = ?, avatar = ? WHERE id = ?', [name, avatar, chat.id]);
  if (name !== chat.name) await insertMessage({ chatId: chat.id, senderId: null, type: 'system', body: `${req.user.name} mudou o nome do grupo para "${name}"` });
  await broadcastChat(chat.id);
  res.json({ ok: true });
}));

api.post('/chats/:id/members', wrap(async (req, res) => {
  const m = await membership(req.params.id, req.user.id);
  const chat = await db.get('SELECT * FROM chats WHERE id = ?', [req.params.id]);
  if (!m || m.role !== 'admin' || chat.type !== 'group') return res.status(403).json({ error: 'Apenas administradores podem adicionar.' });
  const names = [];
  for (const u of (req.body.userIds || []).map(String)) {
    const usr = await db.get('SELECT * FROM users WHERE id = ?', [u]);
    if (!usr) continue;
    await db.run(`INSERT INTO members (chat_id, user_id, joined_at) VALUES (?,?,?)
      ON CONFLICT (chat_id, user_id) DO UPDATE SET left_at = 0, joined_at = excluded.joined_at`, [chat.id, u, now()]);
    names.push(usr.name);
  }
  if (names.length) await insertMessage({ chatId: chat.id, senderId: null, type: 'system', body: `${req.user.name} adicionou ${names.join(', ')}` });
  await broadcastChat(chat.id);
  res.json({ ok: true });
}));

api.delete('/chats/:id/members/:uid', wrap(async (req, res) => {
  const chatId = req.params.id, target = req.params.uid;
  const m = await membership(chatId, req.user.id);
  const chat = await db.get('SELECT * FROM chats WHERE id = ?', [chatId]);
  if (!m || chat.type === 'dm' || (target !== req.user.id && m.role !== 'admin')) return res.status(403).json({ error: 'Sem permissão.' });
  const tu = await db.get('SELECT name FROM users WHERE id = ?', [target]);
  await db.run('UPDATE members SET left_at = ?, role = ? WHERE chat_id = ? AND user_id = ?', [now(), 'member', chatId, target]);
  // Se o último admin sair, promove o membro mais antigo
  const admins = await db.get("SELECT COUNT(*) AS n FROM members WHERE chat_id = ? AND left_at = 0 AND role = 'admin'", [chatId]);
  if (!Number(admins.n)) {
    const next = await db.get('SELECT user_id FROM members WHERE chat_id = ? AND left_at = 0 ORDER BY joined_at LIMIT 1', [chatId]);
    if (next) await db.run("UPDATE members SET role = 'admin' WHERE chat_id = ? AND user_id = ?", [chatId, next.user_id]);
  }
  await insertMessage({ chatId, senderId: null, type: 'system', body: target === req.user.id ? `${tu?.name} saiu` : `${req.user.name} removeu ${tu?.name}` });
  await broadcastChat(chatId, [target]);
  res.json({ ok: true });
}));

api.post('/chats/:id/admins/:uid', wrap(async (req, res) => {
  const m = await membership(req.params.id, req.user.id);
  if (!m || m.role !== 'admin') return res.status(403).json({ error: 'Sem permissão.' });
  await db.run("UPDATE members SET role = ? WHERE chat_id = ? AND user_id = ? AND left_at = 0",
    [req.body.admin ? 'admin' : 'member', req.params.id, req.params.uid]);
  await broadcastChat(req.params.id);
  res.json({ ok: true });
}));

api.patch('/chats/:id/me', wrap(async (req, res) => {
  const row = await db.get('SELECT * FROM members WHERE chat_id = ? AND user_id = ?', [req.params.id, req.user.id]);
  if (!row) return res.status(404).json({ error: 'Conversa não encontrada.' });
  const pinned = req.body.pinned !== undefined ? (req.body.pinned ? 1 : 0) : row.pinned;
  const muted = req.body.muted !== undefined ? (req.body.muted ? 1 : 0) : row.muted;
  const cleared = req.body.clear ? now() : row.cleared_at;
  const saved = req.body.saved !== undefined ? (req.body.saved ? 1 : 0) : row.saved;
  await db.run('UPDATE members SET pinned = ?, muted = ?, cleared_at = ?, saved = ? WHERE chat_id = ? AND user_id = ?', [pinned, muted, cleared, saved, req.params.id, req.user.id]);
  const chat = await db.get('SELECT * FROM chats WHERE id = ?', [req.params.id]);
  const out = await chatOut(chat, req.user);
  toUser(req.user.id, 'chat:update', out);
  res.json(out);
}));

api.get('/chats/:id/messages', wrap(async (req, res) => {
  const row = await db.get('SELECT * FROM members WHERE chat_id = ? AND user_id = ?', [req.params.id, req.user.id]);
  if (!row) return res.status(403).json({ error: 'Sem acesso.' });
  const before = Number(req.query.before) || 9e15;
  const until = row.left_at || 9e15;
  const limit = Math.min(Number(req.query.limit) || 60, 200);
  const rows = await db.all(
    `SELECT * FROM messages WHERE chat_id = ? AND created_at < ? AND created_at <= ? AND created_at > ?
     ORDER BY created_at DESC LIMIT ?`, [req.params.id, before, until, row.cleared_at, limit]);
  const out = [];
  for (const r of rows.reverse()) out.push(await messageOut(r));
  res.json(out);
}));

api.get('/chats/:id/media', wrap(async (req, res) => {
  const row = await db.get('SELECT * FROM members WHERE chat_id = ? AND user_id = ?', [req.params.id, req.user.id]);
  if (!row) return res.status(403).json({ error: 'Sem acesso.' });
  const rows = await db.all(`SELECT * FROM messages WHERE chat_id = ? AND deleted = 0 AND type IN ('image','video','file','audio')
    AND created_at > ? ORDER BY created_at DESC LIMIT 100`, [req.params.id, row.cleared_at]);
  const out = [];
  for (const r of rows) out.push(await messageOut(r));
  res.json(out);
}));

// ---------- Minhas figurinhas ----------
api.get('/stickers', wrap(async (req, res) => {
  const rows = await db.all('SELECT media_id FROM user_stickers WHERE user_id = ? ORDER BY created_at DESC LIMIT 200', [req.user.id]);
  res.json(rows.map(r => r.media_id));
}));
api.post('/stickers', wrap(async (req, res) => {
  const m = await db.get('SELECT id, mime FROM media WHERE id = ?', [String(req.body.mediaId || '')]);
  if (!m || !/^image\//.test(m.mime)) return res.status(400).json({ error: 'Figurinha inválida.' });
  await db.run('INSERT INTO user_stickers (user_id, media_id, created_at) VALUES (?,?,?) ON CONFLICT (user_id, media_id) DO NOTHING', [req.user.id, m.id, now()]);
  res.json({ ok: true });
}));
api.delete('/stickers/:id', wrap(async (req, res) => {
  await db.run('DELETE FROM user_stickers WHERE user_id = ? AND media_id = ?', [req.user.id, req.params.id]);
  res.json({ ok: true });
}));

// ---------- Conexões (radar de rodinhas por intenção) ----------
async function radarRoomOut(c, viewer, lat, lng) {
  const creator = await db.get('SELECT * FROM users WHERE id = ?', [c.created_by]);
  const cnt = await db.get('SELECT COUNT(*) AS n FROM members WHERE chat_id = ? AND left_at = 0', [c.id]);
  const n = Number(cnt.n);
  const joined = await db.get('SELECT left_at FROM members WHERE chat_id = ? AND user_id = ?', [c.id, viewer.id]);
  const dist = lat != null && lng != null && c.lat != null && c.lng != null ? distanceKm(lat, lng, c.lat, c.lng) : null;
  return {
    id: c.id, name: c.intent || c.name, count: n, mine: c.created_by === viewer.id, joined: !!joined && !joined.left_at,
    host: `${creator.name.split(' ')[0]}${n > 1 ? ` & ${n - 1} ${n - 1 === 1 ? 'pessoa' : 'pessoas'}` : ''}`,
    creator: publicUser(creator), distanceKm: dist == null ? null : Math.round(dist * 10) / 10, expiresAt: c.expires_at,
  };
}
api.get('/radar', wrap(async (req, res) => {
  const lat = req.query.lat !== undefined ? Number(req.query.lat) : null;
  const lng = req.query.lng !== undefined ? Number(req.query.lng) : null;
  const rows = await db.all(
    `SELECT c.* FROM chats c JOIN users u ON u.id = c.created_by
     WHERE c.type = 'room' AND c.expires_at > ? AND (u.radar_visible = 1 OR c.created_by = ?)
     ORDER BY c.created_at DESC LIMIT 60`, [now(), req.user.id]);
  const out = [];
  for (const c of rows) {
    const r = await radarRoomOut(c, req.user, Number.isFinite(lat) ? lat : null, Number.isFinite(lng) ? lng : null);
    if (r.distanceKm != null && r.distanceKm > 50 && !r.mine && !r.joined) continue;
    out.push(r);
  }
  out.sort((a, b) => (b.mine - a.mine) || ((a.distanceKm ?? 9999) - (b.distanceKm ?? 9999)));
  res.json(out.slice(0, 24));
}));
api.post('/radar', wrap(async (req, res) => {
  const intent = clean(req.body.intent, 40);
  if (!intent) return res.status(400).json({ error: 'Escolha uma intenção.' });
  const lat = Number.isFinite(Number(req.body.lat)) && req.body.lat !== null ? Number(req.body.lat) : null;
  const lng = Number.isFinite(Number(req.body.lng)) && req.body.lng !== null ? Number(req.body.lng) : null;
  let room = await db.get("SELECT * FROM chats WHERE type = 'room' AND created_by = ? AND expires_at > ?", [req.user.id, now()]);
  if (room) {
    await db.run('UPDATE chats SET intent = ?, name = ?, lat = ?, lng = ?, expires_at = ? WHERE id = ?', [intent, intent, lat, lng, now() + RADAR_TTL, room.id]);
    if (room.intent !== intent) await insertMessage({ chatId: room.id, senderId: null, type: 'system', body: `${req.user.name} mudou a intenção para "${intent}"` });
  } else {
    const id = uid(9);
    await db.run('INSERT INTO chats (id, type, name, intent, lat, lng, expires_at, created_by, created_at) VALUES (?,?,?,?,?,?,?,?,?)',
      [id, 'room', intent, intent, lat, lng, now() + RADAR_TTL, req.user.id, now()]);
    await db.run('INSERT INTO members (chat_id, user_id, role, joined_at, saved) VALUES (?,?,?,?,1)', [id, req.user.id, 'admin', now()]);
    await insertMessage({ chatId: id, senderId: null, type: 'system', body: `${req.user.name} abriu a rodinha "${intent}" no radar` });
    room = { id };
  }
  await broadcastChat(room.id);
  io.emit('radar:changed');
  const c = await db.get('SELECT * FROM chats WHERE id = ?', [room.id]);
  res.json(await radarRoomOut(c, req.user, lat, lng));
}));
api.delete('/radar', wrap(async (req, res) => {
  await db.run("UPDATE chats SET expires_at = ? WHERE type = 'room' AND created_by = ? AND expires_at > ?", [now(), req.user.id, now()]);
  io.emit('radar:changed');
  res.json({ ok: true });
}));
api.post('/radar/:id/join', wrap(async (req, res) => {
  const c = await db.get("SELECT * FROM chats WHERE id = ? AND type = 'room'", [req.params.id]);
  if (!c || c.expires_at <= now()) return res.status(404).json({ error: 'Essa rodinha já encerrou.' });
  const m = await db.get('SELECT * FROM members WHERE chat_id = ? AND user_id = ?', [c.id, req.user.id]);
  if (!m || m.left_at) {
    await db.run(`INSERT INTO members (chat_id, user_id, joined_at) VALUES (?,?,?)
      ON CONFLICT (chat_id, user_id) DO UPDATE SET left_at = 0, joined_at = excluded.joined_at`, [c.id, req.user.id, now()]);
    await insertMessage({ chatId: c.id, senderId: null, type: 'system', body: `${req.user.name} entrou na rodinha` });
    await broadcastChat(c.id);
    io.emit('radar:changed');
  }
  res.json(await chatOut(c, req.user));
}));

api.post('/media', express.raw({ type: () => true, limit: MAX_MEDIA }), wrap(async (req, res) => {
  if (!Buffer.isBuffer(req.body) || !req.body.length) return res.status(400).json({ error: 'Arquivo vazio.' });
  const id = uid(18);
  const mime = clean(req.headers['content-type'] || 'application/octet-stream', 100);
  const name = clean(decodeURIComponent(req.headers['x-filename'] || 'arquivo'), 120);
  await db.run('INSERT INTO media (id, owner_id, mime, name, size, data, created_at) VALUES (?,?,?,?,?,?,?)',
    [id, req.user.id, mime, name, req.body.length, req.body, now()]);
  res.json({ id, mime, name, size: req.body.length });
}));

api.get('/calls', wrap(async (req, res) => {
  const me = req.user.id;
  const rows = await db.all(
    `SELECT * FROM calls WHERE caller_id = ? OR callee_id = ? OR id IN (SELECT call_id FROM call_members WHERE user_id = ?)
     ORDER BY started_at DESC LIMIT 100`, [me, me, me]);
  const out = [];
  for (const c of rows) {
    const mems = await db.all('SELECT user_id, status FROM call_members WHERE call_id = ?', [c.id]);
    const chat = await db.get('SELECT * FROM chats WHERE id = ?', [c.chat_id]);
    const outgoing = c.caller_id === me;
    const mine = mems.find(m => m.user_id === me);
    const status = outgoing ? c.status : (mine?.status || c.status);
    const group = mems.length > 1 || (chat && chat.type !== 'dm');
    let other;
    if (!group) other = publicUser(await db.get('SELECT * FROM users WHERE id = ?', [outgoing ? (mems[0]?.user_id || c.callee_id) : c.caller_id]));
    else other = { id: c.chat_id, name: chat?.type !== 'dm' ? chat?.name : `Chamada em grupo (${mems.length + 1})`, avatar: chat?.type !== 'dm' ? chat?.avatar : null };
    out.push({ id: c.id, chatId: c.chat_id, kind: c.kind, status, outgoing, group, startedAt: c.started_at, answeredAt: c.answered_at, endedAt: c.ended_at, other });
  }
  res.json(out);
}));

api.get('/ice', (req, res) => {
  const servers = [{ urls: ['stun:stun.l.google.com:19302', 'stun:stun1.l.google.com:19302'] }];
  if (process.env.TURN_URLS) servers.push({
    urls: process.env.TURN_URLS.split(',').map(s => s.trim()),
    username: process.env.TURN_USERNAME, credential: process.env.TURN_CREDENTIAL,
  });
  res.json(servers);
});

api.get('/push/key', (req, res) => res.json({ key: vapidPublic }));
api.post('/push/subscribe', wrap(async (req, res) => {
  const sub = req.body;
  if (!sub || !sub.endpoint || !/^https:\/\//.test(sub.endpoint)) return res.status(400).json({ error: 'Assinatura inválida.' });
  await db.run(`INSERT INTO push_subs (endpoint, user_id, sub) VALUES (?,?,?)
    ON CONFLICT (endpoint) DO UPDATE SET user_id = excluded.user_id, sub = excluded.sub`, [sub.endpoint, req.user.id, JSON.stringify(sub)]);
  res.json({ ok: true });
}));

app.use('/api', api);

// Mídia: IDs aleatórios e impossíveis de adivinhar (144 bits)
app.get('/media/:id', wrap(async (req, res) => {
  const m = await db.get('SELECT mime, name, size, data FROM media WHERE id = ?', [req.params.id]);
  if (!m) return res.status(404).end();
  const safeInline = /^(image\/(png|jpeg|gif|webp|avif)|video\/|audio\/)/.test(m.mime);
  res.setHeader('Content-Type', safeInline ? m.mime : 'application/octet-stream');
  res.setHeader('Cache-Control', 'private, max-age=31536000, immutable');
  res.setHeader('Content-Security-Policy', "default-src 'none'; sandbox");
  res.setHeader('Content-Disposition', `${safeInline ? 'inline' : 'attachment'}; filename*=UTF-8''${encodeURIComponent(m.name)}`);
  const data = Buffer.from(m.data);
  const range = req.headers.range && /bytes=(\d*)-(\d*)/.exec(req.headers.range);
  res.setHeader('Accept-Ranges', 'bytes');
  if (range) {
    const start = range[1] ? Number(range[1]) : 0;
    const end = range[2] ? Math.min(Number(range[2]), data.length - 1) : data.length - 1;
    if (start >= data.length || start > end) return res.status(416).end();
    res.status(206).setHeader('Content-Range', `bytes ${start}-${end}/${data.length}`);
    return res.end(data.subarray(start, end + 1));
  }
  res.end(data);
}));

app.use(express.static(path.join(__dirname, 'public'), {
  setHeaders(res, p) {
    if (p.endsWith('sw.js') || p.endsWith('.html')) res.setHeader('Cache-Control', 'no-cache');
  },
}));
app.get('/healthz', (req, res) => res.send('ok'));
app.use((err, req, res, next) => {
  if (err.type === 'entity.too.large') return res.status(413).json({ error: 'Arquivo muito grande (máx. 16 MB).' });
  console.error(err);
  res.status(500).json({ error: 'Erro interno. Tente novamente.' });
});

// ---------- tempo real ----------
const nudgeAt = new Map(); // usuário:conversa -> última vez que chamou atenção
const MAX_CALL = 8; // pessoas por chamada (malha ponto a ponto)
// call = { id, chatId, kind, caller, title, startedAt, answeredAt, done, members: Map(userId -> {state, socket, joinedAt, timer}) }
const calls = new Map();
const userCall = new Map(); // userId -> callId

async function sendReceipt(chatId, userId, read, deliv) {
  const rows = await db.all('SELECT m.user_id, u.read_receipts FROM members m JOIN users u ON u.id = m.user_id WHERE m.chat_id = ? AND m.left_at = 0', [chatId]);
  const senderShares = rows.find(r => r.user_id === userId)?.read_receipts !== 0;
  for (const r of rows) {
    const show = r.user_id === userId || (senderShares && r.read_receipts !== 0);
    toUser(r.user_id, 'receipt', { chatId, userId, lastRead: show ? read : 0, lastDelivered: deliv });
  }
}

io.use(async (socket, next) => {
  try {
    const u = await userFromToken(socket.handshake.auth?.token);
    if (!u) return next(new Error('unauthorized'));
    socket.user = u; next();
  } catch (e) { next(e); }
});

const joinedOf = call => [...call.members].filter(([, m]) => m.state === 'joined');
const ringingOf = call => [...call.members].filter(([, m]) => m.state === 'ringing');
async function callSnapshot(call) {
  const list = [];
  for (const [uid, m] of call.members) {
    if (!['joined', 'ringing'].includes(m.state)) continue;
    list.push({ user: publicUser(await db.get('SELECT * FROM users WHERE id = ?', [uid])), state: m.state });
  }
  return list;
}
function toJoined(call, ev, data, exceptUid) {
  for (const [uid, m] of joinedOf(call)) if (uid !== exceptUid && m.socket) io.to(m.socket).emit(ev, data);
}
async function peerUpdate(call, uid, state) {
  const user = publicUser(await db.get('SELECT * FROM users WHERE id = ?', [uid]));
  toJoined(call, 'call:peer-update', { callId: call.id, user, state });
}
async function ringUser(call, uid, inviter) {
  const cur = call.members.get(uid);
  if (cur && ['joined', 'ringing'].includes(cur.state)) return;
  const u = await db.get('SELECT * FROM users WHERE id = ?', [uid]);
  if (!u) return;
  await db.run(`INSERT INTO call_members (call_id, user_id, status) VALUES (?,?,?) ON CONFLICT (call_id, user_id) DO UPDATE SET status = excluded.status`, [call.id, uid, 'ringing']);
  if (userCall.has(uid) && userCall.get(uid) !== call.id) {
    call.members.set(uid, { state: 'busy' });
    await db.run('UPDATE call_members SET status = ? WHERE call_id = ? AND user_id = ?', ['busy', call.id, uid]);
    await peerUpdate(call, uid, 'busy');
    return;
  }
  const m = { state: 'ringing' };
  m.timer = setTimeout(async () => {
    if (m.state !== 'ringing' || call.done) return;
    m.state = 'missed';
    if (userCall.get(uid) === call.id) userCall.delete(uid);
    toUser(uid, 'call:ended', { callId: call.id, status: 'missed' });
    await peerUpdate(call, uid, 'missed');
    await checkEnd(call);
  }, RING_TIMEOUT);
  call.members.set(uid, m);
  userCall.set(uid, call.id);
  const members = await callSnapshot(call);
  toUser(uid, 'call:incoming', { callId: call.id, chatId: call.chatId, kind: call.kind, from: publicUser(inviter), title: call.title, members });
  pushTo(uid, { kind: 'call', chatId: call.chatId, callId: call.id, title: call.kind === 'video' ? 'Chamada de vídeo' : 'Chamada de voz', body: `${inviter.name} está te ligando${members.length > 2 ? ' (chamada em grupo)' : ''}…` }, { ttl: 45 }).catch(() => {});
  await peerUpdate(call, uid, 'ringing');
}
async function checkEnd(call) {
  if (call.done) return;
  const joined = joinedOf(call).length, ringing = ringingOf(call).length;
  if (joined === 0 || (joined === 1 && ringing === 0)) await finishCall(call);
}
async function finishCall(call) {
  if (!call || call.done) return;
  call.done = true;
  calls.delete(call.id);
  const ended = now();
  const states = [...call.members.entries()];
  const anyDeclined = states.some(([, m]) => m.state === 'declined');
  const callerLeftEarly = !call.answeredAt && call.members.get(call.caller)?.state === 'left';
  const status = call.answeredAt ? 'completed' : anyDeclined && states.length === 2 ? 'declined' : callerLeftEarly ? 'cancelled' : states.some(([, m]) => m.state === 'busy') && states.length === 2 ? 'busy' : 'missed';
  for (const [uid, m] of states) {
    clearTimeout(m.timer);
    if (userCall.get(uid) === call.id) userCall.delete(uid);
    const final = m.joinedAt ? 'completed' : m.state === 'ringing' ? (callerLeftEarly ? 'cancelled' : 'missed') : m.state;
    if (uid !== call.caller) await db.run('UPDATE call_members SET status = ?, joined_at = ? WHERE call_id = ? AND user_id = ?', [final, m.joinedAt || null, call.id, uid]);
    if (m.state === 'joined' || m.state === 'ringing') toUser(uid, 'call:ended', { callId: call.id, status });
    if (uid !== call.caller && !m.joinedAt && ['missed', 'cancelled'].includes(final)) {
      const caller = await db.get('SELECT name FROM users WHERE id = ?', [call.caller]);
      pushTo(uid, { kind: 'missed', chatId: call.chatId, title: 'Chamada perdida', body: `${caller.name} tentou te ligar` }).catch(() => {});
    }
  }
  await db.run('UPDATE calls SET status = ?, answered_at = ?, ended_at = ? WHERE id = ?', [status, call.answeredAt || null, ended, call.id]);
  const duration = call.answeredAt ? Math.round((ended - call.answeredAt) / 1000) : 0;
  const people = states.filter(([, m]) => m.joinedAt).length;
  await insertMessage({ chatId: call.chatId, senderId: call.caller, type: 'call', body: JSON.stringify({ kind: call.kind, status, people }), duration });
}

io.on('connection', async socket => {
  const me = socket.user;
  socket.join('u:' + me.id);
  const wasOnline = online.has(me.id);
  if (!online.has(me.id)) online.set(me.id, new Set());
  online.get(me.id).add(socket.id);
  if (!wasOnline) for (const c of await contactIds(me.id)) toUser(c, 'presence', { userId: me.id, online: true });

  // se há chamada tocando para este usuário, reenvia
  const pending = userCall.get(me.id);
  if (pending) {
    const call = calls.get(pending);
    if (call && call.members.get(me.id)?.state === 'ringing') {
      const caller = await db.get('SELECT * FROM users WHERE id = ?', [call.caller]);
      socket.emit('call:incoming', { callId: call.id, chatId: call.chatId, kind: call.kind, from: publicUser(caller), title: call.title, members: await callSnapshot(call) });
    }
  }

  const on = (ev, fn) => socket.on(ev, async (data, ack) => {
    try { const r = await fn(data || {}); if (typeof ack === 'function') ack(r ?? { ok: true }); }
    catch (e) { console.error(ev, e); if (typeof ack === 'function') ack({ error: e.message || 'Erro' }); }
  });

  on('msg:send', async d => {
    const chatId = String(d.chatId || '');
    if (!(await membership(chatId, me.id))) return { error: 'Você não participa desta conversa.' };
    const type = ['text', 'image', 'video', 'audio', 'file', 'sticker', 'nudge'].includes(d.type) ? d.type : 'text';
    let body = clean(d.body, 8000);
    if (type === 'text' && !body) return { error: 'Mensagem vazia.' };
    let media = null;
    if (type === 'nudge') {
      // "chamar atenção": no máximo 1 a cada 10 s por conversa
      const key = me.id + ':' + chatId, last = nudgeAt.get(key) || 0;
      if (now() - last < 10000) return { error: 'Espere alguns segundos para chamar atenção de novo.' };
      nudgeAt.set(key, now()); body = null;
    } else if (type === 'sticker') {
      if (d.mediaId) {
        media = await db.get('SELECT id, mime, name, size, owner_id FROM media WHERE id = ?', [String(d.mediaId)]);
        if (!media || !/^image\//.test(media.mime)) return { error: 'Figurinha não encontrada.' };
        body = null;
      } else if (!/^noto:[0-9a-f_]{2,40}$/.test(body)) return { error: 'Figurinha inválida.' };
    } else if (type !== 'text') {
      media = await db.get('SELECT id, mime, name, size, owner_id FROM media WHERE id = ?', [String(d.mediaId || '')]);
      if (!media || media.owner_id !== me.id) return { error: 'Arquivo não encontrado.' };
    }
    let replyTo = null;
    if (d.replyTo) {
      const r = await db.get('SELECT id FROM messages WHERE id = ? AND chat_id = ?', [String(d.replyTo), chatId]);
      replyTo = r?.id || null;
    }
    const msg = await insertMessage({
      chatId, senderId: me.id, type, body: body || null, mediaId: media?.id, mediaName: media?.name,
      mediaSize: media?.size, mediaMime: media?.mime, duration: Number(d.duration) || null, replyTo,
    });
    return { message: msg };
  });

  on('msg:edit', async d => {
    const m = await db.get('SELECT * FROM messages WHERE id = ?', [String(d.id || '')]);
    if (!m || m.sender_id !== me.id || m.type !== 'text' || m.deleted) return { error: 'Não é possível editar.' };
    if (now() - m.created_at > 15 * 60 * 1000) return { error: 'Só é possível editar até 15 minutos após o envio.' };
    const body = clean(d.body, 8000);
    if (!body) return { error: 'Mensagem vazia.' };
    await db.run('UPDATE messages SET body = ?, edited_at = ? WHERE id = ?', [body, now(), m.id]);
    const out = await messageOut(await db.get('SELECT * FROM messages WHERE id = ?', [m.id]));
    for (const u of await activeMemberIds(m.chat_id)) toUser(u, 'msg:update', out);
  });

  on('msg:delete', async d => {
    const m = await db.get('SELECT * FROM messages WHERE id = ?', [String(d.id || '')]);
    if (!m || m.sender_id !== me.id) return { error: 'Não é possível apagar.' };
    await db.run('UPDATE messages SET deleted = 1, body = NULL WHERE id = ?', [m.id]);
    if (m.media_id && m.type !== 'sticker') await db.run('DELETE FROM media WHERE id = ?', [m.media_id]);
    const out = await messageOut(await db.get('SELECT * FROM messages WHERE id = ?', [m.id]));
    for (const u of await activeMemberIds(m.chat_id)) toUser(u, 'msg:update', out);
  });

  on('msg:react', async d => {
    const m = await db.get('SELECT * FROM messages WHERE id = ?', [String(d.id || '')]);
    if (!m || !(await membership(m.chat_id, me.id))) return { error: 'Sem acesso.' };
    const emoji = clean(d.emoji, 16);
    const cur = await db.get('SELECT emoji FROM reactions WHERE message_id = ? AND user_id = ?', [m.id, me.id]);
    if (!emoji || cur?.emoji === emoji) await db.run('DELETE FROM reactions WHERE message_id = ? AND user_id = ?', [m.id, me.id]);
    else await db.run(`INSERT INTO reactions (message_id, user_id, emoji) VALUES (?,?,?)
      ON CONFLICT (message_id, user_id) DO UPDATE SET emoji = excluded.emoji`, [m.id, me.id, emoji]);
    const out = await messageOut(m);
    for (const u of await activeMemberIds(m.chat_id)) toUser(u, 'msg:update', out);
  });

  on('typing', async d => {
    const chatId = String(d.chatId || '');
    if (!(await membership(chatId, me.id))) return;
    for (const u of await activeMemberIds(chatId)) if (u !== me.id)
      toUser(u, 'typing', { chatId, userId: me.id, on: !!d.on, kind: d.kind === 'audio' ? 'audio' : 'text' });
  });

  on('receipt', async d => {
    const chatId = String(d.chatId || '');
    const row = await membership(chatId, me.id);
    if (!row) return;
    const t = Math.min(Number(d.at) || now(), now());
    const read = d.kind === 'read' ? Math.max(row.last_read, t) : row.last_read;
    const deliv = Math.max(row.last_delivered, t);
    if (read === row.last_read && deliv === row.last_delivered) return;
    await db.run('UPDATE members SET last_read = ?, last_delivered = ? WHERE chat_id = ? AND user_id = ?', [read, deliv, chatId, me.id]);
    await sendReceipt(chatId, me.id, read, deliv);
  });

  on('delivered:all', async () => {
    // marca como entregue tudo o que chegou enquanto o usuário estava offline
    const rows = await db.all('SELECT chat_id, last_read, last_delivered FROM members WHERE user_id = ? AND left_at = 0', [me.id]);
    const t = now();
    for (const r of rows) {
      const latest = await db.get('SELECT MAX(created_at) AS t FROM messages WHERE chat_id = ?', [r.chat_id]);
      if (!latest?.t || latest.t <= r.last_delivered) continue;
      await db.run('UPDATE members SET last_delivered = ? WHERE chat_id = ? AND user_id = ?', [t, r.chat_id, me.id]);
      await sendReceipt(r.chat_id, me.id, r.last_read, t);
    }
  });

  // ----- chamadas (1 a 1 ou em grupo, até 8 pessoas) -----
  const getCall = d => calls.get(String(d.callId || ''));
  on('call:invite', async d => {
    const chatId = String(d.chatId || '');
    const chat = await db.get('SELECT * FROM chats WHERE id = ?', [chatId]);
    if (!chat || !(await membership(chatId, me.id))) return { error: 'Conversa não encontrada.' };
    if (userCall.has(me.id)) return { error: 'Você já está em uma chamada.' };
    const invitees = (await activeMemberIds(chatId)).filter(x => x !== me.id).slice(0, MAX_CALL - 1);
    if (!invitees.length) return { error: 'Não há ninguém para chamar nesta conversa.' };
    const kind = d.kind === 'video' ? 'video' : 'audio';
    const id = uid(10);
    const call = { id, chatId, kind, caller: me.id, title: chat.type === 'dm' ? null : chat.name, startedAt: now(), members: new Map() };
    call.members.set(me.id, { state: 'joined', socket: socket.id, joinedAt: now() });
    calls.set(id, call);
    userCall.set(me.id, id);
    await db.run('INSERT INTO calls (id, chat_id, caller_id, callee_id, kind, status, started_at) VALUES (?,?,?,?,?,?,?)', [id, chatId, me.id, invitees[0], kind, 'ringing', now()]);
    for (const u of invitees) await ringUser(call, u, me);
    const ringing = ringingOf(call).length;
    if (!ringing) setTimeout(() => checkEnd(call), 1500);
    return { callId: id, busy: !ringing, members: await callSnapshot(call), online: invitees.some(u => online.has(u)) };
  });

  on('call:add', async d => {
    const call = getCall(d);
    if (!call || call.members.get(me.id)?.state !== 'joined') return { error: 'Você não está nesta chamada.' };
    const ids = [...new Set((d.userIds || []).map(String))].filter(x => x !== me.id);
    const active = [...call.members.values()].filter(m => ['joined', 'ringing'].includes(m.state)).length;
    if (active + ids.length > MAX_CALL) return { error: `Uma chamada pode ter até ${MAX_CALL} pessoas.` };
    for (const u of ids) await ringUser(call, u, me);
    return { ok: true };
  });

  on('call:ringing', async d => {
    const call = getCall(d);
    if (call && call.members.get(me.id)?.state === 'ringing') toJoined(call, 'call:ringing', { callId: call.id, userId: me.id });
  });

  on('call:accept', async d => {
    const call = getCall(d);
    const m = call?.members.get(me.id);
    if (!call || !m || m.state !== 'ringing') return { error: 'A chamada já terminou.' };
    clearTimeout(m.timer);
    m.state = 'joined'; m.socket = socket.id; m.joinedAt = now();
    if (!call.answeredAt) { call.answeredAt = now(); await db.run("UPDATE calls SET status = 'active', answered_at = ? WHERE id = ?", [call.answeredAt, call.id]); }
    socket.to('u:' + me.id).emit('call:ended', { callId: call.id, status: 'answered_elsewhere' });
    toJoined(call, 'call:peer-joined', { callId: call.id, user: publicUser(me) }, me.id);
    const peers = [];
    for (const [uid] of joinedOf(call)) if (uid !== me.id) peers.push(publicUser(await db.get('SELECT * FROM users WHERE id = ?', [uid])));
    return { ok: true, peers, members: await callSnapshot(call) };
  });

  on('call:reject', async d => {
    const call = getCall(d);
    const m = call?.members.get(me.id);
    if (!m || m.state !== 'ringing') return;
    clearTimeout(m.timer); m.state = 'declined';
    if (userCall.get(me.id) === call.id) userCall.delete(me.id);
    socket.to('u:' + me.id).emit('call:ended', { callId: call.id, status: 'declined' });
    await peerUpdate(call, me.id, 'declined');
    await checkEnd(call);
  });

  on('call:end', async d => {
    const call = getCall(d);
    const m = call?.members.get(me.id);
    if (!m || !['joined', 'ringing'].includes(m.state)) return;
    clearTimeout(m.timer);
    m.state = m.state === 'ringing' ? 'declined' : 'left';
    if (userCall.get(me.id) === call.id) userCall.delete(me.id);
    toJoined(call, 'call:peer-left', { callId: call.id, userId: me.id });
    await checkEnd(call);
  });

  on('call:resume', async d => {
    // o aparelho reconectou durante a chamada: atualiza o canal de sinalização
    const call = getCall(d);
    const m = call?.members.get(me.id);
    if (m && m.state === 'joined') m.socket = socket.id;
    return { ok: !!(m && m.state === 'joined') };
  });

  on('call:signal', async d => {
    const call = getCall(d);
    if (!call || call.members.get(me.id)?.state !== 'joined') return;
    const target = call.members.get(String(d.to || ''));
    if (target?.state === 'joined' && target.socket) io.to(target.socket).emit('call:signal', { callId: call.id, from: me.id, data: d.data });
  });

  on('call:state', async d => {
    const call = getCall(d);
    if (!call || call.members.get(me.id)?.state !== 'joined') return;
    toJoined(call, 'call:state', { callId: call.id, from: me.id, muted: !!d.muted, camera: !!d.camera }, me.id);
  });

  socket.on('disconnect', async () => {
    const set = online.get(me.id);
    if (set) { set.delete(socket.id); if (!set.size) online.delete(me.id); }
    // se o aparelho que estava na chamada caiu e não voltou em 15 s, sai da chamada
    const cid = userCall.get(me.id);
    const call = cid && calls.get(cid);
    const cm = call?.members.get(me.id);
    if (cm && ((cm.state === 'joined' && cm.socket === socket.id) || (cm.state === 'ringing' && !online.has(me.id)))) {
      setTimeout(async () => {
        if (call.done) return;
        if (cm.state === 'joined' && cm.socket === socket.id) { cm.state = 'left'; if (userCall.get(me.id) === call.id) userCall.delete(me.id); toJoined(call, 'call:peer-left', { callId: call.id, userId: me.id }); await checkEnd(call); }
      }, 15000);
    }
    if (!online.has(me.id)) {
      const t = now();
      await db.run('UPDATE users SET last_seen = ? WHERE id = ?', [t, me.id]).catch(() => {});
      for (const c of await contactIds(me.id).catch(() => [])) toUser(c, 'presence', { userId: me.id, online: false, lastSeen: t });
    }
  });
});

(async () => {
  db = await open();
  await setupPush();
  server.listen(PORT, () => console.log(`Hello rodando em http://localhost:${PORT} (banco: ${db.kind})`));
})();
