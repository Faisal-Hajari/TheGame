#!/usr/bin/env bash
# Render frames of a scene to PNGs so they can be looked at (Read the PNG).
# Uses the real renderer, so a window opens briefly; --headless would give blank frames.
# Frame size is the project's viewport size (display/window/size/viewport_*).
#
# Usage: capture.sh OUT_DIR [--path DIR] [--scene res://x.tscn] [--frames N] [--every K]
#   Keeps every K-th frame (default: last frame only). Prints the kept file paths.
# Env:   GODOT=/path/to/godot
set -u

[ $# -ge 1 ] || { sed -n '2,7p' "$0"; exit 2; }
out="$1"; shift
project="."; scene=""; frames=60; every=0
while [ $# -gt 0 ]; do
	case "$1" in
		--path) project="$2"; shift 2 ;;
		--scene) scene="$2"; shift 2 ;;
		--frames) frames="$2"; shift 2 ;;
		--every) every="$2"; shift 2 ;;
		*) echo "capture.sh: unknown argument: $1" >&2; exit 2 ;;
	esac
done

godot="${GODOT:-}"
if [ -z "$godot" ]; then
	for c in godot_console godot_console.exe godot4 godot; do
		if command -v "$c" >/dev/null 2>&1; then godot="$c"; break; fi
	done
fi
[ -n "$godot" ] || { echo "capture.sh: no Godot binary found; set GODOT" >&2; exit 2; }

mkdir -p "$out"
rm -f "$out"/frame*.png "$out"/frame.wav
out_abs="$(cd "$out" && pwd)"
args=(--path "$project" --write-movie "$out_abs/frame.png" --fixed-fps 60 --quit-after "$frames")
[ -n "$scene" ] && args+=(--scene "$scene")
"$godot" "${args[@]}" >"$out_abs/capture.log" 2>&1 || { echo "capture.sh: Godot failed, see $out_abs/capture.log" >&2; exit 1; }
rm -f "$out_abs/frame.wav"

mapfile -t all < <(ls "$out_abs"/frame*.png 2>/dev/null | sort)
[ ${#all[@]} -gt 0 ] || { echo "capture.sh: no frames written" >&2; exit 1; }
if [ "$every" -gt 0 ]; then
	for i in "${!all[@]}"; do
		if [ $((i % every)) -ne 0 ] && [ "$i" -ne $((${#all[@]} - 1)) ]; then rm -f "${all[$i]}"; fi
	done
else
	for i in "${!all[@]}"; do [ "$i" -ne $((${#all[@]} - 1)) ] && rm -f "${all[$i]}"; done
fi
ls "$out_abs"/frame*.png
