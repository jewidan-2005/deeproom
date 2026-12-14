extends "res://scripts/ui/overlay.gd"
## Difficulty picker shown after "Start Game": three side-by-side cards that
## spell out, in plain words, what changes in each mode.
## HCI: Visibility (every consequence is listed before choosing), Consistency
## (same green / amber / red meaning as the rest of the UI), User control
## (ESC or Back returns to the menu; the last choice is pre-selected).

signal chosen(difficulty_id: String)

# Human-readable summary of each preset in GameState.DIFFICULTIES.
const SUMMARY := {
	"normal": [
		["Creatures spot you", "Standard range"],
		["Flashlight battery", "80 s  (recharges in 40 s)"],
		["Stamina", "Sprint ~3.5 s, recovers fast"],
		["Lighting", "Dim"],
		["Score", "x1"],
	],
	"hard": [
		["Creatures spot you", "25% further, hunt longer"],
		["Flashlight battery", "55 s  (recharges in 55 s)"],
		["Stamina", "Sprint ~2.8 s, recovers slowly"],
		["Lighting", "Dark"],
		["Score", "x1.5"],
	],
	"survival": [
		["Creatures spot you", "50% further, never let go"],
		["Flashlight battery", "35 s  (recharges in 75 s)"],
		["Stamina", "Sprint ~2.2 s, recovers very slowly"],
		["Lighting", "Pitch black, thick fog"],
		["Score", "x2"],
	],
}

var _buttons := {}
var _back: Button


func _init() -> void:
	_build_frame("SELECT DIFFICULTY", 1000)
	content.add_child(UI.make_label("Choose how hard Lab DEEPROOM fights back. Your choice is kept when you restart.", 17, UI.TEXT_DIM))
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 16)
	content.add_child(row)
	for id in GameState.DIFFICULTY_ORDER:
		row.add_child(_make_card(id))
	_back = UI.make_button("BACK", 200)
	add_button_row(content, [_back], BoxContainer.ALIGNMENT_BEGIN)
	_back.pressed.connect(_on_escape)


func _make_card(id: String) -> Control:
	var d: Dictionary = GameState.DIFFICULTIES[id]
	var color: Color = d["color"]
	var card := PanelContainer.new()
	card.add_theme_stylebox_override("panel", UI.box(Color(color.darkened(0.85), 0.9), Color(color, 0.55), 2, 8, 18, 14))
	card.custom_minimum_size = Vector2(300, 0)
	card.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 6)
	card.add_child(v)
	var title := UI.make_label(d["name"], 30, color)
	UI.outline(title, 4)
	v.add_child(title)
	var tag := UI.make_label(d["tagline"], 15, UI.TEXT_DIM)
	tag.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	tag.custom_minimum_size = Vector2(260, 0)
	v.add_child(tag)
	v.add_child(HSeparator.new())
	for line in SUMMARY[id]:
		v.add_child(UI.make_label(line[0].to_upper(), 12, UI.TEXT_DIM))
		var val := UI.make_label(line[1], 16, UI.TEXT)
		val.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		val.custom_minimum_size = Vector2(260, 0)
		v.add_child(val)
	var spacer := Control.new()
	spacer.size_flags_vertical = Control.SIZE_EXPAND_FILL
	v.add_child(spacer)
	var b := UI.make_button("PLAY " + d["name"], 260)
	if id == "survival":
		UI.style_danger(b)
	elif id == "hard":
		b.add_theme_stylebox_override("normal", UI.box(Color("1f1a0d"), Color("7a6420")))
		b.add_theme_stylebox_override("hover", UI.box(Color("332a12"), UI.WARN))
		b.add_theme_stylebox_override("pressed", UI.box(UI.WARN, UI.WARN))
		b.add_theme_color_override("font_hover_color", UI.WARN)
		b.add_theme_color_override("font_focus_color", UI.WARN)
	b.pressed.connect(func(): _choose(id))
	v.add_child(b)
	_buttons[id] = b
	return card


func _choose(id: String) -> void:
	Settings.last_difficulty = id
	Settings.save_settings()
	close()
	chosen.emit(id)


func _focus_default() -> void:
	var last: String = Settings.last_difficulty
	if _buttons.has(last):
		_buttons[last].grab_focus()
	else:
		_buttons["normal"].grab_focus()
