extends SubViewportContainer
## Live 3D background for the main menu: a dark lab corridor built with the
## game's own level builder. The camera drifts slowly towards a cross corridor;
## every 20-30 s a creature walks across the far end and the lights cut out.

const Builder = preload("res://scripts/game/level_builder.gd")
const Monster = preload("res://scripts/game/monster.gd")

const CELL := 4.0
const WALL_H := 3.5
# A long corridor (camera end at the bottom) meeting a cross corridor at the top.
const MAP := [
	"#########",
	"#.......#",
	"####.####",
	"####L####",
	"####.####",
	"####.####",
	"####L####",
	"####.####",
	"####.####",
	"#########",
]
const CAM_START_Z := 8.4      # in cells
const CAM_END_Z := 4.6
const DRIFT_TIME := 38.0      # seconds for one slow push down the corridor
const YAW := 0.34             # radians to the left

var _viewport: SubViewport
var _world: Node3D
var _cam: Camera3D
var _lights: Array = []
var _creature       # monster.gd, animated by hand (no AI)
var _far_light: OmniLight3D

var _t := 0.0
var _drift := 0.0
var _next_cross := 6.0
var _crossing := false
var _cross_dir := 1.0
var _blackout := 0.0
var _stare := 0.0          # >0 while the creature stops and faces the camera
var _stared := false


func _ready() -> void:
	stretch = true
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE

	_viewport = SubViewport.new()
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	_viewport.audio_listener_enable_3d = true
	add_child(_viewport)

	_world = Node3D.new()
	_viewport.add_child(_world)
	_build_environment()
	Builder.build(_world, MAP, 1, CELL, WALL_H)
	for n in _world.get_node("Level").get_children():
		if n is OmniLight3D and n.get_script() != null:
			_lights.append(n)

	# Red emergency light at the far junction for contrast.
	_far_light = OmniLight3D.new()
	_far_light.light_color = Color(1.0, 0.15, 0.1)
	_far_light.light_energy = 1.6
	_far_light.omni_range = 9.0
	_far_light.position = _cell(4.0, 1.0) + Vector3(0, 3.0, -1.2)
	_world.add_child(_far_light)

	_build_dust()

	_cam = Camera3D.new()
	_cam.fov = 62.0
	_cam.cull_mask = 0xFFFFF & ~4    # hide the camera-view markers
	_world.add_child(_cam)
	_cam.current = true

	_creature = Monster.new()
	_creature.setup(null, null, 1, "forest_monster")
	_creature.position = _cell(1.5, 1.0)
	_world.add_child(_creature)
	_creature.set_physics_process(false)   # driven by this script, not the AI
	_creature.visible = false

	_place_camera()


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.01, 0.008)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.45, 0.38)
	env.ambient_light_energy = 0.18
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.02, 0.05, 0.035)
	env.fog_density = 0.045
	env.glow_enabled = true
	env.glow_intensity = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	_world.add_child(we)


func _build_dust() -> void:
	var dust := CPUParticles3D.new()
	dust.amount = 110
	dust.lifetime = 9.0
	dust.preprocess = 9.0
	dust.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	dust.emission_box_extents = Vector3(1.8, 1.6, 14.0)
	dust.position = _cell(4.0, 5.0) + Vector3(0, 1.7, 0)
	dust.direction = Vector3(0.3, -0.2, 0.1)
	dust.spread = 180.0
	dust.gravity = Vector3(0, -0.02, 0)
	dust.initial_velocity_min = 0.02
	dust.initial_velocity_max = 0.12
	dust.scale_amount_min = 0.5
	dust.scale_amount_max = 1.2
	var mesh := QuadMesh.new()
	mesh.size = Vector2(0.014, 0.014)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(0.8, 1.0, 0.9, 0.35)
	mesh.material = m
	dust.mesh = mesh
	_world.add_child(dust)


func _cell(x: float, z: float) -> Vector3:
	return Vector3(x * CELL + CELL / 2.0, 0.0, z * CELL + CELL / 2.0)


func _place_camera() -> void:
	var k := clampf(_drift / DRIFT_TIME, 0.0, 1.0)
	var z := lerpf(CAM_START_Z, CAM_END_Z, k)
	# Camera hugs the left wall and looks slightly left, which puts the far end of
	# the corridor on the RIGHT half of the screen, clear of the menu buttons.
	var pos := _cell(4.0, z) + Vector3(-1.3, 1.65, 0)
	# Slow, slightly uneasy hand-held sway.
	pos.x += sin(_t * 0.31) * 0.12
	pos.y += sin(_t * 0.53) * 0.04
	_cam.position = pos
	_cam.rotation = Vector3(-0.02 + sin(_t * 0.23) * 0.012, YAW + sin(_t * 0.17) * 0.03, sin(_t * 0.29) * 0.01)


func _process(delta: float) -> void:
	_t += delta
	_drift += delta
	if _drift > DRIFT_TIME + 2.0:
		# End of the push: brief blackout hides the camera jumping back.
		_drift = 0.0
		_blackout = 0.7
	_place_camera()

	if _blackout > 0.0:
		_blackout -= delta
		_set_lights_dark(true)
	elif not _crossing:
		_set_lights_dark(false)

	_next_cross -= delta
	if not _crossing and _next_cross <= 0.0:
		_start_crossing()
	if _crossing:
		_update_crossing(delta)


func _start_crossing() -> void:
	_crossing = true
	_cross_dir = 1.0 if randf() < 0.5 else -1.0
	var start_x := 1.5 if _cross_dir > 0.0 else 6.5
	_creature.position = _cell(start_x, 1.0)
	_creature.rotation.y = -PI / 2.0 if _cross_dir > 0.0 else PI / 2.0
	_creature.visible = true
	_creature.velocity = Vector3(_cross_dir * 2.3, 0, 0)
	_stared = false
	_stare = 0.0


func _update_crossing(delta: float) -> void:
	var center_x := _cell(4.0, 1.0).x
	# Halfway across it stops, turns to stare down the corridor, then moves on.
	if not _stared and absf(_creature.position.x - center_x) < 0.15:
		_stared = true
		_stare = 2.2
	if _stare > 0.0:
		_stare -= delta
		_creature.velocity = Vector3.ZERO
		_creature.rotation.y = lerp_angle(_creature.rotation.y, PI, clampf(delta * 5.0, 0.0, 1.0))
		if _stare <= 0.0:
			_creature.rotation.y = -PI / 2.0 if _cross_dir > 0.0 else PI / 2.0
			_creature.velocity = Vector3(_cross_dir * 2.3, 0, 0)
	else:
		_creature.position.x += _cross_dir * 2.3 * delta
	_creature._t += delta
	_creature._animate(delta)
	# Lights die while it passes the opening.
	var near := absf(_creature.position.x - center_x) < 5.0
	_set_lights_dark(near)
	_far_light.light_energy = 3.2 if near else 1.6   # red backlight = silhouette
	var end_x := _cell(6.5 if _cross_dir > 0.0 else 1.5, 1.0).x
	if (_cross_dir > 0.0 and _creature.position.x >= end_x) or (_cross_dir < 0.0 and _creature.position.x <= end_x):
		_crossing = false
		_creature.visible = false
		_far_light.light_energy = 1.6
		_next_cross = randf_range(20.0, 30.0)


func _set_lights_dark(dark: bool) -> void:
	for l in _lights:
		if dark:
			l._dropout = maxf(l._dropout, 0.1)
