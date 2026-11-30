# Berry trails and minigame briefings

Every generated trail now ends at the teammate's colorful Parrot Point bush.
Three axe hits yield three Rainbow Berries; the depleted bush regrows after five
minutes. Each berry restores 3 hunger and 3 internal health units (one displayed
heart). It can heal at full hunger and is not consumed when both stats are full.
Bushes retain stable island/endpoint IDs, host-authoritative hits and loot,
existing save/regrowth replication, and bounded prop collision. Existing trees,
rocks, damage IDs and saved positions are preserved. The inventory uses a dedicated rainbow-berry icon; see [visual refinements](visual-refinements.md).

Groundcover samples continuous random positions weighted by broad noise patches,
with minimum spacing to avoid overcrowding. It excludes paths and the game court, and keeps the same 650-instance
ceiling, one plant MultiMesh and one 18-mote MultiMesh per island. No new network
updates or per-plant physics nodes are needed for decoration.

All 19 games show a paper-colored HarborTheme instruction panel with the existing
HarborButton hover/press animations and sounds. The bottom button says "I'm
Ready!"; X at upper left or Escape cancels. Keyboard focus stays within the menu.
The minigame timer, avatar and game setup are suspended until Ready, including
Tiki's first sequence. The host voyage and other sailors continue normally.
Repeated Ready presses cannot initialize a game twice. Text scrolls on smaller
windows and Reduced Motion is respected.

## Scenery audit

All embedded games retain the real generated clearing and strip old island
paintings, shoreline collisions and rowboats. Coconut Island's decorative tree
sprites/trunks were removed. Timber Isle uses the current foliage atlas for its
required standing trees and stumps. Bee Hive Hill retains spaced hiding trees;
duplicate markers from the old painted canopies are removed.

Required objects remain: Treasure's chest/dig markers; Crab Cove's pen/crabs;
Tiki's sequence tiles; Parrot Point's fruit/parrot; Coconut Squall's falling
coconuts; Skull Rock's boulders/plates; Smuggler's guards/crates; Overgrown Isle's
maze; Powder Keg's barrels/fuses; Seagull Roost's rack/gulls; Turtle Beach's
nests/turtles/crabs; Quicksand's puzzle grid; Firefly's insects; Cannon Cove's
cannon/rafts; Mosquito Marsh's torches/swarm; Slippery Rocks' puzzle rocks.
No generic random tree or rock generation is added by these minigames.
Standalone F6 scenes retain their original island background; the voyage does not.

## Networking and saves

Protocol 25 keeps older clients out of voyages with different bush collision and
item catalogs. Protocol 24 and earlier supported saves remain loadable; upgrading
24 does not add another starter pickaxe kit. Both Harbor assets and Pages must
be published together. There are no new packages, paid services or network channels.

## Validation

- All 19 standalone minigame behavior tests: zero failures.
- 303 dev-menu/embedded checks (304 with the small-window render check): all 19 briefings, delayed start, rules text,
  gameplay art, cancellation and world return.
- 76 native three-player network checks passed on the isolated rerun. The first
  concurrent test run missed the school-clock timing threshold on one guest.
- 370 totem lifecycle/reward checks; 21 native host/guest minigame checks.
- 3,410 foliage/berry checks, including exact food effects, harvesting, no
  duplicate loot, deterministic generation, regrowth and packet-size limits.
- 48,169 habitat checks: deterministic distribution, eight populated sectors,
  land/path/court exclusions, instance budgets and Reduced Motion.
- 12 generated-world save checks; network smoothing suite passed.
- Real Chrome WebRTC: direct transport, mobile emulation, mixed relay crew,
  mid-session fallback, blocked paths and silent path loss passed.
- Harbor TypeScript check and 17 admission/routing/cleanup tests passed.
- Native Compatibility island render: 6.078 ms median / 6.354 ms p95 frame
  interval; habitat construction 418 ms for 30 islands in that run. Measurements
  are local desktop samples, not a guarantee on every device.

Release URLs and deployed asset verification are recorded in
[release and rollback](networking-release-rollback.md).

## November 29 resource balance

Trees, rocks and berry bushes regrow ten minutes after harvesting (600 seconds).
Existing saved regrowth countdowns retain their remaining time; newly harvested
resources use ten minutes. Totem replay cooldown remains five minutes. String
and rope totem rewards now give exactly one; coal/leather remain 1–3.
