# Final island artwork pass

November 30, 2026. All 19 minigames and the four quest islands are covered. Coconut Island keeps its existing trees and coconuts by request. No remaining art checklist items.

## Assets and provenance

Generated using the built-in imagegen tool, copied unchanged (including alpha) into these project paths. Godot import size is capped at 1024 pixels; sprites use the game's nearest filtering. Four atlases, eight cells each:

- `assets/minigames/smugglers_den/gameplay_atlas.png`: down/up/left/right guard, crate, closed/open chest, alert marker.
- `assets/minigames/powder_keg_point/gameplay_atlas.png`: idle/lit/lit/broken barrel; three blast frames; stamp-out smoke.
- `assets/minigames/cannon_cove/gameplay_atlas.png`: idle/firing cannon, intact/damaged/sunk raft, cannonball, two splash frames.
- `assets/minigames/quest_islands/gameplay_atlas.png`: dormant/lit seal, empty pedestal, gate, unlit/two lit beacon states, stone floor.

The original generated images remain in the Codex generated_images folder. No new dependencies or external audio libraries. Sounds use the existing cached ActionAudio synthesis and Effects bus.

## Integration

Smugglers keep their original routes, vision cones, cover and catch rules. Directional guard sprites face the actual look direction, with a small walking bob and a static alert marker. The crate silhouette follows its existing cover collider. Chest artwork changes when loot is taken/returned.

Powder kegs retain their fuse, stamp, reward and loss logic. A steady time bar replaces the flashing warning arc; the fuse sprite animates, exploded barrels become debris, and smoke clears after stamping. Blast sound triggers are capped at one per 0.12 seconds so simultaneous blasts cannot pile up voices.

Cannon Cove keeps aim, power, range, hit and reward rules. The cannon rotates with aim, briefly recoils/fires, rafts change to damaged and sunk states, and shots use ball/splash art. The embedded game reuses the existing ocean shader for a small presentation-only target basin beneath the raft lanes, replacing the misleading appearance of floating on sand. No collision or swimming changes. The cannonball challenge counter now has an icon; gunpowder uses its keg icon.

Sanctuary seals retain Roman-numeral order labels and metal-specific coloring; pedestals reuse the voyage key icons and show empty when the key is away. Paradise retains the exact blocked-path rectangles, adds a gate and stone court, and lights the beacon on completion. Nearby progress transitions play a short cue from existing quest signals, without new packets. Loading an already-completed state is silent.

Reduced Motion freezes guard bob, fuse/beacon frames, raft bob and water animation, disables recoil and uses static fading impact art. Aiming, projectile flight and sinking status still communicate gameplay. Static foundations keep their draw commands; only the completed nearby beacon requests animation redraws (4 fps). No new random vegetation, whole-island paintings, resource objects or network messages.

## Validation

- Godot parser/import and Compatibility renderer.
- All 19 minigame gameplay tests: zero failures.
- Rendered art integration: 357 checks, zero failures. Includes all 19 approved art statuses, stamp/blast, cannon hit and returned-loot transitions; screenshots of all four quest islands, including closed/unlit and open/lit Paradise.
- Paradise journey: 496 checks, zero failures; seals/keys/gate/collision/completion/save behavior preserved.
- Local co-op minigame regression: host 12 and guest 9 checks, zero failures.
- Temporary captures and scripts remain ignored under `output/`.

## Exact generation prompts

### Smuggler's Den

Holy Ship cozy top-down 2D game pixel-art sprite atlas, muted earthy brown, ochre, sage, cream and faded burgundy; crisp chunky pixels, dark brown outlines, same scale/readability as a 32 pixel RPG character. EXACT 4 columns by 2 rows, eight equal square cells in 2:1 canvas. Real transparent alpha around each isolated sprite, no background, grid, shadows, labels, scenery. Top row: 0 small friendly pirate guard facing down toward viewer, burgundy bandana, cream shirt and dark trousers; 1 exact same pirate facing up away; 2 same pirate facing left; 3 same pirate facing right. Bottom row: 4 square wooden shipping crate with crossed slats viewed from above; 5 closed brown brass-banded treasure chest; 6 same chest open with empty dark interior; 7 small ochre exclamation alert symbol made from chunky pixels. Every sprite centered in its equal cell, with 15 percent clear transparent padding on all sides. No weapons, text or scene. Guards full body, all matching proportions.

### Powder Keg Point

Production pixel art sprite atlas for Holy Ship cozy top-down island sailing game. Match muted warm brown wood, dull iron, ochre fire, cream smoke and mossy earth palette; crisp hard square pixels, no gradients. Real transparent alpha, isolated sprites, NO backdrop/grid/labels/shadows. EXACT4 columns by2rows equal square cells on2:1canvas. TOP ROW:0 upright small brown iron-banded powder barrel viewed from above at RPG angle, short unlit fuse on top;1 same barrel fuse burning with tiny orange spark;2 exact same burning barrel second spark animation frame;3 exploded charred barrel remains, dark staves scattered in a small compact cluster. BOTTOM ROW:4 compact ochre/cream explosion puff first frame;5 same expanding puff second frame;6 same fading gray-brown smoke third frame;7 tiny pale gray stamp-out smoke puff. Every object centered in its cell with 18 percent transparent margins, identical barrel anchor/scale in cells0-2. Barrel silhouette 64percent cell. No scenery or island.

Correction: Preserve this EXACT4columns2rows eight equal square-cell pixel sprite atlas, true transparent alpha. Keep top row barrels unchanged. In bottom row SHRINK every explosion and smoke sprite to fit within central60percent of its own cell, at least20percent clear padding all sides; remove all stray particle/halo pixels outside these bounds. No clipping at canvas or cell edges. Hard crisp pixel-art puffs only, no blurred halos. No other changes.

### Cannon Cove

Holy Ship cozy top-down pixel-art game sprite atlas. Crisp square pixel clusters, dark brown outlines, muted warm wood, charcoal iron, cream and dusty red, desaturated teal water. EXACT 4columns by2rows equal square cells on 2:1canvas. Real transparent alpha, isolated sprites with 15percent margin, no backdrop/grid/labels/scenery/soft shadows. TOP ROW:0 short iron shore cannon on squat wooden wheeled carriage seen FROM ABOVE barrel points straight UP, rear pivot centered in cell and muzzle near upper margin;1 same cannon firing tiny ochre muzzle flash straight up, same size and rear pivot;2 small horizontal wooden log target raft with short mast and cream/dusty-red round bullseye sail viewed from above at slight RPG angle;3 same raft damaged with split planks and torn target sail. BOTTOM ROW:4 same raft almost sunk with only broken floating planks remaining;5 single small round charcoal cannonball with square gray highlight;6 small teal-white water splash crown first impact frame;7 same splash wider flattened ripple second frame. Each sprite entirely inside equal cell. No text.

### Quest islands

Holy Ship top-down cozy pixel-art island game: ancient sanctuary props sprite atlas. Muted mossy sage, warm gray stone, ochre brass, cream light; crisp low-resolution square pixel clusters and dark brown outlines. EXACT4columns by2rows eight equal square cells on2:1canvas. True transparent alpha, isolated objects, no background/grid/text/labels/soft shadows. TOP ROW:0 round gray stone ground seal with dark inset circular rune, unlit;1 identical stone seal with softly colored pale cream rune lit using solid pixel colors;2 squat square gray stone key pedestal with empty flat top;3 low wide wooden barred gate between two short mossy stone posts, no overhead arch, viewed top-down RPG angle. BOTTOM ROW:4 squat stone beacon basin on plinth, empty dark bowl;5 identical beacon basin holding compact gold-cream magical flame;6 exact same lit beacon flame second animation frame;7 square mossy flagstone floor tile, FULLY OPAQUE fills entire cell edge to edge, seamless texture. All sprites0-6 centered with15percent clear transparent margins. No keys, trees, island, people or other objects.

Correction: Remove white background and soft shadows completely to real transparent alpha. Preserve this exact 4column2row equal-cell atlas and pixel art props, same positioning. Seven isolated props in cells0-6 must have fully transparent backgrounds outside silhouette, not white or checkerboard. Cell7 bottom-right floor stone tile stays opaque edge-to-edge. No grid lines. All other pixels unchanged, no new props.

