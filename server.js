/**
 * nibbl — "নেটওয়ার্ক নিবল"
 * নিজের ওয়াইফাই পাসওয়ার্ড ফিরে পাওয়ার ছোট সার্ভার।
 *
 * - স্ট্যাটিক ফাইল সার্ভ করে (app/ ফোল্ডার)
 * - কোনো ডাটাবেস নেই, কোনো ডেটা কোথাও পাঠায় না
 * - 0.0.0.0-এ বাইন্ড করে যাতে Arena প্রিভিউ/লোকাল নেটওয়ার্ক থেকে দেখা যায়
 */
const http = require('http');
const fs = require('fs');
const path = require('path');

const ROOT = path.join(__dirname, 'app');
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
  '.jpg': 'image/jpeg',
  '.ico': 'image/x-icon',
  '.woff2': 'font/woff2',
  '.txt': 'text/plain; charset=utf-8',
  '.md': 'text/markdown; charset=utf-8',
};

function safeJoin(root, urlPath) {
  const decoded = decodeURIComponent(urlPath.split('?')[0]);
  const clean = decoded.replace(/\/+$/, '') || '/index.html';
  const resolved = path.resolve(root, '.' + clean);
  if (!resolved.startsWith(root)) return null;
  return resolved;
}

const server = http.createServer((req, res) => {
  if (req.method !== 'GET' && req.method !== 'HEAD') {
    res.writeHead(405, { Allow: 'GET, HEAD' });
    return res.end('Method Not Allowed');
  }

  let filePath = safeJoin(ROOT, req.url === '/' ? '/index.html' : req.url);
  if (!filePath) {
    res.writeHead(403);
    return res.end('Forbidden');
  }

  // SPA-ish fallback: /install -> /install/index.html, unknown -> 404 page
  if (!fs.existsSync(filePath) || fs.statSync(filePath).isDirectory()) {
    const asIndex = path.join(filePath, 'index.html');
    if (fs.existsSync(asIndex)) {
      filePath = asIndex;
    } else {
      const notFound = path.join(ROOT, '404.html');
      res.writeHead(404, { 'Content-Type': 'text/html; charset=utf-8' });
      return res.end(fs.existsSync(notFound) ? fs.readFileSync(notFound) : '404');
    }
  }

  const ext = path.extname(filePath).toLowerCase();
  const headers = {
    'Content-Type': MIME[ext] || 'application/octet-stream',
    'Cache-Control': ext === '.html' ? 'no-cache' : 'public, max-age=3600',
    'X-Content-Type-Options': 'nosniff',
  };

  // Service worker ও manifest কে সর্বদা সার্ভ করা যায় যাতে ফোনে ইনস্টল হয়
  if (ext === '.js' || ext === '.webmanifest') headers['Cache-Control'] = 'no-cache';

  res.writeHead(200, headers);
  if (req.method === 'HEAD') return res.end();
  fs.createReadStream(filePath)
    .on('error', () => {
      res.writeHead(500);
      res.end('Internal Server Error');
    })
    .pipe(res);
});

server.listen(PORT, HOST, () => {
  console.log(`nibbl server running at http://${HOST}:${PORT}`);
});
