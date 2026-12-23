# Cold Signal — Community Modding & Custom Case Authoring Guide

Cold Signal's data-driven architecture (`CaseData`, `CaseState`, `DeductionEngine`, `AssetSlot`, `PBRMaterialLoader`) lets creators author entirely new paranormal forensic investigations without touching the core engine.

## 1. Create a Case Definition JSON (`data/cases/case_custom_*.json`)

Every case file follows `CaseData` schema v1:
- `schema_version`: `1`
- `case_id`: unique snake_case ID (e.g. `case_04_lighthouse`)
- `title_key`, `subtitle_key`: keys present in both `data/i18n/en.json` and `data/i18n/tr.json`
- `rooms`: list of `{ "id": "...", "name_key": "..." }`
- `suspects`: list of `{ "id": "...", "name": "...", "role_key": "...", "statement_key": "...", "alibi_key": "..." }`
- `clues`: list of clues with:
  - `id`, `room` (must exist in `rooms`), `method` (`inspect`, `read`, `uv`, `photo`, `play_audio`, `inspect_3d`)
  - `bonus_badges`: optional array from `["uv", "emf", "photo"]` (never required for base completion — guarantees zero soft-locks!)
  - `title_key`, `summary_key`, `detail_key`
- `final_questions`: 3 deduction questions, each with `id`, `prompt_key`, `options`, `correct_option`, `min_supporting` (>=2), and `supporting_clues`.

## 2. Build the 3D Scene Using Verified CC0 `AssetSlot`s

- Place architectural walls, floors, baseboards, and door frames using `PBRMaterialLoader.get_pbr_material("<texture_id>")`.
- Never construct furniture out of `BoxMesh`/`CylinderMesh`: always place `AssetSlot` nodes referencing IDs from `data/asset_manifest.json`.
- Add `WorldOptHelper.add_wall_occluder(...)` to solid partitions and `WorldOptHelper.ensure_shadow_manager(root, 4)` so active shadow lights never exceed 4.
- Add box-projected `ReflectionProbe`s and AmbientCG `Decal`s via `PBRMaterialLoader.apply_ambientcg_decal(...)`.

## 3. Register in `data/cases/cases_index.json`

Add your entry:
```json
{
  "id": "case_04_lighthouse",
  "data_path": "res://data/cases/case_04_lighthouse.json",
  "world_scene": "res://scenes/world/lighthouse.tscn",
  "menu_btn_key": "menu.case_04_btn",
  "title_key": "case.c4.title",
  "subtitle_key": "case.c4.subtitle"
}
```

## 4. Validate Automatically Before Publishing

Run the built-in quality gates to verify 100% EN/TR parity, zero soft-locks, and 0 script errors:
```bash
python3 tools/analyze_cases.py
python3 tools/verify_project.py
python3 tools/lint_gdscript.py
godot --headless --path . --script res://tests/run_tests.gd
```

## 5. Adding Optional Voiceover Packs

Run `python3 tools/export_vo_script.py` to generate `docs/VO_SCRIPT_TR_EN.md` and `docs/vo_script_tr_en.csv`. Place matching `.ogg` recordings into `assets/audio/vo/en/` or `assets/audio/vo/tr/`.
