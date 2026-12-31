class_name FieldStations
extends "res://scripts/world/field_fittings.gd"
## Local X is the wall tangent. Positive Z faces the player.
const SIGNS := {
	"ward":[["k2.office",0,-2.145,0],["k2.observation",1.395,0,-90],["k2.hydrotherapy",-1.395,-.8,90],["k2.archive",4,-2.145,0]],
	"training":[["tut.darkroom_sim",0,-2.405,0],["tut.training_bay",0,-2.595,180]],
	"relay":[["k3.relay_control",1.54,0,-90],["k3.antenna_stairwell",-1.54,0,90],["k3.archive_vault",0,-1.79,0],["k3.transmitter_deck",3.8,-1.79,0]],
	"complex":[["cx.hub_command",-12,4.88,180],["cx.hub_corridor",3,4.88,180],["cx.hub_corridor",12,4.88,180],
		["cx.hub_armory",-7.12,9,-90],["cx.hub_command",-6.88,9,90],["cx.hub_corridor",.88,9,-90],
		["cx.apt_living",-9.12,2.5,-90],["cx.apt_bedroom",-5,.12,0],["cx.apt_study",-8.88,-3.5,90],["cx.apt_bath",-8,-6.88,0],
		["cx.ward_records",2,1.12,0],["cx.ward_hydro",3.88,-2.5,-90],["cx.ward_isolation",3.1,-5.88,0],
		["cx.gen_turbines",12,.12,0],["cx.relay_vault",12,-4.88,0],["cx.relay_roof_access",12,-8.88,0]]
}
var _blades: Array[Node3D] = []
var _spools: Array[Node3D] = []
var _speed := 0.
var _feed := 0.
var _plates := {}
var _screens := {}
var _session: Node
var _lang: Node


static func install(parent: Node3D, site: String) -> void:
	var station := FieldStations.new()
	station.name = "FieldStations"
	parent.add_child(station)
	station.build(site)


func build(site: String) -> void:
	_session = get_node("/root/GameSession")
	_lang = get_node("/root/I18n")
	var interiors := preload("res://scripts/world/period_interiors.gd").new()
	interiors.name = "PeriodInteriors"
	add_child(interiors)
	interiors.fit(get_parent(),site)
	for data in SIGNS[site]:
		if data[0]=="tut.darkroom_sim":
			continue
		var sign := _mount(Vector3(data[1],0,data[2]),data[3])
		var surround := preload("res://assets/original/ward_surround.glb").instantiate() as Node3D
		sign.add_child(surround)
		if site=="ward" or site=="training":
			surround.scale.x = 1./1.1
		var letters := _label(sign,"",.091)
		letters.position = Vector3(0,2.554,.103)
		_plates[letters] = "room." + data[0]
	_refresh()
	_lang.locale_changed.connect(_refresh)
	match site:
		"ward":
			_screen(Vector3(4.4,1.69,-6.14),0,1.68,"clue_k2_fire_report","case_02_karasu","news","B4   /   14 XI 1978")
			_screen(Vector3(1.39,1.54,1.12),-90,.89,"clue_k2_evac_order","case_02_karasu","before","04   /   B")
			_prop("vintage_suitcase",Vector3(5.54,0,.28),Vector3(.72,.23,.36),-84)
			_prop("medical_box",Vector3(4.96,0,-5.84),Vector3(.42,.18,.3),4)
			_prop("cardboard_box_01",Vector3(4.44,0,-5.91),Vector3(.42,.32,.38),-6)
			_lamp(Vector3(4.4,2.17,-5.54),"ffba70",2.2)
			_lamp(Vector3(.97,1.64,1.21),"94dace",1.65)
		"training":
			_screen(Vector3(-1.8,1.49,-2.4),0,1.74,"clue_tut_uv","case_00_tutorial","uv","01   /   365 nm")
			_prop("WoodenTable_01",Vector3(2.71,0,-5.56),Vector3(1.38,.8,.66),-90)
			_prop("filmstrip_projector_8mm",Vector3(2.71,.80,-5.9),Vector3(.35,.38,.34),-87,false)
			_prop("metal_toolbox",Vector3(2.71,.8,-5.22),Vector3(.44,.22,.27),-81,false)
			_prop("industrial_storage_cart",Vector3(-2.85,0,-3.67),Vector3(1,.89,.61),90)
			_lamp(Vector3(2.63,1.48,-5.54),"ff6943",2.4)
		"relay":
			_screen(Vector3(3.84,1.74,2.69),180,2.04,"clue_k3_relay_tape","case_03_relay","house","B–17   /   09")
			_lamp(Vector3(3.78,2.11,2.21),"84cedc",2.25)
			_prop("metal_toolbox",Vector3(2.35,0,2.18),Vector3(.6,.31,.29),148)
			_prop("modular_pipes",Vector3(2.09,2.05,-3.74),Vector3(2.88,.47,.16),90,false)
		"complex":
			_complex()
	var desks := preload("res://scripts/world/desk_search.gd").new()
	desks.name = "DeskSearch"
	add_child(desks)
	desks.fit(get_parent().get_parent(),site)
	var rooms := preload("res://scripts/world/occupied_rooms.gd").new()
	rooms.name = "OccupiedRooms"
	add_child(rooms)
	rooms.fit(site)
	_stock(get_parent(),site)
	var details := preload("res://scripts/world/night_details.gd").new()
	add_child(details)
	details.build(site,get_parent())
	_drive(get_parent())
	_session.clue_discovered.connect(_on_clue)


func _complex() -> void:
	_screen(Vector3(-10.58,1.74,12.88),180,2.56,"clue_cx_hub_brief","case_complex_karasu","house","A   /   4B")
	_screen(Vector3(6.72,1.62,5.12),0,2.85,"clue_cx_ward_chart","case_02_karasu","news","B   /   04")
	_screen(Vector3(12,1.76,12.88),180,2.55,"clue_cx_roof_antenna","case_03_relay","antenna","C   /   09")
	_screen(Vector3(8.88,1.86,-10.62),-90,2.15,"clue_cx_hydro_scorch","case_02_karasu","scorch","04   /   1978")
	for x in [1.53,6.58]:
		var bed := preload("res://assets/original/karasu_cot.glb").instantiate() as Node3D
		bed.position = Vector3(x,0,-10.44)
		bed.rotation.y = PI*.5
		add_child(bed)
		var body := StaticBody3D.new()
		var hit := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = Vector3(2.1,.84,1.)
		hit.shape = box
		hit.position.y = .43
		body.add_child(hit)
		bed.add_child(body)
		_lamp(Vector3(x,2.41,-10.61),"8ad7cc",3.55)
	_prop("industrial_storage_cart",Vector3(1.12,0,-7.56),Vector3(1.15,.98,.65),14)
	_prop("wheelchair_01",Vector3(7.52,0,-8.3),Vector3(.72,1.04,1.),-41)
	_records_shelf(.04,true)
	_prop("industrial_storage_cart",Vector3(8.29,0,-4.48),Vector3(1.06,.9,.58),-90)
	for x in [5.1,7.45,9.81]:
		_prop("metal_stool_01",Vector3(x,0,5.69),Vector3(.47,.63,.47),16*x)
	_prop("industrial_storage_cart",Vector3(-5.74,0,6.17),Vector3(1.21,.95,.61),14)
	_prop("metal_tool_chest",Vector3(-4.28,0,6.12),Vector3(.8,.7,.5),0)
	_prop("dining_chair_02",Vector3(-14.28,0,3.53),Vector3(.5,.93,.5),102)
	_prop("GothicCabinet_01",Vector3(-1.62,0,-5.14),Vector3(1.4,1.96,.63),-90)
	_prop("industrial_storage_cart",Vector3(-2.06,0,-11.66),Vector3(1.34,.96,.69),-7)
	_prop("Shelf_01",Vector3(-10.49,0,-12.67),Vector3(1.24,1.98,.38),0)
	_prop("metal_trash_can",Vector3(-14.2,0,-8.35),Vector3(.4,.62,.4),12)
	_prop("metal_tool_chest",Vector3(14.23,0,3.79),Vector3(1.1,.84,.52),-90)
	for z in [3.4,-2.5,-7.2,-11.33]:
		_prop("modular_pipes",Vector3(14.78,1.69,z),Vector3(2.14,.69,.15),-90,false)
	for p in [Vector3(-3.6,2.1,11.12),Vector3(6.52,2.35,5.99),Vector3(12.32,2.28,11.87),
			Vector3(-12.5,2.18,-3.8),Vector3(-7.93,2.04,-12.15),Vector3(12.53,2.23,-11.73)]:
		_lamp(p,"ffc283" if p.z > 0 else "99bfe7",4.6)


func _records_shelf(x: float, reverse: bool) -> void:
	_prop("wooden_bookshelf_worn",Vector3(x,0,-5.58),Vector3(1.2,1.97,.44),0)
	# Normalized top faces measured on the six shelves of the Poly Haven mesh.
	var heights := [.052,.19,.325,.466,.619,.806]
	var items := ["cardboard_box_01","office_notepads","book_encyclopedia_set_01","medical_box","book_encyclopedia_set_01","cardboard_box_01"]
	for i in heights.size():
		var side := .21 if (i%2==0)==reverse else -.21
		var height := .06 if i==1 else (.22 if i<4 else .28)
		_prop(items[i],Vector3(x+side,heights[i]*1.97,-5.56),Vector3(.52,height,.27),side*12,false)
		if i==2 or (i==4 and reverse):
			_prop("binder_notebook",Vector3(x-side,heights[i]*1.97,-5.54),Vector3(.22,.046,.26),-7,false)


func _refresh(_locale := "") -> void:
	for label in _plates:
		label.text = _lang.t(_plates[label]).to_upper()
		label.pixel_size = minf(.102,1.91/maxi(1,label.text.length()))/48.


func _screen(pos: Vector3, yaw: float, w: float, clue: String, place: String, film: String, code: String) -> void:
	var frame := _mount(pos,yaw)
	var size := Vector2(w,w*9./16.)
	_panel(frame,size+Vector2(.14,.22),Color("18201e"),0.)
	var rim := _panel(frame,size+Vector2(.026,.026),Color("c8ac7b"),.002)
	rim.position.y = .032
	var photo := _panel(frame,size,Color.WHITE,.005)
	photo.position.y = .032
	var mat := photo.material_override as StandardMaterial3D
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mat.albedo_color = Color("93aca8")
	mat.albedo_texture = ART.texture(place)
	var label := _label(frame,code,.046)
	label.position.y = -size.y*.5-.051
	_screens[clue] = [mat,film,label]
	if _session.case_state != null and _session.case_state.is_clue_discovered(clue):
		_on_clue(clue,false,"",false)


func _on_clue(id: String, fresh: bool, _badge: String, _added: bool) -> void:
	if not _screens.has(id):
		return
	var data: Array = _screens[id]
	var mat: StandardMaterial3D = data[0]
	var label: Label3D = data[2]
	if label.text.begins_with("✓"):
		return
	label.text = "✓   " + label.text
	label.modulate = Color("8efad4")
	mat.albedo_texture = load("res://assets/films/%s.webp" % data[1])
	if fresh and not _session.settings.get("steady_lights",false):
		mat.albedo_color = Color.BLACK
		create_tween().tween_property(mat,"albedo_color",Color.WHITE,1.1)
	else:
		mat.albedo_color = Color.WHITE


# Fractions are measured from the top faces of the four steel shelf boards.
# Mount on the calibrated slot, so props inherit scale, orientation and pivot.
func _stock(parent: Node, site: String) -> void:
	var serial := 0
	for child in parent.find_children("*","AssetSlot",true,false):
		var rack := child as AssetSlot
		if not rack.loaded_real_asset:
			continue
		if rack.asset_id=="Shelf_01":
			_stock_wood(rack,site)
			continue
		if not rack.asset_id.begins_with("steel_frame_shelves_"):
			continue
		var bounds := AssetSlot.model_bounds(rack._content_root)
		var set_a := ["cardboard_box_01","book_encyclopedia_set_01","medical_box","binder_notebook"]
		var set_b := ["metal_toolbox","office_notepads","cardboard_box_01","book_encyclopedia_set_01"]
		var items := set_a if (serial % 2 == 0) == (site == "ward") else set_b
		serial += 1
		var levels := [.053,.29,.527,.763]
		for i in levels.size():
			var prop := AssetSlot.new()
			prop.asset_id = items[i]
			var ratio := .16 if items[i] in ["office_notepads","binder_notebook"] else .64
			var h := minf(.32,bounds.size.y*.21*ratio)
			var w := minf(.51,bounds.size.x*.49)
			prop.expected_size_m = Vector3(w,h,minf(.29,bounds.size.z*.84))
			prop.fit_scale_to_expected = true
			prop.fit_footprint = true
			prop.generate_collision = false
			prop.position = bounds.get_center()
			prop.position.x += bounds.size.x * (.202 if (i+serial)%2 else -.202)
			prop.position.y = bounds.position.y + bounds.size.y*levels[i]
			rack.add_child(prop)
			if (i+2*serial)%5==0:
				continue
			var tray := preload("res://assets/original/ledger_tray.glb").instantiate() as Node3D
			tray.scale = Vector3(minf(1.,bounds.size.x*.38/.48),minf(1.,bounds.size.y*.19/.31),minf(1.,bounds.size.z*.78/.33))
			tray.position = prop.position
			tray.position.x = bounds.get_center().x + bounds.size.x * (-.253 if (i+serial)%2 else .253)
			rack.add_child(tray)


# Six shelf faces measured from Shelf_01. The backboard is at local Z=0.
func _stock_wood(rack: AssetSlot, site: String) -> void:
	var bounds := AssetSlot.model_bounds(rack._content_root)
	var linen := site=="ward" or rack.global_position.z < -7.
	var levels := [.1824,.3177,.453,.5883,.7236,.8589]
	for i in levels.size():
		if i==2 and (site=="ward" or is_equal_approx(rack.global_position.z,-4.)):
			continue # Existing first-aid case.
		var stack := preload("res://assets/original/folded_linen.glb") if linen else preload("res://assets/original/ledger_tray.glb")
		var model := stack.instantiate() as Node3D
		model.scale = Vector3(bounds.size.x*.89,bounds.size.y*.36,bounds.size.z*2.4)
		model.position = bounds.get_center()
		model.position.x += bounds.size.x*(.19 if i%2 else -.18)
		model.position.y = bounds.position.y+levels[i]*bounds.size.y
		rack.add_child(model)
		if i%2==0:
			continue
		var kit := AssetSlot.new()
		kit.asset_id = "medical_box" if linen else "cardboard_box_01"
		kit.expected_size_m = bounds.size*Vector3(.31,.083,.79)
		kit.fit_scale_to_expected = true
		kit.fit_footprint = true
		kit.generate_collision = false
		kit.position = model.position - Vector3.RIGHT*bounds.size.x*.394
		rack.add_child(kit)


func _drive(parent: Node) -> void:
	for part in parent.find_children("*","MeshInstance3D",true,false):
		if part.name == &"ceiling_fan_blades":
			_blades.append(part)
		elif str(part.name).begins_with("filmstrip_projector_8mm_spool_") and not str(part.name).ends_with("arm"):
			_spools.append(part)
	set_process(not _blades.is_empty() or not _spools.is_empty())


func _process(delta: float) -> void:
	var state: CaseState = _session.case_state
	if state == null or _session.settings.get("steady_lights",false):
		return
	var powered := state.power_on
	_speed = move_toward(_speed,1. if powered else 0.,delta*(.46 if powered else .23))
	for fan in _blades:
		fan.rotate_y(_speed*delta*2.3)
	var rolling := powered and (state.is_clue_discovered("clue_k2_ward_broadcast") or state.is_clue_discovered("clue_k3_projector_reel") or state.is_clue_discovered("clue_cx_relay_log") or state.is_clue_discovered("clue_tut_brief"))
	_feed = move_toward(_feed,1. if rolling else 0.,delta*1.25)
	for spool in _spools:
		spool.rotate_x(_feed*delta*(3.5 if str(spool.name).ends_with("feed") else 2.4))
