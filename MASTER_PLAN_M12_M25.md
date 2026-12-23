# Cold Signal — Master Expansion Plan (M12 → M22, 52 Atomic Steps)

> Persistent cloud roadmap stored in GitHub so zero items can ever be lost across sessions or context compactions.
> Every milestone is verified with `python3 tools/verify_project.py` + `godot --headless --path . --script res://tests/run_tests.gd` (0 errors) and committed under `İdris Avlar <rraeyz@hotmail.com>`.

## Non-Negotiable Red Lines
1. **NO box/cylinder/sphere furniture** — all furniture & props use `AssetSlot` bound to verified CC0 models; only architectural shells use PBR scene geometry.
2. **NO sterile rooms** — box-projected `ReflectionProbe`s, AmbientCG `Decal`s, lived-in clutter, Ambient Specular Occlusion enabled.
3. **NO Python/NumPy audio synthesis** — real CC0 audio manifest/importers + `default_bus_layout.tres` + Raycast 3D Audio Occlusion.
4. **NO software GI baking in cloud** — keep `LightmapGI`/`VoxelGI` unbaked skeletons for local RTX 4050 baking.
5. **NO 3D live humans, NO 3D hands/arms, NO chasing monsters** — remote co-op players use colored flashlight beam + radio beacon + spatial footsteps + tag.
6. **NO hardcoded user strings** — 100% EN + TR i18n parity.
7. **NO AI attribution** in git commits; always commit as `İdris Avlar <rraeyz@hotmail.com>`.
8. **OPTIMIZATION FIRST** — zero stuttering/freezing: `BoxOccluder3D` on walls, `DynamicShadowManager` (<=4 active shadow lights), `AssetSlot` shared cache, `visibility_range`, throttled checks, async `ResourceLoader` loading, Graphics Presets, automated benchmarks.
9. **ORIGINAL DETECTIVE DNA** — NOT a Phasmophobia ghost-type clone! Real forensic detective gameplay (alibi contradictions, forensic traces/serials, chronological timelines, suspect profiling, warrants) fused uniquely with Cold Signal's 104.7 MHz paranormal echo.

---

## M12 — Asset Manifest Expansion, Headless AABB Calibration & Core Optimization Engine
- [x] **12.1** Expand `data/asset_manifest.json` (+24 verified Poly Haven CC0 models, +3 HDRIs, +4 industrial PBR textures, +4 AmbientCG decals) & update `data/audio_manifest.json` + `tools/fetch_audio.py` with newly discovered free CC0 audio packs.
- [x] **12.2** Fetch Poly Haven models locally (gitignored) & run Godot headless `tools/calibrate_assets.gd` to compute real AABB/pivot/`min_y=0`/scale calibration into `data/asset_calibration.json`.
- [x] **12.3** Optimize `scripts/world/asset_slot.gd` with shared static resource/mesh cache, `data/asset_calibration.json` ground-snap support, `visibility_range_end`, and `distance_fade`.
- [x] **12.4** Build `scripts/world/dynamic_shadow_manager.gd` (throttled 0.25s cap of <=4 active `shadow_enabled=true` lights nearest player) + `scripts/world/world_opt_helper.gd` (`BoxOccluder3D` walls & probe helpers) wired into existing maps.
- [x] **12.5** Build `scripts/ui/loading_screen.gd` (`ResourceLoader.load_threaded_request` async non-freezing loader + 25+ EN/TR tips & archive snippets) + `scripts/core/graphics_manager.gd` (`Low / Medium / High / Ultra RTX` presets & gamma).

## M13 — Bureau UI Theme, First-Run Wizard, Cinematic Briefing, FPS Juice & Atmosphere
- [x] **13.1** Build custom Detective Noir UI Theme (`scripts/ui/bureau_theme.gd` + `assets/themes/bureau_theme.tres`).
- [x] **13.2** Build First-Run Setup Wizard (`scripts/ui/first_run_wizard.gd`: EN/TR, Live Gamma Calibration bar, Audio, Difficulty, Streamer Visibility) + Live 3D Title Screen Diorama in `MainMenu` (with headless/low-spec 2D fallback).
- [x] **13.3** Build Cinematic Typewriter + Live 104.7 MHz Oscilloscope Briefing (`scripts/ui/case_briefing_overlay.gd`, `[SPACE]` skip) + Pre-Case Bureau Archive Desk (pin up to 3 starting leads).
- [x] **13.4** Upgrade `scripts/player/fps_controller.gd`: strafe tilt, RMB zoom (`75°->48°`), `Shift+E` quiet door peek (`20°` vs loud Tension noise), `ShapeCast3D` uncrouch ceiling guard, 0.06s flashlight warmup, context crosshair, flash afterimage, EMF 5 tremor, stamina/breath & composure.
- [x] **13.5** Build `scripts/world/atmosphere_fx.gd`: `LightningController` (0 shadow lights), `GPUParticles3D` dust/cold mist, exterior silhouette + `street_lamp_01` glow, tension-scaled dynamic rain, 3 Visual Atmosphere profiles (`Cold Noir`, `High Visibility / Streamer`, `1978 Retro Film`), and UV footprints/handprints in maps.

## M14 — Interactive World Systems, Radio Cipher, Forensic Tools & Polaroid Camera
- [x] **14.1** Build 4-Circuit Interactive Breaker Panel (`Main`, `Hall/Bath`, `Living`, `Study/Bed`) + Room Wall Light Switches + Interactive Bathroom Faucet (drives mirror fog).
- [x] **14.2** Build 4-Digit Combination Safe/Drawer Overlay (`scripts/ui/keypad_overlay.gd`) linked to Signalis-style Radio Numbers-Station Cipher + Dynamic Replay Seed in `CaseState`.
- [x] **14.3** Upgrade `scripts/ui/radio_tuner_overlay.gd` with Live Oscilloscope Waveform, `Band-Pass` / `Noise Gate` Sub-Carrier Decryptor, EMF 5 live spectrum bar, and Collectible Cassette Archive Player.
- [x] **14.4** Upgrade SLR Camera (`2`): 2.5s Real-Time Polaroid Development Reveal card, PNG Pixel Watermark (`CASE // 03:14 // ISO 1600`), Photo Framing Quality (`CLEAR/PARTIAL/DISTANT`), Side-by-Side Compare + Favorite/Delete, and Main Menu Darkroom Photo Archive Gallery.
- [x] **14.5** Add Tactical Forensic Tools: Point IR Surface Thermometer (`V`), Crime-Scene Evidence Markers / UV Sticks (`G`, max 6), EVP 4s Ambient Recorder (`R`), and 3D Inspect Forensic Hotspots.

## M15 — Next-Gen 2D Evidence Board, Forensic Profiling, Partial Lock-In & Blueprint Map
- [x] **15.1** Upgrade `scripts/ui/evidence_board.gd`: Smooth Zoom (`0.6x–1.6x`) & Pan, 3-Color Labeled Strings (Red/Blue/Yellow), Search & Filter bar.
- [x] **15.2** Add 5th Tab Chronological Timeline Reconstructor + Police Dossier Red-Pen Contradiction Matcher, `PRIME SUSPECT` stamp, and Quick Suspect Profiling.
- [x] **15.3** Add Obra Dinn / Golden Idol Partial Question Lock-In (`1/3 -> 2/3 -> 3/3`), "Ready to Deduce" indicator, 3-Tier Spoiler-Free Progressive Hints (`H`), and toggleable Streamer-Friendly Live Objective Tracker.
- [x] **15.4** Build Live Architectural Blueprint Map (`M` key, `scripts/ui/blueprint_map.gd`): Fog-of-War, clue pins, breaker state, cold-spot rings, EMF 5 zone, `G` markers, `Q` pings, and 4-player co-op arrows.
- [x] **15.5** Build Quick Field Notebook (`J` key), Case Post-Mortem Timeline on `CaseClosure`, and Real Case File Dossier Export (`user://exports/case_report_<id>.html` + `.md`).

## M16 — Story Campaign Completion: Case 00 Tutorial, Case 03 Finale & Meta-Board True Ending
- [x] **16.1** Build Case 00: Bureau Field Training & Calibration Room (`case_00_tutorial.json`, `bureau_training.gd/.tscn`) — fast 3-min streamer-friendly interactive tutorial (skippable).
- [x] **16.2** Build Case 03: Karasu Relay Tower — Signal Source (`case_03_relay.json`, `karasu_relay.gd/.tscn`) — 5 rooms, 10 clues, 6 badges, 2 suspects, radio cipher safe, Poly Haven industrial assets, `rooftop_night` HDRI, EN+TR.
- [x] **16.3** Build End-of-Case Bureau Decision (*Seal File* vs *Go Public*) + Cross-Case Evidence Callbacks persisted in `bureau_profile.json`.
- [x] **16.4** Build 3-Case Meta-Board & True Ending Epilogue (`scripts/ui/meta_board.gd`).
- [x] **16.5** Add Free Roam / Photo Exploration Mode + Karasu District Operation Map selector in Main Menu.

## M17 — Psychological Micro-Events, Room Gaslighting, Surface Audio & Diagnostics
- [x] **17.1** Expand `TensionDirector` & `TensionFX` with Room-Familiarity Tracking and 8 Psychological Micro-Events (`clock_chime_0314`, `mirror_breath`, `emf_ghost_spike`, `bulb_burnout`, `radio_bleed`, `picture_tilt`, `door_ajar_drift`, `shadow_flash_hint`).
- [x] **17.2** Implement Deterministic Room Memory / Subtle Gaslighting on room revisit (tilted frame, shifted chair, brief `03:15->03:14` clock twitch, half-open drawer).
- [x] **17.3** Build Surface-Aware Footsteps (`carpet`/`wood`/`tile`/`concrete`/`metal`) + `AmbienceDirector` + Directional Closed Captions / Sound Radar overlay.
- [x] **17.4** Build In-Game Asset/Audio Status & Bus Test Screen + `ErrorReportManager` (`user://logs/cold_signal_diag.txt`).

## M18 — 4-Player Zero-Cost Listen-Server Co-op (`ENetMultiplayerPeer`), LAN Discovery & 4 Roles
- [x] **18.1** Build `scripts/core/coop_network.gd` (Autoload `CoopNet`): 1 Host + up to 3 Clients (**4 Players Max**, zero server cost), Host-Authoritative `CaseState` RPC replication, SHA-256 verification, Late-Join & Reconnect full snapshot sync.
- [x] **18.2** Build UDP LAN Auto-Discovery (`PacketPeerUDP` for LAN / Radmin VPN / ZeroTier) + manual IP:Port fallback + Co-op Lobby UI (`scripts/ui/coop_lobby.gd`).
- [x] **18.3** Implement 4 Specialist Co-op Roles (`Signal Analyst`, `Forensic Photographer`, `Field Technician`, `Bureau Lead`) + balanced solo `Standard Detective`.
- [x] **18.4** Implement Non-Human 4-Color Remote Co-op Avatars (flashlight beam, radio beacon, floating name/role/distance tag, 3D footsteps, map arrows) + 3D Ping & Quick Radio Comms (`Q` / `F1–F4`).
- [x] **18.5** Write Live Headless 4-Peer Co-op Integration Test (1 Host + 3 Clients on localhost ENet verifying join, roles, sync, late-join snapshot, and pings with 0 errors).

## M19 — Original 16-Room Karasu Complex Mega-Map & "Cold Case Operation" Mode
- [x] **19.1** Build Pure Core `scripts/core/cold_case_engine.gd`: Seeded (`KARASU-XXXX`) original Forensic Detective + Cold Signal Echo generator — 6 Real Human Crime Scenarios, 4 Suspects with alibis/contradictions/forensic traces, Cursed Catalyst + Core Room, 3 Bonus Detective Objectives, and 3-Stage Loop (Command Hub -> Multi-Wing Forensic Investigation -> Warrant Lock-In + 45s Evidence Containment & Extract).
- [x] **19.2** Build `scripts/core/bureau_progression.gd`: Bureau Credits, Detective Ranks, Tier 1–3 Forensic Equipment Upgrades (Flashlight/UV, EMF, Camera, IR/EVP), and Post-Operation Squad Titles.
- [x] **19.3** Build **16-Room Seamless Interconnected Karasu Complex** (`karasu_complex.gd/.tscn`, `case_complex_karasu.json`) — ~30m × 26m, 4 connected wings (Command Security Hub, Apartment 4B Wing, 1978 Ward & Archive Wing, Generator & Relay Wing), locked security doors, inside-unlockable shortcuts, per-wing breakers, `BoxOccluder3D` partitions, `DynamicShadowManager` (<=4 shadows), probes, decals, and 100% Poly Haven `AssetSlot`s.
- [x] **19.4** Build Command Hub Live Monitor UI (`scripts/ui/command_hub_monitor.gd`) inside Security Hub (live 4-player positions, tension graphs, wing power grid, 4 suspect alibi dossiers, forensic trace matcher, Warrant & Containment launch).
- [x] **19.5** Write full Headless E2E tests for Cold Case Engine, 16-room Karasu Complex, Warrant verification, Containment + Extract, and Tier 1–3 equipment progression.

## M20 — Atomic Save Slots, Difficulty/Mutators, Full Settings/Gamma/Keybinds, Gamepad & Achievements
- [x] **20.1** Upgrade `SaveManager` with Atomic `.tmp` -> rename Autosave, `.bak` recovery, and 3 Manual Save Slots per case + Save Slot Picker UI.
- [x] **20.2** Implement 3 Difficulty Modes (`Detective/Streamer`, `Standard`, `Nightmare`) + 5 Custom Bureau Mutators with score multipliers.
- [x] **20.3** Overhaul `SettingsPanel`: Live Gamma Calibration (`0.7–1.6`), FOV, Window/VSync/FPS Cap, Graphics Presets, Atmosphere Profile, 5 Audio Sliders + Live Test, Closed Captions + Subtitle Size, Mouse/Crouch/Sprint options, Full Keybind Remapping + Reset Defaults, Objective Tracker & Speedrun Timer toggles, and Visual Controls Sheet.
- [x] **20.4** Add Full Gamepad Support + Accessibility Pack (head-bob toggle, reduced grain, large subtitles, colorblind EMF LED palette).
- [x] **20.5** Build 12 Persistent Achievements, Speedrun Timer & Best Records, and In-Game Credits Screen.

## M21 — RTX Bake Preparer, Dev Console, VO Script Exporter, Audits & Release Automation
- [x] **21.1** Build `tools/prepare_bake_scenes.gd` (1-click RTX Bake Scene Preparer) + `F9` Dev Telemetry & Fast-Test Console (`scripts/ui/dev_console.gd`).
- [x] **21.2** Build `tools/export_vo_script.py` (`docs/VO_SCRIPT_TR_EN.md` + `.csv` + runtime `assets/audio/vo/{en,tr}/` auto-loader).
- [x] **21.3** Build `tools/lint_gdscript.py`, `tools/analyze_cases.py` (graph-theory zero-soft-lock verification across all cases + Complex), and `tools/project_audit.py` (`docs/AUDIT_REPORT.md`).
- [x] **21.4** Write `MODDING_AND_CASES.md`, `docs/STORE_PAGE_TR_EN.md`, and `.github/workflows/release.yml`.

## M22 — Automated Physics QA, Benchmarks, 350+ Regression Suite & Final Green CI
- [ ] **22.1** Build `tools/benchmark_scenes.gd` measuring load time, node count, shadow count (<=4), occluder count, and Jolt Physics frame time across ALL 5 maps.
- [ ] **22.2** Build Automated 5-Map Jolt Physics Stuck-Free & Door/Clue Accessibility QA in `tests/run_tests.gd`.
- [ ] **22.3** Add TR/EN text overflow & placeholder parity lint in `tools/verify_project.py` + verify 350+ headless assertions with 0 FAIL and 0 script errors.
- [ ] **22.4** Update `LOCAL_HANDOFF.md`, `PROGRESS.md`, `README.md`, check all `[x]` here, verify GREEN GitHub Actions CI, remove continuation trigger, and complete `/goal`.
