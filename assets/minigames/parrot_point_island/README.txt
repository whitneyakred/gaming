HOLY SHIP! - PARROT POINT ART SET
Everything is at the island's pixel size: texture filter Nearest, scale 1.25 (same as island_art.tscn).

1_island_layers/  (768x768)
  parrot_point_1_ground.png   water, beaches, flower meadows, a sandy clearing at the perch and at every bush,
                              and one wandering footpath from the dock past all of them
  parrot_point_2_props.png    your trees/bushes/palms (frame-1 palm), hibiscus, fruit baskets, banana crates,
                              dropped fruit, peels, feathers. Fully on land, kept off the clearings and the path.
  parrot_point_3_dock.png     dock + rowboat (same spot as every island)
  parrot_point_full.png       all three together
  parrot_point_walkable_mask.png   white = land. New coastline -> re-trace the walls.
  Built round the scene's current markers, so none of them move:
    Parrot (0,-60)  MangoBush (-240,-40)  BananaBush (240,-30)  PapayaBush (0,-230)  MangoBush2 (150,110)  BananaBush2 (-150,120)
  The long headland to the north-east is the "point". Suggested spot for the freshwater spring the parrot
  leads you to: game (315, -293), right at its tip (bottom-centre of the spring frame ~20 px below that point).

2_parrot/
  parrot_perch_driftwood_52x50  driftwood branch in a little sand mound, rope lashing + flower lei + seed cup.
                               Base (24,46) -> on the Parrot marker. The bird sits on the right arm at (34,13).
  parrot_<state>_2f_32x46      the slim scarlet macaw, facing right (flip_h for left). Feet grip (14,31):
                               frame top-left = marker + (-4,-64) puts it on the perch.
     idle (bob + tail sway) | squawk (beak open, head up) | happy (wing flap + heart) | angry (crest up, shakes, anger mark)
  parrot.png                   single still frame

3_fruit_plants/   (the FruitBush nodes draw these instead of circles)
  mango_bush_*      (unchanged - the one you liked)
  banana_plant_*    short banana palm, hands of upward-curving bananas + purple bud. picked = one hand left
  papaya_tree_*     round tree, papayas hanging under the canopy
  each: _full, _picked, _shake_3f (play when E picks). Anchor: bottom-centre of the image sits 8 px below the marker.

4_ui_and_icons/
  speech_bubble_scroll_1/2/3slot  the order bubble: a scroll note matching the inventory bar (rolled edge, dashed
                                  slots, pink scribbles, curled corner) with a macaw feather where the crab sits
  speech_bubble_scroll_9slice     NinePatch version (margins L8 R8 T6 B13), + _slot_17x17 and _feather_overlay
  digit_0-9_3x5 (brown, like the inventory numbers) at slot+(2,2), order_icon_* (11x11) at slot+(5,5)
  speech_bubble_example(_3).png   filled examples - see speech_bubble_README.txt
  icon_mango / icon_banana / icon_papaya / icon_fresh_water (16x16) -> ItemData.icon for those items

5_props/
  freshwater_spring_3f_64x48 (onsen-style rock pool: bamboo spout, splash, steam drifting up) + freshwater_spring, fruit_basket, banana_crate, hibiscus_bush,
  mango_dropped, banana_peel, feather_red, feather_blue
source/   the scripts that made all of this
