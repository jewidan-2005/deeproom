extends RefCounted
## Turns a text map (see level_data.gd) into 3D geometry: floor, walls,
## ceiling, lamps, the exit door and some lab decoration.
## Everything is procedural - no imported models or textures are required.

const CCTV_LAYER := 4      # render layer 3 (bit value 4): only the camera view sees it
const CEILING_LAYER := 2   # render layer 2: hidden from the camera view

const SIGNS := [
	"LAB DEEPROOM", "BIOHAZARD", "SUBJECT 12 - DO NOT FEED", "CONTAINMENT C",
	"EVACUATION ROUTE", "THEY HEAR YOU", "AUTHORISED STAFF ONLY", "SPECIMEN STORAGE",
]

static var _mats: Dictionary = {}


static func build(root: Node3D, grid: Array, level: int, cell: float, wall_h: float) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = 1000 + level
	var h := grid.size()
	var w := String(grid[0]).length()
	var geo := Node3D.new()
	geo.name = "Level"
	root.add_child(geo)

	var tint: Color = [Color(0.75, 1.0, 0.85), Color(0.85, 0.95, 1.0), Color(1.0, 0.9, 0.75)][clampi(level - 1, 0, 2)]

	# Floor + ceiling: one slab each.
	_box(geo, Vector3(w * cell, 0.2, h * cell), Vector3(w * cell / 2.0, -0.1, h * cell / 2.0), mat("floor"), true)
	var ceiling := _box(geo, Vector3(w * cell, 0.2, h * cell), Vector3(w * cell / 2.0, wall_h + 0.1, h * cell / 2.0), mat("ceiling"), true)
	ceiling.layers = CEILING_LAYER

	var result := {}
	for z in h:
		var row: String = grid[z]
		for x in w:
			var ch := row[x]
			var center := Vector3(x * cell + cell / 2.0, 0.0, z * cell + cell / 2.0)
			if ch == "#":
				_box(geo, Vector3(cell, wall_h, cell), center + Vector3(0, wall_h / 2.0, 0), mat("wall"), true)
			elif ch == "D":
				result = _build_door(geo, grid, x, z, center, cell, wall_h, level)
			elif ch == "L":
				_lamp(geo, center, wall_h, tint, rng)
			if ch != "#" and ch != "D":
				_decorate(geo, grid, x, z, center, cell, wall_h, rng)
	return result


# --- Materials --------------------------------------------------------------
static func mat(key: String) -> StandardMaterial3D:
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	match key:
		"floor":
			m.albedo_texture = _tile_texture(Color("2b3330"), Color("161b19"), 128, 2)
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3(0.5, 0.5, 0.5)
			m.roughness = 0.75
		"wall":
			m.albedo_texture = _wall_texture()
			m.uv1_triplanar = true
			m.uv1_world_triplanar = true
			m.uv1_scale = Vector3(0.25, 1.0 / 3.5, 0.25)
			m.roughness = 0.9
		"ceiling":
			m.albedo_color = Color("1a1f1d")
			m.roughness = 1.0
		"door":
			m.albedo_color = Color("3a4148")
			m.metallic = 0.6
			m.roughness = 0.45
		"frame":
			m.albedo_color = Color("8a6d12")
			m.roughness = 0.6
		"lamp":
			m.albedo_color = Color(0.9, 1.0, 0.92)
			m.emission_enabled = true
			m.emission = Color(0.8, 1.0, 0.85)
			m.emission_energy_multiplier = 2.5
		"stain":
			m.albedo_color = Color(0.22, 0.02, 0.02, 0.75)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.3
		"glass":
			m.albedo_color = Color(0.6, 1.0, 0.85, 0.18)
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			m.roughness = 0.05
			m.metallic = 0.3
		"liquid":
			m.albedo_color = Color(0.1, 0.6, 0.3)
			m.emission_enabled = true
			m.emission = Color(0.15, 0.9, 0.4)
			m.emission_energy_multiplier = 1.2
		"metal":
			m.albedo_color = Color("2a2f33")
			m.metallic = 0.7
			m.roughness = 0.5
		_:
			if key.begins_with("marker_"):
				m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
				m.albedo_color = Color(key.substr(7))
	_mats[key] = m
	return m


static func marker_mat(color: Color) -> StandardMaterial3D:
	return mat("marker_" + color.to_html(false))


static func _tile_texture(base: Color, line: Color, size: int, tiles: int) -> ImageTexture:
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var step := size / tiles
	for y in size:
		for x in size:
			var n := rng.randf_range(-0.035, 0.035)
			var c := Color(base.r + n, base.g + n, base.b + n)
			if x % step < 2 or y % step < 2:
				c = line
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


static func _wall_texture() -> ImageTexture:
	var size := 128
	var img := Image.create(size, size, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var upper := Color("56625b")
	var lower := Color("1f3a33")
	for y in size:
		for x in size:
			var n := rng.randf_range(-0.04, 0.04)
			var grime := 0.0
			var c := upper
			if y > int(size * 0.62):
				c = lower
			if abs(y - int(size * 0.62)) < 2:
				c = Color("c9a227")  # hazard stripe
			if x % 64 < 1:
				c = c.darkened(0.3)  # panel seams
			grime = float(y) / size * 0.12
			img.set_pixel(x, y, Color(c.r + n - grime, c.g + n - grime, c.b + n - grime))
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


# --- Pieces -----------------------------------------------------------------
static func _box(parent: Node3D, size: Vector3, pos: Vector3, material: Material, solid: bool) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	mi.mesh = mesh
	mi.material_override = material
	mi.position = pos
	parent.add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		body.collision_layer = 1
		body.collision_mask = 0
		var shape := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		shape.shape = bs
		body.add_child(shape)
		mi.add_child(body)
	return mi


static func _lamp(parent: Node3D, center: Vector3, wall_h: float, tint: Color, rng: RandomNumberGenerator) -> void:
	var fixture := _box(parent, Vector3(1.4, 0.08, 0.35), center + Vector3(0, wall_h - 0.05, 0), mat("lamp"), false)
	fixture.layers = CEILING_LAYER
	var light := OmniLight3D.new()
	light.light_color = tint
	light.light_energy = 1.6
	light.omni_range = 11.0
	light.omni_attenuation = 1.2
	light.position = center + Vector3(0, wall_h - 0.4, 0)
	light.set_script(preload("res://scripts/game/flicker_light.gd"))
	light.set("seed_offset", rng.randf() * 100.0)
	parent.add_child(light)


static func _open_neighbor(grid: Array, x: int, z: int) -> Vector2i:
	for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		var nx: int = x + d.x
		var nz: int = z + d.y
		if nz >= 0 and nz < grid.size() and nx >= 0 and nx < String(grid[nz]).length():
			var c := String(grid[nz])[nx]
			if c != "#" and c != "D":
				return d
	return Vector2i(0, 1)


static func _build_door(parent: Node3D, grid: Array, x: int, z: int, center: Vector3, cell: float, wall_h: float, level: int) -> Dictionary:
	var d := _open_neighbor(grid, x, z)
	var normal := Vector3(d.x, 0, d.y)
	var yaw := atan2(normal.x, normal.z)
	var final_level := level >= 3

	# Solid block behind the door so nothing walks through it.
	_box(parent, Vector3(cell, wall_h, cell), center + Vector3(0, wall_h / 2.0, 0), mat("wall"), true)

	var door_root := Node3D.new()
	door_root.position = center + normal * (cell / 2.0)
	door_root.rotation.y = yaw
	parent.add_child(door_root)
	var door_w := 3.0 if final_level else 2.2
	_box(door_root, Vector3(door_w, 2.8, 0.18), Vector3(0, 1.4, 0.05), mat("door"), false)
	_box(door_root, Vector3(0.18, 3.0, 0.3), Vector3(-door_w / 2.0 - 0.09, 1.5, 0.05), mat("frame"), false)
	_box(door_root, Vector3(0.18, 3.0, 0.3), Vector3(door_w / 2.0 + 0.09, 1.5, 0.05), mat("frame"), false)
	_box(door_root, Vector3(door_w + 0.36, 0.18, 0.3), Vector3(0, 3.0, 0.05), mat("frame"), false)
	if final_level:
		_emergency_phone(door_root)

	# Status lamp: red = locked, green = keycard acquired (feedback).
	var lamp_mat := StandardMaterial3D.new()
	lamp_mat.emission_enabled = true
	lamp_mat.albedo_color = Color(1, 0.2, 0.2)
	lamp_mat.emission = Color(1, 0.15, 0.15)
	lamp_mat.emission_energy_multiplier = 3.0
	_box(door_root, Vector3(0.5, 0.14, 0.14), Vector3(0, 3.25, 0.15), lamp_mat, false)
	var light := OmniLight3D.new()
	light.light_color = Color(1, 0.2, 0.2)
	light.light_energy = 0.9
	light.omni_range = 6.0
	light.position = Vector3(0, 3.1, 1.0)
	door_root.add_child(light)

	var sign := Label3D.new()
	sign.text = "MAIN GATE  -  EMERGENCY PHONE" if final_level else "STAIRWELL - GO DOWN"
	sign.font_size = 64
	sign.pixel_size = 0.006
	sign.modulate = Color(1, 0.85, 0.3)
	sign.outline_size = 12
	sign.position = Vector3(0, 3.0, 0.25)
	door_root.add_child(sign)

	# Marker for the security-camera view.
	var marker := Label3D.new()
	marker.text = "PHONE" if final_level else "EXIT"
	marker.font_size = 96
	marker.pixel_size = 0.03
	marker.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	marker.no_depth_test = true
	marker.modulate = Color(1, 0.85, 0.3)
	marker.outline_size = 16
	marker.layers = CCTV_LAYER
	marker.position = Vector3(0, 4.5, 1.5)
	door_root.add_child(marker)

	return {
		"door_pos": center + normal * (cell / 2.0 + 0.9),
		"door_lamp": lamp_mat,
		"door_light": light,
	}


## Wall-mounted emergency telephone on the sealed main gate (final floor).
static func _emergency_phone(door_root: Node3D) -> void:
	var red := StandardMaterial3D.new()
	red.albedo_color = Color(0.75, 0.08, 0.06)
	red.roughness = 0.4
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.05, 0.05, 0.05)
	black.roughness = 0.3
	var keys := StandardMaterial3D.new()
	keys.albedo_color = Color(0.8, 0.8, 0.75)
	keys.emission_enabled = true
	keys.emission = Color(0.9, 0.95, 0.8)
	keys.emission_energy_multiplier = 0.6
	_box(door_root, Vector3(0.6, 0.85, 0.22), Vector3(0, 1.35, 0.25), red, false)          # housing
	_box(door_root, Vector3(0.12, 0.55, 0.12), Vector3(-0.16, 1.4, 0.42), black, false)    # handset
	_box(door_root, Vector3(0.16, 0.08, 0.14), Vector3(-0.16, 1.7, 0.44), black, false)
	_box(door_root, Vector3(0.16, 0.08, 0.14), Vector3(-0.16, 1.1, 0.44), black, false)
	_box(door_root, Vector3(0.2, 0.26, 0.04), Vector3(0.14, 1.3, 0.37), keys, false)       # keypad
	var label := Label3D.new()
	label.text = "EMERGENCY\nPHONE"
	label.font_size = 40
	label.pixel_size = 0.005
	label.modulate = Color(1, 1, 1)
	label.outline_size = 10
	label.position = Vector3(0, 1.95, 0.37)
	door_root.add_child(label)


static func _decorate(parent: Node3D, grid: Array, x: int, z: int, center: Vector3, cell: float, wall_h: float, rng: RandomNumberGenerator) -> void:
	# Blood / chemical stains on the floor.
	if rng.randf() < 0.22:
		var stain := MeshInstance3D.new()
		var pm := PlaneMesh.new()
		var s := rng.randf_range(0.8, 2.2)
		pm.size = Vector2(s, s * rng.randf_range(0.5, 1.0))
		stain.mesh = pm
		stain.material_override = mat("stain")
		stain.position = center + Vector3(rng.randf_range(-1.2, 1.2), 0.01, rng.randf_range(-1.2, 1.2))
		stain.rotation.y = rng.randf() * TAU
		parent.add_child(stain)

	var walls: Array[Vector2i] = []
	for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
		if String(grid[z + d.y])[x + d.x] == "#":
			walls.append(d)

	# Dead end: a broken specimen tank against the back wall.
	if walls.size() == 3 and String(grid[z])[x] == ".":
		var open := Vector2i.ZERO
		for d in [Vector2i(0, -1), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(1, 0)]:
			if not walls.has(d):
				open = d
		var back := -Vector3(open.x, 0, open.y)
		_tank(parent, center + back * 1.25, rng)
		return

	# Occasional wall sign for atmosphere.
	if walls.size() > 0 and rng.randf() < 0.12:
		var d: Vector2i = walls[rng.randi() % walls.size()]
		var n := Vector3(d.x, 0, d.y)
		var label := Label3D.new()
		label.text = SIGNS[rng.randi() % SIGNS.size()]
		label.font_size = 48
		label.pixel_size = 0.006
		label.modulate = Color(0.9, 0.35, 0.3) if rng.randf() < 0.5 else Color(0.85, 0.8, 0.6)
		label.position = center + n * (cell / 2.0 - 0.02) + Vector3(0, 2.2, 0)
		label.rotation.y = atan2(-n.x, -n.z)
		parent.add_child(label)


static func _tank(parent: Node3D, pos: Vector3, rng: RandomNumberGenerator) -> void:
	var root := Node3D.new()
	root.position = pos
	parent.add_child(root)
	var base := MeshInstance3D.new()
	var cyl := CylinderMesh.new()
	cyl.top_radius = 0.7
	cyl.bottom_radius = 0.7
	cyl.height = 0.3
	base.mesh = cyl
	base.material_override = mat("metal")
	base.position.y = 0.15
	root.add_child(base)
	var liquid := MeshInstance3D.new()
	var lc := CylinderMesh.new()
	lc.top_radius = 0.55
	lc.bottom_radius = 0.55
	lc.height = rng.randf_range(0.3, 1.6)
	liquid.mesh = lc
	liquid.material_override = mat("liquid")
	liquid.position.y = 0.3 + lc.height / 2.0
	root.add_child(liquid)
	var glass := MeshInstance3D.new()
	var gc := CylinderMesh.new()
	gc.top_radius = 0.6
	gc.bottom_radius = 0.6
	gc.height = 2.4
	glass.mesh = gc
	glass.material_override = mat("glass")
	glass.position.y = 1.5
	root.add_child(glass)
	var glow := OmniLight3D.new()
	glow.light_color = Color(0.2, 1.0, 0.5)
	glow.light_energy = 0.8
	glow.omni_range = 4.0
	glow.position.y = 1.0
	root.add_child(glow)
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var cs := CylinderShape3D.new()
	cs.radius = 0.65
	cs.height = 2.8
	shape.shape = cs
	shape.position.y = 1.4
	body.add_child(shape)
	root.add_child(body)
