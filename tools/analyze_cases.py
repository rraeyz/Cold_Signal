#!/usr/bin/env python3
"""
Static case schema and proof-set analysis. Physical traversal requires Godot tests.
Verifies for every case in `data/cases/cases_index.json`:
1. Valid rooms, clues, suspects, and final_questions.
2. Every registered clue belongs to a known room.
3. Every final_question has >= min_supporting reachable supporting_clues and a valid correct_option.
4. Every referenced i18n key exists in BOTH `en.json` and `tr.json`.
"""
import json
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def load_json(rel: str):
    return json.loads((ROOT / rel).read_text(encoding="utf-8"))


def enumerate_proofs(data: dict, clues: dict) -> list[str]:
    """Search all subsets with conditional facts off and on. Does not infer traversal."""
    errors = []
    required = data["final_questions"]
    ids = sorted(clues)
    for enabled in (False, True):
        accepted = []
        for mask in range(1 << len(ids)):
            owned = {key for bit, key in enumerate(ids) if mask & (1 << bit)}
            if data["case_id"] == "case_02_karasu" and not {"clue_k2_evac_order", "clue_k2_melted_clock"} <= owned:
                continue
            for q in required:
                if len(owned.intersection(q["supporting_clues"])) < q["min_supporting"]:
                    break
                if q.get("primary_clue") not in owned and not (enabled and q.get("alternative_fact")):
                    break
            else:
                accepted.append(sorted(owned))
        if not accepted:
            errors.append(f'{data["case_id"]} has no proof set with extra facts={enabled}')
            continue
        smallest = min(accepted, key=len)
        facts = [q.get("alternative_fact") for q in required if q.get("primary_clue") not in smallest]
        print(f'    facts={enabled} valid={len(accepted)}/{1<<len(ids)} minimum={smallest} extra={facts}')
    return errors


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

    # Static references only.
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

    if cid in ("case_01_4b","case_02_karasu","case_03_relay"):
        for q in data["final_questions"]:
            if q.get("primary_clue") not in q["supporting_clues"] or len(set(q["supporting_clues"])) != 3:
                errs.append(f"{cid} invalid primary source for {q['id']}")
        errs.extend(enumerate_proofs(data, clues))
    if not errs:
        print(f"  [OK] {cid}: {len(rooms)} rooms, {len(clues)} clue references")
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
    print(f"=== All {len(idx.get('cases', []))} cases passed static checks ===")
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
