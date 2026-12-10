extends OmniLight3D
## Old fluorescent tube: mostly steady with occasional flickers and drop-outs.

var seed_offset := 0.0
var _base := 1.0
var _t := 0.0
var _dropout := 0.0


func _ready() -> void:
	_base = light_energy
	_t = seed_offset


func _process(delta: float) -> void:
	_t += delta
	if _dropout > 0.0:
		_dropout -= delta
		light_energy = _base * 0.08
		return
	if randf() < 0.002:
		_dropout = randf_range(0.05, 0.35)
	light_energy = _base * (0.9 + 0.1 * sin(_t * 23.0) * sin(_t * 7.3 + seed_offset))
