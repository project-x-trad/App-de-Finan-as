// Service worker do Hello: instalação offline do app e notificações push
const CACHE = 'hello-v9';
const SHELL = ['/', '/index.html', '/orbita.css', '/emoji-font.css', '/emoji-pt.json', '/styles.css', '/app.js', '/manifest.webmanifest', '/icons/icon-192.png', '/icons/icon-512.png'];

self.addEventListener('install', e => {
  e.waitUntil(caches.open(CACHE).then(c => c.addAll(SHELL)).then(() => self.skipWaiting()));
});
self.addEventListener('activate', e => {
  e.waitUntil(caches.keys().then(keys => Promise.all(keys.filter(k => k !== CACHE).map(k => caches.delete(k)))).then(() => self.clients.claim()));
});
self.addEventListener('fetch', e => {
  const url = new URL(e.request.url);
  if (e.request.method !== 'GET' || url.origin !== location.origin) return;
  if (url.pathname.startsWith('/api') || url.pathname.startsWith('/socket.io')) return;
  if (url.pathname.startsWith('/media/')) {
    // mídias são imutáveis: cache primeiro
    e.respondWith(caches.open('hello-media').then(async c => {
      const hit = await c.match(e.request);
      if (hit) return hit;
      const res = await fetch(e.request);
      if (res.ok && res.status === 200) c.put(e.request, res.clone());
      return res;
    }));
    return;
  }
  // app: rede primeiro, cache se estiver offline
  e.respondWith(fetch(e.request).then(res => {
    if (res.ok) { const copy = res.clone(); caches.open(CACHE).then(c => c.put(e.request, copy)); }
    return res;
  }).catch(() => caches.match(e.request).then(r => r || caches.match('/'))));
});

self.addEventListener('push', e => {
  let d = {};
  try { d = e.data.json(); } catch { d = { title: 'Hello', body: e.data?.text() }; }
  const isCall = d.kind === 'call';
  e.waitUntil((async () => {
    const wins = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
    if (!isCall && wins.some(w => w.visibilityState === 'visible')) return;
    await self.registration.showNotification(d.title || 'Hello', {
      body: d.body || '',
      icon: '/icons/icon-192.png',
      badge: '/icons/badge-96.png',
      tag: isCall ? 'call-' + d.callId : 'chat-' + d.chatId,
      renotify: true,
      requireInteraction: isCall,
      vibrate: isCall ? [500, 250, 500, 250, 500] : [120],
      data: { chatId: d.chatId, kind: d.kind },
    });
  })());
});

self.addEventListener('notificationclick', e => {
  e.notification.close();
  const chatId = e.notification.data?.chatId;
  e.waitUntil((async () => {
    const wins = await self.clients.matchAll({ type: 'window', includeUncontrolled: true });
    for (const w of wins) {
      if ('focus' in w) { await w.focus(); w.postMessage({ type: 'open-chat', chatId }); return; }
    }
    await self.clients.openWindow('/?chat=' + encodeURIComponent(chatId || ''));
  })());
});
