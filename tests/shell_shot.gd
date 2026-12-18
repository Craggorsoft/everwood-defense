extends Node

## Dev tool: capture the shell (bezel + screen) with CRT on, then off,
## to separate shader geometry from layout. Saves shots/shell_crt_*.png.
##   xvfb-run godot --path . res://tests/shell_shot.tscn

func _ready() -> void:
	_run()

func _run() -> void:
	var shell = load("res://scenes/main.tscn").instantiate()
	add_child(shell)
	for i in 30:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/shell_crt_on.png")
	shell.get_node("Screen/SubViewport").get_texture().get_image().save_png("res://shots/game_vp.png")
	var game = shell.get_node("Screen/SubViewport/Game")
	print("screen_box rect: ", shell.screen_box.position, shell.screen_box.size)
	game.settings["crt"] = false
	game._push_display()
	for i in 10:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png("res://shots/shell_crt_off.png")
	print("SHELL SHOTS DONE")
	get_tree().quit()
