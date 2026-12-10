extends Control
## Animated DeepRoom logo: a security-camera lens with a creature's slit pupil.
## Drawn in code so it scales cleanly and needs no image file.

const UI = preload("res://scripts/ui/ui_theme.gd")

var _t := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(132, 132)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func _process(delta: float) -> void:
	_t += delta
	queue_redraw()


func _draw() -> void:
	var c := size / 2.0
	var r := minf(size.x, size.y) * 0.46
	draw_circle(c, r, Color("0b1510"))
	draw_arc(c, r, 0.0, TAU, 72, UI.ACCENT, 4.0, true)
	draw_arc(c, r * 0.86, 0.0, TAU, 72, UI.ACCENT_DIM, 2.0, true)

	# rotating scan sweep
	var a := _t * 1.4
	draw_arc(c, r * 0.93, a, a + 0.9, 24, Color(UI.ACCENT, 0.5), 3.0, true)

	# eye
	var eye := PackedVector2Array()
	for i in 41:
		var tt := float(i) / 40.0 * TAU
		eye.append(c + Vector2(cos(tt) * r * 0.72, sin(tt) * r * 0.40))
	draw_colored_polygon(eye, Color("10291c"))
	draw_polyline(eye, UI.ACCENT, 2.0, true)

	# iris + slit pupil that glances around
	var look := Vector2(sin(_t * 0.7) * r * 0.12, cos(_t * 1.1) * r * 0.04)
	var pulse := 0.5 + 0.5 * sin(_t * 3.0)
	draw_circle(c + look, r * 0.30, UI.ACCENT.lerp(Color("b6ffd0"), pulse * 0.4))
	var slit := PackedVector2Array()
	for i in 25:
		var tt := float(i) / 24.0 * TAU
		slit.append(c + look + Vector2(cos(tt) * r * 0.06, sin(tt) * r * 0.26))
	draw_colored_polygon(slit, UI.BG)
	draw_circle(c + look + Vector2(r * 0.11, -r * 0.1), r * 0.05, Color(1, 1, 1, 0.8))

	# blinking REC dot
	if fmod(_t, 1.2) < 0.75:
		draw_circle(c + Vector2(r * 0.78, -r * 0.78), r * 0.1, UI.DANGER)
