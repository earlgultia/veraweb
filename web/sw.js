const CACHE_PREFIX = 'veralume-pwa-';
const CACHE_NAME = `${CACHE_PREFIX}__BUILD_VERSION__`;

self.addEventListener('install', (event) => {
  event.waitUntil((async () => {
    const cache = await caches.open(CACHE_NAME);
    await cache.addAll([
      '.',
      'index.html',
      'manifest.json',
      'favicon.png',
      'icons/Icon-192.png',
      'icons/Icon-512.png',
    ]);
    try {
      const response = await fetch('precache_manifest.json');
      if (response.ok) {
        const manifest = await response.json();
        const entries = Array.isArray(manifest)
          ? manifest
          : (Array.isArray(manifest.entries) ? manifest.entries : []);
        const urls = entries
          .map((entry) => typeof entry === 'string' ? entry : entry?.url)
          .filter((url) => typeof url === 'string'
            && !url.endsWith('.map')
            && !url.endsWith('/veralume.db'));
        await Promise.all(urls.map(async (url) => {
          try {
            const asset = await fetch(url);
            if (asset.ok) await cache.put(url, asset);
          } catch (_) {}
        }));
      }
    } catch (_) {}
    await self.skipWaiting();
  })());
});

self.addEventListener('activate', (event) => {
  event.waitUntil((async () => {
    const names = await caches.keys();
    await Promise.all(names
      .filter((name) => name.startsWith(CACHE_PREFIX) && name !== CACHE_NAME)
      .map((name) => caches.delete(name)));
    await self.clients.claim();
  })());
});

self.addEventListener('fetch', (event) => {
  const request = event.request;
  if (request.method !== 'GET') return;
  const url = new URL(request.url);
  if (url.origin !== self.location.origin) return;
  // The bundled Bible is seeded into IndexedDB. Don't keep a second 53 MB copy
  // in Cache Storage on iPhones with tighter website storage quotas.
  if (url.pathname.endsWith('/veralume.db')) {
    event.respondWith(fetch(request));
    return;
  }

  if (request.mode === 'navigate') {
    event.respondWith(fetch(request).then((response) => {
      if (response.ok) caches.open(CACHE_NAME).then((cache) => cache.put('index.html', response.clone()));
      return response;
    }).catch(async () => (await caches.match(request)) || (await caches.match('index.html'))));
    return;
  }

  event.respondWith(caches.open(CACHE_NAME).then(async (cache) => {
    const cached = await cache.match(request);
    if (cached) return cached;
    const response = await fetch(request);
    if (response.ok || response.type === 'opaque') {
      try { await cache.put(request, response.clone()); } catch (_) {}
    }
    return response;
  }));
});
