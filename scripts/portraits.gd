class_name EverwoodPortraits
extends RefCounted

## Carved companion medallions (v2.0). Each ally gets a wooden token in
## the bezel's style — dark rim, brass bead ring, a coloured inlay and a
## carved emblem — drawn with plain CanvasItem calls so it scales cleanly
## anywhere: the intermission panel, the How to Play page, the prologue.

## Painted portraits (v2.0.1): SpriteCook pixel busts in sprites/portraits,
## resampled once to the medallion's inlay and masked to a circle. When a
## portrait is missing the carved emblem is drawn instead.
static var _cache := {}

static func portrait(id: String, px: int) -> Texture2D:
	var key := "%s@%d" % [id, px]
	if _cache.has(key):
		return _cache[key]
	var path := "res://sprites/portraits/%s.png" % id
	var tex: Texture2D = null
	if ResourceLoader.exists(path):
		var src := load(path) as Texture2D
		if src != null:
			var img := src.get_image()
			if img != null:
				img = img.duplicate()
				if img.is_compressed():
					img.decompress()
				img.convert(Image.FORMAT_RGBA8)
				img.resize(px, px, Image.INTERPOLATE_LANCZOS)
				var h := px * 0.5
				for y in px:
					for x in px:
						var d := Vector2(x + 0.5 - h, y + 0.5 - h).length()
						if d > h:
							var col := img.get_pixel(x, y)
							col.a *= clampf(1.0 - (d - h), 0.0, 1.0)
							img.set_pixel(x, y, col)
				tex = ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex

static func draw_medallion(ci: CanvasItem, id: String, c: Vector2, r: float, glow := 0.0) -> void:
	var info: Dictionary = EverwoodStory.COMPANIONS.get(id, {})
	var tint := Color(str(info.get("color", "#9fd8cf")))
	if glow > 0.0:
		ci.draw_circle(c, r * 1.35, Color(tint, 0.10 * glow))
		ci.draw_circle(c, r * 1.18, Color(tint, 0.16 * glow))
	# Rim: carved dark wood with a lit upper edge
	ci.draw_circle(c, r, Color("#2a1b10"))
	ci.draw_arc(c, r - 1.5, PI * 1.05, PI * 1.95, 32, Color("#6e4c2c"), 2.5)
	ci.draw_circle(c, r * 0.86, Color("#4a3220"))
	# Brass beads around the rim
	for i in 12:
		var a := TAU * float(i) / 12.0
		ci.draw_circle(c + Vector2(cos(a), sin(a)) * r * 0.93, maxf(1.2, r * 0.045), Color("#c9a86a"))
	# Inlay
	ci.draw_circle(c, r * 0.76, tint.darkened(0.62))
	ci.draw_circle(c, r * 0.70, tint.darkened(0.48))
	ci.draw_arc(c, r * 0.70, PI * 1.1, PI * 1.9, 24, Color(tint.lightened(0.2), 0.45), 2.0)
	# A teal gem set at the crown, like the cliff's
	var g := c + Vector2(0, -r * 0.93)
	var gs := r * 0.11
	ci.draw_colored_polygon(PackedVector2Array([g + Vector2(0, -gs), g + Vector2(gs, 0), g + Vector2(0, gs), g + Vector2(-gs, 0)]), Color("#3fd8c2"))
	var px := int(round(r * 1.6))
	var tex := portrait(id, px)
	if tex != null:
		ci.draw_texture_rect(tex, Rect2(c - Vector2(px, px) * 0.5, Vector2(px, px)), false)
		# A carved lip over the portrait's edge, lit along the top
		ci.draw_arc(c, r * 0.80 + 1.0, 0.0, TAU, 64, Color("#2a1b10"), 3.0)
		ci.draw_arc(c, r * 0.80 + 1.0, PI * 1.15, PI * 1.85, 24, Color(tint.lightened(0.25), 0.55), 1.5)
	else:
		_emblem(ci, str(info.get("emblem", "eye")), c, r * 0.5, tint.lightened(0.45))

static func _emblem(ci: CanvasItem, e: String, c: Vector2, s: float, col: Color) -> void:
	var w := maxf(1.5, s * 0.12)
	var shadow := Color(0, 0, 0, 0.45)
	var off := Vector2(1, 1.5)
	for pass_i in 2:
		var k := shadow if pass_i == 0 else col
		var o := off if pass_i == 0 else Vector2.ZERO
		match e:
			"axe":
				ci.draw_line(c + o + Vector2(-0.7, 0.9) * s, c + o + Vector2(0.55, -0.75) * s, k, w * 1.2)
				ci.draw_colored_polygon(PackedVector2Array([
					c + o + Vector2(0.15, -0.95) * s, c + o + Vector2(0.95, -0.55) * s,
					c + o + Vector2(0.85, 0.05) * s, c + o + Vector2(0.35, -0.25) * s]), k)
			"lamp":
				ci.draw_colored_polygon(PackedVector2Array([
					c + o + Vector2(-0.45, 0.85) * s, c + o + Vector2(0.45, 0.85) * s,
					c + o + Vector2(0.3, 0.1) * s, c + o + Vector2(-0.3, 0.1) * s]), k)
				ci.draw_line(c + o + Vector2(-0.4, 0.1) * s, c + o + Vector2(0.4, 0.1) * s, k, w)
				ci.draw_colored_polygon(PackedVector2Array([
					c + o + Vector2(0, -0.95) * s, c + o + Vector2(0.22, -0.35) * s,
					c + o + Vector2(0, -0.12) * s, c + o + Vector2(-0.22, -0.35) * s]), k)
			"leaf":
				ci.draw_colored_polygon(PackedVector2Array([
					c + o + Vector2(0, -0.95) * s, c + o + Vector2(0.55, -0.35) * s,
					c + o + Vector2(0.45, 0.35) * s, c + o + Vector2(0, 0.75) * s,
					c + o + Vector2(-0.45, 0.35) * s, c + o + Vector2(-0.55, -0.35) * s]), k)
				if pass_i == 1:
					ci.draw_line(c + Vector2(0, -0.8) * s, c + Vector2(0, 0.95) * s, col.darkened(0.55), w * 0.8)
					ci.draw_line(c + Vector2(0, -0.1) * s, c + Vector2(0.3, -0.4) * s, col.darkened(0.55), w * 0.6)
					ci.draw_line(c + Vector2(0, 0.25) * s, c + Vector2(-0.3, -0.05) * s, col.darkened(0.55), w * 0.6)
			"bow":
				ci.draw_arc(c + o + Vector2(0.35, 0) * s, s * 0.95, PI * 0.62, PI * 1.38, 24, k, w * 1.1)
				ci.draw_line(c + o + Vector2(-0.12, -0.88) * s, c + o + Vector2(-0.12, 0.88) * s, k, w * 0.5)
				ci.draw_line(c + o + Vector2(-0.6, 0) * s, c + o + Vector2(0.85, 0) * s, k, w * 0.8)
				ci.draw_colored_polygon(PackedVector2Array([
					c + o + Vector2(0.95, 0) * s, c + o + Vector2(0.7, -0.14) * s, c + o + Vector2(0.7, 0.14) * s]), k)
			_: # eye
				ci.draw_arc(c + o + Vector2(0, 0.55) * s, s * 0.95, PI * 1.22, PI * 1.78, 24, k, w)
				ci.draw_arc(c + o + Vector2(0, -0.55) * s, s * 0.95, PI * 0.22, PI * 0.78, 24, k, w)
				ci.draw_circle(c + o, s * 0.26, k)
				if pass_i == 1:
					ci.draw_circle(c + Vector2(-0.08, -0.08) * s, s * 0.08, Color(1, 1, 1, 0.9))
