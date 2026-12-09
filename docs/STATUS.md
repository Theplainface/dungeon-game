# STATUS

Snapshot updated after M5 verification (2026-12-08); M5 changes await commit/push. It is a starting point, not proof. At the start of every session, check it against `git log` and `git status`. If they disagree, git wins.

## Where we are

- Current milestone: M5 implementation and verification complete; documentation/commit closeout in progress. M0 to M5 are complete within their prototype scope (6 of 12 milestones).
- Next milestone: M6 Crypt route map (Perspective C), procedural generation. Not started.
- Code last changed in commit 60acba8 (M4.3 to M4.7). Docs commits after it: cf6d882 (M4 wrap-up decisions, glossary, deferred list) and 586fcfe (character ideas, Let It Die inspiration).
- At the end of M4: working tree clean, `main` matches `origin/main`.

## Milestone checklist

| Milestone | Scope | Status |
|---|---|---|
| M0 | Setup and first run | Done |
| M1 | Godot basics, moving cube | Done |
| M2 | First-person grid movement (Perspective A) | Done |
| M3 | Data-driven cards, items, stats; registry; drop tables; content viewer | Done |
| M4 | Combat prototype (Perspective B), the Crypt as test bed, playable debug scene | Done |
| M5 | Inventory puzzle | Done (verified; awaiting commit/push) |
| M6 | Crypt route map (Perspective C), procedural generation | Planned |
| M7 | Spire floor 1, procedural generation, encounters | Planned |
| M8 | Adventure first area: auto-battler and fishing | Planned |
| M9 | Main menu, transitions, pause, settings, save/load | Planned |
| M10 | Two characters, placeholder art and audio pass | Planned |
| M11 | Demo polish, bug pass, playtesting (target Q4 2027) | Planned |

## Environment

- Windows 10 LTSC. Project folder: `E:\Documents\GodotProjects\dungeon-game`.
- Godot 4.7.2 stable, .NET build, Forward+. Game code is statically typed GDScript (D-001).
- GitHub: Theplainface/dungeon-game, branch `main`.
- Godot-MCP addon 0.45.1 (the Godot connector).
- Main scene: `res://scenes/m1/playground.tscn`. Debug scenes: `scenes/debug/content_viewer.tscn` and `scenes/debug/combat_debug.tscn`; inventory: `scenes/debug/inventory_debug.tscn` (run with F6).

## How to work here

- Read-only checks are always allowed. Every write needs an explicit yes to a stated change (D-004). Work one step at a time.
- Git commands, file reads and tests can all be run through the connector's `csharp-exec` tool (git through System.Diagnostics.Process). Running the game with `game-run` also needs approval.
- Tests are EditorScripts: `scripts/debug/m3_1_test.gd` through `m5_2_test.gd`. To run one: load the script, create it with `.New()`, call `_run`, and read `_failures`. M3 tests only print values and have no failure counter. M4/M5 tests print PASS or FAIL per check. Do not call Free() on EditorScript instances (RefCounted).
- Last full regression (2026-12-08): all 14 scripts ran without reported execution errors. M4: 129 checks passed; M5: 81 checks passed (22 shape, 59 grid), total 210. M3 print-only output reviewed; registry loads 16 items, 4 stats, 2 tables, validation OK. Full script scan: 54 files, zero errors/warnings, not truncated.
- ERRORLOG entries are written only with Josh's approval. Next free ID: E-013.
- Decisions are logged in `docs/DECISIONS.md` (next free ID: D-024).

## Open items

- Prior missing script scan resolved on 2026-12-08: all 54 GDScript files scanned cleanly.
- `docs/M3-design-summary.md` still says "Status: planning" and has no M4 decisions. Refresh it.
- D-013 (the wheel advances after enemy actions) is an assumption, not confirmed.
- ERRORLOG E-009 is missing its exact error text and screenshot.
- Deferred M4 work is listed under "Later ideas" in `docs/DECISIONS.md`.
- The master prompt was updated to v2.0 and lives outside the repo as a document. Keep it in sync with this file.

## Procedures

- Start of session: master prompt v2.0, section 6.
- Session close: master prompt v2.0, section 7. Update this file as part of closing.
## M5 handoff (2026-12-08)

- Added InventoryItemData, InventoryGrid, two EditorScript suites, and standalone inventory debug script/scene. Main scene unchanged. Debug item definitions are created in memory; no new registered .tres content.
- Josh manually passed all six checks: move, invalid-drop preservation, R rotation, Escape cancellation, full inventory rejection, reset. Windowless scene startup: 3 seconds, exit 0, zero errors/warnings.
- Grid IDs explicitly sort using String comparison after the initial ordering test failed; unchanged test now passes. No ERRORLOG entries added; E-013 remains available.
- Known prototype limits: fixed-size debug drawing, mouse/keyboard only, rotation snaps preview anchor to cursor. Shared item definitions should not be mutated while placed. Shape validation checks nonempty, unique, nonnegative cells; connectivity is not enforced.
- Deferred: stacking, bonuses/merging/combat use, persistence and cross-mode transfer rules. These are not delivered by M5.
- Git at verification: main at d969674, matching locally recorded origin/main; 11 untracked M5 files including five .gd.uid files; no tracked edits before this documentation update. This is not a remote fetch.
- Before closing: stage only approved M5/docs files, inspect staged diff and run git diff --cached --check (unstaged diff checks did not cover untracked files), then obtain separate commit and push approvals. Verify final status and commit hash; do not treat this pre-commit snapshot as proof of clean/pushed state.
