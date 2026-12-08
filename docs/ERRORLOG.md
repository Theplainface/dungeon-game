# ERRORLOG

| ID | Date | Status |
|---|---|---|
| E-009 | 2026-12-06 | Resolved (details incomplete) |
| E-010 | 2026-12-07 | Resolved |
| E-011 | 2026-12-07 | Resolved |
| E-012 | 2026-12-07 | Resolved |

## E-009: Godot-MCP plugin failed to load
- Symptom: plugin did not load after install; later loaded.
- Exact error text and screenshot: not recorded at the time. Add them here if you still have them.
- Root cause: not confirmed.
- Resolution: user reported "It loaded". Plugin enabled list now contains only res://addons/godot_mcp/plugin.cfg.
- Affects: addons/godot_mcp, dungeon-game.csproj (NuGet references).

## E-010: Leftover files from the old godot-ai plugin (v4.5.2)
- Symptom: about 168 leftover addon files and 93 scan errors.
- Root cause: files from the abandoned godot-ai plugin remained after its revert (002f03a).
- Check: no addons/godot_ai folder exists; the plugin is not enabled; no file references it.
- Resolution: nothing to delete. Never committed. Verified 2026-12-07.

## E-011: .gitignore lines pasted into dungeon-game.csproj
- Symptom: git diff showed three ignore lines after the closing Project tag in the csproj (invalid XML, would break the C# build).
- Root cause: the lines were pasted into the wrong file (csproj instead of .gitignore). Uncommitted at the time.
- Fix: git restore dungeon-game.csproj, then edited .gitignore. Commit 2ebdf81.
- Verify: git status clean except node_3d.tscn. Check the notepad title bar before pasting.

## E-012: Enum named Side clashed with a Godot built-in
- Symptom: m4_1_test.gd failed to parse at line 14, in the call to CombatantState.new(): Invalid argument for 'new()' function: argument 3 should be 'Side' but is 'CombatantState.Side'. A first attempted fix then failed in combatant_state.gd at line 17: Value of type 'CombatantState.Side' cannot be assigned to a variable of type 'Side'.
- Exact error text: as above, from the connector's script parser. No screenshot.
- Root cause: Godot has a built-in global enum named Side. The enum declared inside CombatantState used the same name, so the bare name Side resolved to the built-in type.
- Ruled out: stale class cache. Retrying unchanged and reloading the project did not help.
- Fix: renamed the enum to Team (CombatantState.Team). The constructor takes p_team: Team and the field is team. An is_enemy: bool idea was considered but never saved.
- Affects: scripts/combat/combatant_state.gd and scripts/debug/m4_1_test.gd. Downstream: Party, plus the upcoming queue and combat code.
- Verify: M4.1 test, 15 checks, ALL PASS. Full script scan 0 errors.
- Prevention: avoid names that match Godot built-in types (Side, Error, Color, Node, and similar).
