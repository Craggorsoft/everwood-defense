extends Node

## Dev tool: the P4 trailer driver — plays a staged session through
## the shell while ffmpeg records the Xvfb display. Bot steering is
## sim.gd's (nearest front monster, fire when aligned). Markers print
## wall-clock seconds since the driver started, for the edit.
##   (recorded externally; see store/trailer notes in BUILD_NOTES)

var m: Node
var t0 := 0
var bot := false
var seg := 0
var seg_t := 0.0
var dragon_done := false

func _mark(name: String) -> void:
	print("SEG ", name, " ", snappedf((Time.get_ticks_msec() - t0) / 1000.0, 0.1))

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

func _ready() -> void:
	t0 = Time.get_ticks_msec()
	var shell = load("res://scenes/main.tscn").instantiate()
	add_child(shell)
	for i in 10:
		await get_tree().process_frame
	m = shell.get_node("Screen/SubViewport/Game")
	_mark("splash")

func _process(delta: float) -> void:
	if m == null:
		return
	seg_t += delta
	if bot and m.state == 1:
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
		if best_col >= 0:
			var row2: int = m.logic.front_row(best_col)
			var tx: float = m.logic.monster_pos(row2, best_col).x + 24.0
			m.archer_x = clampf(move_toward(ax, tx, 380.0 * delta) - 22.5, 24.0, 1024.0 - 24.0 - 45.0)
			if best_d < 7.0:
				m._try_fire()
	match seg:
		0: # splash -> title
			if seg_t >= 4.0:
				_key(KEY_ENTER)
				_mark("title")
				seg = 1
				seg_t = 0.0
		1: # title -> the watch
			if seg_t >= 2.5:
				_key(KEY_ENTER)
				_mark("wave1")
				bot = true
				seg = 2
				seg_t = 0.0
		2: # wave 1 play; the dragon crosses mid-segment
			if seg_t >= 3.5 and not dragon_done:
				dragon_done = true
				m.debug_setup_dragon()
			if seg_t >= 12.0:
				m.invuln_t = 30.0
				for r in 5:
					for c in 11:
						var guard := 0
						while m.logic.is_alive(r, c) and guard < 4:
							m.logic.damage(r, c)
							guard += 1
				if m.logic.wave_cleared() and m.boss.is_empty():
					m._wave_clear()
				_mark("aidpick")
				bot = false
				seg = 3
				seg_t = 0.0
		3: # the intermission, then Thal and a breath of wave 2
			if seg_t >= 3.0 and m.state == 4:
				m._pick_aid("thal")
				_mark("wave2")
				bot = true
				seg = 4
				seg_t = 0.0
		4:
			if seg_t >= 3.5:
				m.debug_setup_boss(3)
				m.message = "" # the debug helper's bar text isn't trailer material
				m.message_t = 0.0
				_mark("greymaw")
				seg = 5
				seg_t = 0.0
		5: # Greymaw
			if seg_t >= 9.0:
				m.debug_setup_gameplay()
				m.debug_force_swoop()
				_mark("screech")
				seg = 6
				seg_t = 0.0
		6: # the screech dive and beam
			if seg_t >= 5.5:
				m.debug_setup_boss(12)
				m.message = ""
				m.message_t = 0.0
				m.logic.lives = 9
				m.invuln_t = 2.0
				m.boss["phase"] = 2
				m._release_motes()
				_mark("custodian")
				seg = 7
				seg_t = 0.0
		7: # the Custodian, then his fall
			if seg_t >= 7.5:
				while not m.boss.is_empty():
					m.boss["phase_invuln"] = 0.0
					m._hit_boss(Vector2(512, 180))
				m.debug_skip_ceremony()
				_mark("victory")
				bot = false
				seg = 8
				seg_t = 0.0
		8:
			if seg_t >= 3.5:
				_mark("end")
				get_tree().quit(0)
