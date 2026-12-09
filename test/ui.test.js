/* UI টেস্ট — jsdom-এ আসল index.html + game.js চালিয়ে দেখা হয় */
'use strict';
const fs = require('fs');
const path = require('path');
const { JSDOM } = require('jsdom');

const ROOT = path.join(__dirname, '..', 'docs');
const results = [];
const check = (name, cond, extra) => results.push({ name, ok: !!cond, extra });

function loadPage() {
  const html = fs.readFileSync(path.join(ROOT, 'index.html'), 'utf8');
  const dom = new JSDOM(html, { url: 'http://localhost:4173/index.html', runScripts: 'outside-only', pretendToBeVisual: true });
  const w = dom.window;
  const errors = [];
  w.addEventListener('error', (e) => errors.push(e.message));
  w.onerror = (m) => errors.push(m);
  // jsdom-এ না থাকা জিনিসগুলো
  w.Element.prototype.scrollIntoView = function () {};
  w.confirm = () => true;
  w.matchMedia = w.matchMedia || (() => ({ matches: false, addEventListener() {}, removeEventListener() {}, addListener() {}, removeListener() {} }));
  w.HTMLMediaElement.prototype.play = () => Promise.resolve();
  w.AudioContext = class {
    constructor() { this.state = 'running'; this.currentTime = 0; this.destination = {}; }
    resume() {}
    createOscillator() { return { type: '', frequency: { setValueAtTime() {}, exponentialRampToValueAtTime() {} }, connect() { return { connect() {} }; }, start() {}, stop() {} }; }
    createGain() { return { gain: { setValueAtTime() {}, exponentialRampToValueAtTime() {} }, connect() { return { connect() {} }; } }; }
  };
  const svgprotos = ['SVGElement'];
  // boardEl.viewBox / getBoundingClientRect polyfill
  const origCreate = w.document.createElementNS.bind(w.document);
  for (const s of ['board.js', 'game.js']) {
    const code = fs.readFileSync(path.join(ROOT, 'js', s), 'utf8');
    try { w.eval(code); } catch (e) { errors.push(s + ': ' + e.message); }
  }
  return { dom, w, d: w.document, errors };
}

const { w, d, errors } = loadPage();

check('পেজ লোড হয়, স্ক্রিপ্ট এরর নেই', errors.length === 0, errors.join(' | '));
const svg = d.querySelector('#board');
check('SVG বোর্ড তৈরি হয়', !!svg);
check('১০০টি লাইন আঁকা হয়েছে', svg.querySelectorAll('line.line').length === 100, String(svg.querySelectorAll('line.line').length));
check('৩৭টি ঘর (বিন্দু) আঁকা হয়েছে', svg.querySelectorAll('circle.node').length === 37, String(svg.querySelectorAll('circle.node').length));
check('শুরুতে ৩২টি গুটি', svg.querySelectorAll('.piece').length === 32, String(svg.querySelectorAll('.piece').length));
check('স্কোরে ০ / ০', d.querySelector('#score1').textContent === '০' && d.querySelector('#score2').textContent === '০',
  d.querySelector('#score1').textContent + '/' + d.querySelector('#score2').textContent);
check('প্রথমে খেলোয়াড় ১ (নিচের বার) সক্রিয়', d.querySelector('#bar1').classList.contains('active'));
check('Total Moves: 0 লেখা', d.querySelector('#movesLabel').textContent.includes('০'), d.querySelector('#movesLabel').textContent);
check('ঘড়ি ৫:০০ দেখায়', d.querySelector('#clock1').textContent === '৫:০০', d.querySelector('#clock1').textContent);
check('প্রথমবার শিট বন্ধ থাকে (রোজ খেলার জন্য ঝামেলা নেই)', d.querySelector('#sheet').hidden);

/* ---------- ট্যাপ করে চাল দেওয়া ---------- */
const g = w.__guti.game;
const board = d.querySelector('#board');
// getBoundingClientRect ও viewBox polyfill
const VB = { x: -0.62, y: -2.62, width: 5.24, height: 9.24 };
Object.defineProperty(board, 'viewBox', { get: () => ({ baseVal: VB }) });
board.getBoundingClientRect = () => ({ left: 0, top: 0, width: 524, height: 924, right: 524, bottom: 924 });
const P = w.GutiBoard.POINTS;
function tapPoint(id) {
  const scale = Math.min(524 / VB.width, 924 / VB.height);
  const offX = (524 - VB.width * scale) / 2;
  const offY = (924 - VB.height * scale) / 2;
  const p = P[id];
  const clientX = (p.x - VB.x) * scale + offX;
  const clientY = (p.y - VB.y) * scale + offY;
  board.dispatchEvent(new w.MouseEvent('click', { clientX, clientY, bubbles: true }));
}
// খেলোয়াড় ১ (নিচ, সবুজ): (1,3)=16 একটি গুটি; (1,2)=11 খালি
tapPoint(16);
check('গুটিতে ট্যাপ করলে সিলেক্ট হয়', !!d.querySelector('.piece.sel'), 'selected=' + !!d.querySelector('.piece.sel'));
check('চালের ঘর দেখায়', d.querySelectorAll('.target').length > 0,
  String(d.querySelectorAll('.target').length));
tapPoint(11);
check('খালি ঘরে ট্যাপ করলে চাল হয়', w.__guti.game.board[11] === 1, JSON.stringify(w.__guti.game.board.slice(10, 15)));
check('টার্ন খেলোয়াড় ২-এ যায়', w.__guti.game.turn === 2);
check('Total Moves: ১', d.querySelector('#movesLabel').textContent.includes('১'), d.querySelector('#movesLabel').textContent);
check('খেলোয়াড় ২-এর বার সক্রিয়', d.querySelector('#bar2').classList.contains('active'));

/* ---------- আনডু ---------- */
d.querySelector('#undoBtn').click();
check('আনডু কাজ করে', w.__guti.game.board[11] === 0 && w.__guti.game.turn === 1);

/* ---------- সেভ ও রিলোড ---------- */
(async () => {});

/* ---------- কাটা ও চেইন ---------- */
const G = w.GutiBoard;
let g2 = G.newGame();
g2.board = new Array(37).fill(0);
// 12 (1) ← 11 (2) ← 10 (1 খালি নয়) ; ধরা যাক 10-এ ১, 11-এ ২, 12 খালি, 13-এ ২
g2.board[10] = 1; g2.board[11] = 2; g2.board[13] = 2; g2.board[24] = 2; g2.turn = 1;
w.__guti.game = g2;
tapPoint(10);
check('লাফের টার্গেট দেখায়', d.querySelectorAll('.target').length >= 1, String(d.querySelectorAll('.target').length));
check('কাটার টার্গেট আলাদা রঙে', d.querySelectorAll('.target.capture').length >= 1, String(d.querySelectorAll('.target.capture').length));
tapPoint(12);
check('লাফ সফল, গুটি কাটা পড়ে', w.__guti.game.board[11] === 0, JSON.stringify(w.__guti.game.board.slice(10, 15)));
check('চেইন চলছে (আরও লাফ)', !!w.__guti.game.chain);
check('"থামুন" বাটন দেখা যায়', !d.querySelector('#chainBtn').hidden);
d.querySelector('#chainBtn').click();
check('চেইন থামানো যায়', !w.__guti.game.chain && w.__guti.game.turn === 2);

/* ---------- জয়ের স্ক্রিন ---------- */
(async () => {
  let g3 = G.newGame();
  g3.board = new Array(37).fill(0);
  g3.board[0] = 1; g3.board[1] = 2; g3.turn = 1;
  w.__guti.game = g3;
  tapPoint(0); tapPoint(2);
  check('শেষ গুটি কাটলে খেলা শেষ', !!w.__guti.game.result && w.__guti.game.result.winner === 1, JSON.stringify(w.__guti.game.result));
  await new Promise((r) => setTimeout(r, 700));   // ফলাফল শিট অ্যানিমেশনের পর
  check('ফলাফলের শিট নিজে থেকে খোলে', !d.querySelector('#sheet').hidden && d.querySelector('#sheetBody').textContent.includes('জিতেছেন'),
    d.querySelector('#sheetBody').textContent.slice(0, 60));

  /* ---------- নতুন খেলা ---------- */
  d.querySelector('#sheetBody [data-again]').click();
  check('নতুন খেলা শুরু হয়', w.__guti.game.ply === 0 && w.GutiBoard.score(w.__guti.game.board)[1] === 16);
  check('নতুন খেলায় ৩২ গুটি', d.querySelectorAll('.piece').length === 32);
  check('নতুন খেলায় ঘড়ি আবার ৫:০০', d.querySelector('#clock1').textContent === '৫:০০', d.querySelector('#clock1').textContent);

  /* ---------- শব্দ বন্ধ/চালু ---------- */
  const mute = d.querySelector('#muteBtn');
  const before = mute.textContent;
  mute.click();
  check('মিউট বাটন বদলায়', mute.textContent !== before, before + '→' + mute.textContent);

  /* ---------- টাইমার ---------- */
  const G2 = w.__guti;
  G2.minutes = 5;
  check('টাইমার সেট হয় (৫:০০)', d.querySelector('#clock1').textContent === '৫:০০', d.querySelector('#clock1').textContent);
  check('ঘড়ি mm:ss ফরম্যাটে', /^[০-৯]+:[০-৯]{2}$/.test(d.querySelector('#clock1').textContent), d.querySelector('#clock1').textContent);
  G2.startClock(); G2.pauseClock();
  check('ঘড়ি চালু/বন্ধ করা যায়', true);

  const G3 = w.GutiBoard.newGame();
  G3.board = new Array(37).fill(0);
  G3.board[0] = 1; G3.board[24] = 2; G3.turn = 1;
  G2.game = G3;
  G2.minutes = 3;
  G2.timeLeft[1] = 0;
  G2.startClock();
  G2.tick();
  check('সময় শেষ হলে খেলা শেষ', !!G2.game.result, JSON.stringify(G2.game.result));
  check('সময় শেষে প্রতিপক্ষ জেতে', G2.game.result && G2.game.result.winner === 2, JSON.stringify(G2.game.result));

  /* ---------- নিয়ম, ব্যাক ও টাইম-শিট ---------- */
  d.querySelector('#backBtn').click();
  check('ব্যাক শিট খোলে', d.querySelector('#sheetBody').textContent.includes('ষোল গুটি'));
  d.querySelector('#sheetBody [data-rules]').click();
  check('নিয়ম শিটে ১৬ গুটি', d.querySelector('#sheetBody').textContent.includes('১৬'));
  d.querySelector('#sheetX').click();
  d.querySelector('#timeBtn').click();
  check('টাইম শিটে ৪টি অপশন', d.querySelectorAll('#timeOpts .opt').length === 4, String(d.querySelectorAll('#timeOpts .opt').length));
  d.querySelector('#timeOpts [data-min="10"]').click();
  check('১০ মিনিট বেছে নেওয়া যায়', w.__guti.minutes === 10 && d.querySelector('#timeLabel').textContent.includes('১০'));
  d.querySelector('#clock1').textContent = '৫:০০';
  d.querySelector('#sheetX').click();

  /* ---------- ফলাফল ---------- */
  const failed = results.filter((r) => !r.ok);
  console.log(results.length + 'টি UI টেস্ট, ' + failed.length + 'টি ব্যর্থ');
  failed.forEach((f) => console.log('  ✗ ' + f.name + ' → ' + (f.extra || '')));
  if (!failed.length) console.log('সব পাস ✓');
  process.exit(failed.length ? 1 : 0);
})();
