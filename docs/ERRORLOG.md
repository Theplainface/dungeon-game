# ERRORLOG

| ID | Date | Status |
|---|---|---|
| E-009 | 2026-12-06 | Resolved (details incomplete) |
| E-010 | 2026-12-07 | Resolved |
| E-011 | 2026-12-07 | Resolved |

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