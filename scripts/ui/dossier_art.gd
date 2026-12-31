extends RefCounted
## Stable file IDs are independent of localized names and question order.
const PEOPLE := ["selin_aksoy","kemal_demir","orhan_alkan","hakan_demir",
	"suspect_cemil_kaya","suspect_nermin_arslan","complex_orhan_kaya","mert"]
const OUTCOMES := ["confirmed","unresolved","team_sent","seal_file","go_public"]


static func texture(id: String) -> Texture2D:
	if id == "director_nermin":
		id = "suspect_nermin_arslan"
	if id not in PEOPLE and id not in OUTCOMES and id not in ObjectiveRules.CASES:
		return null
	var path := "res://assets/dossiers/%s.webp" % id
	return load(path) as Texture2D if ResourceLoader.exists(path) else null


static func print_for(id: String, size: Vector2) -> TextureRect:
	var pic := TextureRect.new()
	pic.name = "Print_" + id
	pic.texture = texture(id)
	pic.custom_minimum_size = size
	pic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	pic.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pic.visible = pic.texture != null
	return pic
