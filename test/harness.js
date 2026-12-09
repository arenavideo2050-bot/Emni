const { JSDOM } = require('jsdom');
const fs = require('fs');
const path = require('path');

const APP_DIR = require('path').join(__dirname, '..', 'app');

async function load(page, opts = {}) {
  const html = fs.readFileSync(path.join(APP_DIR, page), 'utf8');
  const dom = new JSDOM(html, {
    url: 'http://localhost:4173/' + page,
    runScripts: 'outside-only',
    pretendToBeVisual: true,
  });
  const w = dom.window;
  const errs = [];
  w.Element.prototype.scrollIntoView = function(){};
  w.HTMLElement.prototype.scrollIntoView = function(){};
  w.HTMLElement.prototype.scrollTo = function(){};
  w.scrollTo = function(){};
  w.confirm = () => true;
  w.prompt = () => 'টি-নেটওয়ার্ক';
  w.addEventListener('error', (e) => errs.push('err: ' + (e.error && e.error.stack || e.message)));
  w.onerror = (m) => errs.push('onerror: ' + m);
  // collect scripts in document order
  const scripts = [...w.document.querySelectorAll('script')];
  for (const s of scripts) {
    let code = s.textContent;
    if (s.src) {
      const rel = s.src.replace(/^.*\/app\//, '').replace(/^\.\//, '');
      const p = path.join(APP_DIR, decodeURIComponent(new URL(s.src).pathname));
      code = fs.readFileSync(p, 'utf8');
    }
    try { w.eval(code); } catch (e) { errs.push('script: ' + (e.stack || e.message).split('\n').slice(0,4).join(' | ')); }
  }
  await new Promise((r) => setTimeout(r, 50));
  return { dom, w, d: w.document, errs };
}

const results = [];
function check(name, cond, extra) {
  results.push({ name, ok: !!cond, extra });
}

(async () => {
  /* ---------- common helpers ---------- */
  {
    const { w, errs } = await load('index.html');
    check('index: no script errors', errs.length === 0, errs.join(' ; '));
    const APP = w.APP;
    const parsed = APP.parseWifiQR('WIFI:T:WPA;S:My Cafe;P:p@ss\\;word;H:false;;');
    check('parseWifiQR ssid', parsed && parsed.ssid === 'My Cafe', JSON.stringify(parsed));
    check('parseWifiQR pw with escapes', parsed && parsed.password === 'p@ss;word', parsed && parsed.password);
    check('parseWifiQR hidden', APP.parseWifiQR('WIFI:S:X;H:true;;').hidden === true);
    check('parseWifiQR unescaped semicolon', APP.parseWifiQR('WIFI:T:WPA;S:X;P:a;b;;').password === 'a');
    const q = APP.wifiToQR('A;B', 'x"y', 'WPA');
    check('wifiToQR escapes', q === 'WIFI:T:WPA;S:A\\;B;P:x\\"y;H:false;;', q);
    const rt = APP.parseWifiQR(APP.wifiToQR('নেটওয়ার্ক;১', 'পাসওয়ার্ড\\"x', 'WPA'));
    check('roundtrip bn', rt.ssid === 'নেটওয়ার্ক;১' && rt.password === 'পাসওয়ার্ড\\"x', JSON.stringify(rt));
    check('non-wifi returns null', APP.parseWifiQR('https://example.com') === null);
    check('wifiToQR nopass', APP.wifiToQR('Free', '', 'nopass') === 'WIFI:T:nopass;S:Free;H:false;;', APP.wifiToQR('Free','','nopass'));

    const weak = APP.analyzePassword('12345678');
    const strong = APP.analyzePassword('Cha-ghol#Brishti7Kite');
    check('weak score 0', weak.score === 0, JSON.stringify(weak));
    check('strong score >= 3', strong.score >= 3, JSON.stringify(strong));
    check('strong bits > weak bits', strong.bits > weak.bits, strong.bits + ' vs ' + weak.bits);
    check('humanTime years', APP.humanTime(31557600 * 5).includes('বছর'), APP.humanTime(31557600*5));
    check('extractPasswordish', APP.extractPasswordish('admin password=SuperSecret99') === 'SuperSecret99', APP.extractPasswordish('admin password=SuperSecret99'));
    check('routerLoginHint has 192.168.1.1', APP.routerLoginHint().some((h) => h.ip === '192.168.1.1'));

    // store round-trip
    APP.store.addKey({ ssid: 'X', password: 'Y', type: 'WPA' });
    check('store addKey', APP.store.keys().length === 1 && APP.store.keys()[0].ssid === 'X');
    APP.store.updateKey(APP.store.keys()[0].id, { password: 'Z' });
    check('store updateKey', APP.store.keys()[0].password === 'Z');
    APP.store.removeKey(APP.store.keys()[0].id);
    check('store removeKey', APP.store.keys().length === 0);
    check('index rows rendered', w.document.querySelectorAll('a.row').length >= 6);
    check('net pill filled', w.document.querySelector('[data-net-pill]').textContent.length > 2);
    w.close();
  }

  /* ---------- QR: render then decode with jsQR ---------- */
  {
    const { w, errs } = await load('qr.html');
    check('qr: no script errors', errs.length === 0, errs.join(' ; '));
    const jsQR = require('jsqr');
    // build raster manually from QR matrix produced by qrcode-generator inside page
    const qr = w.eval(`(function(){ qrcode.stringToBytes=qrcode.stringToBytesFuncs['UTF-8']; const q=qrcode(0,'M'); q.addData('WIFI:T:WPA;S:টেস্ট ওয়াইফাই;P:abc12345;;'); q.make(); return {n:q.getModuleCount(), dark:(function(){const a=[];for(let r=0;r<q.getModuleCount();r++){const row=[];for(let c=0;c<q.getModuleCount();c++)row.push(q.isDark(r,c)?1:0);a.push(row)}return a})()} })()`);
    const scale = 6, quiet = 4;
    const W = (qr.n + quiet * 2) * scale;
    const buf = new Uint8ClampedArray(W * W * 4).fill(255);
    for (let r = 0; r < qr.n; r++) for (let c = 0; c < qr.n; c++) {
      if (!qr.dark[r][c]) continue;
      for (let y = 0; y < scale; y++) for (let x = 0; x < scale; x++) {
        const px = ((r + quiet) * scale + y) * W + ((c + quiet) * scale + x);
        buf[px * 4] = buf[px * 4 + 1] = buf[px * 4 + 2] = 0;
      }
    }
    const dec = jsQR(buf, W, W);
    check('jsQR decodes our QR', dec && dec.data.includes('WIFI:T:WPA'), dec && dec.data);
    const back = w.APP.parseWifiQR(dec.data);
    check('decoded ssid bengali', back && back.ssid === 'টেস্ট ওয়াইফাই', back && back.ssid);
    check('decoded pw', back && back.password === 'abc12345', back && back.password);

    // manual paste flow
    const d = w.document;
    d.getElementById('manualBtn').click();
    d.getElementById('manualText').value = 'WIFI:T:WPA;S:Home_5G;P:secret123;;';
    d.getElementById('manualGo').click();
    check('manual parse shows password', d.getElementById('pw') && d.getElementById('pw').textContent === 'secret123', d.getElementById('resBody').textContent.slice(0,120));
    const saveBtn = d.getElementById('savePw');
    saveBtn.click();
    check('save from scan -> vault', w.APP.store.keys().length === 1 && w.APP.store.keys()[0].password === 'secret123');
    // non-wifi QR
    d.getElementById('manualText').value = 'https://example.com/x';
    d.getElementById('manualGo').click();
    check('non-wifi handled', d.getElementById('resTitle').textContent.includes('ওয়াইফাই কোড নয়'), d.getElementById('resTitle').textContent);
    w.close();
  }

  /* ---------- vault ---------- */
  {
    const { w, errs } = await load('vault.html');
    check('vault: no script errors', errs.length === 0, errs.join(' ; '));
    const d = w.document;
    d.getElementById('ssid').value = 'বাসা';
    d.getElementById('pw').value = 'Tester#1234';
    d.getElementById('saveBtn').click();
    check('vault save renders card', d.querySelectorAll('.wifi-card').length === 1, d.getElementById('list').textContent.slice(0,100));
    check('vault password blurred initially', d.querySelector('.secret').classList.contains('blurred'));
    d.querySelector('[data-act="reveal"]').click();
    check('vault reveal works', !d.querySelector('.secret').classList.contains('blurred'));
    d.querySelector('[data-act="edit"]').click();
    check('vault edit fills form', d.getElementById('ssid').value === 'বাসা', d.getElementById('ssid').value);
    d.getElementById('ssid').value = 'বাসা-2';
    d.getElementById('saveBtn').click();
    check('vault update saved', w.APP.store.keys()[0].ssid === 'বাসা-2');
    // generator
    d.getElementById('genBtn').click();
    check('vault generator fills 20 chars', d.getElementById('pw').value.length === 20, d.getElementById('pw').value);
    // qr slot
    d.querySelector('[data-act="qr"]').click();
    check('vault QR canvas rendered', d.querySelector('.qr-slot canvas') && d.querySelector('.qr-slot canvas').width > 50);
    w.close();
  }

  /* ---------- strength ---------- */
  {
    const { w, errs } = await load('strength.html');
    check('strength: no script errors', errs.length === 0, errs.join(' ; '));
    const d = w.document;
    d.getElementById('pw').value = 'abc123';
    d.getElementById('pw').dispatchEvent(new w.Event('input'));
    check('strength meter updates', d.getElementById('bar').style.width !== '0' && d.getElementById('lbl').textContent !== '—', d.getElementById('lbl').textContent);
    check('strength shows time', d.getElementById('kTime').textContent !== '—', d.getElementById('kTime').textContent);
    d.getElementById('gen').click();
    const out = d.getElementById('out').textContent;
    check('generator length 16', out.length === 16, out);
    check('generator has symbol/digit/upper', /[A-Z]/.test(out) && /[0-9]/.test(out) && /[^A-Za-z0-9]/.test(out), out);
    d.getElementById('len').value = '32';
    d.getElementById('len').dispatchEvent(new w.Event('input'));
    d.getElementById('gen').click();
    check('generator respects length 32', d.getElementById('out').textContent.length === 32);
    w.close();
  }

  /* ---------- defaults ---------- */
  {
    const { w, errs } = await load('defaults.html');
    check('defaults: no script errors', errs.length === 0, errs.join(' ; '));
    const d = w.document;
    check('defaults rows rendered', d.querySelectorAll('#rows tr').length > 10);
    d.getElementById('q').value = 'zte';
    d.getElementById('q').dispatchEvent(new w.Event('input'));
    const rows = [...d.querySelectorAll('#rows tr')];
    check('defaults filter works', rows.length === 1 && rows[0].textContent.includes('ZTE'), rows.map(r=>r.textContent.slice(0,30)).join('|'));
    d.querySelector('[data-b]').click();
    check('defaults chip filters', d.getElementById('q').value.length > 0);
    w.close();
  }

  /* ---------- start / reset / diagnose / router ---------- */
  {
    const { w, errs } = await load('start.html');
    check('start: no script errors', errs.length === 0, errs.join(' ; '));
    const d = w.document;
    d.getElementById('a1').value = 'none';
    d.getElementById('a2').value = 'no';
    d.getElementById('a3').value = 'no';
    d.getElementById('go').click();
    const txt = d.getElementById('result').textContent;
    check('start result shows reset path', txt.includes('রিসেট') && txt.includes('ISP'), txt.slice(0,120));
    w.close();
  }
  {
    const { w, errs } = await load('reset.html');
    check('reset: no script errors', errs.length === 0, errs.join(' ; '));
    const d = w.document;
    check('reset button disabled initially', d.getElementById('go').disabled);
    ['c1','c2','c3'].forEach((id) => { const c = d.getElementById(id); c.checked = true; c.dispatchEvent(new w.Event('change')); });
    check('reset button enabled after checks', !d.getElementById('go').disabled);
    d.getElementById('go').click();
    check('reset steps shown', !d.getElementById('steps').classList.contains('hidden'));
    w.close();
  }
  {
    const { w, errs } = await load('diagnose.html');
    check('diagnose: no script errors', errs.length === 0, errs.join(' ; '));
    const d = w.document;
    ['q1','q2','q3','q4','q5'].forEach((id) => { d.getElementById(id).value = d.getElementById(id).options[0].value; });
    d.getElementById('run').click();
    check('diagnose good score', d.getElementById('out').textContent.includes('100'), d.getElementById('out').textContent.slice(0,80));
    ['q1','q2','q3','q4','q5'].forEach((id) => { const el = d.getElementById(id); el.value = el.options[el.options.length-1].value; });
    d.getElementById('run').click();
    check('diagnose bad score + fixes', d.getElementById('out').textContent.includes('ঝুঁকিপূর্ণ') || d.getElementById('out').textContent.includes('ঝুঁকিপূর্ণ'), d.getElementById('out').textContent.slice(0,120));
    w.close();
  }
  {
    const { w, errs } = await load('router.html');
    check('router: no script errors', errs.length === 0, errs.join(' ; '));
    const d = w.document;
    check('router table rows', d.querySelectorAll('#loginTable tr').length >= 15);
    check('router gw rows', d.querySelectorAll('#gwRows a.row').length >= 5);
    d.getElementById('brand').value = '8';
    d.getElementById('brand').dispatchEvent(new w.Event('change'));
    check('router brand select sets gw', d.getElementById('gw').value === '192.168.31.1', d.getElementById('gw').value);
    w.close();
  }
  {
    const { w, errs } = await load('android.html');
    check('android: no script errors', errs.length === 0, errs.join(' ; '));
    w.close();
  }
  {
    const { w, errs } = await load('install.html');
    check('install: no script errors', errs.length === 0, errs.join(' ; '));
    w.close();
  }


  /* ---------- wizard ---------- */
  {
    const { w, d, errs } = await load('wizard.html');
    check('wizard: no script errors', errs.length === 0, errs.join(' ; '));
    // পরিস্থিতি: ফোনে যুক্ত + admin মনে নেই + রাউটার হাতে
    d.querySelector('[data-q="phone"]').value = 'yes';
    d.querySelector('[data-q="router"]').value = 'yes';
    d.querySelector('[data-q="admin"]').value = 'no';
    d.querySelector('[data-run]').click();
    await new Promise((r) => setTimeout(r, 30));
    const steps = [...d.querySelectorAll('.wiz-step')];
    check('wizard renders steps', steps.length >= 5, 'steps=' + steps.length);
    check('wizard first step is share', steps[0].dataset.step === 'share', steps[0].dataset.step);
    check('wizard shows admin reset warning', d.querySelector('[data-warn-admin]') !== null || d.body.textContent.includes('অ্যাডমিন পাসওয়ার্ডও ভুলে গেছেন'));
    // ব্র্যান্ড সিলেক্ট → gw বদলায়
    const adminCard = d.querySelector('[data-step="admin"]');
    const sel = adminCard.querySelector('[data-brand]');
    sel.value = '4';
    sel.dispatchEvent(new w.Event('change'));
    check('wizard brand updates gateway', adminCard.querySelector('[data-gw]').textContent.includes('192.168.31.1'), adminCard.querySelector('[data-gw]').textContent);
    // "পেয়েছি" → save panel খোলে → সেভ
    adminCard.querySelector('[data-act="done"]').click();
    const panel = d.querySelector('[data-savepanel]');
    check('wizard save panel visible', !panel.hidden);
    panel.querySelector('[data-ssid]').value = 'বাসা_5G';
    panel.querySelector('[data-pw]').value = 'Recovered#2024';
    panel.querySelector('[data-form]').dispatchEvent(new w.Event('submit', { cancelable: true, bubbles: true }));
    await new Promise((r) => setTimeout(r, 30));
    const keys = w.APP.store.keys();
    check('wizard saves to vault', keys.length === 1 && keys[0].password === 'Recovered#2024', JSON.stringify(keys));
    check('wizard success card with QR', panel.querySelector('[data-qr]') && panel.querySelector('[data-qr]').width > 40);
    check('wizard step marked done', d.querySelector('[data-step="admin"]').classList.contains('done'));
    // "পারিনি" → skip ক্লাস
    d.querySelector('[data-step="sticker"] [data-act="skip"]').click();
    check('wizard skip marks step', d.querySelector('[data-step="sticker"]').classList.contains('skip'));
    // পরিস্থিতি বদলালে ধাপ বদলায়: phone=no হলে share বাদ
    const w2 = await load('wizard.html');
    w2.d.querySelector('[data-q="phone"]').value = 'no';
    w2.d.querySelector('[data-run]').click();
    await new Promise((r) => setTimeout(r, 20));
    const ids = [...w2.d.querySelectorAll('.wiz-step')].map((s) => s.dataset.step);
    check('wizard drops share step when phone=no', !ids.includes('share') && ids.includes('admin'), ids.join(','));
    w2.w.close();
    w.close();
  }
  {
    const { w, errs } = await load('index.html');
    check('index: no script errors (wizard wired)', errs.length === 0, errs.join(' ; '));
    check('index: wizard CTA present', !!w.document.querySelector('a.row[href="./wizard.html"]'));
    w.close();
  }

  const fails = results.filter((r) => !r.ok);
  console.log(results.length + ' checks, ' + fails.length + ' failed');
  fails.forEach((f) => console.log('FAIL:', f.name, '=>', f.extra));
  if (!fails.length) console.log('ALL PASS');
})();
