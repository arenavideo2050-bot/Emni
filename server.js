/**
 * ষোল গুটি — ছোট স্ট্যাটিক সার্ভার (কোনো ডিপেন্ডেন্সি নেই)
 * docs/ ফোল্ডারের ফাইলগুলো সার্ভ করে (GitHub Pages-ও এই ফোল্ডারটাই সার্ভ করে)। 0.0.0.0-এ বাইন্ড করে,
 * তাই একই ওয়াইফাইতে থাকা ফোন থেকেও http://<পিসির-IP>:4173 খোলা যাবে।
 */
const http = require('http');
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, 'docs');
const PORT = Number(process.env.PORT || 4173);
const HOST = process.env.HOST || '0.0.0.0';

const MIME = {
  '.html': 'text/html; charset=utf-8',
  '.js': 'text/javascript; charset=utf-8',
  '.css': 'text/css; charset=utf-8',
  '.json': 'application/json; charset=utf-8',
  '.webmanifest': 'application/manifest+json; charset=utf-8',
  '.png': 'image/png',
  '.svg': 'image/svg+xml',
  '.ico': 'image/x-icon',
  '.txt': 'text/plain; charset=utf-8',
};

function resolveFile(urlPath) {
  const clean = decodeURIComponent(urlPath.split('?')[0]) || '/';
  const target = path.resolve(ROOT, '.' + clean);
  if (!target.startsWith(ROOT)) return null;               // path traversal বন্ধ
  if (fs.existsSync(target) && fs.statSync(target).isDirectory()) {
    const i = path.join(target, 'index.html');
    return fs.existsSync(i) ? i : null;
  }
  if (fs.existsSync(target)) return target;
  const asIndex = path.join(target, 'index.html');
  return fs.existsSync(asIndex) ? asIndex : null;
}

http.createServer((req, res) => {
  if (req.method !== 'GET' && req.method !== 'HEAD') {
    res.writeHead(405, { Allow: 'GET, HEAD' });
    return res.end('405');
  }
  const file = resolveFile(req.url === '/' ? '/index.html' : req.url);
  if (!file) {
    res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' });
    return res.end('৪০৪ — পাতাটা নেই');
  }
  const ext = path.extname(file).toLowerCase();
  res.writeHead(200, {
    'Content-Type': MIME[ext] || 'application/octet-stream',
    'Cache-Control': ext === '.html' || ext === '.js' ? 'no-cache' : 'public, max-age=86400',
    'X-Content-Type-Options': 'nosniff',
  });
  if (req.method === 'HEAD') return res.end();
  fs.createReadStream(file).on('error', () => res.end()).pipe(res);
}).listen(PORT, HOST, () => {
  console.log(`ষোল গুটি চলছে → http://localhost:${PORT}  (লোকাল নেটওয়ার্কেও খোলা যাবে)`);
});
