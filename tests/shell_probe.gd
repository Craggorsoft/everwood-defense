extends Node

## Dev tool: verify the v0.10 shell end to end under Xvfb — the game runs
## inside the shell's SubViewport, so this proves input (keyboard, mouse,
## gamepad) actually reaches it through the container, exactly once, and
## that the display toggles land.
##   xvfb-run godot --path . res://tests/shell_probe.tscn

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
	# Press AND release, like real hardware: since v1.1.1 a focused
	# menu button takes confirm keys itself, and buttons fire on
	# release (BaseButton's default action mode).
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

func _joy_button(b: JoyButton) -> void:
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
	# v2.0: a fresh profile opens with the prologue and the captain's
	# name; these probes test the shell's plumbing, so they arrive as a
	# returning captain (tests/v2_flow covers the first-run path).
	game.settings["seen_prologue"] = true
	game.settings["captain"] = "TESTER"
	check(game != null, "game instance lives in the shell viewport")
	check(shell.bezel_rect.visible, "bezel on at boot")
	check(shell.screen_box.position == Vector2(212, 165) and shell.screen_box.size == Vector2(1024, 768) and shell.screen_box.scale == Vector2.ONE, "screen sits 1:1 in the bezel window (%s %s)" % [shell.screen_box.position, shell.screen_box.size])

	# The splash runs first (v0.14.2): any key leaves it for the title,
	# and the dismissing keypress must NOT also start the game.
	check(game.state == 5, "game boots to the splash (state=%d)" % game.state)
	_key(KEY_ENTER)
	await _frames(6)
	check(game.state == 0, "any key leaves the splash for the title (state=%d)" % game.state)

	# Keyboard through the container: Enter starts the watch
	_key(KEY_ENTER)
	await _frames(6)
	check(game.state == 1, "keyboard reaches the game through the shell (state=%d)" % game.state)

	# Gamepad A looses an arrow
	_joy_button(JOY_BUTTON_A)
	await _frames(4)
	check(game.arrows.size() == 1, "gamepad A fires (arrows=%d)" % game.arrows.size())

	# Start opens the menu — exactly once (a double delivery would reclose it)
	_joy_button(JOY_BUTTON_START)
	await _frames(4)
	check(game.menu_open, "gamepad Start opens the menu, delivered once")
	_joy_button(JOY_BUTTON_START)
	await _frames(4)
	check(not game.menu_open, "gamepad Start again closes it")

	# Left stick walks the archer
	var ev := InputEventJoypadMotion.new()
	ev.axis = JOY_AXIS_LEFT_X
	ev.axis_value = 1.0
	Input.parse_input_event(ev)
	var x0: float = game.archer_x
	await _frames(30)
	check(game.archer_x > x0 + 25.0, "left stick moves the archer (%.0f -> %.0f)" % [x0, game.archer_x])
	var stop := InputEventJoypadMotion.new()
	stop.axis = JOY_AXIS_LEFT_X
	stop.axis_value = 0.0
	Input.parse_input_event(stop)

	# Display toggles through the group, as the game's menu sends them
	game.settings["bezel"] = false
	game._push_display()
	await _frames(3)
	check(not shell.bezel_rect.visible and shell.screen_box.size * shell.screen_box.scale.y == Vector2(1448, 1086), "bezel off fills the window")
	game.settings["bezel"] = true
	game.settings["crt"] = false
	game._push_display()
	await _frames(3)
	check(shell.bezel_rect.visible, "bezel back on")
	check(not bool(shell.crt_mat.get_shader_parameter("enabled")), "CRT toggle reaches the shader")

	print("SHELL PROBE ", "PASSED" if failures == 0 else "FAILED (%d)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
