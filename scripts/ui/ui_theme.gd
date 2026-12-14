extends RefCounted
## One shared Theme + widget factory for every screen in DeepRoom.
## HCI: Consistency - all buttons, panels and labels come from here, so they
## look and behave the same in the main menu, pause menu, dialogs and HUD.

const ACCENT := Color("39ff88")      # "camera green": safe / interactive
const ACCENT_DIM := Color("1f7a4a")
const DANGER := Color("ff4d4d")      # red: threat, damage, destructive actions
const WARN := Color("ffc94d")        # amber: caution
const INFO := Color("5cc8ff")        # cyan: keycards / information
const BG := Color("070b09")
const PANEL := Color("0d1611")
const TEXT := Color("d8f5e3")
const TEXT_DIM := Color("7fa08c")

static var _theme: Theme


static func theme() -> Theme:
	if _theme == null:
		_theme = _build()
	return _theme


static func box(bg: Color, border: Color, border_w: int = 2, radius: int = 6, margin_h: float = 18.0, margin_v: float = 10.0) -> StyleBoxFlat:
	var sb := StyleBoxFlat.new()
	sb.bg_color = bg
	sb.border_color = border
	sb.set_border_width_all(border_w)
	sb.set_corner_radius_all(radius)
	sb.content_margin_left = margin_h
	sb.content_margin_right = margin_h
	sb.content_margin_top = margin_v
	sb.content_margin_bottom = margin_v
	return sb


static func _build() -> Theme:
	var t := Theme.new()
	t.default_font_size = 20

	# Buttons: four clearly different states = visible feedback.
	t.set_stylebox("normal", "Button", box(Color("0f1c15"), ACCENT_DIM))
	t.set_stylebox("hover", "Button", box(Color("173326"), ACCENT))
	t.set_stylebox("pressed", "Button", box(ACCENT, ACCENT))
	t.set_stylebox("hover_pressed", "Button", box(ACCENT, ACCENT))
	t.set_stylebox("focus", "Button", box(Color(0, 0, 0, 0), Color("e8fff1"), 2))
	t.set_stylebox("disabled", "Button", box(Color("0b120e"), Color("26332b")))
	t.set_color("font_color", "Button", TEXT)
	t.set_color("font_hover_color", "Button", ACCENT)
	t.set_color("font_focus_color", "Button", ACCENT)
	t.set_color("font_pressed_color", "Button", BG)
	t.set_color("font_hover_pressed_color", "Button", BG)
	t.set_color("font_disabled_color", "Button", Color("44564b"))
	t.set_font_size("font_size", "Button", 22)

	var panel := box(Color(PANEL, 0.97), ACCENT_DIM, 2, 10, 30.0, 24.0)
	t.set_stylebox("panel", "PanelContainer", panel)
	t.set_stylebox("panel", "Panel", panel)

	t.set_color("font_color", "Label", TEXT)
	t.set_color("default_color", "RichTextLabel", TEXT)
	t.set_font_size("normal_font_size", "RichTextLabel", 18)
	t.set_font_size("bold_font_size", "RichTextLabel", 18)

	t.set_stylebox("background", "ProgressBar", box(Color("0a120e"), Color("1d3326"), 1, 3, 0, 0))
	t.set_stylebox("fill", "ProgressBar", box(ACCENT, ACCENT, 0, 3, 0, 0))

	t.set_stylebox("slider", "HSlider", box(Color("1a2a21"), Color("1a2a21"), 0, 3, 0, 3))
	t.set_stylebox("grabber_area", "HSlider", box(ACCENT_DIM, ACCENT_DIM, 0, 3, 0, 3))
	t.set_stylebox("grabber_area_highlight", "HSlider", box(ACCENT, ACCENT, 0, 3, 0, 3))

	t.set_color("font_color", "CheckButton", TEXT)
	t.set_color("font_hover_color", "CheckButton", ACCENT)
	t.set_color("font_focus_color", "CheckButton", ACCENT)
	t.set_color("font_pressed_color", "CheckButton", TEXT)
	t.set_color("font_hover_pressed_color", "CheckButton", ACCENT)
	var clear := StyleBoxEmpty.new()
	clear.content_margin_left = 4
	clear.content_margin_top = 4
	clear.content_margin_bottom = 4
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		t.set_stylebox(st, "CheckButton", clear)
	t.set_stylebox("focus", "CheckButton", box(Color(0, 0, 0, 0), Color("e8fff1"), 1, 4, 4, 4))

	var sep := StyleBoxLine.new()
	sep.color = ACCENT_DIM
	sep.thickness = 1
	t.set_stylebox("separator", "HSeparator", sep)
	return t


# --- Factories --------------------------------------------------------------
static func make_label(text: String, size: int = 20, color: Color = TEXT, align: HorizontalAlignment = HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func make_button(text: String, min_width: float = 320.0) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(min_width, 54)
	wire(b)
	return b


## Destructive actions get a red style so they never look like a safe option.
static func style_danger(b: Button) -> void:
	b.add_theme_stylebox_override("normal", box(Color("1f0d0d"), Color("7a2a2a")))
	b.add_theme_stylebox_override("hover", box(Color("3a1414"), DANGER))
	b.add_theme_stylebox_override("pressed", box(DANGER, DANGER))
	b.add_theme_stylebox_override("hover_pressed", box(DANGER, DANGER))
	b.add_theme_color_override("font_hover_color", DANGER)
	b.add_theme_color_override("font_focus_color", DANGER)


## Every button gets hover + click sounds and a small "press" pop animation.
static func wire(b: BaseButton) -> void:
	b.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	b.mouse_entered.connect(func():
		if not b.disabled:
			Sfx.play("hover", 1.0, -14.0)
	)
	b.pressed.connect(func():
		Sfx.play("click", 1.0, -6.0)
		pop(b)
	)
	b.resized.connect(func():
		b.pivot_offset = b.size / 2.0
	)


static func pop(c: Control) -> void:
	if not c.is_inside_tree():
		return
	var tw := c.create_tween()
	tw.set_pause_mode(Tween.TWEEN_PAUSE_PROCESS)
	c.scale = Vector2(0.93, 0.93)
	tw.tween_property(c, "scale", Vector2.ONE, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


static func make_bar(fill: Color, width: float = 180.0) -> ProgressBar:
	var p := ProgressBar.new()
	p.min_value = 0.0
	p.max_value = 1.0
	p.step = 0.001
	p.show_percentage = false
	p.custom_minimum_size = Vector2(width, 10)
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("fill", box(fill, fill, 0, 3, 0, 0))
	return p


static func outline(l: Label, size: int = 6, color: Color = Color(0, 0, 0, 0.9)) -> void:
	l.add_theme_constant_override("outline_size", size)
	l.add_theme_color_override("font_outline_color", color)


# --- Subtitles ----------------------------------------------------------------
# One subtitle style for the radio in-game AND the story cutscenes:
# bright white text, dark translucent backing, bottom-middle of the screen.
const SUBTITLE := Color(1, 1, 1)


static func subtitle_panel() -> PanelContainer:
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", box(Color(0, 0, 0, 0.62), Color(0, 0, 0, 0), 0, 8, 22, 10))
	p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return p


static func make_subtitle_label() -> Label:
	var l := make_label("", 24, SUBTITLE, HORIZONTAL_ALIGNMENT_CENTER)
	outline(l, 6, Color(0, 0, 0, 1))
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size = Vector2(760, 0)
	return l
