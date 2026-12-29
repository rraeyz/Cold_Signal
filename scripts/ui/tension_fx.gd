class_name TensionFX
extends CanvasLayer

## Full-screen post-process driver for `shaders/film_post.gdshader`
## (film grain, vignette, tension chromatic aberration, surge flicker, camera viewfinder,
## camera flash pop, and brief signal drop).

var _post_rect: ColorRect = null
var _shader_mat: ShaderMaterial = null
var _blackout_rect: ColorRect = null

var _tension_factor: float = 0.0
var _surge_factor: float = 0.0
var _cold_target: float = 0.0
var _cold_val: float = 0.0
var _viewfinder_target: float = 0.0
var _viewfinder_val: float = 0.0
var _flash_alpha: float = 0.0
var _blackout_timer: float = 0.0


func _ready() -> void:
	layer = 5
	_post_rect = ColorRect.new()
	_post_rect.name = "FilmPostRect"
	_post_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_post_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE

	var sh := load("res://shaders/film_post.gdshader") as Shader
	_shader_mat = ShaderMaterial.new()
	_shader_mat.shader = sh
	_post_rect.material = _shader_mat
	add_child(_post_rect)

	_blackout_rect = ColorRect.new()
	_blackout_rect.name = "BlackoutOverlay"
	_blackout_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	_blackout_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_blackout_rect.color = Color(0.0, 0.0, 0.0, 0.0)
	add_child(_blackout_rect)


func set_camera_viewfinder(enabled: bool) -> void:
	_viewfinder_target = 1.0 if enabled else 0.0


func set_cold_factor(val: float) -> void:
	_cold_target = clampf(val, 0.0, 1.0)


func trigger_flash() -> void:
	_flash_alpha = 0.92


func trigger_blackout() -> void:
	_blackout_timer = 1.2


func _process(delta: float) -> void:
	var gs := get_node_or_null("/root/GameSession")
	var target_tension := 0.0
	var target_surge := 0.0
	if gs != null and gs.case_state != null:
		target_tension = clampf(float(gs.case_state.tension) / 100.0, 0.0, 1.0)
		target_surge = 1.0 if bool(gs.case_state.surge_active) else 0.0
		if gs.case_state.tension_phase==TensionDirector.PHASE_PEAK_FADE:
			target_surge = clampf(gs.case_state.peak_fade_timer/4.,0.,1.)
		if gs.settings.get("steady_lights",false):
			target_surge = 0.

	_tension_factor = lerpf(_tension_factor, target_tension, clampf(delta * 3.0, 0.0, 1.0))
	_surge_factor = lerpf(_surge_factor, target_surge, clampf(delta * 6.0, 0.0, 1.0))
	_cold_val = lerpf(_cold_val, _cold_target, clampf(delta * 2.5, 0.0, 1.0))
	_viewfinder_val = lerpf(_viewfinder_val, _viewfinder_target, clampf(delta * 10.0, 0.0, 1.0))
	_flash_alpha = maxf(0.0, _flash_alpha - delta * 4.2)

	if _shader_mat != null:
		_shader_mat.set_shader_parameter("tension_factor", _tension_factor)
		_shader_mat.set_shader_parameter("surge_factor", _surge_factor)
		_shader_mat.set_shader_parameter("cold_factor", _cold_val)
		_shader_mat.set_shader_parameter("camera_viewfinder", _viewfinder_val)
		_shader_mat.set_shader_parameter("flash_alpha", _flash_alpha)

	if _blackout_timer > 0.0:
		_blackout_timer = maxf(0.0, _blackout_timer - delta)
		var alpha := .55 * smoothstep(0.,1.2,_blackout_timer)
		_blackout_rect.color = Color(0.0, 0.0, 0.0, alpha)
	else:
		_blackout_rect.color = Color(0.0, 0.0, 0.0, 0.0)
