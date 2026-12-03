import { createHash } from 'node:crypto';
import { gzipSync } from 'node:zlib';
import { readFile, writeFile } from 'node:fs/promises';
import path from 'node:path';

// Independently compressed chunks stay under Cloudflare's 25 MiB file limit.
// Content-addressed names permit long browser caching without mixing releases.
export async function packAsset(source, out, chunkSize = 8 * 1024 * 1024) {
  const bytes = await readFile(source);
  const parts = [];
  for (let offset = 0; offset < bytes.length; offset += chunkSize) {
    const raw = bytes.subarray(offset, offset + chunkSize);
    const compressed = gzipSync(raw, { level: 9 });
    const hash = createHash('sha256').update(compressed).digest('hex').slice(0, 24);
    const file = `asset-${hash}.bin`;
    await writeFile(path.join(out, file), compressed);
    parts.push({ file, size: compressed.length, rawSize: raw.length });
  }
  return { size: bytes.length, parts };
}

export function prepareEngine(source) {
  // Godot's public preloadFile accepts in-memory PCKs, but Engine.load only
  // accepts a .wasm URL. Supply its Response from our static chunk downloader.
  // Fail loudly when upgrading templates instead of silently restoring a Worker dependency.
  const original = 'preloader.loadPromise(`${loadPath}.wasm`, size, true)';
  if (source.split(original).length !== 2) throw Error('Godot Engine.load changed; review static WASM loading.');
  return source.replace(original, 'window.holyShipLoadWasm()');
}
