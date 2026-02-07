// Service worker deshabilitado para evitar caché en Flutter Web.
self.addEventListener("install", function(event) {
  self.skipWaiting();
});
self.addEventListener("activate", function(event) {
  clients.claim();
});