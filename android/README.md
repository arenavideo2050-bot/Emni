# নিবল — Android APK বানানোর গাইড

অ্যাপটা ইচ্ছাকৃতভাবে **PWA** (Progressive Web App) — ফোনে "Install" করলেই নেটিভ অ্যাপের মতো চলে, আলাদা APK ফাইলের দরকার হয় না।

তবু আপনি যদি Play Store-এ দিতে চান বা সত্যিকারের `.apk`/`.aab` চান, নিচের ধাপগুলোতে **TWA (Trusted Web Activity)** বানানো যায় — Bubblewrap বা PWABuilder দিয়ে।

> ⚠️ এই স্যান্ডবক্সে Android SDK/Gradle নেই, তাই এখানে APK বিল্ড করে দেওয়া সম্ভব নয়। নিচের কনফিগ আর কমান্ড হুবহু ব্যবহার করে আপনার পিসিতে বিল্ড করতে পারবেন।

---

## ১. অ্যাপটা প্রথমে কোথাও হোস্ট করুন

TWA-এর জন্য অ্যাপটা **HTTPS** ঠিকানায় থাকতে হবে। ফ্রি অপশন:

- GitHub Pages (`https://<user>.github.io/<repo>/` — `app/` ফোল্ডারের ফাইলগুলো রুটে রাখুন)
- Cloudflare Pages / Netlify (ড্র্যাগ-অ্যান্ড-ড্রপ)

শুধু `app/` ফোল্ডারটাই আপলোড করুন — `server.js` বা `node_modules` লাগবে না। লোকাল টেস্টে `node server.js` চালালে `http://<আপনার-পিসির-IP>:4173` থেকেও ফোনে খোলা যাবে (একই ওয়াইফাইতে)।

## ২. Bubblewrap দিয়ে APK

```bash
npm i -g @bubblewrap/cli
cd android
bubblewrap init --manifest=https://আপনার-ডোমেইন/manifest.webmanifest
# জিজ্ঞেস করলে: package id দিন যেমন  com.yourname.nibbl  → কিটা: org.chromium.webview_shell
bubblewrap build
```

আউটপুট: `app-release-signed.apk`, `app-release-bundle.aab`।

### `bubblewrap.config.json` (নমুনা)

```json
{
  "packageId": "com.yourname.nibbl",
  "host": "আপনার-ডোমেইন",
  "name": "নিবল",
  "launcherName": "নিবল",
  "themeColor": "#0b1220",
  "backgroundColor": "#070b14",
  "startUrl": "/",
  "iconUrl": "https://আপনার-ডোমেইন/icons/icon-512.png",
  "maskableIconUrl": "https://আপনার-ডোমেইন/icons/icon-512-maskable.png",
  "orientation": "portrait",
  "display": "standalone",
  "appVersionName": "1.0.0",
  "enableNotifications": false,
  "generatorApp": "bubblewrap-cli",
  "webManifestUrl": "https://আপনার-ডোমেইন/manifest.webmanifest",
  "fallbackType": "customtabs",
  "features": {},
  "enableSiteSettingsShortcut": true,
  "isChromeOSOnly": false
}
```

## ৩. Digital Asset Links (গুরুত্বপূর্ণ)

TWA-তে ব্রাউজারের অ্যাড্রেস বার লুকাতে হলে ডোমেইনে একটা ফাইল রাখতে হবে:

`https://আপনার-ডোমেইন/.well-known/assetlinks.json`

```bash
# bubblewrap নিজেই ফাইলটা বানিয়ে দেয়:
bubblewrap fingerprint
# → SHA-256 ফিঙ্গারপ্রিন্ট assetlinks.template.json এ বসিয়ে হোস্ট করুন
```

নমুনা `android/assetlinks.template.json`-এ আছে। `app/.well-known/` ফোল্ডার বানিয়ে সেখানে রাখুন, আর `server.js` `.well-known` পাথও সার্ভ করবে (কারণ সব ফাইল `app/` থেকে যায়)।

## ৪. Play Store-এ দিতে চাইলে

- `bubblewrap build` দিয়ে `.aab` নিন → Play Console-এ আপলোড
- Play-এর নিয়ম অনুযায়ী **Privacy policy URL** লাগবে — রেপোর `app/about.html`-ই সেই কাজে ব্যবহার করতে পারেন
- অ্যাপ কোনো ব্যাকগ্রাউন্ড অ্যাক্সেস, লোকেশন বা ফোন স্টেট চায় না — শুধু ক্যামেরা (QR স্ক্যানের সময়, ব্রাউজারের অনুমতিতে)

## ৫. PWA-ই যথেষ্ট কেন?

| দিক | PWA (Install) | TWA/APK |
|---|---|---|
| ইনস্টল | Chrome ⋮ → "Install app" | Play Store / APK |
| আইকন ও স্প্ল্যাশ | ✅ | ✅ |
| অফলাইন ব্যবহার | ✅ (service worker) | ✅ |
| Play Store-এ তালিকা | ❌ | ✅ |
| অ্যাপ আপডেট | সাইট আপডেট করলেই | সাইট আপডেট করলেই (TWA) |

বেশিরভাগ ব্যবহারের জন্য PWA-ই সবচেয়ে সহজ ও নিরাপদ পথ — কোনো APK সাইডলোড বা "Unknown sources" টগল করতে হয় না।
