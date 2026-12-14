extends Node
## Autoload "GameState": the run's score, lives, level and timer.
## Survives scene reloads so a floor transition keeps your progress.

signal score_changed(value: int)
signal lives_changed(value: int)

const MAX_LIVES := 3
const TOTAL_LEVELS := 3

## Difficulty presets. Every number the game uses for "how hard is it" lives
## here, so the three modes are easy to compare and tune in one place.
##   sight            multiplier on how far creatures can see Ryan
##   flash_bonus      extra metres of sight when Ryan's flashlight is ON
##   sense_radius     creatures sense Ryan this close even from behind (m)
##   lose_time        seconds a creature keeps hunting after losing sight
##   noise_radius     how far sprinting footsteps carry (m)
##   battery_drain    seconds of flashlight from full to empty
##   battery_recharge seconds to recharge from empty to full (light off)
##   stamina_drain    stamina lost per second of sprinting (1.0 = full bar)
##   stamina_regen    stamina regained per second while not sprinting
##   ambient          base ambient light energy of the floors
##   lamps            multiplier on ceiling-lamp brightness
##   fog              fog density (higher = you see less far)
##   flashlight       multiplier on flashlight brightness and reach
##   score_mult       score multiplier (reward for harder modes)
const DIFFICULTIES := {
	"normal": {"name": "NORMAL", "color": Color("39ff88"),
		"tagline": "The intended experience.",
		"sight": 1.0, "flash_bonus": 4.0, "sense_radius": 3.0, "lose_time": 3.5, "noise_radius": 12.0,
		"battery_drain": 80.0, "battery_recharge": 40.0, "stamina_drain": 0.28, "stamina_regen": 0.17,
		"ambient": 0.32, "lamps": 1.0, "fog": 0.035, "flashlight": 1.0, "score_mult": 1.0},
	"hard": {"name": "HARD", "color": Color("ffc94d"),
		"tagline": "Sharper creatures, weaker gear, darker halls.",
		"sight": 1.25, "flash_bonus": 6.0, "sense_radius": 4.5, "lose_time": 5.0, "noise_radius": 15.0,
		"battery_drain": 55.0, "battery_recharge": 55.0, "stamina_drain": 0.36, "stamina_regen": 0.125,
		"ambient": 0.2, "lamps": 0.7, "fog": 0.045, "flashlight": 0.85, "score_mult": 1.5},
	"survival": {"name": "SURVIVAL", "color": Color("ff4d4d"),
		"tagline": "Pitch black. They notice everything.",
		"sight": 1.5, "flash_bonus": 8.0, "sense_radius": 6.0, "lose_time": 7.0, "noise_radius": 18.0,
		"battery_drain": 35.0, "battery_recharge": 75.0, "stamina_drain": 0.45, "stamina_regen": 0.09,
		"ambient": 0.1, "lamps": 0.45, "fog": 0.06, "flashlight": 0.7, "score_mult": 2.0},
}
const DIFFICULTY_ORDER := ["normal", "hard", "survival"]

var score: int = 0
var lives: int = MAX_LIVES
var level: int = 1
var elapsed: float = 0.0
var samples: int = 0
var difficulty: String = "normal"    # kept across Restart / Play Again


## The active difficulty preset (see DIFFICULTIES).
func diff() -> Dictionary:
	return DIFFICULTIES.get(difficulty, DIFFICULTIES["normal"])


func new_game() -> void:
	score = 0
	lives = MAX_LIVES
	level = 1
	elapsed = 0.0
	samples = 0


func add_score(amount: int) -> void:
	score += int(round(amount * float(diff()["score_mult"])))
	score_changed.emit(score)


func lose_life() -> int:
	lives = maxi(lives - 1, 0)
	lives_changed.emit(lives)
	return lives


func gain_life() -> bool:
	if lives >= MAX_LIVES:
		return false
	lives += 1
	lives_changed.emit(lives)
	return true


static func format_time(t: float) -> String:
	var total := int(t)
	return "%02d:%02d" % [int(total / 60.0), total % 60]
