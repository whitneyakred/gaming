HOLY SHIP! - CRAB COVE ART SET
Everything is at the island's pixel size: texture filter Nearest, scale 1.25 (same as island_art.tscn).

1_island_layers/  (768x768)
  crab_cove_1_ground.png   water, sand, tide pools, grass
  crab_cove_2_props.png    palms (your frame-1 palm), trees, Claw Rock, net, traps, burrows,
                           tide-pool rocks, starfish, shells, seaweed. Everything sits fully on land.
  crab_cove_3_dock.png     dock + rowboat (same spot as every island)
  crab_cove_full.png       all three together
  crab_cove_walkable_mask.png   white = land (tide pools are cut out). New coastline -> re-trace the walls.
  The pen clearing is kept open at the Pen marker's current spot: game (0, -170). Leave the marker there.

  Crab spawns checked against the new island (game coords):
  Spawn1: Vector2(-250, 40)   (keep)
  Spawn2: Vector2(-140, -40)   (keep)
  Spawn3: Vector2(170, -10)   (keep)
  Spawn4: Vector2(178, 34)   (moved)
  Spawn5: Vector2(-60, 120)   (keep)
  Spawn6: Vector2(90, 150)   (keep)

2_crabs/   26x22 frames, crab centred in the frame
  crab_<colour>_idle_2f      standing, claws snipping (wander / penned)
  crab_<colour>_scuttle_4f   walking (play when velocity > 0)
  crab_<colour>_panic_4f     claws up, sweating (play while fleeing the player)
  colours: pink (matches the crabs already on your islands), coral, blue - mix them per crab for variety
  crab_pink / crab_coral / crab_blue   single still frames
  icon_crab_meat_16x16       inventory icon for the crab_meat item (ItemData.icon)

3_pen/
Pen sprites are 112x98. The pen rectangle (pen_size 120x90 in game = 96x72 art px) runs from
pixel (8,18) to (104,90), so its centre is at (56,54).
Put all three on the Pen marker with offset so that centre lands on the marker, scale 1.25.
Draw order: pen_1_floor (z below crabs), pen_2_fence_back (below crabs), pen_3_fence_front (above crabs).

4_props/   every decor piece on its own (claw_rock is the landmark; give it collision)
source/    the scripts that made all of this
