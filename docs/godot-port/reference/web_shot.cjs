// Load a Godot web export in Playwright Chromium, wait for the canvas, screenshot, report console.
// node web_shot.cjs <url> <out.png> [waitMs]
const { chromium } = require('playwright');
(async () => {
  const [url, out, waitMs = '6000'] = process.argv.slice(2);
  const browser = await chromium.launch({ args: ['--use-angle=swiftshader', '--enable-unsafe-swiftshader', '--ignore-gpu-blocklist'] });
  const page = await browser.newPage({ viewport: { width: 432, height: 768 } });
  const logs = [];
  page.on('console', (m) => logs.push(`[${m.type()}] ${m.text()}`));
  page.on('pageerror', (e) => logs.push(`[pageerror] ${e.message}`));
  page.on('requestfailed', (r) => logs.push(`[requestfailed] ${r.url()} ${r.failure()?.errorText}`));
  const t0 = Date.now();
  await page.goto(url, { waitUntil: 'load' });
  await page.waitForTimeout(Number(waitMs));
  const webgl = await page.evaluate(() => {
    const c = document.createElement('canvas');
    const gl = c.getContext('webgl2');
    if (!gl) return 'no webgl2';
    const d = gl.getExtension('WEBGL_debug_renderer_info');
    return d ? gl.getParameter(d.UNMASKED_RENDERER_WEBGL) : 'webgl2';
  });
  await page.screenshot({ path: out });
  console.log(`loaded+waited ${Date.now() - t0} ms; WebGL2 renderer: ${webgl}`);
  console.log(logs.join('\n') || '(no console output)');
  await browser.close();
})().catch((e) => { console.error(e); process.exit(1); });
