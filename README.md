# Cold Signal — Paranormal Forensic Detective (Godot 4.8)

**Cold Signal** is a first-person **3D Forensic Paranormal Detective + 2D Corkboard Deduction** thriller built in **Godot 4.8 (Standard, GDScript, Forward+, Jolt Physics)** for **1–4 players** (zero-cost Host Listen-Server Co-op over LAN / Radmin VPN / ZeroTier / IP), fully localized in **English & Turkish (1529/1529 keys)**.

## Playable Content (5 Complete 3D Worlds)
1. **Case 00 — Bureau Field Training** (*3-min interactive onboarding & calibration room*)
2. **Case 01 — Apartment 4B (03:14)** (*5 rooms, 10 clues, 6 bonus badges, 2 suspects, 104.7 MHz radio mystery*)
3. **Case 02 — Karasu Ward 4 (1978 Echo)** (*5-room abandoned sanatorium ward with hydrotherapy cold core & archive*)
4. **Case 03 — Karasu Relay Tower (Signal Source)** (*5-room industrial relay finale + 3-Case Meta-Board True Ending*)
5. **Operation: Karasu Complex (16-Room Seamless Mega-Map)** (*~30m × 26m, 4 connected wings, original 6-crime forensic detective generator with 4 suspect alibi contradictions, forensic trace matching, Command Hub live monitor, Warrant lock-in & 45s Evidence Containment*)

## Finding your way

Press **H** for a dispatch hint. When a route is available, a marker shows the next doorway or search point for 24 seconds of play. **M** opens the floor plan. Choose **Show passage** to follow the route. The marker is disabled in no-map mode. Once the evidence supports every answer, use **Tab** (default) or the report button on the map to open the final report.

## Key Architecture & Features
- **Photorealistic CC0 Pipeline (Zero Procedural Box Furniture):** 90 verified CC0 assets (62 Poly Haven 1K glTF models with real AABB calibration + leak-free shared `PackedScene` cache, 14 PBR texture sets, 5 night HDRIs, 9 AmbientCG leaking decals), box-projected `ReflectionProbe`s, `rain_window` / `uv_reveal` / `film_post` / `photo_enhance` shaders.
- **High-FPS Optimization:** `BoxOccluder3D` wall culling across all rooms (41 occluders in 16-room Complex), `DynamicShadowManager` capping active world shadows `<= 4`, 4 Graphics Quality Presets (`Low`/`Medium`/`High`/`Ultra`), async threaded `LoadingScreen`.
- **Zero-Cost 1–4 Player Co-op:** `ENetMultiplayerPeer` Host = Server, UDP LAN/Virtual-LAN auto-discovery, 4 Specialist Roles (*Bureau Lead*, *Signal Analyst*, *Forensic Photographer*, *Field Technician*), non-human 4-color remote avatars, `Q` / `F1–F4` 3D pings.
  - The host selects Bureau Training or Karasu Complex and deploys the squad. A returning guest joins the active mission with shared clues, badges, door targets and power. Notes and photo files stay on the local machine.
  - Choose **Save squad progress** in the pause menu. Host the same mission and select **Resume squad** to load it. Squad quicksaves are separate from solo saves.
  - The host shares a draft on the evidence board. Guests can object or withdraw their objection. Editing an answer resets the review. The host confirms closure separately, even when objections remain. Run `bash tools/test_coop.sh --report` to exercise the review with two peers.
  - Run `bash tools/test_coop.sh` for two local ENet processes or `bash tools/test_coop.sh --world` for both players walking the 3D complex. Both commands use temporary profiles.
- **Tactile Forensic Toolkit:** Normal/UV Flashlight, SLR Camera (captures Layer 2 `PhotoOnly` silhouettes + Polaroid Reveal + Darkroom Gallery), 5-LED EMF Meter, Point IR Thermometer (`V`), Crime Markers (`G`), 4s EVP Recorder (`R`), Analog Radio Decryptor, 4-Circuit Breaker Panel, Seeded Safe Keypad, `Tab` Evidence Board (zoom, 3-color strings, suspect profiling, timeline, Obra Dinn partial lock-in), `M` Blueprint Map, `J` Field Notebook, HTML/MD Dossier Exporter.
- **Full Settings, Accessibility & QA:** First-Run Gamma Wizard, 4-Tab Settings (Live Gamma, 5 Audio Buses, Keybind Remapping, Gamepad, Closed Captions, Colorblind EMF, 3 Difficulties, 5 Mutators), Atomic `.tmp`/`.bak` SaveManager + 3 Manual Slots, 12 Achievements, Speedrun Timer, `F9` Dev Console, and a headless regression suite.

## Quick Start
Use Godot 4.8-stable (Standard) and matching 4.8-stable export templates for Windows and Linux. Check `godot --version` before importing.
```bash
python3 tools/fetch_assets.py        # Fetch visual assets (gitignored)
python3 tools/verify_visual_assets.py # Verify pinned CC0 source sizes and SHA-256
python3 tools/fetch_audio.py --locked # 21 verified CC0 effects, requires ffmpeg with libvorbis
python3 tools/verify_project.py      # Verify manifests, 1529/1529 EN/TR parity & red lines
python3 tools/lint_gdscript.py       # Static GDScript quality & red-line linter
python3 tools/analyze_cases.py       # Graph-theory zero-soft-lock verification across all 5 cases
godot --headless --script tools/pack_decals.gd
godot --headless --path . --import --quit
godot --headless --path . --script res://tools/benchmark_scenes.gd
godot --headless --path . --script res://tests/run_tests.gd
```

See [plan.md](plan.md) for the current 4B development plan, lighting and release checks. See [MODDING_AND_CASES.md](MODDING_AND_CASES.md) for custom case authoring.

The benchmark, `python3 tools/project_audit.py` and `godot --headless --path . --script res://tools/prepare_bake_scenes.gd` write local reports to `.qa/`. Run `python3 tools/export_vo_script.py` to regenerate the recording sheet from the bilingual content.


### Offline export verification

Run `bash tools/test_packed_visuals.sh` after the full visual setup and import. The script exports a Linux resource pack to a temporary directory, then checks every mesh, PBR set, HDRI, decal and case in that pack. It leaves the pack and logs there for inspection. For save recovery tests, use `bash tools/test_resume.sh` to create an isolated player profile.
