# Demo resilience and gameplay polish

## Music integration

PR [#107](https://github.com/whitneyakred/gaming/pull/107) was repaired and merged into
`systems-revamp` on December 3, 2026. Its new music controller could cast a freed
ship during a co-op scene transition. The fix validates the ship and player before
reading them. All four GitHub checks passed before the merge.

The remaining changes live on `codex/demo-resilience`, in separate feature commits.

## Solo availability and loading

The browser now downloads the engine and game pack directly from static assets.
Only `/api/*` invokes the Worker or Pages Function. Each binary is split into
independently compressed chunks below Cloudflare's per-file limit, with content
hashes and immutable cache headers. The browser reconstructs the original bytes
using its built-in `DecompressionStream`; no new dependency was added.

The loading screen reports actual bytes downloaded and then the engine startup
stage. Engine initialization overlaps the pack download. Return visits reuse
unchanged chunks; a hard refresh, cleared cache, or browser eviction can still
require downloads. The game currently transfers about 61 MiB on a cold visit.

Godot's exported bootstrap needs one narrowly checked substitution because its
public engine loader takes a URL rather than an in-memory WASM response. The build
fails explicitly if that bootstrap changes in a future Godot template. The PCK
uses Godot's ordinary `preloadFile` API. Generated assets are not source files.

Both the main Worker site and Pages site use this path, so a second solo-only
website is unnecessary for quota isolation. A complete hosting or internet outage
can still prevent an initial browser download. Keep the Windows build and its
matching `.pck` together on the demo computer as the offline fallback.

Play Solo / Sail Offline can cancel a pending browse, host, join, or connection.
Late replies cannot reconnect the solo session. Plain-text quota failures,
unexpected response shapes, and malformed connection records produce a readable
message rather than a script or JSON-parser error. Valid server errors, such as
an incorrect password, retain their original explanation.

## Audio and gameplay

- Master, Music, and Effects have a saved bus layout. Any fallback bus creation
  uses an explicit append index, avoiding the shipped web Sample-runtime bus
  reordering bug. Music and Effects both route through Master.
- Holding Shift moves at 1.5 times walking speed on deck or land. Sprinting uses
  one hunger point per 60 seconds of movement, compared with 75 seconds walking.
  Swimming retains its existing speed and hunger cost. Station/UI restrictions
  remain in force. Host simulation and client prediction/replay use the same
  validated sprint flag. No interaction-prompt feature was imported.
- Axe and pickaxe swings capture the facing direction when pressed, including
  a turn before the next animation tick. The host receives that direction so
  intervening movement cannot redirect the hit. Reach, cooldown, and harvesting
  authority remain on the host.
- Voyage/settings copy was simplified, the multiplayer button is smaller and
  closer to Play Solo, the map explains marker placement, art-status labels were
  removed, and Skull Rock uses a circular-arrow reset marker.

The network protocol is now `holy-ship-coop-26`. Publish matching client and
backend builds together; old clients must refresh/restart to join new sessions.
Existing protocol-25 saves remain accepted.

## Validation

The local checks cover:

- Godot import, browser export, and Windows export.
- Pause, survival, cooking, progression, saves, menus, backend degradation,
  sprint, tool facing, prediction/replay, sailing, wind, stations, all island
  minigames, and swim transitions.
- Three peers over ENet and the local Cloudflare relay.
- Backend admission, malformed traffic, identity/capacity, departure, and static
  chunk reconstruction through Wrangler's actual local asset server.
- An exported Chrome build with every API response forced to HTTP 429: initial
  load, multiplayer failure, solo startup, map, movement, and cached return visit.
- Actual Web Audio output before/after the Master slider reaches zero and is
  raised again, rather than checking only the saved preference.

Run the browser check after exporting and assembling the site:

```powershell
$env:CHROME_PATH = 'C:/Program Files/Google/Chrome/Application/chrome.exe'
node tools/test-web-build.mjs
```

Its screenshots and measurements are written under `.godot/web-validation/`.
It uses an isolated local server and browser profile; it does not create live
rooms or publish the website. The native demo export is prepared at
`builds/demo-resilience/HolyShip.exe`; retain `HolyShip.pck` beside it.

Two pre-existing minigame test timing assumptions were tightened: the detection
fixture now holds a guard facing the player, and quicksand assertions wait for
the render-frame update that actually processes the sand. Gameplay timing and
guard behavior were not changed.
