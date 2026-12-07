# DECISIONS

Running log of project decisions. Newest at the bottom of each section.

## Drift from the Master Prompt (v1.0)

| ID | Master prompt said | What we did instead | Why | Date |
|---|---|---|---|---|
| D-001 | Section 7: Godot standard build, NOT .NET, GDScript only | Godot .NET (Mono) build installed. SDKs 8.0.428 and 10.0.401. Game code stays statically typed GDScript. | The Godot-MCP addon is written in C#, so the editor must be the .NET build. | 2026-12-07 |
| D-002 | Not covered | Godot-MCP addon 0.45.1 installed in addons/godot_mcp and committed (5e5a507). The AI assistant connects over HTTPS and can read and edit the project. | Lets the mentor inspect scenes, validate scripts, and run the game for error logs. | 2026-12-07 |
| D-003 | Section 7: .gitignore ignores .godot only | Also ignore MCP client config files, .ai-game-dev/ and .claude/ (commits d92e5fc, 2ebdf81). | These folders are written by the addon (for example code snippets and agent skill files) and may hold local settings or credentials. Not game content. | 2026-12-07 |

## Working rules

- D-004: The AI mentor makes NO write to the project (scenes, scripts, settings, files) without an explicit "yes" to a stated change. Read-only checks are allowed.
- D-005: A legacy "godot-ai" plugin (v4.5.2) was tried and removed (commit 002f03a reverted). Only godot_mcp is enabled in Project Settings > Plugins.
- D-006: Blank scene node_3d.tscn deleted. Main scene is res://scenes/m1/playground.tscn.
- D-007: Movement input actions: move_forward (W, Up), move_back (S, Down), move_left (A, Left), move_right (D, Right). Gamepad bindings come later.
- D-008: The M2 test room is a 5x5 grid. The roughly 8x8 corridor/room size is revisited when we map the actual floors for each mode.
- D-009: The dungeon map is data, not scene nodes. A text layout in scripts/m2/dungeon_layout.gd is turned into floor, ceiling and walls at runtime by dungeon_room.gd.
- D-010: Added input actions turn_left (Q) and turn_right (E). Movement is one cell per step with a tween, and input is ignored while a move is playing. Gamepad bindings come later.
- D-011: The M2 HUD (scripts/m2/dungeon_hud.gd) is built in code, not as a scene, for now. It can become a scene when it grows.

## Later ideas

- Camera shake and a sound effect when the player bumps into a wall. Needs a bumped signal on GridPlayer, since a blocked step is currently silent.
- A map check that every row of a DungeonLayout has the same length, so a hand-edited map cannot cause an index error.

## Open decisions (from Master Prompt section 10)

- Triggers for switching perspectives, and exact Crypt rules for entering Perspective A.
- Shared systems: inventory, currency, stats, which items transfer between modes.
- Combat layout: Persona-style wheel vs simpler list layout (Perspective B).
- Game title, final character names, pet-fish system details.
- Multiplayer design (co-op vs PvP) and Steam Workshop approach.