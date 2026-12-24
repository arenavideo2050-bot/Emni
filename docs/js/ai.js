/* ষোল গুটি — কম্পিউটার প্রতিপক্ষ (AI)
 * ------------------------------------------------------------
 * board.js-এর নিয়ম ব্যবহার করে: সহজ = প্রায় অন্ধ চাল, মাঝারি = ২ ধাপ খোঁজ,
 * কঠিন = ৪ ধাপ α-β minimax (ক্যাপসহ, মোবাইলেও দ্রুত)।
 * চেইন চলাকালীন "থামা বনাম লাফ" — সার্চই সিদ্ধান্ত নেয়।
 *
 * এই ফাইলে UI নেই — তাই node-এ আলাদা টেস্ট করা যায় (test/ai.test.js)।
 */
(function (global) {
  'use strict';

  const B = (typeof module !== 'undefined' && module.exports)
    ? require('./board.js')          // node
    : global.GutiBoard;              // ব্রাউজার / jsdom

  const WIN = 1000000;
  const LEVELS = ['easy', 'medium', 'hard'];

  /* পরবর্তী সম্ভাব্য চাল — চেইন চললে লাফ + "থামুন" */
  function successors(g) {
    if (g.chain) {
      const out = B.capturesFrom(g.board, g.chain.pos, g.turn)
        .map((j) => ({ from: g.chain.pos, to: j.to }));
      out.push({ stop: true });
      return out;
    }
    return B.legalMoves(g.board, g.turn).map((m) => ({ from: m.from, to: m.to }));
  }

  function apply(g, mv) {
    if (mv.stop) {
      const r = B.stopChain(g);
      return r.ok ? r.game : g;
    }
    const r = B.move(g, mv.from, mv.to);
    return r.ok ? r.game : g;
  }

  /* মূল্যায়ন: গুটি > চলার স্বাধীনতা > অগ্রসরতা > ঝুঁকি (হ্যাঙ্গিং গুটি) */
  function evaluate(g, me) {
    if (g.result) {
      if (g.result.winner === 0) return 0;
      return g.result.winner === me ? WIN : -WIN;
    }
    const opp = B.opponent(me);
    const mine = B.countOf(g.board, me);
    const theirs = B.countOf(g.board, opp);
    if (mine === 0) return -WIN;
    if (theirs === 0) return WIN;

    let s = 100 * (mine - theirs);
    // চলার সুযোগ (ওজন কম — গুটির সংখ্যার চেয়ে দুর্বল)
    s += B.legalMoves(g.board, me).length - B.legalMoves(g.board, opp).length;
    // ঝুঁকি: পরের চালে কাটা পড়ার সম্ভাবনা
    s += 60 * (B.allCaptures(g.board, opp).length - B.allCaptures(g.board, me).length);
    // অগ্রসরতা: প্রতিপক্ষের অর্ধেকে পৌঁছানো গুটি ও মাঝের সারি
    for (let id = 0; id < g.board.length; id++) {
      const p = g.board[id];
      if (!p) continue;
      const y = B.POINTS[id].y;
      let v = 0;
      if (p === 1) { if (y <= 1) v = 5; else if (y === 2) v = 2; }
      else { if (y >= 3) v = 5; else if (y === 2) v = 2; }
      s += p === me ? v : -v;
    }
    return s;
  }

  /* α-β minimax — স্কোর সবসময় root খেলোয়াড়ের দিক থেকে */
  function search(g, depth, alpha, beta, ctx) {
    if (g.result) {
      const e = evaluate(g, ctx.root);
      if (e > 0) return e + depth;         // তাড়াতাড়ি জয় ভালো
      if (e < 0) return e - depth;         // দেরিতে হারা ভালো
      return 0;
    }
    if (++ctx.nodes > ctx.cap) return evaluate(g, ctx.root);
    if (depth <= 0 && !g.chain) return evaluate(g, ctx.root);
    if (depth <= -3) return evaluate(g, ctx.root);   // চেইন শেষ পর্যন্ত দেখা (সীমাসহ)

    const maximizing = g.turn === ctx.root;
    let best = maximizing ? -Infinity : Infinity;
    for (const mv of successors(g)) {
      const sc = search(apply(g, mv), depth - 1, alpha, beta, ctx);
      if (maximizing) {
        if (sc > best) best = sc;
        if (best > alpha) alpha = best;
      } else {
        if (sc < best) best = sc;
        if (best < beta) beta = best;
      }
      if (beta <= alpha) break;
    }
    return best;
  }

  /* সহজ: প্রায় এলোমেলো — কাটা থাকলে বেশিরভাগ সময় নেয়, চেইন শেষ পর্যন্ত চালায় */
  function easyMove(g) {
    if (g.chain) {
      const jumps = B.capturesFrom(g.board, g.chain.pos, g.turn);
      if (jumps.length) {
        const j = jumps[(Math.random() * jumps.length) | 0];
        return { from: g.chain.pos, to: j.to };
      }
      return { stop: true };
    }
    const all = B.legalMoves(g.board, g.turn);
    if (!all.length) return null;
    const caps = all.filter((m) => m.over != null);
    if (caps.length && Math.random() < 0.6) return caps[(Math.random() * caps.length) | 0];
    return all[(Math.random() * all.length) | 0];
  }

  /* সেরা চাল বেছে নাও — সমান স্কোরের মধ্যে এলোমেলো (একই খেলা বারবার না হয়) */
  function bestMove(g, level) {
    if (!g || g.result) return null;
    if (level === 'easy' || !LEVELS.includes(level)) return easyMove(g);

    const depth = level === 'hard' ? 4 : 2;
    const cap = level === 'hard' ? 60000 : 15000;
    const succ = successors(g);
    if (!succ.length) return null;

    const ctx = { nodes: 0, cap, root: g.turn };
    let bestSc = -Infinity;
    const pool = [];
    for (const mv of succ) {
      // root-এ পুরো উইন্ডো — মান নির্ভুল, তাই টাই-পুল নিরাপদ
      const sc = search(apply(g, mv), depth - 1, -Infinity, Infinity, ctx);
      if (sc > bestSc) { bestSc = sc; pool.length = 0; pool.push(mv); }
      else if (sc === bestSc) pool.push(mv);
    }
    if (!pool.length) return succ[0];
    return pool[(Math.random() * pool.length) | 0];
  }

  const GutiAI = { bestMove, evaluate, successors, apply, levels: LEVELS };

  if (typeof module !== 'undefined' && module.exports) module.exports = GutiAI;
  global.GutiAI = GutiAI;
})(typeof window !== 'undefined' ? window : globalThis);
