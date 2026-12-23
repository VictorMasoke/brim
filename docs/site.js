// Notch clock + tap-to-open on touch screens
const notch = document.getElementById('notch');
const t = document.getElementById('notchTime');
const tick = () => { t.textContent = new Date().toLocaleTimeString([], { hour: '2-digit', minute: '2-digit' }); };
tick(); setInterval(tick, 10000);
notch.addEventListener('click', e => { if (e.target.tagName !== 'A') notch.classList.toggle('open'); });

// Tab tour
const captions = {
  'tab-home': 'A bigger notch with everything at once: music, your watch, what\'s next, a live CPU graph, the focus timer and recent copies.',
  'tab-music': 'Artwork, play and pause, skip and drag-to-seek for Spotify, Music, Safari, Chrome and more. The bar takes its colour from the album art.',
  'tab-clock': 'Seven watch faces: click the watch to switch. Faceted hands catch the light as they turn.',
  'tab-calendar': 'This month and your next three days. Meetings with Zoom, Meet or Teams links get a Join button.',
  'tab-timer': 'Pick a preset and start. The countdown stays beside the closed notch, and the notch opens when time is up.',
  'tab-system': 'Live scrolling graphs for CPU, every core, memory and network, plus disk and battery. Brim only reads them while this tab is open.',
  'tab-clipboard': 'Recent copies as cards. Click one to copy it again, or pin it to keep it. Password-manager copies are skipped.',
};
const names = { 'tab-home': 'Overview', 'tab-music': 'Now Playing', 'tab-clock': 'Watch', 'tab-calendar': 'Calendar', 'tab-timer': 'Timer', 'tab-system': 'System', 'tab-clipboard': 'Clipboard' };
const shot = document.getElementById('shot');
const caption = document.getElementById('caption');
Object.keys(captions).forEach(k => { const i = new Image(); i.src = `assets/${k}.png`; });
document.querySelectorAll('.tabs button').forEach(b => b.addEventListener('click', () => {
  document.querySelectorAll('.tabs button').forEach(x => x.setAttribute('aria-selected', x === b));
  const k = b.dataset.shot;
  shot.style.opacity = 0;
  setTimeout(() => { shot.src = `assets/${k}.png`; shot.alt = `Brim expanded in the notch showing the ${names[k]} tab`; shot.style.opacity = 1; }, 150);
  caption.textContent = captions[k];
}));
