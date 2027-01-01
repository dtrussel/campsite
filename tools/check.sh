#!/usr/bin/env bash
# Headless project checks. Run from anywhere:
#   tools/check.sh            (uses `godot` on PATH, or $GODOT)
#
# 1. Re-imports the project (refreshes the class_name cache).
# 2. Loads every script/scene/resource and validates data integrity.
# 3. Runs the unit tests (game/tests/unit/test_*.gd), without the
#    gameplay scene. A test that hits a script error (a missing method,
#    say) still ends "unit: PASSED"; the SCRIPT ERROR scan below is what
#    fails it.
# 4. Plays the smoke test's scenarios headlessly, and beside it a second
#    smoke pass that stalls every few frames (below).
# 5. Runs the exported build's selftest from the project (the data and
#    gameplay scene load), so its floors are checked without templates.
# 6. Draws a day and a night view and holds their draw calls and
#    triangles to a budget (game/tests/sim/frame_budget.gd). Needs
#    xvfb-run: without it the step is skipped, or fails with
#    FRAME_BUDGET=required (as on CI).
# Fails on any non-zero exit, timeout, or SCRIPT ERROR in the output.
#
# The stalled pass blocks SMOKE_FRAME_STALL ms (default 150) on every
# 4th frame. The frame after a stall is long, as a hitch on a slow runner
# makes it, and Godot steps timers before tweens, so a check that races
# a tween with a fixed _wait() goes red here and not only on CI. A
# steady per-frame delay (below) does not catch that.
#
#   SMOKE_FRAME_DELAY=40 tools/check.sh   also plays the smoke test with
#       a 40 ms sleep per frame, as on a slow CI runner, to catch checks
#       that depend on how many frames fit in a wait.
set -euo pipefail

GODOT="${GODOT:-godot}"
GAME_DIR="$(cd "$(dirname "$0")/../game" && pwd)"
LOG_DIR="$(mktemp -d)"
# Each run gets its own user:// (saves, profile), so runs in parallel
# worktrees never read each other's files.
export XDG_DATA_HOME="$LOG_DIR/data"

expected="$(cat "$(dirname "$0")/godot_version.txt")"
actual="$("$GODOT" --version | cut -d. -f1-3)"
if [[ "$actual" != "$expected" ]]; then
	echo "warning: expected Godot $expected, found $actual" >&2
fi

# run_scene <name> <scene> [engine options] [-- scene options]
run_scene() {
	local name="$1" scene="$2" log="$LOG_DIR/$1.log" status=0
	shift 2
	echo "== $name"
	# Its own user:// too, so passes side by side never share files.
	XDG_DATA_HOME="$LOG_DIR/data-$name" timeout 600 "$GODOT" --headless --path "$GAME_DIR" "$scene" "$@" >"$log" 2>&1 || status=$?
	if grep -E "SCRIPT ERROR|Parse Error|Failed loading resource" "$log"; then
		echo "FAIL: $name reported script/load errors (log: $log)" >&2
		exit 1
	fi
	if [[ $status -ne 0 ]]; then
		# Only what failed: the passing "ok" lines would bury it.
		grep -E "^(smoke|unit|validate_project):" "$log" | grep -vE "^(smoke|unit): (ok |---)" >&2 || tail -40 "$log" >&2
		echo "FAIL: $name exited with $status (log: $log)" >&2
		exit 1
	fi
	grep -E "^((smoke|unit): (PASSED|FAIL)|validate_project:)" "$log" || true
}

echo "== import"
timeout 300 "$GODOT" --headless --path "$GAME_DIR" --import >"$LOG_DIR/import.log" 2>&1 || true
# On a fresh checkout (CI, a new worktree) scripts that preload a .glb
# compile before that model is imported, so the first pass reports
# preload errors. A second pass sees the imported models; only its
# errors are real.
if grep -qE "SCRIPT ERROR|Parse Error" "$LOG_DIR/import.log"; then
	timeout 300 "$GODOT" --headless --path "$GAME_DIR" --import >"$LOG_DIR/import.log" 2>&1 || true
fi
if grep -E "SCRIPT ERROR|Parse Error" "$LOG_DIR/import.log"; then
	echo "FAIL: import reported errors (log: $LOG_DIR/import.log)" >&2
	exit 1
fi

run_scene validate res://tools/validate_project.tscn
run_scene unit res://tests/unit/unit_run.tscn
# Plays each named smoke pass in three parts (--shard), all side by side,
# then prints their reports. The part before "--" is for the engine.
smoke_passes() {
	local pids=() names=() failed=0 pass name shard engine user
	for pass in "$@"; do
		IFS='|' read -r name engine user <<<"$pass"
		for shard in 1 2 3; do
			# shellcheck disable=SC2086  # the options are words
			run_scene "$name-$shard" res://tests/automated/smoke_run.tscn $engine -- $user --shard "$shard/3" \
				>"$LOG_DIR/$name-$shard.out" 2>&1 &
			pids+=($!)
			names+=("$name-$shard")
		done
	done
	for i in "${!pids[@]}"; do
		wait "${pids[$i]}" || failed=1
		cat "$LOG_DIR/${names[$i]}.out"
	done
	return $failed
}

smoke_passes "smoke||" "smoke-stalled||--frame-stall ${SMOKE_FRAME_STALL:-150}" || exit 1
if [[ -n "${SMOKE_FRAME_DELAY:-}" ]]; then
	smoke_passes "smoke-slow|--frame-delay $SMOKE_FRAME_DELAY|" || exit 1
fi

echo "== selftest"
timeout 120 "$GODOT" --headless --path "$GAME_DIR" -- --selftest >"$LOG_DIR/selftest.log" 2>&1 || true
if grep -E "SCRIPT ERROR|Parse Error" "$LOG_DIR/selftest.log" || ! grep -E "^selftest:.*OK$" "$LOG_DIR/selftest.log"; then
	grep -E "^selftest:" "$LOG_DIR/selftest.log" >&2 || tail -20 "$LOG_DIR/selftest.log" >&2
	echo "FAIL: the selftest did not pass (log: $LOG_DIR/selftest.log)" >&2
	exit 1
fi
echo "== frame budget"
if command -v xvfb-run >/dev/null; then
	budget_status=0
	XDG_DATA_HOME="$LOG_DIR/data-budget" timeout 180 xvfb-run -a -s "-screen 0 1280x720x24" \
		"$GODOT" --path "$GAME_DIR" --resolution 1280x720 --fixed-fps 60 --audio-driver Dummy \
		res://tests/sim/frame_budget.tscn >"$LOG_DIR/budget.log" 2>&1 || budget_status=$?
	grep -E "^frame_budget:|SCRIPT ERROR|Parse Error" "$LOG_DIR/budget.log" || tail -20 "$LOG_DIR/budget.log" >&2
	if [[ $budget_status -ne 0 ]] || grep -qE "SCRIPT ERROR|Parse Error" "$LOG_DIR/budget.log"; then
		echo "FAIL: frame budget (log: $LOG_DIR/budget.log)" >&2
		exit 1
	fi
elif [[ "${FRAME_BUDGET:-}" == "required" ]]; then
	echo "FAIL: the frame budget needs xvfb-run" >&2
	exit 1
else
	echo "SKIPPED: no xvfb-run, so draw calls were not checked"
fi
echo "All checks passed."
