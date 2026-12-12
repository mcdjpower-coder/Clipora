const select = s => document.querySelector(s);
const field = select('input'), video = select('video'), message = select('#msg');
function reset(){
  select('#result').hidden = true;
  select('#original').hidden = true;
  video.removeAttribute('src');
  video.load(); selectedFile=null;
  message.textContent = '';
}
function preview(){
  reset();
  let url;
  try { url = new URL(field.value.trim()); } catch (_) {}
  if(url && url.protocol==='https:' && !url.username && !url.password &&
      /(^|\.)(youtube\.com|youtu\.be|tiktok\.com)$/i.test(url.hostname)){
    const original=select('#original');
    original.href=url.href;
    original.hidden=false;
    message.textContent=url.hostname.endsWith('tiktok.com')
      ? 'Öffne das Original in TikTok. Wenn der Ersteller es erlaubt, wähle „Teilen“ und „Video speichern“.'
      : 'YouTube-Seitenlinks kann die Web-App nicht speichern. Öffne das Original, um verfügbare Offline-Optionen zu sehen.';
    return;
  }
  if (!url || url.protocol !== 'https:' || url.username || url.password ||
      !/\.(mp4|mov|webm)$/i.test(url.pathname)) {
    message.textContent = 'Bitte einen direkten HTTPS-Dateilink mit .mp4, .mov oder .webm einfügen. Für Seitenlinks nutze Clipora für Android oder iPhone.';
    return;
  }
  select('#save').href = url.href;
  select('#result').hidden = false;
  video.src = url.href; prepareShare();
}
field.addEventListener('input',reset);
select('form').onsubmit = e => { e.preventDefault(); preview(); };
select('#demo').onclick = () => {field.value = new URL('demo.mp4',location.href).href; preview();};
video.onerror = () => { if(video.hasAttribute('src'))message.textContent = 'Keine Vorschau verfügbar. Prüfe den Link oder öffne die Datei direkt.'; };
if ('serviceWorker' in navigator) navigator.serviceWorker.register('./sw.js').catch(()=>{});
select('#share').onclick = async () => {
  const url = new URL('./',location.href).href;
  try {
    if(navigator.share) await navigator.share({title:'Clipora',url});
    else {
      await navigator.clipboard.writeText(url);
      select('#feedback').textContent = 'Link kopiert';
    }
  } catch(e) { if(e.name !== 'AbortError')window.prompt('Clipora-Link kopieren',url); }
};
const fileButton=select('#fileShare');
let selectedFile=null;
function prepareShare(){
  selectedFile=null;
  fileButton.hidden=true;
  if(!navigator.canShare || !navigator.share || !window.ReadableStream)return;
  fileButton.textContent='Video zum Teilen laden';
  fileButton.hidden=false;
}
fileButton.onclick=async()=>{
  if(selectedFile){
    try {await navigator.share({files:[selectedFile]});}
    catch(e){if(e.name!=='AbortError')message.textContent='Nutze das Teilen-Menü des Browsers.';}
    return;
  }
  const link=select('#save').href;
  const maxBytes=32*1024*1024;
  fileButton.disabled=true;
  fileButton.textContent='Wird geladen …';
  try {
    const response=await fetch(link,{credentials:'omit',referrerPolicy:'no-referrer'});
    if(!response.ok || !response.body)throw Error();
    const reader=response.body.getReader(), chunks=[];
    let size=0;
    while(true){
      const {done,value}=await reader.read();
      if(done)break;
      size+=value.length;
      if(size>maxBytes || select('#save').href!==link || select('#result').hidden){
        await reader.cancel();
        throw Error();
      }
      chunks.push(value);
    }
    const ext=new URL(link).pathname.split('.').pop().toLowerCase();
    const type={mp4:'video/mp4',mov:'video/quicktime',webm:'video/webm'}[ext];
    const file=new File(chunks,'Clipora.'+ext,{type});
    if(!size || !navigator.canShare({files:[file]}))throw Error();
    selectedFile=file;
    fileButton.textContent='Video teilen / sichern';
  }catch(e){
    if(select('#save').href===link && !select('#result').hidden){
      message.textContent='Direktes Teilen ist nur bei freigegebenen Dateien bis 32 MB möglich. Öffne die Datei im Browser.';
      fileButton.hidden=true;
    }
  }finally{fileButton.disabled=false;}
};
