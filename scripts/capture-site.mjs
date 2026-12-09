// Reproducible browser captures. See docs/ASSETS.md for setup and invocation.
import { mkdir, writeFile } from 'node:fs/promises';
import path from 'node:path';
const { chromium } = await import(process.env.PLAYWRIGHT_MODULE || 'playwright');
const base = process.env.JUSTWISPER_PREVIEW_URL || 'http://127.0.0.1:8765';
const output = path.resolve('site/assets');
await mkdir(output, { recursive: true });
const browser = await chromium.launch({ channel: process.env.PLAYWRIGHT_CHANNEL || undefined });
const page = await browser.newPage({ viewport: { width: 1440, height: 1000 }, deviceScaleFactor: 2 });
const errors = [];
page.on('pageerror', error => errors.push(error.message));
await page.goto(`${base}/site/`, { waitUntil: 'networkidle' });
await page.locator('img').evaluateAll(images => images.forEach(image => image.loading = 'eager'));
await page.locator('img').evaluateAll(images => Promise.all(images.map(image => image.decode())));
await page.screenshot({ path: '/tmp/justwisper-site-desktop.png', fullPage: true });
for (const style of ['galley', 'column', 'ticker', 'caption']) {
  await page.locator(`.pills [data-style="${style}"]`).click();
  if (await page.locator(`.pills [data-style="${style}"]`).getAttribute('aria-pressed') !== 'true') throw new Error('Overlay selector failed');
  if (await page.locator('#stage').getAttribute('data-style') !== style) throw new Error('Overlay style did not change');
}
await page.locator('summary').first().click();
if (!(await page.locator('details').first().evaluate(detail => detail.open))) throw new Error('FAQ did not open');
await page.setViewportSize({ width: 390, height: 844 });
await page.evaluate(() => scrollTo(0, 0));
await page.screenshot({ path: '/tmp/justwisper-site-mobile.png', fullPage: true });
const overflow = await page.evaluate(() => document.documentElement.scrollWidth > innerWidth);
if (overflow) throw new Error('Mobile layout overflows horizontally');
const brokenImages = await page.locator('img').evaluateAll(images => images.filter(image => !image.complete || !image.naturalWidth).map(image => image.src));
if (brokenImages.length || errors.length) throw new Error(JSON.stringify({ brokenImages, errors }));
// Share card + README header, captured from the same source.
await page.setViewportSize({ width: 1200, height: 630 });
await page.goto(`${base}/scripts/visuals.html`, { waitUntil: 'networkidle' });
await page.evaluate(() => document.fonts.ready);
await page.locator('img').evaluateAll(images => Promise.all(images.map(image => image.decode())));
await page.screenshot({ path: path.join(output, 'social-card.png') });
// Three honest, clearly labeled walkthrough frames. No transcription timing claim.
await page.setViewportSize({ width: 1440, height: 1000 });
await page.goto(`${base}/site/`, { waitUntil: 'networkidle' });
await page.locator('#stage').scrollIntoViewIfNeeded();
await page.addStyleTag({ content: '.ov, .doc-body p { transition: none !important; animation: none !important; }' });

await mkdir('/tmp/justwisper-walkthrough', { recursive: true });
for (let step = 0; step < 3; step++) {
  // The stage counts its steps from 1 (hold), 2 (speak), 3 (release); it plays by itself when idle.
  await page.waitForFunction(expected => document.querySelector('#stage').dataset.step === String(expected + 1), step, { timeout: 60000 });
  if (step === 1) await page.waitForFunction(() => parseInt(document.querySelector('#stage [data-count]').textContent, 10) >= 8);
  await page.locator('#stage').screenshot({ path: `/tmp/justwisper-walkthrough/step-${step}.png` });
}
await page.waitForFunction(() => document.querySelector('#stage').dataset.step === '1');
// All six views remain directly selectable, including with reduced motion.
await page.locator('#tour').scrollIntoViewIfNeeded();
for (const view of ['home', 'history', 'insights', 'dictionary', 'snippets', 'settings']) {
  await page.locator(`[data-view="${view}"]`).click();
  await page.locator('#tour-image').evaluate(image => image.decode());
  if (await page.locator(`[data-view="${view}"]`).getAttribute('aria-pressed') !== 'true') throw new Error('App tour selection failed');
}
await page.emulateMedia({ reducedMotion: 'reduce' });
await page.locator('#stage').scrollIntoViewIfNeeded();
await page.waitForFunction(() => document.querySelector('#stage').dataset.step === '1');
await page.waitForTimeout(6000);
if (await page.locator('#stage').getAttribute('data-step') !== '1') throw new Error('Reduced motion did not stop playback');
await browser.close();
await writeFile('/tmp/justwisper-web-checks.json', JSON.stringify({ mobileOverflow: overflow, brokenImages, browserErrors: errors, overlayStyles: 4, walkthroughSteps: 3, automaticLoop: true, appViews: 6, reducedMotion: true }, null, 2));
console.log('Desktop/mobile captures, social card, walkthrough frames, and browser checks passed.');
