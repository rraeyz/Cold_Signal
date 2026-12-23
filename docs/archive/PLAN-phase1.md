# Cold Signal — Case 4B (Phase 1 Architecture & Execution Plan)

## Overview
**Cold Signal** is a first-person 3D paranormal horror detective game paired with a 2D corkboard deduction interface, built on **Godot 4.6.2 (Standard, GDScript, Forward+, Jolt Physics)**.

Phase 1 (Cloud, autonomous, headless-verified) delivers the complete vertical slice for **Pilot Case 1: "Apartment 4B — 03:14"**, leaving GPU-dependent lighting bakes (`LightmapGI`/`VoxelGI`), volumetric darkness calibration, optional extra sound sourcing, and live playtesting cleanly documented in `LOCAL_HANDOFF.md` for Phase 2 (local RTX 4050 workstation).

## Architecture Principles
1. **Co-op-Ready Pure Core (`scripts/core/`):** Zero `Node3D` dependencies. All state changes flow through `CaseState.apply_action(action: Dictionary) -> Dictionary` with deterministic `serialize()` / `deserialize()`.
2. **Photorealistic CC0 Pipeline (No Box/Cylinder Furniture):** Every prop and piece of furniture is placed via `AssetSlot` nodes bound to verified Poly Haven 1K `.gltf` (or `.fbx` fallback) models and AmbientCG 1K leaking decals, fetched via `tools/fetch_assets.py` (gitignored binaries). Architectural shells include baseboards, door casings, window trims, and Poly Haven PBR materials (`PBRMaterialLoader`).
3. **Real Audio Acoustics & Occlusion (No Synthesis):** `default_bus_layout.tres` provides `Ambience`, `Room_Dry`, `Room_Bath` (reverb), `Occluded` (900 Hz low-pass), and `UI`. `OccludedAudioPlayer3D` performs `PhysicsRayQueryParameters3D` occlusion checks between sound sources and the listener.
4. **Valve-Style 4-Phase Tension Director:** `BUILD_UP` → `SUSTAIN_PEAK` (Surge: breaker trips, flashlight flickers 6s) → `PEAK_FADE` → `RELAX` (20–35s quiet breather). Counter-play: turn flashlight off (`F`) and stay still 4s, or run and wake in the hallway with zero clue loss.
5. **Bilingual I18n (`EN` default + `TR`):** Zero hardcoded user-facing strings; 100% key-driven from `data/i18n/en.json` and `data/i18n/tr.json`.

## Milestones
- **M0 — Setup & CI:** Godot 4.6.2 config, audio buses, manifests, Poly Haven/AmbientCG/Kenney fetchers, GitHub Actions CI, `PLAN.md`, `PROGRESS.md`, `CREDITS.md`.
- **M1 — Pure Core + Unit Tests:** `CaseData`, `CaseState`, `DeductionEngine`, `TensionDirector`, `I18n`, `SaveManager`, `GameSession`, `case_01_4b.json`, `en.json` + `tr.json`, `tests/run_tests.gd`.
- **M2 — 3D Apartment 4B + Photorealism:** 5-room architecture (Hallway, Living Room, Study, Bedroom, Bathroom) with baseboards/casings, `PBRMaterialLoader`, `AssetSlot`, per-room `ReflectionProbe`, AmbientCG `Decal` nodes, `rain_window`/`uv_reveal`/`film_post` shaders, `OccludedAudioPlayer3D`, `Room_Bath` reverb zone, breaker box, doors, drawer, 10 clues, `PhotoOnly` silhouettes, `VoxelGI`/`LightmapGI` scaffolding.
- **M3 — FPS Player + 3 Tools + 3D Inspect:** `fps_controller`, always-on Normal/UV flashlight with sway + `uv_reveal` shader uniforms, Inspect/Camera (`SubViewport` PNG capture to `user://photos/`)/EMF (1–5 LED HUD), 3D object inspector overlay, `TensionFX`.
- **M4 — 2D Evidence Board + Final Report + Menus:** Draggable cards with real captured PNG thumbnails, freeform red string (`board_links`), 3-question Final Report validation, Main Menu, Pause Menu, Case Closure Rank screen.
- **M5 — Full Integration Tests & Phase 2 Handoff:** Headless full-case playthrough simulation, zero `SCRIPT ERROR`, green GitHub Actions CI, and comprehensive `LOCAL_HANDOFF.md`.
