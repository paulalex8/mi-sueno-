/* Mi salud, Mi sueño y Mi sol sin internet.
   Con internet: siempre la versión más nueva (y se guarda una copia).
   Sin internet: la última copia guardada, para que la app abra y funcione igual.
   Clima, aire, mensajes y Xbox van directo a internet; la página guarda sola lo último que bajó. */
const V = 'v53';
const PAG = 'misalud-paginas-' + V, LIB = 'misalud-libs-1', MAPA = 'misalud-mapa-1', DAT = 'misalud-datos-1';
const QUEDAN = [PAG, LIB, MAPA, DAT];
const BASE = new URL('./', self.location).pathname; /* /mi-sueno-/ */
const SHELL = ['', 'cielo.js', 'rutinas.js', 'pasar.js', 'manifest.json', 'icon-180.png', 'icon-512.png', 'enlace.json',
  'salud/', 'salud/vacio.html', 'salud/manifest.json', 'salud/icon-180.png', 'salud/icon-512.png', 'salud/logo-pc.png',
  'sol/', 'sol/manifest.json', 'sol/icon-180.png', 'sol/icon-512.png'];
const LIBS = ['https://cdn.jsdelivr.net/npm/mqtt@5.10.1/dist/mqtt.min.js',
  'https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.js',
  'https://cdnjs.cloudflare.com/ajax/libs/leaflet/1.9.4/leaflet.min.css'];
const LIB_HOSTS = new Set(['cdn.jsdelivr.net', 'cdnjs.cloudflare.com', 'fonts.googleapis.com', 'fonts.gstatic.com']);
const MAX_MAPA = 700;

/* la misma página con o sin ?v=... o index.html se guarda una sola vez */
const clave = u => { let p = u.pathname; if (p.endsWith('/index.html')) p = p.slice(0, -10); return location.origin + p; };

self.addEventListener('install', e => {
  self.skipWaiting();
  e.waitUntil((async () => {
    const c = await caches.open(PAG);
    await Promise.all(SHELL.map(async s => {
      try { const u = new URL(BASE + s, location.origin), r = await fetch(u.href, { cache: 'no-store' }); if (r.ok) await c.put(clave(u), r); } catch (e) {}
    }));
    const l = await caches.open(LIB);
    await Promise.all(LIBS.map(async s => { try { if (!(await l.match(s))) { const r = await fetch(s, { mode: 'no-cors' }); await l.put(s, r); } } catch (e) {} }));
  })());
});

self.addEventListener('activate', e => {
  e.waitUntil((async () => {
    for (const k of await caches.keys()) if (!QUEDAN.includes(k) && (k.startsWith('misalud-') || k.startsWith('mi-sueno-v') || k.startsWith('mi-sol-'))) await caches.delete(k);
    await self.clients.claim();
  })());
});

const conTiempo = (p, ms) => new Promise((ok, mal) => { const t = setTimeout(() => mal(new Error('lento')), ms); p.then(r => { clearTimeout(t); ok(r); }, e => { clearTimeout(t); mal(e); }); });

/* Safari no acepta respuestas redirigidas para abrir una página: se entregan como respuesta normal */
const limpia = r => r.redirected ? r.blob().then(b => new Response(b, { status: r.status, statusText: r.statusText, headers: r.headers })) : r;

/* Páginas y archivos propios: se abren AL INSTANTE desde la copia guardada y por detrás se baja la nueva.
   - Lo que se pide con "no-store" (la revisión de versión, enlace.json…) va primero a internet.
   - Lo que trae ?v=… (Mi sueño, Mi sol, scripts) se guarda por versión: si la versión es nueva, se baja; si no, sale de la copia.
   - Sin internet: la última copia que haya. */
async function propio(e, req, u) {
  const c = await caches.open(PAG), forzar = req.cache === 'no-store' || req.cache === 'reload';
  const v = !forzar && u.searchParams.get('v'), kBase = clave(u), kVer = v ? kBase + '?v=' + v : null;
  const pagina = req.mode === 'navigate' || req.destination === 'document' || req.destination === 'iframe';
  const red = fetch(u.href, { cache: 'no-store', credentials: 'same-origin' }).then(async r => {
    if (r.ok) {
      const r2 = await limpia(r);
      try {
        await c.put(kBase, r2.clone());
        if (kVer) { await c.put(kVer, r2.clone()); for (const k of await c.keys()) { const x = new URL(k.url); if (x.pathname === u.pathname.replace(/index\.html$/, '') && x.search && x.search !== '?v=' + v) await c.delete(k); } }
      } catch (er) {}
      return r2;
    }
    return r;
  });
  if (!forzar) {
    const m = await c.match(kVer || kBase);
    if (m) { e.waitUntil(red.catch(() => {})); return m; }
    /* versión que aún no está guardada: se espera poquito a internet; si está lento, sale la copia anterior y la nueva queda para la próxima */
    if (kVer) {
      const viejo = await c.match(kBase);
      if (viejo) { e.waitUntil(red.catch(() => {})); try { const r = await conTiempo(red, 2500); if (r.ok) return r; } catch (er) {} return viejo; }
    }
  }
  try {
    const r = await conTiempo(red, navigator.onLine === false ? 1500 : 8000);
    if (r.ok || r.status === 404) return r;
    throw new Error('red ' + r.status);
  } catch (er) {
    const m = await c.match(kBase); if (m) return m;
    if (pagina) {
      const carpeta = location.origin + u.pathname.replace(/[^/]*$/, '');
      const otra = await c.match(carpeta) || await c.match(location.origin + BASE + 'salud/');
      if (otra) return otra;
    }
    return red;
  }
}

async function cachePrimero(req, nombre) {
  const c = await caches.open(nombre), m = await c.match(req, { ignoreVary: true });
  if (m) return m;
  const r = await fetch(req);
  if (r.ok || r.type === 'opaque') { try { await c.put(req, r.clone()); } catch (e) {} }
  return r;
}

let podando = false;
async function mapa(req) {
  const c = await caches.open(MAPA), m = await c.match(req);
  if (m) return m;
  const r = await fetch(req);
  if (r.ok || r.type === 'opaque') {
    try { await c.put(req, r.clone()); } catch (e) {}
    if (!podando) { podando = true; c.keys().then(ks => Promise.all(ks.slice(0, Math.max(0, ks.length - MAX_MAPA)).map(k => c.delete(k)))).finally(() => { podando = false; }); }
  }
  return r;
}

self.addEventListener('fetch', e => {
  const req = e.request; if (req.method !== 'GET') return;
  const u = new URL(req.url);
  if (u.origin === location.origin) {
    if (!u.pathname.startsWith(BASE) || u.pathname.startsWith(BASE + 'gym/')) return;
    e.respondWith(propio(e, req, u));
  } else if (LIB_HOSTS.has(u.hostname)) {
    e.respondWith(cachePrimero(req, LIB));
  } else if (u.hostname === 'tile.openstreetmap.org') {
    e.respondWith(mapa(req));
  }
});
