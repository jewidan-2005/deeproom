extends Control
## Lives display: filled hearts = remaining lives, outlines = lost lives.
## Pulses when a life is lost or gained (feedback).

const UI = preload("res://scripts/ui/ui_theme.gd")

var max_lives := 3
var lives := 3
var _pulse := 0.0


func _ready() -> void:
	custom_minimum_size = Vector2(max_lives * 30 + 4, 28)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func set_lives(v: int) -> void:
	if v != lives:
		_pulse = 1.0
	lives = v
	queue_redraw()


func _process(delta: float) -> void:
	if _pulse > 0.0:
		_pulse = maxf(0.0, _pulse - delta * 2.0)
		queue_redraw()


func _draw() -> void:
	for i in max_lives:
		var c := Vector2(16 + i * 30, 14)
		var s := 0.75
		if i == lives or i == lives - 1:
			s += _pulse * 0.35
		var pts := _heart(c, s)
		if i < lives:
			draw_colored_polygon(pts, UI.DANGER)
		else:
			pts.append(pts[0])
			draw_polyline(pts, Color(UI.DANGER, 0.45), 2.0, true)


func _heart(c: Vector2, s: float) -> PackedVector2Array:
	var pts := PackedVector2Array()
	for k in 32:
		var t := float(k) / 32.0 * TAU
		var x := 16.0 * pow(sin(t), 3)
		var y := -(13.0 * cos(t) - 5.0 * cos(2 * t) - 2.0 * cos(3 * t) - cos(4 * t))
		pts.append(c + Vector2(x, y) * s * 0.75)
	return pts
