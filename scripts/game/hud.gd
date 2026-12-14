extends CanvasLayer
## In-game HUD. HCI: Visibility of system status - floor/level, objective,
## keycard, time, score, lives, threat, stamina, battery and the radio are
## always on screen; Feedback - toasts, damage flash, banners, prompts.

const UI = preload("res://scripts/ui/ui_theme.gd")
const Hearts = preload("res://scripts/ui/hearts.gd")
const CCTV_SHADER = preload("res://shaders/cctv.gdshader")

signal pause_pressed

var _root: Control
var _floor_label: Label
var _level_label: Label
var _objective: Label
var _keycard: Label
var _time: Label
var _score: Label
var _hearts   # hearts.gd
var _threat: Label
var _stamina: ProgressBar
var _battery: ProgressBar
var _battery_label: Label
var _stamina_label: Label
var _crosshair: Control
var _prompt_panel: PanelContainer
var _prompt: Label
var _transmit: ProgressBar
var _toasts: VBoxContainer
var _banner: VBoxContainer
var _banner_title: Label
var _banner_sub: Label
var _flash: ColorRect
var _fade: ColorRect
var _hints: Label

var _radio_panel: PanelContainer
var _radio_text: Label
var _radio_speaker: Label
var _radio_queue: Array = []   # [text, speaker] pairs
var _radio_left := 0.0

var _cctv_layer: CanvasLayer
var _cctv_title: Label
var _cctv_rec: Label
var _cctv_t := 0.0

var _shown_score := 0.0
var _target_score := 0
var _banner_tween: Tween


func _ready() -> void:
	layer = 10
	_build_cctv()
	_root = Control.new()
	_root.theme = UI.theme()
	_root.set_anchors_preset(Control.PRESET_FULL_RECT)
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_root)

	var margin := MarginContainer.new()
	margin.set_anchors_preset(Control.PRESET_FULL_RECT)
	margin.mouse_filter = Control.MOUSE_FILTER_IGNORE
	for side in ["left", "right", "top", "bottom"]:
		margin.add_theme_constant_override("margin_" + side, 18)
	_root.add_child(margin)
	var col := VBoxContainer.new()
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	margin.add_child(col)

	# ---------- Top row ----------
	var top := HBoxContainer.new()
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(top)

	var left_panel := _hud_panel()
	top.add_child(left_panel)
	var lv := VBoxContainer.new()
	lv.add_theme_constant_override("separation", 2)
	left_panel.add_child(lv)
	_floor_label = UI.make_label("FLOOR 3  ·  RESEARCH WING", 20, UI.ACCENT)
	_level_label = UI.make_label("LEVEL 1 / 3", 15, UI.TEXT_DIM)
	_objective = UI.make_label("OBJECTIVE: Find the keycard", 17, UI.TEXT)
	_keycard = UI.make_label("KEYCARD: MISSING", 17, UI.DANGER)
	for l in [_floor_label, _level_label, _objective, _keycard]:
		lv.add_child(l)

	top.add_child(_spacer())
	var center_panel := _hud_panel()
	center_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(center_panel)
	var cv := VBoxContainer.new()
	cv.add_theme_constant_override("separation", 0)
	center_panel.add_child(cv)
	cv.add_child(UI.make_label("TIME", 13, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER))
	_time = UI.make_label("00:00", 30, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	cv.add_child(_time)
	top.add_child(_spacer())

	var right_panel := _hud_panel()
	right_panel.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	top.add_child(right_panel)
	var rh := HBoxContainer.new()
	rh.add_theme_constant_override("separation", 16)
	right_panel.add_child(rh)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 2)
	rh.add_child(rv)
	rv.add_child(UI.make_label("SCORE", 13, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_RIGHT))
	_score = UI.make_label("000000", 30, UI.WARN, HORIZONTAL_ALIGNMENT_RIGHT)
	rv.add_child(_score)
	_hearts = Hearts.new()
	_hearts.size_flags_horizontal = Control.SIZE_SHRINK_END
	rv.add_child(_hearts)
	_threat = UI.make_label("THREAT: CALM", 15, UI.ACCENT, HORIZONTAL_ALIGNMENT_RIGHT)
	rv.add_child(_threat)
	var pause_btn := UI.make_button("II  PAUSE", 120)
	pause_btn.custom_minimum_size = Vector2(120, 44)
	pause_btn.add_theme_font_size_override("font_size", 17)
	pause_btn.focus_mode = Control.FOCUS_NONE
	pause_btn.size_flags_vertical = Control.SIZE_SHRINK_BEGIN
	pause_btn.tooltip_text = "Pause the game (ESC)"
	pause_btn.pressed.connect(func(): pause_pressed.emit())
	rh.add_child(pause_btn)

	var mid := Control.new()
	mid.size_flags_vertical = Control.SIZE_EXPAND_FILL
	mid.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(mid)

	# ---------- Bottom row ----------
	var bottom := HBoxContainer.new()
	bottom.mouse_filter = Control.MOUSE_FILTER_IGNORE
	col.add_child(bottom)

	bottom.add_child(_spacer())

	var status_panel := _hud_panel()
	status_panel.size_flags_vertical = Control.SIZE_SHRINK_END
	bottom.add_child(status_panel)
	var sv := VBoxContainer.new()
	sv.add_theme_constant_override("separation", 4)
	status_panel.add_child(sv)
	_stamina_label = UI.make_label("STAMINA", 13, UI.TEXT_DIM)
	sv.add_child(_stamina_label)
	_stamina = UI.make_bar(UI.ACCENT, 220)
	sv.add_child(_stamina)
	_battery_label = UI.make_label("FLASHLIGHT  ON  [F]", 13, UI.TEXT_DIM)
	sv.add_child(_battery_label)
	_battery = UI.make_bar(UI.WARN, 220)
	sv.add_child(_battery)
	_hints = UI.make_label("WASD move · SHIFT sprint · E interact\nF flashlight · TAB cameras · ESC pause", 13, UI.TEXT_DIM)
	sv.add_child(_hints)

	# ---------- Subtitles: John's radio, bright white, bottom-middle ----------
	var subs := VBoxContainer.new()
	subs.set_anchors_preset(Control.PRESET_FULL_RECT)
	subs.alignment = BoxContainer.ALIGNMENT_END
	subs.offset_bottom = -26
	subs.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(subs)
	_radio_panel = UI.subtitle_panel()
	_radio_panel.modulate.a = 0.0
	subs.add_child(_radio_panel)
	var rbox := VBoxContainer.new()
	rbox.add_theme_constant_override("separation", 2)
	_radio_panel.add_child(rbox)
	_radio_speaker = UI.make_label("JOHN  ·  CAMERA ROOM  (RADIO)", 15, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(_radio_speaker, 5)
	rbox.add_child(_radio_speaker)
	_radio_text = UI.make_subtitle_label()
	_radio_text.custom_minimum_size = Vector2(620, 0)
	rbox.add_child(_radio_text)

	# ---------- Centre overlays ----------
	_crosshair = Control.new()
	_crosshair.set_anchors_preset(Control.PRESET_CENTER)
	_crosshair.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_crosshair.draw.connect(func():
		_crosshair.draw_circle(Vector2.ZERO, 2.5, Color(1, 1, 1, 0.75))
		_crosshair.draw_arc(Vector2.ZERO, 9.0, 0.0, TAU, 24, Color(1, 1, 1, 0.25), 1.5, true)
	)
	_root.add_child(_crosshair)

	var prompt_holder := VBoxContainer.new()
	prompt_holder.set_anchors_preset(Control.PRESET_FULL_RECT)
	prompt_holder.alignment = BoxContainer.ALIGNMENT_CENTER
	prompt_holder.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(prompt_holder)
	var push := Control.new()
	push.custom_minimum_size = Vector2(0, 170)
	push.mouse_filter = Control.MOUSE_FILTER_IGNORE
	prompt_holder.add_child(push)
	_prompt_panel = PanelContainer.new()
	_prompt_panel.add_theme_stylebox_override("panel", UI.box(Color(0, 0, 0, 0.7), UI.WARN, 2, 8, 18, 8))
	_prompt_panel.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	_prompt_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_prompt_panel.visible = false
	prompt_holder.add_child(_prompt_panel)
	var pv := VBoxContainer.new()
	_prompt_panel.add_child(pv)
	_prompt = UI.make_label("", 20, UI.WARN, HORIZONTAL_ALIGNMENT_CENTER)
	pv.add_child(_prompt)
	_transmit = UI.make_bar(UI.ACCENT, 320)
	_transmit.custom_minimum_size = Vector2(320, 14)
	_transmit.visible = false
	pv.add_child(_transmit)

	_toasts = VBoxContainer.new()
	_toasts.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_toasts.position.y = 150
	_toasts.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_toasts.alignment = BoxContainer.ALIGNMENT_BEGIN
	_toasts.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_toasts)

	_banner = VBoxContainer.new()
	_banner.set_anchors_preset(Control.PRESET_FULL_RECT)
	_banner.alignment = BoxContainer.ALIGNMENT_CENTER
	_banner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_banner.modulate.a = 0.0
	_root.add_child(_banner)
	_banner_title = UI.make_label("", 64, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(_banner_title, 10)
	_banner_sub = UI.make_label("", 24, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(_banner_sub, 6)
	_banner.add_child(_banner_title)
	_banner.add_child(_banner_sub)

	_flash = ColorRect.new()
	_flash.color = Color(0.8, 0.0, 0.0, 0.0)
	_flash.set_anchors_preset(Control.PRESET_FULL_RECT)
	_flash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_flash)

	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.add_child(_fade)


func _hud_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", UI.box(Color(0.0, 0.03, 0.02, 0.62), Color(UI.ACCENT_DIM, 0.8), 1, 8, 14, 8))
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


func _spacer() -> Control:
	var s := Control.new()
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return s


func _build_cctv() -> void:
	_cctv_layer = CanvasLayer.new()
	_cctv_layer.layer = 5
	_cctv_layer.visible = false
	add_child(_cctv_layer)
	var fx := ColorRect.new()
	fx.set_anchors_preset(Control.PRESET_FULL_RECT)
	fx.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var m := ShaderMaterial.new()
	m.shader = CCTV_SHADER
	fx.material = m
	_cctv_layer.add_child(fx)
	var frame := Control.new()
	frame.set_anchors_preset(Control.PRESET_FULL_RECT)
	frame.mouse_filter = Control.MOUSE_FILTER_IGNORE
	frame.draw.connect(func():
		var s := frame.size
		var l := 46.0
		var c := Color(UI.ACCENT, 0.8)
		for p in [Vector2(24, 24), Vector2(s.x - 24, 24), Vector2(24, s.y - 24), Vector2(s.x - 24, s.y - 24)]:
			var dx := l if p.x < s.x / 2.0 else -l
			var dy := l if p.y < s.y / 2.0 else -l
			frame.draw_line(p, p + Vector2(dx, 0), c, 3.0)
			frame.draw_line(p, p + Vector2(0, dy), c, 3.0)
	)
	frame.resized.connect(frame.queue_redraw)
	_cctv_layer.add_child(frame)

	var info := VBoxContainer.new()
	info.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	info.grow_horizontal = Control.GROW_DIRECTION_BOTH
	info.grow_vertical = Control.GROW_DIRECTION_BEGIN
	info.position.y -= 215
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cctv_layer.add_child(info)
	_cctv_rec = UI.make_label("REC  - LIVE CAMERA FEED", 18, UI.DANGER, HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(_cctv_rec, 6)
	info.add_child(_cctv_rec)
	_cctv_title = UI.make_label("OPERATOR VIEW", 22, UI.ACCENT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(_cctv_title, 6)
	info.add_child(_cctv_title)
	var legend := UI.make_label("GREEN = Ryan    RED = creature (pulsing = hunting)    BLUE = keycard    YELLOW = exit\nRyan stays still while you watch.  Press TAB to return to Ryan.", 16, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(legend, 5)
	info.add_child(legend)



func _process(delta: float) -> void:
	# Animated score counter (feedback that the score went up).
	if _shown_score < _target_score:
		_shown_score = minf(_target_score, _shown_score + maxf(200.0, (_target_score - _shown_score) * 6.0) * delta)
		_score.text = "%06d" % int(_shown_score)
	# Radio message timing
	if _radio_left > 0.0:
		_radio_left -= delta
		if _radio_left <= 0.0:
			_next_radio()
	if _cctv_layer.visible:
		_cctv_t += delta
		_cctv_rec.modulate.a = 1.0 if fmod(_cctv_t, 1.0) < 0.6 else 0.25


# --- Status -----------------------------------------------------------------
func set_floor(floor_name: String, wing: String, level: int, total: int) -> void:
	_floor_label.text = "%s  ·  %s" % [floor_name, wing]
	var d: Dictionary = GameState.diff()
	_level_label.text = "LEVEL %d / %d   ·   %s" % [level, total, d["name"]]
	_level_label.add_theme_color_override("font_color", Color(d["color"], 0.85))
	_cctv_title.text = "OPERATOR VIEW  ·  ALL CAMERAS  ·  %s" % floor_name


func set_objective(text: String) -> void:
	_objective.text = "OBJECTIVE: " + text


func set_keycard(has: bool) -> void:
	_keycard.text = "KEYCARD: ACQUIRED" if has else "KEYCARD: MISSING"
	_keycard.add_theme_color_override("font_color", UI.INFO if has else UI.DANGER)
	if has:
		UI.pop(_keycard)


func set_time(t: float) -> void:
	_time.text = GameState.format_time(t)


func set_score(v: int, instant: bool = false) -> void:
	_target_score = v
	if instant:
		_shown_score = v
		_score.text = "%06d" % v


func set_lives(v: int, max_lives: int) -> void:
	_hearts.max_lives = max_lives
	_hearts.set_lives(v)


func set_threat(level: int) -> void:
	var texts := ["THREAT: CALM", "THREAT: NEARBY", "THREAT: HUNTED!"]
	var colors := [UI.ACCENT, UI.WARN, UI.DANGER]
	_threat.text = texts[level]
	_threat.add_theme_color_override("font_color", colors[level])


func set_stamina(v: float, exhausted: bool) -> void:
	_stamina.value = v
	_stamina_label.text = "STAMINA  (EXHAUSTED)" if exhausted else "STAMINA  [SHIFT]"
	_stamina.modulate = Color(1, 0.4, 0.4) if exhausted else Color.WHITE


func set_battery(v: float, on: bool) -> void:
	_battery.value = v
	var state := "ON" if on else "OFF (recharging)"
	_battery_label.text = "FLASHLIGHT  %s  %d%%  [F]" % [state, roundi(v * 100.0)]
	_battery.modulate = Color(1, 0.4, 0.4) if v < 0.2 else Color.WHITE


# --- Prompts & feedback -----------------------------------------------------
func show_prompt(text: String, color: Color = UI.WARN) -> void:
	_prompt.text = text
	_prompt.add_theme_color_override("font_color", color)
	_prompt_panel.visible = true


func hide_prompt() -> void:
	_prompt_panel.visible = false
	_transmit.visible = false


func set_transmit(progress: float) -> void:
	_transmit.visible = progress > 0.0
	_transmit.value = progress


func toast(text: String, color: Color = UI.ACCENT) -> void:
	var l := UI.make_label(text, 26, color, HORIZONTAL_ALIGNMENT_CENTER)
	UI.outline(l, 6)
	_toasts.add_child(l)
	l.modulate.a = 0.0
	var tw := create_tween()
	tw.tween_property(l, "modulate:a", 1.0, 0.15)
	tw.tween_interval(1.3)
	tw.tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


func damage_flash() -> void:
	_flash.color.a = 0.55
	var tw := create_tween()
	tw.tween_property(_flash, "color:a", 0.0, 0.8)


func banner(title: String, sub: String, color: Color = UI.ACCENT, hold: float = 2.2) -> void:
	_banner_title.text = title
	_banner_title.add_theme_color_override("font_color", color)
	_banner_sub.text = sub
	if _banner_tween:
		_banner_tween.kill()
	_banner_tween = create_tween()
	_banner_tween.tween_property(_banner, "modulate:a", 1.0, 0.35)
	_banner_tween.tween_interval(hold)
	_banner_tween.tween_property(_banner, "modulate:a", 0.0, 0.6)


func fade_to(alpha: float, duration: float) -> void:
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP if alpha > 0.5 else Control.MOUSE_FILTER_IGNORE
	var tw := create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	tw.tween_property(_fade, "color:a", alpha, duration)
	await tw.finished


func set_cctv(on: bool) -> void:
	_cctv_layer.visible = on
	_crosshair.visible = not on
	if on:
		hide_prompt()


func set_gameplay_visible(on: bool) -> void:
	_crosshair.visible = on
	if not on:
		hide_prompt()


# --- Radio ------------------------------------------------------------------
## Shows a radio subtitle and plays its voice clip (`vo` = file name in
## audio/vo without ".mp3"). Urgent lines interrupt; others queue up.
## Returns how long the line stays up when it plays now (0 if it was queued).
func radio_say(text: String, urgent: bool = false, speaker: String = "JOHN", vo: String = "") -> float:
	if urgent:
		_radio_queue.clear()
		return _show_radio(text, speaker, vo)
	if _radio_left > 0.0:
		for item in _radio_queue:
			if item[0] == text:
				return 0.0
		if _radio_queue.size() < 4:
			_radio_queue.append([text, speaker, vo])
		return 0.0
	return _show_radio(text, speaker, vo)


func _show_radio(text: String, speaker: String, vo: String) -> float:
	Sfx.play("radio", randf_range(0.9, 1.1), -8.0)   # squelch before John talks
	var voice_len := Voice.radio(vo)
	_radio_speaker.text = speaker + ("  ·  CAMERA ROOM  (RADIO)" if speaker == "JOHN" else "")
	_radio_text.text = text
	_radio_text.visible_ratio = 0.0
	var type_time := minf(1.6, text.length() * 0.02)
	_radio_left = 2.6 + text.length() * 0.045
	if voice_len > 0.0:
		_radio_left = voice_len + 0.9          # subtitle stays exactly as long as the voice
		type_time = minf(voice_len * 0.8, 3.0)
	var tw := create_tween()
	tw.tween_property(_radio_panel, "modulate:a", 1.0, 0.15)
	tw.parallel().tween_property(_radio_text, "visible_ratio", 1.0, type_time)
	return _radio_left


func _next_radio() -> void:
	if _radio_queue.is_empty():
		var tw := create_tween()
		tw.tween_property(_radio_panel, "modulate:a", 0.0, 0.4)
	else:
		var item: Array = _radio_queue.pop_front()
		_show_radio(item[0], item[1], item[2])
