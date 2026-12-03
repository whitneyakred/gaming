// No API, service binding, or Worker is involved in loading this game.
export async function downloadAsset(asset, { base = location.href, progress = () => {}, fetcher = fetch } = {}) {
  const output = new Uint8Array(asset.size);
  let next = 0;
  const offsets = [];
  let offset = 0;
  for (const part of asset.parts) { offsets.push(offset); offset += part.rawSize; }
  if (offset !== asset.size) throw Error('Game download manifest is inconsistent. Reload to try again.');
  await Promise.all(Array.from({ length: Math.min(3, asset.parts.length) }, async () => {
    while (next < asset.parts.length) {
      const index = next++;
      const part = asset.parts[index];
      const response = await fetcher(new URL(part.file, base), { signal: AbortSignal.timeout(120000) });
      if (!response.ok || !response.body) throw Error(`A game download failed (${response.status}). Reload to retry.`);
      let received = 0;
      const measured = response.body.pipeThrough(new TransformStream({
        transform(chunk, controller) { received += chunk.byteLength; progress(chunk.byteLength); controller.enqueue(chunk); }
      }));
      const bytes = new Uint8Array(await new Response(measured.pipeThrough(new DecompressionStream('gzip'))).arrayBuffer());
      if (received !== part.size || bytes.length !== part.rawSize) throw Error('A game download was incomplete. Reload to retry.');
      output.set(bytes, offsets[index]);
    }
  }));
  return output.buffer;
}

export async function launchGame(config, assets) {
  const overlay = document.getElementById('loading');
  const stage = document.getElementById('stage');
  const detail = document.getElementById('detail');
  const bar = document.getElementById('progress');
  try {
    const missing = Engine.getMissingFeatures({ threads: false });
    if (missing.length) throw Error(`This browser needs: ${missing.join(', ')}.`);
    if (!globalThis.DecompressionStream) throw Error('Please open the game in an up-to-date Chrome, Edge, Firefox, or Safari browser.');
    const total = [...assets.wasm.parts, ...assets.pack.parts].reduce((sum, part) => sum + part.size, 0);
    let downloaded = 0;
    const progress = bytes => {
      downloaded += bytes;
      bar.value = downloaded; bar.max = total;
      detail.textContent = `${(downloaded / 1048576).toFixed(1)} / ${(total / 1048576).toFixed(1)} MB · ${Math.min(100, Math.floor(downloaded / total * 100))}%`;
    };
    stage.textContent = 'Loading engine, artwork & music';
    const wasm = downloadAsset(assets.wasm, { progress });
    // Attach a rejection handler immediately, even if the engine has not requested it yet.
    wasm.catch(() => {});
    window.holyShipLoadWasm = () => wasm.then(buffer => new Response(buffer, { headers: { 'Content-Type': 'application/wasm' } }));
    const engine = new Engine(config);
    const pack = downloadAsset(assets.pack, { progress }).then(buffer => engine.preloadFile(buffer, 'index.pck'));
    // Load explicitly so network failures are reported before Godot's init wrapper.
    await Promise.all([engine.load('index').then(() => engine.init('index')), pack]);
    delete window.holyShipLoadWasm;
    stage.textContent = 'Preparing your voyage';
    detail.textContent = 'Starting the game and preparing the title screen…';
    bar.removeAttribute('value');
    await new Promise(resolve => requestAnimationFrame(() => requestAnimationFrame(resolve)));
    await engine.start({ args: ['--main-pack', 'index.pck', ...(config.args || [])] });
    overlay.remove();
    document.getElementById('canvas').focus();
  } catch (error) {
    stage.textContent = 'Could not finish loading';
    detail.textContent = error.message || String(error);
    bar.hidden = true;
    document.getElementById('retry').hidden = false;
    console.error(error);
  }
}
