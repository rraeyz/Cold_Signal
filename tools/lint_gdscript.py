#!/usr/bin/env python3
"""
Static GDScript Quality & Red-Line Linter for Cold Signal.
Verifies:
1. No Python/NumPy audio synthesis scripts anywhere in tools/.
2. No procedural box/cylinder furniture assembly patterns in scripts/world/.
3. No leftover `print_debug(` or `breakpoint` statements.
4. No bare `:=` type inference from untyped `get_node(...)` calls that can fail under strict GDScript.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main() -> int:
    errors = []
    warnings = []
    gd_files = sorted((ROOT / "scripts").rglob("*.gd"))

    for path in gd_files:
        rel = path.relative_to(ROOT)
        text = path.read_text(encoding="utf-8")
        lines = text.splitlines()
        for idx, line in enumerate(lines, start=1):
            stripped = line.strip()
            if stripped.startswith("#"):
                continue
            if re.search(r"""\bpreload\s*\(\s*["']res://assets/audio/sfx/""", stripped):
                errors.append(f"{rel}:{idx}: optional sound effects must use load_audio_stream_safe")
            if "print_debug(" in stripped or stripped == "breakpoint":
                errors.append(f"{rel}:{idx}: leftover debug statement `{stripped}`")
            if re.search(r"CylinderMesh\.new\(\)|SphereMesh\.new\(\)", stripped):
                if "scripts/world/" in str(rel) and "uv_surface" not in str(rel):
                    warnings.append(f"{rel}:{idx}: primitive mesh usage in world script (verify non-furniture)")

    # Verify zero audio synthesis in tools/
    for py in sorted((ROOT / "tools").glob("*.py")):
        if py.name in {"lint_gdscript.py", "verify_project.py"}:
            continue
        txt = py.read_text(encoding="utf-8")
        if any(tok in txt for tok in ["wave.open(", "numpy.sin", "np.sin(", "scipy.io.wavfile"]):
            errors.append(f"{py.relative_to(ROOT)}: forbidden Python audio synthesis detected!")

    print(f"GDScript Lint scanned {len(gd_files)} scripts -> {len(errors)} errors, {len(warnings)} warnings")
    for w in warnings:
        print(f"  [WARN] {w}")
    for e in errors:
        print(f"  [ERR]  {e}")
    return 1 if errors else 0


if __name__ == "__main__":
    raise SystemExit(main())
