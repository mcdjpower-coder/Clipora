const select = s => document.querySelector(s);
const field = select('input'), video = select('video'), message = select('#msg');
function reset(){
  select('#result').hidden = true;
  video.removeAttribute('src');
  video.load();
  message.textContent = '';
}
function preview(){
  reset();
  let url;
  try { url = new URL(field.value.trim()); } catch (_) {}
  if (!url || url.protocol !== 'https:' || url.username || url.password ||
      !/\.(mp4|mov|webm)$/i.test(url.pathname)) {
    message.textContent = 'Bitte einen direkten HTTPS-Dateilink mit .mp4, .mov oder .webm einfügen. Für Seitenlinks nutze Clipora für Android.';
    return;
  }
  select('#save').href = url.href;
  select('#result').hidden = false;
  video.src = url.href;
}
field.addEventListener('input',reset);
select('form').onsubmit = e => { e.preventDefault(); preview(); };
select('#demo').onclick = () => {field.value = new URL('demo.mp4',location.href).href; preview();};
video.onerror = () => { if(video.hasAttribute('src'))message.textContent = 'Keine Vorschau verfügbar. Prüfe den Link oder öffne die Datei direkt.'; };
if ('serviceWorker' in navigator) navigator.serviceWorker.register('./sw.js').catch(()=>{});
