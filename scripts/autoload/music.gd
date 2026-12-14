extends Node
## Autoload "Music": the DeepRoom theme song, playing continuously across scenes.
## Each screen asks for its own level; the change is a short fade, not a cut.
##   Main menu + story cutscenes: 80 %      In-game: 15 %
## The level is relative: the Master volume slider in Settings still scales it.

const THEME_PATH := "res://audio/theme.mp3"
const MENU_LEVEL := 0.8
const STORY_LEVEL := 0.8
const GAME_LEVEL := 0.15

var _player: AudioStreamPlayer
var _tween: Tween


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS   # keeps playing while the game is paused
	get_tree().auto_accept_quit = false       # window X goes through quit_game() too
	_player = AudioStreamPlayer.new()
	_player.bus = _ensure_bus("Music")       # own bus so voices can duck it
	add_child(_player)
	var stream = load(THEME_PATH)
	if stream == null:
		push_warning("Music: theme not found at " + THEME_PATH)
		return
	if stream is AudioStreamMP3:
		stream.loop = true
	_player.stream = stream
	_player.volume_db = linear_to_db(0.0001)


## Creates an audio bus (sending to Master) if it doesn't exist yet.
static func _ensure_bus(bus_name: String) -> String:
	if AudioServer.get_bus_index(bus_name) == -1:
		AudioServer.add_bus()
		var i := AudioServer.bus_count - 1
		AudioServer.set_bus_name(i, bus_name)
		AudioServer.set_bus_send(i, "Master")
	return bus_name


## Lowers the music while someone is speaking, then brings it back.
var _duck_tween: Tween
func duck(on: bool) -> void:
	var bus := AudioServer.get_bus_index("Music")
	if bus == -1:
		return
	if _duck_tween:
		_duck_tween.kill()
	_duck_tween = create_tween()
	_duck_tween.tween_method(func(db: float): AudioServer.set_bus_volume_db(bus, db),
		AudioServer.get_bus_volume_db(bus), -10.0 if on else 0.0, 0.35 if on else 0.9)


## Fade the theme to `level` (0..1 of its full volume) over `fade` seconds.
func set_level(level: float, fade: float = 1.0) -> void:
	if _player.stream == null:
		return
	if not _player.playing:
		_player.play()
	if _tween:
		_tween.kill()
	_tween = create_tween()
	_tween.tween_property(_player, "volume_db", linear_to_db(maxf(level, 0.0001)), fade)


## Clean exit used by every Exit button and the window close button:
## stop the song, give the audio mixer a moment to release it, then quit.
func quit_game() -> void:
	Voice.stop_all()
	if _tween:
		_tween.kill()
	if _player:
		_player.stop()
		_player.stream = null
	await get_tree().create_timer(0.35, true).timeout
	get_tree().quit()


func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		quit_game()


func _exit_tree() -> void:
	# Release the theme cleanly on quit (otherwise Godot reports a leaked stream).
	if _tween:
		_tween.kill()
		_tween = null
	if _player:
		_player.stop()
		_player.stream = null
		_player.free()
		_player = null
