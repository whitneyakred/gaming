HOLY SHIP! - TREASURE ISLAND ART SET

All art is drawn at the island's pixel size: in Godot use texture filter Nearest and Sprite2D scale 1.25,
the same as the island Sprite2D in scenes/islands/treasure_island.tscn.

1_island_layers/  (768x768, same canvas as island_large.png)
  treasure_island_1_ground.png    water, sand, grass (no props)
  treasure_island_2_props.png     palms (frame 1 of your palm design), trees, shore rocks, crabs, wreck, landmarks
                                  everything sits fully on land except the shipwreck, which is beached half in the water on purpose
  treasure_island_3_dock.png      dock + rowboat, same spot as every island (player start / rowboat markers unchanged)
  treasure_island_full.png        all three layers together
  treasure_island_walkable_mask.png   white = land. New coastline, so IslandBoundary needs re-tracing from this.
  treasure_spots_overlay.png      the 16 suggested dig spots below, drawn on the island

  Suggested TreasureSpots marker positions (game coordinates, island centred at 0,0, scale 1.25):
Spot1: Vector2(0.0, -67.5)
Spot2: Vector2(340.0, 248.8)
Spot3: Vector2(-380.0, -247.5)
Spot4: Vector2(-177.5, 228.8)
Spot5: Vector2(-120.0, -303.8)
Spot6: Vector2(83.8, 183.8)
Spot7: Vector2(-256.2, -18.8)
Spot8: Vector2(157.5, -271.2)
Spot9: Vector2(260.0, 21.2)
Spot10: Vector2(-66.2, 93.8)
Spot11: Vector2(-147.5, -141.2)
Spot12: Vector2(-276.2, -365.0)
Spot13: Vector2(11.2, -225.0)
Spot14: Vector2(110.0, 35.0)
Spot15: Vector2(226.2, 160.0)
Spot16: Vector2(-360.0, -110.0)

  No cliffs on this island, so the Cliffs polygons from island_large aren't needed.
  Solid props to give collision: shipwreck, lookout_rocks, dead_tree, tree trunks, signpost.

2_props/   individual landmark + decor sprites (also placed in the props layer)
  shipwreck, lookout_rocks (has a scratched X: a red herring), dead_tree, pirate_flag, signpost,
  shovel, skull_bones, barrel_buried, crate_broken, driftwood_planks, sand_rock_1-3,
  old_hole_sand_1-2 / old_hole_grass_1-2 (old filled-in digs, decoration)

3_gameplay/
  dig_hole_sand_1-3, dig_hole_grass_1-3   (22x14)  replaces the brown oval in _add_dig_mark()
  dig_burst_sand / dig_burst_grass        4 frames, 28x24 each, play once on every dig
  chest_buried                            chest poking out of the sand (the moment you hit it)
  chest_closed, chest_open                (26x26)
  chest_open_4f_26x26                     4-frame lid-opening animation
  coin, coin_spin_6f_10x10, coin_pile     for the "N coins collected!" pop-up
  sparkle_4f_9x9                          twinkle over the open chest / coins
  heat_1_freezing ... heat_6_burning      (14x22) thermometer for the hot/cold readout; heat_all_6f is all six in a strip

source/   the Python scripts that generated everything (re-run to tweak)
