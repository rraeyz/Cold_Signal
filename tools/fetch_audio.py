#!/usr/bin/env python3
"""Cold Signal — Real CC0 Audio Importer & Manifest Auditor (Zero Synthesis).

Imports downloaded Kenney, itch.io CC0, OpenGameArt, or Sonniss audio archives/folders
(`--from-dir ~/Downloads`) into the exact `assets/audio/` target paths defined in
`data/audio_manifest.json`, and audits all required & optional audio clips cleanly.
"""

from __future__ import annotations

import argparse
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


def main() -> int:
    parser = argparse.ArgumentParser(description="Import downloaded CC0 audio packs and audit Cold Signal audio slots.")
    parser.add_argument("--from-dir", type=str, default=str(pathlib.Path.home() / "Downloads"),
                        help="Folder containing downloaded CC0 zip/audio packs (default: ~/Downloads).")
    parser.add_argument("--dry-run", action="store_true", help="Preview extraction without writing files.")
    parser.add_argument("--audit-only", action="store_true", help="Only audit present vs missing audio files.")
    args = parser.parse_args()

    manifest = json.loads(AUDIO_MANIFEST.read_text(encoding="utf-8"))
    if not args.audit_only:
        src = pathlib.Path(args.from_dir).expanduser()
        import_kenney_from_dir(manifest, src, dry_run=args.dry_run)
        import_generic_cc0_from_dir(manifest, src, dry_run=args.dry_run)
    audit_audio(manifest)
    return 0


if __name__ == "__main__":
    sys.exit(main())
