// CI: load the exported Web build in Chromium as a PC, and as an
// Android phone held upright and sideways, using real touch events
// (tap, joystick drag, camera swipe). usage: node web_smoke.js URL OUT
const { chromium } = require('playwright');

(async () => {
  const [url, out] = process.argv.slice(2);
  const browser = await chromium.launch({
    args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
  });
  const errors = [];
  const run = async (name, width, height, phone) => {
    const context = await browser.newContext({
      viewport: { width, height },
      ...(phone ? {
        hasTouch: true, isMobile: true, deviceScaleFactor: 2.6,
        userAgent: 'Mozilla/5.0 (Linux; Android 13; SM-A135F) AppleWebKit/537.36 '
          + '(KHTML, like Gecko) Chrome/130.0 Mobile Safari/537.36',
      } : {}),
    });
    const page = await context.newPage();
    const cdp = await context.newCDPSession(page);
    page.on('console', (m) => {
      if (/SCRIPT ERROR|^ERROR|FAIL/.test(m.text())) errors.push(`${name}: ${m.text()}`);
    });
    page.on('pageerror', (e) => errors.push(`${name}: ${e.message}`));
    const wait = (s) => page.waitForTimeout(s * 1000);
    const shot = (step) => page.screenshot({
      path: `${out}/${name}-${step}.jpg`, type: 'jpeg', quality: 25, scale: 'css' });
    const press = (x, y) => (phone ? page.touchscreen.tap(x, y) : page.mouse.click(x, y));
    const touch = (type, touchPoints) => cdp.send('Input.dispatchTouchEvent', { type, touchPoints });
    const drag = async (from, to, seconds) => {
      await touch('touchStart', [{ x: from[0], y: from[1], id: 0 }]);
      for (let i = 1; i <= 8; i += 1) {
        await touch('touchMove', [{ x: from[0] + (to[0] - from[0]) * i / 8,
          y: from[1] + (to[1] - from[1]) * i / 8, id: 0 }]);
        await wait(0.1);
      }
      await wait(seconds);
      await touch('touchEnd', []);
    };
    await page.goto(url);
    await wait(30);
    await shot('menu');
    // First visit has no save, so "New Game" is the first button.
    await press(width * 0.5, height * 0.47);
    await wait(25);
    await shot('intro');
    await press(width * 0.5, height * 0.3); // skip the intro
    await wait(8);
    await shot('start');
    if (phone) {
      const k = Math.min(width, height) / 648; // design px -> CSS px
      // Deliberately away from the drawn stick: it must follow the thumb.
      const stick = [width * 0.25, height * 0.65];
      await drag(stick, [stick[0], stick[1] - 60 * k], 4); // walk forward
      await wait(2);
      await shot('walked');
      await drag([width * 0.85, height * 0.4], [width * 0.55, height * 0.4], 0.5); // look
      await wait(3);
      await shot('looked');
    }
    await context.close();
  };
  await run('pc', 800, 450, false);
  await run('tall', 390, 780, true);
  await run('wide', 780, 360, true);
  await browser.close();
  console.log(`WEB SMOKE: ${errors.length} errors`);
  errors.slice(0, 15).forEach((e) => console.log(e));
  process.exit(errors.length ? 1 : 0);
})();
