# Generated island habitat pass

Newest update: [painted islands](painted-islands.md) repaints this terrain in the island-art palette, adds a themed floor and props for each minigame clearing, and adds rough coastlines for new voyages.

The [November 29 follow-up](island-polish.md) replaces clustered placement and scenic endpoints with evenly distributed cover and harvestable berry bushes. Validation below records the original habitat pass.

The sailing world stays procedural. Minigame entry now keeps the real generated
island visible and overlays only the gameplay actors, tiles, pen, plants and HUD.
The supplied complete island paintings remain standalone scene/concept resources;
none is drawn inside a voyage clearing.

## What changed

- Five seeded visual habitats: **Fern jungle**, **Flowering grove**, **Sunwashed
  coast**, **Moss woodland**, and **Coastal heath**. They use different grass/tree
  palettes, understory species, densities and canopy sizes.
- Irregular grass, moss and flat rock patches vary across each island.
- Up to three curved dirt trails run from the clearing toward scenic exploration
  spots. Routes are planned around existing harvestable tree/ore positions.
- Clustered grass, ferns, broadleaf seedlings, flowers, succulents and mushroom
  stones use a new matching pixel-art atlas. Small pollen/firefly-like motes and
  gentle grass sway add movement. Reduced Motion disables the new ambient motion.
- Clearings have organic edges and a subdued grass/dirt blend. Coconut Island,
  Treasure Island, Crab Cove, Tiki Totems and Parrot Point get footprints fitted
  to their games; the remaining games retain the existing larger physics space.
- Totems and return locations stay at their previous positions. The private game
  viewport is centered on the visible court, and its collision boundary fits
  inside that court. All four teammate gameplay art packs are retained.

These are visual habitats, not new survival mechanics, enemy types or loot tables.
Decorative plants and scenic endpoint props do not add collision or harvestables.

## Try it

Use **Project > Run Project (F5)** and start or resume a generated voyage. Open
**Dev tools > Explore biomes**, then choose **TP | Fern jungle**, or one of the
other four habitat buttons. These use the same host/solo teleport checks as the
existing shortcuts. **Play minigame | art status** still launches all 19 games.

Legacy layout-1 saves keep their authored world. Layout-2 saves receive the visual
pass while keeping the same coastlines, island positions, tree/ore IDs, harvesting
state and collision. New voyage seeds change the habitats, paths and planting.

## Performance and networking

No network message or snapshot format was changed. Separate deterministic RNG
streams control decoration; the existing tree/ore generator and save identities
are unchanged. Wind and motes are cosmetic local shader animation, with no RPCs.

Per island, new cover uses one MultiMesh draw with a maximum of 650 sprites and
one ambient MultiMesh with at most 18 tiny motes. There are no per-blade nodes,
physics bodies or process callbacks. Terrain, paths and plant transforms are
built once at world creation. Godot culls offscreen canvas geometry; existing
harvestable trees continue to use their visible-object pool.

The 30-island decoration/foliage build measured roughly 0.5-0.6 seconds in concurrent
headless tests. This is a loading cost, not per-frame work. A settled native
Compatibility render at 1280x800 on this machine measured **6.032 ms median** and
**6.372 ms p95** frame intervals in the final run. Earlier capped samples were about 16.7 ms. This
is a local desktop sample, not a browser/mobile performance guarantee.

## Validation

- Generated terrain: 4,218 checks, zero failures, including seed sweep and legacy layout.
- Foliage/harvesting: 3,320 checks, zero failures, including stable generation,
  damage, regrowth and packet-size bounds. Updated a stale icon assertion to
  recognize the existing dried-fish kabob art; gameplay item data was not changed.
- Generated world save/reload: 12 checks, zero failures, including tree stumps and ore.
- Totem integration: 370 checks, zero failures after the final alignment check.
- Dev/art integration: 170 checks, zero failures; all 19 games launch, and every
  game's physics rectangle fits the visible clearing.
- Habitat suite: 49,051 checks, zero failures, covering deterministic paths/plants,
  five habitats, budgets, land/clearing/path exclusions and Reduced Motion.
- Web Multiplayer resource-pack export completed (41 MB); no browser deployment was performed.
- Network smoothing suite exited successfully. No new network behavior was introduced.
- Compatibility-rendered captures inspected for all five habitats and minigame overlays.

Godot could not write its global shader cache/settings from the sandbox; shader
compilation and rendering succeeded. A browser/mobile run and live cross-network
co-op playtest were not performed during this pass.

## Art source and replacement

New asset: `assets/terrain/ground_cover.png`, generated using the built-in image
Generation tool and corrected with the same tool to remove the white backdrop.
The final RGBA image is 1774x887 with real alpha transparency. No runtime AI service
or package dependency is required. The shader treats this as four columns and two
rows, flips QuadMesh UVs for upright sprites, samples with nearest filtering, and
discards faint edge halos. Preserve that layout when replacing the atlas.

References were `assets/terrain/foliage.png` and the teammate's Parrot Point concept
island. Existing teammate props are also reused at scenic trail endpoints.

Exact generation prompt:

> Create a new reusable GROUND COVER SPRITE ATLAS for Holy Ship top-down pixel sailing game. Input images are style/palette references ONLY, do not recreate their island or trees. Transparent alpha background. Exactly four equal columns by two equal rows, eight isolated ground-level plant sprites centered within their own cell, generous transparent padding, all feet at 80 percent cell height. Top row left to right: small airy sage grass tuft; compact spreading dark teal jungle fern with six fronds; low sea-oat grass clump with pale straw seed heads; tiny cream and dusty coral wildflowers with olive leaves. Bottom row left to right: low tropical broadleaf monstera seedling; tiny mossy stone with miniature warm tan mushrooms; low muted lavender flowering shrub; small coastal succulent with dull blue green leaves. Match references' muted sage/olive/teal palette, warm sand highlights, restrained dark outlines, slightly elevated top-down 2D RPG perspective. Crisp chunky deliberate pixels and dithered clusters at a logical 32x32 sprite resolution enlarged nearest-neighbor. Small low vegetation, NOT big trees. Sparse readable silhouettes, no realistic fine detail, no gradients, no blurry edges, no ground tile, no shadows baked around sprites, no water, no backdrop, no text, no labels, no grid lines. Consistent equal 4x2 atlas layout and real transparent alpha between sprites. Save the generated PNG for integration into the project.

Exact transparency correction:

> Remove ONLY the white/off-white background from this 4-column 2-row pixel art plant sprite atlas. It must have actual alpha=0 transparency everywhere outside the eight plant silhouettes, not a pale backdrop or translucent white. Keep all eight pixel art sprites, exact grid layout, colors, dimensions, and positions unchanged. Solid opaque plant pixels, crisp edges, no surrounding ground patches. This is a game sprite texture that will be composited over dark green terrain; absolutely no white rectangle or haze behind any sprite. Output transparent PNG.

