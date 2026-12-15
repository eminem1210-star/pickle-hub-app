// 家族共有アプリ Service Worker
// スコープ: このファイルのあるフォルダ（family-app/）配下のみ
// 方針:
//  - ページ遷移（HTML）はネットワーク優先。失敗したらキャッシュ、それも無ければ offline.html
//  - 同一オリジンの静的ファイルはキャッシュ優先＋裏で更新（stale-while-revalidate）
//  - Supabase など他オリジンへのリクエストには一切介入しない（キャッシュしない）
const CACHE_VERSION = 'v3';
const CACHE_NAME = 'family-app-' + CACHE_VERSION;

const PRECACHE_URLS = [
  './',
  './index.html',
  './offline.html',
  './manifest.webmanifest',
  './icon.svg'
];

self.addEventListener('install', (event) => {
  event.waitUntil(
    caches.open(CACHE_NAME)
      .then((cache) => cache.addAll(PRECACHE_URLS))
      .then(() => self.skipWaiting())
  );
});

self.addEventListener('activate', (event) => {
  event.waitUntil(
    caches.keys()
      .then((keys) => Promise.all(
        keys.filter((key) => key !== CACHE_NAME).map((key) => caches.delete(key))
      ))
      .then(() => self.clients.claim())
  );
});

self.addEventListener('fetch', (event) => {
  const request = event.request;

  // GET 以外は介入しない
  if (request.method !== 'GET') return;

  const url = new URL(request.url);

  // 他オリジン（Supabase API・CDN など）は素通り。絶対にキャッシュしない
  if (url.origin !== self.location.origin) return;

  // ページ遷移: ネットワーク優先 → キャッシュ → オフラインページ
  if (request.mode === 'navigate') {
    event.respondWith(
      fetch(request)
        .then((response) => {
          const copy = response.clone();
          caches.open(CACHE_NAME).then((cache) => cache.put(request, copy));
          return response;
        })
        .catch(() => caches.match(request, { ignoreSearch: true })
          .then((cached) => cached || caches.match('./offline.html')))
    );
    return;
  }

  // 静的ファイル: キャッシュ優先＋裏で更新
  event.respondWith(
    caches.match(request, { ignoreSearch: true }).then((cached) => {
      const network = fetch(request)
        .then((response) => {
          if (response && response.ok) {
            const copy = response.clone();
            caches.open(CACHE_NAME).then((cache) => cache.put(request, copy));
          }
          return response;
        })
        .catch(() => cached);
      return cached || network;
    })
  );
});
