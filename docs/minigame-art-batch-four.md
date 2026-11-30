# Timber Isle and Coconut Squall effects

Generated with built-in imagegen and saved to
`assets/minigames/timber_squall/effects_atlas.png`. The 4-by-2 atlas contains four
wood-chip frames followed by four coconut dust/husk impact frames. The original
transparent output is retained; Godot caps its imported size at 1024 pixels and
draws with nearest filtering.

Timber Isle reuses the current tree/stump atlas, adding chips on successful chops,
chop/felling sounds and a miss swish. Reduced Motion disables shaking and frame
cycling while preserving the timing meter's gameplay movement.

Coconut Squall reuses the whole/split coconut sprites and adds impact puffs plus
a soft hollow impact sound. At most eight 0.4-second impact records exist, with
sound triggers limited to one per 0.15 seconds. Reduced Motion freezes decorative
frames. Falling coconut motion and warning shadows still communicate hazards.
No extra trees, scenery, physics objects, network messages or dependencies.

Validation: Compatibility-rendered integration passed 324 checks, including a
successful chop and a coconut landing. Screenshots are under output/clearing-*.png.

## Prompt

Production pixel-art effect atlas for Holy Ship cozy top-down island game. Match muted earthy ochre, tan, sage and warm dark brown pixel palette of existing tree and coconut sprites. EXACT 4 columns by2 rows of equal square cells on wide2:1 canvas. Actual transparent alpha background, no grid or text. TOP ROW: four consecutive animation frames of small wood chips bursting from a chopped trunk, compact first then scattering out and falling; only 5 to7 angular woody chips, no trunk or tool. BOTTOM ROW: four consecutive animation frames of a coconut impact puff, cream-tan sandy dust with three small dark brown husk fragments, compact then expanding then fading. Frame centers fixed, generous transparent padding; sprite fills40% in first frame growing to75% last. Hard square low-resolution pixel clusters, no smooth gradients, no realistic rendering. No trees, scenery, whole coconuts, islands, people, labels.

Correction: Preserve pixel style and earth palette. Exactly four columns and two
rows, every sprite inside its cell with 18% transparent margins. Shrink bottom
dust to at most 60% cell width/height, remove smooth halos, use hard cream/tan
pixel clusters and brown husk fragments with no connecting pixels between cells.
