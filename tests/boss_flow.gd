extends Node

## Dev tool: verify the boss flow end to end (Greymaw v0.14; the
## Matriarch and the Warden v0.15).
##   godot --headless --path . res://tests/boss_flow.tscn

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

	# Boss wave setup: Greymaw leads a 33-strong escort
	m.debug_setup_boss()
	check(not m.boss.is_empty(), "boss spawns on wave 3")
	check(int(m.boss["hp"]) == 10, "Greymaw has 10 HP (got %d)" % int(m.boss.get("hp", -1)))
	check(int(m.boss["armor"]) == 5, "Greymaw wears 5 armor (got %d)" % int(m.boss.get("armor", -1)))
	check(m.logic.alive_count() == 33, "escort is the reduced 3x11 (got %d)" % m.logic.alive_count())
	check(m.state == 1, "boss wave is PLAYING")

	# He fires: bolts appear while he prowls (condition-wait, headless
	# frames run faster than 60 fps)
	for i in 600:
		if m.bolts.size() > 0:
			break
		await _frames(1)
	check(m.bolts.size() > 0, "Greymaw spits gloom bolts")

	# He moves: the prowl actually travels
	var x0 := float(m.boss["x"])
	await _frames(30)
	check(float(m.boss["x"]) != x0, "Greymaw prowls")

	# Clearing the escort first does NOT end the wave while he lives
	m.logic.clear_formation()
	check(m.state == 1, "escort cleared, boss alive: wave fights on")

	# Armor first (v0.16): five hits spark off the plates, no wound
	for i in 5:
		m._hit_boss(Vector2(500, 150))
	check(int(m.boss["armor"]) == 0 and int(m.boss["hp"]) == 10, "armor breaks before any wound (armor=%d hp=%d)" % [int(m.boss["armor"]), int(m.boss["hp"])])
	# Then arrows wound him; the last one ends the wave
	for i in 10:
		m._hit_boss(Vector2(500, 150))
	check(m.boss.is_empty(), "fifteen hits fell the Alpha")
	check(not m.boss_dying.is_empty() and m.state == 1, "the death ceremony holds the wave open")
	m.debug_skip_ceremony() # v2.0: the stagger-and-shatter beat, fast-forwarded
	check(m.state == 4, "boss death clears the wave to the aid pick (state=%d)" % m.state)
	check(m.logic.score >= 500, "boss score banked (score=%d)" % m.logic.score)

	# --- The Matriarch (wave 6) ---
	m.debug_setup_boss(6)
	check(str(m.boss.get("kind", "")) == "matriarch", "wave 6 fields the Matriarch")
	check(int(m.boss["hp"]) == 14, "Matriarch has 14 HP (got %d)" % int(m.boss.get("hp", -1)))
	check(int(m.boss["armor"]) == 6, "Matriarch wears 6 armor (got %d)" % int(m.boss.get("armor", -1)))
	check(m.logic.alive_count() == 33, "Matriarch escort is 3x11 (got %d)" % m.logic.alive_count())

	# Her dive cycle engages: force the timer and wait for the phases
	m.boss["dive_t"] = 0.01
	for i in 3000:
		if int(m.boss["lunge_phase"]) >= 2:
			break
		await _frames(1)
	check(int(m.boss["lunge_phase"]) >= 2, "Matriarch telegraphs and dives")

	# Brood: crossing two-thirds strength looses two young (armor eats
	# the first 6 hits; hp thresholds count wounds only)
	m.boss["lunge_phase"] = 0 # park her back in cruise for the hit tests
	for i in 11:
		m._hit_boss(Vector2(500, 150))
	check(m.brood.size() == 2, "brood released at two-thirds (got %d)" % m.brood.size())
	for i in 5:
		m._hit_boss(Vector2(500, 150))
	check(m.brood.size() == 4, "second brood at one-third (got %d)" % m.brood.size())
	for i in 4:
		m._hit_boss(Vector2(500, 150))
	check(m.boss.is_empty(), "twenty hits fell the Matriarch")
	check(not m.boss_dying.is_empty() and m.state == 1, "the death ceremony holds the wave open")
	m.debug_skip_ceremony() # v2.0: the stagger-and-shatter beat, fast-forwarded
	check(m.brood.is_empty(), "her brood scatters when she falls")
	check(m.state == 4, "Matriarch death clears to the aid pick (state=%d)" % m.state)

	# --- The Warden (wave 9) ---
	m.debug_setup_boss(9)
	check(str(m.boss.get("kind", "")) == "warden", "wave 9 fields the Warden")
	check(int(m.boss["hp"]) == 18, "Warden has 18 HP (got %d)" % int(m.boss.get("hp", -1)))
	check(int(m.boss["armor"]) == 8, "Warden wears 8 armor (got %d)" % int(m.boss.get("armor", -1)))

	# The raised shield turns arrows: no wound, no armor lost
	m.boss["shield"] = true
	m._hit_boss(Vector2(500, 150))
	check(int(m.boss["hp"]) == 18 and int(m.boss["armor"]) == 8, "shielded Warden loses nothing (hp=%d armor=%d)" % [int(m.boss["hp"]), int(m.boss["armor"])])
	# Shield down: armor eats the first hits, then he wounds and cracks
	m.boss["shield"] = false
	for i in 6:
		m._hit_boss(Vector2(500, 150))
	check(int(m.boss["armor"]) == 2 and int(m.boss["hp"]) == 18, "Warden armor absorbs first (armor=%d hp=%d)" % [int(m.boss["armor"]), int(m.boss["hp"])])
	for i in 8:
		m._hit_boss(Vector2(500, 150))
	check(int(m.boss["hp"]) == 12, "unshielded Warden wounds (hp=%d)" % int(m.boss["hp"]))
	check(int(m.boss["crack_stage"]) == 1, "Warden crack stage 1 at two-thirds (got %d)" % int(m.boss["crack_stage"]))
	for i in 12:
		m._hit_boss(Vector2(500, 150))
	check(m.boss.is_empty(), "twenty-six hits fell the Warden")
	check(not m.boss_dying.is_empty() and m.state == 1, "the death ceremony holds the wave open")
	m.debug_skip_ceremony() # v2.0: the stagger-and-shatter beat, fast-forwarded
	check(m.state == 4, "Warden death clears to the aid pick (state=%d)" % m.state)

	# --- The Custodian (wave 12, v0.18): the campaign's end ---
	m.debug_setup_boss(12)
	check(str(m.boss.get("kind", "")) == "custodian", "wave 12 fields the Custodian")
	check(int(m.boss["hp"]) == 24 and int(m.boss["armor"]) == 10, "Custodian stands 24 HP behind 10 armor (hp=%d armor=%d)" % [int(m.boss["hp"]), int(m.boss["armor"])])
	check(int(m.boss["score"]) == 2500, "the Custodian is worth 2,500 (got %d)" % int(m.boss["score"]))
	check(int(m.boss["phase"]) == 1, "he begins in THE SETTING")
	# Armor first, as ever
	for i in 10:
		m._hit_boss(Vector2(500, 150))
	check(int(m.boss["armor"]) == 0 and int(m.boss["hp"]) == 24, "his plates go before his stone (armor=%d hp=%d)" % [int(m.boss["armor"]), int(m.boss["hp"])])
	# Wound him to two-thirds: THE TENDING turns, warding flares
	for i in 8:
		m._hit_boss(Vector2(500, 150))
	check(int(m.boss["hp"]) == 16 and int(m.boss["phase"]) == 2, "at two-thirds he turns to THE TENDING (hp=%d phase=%d)" % [int(m.boss["hp"]), int(m.boss["phase"])])
	check(float(m.boss["phase_invuln"]) > 0.0, "the phase turn flares his warding")
	m._hit_boss(Vector2(500, 150))
	check(int(m.boss["hp"]) == 16, "a warding Custodian cannot be wounded (hp=%d)" % int(m.boss["hp"]))
	m.boss["phase_invuln"] = 0.0
	# The Tending looses gem motes
	m.boss["mote_t"] = 0.01
	m._update_custodian(0.05, 1.0, false)
	check(m.brood.size() == 2 and str(m.brood[0].get("kind", "")) == "mote", "the Tending releases gem motes (brood=%d)" % m.brood.size())
	m.brood.clear()
	# Gem lances: telegraphed, then they strike where the archer stands
	m._spawn_lance(m.archer_x + m.ARCHER_W * 0.5)
	check(m.lances.size() == 1, "a lance gathers over the archer")
	var lives_before: int = m.logic.lives
	m.invuln_t = 0.0
	m._update_lances(0.8)
	check(m.lances.is_empty(), "the lance strikes (its flash lives and dies inside one long step)")
	check(m.logic.lives == lives_before - 1 or m.invuln_t > 0.0, "standing in the strike costs the archer (lives=%d)" % m.logic.lives)
	# To one-third: THE UNMAKING, and the stone cracks
	for i in 8:
		m._hit_boss(Vector2(500, 150))
	check(int(m.boss["hp"]) == 8 and int(m.boss["phase"]) == 3, "at one-third he turns to THE UNMAKING (hp=%d phase=%d)" % [int(m.boss["hp"]), int(m.boss["phase"])])
	check(int(m.boss["crack_stage"]) == 1, "the Unmaking cracks him")
	m.boss["phase_invuln"] = 0.0
	# Fell him: the campaign ends — VICTORY (state 6), not the aid stall
	for i in 8:
		m._hit_boss(Vector2(500, 150))
	check(m.boss.is_empty(), "thirty-four hits fell the Custodian")
	check(not m.boss_dying.is_empty() and m.state == 1, "the death ceremony holds the wave open")
	m.debug_skip_ceremony() # v2.0: the stagger-and-shatter beat, fast-forwarded
	check(m.state == 6, "his fall at wave 12 is the victory (state=%d)" % m.state)
	check(m.victory_panel.visible, "THE VALLEY HOLDS panel shows")
	# The endless watch runs through the ordinary intermission
	m._victory_endless()
	check(m.state == 4, "the endless watch opens the aid pick (state=%d)" % m.state)
	m._pick_aid("none")
	check(m.logic.wave == 13, "wave 13 begins the endless watch (wave=%d)" % m.logic.wave)
	# His return at wave 24 is sterner — and just a boss
	m.debug_setup_boss(24)
	check(str(m.boss.get("kind", "")) == "custodian", "wave 24 fields him again")
	check(int(m.boss["hp"]) == 30 and int(m.boss["armor"]) == 13, "the returned Custodian is sterner (hp=%d armor=%d)" % [int(m.boss["hp"]), int(m.boss["armor"])])
	check(int(m.boss["score"]) == 5000, "and worth double (got %d)" % int(m.boss["score"]))

	print("BOSS FLOW ", "PASSED" if failures == 0 else "FAILED (%d)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
