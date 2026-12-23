# Cold Signal — Development Progress Log (M0 – M22 COMPLETE)

| Milestone | Scope | Status | Verification |
|---|---|---|---|
| **M0 – M5** | Godot 4.6.2 setup, Pure Core (`CaseData`, `CaseState`, `DeductionEngine`, `TensionDirector`, `I18n`, `SaveManager`), 5-Room Apartment 4B, PBR/AssetSlot/ReflectionProbe/Decal/Shader pipeline, FPS Controller + 3 Tools + 3D Inspect, 2D Evidence Board + Menus | **DONE** | Headless CI GREEN |
| **M6 – M11** | Analog Radio Tuner, Sticky Notes, Photo Lightbox, Case 02 Karasu Ward 4, Co-op SHA-256 Sync Bridge, Real CC0 Audio Pipeline & Raycast 3D Audio Occlusion | **DONE** | Headless CI GREEN |
| **M12** | 90-Asset CC0 Manifest + 62 Real glTF AABB Calibrations, Leak-Free Shared `PackedScene` Cache, `BoxOccluder3D` Wall Occlusion, `DynamicShadowManager` (<=4 shadows), `GraphicsManager` (4 Presets), Async Threaded `LoadingScreen` | **DONE** | 165 / 165 PASS |
| **M13** | `BureauTheme`, `FirstRunWizard` (5-Step Live Gamma Strip), 3D `MenuDiorama`, `CaseBriefingOverlay` (3 Pre-Case Archive Leads), FPS Juice (Strafe Tilt, RMB Focus Zoom, `Shift+E` Quiet Peek, Ceiling Guard, Surface Footsteps, Filament Warmup), `AtmosphereFX` | **DONE** | 178 / 178 PASS |
| **M14** | 4-Circuit `BreakerPanelOverlay`, Seeded 4-Digit `KeypadOverlay`, Radio Sub-Carrier Decryptor, 3D Inspect Forensic Hotspots, `ForensicTools` (IR Thermometer `V`, Crime Markers `G`, 4s EVP Recorder `R`), Polaroid Reveal Card, `PhotoArchiveGallery` | **DONE** | 193 / 193 PASS |
| **M15** | Obra Dinn Partial Lock-In (`1/3->3/3`), Suspect Profiling Red-Pen Contradictions, Chronological Timeline, Evidence Board Zoom/3-Color Strings/Search, Live `BlueprintMapOverlay` (`M`), `FieldNotebook` (`J`) + 3-Tier Hints, `DossierExporter` (HTML+MD) | **DONE** | 204 / 204 PASS |
| **M16** | `Case 00: Bureau Field Training`, `Case 03: Karasu Relay Tower` Finale (100% 90/90 CC0 assets placed), End-of-Case Bureau Decisions, 3-Case `MetaBoardOverlay` True Ending, Free Roam Mode | **DONE** | 219 / 219 PASS |
| **M17** | `PsychDirector` (8 Micro-Events + Deterministic Room Gaslighting on Revisit), Directional `ClosedCaptionsOverlay`, `DiagnosticsOverlay` (Asset/Audio Auditor), `ErrorReportManager` | **DONE** | 226 / 226 PASS |
| **M18** | **4-Player Zero-Cost Listen-Server Co-op** (`CoopNet` Autoload, `ENetMultiplayerPeer` 1 Host + 3 Clients, UDP LAN/Radmin/ZeroTier Auto-Discovery, 4 Specialist Roles, Non-Human 4-Color `RemoteAgentAvatar`, `Q`/`F1-F4` 3D Pings, Live 4-Peer ENet Test) | **DONE** | 241 / 241 PASS |
| **M19** | **Original 16-Room Seamless Karasu Complex Mega-Map (~30m × 26m, 4 Wings)**, `ColdCaseEngine` (6 Real Human Crime Scenarios, 4 Suspects, Forensic Trace Matching, Warrant Lock-In + 45s Evidence Containment & Extract), `BureauProgression` (Credits, Ranks, Tier 1–3 Upgrades, Squad Titles), `CommandHubMonitor` (`K`) | **DONE** | 261 / 261 PASS |
| **M20** | Atomic `.tmp`->rename `SaveManager` + `.bak` Auto-Recovery + 3 Manual Save Slots (`SaveSlotPicker`), 3 Difficulties + 5 Bureau Mutators (`MutatorRules`), 4-Tab `SettingsPanel` Overhaul (Gamma, 5-Bus Audio, Full Keybind Remapping, Gamepad, Accessibility), 12 Persistent Achievements + Speedrun Timer, `CreditsScreen` | **DONE** | 275 / 275 PASS |
| **M21** | 1-Click `tools/prepare_bake_scenes.gd` (`docs/RTX_BAKE_CHECKLIST.json`), `F9` `DevConsoleOverlay`, `tools/export_vo_script.py` (29 TR/EN VO Cues), `tools/lint_gdscript.py`, `tools/analyze_cases.py` (Zero Soft-Lock Graph), `tools/project_audit.py`, `MODDING_AND_CASES.md`, `docs/STORE_PAGE_TR_EN.md`, `.github/workflows/release.yml` | **DONE** | 280 / 280 PASS |
| **M22** | 5-Map Performance & Jolt Physics Benchmark (`tools/benchmark_scenes.gd` -> `docs/BENCHMARK_REPORT.md`), Automated 5-Map Jolt Physics Stuck-Free & Accessibility QA, TR/EN `{placeholder}` & Overflow Lint, **367/367 Headless Regression Suite (0 FAIL, 0 `SCRIPT ERROR`)**, Final `LOCAL_HANDOFF.md` & `README.md` | **DONE** | **367 / 367 PASS** |

---

## Final Verified Cloud Metrics
- **GDScript Modules:** 64 scripts (0 lint errors, 0 lint warnings)
- **Playable 3D Worlds / Cases:** 5 (`case_00_tutorial`, `case_01_4b`, `case_02_karasu`, `case_03_relay`, `case_complex_karasu`)
- **I18n Coverage:** **554 EN keys / 554 TR keys** (100% key parity + 100% `{placeholder}` parity)
- **Verified CC0 Manifest:** 62 Poly Haven models (all 62 placed & calibrated), 14 PBR textures, 5 night HDRIs, 9 AmbientCG leaking decals, 34 CC0 audio cues
- **Headless Test Suite:** **367 passed, 0 failed, 0 `SCRIPT ERROR`, 0 ObjectDB/RID leaks**
