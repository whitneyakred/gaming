# Painted generated islands

Generated islands now use Whitney's island art direction: her palette, her pixel scale and her four painted island packs (tiki ruins, crab cove, treasure island, parrot point). Islands are still generated from the world seed, so shapes, sizes, habitats, paths and prop layouts differ every voyage.

![In-game views of generated islands](previews/painted-islands.png)

## Terrain look

- `shaders/island_land.gdshader` draws each island's land with a single mesh: a wide peach beach with darker patches, a mottled three-green meadow with specks and small "+" flowers, and the minigame clearing. The colors are exact swatches from the island paintings. Tones meet with 50% checker dithering, as in the paintings.
- The ground uses the painted art's pixel size: 1.25 world pixels, the same scale as the minigame sprites and props.
- `shaders/island_shore.gdshader`: stepped shallow-water bands (`#9EBBD2` → `#749EBE` → `#5F84A8` → `#4E5C95`) with a pale wave line on the sand. The bands dither out into the ocean.
- `shaders/island_trail.gdshader`: worn dirt paths with dithered edges. Paths fade out where they reach the clearing.
- Each of the five habitats changes blotch density, flowers, rocks and beach width. Colors stay in the palette.
- `assets/terrain/island_materials.png` and `shaders/island_ground.gdshader` are no longer used by generated islands. They are kept for reference.

## Minigame clearings

`IslandHabitat.FLOORS` / `SCENE_FLOORS` give every minigame a floor:

| Floor | Minigames |
| --- | --- |
| Mottled sand | Treasure Island, Crab Cove, Turtle Beach, Seagull Roost, Cannon Cove, Coconut Squall, Quicksand Flats |
| Paved ruins (cracked stone, moss in the mortar) | Tiki Totems; darker at Skull Rock; purple-gray with blue puddles at Slippery Rocks |
| Packed dirt | Smuggler's Den, Powder Keg Point |
| Meadow / flower meadow | Parrot Point, Coconut Island, Timber Isle / Bee Hive Hill |
| Dark forest floor | Firefly Hollow, Overgrown Isle |
| Marsh with rimmed pools | Mosquito Marsh |

The clearing is a soft, lopsided shape (`IslandGround.clearing_norm` / `clearing_edge`, mirrored in the land and trail shaders). Each seed stretches its sides by different amounts and adds a slow wobble. Every term only grows the shape outward from a core that already covers the 1,120 × 920 physics arena, so the play area is always on the floor. Past the edge, the floor breaks into patches that thin out into the meadow.

## Props (`IslandDecor`)

Each island is dressed from its minigame's kit (`IslandDecor.KITS`):

- Low props inside the play area that can't be mistaken for gameplay objects (shells, rubble, roots, feathers).
- Themed set pieces between the arena and the clearing edge, such as torches and totems around the tiki court, nets and traps at Crab Cove, and the signpost and flag at Treasure Island.
- Landmarks elsewhere on the island: the shipwreck (Treasure Island and Smuggler's Den only), Claw Rock, ruin walls, lookout rocks, the dead tree and the spring.
- Rocks in the shallows, beach debris and themed scatter across the meadow.

Props that would read as gameplay are left out, for example torches at Mosquito Marsh, barrels at Powder Keg Point, crates at Smuggler's Den and dig holes at Treasure Island.

Scale tiers use whole multiples of the art pixel, so pixels stay square next to the 120–170px trees:

- 3×: shipwreck, Claw Rock, lookout rocks, long ruin wall
- 2×: set pieces
- 1.25×: small ground bits, and everything inside the arena

Placement is presentation only. Every client places the same props from the island seed. No prop is sent over the network or saved. Tall props get small `PropCollision` circles (wide pieces get a row of them) and join the foliage depth sort. Props avoid trails, harvestable plants, the dock and the arena rectangle. Each world has about 6,800 prop sprites, roughly 225 per island.

## Rough coastlines (layout version 3)

New voyages use `WorldLayout.VERSION = 3`. `GeneratedIsland.rough_outline` uses 168 vertices and adds 1–3 coves, 1–3 headlands and a smoothed random edge on top of the version 2 lobes. The outline is still radial (star-shaped), so collision, swimming and the map outline work unchanged.

Version 2 saves keep their smooth 96-vertex coastlines. Snapshot validation accepts layout versions 1, 2 and 3. Clients built before this change reject version 3 worlds, so host and guests need the same build.

The trail routing grid now covers the larger headlands. On version 3 coasts only, a trail takes the closest reachable route when trees wall one off. Version 2 routes are unchanged, because berry bushes spawn at route ends.

## Validation

Godot 4.7.2, Compatibility renderer, on this branch:

| Suite | Result |
| --- | --- |
| Generated islands | 6,379 checks, 0 failures (includes "version 2 saves keep their smooth coastlines") |
| Island habitat | 40,183 checks, 0 failures |
| Foliage | 3,312 checks, 0 failures |
| Island totems | 370 checks, 0 failures |
| World interactions | 32 checks, 0 failures |
| Network responsiveness | 86 checks, 0 failures |
| Menu flow | 70 checks, 0 failures |
| Survival | 84 checks, 0 failures |
| Generated world save | 12 checks, 0 failures |
| Minigame art (all 19, play area inside the clearing) | 353 checks, 0 failures |
| Island minigames | 0 failures |

`island_minigames` once reported two timing-sensitive failures (the Turtle Beach crab chase and the Smuggler's Den guard view) during a heavily loaded back-to-back run. It passed on two repeat runs, as did the unmodified branch.

`island_collision` (cannot find `MapState` and the ship) and `prop_polish` (one objective auto-finish check) fail identically on the branch without these changes, so those failures are unrelated. `survival` prints the same harmless script errors on both and passes.

Not yet measured: browser and phone frame rate with the added props.
