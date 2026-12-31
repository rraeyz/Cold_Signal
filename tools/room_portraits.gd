extends SceneTree
## godot --windowed --resolution 704x396 --rendering-method gl_compatibility --audio-driver Dummy --script tools/room_portraits.gd
## Each row holds camera X/Z and focus X/Z. First view per room in floor-plan
## order, then reverse angles. Use a disposable XDG_DATA_HOME.
const VIEWS := {
	"case_complex_karasu":[
		[-11.9, 5.7, -11, 11],
		[-6.4, 9, -2, 10],
		[1.7, 9.3, 7, 7],
		[-11.7, 4.45, -13, 1],
		[-8.35, 2.65, -4, 2],
		[-9.55, -3.34, -13, -3.84],
		[-8.6, -3.45, -4, -4],
		[-8, -7.6, -8, -12],
		[3, 4.38, 8, 2],
		[2, 0.64, 1.6, -5],
		[4.38, -2.44, 7, -3.45],
		[3.2, -6.53, 4, -11],
		[9.78, 2.36, 14, 2],
		[12, -0.4, 12.1, -3.7],
		[12, -5.36, 12, -8],
		[12, -9.44, 12, -12],
		[9.65, 13.47, 9.6, 18],
		[-8.3, -8, -13, -11],
		[-7.7, -8, -3, -11],
		[12.1, 8.5, 5, 11],
		[-4.95, -5.94, -4, 0],
		[7.55, -2.75, 7, 0.4],
		[12, 4.5, 13.6, 1],
	],
	"case_00_tutorial":[
		[0.2, -1.93, 1, 2.2],
		[0, -2.94, -0.5, -5.85],
		[1, 2.94, 1, 6.7],
	],
	"case_02_karasu":[
		[0.07, 1.9, 0, -2.2],
		[1.85, 0, 5, 0.32],
		[0, -2.75, 0.3, -5.4],
		[4.85, -2.75, 3.77, -5.6],
		[-1.78, -0.8, -3.9, -0.7],
		[4.65, 2.63, 4.58, 7],
	],
	"case_03_relay":[
		[-2.46, 0.02, -3.2, 4],
		[0, 1.48, 0, -2],
		[2, 0, 4.5, 1],
		[0.1, -2.39, -0.5, -5],
		[3.77, -2.36, 4, -5],
		[0, -7.05, 0.18, -12],
	],
	"case_01_4b":[
		[0, 4.55, 0, 2],
		[0, 1.91, 0, -2],
		[-1.65, -0.9, -3.3, -0.53],
		[0.1, -2.63, 0.14, -5],
		[4, -2.72, 4, -5],
		[1.7, -0.1, 5, 0.1],
	],
}


func _initialize() -> void:
	call_deferred("run")


func run() -> void:
	root.get_node("I18n").set_locale("tr")
	var session := root.get_node("GameSession")
	var folder := "user://portraits/"
	DirAccess.make_dir_recursive_absolute(folder)
	for id in VIEWS:
		if not OS.get_cmdline_user_args().is_empty() and id not in OS.get_cmdline_user_args():
			continue
		session.start_case_by_id(id)
		var w := (load(session.get_active_world_scene_path()) as PackedScene).instantiate()
		root.add_child(w)
		var c := Camera3D.new()
		w.add_child(c)
		c.make_current()
		var lamp := SpotLight3D.new()
		c.add_child(lamp)
		lamp.spot_range=7
		lamp.spot_angle=42
		lamp.light_energy=2.1
		lamp.light_color=Color("ffeaca")
		for i in VIEWS[id].size():
			var pose: Array = VIEWS[id][i]
			c.look_at_from_position(Vector3(pose[0],1.58,pose[1]),Vector3(pose[2],1.22,pose[3]))
			await process_frame
			await process_frame
			await RenderingServer.frame_post_draw
			var path := folder+"%s_%02d.png"%[id,i]
			if root.get_texture().get_image().save_png(path)!=OK:
				quit(1)
				return
			print(ProjectSettings.globalize_path(path))
		w.free()
		await process_frame
	quit()
