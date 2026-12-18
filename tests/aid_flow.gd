extends Node

## Dev tool: verify the v0.4 aid-pick flow end to end under Xvfb.
##   xvfb-run godot --path . res://tests/aid_flow.tscn

var failures := 0

func check(cond: bool, name: String) -> void:
	if cond:
		print("PASS: ", name)
	else:
		failures += 1
		printerr("FAIL: ", name)

func _ready() -> void:
	_run()

func _run() -> void:
	var packed: PackedScene = load("res://scenes/game.tscn")
	var m = packed.instantiate()
	add_child(m)
	for i in 5:
		await get_tree().process_frame

	# Wave clear opens the pick; Serra mends the pre-damaged boulder
	m.debug_setup_aidpick()
	check(m.state == 4, "wave clear opens AID_PICK (state=%d)" % m.state)
	check(m.aid_panel.visible, "aid panel visible")
	var before: int = m.logic.rock_solid_count(1)
	m._pick_aid("serra")
	check(m.state == 1, "pick returns to PLAYING")
	check(m.logic.wave == 2, "pick advanced to wave 2")
	check(not m.aid_panel.visible, "aid panel hidden after pick")
	check(m.logic.rock_solid_count(1) > before, "serra visibly restored stone (%d -> %d)" % [before, m.logic.rock_solid_count(1)])
	check(m.logic.aid == "serra", "HUD aid recorded")

	# Pell: the spare absorbs a hit in the real scene path
	for row in 5:
		for col in 11:
			m.logic.kill(row, col)
	m._wave_clear()
	m._pick_aid("pell")
	check(m.logic.temp_life, "pell spare armed")
	var lives_before: int = m.logic.lives
	m._archer_hit()
	check(m.logic.lives == lives_before and not m.logic.temp_life, "archer hit consumed the spare, not a life")
	check(m.state == 1, "still playing after the spared fall")

	# Bram: two arrows in flight, third refused, window expires back to one
	for row in 5:
		for col in 11:
			m.logic.kill(row, col)
	m._wave_clear()
	m._pick_aid("bram")
	check(m._arrow_limit() == 2, "bram raises the arrow limit to 2")
	m._try_fire()
	m._try_fire()
	check(m.arrows.size() == 2, "two arrows flying under bram")
	m._try_fire()
	check(m.arrows.size() == 2, "third arrow refused")
	m.bram_t = 0.0
	check(m._arrow_limit() == 1, "limit back to 1 when bram's window ends")

	# No aid: clean advance, no flags
	for row in 5:
		for col in 11:
			m.logic.kill(row, col)
	m._wave_clear()
	m._pick_aid("none")
	check(m.logic.aid == "" and m.state == 1, "no-aid pick advances cleanly")

	print("AID FLOW ", "PASSED" if failures == 0 else "FAILED (%d)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
