# Cold Signal — Phase 2 Local Handoff Guide (RTX 4050 PC)

**Phase 1 (100% Cloud Autonomous Build — M0 through M22) is COMPLETE and VERIFIED.**
- **Automated Headless Regression Suite:** **367 / 367 PASS**, **0 FAIL**, **0 `SCRIPT ERROR`**, **0 ObjectDB/RID Leaks**
- **Static Quality Gates:** `verify_project.py` PASS (**554/554 EN/TR i18n keys**, 100% placeholder & overflow parity), `lint_gdscript.py` PASS (**64 GDScript modules, 0 errors, 0 warnings**), `analyze_cases.py` PASS (**5/5 cases zero soft-locks**)
- **5 Playable 3D Worlds Ready for Local RTX Bake:**
  1. `scenes/world/bureau_training.tscn` (*Case 00: Bureau Field Training — 3-min Tutorial*)
  2. `scenes/world/apartment_4b.tscn` (*Case 01: Apartment 4B — 03:14*)
  3. `scenes/world/karasu_ward4.tscn` (*Case 02: Karasu Ward 4 — 1978 Echo*)
  4. `scenes/world/karasu_relay.tscn` (*Case 03: Karasu Relay Tower — Finale*)
  5. `scenes/world/karasu_complex.tscn` (*Operation: 16-Room Seamless Karasu Complex — 1–4 Player Co-op*)

---

## Step 1 — Clone & Fetch All 90 CC0 Visual Assets + 34 CC0 Audio Cues

Because binary assets are `.gitignore`d to keep the Git repository clean and LFS-free, run these commands once on your RTX 4050 PC:

```bash
git clone https://github.com/rraeyz/Cold_Signal.git
cd Cold_Signal

# 1. Fetch all 62 Poly Haven 1K glTF models, 14 PBR texture sets, 5 night HDRIs, and 9 AmbientCG leaking decals:
python3 tools/fetch_assets.py

# 2. Fetch CC0 audio packs (Kenney, Nick_IT Horror, 70 CC0 Horror SFX, Signature Sounds, Little Robot Sound Factory):
python3 tools/fetch_audio.py

# 3. Verify 100% asset/audio presence & project integrity:
python3 tools/verify_project.py
```

### Optional Sonniss GDC Free Audio Bundle & Bilingual VO
- Download the free **Sonniss GDC Game Audio Bundle** (royalty-free commercial license) and drop ambient rain/thunder/industrial hum loops into `assets/audio/` matching `data/audio_manifest.json` (the in-game `DiagnosticsOverlay` audits all 34 cues + 6 audio buses live).
- For optional Turkish/English voiceover, inspect `docs/VO_SCRIPT_TR_EN.md` & `docs/vo_script_tr_en.csv` (**29 cues**) and place `.ogg` recordings under `assets/audio/vo/en/` or `assets/audio/vo/tr/`.

---

## Step 2 — Import Project & 1-Click RTX Bake Preparation (Godot 4.6.2 Standard)

Install **Godot 4.6.2-stable (Standard, Forward+, Jolt Physics)** and run:

```bash
# Import all glTF models, PBR textures, HDRIs, shaders, and audio:
godot --headless --path . --import --quit

# Verify GI modes (GI_MODE_STATIC on architecture, GI_MODE_DYNAMIC on AssetSlots) across all 5 worlds:
godot --headless --path . --script res://tools/prepare_bake_scenes.gd

# Run the 5-Map Performance Benchmark & 367-Assertion Suite locally:
godot --headless --path . --script res://tools/benchmark_scenes.gd
godot --headless --path . --script res://tests/run_tests.gd
```

---

## Step 3 — Local RTX 4050 Lighting Bake (`LightmapGI` + `VoxelGI`) & Darkness Tuning

Open the project in the Godot 4.6.2 Editor (`Forward+`):
1. Open each of the 5 world scenes (`bureau_training.tscn`, `apartment_4b.tscn`, `karasu_ward4.tscn`, `karasu_relay.tscn`, `karasu_complex.tscn`).
2. Each world already mounts unbaked `LightmapGI_Skeleton` and `VoxelGI_Skeleton` nodes plus `ReflectionProbe`s (`box_projection=true`, `interior=true`) and `Ambient Specular Occlusion = enabled`.
3. Bake **`LightmapGI`** (Quality: `High`, Bounces: `3`, Directional: `On`, Denoiser: `OIDN` on RTX 4050) for static walls/floors/ceilings.
4. Bake **`VoxelGI`** for smooth real-time bounce lighting from the player's Normal/UV flashlight and dynamic doors.
5. Eye-check **Volumetric Fog** (`density = 0.018`, `anisotropy = 0.7`), cold window moonlight (`#7fb3ff`) vs warm tungsten (`#ffbe76`, 2700K), and test **Gamma Calibration** (`0.7–1.6`) + **High Visibility (Streamer)** vs **Cold Noir** atmosphere profiles in Settings.
6. Verify **DynamicShadowManager** keeps active shadows strictly `<= 4` on every map (check live with **`F9` Dev Console**!).

---

## Step 4 — 20-Minute Live Horror, Detective & 4-Player Co-op Playtest

1. **Solo Onboarding & Streamer Check (3 min):** Launch `Case 00: Bureau Training`, complete First-Run Gamma Wizard, test flashlight (`F`/`U`), camera Polaroid reveal (`2` + LMB), EMF (`3`), IR Thermometer (`V`), Crime Markers (`G`), EVP (`R`), Blueprint Map (`M`), Field Notebook (`J`), and `Tab` Evidence Board.
2. **Case 01–03 Story Playthrough (15–20 min):** Play *Apartment 4B* -> *Karasu Ward 4* -> *Karasu Relay Tower*, verify Raycast 3D Audio Occlusion behind closed doors, test `Shift+E` quiet door peek vs loud door tension pulse, survive a 03:14 Surge (`F` off + stand still 4s), and unlock the 3-Case Meta-Board True Ending.
3. **16-Room Karasu Complex & 4-Player Listen-Server Co-op:**
   - Open **4-Player Co-op Lobby** from Main Menu -> **Host Room** (UDP `40314`, zero server cost!).
   - Friends on the same LAN, **Radmin VPN**, or **ZeroTier** auto-discover the room on UDP `40315` (or join via `IP:40314`).
   - Test all 4 Specialist Roles, `Q` / `F1–F4` 3D pings, `K` **Command Hub Monitor** (live squad telemetry, 4-suspect alibi matrix, forensic trace matching, Warrant lock-in + 45s Evidence Containment & Extract).

---

## Step 5 — Final Export (Windows & Linux)

1. Install **Godot 4.6.2 Export Templates** in Editor -> `Manage Export Templates`.
2. Export `Windows Desktop (x86_64)` and `Linux (x86_64)` builds directly via `export_presets.cfg`, or push a release tag (`git tag v1.0.0 && git push --tags`) to trigger `.github/workflows/release.yml` which builds & publishes both `.zip` releases automatically!
3. Use `docs/STORE_PAGE_TR_EN.md` for Steam / itch.io bilingual store copy and `docs/AUDIT_REPORT.md` / `docs/BENCHMARK_REPORT.md` as release QA evidence.

---

## Step 6 — Optional 1-Click Google Colab GPU Render (`tools/Cold_Signal_Colab_GPU.ipynb`) & M23–M25 Checklist

- Open `tools/Cold_Signal_Colab_GPU.ipynb` in Google Colab (`T4 / L4 GPU` runtime) and click **Run All** to fetch all 89 CC0 models, run all 389 automated tests, and render 1080p **Forward+ (Volumetric Fog + SSIL + SSR + LiveMirror)** Steam store screenshots directly to your Google Drive.
- New M23–M25 live playtest checkpoints:
  - **Main Menu:** Live 3D rainy-window desk diorama (`MenuDiorama`) + left-rail AAA layout.
  - **4th-Floor Entry Landing:** Start outside Apartment 4B, cross yellow police tape, open brass-plaqued Door `4B` (`[E]`).
  - **Live Planar Mirror (`LiveMirror`):** Inspect Bathroom mirror for live room reflection + tension-driven paranormal distortion.
  - **Detective Signature:** Press **`[I]`** to interrogate suspects & expose lies with evidence, inspect clickable paper document hotspots from the Evidence Board (`Tab`), reconstruct chronology in the **Timeline** tab, cycle 4 **Darkroom Photo Filters**, and press **`[H]`** anytime for non-spoiler Bureau Dispatch hints.

