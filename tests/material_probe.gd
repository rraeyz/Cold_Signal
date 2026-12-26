extends SceneTree

func _initialize() -> void:
	var stone := PBRMaterialLoader.get_pbr_material("cracked_concrete_wall", Vector2.ONE, Color.DIM_GRAY, 0.8)
	var chalk := PBRMaterialLoader.get_pbr_material("cracked_concrete_wall", Vector2.ONE, Color.WHITE, 0.95)
	if stone == chalk:
		push_error("Surface cache ignores fallback and roughness")
		quit(1)
		return
	var warm := PBRMaterialLoader.get_pbr_material("cracked_concrete_wall", Vector2.ONE, Color.WHITE, 0.95, true, Color.BISQUE, 0.6, true)
	var cool := PBRMaterialLoader.get_pbr_material("cracked_concrete_wall", Vector2.ONE, Color.WHITE, 0.95, true, Color.ALICE_BLUE)
	var repeat := PBRMaterialLoader.get_pbr_material("cracked_concrete_wall", Vector2.ONE, Color.WHITE, 0.95, true, Color.BISQUE, 0.6, true)
	var ok := warm != cool and warm == repeat and warm.uv1_world_triplanar and not cool.uv1_world_triplanar
	var pale := PBRMaterialLoader.get_pbr_material("cracked_concrete_wall", Vector2.ONE, Color.WHITE, 0.95, true, Color.ALICE_BLUE, 0.6, true)
	ok = ok and pale != warm
	if warm.albedo_texture != null:
		ok = ok and warm.albedo_color == Color.BISQUE and cool.albedo_color == Color.ALICE_BLUE
		ok = ok and warm.albedo_texture == cool.albedo_texture and is_equal_approx(warm.normal_scale, 0.6)
	var test := Image.create(2, 1, false, Image.FORMAT_RGB8)
	test.set_pixel(0, 0, Color.WHITE)
	test.set_pixel(1, 0, Color(0.87, 0.87, 0.87))
	var packed := PBRMaterialLoader.pack_decal(test, null)
	ok = ok and packed.get_pixel(0, 0).a == 0 and packed.get_pixel(1, 0).a > 0
	if not ok:
		push_error("PBR parameter isolation or leak mask failed")
	print("Surface probe: ", "PASS" if ok else "FAIL")
	quit(int(not ok))
