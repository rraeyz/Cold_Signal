#!/usr/bin/env bash
# Run from a graphical session. Extra engine flags precede the script.
set -euo pipefail
cd "$(dirname "$0")/.."
out="$(mktemp -d)"
shots=12
mode=()
if [[ "${1:-}" == --arrival ]]; then
    mode=(--arrival)
    shots=7
    shift
fi
if [[ "${1:-}" == --profile-views ]]; then
    mode+=(--profile-views)
    shift
fi
export XDG_DATA_HOME="$out/data" XDG_CONFIG_HOME="$out/config"
export GITHUB_SHA="$(git rev-parse HEAD)"
if ! git diff --quiet HEAD; then GITHUB_SHA+="-dirty"; fi
"${GODOT_BIN:-godot}" --audio-driver Dummy --windowed "$@" --script res://tools/capture_4b.gd -- --strict "${mode[@]}" 2>&1 | tee "$out/log"
if grep -E 'SCRIPT ERROR|Parse Error|^ERROR:' "$out/log"; then exit 1; fi
test "$(grep -c '^Captured ' "$out/log")" -eq "$shots"
