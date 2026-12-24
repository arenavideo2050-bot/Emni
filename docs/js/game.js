/* ষোল গুটি — UI (স্ক্রিনশটের ডিজাইন) + দাবার ঘড়ির মতো টাইমার
 * নিয়মের হিসাব board.js-এ; এখানে রেন্ডার, ইনপুট, টাইমার, শব্দ, সেভ।
 */
(function () {
  'use strict';

  const B = window.GutiBoard;
  const AI = window.GutiAI || null;
  const NS = 'http://www.w3.org/2000/svg';
  const $ = (s) => document.querySelector(s);

  const boardEl = $('#board');
  const clockEl = { 1: $('#clock1'), 2: $('#clock2') };
  const barEl = { 1: $('#bar1'), 2: $('#bar2') };
  const subEl = { 1: $('#sub1'), 2: $('#sub2') };
  const scoreEl = { 1: $('#score1'), 2: $('#score2') };
  const name2El = $('#name2');
  const modeIconEl = $('#modeIcon');
  const modeLabelEl = $('#modeLabel');
  const movesEl = $('#movesLabel');
  const hintEl = $('#hint');
  const undoBtn = $('#undoBtn');
  const chainBtn = $('#chainBtn');
  const timeBtn = $('#timeBtn');

  const BN = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
  const num = (n) => String(n).replace(/\d/g, (d) => BN[+d]);

  /* ---------------- অবস্থা ---------------- */
  const STORE = 'sholo-guti.v2';
  const CFG = 'sholo-guti.cfg';

  let game = B.newGame();
  let history = [];
  let selected = null;
  let chopped = [];
  let soundOn = true;
  let minutes = 5;             // প্রতি খেলোয়াড়ের সময় (মিনিট), 0 = টাইমার বন্ধ
  let timeLeft = { 1: 300000, 2: 300000 };   // মিলিসেকেন্ড
  let running = false;
  let lastTick = 0;
  let tickHandle = 0;
  let lastTapAt = null;        // শেষ ট্যাপের ঘর (ডাবল-ফায়ার বন্ধের জন্য)
  let lastTapTime = 0;
  let chopTimer = 0;           // কাটা-অ্যানিমেশনের টাইমার
  let mode = 'ai';             // 'ai' = কম্পিউটারের বিরুদ্ধে, 'two' = দুইজন এক ফোনে
  let level = 'medium';        // কম্পিউটারের বুদ্ধি: 'easy' | 'medium' | 'hard'
  let aiTimer = 0;             // কম্পিউটারের "ভাবার" টাইমার

  /* ---------------- শব্দ ---------------- */
  let actx = null;
  function audio() {
    if (!soundOn) return null;
    if (!actx) {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return null;
      try { actx = new AC(); } catch (e) { return null; }
    }
    if (actx.state === 'suspended') actx.resume();
    return actx;
  }
  function tone(f, dur, type, gain, to) {
    const ctx = audio();
    if (!ctx) return;
    const o = ctx.createOscillator(), g = ctx.createGain();
    o.type = type || 'sine';
    o.frequency.setValueAtTime(f, ctx.currentTime);
    if (to) o.frequency.exponentialRampToValueAtTime(to, ctx.currentTime + dur);
    g.gain.setValueAtTime(0.0001, ctx.currentTime);
    g.gain.exponentialRampToValueAtTime(gain || 0.14, ctx.currentTime + 0.012);
    g.gain.exponentialRampToValueAtTime(0.0001, ctx.currentTime + dur);
    o.connect(g); g.connect(ctx.destination);
    o.start(); o.stop(ctx.currentTime + dur + 0.02);
  }
  const sfx = {
    move: () => tone(300, 0.09, 'sine', 0.12, 220),
    pick: () => tone(620, 0.05, 'sine', 0.06),
    chop: () => { tone(170, 0.15, 'triangle', 0.2, 80); setTimeout(() => tone(340, 0.08, 'square', 0.05, 200), 15); },
    tick: () => tone(880, 0.04, 'square', 0.05),
    win: () => [523, 659, 784, 1046].forEach((f, i) => setTimeout(() => tone(f, 0.2, 'sine', 0.12), i * 105)),
    bad: () => tone(160, 0.1, 'sawtooth', 0.05, 100),
  };

  /* ---------------- বোর্ড আঁকা ---------------- */
  const VB = { x: -0.68, y: -2.78, w: 5.36, h: 9.56 };
  let layers = {};

  function svg(tag, attrs, parent) {
    const n = document.createElementNS(NS, tag);
    if (attrs) for (const k in attrs) n.setAttribute(k, attrs[k]);
    if (parent) parent.appendChild(n);
    return n;
  }

  // গুটির "তারা" (স্ক্রিনশটের মতো): একটা ফাঁপা তারা
  const STAR_PATH = (() => {
    const pts = [];
    const outer = 0.105, inner = 0.045;
    for (let i = 0; i < 10; i++) {
      const r = i % 2 === 0 ? outer : inner;
      const a = -Math.PI / 2 + (i * Math.PI) / 5;
      pts.push((r * Math.cos(a)).toFixed(4) + ' ' + (r * Math.sin(a)).toFixed(4));
    }
    return 'M' + pts.join(' L') + ' Z';
  })();

  function build() {
    boardEl.innerHTML = '';
    const defs = svg('defs', null, boardEl);
    defs.innerHTML = `
      <radialGradient id="gP2" cx="36%" cy="30%" r="76%">
        <stop offset="0%" stop-color="#ffc470"/>
        <stop offset="46%" stop-color="#ff8a1f"/>
        <stop offset="100%" stop-color="#b34c06"/>
      </radialGradient>
      <radialGradient id="gP1" cx="36%" cy="30%" r="76%">
        <stop offset="0%" stop-color="#9cf7a8"/>
        <stop offset="46%" stop-color="#3ecb5a"/>
        <stop offset="100%" stop-color="#157a2f"/>
      </radialGradient>
      <filter id="softShadow" x="-60%" y="-60%" width="220%" height="220%">
        <feDropShadow dx="0" dy="0.05" stdDeviation="0.05" flood-color="#0a0616" flood-opacity="0.65"/>
      </filter>
      <filter id="glow" x="-60%" y="-60%" width="220%" height="220%">
        <feGaussianBlur stdDeviation="0.05" result="b"/>
        <feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge>
      </filter>`;

    layers.lines = svg('g', null, boardEl);
    layers.nodes = svg('g', null, boardEl);
    layers.targets = svg('g', null, boardEl);
    layers.pieces = svg('g', null, boardEl);

    for (const { a, b } of B.LINES) {
      const A = B.POINTS[a], C = B.POINTS[b];
      svg('line', { x1: A.x, y1: A.y, x2: C.x, y2: C.y, class: 'line' }, layers.lines);
    }
    for (const p of B.POINTS) {
      svg('circle', { cx: p.x, cy: p.y, r: 0.085, class: 'node-halo' }, layers.nodes);
      svg('circle', { cx: p.x, cy: p.y, r: 0.045, class: 'node' }, layers.nodes);
    }
  }

  function render(animate) {
    const g = game;
    const sc = B.score(g.board);

    // Score = প্রতিপক্ষের কাটা গুটি (স্ক্রিনশটের মতো)
    scoreEl[1].textContent = num(Math.max(0, 16 - sc[2]));
    scoreEl[2].textContent = num(Math.max(0, 16 - sc[1]));

    movesEl.textContent = 'Total Moves: ' + num(g.ply);
    undoBtn.disabled = history.length === 0;
    // চেইনের "থামুন" — শুধু মানুষের চেইনে (কম্পিউটারের চেইন সে নিজে সামলায়)
    chainBtn.hidden = !g.chain || (mode === 'ai' && g.turn === 2);

    barEl[1].classList.toggle('active', !g.result && g.turn === 1);
    barEl[2].classList.toggle('active', !g.result && g.turn === 2);

    subEl[1].textContent = g.result ? (g.result.winner === 1 ? '🏆 জিতেছেন' : 'খেলা শেষ') : (g.turn === 1 ? 'আপনার চাল' : 'অপেক্ষা করুন');
    subEl[2].textContent = g.result
      ? (g.result.winner === 2 ? (mode === 'ai' ? '🤖 জিতেছেন' : '🏆 জিতেছেন') : 'খেলা শেষ')
      : (g.turn === 2 ? (mode === 'ai' ? '🤖 চাল দিচ্ছে' : 'আপনার চাল') : 'অপেক্ষা করুন');

    updateClocks();

    // টার্গেট
    layers.targets.innerHTML = '';
    if (selected) {
      for (const t of selected.targets) {
        const p = B.POINTS[t.to];
        const grp = svg('g', { class: 'target' + (t.over != null ? ' capture' : ''), 'data-to': t.to }, layers.targets);
        svg('circle', { cx: p.x, cy: p.y, r: 0.17, class: 'halo' }, grp);
        svg('circle', { cx: p.x, cy: p.y, r: t.over != null ? 0.075 : 0.055, class: 'dot' }, grp);
      }
    }

    // গুটি
    layers.pieces.innerHTML = '';
    const last = g.lastMove;
    for (let id = 0; id < g.board.length; id++) {
      const who = g.board[id];
      if (!who) continue;
      const p = B.POINTS[id];
      const cls = ['piece', who === 2 ? 'p2' : 'p1'];
      if (selected && selected.from === id) cls.push('sel');
      if (last && last.to === id) cls.push('last');
      if (!g.result && who === g.turn && (!g.chain || g.chain.pos === id) && B.movesFor(g, id).length) cls.push('movable');
      if (chopped.includes(id)) cls.push('chopped');
      const grp = svg('g', { class: cls.join(' '), 'data-id': id, transform: `translate(${p.x} ${p.y})`, filter: 'url(#softShadow)' }, layers.pieces);
      svg('circle', { cx: 0, cy: 0.02, r: 0.19, class: 'ring' }, grp);          // সিলেকশন রিং
      svg('circle', { cx: 0, cy: 0, r: 0.175, class: 'body', fill: `url(#${who === 2 ? 'gP2' : 'gP1'})` }, grp);
      svg('circle', { cx: -0.05, cy: -0.06, r: 0.055, fill: 'rgba(255,255,255,.28)' }, grp);   // শাইন
      svg('path', { d: STAR_PATH, class: 'star', transform: 'translate(0 0)' }, grp);
    }

    if (animate === 'chop') {
      clearTimeout(chopTimer);
      chopTimer = setTimeout(() => { chopped = []; chopTimer = 0; render(); }, 380);
    }
  }

  /* ---------------- টাইমার ---------------- */
  const fmt = (ms) => {
    const t = Math.max(0, Math.ceil(ms / 1000));
    const m = Math.floor(t / 60), s = t % 60;
    return num(m) + ':' + (s < 10 ? '০' : '') + num(s);
  };

  function updateClocks() {
    for (const p of [1, 2]) {
      if (!minutes) {
        clockEl[p].textContent = '∞';
        barEl[p].classList.remove('low');
        continue;
      }
      clockEl[p].textContent = fmt(timeLeft[p]);
      barEl[p].classList.toggle('low', timeLeft[p] <= 30000 && !game.result);
    }
  }

  function startClock() {
    if (!minutes || running || game.result) return;
    running = true;
    lastTick = Date.now();
    clearInterval(tickHandle);
    tickHandle = setInterval(tick, 200);
  }
  function pauseClock() {
    if (!running) return;
    // শেষ মুহূর্তের সময়টুকু ধরে নাও (tick() কল না করে — recursive guard)
    if (minutes && !game.result) {
      const now = Date.now();
      const dt = Math.max(0, now - lastTick);
      lastTick = now;
      const p = game.turn;
      timeLeft[p] = Math.max(0, timeLeft[p] - dt);
      updateClocks();
    }
    running = false;
    clearInterval(tickHandle);
    tickHandle = 0;
  }

  function tick() {
    if (!running || !minutes) return;
    if (game.result) { pauseClock(); return; }
    const now = Date.now();
    const dt = now - lastTick;
    lastTick = now;
    const p = game.turn;
    const before = timeLeft[p];
    timeLeft[p] = Math.max(0, timeLeft[p] - dt);
    // শেষ ১০ সেকেন্ডে টিক শব্দ
    if (timeLeft[p] <= 10000 && Math.ceil(before / 1000) !== Math.ceil(timeLeft[p] / 1000)) sfx.tick();
    updateClocks();
    if (timeLeft[p] <= 0) {
      pauseClock();
      flagFall(p);
    }
  }

  function flagFall(p) {
    cancelAI();
    const g = B.clone(game);
    const who = (p === 2 && mode === 'ai') ? 'কম্পিউটার' : 'খেলোয়াড় ' + num(p);
    g.result = { winner: B.opponent(p), reason: 'সময় শেষ — ' + who + ' সময়মতো চাল দিতে পারেননি' };
    game = g;
    selected = null;
    render();
    sfx.win();
    save();
    setTimeout(showResult, 150);
  }

  function resetClocks() {
    const base = (minutes || 5) * 60000;
    timeLeft = { 1: base, 2: base };
    pauseClock();
    running = false;
    clearInterval(tickHandle);
    tickHandle = 0;
    updateClocks();
    // নতুন খেলা / ফ্রেশ লোডে ঘড়ি এখনই চালু হয় (আগে এখানে ঘড়ি থেমেই থাকত)
    if (minutes && !game.result) startClock();
  }

  /* ---------------- কম্পিউটার প্রতিপক্ষ ---------------- */
  function turnHint() {
    if (mode === 'ai' && game.turn === 1) return 'আপনার চাল';
    return 'খেলোয়াড় ' + num(game.turn) + '-এর চাল';
  }

  function cancelAI() {
    if (aiTimer) { clearTimeout(aiTimer); aiTimer = 0; }
  }

  /* মানুষের চাল শেষ হলে (বা চেইন চললে) কম্পিউটারকে ডাকো */
  function maybeScheduleAI() {
    if (!AI || mode !== 'ai' || game.result || game.turn !== 2 || aiTimer) return;
    hintEl.textContent = game.chain ? '🤖 কম্পিউটার চাল চালাচ্ছে...' : '🤖 কম্পিউটার ভাবছে...';
    aiTimer = setTimeout(() => {
      aiTimer = 0;
      aiTurn();
    }, game.chain ? 340 : 460);
  }

  function aiTurn() {
    if (!AI || mode !== 'ai' || game.result || game.turn !== 2) return;
    const mv = AI.bestMove(game, level);
    if (!mv) { if (game.chain) doStopChain(); return; }
    if (mv.stop) { doStopChain(); return; }
    if (!play(mv.from, mv.to)) {
      // দুর্লভ অবস্থা: চালটা গ্রহণ না হলে চেইন থামাও, নয়তো ধরে রাখো
      if (game.chain) doStopChain();
      else { cancelAI(); hintEl.textContent = 'কম্পিউটারের চাল নিতে সমস্যা হলো — আবার চেষ্টা করুন'; }
    }
  }

  /* চলমান চেইন এখানেই থামানো (মানুষ ও কম্পিউটার — দুজনের জন্য) */
  function doStopChain() {
    const r = B.stopChain(game);
    if (!r.ok) return false;
    pushHistory();
    game = r.game;
    selected = null;
    sfx.move(); save(); render();
    hintEl.textContent = turnHint();
    maybeScheduleAI();
    return true;
  }

  /* ---------------- ইনপুট ---------------- */
  /* আনডুর জন্য পূর্ণ স্ন্যাপশট — শুধু বোর্ড নয়, ঘড়ির সময়ও ফিরে যায় */
  function pushHistory() {
    history.push({ g: game, t: { 1: timeLeft[1], 2: timeLeft[2] } });
  }

  /* হিস্টরি এন্ট্রি ফিরিয়ে আনা (নতুন ও পুরনো ফরম্যাট — দুটোই) */
  function restoreHistory(h) {
    if (h && h.g && Array.isArray(h.g.board)) {
      game = h.g;
      if (h.t && typeof h.t[1] === 'number') timeLeft = { 1: h.t[1], 2: h.t[2] };
      return true;
    }
    if (h && Array.isArray(h.board)) { game = h; return true; }
    return false;
  }

  function selectPiece(id) {
    const mv = B.movesFor(game, id);
    if (!mv.length) {
      if (game.board[id] === game.turn && !game.chain) { hintEl.textContent = 'এই গুটির চাল নেই — অন্য গুটি'; sfx.bad(); }
      return false;
    }
    selected = { from: id, targets: mv };
    sfx.pick();
    hintEl.textContent = mv.some((m) => m.over != null) ? 'লাল দাগে চাপলে গুটি কাটবে' : 'সাদা দাগে চাপুন';
    return true;
  }

  function play(from, to) {
    const res = B.move(game, from, to);
    if (!res.ok) { hintEl.textContent = res.message || 'চালটা বৈধ নয়'; sfx.bad(); return false; }
    const before = game.board;
    pushHistory();
    if (res.jumped) {
      chopped = [];
      for (let i = 0; i < before.length; i++) if (before[i] !== 0 && res.game.board[i] === 0) chopped.push(i);
    }
    game = res.game;
    selected = null;
    if (res.jumped) sfx.chop(); else sfx.move();
    save();
    render(res.jumped ? 'chop' : null);
    if (game.result) {
      pauseClock();
      setTimeout(showResult, 420);
    } else if (game.chain) {
      selectPiece(game.chain.pos);
      hintEl.textContent = 'আরও লাফ দেওয়া যায় — বা "থামুন" চাপুন';
    } else {
      hintEl.textContent = turnHint();
    }
    maybeScheduleAI();
    return true;
  }

  function pointAt(evt) {
    const rect = boardEl.getBoundingClientRect();
    const scale = Math.min(rect.width / VB.w, rect.height / VB.h);
    const ox = (rect.width - VB.w * scale) / 2;
    const oy = (rect.height - VB.h * scale) / 2;
    const x = (evt.clientX - rect.left - ox) / scale + VB.x;
    const y = (evt.clientY - rect.top - oy) / scale + VB.y;
    let best = null, bd = 0.42;
    for (const p of B.POINTS) {
      const d = Math.hypot(p.x - x, p.y - y);
      if (d < bd) { bd = d; best = p; }
    }
    return best ? best.id : null;
  }

  boardEl.addEventListener('click', (e) => {
    if (game.result) { showResult(); return; }
    // কম্পিউটারের পালায় মানুষ গুটি ছুঁতে পারবে না
    if (mode === 'ai' && game.turn === 2) {
      hintEl.textContent = '🤖 কম্পিউটার চাল দিচ্ছে...';
      return;
    }
    const id = pointAt(e);
    // এক ট্যাপের ডাবল-ফায়ার বন্ধ — একই ঘরে ১৫০ms-এর মধ্যে দ্বিতীয় ট্যাপ অগ্রাহ্য
    const now = Date.now();
    if (id != null && lastTapAt === id && now - lastTapTime < 150) return;
    lastTapAt = id; lastTapTime = now;
    if (id == null) { selected = null; render(); return; }

    if (selected) {
      const t = selected.targets.find((m) => m.to === id);
      if (t) { play(selected.from, id); return; }
    }
    if (game.board[id] === game.turn && (!game.chain || game.chain.pos === id)) {
      if (selected && selected.from === id) { selected = null; render(); return; }
      if (selectPiece(id)) render();
      return;
    }
    if (selected && game.board[id] === 0 && B.NEIGHBOURS[selected.from].includes(id)) {
      play(selected.from, id);
      return;
    }
    selected = null;
    render();
  });

  // ইনপুট শুধু ট্যাপ — টানা (drag) ছেড়ে দিলেও চাল হয় না, ফোনে ভুল-ট্যাপ কমাতে

  /* ---------------- বাটন ---------------- */
  undoBtn.addEventListener('click', () => {
    cancelAI();
    if (!history.length) return;
    // AI মোডে: কম্পিউটারের চালসহ পুরো রাউন্ড পিছোয় — মানুষ নিজের আগের চালে ফেরে
    for (;;) {
      const h = history.pop();
      if (!restoreHistory(h)) return;
      if (mode !== 'ai' || (game.turn === 1 && !game.chain) || !history.length) break;
    }
    selected = null; chopped = [];
    // ফ্ল্যাগ পড়ে আনডু করলে হারানো সময় ফিরে পাওয়া যায় আর ঘড়ি আবার চালু হয়
    if (minutes && !game.result && !running) startClock();
    sfx.move();
    save(); render();
    hintEl.textContent = 'এক ধাপ পিছিয়ে গেলাম';
    maybeScheduleAI();
  });

  $('#newBtn').addEventListener('click', () => {
    if (game.ply > 0 && !game.result) {
      if (!confirm('নতুন খেলা শুরু করলে বর্তমান খেলাটা মুছে যাবে। ঠিক আছে?')) return;
    }
    newGame();
  });
  $('#restartBtn').addEventListener('click', () => {
    if (game.ply > 0 && !game.result && !confirm('খেলা রিস্টার্ট করবেন?')) return;
    newGame();
  });

  chainBtn.addEventListener('click', () => {
    if (!game.chain) return;
    if (mode === 'ai' && game.turn === 2) return;   // কম্পিউটারের চেইনে হস্তক্ষেপ নয়
    doStopChain();
  });

  $('#muteBtn').addEventListener('click', (e) => {
    soundOn = !soundOn;
    e.currentTarget.textContent = soundOn ? '🔊' : '🔇';
    saveCfg();
  });

  timeBtn.addEventListener('click', showTimeSheet);

  /* ---------------- খেলার ধরন (কম্পিউটার / দুইজন) ---------------- */
  function showModeSheet() {
    showSheet(`
      <h2>খেলার ধরন</h2>
      <div class="opt-row" id="modeOpts">
        <button class="opt ${mode === 'ai' ? 'on' : ''}" data-mode="ai">🤖 কম্পিউটার</button>
        <button class="opt ${mode === 'two' ? 'on' : ''}" data-mode="two">👥 দুইজন</button>
      </div>
      <p>কম্পিউটার উপরের দিকে (কমলা গুটি) খেলে, আপনি নিচ থেকে প্রথম চাল দেবেন।</p>
      <p>কম্পিউটারের বুদ্ধি:</p>
      <div class="opt-row" id="levelOpts">
        ${AI ? AI.levels.map((v) => `<button class="opt ${level === v ? 'on' : ''}" data-level="${v}">${LEVEL_BN[v]}</button>`).join('') : ''}
      </div>
      <div class="row-btns"><button class="btn primary" data-close4>ঠিক আছে</button></div>
    `);
    $('#modeOpts').addEventListener('click', (e) => {
      const b = e.target.closest('[data-mode]');
      if (!b || b.dataset.mode === mode) return;
      mode = b.dataset.mode;
      saveCfg(); updateModeUI();
      if (mode !== 'ai') cancelAI(); else maybeScheduleAI();
      hintEl.textContent = mode === 'ai' ? 'কম্পিউটারের বিরুদ্ধে খেলছেন' : 'দুইজন এক ফোনে খেলছেন';
      showModeSheet();
    });
    $('#levelOpts').addEventListener('click', (e) => {
      const b = e.target.closest('[data-level]');
      if (!b || b.dataset.level === level) return;
      level = b.dataset.level;
      saveCfg();
      hintEl.textContent = 'কম্পিউটারের বুদ্ধি: ' + LEVEL_BN[level];
      showModeSheet();
    });
    $('#sheetBody [data-close4]').addEventListener('click', closeSheet);
  }
  $('#modeBtn').addEventListener('click', showModeSheet);

  $('#backBtn').addEventListener('click', () => {
    showSheet(`
      <h2>ষোল গুটি</h2>
      <p class="sub" style="text-align:left">Sixteen Soldiers / Sholo Guti</p>
      <p>দুইজন এক ফোনে পালা করে খেলবেন। গুটি ট্যাপ করে খালি ঘরে ট্যাপ করুন — শত্রু গুটির ওপর দিয়ে লাফিয়ে কাটা যায়।</p>
      <div class="row-btns">
        <button class="btn primary" data-close>খেলা চালিয়ে যাই</button>
        <button class="btn ghost" data-rules>নিয়ম</button>
      </div>
    `);
    $('#sheetBody [data-close]').addEventListener('click', closeSheet);
    $('#sheetBody [data-rules]').addEventListener('click', showRules);
  });

  /* ---------------- শিট ---------------- */
  const sheet = $('#sheet'), backdrop = $('#backdrop'), sheetBody = $('#sheetBody');
  function showSheet(html) {
    sheetBody.innerHTML = html;
    sheet.hidden = false;
    backdrop.hidden = false;
    sheet.scrollTop = 0;
  }
  function closeSheet() { sheet.hidden = true; backdrop.hidden = true; }
  $('#sheetX').addEventListener('click', closeSheet);
  backdrop.addEventListener('click', closeSheet);
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape') closeSheet(); });

  function showTimeSheet() {
    showSheet(`
      <h2>ঘড়ির সময়</h2>
      <p>দাবার মতো — আপনার সময়ে চাল দিতে দেরি হলে ঘড়ি কমে। সময় শেষ হলে খেলা হেরে যাবেন।</p>
      <div class="opt-row" id="timeOpts">
        ${[3, 5, 10, 0].map((m) => `<button class="opt ${m === minutes ? 'on' : ''}" data-min="${m}">${m ? num(m) + ' মিনিট' : 'টাইমার বন্ধ'}</button>`).join('')}
      </div>
      <p style="font-size:13px;color:var(--faint)">সময় বদলালে ঘড়ি নতুন করে শুরু হবে (খেলা চলবে)।</p>
      <div class="row-btns"><button class="btn primary" data-close2>ঠিক আছে</button></div>
    `);
    $('#timeOpts').addEventListener('click', (e) => {
      const b = e.target.closest('[data-min]');
      if (!b) return;
      minutes = Number(b.dataset.min);
      $('#timeLabel').textContent = minutes ? num(minutes) + ' মিনিট' : 'টাইমার বন্ধ';
      resetClocks();
      startClock();
      saveCfg();
      showTimeSheet();
      hintEl.textContent = minutes ? 'ঘড়ি নতুন করে শুরু হলো' : 'টাইমার বন্ধ করা হলো';
    });
    $('#sheetBody [data-close2]').addEventListener('click', closeSheet);
  }

  function showRules() {
    showSheet(`
      <h2>খেলার নিয়ম</h2>
      <ul>
        <li>প্রত্যেকের <b>১৬টি গুটি</b>; মাঝের সারি খালি।</li>
        <li>একবারে এক গুটি — <b>এক ঘর হাঁটা</b> বা <b>লাফ দিয়ে কাটা</b>।</li>
        <li>শত্রু গুটির পাশে দাঁড়িয়ে তার ঠিক পরের খালি ঘরে লাফ = গুটি কাটা।</li>
        <li>একই চালে <b>পরপর কয়েকটা লাফ</b> দেওয়া যায় (“থামুন” দিয়ে থামতে পারেন)।</li>
        <li>কাটা বাধ্যতামূলক নয়। যেকোনো দিকে চাল দেওয়া যায়।</li>
        <li>প্রতিপক্ষের সব গুটি কাটলে বা তার চাল না থাকলে আপনি জিতবেন।</li>
      </ul>
      <div class="row-btns"><button class="btn primary" data-close3>বুঝেছি</button></div>
    `);
    $('#sheetBody [data-close3]').addEventListener('click', closeSheet);
  }

  function showResult() {
    if (!game.result) return;
    const w = game.result.winner;
    const sc = B.score(game.board);
    sfx.win();
    const champ = !w ? '🤝 ড্র'
      : mode === 'ai' ? (w === 1 ? '🏆 আপনি জিতেছেন' : '🤖 কম্পিউটার জিতেছেন')
      : '🏆 খেলোয়াড় ' + num(w) + ' জিতেছেন';
    showSheet(`
      <p class="big">${champ}</p>
      <p class="sub">${game.result.reason}</p>
      <dl class="kv">
        <dt>Total Moves</dt><dd>${num(game.ply)}</dd>
        <dt>খেলোয়াড় ১-এর গুটি বাকি</dt><dd>${num(sc[1])}</dd>
        <dt>খেলোয়াড় ২-এর গুটি বাকি</dt><dd>${num(sc[2])}</dd>
      </dl>
      <div class="row-btns">
        <button class="btn primary" data-again>আবার খেলব</button>
        <button class="btn ghost" data-undo2>শেষ চাল ফিরাই</button>
      </div>
    `);
    $('#sheetBody [data-again]').addEventListener('click', newGame);
    $('#sheetBody [data-undo2]').addEventListener('click', () => { closeSheet(); undoBtn.click(); });
  }

  /* ---------------- নতুন খেলা / সেভ ---------------- */
  function newGame() {
    cancelAI();
    game = B.newGame();
    history = [];
    selected = null;
    chopped = [];
    resetClocks();
    closeSheet();
    render();
    hintEl.textContent = 'খেলা শুরু — খেলোয়াড় ১ প্রথম চাল দেবে';
    save();
  }

  let saveTimer = 0;
  function saveNow() {
    clearTimeout(saveTimer);
    saveTimer = 0;
    try {
      localStorage.setItem(STORE, JSON.stringify({
        g: { board: game.board, turn: game.turn, chain: game.chain, ply: game.ply, result: game.result, lastMove: game.lastMove },
        t: timeLeft, h: history.slice(-30),
      }));
    } catch (e) {}
  }
  function save() {
    clearTimeout(saveTimer);
    saveTimer = setTimeout(saveNow, 120);
  }
  function saveCfg() {
    try { localStorage.setItem(CFG, JSON.stringify({ minutes, soundOn, mode, level })); } catch (e) {}
  }
  function loadCfg() {
    try {
      const c = JSON.parse(localStorage.getItem(CFG) || '{}');
      if (typeof c.minutes === 'number') minutes = c.minutes;
      if (typeof c.soundOn === 'boolean') soundOn = c.soundOn;
      if (c.mode === 'ai' || c.mode === 'two') mode = c.mode;
      if (AI && AI.levels.indexOf(c.level) >= 0) level = c.level;
    } catch (e) {}
    $('#timeLabel').textContent = minutes ? num(minutes) + ' মিনিট' : 'টাইমার বন্ধ';
    $('#muteBtn').textContent = soundOn ? '🔊' : '🔇';
    updateModeUI();
  }

  const LEVEL_BN = { easy: 'সহজ', medium: 'মাঝারি', hard: 'কঠিন' };

  function updateModeUI() {
    modeIconEl.textContent = mode === 'ai' ? '🤖' : '👥';
    modeLabelEl.textContent = mode === 'ai' ? 'কম্পিউটার' : 'দুইজন';
    name2El.textContent = mode === 'ai' ? 'কম্পিউটার 🤖' : 'খেলোয়াড় ২';
  }
  function load() {
    try {
      const raw = localStorage.getItem(STORE);
      if (!raw) return false;
      const d = JSON.parse(raw);
      if (!d || !d.g || !Array.isArray(d.g.board) || d.g.board.length !== 37) return false;
      const g = Object.assign(B.newGame(), d.g);
      if (!(g.ply > 0 && !g.result)) return false;   // খালি বা শেষ হওয়া সেভ — নতুন খেলা দিয়ে শুরু
      game = g;
      history = Array.isArray(d.h) ? d.h : [];
      if (d.t && typeof d.t[1] === 'number') timeLeft = { 1: d.t[1], 2: d.t[2] };
      else { const base = (minutes || 5) * 60000; timeLeft = { 1: base, 2: base }; }
      return true;
    } catch (e) { return false; }
  }

  /* ---------------- স্টার্ট ---------------- */
  function boot() {
    loadCfg();
    build();
    // PWA শর্টকাট "?new=1" (ম্যানিফেস্টের "নতুন খেলা") — সেভ থাকলেও নতুন খেলা শুরু হবে
    if (new URLSearchParams(location.search).get('new')) {
      try { localStorage.removeItem(STORE); } catch (e) {}
      try { window.history.replaceState({}, '', location.pathname); } catch (e) {}
    }
    const resumed = load();
    if (!resumed) resetClocks();
    render();
    if (resumed) {
      hintEl.textContent = 'আগের খেলা ফিরে এল — চাল ' + num(game.ply);
      if (minutes) startClock();
    } else {
      hintEl.textContent = 'খেলা শুরু — খেলোয়াড় ১ প্রথম চাল দেবে';
    }
    if ('serviceWorker' in navigator && location.protocol.startsWith('http')) {
      window.addEventListener('load', () => navigator.serviceWorker.register('./sw.js').catch(() => {}));
    }
    maybeScheduleAI();   // সেভ থেকে ফিরে এলেও কম্পিউটারের পালা হলে চাল নেবে
    // অ্যাপ থেকে বেরোলে ঘড়ি থামাও ও শেষ চালটা সাথে সাথে সেভ করো
    document.addEventListener('visibilitychange', () => {
      if (document.hidden) { pauseClock(); saveNow(); }
      else if (!game.result && minutes) startClock();
    });
    window.addEventListener('pagehide', () => { pauseClock(); saveNow(); });
  }

  // পরীক্ষার জন্য
  window.__guti = {
    get game() { return game; },
    set game(g) { cancelAI(); game = g; render(); },
    get timeLeft() { return timeLeft; },
    get running() { return running; },
    get minutes() { return minutes; },
    set minutes(m) { minutes = m; resetClocks(); },
    get mode() { return mode; },
    get level() { return level; },
    play, selectPiece, render, newGame, showResult, showRules, showTimeSheet,
    startClock, pauseClock, tick, cancelAI,
  };

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', boot);
  else boot();
})();
