/**
 * AnxietyCore — sw.js
 * Service Worker: Offline Shell Cache + Network-First Strategy
 *
 * Strategy:
 *   - Shell (index.html, core JS, CSS): Cache-first with background revalidation
 *   - Supabase API calls: Network-first, fall through silently (never cache auth)
 *   - Assets (images, fonts): Cache-first
 *   - Offline fallback: Serve cached shell so the app always loads
 *
 * Philosophy:
 *   - Never cache auth tokens or Supabase session data
 *   - Offline = shell renders, user sees friendly message, syncs on reconnect
 *   - No background sync for sensitive user data (mood logs, AI messages)
 *   - Lightweight: under 200 lines
 */
'use strict';

var CACHE_VERSION  = 'anxietycore-v10.0';
var SHELL_CACHE    = CACHE_VERSION + '-shell';
var ASSET_CACHE    = CACHE_VERSION + '-assets';

// Core shell files — always cache these
var SHELL_FILES = [
  '/',
  '/index.html',
  '/manifest.json',
  '/config.js',
  '/storage.js',
  '/data.js',
  '/access-control.js',
  '/auth.js',
  '/app.js',
  '/phase2.js',
  '/phase3.js',
  '/phase4.js',
  '/phase5.js',
  '/phase6.js',
  '/phase7.js',
  '/phase8.js',
  '/phase9.js',
  '/phase10.js'
];

// ─────────────────────────────────────────────────────────────────────────
// INSTALL — pre-cache shell
// ─────────────────────────────────────────────────────────────────────────
self.addEventListener('install', function (event) {
  event.waitUntil(
    caches.open(SHELL_CACHE).then(function (cache) {
      // Cache each file individually — if one fails, others still cache
      return Promise.allSettled(
        SHELL_FILES.map(function (url) {
          return cache.add(url).catch(function (err) {
            console.warn('[sw] Failed to pre-cache:', url, err);
          });
        })
      );
    }).then(function () {
      return self.skipWaiting();
    })
  );
});

// ─────────────────────────────────────────────────────────────────────────
// ACTIVATE — clean up old caches
// ─────────────────────────────────────────────────────────────────────────
self.addEventListener('activate', function (event) {
  event.waitUntil(
    caches.keys().then(function (keys) {
      return Promise.all(
        keys.filter(function (key) {
          return key !== SHELL_CACHE && key !== ASSET_CACHE;
        }).map(function (key) {
          console.log('[sw] Removing old cache:', key);
          return caches.delete(key);
        })
      );
    }).then(function () {
      return self.clients.claim();
    })
  );
});

// ─────────────────────────────────────────────────────────────────────────
// FETCH — routing strategy
// ─────────────────────────────────────────────────────────────────────────
self.addEventListener('fetch', function (event) {
  var req = event.request;
  var url = new URL(req.url);

  // Never intercept: Supabase, analytics, auth endpoints
  if (
    url.hostname.includes('supabase.co') ||
    url.hostname.includes('supabase.io') ||
    url.hostname.includes('placehold.co') ||
    url.pathname.includes('/auth/') ||
    req.method !== 'GET'
  ) {
    return; // Let browser handle normally
  }

  // Shell files: stale-while-revalidate
  var isShell = SHELL_FILES.some(function (f) {
    return url.pathname === f || url.pathname === '/' && f === '/index.html';
  });

  if (isShell || url.pathname.endsWith('.html') || url.pathname.endsWith('.js')) {
    event.respondWith(_staleWhileRevalidate(req, SHELL_CACHE));
    return;
  }

  // Static assets: cache-first
  if (
    url.pathname.match(/\.(png|jpg|jpeg|gif|svg|webp|ico|woff|woff2|ttf|css)$/)
  ) {
    event.respondWith(_cacheFirst(req, ASSET_CACHE));
    return;
  }

  // Everything else: network-first with shell fallback
  event.respondWith(_networkFirstWithFallback(req));
});

// ─────────────────────────────────────────────────────────────────────────
// STRATEGIES
// ─────────────────────────────────────────────────────────────────────────
function _staleWhileRevalidate(req, cacheName) {
  return caches.open(cacheName).then(function (cache) {
    return cache.match(req).then(function (cached) {
      var fetchPromise = fetch(req).then(function (response) {
        if (response && response.status === 200) {
          cache.put(req, response.clone());
        }
        return response;
      }).catch(function () { return null; });

      return cached || fetchPromise;
    });
  });
}

function _cacheFirst(req, cacheName) {
  return caches.open(cacheName).then(function (cache) {
    return cache.match(req).then(function (cached) {
      if (cached) return cached;
      return fetch(req).then(function (response) {
        if (response && response.status === 200) {
          cache.put(req, response.clone());
        }
        return response;
      }).catch(function () {
        return new Response('', { status: 503 });
      });
    });
  });
}

function _networkFirstWithFallback(req) {
  return fetch(req).then(function (response) {
    return response;
  }).catch(function () {
    // Offline: return cached shell (app will show offline state)
    return caches.match('/index.html').then(function (cached) {
      return cached || new Response(
        '<html><body style="background:#080808;color:#f7f2ea;font-family:sans-serif;display:flex;align-items:center;justify-content:center;height:100vh;margin:0">'
        + '<div style="text-align:center"><div style="font-size:2rem;margin-bottom:12px">🧠</div>'
        + '<div style="color:#D4AF37;font-weight:700">AnxietyCore</div>'
        + '<div style="color:#888;font-size:0.85rem;margin-top:8px">Reconnecting…</div></div></body></html>',
        { headers: { 'Content-Type': 'text/html' } }
      );
    });
  });
}

// ─────────────────────────────────────────────────────────────────────────
// PUSH NOTIFICATIONS
// ─────────────────────────────────────────────────────────────────────────
self.addEventListener('push', function (event) {
  if (!event.data) return;

  var data;
  try { data = event.data.json(); }
  catch (e) { data = { title: 'AnxietyCore', body: event.data.text() }; }

  var title   = data.title   || 'AnxietyCore';
  var options = {
    body:    data.body    || 'Check in with your recovery today.',
    icon:    data.icon    || 'https://placehold.co/192x192/080808/D4AF37?text=AC',
    badge:   data.badge   || 'https://placehold.co/72x72/080808/D4AF37?text=AC',
    tag:     data.tag     || 'anxietycore-general',
    data:    data.data    || { url: '/' },
    vibrate: [100, 50, 100],
    requireInteraction: false,
    silent: false,
    actions: data.actions || []
  };

  event.waitUntil(
    self.registration.showNotification(title, options)
  );
});

// ─────────────────────────────────────────────────────────────────────────
// NOTIFICATION CLICK
// ─────────────────────────────────────────────────────────────────────────
self.addEventListener('notificationclick', function (event) {
  event.notification.close();

  var targetUrl = (event.notification.data && event.notification.data.url) || '/';

  event.waitUntil(
    clients.matchAll({ type: 'window', includeUncontrolled: true }).then(function (clientList) {
      // Focus existing tab if open
      for (var i = 0; i < clientList.length; i++) {
        var c = clientList[i];
        if (c.url.includes(self.location.origin) && 'focus' in c) {
          c.focus();
          c.postMessage({ type: 'NOTIFICATION_CLICK', url: targetUrl });
          return;
        }
      }
      // Open new tab
      if (clients.openWindow) {
        return clients.openWindow(targetUrl);
      }
    })
  );
});

// ─────────────────────────────────────────────────────────────────────────
// BACKGROUND SYNC (lightweight offline draft save)
// ─────────────────────────────────────────────────────────────────────────
self.addEventListener('sync', function (event) {
  if (event.tag === 'anxietycore-sync-checkin') {
    event.waitUntil(_syncOfflineCheckIns());
  }
});

async function _syncOfflineCheckIns() {
  // Notify all open clients to sync their offline queue
  var clientList = await clients.matchAll({ type: 'window' });
  clientList.forEach(function (c) {
    c.postMessage({ type: 'SYNC_OFFLINE_DATA' });
  });
}
