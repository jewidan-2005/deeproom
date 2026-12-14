extends Control
## 3D "security-camera footage" for the story cutscenes.
##
## One hidden studio world holds four sets, built from the game's own pieces
## (level builder, creature models, lamps):
##   CORRIDORS  - a ring of lab corridors (creatures running, gas, clipboard)
##   TANK LAB   - specimen tanks, one big tank that breaks open
##   CAMERA ROOM- John and Ryan's monitor wall with LIVE feeds of the corridors
##   MAIN GATE  - the emergency phone, the gate the rescue team breaks through
##
## story_player.gd calls play(shot_id, seconds, caption) for each line; every
## shot is timed to the voice clip's length, so re-recording a line never
## breaks the timing. People are never shown up close: like real CCTV they
## are dark silhouettes, which also suits the horror tone.

const Builder = preload("res://scripts/game/level_builder.gd")
const Monster = preload("res://scripts/game/monster.gd")
const FEED_SHADER = preload("res://shaders/cctv_feed.gdshader")
const SCREEN_SHADER = preload("res://shaders/monitor_screen.gdshader")
const UI = preload("res://scripts/ui/ui_theme.gd")

const CELL := 4.0
const WALL_H := 3.5

const CORRIDOR_MAP := [
	"###########",
	"#....L....#",
	"#.#######.#",
	"#L#######L#",
	"#.#######.#",
	"#....L....#",
	"###########",
]
const TANK_MAP := [
	"#######",
	"#.....#",
	"#..L..#",
	"#.....#",
	"#######",
]
const ROOM_MAP := [
	"#######",
	"#....##",
	"#.....#",
	"#....##",
	"#######",
]
const GATE_MAP := [
	"#######",
	"#..L..#",
	"#.....#",
	"#.....#",
	"###.###",
	"#######",
]

const O_CORR := Vector3(0, 0, 0)
const O_TANK := Vector3(200, 0, 0)
const O_ROOM := Vector3(400, 0, 0)
const O_GATE := Vector3(600, 0, 0)

## On-screen camera ID and clock for every shot.
const SHOTS := {
	"corridor_push": {"cam": "CAM 03-A  ·  FLOOR 3 CORRIDOR", "time": "03:12:04"},
	"tanks": {"cam": "CAM 02-B  ·  SPECIMEN LAB", "time": "03:12:31"},
	"tank_break": {"cam": "CAM 02-C  ·  CONTAINMENT TANK 7", "time": "03:14:52"},
	"spread": {"cam": "CAM 01-A  ·  FLOOR 1", "time": "03:15:40"},
	"nobody": {"cam": "CAM 03-F  ·  FLOOR 3 OFFICES", "time": "03:21:17"},
	"room_wide": {"cam": "CAM 00  ·  SECURITY CAMERA ROOM", "time": "03:24:02"},
	"room_monitors": {"cam": "CAM 00  ·  SECURITY CAMERA ROOM", "time": "03:24:15"},
	"room_side": {"cam": "CAM 00-B  ·  SECURITY CAMERA ROOM", "time": "03:24:29"},
	"room_push": {"cam": "CAM 00  ·  SECURITY CAMERA ROOM", "time": "03:24:41"},
	"room_stand": {"cam": "CAM 00  ·  SECURITY CAMERA ROOM", "time": "03:24:58"},
	"phone": {"cam": "CAM 01-G  ·  MAIN GATE", "time": "04:37:12"},
	"phone_close": {"cam": "CAM 01-H  ·  EMERGENCY PHONE", "time": "04:37:30"},
	"breach": {"cam": "CAM 01-G  ·  MAIN GATE", "time": "05:18:44"},
	"room_rescue": {"cam": "CAM 00  ·  SECURITY CAMERA ROOM", "time": "05:26:09"},
	"carried_out": {"cam": "CAM 01-G  ·  MAIN GATE", "time": "05:41:33"},
	"decon": {"cam": "CAM 02-A  ·  FLOOR 2 CORRIDOR", "time": "06:02:15"},
	"lost": {"cam": "CAM 00  ·  SECURITY CAMERA ROOM", "time": "06:09:58"},
}

var _container: SubViewportContainer
var _vp: SubViewport
var _world: Node3D
var _cam: Camera3D
var _feed_mat: ShaderMaterial
var _osd_cam: Label
var _osd_caption: Label
var _osd_time: Label
var _rec: Label
var _rec_dot: ColorRect

var _clock := 0.0
var _clock_base := 0
var _rec_t := 0.0
var _shake := 0.0
var _tweens: Array[Tween] = []
var _puppets: Array = []      # creatures walking a path
var _walkers: Array = []      # human silhouettes walking a path
var _lamps := {}              # set name -> Array of flicker lights

# corridor set
var _rat
var _bug
var _squirrel
var _clipboard: Node3D
var _gas: Array[CPUParticles3D] = []
var _gas_lights: Array[OmniLight3D] = []
# tank lab
var _big_glass: MeshInstance3D
var _big_liquid: MeshInstance3D
var _big_light: OmniLight3D
var _shards: CPUParticles3D
var _puddle: MeshInstance3D
var _tank_beast
var _alarms: Array[OmniLight3D] = []
var _shard_parts: Array = []         # glass fragments of tank 7 (simulated by hand)
var _cracks: Array[MeshInstance3D] = []
var _flash: OmniLight3D
# camera room
var _screens: Array[ShaderMaterial] = []
var _screen_labels: Array[Label3D] = []
var _feeds: Array[SubViewport] = []
var _john: Node3D
var _ryan: Node3D
var _door_pivot: Node3D
var _hall_light: OmniLight3D
var _room_medic: Node3D
# main gate
var _gate: Node3D
var _floods: Array[SpotLight3D] = []
var _heli: SpotLight3D
var _strobes: Array[OmniLight3D] = []
var _team: Array[Node3D] = []
var _phone_light: OmniLight3D
var _gate_wash: OmniLight3D
var _gate_john: Node3D
var _gate_ryan: Node3D


func _init() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_container = SubViewportContainer.new()
	_container.stretch = true
	_container.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_container)
	_container.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_feed_mat = ShaderMaterial.new()
	_feed_mat.shader = FEED_SHADER
	_container.material = _feed_mat
	_vp = SubViewport.new()
	_vp.own_world_3d = true
	_vp.msaa_3d = Viewport.MSAA_2X
	_container.add_child(_vp)
	_world = Node3D.new()
	_vp.add_child(_world)
	_build_environment()
	_build_corridors()
	_build_tank_lab()
	_build_camera_room()
	_build_gate()
	_cam = Camera3D.new()
	_cam.fov = 62.0
	_cam.cull_mask = 0xFFFFF & ~4
	_world.add_child(_cam)
	_cam.current = true
	_build_osd()


# =============================================================================
# Public
# =============================================================================
func play(shot_id: String, dur: float, caption: String) -> void:
	_reset()
	var meta: Dictionary = SHOTS.get(shot_id, {"cam": "CAM ??", "time": "03:00:00"})
	_set_osd(meta["cam"], caption, meta["time"])
	_glitch_pulse(0.5)
	if has_method("_shot_" + shot_id):
		call("_shot_" + shot_id, maxf(dur, 1.0))


func _process(delta: float) -> void:
	_clock += delta
	var t := _clock_base + int(_clock)
	_osd_time.text = "%02d:%02d:%02d" % [int(t / 3600.0) % 24, int(t / 60.0) % 60, t % 60]
	_rec_t += delta
	_rec_dot.visible = fmod(_rec_t, 1.0) < 0.6
	_update_puppets(delta)
	_update_walkers(delta)
	_update_shards(delta)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		_cam.h_offset = randf_range(-1.0, 1.0) * _shake * 0.25
		_cam.v_offset = randf_range(-1.0, 1.0) * _shake * 0.25
	else:
		_cam.h_offset = 0.0
		_cam.v_offset = 0.0


# =============================================================================
# Shots - PROLOGUE
# =============================================================================
func _shot_corridor_push(d: float) -> void:
	# A dark corridor; the camera creeps forward and one lamp stutters on.
	_set_lamps("corr", false)
	_move_cam(_p(O_CORR, 4.6, 3.0, 6.3), _p(O_CORR, 40.0, 1.0, 6.0), _p(O_CORR, 12.0, 2.8, 6.0), _p(O_CORR, 40.0, 1.0, 6.0), d)
	var lamp: OmniLight3D = _nearest_lamp("corr", _p(O_CORR, 22.0, 3.0, 6.0))
	var tw := _tw()
	tw.tween_interval(d * 0.3)
	tw.tween_callback(func(): lamp._dropout = 0.15)
	tw.tween_interval(0.35)
	tw.tween_callback(func(): lamp._dropout = 0.08)
	tw.tween_interval(0.5)
	tw.tween_callback(func(): lamp._dropout = 0.0)


func _shot_tanks(d: float) -> void:
	# Pan across the row of specimen tanks; things float inside.
	_move_cam(_p(O_TANK, 7.0, 2.7, 14.5), _p(O_TANK, 9.0, 1.5, 5.5), _p(O_TANK, 20.0, 2.7, 14.5), _p(O_TANK, 19.0, 1.5, 5.5), d, Tween.TRANS_SINE)
	_tank_intact()


func _shot_tank_break(d: float) -> void:
	# Close on tank 7. It cracks, liquid floods out, and the Overgrowth steps free.
	_tank_intact()
	_move_cam(_p(O_TANK, 14.0, 1.1, 13.2), _p(O_TANK, 14.0, 1.9, 6.0), _p(O_TANK, 14.0, 1.0, 12.4), _p(O_TANK, 14.0, 2.0, 6.0), d)
	var tw := _tw()
	tw.tween_interval(d * 0.24)
	tw.tween_callback(func(): _show_cracks(0, 5))       # first cracks
	tw.tween_interval(d * 0.09)
	tw.tween_callback(func(): _show_cracks(5, 12))      # spreading
	tw.tween_interval(d * 0.09)
	tw.tween_callback(func():
		_shatter()
		_shards.restart()
		_shards.emitting = true
		_shake = 0.9
		_glitch_pulse(0.8)
		Sfx.play("hurt", 0.55, -4.0)
		Sfx.play("door", 1.6, -6.0)
		_start_alarms()
		var t2 := _tw().set_parallel(true)
		t2.tween_property(_big_liquid, "scale:y", 0.04, 0.9)
		t2.tween_property(_big_liquid, "position:y", 0.33, 0.9)
		t2.tween_property(_puddle, "scale", Vector3(1, 1, 1), 1.6)
		t2.tween_property(_big_light, "light_color", Color(1, 0.2, 0.15), 0.6)
	)
	tw.tween_interval(0.9)
	tw.tween_callback(func():
		_walk_creature(_tank_beast, [_p(O_TANK, 14.0, 0.0, 9.8)], 0.9, false)
	)


func _shot_spread(d: float) -> void:
	# Three quick camera cuts: the creatures pour through every floor.
	var cut := d / 3.0
	_cut_run("CAM 01-A  ·  FLOOR 1", _p(O_CORR, 39.3, 3.1, 23.4), _p(O_CORR, 6.0, 0.6, 22.0),
		_rat, [_p(O_CORR, 8.0, 0, 22.0), _p(O_CORR, 37.0, 0, 22.0)], 6.5)
	var tw := _tw()
	tw.tween_interval(cut)
	tw.tween_callback(func():
		_glitch_pulse(0.7)
		_rat.visible = false
		_cut_run("CAM 02-C  ·  FLOOR 2", _p(O_CORR, 4.6, 3.1, 4.6), _p(O_CORR, 6.0, 0.4, 22.0),
			_bug, [_p(O_CORR, 6.0, 0, 21.0), _p(O_CORR, 6.0, 0, 6.5)], 6.0)
	)
	tw.tween_interval(cut)
	tw.tween_callback(func():
		_glitch_pulse(0.7)
		_bug.visible = false
		_cut_run("CAM 03-F  ·  FLOOR 3", _p(O_CORR, 39.4, 3.1, 4.6), _p(O_CORR, 38.0, 0.4, 22.0),
			_squirrel, [_p(O_CORR, 38.0, 0, 21.0), _p(O_CORR, 38.0, 0, 7.0)], 5.5)
	)


func _shot_nobody(d: float) -> void:
	# An abandoned office corridor: dropped clipboard, papers. The lights die.
	_set_lamps("corr", true)
	_clipboard.visible = true
	_move_cam(_p(O_CORR, 32.5, 2.9, 4.7), _p(O_CORR, 24.0, 0.1, 6.6), _p(O_CORR, 31.0, 2.8, 4.7), _p(O_CORR, 25.0, 0.1, 6.8), d)
	var tw := _tw()
	tw.tween_interval(d * 0.25)
	tw.tween_callback(func():
		for l in _lamps["corr"]:
			l._dropout = 0.25
	)
	tw.tween_interval(d * 0.2)
	tw.tween_callback(func(): _set_lamps("corr", false))
	tw.tween_interval(d * 0.2)
	tw.tween_method(func(v: float): _feed_mat.set_shader_parameter("static_amt", v), 0.0, 1.0, d * 0.25)


func _shot_room_wide(d: float) -> void:
	_room_setup(true)
	_move_cam(_p(O_ROOM, 12.0, 2.7, 15.6), _p(O_ROOM, 12.0, 1.9, 4.0), _p(O_ROOM, 12.0, 2.5, 13.2), _p(O_ROOM, 12.0, 1.9, 4.0), d)


func _shot_room_monitors(d: float) -> void:
	_room_setup(true)
	# A creature crosses one of the live feeds while the camera drifts past.
	_bug.visible = true
	_walk_creature(_bug, [_p(O_CORR, 30.0, 0, 6.0), _p(O_CORR, 8.0, 0, 6.0)], 4.5, true, _p(O_CORR, 30.0, 0, 6.0))
	_move_cam(_p(O_ROOM, 8.6, 2.1, 8.2), _p(O_ROOM, 8.6, 2.0, 4.0), _p(O_ROOM, 15.4, 2.1, 8.2), _p(O_ROOM, 15.4, 2.0, 4.0), d, Tween.TRANS_SINE)


func _shot_room_side(d: float) -> void:
	_room_setup(true)
	_move_cam(_p(O_ROOM, 4.7, 1.8, 8.8), _p(O_ROOM, 12.0, 1.3, 7.4), _p(O_ROOM, 4.7, 1.8, 9.6), _p(O_ROOM, 12.5, 1.3, 7.2), d)
	# Ryan turns toward John.
	_tw().tween_property(_ryan, "rotation:y", 1.1, 1.0).set_delay(d * 0.3)


func _shot_room_push(d: float) -> void:
	_room_setup(true)
	_move_cam(_p(O_ROOM, 12.0, 1.9, 10.5), _p(O_ROOM, 12.0, 2.0, 4.0), _p(O_ROOM, 12.0, 2.0, 6.8), _p(O_ROOM, 12.0, 2.0, 4.0), d)


func _shot_room_stand(d: float) -> void:
	# Ryan gets up and heads for the door.
	_room_setup(true)
	_move_cam(_p(O_ROOM, 5.0, 2.9, 14.8), _p(O_ROOM, 14.0, 1.2, 8.5), _p(O_ROOM, 5.0, 2.9, 14.8), _p(O_ROOM, 16.0, 1.2, 9.5), d)
	var tw := _tw()
	tw.tween_interval(d * 0.12)
	tw.tween_callback(func(): _stand(_ryan))
	tw.tween_interval(0.6)
	tw.tween_callback(func():
		_walk_figure(_ryan, [_p(O_ROOM, 13.5, 0, 9.6), _p(O_ROOM, 18.6, 0, 10.0)], 1.3)
	)
	tw.tween_interval(maxf(0.5, d * 0.45))
	tw.tween_callback(func():
		var t2 := _tw().set_parallel(true)
		t2.tween_property(_door_pivot, "rotation:y", deg_to_rad(-55.0), 1.2)
		t2.tween_property(_hall_light, "light_energy", 1.6, 1.0)
	)


# =============================================================================
# Shots - ENDING
# =============================================================================
func _shot_phone(d: float) -> void:
	# Seen from the corner camera: Ryan alone at the emergency phone.
	_gate_setup(false)
	_cam.fov = 62.0
	_move_cam(_p(O_GATE, 4.7, 3.1, 4.7), _p(O_GATE, 11.0, 0.9, 15.0), _p(O_GATE, 4.7, 3.1, 4.7), _p(O_GATE, 10.6, 1.1, 15.4), d)
	_tw().tween_property(_cam, "fov", 46.0, d)
	_gate_ryan.visible = true


func _shot_phone_close(d: float) -> void:
	_gate_setup(false)
	_gate_ryan.visible = true
	_move_cam(_p(O_GATE, 12.4, 1.9, 13.4), _p(O_GATE, 9.9, 1.4, 15.8), _p(O_GATE, 11.8, 1.8, 14.0), _p(O_GATE, 9.9, 1.4, 15.8), d)


func _shot_breach(d: float) -> void:
	# Forty minutes later: the gate is forced open, floodlights pour in.
	_gate_setup(false)
	_gate_ryan.visible = true
	_move_cam(_p(O_GATE, 20.5, 3.0, 7.5), _p(O_GATE, 14.0, 1.4, 16.0), _p(O_GATE, 20.5, 3.0, 7.5), _p(O_GATE, 14.0, 1.2, 14.0), d)
	var tw := _tw()
	tw.tween_interval(d * 0.15)
	tw.tween_callback(func():
		Sfx.play("door", 0.7, 0.0)
		_shake = 0.8
		_glitch_pulse(0.6)
		_tw().tween_property(_gate, "position:y", 3.6, 1.4).set_trans(Tween.TRANS_QUAD)
		var t2 := _tw().set_parallel(true)
		for f in _floods:
			t2.tween_property(f, "light_energy", 9.0, 0.8)
		t2.tween_property(_heli, "light_energy", 12.0, 0.8)
		t2.tween_property(_gate_wash, "light_energy", 3.5, 1.0)
		_start_strobes()
	)
	tw.tween_interval(1.0)
	tw.tween_callback(func():
		var targets := [Vector3(11.5, 0, 12.0), Vector3(14.0, 0, 11.0), Vector3(16.5, 0, 12.5), Vector3(13.0, 0, 13.8)]
		for i in _team.size():
			var f: Node3D = _team[i]
			f.visible = true
			f.global_position = O_GATE + Vector3(12.8 + i * 0.8, 0, 25.0 + i * 1.5)
			_walk_figure(f, [O_GATE + Vector3(13.2 + i * 0.5, 0, 18.0), O_GATE + targets[i]], 2.6)
	)


func _shot_room_rescue(d: float) -> void:
	# The rescue team reaches the camera room; John stands up to meet them.
	_room_setup(false)
	_move_cam(_p(O_ROOM, 4.7, 3.0, 4.7), _p(O_ROOM, 16.0, 1.3, 10.0), _p(O_ROOM, 4.7, 3.0, 4.7), _p(O_ROOM, 17.5, 1.3, 10.0), d)
	var tw := _tw()
	tw.tween_interval(d * 0.15)
	tw.tween_callback(func():
		Sfx.play("door", 1.2, -6.0)
		var t2 := _tw().set_parallel(true)
		t2.tween_property(_door_pivot, "rotation:y", deg_to_rad(-100.0), 0.9)
		t2.tween_property(_hall_light, "light_energy", 3.0, 0.6)
		_room_medic.visible = true
		_room_medic.global_position = O_ROOM + Vector3(23.0, 0, 10.0)
		_walk_figure(_room_medic, [O_ROOM + Vector3(17.6, 0, 10.0)], 1.6)
	)
	tw.tween_interval(d * 0.2)
	tw.tween_callback(func(): _stand(_john))
	tw.tween_interval(0.8)
	tw.tween_callback(func():
		_walk_figure(_john, [_p(O_ROOM, 12.0, 0, 9.5), _p(O_ROOM, 16.4, 0, 10.0)], 1.1)
	)


func _shot_carried_out(d: float) -> void:
	# Through the open gate, into the floodlights.
	_gate_setup(true)
	_move_cam(_p(O_GATE, 9.0, 2.7, 4.8), _p(O_GATE, 14.0, 1.2, 20.0), _p(O_GATE, 9.4, 2.7, 5.4), _p(O_GATE, 14.0, 1.2, 22.0), d)
	var group := [_gate_john, _gate_ryan, _team[0], _team[1]]
	var starts := [Vector3(13.2, 0, 9.5), Vector3(14.8, 0, 9.5), Vector3(12.4, 0, 8.4), Vector3(15.6, 0, 8.4)]
	for i in group.size():
		var f: Node3D = group[i]
		f.visible = true
		f.global_position = O_GATE + starts[i]
		_walk_figure(f, [O_GATE + Vector3(starts[i].x, 0, 18.0), O_GATE + Vector3(starts[i].x, 0, 40.0)], 1.2)


func _shot_decon(d: float) -> void:
	# Green decontaminant rolls down the corridors.
	_set_lamps("corr", true)
	_move_cam(_p(O_CORR, 4.6, 3.0, 23.4), _p(O_CORR, 38.0, 0.8, 22.0), _p(O_CORR, 5.6, 2.9, 23.0), _p(O_CORR, 38.0, 0.8, 22.0), d * 0.5)
	_gas[0].emitting = true
	for l in _gas_lights:
		_tw().tween_property(l, "light_energy", 2.2, d * 0.5)
	var tw := _tw()
	tw.tween_interval(d * 0.5)
	tw.tween_callback(func():
		_glitch_pulse(0.7)
		_gas[1].emitting = true
		_move_cam(_p(O_CORR, 39.4, 3.1, 4.6), _p(O_CORR, 6.0, 0.8, 6.0), _p(O_CORR, 39.4, 3.1, 4.6), _p(O_CORR, 6.0, 0.8, 6.0), 0.1)
	)


func _shot_lost(d: float) -> void:
	# The monitors die one by one... SIGNAL LOST.
	_room_setup(false)
	_john.visible = false
	_move_cam(_p(O_ROOM, 12.0, 2.1, 10.5), _p(O_ROOM, 12.0, 2.0, 4.0), _p(O_ROOM, 12.0, 2.0, 8.0), _p(O_ROOM, 12.0, 2.0, 4.0), d)
	var tw := _tw()
	var order := [4, 0, 5, 2, 1, 3]
	for i in order:
		tw.tween_interval(d * 0.09)
		tw.tween_callback(func():
			_screens[i].set_shader_parameter("static_amt", 1.0)
			_screen_labels[i].visible = true
			Sfx.play("radio", 0.6, -14.0)
		)
	tw.tween_method(func(v: float): _feed_mat.set_shader_parameter("static_amt", v), 0.0, 1.0, d * 0.2)
	tw.tween_method(func(v: float): _feed_mat.set_shader_parameter("brightness", v), 1.0, 0.0, d * 0.1)


# =============================================================================
# Shot helpers
# =============================================================================
func _reset() -> void:
	for t in _tweens:
		if t and t.is_valid():
			t.kill()
	_tweens.clear()
	_puppets.clear()
	_walkers.clear()
	_shake = 0.0
	_cam.fov = 62.0
	_feed_mat.set_shader_parameter("static_amt", 0.0)
	_feed_mat.set_shader_parameter("brightness", 1.0)
	for c in [_rat, _bug, _squirrel]:
		c.visible = false
	_clipboard.visible = false
	for g in _gas:
		g.emitting = false
	for l in _gas_lights:
		l.light_energy = 0.0
	for a in _alarms:
		a.light_energy = 0.0
	_set_lamps("corr", true)


func _tw() -> Tween:
	var t := create_tween()
	t.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	_tweens.append(t)
	return t


func _p(origin: Vector3, x: float, y: float, z: float) -> Vector3:
	return origin + Vector3(x, y, z)


func _move_cam(from_pos: Vector3, from_target: Vector3, to_pos: Vector3, to_target: Vector3, dur: float, trans: Tween.TransitionType = Tween.TRANS_LINEAR) -> void:
	_cam.look_at_from_position(from_pos, from_target)
	_tw().tween_method(func(k: float):
		_cam.look_at_from_position(from_pos.lerp(to_pos, k), from_target.lerp(to_target, k))
	, 0.0, 1.0, dur).set_trans(trans)


func _glitch_pulse(amount: float) -> void:
	_feed_mat.set_shader_parameter("glitch", amount)
	_tw().tween_method(func(v: float): _feed_mat.set_shader_parameter("glitch", v), amount, 0.0, 0.45)


func _cut_run(cam_label: String, cam_pos: Vector3, look: Vector3, creature, path: Array, speed: float) -> void:
	_osd_cam.text = cam_label
	_cam.look_at_from_position(cam_pos, look)
	creature.visible = true
	creature.position = path[0]
	_walk_creature(creature, path.slice(1), speed, false)
	creature.state = Monster.State.CHASE


func _set_lamps(set_name: String, on: bool) -> void:
	for l in _lamps.get(set_name, []):
		l._dropout = 0.0 if on else 99999.0
		if not on:
			l.light_energy = 0.0


func _nearest_lamp(set_name: String, pos: Vector3) -> OmniLight3D:
	var best: OmniLight3D = null
	for l in _lamps.get(set_name, []):
		if best == null or l.global_position.distance_to(pos) < best.global_position.distance_to(pos):
			best = l
	return best


func _start_alarms() -> void:
	var tw := _tw().set_loops(30)
	tw.tween_callback(func():
		_alarms[0].light_energy = 4.0
		_alarms[1].light_energy = 0.0
	)
	tw.tween_interval(0.35)
	tw.tween_callback(func():
		_alarms[0].light_energy = 0.0
		_alarms[1].light_energy = 4.0
	)
	tw.tween_interval(0.35)


func _start_strobes() -> void:
	var tw := _tw().set_loops(60)
	tw.tween_callback(func():
		_strobes[0].light_energy = 6.0
		_strobes[1].light_energy = 0.0
	)
	tw.tween_interval(0.25)
	tw.tween_callback(func():
		_strobes[0].light_energy = 0.0
		_strobes[1].light_energy = 6.0
	)
	tw.tween_interval(0.25)
	var sweep := _tw().set_loops(20)
	sweep.tween_property(_heli, "rotation:z", 0.35, 1.6).set_trans(Tween.TRANS_SINE)
	sweep.tween_property(_heli, "rotation:z", -0.35, 1.6).set_trans(Tween.TRANS_SINE)


# --- creatures driven by script (no AI) --------------------------------------
func _make_creature(kind: String, pos: Vector3, yaw: float):
	var m = Monster.new()
	m.setup(null, null, 1, kind)
	m.position = pos
	m.rotation.y = yaw
	_world.add_child(m)
	m.set_physics_process(false)
	m._idle_growl = 1.0e9       # silent: the voice-over carries the scene
	return m


func _walk_creature(m, path: Array, speed: float, loop: bool, start: Vector3 = Vector3.INF) -> void:
	if start != Vector3.INF:
		m.position = start
	m.visible = true
	m.state = Monster.State.PATROL
	_puppets.append({"node": m, "path": path, "i": 0, "speed": speed, "loop": loop})


func _update_puppets(delta: float) -> void:
	for p in _puppets:
		var m = p["node"]
		var moving := false
		if p["i"] < p["path"].size():
			var target: Vector3 = p["path"][p["i"]]
			var to: Vector3 = target - m.position
			to.y = 0.0
			var step: float = p["speed"] * delta
			if to.length() <= step:
				m.position = Vector3(target.x, m.position.y, target.z)
				p["i"] += 1
				if p["i"] >= p["path"].size() and p["loop"]:
					p["i"] = 0
			else:
				m.position += to.normalized() * step
				m.rotation.y = lerp_angle(m.rotation.y, atan2(-to.x, -to.z), clampf(delta * 8.0, 0.0, 1.0))
				m.velocity = to.normalized() * p["speed"]
				moving = true
		if not moving:
			m.velocity = Vector3.ZERO
		m._t += delta
		m._animate(delta)


# --- human silhouettes ------------------------------------------------------
## Rigged, animated people (Quaternius "Ultimate Modular Men", CC0).
##   john / ryan  - the two security guards
##   swat         - rescue team in gas-mask helmets
##   hazmat       - sealed-suit decontamination specialist
const HUMANS := {
	"john": "res://models/humans/john_suit.glb",
	"ryan": "res://models/humans/ryan_casual.glb",
	"swat": "res://models/humans/swat.glb",
	"hazmat": "res://models/humans/hazmat_suit.glb",
}


func _human(kind: String, torch: bool = false) -> Node3D:
	var root := Node3D.new()
	var model: Node3D = load(HUMANS[kind]).instantiate()
	model.rotation.y = PI            # models face +Z; our "forward" is -Z
	root.add_child(model)
	var ap: AnimationPlayer = model.find_child("AnimationPlayer", true, false)
	for n in ["Walk", "Run", "Idle", "Idle_Neutral", "Interact", "Idle_Gun_Pointing"]:
		var full: String = "CharacterArmature|" + n
		if ap.has_animation(full):
			ap.get_animation(full).loop_mode = Animation.LOOP_LINEAR
	root.set_meta("anim", ap)
	root.set_meta("current", "")
	if torch:
		var t := SpotLight3D.new()       # helmet / weapon light
		t.light_color = Color(1, 0.97, 0.9)
		t.light_energy = 3.0
		t.spot_range = 16.0
		t.spot_angle = 20.0
		t.light_volumetric_fog_energy = 2.0
		t.position = Vector3(0.2, 1.45, -0.35)
		root.add_child(t)
	_anim(root, "Idle")
	return root


func _anim(f: Node3D, anim_name: String, speed: float = 1.0) -> void:
	var ap: AnimationPlayer = f.get_meta("anim")
	ap.speed_scale = speed
	if f.get_meta("current") != anim_name:
		f.set_meta("current", anim_name)
		ap.play("CharacterArmature|" + anim_name, 0.3)


## Guards at the monitor desk: standing, watching the screens.
func _at_desk(f: Node3D) -> void:
	_anim(f, "Idle_Neutral")


func _stand(f: Node3D) -> void:
	_anim(f, "Idle")


func _walk_figure(f: Node3D, path: Array, speed: float) -> void:
	for w in _walkers:
		if w["node"] == f:
			_walkers.erase(w)
			break
	_walkers.append({"node": f, "path": path, "i": 0, "speed": speed})


func _update_walkers(delta: float) -> void:
	for w in _walkers:
		var f: Node3D = w["node"]
		if w["i"] >= w["path"].size():
			_anim(f, "Idle")
			continue
		var target: Vector3 = w["path"][w["i"]]
		var to: Vector3 = target - f.global_position
		to.y = 0.0
		var step: float = w["speed"] * delta
		if to.length() <= step:
			f.global_position = Vector3(target.x, f.global_position.y, target.z)
			w["i"] += 1
		else:
			f.global_position += to.normalized() * step
			f.rotation.y = lerp_angle(f.rotation.y, atan2(-to.x, -to.z), clampf(delta * 6.0, 0.0, 1.0))
			if w["speed"] > 2.4:
				_anim(f, "Run", w["speed"] / 4.0)
			else:
				_anim(f, "Walk", w["speed"] / 1.4)


# =============================================================================
# Sets
# =============================================================================
func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0, 0.005, 0.004)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.4, 0.5, 0.45)
	env.ambient_light_energy = 0.45
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.7
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.012
	env.volumetric_fog_albedo = Color(0.8, 0.9, 0.85)
	var we := WorldEnvironment.new()
	we.environment = env
	_world.add_child(we)


func _build_set(origin: Vector3, map: Array, level: int, set_name: String) -> Node3D:
	var root := Node3D.new()
	root.position = origin
	_world.add_child(root)
	Builder.build(root, map, level, CELL, WALL_H)
	var lamps: Array = []
	for n in root.get_node("Level").get_children():
		if n is OmniLight3D and n.get_script() != null:
			lamps.append(n)
	_lamps[set_name] = lamps
	return root


func _build_corridors() -> void:
	var root := _build_set(O_CORR, CORRIDOR_MAP, 1, "corr")
	_rat = _make_creature("rat", _p(O_CORR, 8, 0, 22), 0.0)
	_bug = _make_creature("alien_bug", _p(O_CORR, 6, 0, 20), 0.0)
	_squirrel = _make_creature("squirrel", _p(O_CORR, 38, 0, 20), 0.0)

	# Abandoned office scene: clipboard, scattered papers, tipped-over chair.
	_clipboard = Node3D.new()
	root.add_child(_clipboard)
	var paper := StandardMaterial3D.new()
	paper.albedo_color = Color(0.85, 0.85, 0.8)
	var wood := StandardMaterial3D.new()
	wood.albedo_color = Color(0.35, 0.25, 0.15)
	Builder._box(_clipboard, Vector3(0.32, 0.02, 0.44), Vector3(24.0, 0.01, 6.6), wood, false)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	for i in 9:
		var s := Builder._box(_clipboard, Vector3(0.21, 0.005, 0.3), Vector3(rng.randf_range(21.0, 29.0), 0.012 + i * 0.001, rng.randf_range(5.0, 7.4)), paper, false)
		s.rotation.y = rng.randf() * TAU
	var chair := Builder._box(_clipboard, Vector3(0.5, 0.06, 0.5), Vector3(26.5, 0.25, 6.8), Builder.mat("metal"), false)
	chair.rotation = Vector3(1.3, 0.4, 0.0)
	var chair_back := Builder._box(_clipboard, Vector3(0.5, 0.5, 0.05), Vector3(26.4, 0.25, 7.2), Builder.mat("metal"), false)
	chair_back.rotation = Vector3(0.2, 0.4, 1.4)

	# Decontamination gas (two emitters) + green lights.
	var gas_mat := StandardMaterial3D.new()
	gas_mat.albedo_color = Color(0.4, 1.0, 0.5, 0.35)
	gas_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	gas_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gas_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	gas_mat.billboard_keep_scale = true
	var puff := GradientTexture2D.new()      # soft round smoke puff
	puff.fill = GradientTexture2D.FILL_RADIAL
	puff.fill_from = Vector2(0.5, 0.5)
	puff.fill_to = Vector2(1.0, 0.5)
	var grad := Gradient.new()
	grad.set_color(0, Color(1, 1, 1, 1))
	grad.set_color(1, Color(1, 1, 1, 0))
	puff.gradient = grad
	gas_mat.albedo_texture = puff
	for spec in [[Vector3(39, 1.2, 22), Vector3(-1, 0, 0)], [Vector3(5, 1.2, 6), Vector3(1, 0, 0)]]:
		var g := CPUParticles3D.new()
		g.emitting = false
		g.amount = 160
		g.lifetime = 7.0
		g.position = spec[0]
		g.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
		g.emission_box_extents = Vector3(0.8, 1.2, 1.7)
		g.direction = spec[1]
		g.spread = 18.0
		g.gravity = Vector3(0, 0.03, 0)
		g.initial_velocity_min = 5.0
		g.initial_velocity_max = 7.0
		g.damping_min = 0.0
		g.damping_max = 0.2
		g.scale_amount_min = 1.5
		g.scale_amount_max = 3.0
		var q := QuadMesh.new()
		q.size = Vector2(2.6, 2.6)
		q.material = gas_mat
		g.mesh = q
		root.add_child(g)
		_gas.append(g)
	for pos in [Vector3(14, 2.5, 22), Vector3(30, 2.5, 22), Vector3(14, 2.5, 6), Vector3(30, 2.5, 6)]:
		var gl := OmniLight3D.new()
		gl.light_color = Color(0.3, 1.0, 0.4)
		gl.light_energy = 0.0
		gl.omni_range = 12.0
		gl.position = pos
		root.add_child(gl)
		_gas_lights.append(gl)


func _build_tank_lab() -> void:
	var root := _build_set(O_TANK, TANK_MAP, 2, "tank")
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.6, 1.0, 0.85, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic = 0.4
	var liquid := StandardMaterial3D.new()
	liquid.albedo_color = Color(0.15, 0.75, 0.4, 0.38)
	liquid.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	liquid.emission_enabled = true
	liquid.emission = Color(0.1, 0.6, 0.3)
	liquid.emission_energy_multiplier = 0.6
	# Small specimen tanks, each with a creature suspended inside.
	var specimens := [["alien_bug", 6.0, 0.55], ["squirrel", 10.0, 0.45], ["", 18.0, 0.0], ["rat", 22.0, 0.3]]
	for s in specimens:
		var x: float = s[1]
		_tank_body(root, Vector3(x, 0, 5.6), 0.75, 2.6, glass, liquid)
		if s[0] != "":
			var c = _make_creature(s[0], Vector3(O_TANK.x + x, 0.5, 5.6), PI)
			c._visual.scale = Vector3.ONE * float(s[2])
			c._eye_light.light_energy = 0.4
	# Tank 7: the big one that breaks.
	var parts := _tank_body(root, Vector3(14, 0, 6.0), 1.45, 3.25, glass, liquid)
	_big_glass = parts[0]
	_big_liquid = parts[1]
	_big_light = parts[2]
	_build_shatter(root, Vector3(14, 0, 6.0), 1.45, 3.25)
	_tank_beast = _make_creature("forest_monster", Vector3(O_TANK.x + 14, 0.25, 6.0), PI)
	_tank_beast._visual.scale = Vector3.ONE * 0.8
	_shards = CPUParticles3D.new()
	_shards.emitting = false
	_shards.one_shot = true
	_shards.explosiveness = 1.0
	_shards.amount = 90
	_shards.lifetime = 2.4
	_shards.position = Vector3(14, 1.7, 6.0)
	_shards.emission_shape = CPUParticles3D.EMISSION_SHAPE_SPHERE
	_shards.emission_sphere_radius = 1.4
	_shards.direction = Vector3(0, 0.3, 1)
	_shards.spread = 120.0
	_shards.initial_velocity_min = 3.0
	_shards.initial_velocity_max = 7.0
	_shards.angular_velocity_min = -400.0
	_shards.angular_velocity_max = 400.0
	var sm := BoxMesh.new()
	sm.size = Vector3(0.12, 0.02, 0.09)
	var shard_mat := StandardMaterial3D.new()
	shard_mat.albedo_color = Color(0.7, 1.0, 0.9, 0.55)
	shard_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	shard_mat.metallic = 0.6
	shard_mat.roughness = 0.05
	sm.material = shard_mat
	_shards.mesh = sm
	root.add_child(_shards)
	_puddle = MeshInstance3D.new()
	var pc := CylinderMesh.new()
	pc.top_radius = 4.2
	pc.bottom_radius = 4.2
	pc.height = 0.02
	_puddle.mesh = pc
	_puddle.material_override = liquid
	_puddle.position = Vector3(14, 0.02, 8.0)
	root.add_child(_puddle)
	for x in [6.0, 22.0]:
		var a := OmniLight3D.new()
		a.light_color = Color(1, 0.1, 0.05)
		a.light_energy = 0.0
		a.omni_range = 14.0
		a.position = Vector3(x, 3.1, 9.0)
		root.add_child(a)
		_alarms.append(a)


## Tank 7's breakable glass: fragments laid out as the cylinder wall, crack
## lines for the front face, and a white flash for the moment it bursts.
func _build_shatter(root: Node3D, center: Vector3, r: float, h: float) -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.75, 1.0, 0.9, 0.5)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.metallic = 0.7
	glass.roughness = 0.03
	glass.emission_enabled = true
	glass.emission = Color(0.25, 0.6, 0.45)
	glass.emission_energy_multiplier = 0.5
	glass.cull_mode = BaseMaterial3D.CULL_DISABLED
	var sectors := 14
	var bands := 4
	for b in bands:
		for i in sectors:
			var th := TAU * (i + rng.randf_range(0.3, 0.7)) / sectors
			var box := BoxMesh.new()
			box.size = Vector3(TAU * r / sectors * rng.randf_range(0.7, 1.05), h / bands * rng.randf_range(0.6, 1.05), 0.03)
			var mi := MeshInstance3D.new()
			mi.mesh = box
			mi.material_override = glass
			mi.position = center + Vector3(cos(th) * r, 0.3 + (b + 0.5) * h / bands, sin(th) * r)
			mi.rotation = Vector3(rng.randf_range(-0.2, 0.2), -(th + PI / 2.0), rng.randf_range(-0.35, 0.35))
			mi.visible = false
			root.add_child(mi)
			_shard_parts.append({"node": mi, "rest": mi.transform, "out": Vector3(cos(th), 0, sin(th)),
				"vel": Vector3.ZERO, "spin": Vector3.ZERO, "active": false})
	var crack_mat := StandardMaterial3D.new()
	crack_mat.albedo_color = Color(0.95, 1.0, 0.97)
	crack_mat.emission_enabled = true
	crack_mat.emission = Color(0.9, 1.0, 0.95)
	crack_mat.emission_energy_multiplier = 1.6
	var hit := center + Vector3(0.25, 1.9, r + 0.03)
	for i in 12:
		var line := MeshInstance3D.new()
		var lb := BoxMesh.new()
		lb.size = Vector3(0.025, rng.randf_range(0.35, 1.25), 0.01)
		line.mesh = lb
		line.material_override = crack_mat
		var ang := rng.randf() * TAU
		line.rotation.z = ang
		line.position = hit + Vector3(-sin(ang), cos(ang), 0) * lb.size.y * 0.5
		line.visible = false
		root.add_child(line)
		_cracks.append(line)
	_flash = OmniLight3D.new()
	_flash.light_color = Color(0.9, 1.0, 0.95)
	_flash.light_energy = 0.0
	_flash.omni_range = 12.0
	_flash.position = hit + Vector3(0, 0, 0.8)
	root.add_child(_flash)


func _show_cracks(from_i: int, to_i: int) -> void:
	for i in range(from_i, mini(to_i, _cracks.size())):
		_cracks[i].visible = true
	Sfx.play("crack", randf_range(0.9, 1.1), -2.0)
	_shake = maxf(_shake, 0.25)
	_glitch_pulse(0.25)


func _shatter() -> void:
	_big_glass.visible = false
	for c in _cracks:
		c.visible = false
	for p in _shard_parts:
		var mi: MeshInstance3D = p["node"]
		mi.transform = p["rest"]
		mi.visible = true
		var out: Vector3 = p["out"]
		# Burst outward, biased toward the camera (+Z) and slightly up.
		p["vel"] = out * randf_range(1.8, 5.0) + Vector3(0, randf_range(0.5, 3.2), randf_range(0.6, 2.6))
		p["spin"] = Vector3(randf_range(-9, 9), randf_range(-9, 9), randf_range(-9, 9))
		p["active"] = true
	_flash.light_energy = 7.0
	_tw().tween_property(_flash, "light_energy", 0.0, 0.35)
	Sfx.play("glass", 1.0, 2.0)


func _update_shards(delta: float) -> void:
	for p in _shard_parts:
		if not p["active"]:
			continue
		var mi: MeshInstance3D = p["node"]
		var v: Vector3 = p["vel"]
		v.y -= 9.8 * delta
		mi.position += v * delta
		mi.rotation += p["spin"] * delta
		if mi.position.y < 0.03:          # hit the floor: bounce, slide, settle
			mi.position.y = 0.03
			v = Vector3(v.x * 0.45, -v.y * 0.25, v.z * 0.45)
			p["spin"] = p["spin"] * 0.4
			mi.rotation.x = lerpf(mi.rotation.x, PI / 2.0, 0.6)   # lie flat
			if v.length() < 0.25:
				p["active"] = false
		p["vel"] = v


## Returns [glass, liquid, light].
func _tank_body(root: Node3D, pos: Vector3, r: float, h: float, glass: Material, liquid: Material) -> Array:
	var base := MeshInstance3D.new()
	var bc := CylinderMesh.new()
	bc.top_radius = r + 0.1
	bc.bottom_radius = r + 0.15
	bc.height = 0.3
	base.mesh = bc
	base.material_override = Builder.mat("metal")
	base.position = pos + Vector3(0, 0.15, 0)
	root.add_child(base)
	var cap: MeshInstance3D = base.duplicate()
	cap.position = pos + Vector3(0, h + 0.15, 0)
	root.add_child(cap)
	var liq := MeshInstance3D.new()
	var lc := CylinderMesh.new()
	lc.top_radius = r - 0.05
	lc.bottom_radius = r - 0.05
	lc.height = h - 0.1
	liq.mesh = lc
	liq.material_override = liquid
	liq.position = pos + Vector3(0, 0.3 + (h - 0.1) / 2.0, 0)
	root.add_child(liq)
	var gl := MeshInstance3D.new()
	var gc := CylinderMesh.new()
	gc.top_radius = r
	gc.bottom_radius = r
	gc.height = h
	gl.mesh = gc
	gl.material_override = glass
	gl.position = pos + Vector3(0, 0.3 + h / 2.0, 0)
	root.add_child(gl)
	var light := OmniLight3D.new()
	light.light_color = Color(0.25, 1.0, 0.5)
	light.light_energy = 1.4
	light.omni_range = 5.5
	light.position = pos + Vector3(0, 1.4, 1.2)
	root.add_child(light)
	liq.set_meta("rest_y", liq.position.y)
	return [gl, liq, light]


func _tank_intact() -> void:
	_big_glass.visible = true
	_big_liquid.scale = Vector3.ONE
	_big_liquid.position.y = _big_liquid.get_meta("rest_y")
	_big_light.light_color = Color(0.25, 1.0, 0.5)
	_puddle.scale = Vector3(0.01, 1, 0.01)
	_shards.emitting = false
	for p in _shard_parts:
		var mi: MeshInstance3D = p["node"]
		mi.visible = false
		mi.transform = p["rest"]
		p["active"] = false
	for c in _cracks:
		c.visible = false
	_flash.light_energy = 0.0
	_tank_beast.position = Vector3(O_TANK.x + 14, 0.25, 6.0)
	_tank_beast.rotation.y = PI


func _build_camera_room() -> void:
	var root := _build_set(O_ROOM, ROOM_MAP, 1, "room")
	# Live feeds of the corridor set, shown on the monitor wall.
	var feed_views := [
		[_p(O_CORR, 4.6, 3.1, 4.6), _p(O_CORR, 40.0, 0.6, 6.0)],
		[_p(O_CORR, 39.3, 3.1, 23.4), _p(O_CORR, 6.0, 0.6, 22.0)],
		[_p(O_CORR, 39.4, 3.1, 4.6), _p(O_CORR, 38.0, 0.6, 24.0)],
	]
	for v in feed_views:
		var fvp := SubViewport.new()
		fvp.size = Vector2i(320, 180)
		fvp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_world.add_child(fvp)
		var fc := Camera3D.new()
		fc.fov = 70.0
		fc.cull_mask = 0xFFFFF & ~4
		fvp.add_child(fc)
		fc.look_at_from_position(v[0], v[1])
		fc.current = true
		_feeds.append(fvp)
	# Monitor wall: 3 x 2 screens on the north wall.
	var bezel := StandardMaterial3D.new()
	bezel.albedo_color = Color(0.04, 0.04, 0.045)
	Builder._box(root, Vector3(8.4, 2.5, 0.2), Vector3(12.0, 2.05, 4.1), bezel, false)
	var i := 0
	for row in [2.6, 1.45]:
		for col in [9.4, 12.0, 14.6]:
			var scr := MeshInstance3D.new()
			var q := QuadMesh.new()
			q.size = Vector2(2.4, 1.05)
			scr.mesh = q
			var sm := ShaderMaterial.new()
			sm.shader = SCREEN_SHADER
			if i < 3:
				sm.set_shader_parameter("feed", _feeds[i].get_texture())
			elif i == 3:
				sm.set_shader_parameter("feed", _feeds[0].get_texture())
			else:
				sm.set_shader_parameter("has_feed", 0.0)
				sm.set_shader_parameter("static_amt", 0.55)
			scr.material_override = sm
			scr.position = Vector3(col, row, 4.22)
			root.add_child(scr)
			_screens.append(sm)
			var lab := Label3D.new()
			lab.text = "SIGNAL LOST"
			lab.font_size = 40
			lab.pixel_size = 0.006
			lab.modulate = Color(1, 0.3, 0.3)
			lab.outline_size = 8
			lab.position = Vector3(col, row, 4.26)
			lab.visible = false
			root.add_child(lab)
			_screen_labels.append(lab)
			i += 1
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.5, 1.0, 0.7)
	glow.light_energy = 2.6
	glow.omni_range = 12.0
	glow.position = Vector3(12.0, 2.0, 5.6)
	root.add_child(glow)
	var ceiling := OmniLight3D.new()       # dim emergency lighting
	ceiling.light_color = Color(0.7, 0.8, 1.0)
	ceiling.light_energy = 0.9
	ceiling.omni_range = 14.0
	ceiling.position = Vector3(12.0, 3.2, 11.0)
	root.add_child(ceiling)
	# Desk and chairs.
	var desk_mat := StandardMaterial3D.new()
	desk_mat.albedo_color = Color(0.12, 0.13, 0.14)
	Builder._box(root, Vector3(7.6, 0.08, 1.3), Vector3(12.0, 0.78, 6.0), desk_mat, false)
	Builder._box(root, Vector3(7.6, 0.74, 0.1), Vector3(12.0, 0.37, 6.6), desk_mat, false)
	for x in [10.5, 13.5]:
		Builder._box(root, Vector3(0.9, 0.05, 0.5), Vector3(x, 0.9, 5.75), bezel, false)   # keyboards
		Builder._box(root, Vector3(0.55, 0.08, 0.55), Vector3(x, 0.5, 7.7), Builder.mat("metal"), false)
		Builder._box(root, Vector3(0.55, 0.7, 0.07), Vector3(x, 0.9, 8.0), Builder.mat("metal"), false)
	_john = _human("john")
	_ryan = _human("ryan")
	root.add_child(_john)
	root.add_child(_ryan)
	# East doorway (map opening at row 2) with a hinged door.
	Builder._box(root, Vector3(0.3, WALL_H, 1.2), Vector3(20.15, WALL_H / 2.0, 8.6), Builder.mat("wall"), false)
	Builder._box(root, Vector3(0.3, WALL_H, 1.2), Vector3(20.15, WALL_H / 2.0, 11.4), Builder.mat("wall"), false)
	Builder._box(root, Vector3(0.3, 1.1, 1.6), Vector3(20.15, 2.95, 10.0), Builder.mat("wall"), false)
	_door_pivot = Node3D.new()
	_door_pivot.position = Vector3(20.15, 0, 9.2)
	root.add_child(_door_pivot)
	Builder._box(_door_pivot, Vector3(0.1, 2.4, 1.6), Vector3(0, 1.2, 0.8), Builder.mat("door"), false)
	_hall_light = OmniLight3D.new()
	_hall_light.light_color = Color(0.9, 0.95, 1.0)
	_hall_light.light_energy = 0.0
	_hall_light.omni_range = 9.0
	_hall_light.position = Vector3(22.5, 2.6, 10.0)
	root.add_child(_hall_light)
	_room_medic = _human("hazmat", true)
	root.add_child(_room_medic)


func _room_setup(both_guards: bool) -> void:
	for k in _screens.size():
		var live := k < 4
		_screens[k].set_shader_parameter("static_amt", 0.0 if live else 0.55)
		_screen_labels[k].visible = false
	_john.visible = true
	_john.position = Vector3(10.5, 0, 7.0)
	_john.rotation.y = 0.0
	_at_desk(_john)
	_ryan.visible = both_guards
	_ryan.position = Vector3(13.5, 0, 7.0)
	_ryan.rotation.y = 0.0
	_at_desk(_ryan)
	_door_pivot.rotation.y = 0.0
	_hall_light.light_energy = 0.0
	_room_medic.visible = false
	# A rat keeps patrolling the corridors so the feeds are never still.
	_rat.visible = true
	_walk_creature(_rat, [_p(O_CORR, 38, 0, 6), _p(O_CORR, 38, 0, 22), _p(O_CORR, 6, 0, 22), _p(O_CORR, 6, 0, 6)], 3.0, true, _p(O_CORR, 6, 0, 6))


func _build_gate() -> void:
	var root := _build_set(O_GATE, GATE_MAP, 3, "gate")
	# The map's border wall closes the gate passage; open it to the outside.
	for n in root.get_node("Level").get_children():
		if n is MeshInstance3D and n.position.distance_to(Vector3(14.0, WALL_H / 2.0, 22.0)) < 0.1:
			n.queue_free()
	# Sliding gate in the south opening.
	_gate = Node3D.new()
	root.add_child(_gate)
	Builder._box(_gate, Vector3(4.0, WALL_H, 0.3), Vector3(14.0, WALL_H / 2.0, 16.2), Builder.mat("door"), false)
	Builder._box(_gate, Vector3(4.0, 0.18, 0.34), Vector3(14.0, 0.9, 16.2), Builder.mat("frame"), false)
	Builder._box(_gate, Vector3(4.0, 0.18, 0.34), Vector3(14.0, 2.4, 16.2), Builder.mat("frame"), false)
	var sign := Label3D.new()
	sign.text = "MAIN GATE"
	sign.font_size = 72
	sign.pixel_size = 0.006
	sign.modulate = Color(1, 0.85, 0.3)
	sign.outline_size = 12
	sign.position = Vector3(14.0, 3.05, 15.8)
	sign.rotation.y = PI
	root.add_child(sign)
	# Emergency phone on the wall left of the gate.
	var phone := Node3D.new()
	phone.position = Vector3(10.0, 0, 15.98)
	phone.rotation.y = PI
	root.add_child(phone)
	Builder._emergency_phone(phone)
	_phone_light = OmniLight3D.new()
	_phone_light.light_color = Color(1, 0.25, 0.2)
	_phone_light.light_energy = 1.2
	_phone_light.omni_range = 4.0
	_phone_light.position = Vector3(10.0, 2.3, 15.2)
	root.add_child(_phone_light)
	# Outside: ground, floodlights, helicopter searchlight, police strobes.
	var asphalt := StandardMaterial3D.new()
	asphalt.albedo_color = Color(0.08, 0.08, 0.09)
	Builder._box(root, Vector3(60, 0.2, 50), Vector3(14, -0.1, 45), asphalt, false)
	for x in [6.0, 22.0]:
		var f := SpotLight3D.new()
		f.light_color = Color(1, 0.97, 0.9)
		f.light_energy = 0.0
		f.spot_range = 60.0
		f.spot_angle = 24.0
		f.light_volumetric_fog_energy = 3.0
		root.add_child(f)
		f.look_at_from_position(Vector3(x, 6.5, 42.0), Vector3(14.0, 1.0, 12.0))
		_floods.append(f)
	_heli = SpotLight3D.new()
	_heli.light_color = Color(0.9, 0.95, 1.0)
	_heli.light_energy = 0.0
	_heli.spot_range = 70.0
	_heli.spot_angle = 14.0
	_heli.light_volumetric_fog_energy = 4.0
	root.add_child(_heli)
	_heli.look_at_from_position(Vector3(14.0, 30.0, 30.0), Vector3(14.0, 0.0, 22.0))
	for spec in [[Vector3(8, 1.5, 26), Color(1, 0.1, 0.1)], [Vector3(20, 1.5, 26), Color(0.15, 0.3, 1.0)]]:
		var s := OmniLight3D.new()
		s.light_color = spec[1]
		s.light_energy = 0.0
		s.omni_range = 18.0
		s.position = spec[0]
		root.add_child(s)
		_strobes.append(s)
	_gate_wash = OmniLight3D.new()       # floodlight spill through the open gate
	_gate_wash.light_color = Color(0.95, 0.97, 1.0)
	_gate_wash.light_energy = 0.0
	_gate_wash.omni_range = 16.0
	_gate_wash.position = Vector3(14.0, 2.2, 17.5)
	root.add_child(_gate_wash)
	for i in 4:
		var t := _human("hazmat" if i == 1 else "swat", true)
		t.visible = false
		root.add_child(t)
		_team.append(t)
	_gate_ryan = _human("ryan")
	_gate_john = _human("john")
	root.add_child(_gate_ryan)
	root.add_child(_gate_john)


func _gate_setup(open: bool) -> void:
	_gate.position.y = 3.6 if open else 0.0
	for f in _floods:
		f.light_energy = 9.0 if open else 0.0
	_heli.light_energy = 12.0 if open else 0.0
	_gate_wash.light_energy = 3.5 if open else 0.0
	for s in _strobes:
		s.light_energy = 0.0
	if open:
		_start_strobes()
	for t in _team:
		t.visible = false
	_gate_john.visible = false
	# Ryan stands at the phone, receiver to his ear.
	_gate_ryan.visible = false
	_gate_ryan.position = Vector3(9.5, 0, 15.1)
	_gate_ryan.rotation.y = PI          # facing the phone on the wall
	_anim(_gate_ryan, "Interact", 0.6)   # hand on the receiver
	_tw().set_loops(40).tween_property(_phone_light, "light_energy", 0.2, 0.5).from(1.4)


# =============================================================================
# On-screen display (camera ID, caption, clock, REC)
# =============================================================================
func _build_osd() -> void:
	var tl := VBoxContainer.new()
	tl.position = Vector2(48, 36)
	tl.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tl)
	_osd_cam = UI.make_label("", 20, UI.ACCENT)
	UI.outline(_osd_cam, 5)
	tl.add_child(_osd_cam)
	_osd_caption = UI.make_label("", 26, Color(1, 1, 1))
	UI.outline(_osd_caption, 6)
	tl.add_child(_osd_caption)

	var tr := HBoxContainer.new()
	tr.set_anchors_and_offsets_preset(Control.PRESET_TOP_RIGHT)
	tr.offset_left = -320
	tr.offset_right = -48
	tr.offset_top = 36
	tr.alignment = BoxContainer.ALIGNMENT_END
	tr.add_theme_constant_override("separation", 10)
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(tr)
	_rec_dot = ColorRect.new()
	_rec_dot.color = UI.DANGER
	_rec_dot.custom_minimum_size = Vector2(16, 16)
	_rec_dot.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	tr.add_child(_rec_dot)
	_rec = UI.make_label("REC", 22, UI.DANGER)
	UI.outline(_rec, 5)
	tr.add_child(_rec)
	_osd_time = UI.make_label("03:12:00", 22, Color(1, 1, 1))
	UI.outline(_osd_time, 5)
	tr.add_child(_osd_time)

	var frame := Control.new()
	frame.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.draw.connect(func():
		var s := frame.size
		var l := 46.0
		var c := Color(1, 1, 1, 0.55)
		for p in [Vector2(24, 24), Vector2(s.x - 24, 24), Vector2(24, s.y - 24), Vector2(s.x - 24, s.y - 24)]:
			var dx := l if p.x < s.x / 2.0 else -l
			var dy := l if p.y < s.y / 2.0 else -l
			frame.draw_line(p, p + Vector2(dx, 0), c, 3.0)
			frame.draw_line(p, p + Vector2(0, dy), c, 3.0)
	)
	frame.resized.connect(frame.queue_redraw)
	add_child(frame)


func _set_osd(cam_label: String, caption: String, time_str: String) -> void:
	_osd_cam.text = cam_label
	var cap := caption.replace("\n", "  ·  ")
	# Don't repeat the location if the camera label already says it.
	_osd_caption.text = "" if cam_label.contains(caption.split("\n")[0]) else cap
	var parts := time_str.split(":")
	_clock_base = int(parts[0]) * 3600 + int(parts[1]) * 60 + int(parts[2])
	_clock = 0.0
