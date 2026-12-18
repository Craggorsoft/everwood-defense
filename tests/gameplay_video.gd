extends Node

## Dev tool: the v2.0 YouTube gameplay cut (30 s). Plays a staged run
## through the cabinet shell; render it with Godot's movie writer so
## frames are deterministic and the game's own effects are in the mix:
##   xvfb-run -a -s "-screen 0 1448x1086x24" godot --path . \
##     --write-movie /tmp/gameplay.avi --fixed-fps 30 tests/gameplay_video.tscn
## Music is muted in the render (the Ambience bus) so one score can be
## laid under the whole cut in the edit. SEG lines print the game time
## of each beat.

var m: Node
var bot := false
var t := 0.0
var beat := 0

func _mark(name: String) -> void:
	print("SEG ", name, " ", snappedf(t, 0.1))

func _quiet_bar() -> void:
	m.message = ""
	m.message_t = 0.0

func _ready() -> void:
	var shell = load("res://scenes/main.tscn").instantiate()
	add_child(shell)
	for i in 6:
		await get_tree().process_frame
	m = shell.get_node("Screen/SubViewport/Game")
	m.settings["captain"] = "WREN"
	m.settings["seen_prologue"] = true
	m.settings["sound"] = true
	m.settings["effects"] = 8
	m.settings["ambience"] = 0   # music and ambience out; the edit lays the score
	m._apply_audio_settings()
	m.start_game()
	m.logic.lives = 9
	bot = true
	_mark("wave1")

func _bot(delta: float) -> void:
	if not bot or m.state != 1:
		return
	var ax: float = m.archer_x + 22.5
	var best_col := -1
	var best_d := 1e9
	for col in 11:
		var row: int = m.logic.front_row(col)
		if row >= 0:
			var cx: float = m.logic.monster_pos(row, col).x + 24.0
			var d := absf(cx - ax)
			if d < best_d:
				best_d = d
				best_col = col
	var tx := 512.0
	if best_col >= 0:
		tx = m.logic.monster_pos(m.logic.front_row(best_col), best_col).x + 24.0
	elif not m.boss.is_empty():
		tx = float(m.boss["x"]) + Vector2(m.boss["size"]).x * 0.5
		best_d = absf(tx - ax)
	m.archer_x = clampf(move_toward(ax, tx, 380.0 * delta) - 22.5, 24.0, 1024.0 - 24.0 - 45.0)
	if best_d < 7.0:
		m._try_fire()

func _kill_formation() -> void:
	for r in 5:
		for c in 11:
			var guard := 0
			while m.logic.is_alive(r, c) and guard < 4:
				m.logic.damage(r, c)
				guard += 1

func _process(delta: float) -> void:
	if m == null:
		return
	t += delta
	_bot(delta)
	match beat:
		0:
			if t >= 1.0: # the dragon crosses
				m.dragon = {"x": -120.0, "dir": 1.0, "gold": 57, "revealed": false}
				beat = 1
		1:
			if t >= 3.4: # a wolf howls and raids the stockade
				m._start_raid()
				_mark("raid")
				beat = 2
		2:
			if t >= 7.0: # caught magic
				m.debug_give_spell("starfall")
				m._cast_spell()
				_mark("starfall")
				beat = 3
		3:
			if t >= 9.8: # the wave falls; the companions step forward
				m.invuln_t = 30.0
				_kill_formation()
				if m.logic.wave_cleared() and m.boss.is_empty():
					m._wave_clear()
				bot = false
				_mark("aidpick")
				beat = 4
		4:
			if t >= 13.0: # Bram, then Greymaw's entrance (name card and descent)
				m._pick_aid("bram")
				m.logic.wave = 2
				m.logic.next_wave()
				m._maybe_spawn_boss()
				m.state = 1
				m.logic.lives = 9
				m._update_hud()
				_quiet_bar()
				bot = true
				_mark("greymaw")
				beat = 5
		5:
			if t >= 21.0: # the screech: a bat breaks ranks and dives
				m.debug_setup_gameplay()
				m.debug_force_swoop()
				m.logic.lives = 9
				_quiet_bar()
				_mark("screech")
				beat = 6
		6:
			if t >= 24.2: # the Custodian, second phase, motes loose
				m.debug_setup_boss(12)
				_quiet_bar()
				m.logic.lives = 9
				m.invuln_t = 2.0
				m.boss["phase"] = 2
				m._release_motes()
				_mark("custodian")
				beat = 7
		7:
			if t >= 28.6: # he falls; the ceremony plays out
				while not m.boss.is_empty():
					m.boss["phase_invuln"] = 0.0
					m._hit_boss(Vector2(512, 180))
				bot = false
				_mark("fall")
				beat = 8
		8:
			if t >= 33.5:
				_mark("end")
				get_tree().quit(0)
