# Island rendering and small HUD fixes

The generated ground shader computes layered noise, dithered grass/beach edges,
flowers and paving per visible pixel. Ground cover already uses MultiMesh; the
major measured rendering cost was the static ground paint, not unbatched grass.

`IslandGroundCache` renders the visible ground and paths into a reusable texture.
It refreshes only when the camera exposes terrain outside a 192-world-pixel
margin. Foliage, props, shore animation and gameplay remain outside the cache.
Seeds, island outlines, collision and network state are unchanged.

The cache keeps at most two targets, each no larger than 2048 by 2048 pixels
(at most 32 MiB of RGBA color targets). Targets keep a stable allocation and are
released after two seconds offscreen. Dedicated/headless servers skip caching.
The normal sampling grid is the existing 1.25-world-pixel paint grid; very wide
zoomed-out views use a coarser whole multiple to enforce the allocation bound.

The original land geometry now uses a persistent ArrayMesh with the same vertices,
vertex colors and triangulated faces. Moving transient Polygon2D buffers between
render worlds produced WebGL buffer-binding errors; persistent geometry removes
those errors. Ground and path nodes return to their original ordering when a
cache is released.

## Measurements and checks

In a 1920 by 1080 Chrome/SwiftShader stress test, the same seeded island took
roughly 210–262 ms per frame uncached and 61–74 ms cached across runs. This is a
deliberately slow software renderer, not a prediction of a player's hardware FPS.
The accelerated native renderer showed a much smaller change. Cache movement,
idle reuse, target size limits and release checks passed in both renderers.

Run the rendered regression with an installed Godot executable:

```powershell
godot --path . --script tests/island_ground_cache.gd
```

It needs a real renderer, not `--headless`. Add `-- --capture` for local comparison
screenshots. Browser profiling used a temporary export entry scene; that scene is
not included in the normal game or deployment.

Other requested fixes remove the tutorial's previous/next arrow tooltips, add a
small bottom-right map shortcut, and draw the deployed fishing rod from the
existing item atlas. A textured silhouette excludes its inventory string and
bobber; the live line attaches to the painted tip. No new art dependency is added.
