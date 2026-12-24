/* নিয়ম ও বোর্ডের ইউনিট টেস্ট — node test/run.js দিয়ে চলে */
'use strict';
const assert = require('assert');
const B = require('../docs/js/board.js');

const results = [];
function t(name, fn) {
  try { fn(); results.push({ name, ok: true }); }
  catch (e) { results.push({ name, ok: false, err: e.message }); }
}
const empty = () => { const g = B.newGame(); g.board = new Array(37).fill(0); return g; };

/* ---------- জ্যামিতি ---------- */
t('৩৭টি পয়েন্ট', () => assert.strictEqual(B.POINTS.length, 37));
t('১০০টি লাইন', () => assert.strictEqual(B.LINES.length, 100));
t('ডিগ্রি হিস্টোগ্রাম {2:4,4:6,5:16,8:11}', () => {
  const h = {};
  B.NEIGHBOURS.forEach((n) => { h[n.length] = (h[n.length] || 0) + 1; });
  assert.deepStrictEqual(h, { 2: 4, 4: 6, 5: 16, 8: 11 });
});
t('লম্ব-প্রতিসাম্য (y → 4−y)', () => {
  const mirror = (id) => {
    const p = B.POINTS[id];
    const q = B.POINTS.find((x) => x.x === p.x && x.y === 4 - p.y);
    return q && q.id;
  };
  for (let id = 0; id < 37; id++) {
    const m = mirror(id);
    assert.ok(m != null, 'mirror missing ' + id);
    assert.strictEqual(B.NEIGHBOURS[id].length, B.NEIGHBOURS[m].length, 'deg ' + id);
    const ja = B.JUMP_TABLE[id].map((j) => j.over + '>' + j.to).sort().join();
    const jb = B.JUMP_TABLE[m].map((j) => mirror(j.over) + '>' + mirror(j.to)).sort().join();
    assert.strictEqual(ja, jb, 'jumps ' + id);
  }
});
t('কোনো লাইন আরেকটার ওপর চলে না', () => {
  const P = B.POINTS;
  const col = (a, b, c) => (b.x - a.x) * (c.y - b.y) - (b.y - a.y) * (c.x - b.x) === 0;
  for (let i = 0; i < B.LINES.length; i++) {
    for (let j = i + 1; j < B.LINES.length; j++) {
      const p = [B.LINES[i].a, B.LINES[i].b, B.LINES[j].a, B.LINES[j].b].map((id) => P[id]);
      if (!col(p[0], p[1], p[2]) || !col(p[0], p[1], p[3])) continue;
      const dx = p[1].x - p[0].x, dy = p[1].y - p[0].y;
      const pr = (q) => q.x * dx + q.y * dy;
      const a1 = pr(p[0]), a2 = pr(p[1]), b1 = pr(p[2]), b2 = pr(p[3]);
      const ov = Math.min(Math.max(a1, a2), Math.max(b1, b2)) - Math.max(Math.min(a1, a2), Math.min(b1, b2));
      assert.ok(ov <= 0, 'overlap ' + i + ',' + j);
    }
  }
});
t('কোনো বিন্দু লাইনের মাঝখানে পড়ে না', () => {
  for (const L of B.LINES) {
    const a = B.POINTS[L.a], b = B.POINTS[L.b];
    for (const p of B.POINTS) {
      if (p.id === L.a || p.id === L.b) continue;
      const cross = (b.x - a.x) * (p.y - a.y) - (b.y - a.y) * (p.x - a.x);
      if (cross !== 0) continue;
      const dx = b.x - a.x, dy = b.y - a.y;
      const tt = ((p.x - a.x) * dx + (p.y - a.y) * dy) / (dx * dx + dy * dy);
      assert.ok(tt <= 0.01 || tt >= 0.99, 'point ' + p.id + ' inside ' + L.a + '-' + L.b);
    }
  }
});

/* ---------- শুরু ---------- */
t('শুরুতে ১৬ + ১৬ গুটি, মাঝের সারি খালি', () => {
  const s = B.score(B.START);
  assert.deepStrictEqual(s, { 1: 16, 2: 16 });
  for (let c = 0; c < 5; c++) assert.strictEqual(B.START[B.idx(2, c)], 0);
});
t('উপরে খেলোয়াড় ২, নিচে খেলোয়াড় ১ (স্ক্রিনশটের সাজানো)', () => {
  assert.strictEqual(B.START[2], 2, 'উপরের সারি খেলোয়াড় ২-এর');
  assert.strictEqual(B.START[22], 1, 'নিচের সারি খেলোয়াড় ১-এর');
  B.TERM.TOP.forEach((p) => assert.strictEqual(B.START[p], 2));
  B.TERM.BOTTOM.forEach((p) => assert.strictEqual(B.START[p], 1));
});
t('খেলোয়াড় ১-এর কোণা-ঘর থেকে লাফ শুরুর সুযোগ নেই (প্রতিরক্ষামূলক)', () => {
  assert.strictEqual(B.allCaptures(B.START, 1).length, 0);
  assert.strictEqual(B.allCaptures(B.START, 2).length, 0);
});
t('প্রথম চালে কেউ কাটতে পারে না', () => {
  assert.strictEqual(B.allCaptures(B.START, 1).length, 0);
  assert.strictEqual(B.allCaptures(B.START, 2).length, 0);
});
t('প্রথম চালে ১৩টি করে বৈধ চাল', () => {
  assert.strictEqual(B.legalMoves(B.START, 1).length, 13);
  assert.strictEqual(B.legalMoves(B.START, 2).length, 13);
});
t('ত্রিভুজের কোণ থেকে ২টি লাইন, মুখ থেকে ৮টি', () => {
  assert.strictEqual(B.NEIGHBOURS[28].length, 2);
  assert.strictEqual(B.NEIGHBOURS[34].length, 2);
  assert.strictEqual(B.NEIGHBOURS[25].length, 5);
  assert.strictEqual(B.NEIGHBOURS[29].length, 4);
});

/* ---------- চাল ---------- */
t('এক ঘর চাল কাজ করে', () => {
  const g = empty(); g.board[10] = 1; g.board[24] = 2; g.turn = 1;   // (0,2) → (0,1)
  const r = B.move(g, 10, 5);
  assert.ok(r.ok, r.message);
  assert.strictEqual(r.game.board[5], 1);
  assert.strictEqual(r.game.board[10], 0);
  assert.strictEqual(r.game.turn, 2);
});
t('লাইনের বাইরে চালা যায় না', () => {
  const g = empty(); g.board[0] = 1;            // (0,0)
  const r = B.move(g, 0, 13);                   // (3,2) — লাইন নেই
  assert.ok(!r.ok, 'লাইন ছাড়া চাল গ্রহণ করা উচিত নয়');
});
t('দখল করা ঘরে চালা যায় না', () => {
  const g = empty(); g.board[0] = 1; g.board[1] = 2; g.board[2] = 0;
  assert.ok(!B.move(g, 0, 1).ok);
});
t('লাফ দিয়ে কাটা যায়', () => {
  const g = empty(); g.board[0] = 1; g.board[1] = 2; g.board[2] = 0;
  const r = B.move(g, 0, 2);
  assert.ok(r.ok && r.jumped);
  assert.strictEqual(r.game.board[1], 0, 'কাটা গুটি মরে যাবে');
  assert.strictEqual(r.game.board[2], 1);
});
t('ফাঁকা ল্যান্ডিং না থাকলে লাফ হয় না', () => {
  const g = empty(); g.board[0] = 1; g.board[1] = 2; g.board[2] = 2;
  assert.ok(!B.move(g, 0, 2).ok);
});
t('কাটা বাধ্যতামূলক নয়', () => {
  const g = empty(); g.board[0] = 1; g.board[1] = 2; g.board[2] = 0; g.board[5] = 0;
  const r = B.move(g, 0, 5);   // লাফ ফেলে রেখে সাধারণ চাল
  assert.ok(r.ok && !r.jumped);
  assert.strictEqual(r.game.board[1], 2);
});
t('চেইন লাফ: পরপর দুটি কাটা', () => {
  const g = empty();
  // সারি বরাবর: 10 (1) — 11 (2) — 12 (খালি) — 13 (2) — 14 (খালি)
  g.board[10] = 1; g.board[11] = 2; g.board[13] = 2;
  const r1 = B.move(g, 10, 12);
  assert.ok(r1.ok && r1.chainContinues);
  assert.strictEqual(r1.game.turn, 1, 'চেইন চলা পর্যন্ত টার্ন বদলাবে না');
  const r2 = B.move(r1.game, 12, 14);
  assert.ok(r2.ok && r2.jumped);
  assert.strictEqual(r2.game.board[11], 0);
  assert.strictEqual(r2.game.board[13], 0);
  assert.strictEqual(B.countOf(r2.game.board, 2), 0);
  assert.strictEqual(r2.game.result.winner, 1);
});
t('চেইন মাঝপথে থামানো যায়', () => {
  const g = empty(); g.board[10] = 1; g.board[11] = 2; g.board[13] = 2;
  const r1 = B.move(g, 10, 12);
  const s = B.stopChain(r1.game);
  assert.ok(s.ok);
  assert.strictEqual(s.game.turn, 2);
  assert.strictEqual(s.game.chain, null);
  assert.strictEqual(B.countOf(s.game.board, 2), 1);
});
t('চেইনে একই গুটিতেই চালিয়ে যেতে হয়', () => {
  const g = empty();
  g.board[10] = 1; g.board[11] = 2; g.board[13] = 2;
  g.board[0] = 1;                     // অন্য একটা গুটি
  const r1 = B.move(g, 10, 12);
  assert.ok(r1.ok && r1.chainContinues);
  const bad = B.move(r1.game, 0, 1);  // অন্য গুটিতে চেষ্টা
  assert.ok(!bad.ok, 'চেইনের বাইরের গুটি চালানো যাবে না');
});
t('মাঝে দিক বদলে চেইন চলে', () => {
  // 12 (1) থেকে 11↑? ব্যবহার করি: 12 → 7 (ওপর) এরপর 7 → 2 (ওপর)
  const g = empty();
  g.board[12] = 1; g.board[7] = 2; g.board[2] = 0;   // 12→2, over 7
  g.board[2] = 2; g.board[0] = 0;                    // এরপর 2→? না, dodge
  g.board[12] = 1; g.board[7] = 2; g.board[2] = 0;
  g.board[3] = 2; g.board[4] = 0;                    // 2 → 4 over 3 (আড়াআড়ি বদল)
  const r1 = B.move(g, 12, 2);
  assert.ok(r1.ok && r1.chainContinues, 'প্রথম লাফ');
  const r2 = B.move(r1.game, 2, 4);
  assert.ok(r2.ok && r2.jumped, 'দিক বদলে দ্বিতীয় লাফ');
  assert.strictEqual(r2.game.board[7], 0);
  assert.strictEqual(r2.game.board[3], 0);
});
t('বাঁকানো (একই সরলরেখা নয়) লাফ গ্রহণ করা হয় না', () => {
  const g = empty();
  g.board[12] = 1; g.board[7] = 2; g.board[3] = 0;
  const r = B.move(g, 12, 3);
  assert.ok(!r.ok, 'সরলরেখা ছাড়া লাফ নয়');
});
t('ট্রিভুজ থেকে গ্রিডে এবং ফিরে লাফ', () => {
  // 29 (2,-1) → 7 (2,1) over 2 (2,0)
  const g = empty(); g.board[29] = 1; g.board[2] = 2; g.board[7] = 0;
  const r = B.move(g, 29, 7);
  assert.ok(r.ok && r.jumped);
  assert.strictEqual(r.game.board[2], 0);
});
t('সব গুটি কাটা পড়লে জয়', () => {
  const g = empty(); g.board[0] = 1; g.board[1] = 2;
  const r = B.move(g, 0, 2);
  assert.ok(r.ok);
  assert.strictEqual(r.game.result.winner, 1);
  assert.ok(r.game.result.reason.includes('সব গুটি'));
});
t('প্রতিপক্ষের চাল না থাকলে জয়', () => {
  const g = empty();
  // ২-এর একমাত্র গুটি কোণে (0,0); চারপাশ ও লাফের ঘরগুলোও ১ দিয়ে ভরা → কোনো চাল নেই
  g.board[0] = 2;
  [25, 1, 5, 6, 2, 10, 12, 26].forEach((i) => (g.board[i] = 1));
  g.board[14] = 1;                      // ১-এর চাল দেওয়ার গুটি
  assert.strictEqual(B.hasMove(g.board, 2), false, '২-এর চাল থাকা যাবে না');
  const r = B.move(g, 14, 9);           // ১ নিরীহ চাল দিল
  assert.ok(r.ok);
  assert.ok(r.game.result, 'খেলা শেষ হওয়া উচিত');
  assert.strictEqual(r.game.result.winner, 1);
  assert.ok(r.game.result.reason.includes('চাল নেই'));
});
t('খেলা শেষ হলে আর চাল নেয় না', () => {
  const g = B.newGame();
  g.result = { winner: 1, reason: 'টেস্ট' };
  assert.ok(!B.move(g, 10, 5).ok);
});

/* ---------- র‍্যান্ডম খেলা (নিয়ম ভাঙছে কি না) ---------- */
t('৩০০ র‍্যান্ডম খেলা: সবসময় বৈধ, গুটির সংখ্যা কখনো বাড়ে না', () => {
  for (let i = 0; i < 300; i++) {
    let g = B.newGame();
    let guard = 0;
    while (!g.result && guard++ < 4000) {
      const moves = g.chain ? B.movesFor(g, g.chain.pos) : B.legalMoves(g.board, g.turn);
      assert.ok(moves.length > 0, 'চাল নেই কিন্তু খেলা শেষ হয়নি');
      const pick = moves[(Math.random() * moves.length) | 0];
      const from = g.chain ? g.chain.pos : pick.from;
      const r = B.move(g, from, pick.to);
      assert.ok(r.ok, 'বেআইনি চাল: ' + r.message);
      g = r.game;
      if (g.chain && Math.random() < 0.4) g = B.stopChain(g).game;
      const s = B.score(g.board);
      assert.ok(s[1] <= 16 && s[2] <= 16 && s[1] + s[2] <= 32, 'গুটির সংখ্যা ভুল');
    }
    assert.ok(g.result, 'খেলা শেষ হওয়া উচিত');
    assert.ok(g.ply < 2000, 'অস্বাভাবিক লম্বা খেলা');
  }
});

/* ---------- ফলাফল ---------- */
const failed = results.filter((r) => !r.ok);
console.log(results.length + 'টি টেস্ট, ' + failed.length + 'টি ব্যর্থ');
failed.forEach((f) => console.log('  ✗ ' + f.name + ' → ' + f.err));
if (!failed.length) console.log('সব পাস ✓');
process.exit(failed.length ? 1 : 0);
