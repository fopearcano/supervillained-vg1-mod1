## Godot-only (no TS twin: the Green Zone's rules.ts and the story's forage.ts use these): the treats, the poop piles
## and the hidden kit pieces (entities/items.gd, with GameMap.poop_surface_at, poop_footprint and stamp_dirt) replayed
## against the TS from the fixtures critters/treat, poop, hidden dumped by scripts/godot/dump/critters.dump.ts with
## the real items.ts in the booted TS game: a treat's bob phase (one Math.random draw when none is given, SvRandom
## seeded as the dump seeds it) and its bob over 300 steps; piles dropped with drop_pile on LEVEL_1 on grass, tall
## grass, a bush and the path (and a pair side by side), their surface and footprint, then each step their age, growth
## tick, radius and the map's pollution (the tiles marked changed, hashed as the dump hashes them, and the health), then
## cleaned: the fade and the swell until their step returns false; a hidden item's fade in and out and its glint.
## Discrete fields exactly, continuous ones within 1e-6 (README, section 6).
extends TestCase

const DT: float = 1.0 / 60.0
const EPS: float = 1e-6

## What drop_pile needs of a stage: its map and add_entity.
class Stage extends RefCounted:
	var map: GameMap
	var entities: Array[Entity] = []

	func _init(p_map: GameMap) -> void:
		map = p_map

	func add_entity(e: Entity) -> void:
		entities.append(e)

func _init() -> void:
	# The textures the items show (the logic does not read them; without them the registry warns).
	if not Textures.textures.has("treat_0") or not Textures.textures.has("poop_0"):
		Build.build_global_textures("current")

static func _alpha_at(k: int) -> float:
	return float(k % 5) / 4.0

static func _tint_of(s: Sprite2D) -> int:
	return (s.self_modulate.to_rgba32() >> 8) & 0xffffff

## _lib.ts fnv1a over bytes.
static func _fnv1a(bytes: PackedByteArray) -> int:
	var h: int = 0x811c9dc5
	for b: int in bytes:
		h = ((h ^ b) * 0x01000193) & 0xFFFFFFFF
	return h

## The dump's `changedDirt` (test_critters.gd's): the tiles marked changed, hashed; then forgotten.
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

## Compares one row: kinds "c" (within EPS), "e" (a number by its bits, anything else by type and value). On the first
## field that differs, reports it and returns false.
func _row(got: Array, want: Array, kinds: String, fields: Array[String], what: String) -> bool:
	check_eq(got.size(), want.size(), "%s: fields" % what)
	for f: int in mini(got.size(), want.size()):
		var g: Variant = got[f]
		var w: Variant = want[f]
		if _is_num(g) and _is_num(w):
			var a: float = float(g)
			var b: float = float(w)
			if is_nan(a) and is_nan(b):
				continue
			if kinds[f] == "c" and not (absf(a - b) <= EPS):
				check_abs(a, b, EPS, "%s: %s" % [what, fields[f]])
				return false
			if kinds[f] == "e" and JsNumber.raw(a) != JsNumber.raw(b):
				check_bits(a, b, "%s: %s" % [what, fields[f]])
				return false
		elif typeof(g) != typeof(w) or g != w:
			check_eq(g, w, "%s: %s" % [what, fields[f]])
			return false
	return true

# --- treats ------------------------------------------------------------------------------------------------------------

## The dump's treats: (x, y, phase or null for the default), made in this order with Math.random seeded 701.
const TREATS: Array = [[88.5, 88.5, null], [3.25, 7.75, null], [10.5, 2.5, 0.0], [61.2, 40.7, 4.75], [0.5, 0.5, null]]

## A treat's phase: Math.random() * 6 when none is given (one draw at construction), else the one given (none); then
## its bob, sprite y = -4 - round((sin(3.2 t) + 1) * TREAT.BOB / 2), t starting at the phase.
func test_treats_bob_as_the_ts() -> void:
	var cases: Array = Fixtures.load("critters/treat")
	check_eq(cases.size(), TREATS.size(), "treats")
	SvRandom.seed(701)
	var made: Array[Items.Treat] = []
	var drawn: Array[int] = []
	for spec: Array in TREATS:
		var t: Items.Treat = Items.Treat.new(spec[0], spec[1]) if typeof(spec[2]) == TYPE_NIL else Items.Treat.new(spec[0], spec[1], spec[2])
		made.append(t)
		drawn.append(SvRandom.draws)
	for n: int in mini(made.size(), cases.size()):
		var t: Items.Treat = made[n]
		var c: Dictionary = cases[n]
		check_bits(t.gx, (c["start"] as Array)[0], "treat %d: gx" % n)
		check_bits(t.gy, (c["start"] as Array)[1], "treat %d: gy" % n)
		check_bits(t.phase, c["phase"], "treat %d: phase" % n)
		check_eq(drawn[n], int(c["draws"]), "treat %d: draws after it" % n)
		var rows: Array = c["steps"]
		for k: int in rows.size():
			t.save_prev()
			t.update(DT)
			t.sync(_alpha_at(k))
			if not _row([t._t, float(t.sprite.position.y), t.pos_x, t.pos_y], rows[k], "ceee", ["t", "sprite y",
					"position x", "position y"], "treat %d at step %d" % [n, k]):
				break
	for t: Items.Treat in made:
		t.free()

func test_a_treat_is_built_as_the_ts() -> void:
	var t: Items.Treat = Items.Treat.new(5.5, 6.5, 1.25)
	check_eq(t.get_child_count(), 2, "the shadow and the bone")
	check(t.get_child(1) == t.sprite, "the bone over the shadow")
	check_eq([t.cull_box.x, t.cull_box.y, t.cull_box.w, t.cull_box.h], [-7.0, -14.0, 14.0, 16.0], "cullBox")
	check_eq([t.phase, t._t, t.z, t.depth_bias], [1.25, 1.25, 0.0, 0.0], "fresh")
	t.free()

# --- poop piles --------------------------------------------------------------------------------------------------------

const DROP_FIELDS: Array[String] = ["x", "y", "surface", "baseRadius", "strength", "radius", "sprite alpha", "dirt",
	"health", "depthBias"]
const PILE_FIELDS: Array[String] = ["returned", "age", "tick", "radius", "sprite alpha", "sprite scale", "position x",
	"position y"]

func _poop(name: String) -> void:
	var cases: Array = Fixtures.load("critters/poop")
	var c: Dictionary = {}
	for x: Dictionary in cases:
		if x["name"] == name:
			c = x
	check(not c.is_empty(), "the case " + name)
	if c.is_empty():
		return
	var map: GameMap = GameMap.new(Level.load_level(Levels.LEVEL_1))
	map.changed.clear()
	SvRandom.seed(1)
	var stage: Stage = Stage.new(map)
	var piles: Array[Items.PoopPile] = []
	for want: Array in c["drops"]:
		var pile: Items.PoopPile = Items.drop_pile(stage, want[0], want[1])
		piles.append(pile)
		var got: Array = [want[0], want[1], pile.surface, pile.base_radius, pile.strength, pile.radius,
			pile.sprite.modulate.a, _changed_dirt(map), map.health(), pile.depth_bias]
		_row(got, want, "eeeeeeceee", DROP_FIELDS, "%s: the drop at (%s, %s)" % [name, want[0], want[1]])
	check_eq(stage.entities.size(), piles.size(), name + ": each pile added to the stage once")
	for n: int in piles.size():
		check(stage.entities[n] == piles[n], name + ": the stage holds the pile")
	var clean_at: int = int(c["cleanAt"])
	var rows: Array = c["steps"]
	var live: Array[Items.PoopPile] = piles.duplicate()
	var made: int = 0
	var ok: bool = true
	for k: int in rows.size():
		if live.is_empty():
			break
		if k == clean_at:
			for p: Items.PoopPile in live:
				p.cleaned = true
		var want: Array = rows[k]
		var per: Array = want[0]
		check_eq(live.size(), per.size(), "%s at step %d: piles alive" % [name, k])
		var next: Array[Items.PoopPile] = []
		for n: int in live.size():
			var p: Items.PoopPile = live[n]
			p.save_prev()
			var alive: bool = p.step(DT, map)
			p.sync(_alpha_at(k))
			var got: Array = [alive, p.age, p._tick, p.radius, p.sprite.modulate.a, p.sprite.scale.x, p.pos_x, p.pos_y]
			if n < per.size() and not _row(got, per[n], "ecccccee", PILE_FIELDS, "%s at step %d, pile %d" % [name, k, n]):
				ok = false
			if alive:
				next.append(p)
		if ok:
			ok = _row([_changed_dirt(map), map.health()], [want[1], want[2]], "ee", ["dirt", "health"],
				"%s at step %d" % [name, k])
		made += 1
		live = next
		if not ok:
			break
	check_eq(made, rows.size(), name + ": steps made")
	check(live.is_empty(), name + ": every pile gone after its fade")
	if ok:
		check_eq(_fnv1a(map.dirt.to_byte_array()), int(c["dirtAll"]), name + ": the whole dirt field")
	check_eq(SvRandom.draws, 0, name + ": no Math.random draw (items.ts's PoopPile and dropPile draw none)")
	for p: Items.PoopPile in piles:
		p.free()

## On plain grass: medium (POOP.MEDIUM); it grows every GROW_TICK to GROW_FACTOR over GROW_TIME, stamping its stain
## each time; cleaned at 36 s: the fade and the swell for 0.4 s.
func test_a_pile_on_grass_as_the_ts() -> void:
	_poop("grass")

## In tall grass: low (POOP.LOW), its sprite at 0.75 alpha (hidden).
func test_a_pile_in_tall_grass_as_the_ts() -> void:
	_poop("tallGrass")

## In a bush: low.
func test_a_pile_in_a_bush_as_the_ts() -> void:
	_poop("bush")

## On the path: heavy (POOP.HEAVY).
func test_a_pile_on_the_path_as_the_ts() -> void:
	_poop("path")

## Two piles side by side: their stains meet (the stamp keeps the larger dirt), stepped in order.
func test_two_piles_side_by_side_as_the_ts() -> void:
	_poop("pair")

func test_a_pile_is_built_as_the_ts() -> void:
	var p: Items.PoopPile = Items.PoopPile.new(4.5, 5.5, "heavy", Config.POOP.HEAVY)
	check_eq(p.get_child_count(), 1, "the pile alone")
	check_eq([p.cull_box.x, p.cull_box.y, p.cull_box.w, p.cull_box.h], [-5.0, -9.0, 10.0, 10.0], "cullBox")
	check_eq([p.surface, p.base_radius, p.strength, p.radius, p.depth_bias, p.sprite.modulate.a],
		["heavy", 2.6, 1.0, 2.6, -0.3, 1.0], "fresh")
	p.free()
	p = Items.PoopPile.new(4.5, 5.5, "low", Config.POOP.LOW)
	check_eq(p.sprite.modulate.a, 0.75, "hidden in a bush or tall grass")
	p.free()

# --- hidden items ------------------------------------------------------------------------------------------------------

## Unseen at first (its sprites hidden); fading in over STORY.KIT.FADE while revealed, out while not, the shadow at 0.8
## of it; the glint (tint 0xffffe0) for 0.12 s of every STORY.KIT.GLINT.
func test_a_hidden_item_fades_and_glints_as_the_ts() -> void:
	var data: Dictionary = Fixtures.load("critters/hidden")
	var rows: Array = data["steps"]
	SvRandom.seed(1)
	var item: Items.HiddenItem = Items.HiddenItem.new("kitPennon", 44.5, 12.5)
	var first: Array = rows[0]
	_row([item.sprite.visible, item._shadow.visible, item.depth_bias], first, "eee", ["sprite visible", "shadow visible",
		"depthBias"], "hidden: built")
	check_eq([item.cull_box.x, item.cull_box.y, item.cull_box.w, item.cull_box.h], [-12.0, -14.0, 24.0, 16.0], "cullBox")
	check(item.get_child(0) == item._shadow and item.get_child(1) == item.sprite, "the shadow, then the thing")
	var k: int = 1
	var ok: bool = true
	for span: Array in data["reveal"]:
		item.reveal = span[1]
		for _n: int in int(span[0]):
			item.update(DT)
			var got: Array = [item._t, item._shown, item.sprite.visible, item._shadow.visible, item.sprite.modulate.a,
				item._shadow.modulate.a, _tint_of(item.sprite)]
			ok = k < rows.size() and _row(got, rows[k], "cceecce", ["t", "shown", "sprite visible", "shadow visible",
				"sprite alpha", "shadow alpha", "tint"], "hidden at step %d" % k)
			k += 1
			if not ok:
				break
		if not ok:
			break
	check_eq(k, rows.size(), "hidden: steps made")
	check_eq(SvRandom.draws, 0, "hidden: no Math.random draw (items.ts's HiddenItem draws none)")
	item.free()
