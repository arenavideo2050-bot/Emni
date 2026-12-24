/* ষোল গুটি (Sixteen Soldiers / Sholo Guti) — বোর্ড ও নিয়ম
 * ------------------------------------------------------------
 * বোর্ড: ৫×৫ আলকের্ক গ্রিড (২৫ পয়েন্ট) + উপরে ও নিচে ৬ পয়েন্টের ত্রিভুজ = ৩৭ পয়েন্ট।
 * প্রত্যেকে ১৬ গুটি নিয়ে খেলে, মাঝের সারি (৫ পয়েন্ট) খালি থাকে।
 * গুটি যেকোনো দিকে এক ঘর হাঁটে; শত্রু গুটির ওপর দিয়ে লাফিয়ে (একই সরলরেখায়) কাটে।
 * কাটা বাধ্যতামূলক নয়, আর একই চালে ধারাবাহিক লাফ (চেইন) দেওয়া যায় — মাঝপথে থামাও যায়।
 *
 * এই ফাইলটায় কোনো UI নেই — শুধু জ্যামিতি, চাল তৈরি ও প্রয়োগ। তাই আলাদা টেস্ট করা যায়।
 */
(function (global) {
  'use strict';

  const SIZE = 5;
  const POINTS = [];

  // ---- ৫×৫ গ্রিড: id = r*5 + c ----
  for (let r = 0; r < SIZE; r++) {
    for (let c = 0; c < SIZE; c++) {
      POINTS.push({ id: r * SIZE + c, x: c, y: r, kind: 'grid' });
    }
  }
  // ---- উপরের ত্রিভুজ (গ্রিডের ওপরের ধারের মাঝখানে যুক্ত, বাইরের দিকে চওড়া) ----
  const TRI_TOP = [
    [25, 1, -1], [26, 2, -2], [27, 3, -1],
    [28, 0, -2], [29, 2, -1], [30, 4, -2],
  ];
  // ---- নিচের ত্রিভুজ ----
  const TRI_BOTTOM = [
    [31, 1, 5], [32, 2, 6], [33, 3, 5],
    [34, 0, 6], [35, 2, 5], [36, 4, 6],
  ];
  TRI_TOP.concat(TRI_BOTTOM).forEach(([id, x, y]) => POINTS.push({ id, x, y, kind: 'tri' }));

  const P = (id) => POINTS[id];
  const idx = (r, c) => r * SIZE + c;
  const LINES = [];
  const lineKeys = new Set();

  function connect(a, b) {
    if (a === b) return;
    const key = a < b ? a + ':' + b : b + ':' + a;
    if (lineKeys.has(key)) return;
    lineKeys.add(key);
    LINES.push({ a, b });
  }

  // ---- গ্রিডের লাইন: আড়াআড়ি, খাড়া, ও প্রতিটি ২×২ ঘরের দুটো কর্ণ ----
  for (let r = 0; r < SIZE; r++) {
    for (let c = 0; c < SIZE; c++) {
      if (c + 1 < SIZE) connect(idx(r, c), idx(r, c + 1));
      if (r + 1 < SIZE) connect(idx(r, c), idx(r + 1, c));
      if (r + 1 < SIZE && c + 1 < SIZE) {
        connect(idx(r, c), idx(r + 1, c + 1));
        connect(idx(r, c + 1), idx(r + 1, c));
      }
    }
  }

  // ---- ত্রিভুজের লাইন ----
  // top = true হলে উপরের ত্রিভুজ (y ঋণাত্মক), false হলে নিচের।
  // গ্রিডের মাঝের বিন্দু (2,0)/(2,4), ভেতরের সারি (1,-1)/(3,-1), apex (2,-2) ইত্যাদি।
  function triangle(top) {
    const s = top ? -1 : 1;         // y দিক
    const base = top ? 0 : 4;       // গ্রিডের যে সারিতে যুক্ত
    const mouth = idx(base, 2);
    const innerL = top ? 25 : 31;
    const innerR = top ? 27 : 33;
    const mid = top ? 29 : 35;      // ভেতরের সারির মাঝ
    const apex = top ? 26 : 32;     // বাইরের সারির মাঝ
    const outL = top ? 28 : 34;
    const outR = top ? 30 : 36;

    connect(mouth, mid);            // খাড়া
    connect(mid, apex);
    connect(innerL, mid);           // ভেতরের আড়াআড়ি
    connect(mid, innerR);
    connect(outL, apex);            // বাইরের আড়াআড়ি
    connect(apex, outR);

    // কর্ণ: গ্রিডের কোণ থেকে apex পর্যন্ত (ভেতরের বিন্দু ছুঁয়ে)
    connect(idx(base, 0), innerL);
    connect(innerL, apex);
    connect(idx(base, 4), innerR);
    connect(innerR, apex);

    // ত্রিভুজের দুই ধার: বাইরের কোণ থেকে mouth পর্যন্ত (ভেতরের বিন্দু ছুঁয়ে)
    connect(outL, innerL);
    connect(innerL, mouth);
    connect(outR, innerR);
    connect(innerR, mouth);

    return { s };
  }
  triangle(true);
  triangle(false);

  // ---- প্রতিবেশী তালিকা ----
  const NEIGHBOURS = POINTS.map(() => []);
  for (const { a, b } of LINES) {
    NEIGHBOURS[a].push(b);
    NEIGHBOURS[b].push(a);
  }

  // ---- জাম্প টেবিল: from → [{over, to}] (একই সরলরেখায় গুটির ওপর দিয়ে) ----
  function collinear(P1, P2, P3) {
    const cross = (P2.x - P1.x) * (P3.y - P2.y) - (P2.y - P1.y) * (P3.x - P2.x);
    if (cross !== 0) return false;
    const dot = (P2.x - P1.x) * (P3.x - P2.x) + (P2.y - P1.y) * (P3.y - P2.y);
    return dot > 0;
  }

  const JUMP_TABLE = POINTS.map(() => []);
  for (let from = 0; from < POINTS.length; from++) {
    for (const over of NEIGHBOURS[from]) {
      for (const to of NEIGHBOURS[over]) {
        if (to === from) continue;
        if (!collinear(P(from), P(over), P(to))) continue;
        if (JUMP_TABLE[from].some((j) => j.over === over && j.to === to)) continue;
        JUMP_TABLE[from].push({ over, to });
      }
    }
  }

  // ---- শুরু ----
  const opponent = (p) => (p === 1 ? 2 : 1);
  const TERM = { TOP: [25, 26, 27, 28, 29, 30], BOTTOM: [31, 32, 33, 34, 35, 36] };

  /* ক্লাসিক সাজানো: প্রত্যেকে নিজের দুই সারি (৫+৫) + নিজের ত্রিভুজ (৬) = ১৬ গুটি।
   * স্ক্রিনশটে দ্বিতীয় সারির কোণাগুলো খালি দেখায় কারণ ওখানে কয়েক চাল হয়ে গেছে
   * ("Total Moves: 4") — শুরুর অবস্থানে দুই সারিই ভরা থাকে। */
  /* খেলোয়াড় ২ উপরে (কমলা গুটি), খেলোয়াড় ১ নিচে (সবুজ গুটি) —
   * স্ক্রিনশটের মতো: উপরের বার Player Two, নিচের বার Player One।
   * খেলোয়াড় ১ (নিচ) প্রথম চাল দেয়। */
  function startBoard() {
    const b = new Array(POINTS.length).fill(0);
    for (let i = 0; i < 10; i++) b[i] = 2;            // r=0,1 — উপরের দুই সারি (খেলোয়াড় ২)
    TERM.TOP.forEach((p) => (b[p] = 2));              // উপরের ত্রিভুজ
    for (let i = 15; i < 25; i++) b[i] = 1;           // r=3,4 — নিচের দুই সারি (খেলোয়াড় ১)
    TERM.BOTTOM.forEach((p) => (b[p] = 1));           // নিচের ত্রিভুজ
    return b;                                          // r=2 (10..14) খালি
  }

  const START = Object.freeze(startBoard());

  /* ---------------- চাল তৈরি ---------------- */
  const countOf = (board, p) => board.reduce((n, v) => n + (v === p ? 1 : 0), 0);

  function simpleMoves(board, player) {
    const out = [];
    for (let from = 0; from < board.length; from++) {
      if (board[from] !== player) continue;
      for (const to of NEIGHBOURS[from]) {
        if (board[to] === 0) out.push({ from, to, over: null });
      }
    }
    return out;
  }

  function capturesFrom(board, from, player) {
    return JUMP_TABLE[from].filter((j) => board[j.over] === opponent(player) && board[j.to] === 0);
  }

  function allCaptures(board, player) {
    const out = [];
    for (let from = 0; from < board.length; from++) {
      if (board[from] !== player) continue;
      for (const j of capturesFrom(board, from, player)) {
        out.push({ from, to: j.to, over: j.over });
      }
    }
    return out;
  }

  // কাটা বাধ্যতামূলক নয় — তবে কোনো লাফ থাকলে সেগুলো আগে দেখানো হয়
  function legalMoves(board, player) {
    return allCaptures(board, player).concat(simpleMoves(board, player));
  }

  function hasMove(board, player) {
    return legalMoves(board, player).length > 0;
  }

  /* ---------------- খেলা ---------------- */
  function newGame(meta) {
    return Object.assign({
      board: START.slice(),
      turn: 1,
      chain: null,       // { from, pos, steps:[{to,over}], captures:[id] }
      ply: 0,
      result: null,      // { winner: 1|2|0, reason }
      lastMove: null,    // { from, to, over, viaChain }
      name: { 1: 'খেলোয়াড় ১', 2: 'খেলোয়াড় ২' },
    }, meta || {});
  }

  function clone(g) {
    return {
      board: g.board.slice(),
      turn: g.turn,
      chain: g.chain ? {
        from: g.chain.from,
        pos: g.chain.pos,
        steps: g.chain.steps.map((s) => ({ to: s.to, over: s.over })),
        captures: g.chain.captures.slice(),
      } : null,
      ply: g.ply,
      result: g.result ? Object.assign({}, g.result) : null,
      lastMove: g.lastMove ? Object.assign({}, g.lastMove) : null,
      name: g.name,
    };
  }

  /**
   * এক ধাপ চাল। from → to।
   *  - চেইন চললে from অবশ্যই chain.pos হতে হবে
   *  - ফেরত: { ok, game, jumped?, chainContinues?, message? }
   */
  function move(game, from, to) {
    if (game.result) return { ok: false, message: 'খেলা শেষ হয়ে গেছে' };
    const player = game.turn;
    const g = clone(game);

    // ---- চলমান চেইনের পরবর্তী লাফ ----
    if (g.chain) {
      if (from !== g.chain.pos) return { ok: false, message: 'চেইন চালিয়ে যেতে হবে একই গুটি দিয়ে' };
      const jump = JUMP_TABLE[from].find(
        (j) => j.to === to && g.board[j.over] === opponent(player) && g.board[j.to] === 0
      );
      if (!jump) return { ok: false, message: 'এই লাফটা বৈধ নয়' };
      g.board[to] = player; g.board[from] = 0; g.board[jump.over] = 0;
      g.chain.pos = to;
      g.chain.steps.push({ to, over: jump.over });
      g.chain.captures.push(jump.over);
      g.lastMove = { from, to, over: jump.over, viaChain: true };
      const more = capturesFrom(g.board, to, player).length > 0;
      if (!more) endTurn(g);
      return { ok: true, game: g, jumped: true, chainContinues: more };
    }

    // ---- নতুন চাল ----
    if (g.board[from] !== player) return { ok: false, message: 'এই গুটিটা আপনার নয়' };
    if (g.board[to] === undefined) return { ok: false, message: 'ঘরটা বোর্ডে নেই' };
    if (g.board[to] !== 0) return { ok: false, message: 'ঘরটা ফাঁকা নয়' };

    // লাফ আগে দেখতে হবে — ল্যান্ডিং ঘর এক ধাপ দূরে নয়, দুই ধাপ দূরে
    const jump = JUMP_TABLE[from].find((j) => j.to === to && g.board[j.over] === opponent(player));
    if (jump) {
      g.board[to] = player; g.board[from] = 0; g.board[jump.over] = 0;
      g.chain = { from, pos: to, steps: [{ to, over: jump.over }], captures: [jump.over] };
      g.lastMove = { from, to, over: jump.over, viaChain: false };
      const more = capturesFrom(g.board, to, player).length > 0;
      if (!more) endTurn(g);
      return { ok: true, game: g, jumped: true, chainContinues: more };
    }

    if (!NEIGHBOURS[from].includes(to)) return { ok: false, message: 'এই ঘরে চালা যায় না (লাইন নেই)' };
    g.board[to] = player; g.board[from] = 0;
    g.lastMove = { from, to, over: null, viaChain: false };
    endTurn(g);
    return { ok: true, game: g, jumped: false };
  }

  /** চলমান চেইন এখানেই থামানো (নিয়ম অনুযায়ী অনুমোদিত) */
  function stopChain(game) {
    if (!game.chain) return { ok: false, message: 'কোনো চেইন চলছে না' };
    const g = clone(game);
    g.chain = null;
    endTurn(g);
    return { ok: true, game: g };
  }

  function endTurn(g) {
    g.chain = null;
    g.ply += 1;
    if (countOf(g.board, opponent(g.turn)) === 0) {
      g.result = { winner: g.turn, reason: 'প্রতিপক্ষের সব গুটি কাটা পড়েছে' };
      return;
    }
    g.turn = opponent(g.turn);
    if (!hasMove(g.board, g.turn)) {
      g.result = { winner: g.turn === 1 ? 2 : 1, reason: 'প্রতিপক্ষের কোনো বৈধ চাল নেই' };
    }
  }

  /** কোনো গুটির সম্ভাব্য গন্তব্য (UI হাইলাইটের জন্য) */
  function movesFor(game, from) {
    const player = game.turn;
    if (game.result) return [];
    if (game.chain) return game.chain.pos === from
      ? capturesFrom(game.board, from, player).map((j) => ({ to: j.to, over: j.over }))
      : [];
    if (game.board[from] !== player) return [];
    const out = capturesFrom(game.board, from, player).map((j) => ({ to: j.to, over: j.over }));
    NEIGHBOURS[from].forEach((to) => { if (game.board[to] === 0) out.push({ to, over: null }); });
    return out;
  }

  /** গুটির সংখ্যা */
  function score(board) {
    return { 1: countOf(board, 1), 2: countOf(board, 2) };
  }

  const Board = {
    SIZE, POINTS, LINES, NEIGHBOURS, JUMP_TABLE, START, TERM, idx,
    opponent, startBoard, countOf, score,
    simpleMoves, capturesFrom, allCaptures, legalMoves, hasMove, movesFor,
    newGame, clone, move, stopChain,
  };

  if (typeof module !== 'undefined' && module.exports) module.exports = Board;
  global.GutiBoard = Board;
})(typeof window !== 'undefined' ? window : globalThis);
