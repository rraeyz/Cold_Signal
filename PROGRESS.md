# Cold Signal — Phase 1 Progress Log

| Milestone | Status | Notes |
| --- | --- | --- |
| M0 — Setup & CI | Done | Godot 4.6.2 configured, Forward+/Jolt, audio bus layout, manifests, fetchers, CI, CREDITS.md verified. |
| M1 — Pure Core + Unit Tests | Done | Pure `scripts/core/` (7 scripts), `case_01_4b.json`, EN/TR 144-key parity, 52/52 headless unit tests passing. |
| M2 — 3D Apartment 4B + Photorealism | Done | 5-room Apartment 4B, 46 AssetSlots (real Poly Haven glTF verified), PBRMaterialLoader, 5 ReflectionProbes, 7 AmbientCG decals, 3 shaders, Room_Bath reverb + live Jolt Raycast Audio Occlusion; 78/78 tests green. |
| M3 — FPS Player + 3 Tools + 3D Inspect | Done | FPSController (sway Normal/UV flashlight, SubViewport PNG Camera w/ Layer 2 PhotoOnly, EMF 1-5 LED HUD), Inspect3DOverlay, TensionFX, Case4BMain; 91/91 tests passing with 0 errors. |
| M4 — 2D Evidence Board + Final Report + Menus | Done | Draggable corkboard clue & real-PNG photo cards, red string linking, 2D police dossiers, 3-question Final Report w/ contradiction hints, Main/Pause/Settings/Controls/Case Closure screens (EN+TR live); 100/100 tests green. |
| M5 — Full Integration Tests & Handoff | Done | Full end-to-end headless Case 4B playthrough (10/10 clues, 6/6 badges, real PNGs, Surge survival, wrong report rejection, S-Rank closure, save/load round-trip, 0 SCRIPT ERROR), `LOCAL_HANDOFF.md`, CI verification. |
