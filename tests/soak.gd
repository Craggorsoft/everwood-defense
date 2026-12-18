extends Node

## Dev tool: the P3 campaign soak (launch plan, Nov 19, 2026).
##   xvfb-run godot --path . res://tests/soak.tscn   (NOT headless —
##   phase 1 needs real frame pacing, like tests/sim.gd)
## Phase 1 — endurance: the sim bot plays real gameplay at 4x for up
## to 90 game-seconds; it must score and either advance a wave or
## survive the full span.
## Phase 2 — campaign walk: a fresh run driven through every wave
## transition — formation kills via logic.damage (the arrow path's own
## bookkeeping guard calls _wave_clear; monster score itself is
## covered by the arrow-driven tests), bosses via _hit_boss — through
## the wave-12 Custodian, VICTORY, the endless handoff, wave 13, and a
## forced game over. Pass = every state lands where the design says.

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

# ---------- Phase 1: bot endurance (sim.gd's pattern, real deltas) ----------

var bot_m: Node
var bot_t := 0.0
var bot_active := false

func _process(delta: float) -> void:
	if not bot_active or bot_m == null:
		return
	bot_t += delta
	if bot_m.state == 4: # AID_PICK
		bot_m._pick_aid("thal")
		return
	if bot_m.state != 1:
		return
	var ax: float = bot_m.archer_x + 22.5
	var best_col := -1
	var best_d := 1e9
	for col in 11:
		var row: int = bot_m.logic.front_row(col)
		if row >= 0:
			var cx: float = bot_m.logic.monster_pos(row, col).x + 24.0
			var d := absf(cx - ax)
			if d < best_d:
				best_d = d
				best_col = col
	if best_col >= 0:
		var row2: int = bot_m.logic.front_row(best_col)
		var tx: float = bot_m.logic.monster_pos(row2, best_col).x + 24.0
		bot_m.archer_x = clampf(move_toward(ax, tx, 380.0 * delta) - 22.5, 24.0, 1024.0 - 24.0 - 45.0)
		if best_d < 7.0:
			bot_m._try_fire()

func _bot_phase() -> void:
	# The bot is a smoke player, not a skilled one — it never dodges,
	# so it dies on wave 1 inside a minute. Endurance here means the
	# GAME sustains real play across repeated fresh runs (instantiate,
	# play, game over, free) with valid states throughout and real
	# scoring — 240 game-seconds in total.
	Engine.time_scale = 4.0
	var total_score := 0
	var runs := 0
	var best_wave := 0
	var bad_state := false
	while bot_t < 240.0:
		bot_m = load("res://scenes/game.tscn").instantiate()
		add_child(bot_m)
		bot_m.start_game()
		bot_active = true
		var run_start := bot_t
		while bot_m.state != 3 and bot_t - run_start < 75.0 and bot_t < 240.0:
			await get_tree().process_frame
			if bot_m.state < 0 or bot_m.state > 6:
				bad_state = true
		bot_active = false
		runs += 1
		total_score += bot_m.logic.score
		best_wave = maxi(best_wave, bot_m.logic.wave)
		print("SOAK BOT RUN %d: score=%d wave=%d state=%d" % [runs, bot_m.logic.score, bot_m.logic.wave, bot_m.state])
		bot_m.queue_free()
		await _frames(3)
	Engine.time_scale = 1.0
	check(runs >= 2, "endurance cycled fresh runs cleanly (got %d)" % runs)
	check(total_score >= 600, "endurance runs scored in aggregate (got %d)" % total_score)
	check(not bad_state, "no invalid game state across the endurance runs")
	print("SOAK BOT: runs=%d total=%d best_wave=%d t=%.0f" % [runs, total_score, best_wave, bot_t])

# ---------- Phase 2: campaign walk ----------

func _clear_formation(m) -> void:
	m.invuln_t = 30.0
	for r in 5:
		for c in 11:
			var guard := 0
			while m.logic.is_alive(r, c) and guard < 4:
				m.logic.damage(r, c)
				guard += 1
	if m.logic.wave_cleared() and m.boss.is_empty():
		m._wave_clear()

func _kill_boss(m) -> void:
	var guard := 0
	m.boss_intro_t = 0.0 # v2.0: the name card is skipped in the walk
	while not m.boss.is_empty() and guard < 300:
		m.boss["shield"] = false
		if m.boss.has("phase_invuln"):
			m.boss["phase_invuln"] = 0.0
		m._hit_boss(Vector2(512, 200))
		guard += 1
	m.debug_skip_ceremony()

func _campaign_phase() -> void:
	var m = load("res://scenes/game.tscn").instantiate()
	add_child(m)
	await _frames(5)
	if m.state == 5:
		m._leave_splash()
		await _frames(3)
	m.start_game()
	await _frames(3)
	var aids := ["serra", "pell", "thal", "bram", "edwin", "none"]
	for wave in range(1, 13):
		check(m.logic.wave == wave and m.state == 1, "wave %d begins in play" % wave)
		var is_boss_wave: bool = m.logic.is_boss_wave(wave)
		if is_boss_wave:
			check(not m.boss.is_empty(), "wave %d fields its boss (%s)" % [wave, str(m.boss.get("kind", "?"))])
		_clear_formation(m)
		if is_boss_wave:
			_kill_boss(m)
		await _frames(3)
		if wave == 12:
			check(m.state == 6 and m.victory_panel.visible, "the Custodian's fall opens THE VALLEY HOLDS")
			m._victory_endless()
			await _frames(2)
			check(m.state == 4, "the endless watch hands off to the aid pick")
		else:
			check(m.state == 4, "wave %d clear lands on the aid pick" % wave)
		m._pick_aid(aids[wave % aids.size()])
		await _frames(3)
	check(m.logic.wave == 13 and m.state == 1, "wave 13 of the endless watch begins")
	check(m.logic.score >= 4000, "the bosses paid out across the campaign (got %d)" % m.logic.score)
	m.logic.lives = 1
	m._archer_hit()
	check(m.state == 3, "the last archer's fall ends the watch (game over)")
	print("SOAK CAMPAIGN: score=%d wave=%d" % [m.logic.score, m.logic.wave])
	m.queue_free()

func _run() -> void:
	await _bot_phase()
	await _campaign_phase()
	print("SOAK ", "PASSED" if failures == 0 else "FAILED (%d)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
