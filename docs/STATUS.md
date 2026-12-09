# STATUS

Snapshot: 2026-12-08, after M7 verification and before M7 commit/push. Git history/status supersedes this snapshot.

## Where we are

- M0-M7 are implemented and verified within their approved prototype scopes (8 of 12 milestones). M7 documentation/commit closeout is in progress.
- Last verified local commit: cb8b769 (M6) on main. Local status reports no ahead/behind difference from the locally recorded origin/main; no fresh remote check was performed. M7 changes are uncommitted and nothing was staged at inspection.
- Next milestone: M8 Adventure first area, auto-battler and fishing. Inspect the roadmap and agree the smallest scope with Josh before starting; this handoff is not approval to begin.

## Environment and workflow

- Project: E:/Documents/GodotProjects/dungeon-game. GitHub: Theplainface/dungeon-game, main. Windows 10 LTSC.
- Last reported engine: Godot 4.7.2 stable official, .NET editor for the C# MCP addon; game code is statically typed GDScript. Forward+ renderer. Do not upgrade without approval.
- Main scene remains res://scenes/m1/playground.tscn. Run standalone prototypes with F6. M7 entry: res://scenes/spire/spire_prototype.tscn. Other debug scenes remain under scenes/debug/.
- At session start read this file, the last eight Git commits/status and DECISIONS.md open/later lists; confirm the engine and rerun every scripts/debug/m*_test.gd. Repository state supersedes chat memory.
- Read-only checks need no project-level approval, but connector gates may require explicit confirmation. Every project write, launch, commit and push needs its own stated approval. Follow the external master prompt v2.0 startup/error/closeout procedures.
- EditorScript tests: load GDScript, instantiate with New(), call _run, inspect available counters and printed output. Do not Free() EditorScripts: they are RefCounted. Check for await before using a synchronous runner.

## Latest verification (2026-12-08)

- All 20 milestone regression scripts ran. All exposed failure counters were zero. M4 printed 129 passing checks; M5 passed 81; M6 passed 72; M7 passed 116 (24 definition, 35 generation/validation, 24 registration/loot, 33 progression). Total M4-M7: 398 checks. M3 is print-only, not included in that assertion total.
- M3 output reviewed: 16 items, 4 stats, 3 tables; validation OK; repeatability checks true. The connector omitted 14 individual log lines at its output limit, but retained every per-script result/counter. No RefCounted cleanup error recurred in the full run.
- Full GDScript scan: 70 files, zero errors/warnings, not truncated.
- Spire standalone startup: 3 seconds windowless, exit 0, zero errors/warnings. This does not verify rendering.
- Josh confirmed all planned manual groups: dungeon/HUD and movement; encounter entry/exploration pause/Continue gating; victory and one-time rewards; cleared-cell revisits; HP carryover/block reset; checkpoint activation and return; return during movement/turn; seeded restart; defeat restrictions and restart recovery.

## M7 handoff

- Floor definition: scripts/data/spire_floor_definition.gd and content/floors/spire_floor_1.tres. Defaults use six rooms and three encounters. ContentRegistry registers floors separately from collectible items and validates content references. Dedicated loot table: content/drop_tables/table_spire_floor_1.tres.
- Generator/validator: scripts/spire/spire_floor_generator.gd and spire_floor_validator.gd. Seeded generation produces data-driven geometry; independent validation checks map structure/connectivity and marker validity. Reproducibility requires unchanged settings, content and engine behavior.
- Room: scripts/spire/spire_dungeon_room.gd and scenes/spire/spire_dungeon_room.tscn reuse M2 grid exploration and add encounter/checkpoint markers. Entry scene: scenes/spire/spire_prototype.tscn.
- Run model: scripts/spire/spire_run.gd owns the generated floor, exploration position, persistent player HP, real CombatSession, cleared encounters, loot IDs and in-memory checkpoint. Victory clears/rewards once; defeat awards neither and blocks exploration/checkpoint return until restart. Temporary block resets on encounter entry.
- Controller/UI: scripts/spire/spire_controller.gd and spire_combat_panel.gd reuse the combat debug interface, gate Continue on outcomes, synchronize movement, update markers/HUD and support same-seed restart. Checkpoint return pauses new input and waits for existing step/turn timing before relocation.
- Tests: scripts/debug/m7_1_test.gd through m7_4_test.gd. Fixture-only healing in progression tests permits traversal independently of balance; it is not a gameplay feature.
- Limits: one floor, one placeholder enemy type, placeholder 60-HP Warden and deck assembled from registered cards. Loot results are recorded IDs, not inventory placement/equipping. Checkpoint state is in memory only, not disk persistence or cross-mode transfer. No multi-floor progression, finalized floor structure, balance pass or implemented Flee action. Existing deferred combat features remain deferred. Main scene unchanged.

## Retained M5/M6 handoff

- M5 inventory: configurable cell grid/shapes, rotation, independent instance IDs and bounds/overlap rejection preserving state. Debug grid is 6 x 4. Stacking, bonuses, merging, combat use, persistence and cross-mode transfer remain deferred.
- M6 Crypt: progressively revealed non-reconnecting three-option forks; selected choices lock until simulated completion. Seed/route/rules determine choices. Configurable segments default to ten completed rooms and do not end a run. Full history stays in memory; UI shows the latest 30 entries. Unlimited history/key growth is not stress-tested.
- Crypt room gameplay/rewards/death integration/perspective transitions/persistence remain deferred. Floor-structure review is deferred until after the demo. M6 is committed at cb8b769; its earlier pre-commit documentation snapshot is historical.

## Open items

- docs/M3-design-summary.md still says planning and needs a separately approved refresh.
- D-013 (wheel advances after enemy actions) remains an unconfirmed design assumption. Deferred M4/M5 work remains in DECISIONS.md.
- ERRORLOG E-009 lacks exact error text/screenshot. Last recorded next free error ID: E-013; verify before appending. No ERRORLOG entries were added in M7 closeout. The earlier test-runner Free() error was analyzed in chat and avoided on rerun.
- Next decision ID after this update: D-032. Do not treat Crypt segments, M2 dimensions or M7 prototype rooms as final floor structure.

## Closeout remaining

- Review all M7 additions and the content_registry.gd diff; stage only approved M7 files, generated .gd.uid identities and these three docs after explicit approval. Current tracked git diff --check passed; that check did not cover untracked files.
- Inspect staged diff and run git diff --cached --check. Obtain separate commit and push approvals. Verify final clean status and local/remote agreement. This pre-commit snapshot claims neither M7 commit nor push.
