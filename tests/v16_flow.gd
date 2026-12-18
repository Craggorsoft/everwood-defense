extends Node

## Dev tool: verify the v0.16 systems — the dragon's gold, the bat
## screech/stun, and the intermission pack train.
##   godot --headless --path . res://tests/v16_flow.tscn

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

	# --- The dragon pays gold, not score ---
	m.debug_setup_dragon()
	check(not m.dragon.is_empty(), "dragon takes wing")
	var gold0: int = m.logic.gold
	var score0: int = m.logic.score
	m._dragon_down()
	check(m.logic.gold == gold0 + 57, "dragon down pays its hoard in gold (gold=%d)" % m.logic.gold)
	check(m.logic.score == score0, "dragon pays no score (score=%d)" % m.logic.score)
	check(m.dragon.is_empty(), "dragon is gone after the kill")

	# --- The beam descends (v0.16.1): it must REACH the archer to stun ---
	m.debug_force_swoop()
	check(not m.swooper.is_empty(), "a bat breaks ranks")
	# Park it at screech height directly over the archer, beam starting
	m.swooper["x"] = m.archer_x + m.ARCHER_W * 0.5 - 24.0
	m.swooper["y"] = 428.0
	m.swooper["phase"] = 1
	m.swooper["t"] = 0.0
	for i in 3:
		m._update_swooper(0.1)
	check(m.stun_t == 0.0, "a young beam hasn't reached him yet (beam=%.0f)" % m._beam_len())
	for i in 12:
		m._update_swooper(0.1)
	check(m.stun_t > 0.0, "the beam stuns the archer it reaches (stun_t=%.2f)" % m.stun_t)
	var arrows_before: int = m.arrows.size()
	m._try_fire()
	check(m.arrows.size() == arrows_before, "a stunned archer cannot loose")
	# Out from under the beam, no stun even at full descent
	m.stun_t = 0.0
	m.swooper["x"] = 60.0
	m.swooper["phase"] = 1
	m.swooper["t"] = 0.0
	m.swooper.erase("caught")
	for i in 15:
		m._update_swooper(0.1)
	check(m.stun_t == 0.0, "archer outside the beam keeps his feet")
	m.swooper.clear()

	# --- The pack train ---
	m.debug_setup_aidpick() # -> AID_PICK state
	check(m.state == 4, "intermission reached (state=%d)" % m.state)
	m.logic.gold = 40
	m._buy_shop("timber") # costs 50: refused
	check(m.logic.gold == 40 and not m.shop_bought.has("timber"), "not enough gold: no sale")
	m.logic.gold = 300
	var lives0: int = m.logic.lives
	m._buy_shop("blessing")
	check(m.logic.lives == lives0 + 1, "blessing adds a real archer (lives=%d)" % m.logic.lives)
	check(m.logic.gold == 180, "blessing took its 120 (gold=%d)" % m.logic.gold)
	m._buy_shop("blessing")
	check(m.logic.lives == lives0 + 1, "one blessing per intermission")
	m._buy_shop("starfire")
	check(m.stored_spell == "starfall", "starfire puts a Starfall in hand")
	m._buy_shop("quiver")
	check(m.quiver_wave, "quiver bought: twin arrows for the wave")
	check(m.logic.gold == 300 - 120 - 45 - 60, "the till is honest (gold=%d)" % m.logic.gold)
	check(m._arrow_limit() == 2, "quiver raises the arrow limit")
	# Timber restocks whole stockades
	var full_cells: int = m.logic.rock_template().size()
	m.logic.erode(0, Vector2i(7, 4), 2.0)
	m.logic.gold = 100
	m._buy_shop("timber")
	var whole := true
	for r in m.logic.rock_cells:
		if (r as Array).size() != full_cells:
			whole = false
	check(whole, "timber rebuilds every stockade whole")

	print("V16 FLOW ", "PASSED" if failures == 0 else "FAILED (%d)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
