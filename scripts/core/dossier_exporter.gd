class_name DossierExporter
extends RefCounted

## Exports a real, shareable Bureau Case Closure Dossier (`HTML` + `Markdown`)
## into `user://exports/case_report_<case_id>.{html,md}` containing clues, badges,
## red-string links, field notes, captured photo list, rank, score, and Bureau decision.


static func export_case_dossier(state: CaseState, case_data: CaseData, decision: String = "pending") -> Dictionary:
	if state == null or case_data == null:
		return {"ok": false, "error": "missing_state"}

	var dir_abs := ProjectSettings.globalize_path("user://exports")
	DirAccess.make_dir_recursive_absolute(dir_abs)

	var rank := str(state.report_result.get("rank", "UNCLOSED"))
	var score := int(state.report_result.get("score", 0))
	var mins := int(state.elapsed_seconds) / 60
	var secs := int(state.elapsed_seconds) % 60
	var time_str := "%02d:%02d" % [mins, secs]

	var findings: Array[String] = []
	for photo in state.photos:
		var id := str(photo.get("id",""))
		if not id.is_empty() and id==state.report_result.get("exhibit",""):
			findings.append("Selected exhibit "+id.validate_filename()+".")
			break
	if state.case_id == "case_02_karasu" and state.report_submitted:
		findings.append("Tower access authorized. Return circuit 09.")
		if state.ward_dates == {"fire":"1978","shipment":"1984"}:
			findings.append("1978 ward fire / 1984 shipment.")
	if state.case_id == "case_03_relay":
		if state.relay_test.verified:
			findings.append("Two distinct prompts elicited complementary responses. This establishes a live line, not identity.")
		match state.rescue:
			"confirmed":
				findings.append("Team confirmed Mert Kaya at the service recess, B-17.")
			"team_sent":
				findings.append("Team en route to B-17. Identity unconfirmed.")
			_:
				findings.append("Search unresolved. No confirmation received.")
	if state.ward_gap_verified:
		findings.append("56 minutes elapsed between the outage and the sealing order.")
	if not state.fire_origin_route.is_empty():
		findings.append("Fire origin traced to hydrotherapy.")
	if state.ash_verified:
		findings.append("Wheel tracks through ash indicate a heavy load.")
	if state.carbon.verified:
		findings.append("Carbon copy confirms a 14 °C temperature drop.")
	if not state.shipment_proof.is_empty():
		findings.append("Seal 17 linked to the 1984 shipment by " + ("signature." if state.shipment_proof == "k2_signature" else "carbon copy."))
	if not state.story.get("custody","").is_empty():
		findings.append("4B custody: " + str(state.story.custody))
	if state.attendant_cleared or state.story.get("attendant_cleared",false):
		findings.append("Correction: the attendant requested isolation at 03:13, before the fire. Negligence allegation withdrawn.")

	if state.confirmed_statement("n_return"):
		findings.append("Arslan acknowledged ordering the return line kept open on 9 November. The 14 November cardholder remains unidentified.")
	if state.tower_matches.has(CaseState.ORDER):
		findings.append("The 1979 shutdown affected public feeder A. Service return B still drew current.")
	if state.tower_matches.has(CaseState.TOWER_MANIFEST):
		findings.append("KS-78 identifies two linked parts, brass body 01 and copper winding 02.")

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
	if not findings.is_empty():
		md.append("\n## Verified findings")
		for finding in findings:
			md.append("- " + finding)
	if not state.board_notes.is_empty():
		md.append("")
		md.append("## Detective Field Notes & EVP Logs")
		for n in state.board_notes:
			md.append("- %s" % str(n.get("text", "")))

	var md_path := "user://exports/case_report_%s.md" % case_data.case_id
	var mf := FileAccess.open(md_path, FileAccess.WRITE)
	if not _write(mf, "\n".join(md) + "\n"):
		return {"ok":false,"error":"markdown_write"}

	# 2. Styled Self-Contained HTML Dossier
	var clue_rows := ""
	for cid in state.discovered_clues.keys():
		var badges: Array = state.get_clue_badges(str(cid))
		clue_rows += "<li><code>%s</code> — <span class='badge'>%s</span></li>" % [
			str(cid).xml_escape(), ", ".join(badges).xml_escape() if not badges.is_empty() else "CORE"
		]
	var appendix := ""
	if not findings.is_empty():
		appendix = "<h2>Verified findings</h2><ul>"
		for finding in findings:
			appendix += "<li>" + finding.xml_escape() + "</li>"
		appendix += "</ul>"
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
<h2>Discovered evidence</h2><ul>%s</ul>%s
</body></html>
""" % [case_data.case_id.xml_escape(), case_data.case_id.xml_escape(), rank.xml_escape(), score, time_str, decision.xml_escape(), state.discovered_clues.size(), case_data.clues.size(), state.photos.size(), clue_rows, appendix]

	var html_path := "user://exports/case_report_%s.html" % case_data.case_id
	var hf := FileAccess.open(html_path, FileAccess.WRITE)
	if not _write(hf, html):
		return {"ok":false,"error":"html_write"}

	return {"ok": true, "md_path": md_path, "html_path": html_path, "rank": rank, "score": score}


static func _write(file: FileAccess, content: String) -> bool:
	if file == null:
		return false
	var ok := file.store_string(content)
	file.flush()
	ok = ok and file.get_error() == OK
	file.close()
	return ok
