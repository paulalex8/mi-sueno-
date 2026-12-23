/* Mi sol ya usa el de la carpeta de arriba (../sw.js), que deja funcionar sin internet a Mi sueño, Mi sol y Mi salud juntos.
   Este se quita solo para no estorbar. */
self.addEventListener('install', () => self.skipWaiting());
self.addEventListener('activate', e => e.waitUntil(self.registration.unregister()));
