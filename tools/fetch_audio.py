#!/usr/bin/env python3
"""Cold Signal — Real CC0 Audio Importer & Manifest Auditor (Zero Synthesis).

Imports downloaded Kenney, itch.io CC0, OpenGameArt, or Sonniss audio archives/folders
(`--from-dir ~/Downloads`) into the exact `assets/audio/` target paths defined in
`data/audio_manifest.json`, and audits all required & optional audio clips cleanly.
"""

from __future__ import annotations

import argparse
import hashlib
import http.client
import io
import subprocess
import tempfile
import time
import urllib.request
import fnmatch
import json
import pathlib
import shutil
import sys
import zipfile

ROOT_DIR = pathlib.Path(__file__).resolve().parent.parent
AUDIO_MANIFEST = ROOT_DIR / "data" / "audio_manifest.json"
AUDIO_EXTS = {".ogg", ".wav", ".mp3"}


def import_kenney_from_dir(manifest: dict, search_dir: pathlib.Path, dry_run: bool) -> int:
    if not search_dir.exists():
        print(f"[NOTE] Directory not found: {search_dir}")
        return 0

    total_extracted = 0
    zips = list(search_dir.glob("*.zip"))
    for pack in manifest.get("kenney_packs", []):
        pack_id = pack["id"]
        pattern = pack.get("zip_glob", "*.zip").lower()
        extract_map: dict[str, str] = pack.get("extract_map", {})

        matched_zip = None
        for zp in zips:
            if fnmatch.fnmatch(zp.name.lower(), pattern):
                matched_zip = zp
                break

        if not matched_zip:
            print(f"[INFO] {pack_id}: download CC0 zip from {pack.get('page_url', 'https://kenney.nl/assets/category:Audio')} into {search_dir}")
            continue

        if dry_run:
            print(f"[DRY-RUN] {pack_id}: would extract {len(extract_map)} clips from {matched_zip.name}")
            continue

        extracted = 0
        with zipfile.ZipFile(matched_zip) as zf:
            names = zf.namelist()
            for src_rel, dst_rel in extract_map.items():
                dst_path = ROOT_DIR / dst_rel
                if dst_path.exists() and dst_path.stat().st_size > 0:
                    continue
                base = pathlib.Path(src_rel).name.lower()
                found = None
                for n in names:
                    if n.lower().endswith("/" + base) or n.lower() == base:
                        found = n
                        break
                if found:
                    dst_path.parent.mkdir(parents=True, exist_ok=True)
                    dst_path.write_bytes(zf.read(found))
                    extracted += 1
        total_extracted += extracted
        print(f"[OK] {pack_id}: extracted {extracted} CC0 clips from {matched_zip.name}")
    return total_extracted


def import_generic_cc0_from_dir(manifest: dict, search_dir: pathlib.Path, dry_run: bool) -> int:
    """Best-effort matcher for downloaded CC0 horror packs (Nick_IT, The2000demon, Signature Sounds, OpenGameArt)."""
    if not search_dir.exists():
        return 0

    kw_map: dict[str, str] = manifest.get("keyword_auto_map", {})
    if not kw_map:
        return 0

    matched_count = 0
    # Scan loose audio files in search_dir (depth <= 2)
    candidates: list[pathlib.Path] = []
    for p in search_dir.rglob("*"):
        if p.is_file() and p.suffix.lower() in AUDIO_EXTS:
            candidates.append(p)

    for kw, dst_rel in kw_map.items():
        dst_path = ROOT_DIR / dst_rel
        if dst_path.exists() and dst_path.stat().st_size > 0:
            continue
        for src in candidates:
            if kw in src.stem.lower():
                target = dst_path.with_suffix(src.suffix.lower())
                if dry_run:
                    print(f"[DRY-RUN] Auto-match '{src.name}' -> {target.relative_to(ROOT_DIR)}")
                else:
                    target.parent.mkdir(parents=True, exist_ok=True)
                    shutil.copy2(src, target)
                    print(f"[OK] Auto-matched '{src.name}' -> {target.relative_to(ROOT_DIR)}")
                matched_count += 1
                break
    return matched_count


def audit_audio(manifest: dict) -> tuple[int, int]:
    present = 0
    missing = 0
    print("\n--- Audio Manifest Audit ---")
    for entry in manifest.get("entries", []):
        p = ROOT_DIR / entry["path"]
        alt_wav = p.with_suffix(".wav")
        opt = entry.get("optional", False)
        if (p.exists() and p.stat().st_size > 0) or (alt_wav.exists() and alt_wav.stat().st_size > 0):
            present += 1
            print(f"  [PRESENT] {entry['id']} -> {entry['path']} ({entry['bus']})")
        else:
            if not opt:
                missing += 1
            tag = "OPTIONAL" if opt else "MISSING"
            print(f"  [{tag}] {entry['id']} -> {entry['path']} | {entry.get('source_hint', '')}")
    print(f"\nAudio summary: {present} present, {missing} required missing (game runs safely with silent fallback).")
    return present, missing


def locked_source(source: dict, cache: pathlib.Path) -> bytes:
    path = cache / source["sha256"]
    size = source["bytes"]
    for attempt in range(3):
        try:
            if path.is_file() and path.stat().st_size == size:
                raw = path.read_bytes()
            else:
                with urllib.request.urlopen(source["url"], timeout=90) as response:
                    raw = response.read(size + 1)
            if len(raw) != size or hashlib.sha256(raw).hexdigest() != source["sha256"]:
                path.unlink(missing_ok=True)
                raise ValueError(f"Source verification failed: {source['url']}")
            if not path.exists():
                cache.mkdir(parents=True, exist_ok=True)
                with tempfile.NamedTemporaryFile(dir=cache, delete=False) as tmp:
                    tmp.write(raw)
                pathlib.Path(tmp.name).replace(path)
            return raw
        except (OSError, ValueError, http.client.HTTPException):
            if attempt == 2:
                raise
            time.sleep(2 ** attempt)


def import_locked(manifest: dict, cache: pathlib.Path, dry_run: bool) -> None:
    """Install only the exact CC0 effects listed in the release manifest."""
    paths = {e["id"]: ROOT_DIR / e["path"] for e in manifest["entries"]}
    with tempfile.TemporaryDirectory(dir=ROOT_DIR, prefix=".audio-") as stage:
        pending = []
        for source in manifest["locked_sources"]:
            if source["license"] != "CC0 1.0":
                raise ValueError("Only reviewed CC0 effects can be installed")
            print("[CC0]", source["author"], source["page"], flush=True)
            if dry_run:
                continue
            raw = locked_source(source, cache)
            for key, clip in source["outputs"].items():
                dst = paths[key]
                if not dst.resolve().is_relative_to((ROOT_DIR / "assets/audio").resolve()):
                    raise ValueError("Output must be inside assets/audio")
                data = raw
                if clip["member"]:
                    with zipfile.ZipFile(io.BytesIO(raw)) as zf:
                        data = zf.read(clip["member"])
                if clip["filter"]:
                    data = subprocess.run([
                        "ffmpeg", "-v", "error", "-i", "pipe:0", "-vn", "-map_metadata", "-1",
                        "-af", clip["filter"], "-ac", "1", "-ar", "44100", "-c:a", "libvorbis",
                        "-q:a", "5", "-fflags", "+bitexact", "-f", "ogg", "pipe:1",
                    ], input=data, stdout=subprocess.PIPE, check=True).stdout
                if not data.startswith(b"OggS") or b"vorbis" not in data[:100]:
                    raise ValueError(f"Invalid Vorbis effect: {key}")
                subprocess.run(["ffmpeg", "-v", "error", "-xerror", "-i", "pipe:0", "-vn", "-abort_on", "empty_output", "-f", "null", "-"], input=data, check=True)
                out = pathlib.Path(stage) / f"{len(pending)}.ogg"
                out.write_bytes(data)
                if dst.exists() and dst.read_bytes() == data:
                    continue
                if dst.exists():
                    raise FileExistsError(f"Existing clip differs, preserving local file: {dst}")
                pending.append((out, dst))
        for out, dst in pending:
            dst.parent.mkdir(exist_ok=True, parents=True)
            out.replace(dst)
        print(f"[OK] Installed {len(pending)} new effects")


def main() -> int:
    parser = argparse.ArgumentParser(description="Import downloaded CC0 audio packs and audit Cold Signal audio slots.")
    parser.add_argument("--from-dir", type=str, default=str(pathlib.Path.home() / "Downloads"),
                        help="Folder containing downloaded CC0 zip/audio packs (default: ~/Downloads).")
    parser.add_argument("--dry-run", action="store_true", help="Preview extraction without writing files.")
    parser.add_argument("--audit-only", action="store_true", help="Only audit present vs missing audio files.")
    parser.add_argument("--locked", action="store_true", help="Download verified CC0 effects, requires FFmpeg with libvorbis.")
    parser.add_argument("--cache", type=pathlib.Path, default=pathlib.Path.home() / ".cache/cold-signal/audio")
    args = parser.parse_args()

    manifest = json.loads(AUDIO_MANIFEST.read_text(encoding="utf-8"))
    if args.locked and not args.audit_only:
        import_locked(manifest, args.cache, args.dry_run)
    elif not args.audit_only:
        src = pathlib.Path(args.from_dir).expanduser()
        import_kenney_from_dir(manifest, src, dry_run=args.dry_run)
        import_generic_cc0_from_dir(manifest, src, dry_run=args.dry_run)
    audit_audio(manifest)
    return 0


if __name__ == "__main__":
    sys.exit(main())
