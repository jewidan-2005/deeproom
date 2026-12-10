extends "res://scripts/ui/overlay.gd"
## Confirmation dialog used before Exit, Restart and Main Menu.
## HCI: Error prevention -
##   * the destructive button is red and placed on the right,
##   * keyboard focus starts on the SAFE "Cancel" button,
##   * ESC or clicking Cancel always backs out without side effects,
##   * the message states exactly what will be lost.

signal confirmed
signal cancelled

var _msg: Label
var _ok: Button
var _cancel: Button
var _action: Callable


func _init() -> void:
	_build_frame("ARE YOU SURE?", 580)
	_msg = UI.make_label("", 20, UI.TEXT)
	_msg.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_msg.custom_minimum_size = Vector2(520, 0)
	content.add_child(_msg)
	content.add_child(Control.new())  # spacer
	_cancel = UI.make_button("CANCEL", 210)
	_ok = UI.make_button("CONFIRM", 210)
	UI.style_danger(_ok)
	add_button_row(content, [_cancel, _ok])
	_cancel.pressed.connect(_on_escape)
	_ok.pressed.connect(_on_ok)


func ask(title: String, message: String, ok_text: String, action: Callable) -> void:
	title_label.text = title
	_msg.text = message
	_ok.text = ok_text
	_action = action
	open()


func _focus_default() -> void:
	_cancel.grab_focus()


func _on_escape() -> void:
	Sfx.play("back", 1.0, -6.0)
	close()
	cancelled.emit()


func _on_ok() -> void:
	close()
	confirmed.emit()
	if _action.is_valid():
		_action.call()
