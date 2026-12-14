extends Control
## Plays a story cutscene as a sequence of "shots": a camera-feed style
## background, an optional location/time caption, and a subtitle line in
## bright white at the bottom-middle of the screen (same style as in-game).
##
## HCI: User control - SPACE / ENTER / click goes to the next line, ESC skips
## the whole scene; Visibility - a hint bar always says how; Feedback - each
## line types out with a radio-static sound.

const UI = preload("res://scripts/ui/ui_theme.gd")
const BG_SHADER = preload("res://shaders/menu_bg.gdshader")

signal finished

# Each shot: { "caption": String (optional), "speaker": String (optional),
#              "text": String, "tint": Color (optional), "hold": float (optional) }
var shots: Array = []

var _bg_mat: ShaderMaterial
var _caption: Label
var _speaker: Label
var _text: Label
var _sub_panel: PanelContainer
var _hint: Label
var _index := -1
var _left := 0.0
var _done := false
var _type_tween: Tween


func _init() -> void:
	theme = UI.theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP

	var bg := ColorRect.new()
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_bg_mat = ShaderMaterial.new()
	_bg_mat.shader = BG_SHADER
	_bg_mat.set_shader_parameter("intensity", 1.4)
	bg.material = _bg_mat
	add_child(bg)

	_caption = UI.make_label("", 30, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(_caption, 8)
	_caption.set_anchors_preset(Control.PRESET_FULL_RECT)
	_caption.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_caption.position.y = -80
	_caption.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	add_child(_caption)

	# Subtitles: bottom-middle, bright white.
	var bottom := VBoxContainer.new()
	bottom.set_anchors_preset(Control.PRESET_FULL_RECT)
	bottom.alignment = BoxContainer.ALIGNMENT_END
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bottom.offset_bottom = -70
	add_child(bottom)
	_sub_panel = UI.subtitle_panel()
	bottom.add_child(_sub_panel)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 2)
	_sub_panel.add_child(sv)
	_speaker = UI.make_label("", 17, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(_speaker, 5)
	sv.add_child(_speaker)
	_text = UI.make_subtitle_label()
	sv.add_child(_text)

	_hint = UI.make_label("SPACE / CLICK  next      ESC  skip", 15, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	_hint.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	_hint.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_hint.grow_vertical = Control.GROW_DIRECTION_BEGIN
	_hint.offset_left = -400
	_hint.offset_top = -40
	_hint.offset_right = -24
	_hint.offset_bottom = -14
	add_child(_hint)


func play(list: Array) -> void:
	shots = list
	_index = -1
	_done = false
	visible = true
	_next()


func _next() -> void:
	_index += 1
	if _index >= shots.size():
		_finish()
		return
	var shot: Dictionary = shots[_index]
	var caption: String = shot.get("caption", "")
	var speaker: String = shot.get("speaker", "")
	var text: String = shot.get("text", "")
	var tint: Color = shot.get("tint", Color(0.05, 0.16, 0.10))
	_bg_mat.set_shader_parameter("tint", tint)
	_bg_mat.set_shader_parameter("seed", float(_index) * 2.3)

	_caption.text = caption
	_caption.modulate.a = 0.0
	_speaker.text = speaker
	_speaker.visible = speaker != ""
	_text.text = text
	_text.visible_ratio = 0.0
	_sub_panel.visible = text != ""

	if _type_tween:
		_type_tween.kill()
	_type_tween = create_tween().set_parallel(true)
	_type_tween.tween_property(_caption, "modulate:a", 1.0, 0.6)
	_type_tween.tween_property(_text, "visible_ratio", 1.0, clampf(text.length() * 0.028, 0.3, 2.5))
	if text != "":
		Sfx.play("radio", randf_range(0.9, 1.1), -14.0)
	_left = float(shot.get("hold", 2.8 + text.length() * 0.05))


func _process(delta: float) -> void:
	if _done or not visible or _index < 0:
		return
	_left -= delta
	if _left <= 0.0:
		_next()


func _gui_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
		accept_event()
		_advance()


func _input(event: InputEvent) -> void:
	if _done or not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		Sfx.play("back", 1.0, -6.0)
		_finish()
	elif event.is_action_pressed("ui_accept") or (event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_SPACE):
		get_viewport().set_input_as_handled()
		_advance()


## First press finishes typing the current line; the next press moves on.
func _advance() -> void:
	if _text.visible_ratio < 1.0:
		if _type_tween:
			_type_tween.kill()
		_text.visible_ratio = 1.0
		_caption.modulate.a = 1.0
	else:
		Sfx.play("click", 1.2, -12.0)
		_next()


func _finish() -> void:
	if _done:
		return
	_done = true
	finished.emit()
