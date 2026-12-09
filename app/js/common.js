/* common.js — শেয়ার্ড হেল্পার। কোনো ডেটা বাইরে পাঠানো হয় না, সব localStorage-এ থাকে। */
(function () {
  'use strict';

  const APP = (window.APP = window.APP || {});
  const LS = {
    keys: 'nibbl.keys.v1',       // সেভ করা ওয়াইফাই পাসওয়ার্ড
    pref: 'nibbl.pref.v1',       // ইউজার প্রেফারেন্স
    seen: 'nibbl.seen.v1',       // কোন গাইড পড়া হয়েছে
  };

  /* ---------------- storage ---------------- */
  function read(key, fallback) {
    try {
      const raw = localStorage.getItem(key);
      return raw ? JSON.parse(raw) : fallback;
    } catch (e) {
      return fallback;
    }
  }
  function write(key, value) {
    try {
      localStorage.setItem(key, JSON.stringify(value));
      return true;
    } catch (e) {
      return false;
    }
  }

  APP.store = {
    keys: () => read(LS.keys, []),
    saveKeys(list) {
      const ok = write(LS.keys, list);
      document.dispatchEvent(new CustomEvent('nibbl:keys'));
      return ok;
    },
    addKey(entry) {
      const list = read(LS.keys, []);
      const item = Object.assign({ id: crypto.randomUUID ? crypto.randomUUID() : String(Date.now() + Math.random()), createdAt: Date.now() }, entry);
      list.unshift(item);
      write(LS.keys, list);
      document.dispatchEvent(new CustomEvent('nibbl:keys'));
      return item;
    },
    updateKey(id, patch) {
      const list = read(LS.keys, []).map((k) => (k.id === id ? Object.assign({}, k, patch) : k));
      write(LS.keys, list);
      document.dispatchEvent(new CustomEvent('nibbl:keys'));
    },
    removeKey(id) {
      write(LS.keys, read(LS.keys, []).filter((k) => k.id !== id));
      document.dispatchEvent(new CustomEvent('nibbl:keys'));
    },
    clearKeys() {
      write(LS.keys, []);
      document.dispatchEvent(new CustomEvent('nibbl:keys'));
    },
    pref: () => read(LS.pref, { reveal: false }),
    setPref(patch) {
      write(LS.pref, Object.assign(read(LS.pref, { reveal: false }), patch));
    },
    seen: () => read(LS.seen, {}),
    markSeen(id) {
      const s = read(LS.seen, {});
      s[id] = Date.now();
      write(LS.seen, s);
    },
  };

  /* ---------------- text helpers ---------------- */
  APP.esc = function esc(s) {
    return String(s == null ? '' : s).replace(/[&<>"']/g, (c) => (
      { '&': '&amp;', '<': '&lt;', '>': '&gt;', '"': '&quot;', "'": '&#39;' }[c]
    ));
  };

  APP.toast = function toast(msg) {
    let el = document.getElementById('toast');
    if (!el) {
      el = document.createElement('div');
      el.id = 'toast';
      el.setAttribute('role', 'status');
      el.setAttribute('aria-live', 'polite');
      document.body.appendChild(el);
    }
    el.textContent = msg;
    el.classList.add('show');
    clearTimeout(el._t);
    el._t = setTimeout(() => el.classList.remove('show'), 2400);
  };

  APP.copy = async function copy(text, okMsg) {
    try {
      if (navigator.clipboard && window.isSecureContext) {
        await navigator.clipboard.writeText(text);
      } else {
        const ta = document.createElement('textarea');
        ta.value = text;
        ta.style.position = 'fixed';
        ta.style.opacity = '0';
        document.body.appendChild(ta);
        ta.select();
        document.execCommand('copy');
        ta.remove();
      }
      APP.toast(okMsg || 'কপি হয়েছে');
      return true;
    } catch (e) {
      APP.toast('কপি করা যায়নি — লেখাটা চেপে ধরে ম্যানুয়ালি কপি করুন');
      return false;
    }
  };

  /* ---------------- wifi QR format ---------------- */
  // WIFI:S:<SSID>;T:<WPA|WEP|nopass>;P:<password>;H:<true|false>;;
  const escWifi = (v) => String(v).replace(/([\\;,:"])/g, '\\$1');
  const unescWifi = (v) => String(v).replace(/\\([\\;,:"])/g, '$1');

  APP.parseWifiQR = function parseWifiQR(text) {
    if (!text || !/^WIFI:/i.test(text.trim())) return null;
    const body = text.trim().slice(5);
    const out = { ssid: '', type: 'WPA', password: '', hidden: false, raw: text };
    // split on unescaped semicolons
    const parts = [];
    let buf = '';
    for (let i = 0; i < body.length; i++) {
      const ch = body[i];
      if (ch === '\\' && i + 1 < body.length) { buf += ch + body[++i]; continue; }
      if (ch === ';') { parts.push(buf); buf = ''; continue; }
      buf += ch;
    }
    if (buf) parts.push(buf);
    for (const p of parts) {
      const idx = p.indexOf(':');
      if (idx < 0) continue;
      const k = p.slice(0, idx).toUpperCase();
      const v = unescWifi(p.slice(idx + 1));
      if (k === 'S') out.ssid = v;
      else if (k === 'T') out.type = v || 'WPA';
      else if (k === 'P') out.password = v;
      else if (k === 'H') out.hidden = /^true$/i.test(v);
    }
    return out;
  };

  APP.wifiToQR = function wifiToQR(ssid, password, type) {
    const t = type || (password ? 'WPA' : 'nopass');
    let s = 'WIFI:T:' + t + ';S:' + escWifi(ssid) + ';';
    if (t !== 'nopass') s += 'P:' + escWifi(password) + ';';
    s += 'H:false;;';
    return s;
  };

  // রাউটার অ্যাডমিন QR: কখনো কখনো ফ্যাক্টরি QR-এ লগইন পাসওয়ার্ড থাকে (নির্মাতার নিজস্ব ফরম্যাট)
  APP.extractPasswordish = function extractPasswordish(text) {
    const m = String(text).match(/(?:pass(?:word)?|pwd|wifi[-_ ]?pass(?:word)?)\s*[:=]\s*([^\s;&,"']{4,64})/i);
    return m ? m[1] : null;
  };

  /* ---------------- password analysis (nিজের পাসওয়ার্ড স্ট্রেংথ) ---------------- */
  APP.analyzePassword = function analyzePassword(pw) {
    const p = String(pw || '');
    const len = [...p].length;
    let pool = 0;
    if (/[a-z]/.test(p)) pool += 26;
    if (/[A-Z]/.test(p)) pool += 26;
    if (/[0-9]/.test(p)) pool += 10;
    if (/[^A-Za-z0-9]/.test(p)) pool += 33;
    const common = /^(password|123456|12345678|qwerty|admin|wifi|welcome|iloveyou|111111|abc123|000000|passw0rd|123456789)/i;
    const seq = /(.)\1{3,}/.test(p) || /012345|123456|654321|abcdef|qwerty|asdf/i.test(p);
    let bits = len > 0 ? len * Math.log2(Math.max(pool, 2)) : 0;
    if (common.test(p)) bits = Math.min(bits, 22);
    if (seq) bits -= 12;
    if (/(bismillah|allah|islam|bangla|dhaka|chattogram|love|shona|mama|baba|amma|017|018|019|01[3-9]\d)/i.test(p)) bits -= 14;
    bits = Math.max(4, Math.round(bits));

    // WPA2 অফলাইন অ্যাটাকের বাস্তব অনুমান (একটি সাধারণ GPU সেটআপে ~২ লক্ষ/সেকেন্ড)
    const guessesPerSec = 200000;
    const attempts = Math.pow(2, bits - 1);
    const seconds = attempts / guessesPerSec;

    let score = 0;
    if (bits >= 100) score = 4;
    else if (bits >= 76) score = 3;
    else if (bits >= 55) score = 2;
    else if (bits >= 36) score = 1;
    else score = 0;

    return { length: len, pool, bits, score, seconds, labels: ['খুব দুর্বল', 'দুর্বল', 'মাঝারি', 'শক্তিশালী', 'অসাধারণ'] };
  };

  APP.humanTime = function humanTime(seconds) {
    if (!isFinite(seconds)) return 'অনেক সময়';
    if (seconds < 1) return 'এক সেকেন্ডেরও কম';
    const units = [
      ['বছর', 31557600], ['মাস', 2629800], ['দিন', 86400],
      ['ঘণ্টা', 3600], ['মিনিট', 60], ['সেকেন্ড', 1],
    ];
    for (const [name, sec] of units) {
      if (seconds >= sec) {
        const n = seconds / sec;
        const v = n >= 100 ? Math.round(n).toLocaleString('en-US') : n.toFixed(n < 10 ? 1 : 0);
        return `${v} ${name}`;
      }
    }
    return 'তাৎক্ষণিক';
  };

  /* ---------------- QR rendering ---------------- */
  APP.renderQR = function renderQR(canvas, text, size) {
    if (!window.qrcode) return false;
    try {
      qrcode.stringToBytes = qrcode.stringToBytesFuncs['UTF-8'];
      const qr = qrcode(0, 'M');
      qr.addData(text);
      qr.make();
      const count = qr.getModuleCount();
      const px = Math.max(2, Math.floor((size || 260) / count));
      const total = count * px;
      canvas.width = total;
      canvas.height = total;
      const ctx = canvas.getContext('2d');
      ctx.fillStyle = '#fff';
      ctx.fillRect(0, 0, total, total);
      ctx.fillStyle = '#000';
      for (let r = 0; r < count; r++) {
        for (let c = 0; c < count; c++) {
          if (qr.isDark(r, c)) ctx.fillRect(c * px, r * px, px, px);
        }
      }
      return true;
    } catch (e) {
      return false;
    }
  };

  /* ---------------- network info (best effort) ---------------- */
  APP.networkInfo = function networkInfo() {
    const c = navigator.connection || navigator.mozConnection || navigator.webkitConnection;
    return {
      online: navigator.onLine,
      type: c ? c.effectiveType || c.type || '' : '',
      saveData: c ? !!c.saveData : false,
      secure: window.isSecureContext,
      qrSupported: typeof window.BarcodeDetector !== 'undefined',
      ua: navigator.userAgent,
    };
  };

  /* ---------------- install prompt ---------------- */
  APP.install = (function () {
    let deferred = null;
    const listeners = [];
    window.addEventListener('beforeinstallprompt', (e) => {
      e.preventDefault();
      deferred = e;
      listeners.forEach((fn) => fn(true));
    });
    window.addEventListener('appinstalled', () => {
      deferred = null;
      listeners.forEach((fn) => fn(false));
      APP.toast('অ্যাপ ইনস্টল হয়েছে');
    });
    return {
      available: () => !!deferred,
      onchange(fn) { listeners.push(fn); fn(!!deferred); },
      async prompt() {
        if (!deferred) return false;
        deferred.prompt();
        const { outcome } = await deferred.userChoice;
        deferred = null;
        listeners.forEach((fn) => fn(false));
        return outcome === 'accepted';
      },
      standalone: () => {
        try {
          if (window.matchMedia && window.matchMedia('(display-mode: standalone)').matches) return true;
        } catch (e) { /* পুরোনো WebView */ }
        return window.navigator.standalone === true;
      },
    };
  })();

  /* ---------------- page boot ---------------- */
  APP.boot = function boot(opts) {
    const o = opts || {};
    // একটিভ নেভ/টাইটেল
    document.querySelectorAll('[data-net-pill]').forEach((el) => {
      const info = APP.networkInfo();
      el.textContent = info.online ? (info.type ? 'অনলাইন · ' + info.type.toUpperCase() : 'অনলাইন') : 'অফলাইন';
    });

    // ইনস্টল বার
    const bar = document.getElementById('installBar');
    if (bar && !APP.install.standalone()) {
      const isIOS = /iphone|ipad|ipod/i.test(navigator.userAgent);
      APP.install.onchange((can) => {
        if (can || isIOS) bar.classList.add('show');
      });
      const btn = bar.querySelector('[data-install]');
      if (btn) {
        btn.addEventListener('click', async () => {
          if (APP.install.available()) {
            await APP.install.prompt();
          } else {
            APP.toast('Safari-তে শেয়ার বাটন → "Add to Home Screen" চাপুন');
          }
        });
      }
      const close = bar.querySelector('[data-dismiss]');
      if (close) close.addEventListener('click', () => bar.classList.remove('show'));
    }

    // সার্ভিস ওয়ার্কার
    if ('serviceWorker' in navigator && window.isSecureContext && o.sw !== false) {
      window.addEventListener('load', () => {
        navigator.serviceWorker.register('./sw.js').catch(() => {});
      });
    }

    // সেভ করা কী-র সংখ্যা
    const badge = document.querySelector('[data-key-count]');
    if (badge) {
      const upd = () => {
        const n = APP.store.keys().length;
        badge.textContent = n ? String(n) : '';
        badge.classList.toggle('hidden', !n);
      };
      upd();
      document.addEventListener('nibbl:keys', upd);
    }
  };

  APP.qs = (k) => new URLSearchParams(location.search).get(k);

  APP.routerLoginHint = function routerLoginHint() {
    return [
      { ip: '192.168.0.1', who: 'TP-Link, D-Link, Tenda, Netis, Mercusys (বেশিরভাগ)' },
      { ip: '192.168.1.1', who: 'TP-Link, Netgear, Asus, Huawei, ZTE' },
      { ip: '192.168.10.1', who: 'Tenda, কিছু ONU' },
      { ip: '192.168.100.1', who: 'কিছু কেবল মডেম/ONT' },
      { ip: '10.0.0.1', who: 'কিছু ONU, Xiaomi' },
      { ip: '192.168.1.254', who: 'কিছু ব্রডব্যান্ড রাউটার' },
      { ip: '172.16.0.1', who: 'কিছু ONU' },
    ];
  };
})();
