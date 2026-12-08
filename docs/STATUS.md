# STATUS

Snapshot written at the end of M4 (2026-12-07). It is a starting point, not proof. At the start of every session, check it against `git log` and `git status`. If they disagree, git wins.

## Where we are

- Current milestone: none in progress. M0 to M4 are complete (5 of 12 milestones).
- Next milestone: M5 Inventory puzzle. Not started.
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
| M5 | Inventory puzzle | Next |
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
- Main scene: `res://scenes/m1/playground.tscn`. Debug scenes: `scenes/debug/content_viewer.tscn` and `scenes/debug/combat_debug.tscn` (run with F6).

## How to work here

- Read-only checks are always allowed. Every write needs an explicit yes to a stated change (D-004). Work one step at a time.
- Git commands, file reads and tests can all be run through the connector's `csharp-exec` tool (git through System.Diagnostics.Process). Running the game with `game-run` also needs approval.
- Tests are EditorScripts: `scripts/debug/m3_1_test.gd` to `m4_7_test.gd`. To run one: load the script, create it with `.New()`, call `_run`, and read `_failures`. M3 tests only print values and have no failure counter. M4 tests print PASS or FAIL per check.
- Last full test pass (end of M4): all 12 scripts ran with no exceptions. M4.1 to M4.7 had 129 checks, all passing. The registry loads 16 items, 4 stats, 2 tables, and validation is OK.
- ERRORLOG entries are written only with Josh's approval. Next free ID: E-013.
- Decisions are logged in `docs/DECISIONS.md` (next free ID: D-020).

## Open items

- The script scan (`script-validate` over all scripts) was not run at the end of M4.
- `docs/M3-design-summary.md` still says "Status: planning" and has no M4 decisions. Refresh it.
- D-013 (the wheel advances after enemy actions) is an assumption, not confirmed.
- ERRORLOG E-009 is missing its exact error text and screenshot.
- Deferred M4 work is listed under "Later ideas" in `docs/DECISIONS.md`.
- The master prompt was updated to v2.0 and lives outside the repo as a document. Keep it in sync with this file.

## Procedures

- Start of session: master prompt v2.0, section 6.
- Session close: master prompt v2.0, section 7. Update this file as part of closing.