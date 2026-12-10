extends Area3D
## Collectible: "sample" (+100), "keycard" (+250, opens the exit), "medkit" (+1 life).
## Glows and bobs so it is easy to spot (visibility); collected on touch.

signal collected(pickup: Node)

const CCTV_LAYER := 4

var kind := "sample"
var _t := 0.0
var _visual: Node3D
var _taken := false


func setup(k: String) -> void:
	kind = k


func _ready() -> void:
	collision_layer = 0
	collision_mask = 2
	monitoring = true
	var shape := CollisionShape3D.new()
	var sphere := SphereShape3D.new()
	sphere.radius = 1.0
	shape.shape = sphere
	shape.position.y = 1.0
	add_child(shape)
	body_entered.connect(_on_body_entered)
	_t = randf() * 10.0

	_visual = Node3D.new()
	_visual.position.y = 1.0
	add_child(_visual)
	var color := Color("39ff88")
	match kind:
		"keycard":
			color = Color("5cc8ff")
			var card := BoxMesh.new()
			card.size = Vector3(0.55, 0.36, 0.04)
			_add_mesh(card, _glow(color, 2.5), Vector3.ZERO)
			var stripe := BoxMesh.new()
			stripe.size = Vector3(0.55, 0.07, 0.05)
			_add_mesh(stripe, _glow(Color.WHITE, 1.0), Vector3(0, 0.08, 0))
		"medkit":
			color = Color("ff6b6b")
			var kit := BoxMesh.new()
			kit.size = Vector3(0.5, 0.32, 0.3)
			_add_mesh(kit, _glow(Color(0.95, 0.95, 0.95), 0.4), Vector3.ZERO)
			var c1 := BoxMesh.new()
			c1.size = Vector3(0.3, 0.08, 0.32)
			_add_mesh(c1, _glow(color, 2.0), Vector3.ZERO)
			var c2 := BoxMesh.new()
			c2.size = Vector3(0.08, 0.3, 0.32)
			_add_mesh(c2, _glow(color, 2.0), Vector3.ZERO)
		_:
			var vial := CylinderMesh.new()
			vial.top_radius = 0.1
			vial.bottom_radius = 0.1
			vial.height = 0.42
			_add_mesh(vial, _glow(color, 2.0), Vector3.ZERO)
			var cap := CylinderMesh.new()
			cap.top_radius = 0.12
			cap.bottom_radius = 0.12
			cap.height = 0.08
			_add_mesh(cap, _glow(Color(0.3, 0.3, 0.3), 0.0), Vector3(0, 0.25, 0))

	var light := OmniLight3D.new()
	light.light_color = color
	light.light_energy = 1.2 if kind == "keycard" else 0.7
	light.omni_range = 4.5 if kind == "keycard" else 3.0
	_visual.add_child(light)

	# Camera-view marker (keycards and med-kits only, to keep the map readable).
	if kind != "sample":
		var marker := MeshInstance3D.new()
		var mm := BoxMesh.new()
		mm.size = Vector3(1.4, 0.1, 1.4)
		marker.mesh = mm
		var mat := StandardMaterial3D.new()
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = color
		marker.material_override = mat
		marker.position.y = 3.0
		marker.rotation.y = PI / 4.0
		marker.layers = CCTV_LAYER
		add_child(marker)


func _add_mesh(mesh: Mesh, m: Material, pos: Vector3) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	_visual.add_child(mi)


func _glow(c: Color, energy: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if energy > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = energy
	return m


func _process(delta: float) -> void:
	_t += delta
	if not _taken:
		_visual.rotation.y += delta * 1.6
		_visual.position.y = 1.0 + sin(_t * 2.2) * 0.12


func _on_body_entered(body: Node) -> void:
	if _taken or not body.is_in_group("player"):
		return
	_taken = true
	set_deferred("monitoring", false)
	collected.emit(self)
	# Feedback: quick "absorb" animation before disappearing.
	var tw := create_tween().set_parallel(true)
	tw.tween_property(_visual, "scale", Vector3(0.01, 0.01, 0.01), 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_IN)
	tw.tween_property(_visual, "position:y", 1.8, 0.25)
	tw.chain().tween_callback(queue_free)
