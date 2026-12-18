extends Node

## Dev tool: the P4 store screenshots — staged like shot.gd but driven
## through the SHELL, so the framing is the true player view (the bare
## game scene lays its HUD out to the 1280-wide dev window and crops
## wrong). Cleaned for the itch page: believable scores, no debug
## strings, no staging floats. Saved into store/shots/ at the screen
## region's native 1024x768 (v2.0: 1:1 in the bezel).
##   xvfb-run godot --path . res://tests/store_shots.tscn

const SCREEN := Rect2i(212, 165, 1024, 768) # shell.gd's SCREEN_RECT

func _snap(m, name: String) -> void:
	m.message = ""
	m.message_t = 0.0
	m._update_hud()
	for i in 40:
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
	m.debug_skip_ceremony()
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
	# --- v2.0 review captures (outside the project, for eyeballing) ---
	var rv := OS.get_environment("EW_REVIEW_DIR")
	if rv != "":
		await _review(m, rv)
	print("STORE SHOTS DONE")
	get_tree().quit(0)

func _rsnap(m, dir: String, name: String, frames := 40, keep_msg := false) -> void:
	if not keep_msg:
		m.message = ""
		m.message_t = 0.0
	m._update_hud()
	for i in frames:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png(dir + "/" + name + ".png")
	print("REVIEW SHOT: ", name)

func _review(m, dir: String) -> void:
	DirAccess.make_dir_recursive_absolute(dir)
	await _rsnap(m, dir, "r_aidpick_full", 60, true)
	m.aid_panel.visible = false
	m.settings["seen_prologue"] = true
	m.settings["captain"] = "WREN"
	m._show_title()
	await _rsnap(m, dir, "r_title", 30)
	m._start_prologue(false)
	m._show_prologue_panel(1)
	m.prologue_t = 6.0
	await _rsnap(m, dir, "r_prologue_cave", 20)
	m._show_prologue_panel(3)
	m.prologue_t = 6.0
	await _rsnap(m, dir, "r_prologue_march", 20)
	m._end_prologue()
	m._open_name_panel(false)
	await _rsnap(m, dir, "r_name", 20)
	m._close_name_panel()
	m._open_howto()
	await _rsnap(m, dir, "r_howto", 20)
	m._close_howto()
	# a mid-night wave (wave 7): the sky part-way to dawn, a wolf raid
	m.debug_setup_boss(6)
	m.boss.clear()
	m.logic.wave = 7
	m.logic.reset_formation()
	m.dawn_shown = m.logic.dawn()
	m.logic.score = 4210
	m.logic.streak = 12
	m._start_raid()
	m.raider["phase"] = 2
	m.raider["t"] = 0.3
	await _rsnap(m, dir, "r_wave7_raid", 12, true)
	# the boss name card mid-descent
	m.logic.wave = 8
	m.logic.next_wave()
	m._maybe_spawn_boss()
	m.boss_intro_t = 1.2
	await _rsnap(m, dir, "r_boss_card", 4, true)
	# the death ceremony, mid-stagger
	m.boss_intro_t = 0.0
	m.boss["y"] = float(m.boss["band_y"])
	m.boss["armor"] = 0
	m.boss["hp"] = 1
	m.boss["shield"] = false
	m._hit_boss(Vector2(512, 150))
	await _rsnap(m, dir, "r_ceremony", 50, true)
	m.debug_skip_ceremony()
	await _rsnap(m, dir, "r_shatter", 8, true)
