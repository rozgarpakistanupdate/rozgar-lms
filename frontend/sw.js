// Rozgar Pakistan Update LMS — service worker (PWA).
// App shell is cached so the LMS opens fast and still loads offline;
// API calls always go to the network so students always see fresh data.
var CACHE = "rpu-lms-v1";
var SHELL = [
  "/",
  "/index.html",
  "/manifest.webmanifest",
  "/css/style.css",
  "/js/app.js",
  "/js/config.js",
  "/assets/logo.png",
  "/assets/hero.jpg",
  "/assets/asf.jpg",
  "/assets/icon-192.png",
  "/assets/icon-512.png"
];

self.addEventListener("install", function (e) {
  e.waitUntil(
    caches.open(CACHE).then(function (cache) { return cache.addAll(SHELL); })
      .then(function () { return self.skipWaiting(); })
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
  // App shell / static assets: cache first, fall back to network.
  if (url.origin === self.location.origin) {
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
