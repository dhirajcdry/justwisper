const $ = (selector, root = document) => root.querySelector(selector);
const $$ = (selector, root = document) => [...root.querySelectorAll(selector)];

/* ---------- Motion preference ---------- */
const reducedMotion = matchMedia('(prefers-reduced-motion: reduce)');
let paused = reducedMotion.matches;
function updateMotion() {
  document.documentElement.classList.toggle('motion-paused', paused);
}
reducedMotion.addEventListener('change', () => { paused = reducedMotion.matches; updateMotion(); });
updateMotion();

/* ---------- Scroll reveals ---------- */
const revealer = new IntersectionObserver(entries => {
  entries.forEach(entry => {
    if (!entry.isIntersecting) return;
    entry.target.classList.add('in');
    revealer.unobserve(entry.target);
  });
}, { threshold: .12 });
$$('.reveal').forEach(element => revealer.observe(element));

/* ---------- The dictation stage ---------- */
const stage = $('#stage');
const key = $('#key');
const docBody = $('#doc-body');
const status = $('#stage-status');
const hintTitle = $('#hint-title');
const hintBody = $('#hint-body');
const liveTargets = $$('[data-live]', stage);
const timeTargets = $$('[data-time]', stage);
const countTarget = $('[data-count]', stage);

const phrases = [
  'Let’s keep the first version simple: one shortcut, a clear interface, and everything running on this Mac.',
  'Hey team, the prototype is ready for a look. I left a few notes on the interaction and the keyboard shortcuts.',
  'Remind me to send the draft on Friday, and to thank Maya for catching that bug.',
  'The best ideas show up when my hands are busy, so now I just say them out loud.'
].map(phrase => phrase.split(' '));

const barCount = 72;
const barsElement = $('#bars');
const bars = Array.from({ length: barCount }, () => barsElement.appendChild(document.createElement('i')));
const miniElement = $('[data-mini]', stage);
const minis = Array.from({ length: 22 }, () => miniElement.appendChild(document.createElement('i')));
const levels = new Float32Array(barCount);

const sim = { state: 'idle', auto: false, words: [], phrase: 0, index: 0, startedAt: 0, nextWordAt: 0, lastWordAt: 0 };
let stageVisible = false;
let lastInteraction = -Infinity;
let nextAutoAt = performance.now() + 1800;
let stepTimer = 0;

const hints = {
  idle: ['Hold the key.', 'On screen, or the real Right ⌥ on your keyboard. Esc cancels.'],
  rec: ['Listening…', 'Keep holding. Let go when the thought is finished.'],
  done: ['Pasted.', 'Cleaned up and dropped at the cursor. Hold again for another.']
};
function setState(state) {
  sim.state = state;
  stage.dataset.state = state;
  status.textContent = state === 'rec' ? 'Dictating' : state === 'done' ? 'Inserted' : 'Standing by';
  key.classList.toggle('down', state === 'rec');
}
function setStep(step, hintKey) {
  stage.dataset.step = String(step);
  [hintTitle.textContent, hintBody.textContent] = hints[hintKey];
  $$('.steps li').forEach(item => item.classList.toggle('on', item.dataset.n === String(step)));
}
function renderWords() {
  const words = sim.words;
  const html = words.length
    ? `${words.slice(0, -1).join(' ')} <b>${words[words.length - 1]}</b>`
    : '<span class="waiting">Listening…</span>';
  liveTargets.forEach(target => { target.innerHTML = html; });
  countTarget.textContent = `${words.length} word${words.length === 1 ? '' : 's'}`;
}
function renderTime(now) {
  const seconds = Math.floor((now - sim.startedAt) / 1000);
  const text = `${Math.floor(seconds / 60)}:${String(seconds % 60).padStart(2, '0')}`;
  timeTargets.forEach(target => { if (target.textContent !== text) target.textContent = text; });
}
function tidy(words) {
  let text = words.join(' ').replace(/[,:;]$/, '');
  if (!/[.!?]$/.test(text)) text += '.';
  return text.charAt(0).toUpperCase() + text.slice(1);
}
function paste(text) {
  const paragraph = document.createElement('p');
  paragraph.className = 'fresh';
  paragraph.textContent = text;
  docBody.appendChild(paragraph);
  while (docBody.children.length > 2) docBody.firstElementChild.remove();
}
function start(auto = false) {
  if (sim.state === 'rec') return;
  clearTimeout(stepTimer);
  const now = performance.now();
  Object.assign(sim, { auto, words: [], index: 0, startedAt: now, nextWordAt: now + 420, lastWordAt: now });
  setState('rec');
  setStep(2, 'rec');
  renderWords();
  renderTime(now);
}
function stop(cancelled = false) {
  if (sim.state !== 'rec') return;
  nextAutoAt = performance.now() + 3200;
  if (cancelled || !sim.words.length) {
    setState('idle');
    setStep(1, 'idle');
    return;
  }
  paste(tidy(sim.words));
  sim.phrase = (sim.phrase + 1) % phrases.length;
  setState('done');
  setStep(3, 'done');
  stepTimer = setTimeout(() => { setState('idle'); setStep(1, 'idle'); }, 2600);
}
function userStart() { lastInteraction = performance.now(); start(false); }
function userStop(cancelled) { lastInteraction = performance.now(); stop(cancelled); }

key.addEventListener('pointerdown', event => {
  if (event.button > 0) return;
  key.setPointerCapture(event.pointerId);
  userStart();
});
['pointerup', 'pointercancel', 'lostpointercapture'].forEach(type => key.addEventListener(type, () => { if (!sim.auto) userStop(false); }));
key.addEventListener('contextmenu', event => event.preventDefault());
key.addEventListener('keydown', event => {
  if ((event.code === 'Space' || event.code === 'Enter') && !event.repeat) { event.preventDefault(); userStart(); }
});
key.addEventListener('keyup', event => {
  if (event.code === 'Space' || event.code === 'Enter') { event.preventDefault(); userStop(false); }
});
addEventListener('keydown', event => {
  if (event.code === 'AltRight' && !event.repeat && stageVisible) userStart();
  if (event.code === 'Escape' && sim.state === 'rec') userStop(true);
});
addEventListener('keyup', event => { if (event.code === 'AltRight') userStop(false); });
addEventListener('blur', () => { if (!sim.auto) stop(true); });
$$('[data-cancel]', stage).forEach(button => button.addEventListener('click', () => userStop(true)));
$$('[data-finish]', stage).forEach(button => button.addEventListener('click', () => userStop(false)));

$$('.pills button', stage).forEach(button => button.addEventListener('click', () => {
  stage.dataset.style = button.dataset.style;
  $$('.pills button', stage).forEach(other => other.setAttribute('aria-pressed', String(other === button)));
  lastInteraction = performance.now() - 14000;
}));

new IntersectionObserver(([entry]) => {
  stageVisible = entry.isIntersecting;
  if (!stageVisible && sim.auto) stop(true);
}, { threshold: .35 }).observe(stage);

function frame(now) {
  requestAnimationFrame(frame);
  if (document.hidden) return;
  const recording = sim.state === 'rec';
  if (recording) {
    renderTime(now);
    const phrase = phrases[sim.phrase];
    if (sim.index < phrase.length && now >= sim.nextWordAt) {
      sim.words.push(phrase[sim.index++]);
      sim.lastWordAt = now;
      sim.nextWordAt = now + 170 + Math.random() * 190 + (/[,.:]$/.test(sim.words[sim.words.length - 1]) ? 260 : 0);
      renderWords();
    }
    if (sim.auto && sim.index >= phrase.length && now - sim.lastWordAt > 900) stop(false);
  } else if (!paused && stageVisible && sim.state === 'idle' && now > nextAutoAt && now - lastInteraction > 16000) {
    start(true);
  }
  const speaking = recording && now - sim.lastWordAt < 520;
  for (let i = 0; i < barCount; i++) {
    const envelope = .35 + .65 * Math.sin((i / (barCount - 1)) * Math.PI);
    const target = speaking ? (.12 + Math.random() * .88) * envelope : recording ? .06 + Math.random() * .05 : .035;
    levels[i] += (target - levels[i]) * (speaking ? .34 : .16);
    bars[i].style.transform = `scaleY(${levels[i].toFixed(3)})`;
  }
  minis.forEach((mini, i) => { mini.style.transform = `scaleY(${Math.max(.12, levels[i * 3 + 3]).toFixed(3)})`; });
}
setStep(1, 'idle');
renderWords();
requestAnimationFrame(frame);

/* ---------- App tour ---------- */
const tour = $('#tour');
const tourImage = $('#tour-image');
const tabs = $$('[data-view]', tour);
const alts = {
  home: 'Home workspace with a waveform, fictional dictations, and local usage statistics.',
  history: 'History screen listing fictional past dictations.',
  insights: 'Insights screen showing local dictation statistics.',
  dictionary: 'Dictionary screen mapping spoken terms to their preferred spellings.',
  snippets: 'Snippets screen showing fictional phrase expansions.',
  settings: 'Settings screen with shortcut, microphone, and model choices.'
};
let tourIndex = 0;
let tourVisible = false;
let tourHoldUntil = 0;
function showView(index) {
  tourIndex = index;
  const view = tabs[index].dataset.view;
  tabs.forEach((tab, i) => tab.setAttribute('aria-pressed', String(i === index)));
  tourImage.src = `assets/screenshots/${view}.png`;
  tourImage.alt = alts[view];
  if (!paused) tourImage.animate(
    [{ opacity: .3, transform: 'translateY(10px) scale(.992)' }, { opacity: 1, transform: 'none' }],
    { duration: 520, easing: 'cubic-bezier(.2,.7,.2,1)' }
  );
}
tabs.forEach((tab, index) => tab.addEventListener('click', () => {
  tourHoldUntil = performance.now() + 20000;
  showView(index);
}));
new IntersectionObserver(([entry]) => { tourVisible = entry.isIntersecting; }, { threshold: .3 }).observe(tour);
setInterval(() => {
  if (paused || document.hidden || !tourVisible || performance.now() < tourHoldUntil || tour.matches(':hover, :focus-within')) return;
  showView((tourIndex + 1) % tabs.length);
}, 5200);

/* ---------- Navigation ---------- */
const navBar = $('.nav');
const onScroll = () => navBar.classList.toggle('scrolled', scrollY > 24);
addEventListener('scroll', onScroll, { passive: true });
onScroll();

/* ---------- Theme ---------- */
const themeToggle = $('#theme-toggle');
const themeMeta = $('meta[name="theme-color"]');
const systemLight = matchMedia('(prefers-color-scheme: light)');
function applyTheme(theme) {
  document.documentElement.dataset.theme = theme;
  themeToggle.setAttribute('aria-label', `Switch to ${theme === 'light' ? 'dark' : 'light'} theme`);
  themeMeta.content = theme === 'light' ? '#f3eee4' : '#110f0c';
}
themeToggle.addEventListener('click', () => {
  const theme = document.documentElement.dataset.theme === 'light' ? 'dark' : 'light';
  try { localStorage.setItem('theme', theme); } catch (error) { /* private mode: the choice just lasts for this visit */ }
  applyTheme(theme);
});
systemLight.addEventListener('change', event => {
  let saved = null;
  try { saved = localStorage.getItem('theme'); } catch (error) { /* ignore */ }
  if (!saved) applyTheme(event.matches ? 'light' : 'dark');
});
applyTheme(document.documentElement.dataset.theme || 'dark');
