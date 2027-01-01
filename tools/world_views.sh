#!/usr/bin/env bash
# Takes the pictures the world's look is judged by, always from the same
# spots: the camp by day, at sunset, at night, and in a night fight.
#
#   tools/world_views.sh <out folder> [low|medium|high] [campsite] [view ...]
#
#   tools/world_views.sh /tmp/before                  all four, on Medium
#   tools/world_views.sh /tmp/before high             all four, on High
#   tools/world_views.sh /tmp/after low day night     just these two
#   tools/world_views.sh /tmp/after medium groves     outside the camp
#   tools/world_views.sh /tmp/after medium lakeshore  all four, at the Lakeshore
#
# The views are day, sunset, night and night-fight; each is saved as
# <view>.png (1280x720), over any picture of that name in the folder. The
# quality is Medium, the game's default, unless one is given. All four take
# about 25 seconds. The views before the last one asked for are always
# played through, so day alone is quick and night-fight alone is not.
#
# The campsite is hollow_wood unless one is named, by its id.
#
# groves is a fifth view, taken only when asked for: the four groves, the
# east lane and the road, each as <place>-day.png, -sunset.png and -night.png.
# close is a sixth: the nearest zoom, at a berry bush with dressing beside
# it, as close-day.png and close-night.png.
#
# lanes is a seventh: each mob lane with imps coming in, and the forest
# edge beside it, as lane-<side>-day.png, edge-<side>-day.png and so on.
#
# It prints a line on what each picture shows (camera, health, mobs,
# messages), the same in every run of the same build, and the day's
# brightness beside the style target's: a guide, never a pass or fail.
# It fails when the night fight lacks something it must show.
#
# Needs xvfb-run but no graphics card. Uses `godot` on PATH, or $GODOT.
# After changing a model or a texture, or adding a script, import first:
#   godot --headless --path game --import
# (a checkout never imported is imported here).
set -euo pipefail

if [[ $# -eq 0 || "$1" == -* ]]; then
	sed -n '2,/^set /{/^set /d;s/^# \{0,1\}//;p}' "$0" >&2
	exit 2
fi
GODOT="${GODOT:-godot}"
GAME_DIR="$(cd "$(dirname "$0")/../game" && pwd)"
out="$(realpath -m "$1")"
quality="${2:-medium}"
shift "$(($# < 2 ? $# : 2))"

WORK_DIR="$(mktemp -d)"
trap 'rm -rf "$WORK_DIR"' EXIT
# Its own user://, so no saved settings or run get into the pictures.
export XDG_DATA_HOME="$WORK_DIR"
log="$WORK_DIR/views.log"

if [[ ! -d "$GAME_DIR/.godot/imported" ]]; then
	echo "importing the project first"
	timeout 600 "$GODOT" --headless --path "$GAME_DIR" --import >/dev/null 2>&1 || true
fi

status=0
timeout 600 xvfb-run -a -s "-screen 0 1280x720x24" \
	"$GODOT" --path "$GAME_DIR" --resolution 1280x720 --fixed-fps 60 --audio-driver Dummy \
	res://tests/sim/world_views.tscn -- "$out" "$quality" "$@" >"$log" 2>&1 || status=$?
grep -E "^world_views:|SCRIPT ERROR|Parse Error" "$log" || tail -20 "$log" >&2
if grep -qE "SCRIPT ERROR|Parse Error" "$log"; then
	status=1
fi
exit $status
