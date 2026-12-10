extends Control
## Base class for every modal window (confirm, settings, instructions, pause,
## game over). Dims the screen, centres one themed panel, closes on ESC.
## HCI: Consistency (one dialog layout everywhere) + User control (ESC = back).

const UI = preload("res://scripts/ui/ui_theme.gd")

signal closed

var panel: PanelContainer
var content: VBoxContainer
var title_label: Label


func _build_frame(title_text: String, min_width: float = 520.0) -> void:
	theme = UI.theme()
	process_mode = Node.PROCESS_MODE_ALWAYS
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false

	var dim := ColorRect.new()
	dim.color = Color(0, 0, 0, 0.72)
	dim.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(dim)

	var center := CenterContainer.new()
	center.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(center)

	panel = PanelContainer.new()
	panel.custom_minimum_size = Vector2(min_width, 0)
	center.add_child(panel)

	content = VBoxContainer.new()
	content.add_theme_constant_override("separation", 14)
	panel.add_child(content)

	title_label = UI.make_label(title_text, 34, UI.ACCENT)
	UI.outline(title_label, 4)
	content.add_child(title_label)
	content.add_child(HSeparator.new())


func open() -> void:
	visible = true
	modulate.a = 0.0
	panel.scale = Vector2(0.96, 0.96)
	panel.pivot_offset = panel.size / 2.0
	var tw := create_tween().set_parallel(true)
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(self, "modulate:a", 1.0, 0.15)
	tw.tween_property(panel, "scale", Vector2.ONE, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_focus_default.call_deferred()


func close() -> void:
	if not visible:
		return
	visible = false
	closed.emit()


## Override: which control receives keyboard focus when opened.
func _focus_default() -> void:
	pass


## Override: what ESC does while this window is open.
func _on_escape() -> void:
	Sfx.play("back", 1.0, -6.0)
	close()


func _input(event: InputEvent) -> void:
	if not visible:
		return
	if event.is_action_pressed("pause") or event.is_action_pressed("ui_cancel"):
		get_viewport().set_input_as_handled()
		_on_escape()


static func add_button_row(parent: Container, buttons: Array, align: BoxContainer.AlignmentMode = BoxContainer.ALIGNMENT_END) -> HBoxContainer:
	var row := HBoxContainer.new()
	row.alignment = align
	row.add_theme_constant_override("separation", 12)
	for b in buttons:
		row.add_child(b)
	parent.add_child(row)
	return row
