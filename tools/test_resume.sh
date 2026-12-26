#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")/.."
profile=$(mktemp -d /tmp/cold-resume.XXXXXXXX)
export XDG_DATA_HOME="$profile/data" XDG_CONFIG_HOME="$profile/config"
"${GODOT_BIN:-godot}" --headless --script res://tests/resume_probe.gd 2>&1 | tee "$profile/results.log"
! grep -E 'SCRIPT ERROR|Parse Error|^ERROR:' "$profile/results.log"
grep -F 'Resume probe: 0 failures' "$profile/results.log"
