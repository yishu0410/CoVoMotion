/**
 * 逐帧渲染 intro-3d.html 中的 window.renderFrame(n)，输出 PNG 序列。
 *
 * 复制后替换 {{...}} 占位符：
 *   {{HTML_PATH}}    intro-3d.html 的绝对路径（不含 file:// 前缀）
 *   {{OUT_FRAMES}}   PNG 输出目录，如 /tmp/intro_frames
 *   {{CHROME}}       headless shell 可执行文件绝对路径
 *   {{TOTAL_FRAMES}} INTRO_SEC * FPS，如 150
 *   {{W}} {{H}}      画幅，如 1080 / 1920
 *
 * 用法：
 *   NODE_PATH=<node_modules> node render_intro.js                 # 渲染全部帧
 *   NODE_PATH=<node_modules> node render_intro.js 0,60,120,149   # 只测关键帧
 *
 * 自检：替换后 grep -n '{{' render_intro.js 应无输出，且先测关键帧再全渲。
 */
const puppeteer = require('puppeteer-core');
const fs = require('fs');
const path = require('path');

const HTML   = 'file://{{HTML_PATH}}';
const OUT    = '{{OUT_FRAMES}}';
const CHROME = '{{CHROME}}';
const TOTAL  = Number("{{TOTAL_FRAMES}}");
const W = Number("{{W}}"), H = Number("{{H}}");

(async () => {
  const browser = await puppeteer.launch({
    executablePath: CHROME,
    headless: true,
    args: ['--no-sandbox', '--disable-dev-shm-usage', '--force-color-profile=srgb', '--hide-scrollbars']
  });
  const page = await browser.newPage();
  page.on('pageerror', e => console.error('[pageerror]', e.message));
  page.on('console', m => { if (m.type() === 'error') console.error('[console.error]', m.text()); });
  await page.setViewport({ width: W, height: H, deviceScaleFactor: 1 });
  await page.goto(HTML, { waitUntil: 'networkidle0' });
  await page.evaluate(async () => {
    await document.fonts.ready;
    await Promise.all([...document.images].map(i =>
      i.complete ? Promise.resolve() : new Promise(r => { i.onload = r; i.onerror = r; })
    ));
  });
  const ok = await page.evaluate(() => typeof window.renderFrame === 'function');
  if (!ok) throw new Error('window.renderFrame not found — placeholders may be unreplaced');
  fs.mkdirSync(OUT, { recursive: true });
  const only = process.argv[2] ? process.argv[2].split(',').map(Number) : null;
  const frames = only || Array.from({ length: TOTAL }, (_, i) => i);
  for (const f of frames) {
    await page.evaluate(n => window.renderFrame(n), f);
    await page.screenshot({ path: path.join(OUT, `f${String(f).padStart(4, '0')}.png`) });
  }
  await browser.close();
  console.log('rendered ' + frames.length + ' frames');
})().catch(e => { console.error(e); process.exit(1); });
