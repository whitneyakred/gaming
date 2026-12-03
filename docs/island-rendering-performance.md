# Island rendering for the web demo

The newer habitat work added themed prop scatter, detailed procedural ground
paint, ground cover, particles and foliage sway. The scatter reused enlarged
minigame art outside the minigames. This change removes that entire scatter pass:
no random crates, flags, signs, tiki pillars or torch tweens. Natural foliage,
harvestable trees/rocks, berry bushes and original minigame objects remain.

The seeded coastline, resource IDs, saved stumps and gameplay arenas are unchanged.
Prop collision disappears with the props, so clients and relay now use protocol 27;
protocol 26 saves remain readable. Old and new clients must not share a session.

The ground draws directly with persistent mesh buffers, two shared noise texture
samples and simple palette regions. A shared 512x512 seamless noise texture
replaces repeated procedural fractal computation. The moving viewport cache is
removed: there are no terrain rebakes or cache boundaries during travel/zoom.
This removes the cache-edge seam mechanism visible in the reported screenshot.

Idle plants retain drawing commands rather than rebuilding them for ambient sway.
Hit feedback, stumps, regrowth and canopy transparency still update. Ground cover
already uses MultiMesh batches and remains batched. Remote players do not create
additional island scenery or transmit decorative geometry. No dependency added.

## Measurements

Fixed seed 12345, 1280x720, 60-frame phases, Chrome with SwiftShader deliberately
used as a slow-renderer stress test (not a prediction of laptop or phone FPS):

| Measurement | Before | Simplified islands |
| --- | ---: | ---: |
| Scene nodes at start | 7,705 | 865 |
| Scattered decoration sprites | 6,780 | 0 |
| Habitat construction CPU | 1,787 ms | 921-1,297 ms |
| First teleport maximum frame | 263 ms | 99-113 ms |
| First teleport p95 frame | 171 ms | 64-70 ms |
| Walking median frame | 30 ms | 33-35 ms |
| Second teleport maximum frame | 121 ms | 37-38 ms |

The tradeoff is explicit: directly drawing cheap terrain eliminates cache stalls
and render targets, but steady software-renderer frames are slightly slower than
reusing a warmed cached texture. This is not a claim of universal 60 FPS. First-use
shader/texture work can still hitch. Native RTX 4060 Laptop checks had ~2.5 ms
median island frames, with a first-use walking spike of 70 ms. Actual low-end
laptops and phones still need device testing, including touch controls.

Three simultaneous local network processes exercised movement on the same and
separate islands: host snapshot build p95 0.477 ms, guest apply p95 1.21/1.29 ms,
and ~1,120-1,137 nodes per process. This measures local simulation/replication,
not internet latency or rendered FPS. Two-peer concurrent minigames, three-peer
harvesting, and terrain/habitat/foliage/network responsiveness checks passed.

## Reproduction

Use the installed Godot console executable in place of `godot`:

```powershell
godot --path . --script tests/island_demo_performance.gd
node tools/run-network-playtest.mjs GODOT_EXE --island-perf-test
node tools/run-network-playtest.mjs GODOT_EXE --foliage-test
```

The render test needs a real renderer (not `--headless`). It captures close/wide
terrain views in `.godot`, verifies direct rendering with no terrain SubViewports
or prop sprites, and verifies zero idle foliage redraws. Browser profiling used
a temporary entry scene removed before the production export. Tests and benchmark
entry scenes are not included in the website build.

## Connected clearing follow-up

The first simplification changed the land's clearing outline without changing the
path's clipping outline. Land and paths now share island_clearing.gdshaderinc and
the original asymmetric rounded shape. Paths overlap solid sand/stone floors;
paths on meadow, forest and marsh continue to their common center. The painted
shape remains presentation-only and does not change collision or network data.

Noise uses more samples per noise cell in the shared texture to remove angular
interpolation artifacts; no per-pixel fractal generation or viewport cache returns.
Clearing calculations skip the guaranteed solid interior and the distant exterior.
Rendered inspection covers meadow junctions, sand and stone clearing entrances,
and close/wide terrain views. On the same 1280x720 software Chrome stress test,
walking median was 35.0 ms, second teleport median 33.2 ms, first teleport peak
99 ms, and the central meadow junction median 37.5 ms. Node count remains 865.
These are stress-test samples, not guarantees for player devices.
