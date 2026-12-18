extends Node

## Dev tool: D-pad menu navigation (v1.1.1, the designer's P3 checklist ask) —
## verified through the shell, like shell_probe, so the pad events make
## the same trip a real controller's do.
##   xvfb-run godot --path . res://tests/pad_menu.tscn
## Title: START holds focus, D-pad walks to HOW TO PLAY, A opens it,
## B returns. Menu: the Effects slider holds focus, D-pad steps to the
## Ambience slider, D-pad Right adjusts it. Game over: STAND AGAIN
## holds focus, D-pad steps to BACK TO TITLE, A returns to the title.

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

func _key(k: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = true
	Input.parse_input_event(ev)
	var up := InputEventKey.new()
	up.keycode = k
	up.physical_keycode = k
	up.pressed = false
	Input.parse_input_event(up)

func _joy(b: JoyButton) -> void:
	# Press AND release, like real hardware: buttons fire on release
	# (BaseButton's default action mode) — a press-only probe reads as
	# a button that never activates.
	var ev := InputEventJoypadButton.new()
	ev.button_index = b
	ev.pressed = true
	ev.pressure = 1.0
	Input.parse_input_event(ev)
	var up := InputEventJoypadButton.new()
	up.button_index = b
	up.pressed = false
	Input.parse_input_event(up)

func _focus(game) -> Control:
	return game.get_viewport().gui_get_focus_owner()

func _run() -> void:
	var shell = load("res://scenes/main.tscn").instantiate()
	add_child(shell)
	await _frames(8)
	var game = shell.get_node("Screen/SubViewport/Game")
	# v2.0: a fresh profile opens with the prologue and the captain's
	# name; these probes test the shell's plumbing, so they arrive as a
	# returning captain (tests/v2_flow covers the first-run path).
	game.settings["seen_prologue"] = true
	game.settings["captain"] = "TESTER"
	_key(KEY_ENTER) # splash -> title
	await _frames(8)
	check(game.state == 0, "at the title")
	check(_focus(game) == game.title_start_btn, "START holds focus on the title")
	_joy(JOY_BUTTON_DPAD_RIGHT)
	await _frames(4)
	check(_focus(game) == game.title_howto_btn, "one D-pad Right steps to HOW TO PLAY")
	_joy(JOY_BUTTON_A)
	await _frames(4)
	check(game.howto_open and game.state == 0, "A opens How to Play instead of starting the game")
	check(_focus(game) == game.howto_back_btn, "BACK holds focus in How to Play")
	_joy(JOY_BUTTON_B)
	await _frames(4)
	check(not game.howto_open, "pad B closes How to Play")
	check(_focus(game) == game.title_start_btn, "focus returns to START")
	_joy(JOY_BUTTON_A)
	await _frames(5)
	check(game.state == 1, "A on START starts the watch")
	check(_focus(game) == null, "focus is released into play")
	# The Esc menu: sliders answer the D-pad
	_joy(JOY_BUTTON_START)
	await _frames(4)
	check(game.menu_open, "pad Start opens the menu")
	check(_focus(game) == game.fx_slider, "the Effects slider holds focus")
	_joy(JOY_BUTTON_DPAD_DOWN)
	await _frames(4)
	check(_focus(game) == game.amb_slider, "D-pad Down steps to the Ambience slider")
	game.amb_slider.value = 5   # mid-scale, so a saved profile at the top can't pin it
	var amb0: int = int(game.settings["ambience"])
	_joy(JOY_BUTTON_DPAD_RIGHT)
	await _frames(4)
	check(int(game.settings["ambience"]) == amb0 + 1, "D-pad Right raises the focused slider (%d -> %d)" % [amb0, int(game.settings["ambience"])])
	_joy(JOY_BUTTON_START)
	await _frames(4)
	check(not game.menu_open, "pad Start closes the menu")
	check(_focus(game) == null, "focus is released when the menu closes")
	# Game over: the buttons answer the pad too
	game.logic.lives = 1
	game._archer_hit()
	await _frames(5)
	check(game.state == 3, "game over reached")
	if not game.entering_initials:
		check(_focus(game) == game.over_again_btn, "STAND AGAIN holds focus at game over")
		_joy(JOY_BUTTON_DPAD_DOWN)
		await _frames(4)
		check(_focus(game) == game.over_title_btn, "D-pad Down steps to BACK TO TITLE")
		_joy(JOY_BUTTON_A)
		await _frames(5)
		check(game.state == 0, "A on BACK TO TITLE returns to the title")
	else:
		check(false, "game over went to initials entry — focus checks skipped")
	print("PAD MENU ", "PASSED" if failures == 0 else "FAILED (%d)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
