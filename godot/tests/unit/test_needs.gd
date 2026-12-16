## Godot-only (no TS twin; tests/systems.test.ts's needs it()s are in test_systems.gd): the four meters of
## systems/player/needs.gd over seeded call sequences, compared exactly with the TS (fixture player/needs,
## scripts/godot/dump/player.dump.ts). The calls are drawn here from the same Rng as the dump's `needsCall` draws
## them, so the fixture holds only what each call returned and the meter's state after it (+ - * / and comparisons
## only: every double exact). Also `poop_offset` (0, -0, NaN take the TS's `|| 0.0001`) and `is_hungry`.
extends TestCase

const DTS: Array[float] = [1.0 / 60.0, 1.0 / 30.0, 0.1, 0.25, 0.5, 1.0, 3.0]
const ACTS: Array[String] = ["idle", "walk", "run"]

## needsCall of the dump: one call drawn from `rng` and made on `m`; [op, returned].
func _call(m: Object, rng: Rng) -> Array:
	var r: float = rng.next()
	if m is Needs.Hunger:
		var h: Needs.Hunger = m
		if r < 0.7:
			var dt: float = rng.pick(DTS)
			var act: String = rng.pick(ACTS)
			return ["update", h.update(dt, act)]
		if r < 0.85:
			h.feed(rng.range(0, 40))
			return ["feed", ""]
		return ["lose", h.lose(rng.range(0, 60))]
	if m is Needs.Digestion:
		var g: Needs.Digestion = m
		if r < 0.55:
			return ["update", g.update(rng.pick(DTS))]
		if r < 0.85:
			return ["add", g.add(rng.range(0, 45))]
		if r < 0.93:
			return ["done", g.done()]
		if rng.chance(0.5):
			g.meter = rng.range(0, 250)
		return ["resume", g.resume()]
	if m is Needs.Bladder:
		var b: Needs.Bladder = m
		if r < 0.6:
			b.update(rng.pick(DTS))
			return ["update", ""]
		if r < 0.8:
			return ["use", b.use()]
		return ["drink", b.drink()]
	var e: Needs.Energy = m
	if r < 0.85:
		var dt: float = rng.pick(DTS)
		var act: String = rng.pick(ACTS)
		return ["update", e.update(dt, act)]
	if r < 0.92:
		e.recovery = rng.pick([1.0, 0.5, 2.0])
		return ["recovery", ""]
	e.refill()
	return ["refill", ""]

func _state(m: Object) -> Array:
	if m is Needs.Hunger:
		var h: Needs.Hunger = m
		return [h.value, h.fraction, h.hungry]
	if m is Needs.Digestion:
		var g: Needs.Digestion = m
		return [g.meter, g.warning, g.warning_left, g.due]
	if m is Needs.Bladder:
		var b: Needs.Bladder = m
		return [b.charges, b.can_pee, b.regen_fraction, b.can_drink, b._regen, b._drink_cooldown]
	var e: Needs.Energy = m
	return [e.value, e.exhausted, e.can_run, e.fraction, e.recovery]

func _make(meter: String) -> Object:
	match meter:
		"hunger":
			return Needs.Hunger.new()
		"digestion":
			return Needs.Digestion.new()
		"bladder":
			return Needs.Bladder.new()
	return Needs.Energy.new()

## Same type and value; a double by its bits (any NaN equals any NaN).
static func _same(a: Variant, b: Variant) -> bool:
	if typeof(a) != typeof(b):
		return false
	if a is float:
		return (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b)
	return a == b

func _rows(kind: String) -> Array:
	var out: Array = []
	for row: Array in Fixtures.load("player/needs"):
		if row[0] == kind:
			out.append(row)
	return out

func test_the_four_meters_over_seeded_call_sequences_as_the_ts() -> void:
	var meters: Dictionary[String, Object] = {}
	var rngs: Dictionary[String, Rng] = {}
	var count: int = 0
	var failed: int = 0
	for row: Array in Fixtures.load("player/needs"):
		var meter: String = row[0]
		if meter == "poopOffset" or meter == "isHungry":
			continue
		var key: String = "%s/%d" % [meter, int(row[1])]
		if int(row[2]) == 0:
			meters[key] = _make(meter)
			rngs[key] = Rng.new(float(row[1]))
		var m: Object = meters[key]
		var got: Array = _call(m, rngs[key])
		got.append_array(_state(m))
		var want: Array = row.slice(3)
		count += 1
		var same: bool = got.size() == want.size()
		for k: int in mini(got.size(), want.size()):
			same = same and _same(got[k], want[k])
		if not same:
			failed += 1
			if failed <= 5:
				check(false, "%s step %d: got %s, want %s" % [key, int(row[2]), str(got), str(want)])
	check_eq(count, 4 * 2 * 260, "calls")
	check_eq(failed, 0, "calls that differ")

func test_poop_offset_lands_behind_him_on_each_axis() -> void:
	var rows: Array = _rows("poopOffset")
	check_eq(rows.size(), 144)
	for row: Array in rows:
		var p: SvProjection.Vec2 = Needs.poop_offset(row[1], row[2])
		check_bits(p.x, row[3], "x of %s, %s" % [str(row[1]), str(row[2])])
		check_bits(p.y, row[4], "y of %s, %s" % [str(row[1]), str(row[2])])

func test_is_hungry_at_and_under_the_low_warning() -> void:
	var rows: Array = _rows("isHungry")
	check_eq(rows.size(), 7)
	for row: Array in rows:
		check_eq(Needs.is_hungry(row[1]), row[2], str(row[1]))
