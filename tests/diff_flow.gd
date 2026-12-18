extends Node

## Dev tool: verify v0.17 difficulty levels — the logic knobs (lives,
## march, formation rise), boss scaling, and cfg persistence.
##   godot --headless --path . res://tests/diff_flow.tscn

const L = preload("res://scripts/logic.gd")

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
	# --- Logic knobs ---
	var g = L.new()
	g.difficulty = "easy"
	g.reset_game()
	check(g.lives == 4, "easy watch stands four archers (got %d)" % g.lives)
	check(int(g.origin.y) == 62, "easy formation starts a row higher (y=%d)" % int(g.origin.y))
	var iv_easy: float = g.march_interval()
	g.difficulty = "normal"
	g.reset_game()
	check(g.lives == 3, "normal watch stands three archers")
	check(int(g.origin.y) == 108, "normal formation starts where it always did (y=%d)" % int(g.origin.y))
	var iv_normal: float = g.march_interval()
	g.difficulty = "arcade"
	g.reset_game()
	check(int(g.origin.y) == 154, "arcade formation starts a row lower (y=%d)" % int(g.origin.y))
	var iv_arcade: float = g.march_interval()
	check(iv_easy > iv_normal and iv_normal > iv_arcade, "march slows on easy, hurries on arcade (%.3f / %.3f / %.3f)" % [iv_easy, iv_normal, iv_arcade])
	# Boss escorts ignore the rise on every level
	g.difficulty = "arcade"
	g.wave = 3
	g.reset_formation()
	check(int(g.origin.y) == 224, "boss escort keeps its tuned start (y=%d)" % int(g.origin.y))

	# --- Scene: the pick, persistence, boss scaling ---
	var packed: PackedScene = load("res://scenes/game.tscn")
	var m = packed.instantiate()
	add_child(m)
	await _frames(5)
	check(m.diff_buttons.size() == 3, "title offers three difficulties")
	m._set_difficulty("easy")
	check(m.logic.difficulty == "easy" and str(m.settings["difficulty"]) == "easy", "the pick lands in logic and settings")
	m.settings["difficulty"] = "normal"
	m._load_settings()
	check(str(m.settings["difficulty"]) == "easy", "the pick persists through the cfg (got %s)" % str(m.settings["difficulty"]))
	m.debug_setup_boss(3)
	check(int(m.boss["hp"]) == 8 and int(m.boss["armor"]) == 4, "easy Greymaw is softer (hp=%d armor=%d)" % [int(m.boss["hp"]), int(m.boss["armor"])])
	m._set_difficulty("arcade")
	m.debug_setup_boss(3)
	check(int(m.boss["hp"]) == 13 and int(m.boss["armor"]) == 6, "arcade Greymaw is meaner (hp=%d armor=%d)" % [int(m.boss["hp"]), int(m.boss["armor"])])
	m._set_difficulty("normal")
	m.debug_setup_boss(3)
	check(int(m.boss["hp"]) == 10 and int(m.boss["armor"]) == 5, "normal Greymaw is the original (hp=%d armor=%d)" % [int(m.boss["hp"]), int(m.boss["armor"])])

	print("DIFF FLOW ", "PASSED" if failures == 0 else "FAILED (%d)" % failures)
	get_tree().quit(1 if failures > 0 else 0)
