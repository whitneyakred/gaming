# Open issue review — November 30, 2026

Reviewed all 29 open issues through the public GitHub API against the current
`systems-revamp` implementation and `docs/requirements/use-cases.md`. This is a
recommendation, not a change to GitHub issue state. The implementation is on
`systems-revamp`; if the team requires changes on `main`, close after that merge.
The issue bodies are estimate templates, so their titles alone are not acceptance criteria.

## Strong completion candidates

| Issue | Evidence / qualification |
|---|---|
| [#51 Check wind](https://github.com/whitneyakred/gaming/issues/51) | Current wind indicator and direction/strength behavior; `tests/wind_integration.gd` passes. |
| [#52 Change wind](https://github.com/whitneyakred/gaming/issues/52) | Changing wind and sail response, including anchored and calm states; same passing suite. |
| [#58 Consume food](https://github.com/whitneyakred/gaming/issues/58) | Eating inventory food updates hunger/health through survival logic; `tests/survival.gd`: 84 checks pass. |
| [#61 Deplete hunger/thirst](https://github.com/whitneyakred/gaming/issues/61) | Hunger/starvation works. Update the title to the current hunger-only use case before closing; hydration remains deferred. Same survival suite. |
| [#73 Reach Paradise](https://github.com/whitneyakred/gaming/issues/73) | Keys, gate, beacon completion and persistence implemented; `tests/paradise_journey.gd`: 496 checks pass. |

Attach the implementation/test evidence when closing. Do not fill actual-effort
estimate fields with invented time values.

## Update scope or finish acceptance criteria first

| Issues | Why not close as fully completed yet |
|---|---|
| #46 Use station, #47 Claim station | Core helm/sail entry, release and station camera flow work (station camera suite passes), but the written scope also names unbuilt repair/hammock stations and chest exclusivity. Split the common infrastructure from those future stations. |
| #53 Mast lookout | The current handheld spyglass differs from the specified claimed lookout station. Agree whether it supersedes that design. |
| #59 Die | Current death/respawn differs from the documented end-the-voyage behavior. Update the accepted design before closing. |
| #72 Track progress | Map shows Paradise and key progression, but the specified numeric remaining distance is not implemented in the current map drawing. |
| #77 Choose character | Customization exists; reconcile preset-character/lobby-preview criteria with the current customization flow. |
| #80 Track boat | World position and discovery work; the written tile-crossing event notifications require a separate acceptance check. |
| #81 Shared inventory | Shared deck chests work, but exclusive claiming, capacity upgrades and shipwreck chests are broader than the current implementation. Split the remaining scope. |
| #84 View island info | Selection state/helper exists, but map clicks currently place destinations rather than opening the specified island name/distance panel. Keep open. |

## Keep open / explicitly defer

- #54 Waves, #55 Balance ship, #56 Capsize: do not equate visual ocean motion with these gameplay systems.
- #64 Rest, #65 Fatigue, #66 Exhaustion warnings: the current requirements still leave fatigue/rest behavior to be agreed; hunger/health alone do not satisfy all those flows.
- #67 Ship damage and #68 Ship repair: appropriate existing tickets for the proposed random shark attacks, leaks and crew repairs. Current sharks attack swimmers; no boat leak/repair loop was added in this artwork pass.
- #69 Generate event, #70 Merchant, #71 Storm, #91 Shipwreck salvage: no evidence of their full requested gameplay flow being complete; keep as future work.
- #60 Water and #63 Illness: explicitly deferred in the current use-case document. Keep deferred, or close as not planned only if the team retires them.
- #62 Pass out: explicitly superseded in the current use-case document. Candidate to close as **not planned / superseded**, not as implemented.

The open API response also included PRs #101 and #103. Those are pull requests,
not additional feature issues; they need their own review before merging or closing.
