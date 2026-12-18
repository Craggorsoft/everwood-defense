extends Node

## Dev tool: the P4 store screenshots — staged like shot.gd but driven
## through the SHELL, so the framing is the true player view (the bare
## game scene lays its HUD out to the 1280-wide dev window and crops
## wrong). Cleaned for the itch page: believable scores, no debug
## strings, no staging floats. Saved into store/shots/ at the screen
## region's native 906x680.
##   xvfb-run godot --path . res://tests/store_shots.tscn

const SCREEN := Rect2i(187, 146, 906, 680) # shell.gd's SCREEN_RECT

func _snap(m, name: String) -> void:
	m.message = ""
	m.message_t = 0.0
	m._update_hud()
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.get_region(SCREEN).save_png("res://store/shots/" + name + ".png")
	print("STORE SHOT: ", name)

func _ready() -> void:
	_run()

func _run() -> void:
	DirAccess.make_dir_recursive_absolute("res://store/shots")
	var shell = load("res://scenes/main.tscn").instantiate()
	add_child(shell)
	for i in 10:
		await get_tree().process_frame
	var m = shell.get_node("Screen/SubViewport/Game")
	m._leave_splash()
	# 1 — the Custodian (hero shot)
	m.debug_setup_boss(12)
	m.logic.score = 8450
	m.boss["phase"] = 2 # THE TENDING: motes out, a lance gathering
	m._release_motes()
	for mb in m.brood:
		mb["y"] = float(mb["y"]) - 120.0
	m._spawn_lance(m.archer_x + m.ARCHER_W * 0.5)
	m.lances[0]["t"] = 99.0
	await _snap(m, "custodian")
	# 2 — THE VALLEY HOLDS (pre-set past the extra-archer threshold so
	# the kill doesn't announce one; floats cleared after the fall)
	m.logic.score = 5950
	while not m.boss.is_empty():
		m.boss["phase_invuln"] = 0.0
		m._hit_boss(Vector2(512, 180))
	m.floats.clear()
	await _snap(m, "victory")
	# 3 — wave 1, dragon crossing with its gold revealed
	m.debug_setup_gameplay()
	m.logic.score = 340
	await _snap(m, "gameplay")
	# 4 — the screech dive, beam mid-descent
	m.debug_setup_gameplay()
	m.logic.score = 340
	m.debug_force_swoop()
	m.swooper["x"] = m.archer_x
	m.swooper["y"] = 428.0
	m.swooper["phase"] = 1
	m.swooper["t"] = -0.4
	await _snap(m, "screech")
	# 5 — a spell caught, another falling
	m.debug_setup_gameplay()
	m.logic.score = 340
	m.debug_give_spell("starfall")
	m.debug_force_drop("frost", 350.0, 380.0)
	m.debug_force_drop("volley", 640.0, 300.0)
	await _snap(m, "spells")
	# 6 — the intermission, gold in hand so the pack train is open
	m.debug_setup_aidpick()
	m.logic.score = 340
	m.logic.gold = 135
	m._refresh_shop()
	await _snap(m, "aidpick")
	print("STORE SHOTS DONE")
	get_tree().quit(0)
