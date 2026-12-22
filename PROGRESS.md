# Cold Signal — Phase 1 Progress Log (Extended Edition: Case 01 + Bonus Case 02)

| Milestone | Status | Notes |
| --- | --- | --- |
| M0 — Setup & CI | Done | Godot 4.6.2 Forward+/Jolt, audio bus layout, manifests (32 models, 10 textures, 2 HDRIs, 5 decals), fetchers, CI, `CREDITS.md`. |
| M1 — Pure Core + Unit Tests | Done | Pure `scripts/core/`, `case_01_4b.json`, EN/TR localization, 52/52 unit tests. |
| M2 — 3D Apartment 4B + Photorealism | Done | 5-room Apartment 4B, 46 AssetSlots (real Poly Haven glTF verified), PBRMaterialLoader, 5 ReflectionProbes, 7 AmbientCG decals, 3 shaders, Room_Bath reverb + live Jolt Raycast Audio Occlusion. |
| M3 — FPS Player + 3 Tools + 3D Inspect | Done | FPSController (sway Normal/UV flashlight, SubViewport PNG Camera w/ Layer 2 PhotoOnly, EMF 1-5 LED HUD), Inspect3DOverlay, TensionFX, Case4BMain. |
| M4 — 2D Evidence Board + Final Report + Menus | Done | Draggable corkboard clue & real-PNG photo cards, red string linking, 2D police dossiers, 3-question Final Report w/ contradiction hints, Main/Pause/Settings/Controls/Case Closure screens. |
| M5 — Full Case 01 E2E Tests & Handoff | Done | Full end-to-end Case 4B headless playthrough, deterministic save/load round-trip, `LOCAL_HANDOFF.md`. |
| M6 — Audit Polish & Room Watch | Done | Bilingual dynamic UV mirror text (`104.7 — O BURADA` / `IT IS HERE`), `drawer_commode` gating on `clue_receipt`, instant document reading, live Room Watch + Cold-Spot Thermometer HUD, explicit `specular_occlusion` in `project.godot`. |
| M7 — Radio Tuner, Photo Lightbox & Field Log | Done | Interactive 88.0–108.0 MHz Analog FM Radio Tuner (ghost stations + 104.7 lock), Forensic High-Contrast Photo Lightbox (`photo_enhance.gdshader`), draggable Sticky Notes, Auto-Arrange, 4th Field Log tab w/ Bureau Field Tips & transcript replay. |
| M8 — Atmosphere Shaders & Frost FX | Done | Rolling CRT static shader (`crt_static.gdshader`), foggy tarnished mirror glass shader (`mirror_fog.gdshader`), cold-spot frost vignette in `film_post.gdshader` + `TensionFX`. |
| M9 — Bonus Case 02 (Karasu Ward 4) & Bureau Select | Done | Complete second playable episode (`case_02_karasu.json`, 5-room `KarasuWard4` 3D sanatorium wing, 10 new clues, 6 badges, 2 new suspect dossiers, 3 final questions, EN/TR 250-key parity), Multi-Case Bureau File Select & persisted Best Rank profile. |
| M10 — Co-op Sync, Verifier, Export & 1-Click Setup | Done | `CoopSyncBridge` (SHA-256 deterministic action replication & desync recovery), `tools/verify_project.py` in CI, Windows/Linux `export_presets.cfg`, `tools/run_local_setup.{sh,bat}`. |
| M11 — Final 2-Case Verification & Handoff | Done | 154/154 local headless assertions + `verify_project.py` green, updated `LOCAL_HANDOFF.md` & `README.md`, GitHub Actions CI green. |
