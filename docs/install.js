(() => {
  const installed = navigator.standalone || matchMedia('(display-mode: standalone)').matches;
  const ios = /iPhone|iPad|iPod/.test(navigator.userAgent) ||
    (navigator.platform === 'MacIntel' && navigator.maxTouchPoints > 1);
  if(installed || ios) {
    document.body.classList.add('compact');
    document.querySelector('#android details').open=false;
    const share = document.getElementById('share');
    document.getElementById('web').append(share,document.getElementById('feedback'));
    share.style.display='block';
  }
  if(installed) document.body.classList.add('installed');
  function showGuide(){
    if(location.hash==='#iphone') document.getElementById('native').open=true;
    if(location.hash==='#install' && !installed) document.getElementById('install').open=true;
    if((location.hash==='#web' || location.hash==='#install') && (ios || installed)) window.scrollTo(0,0);
  }
  window.addEventListener('hashchange',showGuide);
  showGuide();
})();
