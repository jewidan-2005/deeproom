extends Control
## PART I of the story: the prologue cutscene shown when a new game starts.
## It ends when only the two security guards are left; then PART II (the
## playable escape) begins on Floor 3.

const StoryPlayer = preload("res://scripts/ui/story_player.gd")
const Story = preload("res://scripts/game/story.gd")
const GAME_SCENE := "res://scenes/game.tscn"

var _fade: ColorRect
var _leaving := false


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Music.set_level(Music.STORY_LEVEL, 1.0)
	var player := StoryPlayer.new()
	add_child(player)
	player.finished.connect(_on_finished)
	_fade = ColorRect.new()
	_fade.color = Color(0, 0, 0, 1)
	_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
	_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_fade)
	create_tween().tween_property(_fade, "color:a", 0.0, 0.8)
	player.play(Story.PROLOGUE)


func _on_finished() -> void:
	if _leaving:
		return
	_leaving = true
	_fade.mouse_filter = Control.MOUSE_FILTER_STOP
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", 1.0, 0.6)
	await tw.finished
	get_tree().change_scene_to_file(GAME_SCENE)
