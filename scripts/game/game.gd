extends Node3D
## Game controller for one floor. Builds the level from GameState.level, wires
## the player, creatures, pickups and UI, and runs the rules:
##   keycard -> exit door -> next floor ... final floor: hold E at the emergency
##   phone to call for help, which plays the ending cutscene.
## It also plays the role of John, the operator in the camera room, who guides
## Ryan (the player) over the radio.

const UI = preload("res://scripts/ui/ui_theme.gd")
const LevelData = preload("res://scripts/game/level_data.gd")
const Builder = preload("res://scripts/game/level_builder.gd")
const Player = preload("res://scripts/game/player.gd")
const Monster = preload("res://scripts/game/monster.gd")
const Pickup = preload("res://scripts/game/pickup.gd")
const Hud = preload("res://scripts/game/hud.gd")
const PauseMenu = preload("res://scripts/game/pause_menu.gd")
const EndScreen = preload("res://scripts/game/end_screen.gd")
const ConfirmBox = preload("res://scripts/ui/confirm_box.gd")
const SettingsPanel = preload("res://scripts/ui/settings_panel.gd")
const StoryPlayer = preload("res://scripts/ui/story_player.gd")
const Story = preload("res://scripts/game/story.gd")

const MAIN_MENU := "res://scenes/main_menu.tscn"
const CELL := 4.0
const WALL_H := 3.5
const CALL_TIME := 3.5          # seconds to hold E at the emergency phone
const DOOR_RANGE := 3.0

enum Mode { PLAYING, CCTV, TRANSITION, OVER }

var mode: Mode = Mode.PLAYING
var data: Dictionary
var grid: Array = []
var grid_w := 0
var grid_h := 0
var floor_name := ""
var is_final := false

var player          # player.gd
var hud             # hud.gd
var pause_menu      # pause_menu.gd
var end_screen      # end_screen.gd
var monsters: Array = []
var spawn_pos := Vector3.ZERO
var spawn_yaw := 0.0
var door_pos := Vector3.ZERO
var keycard_pos := Vector3.ZERO
var has_keycard := false
var floor_time := 0.0
var calling := 0.0

var _door_lamp: StandardMaterial3D
var _door_light: OmniLight3D
var _cctv_cam: Camera3D
var _hum: AudioStreamPlayer
var _cooldowns: Dictionary = {}
var _director_t := 0.0
var _heart_t := 0.0
var _keycard_time := 0.0
var _cctv_explained := false
var _ring_t := 0.0
var _menus: CanvasLayer
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	get_tree().paused = false
	_rng.randomize()
	data = LevelData.get_level(GameState.level)
	grid = data["map"]
	grid_h = grid.size()
	grid_w = String(grid[0]).length()
	floor_name = data["floor"]
	is_final = data["final"]

	_setup_environment()
	var built: Dictionary = Builder.build(self, grid, GameState.level, CELL, WALL_H)
	# Difficulty: dim the ceiling lamps (the flicker script keeps its own base).
	var lamp_mult := float(GameState.diff()["lamps"])
	for n in get_node("Level").get_children():
		if n is OmniLight3D and n.get_script() != null:
			n._base *= lamp_mult
			n.light_energy = n._base
	door_pos = built["door_pos"]
	_door_lamp = built["door_lamp"]
	_door_light = built["door_light"]

	player = Player.new()
	add_child(player)
	player.noise.connect(_on_player_noise)
	_spawn_entities()
	player.respawn(spawn_pos, spawn_yaw)
	_setup_cctv()
	_setup_ui()

	_hum = AudioStreamPlayer.new()
	_hum.stream = Sfx.get_stream("hum")
	_hum.volume_db = -22.0
	add_child(_hum)
	_hum.play()
	Music.set_level(Music.GAME_LEVEL, 1.5)   # theme song at 15 % while playing

	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	hud.fade_to(0.0, 0.8)
	hud.banner(floor_name, "%s  -  Level %d of %d" % [data["wing"], GameState.level, GameState.TOTAL_LEVELS])
	# John's floor briefing: clips floor3_01.., floor2_01.., floor1_01..
	var floor_no := GameState.TOTAL_LEVELS + 1 - GameState.level
	var intro: Array = data["intro"]
	for i in intro.size():
		hud.radio_say(intro[i], false, "JOHN", "floor%d_%02d" % [floor_no, i + 1])


# --- Setup ------------------------------------------------------------------
func _setup_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.01, 0.015, 0.012)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.3, 0.4, 0.35)
	env.ambient_light_energy = float(GameState.diff()["ambient"])
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.02, 0.04, 0.03)
	env.fog_density = float(GameState.diff()["fog"])
	env.glow_enabled = true
	env.glow_intensity = 0.6
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _spawn_entities() -> void:
	var variant := 0
	# Every time a floor loads, its creatures are drawn at random from the whole
	# pool WITHOUT repeats, so no two creatures on a floor are the same kind.
	var kinds: Array = Monster.KINDS.keys()
	kinds.shuffle()
	for z in grid_h:
		var row: String = grid[z]
		for x in grid_w:
			var ch := row[x]
			var pos := cell_to_world(Vector2i(x, z))
			match ch:
				"S":
					spawn_pos = pos
					var d := _first_open_dir(x, z)
					spawn_yaw = atan2(-float(d.x), -float(d.y))
				"K":
					keycard_pos = pos
					_add_pickup("keycard", pos)
				"o":
					_add_pickup("sample", pos)
				"H":
					_add_pickup("medkit", pos)
				"M":
					var m = Monster.new()
					m.position = pos
					m.setup(self, player, GameState.level, kinds[variant % kinds.size()])
					add_child(m)
					m.caught_player.connect(_on_caught)
					monsters.append(m)
					variant += 1


func _add_pickup(kind: String, pos: Vector3) -> void:
	var p = Pickup.new()
	p.setup(kind)
	p.position = pos
	add_child(p)
	p.collected.connect(_on_pickup)


func _setup_cctv() -> void:
	_cctv_cam = Camera3D.new()
	_cctv_cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var vp := get_viewport().get_visible_rect().size
	var aspect := vp.x / maxf(vp.y, 1.0)
	_cctv_cam.size = maxf(grid_h * CELL, grid_w * CELL / aspect) * 1.3
	_cctv_cam.position = Vector3(grid_w * CELL / 2.0, 40.0, grid_h * CELL / 2.0 + 2.0)
	_cctv_cam.rotation_degrees = Vector3(-90, 0, 0)
	_cctv_cam.far = 120.0
	_cctv_cam.cull_mask = 0xFFFFF & ~2      # hide the ceiling layer
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.0, 0.0, 0.0)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.85, 0.75)
	env.ambient_light_energy = 1.1
	_cctv_cam.environment = env
	add_child(_cctv_cam)


func _setup_ui() -> void:
	hud = Hud.new()
	add_child(hud)
	hud.set_floor(floor_name, data["wing"], GameState.level, GameState.TOTAL_LEVELS)
	hud.set_score(GameState.score, true)
	hud.set_lives(GameState.lives, GameState.MAX_LIVES)
	hud.set_keycard(false)
	hud.set_objective("Find the %s KEYCARD" % ("phone-room" if is_final else "floor"))
	hud.set_time(GameState.elapsed)
	hud.pause_pressed.connect(func(): pause_menu.open_menu())
	GameState.score_changed.connect(hud.set_score)
	GameState.lives_changed.connect(func(v: int): hud.set_lives(v, GameState.MAX_LIVES))

	var menus := CanvasLayer.new()
	_menus = menus
	menus.layer = 20
	menus.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(menus)
	pause_menu = PauseMenu.new()
	end_screen = EndScreen.new()
	var settings = SettingsPanel.new()
	var confirm = ConfirmBox.new()
	# Order matters: later children draw on top and receive ESC first.
	menus.add_child(pause_menu)
	menus.add_child(end_screen)
	menus.add_child(settings)
	menus.add_child(confirm)
	pause_menu.setup(self, confirm, settings)
	end_screen.setup(self, confirm)


# --- Grid helpers (also used by the creatures' path-finding) ----------------
func cell_to_world(c: Vector2i) -> Vector3:
	return Vector3(c.x * CELL + CELL / 2.0, 0.05, c.y * CELL + CELL / 2.0)


func world_to_cell(p: Vector3) -> Vector2i:
	return Vector2i(clampi(int(floor(p.x / CELL)), 0, grid_w - 1), clampi(int(floor(p.z / CELL)), 0, grid_h - 1))


func is_walkable(c: Vector2i) -> bool:
	if c.x < 0 or c.y < 0 or c.x >= grid_w or c.y >= grid_h:
		return false
	var ch := String(grid[c.y])[c.x]
	return ch != "#" and ch != "D"


func _first_open_dir(x: int, z: int) -> Vector2i:
	for d in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(-1, 0), Vector2i(0, -1)]:
		if is_walkable(Vector2i(x, z) + d):
			return d
	return Vector2i(0, 1)


## Breadth-first search on the grid. Returns the list of cells from `from` to `to`.
func find_path(from: Vector2i, to: Vector2i) -> Array:
	if not is_walkable(to) or not is_walkable(from):
		return []
	var came := {from: from}
	var queue: Array[Vector2i] = [from]
	var dirs := [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]
	while not queue.is_empty():
		var cur: Vector2i = queue.pop_front()
		if cur == to:
			break
		for d in dirs:
			var n: Vector2i = cur + d
			if is_walkable(n) and not came.has(n):
				came[n] = cur
				queue.append(n)
	if not came.has(to):
		return []
	var path: Array = [to]
	var c: Vector2i = to
	while c != from:
		c = came[c]
		path.push_front(c)
	return path


func random_open_point() -> Vector3:
	for i in 40:
		var c := Vector2i(_rng.randi_range(1, grid_w - 2), _rng.randi_range(1, grid_h - 2))
		if is_walkable(c):
			return cell_to_world(c)
	return spawn_pos


# --- Main loop --------------------------------------------------------------
func _process(delta: float) -> void:
	if mode == Mode.PLAYING or mode == Mode.CCTV:
		floor_time += delta
		GameState.elapsed += delta
		hud.set_time(GameState.elapsed)
		hud.set_stamina(player.stamina, player.exhausted)
		hud.set_battery(player.battery, player.flashlight_on)
		_update_threat(delta)
		_director_t -= delta
		if _director_t <= 0.0:
			_director_t = 0.5
			_operator_director()
	if mode == Mode.PLAYING:
		_update_door(delta)


func _unhandled_input(event: InputEvent) -> void:
	if get_tree().paused:
		return
	if event.is_action_pressed("toggle_cameras"):
		get_viewport().set_input_as_handled()
		toggle_cctv()
	elif event is InputEventMouseButton and event.pressed and mode == Mode.PLAYING:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _notification(what: int) -> void:
	# User control + error prevention: never keep playing in the background.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and pause_menu != null and not get_tree().paused:
		pause_menu.open_menu()


# --- Door / objective -------------------------------------------------------
func _update_door(delta: float) -> void:
	var to_door := Vector2(door_pos.x - player.global_position.x, door_pos.z - player.global_position.z).length()
	if to_door > DOOR_RANGE:
		hud.hide_prompt()
		calling = maxf(0.0, calling - delta * 2.0)
		return

	if not has_keycard:
		hud.show_prompt("LOCKED  -  find the KEYCARD first", UI.DANGER)
		if Input.is_action_just_pressed("interact"):
			Sfx.play("denied", 1.0, -4.0)
			hud.toast("ACCESS DENIED - KEYCARD REQUIRED", UI.DANGER)
			if _cool("locked", 8.0):
				hud.radio_say("That door won't open without the keycard. Check the cameras if you're lost.", false, "JOHN", "door_locked")
		return

	if not is_final:
		hud.show_prompt("[E]  OPEN STAIRWELL DOOR", UI.ACCENT)
		if Input.is_action_just_pressed("interact"):
			_floor_cleared()
		return

	# Final floor: hold E at the emergency phone. Progress bar + ringing tone =
	# continuous feedback; letting go slowly drains it instead of resetting.
	if Input.is_action_pressed("interact"):
		calling += delta
		_ring_t -= delta
		if _ring_t <= 0.0:
			_ring_t = 1.2
			Sfx.play("ring", 1.0, -6.0)
		if calling >= CALL_TIME:
			_win()
			return
		hud.show_prompt("CALLING EMERGENCY SERVICES...  %d%%" % int(calling / CALL_TIME * 100.0), UI.ACCENT)
	else:
		_ring_t = 0.0
		calling = maxf(0.0, calling - delta * 0.7)
		hud.show_prompt("HOLD [E]  TO CALL FOR HELP", UI.ACCENT)
	hud.set_transmit(calling / CALL_TIME)


func _on_pickup(p: Node) -> void:
	match p.kind:
		"keycard":
			has_keycard = true
			_keycard_time = floor_time
			GameState.add_score(250)
			Sfx.play("keycard")
			hud.toast("+%d  KEYCARD ACQUIRED" % _pts(250), UI.INFO)
			hud.set_keycard(true)
			hud.set_objective("Reach the %s" % ("EMERGENCY PHONE" if is_final else "STAIRWELL door"))
			_door_lamp.albedo_color = Color(0.2, 1, 0.4)
			_door_lamp.emission = Color(0.2, 1, 0.4)
			_door_light.light_color = Color(0.2, 1, 0.4)
			if is_final:
				hud.radio_say("You've got the card, Ryan! The booth is open - now get to the emergency phone.", true, "JOHN", "card_phone")
			else:
				hud.radio_say("You've got the card, Ryan! The light just turned green - now get to the stairwell door.", true, "JOHN", "card_door")
		"medkit":
			if GameState.gain_life():
				Sfx.play("medkit")
				hud.toast("+1 LIFE", UI.DANGER)
			else:
				GameState.add_score(50)
				Sfx.play("pickup")
				hud.toast("+%d  MED-KIT (lives full)" % _pts(50), UI.ACCENT)
		_:
			GameState.samples += 1
			GameState.add_score(100)
			Sfx.play("pickup", _rng.randf_range(0.95, 1.1))
			hud.toast("+%d  SAMPLE" % _pts(100), UI.ACCENT)


func _floor_cleared() -> void:
	mode = Mode.TRANSITION
	player.controls_enabled = false
	hud.hide_prompt()
	Sfx.play("door")
	var bonus := int(maxf(0.0, 240.0 - floor_time)) * 2
	GameState.add_score(500 + bonus)
	hud.banner("FLOOR CLEARED", "+%d floor bonus     +%d speed bonus" % [_pts(500), _pts(bonus)], UI.ACCENT, 1.6)
	hud.radio_say("Good, you're through. Heading down...", true, "JOHN", "floor_clear")
	await get_tree().create_timer(2.2).timeout
	await hud.fade_to(1.0, 0.6)
	GameState.level += 1
	get_tree().reload_current_scene()


func _win() -> void:
	mode = Mode.OVER
	player.controls_enabled = false
	hud.hide_prompt()
	_exit_cctv_view()
	GameState.add_score(1000 + GameState.lives * 250)
	Sfx.play("win")
	hud.banner("HELP IS COMING", "+%d escape bonus   +%d for lives left" % [_pts(1000), _pts(GameState.lives * 250)], UI.ACCENT, 1.6)
	var said: float = hud.radio_say("They picked up? Ryan... you did it. Stay on the line.", true, "JOHN", "phone_answered")
	await get_tree().create_timer(maxf(2.6, said - 0.6)).timeout   # let John finish
	Voice.stop_radio()
	# ENDING cutscene: the call, the rescue, the quarantine.
	get_tree().paused = true
	hud.set_gameplay_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Music.set_level(Music.STORY_LEVEL, 1.5)
	var ending := StoryPlayer.new()
	_menus.add_child(ending)
	_menus.move_child(ending, 0)   # under the end screen / confirm dialog
	ending.play(Story.ENDING)
	await ending.finished
	ending.queue_free()
	_finish(true)


func _game_over() -> void:
	mode = Mode.OVER
	player.controls_enabled = false
	_exit_cctv_view()
	Sfx.play("lose")
	hud.banner("SIGNAL LOST", "", UI.DANGER, 1.5)
	var said: float = hud.radio_say("Ryan? ...Ryan! Answer me! ...", true, "JOHN", "game_over")
	await get_tree().create_timer(maxf(2.4, said - 0.6)).timeout
	_finish(false)


func _finish(won: bool) -> void:
	Voice.stop_radio()
	hud.set_gameplay_visible(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().paused = true
	end_screen.show_result(won, floor_name)


# --- Danger -----------------------------------------------------------------
func _on_caught(_m: Node) -> void:
	if mode != Mode.PLAYING and mode != Mode.CCTV:
		return
	if player.invulnerable > 0.0:
		return
	Sfx.play("hurt")
	hud.damage_flash()
	player.hit()
	for m in monsters:
		m.stun(3.0)
	var left: int = GameState.lose_life()
	if left <= 0:
		_game_over()
		return
	mode = Mode.TRANSITION
	player.controls_enabled = false
	_exit_cctv_view()
	hud.toast("CAUGHT!   -1 LIFE   (%d left)" % left, UI.DANGER)
	hud.radio_say("Ryan! ...Okay, you're still breathing. Get back up - try another route.", true, "JOHN", "caught")
	await get_tree().create_timer(0.9).timeout
	await hud.fade_to(1.0, 0.35)
	player.respawn(spawn_pos, spawn_yaw)
	for m in monsters:
		if m.global_position.distance_to(spawn_pos) < 12.0:
			m.reset_to_spawn()
	await hud.fade_to(0.0, 0.5)
	if mode == Mode.TRANSITION:
		mode = Mode.PLAYING
		player.controls_enabled = true


func _on_player_noise(pos: Vector3, radius: float) -> void:
	for m in monsters:
		m.hear(pos, radius)


func _update_threat(delta: float) -> void:
	var nearest := INF
	var hunted := false
	for m in monsters:
		nearest = minf(nearest, _dist(m.global_position))
		if m.state == Monster.State.CHASE:
			hunted = true
	var level := 0
	if hunted:
		level = 2
	elif nearest < 12.0:
		level = 1
	hud.set_threat(level)
	if level > 0:
		_heart_t -= delta
		if _heart_t <= 0.0:
			_heart_t = 0.45 if hunted else 0.95
			Sfx.play("heartbeat", 1.0, -2.0 if hunted else -9.0)


# --- Security cameras (John's view) ----------------------------------------
func toggle_cctv() -> void:
	if mode == Mode.PLAYING:
		mode = Mode.CCTV
		player.controls_enabled = false
		_cctv_cam.current = true
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		hud.set_cctv(true)
		Sfx.play("radio", 1.3, -6.0)
		if not _cctv_explained:
			_cctv_explained = true
			hud.radio_say("This is what I see. Red dots are creatures - if one pulses, it's hunting. Press Tab to go back.", false, "JOHN", "cams_explain")
	elif mode == Mode.CCTV:
		_exit_cctv_view()
		mode = Mode.PLAYING
		player.controls_enabled = true
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		Sfx.play("radio", 0.8, -8.0)


func _exit_cctv_view() -> void:
	if player.camera:
		player.camera.current = true
	hud.set_cctv(false)


# --- Pause hooks (called by pause_menu.gd) ---------------------------------
func can_pause() -> bool:
	return mode == Mode.PLAYING or mode == Mode.CCTV


func on_pause_changed(paused: bool) -> void:
	if paused:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_hum.stream_paused = true
	else:
		_hum.stream_paused = false
		if mode == Mode.PLAYING:
			Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func restart_run() -> void:
	get_tree().paused = false
	GameState.new_game()
	get_tree().reload_current_scene()


func go_to_main_menu() -> void:
	get_tree().paused = false
	get_tree().change_scene_to_file(MAIN_MENU)


# --- John, the operator: context-aware radio hints --------------------------
func _operator_director() -> void:
	var nearest = null
	var nearest_d := INF
	var hunted := false
	for m in monsters:
		var d := _dist(m.global_position)
		if d < nearest_d:
			nearest_d = d
			nearest = m
		if m.state == Monster.State.CHASE:
			hunted = true

	if hunted and _cool("hunted", 12.0):
		var lines := ["It's seen you - run! Break its line of sight!", "Ryan, behind you! Move, move!", "It's on you! Get around a corner!"]
		var pick := _rng.randi() % lines.size()
		hud.radio_say(lines[pick], true, "JOHN", "hunted_%d" % (pick + 1))
		return
	if not Settings.operator_hints:
		return
	if nearest != null and nearest_d < 11.0 and not hunted and _cool("near", 14.0):
		var k := _dir_key(nearest.global_position)
		hud.radio_say("Careful... something's moving %s. Stay quiet." % DIR_PHRASE[k], false, "JOHN", "near_" + k)
	elif player.sprinting and nearest_d < 16.0 and _cool("sprint", 20.0):
		hud.radio_say("Don't run! They can hear your footsteps.", false, "JOHN", "sprint_warning")
	elif player.battery < 0.2 and player.flashlight_on and _cool("battery", 30.0):
		hud.radio_say("Your flashlight is dying. Switch it off for a bit - it recharges.", false, "JOHN", "battery_low")
	elif not has_keycard and floor_time > 40.0 and _cool("keyhint", 35.0):
		var kk := _dir_key(keycard_pos)
		hud.radio_say("The keycard is %s." % DIR_PHRASE[kk], false, "JOHN", "keycard_" + kk)
	elif has_keycard and floor_time - _keycard_time > 30.0 and _cool("doorhint", 35.0):
		var ek := _dir_key(door_pos)
		hud.radio_say("The exit is %s." % DIR_PHRASE[ek], false, "JOHN", "exit_" + ek)


## Points actually awarded after the difficulty multiplier (for honest feedback).
func _pts(base: int) -> int:
	return int(round(base * float(GameState.diff()["score_mult"])))


func _dist(p: Vector3) -> float:
	return Vector2(p.x - player.global_position.x, p.z - player.global_position.z).length()


## Direction of `target` relative to where Ryan is facing, as one of the four
## recorded voice variants: ahead / behind / left / right.
const DIR_PHRASE := {"ahead": "ahead of you", "behind": "behind you", "left": "to your left", "right": "to your right"}


func _dir_key(target: Vector3) -> String:
	var to: Vector3 = target - player.global_position
	to.y = 0.0
	var fwd: Vector3 = -player.global_transform.basis.z
	fwd.y = 0.0
	if to.length() < 0.1 or fwd.length() < 0.1:
		return "ahead"
	var ang := rad_to_deg(fwd.normalized().signed_angle_to(to.normalized(), Vector3.UP))
	if absf(ang) < 45.0:
		return "ahead"
	if absf(ang) > 135.0:
		return "behind"
	return "left" if ang > 0.0 else "right"


func _cool(key: String, seconds: float) -> bool:
	var now := Time.get_ticks_msec() / 1000.0
	if float(_cooldowns.get(key, 0.0)) > now:
		return false
	_cooldowns[key] = now + seconds
	return true


func _exit_tree() -> void:
	Voice.stop_all()   # never leave a radio line hanging (and the music ducked)
	# Stop the looping ambience cleanly so nothing is left playing on quit.
	if _hum:
		_hum.stop()
		_hum.stream = null
