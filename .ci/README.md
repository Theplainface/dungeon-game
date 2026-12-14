# Cloud regression runner

Runs the full M3–M9 regression suite headless with official Godot 4.7.2 (standard, non-.NET build). GitHub Actions runs it on every push to `main` and on every pull request (`.github/workflows/godot-tests.yml`).

Run it locally on Linux or macOS:

```bash
GODOT=/path/to/Godot_v4.7.2-stable_linux.x86_64 .ci/run_tests.sh
```

- EditorScript tests (M3–M8) run in a single headless editor process through `run_editor_tests.gd`.
- SceneTree tests (`extends SceneTree`) each run in their own process and must print `N checks, 0 failures`.
- Scene tests in `scenes/debug/m*_test.tscn` run the same way.
- D-track tests use the `md<NN>_*_test.gd` name (for example `md01_state_contracts_test.gd`) so the same `m*_test.gd` pattern picks them up.
- The C# Godot MCP addon doesn't load in the standard build. That one import error is expected and harmless.
- Tests run against a fresh CI user directory, so real saves and settings on your machine are never touched.
