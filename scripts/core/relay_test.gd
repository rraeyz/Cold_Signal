class_name RelayTest
extends RefCounted
## Integer tenths keep the two reference marks stable through JSON and dragging.
const TAPE := "clue_k3_relay_tape"
const REEL := "clue_k3_projector_reel"
const MARKS := [[20,60],[35,75],[10,50]]
const PATTERNS := [3,5,6,9,10,12]
var offsets := [0,0,0]
var isolated := false
var fixed := 10
var questions := []
var verified := false


func aligned() -> bool:
	for track in [1,2]:
		for i in 2:
			if absi(MARKS[track][i]+offsets[track]-MARKS[0][i])>1:
				return false
	return true


func options() -> Array:
	return PATTERNS.filter(func(n: int) -> bool: return n!=fixed and n!=(15^fixed))


func live_channel() -> int:
	return 1 if fixed in [3,6,10] else 0


func reply(question: int, channel: int) -> int:
	return 15^question if channel==live_channel() else fixed


func apply(action: Dictionary) -> bool:
	match action.get("command"):
		"move":
			var row: Variant = action.get("row")
			var value: Variant = action.get("offset")
			if isolated or row not in [1,2] or not value is int or absi(value)>25:
				return false
			offsets[row] = value
		"reset":
			if isolated:
				return false
			offsets = [0, 0, 0]
		"isolate":
			if not aligned():
				return false
			isolated = true
		"send":
			var q: Variant = action.get("pattern")
			if not isolated or not q is int or not q in options():
				return false
			if questions.has(q):
				return action.get("request_id")==questions.find(q)+1
			if questions.size()>=2 or action.get("request_id")!=questions.size()+1:
				return false
			questions.append(q)
		"identify":
			if questions.size()!=2 or action.get("channel")!=live_channel():
				return false
			verified = true
		_:
			return false
	return true


func snapshot() -> Dictionary:
	return {"offsets":offsets.duplicate(),"fixed":fixed,"isolated":isolated,"questions":questions.duplicate(),"verified":verified}


func restore(saved: Variant, available: bool) -> bool:
	if not saved is Dictionary:
		return false
	var rows: Variant = saved.get("offsets",[0,0,0])
	var motif: Variant = saved.get("fixed",10)
	var history: Variant = saved.get("questions",[])
	var muted: Variant = saved.get("isolated",false)
	var identified: Variant = saved.get("verified",false)
	if not rows is Array or rows.size()!=3 or rows[0]!=0 or not history is Array or history.size()>2:
		return false
	if typeof(motif) not in [TYPE_FLOAT,TYPE_INT] or motif!=int(motif) or int(motif) not in PATTERNS or not muted is bool or not identified is bool:
		return false
	var draft := RelayTest.new()
	draft.fixed = int(motif)
	for i in [1,2]:
		if typeof(rows[i]) not in [TYPE_FLOAT,TYPE_INT] or rows[i]!=int(rows[i]) or absi(int(rows[i]))>25:
			return false
		draft.offsets[i] = int(rows[i])
	if not available and (draft.offsets!=[0,0,0] or muted or motif!=10):
		return false
	if muted and not draft.apply({"command":"isolate"}):
		return false
	for q in history:
		if typeof(q) not in [TYPE_FLOAT,TYPE_INT] or q!=int(q) or int(q) not in draft.options() or draft.questions.has(int(q)) or not muted:
			return false
		draft.questions.append(int(q))
	if identified and draft.questions.size()!=2:
		return false
	offsets = draft.offsets
	isolated = muted
	fixed = draft.fixed
	questions = draft.questions
	verified = identified
	return true
