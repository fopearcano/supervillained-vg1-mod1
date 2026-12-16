## Godot-only (no TS twin: tests/barkBack.test.ts and the Green Zone use these through threats.ts, step C): the cats,
## the tennis balls and Bagnaskiz (entities/critters.gd, with ThreatLogic.flee_direction and GameMap.move_circle)
## replayed against the TS as scripted replays (docs/godot-port/README.md, section 6), from the fixtures
## critters/cat, ball, pug (and critters/small, the small open map's rows) dumped by scripts/godot/dump/critters.dump.ts
## with the real critters.ts in the booted TS game. Each step is made as the dump makes it: save_prev(), the case's
## events (startle, take, hit), the step, then sync((k % 5) / 4); the point a critter flees from (or runs into) is the
## dump's, read from the fixture; Bagnaskiz's pickTarget gives the dump's picks in order. Math.random is SvRandom
## seeded with the case's seed: its draws (fleeDirection's, one per open direction) are counted exactly. Discrete
## fields (states, returns, the animator's clip, facing and frame, tints, the rounded position, the draws, the map's
## changed dirt and health) are compared exactly, step by step; continuous ones (positions, clocks, the knockback, the
## flee direction, alpha) within 1e-6. Decisions that flip on a boundary right after values within tolerance: none.
extends TestCase

const DT: float = 1.0 / 60.0
const EPS: float = 1e-6

const CAT_FIELDS: Array[String] = ["px", "py", "returned", "gx", "gy", "z", "fade", "state", "age", "stateTime",
	"think", "dir.x", "dir.y", "caught", "anim", "animator dir", "animator time", "frame", "tint", "position x",
	"position y", "alpha", "draws"]
const CAT_KINDS: String = "ccecccceccccceeeceeeece"
const BALL_FIELDS: Array[String] = ["returned", "gx", "gy", "age", "t", "sprite y", "fade", "taken", "position x",
	"position y", "alpha"]
const BALL_KINDS: String = "eccccvceeec"
const PUG_FIELDS: Array[String] = ["px", "py", "returned", "gx", "gy", "state", "hits", "target x", "target y",
	"retarget", "trail", "stateTime", "kx", "ky", "bumpCooldown", "lastDir x", "lastDir y", "fade", "active", "anim",
	"animator dir", "animator time", "frame", "tint", "position x", "position y", "alpha", "dirt", "health", "draws"]
const PUG_KINDS: String = "ccecceeccccccccccceeeceeeeceee"

func _init() -> void:
	# The textures the critters show (the logic does not read them; without them the registry warns).
	if not Textures.textures.has("cat_idle_S_0") or not Textures.textures.has("bagnaskiz_idle_S_0") \
			or not Textures.textures.has("ball_0"):
		Build.build_global_textures("current")

static func _map(key: String) -> GameMap:
	if key == "level1":
		return GameMap.new(Level.load_level(Levels.LEVEL_1))
	return GameMap.new(Level.parse_ascii_map(Fixtures.load("critters/small")))

static func _alpha_at(k: int) -> float:
	return float(k % 5) / 4.0

## PIXI's `sprite.tint` (0xRRGGBB) of a sprite whose tint is its self_modulate.
static func _tint_of(s: Sprite2D) -> int:
	return (s.self_modulate.to_rgba32() >> 8) & 0xffffff

## _lib.ts fnv1a over bytes.
static func _fnv1a(bytes: PackedByteArray) -> int:
	var h: int = 0x811c9dc5
	for b: int in bytes:
		h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
	return h

## The dump's `changedDirt`: the tiles marked changed (index i32, dirt f32, in the order they were marked), hashed;
## then forgotten.
static func _changed_dirt(map: GameMap) -> int:
	var b: PackedByteArray = PackedByteArray()
	b.resize(map.changed.size() * 8)
	var n: int = 0
	for k: int in map.changed:
		b.encode_s32(n, k)
		b.encode_float(n + 4, map.dirt[k])
		n += 8
	map.changed.clear()
	return _fnv1a(b)

static func _is_num(v: Variant) -> bool:
	return v is float or v is int

## Whether `got` differs from `want` for a field of kind "c" (continuous: within EPS), "e" (exact: a number by its
## bits, anything else by type and value) or "v" (a number by its value: -0 equals 0; a sprite's offset, where PIXI's
## ObservablePoint keeps 0 when -0 is set on it, `0 !== -0` being false, and a node keeps the -0: the same pixels).
static func _differs(got: Variant, want: Variant, kind: String) -> bool:
	if _is_num(got) and _is_num(want):
		var a: float = float(got)
		var b: float = float(want)
		if is_nan(a) and is_nan(b):
			return false
		if kind == "c":
			return not (absf(a - b) <= EPS)
		if kind == "v":
			return a != b
		return JsNumber.raw(a) != JsNumber.raw(b)
	return typeof(got) != typeof(want) or got != want

## Compares one step's row; on the first field that differs, reports it and returns false.
func _row(got: Array, want: Array, kinds: String, fields: Array[String], what: String) -> bool:
	check_eq(got.size(), want.size(), "%s: fields" % what)
	for f: int in mini(got.size(), want.size()):
		if _differs(got[f], want[f], kinds[f]):
			var g: Variant = got[f]
			var w: Variant = want[f]
			if _is_num(g) and _is_num(w) and kinds[f] == "c":
				check_abs(float(g), float(w), EPS, "%s: %s" % [what, fields[f]])
			elif _is_num(g) and _is_num(w) and kinds[f] == "v":
				check_eq(float(g), float(w), "%s: %s" % [what, fields[f]])
			elif _is_num(g) and _is_num(w):
				check_bits(float(g), float(w), "%s: %s" % [what, fields[f]])
			else:
				check_eq(g, w, "%s: %s" % [what, fields[f]])
			return false
	return true

static func _case(cases: Array, name: String) -> Dictionary:
	for c: Dictionary in cases:
		if c["name"] == name:
			return c
	return {}

# --- cats --------------------------------------------------------------------------------------------------------------

func _cat(name: String) -> void:
	var c: Dictionary = _case(Fixtures.load("critters/cat"), name)
	check(not c.is_empty(), "the case " + name)
	if c.is_empty():
		return
	var map: GameMap = _map(c["map"])
	var start: Array = c["start"]
	var rows: Array = c["steps"]
	var events: Array = c["events"]
	SvRandom.seed(c["seed"])
	var cat: Critters.Cat = Critters.Cat.new(start[0], start[1], c["tint"])
	cat.age = c["age"]
	var made: int = 0
	for k: int in rows.size():
		var want: Array = rows[k]
		var px: float = want[0]
		var py: float = want[1]
		cat.save_prev()
		for ev: Array in events:
			if int(ev[0]) == k and ev[1] == "startle":
				cat.startle()
		var alive: bool = cat.step(DT, map, px, py)
		cat.sync(_alpha_at(k))
		made += 1
		var a: Entity.CharacterAnimator = cat.animator
		var got: Array = [px, py, alive, cat.gx, cat.gy, cat.z, cat.fade, cat.state, cat.age, cat._state_time, cat._think,
			cat._dir.x, cat._dir.y, cat.caught, a.anim, a.dir, a.time, AnimationTiming.animation_frame(a.definition, a.time),
			_tint_of(a.sprite), cat.pos_x, cat.pos_y, cat.modulate.a, SvRandom.draws]
		if not _row(got, want, CAT_KINDS, CAT_FIELDS, "cat %s at step %d" % [name, k]):
			break
	check_eq(made, rows.size(), "cat %s: steps made" % name)
	cat.free()

## Chased on LEVEL_1: idle until the point comes within CAT.ALERT_DISTANCE, then fleeing round the obstacles (running
## near, walking when far), every THINK_INTERVAL a new direction from fleeDirection's sixteen.
func test_a_cat_chased_on_level_1_as_the_ts() -> void:
	_cat("chased")

## Startled with the point far: the hop for 0.8 s, then fleeing at a walk; startled again while fleeing.
func test_a_cat_startled_twice_as_the_ts() -> void:
	_cat("startled")

## Cornered on the small map: the forest border on two sides, the point coming from the open side.
func test_a_cat_cornered_on_a_small_map_as_the_ts() -> void:
	_cat("cornered")

## Leaving: past CAT.LIFETIME it runs and fades for 1.2 s, then its step returns false; a startle while it leaves is
## refused.
func test_a_cat_leaving_as_the_ts() -> void:
	_cat("leaving")

func test_a_cat_is_built_as_the_ts() -> void:
	var cat: Critters.Cat = Critters.Cat.new(3.5, 4.25, 0xfff0c0)
	check_eq(cat.get_child_count(), 2, "the shadow and the body")
	check(cat.get_child(1) == cat.animator.sprite, "the body over the shadow")
	check_eq(_tint_of(cat.animator.sprite), 0xfff0c0, "the variant's tint")
	check_eq([cat.cull_box.x, cat.cull_box.y, cat.cull_box.w, cat.cull_box.h], [-12.0, -24.0, 24.0, 26.0], "cullBox")
	check_eq([cat.gx, cat.gy, cat.prev_x, cat.prev_y], [3.5, 4.25, 3.5, 4.25], "placed")
	check_eq([cat.state, cat.age, cat.caught, cat.animator.key], ["idle", 0.0, false, "cat"], "fresh")
	cat.free()

# --- balls -------------------------------------------------------------------------------------------------------------

func _ball(name: String) -> void:
	var c: Dictionary = _case(Fixtures.load("critters/ball"), name)
	check(not c.is_empty(), "the case " + name)
	if c.is_empty():
		return
	var start: Array = c["start"]
	var rows: Array = c["steps"]
	var events: Array = c["events"]
	SvRandom.seed(1)
	var ball: Critters.Ball = Critters.Ball.new(start[0], start[1])
	ball.age = c["age"]
	var made: int = 0
	for k: int in rows.size():
		ball.save_prev()
		for ev: Array in events:
			if int(ev[0]) == k and ev[1] == "take":
				ball.taken = true
		var alive: bool = ball.step(DT)
		ball.sync(_alpha_at(k))
		made += 1
		var got: Array = [alive, ball.gx, ball.gy, ball.age, ball._t, float(ball.sprite.position.y), ball.fade, ball.taken,
			ball.pos_x, ball.pos_y, ball.modulate.a]
		if not _row(got, rows[k], BALL_KINDS, BALL_FIELDS, "ball %s at step %d" % [name, k]):
			break
	check_eq(made, rows.size(), "ball %s: steps made" % name)
	check_eq(SvRandom.draws, 0, "ball %s: no Math.random draw (critters.ts's Ball draws none)" % name)
	ball.free()

## Bouncing in place (sprite y = -round(|sin(4 t)| * 6)), then taken: its step returns false.
func test_a_ball_bouncing_then_taken_as_the_ts() -> void:
	_ball("taken")

## Past BALL.LIFETIME it fades for 0.8 s, then its step returns false.
func test_a_ball_past_its_lifetime_as_the_ts() -> void:
	_ball("lifetime")

func test_a_ball_is_built_as_the_ts() -> void:
	var ball: Critters.Ball = Critters.Ball.new(2.0, 7.5)
	check_eq(ball.get_child_count(), 2, "the shadow and the ball")
	check(ball.get_child(1) == ball.sprite, "the ball over the shadow")
	check_eq([ball.cull_box.x, ball.cull_box.y, ball.cull_box.w, ball.cull_box.h], [-5.0, -14.0, 10.0, 16.0], "cullBox")
	check_eq([ball.age, ball.taken, ball._t], [0.0, false, 0.0], "fresh")
	ball.free()

# --- Bagnaskiz ---------------------------------------------------------------------------------------------------------

func _pug(name: String) -> void:
	var c: Dictionary = _case(Fixtures.load("critters/pug"), name)
	check(not c.is_empty(), "the case " + name)
	if c.is_empty():
		return
	var map: GameMap = _map(c["map"])
	map.changed.clear()
	var start: Array = c["start"]
	var rows: Array = c["steps"]
	var events: Array = c["events"]
	var picks: Array = c["picks"]
	var st: Dictionary = {"n": 0}
	var pick: Callable = func() -> SvProjection.Vec2:
		var n: int = st["n"]
		st["n"] = n + 1
		var p: Array = picks[n] if n < picks.size() else [NAN, NAN]
		return SvProjection.Vec2.new(p[0], p[1])
	SvRandom.seed(c["seed"])
	var pug: Critters.Bagnaskiz = Critters.Bagnaskiz.new(start[0], start[1])
	var made: int = 0
	for k: int in rows.size():
		var want: Array = rows[k]
		var px: float = want[0]
		var py: float = want[1]
		pug.save_prev()
		for ev: Array in events:
			if int(ev[0]) == k and ev[1] == "hit":
				pug.hit(px, py)
		var r: String = pug.step(DT, map, px, py, pick)
		pug.sync(_alpha_at(k))
		made += 1
		var a: Entity.CharacterAnimator = pug.animator
		var got: Array = [px, py, r, pug.gx, pug.gy, pug.state, pug.hits, pug.target.x, pug.target.y, pug._retarget,
			pug._trail, pug._state_time, pug._kx, pug._ky, pug._bump_cooldown, pug._last_dir.x, pug._last_dir.y, pug.fade,
			pug.active, a.anim, a.dir, a.time, AnimationTiming.animation_frame(a.definition, a.time), _tint_of(a.sprite),
			pug.pos_x, pug.pos_y, pug.modulate.a, _changed_dirt(map), map.health(), SvRandom.draws]
		if not _row(got, want, PUG_KINDS, PUG_FIELDS, "pug %s at step %d" % [name, k]):
			break
	check_eq(made, rows.size(), "pug %s: steps made" % name)
	if made == rows.size():
		check_eq(st["n"], picks.size(), "pug %s: picks taken" % name)
		check_eq(_fnv1a(map.dirt.to_byte_array()), int(c["dirtAll"]), "pug %s: the whole dirt field" % name)
	pug.free()

## LEVEL_1: roaming to the picked spots and chasing the point (every third pick), his trail of pollution, bumps with
## their cooldown, three barks (stunned and blinking, stunned again, fleeing), a fourth while he flees refused, the fade
## and gone.
func test_bagnaskiz_on_level_1_as_the_ts() -> void:
	_pug("level1")

## The small map: the forest border and the tree in his way, a bark while stunned that sends him off, a flee hemmed in.
func test_bagnaskiz_on_a_small_map_as_the_ts() -> void:
	_pug("small")

## Standing still on the small map: every pick his own spot (no velocity: the idle clip, his facing kept, no move
## while no knockback is left), a bark from afar knocks him off it, he walks back and idles again, the point comes up
## and he bumps it as he idles, a bark from close by.
func test_bagnaskiz_standing_still_as_the_ts() -> void:
	_pug("still")

func test_bagnaskiz_is_built_as_the_ts() -> void:
	var pug: Critters.Bagnaskiz = Critters.Bagnaskiz.new(10.5, 11.5)
	check_eq(pug.get_child_count(), 2, "the shadow and the body")
	check(pug.get_child(1) == pug.animator.sprite, "the body over the shadow")
	check_eq([pug.cull_box.x, pug.cull_box.y, pug.cull_box.w, pug.cull_box.h], [-15.0, -32.0, 30.0, 35.0], "cullBox")
	check_eq([pug.state, pug.hits, pug.active, pug.animator.key], ["roam", 0.0, true, "bagnaskiz"], "fresh")
	# A bark from where he stands: `Math.hypot(0, 0) || 1` keeps the knockback at 0.
	pug.hit(10.5, 11.5)
	check_eq([pug.state, pug.hits, pug._kx, pug._ky, pug.animator.anim], ["stunned", 1.0, 0.0, 0.0, "hurt"], "hit from his own place")
	pug.hit(9.5, 11.5)
	pug.hit(9.5, 11.5)
	check_eq([pug.state, pug.hits, pug.active], ["flee", 3.0, false], "three hits: he flees")
	pug.hit(9.5, 11.5)
	check_eq(pug.hits, 3.0, "a hit while he flees is refused")
	pug.free()
