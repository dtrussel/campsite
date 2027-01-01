#!/usr/bin/env bash
# Plays the balance sim over many seeds and sums the runs up. A tuning
# aid, not a check. Each argument is one setup: options for
# game/tests/sim/balance_sim.gd (its header lists them), quoted together.
#
#   tools/balance_sim.sh "hero=leo" "hero=leo prepared"
#   tools/balance_sim.sh "hero=leo campsite=lakeshore walled"
#   SEEDS=40 JOBS=2 tools/balance_sim.sh "hero=nela chapter=2 prepared"
#
# SEEDS  how many seeds each setup plays (default 20)
# FIRST  the first of those seeds (default 1): take fresh ones to check
#        numbers you tuned on others
# JOBS   runs at once (default: the machine's cores)
#
# Every run is its own process with its own user://, and the same seed
# always plays the same run, however busy the machine is. Uses `godot`
# on PATH, or $GODOT. On a fresh checkout, import the project first
# (tools/check.sh does). The logs stay in the folder it names.
set -euo pipefail

if [[ $# -eq 0 ]]; then
	set -- "hero=leo" "hero=leo prepared" "hero=nela" "hero=nela prepared"
fi
export GODOT="${GODOT:-godot}"
GAME_DIR="$(cd "$(dirname "$0")/../game" && pwd)"
LOG_DIR="$(mktemp -d)"
export GAME_DIR LOG_DIR

# play <setup number> <seed> <options>
play() {
	local log="$LOG_DIR/$1-$2.log" status=0
	# Godot itself crashes now and then (about 1 run in 100, signal 11 on
	# an engine thread). The same seed plays the same run, so play it again.
	for _ in 1 2 3; do
		status=0
		# shellcheck disable=SC2086 # the options are separate words
		XDG_DATA_HOME="$LOG_DIR/data-$1-$2" timeout 900 "$GODOT" --headless --fixed-fps 60 --path "$GAME_DIR" \
			res://tests/sim/balance_sim.tscn -- $3 "seed=$2" >"$log" 2>&1 || status=$?
		# 134: glibc stopped it over a corrupted heap, with no handle_crash.
		[[ $status -eq 134 ]] || grep -q "^handle_crash" "$log" || break
		mv "$log" "$log.crash"
		echo "note: Godot crashed on '$3' seed $2; playing it again (log: $log.crash)" >&2
	done
	if [[ $status -ne 0 || ! -f "$log" ]] || grep -qE "SCRIPT ERROR|Parse Error|not repeatable" "$log" || ! grep -q "^sim-run: " "$log"; then
		echo "FAIL: '$3' seed $2 (exit $status, log: $log)" >&2
		return 1
	fi
}
export -f play

status=0
for number in $(seq $#); do
	for seed in $(seq "${FIRST:-1}" "$((${FIRST:-1} + ${SEEDS:-20} - 1))"); do
		printf '%s\0%s\0%s\0' "$(printf '%02d' "$number")" "$(printf '%d' "$seed")" "${!number}"
	done
done | xargs -0 -n 3 -P "${JOBS:-$(nproc)}" bash -c 'play "$@"' _ || status=1

XDG_DATA_HOME="$LOG_DIR/data-summary" "$GODOT" --headless --path "$GAME_DIR" \
	res://tests/sim/balance_sim.tscn -- summary "$LOG_DIR"/*.log >"$LOG_DIR/summary.txt" 2>&1 || status=1
grep -E "won [0-9]+ of|^  (night|lost|moves)" "$LOG_DIR/summary.txt" || status=1
echo "logs: $LOG_DIR"
exit $status
