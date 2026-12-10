extends Control
## Main menu: title + logo, Start / Instructions / Settings / Exit.
## HCI notes:
##  - Visibility: best score and keyboard hint shown in the footer.
##  - Feedback: hover/click sounds, button pop, fade transition on start.
##  - Error prevention: Exit asks for confirmation; buttons lock after Start
##    so a double-click can't start two games.
##  - User control: full mouse AND keyboard navigation (arrows + Enter, ESC).

const UI = preload("res://scripts/ui/ui_theme.gd")
const ConfirmBox = preload("res://scripts/ui/confirm_box.gd")
const SettingsPanel = preload("res://scripts/ui/settings_panel.gd")
const InstructionsPanel = preload("res://scripts/ui/instructions_panel.gd")
const Logo = preload("res://scripts/ui/logo.gd")
const BG_SHADER = preload("res://shaders/menu_bg.gdshader")

const GAME_SCENE := "res://scenes/game.tscn"

var _buttons: Array[Button] = []
var _confirm: Control
var _settings: Control
var _instructions: Control
var _fade: ColorRect
var _best: Label
var _busy := false
var _hum: AudioStreamPlayer


func _ready() -> void:
	theme = UI.theme()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()
	_buttons[0].grab_focus()
	_hum = AudioStreamPlayer.new()
	_hum.stream = Sfx.get_stream("hum")
	_hum.volume_db = -20.0
	add_child(_hum)
	_hum.play()
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 0.6)


func _build() -> void:
	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	var mat := ShaderMaterial.new()
	mat.shader = BG_SHADER
	bg.material = mat
	add_child(bg)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 64)
	add_child(margin)

	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 48)
	margin.add_child(root)

	# --- Left column: identity + actions -----------------------------------
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 10)
	left.alignment = BoxContainer.ALIGNMENT_CENTER
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	root.add_child(left)

	var title_row := HBoxContainer.new()
	title_row.add_theme_constant_override("separation", 18)
	left.add_child(title_row)
	title_row.add_child(Logo.new())
	var title_col := VBoxContainer.new()
	title_col.alignment = BoxContainer.ALIGNMENT_CENTER
	title_row.add_child(title_col)
	var title := UI.make_label("DEEPROOM", 86, UI.ACCENT)
	UI.outline(title, 10, Color("03140b"))
	title_col.add_child(title)
	title_col.add_child(UI.make_label("Three floors. One radio. Don't lose the signal.", 20, UI.TEXT_DIM))

	var spacer := Control.new()
	spacer.custom_minimum_size = Vector2(0, 26)
	left.add_child(spacer)

	var items := [
		["START GAME", _on_start],
		["INSTRUCTIONS", _on_instructions],
		["SETTINGS", _on_settings],
		["EXIT GAME", _on_exit],
	]
	for item in items:
		var b := UI.make_button(item[0], 340)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(item[1])
		left.add_child(b)
		_buttons.append(b)
	UI.style_danger(_buttons[3])

	var spacer2 := Control.new()
	spacer2.custom_minimum_size = Vector2(0, 18)
	left.add_child(spacer2)
	_best = UI.make_label("BEST SCORE  %06d" % Settings.best_score, 18, UI.WARN)
	left.add_child(_best)
	left.add_child(UI.make_label("Mouse, or Arrow keys + Enter to choose  ·  ESC closes windows", 16, UI.TEXT_DIM))

	# --- Right column: wall of "security monitors" -------------------------
	var right := VBoxContainer.new()
	right.alignment = BoxContainer.ALIGNMENT_CENTER
	right.add_theme_constant_override("separation", 14)
	root.add_child(right)
	var feeds := [
		["CAM 3-A  ·  RESEARCH WING", "MOTION DETECTED"],
		["CAM 2-C  ·  CONTAINMENT", "SIGNAL LOST"],
		["CAM 1-G  ·  MAIN GATE", "DOOR SEALED"],
	]
	for i in feeds.size():
		right.add_child(_make_feed(feeds[i][0], feeds[i][1], float(i) * 3.7))

	right.add_child(UI.make_label("v1.0  ·  HCI Final Project  ·  Godot 4", 14, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT))

	# --- Overlays (added last so they draw on top) --------------------------
	_instructions = InstructionsPanel.new()
	_settings = SettingsPanel.new()
	_confirm = ConfirmBox.new()
	for o in [_instructions, _settings, _confirm]:
		add_child(o)
		o.closed.connect(_restore_focus)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)


func _make_feed(cam_name: String, status: String, seed_value: float) -> Control:
	var frame := PanelContainer.new()
	frame.add_theme_stylebox_override("panel", UI.box(Color("050806"), UI.ACCENT_DIM, 2, 6, 0, 0))
	frame.custom_minimum_size = Vector2(380, 150)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var noise := ColorRect.new()
	var mat := ShaderMaterial.new()
	mat.shader = BG_SHADER
	mat.set_shader_parameter("seed", seed_value)
	mat.set_shader_parameter("intensity", 1.6)
	noise.material = mat
	noise.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(noise)
	var box := VBoxContainer.new()
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.add_child(box)
	var head := UI.make_label("  " + cam_name, 15, UI.ACCENT)
	UI.outline(head, 4)
	box.add_child(head)
	var mid := UI.make_label(status, 22, UI.DANGER if status != "DOOR SEALED" else UI.WARN, HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(mid, 5)
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	box.add_child(mid)
	return frame


func _unhandled_input(event: InputEvent) -> void:
	# ESC on the bare main menu = "I want to leave" -> ask first.
	if not _busy and event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		_on_exit()


func _set_buttons_enabled(on: bool) -> void:
	for b in _buttons:
		b.disabled = not on


func _restore_focus() -> void:
	if not _busy:
		_buttons[0].grab_focus()


# --- Actions ----------------------------------------------------------------
func _on_start() -> void:
	if _busy:
		return
	_busy = true
	_set_buttons_enabled(false)  # error prevention: no double start
	GameState.new_game()
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.5)
	tw.parallel().tween_property(_hum, "volume_db", -60.0, 0.5)
	await tw.finished
	get_tree().change_scene_to_file(GAME_SCENE)


func _on_instructions() -> void:
	_instructions.open()


func _on_settings() -> void:
	_settings.open()


func _on_exit() -> void:
	_confirm.ask("EXIT GAME?", "Close DeepRoom and return to your desktop?", "EXIT", func():
		get_tree().quit()
	)


func _exit_tree() -> void:
	# Stop the looping ambience cleanly so nothing is left playing on quit.
	if _hum:
		_hum.stop()
		_hum.stream = null
