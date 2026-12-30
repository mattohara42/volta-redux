#!/usr/bin/env bash
#
# One entry point for the four things this project does from a terminal, so the
# command is the same whether a human or Claude types it.
#
#   tools/dev.sh import              reimport after a fresh clone
#   tools/dev.sh test                headless assertions
#   tools/dev.sh play [scene]        run the game (F2 cycles the benches)
#   tools/dev.sh shot SCENE OUT ...  a screenshot from a real running build
#   tools/dev.sh scenarios [filter]  the capture-and-check scenarios CI runs
#   tools/dev.sh route               every room's exit, in order, to the ending
#   tools/dev.sh walkback [filter]   every room can be walked back to its start
#   tools/dev.sh ferries [filter]    ride every ferry, through a hit stop
#   tools/dev.sh enemies [filter]    no enemy buried, every one still drawn
#   tools/dev.sh climbs [filter]     every ladder takes you across its width
#   tools/dev.sh frametime [scene]   frame times in a real build (R3)
#   tools/dev.sh decorate LEVEL STYLE [--replace|--add=KINDS]   a level's [decor], by rule (N2)
#
# CLAUDE.md: the destructive mode is the flag. `shot` does not pass
# --overwrite, so replacing an existing image is something you ask for.
set -euo pipefail

cd "$(dirname "${BASH_SOURCE[0]}")/.."

# $GODOT wins, then the PATH, then the places macOS and Linux actually put it.
find_godot() {
	if [[ -n "${GODOT:-}" ]]; then
		echo "$GODOT"
		return
	fi
	local candidate
	for candidate in godot godot4 Godot; do
		if command -v "$candidate" >/dev/null 2>&1; then
			command -v "$candidate"
			return
		fi
	done
	for candidate in \
		"/Applications/Godot.app/Contents/MacOS/Godot" \
		"$HOME/Applications/Godot.app/Contents/MacOS/Godot" \
		"$HOME/godot/godot"; do
		if [[ -x "$candidate" ]]; then
			echo "$candidate"
			return
		fi
	done
	echo "tools/dev.sh: cannot find Godot. Set GODOT to the binary." >&2
	exit 127
}

GODOT_BIN="$(find_godot)"

# Xvfb is how Linux draws a frame without a screen. macOS has a real one and
# does not need it, which is the only place these two platforms differ here.
with_display() {
	if [[ "$(uname -s)" != "Darwin" ]] && command -v xvfb-run >/dev/null 2>&1; then
		xvfb-run -a "$@"
	else
		"$@"
	fi
}

command="${1:-}"
shift || true

case "$command" in
import)
	"$GODOT_BIN" --headless --path . --import
	;;
test)
	"$GODOT_BIN" --headless --path . --script res://tests/run_tests.gd
	;;
route)
	"$GODOT_BIN" --headless --path . --script res://tools/route_check.gd
	;;
frametime)
	with_display "$GODOT_BIN" --path . --resolution 1280x720 --script res://tools/frame_time.gd -- "${1:-res://scenes/rooms/test_tall.tscn}"
	;;
walkback)
	"$GODOT_BIN" --headless --path . --script res://tools/walk_back_check.gd -- "${1:-}"
	;;
ferries)
	"$GODOT_BIN" --headless --fixed-fps 60 --path . --script res://tools/ferry_check.gd -- "${1:-}"
	;;
enemies)
	"$GODOT_BIN" --headless --fixed-fps 60 --path . --script res://tools/enemy_check.gd -- "${1:-}"
	;;
climbs)
	"$GODOT_BIN" --headless --fixed-fps 60 --path . --script res://tools/climb_check.gd -- "${1:-}"
	;;
decorate)
	"$GODOT_BIN" --headless --path . --script res://tools/decorate.gd -- "$@"
	;;
play)
	if [[ $# -gt 0 ]]; then
		"$GODOT_BIN" --path . "$1"
	else
		"$GODOT_BIN" --path .
	fi
	;;
shot)
	if [[ $# -lt 2 ]]; then
		echo "usage: tools/dev.sh shot SCENE OUT [--zoom=..] [--centre=x,y] [--input=..] [--overwrite]" >&2
		exit 2
	fi
	scene="$1"
	out="$2"
	shift 2
	with_display "$GODOT_BIN" --path . --resolution 1280x720 \
		--script res://tools/capture.gd -- \
		--scene="$scene" --out="$out" "$@"
	echo "wrote $out"
	;;
scenarios)
	# Ported from ci.yml, not wrapped in with_display here: scenarios.py does
	# its own xvfb-run wrapping per invocation, one Godot process per
	# scenario rather than one for the whole command.
	python3 tools/scenarios.py "$GODOT_BIN" "${1:-}"
	;;
*)
	sed -n '3,12p' "${BASH_SOURCE[0]}" | sed 's/^# \{0,1\}//'
	exit 2
	;;
esac
