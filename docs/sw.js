const cacheName='clipora-web-v5';
const assets=['./','style.css','app.js','install.js','icon-192.png','icon-512.png','app.webmanifest'];
self.oninstall=e=>e.waitUntil(caches.open(cacheName).then(c=>c.addAll(assets)).then(()=>self.skipWaiting()));
self.onactivate=e=>e.waitUntil(caches.keys().then(keys=>Promise.all(
  keys.filter(k=>k.startsWith('clipora-web-') && k!==cacheName).map(k=>caches.delete(k))
)).then(()=>self.clients.claim()));
self.onfetch=e=>{
  const u=new URL(e.request.url);
  u.hash='';
  if(e.request.method!=='GET'||!assets.some(path=>new URL(path,self.registration.scope).href===u.href))return;
  e.respondWith(fetch(e.request).catch(()=>caches.open(cacheName).then(c=>c.match(u.href))));
};
