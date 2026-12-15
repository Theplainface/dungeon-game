# D05 — Ten-floor Turris Deorum loop

Status: proposed (PR `d05/tower-loop`). Decisions D-073–D-083 are proposed and wait for Josh's manual check.
Scope: game logic plus a placeholder top-down preview scene. Visuals, sound and menu wiring come later (D07 presentation, D08 menu/flow). All numbers are placeholders.

## How it fits together

| Piece | File | Job |
| --- | --- | --- |
| Floor generator | scripts/tower/tower_floor_generator.gd | Builds one floor from `(floor index, layout seed)`. Same input, same floor. |
| Floor validator | scripts/tower/tower_floor_validator.gd | Checks bounds, connectivity, spawn, exits, hazard bypass and secrets. The generator retries (max 8) until it passes. |
| Insects | scripts/tower/tower_insects.gd | Insect types, stats and the idle/patrol/chase/return state machine. |
| Tower fight | scripts/tower/tower_combat.gd | Wraps the D02 combat (wheel + session) and journals every input so a fight can be replayed after a crash. |
| Run | scripts/tower/tower_run.gd | The whole loop: home base, floors, moves, events, fights, autosaves, quit/death/abandon. Pure logic, no UI. |
| Bot | scripts/tower/tower_bot.gd | Headless player used by the tests to prove every seed can be finished. |
| Preview scene | scenes/tower/tower_loop.tscn (+ tower_loop_view.gd, tower_combat_panel.gd) | Placeholder top-down map, side panel, combat overlay (the D02 debug panel), debug shortcuts. |
| Test | scripts/debug/md05_tower_loop_test.gd | 1,134 headless checks (seed set, invariants, saves, UI labels). |

The preview scene saves to `user://d05_tower_preview/` so it never touches real saves. D08 moves it to `user://saves/` when the menu is wired.

## The loop

1. Home base (floor 0, not counted). Press Climb.
2. Floors 1–9: find the lever, which turns the slope into stairs, then climb. Stairs heal 35% of max HP.
3. Floor 10: you arrive on a quiet landing at full HP. The Brood Matron waits in the farthest room. Beating her opens a black-void portal on her cell.
4. Step into the portal and floor 10 becomes the checkpoint (teleporter, D-048). The demo climb is complete.

## Floors (bounded generation)

- The map is a grid of regions with one room per region. A random spanning tree joins the rooms, plus 1 extra loop (2 from floor 6) so there are alternative routes. Corridors are L-shaped.
- Size grows with depth: 6 rooms on floors 1–2, 9 on floors 3–5, 12 on floors 6–9, and 6 on floor 10.
- Hard bounds: at most 33×25 cells, 6–12 rooms, 5 insects, 3 hazards, 2 events and 1 secret.
- The layout seed comes from TowerState (D-050 floor identity). A shuffle gives every floor above the checkpoint a new seed, so it gets a new layout.

## Counted features (kept small)

| Kind | Count | What it does |
| --- | --- | --- |
| Hazard: spikes | 1 of 2 | −3 HP every time you step on it. |
| Hazard: ember vent | 2 of 2 | −5 HP on alternate steps (from floor 3). |
| Event: shrine | 1 of 3 | +20 HP, once. |
| Event: supply cache | 2 of 3 | A Minor Tonic (a run pickup). |
| Event: map fragment | 3 of 3 | Reveals the whole map of the next floor. |
| Secret: cracked wall | 1 of 1 | Press F (Search) next to it to open a hidden alcove with an Ember Flask. |

Each floor has 1–3 hazards and 1–2 events. About 75% of floors have a secret. A hazard is only placed if a hazard-free route still exists. Pickups are tagged with the current climb, so death drops them (D-052).

## Map reveal

- Every walkable cell belongs to one area: a room, a corridor or a secret alcove.
- On arrival, only the start room is revealed. Entering an area reveals it. Insects in unrevealed areas are hidden.
- The reveal is stored in TowerState (`revealed_rooms`). A shuffle drops it with the floor.
- A secret alcove stays hidden until you search the wall. Map fragments never show alcoves.

## Insects

| Insect | HP | Speed | Starts | Senses | Moves | Floors |
| --- | --- | --- | --- | --- | --- | --- |
| Mana Mite | 14 | 7 | patrol | 3 cells | every step | 1–10 |
| Shell Beetle | 24 | 4 | idle | 2 cells | every 2nd step | 3–9 |
| Glass Wasp | 12 | 10 | patrol | 4 cells | every step | 5–10 |
| Brood Matron (boss) | 46 | 6 | stays put | — | never | 10 |

- States are only idle, patrol, chase and return. When an insect senses you and can reach you, it chases. It gives up if you get away (sense + 3), if it is more than 8 cells from home, or if you flee from it, and then returns home.
- There is no stalking, no calling for help, and insects never flee.
- An insect touching you, or you walking into it, starts a D02 fight with the D03 loadout and strip.
- Flee is allowed (chance per D-071) except against the boss. A fled insect keeps its loot, returns home, and ignores you for 4 steps.
- Insects never use stairs or stand on the lever. Floors 1–4 have 2 insects, floors 5–9 have 3, and floor 10 has 1 plus the boss. None spawn within 4 steps of the arrival cell.

## Saves and recovery (D01 wiring)

| Moment | What is written | Next launch shows |
| --- | --- | --- |
| Enter a new area (incl. arriving on a floor) | recovery snapshot (`room_entry`) | Resume interrupted run |
| Every combat turn boundary | recovery snapshot (`combat_turn`) with the fight journal | Resume interrupted run, in the fight |
| After a fight | recovery snapshot (`room_entry`) | Resume interrupted run |
| Quit to menu | tower.json commit: keep items, reshuffle, full HP | Continue climb |
| Death / Abandon | tower.json commit, written before the defeat text shows: drop this climb's pickups, −50% durability, reshuffle, full HP | Continue climb |
| Portal | checkpoint 10 + tower.json | Continue climb (at the teleporter) |

- A crash, a closed window or a killed process all count as interruptions. Resume puts you back exactly at the last snapshot: cell, HP, insects, lever, events, reveals, and the fight's hand, wheel and intents. Steps taken inside one area after its snapshot are not saved.
- A fight is restored by replaying its seed and inputs, then checking the log hash. Damaged or mismatched data is rejected, never half-loaded.
- After any commit (quit, death, abandon, portal) an older snapshot no longer matches and is never offered.
- An unreadable snapshot shows the D01 "Save problem" screen with "Restore last checkpoint". Nothing is deleted.
- No button says "Save". Recovery is only ever called "Resume interrupted run".

## Evidence: the seed set

Tower seeds 1001–1020, all 10 floors each (200 floors). From the md05 test:

- All 200 floors validate on the first attempt (0 retries), and generation is deterministic.
- 200 of 200 layouts change when shuffled.
- Totals: 281 spikes, 199 vents, 106 shrines, 106 caches, 88 map fragments, 147 secrets. Insects: 233 mites, 141 beetles, 106 wasps.
- The bot uses only the starter kit (pickups switched off, events ignored, never flees). It completed all 20 seeds: 10 floors, the boss and the portal. It takes about 6 s.

| Seed | Fights | Steps | Lowest HP | Seed | Fights | Steps | Lowest HP |
| --- | --- | --- | --- | --- | --- | --- | --- |
| 1001 | 7 | 443 | 26 | 1011 | 11 | 487 | 26 |
| 1002 | 13 | 551 | 6 | 1012 | 13 | 523 | 22 |
| 1003 | 11 | 511 | 22 | 1013 | 10 | 533 | 16 |
| 1004 | 12 | 553 | 22 | 1014 | 10 | 533 | 17 |
| 1005 | 14 | 545 | 23 | 1015 | 12 | 516 | 22 |
| 1006 | 16 | 648 | 14 | 1016 | 15 | 585 | 12 |
| 1007 | 6 | 525 | 24 | 1017 | 7 | 612 | 22 |
| 1008 | 12 | 520 | 22 | 1018 | 13 | 506 | 22 |
| 1009 | 13 | 490 | 7 | 1019 | 12 | 563 | 26 |
| 1010 | 11 | 497 | 23 | 1020 | 14 | 515 | 22 |

Max HP is 72 with the starter kit. The lowest HP mostly comes from the boss fight or floors 8–9. A wider check (seeds 1001–1040) also finished 40/40.

The test also checks: arrival cell, start-area-only reveal, revealed = entered areas, fragments, secrets, slope/lever/stairs, floor-10 heal, insect states and cooldown, Flee rules, boss → portal → checkpoint 10, exact crash restore (mid-fight and room entry; the restored run then plays on identically), quit/death/abandon rules, rejection of bad snapshots, and the view's labels.

## Debug shortcuts (preview scene only, marked DEBUG)

- Jump to floor N: arrive on floor N's start cell.
- Jump to boss: floor 10, next to the Brood Matron.
- Full heal.
- Simulate crash: reopens the launch screen from what is on disk, like a fresh start. Killing the game (F8 in the editor) works too.

Controls: arrows/WASD move, F searches, Enter/Continue closes a finished fight, 1–6 pick wheel actions in a fight.

## Found and fixed on the way

Godot sorts StringName values by memory address, not alphabetically. The D02 card list order (`ContentRegistry.item_ids()`) could therefore change between launches, and a replayed fight would deal different cards. The Tower run now sorts cards by their text id. ContentRegistry is unchanged (other milestones own it); see the open questions.
