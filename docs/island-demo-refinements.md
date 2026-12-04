# Demo island refinements

## Decorative rocks

The ground-cover batch previously applied wind to every atlas cell, including the
mossy rock. Cell 5 and the three reused small-stone/gravel variants now bypass wind.
Plants still sway. Moss woodland uses half its previous rock selection weight.
All variants remain in the existing MultiMesh draw; existing item-atlas artwork
is reused, with smaller sizes and mirrored variants. No art generation or new
package dependency is required.

The rendered regression compares rock pixels across three wind samples and also
checks that plant pixels change. It passed with all four rock appearances static.

## Central courts

Every generated island reserves the same 800x680-world-unit gameplay footprint,
with a modest rounded margin and only small seeded outline variation. Grassy
minigame centers use a distinct dirt court; sand, stone and marsh themes remain.
Paths fade into the common floor instead of meeting in the center or ending at a
hard cut. Their boundary calculation remains shared with the terrain shader.

Authored minigame physics, spawn coordinates and puzzle layouts stay intact.
Larger embedded games scale down uniformly to fit the common world-space court;
HUD text remains screen sized. The 389-check totem suite includes projected-bound
checks, and concurrent two-peer minigames pass.

## Key sanctuaries

Each key island gets at most 42 seeded trees, bushes and rocks through the existing
visible-foliage pool. The seal/pedestal rectangle and southern approach stay empty.
Trees and rocks use the same harvest/save/replication system as ordinary islands.

The key pedestal has a swept footprint check used by host movement and prediction.
Crossing it is blocked; walking around it and interacting from outside still work.
An overlapping old save may move out. Clients and relay use protocol 28 because
these collision changes must agree; protocol 27 saves remain supported.

## Biomes

The five biomes share the same deterministic coastline algorithm and resource rules.
They differ in cover mix, cover target counts (650/480/290/570/420), palette, canopy
scale, ground patch/shore settings and ambient colors. Fern jungle is fern-heavy;
flowering grove emphasizes flowers; sunwashed coast is sparser; moss woodland
uses a cooler woodland mix; coastal heath emphasizes grasses and small flowers.
Clearing material follows the minigame theme rather than the biome name.

## Verification

Generated islands: 6,379 checks; foliage: 3,564; paradise journey: 511;
minigame totems: 389; habitats: 44,536; all passed. Three-peer island movement,
three-peer harvesting (including new sanctuary resources), and two-peer concurrent
minigames passed. Rendered checks cover rock wind, natural scenery, court entrances,
key scenery and zero idle foliage redraws. The initial scene remains 865 nodes.
Software Chrome stress samples: walking median 36.8 ms, second-teleport median
34.8 ms, first teleport peak 114 ms. These are deliberately slow software-renderer
samples, not promised FPS for player devices. No ground cache or prop scatter returns.
