# D00: Demo contract (approved)

Prepared 2026-12-14. Approved by Josh on 2026-12-14 ("approve all"), recorded as D-044. It applies the decisions already confirmed in rev 0.3 (Q01–Q08) and adopts every default below without override. Changes after this point need a new decision ID.

## Confirmed (rev 0.3, not reopened)

| Area | Rule |
|---|---|
| Modes | Tower (Turris Deorum) and Crypt are playable. Adventure is visible but non-interactable; it unlocks at level 20, which is outside the demo. |
| Tower | A home base, then 10 gameplay floors with procedural, progressively revealed maps and a floor-10 boss. The exit portal appears only after the boss. |
| Crypt | 10 floors. Each floor has multiple pathways and ends in a fork. It plays as a gauntlet, not self-paced exploration. |
| Combat | Untimed. The tile wheel uses tag matching. |
| Character | Gravewarden only, with at least 5 cards. |
| Inventory | 8 columns × 9 rows. Placing an item in the grid equips it. The Aquarium slot has no function. |
| Saves | Crypt: an active run can be saved and resumed. Tower: post-boss teleporter backup plus exact-state crash recovery. Intentional quit, death or abandonment shuffles the Tower. |
| Carryover | Cards and relics unlock only in Tower. Crypt uses only the collection owned before entry. |
| Length | 30–60 minutes for the whole demo. |
| Menu | Black background, dynamic sprites, and hidden circle/triangle motion guides. |
| Deferred | Move timer, economy, upgrades and repairs (data hooks only), walkable hub, second character. |

## Decided defaults (approved 2026-12-14)

| ID | Question | Decision | Why |
|---|---|---|---|
| Q03a | How exact is Tower crash recovery? | Autosave a snapshot at every room entry and after every combat turn. On relaunch after an unclean exit, offer "Resume interrupted run". Recovery is tested against forced process kills; power loss is best-effort. | "Exact" restore without a full journal; keeps the cost bounded |
| Q04a | What does a Tower shuffle reset? | It regenerates floor layouts above the last cleared checkpoint. It never deletes owned cards, relics or equipped items. HP resets to full. | Matches "the Tower shuffles" without destroying progress |
| Q06a | What is the consumable rule? | 3 consumable slots, each a 1×1 grid cell type. A consumable is used from the Item wheel action and removed after one use. | The simplest reading of "three base consumables" |
| Q09 | How much Crypt room/event content? | 5 distinct events, 5 mysteries, 1 shop with 5 rotating stock variants, 1 Crypt boss, and 4 normal enemy types. Amended by D-091 (Josh): the shop is a closed placeholder with no stock or transactions. | Countable and fits 30–60 min |
| Q10 | Opening and tutorial? | No cutscene or guide spirit in the demo. Start at the mode menu, with skippable 4-step contextual tips on first combat and first inventory use. | Your C1/C2 answers put the cutscene and spirit after the demo |
| Q11 | Invite-only, then public? | Invite-only first, using Steam Playtest keys for at least 10 testers. The public demo app and Coming Soon page follow as a separate gate. | Matches A4/A5 |
| Q12 | Music scope? | One menu theme with three mode layers that fade by selection, plus one exploration track per mode, one combat track, one victory cue and one defeat cue. No synchronized defeat stems. | Delivers the M2 feel without a full stem system |
| Q13 | Performance target? | 1920×1080, high preset, an average of at least 100 FPS on your rig. Tested at 1280×720, 1920×1080, 2560×1440 and 3840×2160, in windowed and fullscreen modes. | Replaces "every resolution" with a testable matrix |
| Q14 | Text size and accessibility? | Minimum 13 px text at a 1080p reference, plus a UI scale slider (80–150%). Advertised features: reduced motion, independent volume controls, captions for voiced lines, and key rebinding. | Each claim can be tested |
| Q15 | Order and Flee? | Order is shown but greyed out ("no companions"). Flee works in Tower only and costs the encounter's rewards. | States what the wheel does truthfully |
| Q16 | Bosses? | One distinct boss per mode: a Tower floor-10 boss and a Crypt floor-10 boss. | Clear ending for each mode |
| Q17 | Fishing spot? | Players can walk up to the fisherman but can't interact; a "Locked" prompt appears. The rod at floor 20 and the mythical rod at floor 111 are separate later milestones. | Matches G1/G2 |
| Q18 | Names? | "Resolut" is the working title and "Turris Deorum" is the Tower name; both stay provisional until D12. | Neither is locked before the store page |
| Q19 | Planning capacity? | Plan at 10 h/week (your involvement), with no fixed deadline. Re-estimate after D00, the D04 benchmark and one combat slice. | Cloud batches reduce how much of your time each week is needed |
| Q20 | Who validates? | CI covers logic. You run one manual pass per milestone (about 10–20 min) and do the final review. Invite-only testers cover clean-machine and input QA. You keep final public-release approval. | Replaces per-step approvals |
| Q21 | Corrupt or invalid save? | Keep the last valid checkpoint and show a recovery screen with "Restore last checkpoint" and "Start new run". Saves are never deleted silently. | Non-destructive |
| Q22 | What can be cut first? | In this order: enemy social behavior, durability, live upgrades, shop variety beyond 1 shop. Visual fidelity is not cut. | Protects your S1 quality bar |

## Must-have list (count)

- 2 playable modes
- 10 + 10 floors
- 1 character with at least 5 cards
- 2 bosses
- 5 events, 5 mysteries and 1 shop
- 4 enemy types
- 8×9 inventory with 3 consumable slots
- 2 save policies plus crash recovery
- Finished menu, art and audio per D04/D07
- Windows build, tested installed

## Next

D00 is approved. D01 (state and persistence contracts) and the D04 visual benchmark start in parallel on separate branches.
