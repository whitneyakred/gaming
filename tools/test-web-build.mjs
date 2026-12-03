// Local exported-build test: every backend request deliberately returns 429.
import http from 'node:http';
import path from 'node:path';
import { createReadStream, statSync } from 'node:fs';
import { mkdir, mkdtemp, writeFile } from 'node:fs/promises';
import assert from 'node:assert/strict';
import { chromium } from '../online-service/node_modules/playwright/index.mjs';

const root = path.resolve('online-service/public');
const output = path.resolve('.godot/web-validation');
await mkdir(output, { recursive: true });
const requests = [];
const server = http.createServer((req, res) => {
  const pathname = new URL(req.url, 'http://localhost').pathname;
  requests.push(pathname);
  if (pathname.startsWith('/api/')) {
    res.writeHead(429, { 'Content-Type': 'text/plain' }); res.end('Quota exceeded'); return;
  }
  const file = path.resolve(root, '.' + pathname + (pathname.endsWith('/') ? 'index.html' : ''));
  if (!file.startsWith(root + path.sep)) { res.writeHead(403); res.end(); return; }
  try {
    const stat = statSync(file);
    const mime = { '.html': 'text/html', '.js': 'text/javascript', '.png': 'image/png', '.ttf': 'font/ttf' };
    res.writeHead(200, { 'Content-Type': mime[path.extname(file)] || 'application/octet-stream',
      'Content-Length': stat.size, 'Cache-Control': /\/(asset|engine|loader)-/.test(pathname) ? 'public,max-age=31536000,immutable' : 'no-cache' });
    createReadStream(file).pipe(res);
  } catch { res.writeHead(404); res.end(); }
});
await new Promise(resolve => server.listen(0, '127.0.0.1', resolve));
const profile = await mkdtemp(path.join(output, 'profile-'));
const browser = await chromium.launchPersistentContext(profile, { headless: true, viewport: { width: 1280, height: 720 },
  ...(process.env.CHROME_PATH ? { executablePath: process.env.CHROME_PATH } : {}),
  args: ['--autoplay-policy=no-user-gesture-required'] });
const page = await browser.newPage();
const errors = [];
page.on('pageerror', error => errors.push(error.message));
page.on('console', message => { if (message.type() === 'error' && !message.text().includes('429')) errors.push(message.text()); });
await page.addInitScript(() => {
  window.audioGains = []; window.audioOutputs = [];
  const gain = AudioContext.prototype.createGain;
  AudioContext.prototype.createGain = function (...args) {
    const node = gain.apply(this, args); window.audioGains.push(node); return node;
  };
  const connect = AudioNode.prototype.connect;
  AudioNode.prototype.connect = function (destination, ...args) {
    if (destination instanceof AudioDestinationNode) {
      const analyser = this.context.createAnalyser(); analyser.fftSize = 2048;
      connect.call(this, analyser); window.audioOutputs.push(analyser);
    }
    return connect.call(this, destination, ...args);
  };
});
try {
  const started = Date.now();
  await page.goto(`http://127.0.0.1:${server.address().port}/play/`);
  await page.screenshot({ path: path.join(output, 'loading.png') });
  await page.locator('#loading').waitFor({ state: 'detached', timeout: 120000 });
  const loadMs = Date.now() - started;
  await page.waitForTimeout(1500);
  await page.screenshot({ path: path.join(output, 'title.png') });
  assert.ok(!requests.some(p => p.startsWith('/api/')), 'Title loads without backend requests');
  assert.ok(!requests.includes('/play/index.wasm') && !requests.includes('/play/index.pck'), 'Game bypasses former Worker download routes');
  await page.mouse.click(230, 565); // Settings in the 1280x720 title composition.
  await page.waitForTimeout(500);
  await page.screenshot({ path: path.join(output, 'settings.png') });
  await page.mouse.click(425, 178);
  await page.waitForTimeout(500);
  await page.screenshot({ path: path.join(output, 'audio.png') });
  const rms = () => page.evaluate(async () => {
    let peak = 0;
    for (let tick = 0; tick < 12; tick++) {
      for (const analyser of window.audioOutputs) {
        const values = new Float32Array(analyser.fftSize); analyser.getFloatTimeDomainData(values);
        peak = Math.max(peak, Math.sqrt(values.reduce((sum, value) => sum + value * value, 0) / values.length));
      }
      await new Promise(resolve => setTimeout(resolve, 30));
    }
    return peak;
  });
  const audible = await rms();
  await page.mouse.click(428, 245);
  await page.waitForTimeout(200);
  const muted = await rms();
  assert.ok(await page.evaluate(() => window.audioGains[0].gain.value < 0.001), 'Master slider reaches zero in the web audio graph');
  assert.ok(audible > 0.00001 && muted < audible * 0.01, `Master actually silences output (${audible} -> ${muted})`);
  await page.mouse.click(660, 245);
  await page.waitForTimeout(300);
  assert.ok(await page.evaluate(() => window.audioGains[0].gain.value > 0.45 && window.audioGains[0].gain.value < 0.55), 'Master slider restores half volume');
  assert.ok(await rms() > muted * 10, 'Sound returns after changing Master');
  await page.mouse.click(780, 591);
  await page.mouse.click(230, 434);
  await page.waitForTimeout(400);
  await page.screenshot({ path: path.join(output, 'mode-picker.png') });
  await page.mouse.click(640, 396);
  await page.waitForTimeout(800);
  await page.screenshot({ path: path.join(output, 'quota-failure.png') });
  assert.ok(requests.some(p => p.startsWith('/api/')), 'Multiplayer actually encountered the simulated quota');
  await page.mouse.click(920, 83); // Sail Offline remains available after failure.
  await page.waitForTimeout(2500);
  await page.screenshot({ path: path.join(output, 'solo-after-quota.png') });
  // Tutorial's close button; the map remains a real in-game input check.
  await page.mouse.click(809, 101);
  await page.keyboard.press('m');
  await page.waitForTimeout(500);
  await page.screenshot({ path: path.join(output, 'map.png') });
  const apiCount = requests.filter(p => p.startsWith('/api/')).length;
  await page.keyboard.press('m');
  await page.keyboard.down('Shift'); await page.keyboard.down('d');
  await page.waitForTimeout(500);
  await page.keyboard.up('d'); await page.keyboard.up('Shift');
  assert.equal(requests.filter(p => p.startsWith('/api/')).length, apiCount, 'Solo movement needs no backend');
  const reloadStarted = Date.now();
  const gameURL = page.url();
  await page.goto('about:blank');
  await page.goto(gameURL);
  await page.locator('#loading').waitFor({ state: 'detached', timeout: 120000 });
  const warmLoadMs = Date.now() - reloadStarted;
  const cached = await page.evaluate(() => performance.getEntriesByType('resource').filter(r => /\/asset-/.test(r.name)).map(r => ({ name: r.name, bytes: r.transferSize })));
  console.log('Cached downloads:', cached.map(r => r.bytes));
  assert.ok(cached.length > 0 && cached.every(r => r.bytes === 0), 'Repeat visit reuses every large download from browser cache');
  console.log('Audio measured:', { audible, muted });
  console.log(JSON.stringify({ loadMs, warmLoadMs, requests: requests.length, errors }));
  await writeFile(path.join(output, 'result.json'), JSON.stringify({ loadMs, warmLoadMs, audible, muted, cached, requests, errors }, null, 2));
  assert.deepEqual(errors, []);
} finally {
  await browser.close(); server.close();
}
