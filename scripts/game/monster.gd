extends CharacterBody3D
## A failed experiment. Patrols the floor on the level grid, chases Sam on
## sight, investigates noises, and loses interest when it loses sight.
##
## States:  PATROL -> (sees Sam) -> CHASE -> (loses Sam 3.5 s) -> SEARCH -> PATROL
##          any -> (hears sprinting) -> SEARCH       after a catch -> STUNNED

signal caught_player(monster: Node)

enum State { PATROL, CHASE, SEARCH, STUNNED }

const CCTV_LAYER := 4
const CATCH_DISTANCE := 1.0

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

var _visual: Node3D
var _arms: Array[Node3D] = []
var _legs: Array[Node3D] = []
var _eye_light: OmniLight3D
var _marker_mat: StandardMaterial3D
var _growl: AudioStreamPlayer3D


func setup(g, p, level: int, variant: int) -> void:
	game = g
	player = p
	patrol_speed = 1.9 + 0.3 * level
	chase_speed = 3.5 + 0.45 * level     # floor 1 creatures outrun a walking Sam
	sight = 12.0 + 1.5 * level
	_t = variant * 1.7
	_build_visual(level, variant)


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
func _build_visual(level: int, variant: int) -> void:
	_visual = Node3D.new()
	add_child(_visual)
	var skins := [Color(0.24, 0.15, 0.14), Color(0.14, 0.2, 0.13), Color(0.17, 0.11, 0.2)]
	var skin := StandardMaterial3D.new()
	skin.albedo_color = skins[clampi(level - 1, 0, 2)].lightened(0.06 * variant)
	skin.roughness = 0.35
	skin.metallic_specular = 0.8
	skin.rim_enabled = true
	skin.rim = 0.15
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.08, 0.05, 0.05)
	var eye := StandardMaterial3D.new()
	eye.albedo_color = Color(1, 0.1, 0.05)
	eye.emission_enabled = true
	eye.emission = Color(1, 0.1, 0.05)
	eye.emission_energy_multiplier = 6.0

	var torso_mesh := CapsuleMesh.new()
	torso_mesh.radius = 0.36
	torso_mesh.height = 1.35
	_part(torso_mesh, skin, Vector3(0, 1.15, 0.05), Vector3(deg_to_rad(65), 0, 0))
	var head_mesh := SphereMesh.new()
	head_mesh.radius = 0.3
	head_mesh.height = 0.5
	_part(head_mesh, skin, Vector3(0, 1.42, -0.6), Vector3.ZERO)
	var jaw_mesh := BoxMesh.new()
	jaw_mesh.size = Vector3(0.36, 0.1, 0.22)
	_part(jaw_mesh, dark, Vector3(0, 1.25, -0.78), Vector3(deg_to_rad(20), 0, 0))
	for sx in [-1.0, 1.0]:
		var eye_mesh := SphereMesh.new()
		eye_mesh.radius = 0.055
		eye_mesh.height = 0.11
		_part(eye_mesh, eye, Vector3(0.11 * sx, 1.5, -0.86), Vector3.ZERO)
		var arm := Node3D.new()
		arm.position = Vector3(0.42 * sx, 1.3, -0.35)
		_visual.add_child(arm)
		var limb := MeshInstance3D.new()
		var lm := CapsuleMesh.new()
		lm.radius = 0.08
		lm.height = 1.45
		limb.mesh = lm
		limb.material_override = skin
		limb.position.y = -0.65
		arm.add_child(limb)
		var claw := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0
		cm.bottom_radius = 0.07
		cm.height = 0.35
		claw.mesh = cm
		claw.material_override = dark
		claw.position.y = -1.45
		claw.rotation.x = PI
		arm.add_child(claw)
		_arms.append(arm)
		var leg := Node3D.new()
		leg.position = Vector3(0.24 * sx, 0.8, 0.35)
		_visual.add_child(leg)
		var lmesh := MeshInstance3D.new()
		var lcap := CapsuleMesh.new()
		lcap.radius = 0.11
		lcap.height = 0.95
		lmesh.mesh = lcap
		lmesh.material_override = skin
		lmesh.position.y = -0.4
		leg.add_child(lmesh)
		_legs.append(leg)
	for i in 7:
		var sm := CylinderMesh.new()
		sm.top_radius = 0.0
		sm.bottom_radius = 0.06
		sm.height = 0.45 - i * 0.04
		_part(sm, dark, Vector3(0.0, 1.6 - i * 0.1, -0.3 + i * 0.16), Vector3(deg_to_rad(-35), 0, deg_to_rad(18.0 * (i % 3 - 1))))

	_eye_light = OmniLight3D.new()
	_eye_light.light_color = Color(1, 0.15, 0.1)
	_eye_light.light_energy = 1.4
	_eye_light.omni_range = 3.5
	_eye_light.position = Vector3(0, 1.5, -1.1)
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


func _part(mesh: Mesh, m: Material, pos: Vector3, rot: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	_visual.add_child(mi)
	return mi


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
		if _lost > 3.5:
			state = State.SEARCH
			_set_path_to(_last_seen)


func _can_see_player() -> bool:
	if player == null or player.invulnerable > 0.0:
		return false
	var to: Vector3 = player.global_position - global_position
	to.y = 0.0
	var d := to.length()
	var view_range := sight + (4.0 if player.flashlight_on else 0.0)
	if d > view_range:
		return false
	if d > 3.0:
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


func _animate(delta: float) -> void:
	var moving := Vector2(velocity.x, velocity.z).length()
	var rate := 4.0 + moving * 2.0
	_visual.position.y = sin(_t * rate) * 0.04 * (1.0 + moving * 0.3)
	_visual.rotation.z = sin(_t * rate * 0.5) * 0.05
	for i in _arms.size():
		var phase := float(i) * PI
		_arms[i].rotation.x = -0.4 + sin(_t * rate * 0.5 + phase) * (0.25 + moving * 0.12)
		_legs[i].rotation.x = sin(_t * rate * 0.5 + phase + PI) * (0.1 + moving * 0.12)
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
