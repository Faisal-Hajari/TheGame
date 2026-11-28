#!/usr/bin/env bash
# Verify a Godot 4 project headlessly: import, parse every script, run a scene,
# run tests. Fails (exit 1) on any SCRIPT ERROR / ERROR line, because Godot
# itself exits 0 for runtime errors and for scenes whose script failed to parse.
#
# Usage: verify.sh [--path DIR] [--scene res://x.tscn] [--frames N] [--no-run] [--no-tests]
# Env:   GODOT=/path/to/godot   (default: first of godot_console, godot4, godot on PATH)
set -u

project="."
scene=""
frames=120
do_run=1
do_tests=1
while [ $# -gt 0 ]; do
	case "$1" in
		--path) project="$2"; shift 2 ;;
		--scene) scene="$2"; shift 2 ;;
		--frames) frames="$2"; shift 2 ;;
		--no-run) do_run=0; shift ;;
		--no-tests) do_tests=0; shift ;;
		-h|--help) sed -n '2,8p' "$0"; exit 0 ;;
		*) echo "verify.sh: unknown argument: $1" >&2; exit 2 ;;
	esac
done

godot="${GODOT:-}"
if [ -z "$godot" ]; then
	for c in godot_console godot_console.exe godot4 godot; do
		if command -v "$c" >/dev/null 2>&1; then godot="$c"; break; fi
	done
fi
if [ -z "$godot" ]; then
	echo "verify.sh: no Godot binary found; set GODOT=/path/to/godot" >&2
	exit 2
fi
if [ ! -f "$project/project.godot" ]; then
	echo "verify.sh: no project.godot in $project" >&2
	exit 2
fi

log_dir="$(mktemp -d)"
trap 'rm -rf "$log_dir"' EXIT
failed=0
# Lines that mean something broke. Godot prints these to stdout/stderr but keeps exit 0.
error_re='SCRIPT ERROR|Parse Error|^ERROR:|^USER ERROR:|Could not find type|Failed to load'

# Strip ANSI colour codes so grep sees plain text.
strip() { sed 's/\x1b\[[0-9;]*m//g'; }

report() { # name logfile exit_code
	local name="$1" log="$2" code="$3" hits
	hits="$(grep -E -A2 "$error_re" "$log" | grep -v '^--$' || true)"
	if [ "$code" -ne 0 ] || [ -n "$hits" ]; then
		echo "FAIL  $name (exit $code)"
		if [ -n "$hits" ]; then echo "$hits" | sed 's/^/      /'; else tail -n 15 "$log" | sed 's/^/      /'; fi
		failed=1
	else
		echo "ok    $name"
	fi
}

# 1. Import: registers class_name types and UIDs. Without it, fresh checkouts
#    report false "Could not find type" errors. Its own output is noisy, so only
#    the exit code counts here.
"$godot" --headless --path "$project" --import >"$log_dir/import.log" 2>&1
code=$?
if [ $code -ne 0 ]; then
	echo "FAIL  import (exit $code)"; strip <"$log_dir/import.log" | tail -n 20 | sed 's/^/      /'; exit 1
fi
echo "ok    import"

# 2. Compile every script outside addons/ and .godot/. Uses check_scripts.gd
#    instead of `--check-only`, which reports false errors for autoload names.
script_dir="$(cd "$(dirname "$0")" && pwd)"
command -v cygpath >/dev/null 2>&1 && script_dir="$(cygpath -m "$script_dir")"
"$godot" --headless --path "$project" -s "$script_dir/check_scripts.gd" 2>&1 \
	| strip | grep -v -E 'GDScript backtrace|\[0\] _process \(.*check_scripts' >"$log_dir/check.log"
report "compile scripts ($(grep -o 'CHECKED [0-9]*' "$log_dir/check.log" | cut -d' ' -f2) found)" \
	"$log_dir/check.log" "${PIPESTATUS[0]}"

# 3. Run the main scene (or --scene) for N frames and watch for runtime errors.
if [ $do_run -eq 1 ]; then
	args=(--headless --path "$project" --quit-after "$frames")
	[ -n "$scene" ] && args+=(--scene "$scene")
	"$godot" "${args[@]}" 2>&1 | strip >"$log_dir/run.log"
	report "run ${scene:-main scene} ($frames frames)" "$log_dir/run.log" "${PIPESTATUS[0]}"
fi

# 4. Tests: GUT if installed, else plain SceneTree scripts tests/**/test_*.gd
#    (each must call quit(0) on pass and quit(1) on failure).
if [ $do_tests -eq 1 ]; then
	if [ -f "$project/addons/gut/gut_cmdln.gd" ]; then
		"$godot" --headless -d --path "$project" -s res://addons/gut/gut_cmdln.gd \
			-gdir=res://tests -ginclude_subdirs -gexit 2>&1 | strip >"$log_dir/gut.log"
		report "GUT tests" "$log_dir/gut.log" "${PIPESTATUS[0]}"
	elif [ -d "$project/tests" ]; then
		while IFS= read -r t; do
			rel="${t#"$project"/}"; rel="${rel#./}"
			"$godot" --headless --path "$project" -s "res://$rel" 2>&1 | strip >"$log_dir/test.log"
			report "test res://$rel" "$log_dir/test.log" "${PIPESTATUS[0]}"
		done < <(find "$project/tests" -name 'test_*.gd' | sort)
	fi
fi

if [ $failed -ne 0 ]; then echo "VERIFY FAILED"; exit 1; fi
echo "VERIFY PASSED"
