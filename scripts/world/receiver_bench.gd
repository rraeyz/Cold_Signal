extends StaticBody3D
## Reel angular speeds follow tape speed divided by the current wound radius.
const DURATION := 10.2
const TAPE_SPEED := .19
@onready var feed: Node3D = $Lab/Feed
@onready var takeup: Node3D = $Lab/Takeup
@onready var trace: ShaderMaterial = $Trace.get_active_material(0)
var remaining := 0.
var live := false


func _ready() -> void:
	set_process(false)


func tune(connected: bool, frequency: int) -> void:
	live = connected
	trace.set_shader_parameter("live",live)
	trace.set_shader_parameter("lock_amount",1.-smoothstep(1.,16.,float(absi(frequency-EvidenceRules.TARGET))))
	trace.set_shader_parameter("steady",get_node("/root/GameSession").settings.get("steady_lights",false))
	if not live:
		remaining = 0.
		set_process(false)


func play() -> void:
	if live:
		remaining = DURATION
		set_process(true)


func _process(delta: float) -> void:
	var step := minf(delta,remaining)
	remaining -= step
	# Conservation of tape cross-section per turn, for a 35 micron tape.
	var area := (DURATION-remaining)*TAPE_SPEED*.000035/PI
	feed.rotate_z(-step*TAPE_SPEED/sqrt(.129*.129-area))
	takeup.rotate_z(-step*TAPE_SPEED/sqrt(.087*.087+area))
	if remaining <= 0.:
		set_process(false)
