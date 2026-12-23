// CI: load the exported Web build in Chromium as a desktop and as a
// landscape phone, start a new game, take screenshots, and fail on
// script errors.  usage: node web_smoke.js URL OUTDIR
const { chromium } = require('playwright');

(async () => {
  const [url, out] = process.argv.slice(2);
  const browser = await chromium.launch({
    args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'],
  });
  const errors = [];
  const run = async (name, options, touch) => {
    const context = await browser.newContext(options);
    const page = await context.newPage();
    page.on('console', (m) => {
      if (/SCRIPT ERROR|^ERROR|FAIL/.test(m.text())) errors.push(`${name}: ${m.text()}`);
    });
    page.on('pageerror', (e) => errors.push(`${name}: ${e.message}`));
    const size = options.viewport;
    const press = (x, y) => touch ? page.touchscreen.tap(x, y) : page.mouse.click(x, y);
    const wait = (s) => page.waitForTimeout(s * 1000);
    await page.goto(url);
    await wait(30);
    await page.screenshot({ path: `${out}/${name}-menu.jpg`, type: 'jpeg', quality: 45, scale: 'css' });
    // First visit has no save, so "New Game" is the first button.
    await press(size.width * 0.5, size.height * 0.44);
    await wait(25);
    await page.screenshot({ path: `${out}/${name}-intro.jpg`, type: 'jpeg', quality: 40, scale: 'css' });
    await press(size.width * 0.5, size.height * 0.3); // skip the intro
    await wait(10);
    await page.screenshot({ path: `${out}/${name}-game.jpg`, type: 'jpeg', quality: 45, scale: 'css' });
    await context.close();
  };
  await run('pc', { viewport: { width: 800, height: 450 } }, false);
  await run('phone', { viewport: { width: 740, height: 360 }, hasTouch: true, isMobile: true }, true);
  await browser.close();
  console.log(`WEB SMOKE: ${errors.length} errors`);
  errors.slice(0, 15).forEach((e) => console.log(e));
  process.exit(errors.length ? 1 : 0);
})();
