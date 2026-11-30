# Full-bag mining pickup regression

The reported solo case was a full bag containing axe, pickaxe, stone and coal;
the pickaxe broke and the player saw a stone count of two instead of about 188.

Confirmed issue: `server_pickups` marked a drop as entered even when zero items
fit. A broken tool subsequently freed a slot, but that nearby drop would not be
retried until the player left and re-entered its radius. Partial pickups had the
same problem. Failed/partial drops now remember the bag revision and retry only
when that revision changes. Accepted amounts are still subtracted exactly once;
excess remains on the floor. Completed/missing/out-of-range entries are cleared.
Deliberately dropped items retain the existing walk-away protection.

The slot quantity was drawn into a fixed 20-pixel width. It now uses the slot's
available width so three-digit saved quantities are readable.

Stone's current limit is 30 per slot. Existing over-limit saved stacks are preserved,
not clamped or erased. New pickups obey the limit and can fill a newly empty slot.
In the real final-hit regression, the original 188 stays in its slot and a new
2-or-3 stack occupies the broken pickaxe slot. Actual deletion of 188 stone was
not reproduced; do not describe the confirmed retry/display fixes as proof of
the cause of that report. No attempt was made to invent or restore lost save items.

`tests/mining_inventory_regression.gd` covers full bags with 18/28/30/188 stone,
simultaneous two- and three-item drops, tool break, repeated retries, a 100-item
pickup with exact floor remainder, and an actual final rock strike. With the
original pickup code the corrected test has nine failures; with the fix it passes.
The existing inventory suite (36 checks) and foliage suite (3,410 checks) pass.
`output/mining-preserved-stack.png` shows the original stack and the new stack.

No new network messages or save schema changes. The authority remains responsible
for pickups; clients receive the existing inventory snapshots.
