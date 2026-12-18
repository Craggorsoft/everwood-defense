extends Node

## Dev tool: bot-played soak under Xvfb.
##   xvfb-run godot --path . res://tests/sim.tscn
## Bot steers the archer under the nearest front monster and fires when aligned.
## Pass = scores real points, takes/produces fire, no crash over a long run.

var m: Node
var elapsed := 0.0

func _ready() -> void:
	Engine.time_scale = 4.0
	var packed: PackedScene = load("res://scenes/game.tscn")
	m = packed.instantiate()
	add_child(m)
	m.start_game()

func _process(delta: float) -> void:
	elapsed += delta
	if m.state == 4: # AID_PICK — the bot takes Thal (harmless, always valid)
		m._pick_aid("thal")
		return
	if m.state != 1 and m.state != 2: # PLAYING / WAVE_CLEAR
		if m.state == 3:
			_finish()
		return
	# Target: front monster of the column nearest the archer's centre.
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
	if elapsed >= 20.0:
		_finish()

func _finish() -> void:
	print("SIM: score=%d alive=%d wave=%d lives=%d state=%d" % [m.logic.score, m.logic.alive_count(), m.logic.wave, m.logic.lives, m.state])
	if m.logic.score >= 100:
		print("SIM PASSED")
		get_tree().quit(0)
	else:
		printerr("SIM FAILED — bot scored too little")
		get_tree().quit(1)
	set_process(false)
