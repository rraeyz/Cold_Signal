#!/usr/bin/env python3
"""Cold Signal — Project Integrity, Red-Line & Localization Auditor.

Verifies:
1. All data JSON files parse cleanly.
2. 100% EN <-> TR i18n key parity.
3. Every i18n key referenced in Case 01 and Case 02 exists in BOTH en.json and tr.json.
4. Zero forbidden Python audio-synthesis imports (numpy/wave/scipy) in tools/.
5. Full Asset Manifest coverage across world scripts, room scenes and resources.
6. Current local CC0 binary asset & audio download progress.
"""

from __future__ import annotations

import json
import pathlib
import re
import sys

ROOT = pathlib.Path(__file__).resolve().parent.parent


def load_json(rel: str) -> dict:
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def main() -> int:
    errors: list[str] = []

    en = load_json("data/i18n/en.json")
    tr = load_json("data/i18n/tr.json")
    asset_manifest = load_json("data/asset_manifest.json")
    audio_manifest = load_json("data/audio_manifest.json")
    cases_index = load_json("data/cases/cases_index.json")

    # 1. EN <-> TR parity
    missing_tr = sorted(set(en.keys()) - set(tr.keys()))
    missing_en = sorted(set(tr.keys()) - set(en.keys()))
    if missing_tr:
        errors.append(f"Keys in en.json missing in tr.json: {missing_tr}")
    if missing_en:
        errors.append(f"Keys in tr.json missing in en.json: {missing_en}")

    # 2. Verify every i18n key referenced inside every case JSON exists in en.json & tr.json
    key_fields = ("title_key", "subtitle_key", "summary_key", "name_key", "role_key",
                  "statement_key", "alibi_key", "detail_key", "prompt_key",
                  "label_key", "contradiction_hint_key", "text_key", "menu_btn_key")

    def check_keys(obj, ctx: str):
        if isinstance(obj, dict):
            for k, v in obj.items():
                if k in key_fields and isinstance(v, str) and v:
                    if v not in en:
                        errors.append(f"{ctx}: i18n key '{v}' missing in en.json")
                    if v not in tr:
                        errors.append(f"{ctx}: i18n key '{v}' missing in tr.json")
                else:
                    check_keys(v, ctx)
        elif isinstance(obj, list):
            for item in obj:
                check_keys(item, ctx)

    check_keys(cases_index, "cases_index.json")
    for entry in cases_index.get("cases", []):
        rel_case = entry["data_path"].replace("res://", "")
        cdata = load_json(rel_case)
        check_keys(cdata, rel_case)
        for suspect in cdata.get("suspects", []):
            if not (suspect.get("name") or suspect.get("name_key")):
                errors.append(f"{rel_case}: missing name or name_key for {suspect.get('id')}")

    # 2b. Verify TR/EN placeholder `{var}` parity, zero empty strings, and UI button overflow guard
    ph_re = re.compile(r"\{[a-zA-Z0-9_]+\}")
    for k in sorted(set(en.keys()) & set(tr.keys())):
        ev, tv = str(en[k]), str(tr[k])
        if not ev.strip() or not tv.strip():
            errors.append(f"Empty translation value for key '{k}'")
        if set(ph_re.findall(ev)) != set(ph_re.findall(tv)):
            errors.append(f"Placeholder mismatch on key '{k}': EN={ph_re.findall(ev)} vs TR={ph_re.findall(tv)}")
        if (k.startswith("menu.") or k.endswith("_btn")) and (len(ev) > 90 or len(tv) > 90):
            errors.append(f"UI button text overflow risk (>90 chars) on '{k}'")

    # 3. Verify zero Python audio synthesis imports in tools/
    forbidden_audio = re.compile(r"\b(import\s+(numpy|wave|scipy|pydub)|from\s+(numpy|wave|scipy|pydub)\s+import)\b")
    for py_file in (ROOT / "tools").glob("*.py"):
        if py_file.name == "verify_project.py":
            continue
        if forbidden_audio.search(py_file.read_text(encoding="utf-8")):
            errors.append(f"Forbidden audio synthesis import detected in {py_file.name}")

    # 4. Verify all manifest asset IDs are used across world scripts, room scenes and resources
    world_code = ""
    for gd in (ROOT / "scripts" / "world").glob("*.gd"):
        world_code += "\n" + gd.read_text(encoding="utf-8")

    model_ids = {m["id"] for m in asset_manifest["polyhaven_models"]}
    placements = set()
    for path in (ROOT / "scenes" / "world").rglob("*"):
        if path.suffix not in {".tscn", ".tres"}:
            continue
        source = path.read_text(encoding="utf-8")
        world_code += "\n" + source
        for model in re.findall(r'^asset_id = "([^"]*)"', source, re.M):
            if model not in model_ids:
                errors.append(f"Unknown asset in {path.name}: {model}")
        if path.parent.name != "4b" or path.suffix != ".tscn":
            continue
        for node in re.split(r"^\[node ", source, flags=re.M):
            if not re.search(r"^asset_id = ", node, re.M):
                continue
            match = re.search(r'^placement_id = "([^"]+)"', node, re.M)
            key = match.group(1) if match else ""
            if not key.startswith(path.stem + ".") or key in placements:
                errors.append(f"Invalid or duplicate placement in {path.name}: {key!r}")
            placements.add(key)

    for m in asset_manifest.get("polyhaven_models", []):
        if f'"{m["id"]}"' not in world_code:
            errors.append(f"Poly Haven model '{m['id']}' not placed in any 3D world")
    for t in asset_manifest.get("polyhaven_textures", []):
        if f'"{t["id"]}"' not in world_code:
            errors.append(f"Poly Haven texture '{t['id']}' not bound in any 3D world")
    for d in asset_manifest.get("ambientcg_decals", []):
        if f'"{d["id"]}"' not in world_code:
            errors.append(f"AmbientCG decal '{d['id']}' not placed in any 3D world")

    # 5. Summary of local binary download readiness (informational only)
    models_present = sum(1 for m in asset_manifest["polyhaven_models"] if (ROOT / "assets" / "models" / m["id"]).exists())
    tex_present = sum(1 for t in asset_manifest["polyhaven_textures"] if (ROOT / "assets" / "textures" / t["id"]).exists())
    hdri_present = sum(1 for h in asset_manifest["polyhaven_hdri"] if (ROOT / "assets" / "hdri" / f'{h["id"]}_1k.hdr').exists())
    decals_present = sum(1 for d in asset_manifest["ambientcg_decals"] if (ROOT / "assets" / "textures" / "decals" / d["id"]).exists())
    req_audio = [a for a in audio_manifest["entries"] if not a.get("optional", False)]
    opt_audio = [a for a in audio_manifest["entries"] if a.get("optional", False)]
    req_audio_present = sum(1 for a in req_audio if (ROOT / a["path"]).exists())
    opt_audio_present = sum(1 for a in opt_audio if (ROOT / a["path"]).exists())

    print("=== Cold Signal Project Verification ===")
    print(f"  I18n parity     : EN={len(en)} keys, TR={len(tr)} keys")
    print(f"  Playable cases  : {len(cases_index.get('cases', []))} ({', '.join(c['id'] for c in cases_index.get('cases', []))})")
    print(f"  Local CC0 assets: models {models_present}/{len(asset_manifest['polyhaven_models'])}, "
          f"textures {tex_present}/{len(asset_manifest['polyhaven_textures'])}, "
          f"hdri {hdri_present}/{len(asset_manifest['polyhaven_hdri'])}, "
          f"decals {decals_present}/{len(asset_manifest['ambientcg_decals'])}")
    print(f"  Local CC0 audio : {req_audio_present}/{len(req_audio)} required, {opt_audio_present}/{len(opt_audio)} optional VO")

    if errors:
        print("\nERRORS FOUND:")
        for e in errors:
            print(f"  [FAIL] {e}")
        return 1

    print("\n[OK] All project integrity, i18n parity, red-line, and manifest checks passed.")
    return 0


if __name__ == "__main__":
    sys.exit(main())
