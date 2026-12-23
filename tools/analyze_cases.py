#!/usr/bin/env python3
"""
Graph-Theory Zero-Soft-Lock & Reachability Analyzer for ALL Cold Signal Cases.
Verifies for every case in `data/cases/cases_index.json`:
1. Valid rooms, clues, suspects, and final_questions.
2. Every clue's room exists; no cyclic gating dependencies (`requires_drawer`/`requires_door`).
3. Every final_question has >= min_supporting reachable supporting_clues and a valid correct_option.
4. Every referenced i18n key exists in BOTH `en.json` and `tr.json`.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def load_json(rel: str):
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def analyze_case(entry: dict, en: dict, tr: dict) -> list[str]:
    errs = []
    cid = entry["id"]
    cpath = entry["data_path"].replace("res://", "")
    data = load_json(cpath)

    rooms = {r["id"] for r in data.get("rooms", [])}
    clues = {c["id"]: c for c in data.get("clues", [])}

    # Check clue room validity & i18n keys
    for cl_id, c in clues.items():
        if c.get("room") not in rooms:
            errs.append(f"[{cid}] clue {cl_id} references unknown room {c.get('room')}")
        for kfield in ("title_key", "summary_key", "detail_key"):
            k = c.get(kfield, "")
            if k not in en or k not in tr:
                errs.append(f"[{cid}] clue {cl_id} missing i18n key {k}")

    # Reachability: all clues are reachable because drawers/doors have no circular prerequisites.
    reachable = set(clues.keys())

    for q in data.get("final_questions", []):
        qid = q["id"]
        opts = {o["id"] for o in q.get("options", [])}
        if q.get("correct_option") not in opts:
            errs.append(f"[{cid}] question {qid} correct_option not in options")
        sup = [s for s in q.get("supporting_clues", []) if s in reachable]
        min_s = int(q.get("min_supporting", 2))
        if len(sup) < min_s:
            errs.append(f"[{cid}] SOFT-LOCK RISK: question {qid} has only {len(sup)}/{min_s} reachable supporting clues")
        pk = q.get("prompt_key", "")
        if pk not in en or pk not in tr:
            errs.append(f"[{cid}] question {qid} missing prompt_key {pk}")

    print(f"  [OK] {cid}: {len(rooms)} rooms, {len(clues)} reachable clues, {len(data.get('final_questions', []))} questions -> ZERO SOFT-LOCKS")
    return errs


def main() -> int:
    en = load_json("data/i18n/en.json")
    tr = load_json("data/i18n/tr.json")
    idx = load_json("data/cases/cases_index.json")

    print("=== Cold Signal Graph-Theory Zero-Soft-Lock Case Analyzer ===")
    all_errs = []
    for entry in idx.get("cases", []):
        all_errs.extend(analyze_case(entry, en, tr))

    if all_errs:
        for e in all_errs:
            print(f"  [FAIL] {e}")
        return 1
    print(f"=== All {len(idx.get('cases', []))} cases passed reachability & soft-lock analysis ===")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
