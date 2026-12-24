/* কম্পিউটার প্রতিপক্ষ (AI) টেস্ট — node test/ai.test.js */
'use strict';
const assert = require('assert');
const B = require('../docs/js/board.js');
const AI = require('../docs/js/ai.js');

const results = [];
function t(name, fn) {
  try { fn(); results.push({ name, ok: true }); }
  catch (e) { results.push({ name, ok: false, err: e.message }); }
}
const empty = () => { const g = B.newGame(); g.board = new Array(37).fill(0); return g; };

/* ---------- সাধারণ ---------- */
t('লেভেল তিনটি: easy / medium / hard', () => {
  assert.deepStrictEqual(AI.levels, ['easy', 'medium', 'hard']);
});
t('শুরুর অবস্থায় তিন লেভেই বৈধ চাল দেয়', () => {
  const g = B.newGame();
  for (const lv of AI.levels) {
    const mv = AI.bestMove(g, lv);
    assert.ok(mv && mv.from != null && mv.to != null, lv + ' → চাল নেই');
    const r = B.move(g, mv.from, mv.to);
    assert.ok(r.ok, lv + ': ' + r.message);
  }
});
t('খেলা শেষ হলে AI চাল দেয় না', () => {
  const g = B.newGame();
  g.result = { winner: 1, reason: 'টেস্ট' };
  assert.strictEqual(AI.bestMove(g, 'hard'), null);
});
t('কঠিন লেভেলের গতি (< ১.৫ সেকেন্ড)', () => {
  const t0 = Date.now();
  const mv = AI.bestMove(B.newGame(), 'hard');
  const ms = Date.now() - t0;
  assert.ok(mv, 'চাল পাওয়া যায়নি');
  assert.ok(ms < 1500, 'দেরি লেগেছে: ' + ms + 'ms');
});

/* ---------- কৌশল ---------- */
t('কাটা পাওয়া গেলে মাঝারি ও কঠিন কাটে (কোনো প্রতিকাটা ছাড়া)', () => {
  // ১০ (১) — ১১ (২) — ১২ খালি: লাফিয়ে কাটা; ১৪-এর গুটি পাশে নয়, তাই প্রতিকাটা নেই
  const g = empty();
  g.board[10] = 1; g.board[11] = 2; g.board[14] = 2; g.turn = 1;
  for (const lv of ['medium', 'hard']) {
    const mv = AI.bestMove(g, lv);
    assert.strictEqual(mv.from, 10, lv + ' from=' + mv.from);
    assert.strictEqual(mv.to, 12, lv + ' to=' + mv.to);
  }
});
t('মাঝারি ও কঠিন ঝুঁকিপূর্ণ ঘরে যায় না (এক চালে হার)', () => {
  // ১০-এ একমাত্র গুটি; ১১ / ৬ / ১৬ ঘরে গেলে ১২-এর গুটি লাফিয়ে কাটবে → খেলা শেষ
  const g = empty();
  g.board[10] = 1; g.board[12] = 2; g.turn = 1;
  for (const lv of ['medium', 'hard']) {
    const mv = AI.bestMove(g, lv);
    assert.ok(!(mv.from === 10 && [6, 11, 16].indexOf(mv.to) >= 0),
      lv + ' ব্লান্ডার: ১০→' + mv.to);
    const r = B.move(g, mv.from, mv.to);
    assert.ok(r.ok, lv + ': ' + r.message);
  }
});
t('চেইন চলাকালে সব লেভেই লাফ চালায় (থামে না যখন লাফ আছে)', () => {
  const g = empty();
  g.board[10] = 1; g.board[11] = 2; g.board[13] = 2; g.board[29] = 2; g.turn = 1;
  const r = B.move(g, 10, 12);
  assert.ok(r.ok && r.game.chain, 'চেইন শুরু হয়নি');
  for (const lv of AI.levels) {
    const mv = AI.bestMove(r.game, lv);
    assert.strictEqual(mv.from, 12, lv + ' from=' + mv.from);
    assert.strictEqual(mv.to, 14, lv + ' to=' + mv.to);
  }
});
t('মূল্যায়ন: জয়/হার শনাক্ত হয়', () => {
  const g = empty();
  g.board[0] = 1; g.board[1] = 2;
  const win = B.move(g, 0, 2).game;             // ২-এর শেষ গুটি কাটা
  assert.ok(win.result);
  assert.ok(AI.evaluate(win, 1) >= 1000000, '১-এর জয়ে স্কোর ইতিবাচক নয়');
  assert.ok(AI.evaluate(win, 2) <= -1000000, '২-এর হারে স্কোর ঋণাত্মক নয়');
});

/* ---------- পুরো খেলা ---------- */
t('সহজ বনাম সহজ: পুরো খেলা শেষ হয়, সব চাল বৈধ', () => {
  let g = B.newGame();
  let steps = 0;
  while (!g.result && steps++ < 3000) {
    const mv = AI.bestMove(g, 'easy');
    assert.ok(mv, 'চাল নেই কিন্তু খেলা শেষ হয়নি (ধাপ ' + steps + ')');
    if (mv.stop) {
      const r = B.stopChain(g);
      assert.ok(r.ok, 'থামা যায়নি');
      g = r.game;
    } else {
      const r = B.move(g, mv.from, mv.to);
      assert.ok(r.ok, 'বেআইনি চাল: ' + r.message);
      g = r.game;
    }
    const s = B.score(g.board);
    assert.ok(s[1] <= 16 && s[2] <= 16 && s[1] + s[2] <= 32, 'গুটির সংখ্যা ভুল');
  }
  assert.ok(g.result, 'খেলা শেষ হওয়া উচিত (ধাপ ' + steps + ')');
  assert.ok(g.ply < 3000, 'অস্বাভাবিক লম্বা খেলা');
});

/* ---------- ফলাফল ---------- */
const failed = results.filter((r) => !r.ok);
console.log(results.length + 'টি AI টেস্ট, ' + failed.length + 'টি ব্যর্থ');
failed.forEach((f) => console.log('  ✗ ' + f.name + ' → ' + f.err));
if (!failed.length) console.log('সব পাস ✓');
process.exit(failed.length ? 1 : 0);
