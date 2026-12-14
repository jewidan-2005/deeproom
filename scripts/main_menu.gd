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
const DifficultyPanel = preload("res://scripts/ui/difficulty_panel.gd")
const LOGO_IMAGE = preload("res://deep_room_screen_transparent.png")
const CRT_OVERLAY = preload("res://shaders/crt_overlay.gdshader")
const MenuBackdrop = preload("res://scripts/ui/menu_backdrop.gd")

const INTRO_SCENE := "res://scenes/intro.tscn"   # Part I of the story, then the game

var _buttons: Array[Button] = []
var _confirm: Control
var _settings: Control
var _instructions: Control
var _difficulty: Control
var _fade: ColorRect
var _best: Label
var _busy := false


func _ready() -> void:
	theme = UI.theme()
	get_tree().paused = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_build()
	_buttons[0].grab_focus()
	Music.set_level(Music.MENU_LEVEL, 1.2)   # theme song at 80 %
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 0.0, 0.6)


func _build() -> void:
	# Live 3D lab corridor behind the menu (see menu_backdrop.gd).
	add_child(MenuBackdrop.new())
	var shade := ColorRect.new()
	shade.set_anchors_preset(Control.PRESET_FULL_RECT)
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade_mat := ShaderMaterial.new()
	shade_mat.shader = CRT_OVERLAY
	shade.material = shade_mat
	add_child(shade)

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
	title_row.add_child(_make_logo())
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

	# Right side is left open: the live 3D corridor (menu_backdrop.gd) shows there.
	var right := Control.new()
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	right.mouse_filter = Control.MOUSE_FILTER_IGNORE
	root.add_child(right)

	# --- Overlays (added last so they draw on top) --------------------------
	_instructions = InstructionsPanel.new()
	_difficulty = DifficultyPanel.new()
	add_child(_difficulty)
	_difficulty.closed.connect(_restore_focus)
	_difficulty.chosen.connect(_start_with)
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


## Team logo (security-camera artwork). The PNG has wide transparent margins,
## so only the visible artwork region is shown.
func _make_logo() -> TextureRect:
	var atlas := AtlasTexture.new()
	atlas.atlas = LOGO_IMAGE
	atlas.region = Rect2(930, 446, 716, 555)
	var logo := TextureRect.new()
	logo.texture = atlas
	logo.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	logo.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	logo.custom_minimum_size = Vector2(200, 155)
	logo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return logo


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
	if not _busy:
		_difficulty.open()   # pick Normal / Hard / Survival first


func _start_with(difficulty_id: String) -> void:
	if _busy:
		return
	_busy = true
	_set_buttons_enabled(false)  # error prevention: no double start
	GameState.new_game()
	GameState.difficulty = difficulty_id
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.5)
	await tw.finished
	get_tree().change_scene_to_file(INTRO_SCENE)


func _on_instructions() -> void:
	_instructions.open()


func _on_settings() -> void:
	_settings.open()


func _on_exit() -> void:
	_confirm.ask("EXIT GAME?", "Close DeepRoom and return to your desktop?", "EXIT", func():
		Music.quit_game()
	)

