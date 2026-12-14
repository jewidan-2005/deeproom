extends "res://scripts/ui/overlay.gd"
## "How to play" window. HCI: Simplicity - story, goal, controls and rules in
## four short sections, with the same colour coding used in-game.

const TEXT := """[color=#39ff88][b]THE STORY[/b][/color]
Lab DEEPROOM experimented on animals. The experiments failed, and what crawled out of the tanks killed everyone on all three floors. Only the two night-shift security guards are left, locked in the camera room: [b]John[/b], who watches every camera and guides you by radio, and [b]Ryan[/b] - you - who must get down to the emergency phone by the main gate and call for help.

[color=#39ff88][b]YOUR GOAL[/b][/color]
1. On each floor, find the [color=#5cc8ff]KEYCARD[/color].
2. Reach the [color=#ffc94d]EXIT DOOR[/color] and press [b]E[/b] to go down a floor.
3. On Floor 1, [b]HOLD E[/b] on the emergency phone to call for help.

[color=#39ff88][b]CONTROLS[/b][/color]
[b]W A S D / Arrows[/b]  move        [b]Mouse[/b]  look        [b]Shift[/b]  sprint (loud!)
[b]E[/b]  interact        [b]F[/b]  flashlight        [b]TAB / C[/b]  security cameras
[b]ESC / P[/b]  pause menu

[color=#39ff88][b]RULES[/b][/color]
- After START GAME, pick a difficulty: [color=#39ff88]NORMAL[/color], [color=#ffc94d]HARD[/color] or [color=#ff4d4d]SURVIVAL[/color]. Harder modes are darker, creatures spot you sooner, and your flashlight and stamina run out faster, but score is multiplied (x1.5 / x2).
- You have [color=#ff4d4d]3 lives[/color]. If a creature catches you, you lose one and restart the floor from the stairwell.
- Creatures see your flashlight from further away, and they [b]hear you sprint[/b].
- Your flashlight battery drains while on and recharges while off.
- TAB shows John's camera view: you see every creature (red), but Ryan stands still while you watch.
- Score: sample +100, keycard +250, floor cleared +500 plus a speed bonus, escape +1000."""

var _close: Button


func _init() -> void:
	_build_frame("HOW TO PLAY", 760)
	var rt := RichTextLabel.new()
	rt.bbcode_enabled = true
	rt.text = TEXT
	rt.custom_minimum_size = Vector2(700, 430)
	rt.scroll_active = true
	rt.focus_mode = Control.FOCUS_NONE
	content.add_child(rt)
	_close = UI.make_button("GOT IT", 220)
	add_button_row(content, [_close])
	_close.pressed.connect(close)


func _focus_default() -> void:
	_close.grab_focus()
