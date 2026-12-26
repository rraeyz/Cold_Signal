#!/usr/bin/env bash
set -euo pipefail

echo "=== Cold Signal — Phase 2 Local 1-Click Setup (Linux/macOS) ==="
echo "[1/5] Fetching all Poly Haven & AmbientCG CC0 3D models, PBR textures, HDRIs, and decals..."
python3 tools/fetch_assets.py --all
python3 tools/verify_visual_assets.py

echo "[2/5] Fetching Kenney CC0 audio packs & auditing remaining audio slots..."
python3 tools/fetch_audio.py

echo "[3/5] Running project integrity & i18n parity audit..."
python3 tools/verify_project.py

GODOT_BIN="${GODOT_BIN:-godot}"
if command -v "$GODOT_BIN" >/dev/null 2>&1; then
  echo "[4/5] Importing Godot 4.8 resources headless..."
  "$GODOT_BIN" --headless --script tools/pack_decals.gd
  "$GODOT_BIN" --headless --path . --import --quit
  echo "[5/5] Running full headless verification suite..."
  "$GODOT_BIN" --headless --path . --script res://tests/run_tests.gd
  echo ""
  echo "[DONE] Ready! Open this folder in Godot 4.8 Editor to bake VoxelGI/LightmapGI and playtest."
else
  echo "[NOTE] 'godot' not found in PATH. Install Godot 4.8-stable or set GODOT_BIN=/path/to/godot."
fi
