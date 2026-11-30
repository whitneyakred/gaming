# Skull Rock Ruins and Overgrown Isle

Built-in imagegen produced two 4-by-2 atlases at `assets/minigames/skull_rock/gameplay_atlas.png` and `assets/minigames/overgrown_isle/gameplay_atlas.png`. Original generated files remain in the Codex image output folder. Godot imports are capped at 1024 pixels with nearest filtering. Tile UVs sample inside the painted edges to exclude atlas padding.

Skull Rock uses mossy stone floors/walls, pushable boulders, dormant/pressed plates, a reset stone and full/empty idol pedestals. Pressed plates retain a visible green rim under the boulder. The gate retracts over 0.35 seconds; Reduced Motion completes the reveal immediately and freezes the idol glint. Successful pushes/reset, gate opening and idol collection trigger short cached Effects-bus sounds.

Overgrown Isle retains its generated maze and darkness rules. Leafy walls follow the existing collision rectangles, with dirt paths and an entrance mat. Its three-frame compass glints at 3 fps, has its own challenge-inventory icon, and gives a short pickup sparkle/chime. Reduced Motion freezes decorative frame cycling.

Static floors/walls have separate CanvasItems so their draw commands are retained rather than rebuilt every frame. No extra scenery, collision objects, network messages or dependencies. Challenge inventory, rewards and host/guest boundaries are unchanged.

Validation: Godot parser/import; all 19 minigame gameplay tests; Compatibility-rendered integration: 328 checks, zero failures, including covered plates/gate reveal and visible compass before pickup. Rendered screenshots inspected for alignment and transparency. Temporary screenshots/scripts remain ignored under output/.

## Generation prompts

### Skull Rock

Production pixel-art sprite atlas for Holy Ship top-down cozy sailing survival game. Match muted mossy sage greens, warm gray stone, brown outlines and ochre gold of existing island sprites. Crisp square pixel clusters, no realism/gradients. Actual transparent alpha. EXACT4 columns by2 rows equal square cells on2:1canvas. TOP ROW: 0 square weathered flat flagstone floor tile fully opaque filling cell seamless edges; 1 squat rounded pushable stone boulder on transparent background, visible top moss patches; 2 square stone pressure plate with dull ochre inset rune; 3 SAME plate pressed with pale green lit inset. BOTTOM ROW: 4 carved skull reset stone on low plinth, cream stone skull simple eye sockets; 5 squat gold idol on a gray stone pedestal; 6 identical empty pedestal after idol taken; 7 repeating top-down masonry wall tile filling square cell opaque, muted dark gray mossy stone. Objects in cells1-6 centered,80% cell size with clear transparent margins, no overlap, no text, no extra islands or scenery.

Correction: Remove ALL white backgrounds, grid lines and soft shadows from this sprite atlas to real transparent alpha. Preserve exact 4 columns by 2 rows layout and all eight pixel art objects, same positioning. Top-left floor and bottom-right wall tiles must remain fully opaque square stone tiles filling their complete cell edge-to-edge; remove their white borders by extending stone to cell edges. All other six cells must be fully transparent outside their pixel art object silhouette. No white mattes, no shadows, no labels. Keep crisp pixel art.

### Overgrown Isle

Holy Ship top-down cozy pixel-art island game production atlas. Muted earthy sage/olive dark jungle greens, warm tan dirt, brown outlines and brass/cream. EXACT4columns by2rows eight equal square cells on2:1canvas. Actual transparent alpha, no grid or labels. TOP ROW: 0 square packed jungle dirt floor tile fully opaque fills cell with subtle small leaf litter; 1 square dense leafy hedge canopy tile fully opaque fills cell, small readable square pixel leaves, tileable all edges; 2 same hedge tile with slightly different leaves same density and palette; 3 small woven tan entry mat with two low stone corner markers, isolated transparent. BOTTOM ROW: 4 small round brass compass facing viewer from above, cream face red needle pointing up; 5 SAME compass with tiny pixel glint top-left; 6 SAME compass with glint top-right; 7 tiny cluster of four brass/cream collection sparkles. Objects3-7 centered occupy70% cell square with margins. Crisp low-resolution pixel clusters, no smooth glows or gradients, no scenery/trees beyond specified maze tiles, no text.

