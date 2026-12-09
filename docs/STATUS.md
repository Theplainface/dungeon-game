# STATUS

Snapshot: 2026-12-08, after M6 verification and before M6 commit/push. Git is the source of truth; check history/status at session start.

## Where we are

- M0-M6 complete within their approved prototype scopes (7 of 12 milestones). M6 documentation/commit closeout is in progress.
- Last verified commit: 02e000e (M5), on main and matching locally recorded origin/main. No fresh remote check was performed for this snapshot. M6 files are not yet committed.
- Next milestone: M7 Spire floor 1, procedural generation and encounters. First step: inspect the M2 dungeon and data systems, then agree the smallest floor-1 prototype scope. Do not start without Josh's approval.

## Milestone checklist

| Milestone | Scope | Status |
|---|---|---|
| M0 | Setup and first run | Done |
| M1 | Godot basics | Done |
| M2 | First-person grid movement | Done |
| M3 | Data layer and content viewer | Done |
| M4 | Combat prototype | Done |
| M5 | Inventory puzzle | Done |
| M6 | Crypt route-map prototype | Verified; commit/push pending |
| M7 | Spire floor 1 | Planned |
| M8 | Adventure first area, auto-battler, fishing | Planned |
| M9 | Menus, transitions, pause, settings, save/load | Planned |
| M10 | Two characters, placeholder art/audio | Planned |
| M11 | Demo polish and playtesting | Planned |

## Environment and workflow

- Project: E:/Documents/GodotProjects/dungeon-game. GitHub: Theplainface/dungeon-game, main. Windows 10 LTSC.
- Godot connector connected; engine reports 4.7.2 stable official. Project uses the .NET editor for the C# MCP addon; game code remains statically typed GDScript. Forward+ renderer. Do not upgrade without approval.
- Main scene unchanged: res://scenes/m1/playground.tscn. Debug scenes: content_viewer.tscn, combat_debug.tscn, inventory_debug.tscn and crypt_route_debug.tscn under scenes/debug/; run the opened scene with F6.
- Read docs/STATUS.md, last eight Git commits/status, DECISIONS.md open/later lists; confirm engine and run every scripts/debug/m*_test.gd at session start. Repository state supersedes chat memory.
- Read-only checks need no project-level approval, but connector gates may still require explicit confirmation. Every project write, game launch, commit and push needs its own stated approval.
- EditorScript tests: load GDScript, instantiate with New(), call _run, inspect _failures when available. M3 is print-only; M4 prints checks but has no _checks counter; M5/M6 expose both counters. Do not Free() EditorScripts (RefCounted).
- Master prompt v2.0 is a Word document outside the repo. Follow its startup, error and closeout procedures.

## Latest verification (2026-12-08)

- All 16 regression scripts ran with no reported execution errors. M4: 129 printed checks passed; M5: 81 checks passed; M6: 72 checks passed (32 generation, 40 progression). Total M4-M6: 282, zero failures.
- M3 print-only output reviewed: 16 items, 4 stats, 2 tables; validation OK; repeatability checks true.
- Full GDScript scan: 59 files, zero errors/warnings, not truncated.
- Crypt route scene windowless startup: 3 seconds, exit 0, zero errors/warnings. Josh confirmed all six manual checks passed: initial display, selection lock/highlight, completion/history, seeded reset/replay, segment rollover and invalid-seed preservation.

## M6 handoff

- New rules Resource: scripts/data/crypt_route_rules.gd. Configurable types/weights and segment length; default five room types have equal placeholder weights. Three choices per fork; repeated room types are allowed. No new registered .tres content.
- Route model: scripts/crypt/crypt_route_session.gd. Selected options lock until completion; completion records history and generates only the selected path's next fork. No backtracking or reconnecting branches. Invalid actions preserve state. Rules are privately duplicated at run start.
- Debug interface: scripts/debug/crypt_route_debug.gd and scenes/debug/crypt_route_debug.tscn. Seed input/reset, connected fork buttons, selected-route highlighting, simulated completion, segment/room counters and latest-30-room log. Session retains full history. Tests: m6_1_test.gd and m6_2_test.gd.
- Segments default to ten completed rooms; rollover does not end a run. Segments are prototype counters, not a finalized floor design. Josh explicitly deferred revisiting floor structure until after the demo.
- Limits: room gameplay is simulated; no combat/shop/event/trap effects, rewards, death/run-loss integration, perspective transitions, persistence or cross-mode transfer. No multi-level future-map display. Reproducibility requires unchanged rules and engine behavior. Route key and stored history grow with run length; unlimited-run performance has not been stress-tested.
- M6 changed no existing gameplay scripts or main-scene setting. No ERRORLOG entries added.

## M5 retained handoff

- InventoryItemData and InventoryGrid support configurable cell grids, shapes, rotation, independent instance IDs and bounds/overlap rejection with state preservation. Standalone debug scene uses 6 x 4 cells and in-memory definitions.
- All six M5 manual checks passed at closeout. IDs sort by String comparison. Mouse/keyboard only; preview rotation anchors to cursor. Shared definitions should not be mutated while placed; shape connectivity is not enforced.
- Deferred: stacking, bonuses, merging, combat use, persistence and cross-mode transfer.

## Open items

- docs/M3-design-summary.md still says planning and needs a separately approved refresh.
- D-013 (wheel advances after enemy actions) remains an unconfirmed design assumption.
- ERRORLOG E-009 lacks exact error text/screenshot. Next free error ID: E-013; entries require approval.
- Deferred M4/M5 work remains in DECISIONS.md. After this update, next decision ID: D-028.
- Floor-structure review is deferred until after the demo; do not treat current Crypt segments or M2 room dimensions as final floors.

## Closeout remaining

- Stage only approved M6 files (five scripts, five .gd.uid files, one scene) and these three docs. Inspect staged diff and run git diff --cached --check.
- Obtain separate commit and push approvals. Verify final clean status and local/remote agreement. This pre-commit snapshot does not claim either action occurred.
