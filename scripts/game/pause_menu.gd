extends "res://scripts/ui/overlay.gd"
## Pause menu: Resume, Restart, Settings, Main Menu, Exit.
## HCI: User control (ESC toggles it, game auto-pauses when the window loses
## focus), Visibility (shows the current run status), Error prevention
## (Restart / Main Menu / Exit all ask for confirmation first).

var game          # game.gd
var confirm       # confirm_box.gd
var settings      # settings_panel.gd
var _status: Label
var _resume: Button


func _init() -> void:
	_build_frame("PAUSED", 460)
	_status = UI.make_label("", 18, UI.TEXT_DIM)
	content.add_child(_status)
	_resume = UI.make_button("RESUME", 400)
	var restart := UI.make_button("RESTART", 400)
	var settings_btn := UI.make_button("SETTINGS", 400)
	var menu := UI.make_button("MAIN MENU", 400)
	var exit := UI.make_button("EXIT GAME", 400)
	UI.style_danger(exit)
	for b in [_resume, restart, settings_btn, menu, exit]:
		content.add_child(b)
	content.add_child(UI.make_label("ESC = resume", 14, UI.TEXT_DIM, HORIZONTAL_ALIGNMENT_CENTER))

	_resume.pressed.connect(resume)
	restart.pressed.connect(func():
		confirm.ask("RESTART THE RUN?",
			"You will go back to Floor 3 with 3 lives.\nYour current score (%d) will be lost." % GameState.score,
			"RESTART", func(): game.restart_run())
	)
	settings_btn.pressed.connect(func(): settings.open())
	menu.pressed.connect(func():
		confirm.ask("RETURN TO MAIN MENU?",
			"Your current run will be abandoned and your score (%d) will be lost." % GameState.score,
			"MAIN MENU", func(): game.go_to_main_menu())
	)
	exit.pressed.connect(func():
		confirm.ask("EXIT GAME?",
			"Close DeepRoom now? Your current run will be lost.",
			"EXIT", func(): Music.quit_game())
	)


func setup(g, confirm_box, settings_panel) -> void:
	game = g
	confirm = confirm_box
	settings = settings_panel
	confirm.closed.connect(_refocus)
	settings.closed.connect(_refocus)


func open_menu() -> void:
	if visible or not game.can_pause():
		return
	get_tree().paused = true
	_status.text = "%s  ·  Level %d/%d  ·  %s\nScore %d   ·   Lives %d   ·   Time %s" % [
		game.floor_name, GameState.level, GameState.TOTAL_LEVELS, GameState.diff()["name"],
		GameState.score, GameState.lives, GameState.format_time(GameState.elapsed)]
	Sfx.play("pause", 1.0, -6.0)
	game.on_pause_changed(true)
	open()


func resume() -> void:
	if not visible:
		return
	close()
	get_tree().paused = false
	game.on_pause_changed(false)


func _focus_default() -> void:
	_resume.grab_focus()


func _refocus() -> void:
	if visible:
		_resume.grab_focus()


func _on_escape() -> void:
	Sfx.play("back", 1.0, -6.0)
	resume()


func _unhandled_input(event: InputEvent) -> void:
	if visible or game == null:
		return
	if event.is_action_pressed("pause"):
		get_viewport().set_input_as_handled()
		open_menu()
