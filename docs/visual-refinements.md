# Visual and water-entry refinements

Sails are half the previous width and deployed height: 128 pixels wide, with
11/19/29-pixel reefs. The furled state retains a skinny 3-pixel cream cloth strip
on the catching side of the yard. Propulsion, trim, interaction and replication
are unchanged; cloth remains a local 16-strip animation.

Island groundcover uses continuous random positions weighted by smooth seeded
noise, producing richer patches and open areas instead of visible rows. A spatial
hash enforces 48-pixel minimum spacing; it does not place plants on that grid.
Sampling stops at 8,000 attempts and the existing 650-instance cap. Paths/courts
stay clear, and saved trees, rocks and berry endpoints retain their positions.
One plant MultiMesh and one ambient MultiMesh remain the only decoration batches.

Rainbow Berries now have their own fruit icon at `assets/items/rainbow_berries.png`.
The transparent source is preserved, imported at a 256-pixel size limit and drawn
with nearest filtering. This keeps runtime texture memory near 256 KiB. Food
values remain 3 hunger and one displayed heart.

Walking from land into water triggers the existing authoritative splash serial
and position. Plank impacts use the same helper. Each local/remote splash plays
a cached synthesized sound through a positional Effects player with 900-pixel
range; initial join snapshots stay silent and repeat snapshots do not replay it.
Anchor splashes retain their own timed sound, so they do not double-play. No new
message fields, channels, protocol version or per-frame network effects were added.

Dev tools are off by default for new and existing preference files that lack the
setting. Enable **Settings → Comfort → Show developer tools (host / solo)**.
The tab starts collapsed. Disabling it immediately resets speed boosts, including
while paused. The existing Ship Inspector `Developer Tools Enabled` switch is
still a master disable. Guests cannot run host tools.

Guest ambient clocks now account for time spent reconstructing the world while
applying the first snapshot. Without this adjustment, a reconnect could briefly
leave fish behind the host timeline while the clock slowly caught up.

## Validation

Godot Compatibility parser/startup; 64 menu/settings checks; 38 nautical station checks; shoreline/plank
splash and sound checks; 496 journey/dev-setting checks; 303 minigame checks;
43,690 habitat checks, 3,410 berry/foliage checks and 76 native multiplayer checks
after the reconnect clock correction. Live two-browser verification passed. Updated two stale journey
assertions to use the generated Paradise position and the existing recoverable
key-drop expiry rules; quest gameplay was not changed.

Rendered all five habitats and both sail states. A settled island measured
6.082 ms median / 6.456 ms p95 frame intervals; decoration construction was
588 ms for 30 islands on this desktop. These are local samples, not a guarantee
across browsers and devices. Release/network results are recorded in
[release and rollback](networking-release-rollback.md).

## Berry icon provenance

Generated with the built-in imagegen tool; no runtime AI or new dependency.
Prompt: Create a single inventory item icon for Holy Ship, a top-down pixel art
pirate survival game. A small loose bunch of FIVE edible round rainbow berries:
dusty coral red, muted golden yellow, lavender purple, soft pink and muted blue,
joined by a tiny olive-green stem and TWO small leaves. Fruit fills most of square
canvas. NOT a bush, not flowers, no pot, no ground. Chunky deliberate pixel art at
a logical 32x32 resolution enlarged nearest-neighbor; dark desaturated
charcoal-brown pixel outline, restrained 3-tone shading, sage/olive leaves, warm
muted palette, readable at 32 pixels. Centered isolated item on genuine transparent
background. No text, labels, border, background or cast ground shadow. This is a
game-ready berry food icon.
