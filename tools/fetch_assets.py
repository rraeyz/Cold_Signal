#!/usr/bin/env python3
"""Cold Signal — Poly Haven + AmbientCG CC0 Asset Fetcher.

Downloads 1K glTF models (with FBX fallback), 1K PBR textures (Diffuse, nor_gl, arm),
1K Night HDRIs (.hdr), and 1K AmbientCG leaking decals into gitignored `assets/` dirs,
and regenerates `CREDITS.md` automatically.
"""

from __future__ import annotations

import argparse
import concurrent.futures
import hashlib
import io
import time
import json
import pathlib
import sys
import urllib.error
import urllib.request
import zipfile
from datetime import datetime, timezone
from typing import Any

USER_AGENT = "ColdSignal-AssetFetcher/1.0 (https://github.com/rraeyz/Cold_Signal)"
ROOT_DIR = pathlib.Path(__file__).resolve().parent.parent
MANIFEST_PATH = ROOT_DIR / "data" / "asset_manifest.json"
CREDITS_PATH = ROOT_DIR / "CREDITS.md"


def http_get_bytes(url: str, timeout: int = 45) -> bytes:
    req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
    for attempt in range(3):
        try:
            with urllib.request.urlopen(req, timeout=timeout) as resp:
                return resp.read()
        except urllib.error.HTTPError as exc:
            if attempt == 2 or exc.code not in (429, 500, 502, 503, 504):
                raise
        except (urllib.error.URLError, TimeoutError):
            if attempt == 2:
                raise
        time.sleep(2 ** attempt)
    raise RuntimeError("Unreachable retry state")


def http_get_json(url: str, timeout: int = 30) -> dict[str, Any]:
    return json.loads(http_get_bytes(url, timeout=timeout).decode("utf-8"))


def matches_manifest(data: bytes, info: dict[str, Any]) -> bool:
    """Check transfer integrity against Poly Haven's published size and digest."""
    if not data or len(data) != info.get("size"):
        return False
    return hashlib.md5(data, usedforsecurity=False).hexdigest() == info.get("md5")


def download_file(info: dict[str, Any], dest: pathlib.Path, dry_run: bool = False) -> str:
    if not dest.resolve().is_relative_to((ROOT_DIR / "assets").resolve()):
        raise ValueError(f"Invalid asset destination: {dest}")
    if dest.is_file() and matches_manifest(dest.read_bytes(), info):
        return "cached"
    if dry_run:
        return "dry-run"
    data = http_get_bytes(info["url"])
    if not matches_manifest(data, info):
        raise ValueError(f"Size or checksum mismatch: {dest.name}")
    dest.parent.mkdir(parents=True, exist_ok=True)
    tmp = dest.with_suffix(dest.suffix + ".tmp")
    tmp.write_bytes(data)
    tmp.replace(dest)
    return "downloaded"


def fetch_polyhaven_model(entry: dict[str, Any], dry_run: bool) -> dict[str, Any]:
    aid = entry["id"]
    out_dir = ROOT_DIR / "assets" / "models" / aid
    prefs = entry.get("format_preference", ["gltf", "fbx"])
    try:
        meta = http_get_json(f"https://api.polyhaven.com/files/{aid}")
    except Exception as exc:
        return {"id": aid, "kind": "model", "ok": False, "error": f"API error: {exc}"}

    chosen_fmt = None
    pkg = None
    for fmt in prefs:
        if fmt in meta:
            res_dict = meta[fmt]
            for res in ("1k", "2k", "4k"):
                if res in res_dict and fmt in res_dict[res]:
                    chosen_fmt = fmt
                    pkg = res_dict[res][fmt]
                    break
            if pkg:
                break

    if not pkg or not chosen_fmt:
        return {"id": aid, "kind": "model", "ok": False, "error": "No gltf/fbx 1k package"}

    main_url = pkg.get("url")
    if not main_url:
        return {"id": aid, "kind": "model", "ok": False, "error": "Missing main URL"}

    main_name = pathlib.Path(main_url.split("?")[0]).name
    statuses = []

    includes = pkg.get("include", {})
    for rel_path, inc_meta in includes.items():
        inc_url = inc_meta.get("url")
        if inc_url:
            target = (out_dir / rel_path).resolve()
            if not target.is_relative_to(out_dir.resolve()):
                raise ValueError(f"Invalid glTF dependency: {rel_path}")
            statuses.append(download_file(inc_meta, target, dry_run))
    # Publish the scene only after all referenced buffers and textures are present.
    statuses.append(download_file(pkg, out_dir / main_name, dry_run))

    return {
        "id": aid,
        "kind": "model",
        "format": chosen_fmt,
        "ok": True,
        "files": len(statuses),
        "status": "downloaded" if "downloaded" in statuses else statuses[0],
        "source": f"https://polyhaven.com/a/{aid}",
    }


def fetch_polyhaven_texture(entry: dict[str, Any], dry_run: bool) -> dict[str, Any]:
    aid = entry["id"]
    out_dir = ROOT_DIR / "assets" / "textures" / aid
    try:
        meta = http_get_json(f"https://api.polyhaven.com/files/{aid}")
    except Exception as exc:
        return {"id": aid, "kind": "texture", "ok": False, "error": f"API error: {exc}"}

    maps = [
        ("Diffuse", "diff", ("jpg", "png")),
        ("nor_gl", "nor_gl", ("png", "jpg")),
        ("arm", "arm", ("jpg", "png")),
    ]
    statuses = []
    for key, suffix, exts in maps:
        if key not in meta or "1k" not in meta[key]:
            return {"id": aid, "kind": "texture", "ok": False, "error": f"Missing {key} 1k"}
        chosen_url = None
        chosen_ext = None
        for ext in exts:
            if ext in meta[key]["1k"] and "url" in meta[key]["1k"][ext]:
                chosen_url = meta[key]["1k"][ext]["url"]
                chosen_ext = ext
                break
        if not chosen_url:
            return {"id": aid, "kind": "texture", "ok": False, "error": f"No url for {key}"}
        dest = out_dir / f"{aid}_{suffix}_1k.{chosen_ext}"
        statuses.append(download_file(meta[key]["1k"][chosen_ext], dest, dry_run))

    return {
        "id": aid,
        "kind": "texture",
        "ok": True,
        "files": len(statuses),
        "status": "downloaded" if "downloaded" in statuses else statuses[0],
        "source": f"https://polyhaven.com/a/{aid}",
    }


def fetch_polyhaven_hdri(entry: dict[str, Any], dry_run: bool) -> dict[str, Any]:
    aid = entry["id"]
    out_dir = ROOT_DIR / "assets" / "hdri"
    try:
        meta = http_get_json(f"https://api.polyhaven.com/files/{aid}")
        hdr = meta["hdri"]["1k"]["hdr"]
    except Exception as exc:
        return {"id": aid, "kind": "hdri", "ok": False, "error": f"API error: {exc}"}

    dest = out_dir / f"{aid}_1k.hdr"
    status = download_file(hdr, dest, dry_run)
    return {
        "id": aid,
        "kind": "hdri",
        "ok": True,
        "files": 1,
        "status": status,
        "source": f"https://polyhaven.com/a/{aid}",
    }


def fetch_ambientcg_decal(entry: dict[str, Any], dry_run: bool) -> dict[str, Any]:
    aid = entry["id"]
    out_dir = ROOT_DIR / "assets" / "textures" / "decals" / aid
    marker = out_dir / ".fetched"
    required = {f"{aid}_1K-PNG_{suffix}.png" for suffix in ("Color", "NormalGL")}
    if aid == "Leaking006":
        required.add(f"{aid}_1K-PNG_Opacity.png")
    if marker.exists() and all((out_dir / f).is_file() for f in required):
        return {
            "id": aid,
            "kind": "decal",
            "ok": True,
            "files": len(list(out_dir.glob("*"))),
            "status": "cached",
            "source": f"https://ambientcg.com/view?id={aid}",
        }
    try:
        meta = http_get_json(
            f"https://ambientcg.com/api/v2/full_json?id={aid}&include=downloadData"
        )
        found = meta.get("foundAssets", [])
        if not found:
            return {"id": aid, "kind": "decal", "ok": False, "error": "Asset not found"}
        downloads = (
            found[0]
            .get("downloadFolders", {})
            .get("default", {})
            .get("downloadFiletypeCategories", {})
            .get("zip", {})
            .get("downloads", [])
        )
        chosen = None
        for pref in ("1K-PNG",):
            for dl in downloads:
                if dl.get("attribute") == pref and dl.get("fullDownloadPath"):
                    chosen = dl["fullDownloadPath"]
                    break
            if chosen:
                break
        if not chosen:
            return {"id": aid, "kind": "decal", "ok": False, "error": "No 1K zip found"}
    except Exception as exc:
        return {"id": aid, "kind": "decal", "ok": False, "error": f"API error: {exc}"}

    if dry_run:
        return {
            "id": aid,
            "kind": "decal",
            "ok": True,
            "files": 1,
            "status": "dry-run",
            "source": f"https://ambientcg.com/view?id={aid}",
        }

    try:
        raw_zip = http_get_bytes(chosen, timeout=60)
        out_dir.mkdir(parents=True, exist_ok=True)
        extracted = set()
        with zipfile.ZipFile(io.BytesIO(raw_zip)) as zf:
            for member in zf.namelist():
                if pathlib.Path(member).name not in required:
                    continue
                target = out_dir / pathlib.Path(member).name
                tmp = target.with_suffix(".png.tmp")
                tmp.write_bytes(zf.read(member))
                tmp.replace(target)
                extracted.add(target.name)
        if required != extracted:
            raise ValueError(f"Missing decal channels: {required - extracted}")
        marker.write_text(f"{aid}\n", encoding="utf-8")
    except Exception as exc:
        return {"id": aid, "kind": "decal", "ok": False, "error": f"Extract error: {exc}"}

    return {
        "id": aid,
        "kind": "decal",
        "ok": True,
        "files": len(extracted),
        "status": "downloaded",
        "source": f"https://ambientcg.com/view?id={aid}",
    }


def write_credits(manifest: dict[str, Any]) -> None:
    now = datetime.now(timezone.utc).strftime("%Y-%m-%d")
    lines = [
        "# Credits & Third-Party Asset Licenses",
        "",
        f"_Auto-generated from `data/asset_manifest.json` and `data/audio_manifest.json` ({now})._",
        "",
        "All 3D models, PBR materials, HDRIs, and leak decals listed below are **CC0 1.0 Universal (Public Domain)** and fetched on demand via `python3 tools/fetch_assets.py` (excluded from Git).",
        "",
        "## Typography (Bundled in Repository)",
        "- **Liberation Sans & Liberation Mono** — SIL Open Font License 1.1 (`assets/fonts/OFL-LICENSE.txt`).",
        "",
        "## Poly Haven — 3D Models (CC0 1.0)",
        "| Asset ID | Category | Source | License |",
        "| --- | --- | --- | --- |",
    ]
    for m in manifest.get("polyhaven_models", []):
        aid = m["id"]
        lines.append(
            f"| `{aid}` | {m.get('category', 'prop')} | https://polyhaven.com/a/{aid} | CC0 1.0 |"
        )

    lines += [
        "",
        "## Poly Haven — PBR Materials (CC0 1.0)",
        "| Texture ID | Usage | Source | License |",
        "| --- | --- | --- | --- |",
    ]
    for t in manifest.get("polyhaven_textures", []):
        aid = t["id"]
        lines.append(
            f"| `{aid}` | {t.get('usage', '')} | https://polyhaven.com/a/{aid} | CC0 1.0 |"
        )

    lines += [
        "",
        "## Poly Haven — Night HDRIs (CC0 1.0)",
        "| HDRI ID | Usage | Source | License |",
        "| --- | --- | --- | --- |",
    ]
    for h in manifest.get("polyhaven_hdri", []):
        aid = h["id"]
        lines.append(
            f"| `{aid}` | {h.get('usage', '')} | https://polyhaven.com/a/{aid} | CC0 1.0 |"
        )

    lines += [
        "",
        "## AmbientCG — Moisture / Leak Decals (CC0 1.0)",
        "| Decal ID | Usage | Source | License |",
        "| --- | --- | --- | --- |",
    ]
    for d in manifest.get("ambientcg_decals", []):
        aid = d["id"]
        lines.append(
            f"| `{aid}` | {d.get('usage', '')} | https://ambientcg.com/view?id={aid} | CC0 1.0 |"
        )

    lines += [
        "",
        "## Audio Sources (CC0 1.0 / Royalty-Free)",
        "- **Kenney Interface Sounds & Impact Sounds** — https://kenney.nl/assets/category:Audio (CC0 1.0)",
        "- **Freesound CC0 Ambience & Foley** — https://freesound.org (CC0 1.0, see `data/audio_manifest.json`)",
        "- **Sonniss GDC Game Audio Bundles (Optional Phase 2 Polish)** — https://sonniss.com/gameaudiogdc",
        "",
    ]
    sound = json.loads((ROOT_DIR / "data/audio_manifest.json").read_text(encoding="utf-8"))
    lines += ["## Packaged CC0 effects", "", "Source versions, sizes, SHA-256 digests and FFmpeg filters are in `data/audio_manifest.json` under `locked_sources`.", ""]
    for source in sound["locked_sources"]:
        outputs = ", ".join(f"`{key}`" for key in source["outputs"])
        lines.append(f"- [{source['author']}]({source['page']}) ({source['license']}) — {outputs}")
    lines.append("")
    CREDITS_PATH.write_text("\n".join(lines), encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser(description="Fetch CC0 assets for Cold Signal.")
    parser.add_argument("--all", action="store_true", help="Fetch models, textures, hdri, and decals (default).")
    parser.add_argument("--models", action="store_true", help="Fetch Poly Haven 1K models.")
    parser.add_argument("--textures", action="store_true", help="Fetch Poly Haven 1K PBR textures.")
    parser.add_argument("--hdri", action="store_true", help="Fetch Poly Haven 1K Night HDRIs.")
    parser.add_argument("--decals", action="store_true", help="Fetch AmbientCG 1K decals.")
    parser.add_argument("--only", type=str, default="", help="Comma-separated list of specific asset IDs.")
    parser.add_argument("--dry-run", action="store_true", help="Query APIs without writing asset files.")
    parser.add_argument("--credits-only", action="store_true", help="Only regenerate CREDITS.md.")
    parser.add_argument("--workers", type=int, default=6, help="Concurrent download workers.")
    args = parser.parse_args()

    manifest = json.loads(MANIFEST_PATH.read_text(encoding="utf-8"))
    if not args.dry_run:
        write_credits(manifest)
    if args.credits_only:
        print(f"Updated {CREDITS_PATH}")
        return 0

    only_set = {s.strip() for s in args.only.split(",") if s.strip()}
    select_all = args.all or not (args.models or args.textures or args.hdri or args.decals)

    jobs: list[tuple[Any, dict[str, Any]]] = []
    if select_all or args.models:
        for item in manifest.get("polyhaven_models", []):
            if not only_set or item["id"] in only_set:
                jobs.append((fetch_polyhaven_model, item))
    if select_all or args.textures:
        for item in manifest.get("polyhaven_textures", []):
            if not only_set or item["id"] in only_set:
                jobs.append((fetch_polyhaven_texture, item))
    if select_all or args.hdri:
        for item in manifest.get("polyhaven_hdri", []):
            if not only_set or item["id"] in only_set:
                jobs.append((fetch_polyhaven_hdri, item))
    if select_all or args.decals:
        for item in manifest.get("ambientcg_decals", []):
            if not only_set or item["id"] in only_set:
                jobs.append((fetch_ambientcg_decal, item))

    if not jobs:
        print("No matching assets selected.")
        return 0

    results = []
    with concurrent.futures.ThreadPoolExecutor(max_workers=max(1, args.workers)) as pool:
        futures = {pool.submit(fn, item, args.dry_run): (fn, item) for fn, item in jobs}
        for fut in concurrent.futures.as_completed(futures):
            try:
                res = fut.result()
            except (OSError, ValueError, KeyError) as exc:
                fn, item = futures[fut]
                res = {"id": item["id"], "kind": fn.__name__.split("_")[-1],
                       "ok": False, "error": str(exc)}
            results.append(res)
            tag = "OK" if res["ok"] else "FAIL"
            detail = res.get("status", res.get("error", ""))
            print(f"[{tag}] ({res['kind']}) {res['id']}: {detail}")

    failed = [r for r in results if not r["ok"]]
    print(f"\nSummary: {len(results) - len(failed)}/{len(results)} succeeded, {len(failed)} failed.")
    return 0 if not failed else 1


if __name__ == "__main__":
    sys.exit(main())
