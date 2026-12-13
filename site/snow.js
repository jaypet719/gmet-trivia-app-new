// Gentle falling snow behind the page content.
// Add <script src="snow.js" data-flakes="30"></script> to a page. Stays still for people who turn off motion.
(function () {
  const script = document.currentScript;
  const count = Number(script && script.dataset.flakes) || 30;
  const z = (script && script.dataset.z) || '0';
  const still = window.matchMedia && matchMedia('(prefers-reduced-motion: reduce)').matches;

  const flakeSvg = encodeURIComponent(
    '<svg xmlns="http://www.w3.org/2000/svg" viewBox="-12 -12 24 24" fill="none" stroke="#fff" stroke-width="1.8" stroke-linecap="round">' +
    [0, 60, 120].map(a => '<g transform="rotate(' + a + ')"><path d="M0 -10V10M0 -6l-3 -3M0 -6l3 -3M0 6l-3 3M0 6l3 3"/></g>').join('') +
    '</svg>');

  const css = document.createElement('style');
  css.textContent =
    '.snow{position:fixed;inset:0;overflow:hidden;pointer-events:none;z-index:' + z + '}' +
    '.snow i{position:absolute;top:-30px;display:block;background:url("data:image/svg+xml,' + flakeSvg + '") center/contain no-repeat;' +
    'filter:drop-shadow(0 0 1.5px rgba(51,0,111,.35));will-change:transform;animation:snowfall linear infinite}' +
    '@keyframes snowfall{0%{transform:translate3d(0,-30px,0) rotate(0)}50%{transform:translate3d(var(--sway),50vh,0) rotate(180deg)}100%{transform:translate3d(0,calc(100vh + 40px),0) rotate(360deg)}}';
  document.head.appendChild(css);

  const box = document.createElement('div');
  box.className = 'snow';
  box.setAttribute('aria-hidden', 'true');
  for (let i = 0; i < count; i++) {
    const f = document.createElement('i');
    const size = 8 + Math.random() * 16;
    const dur = 9 + Math.random() * 12;
    f.style.cssText =
      'left:' + (Math.random() * 100).toFixed(2) + '%;width:' + size.toFixed(1) + 'px;height:' + size.toFixed(1) + 'px;' +
      'opacity:' + (0.45 + Math.random() * 0.5).toFixed(2) + ';--sway:' + ((Math.random() - 0.5) * 80).toFixed(0) + 'px;' +
      (still
        ? 'animation:none;top:' + (Math.random() * 100).toFixed(1) + '%;'
        : 'animation-duration:' + dur.toFixed(1) + 's;animation-delay:' + (-Math.random() * dur).toFixed(1) + 's;');
    box.appendChild(f);
  }
  document.body.prepend(box);
})();
