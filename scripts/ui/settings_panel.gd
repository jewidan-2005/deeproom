extends "res://scripts/ui/overlay.gd"
## Settings window - shared by the main menu and the pause menu (consistency).
## Every change is applied live so the player immediately sees/hears the result.

var _sliders: Dictionary = {}
var _checks: Dictionary = {}
var _back: Button


func _init() -> void:
	_build_frame("SETTINGS", 600)
	_add_slider("Master volume", "master_volume", 0.0, 1.0, 0.05, true)
	_add_slider("Mouse sensitivity", "mouse_sensitivity", 0.2, 3.0, 0.1, false)
	_add_check("Fullscreen", "fullscreen")
	_add_check("Camera head-bob", "head_bob")
	_add_check("Operator radio hints (easier)", "operator_hints")
	content.add_child(Control.new())
	var reset := UI.make_button("RESET DEFAULTS", 230)
	_back = UI.make_button("SAVE & BACK", 230)
	add_button_row(content, [reset, _back])
	reset.pressed.connect(func():
		Settings.reset_defaults()
		_refresh()
	)
	_back.pressed.connect(close)


func open() -> void:
	_refresh()
	super.open()


func close() -> void:
	Settings.save_settings()
	super.close()


func _focus_default() -> void:
	_back.grab_focus()


func _add_slider(text: String, prop: String, lo: float, hi: float, step: float, percent: bool) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 12)
	var label := UI.make_label(text, 20)
	label.custom_minimum_size = Vector2(230, 0)
	var slider := HSlider.new()
	slider.min_value = lo
	slider.max_value = hi
	slider.step = step
	slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	slider.custom_minimum_size = Vector2(200, 24)
	var value := UI.make_label("", 20, UI.ACCENT, HORIZONTAL_ALIGNMENT_RIGHT)
	value.custom_minimum_size = Vector2(70, 0)
	row.add_child(label)
	row.add_child(slider)
	row.add_child(value)
	content.add_child(row)
	slider.value_changed.connect(func(v: float):
		Settings.set(prop, v)
		Settings.apply()
		value.text = ("%d%%" % roundi(v * 100.0)) if percent else ("%.1fx" % v)
		Sfx.play("hover", 0.8 + v * 0.3, -10.0)
	)
	_sliders[prop] = slider


func _add_check(text: String, prop: String) -> void:
	var cb := CheckButton.new()
	cb.text = text
	cb.add_theme_font_size_override("font_size", 20)
	cb.toggled.connect(func(on: bool):
		Settings.set(prop, on)
		Settings.apply()
		Sfx.play("click", 1.2 if on else 0.8, -8.0)
	)
	content.add_child(cb)
	_checks[prop] = cb


func _refresh() -> void:
	for prop in _sliders:
		var s: HSlider = _sliders[prop]
		s.value = float(Settings.get(prop))
		s.value_changed.emit(s.value)
	for prop in _checks:
		var c: CheckButton = _checks[prop]
		c.set_pressed_no_signal(bool(Settings.get(prop)))
