extends Control

## Everwood Defense shell (v0.10) — the arcade cabinet around the game.
## The game itself (scenes/game.tscn, scripts/main.gd) renders unchanged
## into a 1024x768 SubViewport; this shell frames that screen with the
## carved Everwood bezel (sprites/bezel.png — its window was measured from
## the generated art and punched during mastering, so the frame's own lip,
## wolf snout and all, overlaps the glass) and lays a CRT shader over it.
## Display settings live in the game's Esc menu; the game pushes changes
## through the "game_shell" group, and the shell also reads the same cfg
## at boot so the cabinet is right before the game even asks.

## v2.0: the bezel was re-mastered at 1448x1086 so its window holds the
## game's 1024x768 screen at exactly 1:1 — no more 0.885x shrink smearing
## the pixel art. The game renders crisp (nearest filtering) into a fixed
## 1024x768 SubViewport; only the finished cabinet image is scaled to the
## monitor, once, smoothly.
const SCREEN_RECT := Rect2(212, 165, 1024, 768) # matches the bezel's window
const FULL_RECT := Rect2(0, 0, 1448, 1086)
const GAME_SIZE := Vector2(1024, 768)

var screen_box: SubViewportContainer
var bezel_rect: TextureRect
var crt_mat: ShaderMaterial
var bezel_on := true
var crt_on := true

func _ready() -> void:
	add_to_group("game_shell")
	var cf := ConfigFile.new()
	if cf.load("user://defense.cfg") == OK:
		bezel_on = bool(cf.get_value("settings", "bezel", true))
		crt_on = bool(cf.get_value("settings", "crt", true))
	var bg := ColorRect.new()
	bg.name = "Backdrop"
	bg.color = Color("#05070a")
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	screen_box = SubViewportContainer.new()
	screen_box.name = "Screen"
	screen_box.stretch = false
	screen_box.size = GAME_SIZE
	# Smooth only the final cabinet-level scale; inside, nearest rules.
	screen_box.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	var vp := SubViewport.new()
	vp.name = "SubViewport"
	vp.size = Vector2i(1024, 768)
	# Without the 2D size override, the project's canvas_items stretch
	# lays the game's canvas out at the root window's 1280x960 and crops
	# it — panels centre on the wrong width and right-anchored HUD runs
	# off the edge. The override pins the game's world to 1024x768.
	vp.size_2d_override = Vector2i(1024, 768)
	vp.size_2d_override_stretch = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	screen_box.add_child(vp)
	add_child(screen_box)
	var game = load("res://scenes/game.tscn").instantiate()
	game.name = "Game"
	vp.add_child(game)
	crt_mat = ShaderMaterial.new()
	crt_mat.shader = load("res://scripts/crt.gdshader")
	screen_box.material = crt_mat
	bezel_rect = TextureRect.new()
	bezel_rect.name = "Bezel"
	bezel_rect.set_anchors_preset(Control.PRESET_FULL_RECT)
	bezel_rect.stretch_mode = TextureRect.STRETCH_SCALE
	bezel_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if ResourceLoader.exists("res://sprites/bezel.png"):
		bezel_rect.texture = load("res://sprites/bezel.png")
	add_child(bezel_rect)
	apply_display(bezel_on, crt_on)

## Called by the game (group "game_shell") when its display settings change,
## and once here at boot.
func apply_display(b: bool, c: bool) -> void:
	bezel_on = b
	crt_on = c
	if bezel_rect == null or screen_box == null:
		return
	bezel_rect.visible = bezel_on
	if bezel_on:
		screen_box.position = SCREEN_RECT.position
		screen_box.scale = Vector2.ONE
	else:
		# Bezel off: the 4:3 screen fills the 4:3 window, scaled once.
		var k := FULL_RECT.size.y / GAME_SIZE.y
		screen_box.position = (FULL_RECT.size - GAME_SIZE * k) * 0.5
		screen_box.scale = Vector2(k, k)
	if crt_mat != null:
		crt_mat.set_shader_parameter("enabled", crt_on)
