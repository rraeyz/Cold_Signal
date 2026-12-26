#!/usr/bin/env bash
# Exercise imported resources with no source folders beside the PCK.
set -euo pipefail
cd "$(dirname "$0")/.."
engine="$(command -v "${GODOT_BIN:-godot}")"
dir="$(mktemp -d)"
echo "Visual export probe: $dir"
"$engine" --headless --export-pack Linux "$dir/ColdSignal.pck" >"$dir/export.log" 2>&1 || {
    tail -40 "$dir/export.log"
    exit 1
}
if grep -E 'SCRIPT ERROR|Parse Error|^ERROR:' "$dir/export.log"; then exit 1; fi
cp tests/packed_visual_probe.gd "$dir/check.gd"
cd "$dir"
XDG_DATA_HOME="$dir/data" "$engine" --headless --main-pack ColdSignal.pck --script "$dir/check.gd" 2>&1 | tee results.log
if grep -E 'SCRIPT ERROR|Parse Error|^ERROR:' results.log; then exit 1; fi
grep -F 'Visual probe: 0 failures' results.log
