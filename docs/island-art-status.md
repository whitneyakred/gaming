# Island artwork and test shortcuts

Latest art batch: [Skull Rock Ruins and Overgrown Isle](minigame-art-batch-five.md).
Previous batch: [Timber Isle and Coconut Squall](minigame-art-batch-four.md).
Previous batch: [Seagull Roost, Quicksand Flats and Slippery Rocks](minigame-art-batch-three.md).
Previous batch: [Turtle Beach and Firefly Hollow](minigame-art-batch-two.md).
Previous batch: [Bee Hive Hill and Mosquito Marsh](minigame-art-batch-one.md).

Latest follow-up: [berry trails and minigame briefing](island-polish.md).

Current presentation: [generated island habitats](island-habitats.md). Complete island paintings are concepts/standalone resources; voyage minigames overlay only gameplay sprites on the generated clearing.

The November 29 artwork integration covers Treasure Island, Crab Cove, Tiki Totems,
and Parrot Point. The original teammate packs are retained under `assets/minigames/`;
their README files describe the assets, rather than defining project instructions.
No new dependencies were added and no source images were altered.

## Testing in Godot

1. Click **Run Project** (F6 runs only the current scene; use F5 for the project).
2. Start a solo voyage, or host a co-op voyage.
3. Enable **Settings > Comfort > Show developer tools (host / solo)**.
4. Click **Dev tools**, scroll to **Play minigame | art status**, and click the
   minigame's name. `[new art]` identifies these fifteen art passes; `[review art]` identifies
   the other games. Names describe the game, rather than the generated island number.
5. Read the instructions and click **I'm Ready!** to begin; **X** cancels.
6. Click **Leave** to return. The shortcut can replay a completed totem immediately.

The shortcuts use the normal totem reservation, isolated inventory, completion,
reward and return paths. They are host/solo only, bring the crew aboard before
teleporting, and cannot interrupt an occupied challenge. They bypass a completed
island's five-minute cooldown for testing, and successful runs still award normal
supplies. Use a test voyage if you do not want those rewards in a saved voyage.

If Dev tools is hidden, open `scenes/ship.tscn`, select **Ship** in the **Scene**
dock, and enable **Developer Tools Enabled** in the **Inspector**.

## Connected assets

| Game | Integration |
|---|---|
| Treasure Island | New ground/decor/dock; mask-traced coast; relocated treasure markers; animated digging and opening chest; six-state heat meter; coin icon. |
| Crab Cove | New terrain and solid tide pools; corrected fourth spawn; three crab colors with idle/scuttle/panic states; layered pen aligned to its capture rectangle; crab-meat icon. |
| Tiki Totems | New ruins terrain; flame/wave/sun/leaf tiles with dormant/lit/correct/wrong states; idle/watching/angry/treasure tiki head. |
| Parrot Point | New terrain; anchored macaw/perch and animated reactions; three fruit plants with picking/picked/regrown visuals; icon-and-quantity order scroll; animated freshwater spring on completion; fruit/water icons. |

| Bee Hive Hill | Full/robbed hive atlas, honey jar counter icon, animated idle/chasing bees, hiding-tree cue and collection/sting sounds. |
| Mosquito Marsh | Unlit/lit torch atlas, animated flames, smoke puffs, mosquito wingbeats and ignition/bite sounds. |

| Turtle Beach | Full/hatched nests, animated hatchlings and sea targets, reused coral crab animations, hatch/rescue/scare sounds. |
| Firefly Hollow | Lit/unlit wingbeats, empty/full collection jar and icon, capture sparkles, swish/catch sounds; original darkness rules retained. |

| Seagull Roost | Animated gulls, feather puffs, counted fish on rack and shoo audio. |
| Quicksand Flats | Hidden/revealed sand, footprints, quicksand animation, stepping stone and chest states. |
| Slippery Rocks | Animated wet-slate tiles, boulders, entry mat, chest states and slide audio. |

| Timber Isle | Current tree/stump art, animated wood chips, reduced-motion-aware shaking and chop/miss/felling sounds. |
| Coconut Squall | Whole/split coconuts, animated impact dust/husk puffs and capped impact sounds. |

| Skull Rock Ruins | Mossy floor/walls, boulders, marked plates, reset stone, idol states, gate reveal and stone/treasure sounds. |
| Overgrown Isle | Leafy maze walls, dirt paths, entry mat, animated compass/icon, pickup sparkle and chime. |

The fifteen games retain their gameplay sprites when entered through a voyage totem. All games now use the generated habitat clearing, with no painted island backdrop. Decorative vegetation remains painted scenery, as in the previous
minigames; coastlines and enclosed tide pools provide the terrain collision.
Unused variants, decorative sprites and preview images remain available in the
packs for later use; not every file is a separate live object.

The terrain scenes are editable in the Inspector. `tools/import_minigame_coasts.gd`
regenerates them from the supplied white-land masks and joins the dock to shore.
It runs only during authoring; exports use the saved scene polygons. `MinigameArt`
caches textures and samples animation strips without generating new frame textures.

## Remaining artwork checklist

These 4 games still have gameplay props or effects worth an art pass. All now benefit from generated habitat terrain; bespoke whole-island paintings are not needed. Existing coconut
sprites and Coconut Island's older artwork can be reused, so those are upgrades,
not requests to redraw everything.

| Island | Artwork still needed or worth updating |
|---|---|
| Coconut Island | Existing coconut pickups work; optional pickup sparkle. Decorative grove/dock removed from voyage minigames. |
| Smuggler's Den | Hideout terrain; guards with walking/alert states, crates, treasure and detection feedback. |
| Powder Keg Point | Powder-store terrain; idle/burning/exploded barrels, fuses and explosion effects. |
| Cannon Cove | Cannon emplacement, aim/fire/recoil states, drifting rafts and hit/sinking effects. |

Separately, the Bronze/Silver/Gold Key Sanctuaries and Paradise Island still use
procedural quest visuals. They need themed seals, key pedestals, gate and beacon
art if those encounters are included in the next art pass; they are not minigames.

## Validation

- `tests/island_minigames.gd`: all 19 games, 0 failures.
- `tests/island_totems.gd`: reservation, private bag, entry/exit and rewards.
- `tests/minigame_art.gd`: launches all 19 through the dev menu, checks clearings,
  treasure markers, crab/fruit positions and return state.
- Run the art suite with `-- --capture` using the Compatibility renderer to save
  fifteen in-game screenshots under `output/art-*.png`.

The follow-up successfully ran the host/guest minigame regression and real-browser
WebRTC/fallback tests; see [current validation](island-polish.md).
