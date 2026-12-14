extends "res://scripts/ui/overlay.gd"
## Win / Game Over screen with the final stats.
## HCI: Visibility (clear WIN or GAME OVER message + stats),
## Feedback ("NEW BEST SCORE" highlight), User control (play again, menu, exit).

var game
var confirm
var _sub: Label
var _stats: Label
var _best: Label
var _again: Button


func _init() -> void:
	_build_frame("", 620)
	title_label.add_theme_font_size_override("font_size", 52)
	title_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_sub = UI.make_label("", 20, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	_sub.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_sub.custom_minimum_size = Vector2(560, 0)
	content.add_child(_sub)
	_stats = UI.make_label("", 22, UI.TEXT, HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(_stats)
	_best = UI.make_label("", 24, UI.WARN, HORIZONTAL_ALIGNMENT_CENTER)
	content.add_child(_best)
	_again = UI.make_button("PLAY AGAIN", 180)
	var menu := UI.make_button("MAIN MENU", 180)
	var exit := UI.make_button("EXIT GAME", 180)
	UI.style_danger(exit)
	add_button_row(content, [_again, menu, exit], BoxContainer.ALIGNMENT_CENTER)
	# Nothing left to lose after the run ended, so Play Again / Menu don't need
	# a confirmation - but closing the whole game still does.
	_again.pressed.connect(func(): game.restart_run())
	menu.pressed.connect(func(): game.go_to_main_menu())
	exit.pressed.connect(func():
		confirm.ask("EXIT GAME?", "Close DeepRoom and return to your desktop?", "EXIT", func(): Music.quit_game())
	)


func setup(g, confirm_box) -> void:
	game = g
	confirm = confirm_box
	confirm.closed.connect(func():
		if visible:
			_again.grab_focus()
	)


func show_result(won: bool, floor_name: String) -> void:
	if won:
		title_label.text = "RESCUED"
		title_label.add_theme_color_override("font_color", UI.ACCENT)
		_sub.text = "John and Ryan were evacuated alive. The authorities sealed Lab DEEPROOM and quarantined the area.\nYou escaped."
		panel.add_theme_stylebox_override("panel", UI.box(Color(UI.PANEL, 0.97), UI.ACCENT, 3, 10, 30, 24))
	else:
		title_label.text = "SIGNAL LOST"
		title_label.add_theme_color_override("font_color", UI.DANGER)
		_sub.text = "The creatures caught Ryan on %s.\nJohn's radio goes silent. GAME OVER." % floor_name
		panel.add_theme_stylebox_override("panel", UI.box(Color("160909", 0.97), UI.DANGER, 3, 10, 30, 24))
	_stats.text = "%s  (score x%s)\nScore  %d\nTime  %s     Samples  %d     Lives left  %d" % [
		GameState.diff()["name"], str(GameState.diff()["score_mult"]).trim_suffix(".0"), GameState.score, GameState.format_time(GameState.elapsed), GameState.samples, GameState.lives]
	if Settings.submit_score(GameState.score):
		_best.text = "NEW BEST SCORE!"
	else:
		_best.text = "Best score: %d" % Settings.best_score
	open()


func _focus_default() -> void:
	_again.grab_focus()


func _on_escape() -> void:
	pass  # the run is over: the player must pick one of the three options
