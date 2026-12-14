extends CharacterBody3D
## A failed experiment. Patrols the floor on the level grid, chases Ryan on
## sight, investigates noises, and loses interest when it loses sight.
##
## States:  PATROL -> (sees Ryan) -> CHASE -> (loses Ryan 3.5 s) -> SEARCH -> PATROL
##          any -> (hears sprinting) -> SEARCH       after a catch -> STUNNED

signal caught_player(monster: Node)

enum State { PATROL, CHASE, SEARCH, STUNNED }

const CCTV_LAYER := 4
const CATCH_DISTANCE := 1.0

## Creature catalogue: each kind has its own model, size, animations and
## behaviour, so no two creatures on a floor look or act the same.
## Models: CC0 (public domain) from OpenGameArt.org - see README credits.
##   scale      model scale (models were authored at different sizes)
##   speed      multiplier on the floor's base patrol/chase speeds
##   sight      multiplier on the floor's base sight range
##   eye        where the red "eye glow" light sits (model space, metres)
##   anim_rate  playback speed of the walk/run cycle per m/s of movement
const KINDS := {
	"rat": {"name": "Giant Lab Rat", "model": "res://models/creatures/rat.glb", "scale": 0.9,
		"walk": "Walk", "run": "Run", "idle": "Idle_001", "attack": "Attack_000",
		"speed": 1.0, "sight": 1.0, "eye": Vector3(0, 1.1, -2.2), "anim_rate": 0.45},
	"alien_bug": {"name": "Spider Bug", "model": "res://models/creatures/alien_bug.glb", "scale": 3.6,
		"walk": "Run", "run": "Run", "idle": "Idle", "attack": "Attack_000",
		"speed": 1.15, "sight": 0.8, "eye": Vector3(0, 1.3, -0.9), "anim_rate": 0.35},
	"squirrel": {"name": "Undead Squirrel", "model": "res://models/creatures/squirrel.glb", "scale": 0.8,
		"walk": "Run", "run": "Run", "idle": "Idle_000", "attack": "Attack_000",
		"speed": 1.1, "sight": 1.1, "eye": Vector3(0, 2.3, -0.9), "anim_rate": 0.3},
	"forest_monster": {"name": "Overgrowth", "model": "res://models/creatures/forest_monster.glb", "scale": 0.11,
		"walk": "Walk", "run": "Walk", "idle": "Idle", "attack": "Attack",
		"speed": 0.85, "sight": 1.3, "eye": Vector3(0, 2.3, -0.6), "anim_rate": 0.5},
}

var state: State = State.PATROL
var game          # game.gd (untyped: calls its grid helpers)
var player        # player.gd
var spawn_pos := Vector3.ZERO
var patrol_speed := 2.0
var chase_speed := 3.8
var sight := 13.0

var _path: Array[Vector3] = []
var _repath := 0.0
var _sense := 0.0
var _lost := 0.0
var _last_seen := Vector3.ZERO
var _stun := 0.0
var _t := 0.0
var _stuck_t := 0.0
var _last_pos := Vector3.ZERO
var _idle_growl := 6.0

var kind := "rat"
var _visual: Node3D
var _anim: AnimationPlayer
var _cfg: Dictionary
var _current_anim := ""
var _eye_light: OmniLight3D
var _marker_mat: StandardMaterial3D
var _growl: AudioStreamPlayer3D


func setup(g, p, level: int, creature_kind: String) -> void:
	game = g
	player = p
	kind = creature_kind if KINDS.has(creature_kind) else "rat"
	_cfg = KINDS[kind]
	patrol_speed = (1.9 + 0.3 * level) * _cfg["speed"]
	chase_speed = (3.5 + 0.45 * level) * _cfg["speed"]   # floor 1 creatures outrun a walking Ryan
	sight = (12.0 + 1.5 * level) * _cfg["sight"] * float(GameState.diff()["sight"])
	_t = randf() * 5.0
	_build_visual()


func _ready() -> void:
	collision_layer = 4
	collision_mask = 1
	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.45
	cap.height = 1.8
	shape.shape = cap
	shape.position.y = 0.9
	add_child(shape)
	_growl = AudioStreamPlayer3D.new()
	_growl.stream = Sfx.get_stream("growl")
	_growl.unit_size = 5.0
	_growl.max_distance = 35.0
	_growl.position.y = 1.4
	add_child(_growl)
	spawn_pos = global_position
	_last_pos = global_position


# --- Look -------------------------------------------------------------------
func _build_visual() -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var model: Node3D = load(_cfg["model"]).instantiate()
	model.rotation.y = PI              # models face +Z; creatures move along -Z
	model.scale = Vector3.ONE * float(_cfg["scale"])
	_visual.add_child(model)
	_anim = model.find_child("AnimationPlayer", true, false)
	if _anim:
		for n in [_cfg["walk"], _cfg["run"], _cfg["idle"]]:
			if _anim.has_animation(n):
				_anim.get_animation(n).loop_mode = Animation.LOOP_LINEAR
		_play(_cfg["idle"])

	_eye_light = OmniLight3D.new()
	_eye_light.light_color = Color(1, 0.15, 0.1)
	_eye_light.light_energy = 1.4
	_eye_light.omni_range = 3.0
	_eye_light.position = _cfg["eye"]
	_visual.add_child(_eye_light)

	# Red disc marker for the security cameras.
	var marker := MeshInstance3D.new()
	var disc := CylinderMesh.new()
	disc.top_radius = 1.3
	disc.bottom_radius = 1.3
	disc.height = 0.1
	marker.mesh = disc
	_marker_mat = StandardMaterial3D.new()
	_marker_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_marker_mat.albedo_color = Color("ff4d4d")
	marker.material_override = _marker_mat
	marker.position.y = 3.0
	marker.layers = CCTV_LAYER
	add_child(marker)


# --- Behaviour --------------------------------------------------------------
func _physics_process(delta: float) -> void:
	_t += delta
	if is_on_floor():
		velocity.y = 0.0
	else:
		velocity.y -= 20.0 * delta

	if state == State.STUNNED:
		_stun -= delta
		velocity.x = 0.0
		velocity.z = 0.0
		if _stun <= 0.0:
			_go_patrol()
	else:
		_sense -= delta
		if _sense <= 0.0:
			_sense = 0.2
			_update_senses()
		if state == State.CHASE:
			_repath -= delta
			if _repath <= 0.0:
				_repath = 0.35
				_set_path_to(player.global_position)
		_follow_path(delta)
		_check_stuck(delta)
		_check_catch()

	move_and_slide()
	_animate(delta)


func _update_senses() -> void:
	if _can_see_player():
		_last_seen = player.global_position
		_lost = 0.0
		if state != State.CHASE:
			state = State.CHASE
			_repath = 0.0
			_growl.pitch_scale = randf_range(0.85, 1.1)
			_growl.play()
	elif state == State.CHASE:
		_lost += 0.2
		if _lost > float(GameState.diff()["lose_time"]):
			state = State.SEARCH
			_set_path_to(_last_seen)


func _can_see_player() -> bool:
	if player == null or player.invulnerable > 0.0:
		return false
	var to: Vector3 = player.global_position - global_position
	to.y = 0.0
	var d := to.length()
	var view_range := sight + (float(GameState.diff()["flash_bonus"]) if player.flashlight_on else 0.0)
	if d > view_range:
		return false
	if d > float(GameState.diff()["sense_radius"]):
		var fwd := -global_transform.basis.z
		if fwd.dot(to.normalized()) < -0.15:
			return false  # can't see behind itself (but can sense very close)
	var space := get_world_3d().direct_space_state
	var q := PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 1.4, 0), player.global_position + Vector3(0, 1.4, 0), 1)
	return space.intersect_ray(q).is_empty()


func hear(pos: Vector3, radius: float) -> void:
	if state == State.CHASE or state == State.STUNNED:
		return
	if global_position.distance_to(pos) <= radius:
		state = State.SEARCH
		_set_path_to(pos)


func stun(seconds: float) -> void:
	state = State.STUNNED
	_stun = seconds
	_path.clear()


func reset_to_spawn() -> void:
	global_position = spawn_pos
	velocity = Vector3.ZERO
	_go_patrol()


func _go_patrol() -> void:
	state = State.PATROL
	_path.clear()


func _set_path_to(target: Vector3) -> void:
	_path.clear()
	var cells: Array = game.find_path(game.world_to_cell(global_position), game.world_to_cell(target))
	for i in range(1, cells.size()):
		_path.append(game.cell_to_world(cells[i]))


func _follow_path(delta: float) -> void:
	var target := Vector3.ZERO
	var close_chase := state == State.CHASE and global_position.distance_to(player.global_position) < 4.0 and _lost == 0.0
	if close_chase:
		target = player.global_position
	elif _path.is_empty():
		if state == State.PATROL:
			_set_path_to(game.random_open_point())
		elif state == State.SEARCH:
			_go_patrol()
		velocity.x = 0.0
		velocity.z = 0.0
		return
	else:
		target = _path[0]

	var flat := Vector3(target.x - global_position.x, 0.0, target.z - global_position.z)
	if not close_chase and flat.length() < 0.4:
		_path.pop_front()
		return
	var speed := patrol_speed
	if state == State.CHASE:
		speed = chase_speed
	elif state == State.SEARCH:
		speed = (patrol_speed + chase_speed) * 0.5
	var dir := flat.normalized()
	velocity.x = dir.x * speed
	velocity.z = dir.z * speed
	var yaw := atan2(-dir.x, -dir.z)
	rotation.y = lerp_angle(rotation.y, yaw, clampf(delta * 8.0, 0.0, 1.0))


func _check_stuck(delta: float) -> void:
	_stuck_t += delta
	if _stuck_t < 1.5:
		return
	if global_position.distance_to(_last_pos) < 0.3 and state != State.CHASE:
		_path.clear()  # pick a new destination
	_last_pos = global_position
	_stuck_t = 0.0


func _check_catch() -> void:
	if player == null or player.invulnerable > 0.0:
		return
	var a := Vector2(global_position.x, global_position.z)
	var b := Vector2(player.global_position.x, player.global_position.z)
	if a.distance_to(b) < CATCH_DISTANCE:
		caught_player.emit(self)


func _play(anim_name: String, speed: float = 1.0) -> void:
	if _anim == null or not _anim.has_animation(anim_name):
		return
	_anim.speed_scale = speed
	if _current_anim != anim_name or not _anim.is_playing():
		_current_anim = anim_name
		_anim.play(anim_name, 0.2)


func _animate(delta: float) -> void:
	var moving := Vector2(velocity.x, velocity.z).length()
	# Skeletal animation: idle when still, walk/run cycle synced to speed,
	# and an attack swipe when it's about to reach Ryan.
	if _anim:
		var close: bool = state == State.CHASE and player != null and global_position.distance_to(player.global_position) < 2.4
		if state == State.STUNNED or moving < 0.2:
			_play(_cfg["idle"], 1.0)
		elif close:
			_play(_cfg["attack"], 1.4)
		else:
			var anim_name: String = _cfg["run"] if state == State.CHASE else _cfg["walk"]
			_play(anim_name, maxf(0.4, moving * float(_cfg["anim_rate"])))
	# Eyes glow brighter while hunting (feedback that it has seen you).
	var target_e := 3.0 if state == State.CHASE else 1.4
	_eye_light.light_energy = lerpf(_eye_light.light_energy, target_e, clampf(delta * 4.0, 0.0, 1.0))
	if state == State.STUNNED:
		_eye_light.light_energy = 0.3
	# Marker pulses on the cameras while chasing.
	var pulse := 0.6 + 0.4 * absf(sin(_t * 6.0)) if state == State.CHASE else 1.0
	_marker_mat.albedo_color = Color(1.0 * pulse, 0.3 * pulse, 0.3 * pulse)
	# Occasional idle growl so the player can locate creatures by sound.
	_idle_growl -= delta
	if _idle_growl <= 0.0:
		_idle_growl = randf_range(7.0, 14.0)
		if state != State.STUNNED and not _growl.playing:
			_growl.pitch_scale = randf_range(0.7, 0.9)
			_growl.play()
