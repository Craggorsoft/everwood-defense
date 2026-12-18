extends Node

## Dev tool: in-engine screenshots for visual QA under Xvfb.
##   xvfb-run godot --path . res://tests/shot.tscn

func _snap(name: String) -> void:
	for i in 20:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := get_viewport().get_texture().get_image()
	img.save_png("res://shots/" + name + ".png")
	print("SHOT: ", name)

func _ready() -> void:
	_run()

func _run() -> void:
	var packed: PackedScene = load("res://scenes/game.tscn")
	var m = packed.instantiate()
	add_child(m)
	print("SHOT ART FALLBACKS: ", m.art_fallbacks)
	await _snap("splash") # _snap's own frame wait lets the video roll
	m._leave_splash()
	await _snap("title")
	m._open_howto()
	await _snap("howto")
	m._close_howto()
	m.debug_setup_gameplay()
	await _snap("gameplay")
	m.debug_setup_wave3()
	await _snap("wave3")
	m.debug_setup_boss()
	await _snap("boss")
	m.debug_setup_boss(6)
	await _snap("boss6")
	m.debug_setup_boss(9)
	m.boss["shield"] = true # catch the shield ring up
	await _snap("boss9")
	m.debug_setup_boss(12)
	m.boss["phase"] = 2 # THE TENDING: motes out, a lance gathering
	m._release_motes()
	for mb in m.brood:
		mb["y"] = float(mb["y"]) - 120.0 # keep them high across the snap's slow frames
	m._spawn_lance(m.archer_x + m.ARCHER_W * 0.5)
	m.lances[0]["t"] = 99.0 # hold the telegraph ring open for the portrait
	await _snap("boss12")
	# Fell him for the victory portrait (warding zeroed between hits)
	while not m.boss.is_empty():
		m.boss["phase_invuln"] = 0.0
		m._hit_boss(Vector2(512, 180))
	m.debug_skip_ceremony()
	await _snap("victory")
	m.debug_setup_gameplay()
	m.debug_force_swoop()
	m.swooper["x"] = m.archer_x # screech height, right over the archer
	m.swooper["y"] = 428.0
	m.swooper["phase"] = 1
	m.swooper["t"] = -0.4 # beam grows into mid-descent across the snap's frames
	await _snap("screech")
	m.debug_setup_gameplay()
	m.debug_give_spell("starfall")
	m.debug_force_drop("frost", 350.0, 380.0)
	m.debug_force_drop("volley", 640.0, 300.0)
	await _snap("spells")
	m.debug_setup_aidpick()
	await _snap("aidpick")
	m.debug_setup_gameplay()
	m._burst(Vector2(430, 210), ["#a08b6d", "#d6c5a0", "#77644a"], 26, 190.0, 2.6, 330.0, 2.5)
	m._burst(Vector2(300, 150), ["#7f95ad", "#c8d4e2", "#ffb84a"], 20, 180.0, 2.6, 330.0, 2.5)
	for pt in m.parts:
		pt["ttl"] = 2.5
		pt["max"] = 2.5
	m.flash["1,5"] = 5.0
	await _snap("alive")
	m.start_game()
	await _snap("arttest")
	print("SHOTS DONE")
	get_tree().quit(0)
