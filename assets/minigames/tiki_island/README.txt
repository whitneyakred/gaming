HOLY SHIP! - TIKI TOTEMS ART SET  (ruins version)
Everything is at the island's pixel size: texture filter Nearest, scale 1.25 (same as island_art.tscn).

1_island_layers/  (768x768)
  tiki_totems_1_ground.png   water, beaches, jungle floor, the ruined stone courtyard (ragged edge, grass
                             growing through), the tiki's rounded platform, and sunken stepping stones up from the dock
  tiki_totems_2_props.png    jungle trees + bushes, beach palms (your frame-1 palm), torches, totem poles, stone heads,
                             pillars, fallen blocks, rubble, wall stubs, roots. Everything sits fully on land, off the paving.
  tiki_totems_3_dock.png     dock + rowboat (same spot as every island)
  tiki_totems_full.png       all three together
  tiki_totems_walkable_mask.png   white = land. New coastline -> re-trace the walls.
  The courtyard is built round the scene's current markers, so they don't move:
    Tiki (0, -170)   Tile1 (-50,-50)  Tile2 (50,-50)  Tile3 (-50,50)  Tile4 (50,50)

2_tiles/   51x51 each (= tile_size 64 / 1.25), centred on the Tile marker. Weathered: chipped corners, moss, cracks.
  tile_<n>_<glyph>_<state>.png   states: dormant / lit / correct / wrong
  Glyph and colour follow tile_colors in tiki_totems.gd, in order:
    1 flame (red)  2 wave (blue)  3 sun (yellow)  4 leaf (green)  5 moon (purple)  6 fish (orange)
  With 4 tiles the game uses 1-4; 5 and 6 are ready if you add more tiles.
  *_all_states_4f_51x51.png has the four states in one strip, same order.
  tiki_totems_play_preview.gif shows a round playing out.

3_tiki_head/   64x86, carving base at (32, 80) -> put that on the Tiki marker
  idle (player's turn, eyes dark) | watching (pattern playing, gold eyes) | angry (wrong step) | treasure (done, mouth full of gold)

4_props/
  tiki_torch_3f_16x42 (flicker) + tiki_torch, torch_glow_overlay_40x40 (optional soft glow)
  totem_pole_wood / _stone, stone_pillar / _broken, stone_head, offering_bowl, jungle_vines,
  ruin_fallen_blocks, ruin_rubble, ruin_wall_stub_short / _long, tree_roots
  Torches, pillars, totems, wall stubs and stone heads should get small collision at their base.
source/   the scripts that made all of this
