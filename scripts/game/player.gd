extends CharacterBody3D
## Ryan - the runner (player). First-person movement, sprint/stamina, flashlight/battery.
## Sprinting makes noise that creatures can hear (emits `noise`).

signal noise(pos: Vector3, radius: float)

const WALK_SPEED := 4.0
const SPRINT_SPEED := 6.6
const ACCEL := 12.0
const GRAVITY := 20.0
const EYE_HEIGHT := 1.6
const CCTV_LAYER := 4

var controls_enabled := true
var stamina := 1.0
var exhausted := false
var sprinting := false
var battery := 1.0
var flashlight_on := true
var invulnerable := 0.0
var _diff: Dictionary = GameState.diff()   # difficulty preset (see game_state.gd)
var _flash_energy := 3.2

var head: Node3D
var camera: Camera3D
var flashlight: SpotLight3D

var _pitch := 0.0
var _bob_t := 0.0
var _step_acc := 0.0
var _shake := 0.0


func _ready() -> void:
	add_to_group("player")
	collision_layer = 2
	collision_mask = 1

	var shape := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.35
	cap.height = 1.75
	shape.shape = cap
	shape.position.y = 0.875
	add_child(shape)

	head = Node3D.new()
	head.position.y = EYE_HEIGHT
	add_child(head)

	camera = Camera3D.new()
	camera.fov = 75.0
	camera.near = 0.05
	camera.cull_mask = 0xFFFFF & ~CCTV_LAYER   # never see the camera-view markers
	head.add_child(camera)
	camera.current = true

	flashlight = SpotLight3D.new()
	flashlight.light_color = Color(1.0, 0.95, 0.82)
	_flash_energy = 3.2 * float(_diff["flashlight"])
	flashlight.light_energy = _flash_energy
	flashlight.spot_range = 22.0 * float(_diff["flashlight"])
	flashlight.spot_angle = 27.0
	flashlight.spot_attenuation = 0.8
	flashlight.shadow_enabled = true
	flashlight.position = Vector3(0.18, -0.15, 0.0)
	camera.add_child(flashlight)

	# Green arrow marker visible only on the security cameras.
	var marker := MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.0
	cone.bottom_radius = 0.9
	cone.height = 1.8
	marker.mesh = cone
	marker.rotation.x = -PI / 2.0    # point the cone forward (-Z)
	marker.position.y = 2.8
	marker.layers = CCTV_LAYER
	var mm := StandardMaterial3D.new()
	mm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mm.albedo_color = Color("39ff88")
	marker.material_override = mm
	add_child(marker)


func _unhandled_input(event: InputEvent) -> void:
	if not controls_enabled:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var motion := event as InputEventMouseMotion
		var s := 0.0022 * Settings.mouse_sensitivity
		rotate_y(-motion.relative.x * s)
		_pitch = clampf(_pitch - motion.relative.y * s, deg_to_rad(-80.0), deg_to_rad(80.0))
		head.rotation.x = _pitch
	elif event.is_action_pressed("flashlight"):
		set_flashlight(not flashlight_on)


func set_flashlight(on: bool) -> void:
	if on and battery < 0.05:
		Sfx.play("denied", 1.4, -10.0)  # feedback: battery is empty
		return
	flashlight_on = on
	flashlight.visible = on
	Sfx.play("click", 1.5 if on else 1.0, -8.0)


func _physics_process(delta: float) -> void:
	if not is_on_floor():
		velocity.y -= GRAVITY * delta

	var input := Vector2.ZERO
	if controls_enabled:
		input = Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	var dir := (transform.basis * Vector3(input.x, 0.0, input.y))
	dir.y = 0.0
	dir = dir.normalized()

	# Sprint + stamina
	sprinting = controls_enabled and Input.is_action_pressed("sprint") and input.length() > 0.1 and not exhausted
	if sprinting:
		stamina = maxf(0.0, stamina - delta * float(_diff["stamina_drain"]))
		if stamina <= 0.0:
			exhausted = true
	else:
		stamina = minf(1.0, stamina + delta * float(_diff["stamina_regen"]))
		if exhausted and stamina > 0.35:
			exhausted = false

	var speed := SPRINT_SPEED if sprinting else WALK_SPEED
	var k := clampf(ACCEL * delta, 0.0, 1.0)
	velocity.x = lerpf(velocity.x, dir.x * speed, k)
	velocity.z = lerpf(velocity.z, dir.z * speed, k)
	move_and_slide()

	# Footsteps, head-bob, noise
	var hspeed := Vector2(velocity.x, velocity.z).length()
	if hspeed > 0.6 and is_on_floor():
		_step_acc += hspeed * delta
		var stride := 2.3 if sprinting else 1.9
		if _step_acc >= stride:
			_step_acc = 0.0
			Sfx.play("step", randf_range(0.85, 1.1), -4.0 if sprinting else -14.0)
			if sprinting:
				noise.emit(global_position, float(_diff["noise_radius"]))
		_bob_t += delta * hspeed * 2.0
	var bob := 0.0
	if Settings.head_bob:
		bob = sin(_bob_t) * 0.045
	head.position.y = EYE_HEIGHT + bob

	# Camera shake (damage feedback)
	if _shake > 0.0:
		_shake = maxf(0.0, _shake - delta)
		camera.h_offset = randf_range(-1.0, 1.0) * _shake * 0.4
		camera.v_offset = randf_range(-1.0, 1.0) * _shake * 0.4
	else:
		camera.h_offset = 0.0
		camera.v_offset = 0.0

	# Flashlight battery: 80 s of light, recharges in ~40 s.
	if flashlight_on:
		battery = maxf(0.0, battery - delta / float(_diff["battery_drain"]))
		if battery < 0.15:
			flashlight.light_energy = _flash_energy * (0.4 + 0.6 * float(randf() > 0.15))
		else:
			flashlight.light_energy = _flash_energy
		if battery <= 0.0:
			flashlight_on = false
			flashlight.visible = false
			Sfx.play("denied", 1.4, -10.0)
	else:
		battery = minf(1.0, battery + delta / float(_diff["battery_recharge"]))

	invulnerable = maxf(0.0, invulnerable - delta)


func hit() -> void:
	_shake = 0.6
	invulnerable = 3.0


func respawn(pos: Vector3, yaw: float) -> void:
	global_position = pos
	velocity = Vector3.ZERO
	rotation.y = yaw
	_pitch = 0.0
	head.rotation.x = 0.0
	invulnerable = 3.0
