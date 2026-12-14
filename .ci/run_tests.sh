#!/usr/bin/env bash
# Headless regression runner for CI and cloud batches.
# Usage: GODOT=/path/to/godot .ci/run_tests.sh
# Runs every scripts/debug/m*_test.gd (EditorScript tests via the editor runner,
# SceneTree tests one process each) plus scenes/debug/m*_test.tscn scene tests.
set -uo pipefail
GODOT="${GODOT:-godot}"
TIMEOUT="${TEST_TIMEOUT:-90}"
cd "$(dirname "$0")/.."
fail=0
summary=()

echo "::group::Import project"
timeout 300 "$GODOT" --headless --editor --quit --path . >/tmp/godot_import.log 2>&1 || true
grep -E "SCRIPT ERROR|Parse Error" /tmp/godot_import.log && fail=1
echo "::endgroup::"

echo "::group::EditorScript tests (M3-M8)"
timeout 600 "$GODOT" --headless --editor --path . --script res://.ci/run_editor_tests.gd >/tmp/godot_editor_tests.log 2>&1
code=$?
grep -E "^RESULT|^TOTAL_EDITOR_FAILURES" /tmp/godot_editor_tests.log
if [ $code -ne 0 ] || grep -q "SCRIPT ERROR" /tmp/godot_editor_tests.log; then
  echo "EditorScript batch failed (exit $code)"; grep -E "SCRIPT ERROR" -A3 /tmp/godot_editor_tests.log | head -40; fail=1
fi
summary+=("EditorScript batch exit=$code")
echo "::endgroup::"

echo "::group::SceneTree tests (M9+)"
for f in scripts/debug/m*_test.gd; do
  grep -q "^extends SceneTree" "$f" || continue
  out=$(timeout "$TIMEOUT" "$GODOT" --headless --path . --script "res://$f" 2>&1); code=$?
  res=$(echo "$out" | grep -oE '[0-9]+ checks, [0-9]+ failures' | tail -1)
  errs=$(echo "$out" | grep -c "SCRIPT ERROR")
  line="$(basename "$f") exit=$code ${res:-no-summary} script_errors=$errs"
  echo "$line"; summary+=("$line")
  if [ $code -ne 0 ] || [ "$errs" -ne 0 ] || [ -z "$res" ] || ! echo "$res" | grep -q ", 0 failures"; then
    fail=1; echo "$out" | tail -30
  fi
done
for s in scenes/debug/m*_test.tscn; do
  [ -e "$s" ] || continue
  out=$(timeout "$TIMEOUT" "$GODOT" --headless --path . "res://$s" 2>&1); code=$?
  res=$(echo "$out" | grep -oE '[0-9]+ checks, [0-9]+ failures' | tail -1)
  line="$(basename "$s") exit=$code ${res:-no-summary}"
  echo "$line"; summary+=("$line")
  if [ $code -ne 0 ] || [ -z "$res" ] || ! echo "$res" | grep -q ", 0 failures"; then fail=1; echo "$out" | tail -30; fi
done
echo "::endgroup::"

if [ -n "${GITHUB_STEP_SUMMARY:-}" ]; then
  { echo "## Godot regression"; printf -- "- %s\n" "${summary[@]}"; grep -E "^RESULT" /tmp/godot_editor_tests.log | sed 's/^/- /'; } >> "$GITHUB_STEP_SUMMARY"
fi
[ $fail -eq 0 ] && echo "ALL TESTS PASSED" || echo "TESTS FAILED"
exit $fail
