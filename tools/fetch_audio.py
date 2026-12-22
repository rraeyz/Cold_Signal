#!/usr/bin/env python3
"""Cold Signal — Real CC0 Audio Fetcher & Verifier (No Audio Synthesis).

Fetches official Kenney CC0 audio archives where reachable and audits all
entries in `data/audio_manifest.json`, listing any missing Freesound CC0 or
Sonniss GDC files for Phase 2 local setup.
"""

from __future__ import annotations

import argparse
import io
import json
import pathlib
import sys
import urllib.request
import zipfile

USER_AGENT = "ColdSignal-AudioFetcher/1.0 (https://github.com/rraeyz/Cold_Signal)"
ROOT_DIR = pathlib.Path(__file__).resolve().parent.parent
AUDIO_MANIFEST = ROOT_DIR / "data" / "audio_manifest.json"


def download_kenney_packs(manifest: dict, dry_run: bool) -> None:
    for pack in manifest.get("kenney_packs", []):
        pack_id = pack["id"]
        url = pack["url"]
        extract_map: dict[str, str] = pack.get("extract_map", {})

        missing_targets = [
            (src, ROOT_DIR / dst)
            for src, dst in extract_map.items()
            if not (ROOT_DIR / dst).exists()
        ]
        if not missing_targets:
            print(f"[CACHED] {pack_id}: all mapped CC0 files present.")
            continue

        if dry_run:
            print(f"[DRY-RUN] {pack_id}: would fetch {url} for {len(missing_targets)} files.")
            continue

        try:
            req = urllib.request.Request(url, headers={"User-Agent": USER_AGENT})
            with urllib.request.urlopen(req, timeout=45) as resp:
                raw_zip = resp.read()
            with zipfile.ZipFile(io.BytesIO(raw_zip)) as zf:
                names = set(zf.namelist())
                extracted = 0
                for src_rel, dst_path in missing_targets:
                    match = src_rel if src_rel in names else None
                    if not match:
                        base = pathlib.Path(src_rel).name
                        for n in names:
                            if n.endswith("/" + base) or n == base:
                                match = n
                                break
                    if match:
                        dst_path.parent.mkdir(parents=True, exist_ok=True)
                        dst_path.write_bytes(zf.read(match))
                        extracted += 1
                print(f"[OK] {pack_id}: extracted {extracted}/{len(missing_targets)} CC0 clips.")
        except Exception as exc:
            print(f"[WARN] {pack_id}: could not download ({exc}). Safe silent fallback active.")


def audit_audio(manifest: dict) -> tuple[int, int]:
    present = 0
    missing = 0
    print("\n--- Audio Manifest Audit ---")
    for entry in manifest.get("entries", []):
        p = ROOT_DIR / entry["path"]
        opt = entry.get("optional", False)
        if p.exists() and p.stat().st_size > 0:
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
    parser = argparse.ArgumentParser(description="Fetch CC0 Kenney packs and audit Cold Signal audio files.")
    parser.add_argument("--dry-run", action="store_true", help="Do not download archives.")
    parser.add_argument("--audit-only", action="store_true", help="Only check which audio files exist on disk.")
    args = parser.parse_args()

    manifest = json.loads(AUDIO_MANIFEST.read_text(encoding="utf-8"))
    if not args.audit_only:
        download_kenney_packs(manifest, dry_run=args.dry_run)
    audit_audio(manifest)
    return 0


if __name__ == "__main__":
    sys.exit(main())
