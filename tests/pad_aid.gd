extends Node

## Dev tool: can a gamepad actually drive the between-wave aid pick
## through the shell? Injects real joypad events and watches focus.
##   xvfb-run godot --path . res://tests/pad_aid.tscn

var failures := 0

func check(cond: bool, name: String) -> void:
	if cond:
		print("PASS: ", name)
	else:
		failures += 1
		printerr("FAIL: ", name)

func _ready() -> void:
	_run()

func _frames(n: int) -> void:
	for i in n:
		await get_tree().process_frame

func _joy(b: JoyButton) -> void:
	var ev := InputEventJoypadButton.new()
	ev.button_index = b
	ev.pressed = true
	ev.pressure = 1.0
	Input.parse_input_event(ev)
	var up := InputEventJoypadButton.new()
	up.button_index = b
	up.pressed = false
	Input.parse_input_event(up)

func _run() -> void:
	var shell = load("res://scenes/main.tscn").instantiate()
	add_child(shell)
	await _frames(8)
	var game = shell.get_node("Screen/SubViewport/Game")
	game.start_game()
	game.debug_setup_aidpick()
	await _frames(6)
	check(game.state == 4, "aid pick open (state=%d)" % game.state)
	var owner = game.get_viewport().gui_get_focus_owner()
	print("focus owner: ", owner)
	check(owner != null, "a control holds focus in the game viewport")
	# Move right through the aid grid, then confirm with A
	_joy(JOY_BUTTON_DPAD_RIGHT)
	await _frames(4)
	var owner2 = game.get_viewport().gui_get_focus_owner()
	print("focus after dpad-right: ", owner2)
	check(owner2 != owner, "dpad moves the selection")
	_joy(JOY_BUTTON_A)
	await _frames(6)
	check(game.state == 1, "A confirms the pick and play resumes (state=%d)" % game.state)
	# Game over: the death shake must settle, not jitter forever (v0.11)
	game.start_game()
	game.logic.lives = 1
	game._archer_hit()
	check(game.state == 3, "final fall ends the game (state=%d)" % game.state)
	# Condition-wait: shake decay is time-based (~0.9 s), and headless
	# frames can run far faster than 60 fps — a fixed 45 frames is short.
	for i in 400:
		if game.shake <= 0.05:
			break
		await _frames(1)
	check(game.shake <= 0.05, "shake settles after game over (shake=%.2f)" % game.shake)

	print("PAD AID ", "PASSED" if failures == 0 else "FAILED (%d)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
