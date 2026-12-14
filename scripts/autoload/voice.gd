extends Node
## Autoload "Voice": plays the recorded voice-over clips in audio/vo/.
##   story(id)  - cutscene lines; keep playing while the game is paused.
##   radio(id)  - John's in-game radio; walkie-talkie filter, pauses with the game.
## While a clip plays, the music is ducked so speech stays clear.
## A missing clip is not an error: the subtitle still shows, just without voice.

const VO_DIR := "res://audio/vo/"

var _story: AudioStreamPlayer
var _radio: AudioStreamPlayer


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_build_radio_bus()
	_story = AudioStreamPlayer.new()
	_story.process_mode = Node.PROCESS_MODE_ALWAYS
	add_child(_story)
	_radio = AudioStreamPlayer.new()
	_radio.bus = "Radio"
	_radio.process_mode = Node.PROCESS_MODE_PAUSABLE   # radio freezes in the pause menu
	add_child(_radio)
	_story.finished.connect(_update_duck)
	_radio.finished.connect(_update_duck)


func _build_radio_bus() -> void:
	if AudioServer.get_bus_index("Radio") != -1:
		return
	AudioServer.add_bus()
	var i := AudioServer.bus_count - 1
	AudioServer.set_bus_name(i, "Radio")
	AudioServer.set_bus_send(i, "Master")
	# Walkie-talkie sound: thin band of frequencies plus a little grit.
	var hp := AudioEffectHighPassFilter.new()
	hp.cutoff_hz = 350.0
	var lp := AudioEffectLowPassFilter.new()
	lp.cutoff_hz = 3400.0
	var dist := AudioEffectDistortion.new()
	dist.mode = AudioEffectDistortion.MODE_OVERDRIVE
	dist.drive = 0.25
	dist.post_gain = -3.0
	AudioServer.add_bus_effect(i, hp)
	AudioServer.add_bus_effect(i, lp)
	AudioServer.add_bus_effect(i, dist)
	AudioServer.set_bus_volume_db(i, 3.0)


func _load(id: String) -> AudioStream:
	if id == "":
		return null
	var path := VO_DIR + id + ".mp3"
	if not ResourceLoader.exists(path):
		return null
	return load(path)


## Plays a cutscene line. `radio` = true for lines heard over a phone/radio.
## Returns the clip length in seconds (0 if there is no clip).
func story(id: String, radio: bool = false) -> float:
	var s := _load(id)
	# Switch clips without un-ducking in between (avoids the music bouncing).
	_story.stop()
	_radio.stop()
	if s == null:
		_update_duck()
		return 0.0
	_story.bus = "Radio" if radio else "Master"
	_story.stream = s
	_story.play()
	Music.duck(true)
	return s.get_length()


## Plays one of John's in-game radio lines. Returns the clip length (0 if none).
func radio(id: String) -> float:
	var s := _load(id)
	_radio.stop()
	if s == null:
		_update_duck()
		return 0.0
	_radio.stream = s
	_radio.play()
	Music.duck(true)
	return s.get_length()


func stop_radio() -> void:
	_radio.stop()
	_update_duck()


func stop_all() -> void:
	_story.stop()
	_radio.stop()
	_update_duck()


func _update_duck() -> void:
	if not _story.playing and not _radio.playing:
		Music.duck(false)


func _exit_tree() -> void:
	for p in [_story, _radio]:
		if p:
			p.stop()
			p.stream = null
