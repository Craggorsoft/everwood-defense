extends Node2D

## Everwood Defense — v1.1.1 (v1.0 was the store pass, launch plan P1:
## version identity, How to Play, rebindable controls, shake/flash
## toggles. v1.1 was P2: the score — "Night Watch", the designer's pick of
## three Runway candidates, an 85 s seamless loop on the Ambience bus.
## v1.1.1 is the designer's P3-checklist ask: every menu answers the gamepad
## D-pad — panels grab a focus home when they open, D-pad walks the
## controls, A confirms the focused one, and focus is released when a
## panel closes so play never inherits a menu control.
## v1.1.2 fixes the HUD wave label P4's true-view screenshots caught:
## two lines now, so "ARCHERS" can never clip off the right edge.)
## Space Invaders, faithfully, in the Everwood universe. Decisions (the designer, Nov 9, 2026):
## rocks-only cover, unnamed watch archer, gloom bolts, Wave 1 pure classic,
## Animated Armours (2-hit, cracked) on the front row from Wave 3 (added v0.2).
## Audio (v0.3): Runway-generated set approved by the designer (47 credits), mastered soft
## like Crawler-1.14; UI click reused from the crawler's approved set. No synth audio.
## Aids (v0.4): Decision 5 settled YES — between waves, pick one companion's aid
## for the next wave (Serra/Pell/Thal/Bram/Edwin) or none. Boulder damage now
## carries between waves; Serra's restore is how stone comes back.
## March (v0.5): the 1978 heartbeat — four separately generated low drum notes
## (the designer chose real notes over pitch-shifting one sample, 8 credits), tuned to
## F2/Eb2/D2/C2, one played per formation step on the Effects bus. The tempo is
## the march timer itself: it accelerates as the formation thins. No loop.
## Art (v0.6): full generated pixel-art set, approved by the designer after the test
## set (wolf was the style anchor; bat redesigned chunky; archer drawn bigger).
## Armour frame 2 is a mirror+bob derivation — the generated second armour was
## a different suit. Cracked variants carry PIL-drawn cracks. Sprites live in
## sprites/, keyed by art-tests/key_full.py; code maps remain as fallback.

const VERSION := "v1.1.2"
const VIEW := Vector2(1024, 768)
const GROUND_Y := 712.0
const DEFENSE_LINE_Y := 652.0
const ROCK_TOP := 596.0
const ROCK_CELL := 6.0
const ROCK_XS: Array[float] = [122.0, 372.0, 622.0, 872.0]
const ARCHER_Y := 656.0
const ARCHER_W := 45.0
const ARCHER_SPEED := 380.0
const ARROW_SPEED := 640.0
const BOLT_SPEEDS := {0: 330.0, 1: 255.0, 2: 255.0, 3: 235.0, 4: 235.0} # by row: bat plunging, wolf wavy, rat straight

enum State { TITLE, PLAYING, WAVE_CLEAR, GAME_OVER, AID_PICK, SPLASH, VICTORY }
var state: int = State.TITLE
var logic: DefenseLogic
var rng := RandomNumberGenerator.new()

var archer_x := 490.0
var arrows: Array = [] # {pos: Vector2} each; one in flight normally, two under Bram's aid
var bram_t := 0.0 # seconds of double-arrow time left this wave
var bolts: Array = [] # {pos, row, t, phase}
var march_t := 0.0
var bolt_t := 0.5
var frame_flip := false
var invuln_t := 0.0
var banner_t := 0.0
var time_s := 0.0

var dragon := {} # {x, dir, gold, revealed} — the hoard-carrier (v0.16; was the Watcher)
var dragon_t := 16.0
var swooper := {} # a formation bat gone rogue (v0.16): {row, col, x, y, phase, t, mark_x}
var swoop_t := 9.0
var stun_t := 0.0 # the screech's price: no move, no loose, while it lasts
var quiver_wave := false # shop Quiver: two arrows for the whole wave
var shop_bought := {} # per-intermission purchases, reset each aid pick
var shop_buttons: Array = []
var shop_gold_label: Label
var aid_note_label: Label
var boss := {} # active boss entity (v0.14): {kind, name, hp, max_hp, x, y, dir, size, band_y, speed, fire_t, lunge_t, lunge_phase, phase_t, anim_t, score, ...}
var boss_flash_t := 0.0
var brood: Array = [] # loose flyers (v0.15): the Matriarch's bats, the Custodian's motes {kind, x, y, dir, t}
var lances: Array = [] # the Custodian's gem lances (v0.18): {x, t} — telegraphed sky-strikes
var lance_flashes: Array = [] # {x, ttl}
var victory_panel: PanelContainer
var victory_detail: Label
var victory_done := false # wave 12's Custodian ends the campaign once; endless ones just die
var ui_layer: CanvasLayer = null
var splash_player: VideoStreamPlayer = null
var splash_layer: CanvasLayer = null
var splash_hint: Label = null

var floats: Array = [] # {pos, text, color, ttl}
var bursts: Array = [] # {pos, color, ttl}
# --- v0.8 "Alive" pass (the designer's Invaders X example): particles, gliding
# march, hit flashes, screen shake, a breathing backdrop. All presentation;
# logic.gd is untouched and collisions still use the discrete logic grid.
var parts: Array = [] # {pos, vel, ttl, max, color, size, grav}
var prev_origin := Vector2(96, 108)
var march_parity := 0
var shake := 0.0
var flash: Dictionary = {} # "row,col" -> seconds left on the hit flash
var motes: Array = [] # {pos, phase, speed, warm}
var mist_tex: Texture2D = null
var shoot_star: Dictionary = {}
var shoot_t := 7.0
var sweep_t := 0.0
# --- v0.11 magic pop: shockwave rings, starfall beams, screen flashes ---
var rings: Array = [] # {pos, r, max_r, color, ttl, max_ttl}
var beams: Array = [] # {pos, ttl}
var flash_col := Color(1, 1, 1)
var flash_t := 0.0
var flash_max := 1.0
var gem_mote_t := 0.0
var gem_alt := 0
var frost_spark_t := 0.0
var step_dust_t := 0.0
# --- v0.9: archer animation + falling sparks that grant spells ---
var walk_t := 0.0
var last_move_t := 0.0
var archer_face := 1.0
var kick_t := 0.0
var spell_label: Label = null
var aid_buttons: Array = []
var aid_index := 0
var drops: Array = [] # {pos, base_x, t, spell}
var stored_spell := ""
var frozen_t := 0.0
var starfall_left := 0
var starfall_t := 0.0
const DROP_CHANCE := 0.10
const SPELLS := {
	"volley": {"name": "EMBER VOLLEY", "color": "#ff9a4a"},
	"frost": {"name": "FROST NOVA", "color": "#7fd4ff"},
	"gale": {"name": "GALE CHARM", "color": "#9fe8a8"},
	"starfall": {"name": "STARFALL", "color": "#ffd98a"},
}
const KIND_PARTS := {
	"bat": ["#7f95ad", "#c8d4e2", "#5d7186"],
	"wolf": ["#a08b6d", "#d6c5a0", "#77644a"],
	"rat": ["#cbbfa5", "#a3967c", "#8ff5e4"],
	"armour": ["#9aa7ba", "#b08a4a", "#e8ecf2"],
	"watcher": ["#3fd8c2", "#a8fff2", "#2a9d8f"],
	"custodian": ["#3fd8c2", "#8a7a5c", "#e8ecf2"],
	"dragon": ["#ffd98a", "#ffb84a", "#b08a4a"],
	"wood": ["#8a6a45", "#a5825c", "#6e5233"],
}
var message := ""
var message_t := 0.0
var dragon_lines: Array[String] = [
	"Its scales are stamped like coins, every one.",
	"It was carrying coin off the deep roads.",
	"The valley's old tithe, come back as plunder.",
]
var dragon_line_i := 0

var scores: Array = [] # {name, score}
var entering_initials := false
var initials := ""

var settings := {"effects": 6, "ambience": 4, "fullscreen": true, "sound": true, "bezel": true, "crt": true, "difficulty": "normal", "shake": true, "flash": true, "keys": {}}
var diff_buttons := {}
var diff_note_label: Label
const DIFF_NOTES := {
	"easy": "A gentler watch: slower march, softer bosses, four archers.",
	"normal": "The watch as it has always stood.",
	"arcade": "The hard watch: faster, lower, meaner. Bragging rights only.",
}
var menu_open := false

var sfx := {} # name -> AudioStream
var march_notes: Array = [] # the four heartbeat notes, F2 Eb2 D2 C2
var march_player: AudioStreamPlayer
var march_i := 0
var fx_players: Array[AudioStreamPlayer] = []
var fx_i := 0
var amb_player: AudioStreamPlayer
var music_player: AudioStreamPlayer
var rock_sfx_t := 0.0

var tex := {} # kind -> Array[Texture2D] frames; "archer" single
var stars: Array = []
var bg_tex: Texture2D = null
var art_fallbacks: Array = [] # kinds running on code-drawn maps (v0.13)

var score_label: Label
var hi_label: Label
var wave_label: Label
var center_label: Label
var message_label: Label
var title_panel: PanelContainer
var title_scores_label: Label
var title_start_btn: Button
var title_howto_btn: Button
var over_again_btn: Button
var over_title_btn: Button
var howto_back_btn: Button
var over_panel: PanelContainer
var over_title: Label
var over_detail: Label
var initials_label: Label
var menu_panel: PanelContainer
var aid_panel: PanelContainer
var fx_slider: HSlider
var amb_slider: HSlider
var fs_check: CheckBox
var bezel_check: CheckBox
var crt_check: CheckBox
var sound_check: CheckBox
var shake_check: CheckBox
var flash_check: CheckBox
# --- v1.0 store pass: How to Play panel + rebindable controls ---
var howto_panel: PanelContainer
var howto_open := false
var rebinding := "" # action id being rebound; "" when idle
var bind_left := KEY_LEFT
var bind_right := KEY_RIGHT
var bind_fire := KEY_SPACE
var bind_cast := KEY_X
var bind_buttons := {} # action id -> Button
var title_keys_label: Label
const BIND_ACTIONS := {"left": "MOVE LEFT", "right": "MOVE RIGHT", "fire": "LOOSE ARROW", "cast": "CAST SPELL"}
const BIND_DEFAULTS := {"left": KEY_LEFT, "right": KEY_RIGHT, "fire": KEY_SPACE, "cast": KEY_X}

const PALETTES := {
	"bat": {"b": Color("#707d9c"), "w": Color("#49536e"), "e": Color("#5ff2da")},
	"wolf": {"b": Color("#7d6c59"), "d": Color("#57493a"), "t": Color("#57493a"), "l": Color("#5d4e3e"), "e": Color("#5ff2da")},
	"rat": {"b": Color("#96887a"), "d": Color("#6f6357"), "t": Color("#b08a7a"), "l": Color("#6f6357"), "e": Color("#5ff2da")},
	"archer": {"h": Color("#c99a54"), "s": Color("#eec39a"), "c": Color("#96682f"), "w": Color("#6b4423"), "i": Color("#d8d8d8"), "o": Color("#4a3421")},
	"watcher": {"r": Color("#3fd8c2"), "e": Color("#8ff5e4"), "p": Color("#083a33")},
	"armour": {"s": Color("#9aa7ba"), "d": Color("#5f6c82"), "b": Color("#b08a4a"), "e": Color("#ffb84a"), "x": Color("#2c3444")},
	"armour_cracked": {"s": Color("#8b98ad"), "d": Color("#5f6c82"), "b": Color("#b08a4a"), "e": Color("#ffb84a"), "x": Color("#232b3a")},
}

const SPRITES := {
	"bat": [
		[
			"..w.........w..",
			".www.......www.",
			".wwww..b..wwww.",
			"..wwwwbbbwwww..",
			"...wbbbbbbbw...",
			"....bbbbbbb....",
			"....be.b.eb....",
			".....bbbbb.....",
			"......b.b......",
			"...............",
		],
		[
			"...............",
			"....bbbbbbb....",
			"..bbbbbbbbbbb..",
			".wwbbbbbbbbbww.",
			".wwwbe.b.ebwww.",
			"..wwbbbbbbbww..",
			"...w.bbbbb.w...",
			"....b.b.b.b....",
			".....b...b.....",
			"...............",
		],
	],
	"wolf": [
		[
			"..d................",
			".ddd...............",
			".dbebbbbbbbbb......",
			"..bbbbbbbbbbbbbbt..",
			"...bbbbbbbbbbbbbtt.",
			"....bbbbbbbbbbbb...",
			"....l..l....l..l...",
			"....l..l....l..l...",
			"....l..l....l..l...",
			"...l....l..l....l..",
			"...................",
		],
		[
			"..d................",
			".ddd...............",
			".dbebbbbbbbbb......",
			"..bbbbbbbbbbbbbbt..",
			"...bbbbbbbbbbbbbtt.",
			"....bbbbbbbbbbbb...",
			"....l..l....l..l...",
			"...l....l..l....l..",
			"...l....l..l....l..",
			"....l..l....l..l...",
			"...................",
		],
	],
	"rat": [
		[
			".................",
			"..bbbbbbbbbb...tt",
			".dbebbbbbbbbbbtt.",
			"..bbbbbbbbbbbb...",
			"...bbbbbbbbbb....",
			"....bbbbbbbb.....",
			"....l.l..l.l.....",
			"...l...l....l....",
			".................",
		],
		[
			".................",
			"..bbbbbbbbbb...tt",
			".dbebbbbbbbbbbtt.",
			"..bbbbbbbbbbbb...",
			"...bbbbbbbbbb....",
			"....bbbbbbbb.....",
			"...l.l....l.l....",
			"....l..l.l...l...",
			".................",
		],
	],
	"archer": [
		[
			"....hhhhh......",
			"...hhhhhhh..w..",
			"...hhssshh..w..",
			"...hsssssh..wi.",
			"....sssss...w..",
			"...ccccccc..w..",
			"..ccccccc...w..",
			"..cccccccc..w..",
			"..cccccccc..w..",
			"...cccccc...w..",
			"...cccccc......",
			"....cccc.......",
			"....c..c.......",
			"....c..c.......",
			"...oo..oo......",
			"...............",
			"...............",
		],
	],
	"watcher": [
		[
			".....rrrrrrr.....",
			"...rr.......rr...",
			"..r...eeeee...r..",
			".r...eeeppee...r.",
			"..r...eeeee...r..",
			"...rr.......rr...",
			".....rrrrrrr.....",
			".................",
		],
	],
	"armour": [
		[
			".......bb.......",
			"......ssss......",
			".....ssssss.....",
			".....seeees.....",
			".....ssssss.....",
			"....dssssssd....",
			"...ddssbbssdd...",
			"...ddssssssdd...",
			"...dbbbbbbbbd...",
			"....sss..sss....",
			"....ss....ss....",
			"...dss....ssd...",
		],
		[
			".......bb.......",
			"......ssss......",
			".....ssssss.....",
			".....seeees.....",
			".....ssssss.....",
			"....dssssssd....",
			"...ddssbbssdd...",
			"...ddssssssdd...",
			"...dbbbbbbbbd...",
			"....sss..sss....",
			"...ss......ss...",
			"...ssd....dss...",
		],
	],
	"armour_cracked": [
		[
			".......bb.......",
			"......ssxs......",
			".....sssxss.....",
			".....seeees.....",
			".....sssxss.....",
			"....dsxxsssd....",
			"...ddssbbssdd...",
			"...ddsxxsssdd...",
			"...dbbbbbbbbd...",
			"....sss..sss....",
			"....ss....ss....",
			"...dss....ssd...",
		],
		[
			".......bb.......",
			"......ssxs......",
			".....sssxss.....",
			".....seeees.....",
			".....sssxss.....",
			"....dsxxsssd....",
			"...ddssbbssdd...",
			"...ddsxxsssdd...",
			"...dbbbbbbbbd...",
			"....sss..sss....",
			"...ss......ss...",
			"...ssd....dss...",
		],
	],
}

func _ready() -> void:
	rng.randomize()
	logic = DefenseLogic.new()
	_build_textures()
	_build_stars()
	_load_settings()
	_apply_fullscreen()
	_push_display()
	# Godot's built-in ui_accept ships with no gamepad binding, so a pad
	# could never press a focused button. Add A (v0.11).
	var joy_bound := false
	for e in InputMap.action_get_events("ui_accept"):
		if e is InputEventJoypadButton:
			joy_bound = true
	if not joy_bound:
		var ja := InputEventJoypadButton.new()
		ja.button_index = JOY_BUTTON_A
		InputMap.action_add_event("ui_accept", ja)
	# Menu focus navigation rides ui_up/down/left/right (v1.1.1, the designer:
	# "pick menu items with the controller d pad"). The engine defaults
	# carry the D-pad, but bind it explicitly so no export environment
	# can quietly drop it.
	for spec in [["ui_up", JOY_BUTTON_DPAD_UP], ["ui_down", JOY_BUTTON_DPAD_DOWN], ["ui_left", JOY_BUTTON_DPAD_LEFT], ["ui_right", JOY_BUTTON_DPAD_RIGHT]]:
		var has_it := false
		for e in InputMap.action_get_events(spec[0]):
			if e is InputEventJoypadButton and (e as InputEventJoypadButton).button_index == spec[1]:
				has_it = true
		if not has_it:
			var jb2 := InputEventJoypadButton.new()
			jb2.button_index = spec[1]
			InputMap.action_add_event(spec[0], jb2)
	_setup_audio()
	_load_scores()
	_build_ui()
	_show_title()
	_build_splash()
	if splash_player.stream != null:
		_enter_splash()
	set_process(true)

## Animated splash (v0.14.2, the designer's pick: "A — The Valley"): the valley
## video loops before the title; any key, click or pad press enters.
func _build_splash() -> void:
	splash_player = VideoStreamPlayer.new()
	splash_player.position = Vector2.ZERO
	splash_player.size = VIEW
	splash_player.expand = true
	splash_player.loop = true
	if ResourceLoader.exists("res://video/splash.ogv"):
		splash_player.stream = load("res://video/splash.ogv")
	splash_player.visible = false
	add_child(splash_player)
	splash_layer = CanvasLayer.new()
	splash_layer.layer = 5
	splash_layer.visible = false
	add_child(splash_layer)
	var title := _mk_label("EVERWOOD DEFENSE", 66, Color("#ffd98a"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	title.position = Vector2(62, 92)
	title.size = Vector2(900, 92)
	title.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	title.add_theme_constant_override("shadow_offset_x", 3)
	title.add_theme_constant_override("shadow_offset_y", 3)
	splash_layer.add_child(title)
	var sub := _mk_label("THE VALLEY HOLDS ITS BREATH", 19, Color("#9fd8cf"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	sub.position = Vector2(62, 192)
	sub.size = Vector2(900, 30)
	sub.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	sub.add_theme_constant_override("shadow_offset_x", 2)
	sub.add_theme_constant_override("shadow_offset_y", 2)
	splash_layer.add_child(sub)
	splash_hint = _mk_label("press any key", 21, Color("#f2e3c2"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	splash_hint.position = Vector2(62, 664)
	splash_hint.size = Vector2(900, 32)
	splash_hint.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.85))
	splash_hint.add_theme_constant_override("shadow_offset_x", 2)
	splash_hint.add_theme_constant_override("shadow_offset_y", 2)
	splash_layer.add_child(splash_hint)

func _enter_splash() -> void:
	state = State.SPLASH
	title_panel.visible = false
	ui_layer.visible = false
	splash_player.visible = true
	splash_layer.visible = true
	splash_player.play()

func _hide_splash() -> void:
	if splash_player != null:
		splash_player.stop()
		splash_player.visible = false
	if splash_layer != null:
		splash_layer.visible = false
	if ui_layer != null:
		ui_layer.visible = true

func _leave_splash() -> void:
	_hide_splash()
	_show_title()

func _build_stars() -> void:
	var sr := RandomNumberGenerator.new()
	sr.seed = 4242
	for i in 90:
		stars.append(Vector2(sr.randf_range(8, VIEW.x - 8), sr.randf_range(56, 540)))

func _build_textures() -> void:
	for kind in SPRITES.keys():
		var frames: Array = []
		for rows in SPRITES[kind]:
			frames.append(_texture_from_map(rows, PALETTES[kind]))
		tex[kind] = frames
	# Generated art set (approved by the designer Nov 10, 2026 after the test-set
	# pass; keyed and canvas-fitted by art-tests/key_full.py). Any kind
	# without files in sprites/ keeps its code-drawn maps above.
	var art := {
		"bat": ["bat.png", "bat_b.png"], "wolf": ["wolf.png", "wolf_b.png"],
		"wolf_dark": ["wolf_dark.png", "wolf_dark_b.png"],
		"rat": ["rat.png", "rat_b.png"], "armour": ["armour.png", "armour_b.png"],
		"armour_cracked": ["armour_cracked.png", "armour_cracked_b.png"],
		"dragon": ["dragon.png"], "dragon_r": ["dragon_r.png"], "archer": ["archer.png"],
		"greymaw": ["greymaw.png"],
		"matriarch": ["matriarch.png", "matriarch_b.png"],
		"warden": ["warden.png"], "warden_cracked": ["warden_cracked.png"],
		"custodian": ["custodian.png"], "custodian_cracked": ["custodian_cracked.png"],
	}
	var png_loaded := {}
	for kind in art:
		var frames: Array = []
		for f in art[kind]:
			var pth: String = "res://sprites/" + str(f)
			# ResourceLoader.exists, NOT FileAccess.file_exists: in an exported
			# PCK, FileAccess cannot see imported resources by their source
			# .png path (only the .import remap exists), so a FileAccess guard
			# silently skips every sprite and the code maps win. (v0.6 bug.)
			if ResourceLoader.exists(pth):
				var t := load(pth) as Texture2D
				if t:
					frames.append(t)
		if frames.size() == 1:
			frames = [frames[0], frames[0]]
		if frames.size() == 2:
			tex[kind] = frames
			png_loaded[kind] = true
	# Painted Everwood backdrop (v0.7): generated night-valley scene in
	# sprites/background.png. Loaded with ResourceLoader.exists — the
	# FileAccess guard is what silently killed v0.6's sprites in exports.
	if ResourceLoader.exists("res://sprites/background.png"):
		bg_tex = load("res://sprites/background.png") as Texture2D
	# Loader hardening (v0.13, from the Claude/ChatGPT review): record every
	# kind that silently fell back to its code-drawn map and say so LOUDLY.
	# The v0.6 export shipped old art precisely because this failure was
	# invisible; a fallback now prints ART FALLBACK ACTIVE in the run log.
	art_fallbacks.clear()
	for kind in art:
		if not png_loaded.has(kind):
			art_fallbacks.append(kind)
	if bg_tex == null:
		art_fallbacks.append("background")
	if art_fallbacks.is_empty():
		print("ART OK: all generated sprites loaded, no code-map fallbacks")
	else:
		printerr("ART FALLBACK ACTIVE — code-drawn maps in use for: ", art_fallbacks)
		push_warning("Everwood Defense art fallbacks: " + str(art_fallbacks))
	# Soft radial blob for drifting mist (code-made; no asset needed).
	var mimg := Image.create(128, 128, false, Image.FORMAT_RGBA8)
	for y in 128:
		for x in 128:
			var d := Vector2(x - 64, y - 64).length() / 64.0
			var a := clampf(1.0 - d, 0.0, 1.0)
			mimg.set_pixel(x, y, Color(1, 1, 1, a * a))
	mist_tex = ImageTexture.create_from_image(mimg)
	# Ambient motes — fireflies / rising embers over the valley floor.
	motes.clear()
	var mr := RandomNumberGenerator.new()
	mr.seed = 20261110
	for i in 14:
		motes.append({"pos": Vector2(mr.randf_range(30.0, 994.0), mr.randf_range(430.0, 690.0)), "phase": mr.randf_range(0.0, 6.28), "speed": mr.randf_range(4.0, 10.0), "warm": i % 3 == 0})

func _texture_from_map(rows: Array, palette: Dictionary) -> Texture2D:
	var w := 0
	for r in rows:
		w = maxi(w, (r as String).length())
	var img := Image.create(w, rows.size(), false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	for y in rows.size():
		var row: String = rows[y]
		for x in row.length():
			var ch := row[x]
			if palette.has(ch):
				img.set_pixel(x, y, palette[ch])
	img.resize(w * 3, rows.size() * 3, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)

# ---------- UI ----------

func _mk_label(text: String, size: int, color: Color, align := HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT) -> Label:
	var l := Label.new()
	l.text = text
	l.horizontal_alignment = align
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_color", color)
	return l

## Panel labels wrap (v0.11): only labels INSIDE panels — HUD labels keep
## their natural single-line size (a wrapped HUD label collapses).
func _wrap_labels(n: Node) -> void:
	if n is Label:
		(n as Label).autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for ch in n.get_children():
		_wrap_labels(ch)

func _centre_panel(p: PanelContainer) -> void:
	# Re-assert the built size first: a panel shown after dynamic text
	# changes can come back wearing a stale, ballooned layout size
	# (the v0.17 title panel grew 560 -> 928 wide this way).
	if p.has_meta("want_size"):
		p.size = p.get_meta("want_size")
	p.position = Vector2((VIEW.x - p.size.x) / 2.0, (VIEW.y - p.size.y) / 2.0)

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	ui_layer = layer
	add_child(layer)
	score_label = _mk_label("", 22, Color("#f2e3c2"))
	score_label.position = Vector2(24, 12)
	layer.add_child(score_label)
	hi_label = _mk_label("", 22, Color("#9fd8cf"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	hi_label.position = Vector2(362, 12)
	hi_label.size = Vector2(300, 30)
	layer.add_child(hi_label)
	wave_label = _mk_label("", 22, Color("#f2e3c2"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_RIGHT)
	# Two lines since v1.1.2: the one-line string outgrew its 276px box
	# once difficulty (v0.17) and the aid note joined it — right-aligned
	# overflow spilled past the screen's right edge in the real view,
	# clipping "ARCHERS" for players. The dev shots never caught it:
	# the bare scene's window is 1280 wide, the game's view is 1024.
	wave_label.position = Vector2(660, 8)
	wave_label.size = Vector2(340, 64)
	layer.add_child(wave_label)
	center_label = _mk_label("", 44, Color("#ffd98a"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	center_label.position = Vector2(112, 320)
	center_label.size = Vector2(800, 60)
	layer.add_child(center_label)
	message_label = _mk_label("", 20, Color("#bfe8df"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	message_label.position = Vector2(112, 726)
	message_label.size = Vector2(800, 30)
	layer.add_child(message_label)
	_build_title(layer)
	_build_gameover(layer)
	_build_victory(layer)
	_build_aidpick(layer)
	_build_menu(layer)
	_build_howto(layer)
	_update_hud()

func _panel(layer: CanvasLayer, w: float, h: float) -> PanelContainer:
	var p := PanelContainer.new()
	p.size = Vector2(w, h)
	p.set_meta("want_size", Vector2(w, h))
	p.position = Vector2((VIEW.x - w) / 2.0, (VIEW.y - h) / 2.0)
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.08, 0.13, 0.96)
	sb.border_color = Color("#3fd8c2")
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(10)
	sb.content_margin_left = 28
	sb.content_margin_right = 28
	sb.content_margin_top = 22
	sb.content_margin_bottom = 22
	p.add_theme_stylebox_override("panel", sb)
	layer.add_child(p)
	return p

func _build_title(layer: CanvasLayer) -> void:
	title_panel = _panel(layer, 560, 740)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	title_panel.add_child(vb)
	var t := _mk_label("EVERWOOD DEFENSE", 40, Color("#ffd98a"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(t)
	vb.add_child(_mk_label(VERSION + " — Space Invaders, Everwood style", 17, Color("#9fd8cf"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_mk_label("The cave has opened. They march at nightfall.\nHold the stockade until dawn.", 17, Color("#e8ddc4"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_mk_label("* BAT 30   ** WOLF 20   *** RAT 10   † DRAGON † gold", 16, Color("#bfe8df"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_mk_label("From Wave 3, the front row wakes: ARMOUR 20 — two hits, the first only cracks it.", 14, Color("#ffb84a"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_mk_label("Every third wave, something bigger leads them out. Fell it, and its pack scatters.", 14, Color("#ffb84a"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_mk_label("Between waves: one ally's free aid — and the pack train sells for dragon gold. The stockade keeps its scars; Serra can mend them.", 14, Color("#9fd8cf"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_mk_label("DIFFICULTY — keys 1 · 2 · 3", 14, Color("#a8b8c8"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	var drow := HBoxContainer.new()
	drow.alignment = BoxContainer.ALIGNMENT_CENTER
	drow.add_theme_constant_override("separation", 8)
	vb.add_child(drow)
	var dgroup := ButtonGroup.new()
	for dname in ["easy", "normal", "arcade"]:
		var db := Button.new()
		db.text = dname.to_upper()
		db.toggle_mode = true
		db.button_group = dgroup
		db.pressed.connect(func(): _set_difficulty(dname))
		drow.add_child(db)
		diff_buttons[dname] = db
	diff_note_label = _mk_label("", 14, Color("#9fd8cf"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	diff_note_label.custom_minimum_size = Vector2(0, 24)
	vb.add_child(diff_note_label)
	title_scores_label = _mk_label("", 17, Color("#f2e3c2"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	title_scores_label.custom_minimum_size = Vector2(0, 176)
	vb.add_child(title_scores_label)
	_set_difficulty(str(settings["difficulty"]), true)
	var brow := HBoxContainer.new()
	brow.alignment = BoxContainer.ALIGNMENT_CENTER
	brow.add_theme_constant_override("separation", 10)
	vb.add_child(brow)
	title_start_btn = Button.new()
	title_start_btn.text = "START THE WATCH"
	title_start_btn.pressed.connect(start_game)
	brow.add_child(title_start_btn)
	title_howto_btn = Button.new()
	title_howto_btn.text = "HOW TO PLAY"
	title_howto_btn.pressed.connect(_open_howto)
	brow.add_child(title_howto_btn)
	title_keys_label = _mk_label("", 15, Color("#a8b8c8"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(title_keys_label)
	_refresh_bind_ui()
	_wrap_labels(title_panel)
	# The two dynamic labels (difficulty note, ledger) take their text
	# after build; with autowrap on, a text set before the first layout
	# pass measures against zero width and the cached minimum height
	# explodes (the v0.17 title-panel balloon). Their lines are short —
	# they never needed wrapping. AFTER _wrap_labels, or it re-arms them.
	diff_note_label.autowrap_mode = TextServer.AUTOWRAP_OFF
	title_scores_label.autowrap_mode = TextServer.AUTOWRAP_OFF

## HOW TO PLAY (v1.0 store pass): the whole game on one panel, plus the
## rebindable controls. Opened from the title (button or H); Esc, BACK
## or pad B closes. While it is open, _input swallows the title's keys.
func _build_howto(layer: CanvasLayer) -> void:
	howto_panel = _panel(layer, 720, 724)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 6)
	howto_panel.add_child(vb)
	vb.add_child(_mk_label("HOW TO PLAY", 28, Color("#ffd98a"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_mk_label("THE WATCH — You are the watch archer on Everwood's stockade. The formation marches down the valley; if any monster reaches the ground line, the valley falls. Three archers stand the watch (four on Easy). Survive the wave, and the valley holds another night.", 14, Color("#e8ddc4")))
	vb.add_child(_mk_label("THE MARCH — Bats 30, wolves 20, rats 10. The fewer remain, the faster they march, and only the front monster of each column fires gloom bolts. From wave 3 the front row wakes as Animated Armour (20): two hits — the first only cracks it. Beware the bat that breaks ranks: its beam can stun you where you stand.", 14, Color("#e8ddc4")))
	vb.add_child(_mk_label("THE STOCKADE — Four stockades erode cell by cell under bolts and stray arrows alike, and they keep their scars between waves. Serra's aid mends the worst of them; the pack train's Timber rebuilds all four whole.", 14, Color("#e8ddc4")))
	vb.add_child(_mk_label("SPELLS — Some kills drop a falling spark. Catch it to hold a spell: Ember Volley, Frost Nova, Gale Charm or Starfall. One held at a time — a new catch replaces it. Cast with your cast key.", 14, Color("#e8ddc4")))
	vb.add_child(_mk_label("BETWEEN WAVES — Choose ONE companion's free aid for the next wave: Serra mends, Pell arms a spare archer, Thal slows the march, Bram doubles your arrows briefly, Edwin reveals the dragon's gold. The Pack Train also sells Timber, a Quiver, Starfire and a Blessing — for dragon gold.", 14, Color("#e8ddc4")))
	vb.add_child(_mk_label("THE DRAGON — Now and then a dragon crosses the high sky carrying gold. One arrow brings it down: gold only, never score. Spend it at the pack train.", 14, Color("#e8ddc4")))
	vb.add_child(_mk_label("BOSSES — Every third wave something bigger leads them out: Greymaw, the Matriarch, the Warden. Chip away their armour before the flesh beneath can bleed. On wave 12 comes THE CUSTODIAN, who sets the valley's glowing gems. Still it, and THE VALLEY HOLDS — stand down in glory, or hold the endless watch.", 14, Color("#e8ddc4")))
	vb.add_child(_mk_label("CONTROLS — click a binding, then press the new key (Esc cancels)", 15, Color("#ffd98a"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	for id in ["left", "right", "fire", "cast"]:
		var row := HBoxContainer.new()
		row.alignment = BoxContainer.ALIGNMENT_CENTER
		row.add_theme_constant_override("separation", 10)
		vb.add_child(row)
		var lab := _mk_label(str(BIND_ACTIONS[id]), 15, Color("#e8ddc4"))
		lab.custom_minimum_size = Vector2(150, 0)
		row.add_child(lab)
		var bb := Button.new()
		bb.custom_minimum_size = Vector2(170, 0)
		bb.pressed.connect(func(): rebinding = id; _refresh_bind_ui())
		row.add_child(bb)
		bind_buttons[id] = bb
	vb.add_child(_mk_label("A / D and E always work as alternates. Gamepad is fixed: stick or D-pad to move, A to loose, X to cast, Start for the menu.", 13, Color("#a8b8c8"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	howto_back_btn = Button.new()
	howto_back_btn.text = "BACK"
	howto_back_btn.pressed.connect(_close_howto)
	vb.add_child(howto_back_btn)
	_wrap_labels(howto_panel)
	_refresh_bind_ui()
	howto_panel.visible = false

func _open_howto() -> void:
	if state != State.TITLE or menu_open:
		return
	_play("click")
	howto_open = true
	_centre_panel(howto_panel)
	howto_panel.visible = true
	howto_back_btn.grab_focus()

func _close_howto() -> void:
	if not howto_open:
		return
	_play("click")
	howto_open = false
	rebinding = ""
	howto_panel.visible = false
	_refresh_bind_ui()
	title_start_btn.grab_focus()

func _build_gameover(layer: CanvasLayer) -> void:
	over_panel = _panel(layer, 520, 430)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 10)
	over_panel.add_child(vb)
	over_title = _mk_label("EVERWOOD HAS FALLEN", 30, Color("#ff9a7a"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(over_title)
	over_detail = _mk_label("", 18, Color("#f2e3c2"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(over_detail)
	initials_label = _mk_label("", 22, Color("#ffd98a"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	vb.add_child(initials_label)
	over_again_btn = Button.new()
	over_again_btn.text = "STAND AGAIN"
	over_again_btn.pressed.connect(start_game)
	vb.add_child(over_again_btn)
	over_title_btn = Button.new()
	over_title_btn.text = "BACK TO TITLE"
	over_title_btn.pressed.connect(_show_title)
	vb.add_child(over_title_btn)
	_wrap_labels(over_panel)

## THE VALLEY HOLDS (v0.18): the campaign's end screen. The Custodian
## is stilled; the gems he set burn on, unexplained — the designer's mystery
## keeps. From here the watch either stands down (the ledger takes the
## score through the usual initials flow) or holds the endless watch.
func _build_victory(layer: CanvasLayer) -> void:
	victory_panel = _panel(layer, 640, 470)
	var vb := VBoxContainer.new()
	vb.alignment = BoxContainer.ALIGNMENT_CENTER
	vb.add_theme_constant_override("separation", 12)
	victory_panel.add_child(vb)
	vb.add_child(_mk_label("THE VALLEY HOLDS", 36, Color("#ffd98a"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_mk_label("The Custodian stills. Its great gem dims to an ember — but the small ones it set in the valley walls burn on, quiet as ever. What they are for, it never said.\n\nThe pass stays shut. The valley stays yours.", 17, Color("#e8ddc4"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	victory_detail = _mk_label("", 18, Color("#f2e3c2"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	victory_detail.custom_minimum_size = Vector2(0, 52)
	vb.add_child(victory_detail)
	var endless := Button.new()
	endless.text = "HOLD THE ENDLESS WATCH"
	endless.pressed.connect(_victory_endless)
	vb.add_child(endless)
	var down := Button.new()
	down.text = "STAND DOWN"
	down.pressed.connect(_victory_stand_down)
	vb.add_child(down)
	vb.add_child(_mk_label("Enter: the endless watch · Esc: stand down", 14, Color("#a8b8c8"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	_wrap_labels(victory_panel)
	victory_detail.autowrap_mode = TextServer.AUTOWRAP_OFF # dynamic text; the balloon lesson
	victory_panel.visible = false

func _victory() -> void:
	state = State.VICTORY
	arrows.clear()
	bolts.clear()
	lances.clear()
	_play("waveclear")
	victory_detail.text = "Score %d   ·   Wave 12   ·   %s\nThe valley is held. The ledger takes your name when the watch ends." % [logic.score, logic.difficulty.to_upper()]
	_centre_panel(victory_panel)
	victory_panel.visible = true
	var fb := _first_button(victory_panel)
	if fb != null:
		fb.grab_focus()
	_update_hud()
	queue_redraw()

func _victory_endless() -> void:
	if state != State.VICTORY:
		return
	_play("click")
	victory_panel.visible = false
	_wave_clear() # the ordinary intermission: aid + pack train, then wave 13

func _victory_stand_down() -> void:
	if state != State.VICTORY:
		return
	victory_panel.visible = false
	_game_over("THE VALLEY HOLDS")

const AID_ORDER := ["serra", "pell", "thal", "bram", "edwin", "none"]
const AID_INFO := {
	"serra": ["1 · SERRA — haul logs", "re-raises the most-damaged stockade."],
	"pell": ["2 · PELL — a blessed spare", "the first fall this wave costs nothing."],
	"thal": ["3 · THAL — slow the march", "the formation marches slower all wave."],
	"bram": ["4 · BRAM — the second bow", "two arrows at once, first 10 seconds."],
	"edwin": ["5 · EDWIN — read the dragon", "names the dragon's gold as it crosses."],
	"none": ["6 · NO AID", "the watch holds as it is."],
}

## The pack train (v0.16): the dragon's gold, spent at the intermission.
const SHOP_ORDER := ["timber", "quiver", "starfire", "blessing"]
const SHOP_INFO := {
	"timber": ["7 · TIMBER — rebuild all", "Serra's crew re-raises every stockade, whole.", 50],
	"quiver": ["8 · QUIVER — twin arrows", "Bram's spare quiver: two arrows in flight, the whole wave.", 60],
	"starfire": ["9 · STARFIRE — a spell in hand", "Edwin primes a Starfall and puts it in yours, stored and ready.", 45],
	"blessing": ["0 · BLESSING — +1 archer", "Pell calls another watcher to the wall. A real extra archer.", 120],
}

func _build_aidpick(layer: CanvasLayer) -> void:
	aid_panel = _panel(layer, 930, 470)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 8)
	aid_panel.add_child(vb)
	vb.add_child(_mk_label("THE VALLEY HOLDS", 30, Color("#ffd98a"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_mk_label("Left: an ally's aid, free as ever. Right: the pack train — the dragon's gold, spent.", 15, Color("#e8ddc4"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	aid_note_label = _mk_label("", 15, Color("#9fd8cf"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	aid_note_label.custom_minimum_size = Vector2(0, 24)
	vb.add_child(aid_note_label)
	var cols := HBoxContainer.new()
	cols.add_theme_constant_override("separation", 18)
	vb.add_child(cols)
	var left := VBoxContainer.new()
	left.add_theme_constant_override("separation", 8)
	left.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(left)
	left.add_child(_mk_label("AN ALLY STEPS FORWARD", 15, Color("#ffd98a"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	for id in AID_ORDER:
		var b := Button.new()
		b.text = str(AID_INFO[id][0])
		b.pressed.connect(func(): _pick_aid(id))
		b.focus_entered.connect(func(): aid_note_label.text = str(AID_INFO[id][1]))
		b.mouse_entered.connect(func(): aid_note_label.text = str(AID_INFO[id][1]))
		left.add_child(b)
		aid_buttons.append(b)
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	right.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	cols.add_child(right)
	right.add_child(_mk_label("THE PACK TRAIN", 15, Color("#ffd98a"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	shop_gold_label = _mk_label("GOLD: 0", 16, Color("#ffd98a"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER)
	right.add_child(shop_gold_label)
	for id in SHOP_ORDER:
		var b := Button.new()
		b.text = "%s — %dg" % [str(SHOP_INFO[id][0]), int(SHOP_INFO[id][2])]
		b.pressed.connect(func(): _buy_shop(id))
		b.focus_entered.connect(func(): aid_note_label.text = str(SHOP_INFO[id][1]))
		b.mouse_entered.connect(func(): aid_note_label.text = str(SHOP_INFO[id][1]))
		right.add_child(b)
		shop_buttons.append(b)
	vb.add_child(_mk_label("Keys 1–6 choose the aid · 7–0 buy · Pad: D-pad moves, A confirms", 13, Color("#a8b8c8"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	_wrap_labels(aid_panel)
	aid_panel.visible = false

## A purchase at the pack train: gold down, goods applied at once,
## and the stall stays open — the aid is still to choose.
func _buy_shop(id: String) -> void:
	if state != State.AID_PICK or shop_bought.has(id):
		return
	var price := int(SHOP_INFO[id][2])
	if logic.gold < price:
		aid_note_label.text = "The pack master shakes his head — that's %d gold, and you haven't got it. The dragon pays better." % price
		return
	logic.gold -= price
	shop_bought[id] = true
	_play("click")
	match id:
		"timber":
			logic.reset_rocks()
		"quiver":
			quiver_wave = true
		"starfire":
			stored_spell = "starfall"
		"blessing":
			logic.lives += 1
	aid_note_label.text = "Bought: %s." % str(SHOP_INFO[id][0])
	_refresh_shop()
	_update_hud()
	queue_redraw()

func _refresh_shop() -> void:
	if shop_gold_label != null:
		shop_gold_label.text = "GOLD: %d" % logic.gold
	for i in SHOP_ORDER.size():
		var id: String = str(SHOP_ORDER[i])
		var b := shop_buttons[i] as Button
		if shop_bought.has(id):
			b.text = "%s — YOURS" % str(SHOP_INFO[id][0])
			b.disabled = true
		else:
			b.text = "%s — %dg" % [str(SHOP_INFO[id][0]), int(SHOP_INFO[id][2])]
			b.disabled = logic.gold < int(SHOP_INFO[id][2])

## The pick is made: advance the wave, apply the aid, resume play.
func _pick_aid(id: String) -> void:
	if state != State.AID_PICK:
		return
	_play("click")
	aid_panel.visible = false
	center_label.text = ""
	logic.next_wave()
	prev_origin = logic.origin
	_maybe_spawn_boss()
	bram_t = 0.0
	var note := ""
	if id != "none":
		var restored := logic.set_aid(id)
		match id:
			"serra":
				note = "Serra's crew re-raises the logs — %d cells back." % restored if restored > 0 else "Serra looks over the stockade: 'Whole, all of it. We rest.'"
			"pell":
				note = "Pell blesses the watch — a spare archer stands ready."
			"thal":
				note = "Thal speaks to the roots — their march slows."
			"bram":
				bram_t = 10.0
				note = "Bram lends his trick: two arrows in flight, while it lasts."
			"edwin":
				note = "Edwin watches the sky — he'll call the dragon's gold."
	if not boss.is_empty():
		var bmsgs := {
			"greymaw": "GREYMAW COMES, and his pack with him.",
			"matriarch": "THE MATRIARCH DESCENDS, and her brood with her.",
			"warden": "THE WARDEN HAS WOKEN, and his guard with him.",
			"custodian": "THE CUSTODIAN STIRS — the one who sets the gems.",
		}
		var bmsg: String = str(bmsgs[str(boss["kind"])])
		_set_message("Wave %d — %s%s" % [logic.wave, bmsg, (" " + note) if note != "" else ""])
	elif logic.wave == DefenseLogic.ARMOUR_FROM_WAVE:
		_set_message("Wave 3 — the Armours have woken. Two hits each; the first only cracks them." + (" " + note if note != "" else ""))
	elif note != "":
		_set_message("Wave %d. %s" % [logic.wave, note])
	else:
		_set_message("Wave %d — they come lower, and faster." % logic.wave)
	march_t = 0.0
	march_i = 0
	bolt_t = 0.8
	state = State.PLAYING
	_update_hud()
	queue_redraw()

func _build_menu(layer: CanvasLayer) -> void:
	menu_panel = _panel(layer, 460, 620)
	var vb := VBoxContainer.new()
	vb.add_theme_constant_override("separation", 10)
	menu_panel.add_child(vb)
	vb.add_child(_mk_label("GAME MENU", 26, Color("#ffd98a"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	vb.add_child(_mk_label("Effects volume (0–10)", 13, Color("#a8b8c8"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	fx_slider = HSlider.new()
	fx_slider.min_value = 0
	fx_slider.max_value = 10
	fx_slider.step = 1
	fx_slider.value_changed.connect(func(v): settings["effects"] = int(v); _apply_audio_settings())
	vb.add_child(fx_slider)
	vb.add_child(_mk_label("Ambience volume (0–10)", 13, Color("#a8b8c8"), HorizontalAlignment.HORIZONTAL_ALIGNMENT_CENTER))
	amb_slider = HSlider.new()
	amb_slider.min_value = 0
	amb_slider.max_value = 10
	amb_slider.step = 1
	amb_slider.value_changed.connect(func(v): settings["ambience"] = int(v); _apply_audio_settings())
	vb.add_child(amb_slider)
	fs_check = CheckBox.new()
	fs_check.text = "Fullscreen"
	fs_check.toggled.connect(func(on): settings["fullscreen"] = on; _apply_fullscreen())
	vb.add_child(fs_check)
	sound_check = CheckBox.new()
	sound_check.text = "Sound on"
	sound_check.toggled.connect(func(on): settings["sound"] = on; _apply_audio_settings())
	vb.add_child(sound_check)
	bezel_check = CheckBox.new()
	bezel_check.text = "Arcade bezel"
	bezel_check.toggled.connect(func(on): settings["bezel"] = on; _push_display())
	vb.add_child(bezel_check)
	crt_check = CheckBox.new()
	crt_check.text = "CRT filter"
	crt_check.toggled.connect(func(on): settings["crt"] = on; _push_display())
	vb.add_child(crt_check)
	shake_check = CheckBox.new()
	shake_check.text = "Screen shake"
	shake_check.toggled.connect(func(on): settings["shake"] = on)
	vb.add_child(shake_check)
	flash_check = CheckBox.new()
	flash_check.text = "Flash effects"
	flash_check.toggled.connect(func(on): settings["flash"] = on)
	vb.add_child(flash_check)
	var resume := Button.new()
	resume.text = "RESUME"
	resume.pressed.connect(_close_menu)
	vb.add_child(resume)
	var save_title := Button.new()
	save_title.text = "SAVE & EXIT TO TITLE"
	save_title.pressed.connect(func(): _save_settings(); _close_menu(); _show_title())
	vb.add_child(save_title)
	var quit_btn := Button.new()
	quit_btn.text = "EXIT TO DESKTOP"
	quit_btn.pressed.connect(func(): _save_settings(); get_tree().quit())
	vb.add_child(quit_btn)
	_wrap_labels(menu_panel)
	menu_panel.visible = false

func _open_menu() -> void:
	_play("click")
	menu_open = true
	fx_slider.value = int(settings["effects"])
	amb_slider.value = int(settings["ambience"])
	_centre_panel(menu_panel)
	fs_check.button_pressed = bool(settings["fullscreen"])
	sound_check.button_pressed = bool(settings["sound"])
	bezel_check.button_pressed = bool(settings["bezel"])
	crt_check.button_pressed = bool(settings["crt"])
	shake_check.button_pressed = bool(settings["shake"])
	flash_check.button_pressed = bool(settings["flash"])
	menu_panel.visible = true
	fx_slider.grab_focus() # the pad's home in the menu (v1.1.1)

func _close_menu() -> void:
	_play("click")
	menu_open = false
	menu_panel.visible = false
	get_viewport().gui_release_focus()
	_save_settings()

# ---------- Settings & scores ----------

## Display settings are rendered by the shell (bezel + CRT live outside
## the game's viewport); push them through its group. No-op in the dev
## scenes, where the game runs bare.
func _push_display() -> void:
	get_tree().call_group("game_shell", "apply_display", bool(settings["bezel"]), bool(settings["crt"]))

func _load_settings() -> void:
	var cf := ConfigFile.new()
	if cf.load("user://defense.cfg") == OK:
		for k in settings.keys():
			settings[k] = cf.get_value("settings", k, settings[k])
	logic.difficulty = str(settings["difficulty"])
	_apply_keybinds()

## Rebindable controls (v1.0): settings["keys"] holds a keycode per
## action; anything missing keeps its default. The alternates (A/D for
## movement, E for cast) are permanent and documented as such.
func _apply_keybinds() -> void:
	var saved: Dictionary = settings.get("keys", {})
	bind_left = int(saved.get("left", BIND_DEFAULTS["left"]))
	bind_right = int(saved.get("right", BIND_DEFAULTS["right"]))
	bind_fire = int(saved.get("fire", BIND_DEFAULTS["fire"]))
	bind_cast = int(saved.get("cast", BIND_DEFAULTS["cast"]))
	_refresh_bind_ui()

func _bind_of(id: String) -> int:
	match id:
		"left": return bind_left
		"right": return bind_right
		"fire": return bind_fire
		"cast": return bind_cast
	return 0

func _set_bind(id: String, keycode: int) -> void:
	match id:
		"left": bind_left = keycode
		"right": bind_right = keycode
		"fire": bind_fire = keycode
		"cast": bind_cast = keycode
	var saved: Dictionary = settings.get("keys", {})
	saved[id] = keycode
	settings["keys"] = saved
	_save_settings()
	_refresh_bind_ui()

func _refresh_bind_ui() -> void:
	for id in bind_buttons.keys():
		var b := bind_buttons[id] as Button
		b.text = "PRESS A KEY…" if rebinding == id else OS.get_keycode_string(_bind_of(id))
	if title_keys_label != null:
		title_keys_label.text = "Move: %s / %s (or A / D)      Loose: %s      Cast: %s (or E)\nEsc: menu      One arrow in flight — Bram bends that rule, briefly.\nGamepad: stick or D-pad · A loose · X spell · Start menu" % [OS.get_keycode_string(bind_left), OS.get_keycode_string(bind_right), OS.get_keycode_string(bind_fire), OS.get_keycode_string(bind_cast)]

## The title-screen difficulty pick (v0.17): persists like every other
## setting, and logic hears about it at once.
func _set_difficulty(dname: String, silent := false) -> void:
	settings["difficulty"] = dname
	logic.difficulty = dname
	for k in diff_buttons.keys():
		(diff_buttons[k] as Button).set_pressed_no_signal(k == dname)
	if diff_note_label != null:
		diff_note_label.text = str(DIFF_NOTES[dname])
	if not silent:
		_play("click")
		_save_settings()
	_update_hud()

func _save_settings() -> void:
	var cf := ConfigFile.new()
	for k in settings.keys():
		cf.set_value("settings", k, settings[k])
	cf.save("user://defense.cfg")

func _apply_fullscreen() -> void:
	if bool(settings["fullscreen"]):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	else:
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)

# ---------- Audio (Runway set, v0.3) ----------

func _setup_audio() -> void:
	for bus_name in ["Effects", "Ambience"]:
		if AudioServer.get_bus_index(bus_name) == -1:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus_name)
			AudioServer.set_bus_send(AudioServer.bus_count - 1, "Master")
	for key in ["arrow", "hit", "crack", "fall", "rock", "bolt", "down", "watcher", "waveclear", "gameover", "click"]:
		sfx[key] = load("res://audio/sfx_%s.mp3" % key)
	for i in range(1, 5):
		march_notes.append(load("res://audio/sfx_march%d.mp3" % i))
	march_player = AudioStreamPlayer.new()
	march_player.bus = "Effects"
	add_child(march_player)
	for i in 6:
		var p := AudioStreamPlayer.new()
		p.bus = "Effects"
		add_child(p)
		fx_players.append(p)
	amb_player = AudioStreamPlayer.new()
	amb_player.bus = "Ambience"
	var amb_stream: AudioStreamMP3 = load("res://audio/sfx_ambience.mp3")
	amb_stream.loop = true
	amb_player.stream = amb_stream
	add_child(amb_player)
	# The score (v1.1, launch plan P2): "Night Watch" — generated via
	# Runway (eleven-music-v2.5), the designer's pick of three candidates,
	# mastered to a seamless 85 s loop at bed level (RMS -25 dB) so the
	# march stays the heartbeat. Rides the Ambience bus and its slider.
	music_player = AudioStreamPlayer.new()
	music_player.bus = "Ambience"
	var music_stream: AudioStreamMP3 = load("res://audio/music_night_watch.mp3")
	music_stream.loop = true
	music_player.stream = music_stream
	add_child(music_player)
	_apply_audio_settings()
	if bool(settings["sound"]):
		amb_player.play()
		music_player.play()

func _apply_audio_settings() -> void:
	for pair in [["Effects", "effects"], ["Ambience", "ambience"]]:
		var bi := AudioServer.get_bus_index(pair[0])
		if bi == -1:
			continue
		var v := int(settings[pair[1]])
		AudioServer.set_bus_volume_db(bi, -60.0 if v <= 0 else linear_to_db(float(v) / 10.0))
		AudioServer.set_bus_mute(bi, not bool(settings["sound"]))
	if amb_player:
		if bool(settings["sound"]) and not amb_player.playing:
			amb_player.play()
		elif not bool(settings["sound"]) and amb_player.playing:
			amb_player.stop()
	if music_player:
		if bool(settings["sound"]) and not music_player.playing:
			music_player.play()
		elif not bool(settings["sound"]) and music_player.playing:
			music_player.stop()

func _play(key: String) -> void:
	if not bool(settings["sound"]) or not sfx.has(key) or fx_players.is_empty():
		return
	var p := fx_players[fx_i]
	fx_i = (fx_i + 1) % fx_players.size()
	p.stream = sfx[key]
	p.play()

## One heartbeat note per formation step, cycling down the four. At the
## formation's fastest the steps land every ~0.06s and the notes blur into
## the original's frantic rattle — that panic is the design, not a bug.
func _play_march() -> void:
	if not bool(settings["sound"]) or march_notes.is_empty():
		return
	march_player.stream = march_notes[march_i % march_notes.size()]
	march_i += 1
	march_player.stop()
	march_player.play()

func _play_rock() -> void:
	if rock_sfx_t <= 0.0:
		_play("rock")
		rock_sfx_t = 0.18 # throttled: erosion can chew several cells per frame

func _load_scores() -> void:
	scores.clear()
	if FileAccess.file_exists("user://defense_scores.json"):
		var f := FileAccess.open("user://defense_scores.json", FileAccess.READ)
		var parsed = JSON.parse_string(f.get_as_text())
		if parsed is Array:
			scores = parsed
	if scores.is_empty():
		scores = [
			{"name": "WCH", "score": 1500},
			{"name": "ELD", "score": 1000},
			{"name": "ARC", "score": 750},
			{"name": "SCO", "score": 500},
			{"name": "GAT", "score": 250},
		]

func _save_scores() -> void:
	var f := FileAccess.open("user://defense_scores.json", FileAccess.WRITE)
	f.store_string(JSON.stringify(scores))

func hi_score() -> int:
	var hi := 0
	for s in scores:
		hi = maxi(hi, int(s["score"]))
	return hi

func qualifies(score: int) -> bool:
	return score > 0 and (scores.size() < 10 or score > int(scores[scores.size() - 1]["score"]))

func record_score(who: String, score: int) -> void:
	scores.append({"name": who, "score": score})
	scores.sort_custom(func(a, b): return int(a["score"]) > int(b["score"]))
	scores = scores.slice(0, 10)
	_save_scores()

func _scores_text() -> String:
	var lines: Array[String] = ["— THE WATCH LEDGER —"]
	for i in scores.size():
		lines.append("%d.  %s   %d" % [i + 1, scores[i]["name"], int(scores[i]["score"])])
	return "\n".join(lines)

# ---------- State flow ----------

func _show_title() -> void:
	_centre_panel(title_panel)
	# At boot the first layout pass measures a wrapped label at full
	# text width and the panel inherits the inflated size; re-assert
	# once layout has settled (the v0.17 title-panel balloon, 560->928).
	_centre_panel.call_deferred(title_panel)
	state = State.TITLE
	boss.clear()
	brood.clear()
	lances.clear()
	lance_flashes.clear()
	if victory_panel != null:
		victory_panel.visible = false
	howto_open = false
	rebinding = ""
	if howto_panel != null:
		howto_panel.visible = false
	title_panel.visible = true
	over_panel.visible = false
	aid_panel.visible = false
	center_label.text = ""
	title_scores_label.text = _scores_text()
	# The pad needs a focus home on the title (v1.1.1): START holds it,
	# and the D-pad walks from there. Deferred so layout has settled.
	if title_start_btn != null:
		title_start_btn.grab_focus.call_deferred()
	logic.reset_game()
	arrows.clear()
	bolts.clear()
	dragon.clear()
	swooper.clear()
	_update_hud()
	queue_redraw()

func start_game() -> void:
	get_viewport().gui_release_focus() # no menu control keeps the pad's ear into play
	_hide_splash()
	howto_open = false
	rebinding = ""
	if howto_panel != null:
		howto_panel.visible = false
	title_panel.visible = false
	over_panel.visible = false
	aid_panel.visible = false
	if victory_panel != null:
		victory_panel.visible = false
	victory_done = false
	lances.clear()
	lance_flashes.clear()
	bram_t = 0.0
	entering_initials = false
	logic.difficulty = str(settings["difficulty"])
	logic.reset_game()
	prev_origin = logic.origin
	parts.clear()
	drops.clear()
	stored_spell = ""
	frozen_t = 0.0
	starfall_left = 0
	flash.clear()
	shake = 0.0
	archer_x = 490.0
	arrows.clear()
	bolts.clear()
	floats.clear()
	bursts.clear()
	dragon.clear()
	swooper.clear()
	stun_t = 0.0
	quiver_wave = false
	shop_bought.clear()
	boss.clear()
	brood.clear()
	boss_flash_t = 0.0
	dragon_t = rng.randf_range(14.0, 24.0)
	swoop_t = _swoop_delay()
	march_t = 0.0
	march_i = 0
	bolt_t = 0.8
	invuln_t = 0.0
	state = State.PLAYING
	_set_message("Wave 1 — hold the line.")
	_update_hud()
	queue_redraw()

func _game_over(reason: String) -> void:
	_play("gameover")
	state = State.GAME_OVER
	arrows.clear()
	bolts.clear()
	over_title.text = reason
	var made := qualifies(logic.score)
	over_detail.text = "Score %d   ·   Wave %d   ·   %s\n%s" % [logic.score, logic.wave, logic.difficulty.to_upper(), "A place in the ledger is yours. Carve your initials:" if made else "The ledger keeps the names of higher scores."]
	entering_initials = made
	initials = ""
	initials_label.text = "_ _ _" if made else ""
	_centre_panel(over_panel)
	over_panel.visible = true
	if not entering_initials:
		over_again_btn.grab_focus() # the pad's home when no initials are owed
	_update_hud()

func _set_message(t: String) -> void:
	message = t
	message_t = 3.5

func _update_hud() -> void:
	score_label.text = "SCORE %d" % logic.score
	hi_label.text = "HI %d · GOLD %d" % [maxi(hi_score(), logic.score), logic.gold]
	var aid_note := (" · AID: " + logic.aid.to_upper()) if logic.aid != "" else ""
	var spare := " (+1)" if logic.temp_life else ""
	wave_label.text = "WAVE %d · %s\nARCHERS %d%s%s" % [logic.wave, logic.difficulty.to_upper(), logic.lives, spare, aid_note]
	message_label.text = message if message_t > 0.0 else ""
	if spell_label == null:
		spell_label = Label.new()
		spell_label.position = Vector2(16, 714)
		spell_label.add_theme_font_size_override("font_size", 16)
		add_child(spell_label)
	if stored_spell != "":
		spell_label.text = "* SPELL READY: %s — press X" % SPELLS[stored_spell]["name"]
		spell_label.add_theme_color_override("font_color", Color(SPELLS[stored_spell]["color"]))
	else:
		spell_label.text = ""

# ---------- Input ----------

## Which control currently holds GUI focus, if any (v1.1.1). When a
## menu button holds it, confirm keys and pad A belong to that button
## (the GUI presses it via ui_accept) — _input must not ALSO fire its
## own shortcut for the same press, or A on HOW TO PLAY would start
## the game instead of opening the panel.
func _focus_owner() -> Control:
	return get_viewport().gui_get_focus_owner()

func _input(event: InputEvent) -> void:
	if state == State.SPLASH:
		if (event is InputEventKey and event.pressed and not (event as InputEventKey).echo) \
				or (event is InputEventMouseButton and event.pressed) \
				or (event is InputEventJoypadButton and event.pressed):
			_leave_splash()
			get_viewport().set_input_as_handled()
		return
	if event is InputEventJoypadButton and event.pressed:
		var jb := (event as InputEventJoypadButton).button_index
		if howto_open:
			if jb == JOY_BUTTON_B:
				_close_howto()
			return
		if menu_open:
			if jb == JOY_BUTTON_START or jb == JOY_BUTTON_B:
				_close_menu()
			return
		if entering_initials:
			return
		if state == State.TITLE and jb == JOY_BUTTON_START:
			start_game()
			return
		if state == State.TITLE and jb == JOY_BUTTON_A:
			# A focused title button takes the press itself (ui_accept);
			# with nothing focused, A starts as it always has.
			if _focus_owner() == null:
				start_game()
			return
		if state == State.GAME_OVER and jb == JOY_BUTTON_A and not entering_initials:
			if _focus_owner() != over_again_btn and _focus_owner() != over_title_btn:
				start_game()
			return
		if state == State.AID_PICK:
			var all: Array = aid_buttons + shop_buttons
			if jb == JOY_BUTTON_DPAD_UP or jb == JOY_BUTTON_DPAD_LEFT:
				aid_index = (aid_index + all.size() - 1) % all.size()
				(all[aid_index] as Button).grab_focus()
			elif jb == JOY_BUTTON_DPAD_DOWN or jb == JOY_BUTTON_DPAD_RIGHT:
				aid_index = (aid_index + 1) % all.size()
				(all[aid_index] as Button).grab_focus()
			elif jb == JOY_BUTTON_A:
				if aid_index < AID_ORDER.size():
					_pick_aid(AID_ORDER[aid_index])
				else:
					_buy_shop(SHOP_ORDER[aid_index - AID_ORDER.size()])
				get_viewport().set_input_as_handled()
			return
		if state == State.PLAYING:
			if jb == JOY_BUTTON_A:
				_try_fire()
			elif (jb == JOY_BUTTON_X or jb == JOY_BUTTON_Y) and stored_spell != "":
				_cast_spell()
			elif jb == JOY_BUTTON_START:
				_open_menu()
		return
	if event is InputEventKey and event.pressed and not event.echo:
		var k := (event as InputEventKey).keycode
		# Rebind capture (v1.0) wins over every other key: the next key
		# becomes the binding; Esc cancels and keeps the old one.
		if rebinding != "":
			if k != KEY_ESCAPE:
				_set_bind(rebinding, k)
			rebinding = ""
			_refresh_bind_ui()
			get_viewport().set_input_as_handled()
			return
		# While How to Play is open, the title's keys stay swallowed.
		if howto_open:
			if k == KEY_ESCAPE:
				_close_howto()
				get_viewport().set_input_as_handled()
			return
		if state == State.VICTORY and (k == KEY_ENTER or k == KEY_KP_ENTER):
			# A focused victory button takes the Enter itself (v1.1.1);
			# the shortcut only fires when no button holds focus.
			if _focus_owner() == null or not victory_panel.is_ancestor_of(_focus_owner()):
				_victory_endless()
			get_viewport().set_input_as_handled()
			return
		if k == KEY_ESCAPE:
			if state == State.VICTORY:
				_victory_stand_down()
			elif menu_open:
				_close_menu()
			elif state == State.PLAYING or state == State.TITLE:
				_open_menu()
			get_viewport().set_input_as_handled()
			return
		if menu_open:
			return
		if entering_initials:
			_handle_initial_key(event as InputEventKey)
			return
		if state == State.TITLE and k == KEY_H:
			_open_howto()
			return
		if state == State.TITLE and (k == KEY_1 or k == KEY_2 or k == KEY_3):
			_set_difficulty(["easy", "normal", "arcade"][k - KEY_1])
			return
		if state == State.TITLE and (k == KEY_ENTER or k == KEY_KP_ENTER or k == KEY_SPACE):
			if _focus_owner() == null:
				start_game()
			return
		if state == State.GAME_OVER and (k == KEY_ENTER or k == KEY_KP_ENTER) and not entering_initials:
			if _focus_owner() != over_again_btn and _focus_owner() != over_title_btn:
				start_game()
			return
		if state == State.AID_PICK:
			var picks := {KEY_1: "serra", KEY_2: "pell", KEY_3: "thal", KEY_4: "bram", KEY_5: "edwin", KEY_6: "none"}
			var buys := {KEY_7: "timber", KEY_8: "quiver", KEY_9: "starfire", KEY_0: "blessing"}
			if picks.has(k):
				_pick_aid(picks[k])
			elif buys.has(k):
				_buy_shop(buys[k])
			return
		if state == State.PLAYING and k == bind_fire:
			_try_fire()
		if state == State.PLAYING and (k == bind_cast or k == KEY_E) and stored_spell != "":
			_cast_spell()

func _handle_initial_key(event: InputEventKey) -> void:
	if event.keycode == KEY_BACKSPACE and initials.length() > 0:
		initials = initials.left(initials.length() - 1)
	elif event.keycode == KEY_ENTER or event.keycode == KEY_KP_ENTER:
		if initials.length() == 3:
			record_score(initials, logic.score)
			entering_initials = false
			over_again_btn.grab_focus()
			initials_label.text = "Carved in the ledger: %s — %d" % [initials, logic.score]
			_update_hud()
		return
	else:
		var ch := OS.get_keycode_string(event.keycode).to_upper()
		if ch.length() == 1 and ch >= "A" and ch <= "Z" and initials.length() < 3:
			initials += ch
	var shown := ""
	for i in 3:
		shown += (initials[i] if i < initials.length() else "_") + " "
	initials_label.text = shown.strip_edges()

func _arrow_limit() -> int:
	return 2 if bram_t > 0.0 or quiver_wave else 1

func _try_fire() -> void:
	if stun_t > 0.0:
		return # screech-stunned: the bow arm won't answer
	if not DefenseLogic.can_fire(arrows.size(), _arrow_limit()):
		return
	arrows.append({"pos": Vector2(archer_x + ARCHER_W / 2.0, ARCHER_Y - 6.0), "vx": 0.0})
	_burst(Vector2(archer_x + ARCHER_W / 2.0, ARCHER_Y - 4.0), ["#ffd98a", "#e8ddc4"], 3, 60.0, 1.8, 60.0, 0.3)
	kick_t = 0.16
	_play("arrow")

# ---------- Simulation ----------

func _process(delta: float) -> void:
	time_s += delta
	if rock_sfx_t > 0.0:
		rock_sfx_t -= delta
	if message_t > 0.0:
		message_t -= delta
		if message_t <= 0.0:
			message = ""
			_update_hud()
	if menu_open:
		return
	if state == State.WAVE_CLEAR:
		banner_t -= delta
		if banner_t <= 0.0:
			center_label.text = ""
			state = State.PLAYING
	if state != State.PLAYING:
		if state == State.SPLASH and splash_hint != null:
			splash_hint.modulate.a = 0.55 + 0.45 * sin(time_s * 2.4)
		_update_fx(delta)
		queue_redraw()
		return
	# Archer movement
	if stun_t > 0.0:
		stun_t -= delta
	var mv := 0.0
	if Input.is_key_pressed(bind_left) or Input.is_key_pressed(KEY_A):
		mv -= 1.0
	if Input.is_key_pressed(bind_right) or Input.is_key_pressed(KEY_D):
		mv += 1.0
	# Gamepad (v0.10): left stick (analogue) or D-pad, on any pad
	var joy_devs := Input.get_connected_joypads()
	if not joy_devs.has(0):
		joy_devs.append(0)
	for dev in joy_devs:
		var ax := Input.get_joy_axis(dev, JOY_AXIS_LEFT_X)
		if absf(ax) > 0.35:
			mv += ax
		if Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_LEFT):
			mv -= 1.0
		if Input.is_joy_button_pressed(dev, JOY_BUTTON_DPAD_RIGHT):
			mv += 1.0
	mv = clampf(mv, -1.0, 1.0)
	if stun_t > 0.0:
		mv = 0.0 # stunned: rooted where the screech caught him
	archer_x = clampf(archer_x + mv * ARCHER_SPEED * delta, 24.0, VIEW.x - 24.0 - ARCHER_W)
	if mv != 0.0:
		archer_face = mv
		walk_t += delta * 9.0
		last_move_t = 0.25
	elif last_move_t > 0.0:
		last_move_t -= delta
	if kick_t > 0.0:
		kick_t -= delta
	if mv != 0.0:
		step_dust_t -= delta
		if step_dust_t <= 0.0:
			step_dust_t = 0.16
			_burst(Vector2(archer_x + ARCHER_W / 2.0, ARCHER_Y + 52.0), ["#6b5b43", "#857451"], 1, 26.0, 2.0, -30.0, 0.5)
	if invuln_t > 0.0:
		invuln_t -= delta
	if bram_t > 0.0:
		bram_t -= delta
	# Formation march (Frost Nova holds it entirely while frozen)
	if frozen_t > 0.0:
		frozen_t -= delta
	else:
		march_t += delta
	if frozen_t <= 0.0 and march_t >= logic.march_interval():
		march_t = 0.0
		prev_origin = logic.origin
		logic.march_step()
		_play_march()
		march_parity = 1 - march_parity
		if logic.landed(DEFENSE_LINE_Y):
			_game_over("THEY REACHED THE LINE")
			queue_redraw()
			return
	# Monster fire
	bolt_t -= delta
	if bolt_t <= 0.0:
		bolt_t = rng.randf_range(0.35, 0.95) * pow(0.9, float(logic.wave - 1)) * float(logic.diff()["bolt"])
		if bolts.size() < mini(2 + logic.wave, int(logic.diff()["bolt_cap"])):
			_spawn_bolt()
	_update_arrows(delta)
	_update_bolts(delta)
	_update_dragon(delta)
	_update_swooper(delta)
	_update_boss(delta)
	_update_lances(delta)
	_update_drops(delta)
	if starfall_left > 0:
		starfall_t -= delta
		if starfall_t <= 0.0:
			starfall_t = 0.16
			_starfall_hit()
	_update_fx(delta)
	_update_hud()
	queue_redraw()

## Spawn a burst of spark particles. The Invaders X lesson: kills should
## shower, not blink. Colours come from KIND_PARTS per monster kind.
func _burst(pos: Vector2, colors: Array, count: int, speed: float, size: float, grav: float, ttl_max := 0.7) -> void:
	for i in count:
		var ang := rng.randf_range(0.0, TAU)
		var sp := rng.randf_range(speed * 0.25, speed)
		var ttl := rng.randf_range(ttl_max * 0.45, ttl_max)
		parts.append({"pos": pos, "vel": Vector2(cos(ang), sin(ang) - 0.35) * sp, "ttl": ttl, "max": ttl, "color": Color(colors[rng.randi_range(0, colors.size() - 1)]), "size": size * rng.randf_range(0.7, 1.3), "grav": grav})
	while parts.size() > 600:
		parts.pop_front()

func _march_progress() -> float:
	return clampf(march_t / maxf(logic.march_interval(), 0.001), 0.0, 1.0)

## Where the formation is DRAWN: the logic origin eased from the previous
## step's origin. Collisions never see this — only the eye does.
func _draw_origin() -> Vector2:
	var t := _march_progress()
	var e := t * t * (3.0 - 2.0 * t)
	return prev_origin.lerp(logic.origin, e)

func _spawn_bolt() -> void:
	var live_cols: Array[int] = []
	for col in DefenseLogic.COLS:
		if logic.front_row(col) >= 0:
			live_cols.append(col)
	if live_cols.is_empty():
		return
	var col: int = live_cols[rng.randi_range(0, live_cols.size() - 1)]
	var row := logic.front_row(col)
	if not swooper.is_empty() and row == int(swooper["row"]) and col == int(swooper["col"]):
		return # that bat is away swooping; its column holds its fire
	var p := logic.monster_pos(row, col)
	bolts.append({"pos": Vector2(p.x + DefenseLogic.MON_W / 2.0, p.y + DefenseLogic.MON_H), "row": row, "t": 0.0, "phase": rng.randf_range(0.0, 6.28)})
	_play("bolt")

func _update_arrows(delta: float) -> void:
	var keep: Array = []
	for a in arrows:
		if _advance_arrow(a, delta):
			keep.append(a)
	arrows = keep

## Advance one arrow; returns true while it is still flying.
func _advance_arrow(arrow: Dictionary, delta: float) -> bool:
	var p: Vector2 = arrow["pos"]
	p.y -= ARROW_SPEED * delta
	p.x += float(arrow.get("vx", 0.0)) * delta
	arrow["pos"] = p
	if p.x < 6.0 or p.x > VIEW.x - 6.0:
		return false
	# Dragon first (it flies above everything, coin-heavy and quick)
	if not dragon.is_empty():
		var dr := Rect2(float(dragon["x"]), 40.0, 118.0, 64.0)
		if dr.has_point(p):
			_dragon_down()
			return false
	# Boss (flies below the dragon, above its escort)
	if not boss.is_empty():
		var bsz: Vector2 = boss["size"]
		var br := Rect2(float(boss["x"]), float(boss["y"]), bsz.x, bsz.y)
		if br.has_point(p):
			_hit_boss(p)
			return false
	# Brood (the Matriarch's young, 30 each; the Custodian's motes, 50)
	for bi in range(brood.size() - 1, -1, -1):
		var bb: Dictionary = brood[bi]
		var is_mote := str(bb.get("kind", "bat")) == "mote"
		var br2 := Rect2(float(bb["x"]) - 13.0, float(bb["y"]) - 13.0, 26.0, 26.0) if is_mote else Rect2(float(bb["x"]), float(bb["y"]), 48.0, 32.0)
		if br2.has_point(p):
			brood.remove_at(bi)
			_play("hit")
			var pts := 50 if is_mote else 30
			if logic.add_score(pts):
				_set_message("Extra archer joins the watch! (1,500)")
			floats.append({"pos": p + Vector2(-8, -14), "text": "+%d" % pts, "color": Color("#ffd98a"), "ttl": 0.9})
			_burst(p, KIND_PARTS["custodian"] if is_mote else KIND_PARTS["bat"], 12, 170.0, 2.4, 330.0, 0.7)
			return false
	# The swooping bat (v0.16): out of its cell, in the open sky
	if not swooper.is_empty():
		if Rect2(float(swooper["x"]), float(swooper["y"]), 48.0, 32.0).has_point(p):
			var srow := int(swooper["row"])
			var scol := int(swooper["col"])
			swooper.clear()
			swoop_t = _swoop_delay()
			var sres: Dictionary = logic.damage(srow, scol)
			_play("hit")
			var sgained := int(sres["points"])
			if logic.add_score(sgained):
				_set_message("Extra archer joins the watch! (1,500)")
			floats.append({"pos": p + Vector2(-8, -14), "text": "+%d" % sgained, "color": Color("#ffd98a"), "ttl": 0.9})
			_burst(p, KIND_PARTS["bat"], 16, 175.0, 2.6, 330.0, 0.75)
			if drops.size() < 2 and rng.randf() < DROP_CHANCE:
				_spawn_drop(p)
			if logic.wave_cleared() and boss.is_empty():
				_wave_clear()
			return false
	# Monsters
	for row in DefenseLogic.ROWS:
		for col in DefenseLogic.COLS:
			if not swooper.is_empty() and row == int(swooper["row"]) and col == int(swooper["col"]):
				continue # its bat is away swooping; the cell is empty sky
			if logic.is_alive(row, col) and logic.monster_rect(row, col).has_point(p):
				var res: Dictionary = logic.damage(row, col)
				if bool(res["cracked"]):
					_play("crack")
					floats.append({"pos": p + Vector2(-14, -14), "text": "CRACKED", "color": Color("#ffb84a"), "ttl": 0.8})
					bursts.append({"pos": p, "color": Color("#9aa7ba"), "ttl": 0.3})
					_burst(p, KIND_PARTS["armour"], 7, 150.0, 2.2, 320.0, 0.55)
					flash["%d,%d" % [row, col]] = 0.12
					return false
				_play("fall" if logic.kind_for(row) == "armour" else "hit")
				var gained := int(res["points"])
				if logic.add_score(gained):
					_set_message("Extra archer joins the watch! (1,500)")
				floats.append({"pos": p + Vector2(-8, -14), "text": "+%d" % gained, "color": Color("#ffd98a"), "ttl": 0.9})
				bursts.append({"pos": p, "color": Color("#e8ddc4"), "ttl": 0.3})
				var kind2 := logic.kind_for(row)
				_burst(p, KIND_PARTS[kind2], 26 if kind2 == "armour" else 16, 200.0 if kind2 == "armour" else 175.0, 2.6, 330.0, 0.75)
				if kind2 == "armour":
					_shake_it(2.5)
					_ring(p, 32.0, Color("#9fb4c8"))
				if drops.size() < 2 and rng.randf() < DROP_CHANCE:
					_spawn_drop(p)
				if logic.wave_cleared() and boss.is_empty():
					_wave_clear()
				return false
	# Rocks eat arrows too — the original's rule
	var hit := _rock_hit(p, 1.1)
	if hit.x >= 0:
		if logic.erode(hit.x, Vector2i(hit.y, hit.z), 1.1) > 0:
			_play_rock()
			_burst(p, KIND_PARTS["wood"], 6, 120.0, 2.2, 380.0, 0.55)
		return false
	if p.y < 54.0:
		return false
	return true

func _wave_clear() -> void:
	_play("waveclear")
	sweep_t = 0.7
	state = State.AID_PICK
	bolts.clear()
	drops.clear()
	arrows.clear()
	swooper.clear()
	stun_t = 0.0
	quiver_wave = false # the bought wave has been fought; the quiver goes back
	shop_bought.clear()
	_refresh_shop()
	_centre_panel(aid_panel)
	aid_panel.visible = true
	aid_index = 0
	var fb := _first_button(aid_panel)
	if fb != null:
		fb.grab_focus()
	queue_redraw()

func _update_bolts(delta: float) -> void:
	var keep: Array = []
	for b in bolts:
		var p: Vector2 = b["pos"]
		b["t"] = float(b["t"]) + delta
		var speed: float = BOLT_SPEEDS[int(b["row"])] * (0.35 if frozen_t > 0.0 else 1.0)
		p.y += speed * delta
		if int(b["row"]) == 1 or int(b["row"]) == 2:
			p.x += sin(float(b["t"]) * 9.0 + float(b["phase"])) * 46.0 * delta
		b["pos"] = p
		var dead := false
		# Rock cover
		var hit := _rock_hit(p, 1.5)
		if hit.x >= 0:
			if logic.erode(hit.x, Vector2i(hit.y, hit.z), 1.5) > 0:
				_play_rock()
				_burst(p, KIND_PARTS["wood"], 6, 120.0, 2.2, 380.0, 0.55)
			bursts.append({"pos": p, "color": Color("#8a7f72"), "ttl": 0.25})
			dead = true
		# Archer
		elif invuln_t <= 0.0 and Rect2(archer_x, ARCHER_Y, ARCHER_W, 51.0).has_point(p):
			dead = true
			_archer_hit()
			if state != State.PLAYING:
				return
		if p.y > GROUND_Y:
			_burst(p, ["#3fd8c2", "#a8fff2"], 4, 90.0, 2.0, 200.0, 0.4)
			dead = true
		if not dead:
			keep.append(b)
	bolts = keep

func _archer_hit() -> void:
	_play("down")
	var outcome := logic.lose_archer()
	bursts.append({"pos": Vector2(archer_x + ARCHER_W / 2.0, ARCHER_Y + 20.0), "color": Color("#ff9a7a"), "ttl": 0.5})
	_burst(Vector2(archer_x + ARCHER_W / 2.0, ARCHER_Y + 20.0), ["#ff9a7a", "#ffd98a", "#e8ddc4"], 24, 210.0, 2.6, 330.0, 0.8)
	_shake_it(9.0 if outcome == "dead" else 5.0)
	bolts.clear()
	arrows.clear()
	if outcome == "dead":
		_game_over("THE WATCH HAS FALLEN")
	else:
		invuln_t = 2.5
		if outcome == "temp":
			_set_message("Pell's blessing takes the fall — the spare archer fades. %d remain." % logic.lives)
		else:
			_set_message("Archer down — the next watch member steps up. %d left." % logic.lives)
	_update_hud()

## A monster's death sometimes shakes a spark of Vaelith magic loose
## (v0.9, the designer): it drifts down, and the archer who catches it gains a
## spell — one held at a time, cast with X (or E).
func _spawn_drop(at: Vector2) -> void:
	var keys := SPELLS.keys()
	drops.append({"pos": at, "base_x": at.x, "t": 0.0, "spell": String(keys[rng.randi_range(0, keys.size() - 1)])})

func _update_drops(delta: float) -> void:
	var keep: Array = []
	for d in drops:
		d["t"] = float(d["t"]) + delta
		d["trail"] = float(d.get("trail", 0.0)) + delta
		if float(d["trail"]) >= 0.05:
			d["trail"] = 0.0
			_burst(d["pos"], [SPELLS[d["spell"]]["color"]], 1, 8.0, 1.8, 0.0, 0.35)
		var dp: Vector2 = d["pos"]
		dp.y += 105.0 * delta
		dp.x = float(d["base_x"]) + sin(float(d["t"]) * 3.0) * 6.0
		d["pos"] = dp
		if Rect2(archer_x - 8.0, ARCHER_Y - 4.0, ARCHER_W + 16.0, 62.0).has_point(dp):
			stored_spell = String(d["spell"])
			_play("watcher")
			_burst(dp, [SPELLS[stored_spell]["color"], "#ffffff"], 12, 130.0, 2.2, 200.0, 0.5)
			_set_message("Caught a falling spark — %s! Press X to cast." % SPELLS[stored_spell]["name"])
			_update_hud()
		elif dp.y >= GROUND_Y - 4.0:
			_burst(dp, ["#5d7186", "#3fd8c2"], 5, 70.0, 2.0, 160.0, 0.4)
		else:
			keep.append(d)
	drops = keep

func _cast_spell() -> void:
	if stored_spell == "":
		return
	var sp := stored_spell
	stored_spell = ""
	match sp:
		"volley":
			for vx in [-85.0, 0.0, 85.0]:
				arrows.append({"pos": Vector2(archer_x + ARCHER_W / 2.0, ARCHER_Y - 6.0), "vx": vx})
			_burst(Vector2(archer_x + ARCHER_W / 2.0, ARCHER_Y - 4.0), ["#ff9a4a", "#ffd98a", "#ffffff"], 16, 170.0, 2.4, 60.0, 0.55)
			_ring(Vector2(archer_x + ARCHER_W / 2.0, ARCHER_Y), 34.0, Color("#ff9a4a"))
			kick_t = 0.16
			_play("arrow")
			_set_message("Ember Volley — three arrows loosed as one!")
		"frost":
			frozen_t = 4.0
			_flash(Color(0.55, 0.80, 1.0), 0.35)
			_ring(logic.origin + Vector2(352, 110), 380.0, Color("#7fd4ff"))
			_play("watcher")
			_burst(Vector2(512, 260), ["#7fd4ff", "#ffffff", "#3f8fd8"], 30, 240.0, 2.4, 60.0, 0.9)
			_set_message("Frost Nova — the march is frozen where it stands!")
		"gale":
			_ring(logic.origin + Vector2(352, 110), 300.0, Color("#9fe8a8"))
			_burst(logic.origin + Vector2(352, 110), ["#9fe8a8", "#ffffff", "#d8ffe0"], 22, 300.0, 2.2, 0.0, 0.6)
			_play("watcher")
			if logic.push_back():
				prev_origin = logic.origin
				_set_message("Gale Charm — the horde is hurled back!")
			else:
				_set_message("Gale Charm — they are already at the pass mouth.")
		"starfall":
			starfall_left = 5
			starfall_t = 0.0
			_flash(Color(1.0, 0.85, 0.45), 0.25)
			_play("watcher")
			_set_message("Starfall — the sky answers!")
	_update_hud()

func _starfall_hit() -> void:
	# Starfall can strike the boss — the sky does not spare the Alpha.
	if not boss.is_empty() and rng.randf() < 0.45:
		var bsz: Vector2 = boss["size"]
		var bp := Vector2(float(boss["x"]) + bsz.x * 0.5, float(boss["y"]) + bsz.y * 0.5)
		beams.append({"pos": bp, "ttl": 0.22})
		_ring(bp, 44.0, Color("#ffd98a"))
		starfall_left -= 1
		_hit_boss(bp)
		return
	var alive_cells: Array = []
	for row in DefenseLogic.ROWS:
		for col in DefenseLogic.COLS:
			if not swooper.is_empty() and row == int(swooper["row"]) and col == int(swooper["col"]):
				continue # the swooper is not in its cell for Starfall to find
			if logic.is_alive(row, col):
				alive_cells.append(Vector2i(row, col))
	if alive_cells.is_empty():
		starfall_left = 0
		return
	var cell: Vector2i = alive_cells[rng.randi_range(0, alive_cells.size() - 1)]
	var row := cell.x
	var col := cell.y
	var p := logic.monster_pos(row, col) + Vector2(24, 14)
	beams.append({"pos": p, "ttl": 0.22})
	_ring(p, 32.0, Color("#ffd98a"))
	var res: Dictionary = logic.damage(row, col)
	starfall_left -= 1
	if bool(res.get("cracked", false)):
		_burst(p, KIND_PARTS["armour"], 8, 150.0, 2.2, 320.0, 0.55)
		flash["%d,%d" % [row, col]] = 0.12
		_play("crack")
		return
	var gained := int(res["points"])
	if logic.add_score(gained):
		_set_message("Extra archer joins the watch! (1,500)")
	floats.append({"pos": p + Vector2(-8, -14), "text": "+%d" % gained, "color": Color("#ffd98a"), "ttl": 0.9})
	var kind3 := logic.kind_for(row)
	_burst(p, KIND_PARTS[kind3], 18, 185.0, 2.6, 330.0, 0.75)
	_play("fall" if kind3 == "armour" else "hit")
	if logic.wave_cleared() and boss.is_empty():
		starfall_left = 0
		_wave_clear()

func _first_button(n: Node) -> Button:
	if n is Button:
		return n as Button
	for ch in n.get_children():
		var found := _first_button(ch)
		if found != null:
			return found
	return null

## The dragon (v0.16, the designer's call — it replaces the Watcher): crosses
## the high sky on the old cadence; one arrow brings its hoard down as
## gold, a currency of its own, spent at the intermission pack train.
func _update_dragon(delta: float) -> void:
	if dragon.is_empty():
		dragon_t -= delta
		if dragon_t <= 0.0:
			var d := 1.0 if rng.randf() < 0.5 else -1.0
			dragon = {"x": -130.0 if d > 0 else VIEW.x + 12.0, "dir": d, "gold": logic.dragon_gold(rng), "revealed": logic.edwin_eye}
			_burst(Vector2(clampf(float(dragon["x"]) + 59.0, 10.0, 1014.0), 72.0), KIND_PARTS["dragon"], 10, 90.0, 2.2, 40.0, 0.6)
			_play("watcher")
			if logic.edwin_eye:
				_set_message("Edwin reads it: 'A dragon — that one carries %d gold.'" % int(dragon["gold"]))
		return
	dragon["x"] = float(dragon["x"]) + float(dragon["dir"]) * 145.0 * delta
	if float(dragon["x"]) < -150.0 or float(dragon["x"]) > VIEW.x + 150.0:
		dragon.clear()
		dragon_t = rng.randf_range(22.0, 38.0)

func _dragon_down() -> void:
	_play("watcher")
	var gained: int = dragon["gold"]
	logic.add_gold(gained)
	_update_hud()
	var c := Vector2(float(dragon["x"]) + 59.0, 72.0)
	floats.append({"pos": Vector2(float(dragon["x"]) + 30.0, 116.0), "text": "+%d GOLD" % gained, "color": Color("#ffd98a"), "ttl": 1.4})
	bursts.append({"pos": c, "color": Color("#ffb84a"), "ttl": 0.35})
	_burst(c, KIND_PARTS["dragon"], 26, 210.0, 2.6, 300.0, 0.9)
	_shake_it(2.0)
	_set_message(dragon_lines[dragon_line_i % dragon_lines.size()])
	dragon_line_i += 1
	dragon.clear()
	dragon_t = rng.randf_range(22.0, 38.0)

## The screech (v0.16, the designer's call; beam descent v0.16.1, his Galaga
## note): now and then a formation bat breaks ranks, swoops to
## screech height over the archer's marked position, and pours a beam
## of sound downward — it descends over about a second, widening as
## it comes, and stuns whatever it reaches: no moving, no loosing,
## for a long second. Shoot the bat mid-swoop, or step out from
## under the beam while it's still coming down.
func _start_swoop() -> void:
	var cells: Array = []
	for col in DefenseLogic.COLS:
		if logic.is_alive(0, col):
			cells.append(col)
	if cells.is_empty():
		swoop_t = 3.0
		return
	var col: int = cells[rng.randi_range(0, cells.size() - 1)]
	var p := logic.monster_pos(0, col)
	swooper = {"row": 0, "col": col, "x": p.x, "y": p.y, "phase": 0, "t": 0.0,
		"mark_x": archer_x + ARCHER_W * 0.5}

func _update_swooper(delta: float) -> void:
	if swooper.is_empty():
		swoop_t -= delta
		if swoop_t <= 0.0:
			_start_swoop()
		return
	swooper["t"] = float(swooper["t"]) + delta
	var ph := int(swooper["phase"])
	if ph == 0: # dive to screech height, over the marked spot
		var tgt := Vector2(float(swooper["mark_x"]) - 24.0, 428.0)
		var np := Vector2(float(swooper["x"]), float(swooper["y"])).move_toward(tgt, 330.0 * delta)
		swooper["x"] = np.x
		swooper["y"] = np.y
		if np.distance_to(tgt) < 5.0:
			swooper["phase"] = 1
			swooper["t"] = 0.0
			_screech()
	elif ph == 1: # the capture beam descends (v0.16.1, the designer's Galaga note)
		var top := float(swooper["y"]) + 28.0
		var bl := _beam_len()
		if not bool(swooper.get("caught", false)) and bl >= ARCHER_Y - top:
			var bcx := float(swooper["x"]) + 24.0
			var d := ARCHER_Y - top
			var half := 20.0 + d * 0.35
			if absf(archer_x + ARCHER_W * 0.5 - bcx) <= half and stun_t <= 0.0 and invuln_t <= 0.0:
				swooper["caught"] = true
				swooper["caught_at"] = float(swooper["t"])
				stun_t = 1.2
				floats.append({"pos": Vector2(archer_x - 8.0, ARCHER_Y - 26.0), "text": "STUNNED", "color": Color("#a8fff2"), "ttl": 1.1})
				_burst(Vector2(archer_x + ARCHER_W * 0.5, ARCHER_Y - 8.0), ["#a8fff2", "#ffd98a"], 10, 90.0, 2.0, -60.0, 0.7)
		var full_t := 260.0 / 230.0
		if (bl >= 260.0 and float(swooper["t"]) > full_t + 0.25) or (bool(swooper.get("caught", false)) and float(swooper["t"]) > float(swooper.get("caught_at", 0.0)) + 0.3):
			swooper["phase"] = 2
			swooper["t"] = 0.0
	elif ph == 2: # climb home to the slot it left
		var home := logic.monster_pos(int(swooper["row"]), int(swooper["col"]))
		var np2 := Vector2(float(swooper["x"]), float(swooper["y"])).move_toward(home, 300.0 * delta)
		swooper["x"] = np2.x
		swooper["y"] = np2.y
		if np2.distance_to(home) < 7.0:
			swooper.clear()
			swoop_t = _swoop_delay()

## Seconds until the next swoop, by difficulty (v0.17).
func _swoop_delay() -> float:
	var d := logic.diff()
	return rng.randf_range(float(d["swoop_lo"]), float(d["swoop_hi"]))

## The beam's current reach: it grows downward at a Galaga pace —
## about a second to cross the field — never all at once.
func _beam_len() -> float:
	if swooper.is_empty() or int(swooper["phase"]) != 1:
		return 0.0
	return clampf(float(swooper["t"]) * 230.0, 0.0, 260.0)

func _screech() -> void:
	# Sound and shake only; the beam does its catching as it descends,
	# in _update_swooper — step out from under it while it comes down.
	_play("watcher")
	_shake_it(1.5)

## Bosses (the designer's design call): every third wave a boss leads a reduced
## escort. Roster by cycle position: Greymaw (wave 3), the Matriarch (6),
## the Warden (9); waves 15/18/21 repeat them a cycle stronger. Wave 12
## (and every 12th after) is THE CUSTODIAN (v0.18): the Vaelith
## construct that sets the valley's glowing gems — three phases, gem
## lances, gem motes — and felling him at wave 12 wins the campaign.
## What the gems are FOR, he never says. That mystery is the designer's.
const BOSS_KINDS: Array = ["greymaw", "matriarch", "warden"]
const BOSS_NAMES := {"greymaw": "GREYMAW", "matriarch": "THE MATRIARCH", "warden": "THE WARDEN", "custodian": "THE CUSTODIAN"}
const BOSS_BASE_HP := {"greymaw": 10, "matriarch": 14, "warden": 18, "custodian": 24}
const BOSS_BASE_ARMOR := {"greymaw": 5, "matriarch": 6, "warden": 8, "custodian": 10}
const BOSS_BASE_SCORE := {"greymaw": 500, "matriarch": 750, "warden": 1000, "custodian": 2500}
const BOSS_SIZES := {"greymaw": Vector2(150, 88), "matriarch": Vector2(176, 84), "warden": Vector2(124, 124), "custodian": Vector2(160, 176)}
const BOSS_BANDS := {"greymaw": 118.0, "matriarch": 100.0, "warden": 92.0, "custodian": 96.0}
const BOSS_SPEEDS := {"greymaw": 66.0, "matriarch": 58.0, "warden": 34.0, "custodian": 30.0}
const BOSS_PARTS := {"greymaw": "wolf", "matriarch": "bat", "warden": "armour", "custodian": "custodian"}
const CUSTODIAN_PHASES := ["", "THE SETTING", "THE TENDING", "THE UNMAKING"]

func _boss_kind_for_wave(w: int) -> String:
	if w % 12 == 0:
		return "custodian"
	return str(BOSS_KINDS[(w / 3 - 1) % 3])

func _maybe_spawn_boss() -> void:
	boss.clear()
	brood.clear()
	boss_flash_t = 0.0
	if not DefenseLogic.is_boss_wave(logic.wave):
		return
	var tier := logic.wave / 3
	var cycle := (tier - 1) / 3
	var kind := _boss_kind_for_wave(logic.wave)
	var bf := float(logic.diff()["boss"])
	var hp: int
	var armor: int
	var bscore: int
	var bspeed: float
	if kind == "custodian":
		# He keeps his own cycle: every 12th wave, sterner each return.
		var cyc12 := logic.wave / 12 - 1
		hp = int(round(float(int(BOSS_BASE_HP[kind]) + cyc12 * 6) * bf))
		armor = int(round(float(int(BOSS_BASE_ARMOR[kind]) + cyc12 * 3) * bf))
		bscore = int(BOSS_BASE_SCORE[kind]) * (cyc12 + 1)
		bspeed = float(BOSS_SPEEDS[kind]) + float(cyc12) * 3.0
	else:
		hp = int(round(float(int(BOSS_BASE_HP[kind]) + cycle * 3) * bf))
		armor = int(round(float(int(BOSS_BASE_ARMOR[kind]) + cycle * 2) * bf))
		bscore = int(BOSS_BASE_SCORE[kind]) * (cycle + 1)
		bspeed = float(BOSS_SPEEDS[kind]) + float(tier - 1) * 4.0
	var size: Vector2 = BOSS_SIZES[kind]
	boss = {
		"kind": kind, "name": str(BOSS_NAMES[kind]), "hp": hp, "max_hp": hp,
		"armor": armor, "max_armor": armor,
		"x": (VIEW.x - size.x) * 0.5, "y": float(BOSS_BANDS[kind]), "dir": 1.0,
		"size": size, "band_y": float(BOSS_BANDS[kind]),
		"speed": bspeed,
		"fire_t": 1.4, "lunge_t": 3.2, "lunge_phase": 0, "phase_t": 0.0,
		"anim_t": 0.0, "score": bscore,
		"dive_t": 4.0, "dive_target": Vector2.ZERO, "brood_stage": 0,
		"shield": false, "shield_t": 5.0, "crack_stage": 0,
		"phase": 1, "phase_invuln": 0.0, "lance_t": 3.2, "mote_t": 5.0,
	}

func _update_boss(delta: float) -> void:
	if boss.is_empty():
		return
	if boss_flash_t > 0.0:
		boss_flash_t -= delta
	boss["anim_t"] = float(boss["anim_t"]) + delta
	var slow := 0.35 if frozen_t > 0.0 else 1.0
	var enraged := logic.alive_count() == 0 # escort gone: the boss rages
	match str(boss["kind"]):
		"greymaw":
			_update_greymaw(delta, slow, enraged)
		"matriarch":
			_update_matriarch(delta, slow, enraged)
		"warden":
			_update_warden(delta, slow, enraged)
		"custodian":
			_update_custodian(delta, slow, enraged)
	_update_brood(delta)

func _update_greymaw(delta: float, slow: float, enraged: bool) -> void:
	var size: Vector2 = boss["size"]
	var band: float = boss["band_y"]
	var sp: float = float(boss["speed"]) * (1.3 if enraged else 1.0) * slow
	var phase := int(boss["lunge_phase"])
	boss["phase_t"] = float(boss["phase_t"]) + delta
	match phase:
		0: # prowl
			boss["x"] = float(boss["x"]) + float(boss["dir"]) * sp * delta
			if float(boss["x"]) < 60.0:
				boss["x"] = 60.0
				boss["dir"] = 1.0
			if float(boss["x"]) > VIEW.x - 60.0 - size.x:
				boss["x"] = VIEW.x - 60.0 - size.x
				boss["dir"] = -1.0
			boss["lunge_t"] = float(boss["lunge_t"]) - delta * slow
			if float(boss["lunge_t"]) <= 0.0:
				boss["lunge_phase"] = 1
				boss["phase_t"] = 0.0
		1: # telegraph: half a second of warning before the lunge
			if float(boss["phase_t"]) >= 0.5:
				boss["lunge_phase"] = 2
				boss["phase_t"] = 0.0
		2: # the lunge itself: one row down, bolts start closer
			boss["y"] = move_toward(float(boss["y"]), band + 46.0, 280.0 * delta)
			if float(boss["phase_t"]) >= 0.45:
				boss["lunge_phase"] = 3
				boss["phase_t"] = 0.0
		3: # climb back to the prowl band
			boss["y"] = move_toward(float(boss["y"]), band, 95.0 * delta)
			if float(boss["y"]) <= band + 0.5:
				boss["y"] = band
				boss["lunge_phase"] = 0
				boss["phase_t"] = 0.0
				boss["lunge_t"] = rng.randf_range(2.6, 4.0)
	# Two-bolt bursts while prowling or telegraphing (never mid-lunge)
	if phase <= 1:
		boss["fire_t"] = float(boss["fire_t"]) - delta * slow
		if float(boss["fire_t"]) <= 0.0:
			boss["fire_t"] = rng.randf_range(1.3, 1.9) * (0.75 if enraged else 1.0)
			var mx := float(boss["x"]) + size.x * 0.5
			var my := float(boss["y"]) + size.y - 4.0
			bolts.append({"pos": Vector2(mx - 7.0, my), "row": 3, "t": 0.0, "phase": rng.randf_range(0.0, 6.28)})
			bolts.append({"pos": Vector2(mx + 7.0, my), "row": 3, "t": 0.0, "phase": rng.randf_range(0.0, 6.28)})
			_play("bolt")

func _update_matriarch(delta: float, slow: float, enraged: bool) -> void:
	var size: Vector2 = boss["size"]
	var band: float = boss["band_y"]
	var sp: float = float(boss["speed"]) * (1.25 if enraged else 1.0) * slow
	var phase := int(boss["lunge_phase"])
	boss["phase_t"] = float(boss["phase_t"]) + delta
	match phase:
		0: # cruise: sweep the sky, bobbing on the wing
			boss["x"] = float(boss["x"]) + float(boss["dir"]) * sp * delta
			if float(boss["x"]) < 30.0:
				boss["x"] = 30.0
				boss["dir"] = 1.0
			if float(boss["x"]) > VIEW.x - 30.0 - size.x:
				boss["x"] = VIEW.x - 30.0 - size.x
				boss["dir"] = -1.0
			boss["y"] = band + sin(float(boss["anim_t"]) * 1.7) * 20.0
			boss["dive_t"] = float(boss["dive_t"]) - delta * slow
			if float(boss["dive_t"]) <= 0.0:
				boss["lunge_phase"] = 1
				boss["phase_t"] = 0.0
				# She marks the archer where he stands — then move!
				boss["dive_target"] = Vector2(archer_x + ARCHER_W * 0.5, 470.0)
				_play("watcher")
		1: # telegraph: she hangs screaming for half a second
			if float(boss["phase_t"]) >= 0.5:
				boss["lunge_phase"] = 2
				boss["phase_t"] = 0.0
		2: # the dive, straight at the marked spot
			var c := Vector2(float(boss["x"]) + size.x * 0.5, float(boss["y"]) + size.y * 0.5)
			var tgt: Vector2 = boss["dive_target"]
			c = c.move_toward(tgt, 430.0 * delta)
			boss["x"] = c.x - size.x * 0.5
			boss["y"] = c.y - size.y * 0.5
			var ar := Rect2(archer_x, ARCHER_Y, ARCHER_W, 60.0)
			if ar.intersects(Rect2(float(boss["x"]), float(boss["y"]), size.x, size.y)) and invuln_t <= 0.0:
				_archer_hit()
				boss["lunge_phase"] = 3
				boss["phase_t"] = 0.0
			elif c.distance_to(tgt) < 6.0:
				boss["lunge_phase"] = 3
				boss["phase_t"] = 0.0
		3: # climb back to the cruise band
			boss["y"] = move_toward(float(boss["y"]), band, 260.0 * delta)
			if float(boss["y"]) <= band + 22.0:
				boss["lunge_phase"] = 0
				boss["phase_t"] = 0.0
				boss["dive_t"] = rng.randf_range(3.4, 4.6)
	# Plunging bolts while cruising (bat-row speed and shape)
	if phase == 0:
		boss["fire_t"] = float(boss["fire_t"]) - delta * slow
		if float(boss["fire_t"]) <= 0.0:
			boss["fire_t"] = rng.randf_range(1.2, 1.8) * (0.8 if enraged else 1.0)
			bolts.append({"pos": Vector2(float(boss["x"]) + size.x * 0.5, float(boss["y"]) + size.y - 2.0), "row": 0, "t": 0.0, "phase": rng.randf_range(0.0, 6.28)})
			_play("bolt")

func _release_brood() -> void:
	var size: Vector2 = boss["size"]
	for i in 2:
		brood.append({
			"kind": "bat",
			"x": float(boss["x"]) + size.x * 0.5 - 24.0,
			"y": float(boss["y"]) + size.y - 6.0,
			"dir": 1.0 if i == 0 else -1.0,
			"t": rng.randf_range(0.0, 6.28),
		})
	_play("watcher")
	floats.append({"pos": Vector2(float(boss["x"]) + size.x * 0.5 - 30.0, float(boss["y"]) + size.y + 8.0), "text": "HER BROOD!", "color": Color("#ffb84a"), "ttl": 1.1})

func _update_brood(delta: float) -> void:
	var keep: Array = []
	var mote_touch := false
	for b in brood:
		b["t"] = float(b["t"]) + delta
		if str(b.get("kind", "bat")) == "mote":
			# Gem motes (v0.18) drift for the archer himself, slow and
			# certain; one that touches him bursts on him.
			var c := Vector2(float(b["x"]), float(b["y"]))
			var target := Vector2(archer_x + ARCHER_W * 0.5, ARCHER_Y + 12.0)
			var step := (target - c)
			if step.length() > 1.0:
				step = step.normalized() * 88.0 * delta
			c += step + Vector2(sin(float(b["t"]) * 2.6) * 12.0 * delta, 0.0)
			b["x"] = c.x
			b["y"] = c.y
			if Rect2(archer_x, ARCHER_Y, ARCHER_W, 56.0).has_point(c):
				if invuln_t <= 0.0:
					mote_touch = true
				_burst(c, KIND_PARTS["custodian"], 12, 170.0, 2.4, 300.0, 0.6)
				continue
			if c.y > GROUND_Y - 8.0:
				_burst(c, KIND_PARTS["custodian"], 7, 120.0, 2.0, 200.0, 0.5)
				continue
			keep.append(b)
		else:
			b["x"] = float(b["x"]) + float(b["dir"]) * 120.0 * delta
			b["y"] = float(b["y"]) + sin(float(b["t"]) * 3.1) * 14.0 * delta + 6.0 * delta
			if float(b["x"]) > -60.0 and float(b["x"]) < VIEW.x + 60.0:
				keep.append(b)
	brood = keep
	if mote_touch and state == State.PLAYING:
		_archer_hit()

## The Custodian (v0.18): a slow, deliberate march, and three phases of
## worsening attention. Phase 1, THE SETTING: chest bolts and gem
## lances — telegraphed sky-strikes on the archer's position. Phase 2,
## THE TENDING: gem motes join. Phase 3, THE UNMAKING: everything
## faster, lances in pairs, and the stone of him cracks.
func _update_custodian(delta: float, slow: float, enraged: bool) -> void:
	var size: Vector2 = boss["size"]
	var phase := int(boss["phase"])
	if float(boss["phase_invuln"]) > 0.0:
		boss["phase_invuln"] = float(boss["phase_invuln"]) - delta
	var sp: float = float(boss["speed"]) * (1.0 + 0.25 * float(phase - 1)) * (1.15 if enraged else 1.0) * slow
	boss["x"] = float(boss["x"]) + float(boss["dir"]) * sp * delta
	if float(boss["x"]) < 50.0:
		boss["x"] = 50.0
		boss["dir"] = 1.0
	if float(boss["x"]) > VIEW.x - 50.0 - size.x:
		boss["x"] = VIEW.x - 50.0 - size.x
		boss["dir"] = -1.0
	var mx := float(boss["x"]) + size.x * 0.5
	var chest_y := float(boss["y"]) + size.y * 0.42
	# Chest bolts
	boss["fire_t"] = float(boss["fire_t"]) - delta * slow
	if float(boss["fire_t"]) <= 0.0:
		boss["fire_t"] = [0.0, 1.9, 1.6, 1.25][phase] * (0.85 if enraged else 1.0)
		if phase == 3:
			bolts.append({"pos": Vector2(mx - 16.0, chest_y), "row": 3, "t": 0.0, "phase": rng.randf_range(0.0, 6.28)})
			bolts.append({"pos": Vector2(mx + 16.0, chest_y), "row": 3, "t": 0.0, "phase": rng.randf_range(0.0, 6.28)})
		else:
			bolts.append({"pos": Vector2(mx, chest_y), "row": 3, "t": 0.0, "phase": rng.randf_range(0.0, 6.28)})
		_play("bolt")
	# Gem lances: the sky marks a spot, then strikes it
	boss["lance_t"] = float(boss["lance_t"]) - delta * slow
	if float(boss["lance_t"]) <= 0.0:
		boss["lance_t"] = [0.0, 3.4, 2.9, 2.3][phase] * (0.9 if enraged else 1.0)
		var ax := archer_x + ARCHER_W * 0.5
		_spawn_lance(ax)
		if phase == 3:
			_spawn_lance(ax + (130.0 if ax < VIEW.x * 0.5 else -130.0))
	# Gem motes, from the Tending onward
	if phase >= 2:
		boss["mote_t"] = float(boss["mote_t"]) - delta * slow
		if float(boss["mote_t"]) <= 0.0:
			boss["mote_t"] = 5.5
			_release_motes()

func _release_motes() -> void:
	var size: Vector2 = boss["size"]
	for i in 2:
		brood.append({
			"kind": "mote",
			"x": float(boss["x"]) + (26.0 if i == 0 else size.x - 26.0),
			"y": float(boss["y"]) + size.y - 24.0,
			"dir": 1.0 if i == 0 else -1.0,
			"t": rng.randf_range(0.0, 6.28),
		})
	_play("watcher")
	floats.append({"pos": Vector2(float(boss["x"]) + size.x * 0.5 - 32.0, float(boss["y"]) + size.y + 6.0), "text": "GEM MOTES", "color": Color("#8ff5e4"), "ttl": 1.0})

func _spawn_lance(x: float) -> void:
	lances.append({"x": clampf(x, 30.0, VIEW.x - 30.0), "t": 0.75})
	_play("watcher")

func _update_lances(delta: float) -> void:
	var keep: Array = []
	for l in lances:
		l["t"] = float(l["t"]) - delta
		if float(l["t"]) <= 0.0:
			var lx := float(l["x"])
			lance_flashes.append({"x": lx, "ttl": 0.16})
			_play("crack")
			_burst(Vector2(lx, GROUND_Y - 4.0), KIND_PARTS["custodian"], 12, 190.0, 2.4, 260.0, 0.55)
			if absf(archer_x + ARCHER_W * 0.5 - lx) <= 17.0 and invuln_t <= 0.0 and state == State.PLAYING:
				_archer_hit()
		else:
			keep.append(l)
	lances = keep
	var fkeep: Array = []
	for f in lance_flashes:
		f["ttl"] = float(f["ttl"]) - delta
		if float(f["ttl"]) > 0.0:
			fkeep.append(f)
	lance_flashes = fkeep

func _update_warden(delta: float, slow: float, enraged: bool) -> void:
	var size: Vector2 = boss["size"]
	var sp: float = float(boss["speed"]) * (1.2 if enraged else 1.0) * slow
	# He marches wall to wall, slow as a bell tolling
	boss["x"] = float(boss["x"]) + float(boss["dir"]) * sp * delta
	if float(boss["x"]) < 50.0:
		boss["x"] = 50.0
		boss["dir"] = 1.0
	if float(boss["x"]) > VIEW.x - 50.0 - size.x:
		boss["x"] = VIEW.x - 50.0 - size.x
		boss["dir"] = -1.0
	# The shield cycle: ~2.2 s raised (invulnerable), ~4-5 s lowered
	boss["shield_t"] = float(boss["shield_t"]) - delta * slow
	if float(boss["shield_t"]) <= 0.0:
		boss["shield"] = not bool(boss["shield"])
		boss["shield_t"] = 2.2 if bool(boss["shield"]) else rng.randf_range(4.2, 5.4)
		if bool(boss["shield"]):
			_play("crack") # the shield comes up with a clang
	# Three-bolt spreads while the shield is down
	if not bool(boss["shield"]):
		boss["fire_t"] = float(boss["fire_t"]) - delta * slow
		if float(boss["fire_t"]) <= 0.0:
			boss["fire_t"] = rng.randf_range(1.7, 2.3) * (0.8 if enraged else 1.0)
			var mx := float(boss["x"]) + size.x * 0.5
			var my := float(boss["y"]) + size.y - 6.0
			bolts.append({"pos": Vector2(mx - 18.0, my), "row": 2, "t": 0.0, "phase": rng.randf_range(0.0, 6.28)})
			bolts.append({"pos": Vector2(mx, my), "row": 3, "t": 0.0, "phase": rng.randf_range(0.0, 6.28)})
			bolts.append({"pos": Vector2(mx + 18.0, my), "row": 2, "t": 0.0, "phase": rng.randf_range(0.0, 6.28)})
			_play("bolt")

func _hit_boss(p: Vector2) -> void:
	if boss.is_empty():
		return
	var kind := str(boss["kind"])
	# The Custodian flares gem-lit for a breath at each phase turn —
	# arrows spark off the ward, no wound, no chipped plate.
	if kind == "custodian" and float(boss["phase_invuln"]) > 0.0:
		_play("crack")
		_burst(p, ["#3fd8c2", "#a8fff2"], 7, 150.0, 2.0, 300.0, 0.45)
		floats.append({"pos": p + Vector2(-24, -16), "text": "WARDING", "color": Color("#8ff5e4"), "ttl": 0.7})
		return
	# The Warden's raised shield turns arrows to sparks — no wound.
	if kind == "warden" and bool(boss["shield"]):
		_play("crack")
		_burst(p, ["#9fb4c8", "#e8ddc4"], 7, 150.0, 2.0, 300.0, 0.45)
		floats.append({"pos": p + Vector2(-20, -16), "text": "BLOCKED", "color": Color("#9fb4c8"), "ttl": 0.7})
		return
	# Boss armor (v0.16, the designer's fix for thin bosses): arrows chew the
	# plates first — sparks, no wound — until the armor breaks.
	if int(boss["armor"]) > 0:
		boss["armor"] = int(boss["armor"]) - 1
		boss_flash_t = 0.12
		_play("crack")
		_burst(p, ["#9fb4c8", "#e8ecf2", "#b08a4a"], 9, 160.0, 2.2, 320.0, 0.5)
		if int(boss["armor"]) == 0:
			_ring(p, 60.0, Color("#9fb4c8"))
			floats.append({"pos": p + Vector2(-34, -20), "text": "ARMOR BROKEN", "color": Color("#ffb84a"), "ttl": 1.1})
		return
	boss["hp"] = int(boss["hp"]) - 1
	boss_flash_t = 0.12
	_play("fall" if kind == "warden" else "hit")
	_burst(p, KIND_PARTS[str(BOSS_PARTS[kind])], 12, 180.0, 2.4, 320.0, 0.6)
	if kind == "matriarch":
		# She looses her brood at two-thirds and one-third strength
		var frac := float(boss["hp"]) / float(boss["max_hp"])
		var stage := 0
		if frac <= 0.34:
			stage = 2
		elif frac <= 0.67:
			stage = 1
		if stage > int(boss["brood_stage"]):
			boss["brood_stage"] = stage
			if int(boss["hp"]) > 0:
				_release_brood()
	if kind == "custodian":
		# The phases turn at two-thirds and one-third strength; each
		# turn he flares warding for a second, and the Unmaking cracks him
		var frac3 := float(boss["hp"]) / float(boss["max_hp"])
		var ph := 1
		if frac3 <= 0.34:
			ph = 3
		elif frac3 <= 0.67:
			ph = 2
		if ph > int(boss["phase"]) and int(boss["hp"]) > 0:
			boss["phase"] = ph
			boss["phase_invuln"] = 1.0
			if ph == 3:
				boss["crack_stage"] = 1
			_play("watcher")
			var bc := Vector2(float(boss["x"]) + float(boss["size"].x) * 0.5, float(boss["y"]) + float(boss["size"].y) * 0.5)
			_ring(bc, 120.0, Color("#3fd8c2"))
			floats.append({"pos": bc + Vector2(-52, -14), "text": str(CUSTODIAN_PHASES[ph]), "color": Color("#8ff5e4"), "ttl": 1.5})
			_set_message("The Custodian turns to %s." % str(CUSTODIAN_PHASES[ph]))
	if kind == "warden":
		# He shows his hurts: the crack stage deepens as he breaks
		var frac2 := float(boss["hp"]) / float(boss["max_hp"])
		var cs := 0
		if frac2 <= 0.34:
			cs = 2
		elif frac2 <= 0.67:
			cs = 1
		if cs > int(boss["crack_stage"]):
			boss["crack_stage"] = cs
			_play("crack")
			floats.append({"pos": p + Vector2(-22, -18), "text": "CRACKED", "color": Color("#ffb84a"), "ttl": 0.9})
	if int(boss["hp"]) <= 0:
		_boss_die()

func _boss_die() -> void:
	var kind := str(boss["kind"])
	var gained := int(boss["score"])
	var size: Vector2 = boss["size"]
	var c := Vector2(float(boss["x"]) + size.x * 0.5, float(boss["y"]) + size.y * 0.5)
	boss.clear()
	_play("fall")
	_shake_it(6.0)
	_ring(c, 95.0, Color("#ffb84a"))
	_burst(c, KIND_PARTS[str(BOSS_PARTS[kind])], 46, 260.0, 3.0, 330.0, 1.0)
	_burst(c, ["#ffd98a", "#ffffff"], 18, 200.0, 2.4, 200.0, 0.8)
	if logic.add_score(gained):
		_set_message("Extra archer joins the watch! (1,500)")
	floats.append({"pos": c + Vector2(-16, -20), "text": "+%d" % gained, "color": Color("#ffd98a"), "ttl": 1.4})
	# The brood scatters with her
	for b in brood:
		_burst(Vector2(float(b["x"]) + 24.0, float(b["y"]) + 14.0), KIND_PARTS["bat"], 6, 140.0, 2.2, 220.0, 0.6)
	brood.clear()
	# The pack breaks: surviving escorts scatter into the dark...
	for row in DefenseLogic.ROWS:
		for col in DefenseLogic.COLS:
			if logic.is_alive(row, col):
				_burst(logic.monster_pos(row, col) + Vector2(24, 14), KIND_PARTS[logic.kind_for(row)], 5, 130.0, 2.2, 200.0, 0.6)
	logic.clear_formation()
	lances.clear()
	lance_flashes.clear()
	# Felling the Custodian at wave 12 wins the campaign (v0.18) —
	# the victory panel, not the aid stall. In the endless watch his
	# later returns just die like any boss.
	if kind == "custodian" and logic.wave == 12 and not victory_done:
		victory_done = true
		_victory()
	else:
		_wave_clear()

func _ring(at: Vector2, max_r: float, col: Color) -> void:
	rings.append({"pos": at, "r": 4.0, "max_r": max_r, "color": col, "ttl": 0.38, "max_ttl": 0.38})

## Screen shake is a setting (v1.0): every shake request routes through
## here so the Esc-menu toggle silences them all at once.
func _shake_it(amount: float) -> void:
	if bool(settings["shake"]):
		shake = maxf(shake, amount)

func _flash(col: Color, dur: float) -> void:
	if not bool(settings["flash"]):
		return # flash effects off (v1.0 accessibility toggle)
	flash_col = col
	flash_max = dur
	flash_t = dur

func _update_fx(delta: float) -> void:
	for r in rings:
		r["ttl"] = float(r["ttl"]) - delta
		var rp := 1.0 - clampf(float(r["ttl"]) / float(r["max_ttl"]), 0.0, 1.0)
		r["r"] = lerpf(4.0, float(r["max_r"]), rp)
	rings = rings.filter(func(r): return float(r["ttl"]) > 0.0)
	for bm in beams:
		bm["ttl"] = float(bm["ttl"]) - delta
	beams = beams.filter(func(bm): return float(bm["ttl"]) > 0.0)
	if flash_t > 0.0:
		flash_t = maxf(0.0, flash_t - delta)
	# The gems shed a slow sparkle mote now and then (v0.11)
	gem_mote_t -= delta
	if gem_mote_t <= 0.0:
		gem_mote_t = 0.33
		var gpos := Vector2(1013, 438) if gem_alt == 0 else Vector2(1010, 470)
		gem_alt = 1 - gem_alt
		_burst(gpos + Vector2(rng.randf_range(-4.0, 4.0), rng.randf_range(-3.0, 3.0)), ["#3fd8c2", "#bffcff"], 1, 10.0, 2.0, -26.0, 1.5)
	# Frost Nova leaves the formation glittering while it holds
	if frozen_t > 0.0:
		frost_spark_t -= delta
		if frost_spark_t <= 0.0:
			frost_spark_t = 0.12
			var cells: Array = []
			for row in DefenseLogic.ROWS:
				for col in DefenseLogic.COLS:
					if logic.is_alive(row, col):
						cells.append(Vector2i(row, col))
			if not cells.is_empty():
				var cc: Vector2i = cells[rng.randi_range(0, cells.size() - 1)]
				_burst(logic.monster_pos(cc.x, cc.y) + Vector2(24, 12), ["#bfe9ff", "#ffffff"], 2, 24.0, 1.8, 30.0, 0.5)
	for f in floats:
		f["ttl"] = float(f["ttl"]) - delta
		f["pos"] = (f["pos"] as Vector2) + Vector2(0, -34.0 * delta)
	floats = floats.filter(func(f): return float(f["ttl"]) > 0.0)
	for b in bursts:
		b["ttl"] = float(b["ttl"]) - delta
	bursts = bursts.filter(func(b): return float(b["ttl"]) > 0.0)
	for pt in parts:
		pt["ttl"] = float(pt["ttl"]) - delta
		var v: Vector2 = pt["vel"]
		v.y += float(pt["grav"]) * delta
		pt["vel"] = v
		pt["pos"] = (pt["pos"] as Vector2) + v * delta
	parts = parts.filter(func(pt): return float(pt["ttl"]) > 0.0)
	for k in flash.keys():
		flash[k] = float(flash[k]) - delta
		if float(flash[k]) <= 0.0:
			flash.erase(k)
	if shake > 0.0:
		shake = maxf(0.0, shake - delta * 16.0)
	if sweep_t > 0.0:
		sweep_t -= delta
	# A shooting star now and then — quiet, rare.
	if shoot_star.is_empty():
		shoot_t -= delta
		if shoot_t <= 0.0:
			shoot_t = rng.randf_range(7.0, 15.0)
			shoot_star = {"pos": Vector2(rng.randf_range(150.0, 800.0), rng.randf_range(60.0, 180.0)), "vel": Vector2(rng.randf_range(240.0, 340.0), rng.randf_range(90.0, 140.0)), "ttl": 0.8}
	else:
		shoot_star["ttl"] = float(shoot_star["ttl"]) - delta
		shoot_star["pos"] = (shoot_star["pos"] as Vector2) + (shoot_star["vel"] as Vector2) * delta
		if float(shoot_star["ttl"]) <= 0.0:
			shoot_star.clear()

## Returns Vector3i(rock, cell_x, cell_y) or (-1,0,0).
func _rock_hit(p: Vector2, _radius: float) -> Vector3i:
	for r in DefenseLogic.ROCK_COUNT:
		var rx := ROCK_XS[r]
		if p.x >= rx and p.x < rx + DefenseLogic.ROCK_W * ROCK_CELL and p.y >= ROCK_TOP and p.y < ROCK_TOP + DefenseLogic.ROCK_H * ROCK_CELL:
			var cx := int((p.x - rx) / ROCK_CELL)
			var cy := int((p.y - ROCK_TOP) / ROCK_CELL)
			if logic.rock_solid(r, cx, cy):
				return Vector3i(r, cx, cy)
	return Vector3i(-1, 0, 0)

# ---------- Debug hooks for the screenshot pass ----------

func debug_force_drop(spell: String, x: float, y: float) -> void:
	drops.append({"pos": Vector2(x, y), "base_x": x, "t": 0.0, "spell": spell})

func debug_give_spell(spell: String) -> void:
	stored_spell = spell
	_update_hud()

func debug_setup_gameplay() -> void:
	start_game()
	for col in range(0, 11, 2):
		logic.kill(4, col)
	logic.kill(3, 4)
	logic.kill(0, 7)
	logic.erode(1, Vector2i(4, 2), 1.6)
	logic.erode(1, Vector2i(9, 5), 1.3)
	dragon = {"x": 640.0, "dir": -1.0, "gold": 57, "revealed": true}
	bolts.append({"pos": Vector2(330, 420), "row": 2, "t": 0.4, "phase": 1.0})
	bolts.append({"pos": Vector2(700, 300), "row": 4, "t": 0.0, "phase": 0.0})
	_try_fire()
	arrows[0]["pos"] = Vector2(archer_x + ARCHER_W / 2.0, 430.0)
	queue_redraw()

func debug_setup_aidpick() -> void:
	start_game()
	for row in DefenseLogic.ROWS:
		for col in DefenseLogic.COLS:
			logic.kill(row, col)
	logic.erode(1, Vector2i(4, 2), 1.8) # give Serra something to mend
	logic.erode(1, Vector2i(9, 4), 1.4)
	_wave_clear()
	queue_redraw()

func debug_setup_wave3() -> void:
	start_game()
	logic.wave = 2
	logic.next_wave() # -> Wave 3: front row is Armour
	logic.damage(4, 2) # cracked, not dead
	logic.damage(4, 5) # cracked
	logic.kill(4, 8)
	logic.kill(0, 3)
	bolts.append({"pos": Vector2(430, 380), "row": 4, "t": 0.2, "phase": 0.5})
	_maybe_spawn_boss() # Wave 3 is a boss wave now: Greymaw leads the escort
	_set_message("Wave 3 — GREYMAW COMES, and his pack with him.")
	_update_hud()
	queue_redraw()

func debug_setup_dragon() -> void:
	start_game()
	dragon = {"x": 500.0, "dir": 1.0, "gold": 57, "revealed": false}
	queue_redraw()

func debug_force_swoop() -> void:
	_start_swoop()

func debug_setup_boss(w: int = 3) -> void:
	start_game()
	logic.wave = w - 1
	logic.next_wave() # -> wave w, a boss wave
	_maybe_spawn_boss()
	_set_message("Wave %d — boss debug (%s)." % [w, str(boss.get("kind", "none"))])
	state = State.PLAYING
	_update_hud()
	queue_redraw()

# ---------- Drawing ----------

func _draw() -> void:
	var shake_off := Vector2.ZERO
	if shake > 0.05:
		shake_off = Vector2(rng.randf_range(-shake, shake), rng.randf_range(-shake, shake))
		draw_set_transform(shake_off, 0.0, Vector2.ONE)
	if bg_tex != null:
		draw_texture(bg_tex, Vector2.ZERO)
	else:
		# Night sky bands
		for i in 12:
			var t := float(i) / 12.0
			draw_rect(Rect2(0, 48 + i * 56, VIEW.x, 56), Color(0.03 + 0.02 * t, 0.05 + 0.02 * t, 0.10 + 0.03 * t))
		for s in stars:
			draw_circle(s, 1.4, Color(0.75, 0.82, 0.95, 0.55))
		# Distant ridge
		draw_colored_polygon(PackedVector2Array([Vector2(0, 560), Vector2(140, 486), Vector2(300, 540), Vector2(470, 478), Vector2(640, 536), Vector2(810, 484), Vector2(1024, 548), Vector2(1024, 596), Vector2(0, 596)]), Color(0.05, 0.09, 0.13))
		# Cliff edges with the glowing gems — installed, pulsing, unexplained
		_draw_cliff(0.0)
		_draw_cliff(VIEW.x - 22.0)
	# The valley breathes (v0.8): the cliff gems pulse where the painting
	# put them, stars twinkle, mist drifts through the bowl, motes rise.
	if bg_tex != null:
		# v0.11 (the designer: "the magical gems need to be more impressive"):
		# layered breathing halos, light spilling down the cliff face,
		# bright cores, and slow four-point flares as the pulse peaks.
		for gi in 2:
			var gpos := Vector2(1013, 438) if gi == 0 else Vector2(1010, 470)
			var gscale := 1.0 if gi == 0 else 0.62
			var pulse := 0.72 + 0.28 * sin(time_s * 1.4 + gi * 1.3)
			draw_circle(gpos + Vector2(-7, 12), 54.0 * gscale, Color(0.25, 0.85, 0.76, 0.05 * pulse))
			draw_circle(gpos, 40.0 * gscale * pulse, Color(0.25, 0.85, 0.76, 0.07))
			draw_circle(gpos, 24.0 * gscale * pulse, Color(0.30, 0.90, 0.80, 0.12))
			draw_circle(gpos, 13.0 * gscale, Color(0.45, 0.97, 0.88, 0.20 * pulse + 0.06))
			draw_circle(gpos, 4.5 * gscale, Color(0.85, 1.0, 0.97, 0.9))
			var flare := pow(maxf(0.0, sin(time_s * 0.9 + gi * 2.1)), 6.0)
			if flare > 0.03:
				var L := (7.0 + 9.0 * flare) * gscale
				var fc := Color(0.80, 1.0, 0.97, 0.75 * flare)
				draw_line(gpos + Vector2(-L, 0), gpos + Vector2(L, 0), fc, 1.6)
				draw_line(gpos + Vector2(0, -L), gpos + Vector2(0, L), fc, 1.6)
		for st in stars:
			var sp: Vector2 = st
			if sp.y < 250.0:
				var tw := 0.30 + 0.30 * sin(time_s * 2.2 + sp.x * 0.7 + sp.y)
				draw_circle(sp, 1.3, Color(0.80, 0.86, 0.97, clampf(tw, 0.05, 0.6)))
		if mist_tex != null:
			for layer in 2:
				var mw := 700.0 + layer * 220.0
				var mx := fmod(time_s * (6.0 + layer * 3.0) + layer * 480.0, VIEW.x + mw) - mw
				draw_texture_rect(mist_tex, Rect2(mx, 520.0 + layer * 62.0, mw, 92.0), false, Color(0.65, 0.78, 0.85, 0.050 - layer * 0.012))
		for mo in motes:
			var mb: Vector2 = mo["pos"]
			var rise := fmod(time_s * float(mo["speed"]) + float(mo["phase"]) * 37.0, 150.0)
			var mp := mb + Vector2(sin(time_s * 0.6 + float(mo["phase"])) * 8.0, -rise)
			var mc := Color("#ffb84a") if bool(mo["warm"]) else Color("#3fd8c2")
			mc.a = (0.30 + 0.22 * sin(time_s * 1.8 + float(mo["phase"]))) * (1.0 - rise / 200.0)
			draw_circle(mp, 1.6, mc)
		if not shoot_star.is_empty():
			var hp: Vector2 = shoot_star["pos"]
			var hv: Vector2 = shoot_star["vel"]
			var ha := clampf(float(shoot_star["ttl"]) / 0.8, 0.0, 1.0) * 0.8
			draw_line(hp - hv * 0.10, hp, Color(0.85, 0.9, 1.0, ha * 0.35), 1.5)
			draw_line(hp - hv * 0.045, hp, Color(0.9, 0.95, 1.0, ha), 1.5)
	# Ground
	draw_rect(Rect2(0, GROUND_Y, VIEW.x, VIEW.y - GROUND_Y), Color(0.10, 0.08, 0.06))
	draw_line(Vector2(0, GROUND_Y), Vector2(VIEW.x, GROUND_Y), Color("#7a6248"), 3.0)
	# Formation — drawn at the eased origin (v0.8 glide); the frame flips at
	# the glide's midpoint, so the march flows instead of teleporting.
	var fi := (march_parity + (1 if _march_progress() >= 0.5 else 0)) % 2
	var shift := _draw_origin() - logic.origin
	for row in DefenseLogic.ROWS:
		for col in DefenseLogic.COLS:
			if not swooper.is_empty() and row == int(swooper["row"]) and col == int(swooper["col"]):
				continue # the swooper draws itself, out of formation
			if logic.is_alive(row, col):
				var kind := logic.kind_for(row)
				if logic.is_cracked(row, col):
					kind = "armour_cracked"
				# The second wolf row wears the russet tint (v0.13, Claude's
				# review): both wolf rows score 20 but read as one kind at a
				# glance; the darker pack now tells them apart.
				if kind == "wolf" and row == 2 and tex.has("wolf_dark"):
					kind = "wolf_dark"
				var mtex: Texture2D = (tex[kind] as Array)[fi]
				var dp := logic.monster_pos(row, col) + shift
				if flash.has("%d,%d" % [row, col]):
					draw_texture_rect(mtex, Rect2(dp, mtex.get_size()), false, Color(2.2, 2.2, 2.2))
				elif frozen_t > 0.0:
					draw_texture_rect(mtex, Rect2(dp, mtex.get_size()), false, Color(0.62, 0.82, 1.12))
				else:
					draw_texture(mtex, dp)
	# Dragon (v0.16): gold scales, flying the high road; Edwin's eye
	# names its hoard overhead when the aid is live.
	if not dragon.is_empty():
		var dkey := "dragon_r" if float(dragon["dir"]) > 0.0 else "dragon"
		var dy := 40.0 + sin(time_s * 2.6) * 3.0
		draw_texture((tex[dkey] as Array)[0], Vector2(float(dragon["x"]), dy))
		if bool(dragon.get("revealed", false)):
			draw_string(ThemeDB.fallback_font, Vector2(float(dragon["x"]) + 26.0, dy + 82.0), "%d GOLD" % int(dragon["gold"]), HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT, -1, 17, Color("#ffd98a"))
	# The swooping bat, and its screech cone while the blast sounds
	if not swooper.is_empty():
		draw_texture((tex["bat"] as Array)[fi], Vector2(float(swooper["x"]), float(swooper["y"])))
		if int(swooper["phase"]) == 1:
			# The beam as it stands NOW (v0.16.1): a wobbling frustum
			# from the bat's mouth to its leading edge, rings riding it.
			var bl := _beam_len()
			var scx := float(swooper["x"]) + 24.0
			var top := float(swooper["y"]) + 28.0
			var wob := sin(time_s * 9.0) * 3.0
			var bh := 20.0 + bl * 0.35
			var cone := PackedVector2Array([Vector2(scx - 5.0, top), Vector2(scx + 5.0, top), Vector2(scx + wob + bh, top + bl), Vector2(scx + wob - bh, top + bl)])
			draw_colored_polygon(cone, Color(0.65, 0.95, 0.9, 0.26))
			draw_line(Vector2(scx - 3.0, top + 4.0), Vector2(scx + wob - bh * 0.4, top + bl), Color(0.65, 0.95, 0.9, 0.30), 2.0)
			draw_line(Vector2(scx + 3.0, top + 4.0), Vector2(scx + wob + bh * 0.4, top + bl), Color(0.65, 0.95, 0.9, 0.30), 2.0)
			if bl > 70.0:
				draw_arc(Vector2(scx + wob * 0.5, top + bl * 0.5), bh * 0.55, 0.5, PI - 0.5, 24, Color(0.65, 0.95, 0.9, 0.65), 2.5)
			draw_line(Vector2(scx + wob - bh, top + bl), Vector2(scx + wob + bh, top + bl), Color(0.65, 0.95, 0.9, 0.7), 2.5)
	# Brood (v0.15): the Matriarch's young, loose in the sky — and the
	# Custodian's gem motes (v0.18), drawn as breathing teal orbs
	for b in brood:
		if str(b.get("kind", "bat")) == "mote":
			var mc := Vector2(float(b["x"]), float(b["y"]))
			var pulse := 0.75 + 0.25 * sin(time_s * 5.0 + float(b["t"]))
			draw_circle(mc, 15.0 * pulse, Color(0.25, 0.85, 0.76, 0.20))
			draw_circle(mc, 9.0, Color(0.35, 0.95, 0.88, 0.9))
			draw_circle(mc, 4.0, Color(0.95, 1.0, 1.0, 0.95))
		else:
			draw_texture((tex["bat"] as Array)[march_parity], Vector2(float(b["x"]), float(b["y"])))
	# Boss (v0.14+): sprite by kind, with its health on a bar
	if not boss.is_empty():
		var bp := Vector2(float(boss["x"]), float(boss["y"]))
		var bsize: Vector2 = boss["size"]
		var bkind := str(boss["kind"])
		var texkey := bkind
		if bkind == "warden" and int(boss["crack_stage"]) > 0:
			texkey = "warden_cracked"
		if bkind == "custodian" and int(boss["crack_stage"]) > 0:
			texkey = "custodian_cracked"
		if tex.has(texkey):
			var bframes: Array = tex[texkey]
			var btex: Texture2D = bframes[int(float(boss["anim_t"]) * 5.0) % bframes.size()] if bkind == "matriarch" else bframes[march_parity % bframes.size()]
			if int(boss["lunge_phase"]) == 1:
				draw_texture_rect(btex, Rect2(bp, bsize), false, Color(1.9, 1.9, 1.9))
			elif boss_flash_t > 0.0:
				draw_texture_rect(btex, Rect2(bp, bsize), false, Color(2.2, 2.2, 2.2))
			elif frozen_t > 0.0:
				draw_texture_rect(btex, Rect2(bp, bsize), false, Color(0.62, 0.82, 1.12))
			else:
				draw_texture_rect(btex, Rect2(bp, bsize), false)
		else:
			draw_rect(Rect2(bp, bsize), Color("#7a4a38"))
		if bkind == "warden" and bool(boss["shield"]):
			var sc := bp + bsize * 0.5
			draw_circle(sc, bsize.x * 0.62, Color(0.35, 0.9, 0.85, 0.13))
			draw_arc(sc, bsize.x * 0.62, 0.0, TAU, 48, Color(0.45, 0.95, 0.9, 0.75), 2.5)
		if bkind == "custodian":
			# His chest gem breathes with the valley's own pulse, and at
			# a phase turn the warding flare rings him whole
			var gc := bp + Vector2(bsize.x * 0.5, bsize.y * 0.36)
			var gpulse := 0.7 + 0.3 * sin(time_s * 2.2)
			draw_circle(gc, 17.0 * gpulse, Color(0.3, 0.95, 0.88, 0.16))
			if float(boss["phase_invuln"]) > 0.0:
				var wc := bp + bsize * 0.5
				draw_circle(wc, bsize.x * 0.66, Color(0.35, 0.9, 0.85, 0.10))
				draw_arc(wc, bsize.x * 0.66, 0.0, TAU, 56, Color(0.45, 0.95, 0.9, 0.8), 3.0)
		var frac := clampf(float(boss["hp"]) / float(boss["max_hp"]), 0.0, 1.0)
		var bar := Rect2(VIEW.x * 0.5 - 150.0, 88.0, 300.0, 10.0)
		draw_rect(bar, Color(0.05, 0.04, 0.03, 0.85))
		# One bar, two metals (v0.16): health in gold-to-red, the armor
		# pool as a steel segment riding ahead of it.
		var total_u := float(int(boss["max_hp"]) + int(boss["max_armor"]))
		var hp_w := bar.size.x * float(boss["hp"]) / total_u
		var ar_w := bar.size.x * float(boss["armor"]) / total_u
		draw_rect(Rect2(bar.position, Vector2(hp_w, bar.size.y)), Color("#ffb84a").lerp(Color("#e2543e"), 1.0 - frac))
		if ar_w > 0.5:
			draw_rect(Rect2(bar.position + Vector2(hp_w, 0.0), Vector2(ar_w, bar.size.y)), Color("#9fb4c8"))
		draw_rect(bar, Color("#c9a86a"), false, 1.5)
		draw_string(ThemeDB.fallback_font, Vector2(VIEW.x * 0.5 - 34.0, 82.0), str(boss["name"]), HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT, -1, 15, Color("#ffd98a"))
		if int(boss["max_armor"]) > 0:
			draw_string(ThemeDB.fallback_font, Vector2(VIEW.x * 0.5 + 156.0, 99.0), "ARMOR %d" % int(boss["armor"]), HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT, -1, 13, Color("#9fb4c8"))
	# Gem lances (v0.18): a ring gathers on the ground line, narrows —
	# then the sky strikes. The flash is one bright breath of a column.
	for l in lances:
		var lx := float(l["x"])
		var lt := clampf(float(l["t"]) / 0.75, 0.0, 1.0)
		draw_arc(Vector2(lx, GROUND_Y - 2.0), 10.0 + lt * 26.0, 0.0, TAU, 32, Color(0.45, 0.95, 0.9, 0.35 + 0.55 * (1.0 - lt)), 2.5)
		draw_line(Vector2(lx, 56.0), Vector2(lx, GROUND_Y - 4.0), Color(0.45, 0.95, 0.9, 0.10 + 0.12 * (1.0 - lt)), 1.5)
	var lance_mul := 1.0 if bool(settings["flash"]) else 0.3
	for f in lance_flashes:
		var fx := float(f["x"])
		var fa := clampf(float(f["ttl"]) / 0.16, 0.0, 1.0) * lance_mul
		draw_rect(Rect2(fx - 8.0, 52.0, 16.0, GROUND_Y - 52.0), Color(0.6, 1.0, 0.96, 0.5 * fa))
		draw_rect(Rect2(fx - 2.5, 52.0, 5.0, GROUND_Y - 52.0), Color(1.0, 1.0, 1.0, 0.9 * fa))
	# Rocks
	_draw_rocks()
	# Archer (blinks while invulnerable). Drawn centred in his 45px slot and
	# bottom-anchored, so the taller generated sprite (40x60) plants its feet
	# exactly where the code archer's did; the code texture (45x51) lands
	# identically.
	var blink := invuln_t > 0.0 and int(time_s * 10.0) % 2 == 0
	if state != State.GAME_OVER and not blink:
		var atex := (tex["archer"] as Array)[0] as Texture2D
		var asz := atex.get_size()
		# v0.9 animation: he breathes at rest, bobs and leans into a walk,
		# and dips for a beat after loosing. The pivot sits at his feet, so
		# his plant on the line never moves.
		var moving := last_move_t > 0.0
		var bob := absf(sin(walk_t * 2.0)) * 2.6 if moving else sin(time_s * 1.7) * 0.8
		var lean := (archer_face * 0.055 + sin(walk_t * 2.0) * 0.02) if moving else 0.0
		if kick_t > 0.0:
			bob -= 1.5
			lean -= archer_face * 0.05
		var pivot := Vector2(archer_x + ARCHER_W / 2.0, ARCHER_Y + 51.0)
		draw_set_transform(pivot, lean, Vector2.ONE)
		draw_texture(atex, Vector2(-asz.x / 2.0, -asz.y - bob))
		draw_set_transform(shake_off, 0.0, Vector2.ONE)
		# Stun stars (v0.16): the screech leaves them circling his head
		if stun_t > 0.0:
			var hc := Vector2(archer_x + ARCHER_W / 2.0, ARCHER_Y - 12.0)
			for si in 3:
				var ang := time_s * 5.0 + float(si) * TAU / 3.0
				draw_circle(hc + Vector2(cos(ang) * 15.0, sin(ang) * 4.0), 2.6, Color("#ffd98a"))
	# Arrows
	for a in arrows:
		var p: Vector2 = a["pos"]
		draw_line(p + Vector2(0, 14), p, Color("#e8ddc4"), 3.0)
		draw_colored_polygon(PackedVector2Array([p + Vector2(-4, 2), p + Vector2(4, 2), p + Vector2(0, -5)]), Color("#ffd98a"))
	# Gloom bolts — teal, gem-touched
	for b in bolts:
		var p2: Vector2 = b["pos"]
		var col := Color("#3fd8c2")
		draw_circle(p2, 4.5, col)
		draw_circle(p2, 2.2, Color("#a8fff2"))
		draw_line(p2 + Vector2(0, -13), p2, Color(0.25, 0.85, 0.76, 0.4), 3.0)
	# Falling sparks (v0.9) — catch one to gain its spell
	for d in drops:
		var dpos: Vector2 = d["pos"]
		var dcol := Color(SPELLS[d["spell"]]["color"])
		var pulse := 0.75 + 0.25 * sin(time_s * 6.0 + float(d["t"]) * 3.0)
		draw_circle(dpos, 17.0 * pulse, Color(dcol, 0.10))
		draw_circle(dpos, 11.0 * pulse, Color(dcol, 0.18))
		var sang := time_s * 2.2 + float(d["t"])
		for a in [sang, sang + PI / 2.0]:
			var dir := Vector2(cos(a), sin(a))
			draw_line(dpos - dir * 9.0, dpos + dir * 9.0, Color(dcol, 0.55), 1.4)
		draw_circle(dpos, 5.5, dcol)
		draw_circle(dpos, 2.2, Color("#ffffff"))
		match String(d["spell"]):
			"volley":
				draw_colored_polygon(PackedVector2Array([dpos + Vector2(-3.4, 2.6), dpos + Vector2(3.4, 2.6), dpos + Vector2(0, -3.8)]), Color(0.35, 0.12, 0.02, 0.85))
			"frost":
				draw_line(dpos + Vector2(-3.4, -3.4), dpos + Vector2(3.4, 3.4), Color(0.05, 0.2, 0.35, 0.9), 1.3)
				draw_line(dpos + Vector2(3.4, -3.4), dpos + Vector2(-3.4, 3.4), Color(0.05, 0.2, 0.35, 0.9), 1.3)
			"gale":
				draw_line(dpos + Vector2(-3.6, 1.2), dpos + Vector2(1.2, 1.2), Color(0.06, 0.25, 0.1, 0.9), 1.4)
				draw_line(dpos + Vector2(-1.2, -1.8), dpos + Vector2(3.6, -1.8), Color(0.06, 0.25, 0.1, 0.9), 1.4)
			"starfall":
				draw_line(dpos + Vector2(0, -4.2), dpos + Vector2(0, 4.2), Color(0.35, 0.24, 0.03, 0.9), 1.4)
				draw_line(dpos + Vector2(-4.2, 0), dpos + Vector2(4.2, 0), Color(0.35, 0.24, 0.03, 0.9), 1.4)
	# Starfall beams (v0.11) — columns of light the strikes ride down
	for bm in beams:
		var bp: Vector2 = bm["pos"]
		var ba := clampf(float(bm["ttl"]) / 0.22, 0.0, 1.0)
		draw_line(Vector2(bp.x, 26.0), bp, Color(1.0, 0.93, 0.70, 0.45 * ba), 6.0)
		draw_line(Vector2(bp.x, 26.0), bp, Color(1.0, 1.0, 1.0, 0.85 * ba), 2.0)
	# Bursts
	for b in bursts:
		var bp: Vector2 = b["pos"]
		var bc: Color = b["color"]
		var r := 8.0 + (0.5 - float(b["ttl"])) * 46.0
		for a in 6:
			var ang := float(a) * PI / 3.0 + 0.4
			draw_line(bp, bp + Vector2(cos(ang), sin(ang)) * r, bc, 2.5)
	# Particles (v0.8) — the shower the line bursts only hinted at
	for pt in parts:
		var pa := clampf(float(pt["ttl"]) / maxf(float(pt["max"]), 0.01), 0.0, 1.0)
		var pc: Color = pt["color"]
		pc.a = pa
		draw_circle(pt["pos"], float(pt["size"]) * (0.45 + 0.55 * pa), pc)
	# Wave-clear sweep (v0.8)
	if sweep_t > 0.0:
		var sy := lerpf(GROUND_Y, 60.0, 1.0 - sweep_t / 0.7)
		var sa := sweep_t / 0.7
		draw_rect(Rect2(0, sy, VIEW.x, 30.0), Color(0.25, 0.85, 0.76, 0.08 * sa))
		draw_line(Vector2(0, sy), Vector2(VIEW.x, sy), Color(0.55, 0.95, 0.88, 0.35 * sa), 2.0)
	# Shockwave rings (v0.11)
	for r in rings:
		var rc: Color = r["color"]
		var ra := (1.0 - float(r["r"]) / float(r["max_r"])) * 0.85
		draw_arc(r["pos"], float(r["r"]), 0.0, TAU, 64, Color(rc, ra), 2.5)
	# Floating score text
	var font: Font = ThemeDB.fallback_font
	for f in floats:
		draw_string(font, f["pos"], f["text"], HorizontalAlignment.HORIZONTAL_ALIGNMENT_LEFT, -1, 20, f["color"])

	if flash_t > 0.0:
		draw_rect(Rect2(0, 0, VIEW.x, VIEW.y), Color(flash_col, 0.26 * flash_t / flash_max))
	draw_set_transform(Vector2.ZERO, 0.0, Vector2.ONE)

func _draw_cliff(x: float) -> void:
	draw_rect(Rect2(x, 48, 22, 664), Color(0.07, 0.09, 0.12))
	var pulse := 0.55 + 0.35 * sin(time_s * 1.4 + x)
	for i in 4:
		var gy := 150.0 + i * 140.0 + (18.0 if int(x) == 0 else -12.0)
		var c := Color(0.25, 0.85, 0.76, pulse)
		var ctr := Vector2(x + 11, gy)
		draw_colored_polygon(PackedVector2Array([ctr + Vector2(0, -7), ctr + Vector2(5, 0), ctr + Vector2(0, 7), ctr + Vector2(-5, 0)]), c)

func _draw_rocks() -> void:
	# Wooden stockades (the designer, Nov 10, 2026 — supersedes the castle wall):
	# every cell a slice of log. Logs read through per-log shading, a dark
	# seam where logs meet (every second column), grain speckle, a darker
	# binding crossbeam row, and a sharpened point on any log top the
	# erosion exposes — so damage leaves jagged, splintered ends.
	var shades := [Color("#8a6a45"), Color("#7d5f3c"), Color("#96754e")]
	for r in DefenseLogic.ROCK_COUNT:
		for cy in DefenseLogic.ROCK_H:
			for cx in DefenseLogic.ROCK_W:
				if logic.rock_solid(r, cx, cy):
					var rect := Rect2(ROCK_XS[r] + cx * ROCK_CELL, ROCK_TOP + cy * ROCK_CELL, ROCK_CELL, ROCK_CELL)
					var shade: Color = shades[(cx / 2 + r) % 3].darkened(cy * 0.018)
					if cy == 5:
						shade = shade.darkened(0.22)
					draw_rect(rect, shade)
					if cx % 2 == 0:
						draw_line(rect.position, rect.position + Vector2(0, ROCK_CELL), Color(0.16, 0.10, 0.05, 0.55), 1.5)
					if (cx * 31 + cy * 17) % 7 == 0:
						draw_circle(rect.position + Vector2(3, 3), 1.1, Color(0.2, 0.13, 0.06, 0.5))
					if cy == 0 or not logic.rock_solid(r, cx, cy - 1):
						draw_colored_polygon(PackedVector2Array([rect.position + Vector2(0, 1), rect.position + Vector2(ROCK_CELL, 1), rect.position + Vector2(ROCK_CELL / 2.0, -3.5)]), shade.lightened(0.25))
