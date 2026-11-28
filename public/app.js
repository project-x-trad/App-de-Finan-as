/* Hello — cliente (visual Órbita) */
(() => {
'use strict';

// ================= utilidades =================
const $ = s => document.querySelector(s);
const $$ = s => [...document.querySelectorAll(s)];
const esc = s => String(s ?? '').replace(/[&<>"']/g, c => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]));
const store = {
  get(k) { try { return localStorage.getItem(k); } catch { return null; } },
  set(k, v) { try { v == null ? localStorage.removeItem(k) : localStorage.setItem(k, v); } catch {} },
};
const GRADS = [['#5AC8FA', '#007AFF'], ['#FF9F0A', '#FF375F'], ['#30D158', '#0A84FF'], ['#BF5AF2', '#5E5CE6'], ['#FF6482', '#BF5AF2'], ['#64D2FF', '#5E5CE6'], ['#FFD60A', '#FF9F0A'], ['#32D74B', '#28A745']];
const gradFor = id => { let h = 0; for (const c of String(id)) h = (h * 31 + c.charCodeAt(0)) >>> 0; return GRADS[h % GRADS.length]; };
const initials = n => String(n || '?').trim().split(/\s+/).slice(0, 2).map(w => w[0]).join('').toUpperCase() || '?';
const mediaUrl = id => '/media/' + encodeURIComponent(id);
const pad = n => String(n).padStart(2, '0');
const fmtTime = t => { const d = new Date(t); return pad(d.getHours()) + ':' + pad(d.getMinutes()); };
const fmtDur = s => { s = Math.max(0, Math.round(s || 0)); const h = Math.floor(s / 3600), m = Math.floor(s % 3600 / 60); return (h ? h + ':' + pad(m) : m) + ':' + pad(s % 60); };
const fmtSize = b => b >= 1073741824 ? (b / 1073741824).toFixed(1).replace('.', ',') + ' GB' : b >= 1048576 ? (b / 1048576).toFixed(1).replace('.', ',') + ' MB' : Math.max(1, Math.round(b / 1024)) + ' KB';
const sameDay = (a, b) => new Date(a).toDateString() === new Date(b).toDateString();
const WEEK = ['Domingo', 'Segunda', 'Terça', 'Quarta', 'Quinta', 'Sexta', 'Sábado'];
function fmtDay(t) {
  const d = new Date(t), today = new Date();
  if (sameDay(t, today)) return 'Hoje';
  if (sameDay(t, Date.now() - 864e5)) return 'Ontem';
  if (Date.now() - t < 6 * 864e5) return WEEK[d.getDay()];
  return d.toLocaleDateString('pt-BR', { day: '2-digit', month: 'long', year: d.getFullYear() === today.getFullYear() ? undefined : 'numeric' });
}
function fmtListTime(t) {
  if (!t) return '';
  if (Date.now() - t < 60e3) return 'Agora';
  if (sameDay(t, Date.now())) return fmtTime(t);
  if (sameDay(t, Date.now() - 864e5)) return 'Ontem';
  if (Date.now() - t < 6 * 864e5) return WEEK[new Date(t).getDay()];
  return new Date(t).toLocaleDateString('pt-BR', { day: '2-digit', month: '2-digit', year: '2-digit' });
}
function fmtLastSeen(t) {
  if (!t) return 'Offline';
  if (sameDay(t, Date.now())) return 'Visto hoje às ' + fmtTime(t);
  if (sameDay(t, Date.now() - 864e5)) return 'Visto ontem às ' + fmtTime(t);
  return 'Visto em ' + new Date(t).toLocaleDateString('pt-BR') + ' às ' + fmtTime(t);
}
const linkify = text => esc(text).replace(/\bhttps?:\/\/[^\s<]+[^\s<.,;:!?)"'\]]/g, u => `<a href="${u}" target="_blank" rel="noopener noreferrer">${u}</a>`);
const isOnlyEmoji = s => s && s.length <= 12 && /^(\p{Extended_Pictographic}|\p{Emoji_Component}|‍|️|\s)+$/u.test(s) && !/^[\d#*\s]+$/.test(s);
const safeJSON = s => { try { return JSON.parse(s) || {}; } catch { return {}; } };

const SVG = {
  check: '<svg width="15" height="15" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><polyline points="20 6 9 17 4 12"></polyline></svg>',
  dcheck: '<svg width="17" height="15" viewBox="0 0 28 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round" stroke-linejoin="round"><polyline points="18 6 7 17 2 12"></polyline><polyline points="26 6 15 17 13.5 15.5"></polyline></svg>',
  clock: '<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.4" stroke-linecap="round"><circle cx="12" cy="12" r="9"></circle><polyline points="12 7 12 12 15 14"></polyline></svg>',
  pin: '<svg width="13" height="13" viewBox="0 0 24 24" fill="currentColor"><path d="M16 3v2h-1v6l2 3v2h-4v5l-1 1-1-1v-5H7v-2l2-3V5H8V3h8Z"/></svg>',
  mute: '<svg width="14" height="14" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><polygon points="11 5 6 9 2 9 2 15 6 15 11 19 11 5"></polygon><line x1="23" y1="9" x2="17" y2="15"></line><line x1="17" y1="9" x2="23" y2="15"></line></svg>',
  phone: '<svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><path d="M22 16.92v3a2 2 0 0 1-2.18 2 19.8 19.8 0 0 1-8.63-3.07 19.5 19.5 0 0 1-6-6A19.8 19.8 0 0 1 2.12 4.18 2 2 0 0 1 4.11 2h3a2 2 0 0 1 2 1.72c.13.96.36 1.9.7 2.81a2 2 0 0 1-.45 2.11L8.09 9.91a16 16 0 0 0 6 6l1.27-1.27a2 2 0 0 1 2.11-.45c.91.34 1.85.57 2.81.7A2 2 0 0 1 22 16.92z"></path></svg>',
  video: '<svg width="18" height="18" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.1" stroke-linecap="round" stroke-linejoin="round"><polygon points="23 7 16 12 23 17 23 7"></polygon><rect x="1" y="5" width="15" height="14" rx="3"></rect></svg>',
  play: '<svg width="14" height="14" viewBox="0 0 24 24" fill="currentColor"><path d="M7 4v16l13-8z"/></svg>',
  pause: '<svg width="14" height="14" viewBox="0 0 24 24" fill="currentColor"><path d="M6 4h4v16H6zM14 4h4v16h-4z"/></svg>',
  inArrow: '<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><line x1="17" y1="7" x2="7" y2="17"></line><polyline points="17 17 7 17 7 7"></polyline></svg>',
  outArrow: '<svg width="13" height="13" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.6" stroke-linecap="round" stroke-linejoin="round"><line x1="7" y1="17" x2="17" y2="7"></line><polyline points="7 7 17 7 17 17"></polyline></svg>',
  search: '<svg width="20" height="20" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round" stroke-linejoin="round"><circle cx="11" cy="11" r="8"></circle><line x1="21" y1="21" x2="16.65" y2="16.65"></line></svg>',
  moon: '<path d="M21 12.79A9 9 0 1 1 11.21 3 7 7 0 0 0 21 12.79z"></path>',
  sun: '<circle cx="12" cy="12" r="5"></circle><line x1="12" y1="1" x2="12" y2="3"></line><line x1="12" y1="21" x2="12" y2="23"></line><line x1="4.22" y1="4.22" x2="5.64" y2="5.64"></line><line x1="18.36" y1="18.36" x2="19.78" y2="19.78"></line><line x1="1" y1="12" x2="3" y2="12"></line><line x1="21" y1="12" x2="23" y2="12"></line>',
};

// ================= estado =================
const S = {
  token: store.get('hello.token'),
  me: null,
  chats: new Map(),
  msgs: new Map(),
  full: new Set(),
  current: null,
  typing: new Map(),
  filter: 'chats',
  view: 'mensagens',
  q: '',
  people: [],
  replyTo: null,
  editing: null,
  socket: null,
  seq: 0,
  installEvt: null,
  calls: [],
  radar: [],
  geo: null,
  missedSeen: Number(store.get('hello.missedSeen') || 0),
};

// ================= API =================
async function api(path, opts = {}) {
  const res = await fetch('/api' + path, {
    method: opts.method || (opts.body ? 'POST' : 'GET'),
    headers: { ...(opts.body ? { 'Content-Type': 'application/json' } : {}), ...(S.token ? { Authorization: 'Bearer ' + S.token } : {}) },
    body: opts.body ? JSON.stringify(opts.body) : undefined,
  });
  let data = null;
  try { data = await res.json(); } catch {}
  if (res.status === 401 && S.token && !/^\/(login|register)/.test(path)) { logout(true); throw new Error('Sessão expirada.'); }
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

// ================= toast & sons =================
function showToast(msg, onClick) {
  const t = $('#appleToast');
  t.textContent = msg;
  t.style.pointerEvents = onClick ? 'auto' : 'none';
  t.style.cursor = onClick ? 'pointer' : '';
  t.onclick = () => { t.classList.remove('show'); onClick?.(); };
  t.classList.add('show');
  clearTimeout(window._toastTimer);
  window._toastTimer = setTimeout(() => t.classList.remove('show'), onClick ? 3600 : 2400);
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
const soundsOn = () => store.get('hello.mute') !== '1';
const sounds = { message: () => soundsOn() && beep([880, 1320], 0.09), sent: () => soundsOn() && beep([660], 0.05, 0, 0.05) };
let ringTimer = null;
function startRing(kind) {
  stopRing();
  const play = () => kind === 'in' ? beep([523, 659, 784, 659], 0.16, 0.02, 0.18) : beep([440, 480], 0.9, 0, 0.06);
  play(); ringTimer = setInterval(play, kind === 'in' ? 1600 : 3000);
  if (kind === 'in' && navigator.vibrate) navigator.vibrate([400, 200, 400, 200, 400]);
}
function stopRing() { clearInterval(ringTimer); ringTimer = null; try { navigator.vibrate?.(0); } catch {} }

// ================= tema (igual ao original: body.dark) =================
function systemDark() { return matchMedia('(prefers-color-scheme: dark)').matches; }
function applyTheme() {
  const t = store.get('hello.theme');
  const dark = t ? t === 'dark' : systemDark();
  document.body.classList.toggle('dark', dark);
  $('#themeIconSvg').innerHTML = dark ? SVG.sun : SVG.moon;
  $('#appearanceDarkSwitch').classList.toggle('on', dark);
  $('#appearanceSystemSwitch').classList.toggle('on', !t);
  $('#themeColorMeta').setAttribute('content', dark ? '#06080D' : '#F2F4F8');
}
function toggleTheme() { store.set('hello.theme', document.body.classList.contains('dark') ? 'light' : 'dark'); applyTheme(); }
matchMedia('(prefers-color-scheme: dark)').addEventListener?.('change', applyTheme);
applyTheme();

// ================= avatares =================
function avatarInner(e) {
  if (e?.avatar) return `<img src="${esc(mediaUrl(e.avatar))}" alt="" loading="lazy" />`;
  const [c1, c2] = gradFor(e?.id || e?.name || '?');
  return `<div class="initials-orb" style="--c1:${c1};--c2:${c2}">${esc(initials(e?.name))}</div>`;
}
const otherMember = chat => chat.members.find(m => m.id !== S.me.id) || chat.members[0];
const isGroupish = chat => chat.type !== 'dm';
function chatTitle(chat) { return isGroupish(chat) ? (chat.name || 'Grupo') : (otherMember(chat)?.name || 'Contato'); }
function chatEntity(chat) {
  if (isGroupish(chat)) return { id: chat.id, name: chat.name, avatar: chat.avatar };
  const o = otherMember(chat); return { id: o.id, name: o.name, avatar: o.avatar, online: o.online };
}
function chatAvatarHTML(chat) {
  if (isGroupish(chat) && !chat.avatar) {
    const ms = chat.members.filter(m => !m.left && m.id !== S.me.id).slice(0, 2);
    const a = ms[0] || S.me, b = ms[1] || S.me;
    return `<div class="group-collage">${avatarInner(a)}${avatarInner(b)}</div>`;
  }
  return avatarInner(chatEntity(chat));
}
function memberName(chat, userId) {
  if (userId === S.me.id) return 'Você';
  return chat?.members.find(m => m.id === userId)?.name || 'Alguém';
}

// ================= textos de mensagens =================
function callLabel(status, outgoing, kind, group) {
  const k = (kind === 'video' ? 'Chamada de vídeo' : 'Chamada de voz') + (group ? ' em grupo' : '');
  if (status === 'missed') return outgoing ? k + ' sem resposta' : k + ' perdida';
  if (status === 'declined') return k + ' recusada';
  if (status === 'cancelled') return outgoing ? k + ' cancelada' : k + ' perdida';
  if (status === 'busy') return 'Ocupado';
  return k;
}
function msgPreview(m, chat) {
  if (!m) return '';
  if (m.deleted) return '🚫 Mensagem apagada';
  if (m.type === 'system') return m.body;
  if (m.type === 'nudge') return '📳 ' + (m.senderId === S.me.id ? 'Você chamou a atenção' : (chat ? memberName(chat, m.senderId).split(' ')[0] : 'Alguém') + ' chamou sua atenção!');
  let p = { text: m.body, image: '📷 Foto', video: '🎥 Vídeo', audio: '🎤 Mensagem de voz', file: '📄 ' + (m.mediaName || 'Documento'), sticker: '💟 Figurinha' }[m.type] || '';
  if (m.type === 'call') { const b = safeJSON(m.body); p = (b.kind === 'video' ? '🎥 ' : '📞 ') + callLabel(b.status, m.senderId === S.me.id, b.kind, b.people > 2); }
  if ((m.type === 'image' || m.type === 'video') && m.body) p += ' ' + m.body;
  if (chat && isGroupish(chat) && m.senderId && m.type !== 'call') p = (m.senderId === S.me.id ? 'Você' : memberName(chat, m.senderId).split(' ')[0]) + ': ' + p;
  return p;
}
function msgStatus(chat, m) {
  if (m.pending) return 0;
  const others = chat.members.filter(x => x.id !== S.me.id && !x.left);
  if (!others.length) return 1;
  if (others.every(x => x.lastRead >= m.createdAt)) return 3;
  if (others.every(x => x.lastDelivered >= m.createdAt)) return 2;
  return 1;
}
const tickHTML = st => st === 0 ? `<span class="tick">${SVG.clock}</span>` : st === 1 ? `<span class="tick">${SVG.check}</span>` : `<span class="tick${st === 3 ? ' read' : ''}">${SVG.dcheck}</span>`;
const chatTime = c => c.lastMessage?.createdAt || c.createdAt;
function typingText(chatId) {
  const map = S.typing.get(chatId);
  if (!map || !map.size) return '';
  const chat = S.chats.get(chatId);
  const [uidT, info] = [...map.entries()][0];
  const verb = info.kind === 'audio' ? 'gravando áudio…' : 'digitando…';
  if (chat && isGroupish(chat)) return memberName(chat, uidT).split(' ')[0] + ' está ' + verb;
  return verb[0].toUpperCase() + verb.slice(1);
}

// ================= cabeçalho do usuário =================
function renderHero() {
  const me = S.me; if (!me) return;
  $('#heroUserAvatar').innerHTML = avatarInner(me) + '<span class="user-hero-status-dot"></span>';
  $('#heroUserName').textContent = me.name;
  $('#heroUserHandle').textContent = '@' + me.username + ' · ' + (S.socket?.connected ? 'Disponível' : 'Conectando…');
  $('#profileRing').innerHTML = avatarInner(me);
  $('#profileDisplayName').textContent = me.name;
  $('#profileDisplayBio').textContent = me.about || '';
  $('#inputEditName').value = me.name;
  $('#inputEditBio').value = me.about || '';
  $('#inputUsername').value = '@' + me.username;
  $('#radarVisibleSwitch').classList.toggle('on', me.radarVisible !== false);
  $('#receiptsSwitch').classList.toggle('on', me.readReceipts !== false);
  $('#soundSwitch').classList.toggle('on', soundsOn());
  const n = 'Notification' in window ? Notification.permission : 'unsupported';
  $('#notifSwitch').classList.toggle('on', n === 'granted');
  $('#notifState').textContent = n === 'granted' ? 'Ativadas neste aparelho' : n === 'denied' ? 'Bloqueadas nas configurações do navegador' : n === 'unsupported' ? (isIOS() && !isStandalone() ? 'No iPhone, instale o app primeiro' : 'Não suportado aqui') : 'Toque para ativar';
}

// ================= lista de conversas =================
function setChatFilter(filter) {
  S.filter = filter;
  $$('[data-filter]').forEach(b => b.classList.toggle('active', b.dataset.filter === filter));
  $('#dragHint').textContent = filter === 'calls' ? 'Toque no ícone para ligar de volta' : 'Arraste a bolinha da foto sobre outro contato para criar grupo';
  if (filter === 'calls') { S.missedSeen = Date.now(); store.set('hello.missedSeen', S.missedSeen); loadCalls(); }
  renderChatList();
}

function chatRowHTML(c) {
  const lm = c.lastMessage;
  const typing = typingText(c.id);
  const mine = lm && lm.senderId === S.me.id && !['system', 'call'].includes(lm.type) && !lm.deleted;
  const anyOnline = isGroupish(c) ? c.members.some(m => m.id !== S.me.id && m.online && !m.left) : otherMember(c)?.online;
  const presence = ['presence-badge', anyOnline ? '' : 'offline', c.unread ? 'has-unread' : ''].filter(Boolean).join(' ');
  return `
    <div class="chat-row ${c.unread ? 'unread' : ''}" data-id="${esc(c.id)}" data-type="${c.type === 'dm' ? 'chat' : 'group'}">
      <div class="avatar-ring-frame">${chatAvatarHTML(c)}<span class="${presence}"></span></div>
      <div class="chat-info">
        <div class="chat-top-line">
          <span class="chat-name">${esc(chatTitle(c))}</span>
          <span class="chat-time">${fmtListTime(chatTime(c))}</span>
        </div>
        <div class="chat-preview${typing ? ' typing' : ''}">
          ${!typing && mine ? tickHTML(msgStatus(c, lm)) : ''}
          <span class="pv">${esc(typing || msgPreview(lm, c) || (c.type === 'room' ? 'Rodinha do radar · ' + (c.intent || '') : isGroupish(c) ? 'Grupo criado' : 'Diga olá 👋'))}</span>
          <span class="chat-flags">${c.me.muted ? SVG.mute : ''}${c.me.pinned ? SVG.pin : ''}${c.unread ? `<span class="unread-count${c.me.muted ? ' muted' : ''}">${c.unread}</span>` : ''}</span>
        </div>
      </div>
    </div>`;
}

function updateBadges() {
  const totalUnread = [...S.chats.values()].filter(c => c.unread && !c.me.muted).length;
  $('#msgDot').hidden = !totalUnread || S.view === 'mensagens';
  document.title = totalUnread ? `(${totalUnread}) Hello` : 'Hello — Mensageiro';
  try { totalUnread ? navigator.setAppBadge?.(totalUnread) : navigator.clearAppBadge?.(); } catch {}
  const missed = S.calls.filter(c => !c.outgoing && c.status !== 'completed' && c.startedAt > S.missedSeen).length;
  $('#callDot').hidden = !missed || S.filter === 'calls';
}

function renderChatList() {
  if (!S.me) return;
  updateBadges();
  const box = $('#chatListContainer');
  if (S.filter === 'calls') return renderCalls();
  const q = S.q.trim().toLowerCase();
  let chats = [...S.chats.values()].filter(c => {
    if (S.filter === 'chats') return c.type === 'dm' && (c.lastMessage || c.id === S.current);
    return c.type === 'group' || (c.type === 'room' && (c.me.saved || c.createdBy === S.me.id) && !c.me.left);
  });
  if (q) chats = chats.filter(c => chatTitle(c).toLowerCase().includes(q) || (c.lastMessage?.body || '').toLowerCase().includes(q));
  chats.sort((a, b) => (b.me.pinned - a.me.pinned) || chatTime(b) - chatTime(a));
  let html = chats.map(chatRowHTML).join('');
  if (q && S.people.length) {
    html += `<div class="list-section">Pessoas no Hello</div>` + S.people.map(u => `
      <div class="chat-row" data-person="${esc(u.id)}">
        <div class="avatar-ring-frame">${avatarInner(u)}<span class="presence-badge ${u.online ? '' : 'offline'}"></span></div>
        <div class="chat-info"><div class="chat-top-line"><span class="chat-name">${esc(u.name)}</span><span class="chat-time">@${esc(u.username)}</span></div>
        <div class="chat-preview"><span class="pv">${esc(u.about || '')}</span></div></div>
      </div>`).join('');
  }
  if (!chats.length && !(q && S.people.length)) {
    html = q ? `<div class="list-empty">Nada encontrado para “${esc(S.q)}”.</div>`
      : S.filter === 'groups'
        ? `<div class="list-empty">Nenhum grupo ainda.<br>Arraste a foto de um contato sobre outro, ou crie um grupo novo.<br><button class="apple-primary-btn" data-action="new-group">Novo Grupo</button></div>`
        : `<div class="list-empty">Nenhuma conversa ainda.<br>Encontre amigos pelo nome de usuário ou envie seu link de convite.<br><button class="apple-primary-btn" data-action="new-chat">Iniciar conversa</button><button class="apple-secondary-btn" data-action="share-invite">Convidar amigos</button></div>`;
  }
  if (!isStandalone() && store.get('hello.installDismissed') !== '1' && S.filter === 'chats' && !q) {
    html += `<div class="install-glass-card"><span>📲 Instale o Hello no seu aparelho</span><button class="save-group-pill" data-action="install">Instalar</button><button class="search-clear-btn" style="display:flex" data-action="dismiss-install">✕</button></div>`;
  }
  box.innerHTML = html;
}

// ================= histórico de chamadas =================
async function loadCalls() {
  if (!S.me) return;
  try { S.calls = await api('/calls'); } catch { return; }
  updateBadges();
  if (S.filter === 'calls') renderCalls();
}
function renderCalls() {
  const box = $('#chatListContainer');
  let calls = S.calls;
  const q = S.q.trim().toLowerCase();
  if (q) calls = calls.filter(c => (c.other?.name || '').toLowerCase().includes(q));
  if (!calls.length) { box.innerHTML = `<div class="list-empty">Nenhuma chamada ainda.<br>Abra uma conversa e toque em 📞 ou 🎥 para ligar. É grátis.</div>`; return; }
  box.innerHTML = calls.map(c => {
    const bad = c.status !== 'completed' && !c.outgoing;
    const dur = c.answeredAt && c.endedAt ? ' · ' + fmtDur((c.endedAt - c.answeredAt) / 1000) : '';
    return `<div class="chat-row" data-chatopen="${esc(c.chatId)}">
      <div class="avatar-ring-frame">${avatarInner(c.other)}<span class="presence-badge ${c.other?.online ? '' : 'offline'}"></span></div>
      <div class="chat-info">
        <div class="chat-top-line"><span class="chat-name" style="${bad ? 'color:#FF3B30' : ''}">${esc(c.other?.name || 'Contato')}</span><span class="chat-time">${fmtListTime(c.startedAt)}</span></div>
        <div class="chat-preview"><span class="${bad ? 'miss' : ''}">${c.outgoing ? SVG.outArrow : SVG.inArrow}</span><span class="pv">${esc(callLabel(c.status, c.outgoing, c.kind, c.group))} · ${fmtTime(c.startedAt)}${dur}</span></div>
      </div>
      <button class="call-row-icon" data-callagain="${esc(c.chatId)}" data-kind="${c.kind}" aria-label="Ligar">${c.kind === 'video' ? SVG.video : SVG.phone}</button>
    </div>`;
  }).join('');
}

// ================= arrastar foto sobre outra = criar grupo (como no original) =================
const drag = { active: false, sourceId: null, targetId: null, startX: 0, startY: 0, moved: false, timer: null, suppressClick: false };
function dragBegin(row, x, y) {
  const c = S.chats.get(row.dataset.id); if (!c) return;
  drag.active = true;
  $('#dragGhostInner').innerHTML = avatarInner(chatEntity(c));
  $('#dragGhostInner').style.cssText = 'width:100%;height:100%;border-radius:50%;overflow:hidden';
  const g = $('#dragAvatarGhost'); g.style.display = 'block'; g.style.left = x + 'px'; g.style.top = y + 'px';
  row.classList.add('dragging-source');
  navigator.vibrate?.(18);
}
function dragMove(x, y) {
  const g = $('#dragAvatarGhost'); g.style.left = x + 'px'; g.style.top = y + 'px';
  let hovered = null;
  $$('.chat-row[data-id]').forEach(cand => {
    cand.classList.remove('drop-target');
    if (cand.dataset.id === drag.sourceId || cand.dataset.type !== 'chat') return;
    const r = cand.getBoundingClientRect();
    if (x >= r.left && x <= r.right && y >= r.top && y <= r.bottom) { hovered = cand.dataset.id; cand.classList.add('drop-target'); }
  });
  drag.targetId = hovered;
}
function dragEnd() {
  if (drag.active) {
    $('#dragAvatarGhost').style.display = 'none';
    $$('.chat-row').forEach(r => r.classList.remove('dragging-source', 'drop-target'));
    if (drag.sourceId && drag.targetId) openGroupSheet(drag.sourceId, drag.targetId);
    drag.suppressClick = true; setTimeout(() => drag.suppressClick = false, 50);
  }
  clearTimeout(drag.timer);
  Object.assign(drag, { active: false, sourceId: null, targetId: null, moved: false });
}
const list = $('#chatListContainer');
list.addEventListener('pointerdown', e => {
  if (e.pointerType === 'touch' || (e.button !== undefined && e.button !== 0)) return;
  const row = e.target.closest('.chat-row[data-type="chat"]'); if (!row) return;
  Object.assign(drag, { startX: e.clientX, startY: e.clientY, moved: false, sourceId: row.dataset.id, targetId: null });
});
window.addEventListener('pointermove', e => {
  if (e.pointerType === 'touch' || !drag.sourceId) return;
  if (!drag.active && Math.hypot(e.clientX - drag.startX, e.clientY - drag.startY) > 10) {
    const row = $(`.chat-row[data-id="${CSS.escape(drag.sourceId)}"]`); if (row) dragBegin(row, e.clientX, e.clientY);
  }
  if (drag.active) dragMove(e.clientX, e.clientY);
});
window.addEventListener('pointerup', e => { if (e.pointerType !== 'touch') dragEnd(); });
// toque: segure a foto por um instante e arraste
list.addEventListener('touchstart', e => {
  const row = e.target.closest('.chat-row[data-type="chat"]'); if (!row) return;
  const t = e.touches[0];
  Object.assign(drag, { startX: t.clientX, startY: t.clientY, moved: false, sourceId: row.dataset.id, targetId: null });
  clearTimeout(drag.timer);
  drag.timer = setTimeout(() => { if (!drag.moved) dragBegin(row, drag.startX, drag.startY); }, 380);
}, { passive: true });
list.addEventListener('touchmove', e => {
  const t = e.touches[0];
  if (drag.active) { e.preventDefault(); dragMove(t.clientX, t.clientY); return; }
  if (Math.hypot(t.clientX - drag.startX, t.clientY - drag.startY) > 8) { drag.moved = true; clearTimeout(drag.timer); }
}, { passive: false });
list.addEventListener('touchend', () => dragEnd());
list.addEventListener('touchcancel', () => dragEnd());
list.addEventListener('contextmenu', e => { if (e.target.closest('.chat-row')) e.preventDefault(); });

function mergeAv(e) { return `<div style="width:64px;height:64px;border-radius:50%;overflow:hidden;border:3px solid var(--bg-base);box-shadow:0 8px 20px rgba(0,0,0,.15)">${avatarInner(e)}</div>`; }
function openGroupSheet(sourceId, targetId) {
  const c1 = S.chats.get(sourceId), c2 = S.chats.get(targetId);
  if (!c1 || !c2) return;
  const u1 = otherMember(c1), u2 = otherMember(c2);
  openSheet(`
    <div class="sheet-grabber"></div>
    <h3 class="sheet-title">Novo Grupo</h3>
    <p class="sheet-sub">${esc(u1.name.split(' ')[0])} + ${esc(u2.name.split(' ')[0])} + Você</p>
    <div class="merged-avatars-preview">${mergeAv(u1)}<div style="margin-left:-16px">${mergeAv(u2)}</div></div>
    <input type="text" class="sheet-input" id="newGroupNameInput" maxlength="50" placeholder="Nome do grupo (ex: Sexta à noite)" value="${esc(u1.name.split(' ')[0] + ' & ' + u2.name.split(' ')[0])}" />
    <button class="apple-primary-btn" id="confirmGroup">Criar Grupo</button>`, sh => {
    sh.querySelector('#confirmGroup').onclick = async () => {
      const title = sh.querySelector('#newGroupNameInput').value.trim() || 'Novo Grupo';
      try {
        const chat = await api('/chats/group', { body: { name: title, memberIds: [u1.id, u2.id] } });
        S.chats.set(chat.id, chat);
        closeSheet(); setChatFilter('groups'); showToast(`Grupo "${title}" criado`);
      } catch (e) { showToast(e.message); }
    };
  });
}

// ================= busca flutuante =================
function toggleSearchPill() {
  const pill = $('#frostedSearchPill');
  pill.classList.toggle('expanded');
  $('#floatingSearchContainer').classList.toggle('searching', pill.classList.contains('expanded'));
  if (pill.classList.contains('expanded')) setTimeout(() => $('#searchInput').focus(), 140);
  else clearSearchPill();
}
let peopleTimer;
function handleSearchInput(val) {
  S.q = val;
  clearTimeout(peopleTimer);
  const q = val.trim();
  if (q.length >= 2 && S.view === 'mensagens' && S.filter !== 'calls') {
    peopleTimer = setTimeout(async () => {
      try {
        const known = new Set([...S.chats.values()].filter(c => c.type === 'dm' && c.lastMessage).map(c => otherMember(c).id));
        S.people = (await api('/users/search?q=' + encodeURIComponent(q))).filter(u => !known.has(u.id));
      } catch { S.people = []; }
      renderChatList();
    }, 260);
  } else S.people = [];
  renderChatList();
  if (S.view === 'conexoes') renderRadarNodes();
}
function clearSearchPill() {
  S.q = ''; S.people = [];
  $('#searchInput').value = '';
  $('#frostedSearchPill').classList.remove('expanded');
  $('#floatingSearchContainer').classList.remove('searching');
  renderChatList();
  if (S.view === 'conexoes') renderRadarNodes();
}
$('#searchInput').addEventListener('input', e => handleSearchInput(e.target.value));

// ================= Mensagens / Conexões =================
function switchMainView(view) {
  S.view = view;
  $('#viewMensagens').classList.toggle('active', view === 'mensagens');
  $('#viewConexoes').classList.toggle('active', view === 'conexoes');
  $('#tabMensagens').classList.toggle('active', view === 'mensagens');
  $('#tabConexoes').classList.toggle('active', view === 'conexoes');
  $('#topSegIndicator').style.transform = view === 'mensagens' ? 'translateX(0%)' : 'translateX(100%)';
  $('#searchInput').placeholder = view === 'mensagens' ? 'Buscar pessoa ou conversa...' : 'Buscar intenção...';
  $('#composePill').hidden = view !== 'mensagens';
  updateBadges();
  if (view === 'conexoes') loadRadar();
}

// ================= radar de Conexões =================
const RADAR_SPOTS = [[24, 23], [78, 26], [79, 72], [22, 74], [50, 13], [50, 88], [8, 49], [92, 49], [36, 40], [64, 60], [64, 38], [36, 62]];
async function loadRadar() {
  try {
    const q = S.geo ? `?lat=${S.geo.lat}&lng=${S.geo.lng}` : '';
    S.radar = await api('/radar' + q);
  } catch { return; }
  renderRadarNodes();
}
function renderRadarNodes() {
  const layer = $('#radarNodesLayer');
  const q = S.q.trim().toLowerCase();
  const mine = S.radar.find(r => r.mine);
  const others = S.radar.filter(r => !r.mine && (!q || r.name.toLowerCase().includes(q) || r.creator.name.toLowerCase().includes(q)));
  $('#radarLiveCount').textContent = `${S.radar.length} ${S.radar.length === 1 ? 'ativa' : 'ativas'} agora`;
  const orb = $('#centerRadarOrb');
  $('#radarCreateBtn').textContent = mine ? '✏️ Editar minha rodinha' : '＋ Criar rodinha';
  if (mine) { orb.innerHTML = avatarInner(S.me); $('#centerRadarLabel').textContent = mine.name; }
  else { orb.innerHTML = '<svg width="26" height="26" viewBox="0 0 24 24" fill="none" stroke="currentColor" stroke-width="2.2" stroke-linecap="round"><line x1="12" y1="5" x2="12" y2="19"></line><line x1="5" y1="12" x2="19" y2="12"></line></svg>'; $('#centerRadarLabel').textContent = 'Criar rodinha'; }
  layer.innerHTML = others.slice(0, RADAR_SPOTS.length).map((room, idx) => {
    const [x, y] = RADAR_SPOTS[idx];
    return `<div class="orbit-node${room.joined ? ' joined' : ''}" style="left:${x}%;top:${y}%;animation-delay:${idx * 0.45}s" data-room="${esc(room.id)}">
      <div class="orbit-photo-circle">${avatarInner(room.creator)}<span class="orbit-count-badge">${room.count}</span></div>
      <span class="orbit-intent-tag">${esc(room.name)}</span>
      <span class="orbit-dist">${esc(room.creator.name.split(' ')[0])}${room.distanceKm != null ? ' · ' + (room.distanceKm < 1 ? Math.round(room.distanceKm * 1000) + ' m' : String(room.distanceKm).replace('.', ',') + ' km') : ''}</span>
    </div>`;
  }).join('') + (!others.length ? `<div class="radar-empty">${q ? 'Nenhuma rodinha com esse nome.' : 'Ninguém no radar agora. Toque em “Criar rodinha” e seja o primeiro.'}</div>` : '');
  $('#radarFoot').innerHTML = S.geo
    ? '📍 Mostrando rodinhas num raio de 50 km de você.'
    : 'Mostrando rodinhas de todos os lugares. <button data-action="radar-geo">Usar minha localização</button> para ver só quem está perto.';
}
function getGeo() {
  return new Promise(res => {
    if (!navigator.geolocation) return res(null);
    navigator.geolocation.getCurrentPosition(p => res({ lat: +p.coords.latitude.toFixed(3), lng: +p.coords.longitude.toFixed(3) }), () => res(null), { timeout: 8000, maximumAge: 600000 });
  });
}
async function enableGeo() {
  const g = await getGeo();
  if (!g) return showToast('Não foi possível obter sua localização.');
  S.geo = g; store.set('hello.geo', '1'); loadRadar();
}
const INTENTS = ['Café & Papo ☕', 'Barzinho hoje 🍻', 'Corrida no parque 🏃', 'Conhecer gente 💬', 'Coworking 💻', 'Futebol ⚽', 'Estudar junto 📚', 'Jogar online 🎮'];
function openIntentSheet() {
  const mine = S.radar.find(r => r.mine);
  let selected = mine?.name || INTENTS[0];
  openSheet(`
    <div class="sheet-grabber"></div>
    <h3 class="sheet-title">Sua Intenção no Radar</h3>
    <p class="sheet-sub" style="margin-bottom:16px">Sua foto aparecerá no centro para pessoas próximas por 6 horas</p>
    <div class="intent-chips-grid">${INTENTS.map(t => `<button class="intent-chip${t === selected ? ' selected' : ''}" data-intent="${esc(t)}">${esc(t)}</button>`).join('')}</div>
    <input class="sheet-input" id="customIntent" maxlength="40" placeholder="Ou escreva a sua (ex: Show hoje 🎸)" value="${INTENTS.includes(selected) ? '' : esc(selected)}" />
    <button class="apple-primary-btn" id="enterRadar">${mine ? 'Atualizar no Radar' : 'Entrar no Radar'}</button>
    ${mine ? '<button class="apple-secondary-btn danger" id="leaveRadar">Sair do Radar</button>' : ''}`, sh => {
    sh.addEventListener('click', e => {
      const chip = e.target.closest('[data-intent]'); if (!chip) return;
      sh.querySelectorAll('.intent-chip').forEach(c => c.classList.remove('selected'));
      chip.classList.add('selected'); selected = chip.dataset.intent; sh.querySelector('#customIntent').value = '';
    });
    sh.querySelector('#enterRadar').onclick = async () => {
      const intent = sh.querySelector('#customIntent').value.trim() || selected;
      const btn = sh.querySelector('#enterRadar'); btn.disabled = true;
      if (!S.geo && store.get('hello.geo') !== 'no') { S.geo = await getGeo(); if (!S.geo) store.set('hello.geo', 'no'); }
      try {
        await api('/radar', { body: { intent, lat: S.geo?.lat ?? null, lng: S.geo?.lng ?? null } });
        closeSheet(); showToast('Você está visível no radar'); loadRadar(); refreshChats();
      } catch (e) { showToast(e.message); btn.disabled = false; }
    };
    const lv = sh.querySelector('#leaveRadar');
    if (lv) lv.onclick = async () => { await api('/radar', { method: 'DELETE' }).catch(e => showToast(e.message)); closeSheet(); showToast('Você saiu do radar'); loadRadar(); };
  });
}
async function openRadarRoom(roomId) {
  try {
    const chat = await api(`/radar/${roomId}/join`, { body: {} });
    S.chats.set(chat.id, chat);
    openThread(chat.id);
  } catch (e) { showToast(e.message); loadRadar(); }
}

// ================= conversa em tela cheia =================
function pushLayer(name) { history.pushState({ layer: name }, ''); }
function popLayerUI() { if (history.state?.layer) { S.skipPop = true; history.back(); } }

async function openThread(chatId, { push = true } = {}) {
  const chat = S.chats.get(chatId);
  if (!chat) return;
  if (S.current && S.current !== chatId) { sendTyping(false); stopRecording(false); closeEmojiPanel(); }
  const wasOpen = $('#threadView').classList.contains('active');
  S.current = chatId;
  S.replyTo = null; S.editing = null; updateReplyBar();
  chat.unread = 0;
  renderChatList();
  renderThreadHead();
  const input = $('#threadInput');
  input.value = store.get('hello.draft.' + chatId) || '';
  autoSize(); updateSendBtn();
  $('#threadView').classList.add('active');
  document.body.classList.add('in-thread');
  autoSize();
  if (push && !wasOpen) pushLayer('thread');
  if (!S.msgs.has(chatId)) {
    $('#messagesStream').innerHTML = '<div class="system-pill">Carregando…</div>';
    try { S.msgs.set(chatId, await api(`/chats/${chatId}/messages?limit=60`)); }
    catch (e) { showToast(e.message); S.msgs.set(chatId, []); }
  }
  if (S.current !== chatId) return;
  renderThreadMessages(true);
  markRead();
  if (matchMedia('(pointer: fine)').matches) input.focus();
}
function closeThreadView() {
  stopRecording(false); sendTyping(false); closeEmojiPanel();
  $('#threadView').classList.remove('active');
  document.body.classList.remove('in-thread');
  S.current = null;
  renderChatList();
  if (S.view === 'conexoes') loadRadar();
}

function renderThreadHead() {
  const chat = S.chats.get(S.current); if (!chat) return;
  $('#threadAvatar').innerHTML = chatAvatarHTML(chat);
  $('#threadTitle').textContent = chatTitle(chat);
  const sub = $('#threadSubtitle');
  const typing = typingText(chat.id);
  sub.classList.toggle('typing', !!typing);
  if (typing) sub.textContent = typing;
  else if (chat.type === 'room') sub.textContent = `${chat.members.filter(m => !m.left).length} na rodinha · Radar`;
  else if (chat.type === 'group') {
    const act = chat.members.filter(m => !m.left);
    const on = act.filter(m => m.online && m.id !== S.me.id).length;
    sub.textContent = `Grupo · ${act.length} pessoas${on ? ` · ${on} online` : ''}`;
  } else {
    const o = otherMember(chat);
    sub.textContent = o.online ? 'Online agora' : fmtLastSeen(o.lastSeen);
  }
  $('#btnAudioCall').hidden = !!chat.me.left; $('#btnVideoCall').hidden = !!chat.me.left;
  const save = $('#saveRadarGroupBtn');
  save.hidden = chat.type !== 'room' || chat.me.left;
  save.textContent = chat.me.saved ? 'Salvo ✓' : 'Salvar Grupo';
  const left = chat.me.left;
  $('#composer').hidden = left || !!REC.rec;
  $('#leftNote').hidden = !left;
}

function bubbleContent(m, chat, out) {
  let inner = '';
  if (m.replyTo) {
    const r = m.replyTo;
    const rText = r.deleted ? 'Mensagem apagada' : r.type === 'text' ? r.body : msgPreview({ ...r, mediaName: '' });
    inner += `<button class="msg-quote" data-jump="${esc(r.id)}"><strong>${esc(memberName(chat, r.senderId))}</strong><span>${esc(rText)}</span></button>`;
  }
  if (m.deleted) return inner + `<span class="msg-text deleted-text">🚫 ${out ? 'Você apagou esta mensagem' : 'Esta mensagem foi apagada'}</span>`;
  const src = m.localUrl || (m.mediaId && mediaUrl(m.mediaId));
  switch (m.type) {
    case 'sticker': inner += `<img class="msg-sticker" src="${esc(stickerSrc(m))}" alt="Figurinha" loading="lazy" />`; return inner;
    case 'image': inner += `<img class="msg-img" src="${esc(src)}" alt="Foto" loading="lazy" data-view="${esc(src)}" data-kind="image" />`; break;
    case 'video': inner += `<video class="msg-video" src="${esc(src)}" controls playsinline preload="metadata"></video>`; break;
    case 'audio': inner += `<div class="voice-note" data-src="${esc(src)}" data-dur="${m.duration || 0}"><button class="voice-play" aria-label="Tocar">${SVG.play}</button><div class="voice-track"><i class="voice-fill"></i></div><small>${fmtDur(m.duration)}</small></div>`; break;
    case 'file': {
      const ext = (m.mediaName || '').split('.').pop().slice(0, 4).toUpperCase() || 'DOC';
      inner += `<a class="msg-file" ${m.mediaId ? `href="${esc(mediaUrl(m.mediaId))}" download="${esc(m.mediaName)}"` : ''}><span class="msg-file-ic">${esc(ext)}</span><span><b>${esc(m.mediaName)}</b><small>${fmtSize(m.mediaSize || 0)}</small></span></a>`;
      break;
    }
    case 'call': {
      const b = safeJSON(m.body);
      const missed = ['missed', 'declined', 'cancelled', 'busy'].includes(b.status) && !out;
      inner += `<button class="call-note${missed ? ' missed' : ''}" data-callback="${b.kind === 'video' ? 'video' : 'audio'}"><span class="call-note-ic">${b.kind === 'video' ? SVG.video : SVG.phone}</span><span><b>${esc(callLabel(b.status, out, b.kind, b.people > 2))}</b><small>${b.status === 'completed' ? fmtDur(m.duration) : 'Toque para ligar de volta'}</small></span></button>`;
      return inner;
    }
    default: inner += `<span class="msg-text${isOnlyEmoji(m.body) && !m.replyTo ? ' big-emoji' : ''}">${linkify(m.body)}</span>`; return inner;
  }
  if (m.body) inner += `<span class="msg-text">${linkify(m.body)}</span>`;
  if (m.uploading != null) inner += `<div class="upload-track"><i style="width:${Math.round(m.uploading * 100)}%"></i></div>`;
  return inner;
}

function stickerSrc(m) { return m.mediaId ? mediaUrl(m.mediaId) : m.localUrl || (/^noto:/.test(m.body || '') ? notoUrl(m.body.slice(5), true) : ''); }
function messageRowHTML(m, prev, chat) {
  if (m.type === 'system') return `<div class="system-pill">${esc(m.body)}</div>`;
  if (m.type === 'nudge') return `<div class="nudge-pill-msg" data-id="${esc(m.id)}">📳 ${m.senderId === S.me.id ? 'Você chamou a atenção' : esc(memberName(chat, m.senderId).split(' ')[0]) + ' chamou sua atenção!'} · ${fmtTime(m.createdAt)}</div>`;
  const out = m.senderId === S.me.id;
  const first = !prev || prev.senderId !== m.senderId || prev.type === 'system' || !sameDay(prev.createdAt, m.createdAt) || m.createdAt - prev.createdAt > 5 * 60e3;
  const reacts = m.reactions || [];
  const emojiOnly = m.type === 'text' && !m.deleted && !m.replyTo && isOnlyEmoji(m.body);
  const media = ['image', 'video'].includes(m.type) && !m.deleted;
  const sticker = m.type === 'sticker' && !m.deleted;
  let chip = '';
  if (reacts.length) {
    const set = [...new Set(reacts.map(r => r.emoji))].slice(0, 3).map(esc).join('');
    chip = `<span class="tapback-chip" data-reacts="${esc(m.id)}">${set}${reacts.length > 1 ? ' ' + reacts.length : ''}</span>`;
  }
  return `<div class="msg-bubble-row ${out ? 'outgoing' : 'incoming'}${first ? '' : ' grouped'}${m.pending ? ' pending' : ''}${m.failed ? ' failed' : ''}${emojiOnly ? ' emoji-only' : ''}${sticker ? ' sticker-row' : ''}" data-id="${esc(m.id)}">
    ${!out && first && isGroupish(chat) ? `<span class="msg-sender-label">${esc(memberName(chat, m.senderId))}</span>` : ''}
    <div class="glass-msg-bubble${media ? ' media' : ''}">${bubbleContent(m, chat, out)}${chip}</div>
    <span class="msg-meta-time">${m.editedAt && !m.deleted ? 'editada · ' : ''}${fmtTime(m.createdAt)}${out && !m.deleted && m.type !== 'call' ? ' ' + tickHTML(msgStatus(chat, m)) : ''}</span>
    ${m.failed ? `<button class="retry-link" data-retry="${esc(m.id)}">Não enviada · tocar para reenviar</button>` : ''}
  </div>`;
}

function renderThreadMessages(scrollBottom = false) {
  const chat = S.chats.get(S.current); if (!chat) return;
  const stream = $('#messagesStream');
  const listM = S.msgs.get(S.current) || [];
  const atBottom = stream.scrollHeight - stream.scrollTop - stream.clientHeight < 120;
  const prevH = stream.scrollHeight, prevTop = stream.scrollTop;
  let html = '';
  if (!S.full.has(S.current) && listM.length >= 60) html += '<div class="load-more-pill">Role para cima para ver mais</div>';
  if (!listM.length) html += `<div class="system-pill">${chat.type === 'room' ? 'Rodinha do radar. Diga oi para a galera 👋' : 'As mensagens ficam salvas na nuvem do Hello. Diga olá! 👋'}</div>`;
  let prev = null;
  for (const m of listM) {
    if (!prev || !sameDay(prev.createdAt, m.createdAt)) html += `<div class="day-pill">${fmtDay(m.createdAt)}</div>`;
    html += messageRowHTML(m, prev, chat);
    prev = m;
  }
  stream.innerHTML = html;
  if (scrollBottom || atBottom) stream.scrollTop = stream.scrollHeight;
  else if (stream._keepFromTop) { stream.scrollTop = stream.scrollHeight - prevH + prevTop; stream._keepFromTop = false; }
  else stream.scrollTop = prevTop;
  updateScrollBtn();
}

function upsertMessage(m) {
  const arr = S.msgs.get(m.chatId); if (!arr) return;
  const iTmp = m.tempId ? arr.findIndex(x => x.id === m.tempId) : -1;
  const iReal = arr.findIndex(x => x.id === m.id);
  const { tempId, ...data } = m;
  if (iTmp >= 0 && iReal >= 0) { arr[iReal] = { ...arr[iReal], localUrl: arr[iTmp].localUrl }; arr.splice(iTmp, 1); return; }
  const i = iReal >= 0 ? iReal : iTmp;
  if (i >= 0) arr[i] = { ...arr[i], ...data, pending: false, failed: false, localUrl: arr[i].localUrl, uploading: undefined, file: undefined };
  else { arr.push(data); arr.sort((a, b) => a.createdAt - b.createdAt); }
}
async function loadOlder() {
  const chatId = S.current;
  const arr = S.msgs.get(chatId);
  if (!arr || !arr.length || S.full.has(chatId) || S.loadingOlder) return;
  S.loadingOlder = true;
  try {
    const older = await api(`/chats/${chatId}/messages?before=${arr[0].createdAt}&limit=60`);
    if (older.length < 60) S.full.add(chatId);
    if (older.length && S.current === chatId) { S.msgs.set(chatId, [...older, ...arr]); $('#messagesStream')._keepFromTop = true; renderThreadMessages(); }
  } catch {} finally { S.loadingOlder = false; }
}
function markRead() {
  const chat = S.chats.get(S.current);
  if (!chat || document.hidden) return;
  const last = (S.msgs.get(S.current) || []).filter(m => !m.pending).at(-1);
  chat.unread = 0;
  if (last && last.senderId !== S.me.id) S.socket?.emit('receipt', { chatId: chat.id, kind: 'read', at: Math.max(last.createdAt, Date.now() - 1000) });
  renderChatList();
}

// ================= envio =================
function addPending(chatId, data) {
  const tempId = 'tmp-' + Date.now() + '-' + (++S.seq);
  const m = { id: tempId, tempId, chatId, senderId: S.me.id, createdAt: Date.now(), pending: true, reactions: [], ...data };
  if (!S.msgs.has(chatId)) S.msgs.set(chatId, []);
  S.msgs.get(chatId).push(m);
  if (S.current === chatId) renderThreadMessages(true);
  return m;
}
async function deliver(m) {
  const chat = S.chats.get(m.chatId);
  try {
    const res = await emit('msg:send', { chatId: m.chatId, type: m.type, body: m.body, mediaId: m.mediaId, duration: m.duration, replyTo: m.replyTo?.id });
    upsertMessage({ ...res.message, tempId: m.id });
    if (chat) chat.lastMessage = res.message;
    sounds.sent();
  } catch (e) { m.pending = false; m.failed = true; showToast(e.message); }
  if (S.current === m.chatId) renderThreadMessages();
  renderChatList();
}
function sendSticker(st) {
  if (!S.current) return;
  const chat = S.chats.get(S.current); if (chat?.me.left) return;
  const m = addPending(S.current, { type: 'sticker', body: st.noto ? 'noto:' + st.noto : null, mediaId: st.mediaId || null, replyTo: S.replyTo ? { ...S.replyTo } : null });
  S.replyTo = null; updateReplyBar();
  deliver(m);
}
async function sendNudge() {
  if (!S.current) return;
  const chat = S.chats.get(S.current); if (!chat || chat.me.left) return;
  try { await emit('msg:send', { chatId: S.current, type: 'nudge' }); shakeScreen(false); }
  catch (e) { showToast(e.message); }
}
function shakeScreen(strong) {
  const el = $('#threadView').classList.contains('active') ? $('#threadView') : $('#appShell');
  el.classList.remove('shake'); void el.offsetWidth; el.classList.add('shake');
  setTimeout(() => el.classList.remove('shake'), 800);
  if (strong) {
    try { navigator.vibrate?.([120, 60, 120, 60, 260]); } catch {}
    if (soundsOn()) { try { const c = audioCtx(); let t = c.currentTime; for (let i = 0; i < 6; i++) { const o = c.createOscillator(), g = c.createGain(); o.type = 'square'; o.frequency.value = i % 2 ? 140 : 180; g.gain.setValueAtTime(0.06, t); g.gain.exponentialRampToValueAtTime(0.001, t + 0.1); o.connect(g).connect(c.destination); o.start(t); o.stop(t + 0.11); t += 0.11; } } catch {} }
  }
}
function sendThreadMessage() {
  const input = $('#threadInput');
  const text = input.value.trim();
  if (!text || !S.current) return;
  if (S.editing) { emit('msg:edit', { id: S.editing, body: text }).catch(e => showToast(e.message)); S.editing = null; }
  else deliver(addPending(S.current, { type: 'text', body: text, replyTo: S.replyTo ? { ...S.replyTo } : null }));
  input.value = '';
  store.set('hello.draft.' + S.current, null);
  S.replyTo = null; updateReplyBar(); autoSize(); updateSendBtn(); sendTyping(false);
  if ($('#emojiPanel').hidden || matchMedia('(pointer: fine)').matches) input.focus();
}
async function compressImage(file) {
  if (!/^image\/(jpeg|png|webp)$/.test(file.type) || file.size < 300 * 1024) return file;
  try {
    const bmp = await createImageBitmap(file);
    const sc = Math.min(1, 1600 / Math.max(bmp.width, bmp.height));
    const c = document.createElement('canvas');
    c.width = Math.round(bmp.width * sc); c.height = Math.round(bmp.height * sc);
    c.getContext('2d').drawImage(bmp, 0, 0, c.width, c.height);
    const blob = await new Promise(r => c.toBlob(r, 'image/jpeg', 0.82));
    return blob && blob.size < file.size ? new File([blob], file.name.replace(/\.\w+$/, '') + '.jpg', { type: 'image/jpeg' }) : file;
  } catch { return file; }
}
async function sendFile(file, forceType, extra = {}) {
  const chatId = S.current; if (!chatId) return;
  if (file.size > 16 * 1024 * 1024) return showToast('Arquivo muito grande (máximo 16 MB).');
  const type = forceType || (file.type.startsWith('image/') && !/svg/.test(file.type) ? 'image' : file.type.startsWith('video/') ? 'video' : file.type.startsWith('audio/') ? 'audio' : 'file');
  if (type === 'image') file = await compressImage(file);
  const localUrl = type === 'file' ? null : URL.createObjectURL(file);
  const m = addPending(chatId, { type, localUrl, mediaName: file.name, mediaSize: file.size, uploading: 0, replyTo: S.replyTo ? { ...S.replyTo } : null, ...extra });
  S.replyTo = null; updateReplyBar();
  try {
    const up = await upload(file, file.name || type, p => {
      m.uploading = p;
      const bar = document.querySelector(`.msg-bubble-row[data-id="${CSS.escape(m.id)}"] .upload-track i`);
      if (bar) bar.style.width = Math.round(p * 100) + '%';
    });
    m.mediaId = up.id; m.uploading = undefined;
    await deliver(m);
  } catch (e) {
    m.pending = false; m.failed = true; m.uploading = undefined; m.file = file; showToast(e.message);
    if (S.current === chatId) renderThreadMessages();
  }
}
function retry(id) {
  const arr = S.msgs.get(S.current) || [];
  const m = arr.find(x => x.id === id); if (!m) return;
  arr.splice(arr.indexOf(m), 1);
  if (m.file) return sendFile(m.file, m.type, { duration: m.duration });
  deliver(addPending(m.chatId, { type: m.type, body: m.body, mediaId: m.mediaId, duration: m.duration, replyTo: m.replyTo, localUrl: m.localUrl }));
}

// ================= digitando =================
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

// ================= barra de digitação =================
function autoSize() { const t = $('#threadInput'); t.style.height = 'auto'; if (!t.offsetParent) return; t.style.height = Math.min(Math.max(t.scrollHeight, 32), 132) + 'px'; }
function updateSendBtn() {
  const has = !!$('#threadInput').value.trim();
  $('#sendBtn').classList.toggle('has-text', has);
  $('#sendBtn').setAttribute('aria-label', has ? 'Enviar' : 'Gravar áudio');
  $('#btnCamera').hidden = has;
}
function updateReplyBar() {
  const bar = $('#replyBar');
  if (S.editing) {
    bar.hidden = false;
    $('#replyName').textContent = 'Editando mensagem';
    $('#replyText').textContent = (S.msgs.get(S.current) || []).find(m => m.id === S.editing)?.body || '';
    return;
  }
  if (!S.replyTo) { bar.hidden = true; return; }
  const chat = S.chats.get(S.current);
  bar.hidden = false;
  $('#replyName').textContent = memberName(chat, S.replyTo.senderId);
  $('#replyText').textContent = S.replyTo.type === 'text' ? S.replyTo.body : msgPreview(S.replyTo);
}
function updateScrollBtn() {
  const st = $('#messagesStream');
  const away = st.scrollHeight - st.scrollTop - st.clientHeight > 300;
  $('#scrollDown').hidden = !away;
  if (!away) $('#scrollBadge').hidden = true;
}

// ================= gravação de áudio =================
const REC = { rec: null, chunks: [], start: 0, timer: null, stream: null, raf: 0, cancelled: false };
async function startRecording() {
  if (!navigator.mediaDevices?.getUserMedia || !window.MediaRecorder) return showToast('Este navegador não permite gravar áudio.');
  try { REC.stream = await navigator.mediaDevices.getUserMedia({ audio: { echoCancellation: true, noiseSuppression: true } }); }
  catch { return showToast('Permita o acesso ao microfone para gravar áudio.'); }
  const mime = ['audio/webm;codecs=opus', 'audio/mp4', 'audio/webm', 'audio/ogg;codecs=opus'].find(t => MediaRecorder.isTypeSupported?.(t)) || '';
  REC.rec = new MediaRecorder(REC.stream, mime ? { mimeType: mime, audioBitsPerSecond: 32000 } : undefined);
  REC.chunks = []; REC.cancelled = false;
  const rec = REC.rec;
  rec.ondataavailable = e => e.data.size && REC.chunks.push(e.data);
  rec.onstop = () => {
    const dur = (Date.now() - REC.start) / 1000;
    rec.stream.getTracks().forEach(t => t.stop());
    cancelAnimationFrame(REC.raf);
    if (REC.cancelled || dur < 0.8) return;
    const type = rec.mimeType || 'audio/webm';
    const ext = type.includes('mp4') ? 'm4a' : type.includes('ogg') ? 'ogg' : 'webm';
    sendFile(new File([new Blob(REC.chunks, { type })], `audio-${Date.now()}.${ext}`, { type }), 'audio', { duration: Math.round(dur) });
  };
  rec.start(250);
  REC.start = Date.now();
  $('#composer').hidden = true; $('#recorder').hidden = false;
  $('#recTime').textContent = '0:00';
  REC.timer = setInterval(() => {
    $('#recTime').textContent = fmtDur((Date.now() - REC.start) / 1000);
    sendTyping(true, 'audio');
    if (Date.now() - REC.start > 15 * 60e3) stopRecording(true);
  }, 500);
  try {
    const c = audioCtx(); const an = c.createAnalyser(); an.fftSize = 256; c.createMediaStreamSource(REC.stream).connect(an);
    const cv = $('#recWave'), g = cv.getContext('2d'), data = new Uint8Array(an.frequencyBinCount), bars = [];
    const draw = () => {
      an.getByteTimeDomainData(data);
      let peak = 0; for (const v of data) peak = Math.max(peak, Math.abs(v - 128));
      bars.push(peak / 128); if (bars.length > 60) bars.shift();
      g.clearRect(0, 0, cv.width, cv.height);
      g.fillStyle = getComputedStyle(document.body).getPropertyValue('--accent');
      bars.forEach((b, i) => { const h = Math.max(2, Math.min(cv.height, b * cv.height * 1.7)); g.fillRect(i * 4, (cv.height - h) / 2, 2.5, h); });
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
  $('#recorder').hidden = true;
  const chat = S.chats.get(S.current);
  $('#composer').hidden = !!chat?.me.left;
  sendTyping(false);
}

// ================= player de voz =================
let curAudio = null, curVoice = null;
function toggleVoice(el) {
  if (curVoice === el && curAudio) { curAudio.paused ? curAudio.play() : curAudio.pause(); return; }
  if (curAudio) { curAudio.pause(); resetVoice(curVoice); }
  curVoice = el; curAudio = new Audio(el.dataset.src);
  const btn = el.querySelector('.voice-play'), fill = el.querySelector('.voice-fill'), small = el.querySelector('small');
  const total = Number(el.dataset.dur) || 0;
  curAudio.onplay = () => btn.innerHTML = SVG.pause;
  curAudio.onpause = () => btn.innerHTML = SVG.play;
  curAudio.ontimeupdate = () => {
    const d = isFinite(curAudio.duration) ? curAudio.duration : total;
    fill.style.width = (d ? curAudio.currentTime / d * 100 : 0) + '%';
    small.textContent = fmtDur(curAudio.currentTime);
  };
  curAudio.onended = () => { resetVoice(el); curAudio = null; curVoice = null; };
  curAudio.play().catch(() => showToast('Não foi possível tocar este áudio.'));
}
function resetVoice(el) {
  if (!el || !el.isConnected) return;
  el.querySelector('.voice-play').innerHTML = SVG.play;
  el.querySelector('.voice-fill').style.width = '0';
  el.querySelector('small').textContent = fmtDur(el.dataset.dur);
}

// ================= folhas =================
function openSheet(html, onMount) {
  const old = $('#sheet');
  const sh = old.cloneNode(false); // novo elemento: sem ouvintes de folhas anteriores
  old.replaceWith(sh);
  sh.innerHTML = html;
  $('#sheetBackdrop').classList.add('active');
  onMount?.(sh);
}
function closeSheet() { $('#sheetBackdrop').classList.remove('active'); $('#sheet').innerHTML = ''; }
$('#sheetBackdrop').addEventListener('click', e => { if (e.target.id === 'sheetBackdrop') closeSheet(); });

function personRow(u, right = '') {
  return `<div class="sheet-person" data-user="${esc(u.id)}"><div class="avatar-ring-frame">${avatarInner(u)}<span class="presence-badge ${u.online ? '' : 'offline'}"></span></div>
    <div class="sheet-person-info"><strong>${esc(u.name)}</strong><small>@${esc(u.username)}${u.about ? ' · ' + esc(u.about) : ''}</small></div>${right}</div>`;
}
function knownContacts(exclude = []) {
  const seen = new Map();
  for (const c of S.chats.values()) for (const m of c.members) if (m.id !== S.me.id && !exclude.includes(m.id)) seen.set(m.id, m);
  return [...seen.values()].sort((a, b) => a.name.localeCompare(b.name));
}
function peopleSheet({ title, sub, multi = false, exclude = [], cta, onDone, extra = '' }) {
  const picked = new Map();
  openSheet(`
    <div class="sheet-grabber"></div>
    <h3 class="sheet-title">${esc(title)}</h3>
    <p class="sheet-sub">${esc(sub)}</p>
    ${extra}
    <input class="sheet-input" id="peopleQ" placeholder="Buscar por nome ou @usuário" autocomplete="off" autocapitalize="none" />
    ${multi ? '<div class="picked-row" id="pickedRow"></div>' : ''}
    <div class="sheet-list" id="peopleList"></div>
    ${multi ? `<button class="apple-primary-btn" id="pickDone" disabled>${esc(cta)}</button>` : ''}`, sh => {
    const listEl = sh.querySelector('#peopleList');
    let current = [];
    const draw = arr => {
      current = arr;
      listEl.innerHTML = arr.length ? arr.map(u => personRow(u, multi ? `<span class="pick-check${picked.has(u.id) ? ' on' : ''}">${picked.has(u.id) ? '✓' : ''}</span>` : '')).join('')
        : `<div class="list-empty" style="padding:22px">${sh.querySelector('#peopleQ').value ? 'Ninguém encontrado.' : 'Digite o @usuário de um amigo para encontrá-lo.'}</div>`;
    };
    const drawPicked = () => {
      if (!multi) return;
      sh.querySelector('#pickedRow').innerHTML = [...picked.values()].map(u => `<button class="intent-chip selected" data-unpick="${esc(u.id)}">${esc(u.name.split(' ')[0])} ✕</button>`).join('');
      sh.querySelector('#pickDone').disabled = !picked.size;
    };
    draw(knownContacts(exclude));
    let t;
    sh.querySelector('#peopleQ').addEventListener('input', e => {
      clearTimeout(t);
      const q = e.target.value.trim();
      if (!q) return draw(knownContacts(exclude));
      t = setTimeout(async () => { try { draw((await api('/users/search?q=' + encodeURIComponent(q))).filter(u => !exclude.includes(u.id))); } catch (er) { showToast(er.message); } }, 250);
    });
    sh.addEventListener('click', e => {
      const row = e.target.closest('[data-user]');
      if (row) {
        const u = current.find(x => x.id === row.dataset.user); if (!u) return;
        if (!multi) { closeSheet(); onDone(u); return; }
        picked.has(u.id) ? picked.delete(u.id) : picked.set(u.id, u);
        draw(current); drawPicked();
      }
      const un = e.target.closest('[data-unpick]');
      if (un) { picked.delete(un.dataset.unpick); draw(current); drawPicked(); }
      if (e.target.closest('#pickDone')) onDone([...picked.values()]);
    });
  });
}
async function startDM(user) {
  try {
    const chat = await api('/chats/dm', { body: { userId: user.id } });
    S.chats.set(chat.id, chat);
    clearSearchPill();
    openThread(chat.id);
  } catch (e) { showToast(e.message); }
}
function newChatSheet() {
  peopleSheet({
    title: 'Nova Conversa', sub: 'Converse com qualquer pessoa no Hello', onDone: startDM,
    extra: `<div class="sheet-actions-row" style="margin-bottom:14px"><button class="apple-secondary-btn" style="margin:0" data-action="new-group">👥 Novo Grupo</button><button class="apple-secondary-btn" style="margin:0" data-action="share-invite">💌 Convidar</button></div>`,
  });
}
function newGroupFlow() {
  peopleSheet({
    title: 'Novo Grupo', sub: 'Escolha quem vai participar', multi: true, cta: 'Avançar',
    onDone: members => {
      let avatarId = null;
      openSheet(`
        <div class="sheet-grabber"></div>
        <h3 class="sheet-title">Novo Grupo</h3>
        <p class="sheet-sub">${esc(members.map(m => m.name.split(' ')[0]).join(' + '))} + Você</p>
        <button class="profile-large-ring info-ring" id="grpPhoto" aria-label="Foto do grupo">${avatarInner({ id: 'g', name: '👥' })}</button>
        <p class="sheet-sub">Toque para escolher a foto</p>
        <input type="text" class="sheet-input" id="grpName" maxlength="50" placeholder="Nome do grupo (ex: Sexta à noite)" />
        <button class="apple-primary-btn" id="grpCreate">Criar Grupo</button>`, sh => {
        sh.querySelector('#grpPhoto').onclick = () => pickAvatar(id => { avatarId = id; sh.querySelector('#grpPhoto').innerHTML = avatarInner({ avatar: id }); });
        sh.querySelector('#grpCreate').onclick = async () => {
          const name = sh.querySelector('#grpName').value.trim();
          if (!name) return showToast('Dê um nome ao grupo');
          try {
            const chat = await api('/chats/group', { body: { name, memberIds: members.map(m => m.id), avatar: avatarId } });
            S.chats.set(chat.id, chat);
            closeSheet(); setChatFilter('groups'); showToast(`Grupo "${name}" criado`);
            openThread(chat.id);
          } catch (e) { showToast(e.message); }
        };
        setTimeout(() => sh.querySelector('#grpName').focus(), 300);
      });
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
      cb((await upload(blob, 'foto.jpg')).id);
    } catch (e) { showToast(e.message || 'Não foi possível usar esta imagem.'); }
  };
  inp.click();
}

// ================= dados da conversa =================
function switchRow(id, label, on) { return `<div class="ios-settings-row" id="${id}"><span style="font-size:15px">${label}</span><button class="ios-switch${on ? ' on' : ''}" tabindex="-1"></button></div>`; }
async function chatInfo() {
  const chat = S.chats.get(S.current); if (!chat) return;
  const grp = isGroupish(chat), amAdmin = chat.me.role === 'admin';
  const o = !grp && otherMember(chat);
  const active = chat.members.filter(m => !m.left);
  openSheet(`
    <div class="sheet-grabber"></div>
    <button class="profile-large-ring info-ring" id="infoPhoto" aria-label="Foto">${chatAvatarHTML(chat)}</button>
    <h3 class="sheet-title">${esc(chatTitle(chat))}</h3>
    <p class="sheet-sub">${chat.type === 'room' ? `Rodinha do radar · ${active.length} pessoas` : grp ? `Grupo · ${active.length} participantes` : '@' + esc(o.username) + (o.about ? ' · ' + esc(o.about) : '')}</p>
    <div class="info-actions">
      ${!chat.me.left ? `<button data-action="call-audio">${SVG.phone}Voz</button><button data-action="call-video">${SVG.video}Vídeo</button>` : ''}
      <button id="infoSearch">${SVG.search}Buscar</button>
      ${grp && amAdmin && chat.type === 'group' ? `<button id="grpRename">✏️<span>Renomear</span></button>` : ''}
    </div>
    <div class="media-strip" id="infoMedia"></div>
    <div class="sheet-list">
      ${switchRow('tglMute', 'Silenciar notificações', chat.me.muted)}
      ${switchRow('tglPin', 'Fixar no topo', chat.me.pinned)}
      ${chat.type === 'room' ? switchRow('tglSaved', 'Salvar na aba Grupos', chat.me.saved) : ''}
    </div>
    ${grp ? `<p class="sheet-sub" style="text-align:left;margin:0 4px 6px">${active.length} participantes</p>
    <div class="sheet-list">
      ${amAdmin && !chat.me.left && chat.type === 'group' ? `<div class="ios-settings-row" id="grpAdd"><span style="color:var(--accent);font-weight:600">＋ Adicionar participantes</span></div>` : ''}
      ${active.map(m => personRow(m.id === S.me.id ? { ...m, name: 'Você' } : m, m.role === 'admin' ? '<span class="admin-tag">Admin</span>' : '')).join('')}
    </div>` : ''}
    <button class="apple-secondary-btn danger" id="clearChat">Limpar conversa</button>
    ${grp && !chat.me.left ? `<button class="apple-secondary-btn danger" id="leaveGrp">${chat.type === 'room' ? 'Sair da rodinha' : 'Sair do grupo'}</button>` : ''}`, async sh => {
    const toggle = (id, key) => { const el = sh.querySelector('#' + id); if (el) el.onclick = async () => { const v = !chat.me[key]; try { Object.assign(chat, await api(`/chats/${chat.id}/me`, { method: 'PATCH', body: { [key]: v } })); el.querySelector('.ios-switch').classList.toggle('on', v); renderChatList(); renderThreadHead(); } catch (e) { showToast(e.message); } }; };
    toggle('tglMute', 'muted'); toggle('tglPin', 'pinned'); toggle('tglSaved', 'saved');
    sh.querySelector('#infoSearch').onclick = searchInChat;
    sh.querySelector('#clearChat').onclick = async () => {
      if (!confirm('Limpar todas as mensagens desta conversa só para você?')) return;
      Object.assign(chat, await api(`/chats/${chat.id}/me`, { method: 'PATCH', body: { clear: true } }));
      S.msgs.set(chat.id, []); closeSheet(); renderThreadMessages(true); renderChatList();
    };
    const leave = sh.querySelector('#leaveGrp');
    if (leave) leave.onclick = async () => { if (!confirm(chat.type === 'room' ? 'Sair desta rodinha?' : 'Sair deste grupo?')) return; try { await api(`/chats/${chat.id}/members/${S.me.id}`, { method: 'DELETE' }); closeSheet(); } catch (e) { showToast(e.message); } };
    const add = sh.querySelector('#grpAdd');
    if (add) add.onclick = () => peopleSheet({ title: 'Adicionar', sub: chatTitle(chat), multi: true, cta: 'Adicionar', exclude: active.map(m => m.id),
      onDone: async users => { try { await api(`/chats/${chat.id}/members`, { body: { userIds: users.map(u => u.id) } }); closeSheet(); showToast('Participantes adicionados'); } catch (e) { showToast(e.message); } } });
    const ren = sh.querySelector('#grpRename');
    if (ren) ren.onclick = async () => { const n = prompt('Novo nome do grupo', chat.name); if (n && n.trim()) { try { await api(`/chats/${chat.id}`, { method: 'PATCH', body: { name: n.trim() } }); closeSheet(); } catch (e) { showToast(e.message); } } };
    sh.querySelector('#infoPhoto').onclick = () => {
      if (grp && amAdmin && chat.type === 'group') pickAvatar(async id => { await api(`/chats/${chat.id}`, { method: 'PATCH', body: { avatar: id } }); closeSheet(); showToast('Foto do grupo atualizada'); });
      else { const e = chatEntity(chat); if (e.avatar) openLightbox(mediaUrl(e.avatar), 'image'); }
    };
    sh.querySelectorAll('.sheet-person[data-user]').forEach(b => b.onclick = () => memberMenu(chat, b.dataset.user));
    try {
      const media = (await api(`/chats/${chat.id}/media`)).filter(m => m.type === 'image' || m.type === 'video').slice(0, 8);
      const strip = sh.querySelector('#infoMedia'); if (!strip) return;
      strip.innerHTML = media.map(m => m.type === 'image' ? `<img src="${esc(mediaUrl(m.mediaId))}" data-view="${esc(mediaUrl(m.mediaId))}" data-kind="image" loading="lazy" alt="">` : `<video src="${esc(mediaUrl(m.mediaId))}" data-view="${esc(mediaUrl(m.mediaId))}" data-kind="video" preload="metadata" muted></video>`).join('');
    } catch {}
  });
}
function memberMenu(chat, userId) {
  if (userId === S.me.id) return;
  const m = chat.members.find(x => x.id === userId); if (!m) return;
  const amAdmin = chat.me.role === 'admin' && chat.type === 'group';
  openSheet(`
    <div class="sheet-grabber"></div>
    <div class="profile-large-ring info-ring">${avatarInner(m)}</div>
    <h3 class="sheet-title">${esc(m.name)}</h3>
    <p class="sheet-sub">@${esc(m.username)}</p>
    <button class="apple-primary-btn" id="mmMsg">Conversar com ${esc(m.name.split(' ')[0])}</button>
    ${amAdmin ? `<button class="apple-secondary-btn" id="mmAdmin">${m.role === 'admin' ? 'Remover como admin' : 'Tornar admin do grupo'}</button><button class="apple-secondary-btn danger" id="mmRemove">Remover do grupo</button>` : ''}`, sh => {
    sh.querySelector('#mmMsg').onclick = () => { closeSheet(); startDM(m); };
    if (amAdmin) {
      sh.querySelector('#mmAdmin').onclick = async () => { await api(`/chats/${chat.id}/admins/${m.id}`, { body: { admin: m.role !== 'admin' } }).catch(e => showToast(e.message)); closeSheet(); };
      sh.querySelector('#mmRemove').onclick = async () => { if (!confirm(`Remover ${m.name}?`)) return; await api(`/chats/${chat.id}/members/${m.id}`, { method: 'DELETE' }).catch(e => showToast(e.message)); closeSheet(); };
    }
  });
}
function searchInChat() {
  closeSheet();
  setTimeout(() => {
    const q = prompt('Buscar nesta conversa'); if (!q) return;
    const hit = [...(S.msgs.get(S.current) || [])].reverse().find(m => !m.deleted && (m.body || '').toLowerCase().includes(q.toLowerCase()));
    hit ? jumpTo(hit.id) : showToast('Nada encontrado nas mensagens carregadas');
  }, 60);
}
function jumpTo(id) {
  const el = document.querySelector(`.msg-bubble-row[data-id="${CSS.escape(id)}"]`);
  if (!el) return showToast('Mensagem não está carregada');
  el.scrollIntoView({ block: 'center', behavior: 'smooth' });
  el.classList.remove('highlight'); void el.offsetWidth; el.classList.add('highlight');
}

// ================= anexos e emojis =================
function attachSheet() {
  openSheet(`
    <div class="sheet-grabber"></div>
    <h3 class="sheet-title" style="margin-bottom:14px">Enviar</h3>
    <div class="sheet-list">
      <div class="ios-settings-row" id="atMedia"><div class="settings-row-left"><span class="settings-icon-badge" style="background:#007AFF">🖼</span><span>Fotos e vídeos</span></div><span style="color:var(--text-tertiary)">›</span></div>
      <div class="ios-settings-row" id="atCam"><div class="settings-row-left"><span class="settings-icon-badge" style="background:#8E8E93">📷</span><span>Câmera</span></div><span style="color:var(--text-tertiary)">›</span></div>
      <div class="ios-settings-row" id="atDoc"><div class="settings-row-left"><span class="settings-icon-badge" style="background:#5856D6">📄</span><span>Documento</span></div><span style="color:var(--text-tertiary)">›</span></div>
      <div class="ios-settings-row" id="atAudio"><div class="settings-row-left"><span class="settings-icon-badge" style="background:#FF3B30">🎤</span><span>Mensagem de voz</span></div><span style="color:var(--text-tertiary)">›</span></div>
      <div class="ios-settings-row" id="atSticker"><div class="settings-row-left"><span class="settings-icon-badge" style="background:#FF2D55">💟</span><span>Figurinhas</span></div><span style="color:var(--text-tertiary)">›</span></div>
      <div class="ios-settings-row" id="atNudge"><div class="settings-row-left"><span class="settings-icon-badge" style="background:#FF9500">📳</span><span>Chamar atenção (tremer a conversa)</span></div><span style="color:var(--text-tertiary)">›</span></div>
    </div>`, sh => {
    const pick = (id, inp) => sh.querySelector(id).onclick = () => { closeSheet(); $(inp).value = ''; $(inp).click(); };
    pick('#atMedia', '#fileMedia'); pick('#atCam', '#fileCamera'); pick('#atDoc', '#fileDoc');
    sh.querySelector('#atAudio').onclick = () => { closeSheet(); startRecording(); };
    sh.querySelector('#atSticker').onclick = () => { closeSheet(); openEmojiPanel('sticker'); };
    sh.querySelector('#atNudge').onclick = () => { closeSheet(); sendNudge(); };
  });
}
const EMOJIS = '😀 😂 🥹 😊 😍 🥰 😘 😎 🤩 🥳 😇 🙂 😉 😜 🤔 🤗 🤭 😴 😅 😬 🙄 😢 😭 😡 🥺 😱 🤯 😷 🤝 👍 👎 👏 🙌 🙏 💪 👋 ✌️ 🤞 👌 ❤️ 🧡 💛 💚 💙 💜 🖤 🤍 💔 💯 🔥 ✨ 🎉 🎂 🎁 ⚽ 🏆 🍕 🍔 🍻 ☕ 🌹 🌞 🌙 ⭐ 🌈 🚗 ✈️ 🏠 📷 🎵 💰 ✅ ❌ 👀 💤'.split(' ');
function emojiSheet() {
  openSheet(`<div class="sheet-grabber"></div><h3 class="sheet-title" style="margin-bottom:12px">Emojis</h3><div class="emoji-grid">${EMOJIS.map(e => `<button data-emoji="${e}">${e}</button>`).join('')}</div><button class="apple-primary-btn" id="emojiOk">Pronto</button>`, sh => {
    sh.querySelector('#emojiOk').onclick = closeSheet;
    sh.addEventListener('click', e => {
      const b = e.target.closest('[data-emoji]'); if (!b) return;
      const t = $('#threadInput'); const p = t.selectionStart ?? t.value.length;
      t.value = t.value.slice(0, p) + b.dataset.emoji + t.value.slice(t.selectionEnd ?? p);
      t.selectionStart = t.selectionEnd = p + b.dataset.emoji.length;
      autoSize(); updateSendBtn();
    });
  });
}
for (const id of ['#fileMedia', '#fileCamera']) $(id).addEventListener('change', e => [...e.target.files].slice(0, 10).forEach(f => sendFile(f)));
$('#fileDoc').addEventListener('change', e => [...e.target.files].slice(0, 10).forEach(f => sendFile(f, 'file')));

// ================= painel de emojis e figurinhas (estilo WhatsApp) =================
const EMO = { data: null, loading: null, built: false, tab: 'emoji', caret: null };
const EMO_CATS = [['recent', '🕘', 'Recentes'], [0, '😀', 'Smileys e emoções'], [1, '👋', 'Pessoas'], [3, '🐻', 'Animais e natureza'], [4, '🍔', 'Comidas e bebidas'], [5, '🚗', 'Viagens e lugares'], [6, '⚽', 'Atividades'], [7, '💡', 'Objetos'], [8, '❤️', 'Símbolos'], [9, '🏳️', 'Bandeiras']];
const recentEmojis = () => { try { return JSON.parse(store.get('hello.recentEmoji') || '[]'); } catch { return []; } };
function pushRecent(e) { const r = recentEmojis().filter(x => x !== e); r.unshift(e); store.set('hello.recentEmoji', JSON.stringify(r.slice(0, 32))); }
const toneFor = () => Number(store.get('hello.tone') || 0);
async function loadEmojiData() {
  if (EMO.data) return EMO.data;
  EMO.loading ||= fetch('/emoji-pt.json').then(r => r.json()).then(d => (EMO.data = d));
  return EMO.loading;
}
function emojiBtn(item) {
  const tones = item[3], t = toneFor();
  const e = tones && t ? tones[t - 1] : item[1];
  return `<button class="emoji-glyph${tones ? ' has-tones' : ''}" data-emo="${esc(e)}" data-base="${esc(item[1])}" title="${esc(item[2].split(' ')[0])}">${e}</button>`;
}
function renderEmojiGrid(q = '') {
  const box = $('#emojiScroll'), data = EMO.data; if (!data) return;
  q = q.trim().toLowerCase();
  if (q) {
    const hits = data.filter(x => x[2].includes(q)).slice(0, 240);
    box.innerHTML = hits.length ? `<div class="emoji-cells">${hits.map(emojiBtn).join('')}</div>` : '<div class="emoji-empty">Nenhum emoji encontrado.</div>';
    return;
  }
  const rec = recentEmojis();
  let html = `<div class="emoji-sec" data-sec="recent">Recentes</div><div class="emoji-cells">${rec.length ? rec.map(e => `<button class="emoji-glyph" data-emo="${esc(e)}">${e}</button>`).join('') : ''}</div>${rec.length ? '' : '<div class="emoji-empty" style="padding:6px">Os emojis que você usar aparecem aqui.</div>'}`;
  for (const [g, , label] of EMO_CATS.slice(1)) html += `<div class="emoji-sec" data-sec="${g}">${label}</div><div class="emoji-cells">${data.filter(x => x[0] === g).map(emojiBtn).join('')}</div>`;
  box.innerHTML = html;
}
function buildEmojiPanel() {
  if (EMO.built) return;
  EMO.built = true;
  $('#emojiCats').innerHTML = EMO_CATS.map(([g, icon, label], i) => `<button class="emoji-glyph${i === 0 ? ' on' : ''}" data-cat="${g}" title="${label}">${icon}</button>`).join('');
  loadEmojiData().then(() => renderEmojiGrid()).catch(() => { $('#emojiScroll').innerHTML = '<div class="emoji-empty">Sem conexão para carregar os emojis.</div>'; });
  $('#emojiCats').addEventListener('click', e => {
    const b = e.target.closest('[data-cat]'); if (!b) return;
    $('#emojiSearch').value = ''; renderEmojiGrid();
    const sec = $(`#emojiScroll [data-sec="${b.dataset.cat}"]`); if (sec) $('#emojiScroll').scrollTop = sec.offsetTop - $('#emojiScroll').offsetTop;
  });
  $('#emojiScroll').addEventListener('scroll', () => {
    const top = $('#emojiScroll').scrollTop + $('#emojiScroll').offsetTop + 4;
    let cur = 'recent';
    for (const sec of $$('#emojiScroll .emoji-sec')) if (sec.offsetTop <= top) cur = sec.dataset.sec;
    $$('#emojiCats [data-cat]').forEach(b => b.classList.toggle('on', b.dataset.cat === String(cur)));
  }, { passive: true });
  let st; $('#emojiSearch').addEventListener('input', e => { clearTimeout(st); st = setTimeout(() => renderEmojiGrid(e.target.value), 120); });
  // tocar = inserir; segurar (ou botão direito) = escolher o tom de pele
  let holdT, held = false;
  const scroll = $('#emojiScroll');
  scroll.addEventListener('pointerdown', e => {
    const b = e.target.closest('.has-tones'); held = false; if (!b) return;
    holdT = setTimeout(() => { held = true; tonePicker(b); }, 420);
  });
  ['pointerup', 'pointerleave', 'pointercancel'].forEach(ev => scroll.addEventListener(ev, () => clearTimeout(holdT)));
  scroll.addEventListener('contextmenu', e => { const b = e.target.closest('.has-tones'); if (b) { e.preventDefault(); held = true; tonePicker(b); } });
  scroll.addEventListener('click', e => { const b = e.target.closest('[data-emo]'); if (!b || held) { held = false; return; } insertEmoji(b.dataset.emo); });
}
function tonePicker(btn) {
  const item = EMO.data.find(x => x[1] === btn.dataset.base); if (!item?.[3]) return;
  document.querySelector('.tone-pop')?.remove();
  const pop = document.createElement('div'); pop.className = 'tone-pop';
  pop.innerHTML = [item[1], ...item[3]].map((e, i) => `<button class="emoji-glyph" data-tone="${i}">${e}</button>`).join('');
  document.body.appendChild(pop);
  const r = btn.getBoundingClientRect();
  pop.style.left = Math.max(6, Math.min(innerWidth - pop.offsetWidth - 6, r.left + r.width / 2 - pop.offsetWidth / 2)) + 'px';
  pop.style.top = Math.max(6, r.top - pop.offsetHeight - 6) + 'px';
  pop.addEventListener('click', e => {
    const t = e.target.closest('[data-tone]'); if (!t) return;
    store.set('hello.tone', t.dataset.tone); insertEmoji(t.textContent); pop.remove();
    renderEmojiGrid($('#emojiSearch').value);
  });
  setTimeout(() => document.addEventListener('pointerdown', function off(ev) { if (!pop.contains(ev.target)) { pop.remove(); document.removeEventListener('pointerdown', off); } }), 0);
}
function insertEmoji(e) {
  const t = $('#threadInput');
  const p = EMO.caret ?? t.value.length;
  t.value = t.value.slice(0, p) + e + t.value.slice(p);
  EMO.caret = p + e.length;
  pushRecent(e); autoSize(); updateSendBtn();
  if (S.current) store.set('hello.draft.' + S.current, t.value);
  if (matchMedia('(pointer: fine)').matches) { t.focus(); t.selectionStart = t.selectionEnd = EMO.caret; }
}
function openEmojiPanel(tab) {
  buildEmojiPanel();
  const t = $('#threadInput'); EMO.caret = t.selectionStart ?? t.value.length;
  $('#emojiPanel').hidden = false; $('#btnEmoji').classList.add('on');
  if (!matchMedia('(pointer: fine)').matches) t.blur(); // esconde o teclado do celular
  setEmojiTab(tab || EMO.tab);
  const st = $('#messagesStream'); st.scrollTop = st.scrollHeight;
}
function closeEmojiPanel() { $('#emojiPanel').hidden = true; $('#btnEmoji').classList.remove('on'); document.querySelector('.tone-pop')?.remove(); }
function setEmojiTab(tab) {
  EMO.tab = tab;
  $$('[data-etab]').forEach(b => b.classList.toggle('active', b.dataset.etab === tab));
  $('#emojiPane').hidden = tab !== 'emoji'; $('#stickerPane').hidden = tab !== 'sticker';
  if (tab === 'sticker') renderStickers();
}
$('#emojiPanel').addEventListener('click', e => { const b = e.target.closest('[data-etab]'); if (b) setEmojiTab(b.dataset.etab); });
$('#threadInput').addEventListener('pointerdown', () => { if (!matchMedia('(pointer: fine)').matches) closeEmojiPanel(); });
$('#threadInput').addEventListener('keyup', e => { EMO.caret = e.target.selectionStart; });
$('#threadInput').addEventListener('click', e => { EMO.caret = e.target.selectionStart; });

// ---- figurinhas ----
const STK = { mine: [], loaded: false };
// Figurinhas animadas: Noto Animated Emoji, do Google (licença CC BY 4.0)
const NOTO_STICKERS = '1f602 1f923 1f60d 1f970 1f618 1f60e 1f929 1f973 1f62d 1f621 1f92f 1f631 1f97a 1f634 1f914 1f644 1f62c 1f917 1f92d 1f607 1f643 1f609 1f60b 1f924 1f92a 1f61c 1fae0 1f972 1f605 1f606 1f60a 1f642 1f610 1f611 1fae1 1f92b 1f910 1f637 1f912 1f92e 1f975 1f976 1f608 1f47b 1f480 1f921 1f4a9 1f47d 1f916 1f63a 1f648 1f649 1f64a 2764_fe0f 1f494 1f525 2728 1f389 1f38a 1f4af 1f44d 1f44e 1f44f 1f64c 1f64f 1f4aa 1f44b 270c_fe0f 1f91e 1f44c 1faf6 1f91d 1f440 1f483 1f431 1f984 1f339 1f308 26bd 1f3c6 1f382 1f355 1f37b 2615 1f4b8 1f680 23f0 1f3b6 1f495 1f63b 1f911 1f979 1f624 1f633 1fae3 1f920 1f978 1f62e_200d_1f4a8 1f913'.split(' ');
const notoUrl = (cp, animated) => `https://fonts.gstatic.com/s/e/notoemoji/latest/${cp.replace(/_fe0f/g, '')}/${animated ? '512.webp' : 'emoji.svg'}`;
async function loadMyStickers() { try { STK.mine = await api('/stickers'); STK.loaded = true; } catch {} }
async function renderStickers() {
  const box = $('#stickerScroll');
  if (!STK.loaded) { box.innerHTML = '<div class="emoji-empty">Carregando…</div>'; await loadMyStickers(); }
  box.innerHTML = `
    <div class="emoji-sec">Minhas figurinhas</div>
    <div class="sticker-cells">
      <button class="sticker-new" data-action="sticker-create"><b>＋</b>Criar com foto</button>
      ${STK.mine.map(id => `<button data-sticker-media="${esc(id)}" title="Segure para remover"><img src="${esc(mediaUrl(id))}" alt="" loading="lazy"></button>`).join('')}
    </div>
    <div class="emoji-sec">Emojis animados</div>
    <div class="sticker-cells">${NOTO_STICKERS.map(cp => `<button data-sticker-noto="${cp}"><img src="${notoUrl(cp, false)}" alt="" loading="lazy"></button>`).join('')}</div>
    <p class="sticker-credit">Figurinhas animadas: Noto Emoji, do Google (CC BY 4.0)</p>`;
}
async function saveSticker(mediaId) {
  try { await api('/stickers', { body: { mediaId } }); if (!STK.mine.includes(mediaId)) STK.mine.unshift(mediaId); showToast('Figurinha salva 💟'); if (!$('#stickerPane').hidden) renderStickers(); }
  catch (e) { showToast(e.message); }
}
async function createStickerFrom(file) {
  const bmp = await createImageBitmap(file);
  const c = document.createElement('canvas'); c.width = c.height = 512;
  const g = c.getContext('2d');
  const sc = Math.min(512 / bmp.width, 512 / bmp.height);
  const w = bmp.width * sc, h = bmp.height * sc;
  // cantos arredondados, como as figurinhas feitas de foto
  g.beginPath(); g.roundRect ? g.roundRect((512 - w) / 2, (512 - h) / 2, w, h, 48) : g.rect((512 - w) / 2, (512 - h) / 2, w, h); g.clip();
  g.drawImage(bmp, (512 - w) / 2, (512 - h) / 2, w, h);
  let blob = await new Promise(r => c.toBlob(r, 'image/webp', 0.85));
  if (!blob || blob.type !== 'image/webp') blob = await new Promise(r => c.toBlob(r, 'image/png'));
  const up = await upload(blob, 'figurinha.' + (blob.type === 'image/webp' ? 'webp' : 'png'));
  await saveSticker(up.id);
  return up.id;
}
$('#stickerScroll').addEventListener('click', e => {
  const n = e.target.closest('[data-sticker-noto]'); if (n) { sendSticker({ noto: n.dataset.stickerNoto }); return; }
  const m = e.target.closest('[data-sticker-media]'); if (m && !m._held) { sendSticker({ mediaId: m.dataset.stickerMedia }); }
  if (m) m._held = false;
});
{ let ht; const box = $('#stickerScroll');
  const ask = async b => { b._held = true; if (!confirm('Remover esta figurinha das suas figurinhas?')) return; await api('/stickers/' + encodeURIComponent(b.dataset.stickerMedia), { method: 'DELETE' }).catch(() => {}); STK.mine = STK.mine.filter(x => x !== b.dataset.stickerMedia); renderStickers(); };
  box.addEventListener('pointerdown', e => { const b = e.target.closest('[data-sticker-media]'); if (b) ht = setTimeout(() => ask(b), 550); });
  ['pointerup', 'pointerleave', 'pointercancel'].forEach(ev => box.addEventListener(ev, () => clearTimeout(ht)));
  box.addEventListener('contextmenu', e => { const b = e.target.closest('[data-sticker-media]'); if (b) { e.preventDefault(); clearTimeout(ht); ask(b); } });
}
function pickStickerImage() {
  const inp = $('#fileAvatar'); inp.value = '';
  inp.onchange = async () => { const f = inp.files[0]; if (!f) return; try { showToast('Criando figurinha…'); await createStickerFrom(f); } catch (er) { showToast(er.message || 'Não foi possível criar a figurinha'); } };
  inp.click();
}

// ================= ações da mensagem (toque longo) =================
const QUICK = ['❤️', '👍', '😂', '😮', '😢', '🙏'];
function react(id, emoji) { emit('msg:react', { id, emoji }).catch(e => showToast(e.message)); }
function msgActions(id) {
  const m = (S.msgs.get(S.current) || []).find(z => z.id === id);
  const chat = S.chats.get(S.current);
  if (!m || m.pending || m.type === 'system' || m.type === 'nudge' || !chat) return;
  const mine = m.senderId === S.me.id;
  const my = m.reactions?.find(r => r.user_id === S.me.id)?.emoji;
  const canEdit = mine && m.type === 'text' && !m.deleted && Date.now() - m.createdAt < 15 * 60e3;
  const active = !m.deleted && !chat.me.left;
  const row = (k, icon, label, danger) => `<div class="ios-settings-row" data-mm="${k}"><span style="font-size:15.5px;font-weight:500;${danger ? 'color:#FF3B30' : ''}">${label}</span><span>${icon}</span></div>`;
  openSheet(`
    <div class="sheet-grabber"></div>
    ${active ? `<div class="reaction-strip">${QUICK.map(e => `<button data-react="${e}" class="${my === e ? 'on' : ''}">${e}</button>`).join('')}</div>` : ''}
    <p class="sheet-preview">${esc(msgPreview(m))} · ${new Date(m.createdAt).toLocaleString('pt-BR', { day: '2-digit', month: '2-digit', hour: '2-digit', minute: '2-digit' })}</p>
    <div class="sheet-list">
      ${active ? row('reply', '↩︎', 'Responder') : ''}
      ${m.type === 'text' && !m.deleted ? row('copy', '⧉', 'Copiar') : ''}
      ${canEdit ? row('edit', '✏️', 'Editar') : ''}
      ${['image', 'video', 'file', 'audio'].includes(m.type) && !m.deleted ? row('download', '⬇︎', 'Baixar') : ''}
      ${m.type === 'sticker' && m.mediaId && !m.deleted && !STK.mine.includes(m.mediaId) ? row('save-sticker', '💟', 'Salvar figurinha') : ''}
      ${m.type === 'image' && !m.deleted && m.mediaId ? row('make-sticker', '💟', 'Criar figurinha com esta foto') : ''}
      ${!m.deleted && navigator.share && m.type === 'text' ? row('share', '↗︎', 'Compartilhar') : ''}
      ${m.reactions?.length ? row('reacts', m.reactions.length, 'Ver reações') : ''}
      ${mine && !m.deleted && m.type !== 'call' ? row('delete', '🗑', 'Apagar para todos', true) : ''}
    </div>`, sh => {
    sh.addEventListener('click', async e => {
      const r = e.target.closest('[data-react]');
      const a = e.target.closest('[data-mm]')?.dataset.mm;
      if (!r && !a) return;
      closeSheet();
      if (r) react(id, r.dataset.react);
      if (a === 'reply') { S.editing = null; S.replyTo = { id: m.id, senderId: m.senderId, type: m.type, body: m.body }; updateReplyBar(); $('#threadInput').focus(); }
      if (a === 'copy') { try { await navigator.clipboard.writeText(m.body); showToast('Copiado'); } catch { showToast('Não foi possível copiar'); } }
      if (a === 'edit') { S.replyTo = null; S.editing = m.id; $('#threadInput').value = m.body; autoSize(); updateSendBtn(); updateReplyBar(); $('#threadInput').focus(); }
      if (a === 'download') { const l = document.createElement('a'); l.href = mediaUrl(m.mediaId); l.download = m.mediaName || 'arquivo'; l.click(); }
      if (a === 'share') navigator.share({ text: m.body }).catch(() => {});
      if (a === 'reacts') showReacts(m);
      if (a === 'save-sticker') saveSticker(m.mediaId);
      if (a === 'make-sticker') { try { const blob = await (await fetch(mediaUrl(m.mediaId))).blob(); await createStickerFrom(blob); } catch { showToast('Não foi possível criar a figurinha'); } }
      if (a === 'delete' && confirm('Apagar esta mensagem para todos?')) emit('msg:delete', { id }).catch(er => showToast(er.message));
    });
  });
}
function showReacts(m) {
  const chat = S.chats.get(m.chatId);
  openSheet(`<div class="sheet-grabber"></div><h3 class="sheet-title" style="margin-bottom:14px">Reações</h3>
    <div class="sheet-list">${m.reactions.map(r => `<div class="ios-settings-row"><span>${esc(memberName(chat, r.user_id))}</span><span style="font-size:22px">${esc(r.emoji)}</span></div>`).join('')}</div>`);
}

// ================= visualizador =================
function openLightbox(src, kind) {
  const lb = $('#lightbox');
  lb.innerHTML = `<div class="lightbox-bar"><a href="${esc(src)}" download aria-label="Baixar">⬇︎</a><button data-lbclose aria-label="Fechar">✕</button></div>` +
    (kind === 'video' ? `<video src="${esc(src)}" controls autoplay playsinline></video>` : `<img src="${esc(src)}" alt="">`);
  lb.hidden = false;
}
function closeLightbox() { const lb = $('#lightbox'); if (lb.hidden) return; lb.hidden = true; lb.innerHTML = ''; }
$('#lightbox').addEventListener('click', e => { if (e.target.closest('a') || e.target.matches('video')) return; closeLightbox(); });

// ================= perfil =================
function openProfileView(push = true) { renderHero(); loadStorage(); $('#profileRootView').classList.add('active'); if (push) pushLayer('profile'); }
function closeProfileView() { $$('.profile-subpage').forEach(p => p.classList.remove('active')); }
function openProfileSubpage(id) { $('#profileRootView').classList.remove('active'); $('#' + id).classList.add('active'); if (id === 'subCloud') loadStorage(); }
function backToProfileRoot() { $$('.profile-subpage').forEach(p => p.classList.remove('active')); $('#profileRootView').classList.add('active'); }
async function saveProfileEdits() {
  try {
    S.me = await api('/me', { method: 'PATCH', body: { name: $('#inputEditName').value.trim(), about: $('#inputEditBio').value.trim() } });
    renderHero(); backToProfileRoot(); showToast('Perfil atualizado');
  } catch (e) { showToast(e.message); }
}
async function loadStorage() {
  try {
    const s = await api('/me/storage');
    $('#cloudUsage').textContent = fmtSize(s.bytes) + ' ›';
    $('#cloudDetail').textContent = `${fmtSize(s.bytes)} utilizados em ${s.files} ${s.files === 1 ? 'arquivo' : 'arquivos'} · Suas conversas sincronizam em todos os aparelhos em que você entrar.`;
  } catch {}
}
async function patchMe(body, okMsg) {
  try { S.me = await api('/me', { method: 'PATCH', body }); renderHero(); if (okMsg) showToast(okMsg); }
  catch (e) { showToast(e.message); renderHero(); }
}

// ================= push =================
const b64ToU8 = b => { const p = '='.repeat((4 - b.length % 4) % 4); const r = atob((b + p).replace(/-/g, '+').replace(/_/g, '/')); return Uint8Array.from(r, c => c.charCodeAt(0)); };
async function enablePush(ask) {
  if (!('serviceWorker' in navigator) || !('PushManager' in window) || !('Notification' in window)) {
    if (ask) isIOS() && !isStandalone() ? showInstall() : showToast('Notificações não suportadas neste navegador');
    return;
  }
  if (Notification.permission === 'denied') { if (ask) showToast('Notificações bloqueadas. Libere nas configurações do navegador.'); return; }
  if (Notification.permission !== 'granted') {
    if (!ask) return;
    if (await Notification.requestPermission() !== 'granted') { renderHero(); return; }
  }
  try {
    const reg = await navigator.serviceWorker.ready;
    let sub = await reg.pushManager.getSubscription();
    if (!sub) { const { key } = await api('/push/key'); sub = await reg.pushManager.subscribe({ userVisibleOnly: true, applicationServerKey: b64ToU8(key) }); }
    await api('/push/subscribe', { body: sub.toJSON() });
    if (ask) showToast('Notificações ativadas 🔔');
  } catch (e) { if (ask) showToast('Não foi possível ativar: ' + e.message); }
  renderHero();
}

// ================= instalar =================
const isIOS = () => /iphone|ipad|ipod/i.test(navigator.userAgent) || (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
const isStandalone = () => matchMedia('(display-mode: standalone)').matches || navigator.standalone === true;
window.addEventListener('beforeinstallprompt', e => { e.preventDefault(); S.installEvt = e; refreshInstall(); });
if (window.__installEvt) S.installEvt = window.__installEvt;
window.addEventListener('appinstalled', () => { S.installEvt = null; refreshInstall(); showToast('Hello instalado 🎉'); });
function refreshInstall() {
  const can = !isStandalone();
  $$('.install-btn').forEach(b => b.hidden = !can);
  renderChatList();
}
// detecta navegador para mostrar o passo a passo certo
function browserInfo() {
  const ua = navigator.userAgent;
  const android = /Android/i.test(ua), ios = isIOS();
  const inApp = /FBAN|FBAV|FB_IAB|Instagram|Line\/|WhatsApp|Twitter|TikTok|Snapchat|Telegram|LinkedInApp|GSA\//i.test(ua) || (android && /; wv\)/.test(ua));
  let name = 'other';
  if (/SamsungBrowser/i.test(ua)) name = 'samsung';
  else if (/EdgA|EdgiOS|Edg\//i.test(ua)) name = 'edge';
  else if (/Firefox|FxiOS/i.test(ua)) name = 'firefox';
  else if (/OPR|Opera/i.test(ua)) name = 'opera';
  else if (/MiuiBrowser|XiaoMi/i.test(ua)) name = 'miui';
  else if (/CriOS/i.test(ua)) name = 'chrome-ios';
  else if (/Chrome/i.test(ua)) name = 'chrome';
  else if (ios && /Safari/i.test(ua)) name = 'safari';
  return { android, ios, inApp, name, desktop: !android && !ios };
}
const STEPS_LOCAL = {
  chrome: ['Toque nos <b>3 pontinhos ⋮</b> no canto de cima, à direita.', 'Toque em <b>Instalar app</b> (ou <b>Adicionar à tela inicial</b>).', 'Confirme em <b>Instalar</b>. Em alguns segundos o ícone do Hello aparece na tela inicial.'],
  samsung: ['Toque no menu <b>≡</b> embaixo, à direita.', 'Toque em <b>Adicionar página a</b> → <b>Tela inicial</b>.', 'Confirme em <b>Adicionar</b>.'],
  edge: ['Toque no menu <b>…</b> embaixo.', 'Toque em <b>Adicionar ao telefone</b> (ou <b>Instalar app</b>).', 'Confirme em <b>Instalar</b>.'],
  firefox: ['Toque nos <b>3 pontinhos ⋮</b>.', 'Toque em <b>Instalar</b> (ou <b>Adicionar à tela inicial</b>).', 'Confirme em <b>Adicionar</b>.'],
  opera: ['Toque nos <b>3 pontinhos ⋮</b>.', 'Toque em <b>Tela inicial</b>.', 'Confirme em <b>Adicionar</b>.'],
  miui: ['Toque no menu <b>≡</b>.', 'Toque em <b>Adicionar à tela inicial</b>.', 'Confirme em <b>Adicionar</b>.'],
  safari: ['Toque no botão <b>Compartilhar</b> (quadrado com seta ↑) na barra de baixo.', 'Role e toque em <b>Adicionar à Tela de Início</b>.', 'Toque em <b>Adicionar</b>. Abra o Hello pelo ícone novo.'],
  'chrome-ios': ['Toque no botão <b>Compartilhar</b> (quadrado com seta ↑) ao lado do endereço.', 'Toque em <b>Adicionar à Tela de Início</b>.', 'Toque em <b>Adicionar</b>.'],
  desktop: ['No Chrome ou Edge, clique no ícone <b>⊕ Instalar</b> no fim da barra de endereço.', 'Ou abra o menu <b>⋮</b> → <b>Transmitir, salvar e compartilhar</b> → <b>Instalar página como app</b>.', 'Clique em <b>Instalar</b>. O Hello abre em janela própria e fica no menu Iniciar/Dock.'],
};
async function showInstall() {
  if (isStandalone()) return showToast('O Hello já está instalado neste aparelho ✓');
  const bi = browserInfo();
  // 1) o navegador liberou a instalação direta
  if (S.installEvt && !bi.inApp) {
    const ev = S.installEvt;
    try {
      ev.prompt();
      const r = await ev.userChoice;
      S.installEvt = null;
      if (r.outcome === 'accepted') {
        openSheet(`<div class="sheet-grabber"></div><h3 class="sheet-title">Instalando o Hello… 🎉</h3>
          <p class="sheet-sub" style="margin:8px 0 16px">Em alguns segundos o ícone do <b>Hello</b> aparece na tela inicial e na lista de apps do celular. Abra por ele para usar como app, com notificações.</p>
          <button class="apple-primary-btn" id="instOk">Entendi</button>`, sh => sh.querySelector('#instOk').onclick = closeSheet);
      } else showToast('Instalação cancelada. Toque em Instalar quando quiser.');
      refreshInstall(); return;
    } catch { S.installEvt = null; }
  }
  // 2) aberto dentro de outro app (WhatsApp, Instagram...): precisa abrir no navegador
  const url = location.origin + '/';
  if (bi.inApp) {
    const chromeIntent = `intent://${location.host}/#Intent;scheme=https;package=com.android.chrome;S.browser_fallback_url=${encodeURIComponent(url)};end`;
    openSheet(`<div class="sheet-grabber"></div><h3 class="sheet-title">Abra no navegador para instalar</h3>
      <p class="sheet-sub" style="margin:8px 0 14px">Você abriu o Hello dentro de outro app (como WhatsApp ou Instagram), e ele não permite instalar. Abra no ${bi.ios ? 'Safari' : 'Chrome'} e toque em Instalar de novo.</p>
      ${bi.android ? `<a class="apple-primary-btn" style="display:block;text-align:center;text-decoration:none" href="${esc(chromeIntent)}">Abrir no Chrome</a>` : ''}
      <button class="apple-secondary-btn" id="instCopy">Copiar o link</button>
      <p class="sheet-sub" style="margin-top:12px">Ou toque nos <b>3 pontinhos</b> do app e escolha <b>Abrir no navegador</b>.</p>`, sh => {
      sh.querySelector('#instCopy').onclick = () => navigator.clipboard?.writeText(url).then(() => showToast('Link copiado. Cole no navegador.'), () => prompt('Copie o link:', url));
    });
    return;
  }
  // 3) passo a passo do navegador em uso
  const key = bi.desktop ? 'desktop' : bi.ios && !['safari', 'chrome-ios'].includes(bi.name) ? 'safari' : (STEPS_LOCAL[bi.name] ? bi.name : 'chrome');
  const steps = STEPS_LOCAL[key];
  const who = { chrome: 'Chrome', samsung: 'Samsung Internet', edge: 'Edge', firefox: 'Firefox', opera: 'Opera', miui: 'navegador Mi', safari: 'Safari', 'chrome-ios': 'Chrome do iPhone', desktop: 'computador' }[key];
  const iosOther = bi.ios && !['safari', 'chrome-ios'].includes(bi.name);
  openSheet(`<div class="sheet-grabber"></div><h3 class="sheet-title">Instalar o Hello</h3>
    <p class="sheet-sub" style="margin:4px 0 12px">${iosOther ? 'No iPhone, abra este link no <b>Safari</b> e siga:' : `É rápido, no ${who}:`}</p>
    <ol class="install-steps">${steps.map(t => `<li>${t}</li>`).join('')}</ol>
    ${bi.android && key === 'chrome' ? '<p class="sheet-sub" style="text-align:left;margin:4px 0 12px">Se a opção não aparecer no menu, recarregue a página, use o app por alguns segundos e tente de novo.</p>' : ''}
    ${bi.ios ? '<p class="sheet-sub" style="text-align:left;margin:4px 0 12px">Depois de instalado (iOS 16.4 ou mais novo), ative as notificações em Perfil → Notificações.</p>' : ''}
    <button class="apple-primary-btn" id="instOk">Entendi</button>`, sh => sh.querySelector('#instOk').onclick = closeSheet);
}
function shareInvite() {
  const url = location.origin + '/?add=' + encodeURIComponent(S.me.username);
  const text = `Fale comigo no Hello! Mensagens e chamadas grátis. Meu usuário: @${S.me.username}`;
  if (navigator.share) navigator.share({ title: 'Hello', text, url }).catch(() => {});
  else navigator.clipboard?.writeText(text + ' ' + url).then(() => showToast('Link copiado'), () => prompt('Copie seu link:', url));
}

// ================= chamadas (WebRTC): 1 a 1 ou em grupo (malha, até 8) =================
const C = { call: null };
let iceServers = null;
async function getIce() { if (!iceServers) { try { iceServers = await api('/ice'); } catch { iceServers = [{ urls: 'stun:stun.l.google.com:19302' }]; } } return iceServers; }
async function getMedia(kind) {
  if (!navigator.mediaDevices?.getUserMedia) throw new Error('Este navegador não suporta chamadas. Use Chrome, Safari, Edge ou Firefox atualizados.');
  const audio = { echoCancellation: true, noiseSuppression: true, autoGainControl: true };
  try { return await navigator.mediaDevices.getUserMedia({ audio, video: kind === 'video' ? { facingMode: 'user', width: { ideal: 1280 }, height: { ideal: 720 } } : false }); }
  catch {
    if (kind === 'video') { try { const s = await navigator.mediaDevices.getUserMedia({ audio }); showToast('Câmera indisponível, seguindo só com áudio'); return s; } catch {} }
    throw new Error('Permita o acesso ao microfone' + (kind === 'video' ? ' e à câmera' : '') + ' para fazer chamadas.');
  }
}
const firstName = n => String(n || '').split(' ')[0];
// ---- participantes ----
function memberOf(uid, user) {
  const c = C.call; let m = c.members.get(uid);
  if (!m) { m = { user: user || { id: uid, name: 'Participante' }, state: null, pendingIce: [] }; c.members.set(uid, m); }
  else if (user) m.user = user;
  return m;
}
function tileFor(uid) {
  const m = C.call.members.get(uid);
  if (!m.el) {
    const el = document.createElement('div');
    el.className = 'call-tile'; el.dataset.uid = uid;
    el.innerHTML = '<div class="tile-bg"></div><div class="tile-face"><div class="profile-large-ring"></div><span class="tile-state"></span></div><video autoplay playsinline></video><audio autoplay></audio><span class="tile-name"></span>';
    $('#callGrid').appendChild(el);
    m.el = el;
  }
  return m.el;
}
function removeMember(uid) {
  const c = C.call; const m = c?.members.get(uid); if (!m) return;
  try { m.pc?.close(); } catch {}
  m.el?.remove(); c.members.delete(uid);
  renderCall();
}
const visibleMembers = () => [...C.call.members.entries()].filter(([, m]) => ['joined', 'ringing'].includes(m.state));
function renderCall() {
  const c = C.call; if (!c) return;
  const vis = visibleMembers();
  const cs = $('#callScreen');
  const solo = vis.length <= 1 && !c.group;
  cs.classList.toggle('solo', solo); cs.classList.toggle('group', !solo);
  cs.className = cs.className.replace(/\bn\d\b/g, '').trim(); cs.classList.add('n' + Math.min(vis.length, 8));
  for (const [uid, m] of vis) {
    const el = tileFor(uid);
    const hasVideo = !!(m.remoteCamera && m.videoTrack && !m.videoTrack.muted && m.videoTrack.readyState === 'live');
    el.classList.toggle('has-video', hasVideo);
    el.classList.toggle('ringing', m.state === 'ringing');
    el.querySelector('.profile-large-ring').innerHTML = avatarInner(m.user);
    el.querySelector('.tile-bg').style.backgroundImage = m.user.avatar ? `url('${mediaUrl(m.user.avatar)}')` : '';
    el.querySelector('.tile-state').textContent = m.state === 'ringing' ? (m.ringingDevice ? 'Tocando…' : 'Chamando…') : m.connected ? '' : 'Conectando…';
    el.querySelector('.tile-name').textContent = (m.muted ? '🔇 ' : '') + m.user.name;
    el.querySelector('audio').muted = !!c.audioMuted;
  }
  // cabeçalho
  const main = vis[0]?.[1];
  const joinedPeers = vis.filter(([, m]) => m.state === 'joined');
  const title = c.title || (vis.length > 1 ? vis.map(([, m]) => firstName(m.user.name)).join(', ') : (main?.user.name || c.peerName || ''));
  $('#callName').textContent = title;
  const face = solo ? (main?.user || c.peer) : null;
  $('#callAvatar').innerHTML = face ? avatarInner(face) : '';
  const bg = $('#callBg');
  if (face?.avatar) { bg.style.backgroundImage = `url('${mediaUrl(face.avatar)}')`; bg.classList.add('on'); } else bg.classList.remove('on');
  cs.classList.toggle('remote-video', solo && !!main && main.el?.classList.contains('has-video'));
  let st;
  if (c.connectedAt) { const t = fmtDur((Date.now() - c.connectedAt) / 1000); st = !solo ? `${joinedPeers.length + 1} pessoas · ${t}` : (main?.state === 'joined' && !main.connected ? 'Reconectando…' : t); }
  else if (c.ringingIn) st = 'Recebendo…';
  else if (c.busy) st = 'Ocupado em outra chamada';
  else if (!c.id && c.outgoing) st = 'Chamando…';
  else if (vis.some(([, m]) => m.state === 'joined')) st = 'Conectando…';
  else st = vis.some(([, m]) => m.ringingDevice) ? 'Tocando…' : (c.offlineHint ? 'Chamando… (avisamos por notificação)' : 'Chamando…');
  $('#callStatus').textContent = st;
  $('#callPillTime').textContent = c.connectedAt ? fmtDur((Date.now() - c.connectedAt) / 1000) : '';
  const mutedPeers = joinedPeers.filter(([, m]) => m.muted).map(([, m]) => firstName(m.user.name));
  $('#remoteFlags').textContent = solo && mutedPeers.length ? `🔇 ${mutedPeers[0]} silenciou o microfone` : '';
  updateCallButtons();
}
function showCallScreen() { $('#callScreen').hidden = false; $('#callPill').hidden = true; renderCall(); }
function updateCallButtons() {
  const c = C.call; if (!c) return;
  const at = c.local?.getAudioTracks()[0], vt = c.camTrack;
  $('#btnMute').classList.toggle('on', !!at && !at.enabled);
  $('#btnMute').setAttribute('aria-label', at && !at.enabled ? 'Ativar microfone' : 'Silenciar microfone');
  $('#btnAudioMute').classList.toggle('on', !!c.audioMuted);
  $('#btnAudioMute').setAttribute('aria-label', c.audioMuted ? 'Ativar áudio' : 'Silenciar áudio');
  $('#btnCam').classList.toggle('on', !!vt && vt.enabled);
  $('#btnFlip').hidden = !vt || !vt.enabled;
  const lv = $('#localVideo');
  lv.hidden = !vt || !vt.enabled;
  lv.classList.toggle('rear', c.facing === 'environment');
}
// ---- conexões ponto a ponto ----
function createPeer(uid, initiator) {
  const c = C.call, m = memberOf(uid);
  if (m.pc) return m.pc;
  const pc = new RTCPeerConnection({ iceServers: c.ice, iceCandidatePoolSize: 2 });
  m.pc = pc; m.initiator = initiator; m.pendingIce ||= [];
  const el = tileFor(uid);
  pc.onicecandidate = e => e.candidate && S.socket.emit('call:signal', { callId: c.id, to: uid, data: { candidate: e.candidate } });
  pc.ontrack = e => {
    const stream = e.streams[0] || new MediaStream([e.track]);
    if (e.track.kind === 'audio') { const a = el.querySelector('audio'); a.srcObject = stream; a.muted = !!c.audioMuted; a.play().catch(() => {}); }
    else { const v = el.querySelector('video'); v.srcObject = stream; v.play().catch(() => {}); m.videoTrack = e.track; e.track.onunmute = renderCall; e.track.onmute = renderCall; }
  };
  pc.onconnectionstatechange = () => {
    if (C.call !== c) return;
    const st = pc.connectionState;
    if (st === 'connected') { clearTimeout(m.failTimer); m.connected = true; if (!c.connectedAt) { c.connectedAt = Date.now(); startCallTimer(); } }
    else if (st === 'disconnected') m.connected = false;
    else if (st === 'failed') {
      m.connected = false;
      if (m.initiator) restartIce(uid);
      clearTimeout(m.failTimer);
      m.failTimer = setTimeout(() => {
        if (pc.connectionState === 'connected' || C.call !== c) return;
        if (visibleMembers().length <= 1) { showToast('A conexão da chamada caiu'); hangup(); }
        else { showToast(`Conexão com ${firstName(m.user.name)} caiu`); removeMember(uid); }
      }, 15000);
    }
    renderCall();
  };
  if (initiator) {
    // transceptores fixos de áudio e vídeo: liga/desliga a câmera sem renegociar
    m.aTx = pc.addTransceiver('audio', { direction: 'sendrecv', streams: [c.local] });
    m.vTx = pc.addTransceiver('video', { direction: 'sendrecv', streams: [c.local] });
    m.aTx.sender.replaceTrack(c.local.getAudioTracks()[0] || null);
    m.vTx.sender.replaceTrack(c.camTrack && c.camTrack.enabled ? c.camTrack : null);
    pc.createOffer().then(o => pc.setLocalDescription(o)).then(() => S.socket.emit('call:signal', { callId: c.id, to: uid, data: { sdp: pc.localDescription } })).catch(e => console.warn(e));
  }
  return pc;
}
async function restartIce(uid) {
  const c = C.call, m = c?.members.get(uid); if (!m?.pc) return;
  try { const o = await m.pc.createOffer({ iceRestart: true }); await m.pc.setLocalDescription(o); S.socket.emit('call:signal', { callId: c.id, to: uid, data: { sdp: m.pc.localDescription } }); } catch {}
}
async function onSignal({ callId, from, data }) {
  const c = C.call;
  if (!c || c.id !== callId || c.ringingIn) return;
  const m = memberOf(from); m.state = 'joined';
  const pc = m.pc || createPeer(from, false);
  try {
    if (data.sdp) {
      await pc.setRemoteDescription(data.sdp);
      if (data.sdp.type === 'offer') {
        if (!m.aTx) {
          for (const t of pc.getTransceivers()) {
            const k = t.receiver.track?.kind;
            if (k === 'audio' && !m.aTx) { m.aTx = t; t.direction = 'sendrecv'; await t.sender.replaceTrack(c.local.getAudioTracks()[0] || null); }
            if (k === 'video' && !m.vTx) { m.vTx = t; t.direction = 'sendrecv'; await t.sender.replaceTrack(c.camTrack && c.camTrack.enabled ? c.camTrack : null); }
          }
        }
        const ans = await pc.createAnswer();
        await pc.setLocalDescription(ans);
        S.socket.emit('call:signal', { callId, to: from, data: { sdp: pc.localDescription } });
        sendCallState();
      }
      for (const cand of m.pendingIce.splice(0)) await pc.addIceCandidate(cand).catch(() => {});
    } else if (data.candidate) {
      if (pc.remoteDescription) await pc.addIceCandidate(data.candidate).catch(() => {});
      else m.pendingIce.push(data.candidate);
    }
  } catch (e) { console.warn('signal', e); }
  renderCall();
}
let callTimer;
function startCallTimer() { clearInterval(callTimer); callTimer = setInterval(renderCall, 1000); }
async function wakeLock(on) { try { if (on) C.lock = await navigator.wakeLock?.request('screen'); else { await C.lock?.release(); C.lock = null; } } catch {} }
function newCall(o) { return { members: new Map(), facing: 'user', audioMuted: false, ...o }; }
function applySnapshot(list, prune) {
  for (const it of list || []) { if (it.user.id === S.me.id) continue; const m = memberOf(it.user.id, it.user); if (!m.pc) m.state = it.state; }
  // remove quem já recusou/saiu enquanto este aparelho ainda estava só tocando
  if (prune) { const ids = new Set((list || []).map(it => it.user.id)); for (const uid of [...C.call.members.keys()]) if (!ids.has(uid)) removeMember(uid); }
}
async function startCall(kind) {
  const chat = S.chats.get(S.current);
  if (!chat) return;
  if (C.call) return showToast('Você já está em uma chamada');
  if (!S.socket?.connected) return showToast('Sem conexão com a internet');
  audioCtx().resume?.();
  let local;
  try { local = await getMedia(kind); } catch (e) { return showToast(e.message); }
  const group = chat.type !== 'dm';
  const call = C.call = newCall({ outgoing: true, kind, chatId: chat.id, group, title: group ? chat.name : null, peer: group ? null : otherMember(chat), local, camTrack: local.getVideoTracks()[0] || null, ice: await getIce() });
  $('#localVideo').srcObject = local;
  if (!group) { const o = otherMember(chat); memberOf(o.id, o).state = 'ringing'; }
  showCallScreen();
  startRing('out'); wakeLock(true);
  try {
    const res = await emit('call:invite', { chatId: chat.id, kind });
    if (C.call !== call) return;
    call.id = res.callId; call.offlineHint = !res.online;
    applySnapshot(res.members);
    if (res.busy) { call.busy = true; stopRing(); beep([480, 480, 480], 0.25, 0.25, 0.1); }
    renderCall();
  } catch (e) { showToast(e.message); endCallUI(); }
}
function onIncoming({ callId, chatId, kind, from, title, members }) {
  if (C.call) { if (C.call.id !== callId) S.socket.emit('call:reject', { callId }); return; }
  const group = !!title || (members || []).filter(x => x.user.id !== S.me.id).length > 1;
  C.call = newCall({ id: callId, outgoing: false, kind, chatId, peer: from, group, title, ringingIn: true });
  applySnapshot(members);
  $('#inAvatar').innerHTML = avatarInner(from);
  $('#inName').textContent = title || from.name;
  $('#inKind').textContent = group ? `${firstName(from.name)} está te chamando para uma chamada ${kind === 'video' ? 'de vídeo' : 'de voz'} em grupo…` : (kind === 'video' ? 'Chamada de vídeo do Hello…' : 'Chamada de voz do Hello…');
  $('#incoming').classList.add('active');
  startRing('in');
  S.socket.emit('call:ringing', { callId });
  if (document.hidden && window.Notification?.permission === 'granted') {
    navigator.serviceWorker?.ready.then(r => r.showNotification(title || from.name, { body: kind === 'video' ? 'Chamada de vídeo recebida' : 'Chamada de voz recebida', tag: 'call-' + callId, requireInteraction: true, icon: '/icons/icon-192.png', data: { chatId } })).catch(() => {});
  }
}
async function acceptCall() {
  const call = C.call;
  if (!call || call.outgoing || !call.ringingIn) return;
  stopRing(); audioCtx().resume?.();
  $('#incoming').classList.remove('active');
  try { call.local = await getMedia(call.kind); }
  catch (e) { showToast(e.message); S.socket.emit('call:reject', { callId: call.id }); endCallUI(); return; }
  if (C.call !== call) { call.local.getTracks().forEach(t => t.stop()); return; }
  call.camTrack = call.local.getVideoTracks()[0] || null; call.ice = await getIce();
  $('#localVideo').srcObject = call.local;
  let res;
  try { res = await emit('call:accept', { callId: call.id }); } catch (e) { showToast(e.message); endCallUI(); return; }
  call.ringingIn = false;
  applySnapshot(res.members, true);
  showCallScreen(); wakeLock(true);
  // quem entra liga para cada pessoa que já está na chamada
  for (const p of res.peers) { const m = memberOf(p.id, p); m.state = 'joined'; createPeer(p.id, true); }
  renderCall();
}
function rejectCall() { const c = C.call; if (c?.ringingIn) S.socket.emit('call:reject', { callId: c.id }); endCallUI(); }
function hangup() { const c = C.call; if (c?.id) S.socket?.emit('call:end', { callId: c.id }); endCallUI(); }
function onEnded({ callId, status }) {
  const call = C.call;
  if (!call || (call.id && call.id !== callId)) return;
  const msgs = { declined: call.outgoing ? 'Chamada recusada' : 'Chamada encerrada', missed: 'Sem resposta', busy: 'Ocupado', answered_elsewhere: 'Atendida em outro aparelho' };
  if (msgs[status] && !call.connectedAt) showToast(msgs[status]);
  endCallUI();
}
function endCallUI() {
  const call = C.call; C.call = null;
  stopRing(); clearInterval(callTimer); wakeLock(false);
  for (const [, m] of call?.members || []) { clearTimeout(m.failTimer); try { m.pc?.close(); } catch {} }
  call?.local?.getTracks().forEach(t => t.stop()); call?.camTrack?.stop();
  $('#callGrid').innerHTML = ''; $('#localVideo').srcObject = null;
  $('#callScreen').hidden = true; $('#callScreen').className = 'call-screen'; $('#callBg').classList.remove('on');
  $('#incoming').classList.remove('active'); $('#callPill').hidden = true;
  if (call?.connectedAt) beep([620, 440], 0.15, 0.05, 0.08);
  loadCalls();
}
function sendCallState() {
  const c = C.call; if (!c?.id || c.ringingIn) return;
  S.socket.emit('call:state', { callId: c.id, muted: !c.local?.getAudioTracks()[0]?.enabled, camera: !!(c.camTrack && c.camTrack.enabled && c.camTrack.readyState === 'live') });
}
function onCallState({ callId, from, muted, camera }) {
  const c = C.call; if (!c || c.id !== callId) return;
  const m = memberOf(from); m.muted = muted; m.remoteCamera = camera;
  renderCall(); setTimeout(renderCall, 600);
}
function onPeerJoined({ callId, user }) {
  const c = C.call; if (!c || c.id !== callId || c.ringingIn) return;
  stopRing();
  const m = memberOf(user.id, user); m.state = 'joined'; m.ringingDevice = false;
  if (c.members.size > 1 || c.group) showToast(`${firstName(user.name)} entrou na chamada`);
  renderCall();
}
function onPeerUpdate({ callId, user, state }) {
  const c = C.call; if (!c || c.id !== callId || user.id === S.me.id) return;
  if (state === 'ringing') { const m = memberOf(user.id, user); if (!m.pc) m.state = 'ringing'; renderCall(); return; }
  const txt = { busy: 'está em outra chamada', missed: 'não atendeu', declined: 'recusou' }[state];
  if (txt && (c.group || c.members.size > 1 || c.connectedAt)) showToast(`${firstName(user.name)} ${txt}`);
  removeMember(user.id);
}
function onPeerLeft({ callId, userId }) {
  const c = C.call; if (!c || c.id !== callId) return;
  const m = c.members.get(userId);
  if (m && (c.group || c.members.size > 1)) showToast(`${firstName(m.user.name)} saiu da chamada`);
  removeMember(userId);
}
function addToCall() {
  const c = C.call; if (!c?.id || c.ringingIn) return;
  const exclude = [S.me.id, ...[...c.members.entries()].filter(([, m]) => ['joined', 'ringing'].includes(m.state)).map(([u]) => u)];
  $('#callScreen').hidden = true; $('#callPill').hidden = false;
  peopleSheet({
    title: 'Adicionar à chamada', sub: 'Até 8 pessoas por chamada', multi: true, cta: 'Chamar', exclude,
    onDone: async users => {
      closeSheet(); $('#callScreen').hidden = false; $('#callPill').hidden = true;
      try {
        await emit('call:add', { callId: c.id, userIds: users.map(u => u.id) });
        c.group = true;
        for (const u of users) { const m = memberOf(u.id, u); if (!m.pc) m.state = 'ringing'; }
        renderCall();
      } catch (e) { showToast(e.message); }
    },
  });
}
async function toggleCamera() {
  const c = C.call; if (!c) return;
  if (c.camTrack && c.camTrack.readyState === 'live') c.camTrack.enabled = !c.camTrack.enabled;
  else {
    try {
      const s = await navigator.mediaDevices.getUserMedia({ video: { facingMode: c.facing || 'user', width: { ideal: 1280 }, height: { ideal: 720 } } });
      c.camTrack = s.getVideoTracks()[0]; c.local.addTrack(c.camTrack); $('#localVideo').srcObject = c.local;
    } catch { return showToast('Não foi possível acessar a câmera'); }
  }
  for (const [, m] of c.members) await m.vTx?.sender.replaceTrack(c.camTrack.enabled ? c.camTrack : null).catch(() => {});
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
    c.local.addTrack(nt); c.camTrack = nt; c.facing = facing;
    for (const [, m] of c.members) await m.vTx?.sender.replaceTrack(nt).catch(() => {});
    $('#localVideo').srcObject = c.local; updateCallButtons();
  } catch { showToast('Não foi possível trocar de câmera'); }
}
function toggleMute() { const t = C.call?.local?.getAudioTracks()[0]; if (!t) return; t.enabled = !t.enabled; updateCallButtons(); sendCallState(); showToast(t.enabled ? 'Microfone ligado' : 'Microfone silenciado'); }
function toggleAudioMute() { const c = C.call; if (!c) return; c.audioMuted = !c.audioMuted; renderCall(); showToast(c.audioMuted ? 'Áudio da chamada silenciado' : 'Áudio da chamada ligado'); }
(() => { // arrastar a sua câmera pela tela
  const v = $('#localVideo'); let sx, sy, ox, oy, d = false;
  v.addEventListener('pointerdown', e => { d = true; sx = e.clientX; sy = e.clientY; const r = v.getBoundingClientRect(); ox = r.left; oy = r.top; v.setPointerCapture(e.pointerId); });
  v.addEventListener('pointermove', e => { if (!d) return; v.style.left = Math.max(4, Math.min(innerWidth - v.offsetWidth - 4, ox + e.clientX - sx)) + 'px'; v.style.top = Math.max(4, Math.min(innerHeight - v.offsetHeight - 4, oy + e.clientY - sy)) + 'px'; v.style.right = 'auto'; v.style.bottom = 'auto'; });
  v.addEventListener('pointerup', () => d = false);
})();

// ================= tempo real =================
function connect() {
  const socket = S.socket = io({ auth: { token: S.token }, transports: ['websocket', 'polling'] });
  let was = false;
  socket.on('connect', async () => { $('#connBanner').hidden = true; renderHero(); socket.emit('delivered:all'); if (C.call?.id && !C.call.ringingIn) socket.emit('call:resume', { callId: C.call.id }); if (was) await refreshAll(); was = true; });
  socket.on('disconnect', () => { $('#connBanner').textContent = 'Sem conexão · tentando reconectar…'; $('#connBanner').hidden = false; renderHero(); });
  socket.on('connect_error', e => { if (e.message === 'unauthorized') logout(true); else { $('#connBanner').textContent = 'Conectando…'; $('#connBanner').hidden = false; } });
  socket.on('msg:new', m => {
    const chat = S.chats.get(m.chatId);
    if (!chat) { refreshChats(); return; }
    chat.lastMessage = m;
    const arr = S.msgs.get(m.chatId);
    if (arr && !arr.some(x => x.id === m.id)) {
      if (!(m.senderId === S.me.id && arr.some(x => x.pending && x.type === m.type && (x.body || null) === (m.body || null)))) upsertMessage(m);
    }
    const mine = m.senderId === S.me.id;
    const viewing = S.current === m.chatId && !document.hidden;
    if (m.type === 'nudge' && !mine && !document.hidden) {
      shakeScreen(true);
      if (!viewing) showToast(`📳 ${memberName(chat, m.senderId).split(' ')[0]} chamou sua atenção!`, () => openThread(m.chatId));
    }
    if (!mine && m.type !== 'system') {
      socket.emit('receipt', { chatId: m.chatId, kind: viewing ? 'read' : 'delivered', at: m.createdAt });
      if (!viewing) chat.unread = (chat.unread || 0) + 1;
      onTyping({ chatId: m.chatId, userId: m.senderId, on: false });
      if (!chat.me.muted && !viewing) {
        sounds.message();
        if (!document.hidden && m.type !== 'nudge') showToast(`${chatTitle(chat)}: ${msgPreview(m, chat)}`, () => openThread(m.chatId));
      }
    }
    if (S.current === m.chatId) {
      const st = $('#messagesStream');
      const away = st.scrollHeight - st.scrollTop - st.clientHeight > 300;
      renderThreadMessages(mine);
      if (away && !mine) { const b = $('#scrollBadge'); b.textContent = (Number(b.textContent) || 0) + 1; b.hidden = false; }
    }
    renderChatList();
  });
  socket.on('msg:update', m => {
    upsertMessage(m);
    const chat = S.chats.get(m.chatId);
    if (chat?.lastMessage?.id === m.id) chat.lastMessage = m;
    if (S.current === m.chatId) renderThreadMessages();
    renderChatList();
  });
  socket.on('chat:update', c => {
    S.chats.set(c.id, c);
    if (S.current === c.id && !document.hidden) c.unread = 0;
    if (S.current === c.id) { renderThreadHead(); renderThreadMessages(); }
    renderChatList();
  });
  socket.on('receipt', ({ chatId, userId, lastRead, lastDelivered }) => {
    const chat = S.chats.get(chatId); if (!chat) return;
    const m = chat.members.find(x => x.id === userId); if (!m) return;
    m.lastRead = lastRead; m.lastDelivered = lastDelivered;
    if (userId === S.me.id && lastRead >= chatTime(chat)) chat.unread = 0;
    if (S.current === chatId) renderThreadMessages();
    renderChatList();
  });
  socket.on('typing', onTyping);
  socket.on('presence', ({ userId, online, lastSeen }) => {
    for (const c of S.chats.values()) for (const m of c.members) if (m.id === userId) { m.online = online; if (lastSeen) m.lastSeen = lastSeen; }
    renderChatList(); if (S.current) renderThreadHead();
  });
  socket.on('user:update', u => {
    if (u.id === S.me.id) { S.me = { ...S.me, ...u }; renderHero(); }
    for (const c of S.chats.values()) for (const m of c.members) if (m.id === u.id) Object.assign(m, { name: u.name, about: u.about, avatar: u.avatar });
    renderChatList(); if (S.current) { renderThreadHead(); renderThreadMessages(); }
  });
  socket.on('radar:changed', () => { if (S.view === 'conexoes') loadRadar(); });
  socket.on('call:incoming', onIncoming);
  socket.on('call:ringing', ({ callId, userId }) => { const c = C.call; if (c?.id === callId && c.members.get(userId)) { c.members.get(userId).ringingDevice = true; renderCall(); } });
  socket.on('call:peer-joined', onPeerJoined);
  socket.on('call:peer-update', onPeerUpdate);
  socket.on('call:peer-left', onPeerLeft);
  socket.on('call:signal', onSignal);
  socket.on('call:ended', onEnded);
  socket.on('call:state', onCallState);
}
async function refreshChats() { const arr = await api('/chats'); S.chats = new Map(arr.map(c => [c.id, c])); if (S.current && S.chats.has(S.current)) S.chats.get(S.current).unread = 0; renderChatList(); }
async function refreshAll() {
  try {
    await refreshChats();
    for (const id of [...S.msgs.keys()]) if (id !== S.current) S.msgs.delete(id);
    if (S.current && S.chats.has(S.current)) {
      const fresh = await api(`/chats/${S.current}/messages?limit=60`);
      const pend = (S.msgs.get(S.current) || []).filter(m => m.pending || m.failed);
      S.msgs.set(S.current, [...fresh, ...pend]);
      renderThreadHead(); renderThreadMessages(); markRead();
    }
    loadCalls();
    if (S.view === 'conexoes') loadRadar();
  } catch {}
}

// ================= sessão =================
async function boot() {
  if (!S.token) return showAuth();
  try { S.me = await api('/me'); }
  catch { if (!S.token) return; S.me = JSON.parse(store.get('hello.me') || 'null'); if (!S.me) return showAuth(); }
  store.set('hello.me', JSON.stringify(S.me));
  $('#authView').hidden = true;
  $('#appShell').hidden = false;
  renderHero();
  connect();
  try { await refreshChats(); } catch (e) { showToast(e.message); }
  loadCalls();
  refreshInstall();
  enablePush(false);
  if (store.get('hello.geo') === '1') getGeo().then(g => { if (g) { S.geo = g; if (S.view === 'conexoes') loadRadar(); } });
  const params = new URLSearchParams(location.search);
  const add = params.get('add'), open = params.get('chat');
  if (add || open || params.get('source')) history.replaceState(null, '', '/');
  if (add && add.toLowerCase() !== S.me.username) {
    try { const hits = await api('/users/search?q=' + encodeURIComponent(add)); const u = hits.find(h => h.username === add.toLowerCase()); if (u) startDM(u); } catch {}
  } else if (open && S.chats.has(open)) openThread(open);
}
function showAuth() {
  $('#appShell').hidden = true; $('#authView').hidden = false;
  // sempre volta no modo "Entrar" e limpa o que era da conta anterior
  $('.auth-seg [data-mode=login]').click();
  $('#chatListContainer').innerHTML = ''; $('#messagesStream').innerHTML = ''; $('#radarNodesLayer').innerHTML = '';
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
  S.chats.clear(); S.msgs.clear();
  closeThreadView(); closeProfileView(); closeSheet();
  if (expired) showToast('Sua sessão expirou. Entre novamente.');
  showAuth();
}
let authMode = 'login';
$$('.auth-seg .sub-seg-btn').forEach(b => b.onclick = () => {
  authMode = b.dataset.mode;
  $$('.auth-seg .sub-seg-btn').forEach(x => x.classList.toggle('active', x === b));
  $$('.reg-only').forEach(x => x.hidden = authMode !== 'register');
  $('#authSubmit').textContent = authMode === 'login' ? 'Entrar' : 'Criar conta';
  $('#authForm [name=password]').autocomplete = authMode === 'login' ? 'current-password' : 'new-password';
  $('#authError').textContent = '';
});
$('#authForm').addEventListener('submit', async e => {
  e.preventDefault();
  const f = new FormData(e.target), btn = $('#authSubmit');
  btn.disabled = true; $('#authError').textContent = '';
  try {
    const r = await api(authMode === 'login' ? '/login' : '/register', { body: { username: f.get('username'), password: f.get('password'), name: f.get('name') } });
    S.token = r.token; store.set('hello.token', r.token);
    e.target.reset();
    await boot();
    if (authMode === 'register') showToast('Conta criada! Bem-vindo ao Hello 👋');
  } catch (er) { $('#authError').textContent = er.message; }
  finally { btn.disabled = false; }
});

// ================= cliques =================
document.addEventListener('click', e => {
  const t = e.target;
  if (t.closest('[data-lbclose]')) { closeLightbox(); return; }
  const v = t.closest('[data-view]');
  if (v && v.closest('#messagesStream, #sheet')) { openLightbox(v.dataset.view, v.dataset.kind); return; }
  if (v && v.closest('.top-segmented')) { switchMainView(v.dataset.view); return; }
  const f = t.closest('[data-filter]'); if (f) { setChatFilter(f.dataset.filter); return; }
  const callAgain = t.closest('[data-callagain]');
  if (callAgain) { if (S.chats.has(callAgain.dataset.callagain)) openThread(callAgain.dataset.callagain).then(() => startCall(callAgain.dataset.kind)); return; }
  const co = t.closest('[data-chatopen]'); if (co) { if (S.chats.has(co.dataset.chatopen)) openThread(co.dataset.chatopen); return; }
  const row = t.closest('.chat-row[data-id]'); if (row) { if (!drag.suppressClick && !drag.active) openThread(row.dataset.id); return; }
  const person = t.closest('.chat-row[data-person]'); if (person) { const u = S.people.find(p => p.id === person.dataset.person); if (u) startDM(u); return; }
  const room = t.closest('[data-room]'); if (room) { openRadarRoom(room.dataset.room); return; }
  const sub = t.closest('[data-sub]'); if (sub) { openProfileSubpage(sub.dataset.sub); return; }
  const jump = t.closest('[data-jump]'); if (jump) { jumpTo(jump.dataset.jump); return; }
  const vp = t.closest('.voice-play'); if (vp) { toggleVoice(vp.closest('.voice-note')); return; }
  const tr = t.closest('.voice-track');
  if (tr && curVoice === tr.closest('.voice-note') && curAudio) { const r = tr.getBoundingClientRect(); const d = isFinite(curAudio.duration) ? curAudio.duration : Number(curVoice.dataset.dur); curAudio.currentTime = (e.clientX - r.left) / r.width * d; return; }
  const cb = t.closest('[data-callback]'); if (cb) { startCall(cb.dataset.callback); return; }
  const rt = t.closest('[data-retry]'); if (rt) { retry(rt.dataset.retry); return; }
  const rc = t.closest('[data-reacts]'); if (rc) { const m = (S.msgs.get(S.current) || []).find(x => x.id === rc.dataset.reacts); if (m) showReacts(m); return; }
  const a = t.closest('[data-action]')?.dataset.action;
  if (!a) return;
  const actions = {
    'toggle-theme': toggleTheme,
    'theme-system': () => { store.set('hello.theme', store.get('hello.theme') ? null : (document.body.classList.contains('dark') ? 'dark' : 'light')); applyTheme(); },
    'toggle-sounds': () => { store.set('hello.mute', soundsOn() ? '1' : null); renderHero(); },
    'open-profile': () => openProfileView(),
    'close-profile': () => { closeProfileView(); popLayerUI(); },
    'back-profile': backToProfileRoot,
    'save-profile': saveProfileEdits,
    'change-photo': () => pickAvatar(id => patchMe({ avatar: id }, 'Foto atualizada')),
    'change-pass': async () => { const p = $('#newPass').value; if (p.length < 6) return showToast('A senha precisa ter 6 caracteres ou mais'); await patchMe({ password: p }, 'Senha alterada'); $('#newPass').value = ''; },
    'delete-account': async () => {
      if (!confirm('Apagar sua conta? Seu perfil, fotos e acesso serão removidos e você sairá de todas as conversas. Isso não pode ser desfeito.')) return;
      const pw = prompt('Digite sua senha para confirmar'); if (!pw) return;
      try { await api('/me', { method: 'DELETE', body: { password: pw } }); logout(true); setTimeout(() => showToast('Sua conta foi apagada'), 60); } catch (er) { showToast(er.message); }
    },
    'logout-others': async () => { try { await api('/logout-others', { body: {} }); showToast('Outros aparelhos desconectados'); } catch (er) { showToast(er.message); } },
    'toggle-radar-visible': () => patchMe({ radarVisible: !(S.me.radarVisible !== false) }),
    'toggle-receipts': () => patchMe({ readReceipts: !(S.me.readReceipts !== false) }).then(refreshChats),
    'toggle-notif': () => enablePush(true),
    'logout': () => { if (confirm('Sair da sua conta neste aparelho?')) logout(); },
    'share-invite': () => { closeSheet(); shareInvite(); },
    'install': showInstall,
    'dismiss-install': () => { store.set('hello.installDismissed', '1'); renderChatList(); },
    'new-chat': newChatSheet,
    'new-group': () => { closeSheet(); newGroupFlow(); },
    'toggle-search': toggleSearchPill,
    'clear-search': clearSearchPill,
    'open-intent': openIntentSheet,
    'radar-geo': enableGeo,
    'close-thread': () => { closeThreadView(); popLayerUI(); },
    'chat-info': chatInfo,
    'save-room': async () => {
      const chat = S.chats.get(S.current); if (!chat) return;
      try { Object.assign(chat, await api(`/chats/${chat.id}/me`, { method: 'PATCH', body: { saved: !chat.me.saved } })); renderThreadHead(); renderChatList(); showToast(chat.me.saved ? 'Salvo na aba Grupos' : 'Removido dos Grupos'); } catch (er) { showToast(er.message); }
    },
    'call-audio': () => { closeSheet(); startCall('audio'); },
    'call-video': () => { closeSheet(); startCall('video'); },
    'call-accept': acceptCall, 'call-reject': rejectCall, 'call-hangup': hangup,
    'call-mute': toggleMute, 'call-camera': toggleCamera, 'call-flip': flipCamera, 'call-audio-mute': toggleAudioMute, 'call-add': addToCall,
    'call-minimize': () => { $('#callScreen').hidden = true; $('#callPill').hidden = false; },
    'call-restore': () => { $('#callScreen').hidden = false; $('#callPill').hidden = true; },
    'attach': attachSheet,
    'emoji-panel': () => { $('#emojiPanel').hidden ? openEmojiPanel() : (closeEmojiPanel(), $('#threadInput').focus()); },
    'nudge': sendNudge,
    'sticker-create': pickStickerImage,
    'camera': () => { $('#fileCamera').value = ''; $('#fileCamera').click(); },
    'cancel-reply': () => { if (S.editing) { S.editing = null; $('#threadInput').value = ''; autoSize(); updateSendBtn(); } S.replyTo = null; updateReplyBar(); },
    'rec-cancel': () => stopRecording(false),
    'rec-send': () => stopRecording(true),
    'scroll-bottom': () => { const st = $('#messagesStream'); st.scrollTo({ top: st.scrollHeight, behavior: 'smooth' }); $('#scrollBadge').textContent = ''; $('#scrollBadge').hidden = true; },
  };
  actions[a]?.();
});

// voltar do Android / navegador fecha a camada aberta
window.addEventListener('popstate', () => {
  if (S.skipPop) { S.skipPop = false; return; }
  if ($('#sheetBackdrop').classList.contains('active')) { closeSheet(); pushLayer('again'); return; }
  if (!$('#lightbox').hidden) { closeLightbox(); pushLayer('again'); return; }
  if ($$('.profile-subpage.active').some(p => p.id !== 'profileRootView')) { backToProfileRoot(); pushLayer('profile'); return; }
  if ($('#profileRootView').classList.contains('active')) { closeProfileView(); return; }
  if ($('#threadView').classList.contains('active')) closeThreadView();
});

// barra de mensagem
const input = $('#threadInput');
$('#composer').addEventListener('submit', e => { e.preventDefault(); input.value.trim() ? sendThreadMessage() : startRecording(); });
input.addEventListener('input', () => {
  autoSize(); updateSendBtn();
  if (S.current) store.set('hello.draft.' + S.current, input.value || null);
  sendTyping(!!input.value.trim());
});
input.addEventListener('keydown', e => {
  if (e.key === 'Enter' && !e.shiftKey && !e.isComposing && matchMedia('(pointer: fine)').matches) { e.preventDefault(); sendThreadMessage(); }
  if (e.key === 'Escape') { S.replyTo = null; S.editing = null; updateReplyBar(); }
});
input.addEventListener('paste', e => { const fs = [...(e.clipboardData?.files || [])]; if (fs.length) { e.preventDefault(); fs.slice(0, 10).forEach(x => sendFile(x)); } });

const stream = $('#messagesStream');
stream.addEventListener('scroll', () => { if (stream.scrollTop < 80) loadOlder(); updateScrollBtn(); }, { passive: true });
// duplo toque = ❤️ (como no original), toque longo / clique direito = ações
stream.addEventListener('dblclick', e => {
  const r = e.target.closest('.msg-bubble-row'); if (!r || e.target.closest('a,video,button,.msg-text')) return;
  react(r.dataset.id, '❤️');
});
let lastTap = { id: null, t: 0 }, lpTimer, lpStart;
stream.addEventListener('touchstart', e => {
  const r = e.target.closest('.msg-bubble-row'); if (!r || e.target.closest('.msg-text a,.voice-play,.voice-track')) return;
  const tt = e.touches[0]; lpStart = { x: tt.clientX, y: tt.clientY };
  lpTimer = setTimeout(() => { navigator.vibrate?.(15); lpStart = null; msgActions(r.dataset.id); }, 450);
}, { passive: true });
stream.addEventListener('touchmove', e => { const tt = e.touches[0]; if (lpStart && Math.hypot(tt.clientX - lpStart.x, tt.clientY - lpStart.y) > 10) clearTimeout(lpTimer); }, { passive: true });
stream.addEventListener('touchend', e => {
  clearTimeout(lpTimer);
  const r = e.target.closest('.msg-bubble-row'); if (!r || !lpStart || e.target.closest('a,video,button')) return;
  const now = Date.now();
  if (lastTap.id === r.dataset.id && now - lastTap.t < 320) { e.preventDefault(); react(r.dataset.id, '❤️'); lastTap = { id: null, t: 0 }; }
  else lastTap = { id: r.dataset.id, t: now };
});
stream.addEventListener('contextmenu', e => {
  const r = e.target.closest('.msg-bubble-row'); if (!r || e.target.closest('.msg-text a')) return;
  e.preventDefault(); msgActions(r.dataset.id);
});
$('#threadView').addEventListener('dragover', e => { if (S.current) e.preventDefault(); });
$('#threadView').addEventListener('drop', e => { if (!S.current) return; e.preventDefault(); [...e.dataTransfer.files].slice(0, 10).forEach(f => sendFile(f)); });

document.addEventListener('keydown', e => { if (e.key === 'Escape') { closeSheet(); closeLightbox(); } });
document.addEventListener('visibilitychange', () => {
  if (!document.hidden) { markRead(); if (S.socket && !S.socket.connected) S.socket.connect(); if (S.view === 'conexoes') loadRadar(); }
  else sendTyping(false);
});
setInterval(() => { if (S.me) { renderChatList(); if (S.current) renderThreadHead(); } }, 60000);
setInterval(() => { if (S.me && S.view === 'conexoes' && !document.hidden) loadRadar(); }, 30000);
navigator.serviceWorker?.addEventListener('message', e => { if (e.data?.type === 'open-chat' && S.chats.has(e.data.chatId)) openThread(e.data.chatId); });
if ('serviceWorker' in navigator) navigator.serviceWorker.register('/sw.js').catch(() => {});

boot();
})();
