extends Node
## Autoload "Settings": player preferences (saved to disk) and the input map.
## HCI: User control - every preference applies instantly and is remembered.

signal changed

const PATH := "user://deeproom_settings.cfg"

var master_volume: float = 0.8
var mouse_sensitivity: float = 1.0
var fullscreen: bool = false
var head_bob: bool = true
var operator_hints: bool = true
var best_score: int = 0
var last_difficulty: String = "normal"   # pre-selected in the difficulty picker


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_register_inputs()
	load_settings()
	apply()


# --- Input map --------------------------------------------------------------
# Registered in code so the bindings are documented in one readable place.
func _register_inputs() -> void:
	_bind("move_forward", [KEY_W, KEY_UP])
	_bind("move_back", [KEY_S, KEY_DOWN])
	_bind("move_left", [KEY_A, KEY_LEFT])
	_bind("move_right", [KEY_D, KEY_RIGHT])
	_bind("sprint", [KEY_SHIFT])
	_bind("interact", [KEY_E])
	_bind("flashlight", [KEY_F])
	_bind("toggle_cameras", [KEY_TAB, KEY_C])
	_bind("pause", [KEY_ESCAPE, KEY_P])


func _bind(action: StringName, keys: Array) -> void:
	if InputMap.has_action(action):
		InputMap.action_erase_events(action)
	else:
		InputMap.add_action(action)
	for k in keys:
		var ev := InputEventKey.new()
		ev.physical_keycode = k
		InputMap.action_add_event(action, ev)


# --- Persistence ------------------------------------------------------------
func load_settings() -> void:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) != OK:
		return
	master_volume = float(cfg.get_value("audio", "master_volume", master_volume))
	mouse_sensitivity = float(cfg.get_value("controls", "mouse_sensitivity", mouse_sensitivity))
	fullscreen = bool(cfg.get_value("video", "fullscreen", fullscreen))
	head_bob = bool(cfg.get_value("video", "head_bob", head_bob))
	operator_hints = bool(cfg.get_value("gameplay", "operator_hints", operator_hints))
	best_score = int(cfg.get_value("records", "best_score", best_score))
	last_difficulty = str(cfg.get_value("gameplay", "last_difficulty", last_difficulty))


func save_settings() -> void:
	var cfg := ConfigFile.new()
	cfg.set_value("audio", "master_volume", master_volume)
	cfg.set_value("controls", "mouse_sensitivity", mouse_sensitivity)
	cfg.set_value("video", "fullscreen", fullscreen)
	cfg.set_value("video", "head_bob", head_bob)
	cfg.set_value("gameplay", "operator_hints", operator_hints)
	cfg.set_value("records", "best_score", best_score)
	cfg.set_value("gameplay", "last_difficulty", last_difficulty)
	cfg.save(PATH)


func reset_defaults() -> void:
	master_volume = 0.8
	mouse_sensitivity = 1.0
	fullscreen = false
	head_bob = true
	operator_hints = true
	apply()


## Returns true when the score is a new record (and stores it).
func submit_score(score: int) -> bool:
	if score > best_score:
		best_score = score
		save_settings()
		return true
	return false


func apply() -> void:
	var bus := AudioServer.get_bus_index("Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(master_volume, 0.0001)))
	AudioServer.set_bus_mute(bus, master_volume <= 0.001)
	if DisplayServer.get_name() != "headless":
		var mode: DisplayServer.WindowMode = DisplayServer.WINDOW_MODE_WINDOWED
		if fullscreen:
			mode = DisplayServer.WINDOW_MODE_FULLSCREEN
		var current := DisplayServer.window_get_mode()
		var is_full := current == DisplayServer.WINDOW_MODE_FULLSCREEN or current == DisplayServer.WINDOW_MODE_EXCLUSIVE_FULLSCREEN
		if is_full != fullscreen:
			DisplayServer.window_set_mode(mode)
	changed.emit()
