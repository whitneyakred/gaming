# Minigame art batch one

Bee Hive Hill and Mosquito Marsh now use generated pixel-art gameplay atlases,
with earthy outlines and muted colors matched to the existing island sprites.
The imagegen tool produced transparent 4-by-2 sheets from the existing art references.
Original generated PNGs are retained in assets/minigames/<game>/gameplay_atlas.png.
Godot imports limit each sheet to 1024 pixels; nearest filtering preserves crisp edges.

## Frame layout (left to right, top to bottom)

- Bee Hive Hill: full hive, robbed hive, honey jar, spare honeycomb;
  four bee wingbeat frames. Honeycomb is available but not used.
- Mosquito Marsh: unlit torch, three flame frames;
  two mosquito wingbeat frames, compact smoke, dispersed smoke.

Hives switch state when honey is taken. Idle and chasing bees animate from the
same cached atlas. Existing hiding trees remain gameplay objects, with a subtle
ring when hiding. Torches switch after ignition and show the existing safe radius.
Each lit torch draws two smoke puffs; swarms draw eight mosquitoes.
Reduced Motion freezes decorative wingbeats, orbiting and drifting smoke.

Collection, ignition and sting/bite sounds are short synthesized cues on the
Effects bus. Streams are cached; audio players free themselves after playback.
No looping buzz, new dependencies, physics objects, network messages or save fields.
Generated island clearings and challenge rules are unchanged.

## Verification

- Godot parser/import and Compatibility-rendered art suite: 310 checks, zero failures.
- All 19 minigames: zero failures.
- Rendered collected hive/active swarm and lit torch/smoke states in the voyage clearing.
- Screenshots: output/clearing-bee_hive_hill.png and output/clearing-mosquito_marsh.png.

Enable Settings > Comfort > Show developer tools (host / solo), then use the
Dev tools minigame list. Both games now display [new art].
