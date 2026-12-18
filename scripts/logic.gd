class_name DefenseLogic
extends RefCounted

## Pure game logic for Everwood Defense — no scene dependencies, headless-testable.
## A fixed-shooter siege in the Everwood universe (concept: EVERWOOD_DEFENSE_CONCEPT.md,
## decisions Nov 9, 2026). v2.0 adds the streak multiplier, companion ranks,
## endless-watch omens, scaling pack-train prices and the night's progress
## toward dawn.

const ROWS := 5
const COLS := 11
const ROW_SCORES: Array[int] = [30, 20, 20, 10, 10]
const ROW_KINDS: Array[String] = ["bat", "wolf", "wolf", "rat", "rat"]
const COL_DX := 64.0
const ROW_DY := 46.0
const STEP_X := 14.0
const DROP_Y := 20.0
const LEFT_LIMIT := 30.0
const RIGHT_LIMIT := 994.0
const MON_W := 48.0
const MON_H := 32.0
const EXTRA_LIFE_AT := 1500
const DRAGON_GOLD_MIN := 25
const DRAGON_GOLD_MAX := 75
const ARMOUR_FROM_WAVE := 3 # DECIDED Nov 9, 2026: Wave 1 pure classic, Armours Wave 3+
const ARMOUR_SCORE := 20 # front-row rat was 10; a 2-hit Armour earns double

const ROCK_W := 14 # cells
const ROCK_H := 8 # cells
const ROCK_COUNT := 4

var alive: Array[bool] = []
var hp: Array[int] = []
var origin := Vector2(96, 108)
var dir := 1
var wave := 1
var score := 0
var gold := 0 # the dragon's coin (v0.16): earned in the sky, spent between waves
var lives := 3

## Difficulty (v0.17, the designer's pick from the reviewers' list): NORMAL is
## the game exactly as it always played; the others turn existing
## knobs only. march = interval multiplier (higher = slower), rise =
## formation start offset in rows (negative = higher up), boss =
## armor/HP multiplier, bolt = fire-interval multiplier, bolt_cap =
## max bolts on screen, swoop = screech cadence range in seconds.
var difficulty := "normal"
const DIFFICULTIES := {
	"easy": {"march": 1.3, "lives": 4, "rise": -1, "boss": 0.75, "bolt": 1.35, "bolt_cap": 3, "swoop_lo": 12.0, "swoop_hi": 18.0},
	"normal": {"march": 1.0, "lives": 3, "rise": 0, "boss": 1.0, "bolt": 1.0, "bolt_cap": 5, "swoop_lo": 7.0, "swoop_hi": 12.0},
	"arcade": {"march": 0.8, "lives": 3, "rise": 1, "boss": 1.25, "bolt": 0.75, "bolt_cap": 6, "swoop_lo": 5.0, "swoop_hi": 9.0},
}

func diff() -> Dictionary:
	return DIFFICULTIES.get(difficulty, DIFFICULTIES["normal"])
var extra_life_given := false
var rock_cells: Array = [] # Array of PackedByteArray, ROCK_W*ROCK_H each, 1 = solid

# Companion aids (v0.4, Decision 5 settled YES by the designer): one aid picked between
# waves, applies to the next wave only. Flags clear in reset_formation.
const AIDS: Array[String] = ["serra", "pell", "thal", "bram", "edwin"]
const SERRA_RESTORE := 36 # cells, on the most-damaged boulder
const THAL_SLOW := 1.35 # march interval multiplier while Thal's aid holds
var aid := ""
var boss_wave := false # current wave is a boss wave (v0.14)

## Boss waves (v0.14, the designer's call): every third wave a boss leads a
## reduced escort formation instead of the full 5x11 taking the field.
static func is_boss_wave(n: int) -> bool:
	return n % 3 == 0
var thal_slow := false
var thal_mult := THAL_SLOW # rank-scaled march slow (v2.0)

# --- v2.0: the streak. Consecutive arrows that strike something build
# it; a wasted arrow (sky or stockade) or a fall breaks it. The streak
# multiplies kill score: x1, x2 at 5, x3 at 10, x4 at 20.
const STREAK_STEPS: Array[int] = [5, 10, 20]
var streak := 0
var best_streak := 0

func mult() -> int:
	var m := 1
	for s in STREAK_STEPS:
		if streak >= s:
			m += 1
	return m

## An arrow struck something. Returns true when the multiplier rose.
func register_hit() -> bool:
	var before := mult()
	streak += 1
	best_streak = maxi(best_streak, streak)
	return mult() > before

## An arrow was wasted, or the archer fell. Returns the streak lost.
func register_miss() -> int:
	var lost := streak
	streak = 0
	return lost

# --- v2.0: companion ranks. Choosing the same ally again in a run
# deepens their aid (rank 1..3). Ranks reset with the run.
const MAX_RANK := 3
const SERRA_BY_RANK: Array[int] = [0, 36, 60, 100]
const THAL_BY_RANK: Array[float] = [1.0, 1.35, 1.5, 1.7]
const BRAM_BY_RANK: Array[float] = [0.0, 10.0, 18.0, 30.0]
var aid_ranks := {}

func rank_of(id: String) -> int:
	return int(aid_ranks.get(id, 0))

# --- v2.0: the endless watch draws omens. From wave 13, ordinary waves
# roll one; boss waves never do.
const OMENS: Array[String] = ["fog", "gale", "bloodmoon", "swarm", "starless"]
var omen := ""

func roll_omen(rng: RandomNumberGenerator) -> String:
	omen = ""
	if wave > 12 and not boss_wave:
		omen = OMENS[rng.randi_range(0, OMENS.size() - 1)]
	return omen

## The night's progress toward dawn (v2.0): 0 at the first wave of a
## night, 1 at its twelfth. The campaign is one night; every further
## twelve waves of the endless watch is another.
func dawn() -> float:
	return clampf(float((wave - 1) % 12) / 11.0, 0.0, 1.0)

## Pack-train prices climb as the night wears on (v2.0): +8% a wave,
## rounded to 5 gold.
func shop_price(base: int) -> int:
	var p := float(base) * (1.0 + 0.08 * float(wave - 1))
	return int(round(p / 5.0)) * 5
var bram_bow := false # scene enforces two arrows in flight for its first seconds
var edwin_eye := false # scene reveals the dragon's gold when it crosses
var temp_life := false # Pell's spare archer: consumed before a real life

func _init() -> void:
	reset_game()

func reset_game() -> void:
	wave = 1
	score = 0
	gold = 0
	streak = 0
	best_streak = 0
	aid_ranks = {}
	omen = ""
	lives = int(diff()["lives"])
	extra_life_given = false
	reset_formation()
	reset_rocks()

func reset_formation() -> void:
	aid = ""
	omen = ""
	thal_slow = false
	bram_bow = false
	edwin_eye = false
	temp_life = false
	boss_wave = is_boss_wave(wave)
	alive.clear()
	hp.clear()
	for row in ROWS:
		for col in COLS:
			# Boss waves field a reduced escort — the wolf row and the two
			# front rows (3x11) — and start lower, leaving the boss the sky.
			alive.append(not boss_wave or row >= 2)
			hp.append(2 if kind_for(row) == "armour" else 1)
	dir = 1
	var start_y := 108.0 + float(mini(wave - 1, 6)) * 22.0
	if not boss_wave:
		# Difficulty rise (v0.17): Easy starts a row higher, Arcade a
		# row lower. Boss escorts keep their tuned 224 on every level.
		start_y += float(int(diff()["rise"])) * 46.0
	if boss_wave:
		# v0.14.1 (the designer's playtest): 252 started the escort so low the boss
		# wave was much harder than a normal wave. 224 keeps a gap under the
		# prowling boss (band bottom 206) and gives the watch real time.
		start_y = 224.0
	origin = Vector2(96, start_y)

func rock_template() -> PackedByteArray:
	var cells := PackedByteArray()
	cells.resize(ROCK_W * ROCK_H)
	for y in ROCK_H:
		for x in ROCK_W:
			# Stockade silhouette (the designer, Nov 10, 2026 — supersedes the
			# castle wall): the logs stand in pairs; odd pairs are one cell
			# shorter, so the top edge alternates tall/short logs.
			var top := 0 if (x / 2) % 2 == 0 else 1
			var solid := y >= top
			cells[y * ROCK_W + x] = 1 if solid else 0
	return cells

func reset_rocks() -> void:
	rock_cells.clear()
	for r in ROCK_COUNT:
		rock_cells.append(rock_template())

func alive_count() -> int:
	var n := 0
	for a in alive:
		if a:
			n += 1
	return n

func idx(row: int, col: int) -> int:
	return row * COLS + col

func is_alive(row: int, col: int) -> bool:
	return alive[idx(row, col)]

func monster_pos(row: int, col: int) -> Vector2:
	return origin + Vector2(col * COL_DX, row * ROW_DY)

func monster_rect(row: int, col: int) -> Rect2:
	return Rect2(monster_pos(row, col), Vector2(MON_W, MON_H))

## Seconds between formation steps. The soul of the original: as the formation
## thins, it marches faster. ~1.0s at full strength, ~0.06s for the last monster.
func march_interval() -> float:
	var frac := float(maxi(alive_count(), 1)) / float(ROWS * COLS)
	var base := 0.06 + 0.94 * pow(frac, 1.5)
	var iv := base * pow(0.92, float(wave - 1))
	iv *= float(diff()["march"])
	if thal_slow:
		iv *= thal_mult
	if omen == "swarm":
		iv *= 0.85
	return iv

## Advance the formation one step. Returns "move" or "drop" (edge hit: reverse + descend).
func march_step() -> String:
	var next_x := origin.x + dir * STEP_X
	var min_x := INF
	var max_x := -INF
	for row in ROWS:
		for col in COLS:
			if is_alive(row, col):
				var x := next_x + col * COL_DX
				min_x = minf(min_x, x)
				max_x = maxf(max_x, x + MON_W)
	if min_x < LEFT_LIMIT or max_x > RIGHT_LIMIT:
		dir = -dir
		origin.y += DROP_Y
		return "drop"
	origin.x = next_x
	return "move"

## The front (lowest living) row in a column — the only monster in that file that may fire.
func front_row(col: int) -> int:
	for row in range(ROWS - 1, -1, -1):
		if is_alive(row, col):
			return row
	return -1

## What a row fields this wave. The front row becomes Animated Armours from Wave 3.
func kind_for(row: int) -> String:
	if row == ROWS - 1 and wave >= ARMOUR_FROM_WAVE:
		return "armour"
	return ROW_KINDS[row]

func score_for(row: int) -> int:
	return ARMOUR_SCORE if kind_for(row) == "armour" else ROW_SCORES[row]

func is_cracked(row: int, col: int) -> bool:
	return is_alive(row, col) and kind_for(row) == "armour" and hp[idx(row, col)] == 1

## Gale spell (v0.9): the formation is blown back — one descent undone and
## the line pushed toward its starting column. True if anything moved.
func push_back() -> bool:
	var before := origin
	origin.y = maxf(108.0, origin.y - DROP_Y)
	origin.x = move_toward(origin.x, 96.0, 16.0)
	return origin != before

## One arrow's worth of damage. Returns {points, killed, cracked}:
## an Armour's first hit only cracks it (0 points); the second fells it.
func damage(row: int, col: int) -> Dictionary:
	if not is_alive(row, col):
		return {"points": 0, "killed": false, "cracked": false}
	hp[idx(row, col)] -= 1
	if hp[idx(row, col)] > 0:
		return {"points": 0, "killed": false, "cracked": true}
	alive[idx(row, col)] = false
	return {"points": score_for(row), "killed": true, "cracked": false}

## Kill a monster outright (tests/debug); returns the points it was worth.
func kill(row: int, col: int) -> int:
	if not is_alive(row, col):
		return 0
	alive[idx(row, col)] = false
	hp[idx(row, col)] = 0
	return score_for(row)

## Add points; returns true exactly once, when the extra-life threshold is crossed.
func add_score(n: int) -> bool:
	var before := score
	score += n
	if not extra_life_given and before < EXTRA_LIFE_AT and score >= EXTRA_LIFE_AT:
		extra_life_given = true
		lives += 1
		return true
	return false

## Has any living monster's feet reached the defense line?
func landed(line_y: float) -> bool:
	for row in ROWS:
		for col in COLS:
			if is_alive(row, col) and monster_pos(row, col).y + MON_H >= line_y:
				return true
	return false

func wave_cleared() -> bool:
	return alive_count() == 0

func next_wave() -> void:
	wave += 1
	reset_formation()
	# v0.4 rule change (disclosed): boulder damage now CARRIES between waves —
	# the rocks are a run-long resource, and Serra's aid is how you get stone back.
	# reset_game() still starts a fresh run with fresh rocks.

## Boss death scatters the escort (v0.14): every living monster flees.
func clear_formation() -> void:
	for i in alive.size():
		alive[i] = false

## The dragon's hoard (v0.16, replaces the Watcher's mystery score):
## coin only, rolled when it takes wing so Edwin can call it in advance.
func dragon_gold(rng: RandomNumberGenerator) -> int:
	return rng.randi_range(DRAGON_GOLD_MIN, DRAGON_GOLD_MAX)

func add_gold(n: int) -> void:
	gold += n

# --- Rocks (cell space; the scene converts world <-> cell) ---

func rock_solid(rock: int, cx: int, cy: int) -> bool:
	if cx < 0 or cy < 0 or cx >= ROCK_W or cy >= ROCK_H:
		return false
	return rock_cells[rock][cy * ROCK_W + cx] == 1

func rock_solid_count(rock: int) -> int:
	var n := 0
	for v in rock_cells[rock]:
		n += int(v)
	return n

## Blast a circular hole; returns how many solid cells were removed.
func erode(rock: int, center: Vector2i, radius: float) -> int:
	var removed := 0
	var r := int(ceil(radius))
	for dy in range(-r, r + 1):
		for dx in range(-r, r + 1):
			if Vector2(dx, dy).length() <= radius:
				var cx := center.x + dx
				var cy := center.y + dy
				if rock_solid(rock, cx, cy):
					rock_cells[rock][cy * ROCK_W + cx] = 0
					removed += 1
	return removed

## Lose an archer. Pell's blessed spare goes first. Returns
## "temp" (spare consumed), "life" (a real archer lost), or "dead" (none left).
func lose_archer() -> String:
	if temp_life:
		temp_life = false
		return "temp"
	lives -= 1
	return "life" if lives > 0 else "dead"

# --- Companion aids (v0.4) ---

## Apply the aid picked between waves; call AFTER next_wave() (its formation
## reset clears the previous wave's flags). Returns cells restored (Serra only).
func set_aid(id: String) -> int:
	aid = id
	thal_slow = false
	bram_bow = false
	edwin_eye = false
	temp_life = false
	if AIDS.has(id):
		aid_ranks[id] = mini(rank_of(id) + 1, MAX_RANK)
	var rank := maxi(rank_of(id), 1)
	match id:
		"serra":
			return serra_restore(SERRA_BY_RANK[rank])
		"pell":
			temp_life = true
		"thal":
			thal_slow = true
			thal_mult = THAL_BY_RANK[rank]
		"bram":
			bram_bow = true
		"edwin":
			edwin_eye = true
	return 0

## The most-damaged boulder's index, or -1 when every boulder is whole.
func most_damaged_rock() -> int:
	var template_count := 0
	for v in rock_template():
		template_count += int(v)
	var worst := -1
	var worst_count := template_count
	for r in ROCK_COUNT:
		var c := rock_solid_count(r)
		if c < worst_count:
			worst_count = c
			worst = r
	return worst

## Serra's crew re-stacks stone: restore up to SERRA_RESTORE missing silhouette
## cells on the most-damaged boulder, bottom rows first (a stable rebuild).
## Returns how many cells came back; 0 when there is nothing to rebuild.
func serra_restore(amount: int = SERRA_RESTORE) -> int:
	var rock := most_damaged_rock()
	if rock < 0:
		return 0
	var template := rock_template()
	var restored := 0
	var xs: Array[int] = []
	for x in ROCK_W:
		xs.append(x)
	xs.sort_custom(func(a, b): return absf(float(a) - 6.5) < absf(float(b) - 6.5))
	for y in range(ROCK_H - 1, -1, -1):
		for x in xs:
			if restored >= amount:
				return restored
			var i := y * ROCK_W + x
			if template[i] == 1 and rock_cells[rock][i] == 0:
				rock_cells[rock][i] = 1
				restored += 1
	return restored

## Arrow limit — one in flight is the original's reload tension; Bram's aid
## briefly allows two.
static func can_fire(active_count: int, limit: int) -> bool:
	return active_count < limit
