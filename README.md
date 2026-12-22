# Cold Signal — Case 4B (03:14)

First-person **3D Paranormal Horror Detective + 2D Evidence Board** hybrid built with **Godot 4.6.2 (Standard, GDScript, Forward+, Jolt Physics)**.

## Pilot Case 1: Apartment 4B — 03:14
- **5-Room Photorealistic Apartment Shell:** Hallway, Living Room, Study, Bedroom, Bathroom with baseboards, door casings, hinged doors, rainy night windows (`rain_window.gdshader`), per-room box-projected `ReflectionProbe`s, AmbientCG leaking `Decal`s, `Room_Bath` Reverb `Area3D`, and Raycast 3D Audio Occlusion.
- **Zero Procedural Furniture:** All 32 furniture & prop models are bound via `AssetSlot` to verified Poly Haven 1K CC0 `.gltf`/`.fbx` assets (fetched on demand via `tools/fetch_assets.py` and excluded from Git).
- **3 Field Tools + Always-Active Flashlight:** Normal / 365nm UV Flashlight (`F`/`U`, driving `uv_reveal.gdshader`), Inspect + 3D rotatable evidence overlay (`1`), SLR Camera (`2`, `SubViewport` PNG capture revealing `PhotoOnly` Layer 2 silhouettes), and 5-LED EMF Meter (`3`).
- **4-Phase Tension Director:** `BUILD_UP` → `SUSTAIN_PEAK` (Surge) → `PEAK_FADE` → `RELAX` with fair counter-play and zero clue loss.
- **2D Evidence Board (`Tab`) & Final Report:** Draggable clue & real-PNG photo cards, red string linking, 2D police suspect dossiers, 3-question contradiction validation, S/A/B evaluation ranks, and full **EN + TR** localization.

## Quick Start (Local Phase 2 — GPU / RTX Setup)
See [`LOCAL_HANDOFF.md`](LOCAL_HANDOFF.md) for the complete step-by-step Phase 2 guide (CC0 asset fetch, audio setup, `LightmapGI`/`VoxelGI` bake, darkness tuning, playtest, and export).

```bash
python3 tools/fetch_assets.py --all
python3 tools/fetch_audio.py
godot --headless --path . --import --quit
godot --headless --path . --script res://tests/run_tests.gd
```

## Documentation
- [`PLAN.md`](PLAN.md) — Architecture & milestone plan
- [`PROGRESS.md`](PROGRESS.md) — Phase 1 completion log
- [`LOCAL_HANDOFF.md`](LOCAL_HANDOFF.md) — Phase 2 local RTX 4050 handoff & bake guide
- [`CREDITS.md`](CREDITS.md) — Auto-generated CC0 & OFL licenses
