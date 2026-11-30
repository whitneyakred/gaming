# Turtle Beach and Firefly Hollow art

Generated with the built-in imagegen tool. Original transparent outputs are saved
as `assets/minigames/turtle_beach/gameplay_atlas.png` and
`assets/minigames/firefly_hollow/gameplay_atlas.png`. Imports cap each atlas at
1024 pixels wide; the shared renderer samples equal 4-by-2 cells with nearest filtering.

Turtle Beach uses full/empty nests, two sea-ripple frames and four hatchling crawl
frames. Hatchlings face their existing destinations. Crabs reuse the teammate's
Crab Cove coral scuttle/panic strips. Hatch and rescue cues play on the Effects bus;
scaring several crabs together produces at most one swish per quarter-second.

Firefly Hollow uses two dark and two lit wingbeat frames, empty/full jar sprites,
and two capture-sparkle frames. The private glow-jar counter uses the full jar icon.
The existing darkness and catchable blink windows remain unchanged. Capture effects
have one reusable timed slot; repeated net inputs rate-limit the swish sound.

Reduced Motion freezes decorative animation frames. Gameplay movement and firefly
blink timing remain necessary challenge cues. No new lights, physics bodies,
vegetation, network messages, save fields or dependencies were added. Textures and
short synthesized sounds use the existing caches and Effects volume control.

## Generation prompts

### Turtle Beach

Use case: stylized-concept. Create a production pixel-art sprite atlas for Holy Ship, a cozy top-down 2D sailing survival game. Match the earthy muted olive, ochre, warm cream, dark brown outlines and chunky square pixels of the provided game art context. Transparent background, no text or grid. EXACT layout: 4 columns by 2 rows, eight equal square cells, wide 2:1 canvas. Each sprite centered with generous identical padding, no overlap between cells. TOP ROW: cell 0 shallow sandy turtle nest with three cream eggs; cell 1 same nest with cracked empty eggshells; cell 2 small oval turquoise sea ripple, first frame; cell 3 same ripple expanding, second frame. BOTTOM ROW: four consecutive crawl-animation frames of the SAME baby sea turtle viewed directly overhead, head pointing straight UP, olive segmented shell, sage flippers, dark tiny eyes. Body center and scale identical in all four cells, alternate flippers extended and tucked. Each turtle fills about 65% of its cell. Nests fill 75%, ripple 70%. Crisp low-resolution pixel clusters, limited palette, no gradients or realistic rendering, no scenery or islands. Actual transparent alpha.

### Firefly Hollow

Use case: stylized-concept. Production pixel-art sprite atlas for Holy Ship top-down cozy sailing survival game. Earthy muted dark brown outlines, sage and olive green, ochre, warm cream highlights; match existing chunky pixel game sprites. Transparent alpha background. EXACT eight equal square cells, 4 columns by 2 rows, wide 2:1 canvas. No text, grids, labels or scenery. TOP ROW: 0 tiny firefly dark abdomen wings raised; 1 identical dark firefly wings spread; 2 same firefly glowing pale yellow-green abdomen wings raised; 3 same glowing firefly wings spread. All face up, body centers and scales identical, around60% cell height. BOTTOM ROW: 4 small clear glass collecting jar with cork and twine, empty; 5 identical jar containing luminous yellow-green fireflies, full; 6 delicate small cluster of four warm yellow-green pixel sparkles, compact; 7 same sparkles spreading out and fading, capture animation second frame. Jars occupy70% cell height. Hard square pixel clusters, no smooth gradients or realistic shading. Glow indicated with stepped pixel-color bands, no blurry halos. Generous transparent margins and each object isolated inside its own cell.

## Validation

- All 19 minigames: zero gameplay failures.
- Compatibility-rendered integration: 314 checks, zero failures.
- Reviewed voyage screenshots with live hatchlings, crab, lit/dark fireflies and capture effect.
- Enable Settings > Comfort > Show developer tools (host / solo), then select either game marked [new art] in Dev tools.
