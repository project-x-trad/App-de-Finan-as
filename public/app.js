/* Hello — cliente web/PWA */
(() => {
'use strict';

// ---------------- utilidades ----------------
const $ = s => document.querySelector(s);
const $$ = s => [...document.querySelectorAll(s)];
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const store = {
  get(k) { try { return localStorage.getItem(k); } catch { return null; } },
  set(k, v) { try { v == null ? localStorage.removeItem(k) : localStorage.setItem(k, v); } catch {} },
};
const COLORS = ['#FF6B6B', '#F59E0B', '#10B981', '#3B82F6', '#8B5CF6', '#EC4899', '#14B8A6', '#F97316', '#6366F1', '#84CC16'];
const colorFor = id => { let h = 0; for (const c of String(id)) h = (h * 31 + c.charCodeAt(0)) >>> 0; return COLORS[h % COLORS.length]; };
const initials = n => String(n || '?').trim().split(/\s+/).slice(0, 2).map(w => w[0]).join('').toUpperCase() || '?';
const mediaUrl = id => '/media/' + encodeURIComponent(id);
const pad = n => String(n).padStart(2, '0');
const fmtTime = t => { const d = new Date(t); return pad(d.getHours()) + ':' + pad(d.getMinutes()); };
const fmtDur = s => { s = Math.max(0, Math.round(s || 0)); const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60); return (h ? h + ':' + pad(m) : m) + ':' + pad(s % 60); };
const fmtSize = b => b > 1048576 ? (b / 1048576).toFixed(1) + ' MB' : Math.max(1, Math.round(b / 1024)) + ' KB';
const sameDay = (a, b) => new Date(a).toDateString() === new Date(b).toDateString();
const WEEK = ['domingo', 'segunda-feira', 'terça-feira', 'quarta-feira', 'quinta-feira', 'sexta-feira', 'sábado'];
function fmtDay(t) {
  const d = new Date(t), today = new Date();
  if (sameDay(t, today)) return 'Hoje';
  if (sameDay(t, Date.now() - 864e5)) return 'Ontem';
  if (Date.now() - t < 6 * 864e5) return WEEK[d.getDay()][0].toUpperCase() + WEEK[d.getDay()].slice(1);
  return d.toLocaleDateString('pt-BR', { day: '2-digit', month: 'long', year: d.getFullYear() === today.getFullYear() ? undefined : 'numeric' });
}
function fmtListTime(t) {
  if (!t) return '';
  if (sameDay(t, Date.now())) return fmtTime(t);
  if (sameDay(t, Date.now() - 864e5)) return 'Ontem';
  if (Date.now() - t < 6 * 864e5) return WEEK[new Date(t).getDay()].split('-')[0];
  return new Date(t).toLocaleDateString('pt-BR', { day: '2-digit', month: '2-digit', year: '2-digit' });
}
function fmtLastSeen(t) {
  if (!t) return 'offline';
  if (sameDay(t, Date.now())) return 'visto por último hoje às ' + fmtTime(t);
  if (sameDay(t, Date.now() - 864e5)) return 'visto por último ontem às ' + fmtTime(t);
  return 'visto por último em ' + new Date(t).toLocaleDateString('pt-BR') + ' às ' + fmtTime(t);
}
function linkify(text) {
  return esc(text).replace(/\bhttps?:\/\/[^\s<]+[^\s<.,;:!?)"'\]]/g, u => `<a href="${u}" target="_blank" rel="noopener noreferrer">${u}</a>`);
}
const isOnlyEmoji = s => s && s.length <= 12 && /^(\p{Extended_Pictographic}|\p{Emoji_Component}|‍|️|\s)+$/u.test(s) && !/^[\d#*\s]+$/.test(s);

const ICON = {
  check: '<svg viewBox="0 0 24 24"><path d="M9 16.2 4.8 12l-1.4 1.4L9 19 21 7l-1.4-1.4z"/></svg>',
  dcheck: '<svg viewBox="0 0 24 24"><path d="M18 7l-1.4-1.4-6.3 6.3 1.4 1.4L18 7Zm4.2-1.4L11.7 16.2 7.5 12l-1.4 1.4 5.6 5.6 12-12-1.5-1.4ZM.4 13.4 6 19l1.4-1.4L1.8 12 .4 13.4Z"/></svg>',
  clock: '<svg class="clock" viewBox="0 0 24 24"><path d="M12 2a10 10 0 1 0 0 20 10 10 0 0 0 0-20Zm1 10.4V6h-2v7.4l5 3 1-1.7-4-2.3Z"/></svg>',
  pin: '<svg viewBox="0 0 24 24"><path d="M16 3v2h-1v6l2 3v2h-4v5l-1 1-1-1v-5H7v-2l2-3V5H8V3h8Z"/></svg>',
  mute: '<svg viewBox="0 0 24 24"><path d="M16.5 12A4.5 4.5 0 0 0 14 8v2.2l2.4 2.4.1-.6ZM19 12c0 .9-.2 1.8-.5 2.6l1.5 1.5A8.8 8.8 0 0 0 21 12a9 9 0 0 0-7-8.8v2.1A7 7 0 0 1 19 12ZM4.3 3 3 4.3 7.7 9H3v6h4l5 5v-6.7l4.3 4.3a7 7 0 0 1-2.3 1.3v2a9 9 0 0 0 3.7-1.8l2 2 1.3-1.3L4.3 3ZM12 4 9.9 6.1 12 8.2V4Z"/></svg>',
  phone: '<svg viewBox="0 0 24 24"><path d="M6.6 10.8a15.1 15.1 0 0 0 6.6 6.6l2.2-2.2a1 1 0 0 1 1-.25 11.4 11.4 0 0 0 3.6.57 1 1 0 0 1 1 1V20a1 1 0 0 1-1 1A17 17 0 0 1 3 4a1 1 0 0 1 1-1h3.5a1 1 0 0 1 1 1c0 1.25.2 2.45.57 3.57a1 1 0 0 1-.25 1L6.6 10.8Z"/></svg>',
  video: '<svg viewBox="0 0 24 24"><path d="M17 10.5V7a1 1 0 0 0-1-1H4a1 1 0 0 0-1 1v10a1 1 0 0 0 1 1h12a1 1 0 0 0 1-1v-3.5l4 4v-11l-4 4Z"/></svg>',
  play: '<svg viewBox="0 0 24 24"><path d="M8 5v14l11-7z"/></svg>',
  pause: '<svg viewBox="0 0 24 24"><path d="M6 19h4V5H6v14Zm8-14v14h4V5h-4Z"/></svg>',
  inArrow: '<svg viewBox="0 0 24 24" style="width:16px;height:16px"><path d="M20 5.4 18.6 4 7 15.6V9H5v10h10v-2H8.4z"/></svg>',
  outArrow: '<svg viewBox="0 0 24 24" style="width:16px;height:16px"><path d="M9 5v2h6.6L4 18.6 5.4 20 17 8.4V15h2V5z"/></svg>',
  mic: '<svg viewBox="0 0 24 24"><path d="M12 15a3 3 0 0 0 3-3V6a3 3 0 1 0-6 0v6a3 3 0 0 0 3 3Zm5-3a5 5 0 0 1-10 0H5a7 7 0 0 0 6 6.9V21h2v-2.1a7 7 0 0 0 6-6.9h-2Z"/></svg>',
  camera: '<svg viewBox="0 0 24 24"><path d="M9 3 7.2 5H4a2 2 0 0 0-2 2v11a2 2 0 0 0 2 2h16a2 2 0 0 0 2-2V7a2 2 0 0 0-2-2h-3.2L15 3H9Zm3 4.5a5 5 0 1 1 0 10 5 5 0 0 1 0-10Z"/></svg>',
  search: '<svg viewBox="0 0 24 24"><path d="M15.5 14h-.8l-.3-.3A6.5 6.5 0 1 0 14 15.5l.3.3v.8l5 5 1.5-1.5-5-5Zm-6 0a4.5 4.5 0 1 1 0-9 4.5 4.5 0 0 1 0 9Z"/></svg>',
};

// ---------------- estado ----------------
const S = {
  token: store.get('hello.token'),
  me: null,
  chats: new Map(),
  msgs: new Map(),          // chatId -> array de mensagens
  full: new Set(),          // chats sem mais histórico antigo
  current: null,
  typing: new Map(),        // chatId -> Map(userId -> {timer, kind})
  filter: 'all',
  q: '',
  replyTo: null,
  editing: null,
  socket: null,
  pendingSeq: 0,
  installEvt: null,
  calls: [],
  missedSeen: Number(store.get('hello.missedSeen') || 0),
};

// ---------------- API ----------------
async function api(path, opts = {}) {
  const res = await fetch('/api' + path, {
    method: opts.method || (opts.body ? 'POST' : 'GET'),
    headers: { ...(opts.body ? { 'Content-Type': 'application/json' } : {}), ...(S.token ? { Authorization: 'Bearer ' + S.token } : {}) },
    body: opts.body ? JSON.stringify(opts.body) : undefined,
  });
  let data = null;
  try { data = await res.json(); } catch {}
  if (res.status === 401 && S.token && !path.startsWith('/login')) { logout(true); throw new Error('Sessão expirada.'); }
  if (!res.ok) throw new Error(data?.error || 'Falha de conexão.');
  return data;
}
function upload(blob, name, onProgress) {
  return new Promise((resolve, reject) => {
    const x = new XMLHttpRequest();
    x.open('POST', '/api/media');
    x.setRequestHeader('Authorization', 'Bearer ' + S.token);
    x.setRequestHeader('Content-Type', blob.type || 'application/octet-stream');
    x.setRequestHeader('X-Filename', encodeURIComponent(name || 'arquivo'));
    x.upload.onprogress = e => e.lengthComputable && onProgress?.(e.loaded / e.total);
    x.onload = () => { let d = {}; try { d = JSON.parse(x.responseText); } catch {} x.status < 300 ? resolve(d) : reject(new Error(d.error || 'Falha no envio.')); };
    x.onerror = () => reject(new Error('Sem conexão.'));
    x.send(blob);
  });
}
const emit = (ev, data, timeout = 20000) => new Promise((resolve, reject) => {
  if (!S.socket) return reject(new Error('Sem conexão.'));
  S.socket.timeout(timeout).emit(ev, data, (err, res) => {
    if (err) return reject(new Error('Sem resposta do servidor.'));
    if (res?.error) return reject(new Error(res.error));
    resolve(res);
  });
});

// ---------------- toast / som ----------------
let toastTimer;
function toast(msg, onClick) {
  const t = $('#toast');
  t.textContent = msg;
  t.onclick = () => { t.classList.remove('show'); onClick?.(); };
  t.classList.add('show');
  clearTimeout(toastTimer);
  toastTimer = setTimeout(() => t.classList.remove('show'), 3200);
}
let actx;
const audioCtx = () => (actx ||= new (window.AudioContext || window.webkitAudioContext)());
function beep(freqs, dur = 0.12, gap = 0.04, vol = 0.12) {
  try {
    const c = audioCtx(); let t = c.currentTime;
    for (const f of freqs) {
      const o = c.createOscillator(), g = c.createGain();
      o.frequency.value = f; o.type = 'sine';
      g.gain.setValueAtTime(0, t); g.gain.linearRampToValueAtTime(vol, t + 0.01); g.gain.exponentialRampToValueAtTime(0.001, t + dur);
      o.connect(g).connect(c.destination); o.start(t); o.stop(t + dur + 0.02); t += dur + gap;
    }
  } catch {}
}
const sounds = {
  message: () => beep([880, 1320], 0.09),
  sent: () => beep([660], 0.05, 0, 0.05),
};
let ringTimer = null;
function startRing(kind) {
  stopRing();
  const play = () => kind === 'in' ? beep([523, 659, 784, 659], 0.16, 0.02, 0.18) : beep([440, 480], 0.9, 0, 0.06);
  play(); ringTimer = setInterval(play, kind === 'in' ? 1600 : 3000);
  if (kind === 'in' && navigator.vibrate) navigator.vibrate([400, 200, 400, 200, 400]);
}
function stopRing() { clearInterval(ringTimer); ringTimer = null; try { navigator.vibrate?.(0); } catch {} }

// ---------------- tema ----------------
function applyTheme() {
  const t = store.get('hello.theme') || 'auto';
  if (t === 'auto') document.documentElement.removeAttribute('data-theme');
  else document.documentElement.setAttribute('data-theme', t);
}
applyTheme();

// ---------------- avatares ----------------
function avatarHTML(entity, size = '', withOnline = false) {
  const id = entity?.id || entity?.name || '?';
  const cls = `avatar ${size}${withOnline && entity?.online ? ' online' : ''}`;
  if (entity?.avatar) return `<span class="${cls}" style="background-image:url('${mediaUrl(entity.avatar)}')"></span>`;
  return `<span class="${cls}" style="--c:${colorFor(id)}">${esc(initials(entity?.name))}</span>`;
}
function setAvatar(el, entity, size, withOnline) {
  const tmp = document.createElement('div');
  tmp.innerHTML = avatarHTML(entity, size, withOnline);
  const n = tmp.firstChild;
  el.className = n.className; el.setAttribute('style', n.getAttribute('style') || ''); el.textContent = n.textContent;
}

// ---------------- conversas ----------------
const otherMember = chat => chat.members.find(m => m.id !== S.me.id) || chat.members[0];
function chatTitle(chat) { return chat.type === 'group' ? chat.name : (otherMember(chat)?.name || 'Contato'); }
function chatEntity(chat) {
  if (chat.type === 'group') return { id: chat.id, name: chat.name, avatar: chat.avatar };
  const o = otherMember(chat); return { id: o.id, name: o.name, avatar: o.avatar, online: o.online };
}
function memberName(chat, userId) {
  if (userId === S.me.id) return 'Você';
  return chat?.members.find(m => m.id === userId)?.name || 'Alguém';
}
function msgPreview(m, chat) {
  if (!m) return '';
  if (m.deleted) return '🚫 Mensagem apagada';
  if (m.type === 'system') return m.body;
  let p = { text: m.body, image: '📷 Foto', video: '🎥 Vídeo', audio: '🎤 Mensagem de voz', file: '📄 ' + (m.mediaName || 'Documento') }[m.type];
  if (m.type === 'call') { const b = safeJSON(m.body); p = (b.kind === 'video' ? '🎥 ' : '📞 ') + callLabel(b.status, m.senderId === S.me.id, b.kind); }
  if ((m.type === 'image' || m.type === 'video') && m.body) p += ' ' + m.body;
  if (chat?.type === 'group' && m.senderId && m.type !== 'call') p = (m.senderId === S.me.id ? 'Você' : memberName(chat, m.senderId).split(' ')[0]) + ': ' + p;
  return p;
}
const safeJSON = s => { try { return JSON.parse(s) || {}; } catch { return {}; } };
function callLabel(status, outgoing, kind) {
  const k = kind === 'video' ? 'Chamada de vídeo' : 'Chamada de voz';
  if (status === 'missed') return outgoing ? k + ' sem resposta' : k + ' perdida';
  if (status === 'declined') return outgoing ? k + ' recusada' : k + ' recusada';
  if (status === 'cancelled') return outgoing ? k + ' cancelada' : k + ' perdida';
  if (status === 'busy') return 'Ocupado';
  return k;
}
function msgStatus(chat, m) {
  // 0 enviando, 1 enviado, 2 entregue, 3 lido
  if (m.pending) return 0;
  const others = chat.members.filter(x => x.id !== S.me.id && !x.left);
  if (!others.length) return 1;
  if (others.every(x => x.lastRead >= m.createdAt)) return 3;
  if (others.every(x => x.lastDelivered >= m.createdAt)) return 2;
  return 1;
}
const statusIcon = st => st === 0 ? `<span class="check">${ICON.clock}</span>` : st === 1 ? `<span class="check">${ICON.check}</span>` : `<span class="check${st === 3 ? ' read' : ''}">${ICON.dcheck}</span>`;
const chatTime = c => c.lastMessage?.createdAt || c.createdAt;

function typingText(chatId) {
  const map = S.typing.get(chatId);
  if (!map || !map.size) return '';
  const chat = S.chats.get(chatId);
  const [uidT, info] = [...map.entries()][0];
  const verb = info.kind === 'audio' ? 'gravando áudio…' : 'digitando…';
  if (chat?.type === 'group') return memberName(chat, uidT).split(' ')[0] + ' está ' + verb;
  return verb;
}

function renderChatList() {
  const list = $('#chatList');
  let chats = [...S.chats.values()].filter(c => c.type === 'group' || c.lastMessage || c.id === S.current);
  const q = S.q.trim().toLowerCase();
  if (q) chats = chats.filter(c => chatTitle(c).toLowerCase().includes(q) || (c.lastMessage?.body || '').toLowerCase().includes(q));
  if (S.filter === 'unread') chats = chats.filter(c => c.unread);
  if (S.filter === 'groups') chats = chats.filter(c => c.type === 'group');
  chats.sort((a, b) => (b.me.pinned - a.me.pinned) || chatTime(b) - chatTime(a));
  const totalUnread = [...S.chats.values()].filter(c => c.unread && !c.me.muted).length;
  $('#tabBadge').textContent = totalUnread; $('#tabBadge').classList.toggle('hidden', !totalUnread);
  document.title = totalUnread ? `(${totalUnread}) Hello` : 'Hello';
  try { totalUnread ? navigator.setAppBadge?.(totalUnread) : navigator.clearAppBadge?.(); } catch {}
  if (!chats.length) {
    list.innerHTML = q || S.filter !== 'all'
      ? '<div class="empty">Nenhuma conversa encontrada.</div>'
      : `<div class="empty">Você ainda não tem conversas.<br>Encontre amigos pelo nome de usuário ou compartilhe seu link de convite.<br><button class="btn primary" data-action="new-chat">Iniciar conversa</button><br><button class="btn ghost" data-action="share-invite">Convidar amigos</button></div>`;
    return;
  }
  list.innerHTML = chats.map(c => {
    const lm = c.lastMessage;
    const typing = typingText(c.id);
    const mine = lm && lm.senderId === S.me.id && !['system', 'call'].includes(lm.type) && !lm.deleted;
    return `<button class="row${c.id === S.current ? ' active' : ''}" data-chat="${esc(c.id)}">
      ${avatarHTML(chatEntity(c), '', true)}
      <div class="row-main">
        <div class="row-top"><strong>${esc(chatTitle(c))}</strong><time class="${c.unread ? 'hot' : ''}">${fmtListTime(chatTime(c))}</time></div>
        <div class="row-bot">
          ${!typing && mine ? statusIcon(msgStatus(c, lm)) : ''}
          <span class="preview${typing ? ' typing' : ''}">${esc(typing || msgPreview(lm, c) || (c.type === 'group' ? 'Grupo criado' : ''))}</span>
          <span class="row-flags">${c.me.muted ? ICON.mute : ''}${c.me.pinned ? ICON.pin : ''}${c.unread ? `<b class="badge${c.me.muted ? ' muted-b' : ''}">${c.unread}</b>` : ''}</span>
        </div>
      </div></button>`;
  }).join('');
}

// ---------------- abrir conversa ----------------
async function openChat(chatId, { push = true } = {}) {
  const chat = S.chats.get(chatId);
  if (!chat) return;
  if (S.current && S.current !== chatId) { sendTyping(false); stopRecording(false); }
  S.current = chatId;
  S.replyTo = null; S.editing = null; updateReplyBar();
  $('#chatPane').classList.add('open');
  $('#thread').classList.remove('hidden');
  $('#emptyPane').classList.add('hidden');
  if (push && history.state?.chat !== chatId) history.pushState({ chat: chatId }, '', '#c=' + chatId);
  renderThreadHead();
  const input = $('#msgInput');
  input.value = store.get('hello.draft.' + chatId) || '';
  autoSize(); updateSendBtn();
  if (!S.msgs.has(chatId)) {
    $('#messages').innerHTML = '<div class="empty">Carregando…</div>';
    try { S.msgs.set(chatId, await api(`/chats/${chatId}/messages?limit=60`)); }
    catch (e) { toast(e.message); S.msgs.set(chatId, []); }
  }
  if (S.current !== chatId) return;
  renderMessages(true);
  markRead();
  renderChatList();
  if (matchMedia('(min-width: 900px)').matches) input.focus();
}
function closeChat() {
  stopRecording(false);
  sendTyping(false);
  S.current = null;
  $('#chatPane').classList.remove('open');
  setTimeout(() => { if (!S.current) { $('#thread').classList.add('hidden'); $('#emptyPane').classList.remove('hidden'); } }, 300);
  renderChatList();
}
window.addEventListener('popstate', e => {
  if (S.skipPop) { S.skipPop = false; return; }
  closeLightbox(); closeSheet(); hideCtx();
  if (e.state?.chat && S.chats.has(e.state.chat)) openChat(e.state.chat, { push: false });
  else if (S.current) closeChat();
});

function renderThreadHead() {
  const chat = S.chats.get(S.current);
  if (!chat) return;
  setAvatar($('#threadAvatar'), chatEntity(chat), 'sm', true);
  $('#threadName').textContent = chatTitle(chat);
  const st = $('#threadStatus');
  const typing = typingText(chat.id);
  st.classList.toggle('typing', !!typing);
  if (typing) st.textContent = typing;
  else if (chat.type === 'group') {
    const act = chat.members.filter(m => !m.left);
    st.textContent = act.map(m => m.id === S.me.id ? 'Você' : m.name.split(' ')[0]).join(', ');
  } else {
    const o = otherMember(chat);
    st.textContent = o.online ? 'online' : fmtLastSeen(o.lastSeen);
  }
  const isDM = chat.type === 'dm';
  $('#btnAudioCall').classList.toggle('hidden', !isDM);
  $('#btnVideoCall').classList.toggle('hidden', !isDM);
  const left = chat.me.left;
  $('#composer').classList.toggle('hidden', left || !!REC.rec);
  $('#leftNote').classList.toggle('hidden', !left);
}

// ---------------- mensagens ----------------
function messageHTML(m, prev, chat) {
  if (m.type === 'system') return `<div class="sys">${esc(m.body)}</div>`;
  const out = m.senderId === S.me.id;
  const first = !prev || prev.senderId !== m.senderId || prev.type === 'system' || !sameDay(prev.createdAt, m.createdAt) || m.createdAt - prev.createdAt > 5 * 60e3;
  const reacts = m.reactions || [];
  let inner = '';
  if (chat.type === 'group' && !out && first) {
    inner += `<span class="sender" style="--c:${colorFor(m.senderId)}">${esc(memberName(chat, m.senderId))}</span>`;
  }
  if (m.replyTo) {
    const r = m.replyTo;
    const rText = r.deleted ? 'Mensagem apagada' : r.type === 'text' ? r.body : msgPreview({ ...r, mediaName: '' });
    inner += `<button class="quote" data-jump="${esc(r.id)}"><strong>${esc(memberName(chat, r.senderId))}</strong><span>${esc(rText)}</span></button>`;
  }
  if (m.deleted) {
    inner += `<span class="text deleted-t">🚫 ${out ? 'Você apagou esta mensagem' : 'Esta mensagem foi apagada'}</span>`;
  } else if (m.type === 'image') {
    const src = m.localUrl || mediaUrl(m.mediaId);
    inner += `<img class="media-img" src="${esc(src)}" alt="Foto" loading="lazy" data-view="${esc(src)}" data-kind="image">`;
    if (m.body) inner += `<span class="text">${linkify(m.body)}</span>`;
  } else if (m.type === 'video') {
    const src = m.localUrl || mediaUrl(m.mediaId);
    inner += `<video class="media-video" src="${esc(src)}" controls playsinline preload="metadata"></video>`;
    if (m.body) inner += `<span class="text">${linkify(m.body)}</span>`;
  } else if (m.type === 'audio') {
    const src = m.localUrl || mediaUrl(m.mediaId);
    inner += `<div class="voice" data-src="${esc(src)}" data-dur="${m.duration || 0}"><button class="play" aria-label="Tocar">${ICON.play}</button><div class="track"><i class="fill"></i></div><small>${fmtDur(m.duration)}</small></div>`;
  } else if (m.type === 'file') {
    const ext = (m.mediaName || '').split('.').pop().slice(0, 4).toUpperCase() || 'DOC';
    inner += `<a class="file-card" ${m.mediaId ? `href="${esc(mediaUrl(m.mediaId))}" download="${esc(m.mediaName)}"` : ''}><span class="file-ic">${esc(ext)}</span><span><b>${esc(m.mediaName)}</b><small>${fmtSize(m.mediaSize || 0)}</small></span></a>`;
  } else if (m.type === 'call') {
    const b = safeJSON(m.body);
    const missed = ['missed', 'declined', 'cancelled', 'busy'].includes(b.status) && !out;
    inner += `<button class="call-msg${missed ? ' missed' : ''}" data-callback="${b.kind === 'video' ? 'video' : 'audio'}"><span class="ci">${b.kind === 'video' ? ICON.video : ICON.phone}</span><span><b>${esc(callLabel(b.status, out, b.kind))}</b><small>${b.status === 'completed' ? fmtDur(m.duration) : 'Toque para ligar de volta'}</small></span></button>`;
  } else {
    inner += `<span class="text${isOnlyEmoji(m.body) && !m.replyTo ? ' big-emoji' : ''}">${linkify(m.body)}</span>`;
  }
  if (m.uploading != null) inner += `<div class="upload-bar"><i style="width:${Math.round(m.uploading * 100)}%"></i></div>`;
  inner += `<span class="meta">${m.editedAt && !m.deleted ? 'editada · ' : ''}${fmtTime(m.createdAt)}${out && !m.deleted && m.type !== 'call' ? statusIcon(msgStatus(chat, m)) : ''}</span>`;
  let rHTML = '';
  if (reacts.length) {
    const counts = {};
    reacts.forEach(r => counts[r.emoji] = (counts[r.emoji] || 0) + 1);
    rHTML = `<span class="reacts" data-reacts="${esc(m.id)}">${Object.keys(counts).slice(0, 4).map(esc).join('')}${reacts.length > 1 ? `<small>${reacts.length}</small>` : ''}</span>`;
  }
  return `<div class="msg ${out ? 'out' : 'in'}${first ? ' first' : ''}${m.pending ? ' pending' : ''}${m.failed ? ' failed' : ''}${reacts.length ? ' has-react' : ''}" data-id="${esc(m.id)}"><div class="bubble">${inner}</div>${rHTML}</div>${m.failed ? `<button class="retry" data-retry="${esc(m.id)}">Falhou. Toque para reenviar</button>` : ''}`;
}

function renderMessages(scrollBottom = false) {
  const chat = S.chats.get(S.current);
  const box = $('#messages');
  const list = S.msgs.get(S.current) || [];
  const atBottom = box.scrollHeight - box.scrollTop - box.clientHeight < 120;
  const prevHeight = box.scrollHeight, prevTop = box.scrollTop;
  let html = '';
  if (!S.full.has(S.current) && list.length >= 60) html += '<div class="sys" style="opacity:.6">Role para carregar mais</div>';
  if (!list.length) html += `<div class="sys">🔒 As mensagens ficam salvas no servidor do Hello. Diga olá! 👋</div>`;
  let prev = null;
  for (const m of list) {
    if (!prev || !sameDay(prev.createdAt, m.createdAt)) html += `<div class="day">${fmtDay(m.createdAt)}</div>`;
    html += messageHTML(m, prev, chat);
    prev = m;
  }
  box.innerHTML = html;
  if (scrollBottom || atBottom) box.scrollTop = box.scrollHeight;
  else if (box._keepFromTop) { box.scrollTop = box.scrollHeight - prevHeight + prevTop; box._keepFromTop = false; }
  else box.scrollTop = prevTop;
  updateScrollBtn();
}

function upsertMessage(m) {
  const list = S.msgs.get(m.chatId);
  if (!list) return;
  const iTmp = m.tempId ? list.findIndex(x => x.id === m.tempId) : -1;
  const iReal = list.findIndex(x => x.id === m.id);
  const { tempId, ...data } = m;
  if (iTmp >= 0 && iReal >= 0) { list[iReal] = { ...list[iReal], localUrl: list[iTmp].localUrl }; list.splice(iTmp, 1); return; }
  const i = iReal >= 0 ? iReal : iTmp;
  if (i >= 0) list[i] = { ...list[i], ...data, pending: false, failed: false, localUrl: list[i].localUrl, uploading: undefined, file: undefined };
  else { list.push(data); list.sort((a, b) => a.createdAt - b.createdAt); }
}

async function loadOlder() {
  const chatId = S.current;
  const list = S.msgs.get(chatId);
  if (!list || !list.length || S.full.has(chatId) || S.loadingOlder) return;
  S.loadingOlder = true;
  try {
    const older = await api(`/chats/${chatId}/messages?before=${list[0].createdAt}&limit=60`);
    if (older.length < 60) S.full.add(chatId);
    if (older.length && S.current === chatId) {
      S.msgs.set(chatId, [...older, ...list]);
      $('#messages')._keepFromTop = true;
      renderMessages();
    }
  } catch {} finally { S.loadingOlder = false; }
}

function markRead() {
  const chat = S.chats.get(S.current);
  if (!chat || document.hidden) return;
  const list = S.msgs.get(S.current) || [];
  const last = list.filter(m => !m.pending).at(-1);
  if (chat.unread || (last && last.senderId !== S.me.id)) {
    chat.unread = 0;
    if (last) S.socket?.emit('receipt', { chatId: chat.id, kind: 'read', at: Math.max(last.createdAt, Date.now() - 1000) });
    renderChatList();
  }
}

// ---------------- envio ----------------
function addPending(chatId, data) {
  const tempId = 'tmp-' + Date.now() + '-' + (++S.pendingSeq);
  const m = { id: tempId, tempId, chatId, senderId: S.me.id, createdAt: Date.now(), pending: true, reactions: [], ...data };
  if (!S.msgs.has(chatId)) S.msgs.set(chatId, []);
  S.msgs.get(chatId).push(m);
  if (S.current === chatId) renderMessages(true);
  return m;
}
async function deliver(m) {
  const chat = S.chats.get(m.chatId);
  try {
    const res = await emit('msg:send', { chatId: m.chatId, type: m.type, body: m.body, mediaId: m.mediaId, duration: m.duration, replyTo: m.replyTo?.id });
    upsertMessage({ ...res.message, tempId: m.id });
    if (chat) { chat.lastMessage = res.message; }
    sounds.sent();
  } catch (e) {
    m.pending = false; m.failed = true;
    toast(e.message);
  }
  if (S.current === m.chatId) renderMessages();
  renderChatList();
}

function sendText() {
  const input = $('#msgInput');
  const text = input.value.trim();
  if (!text || !S.current) return;
  if (S.editing) {
    const id = S.editing;
    emit('msg:edit', { id, body: text }).catch(e => toast(e.message));
    S.editing = null;
  } else {
    const m = addPending(S.current, { type: 'text', body: text, replyTo: S.replyTo ? { ...S.replyTo } : null });
    deliver(m);
  }
  input.value = '';
  store.set('hello.draft.' + S.current, null);
  S.replyTo = null; updateReplyBar(); autoSize(); updateSendBtn(); sendTyping(false);
  input.focus();
}

async function compressImage(file) {
  if (!/^image\/(jpeg|png|webp)$/.test(file.type) || file.size < 300 * 1024) return file;
  try {
    const bmp = await createImageBitmap(file);
    const max = 1600, scale = Math.min(1, max / Math.max(bmp.width, bmp.height));
    const c = document.createElement('canvas');
    c.width = Math.round(bmp.width * scale); c.height = Math.round(bmp.height * scale);
    c.getContext('2d').drawImage(bmp, 0, 0, c.width, c.height);
    const blob = await new Promise(r => c.toBlob(r, 'image/jpeg', 0.82));
    return blob && blob.size < file.size ? new File([blob], file.name.replace(/\.\w+$/, '') + '.jpg', { type: 'image/jpeg' }) : file;
  } catch { return file; }
}

async function sendFile(file, forceType, extra = {}) {
  const chatId = S.current;
  if (!chatId) return;
  if (file.size > 16 * 1024 * 1024) return toast('Arquivo muito grande (máximo 16 MB).');
  let type = forceType || (file.type.startsWith('image/') && !/svg/.test(file.type) ? 'image' : file.type.startsWith('video/') ? 'video' : file.type.startsWith('audio/') ? 'audio' : 'file');
  if (type === 'image') file = await compressImage(file);
  const localUrl = type === 'file' ? null : URL.createObjectURL(file);
  const m = addPending(chatId, { type, localUrl, mediaName: file.name, mediaSize: file.size, uploading: 0, replyTo: S.replyTo ? { ...S.replyTo } : null, ...extra });
  S.replyTo = null; updateReplyBar();
  try {
    const up = await upload(file, file.name || type, p => {
      m.uploading = p;
      const bar = document.querySelector(`.msg[data-id="${CSS.escape(m.id)}"] .upload-bar i`);
      if (bar) bar.style.width = Math.round(p * 100) + '%';
    });
    m.mediaId = up.id; m.uploading = undefined;
    await deliver(m);
  } catch (e) {
    m.pending = false; m.failed = true; m.uploading = undefined; m.file = file; toast(e.message);
    if (S.current === chatId) renderMessages();
  }
}

function retry(id) {
  const list = S.msgs.get(S.current) || [];
  const m = list.find(x => x.id === id);
  if (!m) return;
  list.splice(list.indexOf(m), 1);
  if (m.file) { S.current && sendFile(m.file, m.type, { duration: m.duration }); return; }
  const n = addPending(m.chatId, { type: m.type, body: m.body, mediaId: m.mediaId, duration: m.duration, replyTo: m.replyTo, localUrl: m.localUrl });
  deliver(n);
}

// ---------------- digitando ----------------
let typingSent = 0, typingStop;
function sendTyping(on, kind = 'text') {
  if (!S.current || !S.socket) return;
  clearTimeout(typingStop);
  if (on) {
    if (Date.now() - typingSent > 2500) { S.socket.emit('typing', { chatId: S.current, on: true, kind }); typingSent = Date.now(); }
    typingStop = setTimeout(() => sendTyping(false), 4000);
  } else if (typingSent) { S.socket.emit('typing', { chatId: S.current, on: false }); typingSent = 0; }
}
function onTyping({ chatId, userId, on, kind }) {
  if (!S.typing.has(chatId)) S.typing.set(chatId, new Map());
  const map = S.typing.get(chatId);
  clearTimeout(map.get(userId)?.timer);
  if (on) map.set(userId, { kind, timer: setTimeout(() => { map.delete(userId); refreshTyping(chatId); }, 6000) });
  else map.delete(userId);
  refreshTyping(chatId);
}
function refreshTyping(chatId) { renderChatList(); if (S.current === chatId) renderThreadHead(); }

// ---------------- composer ----------------
function autoSize() { const t = $('#msgInput'); t.style.height = 'auto'; t.style.height = Math.min(t.scrollHeight, 140) + 'px'; }
function updateSendBtn() { $('#sendBtn').classList.toggle('on', !!$('#msgInput').value.trim()); $('#sendBtn').setAttribute('aria-label', $('#msgInput').value.trim() ? 'Enviar' : 'Gravar áudio'); }
function updateReplyBar() {
  const bar = $('#replyBar');
  if (S.editing) {
    bar.classList.remove('hidden');
    $('#replyName').textContent = 'Editando mensagem';
    $('#replyText').textContent = (S.msgs.get(S.current) || []).find(m => m.id === S.editing)?.body || '';
    return;
  }
  if (!S.replyTo) return bar.classList.add('hidden');
  const chat = S.chats.get(S.current);
  bar.classList.remove('hidden');
  $('#replyName').textContent = memberName(chat, S.replyTo.senderId);
  $('#replyText').textContent = S.replyTo.type === 'text' ? S.replyTo.body : msgPreview(S.replyTo);
}
function updateScrollBtn() {
  const box = $('#messages');
  const away = box.scrollHeight - box.scrollTop - box.clientHeight > 300;
  $('#scrollDown').classList.toggle('hidden', !away);
  if (!away) $('#scrollBadge').classList.add('hidden');
}

// ---------------- gravação de áudio ----------------
const REC = { rec: null, chunks: [], start: 0, timer: null, stream: null, analyser: null, raf: 0, cancelled: false };
async function startRecording() {
  if (!navigator.mediaDevices?.getUserMedia || !window.MediaRecorder) return toast('Seu navegador não permite gravar áudio.');
  try {
    REC.stream = await navigator.mediaDevices.getUserMedia({ audio: { echoCancellation: true, noiseSuppression: true } });
  } catch { return toast('Permita o acesso ao microfone para gravar áudio.'); }
  const mime = ['audio/webm;codecs=opus', 'audio/mp4', 'audio/webm', 'audio/ogg;codecs=opus'].find(t => MediaRecorder.isTypeSupported?.(t)) || '';
  REC.rec = new MediaRecorder(REC.stream, mime ? { mimeType: mime, audioBitsPerSecond: 32000 } : undefined);
  REC.chunks = []; REC.cancelled = false;
  REC.rec.ondataavailable = e => e.data.size && REC.chunks.push(e.data);
  REC.rec.onstop = () => {
    const dur = (Date.now() - REC.start) / 1000;
    REC.stream.getTracks().forEach(t => t.stop());
    cancelAnimationFrame(REC.raf);
    if (REC.cancelled || dur < 0.8) return;
    const type = REC.rec.mimeType || 'audio/webm';
    const blob = new Blob(REC.chunks, { type });
    const ext = type.includes('mp4') ? 'm4a' : type.includes('ogg') ? 'ogg' : 'webm';
    sendFile(new File([blob], `audio-${Date.now()}.${ext}`, { type }), 'audio', { duration: Math.round(dur) });
  };
  REC.rec.start(250);
  REC.start = Date.now();
  $('#composer').classList.add('hidden');
  $('#recorder').classList.remove('hidden');
  $('#recTime').textContent = '0:00';
  REC.timer = setInterval(() => {
    $('#recTime').textContent = fmtDur((Date.now() - REC.start) / 1000);
    sendTyping(true, 'audio');
    if (Date.now() - REC.start > 15 * 60e3) stopRecording(true);
  }, 500);
  try {
    const c = audioCtx(); const src = c.createMediaStreamSource(REC.stream);
    REC.analyser = c.createAnalyser(); REC.analyser.fftSize = 256; src.connect(REC.analyser);
    const cv = $('#recWave'), g = cv.getContext('2d'), data = new Uint8Array(REC.analyser.frequencyBinCount);
    const bars = [];
    const draw = () => {
      REC.analyser.getByteTimeDomainData(data);
      let peak = 0; for (const v of data) peak = Math.max(peak, Math.abs(v - 128));
      bars.push(peak / 128); if (bars.length > 60) bars.shift();
      g.clearRect(0, 0, cv.width, cv.height);
      g.fillStyle = getComputedStyle(document.documentElement).getPropertyValue('--accent');
      bars.forEach((b, i) => { const h = Math.max(2, b * cv.height * 1.6); g.fillRect(i * 4, (cv.height - h) / 2, 2.5, Math.min(h, cv.height)); });
      REC.raf = requestAnimationFrame(draw);
    };
    draw();
  } catch {}
}
function stopRecording(send) {
  if (!REC.rec) return;
  clearInterval(REC.timer);
  REC.cancelled = !send;
  if (REC.rec.state !== 'inactive') REC.rec.stop();
  REC.rec = null;
  $('#recorder').classList.add('hidden');
  $('#composer').classList.remove('hidden');
  sendTyping(false);
}

// ---------------- player de voz ----------------
let curAudio = null, curVoiceEl = null;
function toggleVoice(el) {
  if (curVoiceEl === el && curAudio) {
    if (curAudio.paused) curAudio.play(); else curAudio.pause();
    return;
  }
  if (curAudio) { curAudio.pause(); resetVoice(curVoiceEl); }
  curVoiceEl = el;
  curAudio = new Audio(el.dataset.src);
  const btn = el.querySelector('.play'), fill = el.querySelector('.fill'), small = el.querySelector('small');
  const total = Number(el.dataset.dur) || 0;
  curAudio.onplay = () => btn.innerHTML = ICON.pause;
  curAudio.onpause = () => btn.innerHTML = ICON.play;
  curAudio.ontimeupdate = () => {
    const d = isFinite(curAudio.duration) ? curAudio.duration : total;
    fill.style.width = (d ? curAudio.currentTime / d * 100 : 0) + '%';
    small.textContent = fmtDur(curAudio.currentTime);
  };
  curAudio.onended = () => { resetVoice(el); curAudio = null; curVoiceEl = null; };
  curAudio.play().catch(() => toast('Não foi possível tocar este áudio.'));
}
function resetVoice(el) {
  if (!el || !el.isConnected) return;
  el.querySelector('.play').innerHTML = ICON.play;
  el.querySelector('.fill').style.width = '0';
  el.querySelector('small').textContent = fmtDur(el.dataset.dur);
}

// ---------------- folhas / modais ----------------
function openSheet(html, onMount) {
  // troca o elemento por um novo para não acumular ouvintes de janelas anteriores
  const old = $('#sheet');
  const sh = old.cloneNode(false);
  old.replaceWith(sh);
  sh.innerHTML = html;
  sh.classList.remove('hidden');
  $('#sheetBackdrop').classList.remove('hidden');
  onMount?.(sh);
}
function closeSheet() {
  if ($('#sheet').classList.contains('hidden')) return;
  $('#sheet').classList.add('hidden');
  $('#sheetBackdrop').classList.add('hidden');
  $('#sheet').innerHTML = '';
}
$('#sheetBackdrop').addEventListener('click', () => closeSheet(true));

function userRow(u, right = '') {
  return `<button class="item" data-user="${esc(u.id)}">${avatarHTML(u, 'sm', true)}<span class="grow"><strong>${esc(u.name)}</strong><small>@${esc(u.username)} · ${esc(u.about || '')}</small></span>${right}</button>`;
}

function searchUsersSheet({ title, multi = false, exclude = [], onDone, doneLabel = 'Avançar', preface = '' }) {
  const picked = new Map();
  openSheet(`
    <div class="sheet-head"><button class="link" data-close>Cancelar</button><h3>${esc(title)}</h3>${multi ? `<button class="link" id="pickDone" disabled>${esc(doneLabel)}</button>` : '<span style="min-width:64px"></span>'}</div>
    <div class="sheet-body">
      ${preface}
      <input class="search" id="userQ" placeholder="Buscar por nome ou @usuário" autocomplete="off" autocapitalize="none" />
      <div class="picked" id="picked"></div>
      <div class="group-title" id="userHint">Contatos recentes</div>
      <div class="group" id="userResults"></div>
    </div>`, sh => {
    const results = sh.querySelector('#userResults');
    const contacts = () => {
      const seen = new Map();
      for (const c of S.chats.values()) for (const m of c.members) if (m.id !== S.me.id && !exclude.includes(m.id)) seen.set(m.id, m);
      return [...seen.values()].sort((a, b) => a.name.localeCompare(b.name));
    };
    const draw = list => {
      results.innerHTML = list.length ? list.map(u => userRow(u, multi ? `<span class="sel${picked.has(u.id) ? ' on' : ''}"></span>` : '')).join('')
        : `<div class="empty">${sh.querySelector('#userQ').value ? 'Ninguém encontrado com esse nome.' : 'Digite o @usuário de um amigo para encontrá-lo.'}</div>`;
      results._list = list;
    };
    const drawPicked = () => {
      sh.querySelector('#picked').innerHTML = [...picked.values()].map(u => `<button class="p" data-unpick="${esc(u.id)}">${avatarHTML(u, 'sm')}<span>${esc(u.name.split(' ')[0])}</span></button>`).join('');
      const d = sh.querySelector('#pickDone'); if (d) d.disabled = !picked.size && !multi.allowEmpty;
    };
    draw(contacts());
    let t;
    sh.querySelector('#userQ').addEventListener('input', e => {
      clearTimeout(t);
      const q = e.target.value.trim();
      sh.querySelector('#userHint').textContent = q ? 'Resultados' : 'Contatos recentes';
      if (!q) return draw(contacts());
      t = setTimeout(async () => { try { draw((await api('/users/search?q=' + encodeURIComponent(q))).filter(u => !exclude.includes(u.id))); } catch (er) { toast(er.message); } }, 250);
    });
    sh.addEventListener('click', e => {
      const row = e.target.closest('[data-user]');
      if (row) {
        const u = results._list.find(x => x.id === row.dataset.user);
        if (!multi) { closeSheet(true); onDone(u); return; }
        picked.has(u.id) ? picked.delete(u.id) : picked.set(u.id, u);
        row.querySelector('.sel').classList.toggle('on', picked.has(u.id));
        drawPicked();
      }
      const un = e.target.closest('[data-unpick]');
      if (un) { picked.delete(un.dataset.unpick); drawPicked(); draw(results._list); }
      if (e.target.closest('#pickDone')) onDone([...picked.values()]);
    });
    if (multi.allowEmpty) drawPicked();
    setTimeout(() => sh.querySelector('#userQ').focus(), 250);
  });
}

async function startDM(user) {
  try {
    const chat = await api('/chats/dm', { body: { userId: user.id } });
    S.chats.set(chat.id, chat);
    openChat(chat.id);
  } catch (e) { toast(e.message); }
}

function newGroupFlow() {
  searchUsersSheet({
    title: 'Novo grupo', multi: { allowEmpty: true }, doneLabel: 'Avançar',
    onDone: members => {
      let avatarId = null;
      openSheet(`
        <div class="sheet-head"><button class="link" data-close>Cancelar</button><h3>Novo grupo</h3><button class="link" id="grpCreate">Criar</button></div>
        <div class="sheet-body">
          <div class="info-head"><button id="grpPhoto">${avatarHTML({ name: '👥' }, 'lg')}</button><small class="muted">Toque para adicionar foto</small></div>
          <label class="field"><span>Nome do grupo</span><input id="grpName" maxlength="50" placeholder="Ex.: Família, Amigos do futebol" /></label>
          <div class="group-title">Participantes: ${members.length + 1}</div>
          <div class="group">${userRow(S.me)}${members.map(u => userRow(u)).join('')}</div>
        </div>`);
      const sh = $('#sheet');
      sh.querySelector('#grpName').focus();
      sh.querySelector('#grpPhoto').onclick = () => pickAvatar(async id => { avatarId = id; sh.querySelector('#grpPhoto').innerHTML = avatarHTML({ avatar: id }, 'lg'); });
      sh.querySelector('#grpCreate').onclick = async () => {
        const name = sh.querySelector('#grpName').value.trim();
        if (!name) return toast('Dê um nome ao grupo.');
        try {
          const chat = await api('/chats/group', { body: { name, memberIds: members.map(m => m.id), avatar: avatarId } });
          S.chats.set(chat.id, chat);
          closeSheet(true);
          setTimeout(() => openChat(chat.id), 50);
        } catch (e) { toast(e.message); }
      };
    },
  });
}

function pickAvatar(cb) {
  const inp = $('#fileAvatar');
  inp.value = '';
  inp.onchange = async () => {
    const f = inp.files[0]; if (!f) return;
    try {
      const bmp = await createImageBitmap(f);
      const s = Math.min(bmp.width, bmp.height), c = document.createElement('canvas');
      c.width = c.height = 512;
      c.getContext('2d').drawImage(bmp, (bmp.width - s) / 2, (bmp.height - s) / 2, s, s, 0, 0, 512, 512);
      const blob = await new Promise(r => c.toBlob(r, 'image/jpeg', 0.85));
      const up = await upload(blob, 'avatar.jpg');
      cb(up.id);
    } catch (e) { toast(e.message || 'Não foi possível usar esta imagem.'); }
  };
  inp.click();
}

async function chatInfo() {
  const chat = S.chats.get(S.current);
  if (!chat) return;
  const isGroup = chat.type === 'group';
  const amAdmin = chat.me.role === 'admin';
  const ent = chatEntity(chat);
  const o = !isGroup && otherMember(chat);
  const active = chat.members.filter(m => !m.left);
  openSheet(`
    <div class="sheet-head"><span style="min-width:64px"></span><h3>${isGroup ? 'Dados do grupo' : 'Dados do contato'}</h3><button class="link" data-close>OK</button></div>
    <div class="sheet-body">
      <div class="info-head">
        ${isGroup && amAdmin ? `<button id="infoPhoto">${avatarHTML(ent, 'xl')}</button>` : `<span data-viewavatar="${esc(ent.avatar || '')}">${avatarHTML(ent, 'xl')}</span>`}
        <h2>${esc(chatTitle(chat))}</h2>
        <span class="muted">${isGroup ? `Grupo · ${active.length} participantes` : '@' + esc(o.username)}</span>
      </div>
      ${!isGroup ? `<div class="info-actions">
        <button data-action="call-audio">${ICON.phone}Voz</button>
        <button data-action="call-video">${ICON.video}Vídeo</button>
        <button data-action="info-search">${ICON.search}Buscar</button></div>
        <div class="group"><div class="item"><span class="grow"><small>Recado</small>${esc(o.about || '')}</span></div></div>`
        : `<div class="info-actions"><button data-action="info-search">${ICON.search}Buscar</button>${amAdmin ? `<button id="grpRename">✏️<span>Renomear</span></button>` : ''}</div>`}
      <div class="group-title">Mídia, links e docs</div>
      <div class="media-grid" id="infoMedia"><div class="empty" style="grid-column:1/-1;padding:16px">Carregando…</div></div>
      <div class="group">
        <button class="item" id="tglMute"><span class="grow">Silenciar notificações</span><span class="switch${chat.me.muted ? ' on' : ''}"></span></button>
        <button class="item" id="tglPin"><span class="grow">Fixar conversa</span><span class="switch${chat.me.pinned ? ' on' : ''}"></span></button>
      </div>
      ${isGroup ? `<div class="group-title">${active.length} participantes</div>
      <div class="group">
        ${amAdmin && !chat.me.left ? `<button class="item acc" id="grpAdd">＋ Adicionar participantes</button>` : ''}
        ${active.map(m => `<button class="item" data-member="${esc(m.id)}">${avatarHTML(m, 'sm', true)}<span class="grow"><strong>${m.id === S.me.id ? 'Você' : esc(m.name)}</strong><small>${esc(m.about || '@' + m.username)}</small></span>${m.role === 'admin' ? '<span class="tag">Admin</span>' : ''}</button>`).join('')}
      </div>` : ''}
      <div class="group">
        <button class="item danger" id="clearChat">Limpar conversa</button>
        ${isGroup && !chat.me.left ? `<button class="item danger" id="leaveGrp">Sair do grupo</button>` : ''}
      </div>
    </div>`, async sh => {
    sh.querySelector('#tglMute').onclick = async e => { const v = !chat.me.muted; Object.assign(chat, await api(`/chats/${chat.id}/me`, { method: 'PATCH', body: { muted: v } })); e.currentTarget.querySelector('.switch').classList.toggle('on', v); renderChatList(); };
    sh.querySelector('#tglPin').onclick = async e => { const v = !chat.me.pinned; Object.assign(chat, await api(`/chats/${chat.id}/me`, { method: 'PATCH', body: { pinned: v } })); e.currentTarget.querySelector('.switch').classList.toggle('on', v); renderChatList(); };
    sh.querySelector('#clearChat').onclick = async () => {
      if (!confirm('Limpar todas as mensagens desta conversa apenas para você?')) return;
      Object.assign(chat, await api(`/chats/${chat.id}/me`, { method: 'PATCH', body: { clear: true } }));
      S.msgs.set(chat.id, []); closeSheet(true); renderMessages(true); renderChatList();
    };
    const leave = sh.querySelector('#leaveGrp');
    if (leave) leave.onclick = async () => { if (!confirm('Sair deste grupo?')) return; try { await api(`/chats/${chat.id}/members/${S.me.id}`, { method: 'DELETE' }); closeSheet(true); } catch (e) { toast(e.message); } };
    const add = sh.querySelector('#grpAdd');
    if (add) add.onclick = () => searchUsersSheet({
      title: 'Adicionar', multi: true, exclude: active.map(m => m.id), doneLabel: 'Adicionar',
      onDone: async users => { try { await api(`/chats/${chat.id}/members`, { body: { userIds: users.map(u => u.id) } }); closeSheet(true); toast('Participantes adicionados'); } catch (e) { toast(e.message); } },
    });
    const ren = sh.querySelector('#grpRename');
    if (ren) ren.onclick = async () => { const n = prompt('Novo nome do grupo', chat.name); if (n && n.trim()) { try { await api(`/chats/${chat.id}`, { method: 'PATCH', body: { name: n.trim() } }); closeSheet(true); } catch (e) { toast(e.message); } } };
    const ph = sh.querySelector('#infoPhoto');
    if (ph) ph.onclick = () => pickAvatar(async id => { await api(`/chats/${chat.id}`, { method: 'PATCH', body: { avatar: id } }); closeSheet(true); toast('Foto do grupo atualizada'); });
    sh.querySelectorAll('[data-member]').forEach(b => b.onclick = () => memberMenu(chat, b.dataset.member));
    try {
      const media = await api(`/chats/${chat.id}/media`);
      const grid = sh.querySelector('#infoMedia');
      if (!grid) return;
      const vis = media.filter(m => m.type === 'image' || m.type === 'video');
      const docs = media.filter(m => m.type === 'file');
      grid.innerHTML = vis.length || docs.length
        ? vis.slice(0, 30).map(m => m.type === 'image' ? `<img src="${esc(mediaUrl(m.mediaId))}" data-view="${esc(mediaUrl(m.mediaId))}" data-kind="image" loading="lazy" alt="">` : `<video src="${esc(mediaUrl(m.mediaId))}" data-view="${esc(mediaUrl(m.mediaId))}" data-kind="video" preload="metadata" muted></video>`).join('')
          + (docs.length ? `<div style="grid-column:1/-1">${docs.slice(0, 10).map(d => `<a class="item" href="${esc(mediaUrl(d.mediaId))}" download="${esc(d.mediaName)}">📄 <span class="grow">${esc(d.mediaName)}<small>${fmtSize(d.mediaSize)}</small></span></a>`).join('')}</div>` : '')
        : '<div class="empty" style="grid-column:1/-1;padding:16px">Nenhuma mídia ainda.</div>';
    } catch {}
  });
}

function memberMenu(chat, userId) {
  if (userId === S.me.id) return;
  const m = chat.members.find(x => x.id === userId);
  const amAdmin = chat.me.role === 'admin';
  openSheet(`
    <div class="sheet-head"><span style="min-width:64px"></span><h3>${esc(m.name)}</h3><button class="link" data-close>Fechar</button></div>
    <div class="sheet-body"><div class="group">
      <button class="item acc" id="mmMsg">Conversar com ${esc(m.name.split(' ')[0])}</button>
      ${amAdmin ? `<button class="item acc" id="mmAdmin">${m.role === 'admin' ? 'Remover como admin' : 'Tornar admin do grupo'}</button>
      <button class="item danger" id="mmRemove">Remover do grupo</button>` : ''}
    </div></div>`, sh => {
    sh.querySelector('#mmMsg').onclick = () => { closeSheet(true); setTimeout(() => startDM(m), 50); };
    if (amAdmin) {
      sh.querySelector('#mmAdmin').onclick = async () => { await api(`/chats/${chat.id}/admins/${m.id}`, { body: { admin: m.role !== 'admin' } }).catch(e => toast(e.message)); closeSheet(true); };
      sh.querySelector('#mmRemove').onclick = async () => { if (!confirm(`Remover ${m.name}?`)) return; await api(`/chats/${chat.id}/members/${m.id}`, { method: 'DELETE' }).catch(e => toast(e.message)); closeSheet(true); };
    }
  });
}

function searchInChat() {
  closeSheet(true);
  setTimeout(() => {
    const q = prompt('Buscar nesta conversa');
    if (!q) return;
    const list = S.msgs.get(S.current) || [];
    const hit = [...list].reverse().find(m => !m.deleted && (m.body || '').toLowerCase().includes(q.toLowerCase()));
    if (hit) jumpTo(hit.id); else toast('Nada encontrado nas mensagens carregadas.');
  }, 80);
}
function jumpTo(id) {
  const el = document.querySelector(`.msg[data-id="${CSS.escape(id)}"]`);
  if (!el) return toast('Mensagem não está carregada.');
  el.scrollIntoView({ block: 'center', behavior: 'smooth' });
  el.classList.remove('highlight'); void el.offsetWidth; el.classList.add('highlight');
}

// ---------------- emoji ----------------
const EMOJIS = '😀 😂 🥹 😊 😍 🥰 😘 😎 🤩 🥳 😇 🙂 😉 😜 🤔 🤗 🤭 😴 😅 😬 🙄 😢 😭 😡 🥺 😱 🤯 😷 🤒 🤝 👍 👎 👏 🙌 🙏 💪 👋 ✌️ 🤞 👌 ❤️ 🧡 💛 💚 💙 💜 🖤 🤍 💔 💯 🔥 ✨ 🎉 🎂 🎁 ⚽ 🏆 🍕 🍔 🍻 ☕ 🌹 🌞 🌙 ⭐ 🌈 ☔ 🚗 ✈️ 🏠 📷 🎵 💰 ✅ ❌ ⚠️ 👀 💤'.split(' ');
function emojiPanel() {
  openSheet(`<div class="sheet-head"><span style="min-width:64px"></span><h3>Emojis</h3><button class="link" data-close>OK</button></div>
    <div class="emoji-panel">${EMOJIS.map(e => `<button data-emoji="${e}">${e}</button>`).join('')}</div>`, sh => {
    sh.addEventListener('click', e => {
      const b = e.target.closest('[data-emoji]'); if (!b) return;
      const t = $('#msgInput'); const p = t.selectionStart ?? t.value.length;
      t.value = t.value.slice(0, p) + b.dataset.emoji + t.value.slice(t.selectionEnd ?? p);
      t.selectionStart = t.selectionEnd = p + b.dataset.emoji.length;
      autoSize(); updateSendBtn();
    });
  });
}

// ---------------- menu de mensagem ----------------
const QUICK = ['❤️', '👍', '😂', '😮', '😢', '🙏'];
function msgMenu(id, x, y) {
  const list = S.msgs.get(S.current) || [];
  const m = list.find(z => z.id === id);
  if (!m || m.pending || m.type === 'system') return;
  const mine = m.senderId === S.me.id;
  const my = m.reactions?.find(r => r.user_id === S.me.id)?.emoji;
  const canEdit = mine && m.type === 'text' && !m.deleted && Date.now() - m.createdAt < 15 * 60e3;
  const ctx = $('#ctx');
  const chat = S.chats.get(S.current);
  ctx.innerHTML = `
    ${!m.deleted && !chat.me.left ? `<div class="reactbar">${QUICK.map(e => `<button data-react="${e}" class="${my === e ? 'on' : ''}">${e}</button>`).join('')}</div>` : ''}
    ${!m.deleted && !chat.me.left ? '<button class="item" data-mm="reply">↩︎ Responder</button>' : ''}
    ${m.type === 'text' && !m.deleted ? '<button class="item" data-mm="copy">⧉ Copiar</button>' : ''}
    ${canEdit ? '<button class="item" data-mm="edit">✏️ Editar</button>' : ''}
    ${['image', 'video', 'file', 'audio'].includes(m.type) && !m.deleted ? `<a class="item" href="${esc(mediaUrl(m.mediaId))}" download="${esc(m.mediaName || 'arquivo')}">⬇︎ Baixar</a>` : ''}
    ${!m.deleted && navigator.share && m.type === 'text' ? '<button class="item" data-mm="share">↗︎ Compartilhar</button>' : ''}
    ${mine && !m.deleted && m.type !== 'call' ? '<button class="item danger" data-mm="delete">🗑 Apagar para todos</button>' : ''}
    ${m.reactions?.length ? `<button class="item" data-mm="reacts">Ver reações (${m.reactions.length})</button>` : ''}
    <div class="item" style="font-size:12px;color:var(--text-3)">${new Date(m.createdAt).toLocaleString('pt-BR')}</div>`;
  ctx.classList.remove('hidden');
  const w = ctx.offsetWidth, h = ctx.offsetHeight;
  ctx.style.left = Math.max(8, Math.min(x, innerWidth - w - 8)) + 'px';
  ctx.style.top = Math.max(8, Math.min(y, innerHeight - h - 8)) + 'px';
  ctx.onclick = async e => {
    const r = e.target.closest('[data-react]');
    const a = e.target.closest('[data-mm]')?.dataset.mm;
    if (!r && !a && !e.target.closest('a')) return;
    hideCtx();
    if (r) emit('msg:react', { id, emoji: r.dataset.react }).catch(er => toast(er.message));
    if (a === 'reply') { S.editing = null; S.replyTo = { id: m.id, senderId: m.senderId, type: m.type, body: m.body }; updateReplyBar(); $('#msgInput').focus(); }
    if (a === 'copy') { try { await navigator.clipboard.writeText(m.body); toast('Copiado'); } catch { toast('Não foi possível copiar.'); } }
    if (a === 'edit') { S.replyTo = null; S.editing = m.id; $('#msgInput').value = m.body; autoSize(); updateSendBtn(); updateReplyBar(); $('#msgInput').focus(); }
    if (a === 'share') navigator.share({ text: m.body }).catch(() => {});
    if (a === 'delete' && confirm('Apagar esta mensagem para todos?')) emit('msg:delete', { id }).catch(er => toast(er.message));
    if (a === 'reacts') showReacts(m);
  };
}
function showReacts(m) {
  const chat = S.chats.get(m.chatId);
  openSheet(`<div class="sheet-head"><span style="min-width:64px"></span><h3>Reações</h3><button class="link" data-close>OK</button></div>
    <div class="sheet-body"><div class="group">${m.reactions.map(r => `<div class="item"><span class="grow">${esc(memberName(chat, r.user_id))}</span><span style="font-size:22px">${esc(r.emoji)}</span></div>`).join('')}</div></div>`);
}
function hideCtx() { $('#ctx').classList.add('hidden'); }
document.addEventListener('pointerdown', e => { if (!e.target.closest('#ctx')) hideCtx(); }, true);

// ---------------- visualizador ----------------
function openLightbox(src, kind) {
  const lb = $('#lightbox');
  lb.innerHTML = `<div class="lb-bar"><a href="${esc(src)}" download aria-label="Baixar">⬇︎</a><button data-lbclose aria-label="Fechar">✕</button></div>` +
    (kind === 'video' ? `<video src="${esc(src)}" controls autoplay playsinline></video>` : `<img src="${esc(src)}" alt="">`);
  lb.classList.remove('hidden');
}
function closeLightbox() { if ($('#lightbox').classList.contains('hidden')) return; $('#lightbox').classList.add('hidden'); $('#lightbox').innerHTML = ''; }
$('#lightbox').addEventListener('click', e => { if (e.target.closest('a')) return; if (e.target.matches('video')) return; closeLightbox(); });

// ---------------- chamadas (WebRTC) ----------------
const C = { call: null };
let iceServers = null;
async function getIce() { if (!iceServers) { try { iceServers = await api('/ice'); } catch { iceServers = [{ urls: 'stun:stun.l.google.com:19302' }]; } } return iceServers; }

async function getMedia(kind) {
  if (!navigator.mediaDevices?.getUserMedia) throw new Error('Este navegador não suporta chamadas. Use Chrome, Safari, Edge ou Firefox atualizados, com HTTPS.');
  const audio = { echoCancellation: true, noiseSuppression: true, autoGainControl: true };
  try {
    return await navigator.mediaDevices.getUserMedia({ audio, video: kind === 'video' ? { facingMode: 'user', width: { ideal: 1280 }, height: { ideal: 720 } } : false });
  } catch (e) {
    if (kind === 'video') { try { const s = await navigator.mediaDevices.getUserMedia({ audio }); toast('Câmera indisponível — chamada só com áudio.'); return s; } catch {} }
    throw new Error('Permita o acesso ao microfone' + (kind === 'video' ? ' e à câmera' : '') + ' para fazer chamadas.');
  }
}

function showCallScreen(peer, kind, status) {
  const cs = $('#callScreen');
  cs.classList.remove('hidden', 'remote-video');
  $('#callPill').classList.add('hidden');
  setAvatar($('#callAvatar'), peer, 'xl');
  $('#callName').textContent = peer.name;
  $('#callStatus').textContent = status;
  $('#remoteFlags').textContent = '';
  updateCallButtons();
}
function updateCallButtons() {
  const c = C.call; if (!c) return;
  const at = c.local?.getAudioTracks()[0], vt = c.camTrack;
  $('#btnMute').classList.toggle('on', !!at && !at.enabled);
  $('#btnCam').classList.toggle('on', !!vt && vt.enabled);
  $('#btnFlip').classList.toggle('hidden', !vt || !vt.enabled);
  $('#btnSpeaker').classList.toggle('on', !!c.speaker);
  $('#btnSpeaker').classList.toggle('hidden', !('setSinkId' in HTMLMediaElement.prototype));
  const lv = $('#localVideo');
  lv.classList.toggle('hidden', !vt || !vt.enabled);
  lv.classList.toggle('rear', c.facing === 'environment');
}

function createPeer(call) {
  const pc = new RTCPeerConnection({ iceServers: call.ice, iceCandidatePoolSize: 4 });
  call.pc = pc;
  call.pendingIce = [];
  pc.onicecandidate = e => e.candidate && S.socket.emit('call:signal', { callId: call.id, data: { candidate: e.candidate } });
  pc.ontrack = e => {
    const stream = e.streams[0] || new MediaStream([e.track]);
    if (e.track.kind === 'audio') { $('#remoteAudio').srcObject = stream; $('#remoteAudio').play().catch(() => {}); }
    else {
      $('#remoteVideo').srcObject = stream;
      $('#remoteVideo').play().catch(() => {});
      e.track.onunmute = () => refreshRemoteVideo();
      e.track.onmute = () => refreshRemoteVideo();
    }
  };
  pc.onconnectionstatechange = () => {
    const st = pc.connectionState;
    if (st === 'connected') {
      clearTimeout(call.failTimer);
      if (!call.connectedAt) { call.connectedAt = Date.now(); startCallTimer(); }
      $('#callStatus').textContent = fmtDur((Date.now() - call.connectedAt) / 1000);
    } else if (st === 'disconnected') {
      $('#callStatus').textContent = 'Reconectando…';
    } else if (st === 'failed') {
      $('#callStatus').textContent = 'Reconectando…';
      if (call.outgoing) restartIce(call);
      clearTimeout(call.failTimer);
      call.failTimer = setTimeout(() => { if (pc.connectionState !== 'connected') { toast('A conexão da chamada caiu.'); hangup(); } }, 15000);
    }
  };
  // Transceptores fixos de áudio e vídeo: permite ligar/desligar a câmera sem renegociar
  if (call.outgoing) {
    call.aTx = pc.addTransceiver('audio', { direction: 'sendrecv', streams: [call.local] });
    call.vTx = pc.addTransceiver('video', { direction: 'sendrecv', streams: [call.local] });
    call.aTx.sender.replaceTrack(call.local.getAudioTracks()[0] || null);
    call.vTx.sender.replaceTrack(call.camTrack || null);
  }
  return pc;
}
function refreshRemoteVideo() {
  const c = C.call; if (!c) return;
  const v = $('#remoteVideo');
  const tr = v.srcObject?.getVideoTracks?.()[0];
  const on = c.remoteCamera && tr && !tr.muted && tr.readyState === 'live';
  $('#callScreen').classList.toggle('remote-video', !!on);
}
async function restartIce(call) {
  try {
    const offer = await call.pc.createOffer({ iceRestart: true });
    await call.pc.setLocalDescription(offer);
    S.socket.emit('call:signal', { callId: call.id, data: { sdp: call.pc.localDescription } });
  } catch {}
}
async function onSignal({ callId, data }) {
  const call = C.call;
  if (!call || call.id !== callId || !call.pc) {
    if (call && call.id === callId && !call.pc) (call.early ||= []).push(data);
    return;
  }
  const pc = call.pc;
  try {
    if (data.sdp) {
      await pc.setRemoteDescription(data.sdp);
      if (data.sdp.type === 'offer') {
        if (!call.outgoing && !call.aTx) {
          // lado de quem atende: associa as faixas locais aos transceptores recebidos
          for (const t of pc.getTransceivers()) {
            const k = t.receiver.track?.kind;
            if (k === 'audio' && !call.aTx) { call.aTx = t; t.direction = 'sendrecv'; await t.sender.replaceTrack(call.local.getAudioTracks()[0] || null); }
            if (k === 'video' && !call.vTx) { call.vTx = t; t.direction = 'sendrecv'; await t.sender.replaceTrack(call.camTrack || null); }
          }
          call.local.getTracks().forEach(tr => tr.kind === 'audio' && call.aTx?.sender.setStreams?.(call.local));
        }
        const ans = await pc.createAnswer();
        await pc.setLocalDescription(ans);
        S.socket.emit('call:signal', { callId, data: { sdp: pc.localDescription } });
      }
      for (const c of call.pendingIce.splice(0)) await pc.addIceCandidate(c).catch(() => {});
    } else if (data.candidate) {
      if (pc.remoteDescription) await pc.addIceCandidate(data.candidate).catch(() => {});
      else call.pendingIce.push(data.candidate);
    }
  } catch (e) { console.warn('signal', e); }
}

let callTimer;
function startCallTimer() {
  clearInterval(callTimer);
  callTimer = setInterval(() => {
    const c = C.call; if (!c?.connectedAt) return;
    const t = fmtDur((Date.now() - c.connectedAt) / 1000);
    if (c.pc?.connectionState === 'connected') $('#callStatus').textContent = t;
    $('#callPillTime').textContent = t;
  }, 1000);
}
async function wakeLock(on) {
  try { if (on) C.lock = await navigator.wakeLock?.request('screen'); else { await C.lock?.release(); C.lock = null; } } catch {}
}

async function startCall(kind) {
  const chat = S.chats.get(S.current);
  if (!chat || chat.type !== 'dm') return;
  if (C.call) return toast('Você já está em uma chamada.');
  if (!S.socket?.connected) return toast('Sem conexão com a internet.');
  const peer = otherMember(chat);
  audioCtx().resume?.();
  let local;
  try { local = await getMedia(kind); } catch (e) { return toast(e.message); }
  const call = C.call = { outgoing: true, kind, chatId: chat.id, peer, local, camTrack: local.getVideoTracks()[0] || null, facing: 'user', ice: await getIce() };
  call.remoteCamera = false;
  $('#localVideo').srcObject = local;
  showCallScreen(peer, kind, 'Chamando…');
  startRing('out');
  wakeLock(true);
  try {
    const res = await emit('call:invite', { chatId: chat.id, kind });
    if (C.call !== call) return;
    call.id = res.callId;
    if (res.busy) { $('#callStatus').textContent = 'Ocupado em outra chamada'; stopRing(); beep([480, 480, 480], 0.25, 0.25, 0.1); }
    else if (!res.online) $('#callStatus').textContent = 'Chamando… (avisamos por notificação)';
  } catch (e) { toast(e.message); endCallUI(); }
}

function onIncoming({ callId, chatId, kind, from }) {
  if (C.call) { // ocupado — o servidor já trata quando o usuário está em chamada
    if (C.call.id !== callId) S.socket.emit('call:reject', { callId });
    return;
  }
  C.call = { id: callId, outgoing: false, kind, chatId, peer: from, ringing: true };
  setAvatar($('#inAvatar'), from, 'xl');
  $('#inName').textContent = from.name;
  $('#inKind').textContent = kind === 'video' ? 'Chamada de vídeo do Hello…' : 'Chamada de voz do Hello…';
  $('#incoming').classList.remove('hidden');
  startRing('in');
  S.socket.emit('call:ringing', { callId });
  if (document.hidden && Notification?.permission === 'granted') {
    navigator.serviceWorker?.ready.then(r => r.showNotification(from.name, { body: kind === 'video' ? 'Chamada de vídeo recebida' : 'Chamada de voz recebida', tag: 'call-' + callId, requireInteraction: true, icon: '/icons/icon-192.png', data: { chatId } })).catch(() => {});
  }
}

async function acceptCall() {
  const call = C.call;
  if (!call || call.outgoing || !call.ringing) return;
  stopRing();
  audioCtx().resume?.();
  $('#incoming').classList.add('hidden');
  call.ringing = false;
  try {
    call.local = await getMedia(call.kind);
  } catch (e) { toast(e.message); S.socket.emit('call:reject', { callId: call.id }); endCallUI(); return; }
  if (C.call !== call) { call.local.getTracks().forEach(t => t.stop()); return; }
  call.camTrack = call.local.getVideoTracks()[0] || null;
  call.facing = 'user';
  call.ice = await getIce();
  $('#localVideo').srcObject = call.local;
  showCallScreen(call.peer, call.kind, 'Conectando…');
  createPeer(call);
  wakeLock(true);
  try { await emit('call:accept', { callId: call.id }); }
  catch (e) { toast(e.message); endCallUI(); return; }
  for (const d of (call.early || []).splice(0)) await onSignal({ callId: call.id, data: d });
  sendCallState();
}

async function onAccepted({ callId }) {
  const call = C.call;
  if (!call || call.id !== callId || !call.outgoing) return;
  stopRing();
  $('#callStatus').textContent = 'Conectando…';
  createPeer(call);
  const offer = await call.pc.createOffer();
  await call.pc.setLocalDescription(offer);
  S.socket.emit('call:signal', { callId, data: { sdp: call.pc.localDescription } });
  sendCallState();
}

function rejectCall() {
  const call = C.call;
  if (call?.ringing) S.socket.emit('call:reject', { callId: call.id });
  endCallUI();
}
function hangup() {
  const call = C.call;
  if (call?.id) S.socket?.emit('call:end', { callId: call.id });
  endCallUI();
}
function onEnded({ callId, status }) {
  const call = C.call;
  if (!call || (call.id && call.id !== callId)) return;
  const msgs = { declined: call.outgoing ? 'Chamada recusada' : 'Chamada encerrada', missed: 'Sem resposta', busy: 'Ocupado', answered_elsewhere: 'Atendida em outro aparelho' };
  if (msgs[status] && !call.connectedAt) toast(msgs[status]);
  endCallUI();
}
function endCallUI() {
  const call = C.call;
  C.call = null;
  stopRing();
  clearInterval(callTimer);
  clearTimeout(call?.failTimer);
  wakeLock(false);
  try { call?.pc?.close(); } catch {}
  call?.local?.getTracks().forEach(t => t.stop());
  call?.camTrack?.stop();
  $('#remoteVideo').srcObject = null; $('#remoteAudio').srcObject = null; $('#localVideo').srcObject = null;
  $('#callScreen').classList.add('hidden');
  $('#incoming').classList.add('hidden');
  $('#callPill').classList.add('hidden');
  if (call?.connectedAt) beep([620, 440], 0.15, 0.05, 0.08);
  loadCalls();
}
function sendCallState() {
  const c = C.call; if (!c?.id) return;
  S.socket.emit('call:state', { callId: c.id, muted: !c.local?.getAudioTracks()[0]?.enabled, camera: !!(c.camTrack && c.camTrack.enabled && c.camTrack.readyState === 'live') });
}
function onCallState({ callId, muted, camera }) {
  const c = C.call; if (!c || c.id !== callId) return;
  c.remoteCamera = camera;
  $('#remoteFlags').textContent = muted ? `🔇 ${c.peer.name.split(' ')[0]} silenciou o microfone` : '';
  refreshRemoteVideo();
  setTimeout(refreshRemoteVideo, 600);
}
async function toggleCamera() {
  const c = C.call; if (!c) return;
  if (c.camTrack && c.camTrack.readyState === 'live') {
    c.camTrack.enabled = !c.camTrack.enabled;
  } else {
    try {
      const s = await navigator.mediaDevices.getUserMedia({ video: { facingMode: c.facing || 'user', width: { ideal: 1280 }, height: { ideal: 720 } } });
      c.camTrack = s.getVideoTracks()[0];
      c.local.addTrack(c.camTrack);
      $('#localVideo').srcObject = c.local;
    } catch { return toast('Não foi possível acessar a câmera.'); }
  }
  await c.vTx?.sender.replaceTrack(c.camTrack.enabled ? c.camTrack : null).catch(() => {});
  updateCallButtons(); sendCallState();
}
async function flipCamera() {
  const c = C.call; if (!c?.camTrack) return;
  const facing = c.facing === 'user' ? 'environment' : 'user';
  try {
    c.camTrack.stop();
    const s = await navigator.mediaDevices.getUserMedia({ video: { facingMode: { exact: facing } } }).catch(() => navigator.mediaDevices.getUserMedia({ video: { facingMode: facing } }));
    const nt = s.getVideoTracks()[0];
    c.local.getVideoTracks().forEach(t => c.local.removeTrack(t));
    c.local.addTrack(nt);
    c.camTrack = nt; c.facing = facing;
    await c.vTx?.sender.replaceTrack(nt);
    $('#localVideo').srcObject = c.local;
    updateCallButtons();
  } catch { toast('Não foi possível trocar de câmera.'); }
}
function toggleMute() {
  const t = C.call?.local?.getAudioTracks()[0]; if (!t) return;
  t.enabled = !t.enabled; updateCallButtons(); sendCallState();
}
async function toggleSpeaker() {
  const c = C.call; if (!c) return;
  try {
    const outs = (await navigator.mediaDevices.enumerateDevices()).filter(d => d.kind === 'audiooutput');
    if (outs.length < 2) return toast('Nenhuma outra saída de áudio encontrada.');
    const idx = (outs.findIndex(d => d.deviceId === c.sinkId) + 1) % outs.length;
    c.sinkId = outs[idx].deviceId;
    await $('#remoteAudio').setSinkId(c.sinkId);
    c.speaker = idx !== 0; updateCallButtons();
    toast('Saída: ' + (outs[idx].label || 'dispositivo ' + (idx + 1)));
  } catch { toast('Não foi possível trocar a saída de áudio.'); }
}

// arrastar vídeo local
(() => {
  const v = $('#localVideo'); let sx, sy, ox, oy, drag = false;
  v.addEventListener('pointerdown', e => { drag = true; sx = e.clientX; sy = e.clientY; const r = v.getBoundingClientRect(); ox = r.left; oy = r.top; v.setPointerCapture(e.pointerId); });
  v.addEventListener('pointermove', e => { if (!drag) return; v.style.left = Math.max(4, Math.min(innerWidth - v.offsetWidth - 4, ox + e.clientX - sx)) + 'px'; v.style.top = Math.max(4, Math.min(innerHeight - v.offsetHeight - 4, oy + e.clientY - sy)) + 'px'; v.style.right = 'auto'; });
  v.addEventListener('pointerup', () => drag = false);
})();

// ---------------- histórico de chamadas ----------------
async function loadCalls() {
  if (!S.me) return;
  try { S.calls = await api('/calls'); } catch { return; }
  renderCalls();
}
function renderCalls() {
  const missed = S.calls.filter(c => !c.outgoing && c.status !== 'completed' && c.startedAt > S.missedSeen).length;
  $('#callBadge').textContent = missed; $('#callBadge').classList.toggle('hidden', !missed || $('.tab[data-tab="calls"]').classList.contains('active'));
  const box = $('#callList');
  if (!S.calls.length) { box.innerHTML = '<div class="empty">Nenhuma chamada ainda.<br>Abra uma conversa e toque em 📞 ou 🎥 para ligar — é grátis.</div>'; return; }
  box.innerHTML = S.calls.map(c => {
    const bad = c.status !== 'completed';
    const dur = c.answeredAt && c.endedAt ? ' · ' + fmtDur((c.endedAt - c.answeredAt) / 1000) : '';
    return `<div class="row"><button class="row" style="padding:0;flex:1" data-chatopen="${esc(c.chatId)}">${avatarHTML(c.other, '', true)}
      <div class="row-main"><div class="row-top"><strong style="${bad && !c.outgoing ? 'color:var(--red)' : ''}">${esc(c.other?.name || 'Contato')}</strong></div>
      <div class="row-bot"><span style="color:${bad && !c.outgoing ? 'var(--red)' : 'var(--text-2)'}">${c.outgoing ? ICON.outArrow : ICON.inArrow}</span><span class="preview">${esc(callLabel(c.status, c.outgoing, c.kind))} · ${fmtListTime(c.startedAt)} ${fmtTime(c.startedAt)}${dur}</span></div></div></button>
      <button class="icon-btn" data-callagain="${esc(c.chatId)}" data-kind="${c.kind}" aria-label="Ligar">${c.kind === 'video' ? ICON.video : ICON.phone}</button></div>`;
  }).join('');
}

// ---------------- ajustes ----------------
function renderSettings() {
  const me = S.me;
  const theme = store.get('hello.theme') || 'auto';
  const notif = 'Notification' in window ? Notification.permission : 'unsupported';
  $('#settings').innerHTML = `
    <div class="group"><div class="profile-card"><button id="setAvatar">${avatarHTML(me, 'lg')}</button>
      <span class="grow"><strong>${esc(me.name)}</strong><span class="muted">@${esc(me.username)}</span><br><small class="muted">${esc(me.about || '')}</small></span></div></div>
    <div class="group">
      <button class="item" id="setName"><span class="grow">Nome</span><span class="val">${esc(me.name)}</span></button>
      <button class="item" id="setAbout"><span class="grow">Recado</span><span class="val" style="max-width:55%;overflow:hidden;text-overflow:ellipsis;white-space:nowrap">${esc(me.about || '')}</span></button>
      <button class="item" data-action="share-invite"><span class="grow">Meu link de convite<small>Envie para amigos conversarem com você no Hello</small></span>↗︎</button>
    </div>
    <div class="group-title">Aparência</div>
    <div class="group">${[['auto', 'Automático (sistema)'], ['light', 'Claro'], ['dark', 'Escuro']].map(([v, l]) => `<button class="item" data-theme-set="${v}"><span class="grow">${l}</span>${theme === v ? '<span style="color:var(--accent)">✓</span>' : ''}</button>`).join('')}</div>
    <div class="group-title">Notificações</div>
    <div class="group">
      <button class="item" id="setNotif"><span class="grow">Notificações de mensagens e chamadas<small>${notif === 'granted' ? 'Ativadas neste aparelho' : notif === 'denied' ? 'Bloqueadas — libere nas configurações do navegador' : notif === 'unsupported' ? (isIOS() ? 'No iPhone, instale o app na Tela de Início primeiro' : 'Não suportado neste navegador') : 'Toque para ativar'}</small></span><span class="switch${notif === 'granted' ? ' on' : ''}"></span></button>
      <button class="item" id="setSounds"><span class="grow">Sons no app</span><span class="switch${store.get('hello.mute') !== '1' ? ' on' : ''}"></span></button>
    </div>
    <div class="group-title">App</div>
    <div class="group">
      ${isStandalone() ? '<div class="item"><span class="grow">App instalado ✓</span></div>' : '<button class="item acc" data-action="install">⬇︎ Instalar o Hello neste aparelho</button>'}
      <button class="item" id="setPass"><span class="grow">Alterar senha</span>›</button>
      <button class="item danger" id="setLogout">Sair da conta</button>
    </div>
    <p class="muted" style="text-align:center;font-size:13px">Hello · v1.0 · mensagens, voz e vídeo grátis</p>`;
  const s = $('#settings');
  s.querySelector('#setAvatar').onclick = () => pickAvatar(async id => { S.me = await api('/me', { method: 'PATCH', body: { avatar: id } }); renderSettings(); toast('Foto atualizada'); });
  s.querySelector('#setName').onclick = async () => { const n = prompt('Seu nome', me.name); if (n && n.trim()) { S.me = await api('/me', { method: 'PATCH', body: { name: n.trim() } }); renderSettings(); } };
  s.querySelector('#setAbout').onclick = async () => { const n = prompt('Seu recado', me.about || ''); if (n !== null) { S.me = await api('/me', { method: 'PATCH', body: { about: n.trim() } }); renderSettings(); } };
  s.querySelector('#setNotif').onclick = () => enablePush(true);
  s.querySelector('#setSounds').onclick = () => { store.set('hello.mute', store.get('hello.mute') === '1' ? null : '1'); renderSettings(); };
  s.querySelector('#setPass').onclick = async () => { const p = prompt('Nova senha (mínimo 6 caracteres)'); if (!p) return; try { await api('/me', { method: 'PATCH', body: { password: p } }); toast('Senha alterada'); } catch (e) { toast(e.message); } };
  s.querySelector('#setLogout').onclick = () => { if (confirm('Sair da sua conta neste aparelho?')) logout(); };
  s.querySelectorAll('[data-theme-set]').forEach(b => b.onclick = () => { store.set('hello.theme', b.dataset.themeSet); applyTheme(); renderSettings(); });
}

// ---------------- push ----------------
const b64ToU8 = b => { const p = '='.repeat((4 - b.length % 4) % 4); const r = atob((b + p).replace(/-/g, '+').replace(/_/g, '/')); return Uint8Array.from(r, c => c.charCodeAt(0)); };
async function enablePush(ask) {
  if (!('serviceWorker' in navigator) || !('PushManager' in window) || !('Notification' in window)) {
    if (ask) isIOS() && !isStandalone() ? showInstall() : toast('Notificações não suportadas neste navegador.');
    return;
  }
  if (Notification.permission === 'denied') { if (ask) toast('Notificações bloqueadas. Libere nas configurações do navegador.'); return; }
  if (Notification.permission !== 'granted') {
    if (!ask) return;
    if (await Notification.requestPermission() !== 'granted') { renderSettings(); return; }
  }
  try {
    const reg = await navigator.serviceWorker.ready;
    let sub = await reg.pushManager.getSubscription();
    if (!sub) {
      const { key } = await api('/push/key');
      sub = await reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: b64ToU8(key) });
    }
    await api('/push/subscribe', { body: sub.toJSON() });
    if (ask) toast('Notificações ativadas 🔔');
  } catch (e) { if (ask) toast('Não foi possível ativar: ' + e.message); }
  if (ask) renderSettings();
}

// ---------------- instalar ----------------
const isIOS = () => /iphone|ipad|ipod/i.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
const isStandalone = () => matchMedia('(display-mode: standalone)').matches || navigator.standalone === true;
window.addEventListener('beforeinstallprompt', e => { e.preventDefault(); S.installEvt = e; refreshInstall(); });
window.addEventListener('appinstalled', () => { S.installEvt = null; refreshInstall(); toast('Hello instalado! 🎉'); });
function refreshInstall() {
  const can = !isStandalone() && (S.installEvt || isIOS());
  $$('.install-btn').forEach(b => b.classList.toggle('hidden', !can));
  $('#installHint').classList.toggle('hidden', !can || store.get('hello.installDismissed') === '1' || !S.me);
}
async function showInstall() {
  if (S.installEvt) { S.installEvt.prompt(); const r = await S.installEvt.userChoice; if (r.outcome === 'accepted') S.installEvt = null; refreshInstall(); return; }
  const ios = isIOS();
  openSheet(`<div class="sheet-head"><span style="min-width:64px"></span><h3>Instalar o Hello</h3><button class="link" data-close>OK</button></div>
    <div class="sheet-body">
      ${ios ? `<p><b>iPhone / iPad</b> (abra este link no <b>Safari</b>):</p><ol class="steps"><li>Toque no botão <b>Compartilhar</b> (quadrado com seta ↑).</li><li>Escolha <b>Adicionar à Tela de Início</b>.</li><li>Toque em <b>Adicionar</b>. Pronto — abra o Hello pelo ícone.</li></ol><p class="muted">No iOS 16.4 ou superior, depois de instalado, ative as notificações em Ajustes do app.</p>`
        : `<p><b>Android</b> (Chrome): toque no menu <b>⋮</b> → <b>Instalar app</b> ou <b>Adicionar à tela inicial</b>.</p><p><b>Computador</b> (Chrome ou Edge): clique no ícone de instalar <b>⊕</b> na barra de endereço, ou menu → <b>Instalar Hello</b>.</p><p class="muted">Se a opção não aparecer, recarregue a página e aguarde alguns segundos.</p>`}
    </div>`);
}

// ---------------- convite ----------------
function shareInvite() {
  const url = location.origin + '/?add=' + encodeURIComponent(S.me.username);
  const text = `Fale comigo no Hello! Mensagens e chamadas grátis. Meu usuário: @${S.me.username}`;
  if (navigator.share) navigator.share({ title: 'Hello', text, url }).catch(() => {});
  else navigator.clipboard?.writeText(text + ' ' + url).then(() => toast('Link copiado!'), () => prompt('Copie seu link:', url));
}

// ---------------- conexão em tempo real ----------------
function connect() {
  const socket = S.socket = io({ auth: { token: S.token }, transports: ['websocket', 'polling'] });
  let wasConnected = false;
  socket.on('connect', async () => {
    $('#connBanner').classList.add('hidden');
    socket.emit('delivered:all');
    if (wasConnected) await refreshAll();
    wasConnected = true;
  });
  socket.on('disconnect', () => { $('#connBanner').textContent = 'Sem conexão — tentando reconectar…'; $('#connBanner').classList.remove('hidden'); });
  socket.on('connect_error', e => { if (e.message === 'unauthorized') logout(true); else { $('#connBanner').textContent = 'Conectando…'; $('#connBanner').classList.remove('hidden'); } });

  socket.on('msg:new', m => {
    let chat = S.chats.get(m.chatId);
    if (!chat) { refreshChats(); return; }
    chat.lastMessage = m;
    const list = S.msgs.get(m.chatId);
    if (list && !list.some(x => x.id === m.id)) {
      if (m.senderId === S.me.id && list.some(x => x.pending && x.type === m.type && (x.body || null) === (m.body || null))) { /* a confirmação do envio cuida */ }
      else upsertMessage(m);
    }
    const mine = m.senderId === S.me.id;
    if (!mine && m.type !== 'system') {
      socket.emit('receipt', { chatId: m.chatId, kind: S.current === m.chatId && !document.hidden ? 'read' : 'delivered', at: m.createdAt });
      if (!(S.current === m.chatId && !document.hidden)) chat.unread = (chat.unread || 0) + 1;
      onTyping({ chatId: m.chatId, userId: m.senderId, on: false });
      if (!chat.me.muted && store.get('hello.mute') !== '1') {
        if (S.current !== m.chatId || document.hidden) {
          sounds.message();
          if (!document.hidden && S.current !== m.chatId) toast(`${chatTitle(chat)}: ${msgPreview(m, chat)}`, () => openChat(m.chatId));
        }
      }
    }
    if (S.current === m.chatId) {
      const box = $('#messages');
      const away = box.scrollHeight - box.scrollTop - box.clientHeight > 300;
      renderMessages(mine);
      if (away && !mine) { const b = $('#scrollBadge'); b.textContent = (Number(b.textContent) || 0) + 1; b.classList.remove('hidden'); }
    }
    renderChatList();
  });
  socket.on('msg:update', m => {
    upsertMessage(m);
    const chat = S.chats.get(m.chatId);
    if (chat?.lastMessage?.id === m.id) chat.lastMessage = m;
    if (S.current === m.chatId) renderMessages();
    renderChatList();
  });
  socket.on('chat:update', c => {
    const prev = S.chats.get(c.id);
    S.chats.set(c.id, c);
    if (S.current === c.id && !document.hidden) c.unread = 0;
    if (S.current === c.id) { renderThreadHead(); renderMessages(); }
    renderChatList();
  });
  socket.on('receipt', ({ chatId, userId, lastRead, lastDelivered }) => {
    const chat = S.chats.get(chatId); if (!chat) return;
    const m = chat.members.find(x => x.id === userId); if (!m) return;
    m.lastRead = lastRead; m.lastDelivered = lastDelivered;
    if (userId === S.me.id && lastRead >= chatTime(chat)) chat.unread = 0;
    if (S.current === chatId) renderMessages();
    renderChatList();
  });
  socket.on('typing', onTyping);
  socket.on('presence', ({ userId, online, lastSeen }) => {
    for (const c of S.chats.values()) for (const m of c.members) if (m.id === userId) { m.online = online; if (lastSeen) m.lastSeen = lastSeen; }
    renderChatList(); if (S.current) renderThreadHead();
  });
  socket.on('user:update', u => {
    if (u.id === S.me.id) { S.me = u; renderSettings(); }
    for (const c of S.chats.values()) for (const m of c.members) if (m.id === u.id) Object.assign(m, { name: u.name, about: u.about, avatar: u.avatar });
    renderChatList(); if (S.current) { renderThreadHead(); renderMessages(); }
  });
  socket.on('call:incoming', onIncoming);
  socket.on('call:ringing', ({ callId }) => { if (C.call?.id === callId && !C.call.pc) $('#callStatus').textContent = 'Tocando…'; });
  socket.on('call:accepted', onAccepted);
  socket.on('call:signal', onSignal);
  socket.on('call:ended', onEnded);
  socket.on('call:state', onCallState);
}

async function refreshChats() {
  const list = await api('/chats');
  S.chats = new Map(list.map(c => [c.id, c]));
  renderChatList();
}
async function refreshAll() {
  try {
    await refreshChats();
    for (const id of [...S.msgs.keys()]) if (id !== S.current) S.msgs.delete(id);
    if (S.current && S.chats.has(S.current)) {
      const fresh = await api(`/chats/${S.current}/messages?limit=60`);
      const pend = (S.msgs.get(S.current) || []).filter(m => m.pending || m.failed);
      S.msgs.set(S.current, [...fresh, ...pend]);
      renderThreadHead(); renderMessages(); markRead();
    }
    loadCalls();
  } catch {}
}

// ---------------- sessão ----------------
async function boot() {
  if (!S.token) return showAuth();
  try { S.me = await api('/me'); }
  catch { if (!S.token) return; S.me = JSON.parse(store.get('hello.me') || 'null'); if (!S.me) return showAuth(); }
  store.set('hello.me', JSON.stringify(S.me));
  $('#auth').classList.add('hidden');
  $('#app').classList.remove('hidden');
  renderSettings();
  connect();
  try { await refreshChats(); } catch (e) { toast(e.message); }
  loadCalls();
  refreshInstall();
  enablePush(false);
  const params = new URLSearchParams(location.search);
  const add = params.get('add');
  const open = params.get('chat') || (location.hash.match(/#c=([\w-]+)/) || [])[1];
  if (add || params.get('chat')) history.replaceState(null, '', '/');
  if (add && add !== S.me.username) {
    try { const hits = await api('/users/search?q=' + encodeURIComponent(add)); const u = hits.find(h => h.username === add.toLowerCase()); if (u) startDM(u); } catch {}
  } else if (open && S.chats.has(open)) openChat(open, { push: true });
}
function showAuth() {
  $('#app').classList.add('hidden');
  $('#auth').classList.remove('hidden');
  refreshInstall();
}
async function logout(expired) {
  try {
    if (!expired) {
      const sub = await navigator.serviceWorker?.ready.then(r => r.pushManager?.getSubscription()).catch(() => null);
      await api('/logout', { body: { endpoint: sub?.endpoint } }).catch(() => {});
      await sub?.unsubscribe().catch(() => {});
    }
  } catch {}
  S.token = null; S.me = null; store.set('hello.token', null); store.set('hello.me', null);
  S.socket?.disconnect(); S.socket = null;
  S.chats.clear(); S.msgs.clear(); S.current = null;
  if (expired) toast('Sua sessão expirou. Entre novamente.');
  closeChat();
  showAuth();
}

// formulário de entrada
let authMode = 'login';
$$('.seg-btn').forEach(b => b.onclick = () => {
  authMode = b.dataset.mode;
  $$('.seg-btn').forEach(x => x.classList.toggle('active', x === b));
  $$('.reg-only').forEach(x => x.classList.toggle('hidden', authMode !== 'register'));
  $('#authSubmit').textContent = authMode === 'login' ? 'Entrar' : 'Criar conta';
  $('#authForm [name=password]').autocomplete = authMode === 'login' ? 'current-password' : 'new-password';
  $('#authError').textContent = '';
});
$('#authForm').addEventListener('submit', async e => {
  e.preventDefault();
  const f = new FormData(e.target);
  const btn = $('#authSubmit');
  btn.disabled = true; $('#authError').textContent = '';
  try {
    const body = { username: f.get('username'), password: f.get('password'), name: f.get('name') };
    const r = await api(authMode === 'login' ? '/login' : '/register', { body });
    S.token = r.token; store.set('hello.token', r.token);
    e.target.reset();
    await boot();
    if (authMode === 'register') toast('Conta criada! Bem-vindo ao Hello 👋');
  } catch (er) { $('#authError').textContent = er.message; }
  finally { btn.disabled = false; }
});

// ---------------- eventos da interface ----------------
document.addEventListener('click', e => {
  const t = e.target;
  if (t.closest('[data-close]')) { closeSheet(true); return; }
  const chatRow = t.closest('[data-chat]'); if (chatRow) { openChat(chatRow.dataset.chat); return; }
  const co = t.closest('[data-chatopen]');
  if (co) { if (S.chats.has(co.dataset.chatopen)) { switchTab('chats'); openChat(co.dataset.chatopen); } return; }
  const ca = t.closest('[data-callagain]');
  if (ca) { if (S.chats.has(ca.dataset.callagain)) { openChat(ca.dataset.callagain).then(() => startCall(ca.dataset.kind)); } return; }
  const view = t.closest('[data-view]'); if (view) { openLightbox(view.dataset.view, view.dataset.kind); return; }
  const va = t.closest('[data-viewavatar]'); if (va && va.dataset.viewavatar) { openLightbox(mediaUrl(va.dataset.viewavatar), 'image'); return; }
  const jump = t.closest('[data-jump]'); if (jump) { jumpTo(jump.dataset.jump); return; }
  const voice = t.closest('.voice .play'); if (voice) { toggleVoice(voice.closest('.voice')); return; }
  const track = t.closest('.voice .track');
  if (track && curVoiceEl === track.closest('.voice') && curAudio) { const r = track.getBoundingClientRect(); const d = isFinite(curAudio.duration) ? curAudio.duration : Number(curVoiceEl.dataset.dur); curAudio.currentTime = (e.clientX - r.left) / r.width * d; return; }
  const cb = t.closest('[data-callback]'); if (cb) { startCall(cb.dataset.callback); return; }
  const rt = t.closest('[data-retry]'); if (rt) { retry(rt.dataset.retry); return; }
  const rc = t.closest('[data-reacts]'); if (rc) { const m = (S.msgs.get(S.current) || []).find(x => x.id === rc.dataset.reacts); if (m) showReacts(m); return; }
  const f = t.closest('[data-filter]');
  if (f) { S.filter = f.dataset.filter; $$('[data-filter]').forEach(x => x.classList.toggle('active', x === f)); renderChatList(); return; }
  const tab = t.closest('[data-tab]'); if (tab) { switchTab(tab.dataset.tab); return; }
  const a = t.closest('[data-action]')?.dataset.action;
  if (!a) return;
  const actions = {
    'new-chat': () => searchUsersSheet({ title: 'Nova conversa', onDone: startDM, preface: '<button class="item acc" data-action="new-group" style="border-radius:12px;margin-bottom:10px;background:var(--field)">👥 Novo grupo</button>' }),
    'new-group': () => { closeSheet(true); setTimeout(newGroupFlow, 30); },
    'share-invite': shareInvite,
    'close-chat': () => { if (history.state?.chat) { S.skipPop = true; history.back(); } closeChat(); },
    'chat-info': chatInfo,
    'info-search': searchInChat,
    'call-audio': () => { closeSheet(true); startCall('audio'); },
    'call-video': () => { closeSheet(true); startCall('video'); },
    'call-accept': acceptCall,
    'call-reject': rejectCall,
    'call-hangup': hangup,
    'call-mute': toggleMute,
    'call-camera': toggleCamera,
    'call-flip': flipCamera,
    'call-speaker': toggleSpeaker,
    'call-minimize': () => { $('#callScreen').classList.add('hidden'); $('#callPill').classList.remove('hidden'); },
    'call-restore': () => { $('#callScreen').classList.remove('hidden'); $('#callPill').classList.add('hidden'); },
    'attach': attachMenu,
    'camera': () => { $('#fileCamera').value = ''; $('#fileCamera').click(); },
    'emoji': emojiPanel,
    'cancel-reply': () => { if (S.editing) { S.editing = null; $('#msgInput').value = ''; autoSize(); updateSendBtn(); } S.replyTo = null; updateReplyBar(); },
    'rec-cancel': () => stopRecording(false),
    'rec-send': () => stopRecording(true),
    'install': showInstall,
    'dismiss-install': () => { store.set('hello.installDismissed', '1'); refreshInstall(); },
  };
  actions[a]?.();
});

function attachMenu() {
  openSheet(`<div class="sheet-head"><span style="min-width:64px"></span><h3>Enviar</h3><button class="link" data-close>Cancelar</button></div>
    <div class="sheet-body"><div class="group">
      <button class="item" id="atMedia">🖼 <span class="grow">Fotos e vídeos</span></button>
      <button class="item" id="atCam">📷 <span class="grow">Câmera</span></button>
      <button class="item" id="atDoc">📄 <span class="grow">Documento</span></button>
      <button class="item" id="atAudio">🎤 <span class="grow">Gravar áudio</span></button>
    </div></div>`, sh => {
    sh.querySelector('#atMedia').onclick = () => { closeSheet(true); $('#fileMedia').value = ''; $('#fileMedia').click(); };
    sh.querySelector('#atCam').onclick = () => { closeSheet(true); $('#fileCamera').value = ''; $('#fileCamera').click(); };
    sh.querySelector('#atDoc').onclick = () => { closeSheet(true); $('#fileDoc').value = ''; $('#fileDoc').click(); };
    sh.querySelector('#atAudio').onclick = () => { closeSheet(true); startRecording(); };
  });
}
for (const id of ['#fileMedia', '#fileCamera']) $(id).addEventListener('change', e => [...e.target.files].slice(0, 10).forEach(f => sendFile(f)));
$('#fileDoc').addEventListener('change', e => [...e.target.files].slice(0, 10).forEach(f => sendFile(f, 'file')));

function switchTab(name) {
  $$('.tab').forEach(t => t.classList.toggle('active', t.dataset.tab === name));
  $$('.tab-page').forEach(p => p.classList.toggle('active', p.dataset.page === name));
  if (name === 'calls') { S.missedSeen = Date.now(); store.set('hello.missedSeen', S.missedSeen); loadCalls(); }
  if (name === 'settings') renderSettings();
}

const input = $('#msgInput');
input.addEventListener('input', () => {
  autoSize(); updateSendBtn();
  if (S.current) store.set('hello.draft.' + S.current, input.value || null);
  if (input.value.trim()) sendTyping(true); else sendTyping(false);
});
input.addEventListener('keydown', e => {
  if (e.key === 'Enter' && !e.shiftKey && !e.isComposing && matchMedia('(pointer: fine)').matches) { e.preventDefault(); sendText(); }
  if (e.key === 'Escape') { S.replyTo = null; S.editing = null; updateReplyBar(); }
});
$('#sendBtn').addEventListener('click', () => { if (input.value.trim()) sendText(); else startRecording(); });
$('#chatSearch').addEventListener('input', e => { S.q = e.target.value; renderChatList(); });

const box = $('#messages');
box.addEventListener('scroll', () => { if (box.scrollTop < 80) loadOlder(); updateScrollBtn(); }, { passive: true });
$('#scrollDown').addEventListener('click', () => { box.scrollTo({ top: box.scrollHeight, behavior: 'smooth' }); $('#scrollBadge').textContent = ''; $('#scrollBadge').classList.add('hidden'); });

// menu de contexto: clique direito ou toque longo
box.addEventListener('contextmenu', e => {
  const m = e.target.closest('.msg'); if (!m || e.target.closest('a,video')) return;
  e.preventDefault(); msgMenu(m.dataset.id, e.clientX, e.clientY);
});
let lpTimer, lpStart;
box.addEventListener('touchstart', e => {
  const m = e.target.closest('.msg'); if (!m || e.target.closest('a,video,.play,.track')) return;
  const t = e.touches[0]; lpStart = { x: t.clientX, y: t.clientY };
  lpTimer = setTimeout(() => { navigator.vibrate?.(15); msgMenu(m.dataset.id, lpStart.x - 100, lpStart.y + 10); }, 450);
}, { passive: true });
box.addEventListener('touchmove', e => { const t = e.touches[0]; if (lpStart && Math.hypot(t.clientX - lpStart.x, t.clientY - lpStart.y) > 10) clearTimeout(lpTimer); }, { passive: true });
box.addEventListener('touchend', () => clearTimeout(lpTimer));
// duplo clique responde (computador)
box.addEventListener('dblclick', e => {
  const el = e.target.closest('.msg'); if (!el || e.target.closest('.text')) return;
  const m = (S.msgs.get(S.current) || []).find(x => x.id === el.dataset.id);
  if (m && !m.pending && !m.deleted) { S.replyTo = { id: m.id, senderId: m.senderId, type: m.type, body: m.body }; updateReplyBar(); input.focus(); }
});
// arrastar e soltar arquivos (computador)
$('#chatPane').addEventListener('dragover', e => { if (S.current) e.preventDefault(); });
$('#chatPane').addEventListener('drop', e => { if (!S.current) return; e.preventDefault(); [...e.dataTransfer.files].slice(0, 10).forEach(f => sendFile(f)); });
// colar imagem
input.addEventListener('paste', e => { const f = [...(e.clipboardData?.files || [])]; if (f.length) { e.preventDefault(); f.slice(0, 10).forEach(x => sendFile(x)); } });

document.addEventListener('keydown', e => { if (e.key === 'Escape') { closeSheet(); closeLightbox(); hideCtx(); } });
document.addEventListener('visibilitychange', () => {
  if (!document.hidden) { markRead(); if (S.socket && !S.socket.connected) S.socket.connect(); }
  else sendTyping(false);
});
setInterval(() => { if (S.me) { renderChatList(); if (S.current) renderThreadHead(); } }, 60000);

// mensagens vindas do service worker (clique em notificação)
navigator.serviceWorker?.addEventListener('message', e => {
  if (e.data?.type === 'open-chat' && S.chats.has(e.data.chatId)) { switchTab('chats'); openChat(e.data.chatId); }
});

// service worker
if ('serviceWorker' in navigator) navigator.serviceWorker.register('/sw.js').catch(() => {});

boot();
})();
