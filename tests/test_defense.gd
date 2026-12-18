extends SceneTree

## Headless logic tests for scripts/logic.gd — run:
## godot --headless --path . --script tests/test_defense.gd

var failures := 0

func check(cond: bool, name: String) -> void:
	if cond:
		print("PASS: ", name)
	else:
		failures += 1
		printerr("FAIL: ", name)

func _init() -> void:
	var L = preload("res://scripts/logic.gd")
	var g = L.new()

	# Formation & scoring (Wave 1 pure classic)
	check(g.alive_count() == 55, "formation starts at 55")
	var total := 0
	for row in L.ROWS:
		total += L.ROW_SCORES[row] * L.COLS
	check(total == 990, "full formation worth 990 (got %d)" % total)
	check(L.ROW_KINDS == ["bat", "wolf", "wolf", "rat", "rat"], "row kinds bat/wolf/wolf/rat/rat")
	check(g.kill(0, 3) == 30, "bat worth 30")
	check(g.kill(0, 3) == 0, "double kill worth 0")
	check(g.kill(4, 0) == 10, "rat worth 10")
	check(g.alive_count() == 53, "alive count drops")

	# Speed-up: interval strictly shrinks as the formation thins
	var g2 = L.new()
	var prev := g2.march_interval()
	var monotonic := true
	for row in L.ROWS:
		for col in L.COLS:
			g2.kill(row, col)
			var iv := g2.march_interval()
			if iv > prev + 0.0001:
				monotonic = false
			prev = iv
		if g2.alive_count() == 0:
			break
	check(monotonic, "march interval never grows as monsters die")
	check(L.new().march_interval() > 0.9, "full formation interval ~1s (got %.3f)" % L.new().march_interval())
	var g3 = L.new()
	for col in L.COLS:
		for row in range(0, 4):
			g3.kill(row, col)
	check(g3.march_interval() < 0.25, "thin formation interval fast (got %.3f)" % g3.march_interval())

	# March: moves sideways, reverses + drops at the edge
	var g4 = L.new()
	var x0: float = g4.origin.x
	check(g4.march_step() == "move" and g4.origin.x > x0, "march moves right first")
	var saw_drop := false
	var y_before := 0.0
	for i in 200:
		y_before = g4.origin.y
		if g4.march_step() == "drop":
			saw_drop = true
			check(g4.origin.y > y_before, "drop descends")
			check(g4.dir == -1, "drop reverses direction")
			break
	check(saw_drop, "formation eventually hits the edge and drops")

	# Front of column
	var g5 = L.new()
	check(g5.front_row(2) == 4, "rat is front of a full column")
	g5.kill(4, 2)
	g5.kill(3, 2)
	check(g5.front_row(2) == 2, "wolf becomes front after rats die")
	for row in L.ROWS:
		g5.kill(row, 2)
	check(g5.front_row(2) == -1, "empty column has no front")

	# Landing
	var g6 = L.new()
	check(not g6.landed(652.0), "fresh formation has not landed")
	for i in 60:
		g6.origin.y += 20.0
		if g6.landed(652.0):
			break
	check(g6.landed(652.0), "descended formation lands")

	# Extra life: exactly once at 1,500
	var g7 = L.new()
	check(not g7.add_score(1000), "no extra life at 1000")
	check(g7.add_score(600), "extra life granted crossing 1500")
	check(g7.lives == 4, "lives 3 -> 4")
	check(not g7.add_score(2000), "extra life only once")

	# Rocks: silhouette, solidity, erosion
	var g8 = L.new()
	var full0: int = g8.rock_solid_count(0)
	check(full0 > 80 and full0 < L.ROCK_W * L.ROCK_H, "boulder silhouette mostly solid (%d/%d)" % [full0, L.ROCK_W * L.ROCK_H])
	check(g8.rock_solid(0, 0, 0), "stockade corner log stands full height")
	check(not g8.rock_solid(0, 2, 0), "stockade odd log pair stands one cell shorter")
	check(g8.rock_solid(0, 7, 4), "boulder centre solid")
	var removed: int = g8.erode(0, Vector2i(7, 4), 1.5)
	check(removed > 0, "erosion removes cells (%d)" % removed)
	check(not g8.rock_solid(0, 7, 4), "eroded centre is empty")
	check(g8.rock_solid_count(0) == full0 - removed, "erosion count consistent")
	check(g8.rock_solid_count(1) == full0, "other boulders untouched")

	# Arrow limit rule (count vs limit; Bram's aid raises the limit)
	check(L.can_fire(0, 1), "can fire with no arrow flying")
	check(not L.can_fire(1, 1), "cannot fire while the one arrow flies")
	check(L.can_fire(1, 2), "bram's aid allows a second arrow")
	check(not L.can_fire(2, 2), "even bram stops at two")

	# Dragon gold is always inside the hoard range (v0.16)
	var rng := RandomNumberGenerator.new()
	rng.seed = 777
	var ok := true
	for i in 60:
		var dg: int = g.dragon_gold(rng)
		if dg < L.DRAGON_GOLD_MIN or dg > L.DRAGON_GOLD_MAX:
			ok = false
	check(ok, "dragon gold always inside the hoard range")
	g.add_gold(40)
	g.add_gold(35)
	check(g.gold == 75, "gold accumulates (got %d)" % g.gold)
	g.reset_game()
	check(g.gold == 0, "gold resets with a new run")

	# Wave flow: clear -> next wave resets formation + rocks, starts lower
	var gg9 = L.new()
	gg9.erode(2, Vector2i(7, 4), 2.0)
	for row in L.ROWS:
		for col in L.COLS:
			gg9.kill(row, col)
	check(gg9.wave_cleared(), "wave cleared when all dead")
	var y1: float = gg9.origin.y
	gg9.next_wave()
	check(gg9.wave == 2 and gg9.alive_count() == 55, "next wave restores formation")
	check(gg9.origin.y > y1, "next wave starts lower")
	check(gg9.rock_solid_count(2) < full0, "v0.4: rock damage carries into the next wave")
	gg9.reset_game()
	check(gg9.rock_solid_count(2) == full0, "a fresh run restores the rocks")

	# Armours (DECIDED Nov 9): front row from Wave 3, 2 hits, cracked between, 20 pts
	var ga = L.new()
	check(ga.kind_for(4) == "rat", "wave 1 front row is rats")
	ga.wave = 2
	ga.reset_formation()
	check(ga.kind_for(4) == "rat", "wave 2 front row still rats")
	ga.wave = 3
	ga.reset_formation()
	check(ga.kind_for(4) == "armour", "wave 3 front row is armour")
	check(ga.kind_for(3) == "rat" and ga.kind_for(0) == "bat", "other rows unchanged on wave 3")
	check(ga.hp[ga.idx(4, 0)] == 2, "armour has 2 hp")
	check(ga.hp[ga.idx(3, 0)] == 1, "rat row still 1 hp on wave 3")
	var first: Dictionary = ga.damage(4, 0)
	check(not bool(first["killed"]) and bool(first["cracked"]) and int(first["points"]) == 0, "first armour hit cracks, no points")
	check(ga.is_alive(4, 0) and ga.is_cracked(4, 0), "cracked armour still marching")
	check(ga.front_row(0) == 4, "cracked armour is still the column front")
	var second: Dictionary = ga.damage(4, 0)
	check(bool(second["killed"]) and int(second["points"]) == 20, "second armour hit fells it for 20")
	check(not ga.is_alive(4, 0), "felled armour is dead")
	check(ga.front_row(0) == 3, "rat becomes front after armour falls")
	var w3total := 0
	var gb = L.new()
	gb.wave = 3
	gb.reset_formation()
	for row in L.ROWS:
		w3total += gb.score_for(row) * L.COLS
	check(w3total == 1100, "wave 3 formation worth 1100 (got %d)" % w3total)
	# Waves 1-2 via the real flow carry no armour
	var gc = L.new()
	gc.next_wave()
	check(gc.wave == 2 and gc.kind_for(4) == "rat", "flow wave 2 has no armour")
	gc.next_wave()
	check(gc.wave == 3 and gc.kind_for(4) == "armour", "flow wave 3 wakes the armours")

	# Companion aids (v0.4, Decision 5 = YES)
	var gd = L.new()
	check(gd.most_damaged_rock() == -1, "fresh rocks: nothing for Serra to mend")
	check(gd.serra_restore() == 0, "serra restores nothing when rocks are whole")
	gd.erode(1, Vector2i(7, 4), 2.2)
	gd.erode(3, Vector2i(7, 4), 1.2)
	check(gd.most_damaged_rock() == 1, "most-damaged boulder found")
	var damaged_count: int = gd.rock_solid_count(1)
	var restored: int = gd.serra_restore()
	check(restored > 0 and restored <= L.SERRA_RESTORE, "serra restores a chunk (%d)" % restored)
	check(gd.rock_solid_count(1) == damaged_count + restored, "serra restore count consistent")
	check(gd.rock_solid_count(3) < full0, "serra mends only the worst boulder")
	# Thal: march slows while the aid holds, and the flag clears next wave
	var ge = L.new()
	var base_iv: float = ge.march_interval()
	ge.set_aid("thal")
	check(ge.aid == "thal" and ge.thal_slow, "thal aid sets its flag")
	check(ge.march_interval() > base_iv * 1.3, "thal slows the march (%.3f -> %.3f)" % [base_iv, ge.march_interval()])
	ge.next_wave()
	check(ge.aid == "" and not ge.thal_slow, "aid flags clear on the next wave")
	# Pell: the blessed spare is consumed before a real life
	var gf = L.new()
	gf.set_aid("pell")
	check(gf.temp_life, "pell grants the spare")
	check(gf.lose_archer() == "temp" and gf.lives == 3 and not gf.temp_life, "spare archer takes the fall first")
	check(gf.lose_archer() == "life" and gf.lives == 2, "then a real archer is lost")
	gf.lives = 1
	check(gf.lose_archer() == "dead" and gf.lives == 0, "last archer falling ends the watch")
	# Bram & Edwin flags
	var gg = L.new()
	gg.set_aid("bram")
	check(gg.bram_bow, "bram aid sets its flag")
	gg.set_aid("edwin")
	check(gg.edwin_eye and not gg.bram_bow, "edwin aid sets its flag, clears bram")
	# Aids apply after next_wave in the real flow without being wiped
	var gh = L.new()
	gh.next_wave()
	gh.set_aid("thal")
	check(gh.wave == 2 and gh.thal_slow, "aid set after next_wave survives the formation reset")

	# --- Gale push-back (v0.9) ---
	var gale1 := DefenseLogic.new()
	gale1.reset_game()
	gale1.origin = Vector2(140, 300)
	check(gale1.push_back(), "gale moves a descended formation")
	check(gale1.origin == Vector2(124, 280), "gale undoes one descent and pushes toward the start column")
	gale1.origin = Vector2(96, 108)
	check(not gale1.push_back(), "gale does nothing at the start position")

	# --- Boss waves (v0.14) ---
	check(DefenseLogic.is_boss_wave(3) and DefenseLogic.is_boss_wave(12), "waves 3 and 12 are boss waves")
	check(not DefenseLogic.is_boss_wave(1) and not DefenseLogic.is_boss_wave(4), "waves 1 and 4 are not boss waves")
	var gboss := DefenseLogic.new()
	gboss.wave = 3
	gboss.reset_formation()
	check(gboss.boss_wave and gboss.alive_count() == 33, "boss wave fields a 3x11 escort (got %d)" % gboss.alive_count())
	check(gboss.origin.y == 224.0, "boss-wave escort starts under the boss, with time to fight (v0.14.1)")
	gboss.clear_formation()
	check(gboss.alive_count() == 0 and gboss.wave_cleared(), "clear_formation scatters the escort")

	if failures == 0:
		print("ALL TESTS PASSED")
	else:
		printerr("FAILURES: %d" % failures)
	quit(1 if failures > 0 else 0)
