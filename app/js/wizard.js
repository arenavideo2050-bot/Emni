/* wizard.js — "এক ক্লিকে ধাপে ধাপে পাসওয়ার্ড উদ্ধার"
 * কোনো হ্যাকিং নয়: নিজের রাউটার/নিজের ডিভাইস থেকে বৈধভাবে পাসওয়ার্ড বের করার ধাপগুলো
 * পরিস্থিতি অনুযায়ী সাজিয়ে দেয়, তারপর সরাসরি নোটবুকে সেভ করতে দেয়।
 */
(function () {
  'use strict';
  const APP = window.APP || (window.APP = {});

  const esc = (APP.esc = APP.esc || ((s) => String(s == null ? '' : s).replace(/[&<>"']/g, (c) => ({ '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]))));

  const BRANDS = [
    { n: 'TP-Link / Mercusys', ip: '192.168.1.1', alt: '192.168.0.1', u: 'admin', p: 'admin' },
    { n: 'D-Link', ip: '192.168.0.1', alt: '192.168.1.1', u: 'admin', p: 'admin' },
    { n: 'Tenda / Netis / TotoLink', ip: '192.168.0.1', alt: '192.168.1.1', u: 'admin', p: 'admin / স্টিকারে' },
    { n: 'Huawei ONU / ZTE ONT', ip: '192.168.100.1', alt: '192.168.1.1', u: 'admin', p: 'admin / স্টিকারে' },
    { n: 'Xiaomi Mi Router', ip: '192.168.31.1', alt: '', u: '—', p: 'Mi Wi-Fi অ্যাপে সেট' },
    { n: 'Asus / Netgear', ip: '192.168.1.1', alt: 'routerlogin.net', u: 'admin', p: 'admin / password' },
    { n: 'MikroTik', ip: '192.168.88.1', alt: '', u: 'admin', p: '(ফাঁকা)' },
    { n: 'জানি না', ip: '192.168.1.1', alt: '192.168.0.1', u: 'admin', p: 'admin' },
  ];

  /* ---------------- ধাপের সংজ্ঞা ---------------- */
  const STEPS = [
    {
      id: 'share',
      title: 'ফোনে সেভ করা পাসওয়ার্ড দেখে নিন',
      chip: 'সবচেয়ে সহজ',
      time: '১ মিনিট',
      when: (s) => s.phone !== 'no',
      why: 'ফোনটা আগে ওই ওয়াইফাইতে যুক্ত থাকলে পাসওয়ার্ডটা ফোনেই আছে — দেখানোর অপশন আছে, হ্যাক লাগে না।',
      body: () => `
        <ol class="mini">
          <li>Settings → <b>Wi-Fi / Internet</b></li>
          <li>নেটওয়ার্কের নামে ট্যাপ করুন (বা পাশের ⚙️ / ⓘ)</li>
          <li><b>Share</b> বা <b>QR code</b> চাপুন → ফোনের লক খুলুন</li>
          <li>QR-এর নিচে পাসওয়ার্ড লেখা থাকতে পারে; না থাকলে <b>স্ক্রিনশট</b> নিন</li>
        </ol>
        <div class="btn-row">
          <a class="btn sm subtle" href="./qr.html">স্ক্রিনশট থেকে পড়ুন</a>
          <a class="btn sm ghost" href="./android.html">বিস্তারিত গাইড</a>
        </div>`,
    },
    {
      id: 'savedqr',
      title: 'পুরোনো স্ক্রিনশট / QR খুঁজুন',
      chip: 'দ্রুত',
      time: '২ মিনিট',
      when: () => true,
      why: 'আগে কখনো বন্ধুকে QR দেখিয়েছেন বা স্ক্রিনশট নিয়েছেন — ফোনের গ্যালারিতে "QR" বা ওই সময়ের ছবি খুঁজুন।',
      body: () => `
        <p>গ্যালারিতে খুঁজুন, তারপর ছবিটা <a href="./qr.html">QR স্ক্যানারে</a> দিন — পাসওয়ার্ড আলাদা করে দেখাবে।</p>
        <div class="btn-row"><a class="btn sm subtle" href="./qr.html">ছবি থেকে পড়ুন</a></div>`,
    },
    {
      id: 'admin',
      title: 'রাউটারের অ্যাডমিন পেজে লগইন করুন',
      chip: 'সবচেয়ে নির্ভরযোগ্য',
      time: '৩ মিনিট',
      when: (s) => s.router !== 'no',
      why: 'মালিক হিসেবে লগইন করলে রাউটার নিজেই পাসওয়ার্ডটা দেখায় — এটাই আসল বৈধ পথ।',
      body: (s) => `
        ${s.admin === 'no' ? `<div class="note warn">অ্যাডমিন পাসওয়ার্ডও ভুলে গেছেন? নিচের ডিফল্ট দিয়ে চেষ্টা করুন — না মিললে শেষ ধাপে যান।</div>` : ''}
        <label class="field"><span class="lbl">রাউটারের ব্র্যান্ড</span>
          <select data-brand>${BRANDS.map((b, i) => `<option value="${i}">${esc(b.n)}</option>`).join('')}</select>
        </label>
        <div class="secret" style="margin-bottom:10px">
          <code data-gw>http://192.168.1.1</code>
          <button class="btn sm subtle" data-open>খুলুন</button>
        </div>
        <div class="muted" data-login style="margin-bottom:10px">লগইন: admin / admin</div>
        <ol class="mini">
          <li>ব্রাউজারে খুলল <b>লগইন</b> দিন (মোবাইল ডেটা বন্ধ রাখুন)</li>
          <li><b>Wireless / WLAN / Wi-Fi Settings</b> মেনুতে যান</li>
          <li>পাসওয়ার্ড ফিল্ডে চোখের আইকন চাপুন, বা <b>Ctrl+A</b> করে দেখুন</li>
          <li>না দেখালে ওই ঘরেই <b>নতুন পাসওয়ার্ড</b> বসিয়ে Save দিন (এতে পুরোনোটা হারাবে, কিন্তু আপনিই তো বদলাচ্ছেন)</li>
        </ol>
        <p class="muted">Chrome "Save password?" জিজ্ঞেস করলে সেভ দিন — পরে Settings → Password Manager-এ চোখের আইকনে দেখা যাবে।</p>
        <div class="btn-row"><a class="btn sm ghost" href="./router.html">ব্র্যান্ডভিত্তিক বিস্তারিত</a></div>`,
      mount(card) {
        const sel = card.querySelector('[data-brand]');
        const gw = card.querySelector('[data-gw]');
        const login = card.querySelector('[data-login]');
        const sync = () => {
          const b = BRANDS[Number(sel.value) || 0];
          gw.textContent = 'http://' + b.ip + (b.alt ? '   /   ' + b.alt : '');
          login.textContent = 'লগইন: ' + b.u + ' / ' + b.p;
          card.querySelector('[data-open]').dataset.ip = b.ip;
        };
        sel.addEventListener('change', sync);
        sync();
        card.querySelector('[data-open]').addEventListener('click', (e) => {
          window.open('http://' + e.currentTarget.dataset.ip, '_blank', 'noopener');
        });
      },
    },
    {
      id: 'sticker',
      title: 'স্টিকার বা ডিফল্ট পাসওয়ার্ড চেষ্টা করুন',
      chip: 'সম্ভাবনা আছে',
      time: '২ মিনিট',
      when: () => true,
      why: 'কেউ যদি কখনো পাসওয়ার্ড বদল না করে থাকে, রাউটার এখনো কারখানার পাসওয়ার্ডেই চলছে।',
      body: () => `
        <p>রাউটারের নিচে/পেছনে স্টিকার দেখুন — <b>WiFi Password / Key / WLAN Password</b> লেখা অংশটা। QR থাকলে সেটাই স্ক্যান করুন।</p>
        <div class="btn-row">
          <a class="btn sm subtle" href="./defaults.html">ডিফল্ট তালিকায় খুঁজুন</a>
          <a class="btn sm ghost" href="./qr.html">স্টিকারের QR স্ক্যান</a>
        </div>`,
    },
    {
      id: 'pc',
      title: 'পিসিতে কানেক্ট করে দেখুন',
      chip: 'ঐচ্ছিক',
      time: '২ মিনিট',
      when: () => true,
      why: 'বাসার ল্যাপটপ/ডেস্কটপ আগে ওই ওয়াইফাইতে যুক্ত থাকলে Windows এক ক্লিকে পাসওয়ার্ড দেখিয়ে দেয়।',
      body: () => `
        <div class="table-wrap"><table>
          <thead><tr><th>সিস্টেম</th><th>কীভাবে</th></tr></thead>
          <tbody>
            <tr><td>Windows 11</td><td class="mono">Settings → Network &amp; Internet → Wi-Fi → Manage known networks → নেটওয়ার্ক → View Wi-Fi security key</td></tr>
            <tr><td>Windows 10</td><td class="mono">run → ncpa.cpl → Wi-Fi → Wireless Properties → Security → Show characters</td></tr>
            <tr><td>macOS</td><td class="mono">System Settings → Wi-Fi → Advanced → পাসওয়ার্ডে ডাবল ক্লিক (Touch ID)</td></tr>
          </tbody>
        </table></div>`,
    },
    {
      id: 'isp',
      title: 'ইন্টারনেট প্রোভাইডারকে বলুন',
      chip: 'ঐচ্ছিক',
      time: 'একটা কল',
      when: () => true,
      why: 'প্রোভাইডার-দেওয়া ONU/রাউটারে ওরা রিমোটে পাসওয়ার্ড রিসেট বা জানিয়ে দিতে পারে — অনেকে জানে না।',
      body: () => `<p>গ্রাহক নম্বরে ফোন করে বলুন: "নিজের রাউটারের Wi-Fi পাসওয়ার্ড জানতে চাই"। রিসেটের আগে PPPoE/লগইন তথ্যও ওদের কাছ থেকে লিখে নিন।</p>`,
    },
    {
      id: 'reset',
      title: 'শেষ উপায়: রাউটার রিসেট',
      chip: 'সতর্কতা',
      time: '১৫ মিনিট',
      when: () => true,
      why: 'উপরের কোনো উপায় না মিললে ফ্যাক্টরি রিসেট করলে স্টিকারের পাসওয়ার্ডে ফিরে যাবে — কিন্তু ISP সেটিংস আবার বসাতে হবে।',
      body: () => `<div class="note danger">রিসেট করলে ইন্টারনেট প্রোভাইডারের PPPoE/লগইন সেটিংস মুছে যাবে। আগে ISP-র তথ্য হাতে নিন, তারপর করুন।</div>
        <div class="btn-row"><a class="btn sm ghost" href="./reset.html">রিসেট গাইড</a></div>`,
    },
  ];

  function state() {
    return {
      phone: APP.qs('phone') || 'unknown',
      router: APP.qs('router') || 'unknown',
      admin: APP.qs('admin') || 'unknown',
      got: {},     // stepId -> 'done' | 'skip'
    };
  }

  /* ---------------- রেন্ডার ---------------- */
  function mount(root, st, opts) {
    const o = opts || {};
    const scope = o.scope || root;
    const list = root.querySelector('[data-steps]');
    const bar = root.querySelector('[data-bar]');
    const progress = root.querySelector('[data-progress]');
    const savePanel = scope.querySelector('[data-savepanel]');
    if (!list || !savePanel) return false;

    const active = STEPS.filter((s) => s.when(st));

    function render() {
      const doneCount = active.filter((s) => st.got[s.id] === 'done').length;
      const reached = active.filter((s) => st.got[s.id]).length;
      const pct = Math.round((reached / active.length) * 100);
      bar.style.width = pct + '%';
      progress.textContent = doneCount ? 'পেয়ে গেছেন — সেভ করে রাখুন' : reached + ' / ' + active.length + ' ধাপ দেখা হয়েছে';

      list.innerHTML = active.map((s, i) => {
        const g = st.got[s.id];
        const stateCls = g === 'done' ? 'done' : g === 'skip' ? 'skip' : i === 0 ? 'current' : '';
        return `<section class="card wiz-step ${stateCls}" data-step="${s.id}">
          <div class="wiz-head">
            <span class="wiz-num">${g === 'done' ? '✓' : i + 1}</span>
            <div style="flex:1;min-width:0">
              <h2 style="margin:0 0 4px">${esc(s.title)}</h2>
              <div class="chips"><span class="chip">${esc(s.chip)}</span><span class="chip">⏱ ${esc(s.time)}</span></div>
            </div>
          </div>
          <details class="acc" ${i === 0 && !g ? 'open' : ''}>
            <summary>কীভাবে করব?</summary>
            <div class="acc-body">
              <p class="muted" style="margin-top:0">${esc(s.why)}</p>
              ${s.body(st)}
            </div>
          </details>
          <div class="btn-row" style="margin-top:10px">
            <button class="btn sm" data-act="done" data-id="${s.id}">✅ পেয়েছি</button>
            <button class="btn sm ghost" data-act="skip" data-id="${s.id}">পারিনি, পরের ধাপ</button>
          </div>
        </section>`;
      }).join('');

      active.forEach((s, i) => {
        const card = list.querySelector(`[data-step="${s.id}"]`);
        if (card && s.mount) s.mount(card, st);
      });
    }

    list.addEventListener('click', (e) => {
      const btn = e.target.closest('[data-act]');
      if (!btn) return;
      const id = btn.dataset.id;
      if (btn.dataset.act === 'skip') {
        st.got[id] = 'skip';
        render();
        const next = list.querySelector('.wiz-step:not(.done):not(.skip)');
        if (next) next.scrollIntoView({ behavior: 'smooth', block: 'center' });
        else openSave();
      } else {
        openSave(id);
      }
    });

    function openSave(id) {
      savePanel.hidden = false;
      savePanel.dataset.step = id || '';
      savePanel.scrollIntoView({ behavior: 'smooth', block: 'center' });
      const pwInput = savePanel.querySelector('[data-pw]');
      if (pwInput) { pwInput.focus({ preventScroll: true }); }
    }

    // সেভ প্যানেল
    const form = savePanel.querySelector('[data-form]');
    if (!form) return false;
    form.addEventListener('submit', (e) => {
      e.preventDefault();
      const ssid = form.querySelector('[data-ssid]').value.trim();
      const pw = form.querySelector('[data-pw]').value;
      if (!ssid) { APP.toast('ওয়াইফাইয়ের নাম দিন'); return; }
      if (!pw) { APP.toast('পাসওয়ার্ড দিন'); return; }
      APP.store.addKey({ ssid, password: pw, type: 'WPA', source: 'উদ্ধার উইজার্ড' });
      const step = savePanel.dataset.step;
      if (step) st.got[step] = 'done';
      render();
      showSuccess(ssid, pw);
    });

    function showSuccess(ssid, pw) {
      const box = savePanel.querySelector('[data-success]');
      form.hidden = true;
      box.hidden = false;
      box.innerHTML = `
        <div class="note ok"><b>দারুণ!</b> পাসওয়ার্ডটা নোটবুকে সেভ হয়েছে — ভবিষ্যতে আর ভুলবেন না।</div>
        <div class="secret" style="margin-bottom:10px"><code>${esc(pw)}</code>
          <button class="btn sm ghost" data-copy>কপি</button>
        </div>
        <div class="qr-box"><canvas data-qr></canvas><div class="qr-name">${esc(ssid)}</div></div>
        <div class="btn-row">
          <a class="btn subtle" href="./vault.html">নোটবুকে দেখুন</a>
          <button class="btn ghost" data-again>আরেকটা উদ্ধার</button>
        </div>
        <div class="note info" style="margin-top:12px">এখন রাউটারের পাসওয়ার্ড বদলে আরও শক্ত কিছু দিয়ে রাখুন — <a href="./strength.html">জেনারেটর</a>।</div>
      `;
      APP.renderQR(box.querySelector('[data-qr]'), APP.wifiToQR(ssid, pw, 'WPA'), 240);
      box.querySelector('[data-copy]').addEventListener('click', () => APP.copy(pw, 'কপি হয়েছে'));
      box.querySelector('[data-again]').addEventListener('click', () => {
        box.hidden = true;
        form.hidden = false;
        form.reset();
        savePanel.scrollIntoView({ behavior: 'smooth', block: 'center' });
      });
      box.scrollIntoView({ behavior: 'smooth', block: 'center' });
    }

    savePanel.querySelector('[data-close]').addEventListener('click', () => { savePanel.hidden = true; });

    render();
    return true;
  }

  APP.mountWizard = mount;
  APP.wizardState = state;
  APP.WIZARD_BRANDS = BRANDS;
})();
