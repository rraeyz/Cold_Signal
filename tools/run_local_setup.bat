@echo off
setlocal enabledelayedexpansion

echo === Cold Signal — Phase 2 Local 1-Click Setup (Windows RTX 4050) ===
echo [1/5] Fetching all Poly Haven & AmbientCG CC0 3D models, PBR textures, HDRIs, and decals...
python tools\fetch_assets.py --all
if errorlevel 1 (
    echo [ERROR] Asset download encountered an error. Check internet access and retry.
    exit /b 1
)

python tools\verify_visual_assets.py
if errorlevel 1 exit /b 1

echo [2/5] Fetching Kenney CC0 audio packs & auditing remaining audio slots...
python tools\fetch_audio.py

echo [3/5] Running project integrity & i18n parity audit...
python tools\verify_project.py
if errorlevel 1 exit /b 1

where godot >nul 2>nul
if %errorlevel%==0 (
    echo [4/5] Importing Godot 4.8 resources headless...
    godot --headless --script tools/pack_decals.gd
    if errorlevel 1 exit /b 1
    godot --headless --path . --import --quit
    if errorlevel 1 exit /b 1
    echo [5/5] Running full headless verification suite...
    godot --headless --path . --script res://tests/run_tests.gd
    if errorlevel 1 exit /b 1
    echo.
    echo [DONE] Ready! Open project.godot in Godot 4.8 Editor to bake VoxelGI/LightmapGI and playtest.
) else (
    echo [NOTE] 'godot' not found in PATH. Open project.godot manually in Godot 4.8-stable Editor.
)
endlocal
