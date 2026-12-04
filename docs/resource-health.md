# Temporary resource health

Harvestable resources share host-authoritative damage. Decorative mossy stones remain scenery.

| Resource | Health | Axe | Pickaxe | Fist / other tool |
| --- | ---: | ---: | ---: | ---: |
| Rainbow berry bush | 5 | 5 | 1 | 1 |
| Tree or palm | 15 | 5 | 1 | 1 |
| Mineable stone | 20 | 1 | 5 | 1 |

Select an empty hotbar slot and click/tap to punch in the current facing direction. Axes and pickaxes swing normally. Rods and spyglasses strike a harvestable resource within reach in front of the player; away from a resource their fishing/scouting controls are unchanged. Food and consumables keep their existing use action.

A dark-blue remaining-health ring appears after damage. Four seconds without a hit removes the ring and restores full health. Only active damage is held in the existing sparse resource-state dictionary; partial damage is not saved. Destroyed resources retain the existing loot, collision and ten-minute regrowth behavior. Tool durability still applies to strikes that connect.

The host derives damage from its own inventory and resource type, validates direction/reach and rate limits strikes. Guests cannot submit damage amounts. Concurrent final hits cannot award duplicate drops. Protocol 30 uses the revised balance and transmits the captured swing item so remote punches and tool-break animations use the correct visual. Protocol-28/29 saves remain loadable.

Health rings use retained foliage drawing commands and only invalidate when damage, visibility or expiry changes. They add no per-resource timers, nodes or continuous animation.

Validation: `tests/resource_health.gd` checks damage pairings, timeout, cooldown, saves, drops and malformed state; `tests/tool_facing.gd` covers four-direction punches and tool swings. `node tools/run-network-playtest.mjs GODOT_EXE --resource-health-test` exercises three peers, shared damage/reset and simultaneous finish. Existing foliage, save, fishing, spyglass, network responsiveness and mining tests cover affected behavior. Rendered island checks retain zero idle foliage redraws.
