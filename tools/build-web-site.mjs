import {mkdir,readFile,writeFile,copyFile,readdir,stat} from 'node:fs/promises';
import { createHash } from 'node:crypto';
import { packAsset, prepareEngine } from './pack-web-assets.mjs';
import path from 'node:path';
const root=path.resolve(import.meta.dirname,'..');
const out=path.join(root,'online-service/public');
await mkdir(path.join(out,'play'),{recursive:true});
for(const file of ['index.html','style.css','ocean.js'])await copyFile(path.join(root,'web-site',file),path.join(out,file));
await copyFile(path.join(root,'assets/menus/title_wordmark.png'),path.join(out,'logo.png'));
await copyFile(path.join(root,'builds/web/index.icon.png'),path.join(out,'icon.png'));
const play = path.join(out, 'play');
const assets = {
 wasm: await packAsset(path.join(root, 'builds/web/index.wasm'), play),
 pack: await packAsset(path.join(root, 'builds/web/index.pck'), play)
};
const exported = await readFile(path.join(root, 'builds/web/index.html'), 'utf8');
const configMatch = exported.match(/const GODOT_CONFIG = (.*);/);
if (!configMatch) throw Error('Missing Godot export configuration');
const config = JSON.parse(configMatch[1]);
config.serviceWorker = '';
config.ensureCrossOriginIsolationHeaders = false;
async function hashedScript(prefix, source) {
 const hash = createHash('sha256').update(source).digest('hex').slice(0, 24);
 const name = prefix + '-' + hash + '.js';
 await writeFile(path.join(play, name), source);
 return name;
}
const engineName = await hashedScript('engine', prepareEngine(await readFile(path.join(root, 'builds/web/index.js'), 'utf8')));
const loaderName = await hashedScript('loader', await readFile(path.join(root, 'web-site/game-loader.js'), 'utf8'));
let shell = await readFile(path.join(root, 'web-site/game-shell.html'), 'utf8');
shell = shell.replace('__ENGINE_SCRIPT__', engineName).replace('__LOADER_SCRIPT__', loaderName)
 .replace('__GAME_CONFIG__', JSON.stringify(config)).replace('__GAME_ASSETS__', JSON.stringify(assets));
await writeFile(path.join(play, 'index.html'), shell);
// Audio worklets are tiny and keep their Godot filenames; only large immutable
// binaries use hashed names. Preserve existing binary generations for old tabs.
for (const name of await readdir(path.join(root, 'builds/web'))) {
 if (name === 'index.js' || name === 'index.html' || name.endsWith('.pck') || name.endsWith('.wasm') || name.endsWith('.import')) continue;
 const source = path.join(root, 'builds/web', name);
 if ((await stat(source)).isFile()) await copyFile(source, path.join(play, name));
}
await writeFile(path.join(out, '_headers'), [
 '/*', '  Referrer-Policy: same-origin', '  X-Frame-Options: SAMEORIGIN',
 '/play/', '  Cache-Control: no-cache', '/play/index.html', '  Cache-Control: no-cache',
 '/play/asset-*', '  Cache-Control: public, max-age=31536000, immutable', '  Content-Type: application/octet-stream',
 '/play/engine-*', '  Cache-Control: public, max-age=31536000, immutable',
 '/play/loader-*', '  Cache-Control: public, max-age=31536000, immutable', ''
].join('\n'));
const compressed = [...assets.wasm.parts, ...assets.pack.parts].reduce((sum, part) => sum + part.size, 0);
console.log('Static game prepared: ' + (compressed / 1048576).toFixed(1) + ' MiB compressed; no Worker needed.');
await copyFile(path.join(root,'assets/menus/title_ocean.png'),path.join(out,'ocean.png'));
await copyFile(path.join(root,'assets/menus/title_wreck_wood.png'),path.join(out,'wreck.png'));
await copyFile(path.join(root,'assets/menus/menu_plank.png'),path.join(out,'plank.png'));
await copyFile(path.join(root,'assets/fonts/PixelifySans.ttf'),path.join(out,'PixelifySans.ttf'));
await copyFile(path.join(root,'assets/fonts/OFL.txt'),path.join(out,'font-license.txt'));
await copyFile(path.join(root,'assets/fonts/rye/Rye-Regular.ttf'),path.join(out,'Rye-Regular.ttf'));
await copyFile(path.join(root,'assets/fonts/rye/OFL.txt'),path.join(out,'rye-license.txt'));
await copyFile(path.join(root,'assets/menus/shark_swim_upright.png'),path.join(out,'shark.png'));
