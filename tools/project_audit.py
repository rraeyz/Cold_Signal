#!/usr/bin/env python3
"""
Full Project Audit & Metrics Reporter -> generates `docs/AUDIT_REPORT.md`.
"""
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main() -> int:
    gd_files = list((ROOT / "scripts").rglob("*.gd"))
    gd_lines = sum(len(p.read_text(encoding="utf-8").splitlines()) for p in gd_files)
    shaders = list((ROOT / "shaders").glob("*.gdshader"))
    scenes = list((ROOT / "scenes").rglob("*.tscn"))
    cases = json.loads((ROOT / "data/cases/cases_index.json").read_text(encoding="utf-8"))["cases"]
    manifest = json.loads((ROOT / "data/asset_manifest.json").read_text(encoding="utf-8"))
    en = json.loads((ROOT / "data/i18n/en.json").read_text(encoding="utf-8"))
    tr = json.loads((ROOT / "data/i18n/tr.json").read_text(encoding="utf-8"))

    lint_ok = subprocess.run([sys.executable, str(ROOT / "tools/lint_gdscript.py")], capture_output=True).returncode == 0
    case_ok = subprocess.run([sys.executable, str(ROOT / "tools/analyze_cases.py")], capture_output=True).returncode == 0
    verify_ok = subprocess.run([sys.executable, str(ROOT / "tools/verify_project.py")], capture_output=True).returncode == 0

    lines = [
        "# Cold Signal — Automated Project Audit Report",
        "",
        "Generated automatically by `tools/project_audit.py`.",
        "",
        "## Codebase & Content Metrics",
        "",
        "| Metric | Count |",
        "|---|---|",
        f"| GDScript Modules (`scripts/`) | **{len(gd_files)}** ({gd_lines:,} lines) |",
        f"| 3D / UI Scenes (`scenes/`) | **{len(scenes)}** |",
        f"| Atmospheric Shaders (`shaders/`) | **{len(shaders)}** |",
        f"| Playable Cases & Operations | **{len(cases)}** |",
        f"| Verified CC0 Models (Poly Haven) | **{len(manifest['polyhaven_models'])}** |",
        f"| Verified CC0 PBR Textures | **{len(manifest['polyhaven_textures'])}** |",
        f"| Verified CC0 Night HDRIs | **{len(manifest['polyhaven_hdri'])}** |",
        f"| Verified CC0 AmbientCG Decals | **{len(manifest['ambientcg_decals'])}** |",
        f"| EN / TR i18n Keys | **{len(en)} / {len(tr)}** (100% Parity: {len(en) == len(tr)}) |",
        "",
        "## Automated Gate Status",
        "",
        f"- `tools/verify_project.py`: **{'PASS' if verify_ok else 'FAIL'}**",
        f"- `tools/lint_gdscript.py`: **{'PASS' if lint_ok else 'FAIL'}**",
        f"- `tools/analyze_cases.py` (Zero Soft-Lock Graph): **{'PASS' if case_ok else 'FAIL'}**",
        "",
        "## Registered Playable Cases",
        "",
    ]
    for c in cases:
        lines.append(f"- `{c['id']}` → `{c['world_scene']}` (`{c['data_path']}`)")

    docs = ROOT / "docs"
    docs.mkdir(exist_ok=True)
    out = docs / "AUDIT_REPORT.md"
    out.write_text("\n".join(lines) + "\n", encoding="utf-8")
    print(f"Generated {out.relative_to(ROOT)} (verify={verify_ok}, lint={lint_ok}, cases={case_ok})")
    return 0 if (lint_ok and case_ok and verify_ok) else 1


if __name__ == "__main__":
    raise SystemExit(main())
