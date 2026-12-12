const cacheName='clipora-web-v2';
self.oninstall=e=>e.waitUntil(caches.open(cacheName).then(c=>c.addAll(['./','style.css','app.js','icon-192.png','icon-512.png','app.webmanifest'])));
self.onfetch=e=>{
  const u=new URL(e.request.url);
  if(e.request.method==='GET' && u.href.startsWith(self.registration.scope) && !u.search && !u.pathname.endsWith('.mp4'))
    e.respondWith(fetch(e.request).catch(()=>caches.open(cacheName).then(c=>c.match(e.request))));
};

