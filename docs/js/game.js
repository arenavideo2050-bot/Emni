/* ষোল গুটি — UI: SVG বোর্ড, ট্যাপ/ড্র্যাগ, শব্দ, আনডু, স্থানীয় সেভ
 * নিয়মের সব হিসাব board.js-এ; এখানে শুধু দেখানো ও ইনপুট।
 */
(function () {
  'use strict';

  const B = window.GutiBoard;
  const SVGNS = 'http://www.w3.org/2000/svg';

  const $ = (sel) => document.querySelector(sel);
  const boardEl = $('#board');
  const turnText = $('#turnText');
  const turnSub = $('#turnSub');
  const count1 = $('#count1');
  const count2 = $('#count2');
  const pl1 = $('#pl1');
  const pl2 = $('#pl2');
  const plyLabel = $('#plyLabel');
  const undoBtn = $('#undoBtn');
  const newBtn = $('#newBtn');
  const chainBtn = $('#chainBtn');
  const hint = $('#hint');

  const BN = ['০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯'];
  const num = (n) => String(n).replace(/\d/g, (d) => BN[+d]);

  /* ---------------- অবস্থা ---------------- */
  const STORE_KEY = 'sholo-guti.v1';
  let game = B.newGame();
  let history = [];
  let selected = null;       // { from, targets: [...] }
  let flashVictims = [];     // { id, t }
  let dragFrom = null;
  let dragTarget = null;
  let dragPoint = null;
  let soundOn = true;
  let lastTap = 0;

  /* ---------------- শব্দ (WebAudio, ফাইল ছাড়াই) ---------------- */
  let actx = null;
  function audio() {
    if (!soundOn) return null;
    if (!actx) {
      const AC = window.AudioContext || window.webkitAudioContext;
      if (!AC) return null;
      actx = new AC();
    }
    if (actx.state === 'suspended') actx.resume();
    return actx;
  }
  function tone(freq, dur, type, gain, slideTo) {
    const ctx = audio();
    if (!ctx) return;
    const o = ctx.createOscillator();
    const g = ctx.createGain();
    o.type = type || 'sine';
    o.frequency.setValueAtTime(freq, ctx.currentTime);
    if (slideTo) o.frequency.exponentialRampToValueAtTime(slideTo, ctx.currentTime + dur);
    g.gain.setValueAtTime(0.0001, ctx.currentTime);
    g.gain.exponentialRampToValueAtTime(gain || 0.16, ctx.currentTime + 0.012);
    g.gain.exponentialRampToValueAtTime(0.0001, ctx.currentTime + dur);
    o.connect(g).connect(ctx.destination);
    o.start();
    o.stop(ctx.currentTime + dur + 0.02);
  }
  const sfx = {
    place() { tone(210, 0.1, 'sine', 0.13, 150); },
    pick() { tone(520, 0.06, 'sine', 0.07); },
    chop() {
      tone(150, 0.16, 'triangle', 0.2, 60);
      setTimeout(() => tone(320, 0.09, 'square', 0.05, 180), 20);
    },
    win() {
      [523, 659, 784, 1046].forEach((f, i) => setTimeout(() => tone(f, 0.22, 'sine', 0.13), i * 110));
    },
    bad() { tone(150, 0.12, 'sawtooth', 0.06, 90); },
  };

  /* ---------------- ভিজ্যুয়াল সেটআপ ---------------- */
  const PAD = 0.42;
  const view = { x: -0.62, y: -2.62, w: 5.24, h: 9.24 };

  function el(tag, attrs, parent) {
    const n = document.createElementNS(SVGNS, tag);
    if (attrs) for (const k in attrs) n.setAttribute(k, attrs[k]);
    if (parent) parent.appendChild(n);
    return n;
  }

  let layerLines, layerPts, layerTargets, layerPieces, defs;

  function buildStatic() {
    boardEl.innerHTML = '';
    defs = el('defs', null, boardEl);
    defs.innerHTML = `
      <radialGradient id="gradP1" cx="35%" cy="28%" r="78%">
        <stop offset="0%" stop-color="#ffe3ab"/>
        <stop offset="42%" stop-color="#f6a12b"/>
        <stop offset="100%" stop-color="#a85c0b"/>
      </radialGradient>
      <radialGradient id="gradP2" cx="35%" cy="28%" r="78%">
        <stop offset="0%" stop-color="#a7fbe8"/>
        <stop offset="42%" stop-color="#2ec4a6"/>
        <stop offset="100%" stop-color="#0e6a58"/>
      </radialGradient>
      <filter id="soft" x="-40%" y="-40%" width="180%" height="180%">
        <feGaussianBlur stdDeviation="0.05" result="b"/>
        <feMerge><feMergeNode in="b"/><feMergeNode in="SourceGraphic"/></feMerge>
      </filter>
      <filter id="drop" x="-50%" y="-50%" width="200%" height="200%">
        <feDropShadow dx="0" dy="0.045" stdDeviation="0.035" flood-color="#000" flood-opacity="0.55"/>
      </filter>`;

    layerLines = el('g', { class: 'layer-lines' }, boardEl);
    layerPts = el('g', { class: 'layer-points' }, boardEl);
    layerTargets = el('g', { class: 'layer-targets' }, boardEl);
    layerPieces = el('g', { class: 'layer-pieces' }, boardEl);

    // লাইন
    for (const { a, b } of B.LINES) {
      const A = B.POINTS[a], C = B.POINTS[b];
      const isGrid = A.kind === 'grid' && C.kind === 'grid';
      el('line', { x1: A.x, y1: A.y, x2: C.x, y2: C.y, class: isGrid ? 'line strong' : 'line' }, layerLines);
    }
    // ছোট বিন্দু (ঘর)
    for (const p of B.POINTS) {
      el('circle', { cx: p.x, cy: p.y, r: 0.045, class: 'pt' }, layerPts);
    }
  }

  /* ---------------- রেন্ডার ---------------- */
  function render(animateMove) {
    const g = game;

    // স্কোর ও টার্ন
    const sc = B.score(g.board);
    count1.textContent = num(sc[1]);
    count2.textContent = num(sc[2]);
    plyLabel.textContent = 'চাল ' + num(g.ply);

    pl1.classList.toggle('active', !g.result && g.turn === 1);
    pl2.classList.toggle('active', !g.result && g.turn === 2);

    if (g.result) {
      turnText.textContent = g.result.winner ? 'খেলা শেষ' : 'ড্র';
      turnSub.textContent = g.result.reason;
    } else {
      const who = g.name[g.turn];
      turnText.textContent = who + '-এর চাল';
      if (g.chain) {
        turnSub.textContent = 'চেইন চলছে — আরও লাফ দেওয়া যায়';
      } else if (sc[1] === 16 && sc[2] === 16 && g.ply === 0) {
        turnSub.textContent = 'মাঝের সারি খালি — শুরু করুন';
      } else {
        turnSub.textContent = 'গুটি বেছে নিন';
      }
    }

    undoBtn.disabled = history.length === 0;
    chainBtn.hidden = !g.chain;

    // টার্গেট
    layerTargets.innerHTML = '';
    if (selected) {
      for (const t of selected.targets) {
        const p = B.POINTS[t.to];
        const grp = el('g', { class: 'target', 'data-to': t.to }, layerTargets);
        el('circle', { cx: p.x, cy: p.y, r: 0.15, class: 'halo' }, grp);
        if (t.over != null) {
          // লাফ: কাটা পড়বে এমন গুটির চারপাশে ফ্রেম
          const v = B.POINTS[t.over];
          el('path', {
            d: `M${v.x - 0.13} ${v.y - 0.13} h.26 v.26 h-.26 z M${v.x - 0.13} ${v.y - 0.13} l.26 .26 M${v.x + 0.13} ${v.y - 0.13} l-.26 .26`,
            class: 'cross', fill: 'none',
          }, grp);
        }
        el('circle', { cx: p.x, cy: p.y, r: 0.055, class: t.over != null ? 'cap' : 'dot' }, grp);
      }
    }

    // গুটি
    layerPieces.innerHTML = '';
    const last = g.lastMove;
    for (let id = 0; id < g.board.length; id++) {
      const who = g.board[id];
      if (!who) continue;
      const p = B.POINTS[id];
      const isSel = selected && selected.from === id;
      const isLast = last && (last.to === id || last.from === id);
      const movable = !g.result && who === g.turn && (!g.chain || g.chain.pos === id)
        && B.movesFor(g, id).length > 0;
      const cls = ['piece', who === 1 ? 'p1' : 'p2', isSel ? 'sel' : '', isLast ? 'last' : '', movable ? 'movable' : '']
        .filter(Boolean).join(' ');
      const grp = el('g', { class: cls, 'data-id': id, transform: `translate(${p.x} ${p.y})` }, layerPieces);
      if (isSel) el('circle', { cx: 0, cy: 0, r: 0.235, class: 'ring' }, grp);
      el('ellipse', { cx: 0.012, cy: 0.055, rx: 0.175, ry: 0.155, class: 'shadow' }, grp);
      el('circle', { cx: 0, cy: 0, r: 0.185, class: 'body' }, grp);
      el('ellipse', { cx: -0.055, cy: -0.062, rx: 0.072, ry: 0.052, class: 'shine', transform: 'rotate(-28)' }, grp);
      // ছোট কেন্দ্রের বিন্দু (গুটির গর্ত)
      el('circle', { cx: 0, cy: 0, r: 0.032, fill: 'rgba(0,0,0,.16)' }, grp);
      if (flashVictims.some((v) => v.id === id)) grp.classList.add('victim');
    }

    if (animateMove === 'chop') {
      // কাটা গুটির অ্যানিমেশন শেষে আবার রেন্ডার
      setTimeout(() => { flashVictims = []; render(); }, 430);
    }
  }

  /* ---------------- ইন্টারঅ্যাকশন ---------------- */
  function selectPiece(id) {
    const moves = B.movesFor(game, id);
    if (!moves.length) {
      if (game.board[id] === game.turn && !game.chain) {
        hint.textContent = 'এই গুটির কোনো চাল নেই — অন্য গুটি দেখুন';
        sfx.bad();
      }
      return false;
    }
    selected = { from: id, targets: moves };
    sfx.pick();
    hint.textContent = moves.some((m) => m.over != null)
      ? 'লাফ দেওয়ার সুযোগ আছে — লাল দাগে চাপুন'
      : 'সবুজ দাগে চাপুন';
    return true;
  }

  function tryMove(from, to) {
    const res = B.move(game, from, to);
    if (!res.ok) {
      hint.textContent = res.message || 'চালটা বৈধ নয়';
      sfx.bad();
      return false;
    }
    history.push(game);
    const jumped = !!res.jumped;
    if (jumped) {
      // কোন গুটিগুলো কাটা পড়ল জানার জন্য পুরোনো বোর্ড
      const before = game.board;
      const after = res.game.board;
      flashVictims = [];
      for (let i = 0; i < before.length; i++) {
        if (before[i] !== 0 && after[i] === 0) flashVictims.push({ id: i });
      }
    }
    game = res.game;
    selected = null;
    if (jumped) sfx.chop(); else sfx.place();
    save();
    render(jumped ? 'chop' : null);
    if (game.result) {
      setTimeout(() => showResult(), 460);
    } else if (game.chain) {
      hint.textContent = 'আরও লাফ দেওয়া যায় — চেইন চালিয়ে যান, বা "এখানেই থামুন" চাপুন';
      // চেইনের পরের গুটি নিজে থেকেই সিলেক্ট
      selectPiece(game.chain.pos);
    } else {
      hint.textContent = game.name[game.turn] + '-এর পালা';
    }
    return true;
  }

  // পয়েন্ট → { id } (কাছে থাকলেও ধরে)
  function pointAt(evt) {
    const rect = boardEl.getBoundingClientRect();
    const vb = boardEl.viewBox.baseVal;
    const scale = Math.min(rect.width / vb.width, rect.height / vb.height);
    const offX = (rect.width - vb.width * scale) / 2;
    const offY = (rect.height - vb.height * scale) / 2;
    const x = (evt.clientX - rect.left - offX) / scale + vb.x;
    const y = (evt.clientY - rect.top - offY) / scale + vb.y;
    let best = null, bestD = 0.36; // ট্যাপ সহনশীলতা
    for (const p of B.POINTS) {
      const d = Math.hypot(p.x - x, p.y - y);
      if (d < bestD) { bestD = d; best = p; }
    }
    return best ? { id: best.id, x, y } : { id: null, x, y };
  }

  function handleTap(id) {
    if (game.result) { showResult(); return; }
    if (id == null) { selected = null; render(); return; }

    // ১) টার্গেট ঘরে চাপ
    if (selected) {
      const t = selected.targets.find((m) => m.to === id);
      if (t) { tryMove(selected.from, id); return; }
    }

    // ২) নিজের গুটিতে চাপ → সিলেক্ট/ডিসিলেক্ট
    if (game.board[id] === game.turn && (!game.chain || game.chain.pos === id)) {
      if (selected && selected.from === id) { selected = null; render(); return; }
      if (selectPiece(id)) render();
      return;
    }

    // ৩) ফাঁকা ঘরে চাপ (লাইন থাকলে) — সিলেক্ট করা গুটি থেকে
    if (selected && game.board[id] === 0) {
      const nb = B.NEIGHBOURS[selected.from].includes(id)
        || selected.targets.some((m) => m.to === id);
      if (nb) { tryMove(selected.from, id); return; }
    }

    // ৪) প্রতিপক্ষের গুটিতে চাপ → কিছুই নয়
    selected = null;
    render();
  }

  boardEl.addEventListener('click', (e) => {
    // ড্র্যাগ শেষে হওয়া ক্লিক এড়াতে
    if (Date.now() - lastTap < 220) return;
    const hit = pointAt(e);
    handleTap(hit.id);
  });

  /* ---------------- ড্র্যাগ ---------------- */
  boardEl.addEventListener('pointerdown', (e) => {
    const hit = pointAt(e);
    if (hit.id == null) return;
    if (game.result) return;
    if (game.board[hit.id] !== game.turn) return;
    if (game.chain && game.chain.pos !== hit.id) return;
    dragFrom = hit.id;
    dragPoint = { x: hit.x, y: hit.y };
    if (!selected || selected.from !== hit.id) selectPiece(hit.id);
    render();
    // ভুতু গুটি কার্সর অনুসরণ করবে
    dragGhost = el('g', { class: 'piece ' + (game.turn === 1 ? 'p1' : 'p2'), 'pointer-events': 'none' }, boardEl);
    el('circle', { cx: 0, cy: 0, r: 0.185, class: 'body' }, dragGhost);
    el('circle', { cx: 0, cy: 0, r: 0.032, fill: 'rgba(0,0,0,.16)' }, dragGhost);
    dragGhost.setAttribute('transform', `translate(${hit.x} ${hit.y})`);
    boardEl.setPointerCapture(e.pointerId);
  });

  let dragGhost = null;

  boardEl.addEventListener('pointermove', (e) => {
    if (dragFrom == null) return;
    const hit = pointAt(e);
    dragPoint = { x: hit.x, y: hit.y };
    if (dragGhost) dragGhost.setAttribute('transform', `translate(${hit.x} ${hit.y})`);
    // কোন ঘরে hover করছি
    const t = selected && selected.targets.find((m) => m.to === hit.id);
    dragTarget = t ? hit.id : null;
    layerTargets.querySelectorAll('.target').forEach((g) => {
      g.style.opacity = dragTarget != null && Number(g.dataset.to) === dragTarget ? '1' : '0.75';
    });
  });

  function endDrag(e) {
    if (dragFrom == null) return;
    const from = dragFrom;
    const hit = pointAt(e);
    if (dragGhost) { dragGhost.remove(); dragGhost = null; }
    dragFrom = null;
    const t = selected && selected.targets.find((m) => m.to === hit.id);
    dragTarget = null;
    if (t) {
      lastTap = Date.now();
      tryMove(from, hit.id);
    } else if (hit.id === from) {
      // ট্যাপ হিসেবে গণ্য — সিলেক্টেড থাক
      lastTap = Date.now();
      render();
    } else {
      render();
    }
  }
  boardEl.addEventListener('pointerup', endDrag);
  boardEl.addEventListener('pointercancel', endDrag);

  /* ---------------- বাটন ---------------- */
  undoBtn.addEventListener('click', () => {
    if (!history.length) return;
    // চেইনের মাঝখানে আনডু করলে এক ধাপ পিছিয়ে যাবে
    game = history.pop();
    selected = null;
    flashVictims = [];
    sfx.place();
    save();
    render();
    hint.textContent = 'এক ধাপ পিছিয়ে গেলাম';
  });

  newBtn.addEventListener('click', () => {
    if (game.ply > 0 && !game.result) {
      if (!confirm('নতুন খেলা শুরু করলে বর্তমান খেলাটা মুছে যাবে। ঠিক আছে?')) return;
    }
    startNew();
  });

  chainBtn.addEventListener('click', () => {
    if (!game.chain) return;
    const res = B.stopChain(game);
    if (!res.ok) return;
    history.push(game);
    game = res.game;
    selected = null;
    sfx.place();
    save();
    render();
    hint.textContent = 'চেইন থামানো হলো — ' + game.name[game.turn] + '-এর পালা';
  });

  function startNew() {
    game = B.newGame();
    history = [];
    selected = null;
    flashVictims = [];
    save();
    render();
    hint.textContent = 'খেলা শুরু! ' + game.name[1] + ' প্রথম চাল দেবে।';
    closeSheet();
  }

  /* ---------------- সেভ (রিফ্রেশে খেলা থাকে) ---------------- */
  let saveTimer = 0;
  function save() {
    clearTimeout(saveTimer);
    saveTimer = setTimeout(() => {
      try {
        localStorage.setItem(STORE_KEY, JSON.stringify({
          game: { board: game.board, turn: game.turn, chain: game.chain, ply: game.ply, result: game.result, lastMove: game.lastMove, name: game.name },
          history: history.slice(-40),
        }));
      } catch (e) { /* স্টোরেজ ভরা/বন্ধ */ }
    }, 120);
  }

  function load() {
    try {
      const raw = localStorage.getItem(STORE_KEY);
      if (!raw) return false;
      const data = JSON.parse(raw);
      if (!data || !data.game || !Array.isArray(data.game.board) || data.game.board.length !== 37) return false;
      game = Object.assign(B.newGame(), data.game);
      history = Array.isArray(data.history) ? data.history : [];
      return game.ply > 0;
    } catch (e) { return false; }
  }

  /* ---------------- শিট (নিয়ম/ফলাফল/ইনস্টল) ---------------- */
  const sheet = $('#sheet');
  const backdrop = $('#backdrop');
  const sheetBody = $('#sheetBody');

  function openSheet(html) {
    sheetBody.innerHTML = html;
    sheet.hidden = false;
    backdrop.hidden = false;
    sheet.scrollTop = 0;
  }
  function closeSheet() {
    sheet.hidden = true;
    backdrop.hidden = true;
  }
  $('#sheetX').addEventListener('click', closeSheet);
  backdrop.addEventListener('click', closeSheet);
  document.addEventListener('keydown', (e) => { if (e.key === 'Escape') closeSheet(); });

  function showRules(tab) {
    const t = tab || 'rules';
    openSheet(`
      <h2>ষোল গুটি</h2>
      <p class="sub" style="text-align:left">Sixteen Soldiers / Sholo Guti — বাংলার চিরচেনা বোর্ড খেলা</p>
      <div class="tabs">
        <button data-tab="rules" class="${t === 'rules' ? 'on' : ''}">নিয়ম</button>
        <button data-tab="board" class="${t === 'board' ? 'on' : ''}">বোর্ড</button>
        <button data-tab="tips" class="${t === 'tips' ? 'on' : ''}">টিপস</button>
        <button data-tab="about" class="${t === 'about' ? 'on' : ''}">অ্যাপ</button>
      </div>
      <div id="tabBody"></div>
      <div class="row-btns"><button class="btn primary" data-close>বুঝেছি, খেলি</button></div>
    `);
    sheetBody.querySelectorAll('[data-tab]').forEach((b) => b.addEventListener('click', () => showRules(b.dataset.tab)));
    sheetBody.querySelector('[data-close]').addEventListener('click', closeSheet);
    const body = sheetBody.querySelector('#tabBody');
    body.innerHTML = {
      rules: `
        <h3>লক্ষ্য</h3>
        <p>প্রতিপক্ষের <b>সব ১৬টা গুটি</b> কেটে ফেলুন — অথবা এমন অবস্থায় ফেলুন যেখানে তার কোনো চাল নেই।</p>
        <h3>শুরু</h3>
        <ul>
          <li>প্রত্যেকে ১৬টি গুটি নিয়ে নিজের দুই সারি + নিজের ত্রিভুজে বসে।</li>
          <li>বোর্ডের <b>মাঝের সারি (৫টি ঘর) খালি</b> থাকে।</li>
          <li>খেলোয়াড় ১ (সোনালি, উপরে) প্রথম চাল দেয়।</li>
        </ul>
        <h3>চাল</h3>
        <ul>
          <li>একবারে <b>একটা গুটি</b> — হয় এক ঘর হাঁটবে, নয় লাফ দিয়ে কাটবে। দুটো একসাথে নয়।</li>
          <li>এক ঘর হাঁটতে হয় <b>বোর্ডের দাগ ধরে</b>, শুধু খালি ঘরে। যেকোনো দিকে — পেছনে, পাশে, সামনে — শুরু থেকেই।</li>
          <li><b>কাটা:</b> পাশের ঘরে শত্রু গুটি থাকলে, তার ঠিক পরের ঘর খালি হলে ওপরে দিয়ে লাফিয়ে সেটা কেটে ফেলুন।</li>
          <li>একই চালে <b>পরপর কয়েকটা লাফ</b> (চেইন) দেওয়া যায় — প্রতিটি লাফ একই সরলরেখায় হতে হবে, তবে দুই লাফের মাঝে দিক বদলানো যায়।</li>
          <li>কাটা <b>বাধ্যতামূলক নয়</b>, আর চেইন মাঝপথে থামানোও যায় ("এখানেই থামুন")।</li>
        </ul>
        <h3>বিশেষ নিয়ম নেই</h3>
        <p>রানি হয় না, গুটির ক্ষমতা বাড়ে না, কাটা গুটি ফেরে না। সব গুটি সারাক্ষণ সমান।</p>`,
      board: `
        <h3>বোর্ডটা কীভাবে তৈরি</h3>
        <p>৩৭টি বিন্দু: মাঝে <b>৫×৫ = ২৫</b> বিন্দুর জাল (আড়াআড়ি, খাড়া ও কর্ণ), আর উপরে-নিচে দুটো <b>ত্রিভুজ</b> (প্রতিটি ৬ বিন্দু)। গুটি থাকে বিন্দুর ওপরে, চলে দাগ ধরে।</p>
        <svg class="rule-demo" viewBox="-0.6 -2.6 5.2 9.2" aria-hidden="true">
          ${B.LINES.map(({ a, b }) => `<line x1="${B.POINTS[a].x}" y1="${B.POINTS[a].y}" x2="${B.POINTS[b].x}" y2="${B.POINTS[b].y}" stroke="rgba(246,232,205,.5)" stroke-width=".034"/>`).join('')}
          ${B.POINTS.map((p) => `<circle cx="${p.x}" cy="${p.y}" r=".07" fill="rgba(246,232,205,.7)"/>`).join('')}
        </svg>
        <h3>শুরুর সাজানো</h3>
        <p>উপরের দুই সারি + উপরের ত্রিভুজ = খেলোয়াড় ১-এর ১৬ গুটি। নিচের দুই সারি + নিচের ত্রিভুজ = খেলোয়াড় ২। মাঝের সারি খালি — তাই প্রথম চালেই কেউ কিছু কাটতে পারে না।</p>
        <p><b>মুখ (mouth):</b> ত্রিভুজের যে বিন্দু গ্রিডের মাঝের ঘরের সাথে যুক্ত — বোর্ডের সবচেয়ে ব্যস্ত জংশনগুলোর একটা, ৮টি লাইন এখান দিয়ে যায়।</p>`,
      tips: `
        <h3>জেতার সহজ কৌশল</h3>
        <ul>
          <li><b>পেছনের ঘর ফাঁকা রাখবেন না।</b> শত্রু লাফ দিতে পারে কেবল তখনই, যখন আপনার গুটির ঠিক পেছনের ঘরটা খালি।</li>
          <li><b>মাঝের সারি দখল করুন।</b> প্রথম কয়েক চালেই মাঝের ৫টি ঘর নিয়ে নিলে আপনি ঠিক করেন কোথায় প্রথম কাটাকাটি হবে।</li>
          <li><b>একা গুটিকে সামনে ঠেলবেন না</b> — সে-ই প্রথম কাটা পড়ে।</li>
          <li><b>চেইন হিসাব করুন:</b> একটা লাফ দেওয়ার আগে ভাবুন, প্রতিপক্ষ কী ফিরিয়ে দিতে পারে।</li>
          <li><b>ত্রিভুজের কোণ থেকে গুটি তাড়াতাড়ি বের করুন</b> — ওখানে গুটির চাল খুব কম।</li>
          <li><b>ট্র্যাপ বানান:</b> একটা গুটি "বলি" দিয়ে প্রতিপক্ষকে লাফাতে ডেকে ২-৩টা ফেরত নিন।</li>
        </ul>`,
      about: `
        <h3>এই অ্যাপ</h3>
        <p>দুইজন এক ফোনেই খেলবে — ইন্টারনেট লাগে না, কোনো অ্যাকাউন্টও নেই।</p>
        <dl class="kv">
          <dt>সংস্করণ</dt><dd>১.০</dd>
          <dt>বোর্ড</dt><dd>৩৭ বিন্দু</dd>
          <dt>গুটি</dt><dd>প্রত্যেকে ১৬</dd>
          <dt>সেভ</dt><dd>এই ফোনেই</dd>
        </dl>
        <p style="margin-top:10px">খেলা অর্ধেক রেখে রিফ্রেশ করলেও ফিরে আসবে। "নতুন খেলা" চাপলে নতুন করে শুরু হবে।</p>`,
    }[t] || '';
  }

  function showResult() {
    if (!game.result) return;
    const w = game.result.winner;
    sfx.win();
    const sc = B.score(game.board);
    openSheet(`
      <p class="big">${w ? '🏆 ' + game.name[w] + ' জিতেছেন!' : '🤝 ড্র'}</p>
      <p class="sub">${game.result.reason}</p>
      <dl class="kv">
        <dt>বাকি গুটি — খেলোয়াড় ১</dt><dd>${num(sc[1])}</dd>
        <dt>বাকি গুটি — খেলোয়াড় ২</dt><dd>${num(sc[2])}</dd>
        <dt>মোট চাল</dt><dd>${num(game.ply)}</dd>
      </dl>
      <div class="row-btns">
        <button class="btn primary" data-new>আবার খেলব</button>
        <button class="btn ghost" data-undo>শেষ চাল ফিরিয়ে নিই</button>
      </div>
    `);
    sheetBody.querySelector('[data-new]').addEventListener('click', startNew);
    sheetBody.querySelector('[data-undo]').addEventListener('click', () => {
      closeSheet();
      undoBtn.click();
    });
  }

  $('#helpBtn').addEventListener('click', () => showRules('rules'));
  $('#muteBtn').addEventListener('click', (e) => {
    soundOn = !soundOn;
    e.currentTarget.textContent = soundOn ? '🔊' : '🔇';
    e.currentTarget.classList.toggle('off', !soundOn);
    if (soundOn) sfx.pick();
  });

  /* ---------------- PWA ইনস্টল ---------------- */
  let deferredPrompt = null;
  window.addEventListener('beforeinstallprompt', (e) => {
    e.preventDefault();
    deferredPrompt = e;
    $('#installBtn').hidden = false;
  });
  const isIOS = /iphone|ipad|ipod/i.test(navigator.userAgent);
  const standalone = (() => {
    try { return window.matchMedia && window.matchMedia('(display-mode: standalone)').matches; }
    catch (e) { return false; }
  })() || navigator.standalone === true;
  if (isIOS || standalone) $('#installBtn').hidden = isIOS ? false : true;
  else if (!deferredPrompt) $('#installBtn').hidden = false;

  const shareBtn = $('#shareBtn');
  if (shareBtn) shareBtn.addEventListener('click', shareInstall);

  $('#installBtn').addEventListener('click', async () => {
    if (deferredPrompt) {
      deferredPrompt.prompt();
      const { outcome } = await deferredPrompt.userChoice;
      deferredPrompt = null;
      if (outcome === 'accepted') { $('#installBtn').hidden = true; return; }
    }
    openSheet(`
      <h2>ফোনে অ্যাপ হিসেবে বসান</h2>
      <p>একবার ইনস্টল করলে হোম স্ক্রিনে নিজের আইকন নিয়ে খুলবে — ইন্টারনেট ছাড়াও চলবে।</p>
      <h3>Android (Chrome)</h3>
      <ul>
        <li>উপরে ডানের <b>⋮</b> মেনু চাপুন</li>
        <li><b>Install app</b> / <b>Add to Home screen</b> বেছে নিন</li>
        <li><b>Install</b> চাপুন</li>
      </ul>
      <h3>iPhone (Safari)</h3>
      <ul>
        <li>নিচের <b>শেয়ার</b> বাটন (□↑) চাপুন</li>
        <li>স্ক্রল করে <b>Add to Home Screen</b></li>
        <li><b>Add</b> চাপুন</li>
      </ul>
      <p style="color:var(--faint);font-size:13px">টিপ: এই অ্যাপটা ওয়েব-অ্যাপ, তাই আলাদা APK ফাইল লাগে না।</p>
      <div class="row-btns"><button class="btn" data-close>ঠিক আছে</button></div>
    `);
    sheetBody.querySelector('[data-close]').addEventListener('click', closeSheet);
  });

  /* ---------------- ইনস্টল লিংক শেয়ার ---------------- */
  async function shareInstall() {
    const url = location.origin + location.pathname.replace(/[^/]*$/, '');
    const data = { title: 'ষোল গুটি', text: 'ষোল গুটি খেলাটা ফোনে বসাও — দুইজন এক ফোনেই খেলা যায়:', url };
    if (navigator.share) {
      try { await navigator.share(data); return; } catch (e) { /* বাতিল */ }
    }
    try {
      await navigator.clipboard.writeText(url);
      hint.textContent = 'লিংক কপি হয়েছে — বন্ধুকে পাঠান: ' + url;
    } catch (e) {
      hint.textContent = url;
    }
  }

  /* ---------------- প্রথমবার ---------------- */
  function boot() {
    buildStatic();
    const wantNew = new URLSearchParams(location.search).get('new') === '1';
    if (wantNew) { try { localStorage.removeItem(STORE_KEY); } catch (e) {} }
    const resumed = load();
    render();
    if (resumed && game.ply > 0) {
      hint.textContent = 'আগের খেলা ফিরে এল — চাল ' + num(game.ply) + ' থেকে শুরু';
    } else {
      // প্রথমবার নিয়ম দেখিয়ে দিই
      let seen = false;
      try { seen = localStorage.getItem('sholo-guti.seen') === '1'; } catch (e) {}
      if (!seen) {
        showRules('rules');
        try { localStorage.setItem('sholo-guti.seen', '1'); } catch (e) {}
      }
    }
    if (wantNew) history.replaceState(null, '', location.pathname);
    // সার্ভিস ওয়ার্কার (অফলাইন)
    if ('serviceWorker' in navigator && location.protocol.startsWith('http')) {
      window.addEventListener('load', () => navigator.serviceWorker.register('./sw.js').catch(() => {}));
    }
  }

  // পরীক্ষার জন্য (dev only)
  window.__guti = {
    get game() { return game; },
    set game(g) { game = g; render(); },
    select: selectPiece,
    move: tryMove,
    render,
    startNew,
    showRules,
    showResult,
    history: () => history,
  };

  if (document.readyState === 'loading') document.addEventListener('DOMContentLoaded', boot);
  else boot();
})();
