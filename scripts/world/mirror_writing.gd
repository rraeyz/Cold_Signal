extends RefCounted
## Pen paths in an 8 by 12 cell. Each string is one continuous stroke.
const PATHS := {
	"0":["5,0 3,1 1,4 0,9 1,12 4,12 7,9 8,4 7,1 5,0 4,2"],
	"3":["0,2 3,0 7,0 8,2 6,4 3,6 6,5 8,7 7,10 4,12 1,12 0,11"],
	":":["4,3 4,3.7","4,9 4,10"],
	"1":["0,4 6,0 5,5 4,12"],
	"4":["5,0 0,8 9,7","7,3 6,13"],
	".":["3,11 3,12"],
	"7":["0,1 8,0 3,8 2,12","2,6 7,5"],
	"O":["4,1 2,2 0,6 0,10 2,12 5,12 8,8 8,3 6,0 3,0 1,2"],
	"B":["1,0 0,12","0,1 5,0 7,1 7,3 4,5 1,6 6,5 8,7 7,10 4,12 0,12"],
	"U":["1,0 0,9 1,12 4,12 7,9 8,0"],
	"R":["1,0 0,12","0,1 4,0 7,1 7,4 3,6 1,6 8,13"],
	"A":["0,12 5,0 8,12","1,8 8,7"],
	"D":["1,0 0,12","0,0 4,0 7,2 8,6 6,10 3,12 0,12"],
	"I":["4,0 3,12"],
	"T":["0,1 8,0","4,0 3,12"],
	"S":["8,1 5,0 2,1 1,4 3,5 7,7 8,9 6,12 2,12 0,10"],
	"H":["1,0 0,12","8,0 7,12","0,7 8,5"],
	"Ö":["4,1 2,2 0,6 0,10 2,12 5,12 8,8 8,3 6,0 3,0 1,2","2,-3 2,-2","7,-3 7,-2"],
	"Ü":["1,0 0,9 1,12 4,12 7,9 8,0","2,-3 2,-2","7,-3 7,-2"],
	"G":["8,2 6,0 3,1 0,6 0,10 3,12 7,10 8,6 4,6"],
	"N":["0,12 1,0 7,12 8,0"],
	"K":["1,0 0,12","8,0 1,7 8,12"],
	"L":["1,0 0,12 8,11"],
	"P":["1,0 0,12","0,1 4,0 7,1 7,5 1,7"],
	"Y":["0,0 4,6 8,0","4,6 3,12"],
	"E":["8,0 1,0 0,12 8,11","1,6 6,5"]
}


static func mask(locale: String, relay := false) -> ImageTexture:
	var img := Image.create(576,256,false,Image.FORMAT_RGBA8)
	img.fill(Color(1,1,1,0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 3141047
	if relay:
		_line(img,"DÖNGÜYÜ KIR" if locale=="tr" else "BREAK LOOP",49,4.62,rng)
		_line(img,"104.7",150,5.2,rng)
	else:
		_line(img,"03:14  104.7",55,3.82,rng)
		_line(img,"O BURADA" if locale == "tr" else "IT IS HERE",156,4.45,rng)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _line(img: Image, words: String, y: float, size: float, rng: RandomNumberGenerator) -> void:
	var advance := [0.]
	for ch in words:
		advance.append(advance.back() + (6. if ch in [".",":"," ","I"] else 11.2))
	for i in words.length():
		var x: float = 288.+(advance[i]-advance.back()*.5)*size
		var base := Vector2(x,y+sin(x*.024)*4.+rng.randf_range(-3,3))
		var lean := rng.randf_range(.04,.21)
		for path: String in PATHS.get(words[i],[]):
			var prev := Vector2.ZERO
			for pair in path.split(" "):
				var point := pair.split_floats(",")
				var tip := base+size*Vector2(point[0]-point[1]*lean,point[1])+Vector2(rng.randf(),rng.randf())*2.
				if prev != Vector2.ZERO:
					_drag(img,prev,tip,rng)
				prev = tip


static func _drag(img: Image, a: Vector2, b: Vector2, rng: RandomNumberGenerator) -> void:
	var steps := ceili(a.distance_to(b))
	var bend := a.direction_to(b).orthogonal()*rng.randf_range(-1.6,1.6)
	var width := rng.randf_range(2.45,3.55)
	for i in steps+1:
		var t := float(i)/maxi(steps,1)
		var p := a.lerp(b,t)+bend*sin(t*PI)
		for dy in range(-4,5):
			for dx in range(-4,5):
				var q := Vector2i(p)+Vector2i(dx,dy)
				var alpha := clampf(width+1.-p.distance_to(q),0.,1.)*rng.randf_range(.52,1.)
				if alpha > img.get_pixelv(q).a:
					img.set_pixelv(q,Color(1.,1.,1.,alpha))
