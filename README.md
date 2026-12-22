# Cold Signal — Case 01 (4B) & Bonus Case 02 (Karasu Ward 4)

First-person **3D Paranormal Horror Detective + 2D Evidence Board** hybrid built with **Godot 4.6.2 (Standard, GDScript, Forward+, Jolt Physics)**.

## Included Playable Cases
1. **Case 01: Apartment 4B — 03:14 (`case_01_4b`)** — 5-room rain-soaked apartment (Hallway, Living Room, Study, Bedroom, Bathroom), 10 clues, 6 bonus tool badges, 2 suspect dossiers (**Selin Aksoy**, **Kemal Demir**), 3-question deduction report.
2. **Bonus Case 02: Karasu Ward 4 — 1978 Echo (`case_02_karasu`)** — 5-room sealed sanatorium basement wing (Intake Corridor, Observation Room 4, Chief Physician's Office, Archive Storage, Hydrotherapy Room), 10 clues, 6 bonus tool badges, 2 archive suspect dossiers (**Dr. Orhan Alkan**, **Hakan Demir**), revealing the 1978 origin of `KS-78` and `104.7 MHz`.

## Key Features
- **Photorealistic CC0 Pipeline (Zero Procedural Furniture):** All furniture & props placed via `AssetSlot` (32 verified Poly Haven 1K models, 10 PBR materials, 2 night HDRIs, 5 AmbientCG leaking decals — gitignored binaries fetched via `tools/fetch_assets.py`).
- **6 Atmosphere Shaders:** `rain_window`, bilingual `uv_reveal`, `mirror_fog`, `crt_static`, `film_post` (grain, vignette, tension CA, cold-spot frost, viewfinder), and `photo_enhance` (forensic lightbox filter).
- **3 Field Tools + Always-Active Flashlight:** Normal/UV 365nm Flashlight (`F`/`U`), Inspect & 3D Object/Document Viewer (`1`), SLR Camera (`2`, `SubViewport` PNG capture revealing Layer 2 `PhotoOnly` silhouettes), 5-LED EMF Meter (`3`), plus **Interactive Analog 104.7 MHz FM Radio Tuner** and **Cold-Spot Thermometer**.
- **Real 3D Acoustics & Raycast Audio Occlusion:** `Room_Dry`, `Room_Bath` Reverb `Area3D`, `Occluded` 900 Hz low-pass via Jolt `PhysicsRayQueryParameters3D`.
- **Valve-Style 4-Phase Tension Director:** `BUILD_UP` → `SUSTAIN_PEAK` (Surge) → `PEAK_FADE` → `RELAX` with fair counter-play and zero clue loss.
- **2D Evidence Board (`Tab`) & Co-op-Ready Core:** Draggable clue, real-PNG photo, and Sticky Note cards, Auto-Arrange, Forensic Photo Lightbox, red string linking, Field Log + Bureau Field Tips, 3-question Final Report (S/A/B ranks + Bureau Profile), full **EN + TR** (250+ keys, 100% parity), and SHA-256 `CoopSyncBridge`.

## 1-Click Local Phase 2 Setup (RTX / GPU Workstation)
See [`LOCAL_HANDOFF.md`](LOCAL_HANDOFF.md) for the complete Phase 2 guide.
```bash
# Linux / macOS:
./tools/run_local_setup.sh

# Windows:
tools\run_local_setup.bat
```
