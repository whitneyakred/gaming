import { test } from 'node:test';
import assert from 'node:assert/strict';
import { readFile } from 'node:fs/promises';
import { createHash } from 'node:crypto';
import { downloadAsset } from '../../web-site/game-loader.js';
const base = process.env.HARBOR_TEST_URL ?? 'http://127.0.0.1:8787';
test('static game chunks reconstruct the exact export and carry immutable caching', async () => {
  const response = await fetch(base + '/play/');
  assert.equal(response.status, 200);
  const html = await response.text();
  const match = html.match(/launchGame\((\{[^\n]+\}), (\{[^\n]+\})\);/);
  assert.ok(match, 'Static loader includes the build manifest');
  const assets = JSON.parse(match[2]);
  const hash = data => createHash('sha256').update(data).digest('hex');
  for (const [kind, extension] of [['pack', 'pck'], ['wasm', 'wasm']]) {
    const actual = await downloadAsset(assets[kind], { base: base + '/play/', fetcher: async url => {
      assert.match(url.pathname, /^\/play\/asset-[a-f0-9]+\.bin$/);
      const chunk = await fetch(url);
      assert.match(chunk.headers.get('cache-control'), /immutable/);
      return chunk;
    } });
    const expected = await readFile(new URL('../../builds/web/index.' + extension, import.meta.url));
    assert.equal(hash(Buffer.from(actual)), hash(expected));
  }
});
