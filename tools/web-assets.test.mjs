import { test } from 'node:test';
import assert from 'node:assert/strict';
import { mkdtemp, readFile, writeFile, rm } from 'node:fs/promises';
import { tmpdir } from 'node:os';
import path from 'node:path';
import { randomBytes } from 'node:crypto';
import { packAsset, prepareEngine } from './pack-web-assets.mjs';
import { downloadAsset } from '../web-site/game-loader.js';

test('Static chunks reconstruct exact bytes without any API or Worker route', async () => {
  const directory = await mkdtemp(path.join(tmpdir(), 'holy-ship-assets-'));
  try {
    const original = randomBytes(25001);
    const source = path.join(directory, 'input.pck');
    await writeFile(source, original);
    const asset = await packAsset(source, directory, 4096);
    let downloaded = 0;
    const options = { base: 'https://game.test/play/', progress: n => downloaded += n,
      fetcher: async url => {
        assert.match(url.pathname, /^\/play\/asset-[a-f0-9]+\.bin$/);
        return new Response(await readFile(path.join(directory, path.basename(url.pathname))));
      } };
    assert.deepEqual(Buffer.from(await downloadAsset(asset, options)), original);
    assert.equal(downloaded, asset.parts.reduce((sum, part) => sum + part.size, 0));
    assert.deepEqual(await packAsset(source, directory, 4096), asset, 'Stable files retain cache keys');
    await assert.rejects(downloadAsset(asset, { ...options, fetcher: async () => new Response('Quota', { status: 429 }) }), /429/);
    await assert.rejects(downloadAsset({ ...asset, size: asset.size + 1 }, options), /inconsistent/);
    const damaged = structuredClone(asset); damaged.parts[0].size++;
    await assert.rejects(downloadAsset(damaged, options), /incomplete/);
  } finally { await rm(directory, { recursive: true, force: true }); }
});

test('Engine template upgrades cannot silently restore the Worker dependency', () => {
  assert.throws(() => prepareEngine('new engine loader'), /Engine.load changed/);
  assert.equal(prepareEngine('preloader.loadPromise(`${loadPath}.wasm`, size, true)'), 'window.holyShipLoadWasm()');
});

test('Only API traffic can invoke the Worker or Pages Function', async () => {
  const config = JSON.parse(await readFile(new URL('../online-service/wrangler.jsonc', import.meta.url), 'utf8'));
  assert.deepEqual(config.assets.run_worker_first, ['/api/*']);
  const { default: worker } = await import('../web-site/_worker.js');
  let called = false;
  const env = { ASSETS: { fetch: async () => new Response('static') }, HARBOR: { fetch: async () => { called = true; throw Error('quota'); } } };
  for (const resource of ['/play/', '/play/asset-123.bin', '/play/index.wasm', '/play/index.pck']) {
    assert.equal(await (await worker.fetch(new Request('https://game.test' + resource), env)).text(), 'static');
  }
  assert.equal(called, false);
});
