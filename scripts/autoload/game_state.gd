extends Node
## Autoload "GameState": the run's score, lives, level and timer.
## Survives scene reloads so a floor transition keeps your progress.

signal score_changed(value: int)
signal lives_changed(value: int)

const MAX_LIVES := 3
const TOTAL_LEVELS := 3

var score: int = 0
var lives: int = MAX_LIVES
var level: int = 1
var elapsed: float = 0.0
var samples: int = 0


func new_game() -> void:
	score = 0
	lives = MAX_LIVES
	level = 1
	elapsed = 0.0
	samples = 0


func add_score(amount: int) -> void:
	score += amount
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
