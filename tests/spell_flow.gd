extends Node

## Dev tool: verify the v0.9 spark-drop / spell flow end to end under Xvfb.
##   xvfb-run godot --path . res://tests/spell_flow.tscn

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

func _run() -> void:
	var packed: PackedScene = load("res://scenes/game.tscn")
	var m = packed.instantiate()
	add_child(m)
	await _frames(5)
	m.start_game()
	check(m.state == 1, "game starts PLAYING")

	# A spark falls; the archer standing under it catches the spell
	m.archer_x = 400.0
	m.debug_force_drop("frost", 426.0, 560.0)
	await _frames(150)
	check(m.stored_spell == "frost", "caught spark stores its spell (got '%s')" % m.stored_spell)
	check(m.spell_label != null and m.spell_label.text.contains("FROST NOVA"), "HUD shows the stored spell")

	# Frost Nova: the march is held while frozen
	m._cast_spell()
	check(m.stored_spell == "", "casting spends the spell")
	check(m.frozen_t > 3.5, "frost nova freezes (%.1fs)" % m.frozen_t)
	var frozen_origin: Vector2 = m.logic.origin
	await _frames(45)
	check(m.logic.origin == frozen_origin, "formation does not march while frozen")

	# Ember Volley: three arrows, fanned
	m.debug_give_spell("volley")
	m.arrows.clear()
	m._cast_spell()
	check(m.arrows.size() == 3, "volley looses three arrows")
	var fanned := 0
	for a in m.arrows:
		if float(a.get("vx", 0.0)) != 0.0:
			fanned += 1
	check(fanned == 2, "the outer volley arrows are fanned")

	# Gale Charm: a descended formation is pushed back one drop
	m.debug_give_spell("gale")
	m.logic.origin = Vector2(96, 300)
	m._cast_spell()
	check(m.logic.origin.y == 280.0, "gale undoes one descent (y=%.0f)" % m.logic.origin.y)

	# Starfall: five strikes land on living monsters
	m.debug_give_spell("starfall")
	var alive_before: int = m.logic.alive_count()
	m._cast_spell()
	await _frames(120)
	check(m.logic.alive_count() < alive_before, "starfall felled monsters (%d -> %d)" % [alive_before, m.logic.alive_count()])
	check(m.logic.score > 0, "starfall kills score")

	# A spark nobody catches fizzles on the ground (clear the field
	# first: a slow drop from the volley kills may still be falling)
	m.archer_x = 400.0
	m.drops.clear()
	m.stored_spell = ""
	m.debug_force_drop("gale", 100.0, 640.0)
	# Condition-wait, not a fixed frame count: headless frames can run far
	# faster than 60 fps, so 40 frames may be less than the 0.76 s fall.
	for i in 300:
		if m.drops.is_empty():
			break
		await _frames(1)
	check(m.drops.is_empty(), "uncaught spark fizzles out")
	check(m.stored_spell == "", "fizzled spark grants nothing")

	# Particles born in play must live and die in play (v0.12 regression
	# guard: fx decay once ran only outside the PLAYING branch)
	m._burst(Vector2(512, 300), ["#ffd98a"], 6, 120.0, 2.2, 200.0, 0.5)
	check(m.parts.size() > 0, "burst spawns particles")
	var gold_left := 1
	for i in 400:
		gold_left = 0
		for pt in m.parts:
			if pt["color"] == Color("#ffd98a"):
				gold_left += 1
		if gold_left == 0:
			break
		await _frames(1)
	check(gold_left == 0, "burst particles decay during play (gold left=%d, ambient=%d)" % [gold_left, m.parts.size()])

	print("SPELL FLOW ", "PASSED" if failures == 0 else "FAILED (%d)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
