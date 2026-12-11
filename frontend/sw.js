// Rozgar Pakistan Update LMS — service worker (PWA).
// App shell is cached so the LMS opens fast and still loads offline;
// API calls always go to the network so students always see fresh data.
// Cache name MUST change on every frontend deploy that changes the app
// shell (js/app.js, css/style.css, …). The fetch handler serves the shell
// cache-first, so a stale cache name would keep serving the old code
// forever — that is what hid the 2 Dec 2026 delete fix from the live
// retest (old app.js kept running after deploy). Bump the number, deploy,
// and the new worker installs, caches fresh files and deletes this one.
var CACHE = "rpu-lms-v18";
var SHELL = [
  "/",
  "/manifest.webmanifest",
  "/css/style.css",
  "/js/app.js",
  "/js/config.js",
  "/assets/logo.png",
  "/assets/hero.jpg",
  "/assets/asf.jpg",
  "/assets/icon-192.png",
  "/assets/icon-512.png",
  "/assets/stickers/trophy.png",
  "/assets/stickers/books.png",
  "/assets/stickers/thumbs-up.png",
  "/assets/stickers/graduation-cap.png"
];
// NOTE: "/index.html" is deliberately NOT in this list. Vercel's cleanUrls
// redirects /index.html to / (HTTP 308), and cache.addAll fails the whole
// service-worker install when any one entry redirects — which left the site
// with no service worker at all, so Chrome never offered "Install app".
// "/" already caches the exact same HTML, so nothing is lost.


self.addEventListener("install", function (e) {
  e.waitUntil(
    caches.open(CACHE).then(function (cache) {
      // Cache each shell file on its own: one file failing must never
      // abort the whole install (that is what hid the "Install app"
      // option before). Failures are swallowed on purpose.
      return Promise.all(SHELL.map(function (url) {
        return cache.add(url).catch(function () {});
      }));
    }).then(function () { return self.skipWaiting(); })
  );
});

self.addEventListener("activate", function (e) {
  e.waitUntil(
    caches.keys().then(function (keys) {
      return Promise.all(keys.filter(function (k) { return k !== CACHE; }).map(function (k) { return caches.delete(k); }));
    }).then(function () { return self.clients.claim(); })
  );
});

self.addEventListener("fetch", function (e) {
  var url = new URL(e.request.url);
  // Never cache API traffic or non-GET requests.
  if (e.request.method !== "GET" || url.pathname.indexOf("/api/") === 0) return;
  // App shell / static assets.
  // The two JS files are the code itself: always try the network first so
  // a deploy reaches students at once (a stale app.js once hid a fix from
  // a live retest). On network failure fall back to the cached copy, so
  // offline loads still work. Images/CSS stay cache-first.
  if (url.origin === self.location.origin) {
    if (url.pathname === "/js/app.js" || url.pathname === "/js/config.js" || url.pathname === "/css/style.css" || url.pathname === "/") {
      e.respondWith(
        fetch(e.request).then(function (res) {
          var copy = res.clone();
          caches.open(CACHE).then(function (cache) { cache.put(e.request, copy); });
          return res;
        }).catch(function () { return caches.match(e.request); })
      );
      return;
    }
    e.respondWith(
      caches.match(e.request).then(function (hit) {
        return hit || fetch(e.request).then(function (res) {
          var copy = res.clone();
          caches.open(CACHE).then(function (cache) { cache.put(e.request, copy); });
          return res;
        });
      })
    );
  }
});
