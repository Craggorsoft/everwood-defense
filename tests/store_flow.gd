extends Node

## Dev tool: verify the v1.0 store pass — version identity, the How to
## Play panel (open/close, title-key swallow), rebindable controls
## (capture, Esc cancel, cfg persistence, the new key actually fires),
## and the screen-shake / flash toggles.
##   godot --headless --path . res://tests/store_flow.tscn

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

func _key(m, k: Key) -> void:
	var ev := InputEventKey.new()
	ev.keycode = k
	ev.physical_keycode = k
	ev.pressed = true
	m._input(ev)

func _run() -> void:
	var packed: PackedScene = load("res://scenes/game.tscn")
	var m = packed.instantiate()
	add_child(m)
	await _frames(5)
	if m.state == 5: # SPLASH
		m._leave_splash()
		await _frames(3)
	check(m.VERSION == "v1.1.2", "version identity is v1.1.2 (got %s)" % m.VERSION)
	# HUD regression (v1.1.2): the wave label's longest realistic lines
	# must fit its rect — the one-line version silently clipped
	# "ARCHERS" off the real 1024-wide view.
	var wfont: Font = m.wave_label.get_theme_font("font")
	for line in ["WAVE 24 · ARCADE", "ARCHERS 4 (+1) · AID: EDWIN"]:
		check(wfont.get_string_size(line, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x <= m.wave_label.size.x, "wave label fits: %s" % line)
	check(m.state == 0, "boots to the title (state %d)" % m.state)

	# --- How to Play: open, swallow, close ---
	m._open_howto()
	check(m.howto_open and m.howto_panel.visible, "how to play opens from the title")
	var diff_before: String = m.logic.difficulty
	_key(m, KEY_1)
	check(m.logic.difficulty == diff_before, "title difficulty keys are swallowed while it is open")
	_key(m, KEY_ESCAPE)
	check(not m.howto_open and not m.howto_panel.visible, "esc closes how to play")
	_key(m, KEY_H)
	check(m.howto_open, "H opens how to play")

	# --- Rebind: capture, then Esc cancel on a second action ---
	m.rebinding = "fire"
	m._refresh_bind_ui()
	check((m.bind_buttons["fire"] as Button).text == "PRESS A KEY…", "the binding button shows the capture prompt")
	_key(m, KEY_F)
	check(m.bind_fire == KEY_F and m.rebinding == "", "the pressed key becomes the fire binding")
	check(int(m.settings["keys"].get("fire", 0)) == KEY_F, "the binding lands in settings")
	m.rebinding = "cast"
	_key(m, KEY_ESCAPE)
	check(m.bind_cast == KEY_X and m.rebinding == "" and m.howto_open, "esc cancels the rebind and keeps how to play open")
	_key(m, KEY_ESCAPE)
	check(not m.howto_open, "a second esc closes how to play")

	# --- The new key actually fires; the old one no longer does ---
	m.start_game()
	await _frames(3)
	_key(m, KEY_F)
	check(m.arrows.size() == 1, "the rebound key looses an arrow")
	m.arrows.clear()
	_key(m, KEY_SPACE)
	check(m.arrows.is_empty(), "the old fire key is retired")

	# --- Persistence: scramble, reload from cfg ---
	m.bind_fire = KEY_SPACE
	m._load_settings()
	check(m.bind_fire == KEY_F, "the binding persists through the cfg (got %s)" % OS.get_keycode_string(m.bind_fire))

	# --- Shake / flash toggles ---
	m.settings["shake"] = false
	m.shake = 0.0
	m._shake_it(9.0)
	check(m.shake == 0.0, "shake off silences shake requests")
	m.settings["shake"] = true
	m._shake_it(9.0)
	check(m.shake == 9.0, "shake on lets them through")
	m.settings["flash"] = false
	m.flash_t = 0.0
	m._flash(Color.WHITE, 0.3)
	check(m.flash_t == 0.0, "flash off suppresses the screen flash")
	m.settings["flash"] = true
	m._flash(Color.WHITE, 0.3)
	check(m.flash_t > 0.0, "flash on lets it through")
	check(m.shake_check != null and m.flash_check != null, "both toggles live in the game menu")

	# Leave the shared dev cfg as we found it.
	m._set_bind("fire", KEY_SPACE)
	m.settings["shake"] = true
	m.settings["flash"] = true
	m._save_settings()

	print("STORE FLOW ", "PASSED" if failures == 0 else "FAILED (%d)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
