extends RefCounted
## One deterministic distribution drives both the halite grains and their UV response.
const SIZE := Vector2(1.06,.54)
const DRAG := Vector2(.072,.177)
const COUNT := 1310


static func grains() -> PackedVector2Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 40314
	var points := PackedVector2Array()
	for i in COUNT:
		var side := -1. if i%2 else 1.
		if i < 970:
			var x := side*rng.randf_range(.085,.498)
			var z := sin(x*31.)*.009+rng.randfn(0,.017 if i%7 else .043)
			points.append(Vector2(x,z))
		else:
			# Grains caught at the two edges of a dragged heel, displaced towards +Z.
			var t := pow(rng.randf(),1.5)
			var x := side*(.077-.046*t) + DRAG.x*t + rng.randfn(0,.012 if i%4 else .039)
			points.append(Vector2(x,t*.215+rng.randfn(0,.019)))
	return points


static func scatter(parent: Node3D) -> void:
	var batch := MultiMesh.new()
	batch.transform_format = MultiMesh.TRANSFORM_3D
	batch.use_colors = true
	var crystal := BoxMesh.new()
	var mineral := StandardMaterial3D.new()
	mineral.vertex_color_use_as_albedo = true
	mineral.roughness = .43
	crystal.material = mineral
	batch.mesh = crystal
	batch.instance_count = COUNT
	var rng := RandomNumberGenerator.new()
	rng.seed = 19781114
	var points := grains()
	for i in COUNT:
		var p := points[i]
		var r := rng.randf_range(.002,.007)
		var basis := Basis.from_euler(Vector3(rng.randf(),rng.randf()*TAU,rng.randf()))
		basis = basis.scaled(Vector3(r,r*.72,r*.88))
		var y := (absf(basis.x.y)+absf(basis.y.y)+absf(basis.z.y))*.5
		batch.set_instance_transform(i,Transform3D(basis,Vector3(p.x,y,p.y)))
		batch.set_instance_color(i,Color(.89,.83,.71)*rng.randf_range(.63,1.))
	var line := MultiMeshInstance3D.new()
	line.name = "Halite"
	line.multimesh = batch
	line.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	line.visibility_range_end = 8.
	parent.add_child(line)


static func mask() -> ImageTexture:
	var img := Image.create(530,270,false,Image.FORMAT_RGBA8)
	img.fill(Color(1,1,1,0))
	for p in grains():
		var pixel := Vector2i((p+SIZE*.5)*500.)
		for y in range(-2,3):
			for x in range(-2,3):
				var pt := pixel+Vector2i(x,y)
				if Rect2i(0,0,530,270).has_point(pt):
					var alpha := clampf(1.-.17*(x*x+y*y),0.,1.)
					if img.get_pixelv(pt).a < alpha:
						img.set_pixelv(pt,Color(1,1,1,alpha))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)
