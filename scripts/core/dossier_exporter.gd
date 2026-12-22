class_name DossierExporter
extends RefCounted

## Exports a real, shareable Bureau Case Closure Dossier (`HTML` + `Markdown`)
## into `user://exports/case_report_<case_id>.{html,md}` containing clues, badges,
## red-string links, field notes, captured photo list, rank, score, and Bureau decision.


static func export_case_dossier(state: CaseState, case_data: CaseData, decision: String = "seal_file") -> Dictionary:
	if state == null or case_data == null:
		return {"ok": false, "error": "missing_state"}

	var dir_abs := ProjectSettings.globalize_path("user://exports")
	DirAccess.make_dir_recursive_absolute(dir_abs)

	var rank := str(state.report_result.get("rank", "UNCLOSED"))
	var score := int(state.report_result.get("score", 0))
	var mins := int(state.elapsed_seconds) / 60
	var secs := int(state.elapsed_seconds) % 60
	var time_str := "%02d:%02d" % [mins, secs]

	# 1. Markdown Dossier
	var md: Array[String] = [
		"# COLD SIGNAL — BUREAU CASE CLOSURE DOSSIER",
		"",
		"- **Case ID:** `%s`" % case_data.case_id,
		"- **Final Rank:** **%s** (`%d / 100`)" % [rank, score],
		"- **Duration:** `%s`" % time_str,
		"- **Bureau Decision:** `%s`" % decision,
		"- **Clues Discovered:** `%d / %d`" % [state.discovered_clues.size(), case_data.clues.size()],
		"- **Bonus Badges:** `%d / %d`" % [state.get_total_badges_earned(), case_data.get_total_bonus_badges()],
		"- **Photos Captured:** `%d`" % state.photos.size(),
		"- **Evidence Links:** `%d`" % state.board_links.size(),
		"",
		"## Discovered Evidence",
	]
	for cid in state.discovered_clues.keys():
		var badges: Array = state.get_clue_badges(str(cid))
		md.append("- `%s` — badges: `%s`" % [str(cid), ",".join(badges) if not badges.is_empty() else "core"])
	if not state.board_notes.is_empty():
		md.append("")
		md.append("## Detective Field Notes & EVP Logs")
		for n in state.board_notes:
			md.append("- %s" % str(n.get("text", "")))

	var md_path := "user://exports/case_report_%s.md" % case_data.case_id
	var mf := FileAccess.open(md_path, FileAccess.WRITE)
	if mf != null:
		mf.store_string("\n".join(md) + "\n")
		mf.close()

	# 2. Styled Self-Contained HTML Dossier
	var clue_rows := ""
	for cid in state.discovered_clues.keys():
		var badges: Array = state.get_clue_badges(str(cid))
		clue_rows += "<li><code>%s</code> — <span class='badge'>%s</span></li>" % [
			str(cid), ", ".join(badges) if not badges.is_empty() else "CORE"
		]
	var html := """<!doctype html>
<html lang="en"><head><meta charset="utf-8"><title>Cold Signal Dossier — %s</title>
<style>
body{background:#0b1018;color:#dce6f2;font-family:system-ui,sans-serif;max-width:860px;margin:2rem auto;padding:1.5rem;border:1px solid #304560;border-radius:8px;}
h1{color:#f2c265;letter-spacing:1px;} .meta{display:grid;grid-template-columns:repeat(3,1fr);gap:10px;background:#111a28;padding:12px;border-radius:6px;}
.badge{background:#243852;color:#ffd88a;padding:2px 6px;border-radius:4px;font-size:12px;}
</style></head><body>
<h1>COLD SIGNAL // BUREAU CASE DOSSIER</h1>
<div class="meta">
  <div><b>Case:</b> %s</div><div><b>Rank:</b> %s (%d/100)</div><div><b>Time:</b> %s</div>
  <div><b>Decision:</b> %s</div><div><b>Clues:</b> %d/%d</div><div><b>Photos:</b> %d</div>
</div>
<h2>Verified Evidence</h2><ul>%s</ul>
</body></html>
""" % [case_data.case_id, case_data.case_id, rank, score, time_str, decision, state.discovered_clues.size(), case_data.clues.size(), state.photos.size(), clue_rows]

	var html_path := "user://exports/case_report_%s.html" % case_data.case_id
	var hf := FileAccess.open(html_path, FileAccess.WRITE)
	if hf != null:
		hf.store_string(html)
		hf.close()

	return {"ok": true, "md_path": md_path, "html_path": html_path, "rank": rank, "score": score}
