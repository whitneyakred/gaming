# Seagull Roost, Quicksand Flats and Slippery Rocks

Generated with the built-in imagegen tool. Final transparent PNG atlases live at
`assets/minigames/seagull_roost/gameplay_atlas.png`,
`assets/minigames/quicksand_flats/gameplay_atlas.png`, and
`assets/minigames/slippery_rocks/gameplay_atlas.png`.
Each uses eight equal cells (4 by 2), nearest filtering and a 1024-pixel import cap.

- Seagull Roost: empty rack plus individually counted fish; four wingbeats,
  carried fish, a short feather puff and shoo sound. The rack visibly depletes.
- Quicksand Flats: unknown sand, revealed footprints and animated quicksand;
  stepping stone, closed/open chest and sinking dust. Unknown cells always use
  the same image; the artwork never exposes the hidden safe path.
- Slippery Rocks: four wet-slate glint frames, boulders, entry mat and chest states.
  Sliding and opening the chest use short action sounds.

Puzzle geometry, collision, rewards and timing remain unchanged. No new scenery
or physics objects. Reduced Motion freezes decorative frame animation. Effects
use cached textures/sounds and at most one timed feather puff per game.

## Voyage audio

Shore entry is -12 dB, down from -3 dB. Plank impact retains -3 dB. Guests choose
the impact mix using the existing validated traversal phase in the snapshot;
no protocol or packet fields were added. A delayed snapshot after the impact
phase can use the quieter mix, while splash serials still prevent duplicates.

Crafting plays two soft workbench taps and a short completion note only after
the existing authoritative success feedback. Host/solo and guest share that path.
Other crew feedback and failed crafts stay silent. One reusable local Effects
voice per inventory service bounds allocations; no new RPCs or dependencies.

## Validation

- All 19 minigames passed the gameplay regression.
- Rendered art integration: 318 checks, zero failures.
- Crafting/durability suite covers successful and failed crafts plus local/remote
  feedback audio filtering.
- Swimming integration checks shore/plank volumes and one splash per transition.

## Generation prompts

### Seagull Roost

Production pixel-art atlas for Holy Ship top-down sailing game. Muted earthy brown outlines, cream, sage and ochre; chunky crisp square pixels, small readable sprites matching prior turtle and hive artwork. Actual transparent alpha. EXACT 4 columns 2 rows equal square cells on 2:1 canvas. No text, grid or scenery. Top row: 0 empty wooden fish-drying rack with two posts and horizontal rope viewed three-quarter top down, 1 single hanging dried fish facing down, 2 small feather puff, 3 same feather puff dissipating. Bottom row: four consecutive wingbeat frames of same cream seagull viewed overhead, head up, wings up/out/down/out. Identical body center, scale, ochre beak and dark wing tips. Rack fits 85% cell width and65% height, fish50% height, gull80% width with transparent margin. No fish painted into rack; game attaches individual fish. No realism, gradients, islands, labels.

### Quicksand Flats

Holy Ship top-down cozy island game pixel-art atlas. Earthy muted ochre tan sandy colors, warm brown outlines, chunky square pixel clusters, no smooth gradients. Actual transparent alpha background. EXACT 4 columns by2 rows equal square cells,2:1 canvas, no grid/text. Top row: 0 square sand ground tile, filling entire cell with subtle grain and no border; 1 same sand tile with two clear dark footprints in center; 2 same sand tile with dark quicksand swirl clockwise first frame; 3 same tile quicksand swirl rotated second frame. Bottom row: 4 small pale flat stepping stone isolated centered; 5 wooden brass-banded treasure chest closed; 6 SAME chest open showing gold; 7 small sand dust puff. Bottom objects65-80% cell size with generous transparent padding. Top tiles fully opaque seamless edges, identical base sand palette so safe and unsafe unknown tiles indistinguishable until revealed. Crisp low-resolution pixel style matching prior turtle nests and beehives, no other scenery.

### Slippery Rocks

Holy Ship cozy top-down sailing game pixel-art atlas. Muted blue-gray slate, sage moss, earthy brown outlines and warm ochre rope, chunky crisp square pixels matching existing island artwork. Actual transparent alpha. EXACT 4 columns by2 rows equal square cells on2:1canvas, no text/grid. Top row: 0 square wet flat slate ground tile fully filling cell subtle pale turquoise glint; 1 same tile glint shifted slightly animation frame2; 2 same tile glint shifted frame3; 3 same tile glint shifted frame4. Identical seamless edges, no raised walls or objects on tiles. Bottom row: 4 rounded mossy gray boulder viewed three-quarter top-down, 5 square woven coarse rope entry mat, 6 wooden brass-banded treasure chest closed, 7 same chest opened with gold. Bottom objects centered occupy75% cell dimensions generous transparent margins. No background terrain, islands or decorations. Pixel clusters not realistic shading or smooth gradients.

Correction prompt: Preserve style, transparency, palette and subject designs.
Exactly four equal-width columns and two equal-height rows, eight square cells
on a 2:1 canvas. Four full-cell wet-slate frames above; boulder, mat, closed chest,
open chest below with 10% margins. Remove the extra fifth top tile; no labels/grid.
