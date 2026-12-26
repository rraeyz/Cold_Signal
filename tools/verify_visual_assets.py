"""Reproduce and verify the CC0 visual set before Godot import or release."""
import argparse
import hashlib
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
LOCK = ROOT / "tools/visual_assets.lock.json"


def paths(manifest):
    for model in manifest["polyhaven_models"]:
        name = model["id"]
        path = ROOT / "assets/models" / name / f"{name}_1k.gltf"
        yield path
        scene = json.loads(path.read_text(encoding="utf-8"))
        if not scene.get("meshes"):
            raise ValueError(f"Empty model: {path}")
        for ref in scene["buffers"] + scene.get("images", []):
            resource = (path.parent / ref["uri"]).resolve()
            if not resource.is_relative_to(path.parent):
                raise ValueError(f"Invalid reference: {resource}")
            yield resource
    for entry in manifest["polyhaven_textures"]:
        name = entry["id"]
        for suffix in ("diff", "arm", "nor_gl"):
            folder = ROOT / "assets/textures" / name
            candidates = [folder / f"{name}_{suffix}_1k.{ext}" for ext in ("jpg", "png")]
            files = [p for p in candidates if p.is_file()]
            if len(files) != 1:
                raise ValueError(f"Expected exactly one {suffix} map in {folder}")
            yield files[0]
    for item in manifest["polyhaven_hdri"]:
        yield ROOT / "assets/hdri" / (item["id"] + "_1k.hdr")
    for entry in manifest["ambientcg_decals"]:
        name = entry["id"]
        for suffix in ("Color", "NormalGL", "Opacity"):
            path = ROOT / "assets/textures/decals" / name / f"{name}_1K-PNG_{suffix}.png"
            if suffix != "Opacity" or path.exists():
                yield path


def snapshot():
    data = json.loads((ROOT / "data/asset_manifest.json").read_text(encoding="utf-8"))
    files = {}
    for path in paths(data):
        content = path.read_bytes()
        if not content:
            raise ValueError(f"Empty file: {path}")
        files[path.relative_to(ROOT).as_posix()] = [len(content), hashlib.sha256(content).hexdigest()]
    return {"version": 1, "files": dict(sorted(files.items()))}


def main():
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--write-lock", action="store_true",
                        help="Maintainers only. Record reviewed source changes for version control.")
    args = parser.parse_args()
    try:
        actual = snapshot()
        if args.write_lock:
            LOCK.write_text(json.dumps(actual, indent=2) + "\n", encoding="utf-8")
        expected = json.loads(LOCK.read_text(encoding="utf-8"))
    except (OSError, ValueError, KeyError) as exc:
        raise SystemExit(f"Visual asset verification failed: {exc}") from exc
    if expected != actual:
        old, new = expected["files"], actual["files"]
        changed = [p for p in sorted(old.keys() | new.keys()) if old.get(p) != new.get(p)]
        raise SystemExit("Visual lock mismatch (path, bytes or SHA-256): " + ", ".join(changed))
    print(f"Verified {len(actual['files'])} source files against {LOCK.name}")


if __name__ == "__main__":
    main()
