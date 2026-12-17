## Port of tests/combat.test.ts
extends TestCase
## CombatRules (godot/src/systems/combat/combat_rules.gd): every it() of tests/combat.test.ts ("the sword arc", "foes",
## "the shield", "parries", "difficulty (config/difficulty.ts)") as a test_* method, then the fixtures of
## scripts/godot/dump/combat.dump.ts:
## - `combat/foes`: sequences of newFoe, stepFoe, damageFoe, staggerFoe, fields set to thresholds and the rush's phase,
##   the foe's state (maxHp and windupTime too) and isOpen after each, compared exactly (only + - and max/min make
##   them); the first is scripted (HP left at 1e-6 exactly: routed);
## - `combat/arcs`: inArc over groups of targets round an origin (on the arc's edge too) and shieldBlocks; the cosine
##   of each half angle within 4 ulps (Math.cos is the platform's here), every answer exactly, except where Godot's
##   cosine differs from V8's and the point's ratio lies between the two (a boundary flip: listed, none expected);
## - `combat/hearts`: heartsFor over the three levels and crusader with other HEARTS (-0 among them), exactly.

const DT: float = 1.0 / 60.0

## toBeCloseTo(x) (2 digits): |got - x| < 0.005.
const CLOSE_2: float = 0.005

## The level `name` of Config.DIFFICULTY.LEVELS (the TS's `L.<name>`).
func _level(level_name: String) -> Dictionary:
	return Config.DIFFICULTY.LEVELS[level_name]

# --- the sword arc ---------------------------------------------------------------------------------------------------

func test_hits_in_front_within_range_and_misses_behind_or_too_far() -> void:
	var r: float = Config.COMBAT.SWORD.RANGE
	var a: float = Config.COMBAT.SWORD.HALF_ARC
	check_eq(CombatRules.in_arc(0, 0, 1, 0, 1, 0.2, r, a), true, "in front")
	check_eq(CombatRules.in_arc(0, 0, 1, 0, -1, 0, r, a), false, "behind")
	check_eq(CombatRules.in_arc(0, 0, 1, 0, r + 0.2, 0, r, a), false, "too far")
	# Nearly on top of him counts as in front.
	check_eq(CombatRules.in_arc(0, 0, 1, 0, -0.1, 0.1, r, a), true, "on top of him")

# --- foes ------------------------------------------------------------------------------------------------------------

func test_are_routed_not_killed_when_their_hp_runs_out() -> void:
	var f: CombatRules.Foe = CombatRules.new_foe(2)
	check_eq(CombatRules.damage_foe(f, 1, 0.5), "hit")
	check_bits(f.stun, 0.5)
	check_eq(CombatRules.damage_foe(f, 1, 0.5), "routed")
	check_eq(f.routed, true)
	check_eq(CombatRules.damage_foe(f, 1, 0.5), "none")

func test_two_barks_rout_what_one_sword_blow_only_wounds() -> void:
	var a: CombatRules.Foe = CombatRules.new_foe(1)
	check_eq(CombatRules.damage_foe(a, Config.COMBAT.BARK.DAMAGE, Config.COMBAT.BARK.STUN, false), "hit")
	check_eq(CombatRules.damage_foe(a, Config.COMBAT.BARK.DAMAGE, Config.COMBAT.BARK.STUN, false), "routed")

func test_a_bark_does_not_stop_a_swing_already_coming_a_sword_blow_does_and_costs_the_swing() -> void:
	var f: CombatRules.Foe = CombatRules.new_foe(3)
	f.windup = 0.2
	CombatRules.damage_foe(f, Config.COMBAT.BARK.DAMAGE, Config.COMBAT.BARK.STUN, false)
	check_bits(f.windup, 0.2)
	check_bits(f.stun, 0.0)
	CombatRules.damage_foe(f, Config.COMBAT.SWORD.DAMAGE, Config.COMBAT.SWORD.STUN)
	check_bits(f.windup, 0.0)
	check(absf(f.cooldown - (Config.COMBAT.FOE.COOLDOWN - Config.COMBAT.FOE.RECOVER)) < CLOSE_2, "cooldown %s" % f.cooldown)

func test_wind_up_when_close_and_off_cooldown_then_strike_then_wait() -> void:
	var f: CombatRules.Foe = CombatRules.new_foe()
	f.cooldown = 0
	check_eq(CombatRules.step_foe(f, 0.01, 3), "none")
	check_eq(CombatRules.step_foe(f, 0.01, Config.COMBAT.FOE.ATTACK_RANGE - 0.1), "windup")
	var ev: String = "none"
	var t: float = 0.0
	while t < Config.COMBAT.FOE.WINDUP + 0.05 and ev == "none":
		ev = CombatRules.step_foe(f, 0.01, 0.5)
		t += 0.01
	check_eq(ev, "strike")
	check(absf(f.cooldown - Config.COMBAT.FOE.COOLDOWN) < CLOSE_2, "cooldown %s" % f.cooldown)
	check_eq(CombatRules.step_foe(f, 0.01, 0.5), "none")

func test_a_foe_armed_with_a_longer_wind_up_squire_holds_his_arm_up_that_long() -> void:
	var f: CombatRules.Foe = CombatRules.new_foe(Config.COMBAT.FOE.HP, 0.8)
	f.cooldown = 0
	check_eq(CombatRules.step_foe(f, 0.01, 0.5), "windup")
	check_bits(f.windup, 0.8)
	var t: float = 0.0
	var ev: String = "none"
	while ev == "none" and t < 2:
		ev = CombatRules.step_foe(f, 0.01, 0.5)
		t += 0.01
	check_eq(ev, "strike")
	check(t > 0.75, "t %s > 0.75" % t)

func test_a_stagger_interrupts_the_swing() -> void:
	var f: CombatRules.Foe = CombatRules.new_foe()
	f.cooldown = 0
	CombatRules.step_foe(f, 0.01, 0.5)
	check(f.windup > 0, "winding up")
	CombatRules.stagger_foe(f, 0.4)
	check_bits(f.windup, 0.0)
	check_eq(CombatRules.step_foe(f, 0.1, 0.5), "none")

# --- the shield ------------------------------------------------------------------------------------------------------

func test_takes_blows_from_in_front_and_from_the_sides_not_from_behind() -> void:
	check_eq(CombatRules.shield_blocks(0, 0, 0, 1, 0, 1), true, "in front")
	check_eq(CombatRules.shield_blocks(0, 0, 0, 1, 0.9, 0.5), true, "from the side")
	check_eq(CombatRules.shield_blocks(0, 0, 0, 1, 0, -1), false, "from behind")

# --- parries ---------------------------------------------------------------------------------------------------------

func test_a_foe_is_open_while_staggered_mid_swing_or_just_after_a_swing_guarded_otherwise() -> void:
	var f: CombatRules.Foe = CombatRules.new_foe()
	check_eq(CombatRules.is_open(f), false, "fresh")
	CombatRules.stagger_foe(f, 0.2)
	check_eq(CombatRules.is_open(f), true, "staggered")
	f.stun = 0
	f.windup = 0.3
	check_eq(CombatRules.is_open(f), true, "mid-swing")
	f.windup = 0
	f.cooldown = Config.COMBAT.FOE.COOLDOWN
	check_eq(CombatRules.is_open(f), true, "just after a swing")
	f.cooldown = Config.COMBAT.FOE.COOLDOWN - Config.COMBAT.FOE.RECOVER - 0.1
	check_eq(CombatRules.is_open(f), false, "guarded")

func test_one_blow_uses_up_the_opening_its_stagger_is_shorter_than_the_sword_cooldown() -> void:
	var f: CombatRules.Foe = CombatRules.new_foe(3)
	CombatRules.stagger_foe(f, Config.COMBAT.SHIELD.BLOCK_STUN)
	CombatRules.damage_foe(f, Config.COMBAT.SWORD.DAMAGE, Config.COMBAT.SWORD.STUN)
	check_bits(f.stun, Config.COMBAT.SWORD.STUN)
	check(Config.COMBAT.SWORD.STUN < Config.COMBAT.SWORD.COOLDOWN, "STUN < COOLDOWN")

# --- difficulty (config/difficulty.ts) -------------------------------------------------------------------------------

func test_knight_is_the_game_as_tuned_every_factor_1_nothing_added_nothing_forgiven() -> void:
	var k: Dictionary = _level("knight")
	check_bits(k["HEARTS"], 0.0)
	check_eq(k["FORGIVE_KNOCKDOWN"], false)
	for key: String in ["FOE_WINDUP", "FOE_SPEED", "RHYTHM_WINDOW", "RHYTHM_TEMPO", "LADDERS_SPAWN", "BOAT_SPLASH", "ALERT_GAIN"]:
		check_bits(k[key], 1.0, key)
	check_bits(k["BRIDGE_WINDOW"], 1.0)
	for h: float in [3.0, 5.0, 6.0, 7.0]:
		check_bits(CombatRules.hearts_for(h, k), h)

func test_squire_is_kinder_and_crusader_harder_on_every_knob() -> void:
	var s: Dictionary = _level("squire")
	var k: Dictionary = _level("knight")
	var c: Dictionary = _level("crusader")
	check(s["HEARTS"] > k["HEARTS"], "squire HEARTS")
	check(c["HEARTS"] < k["HEARTS"], "crusader HEARTS")
	check(s["FOE_WINDUP"] > 1, "squire FOE_WINDUP")
	check(c["FOE_WINDUP"] < 1, "crusader FOE_WINDUP")
	check(s["FOE_SPEED"] < 1, "squire FOE_SPEED")
	check(c["FOE_SPEED"] > 1, "crusader FOE_SPEED")
	check(s["RHYTHM_WINDOW"] > 1, "squire RHYTHM_WINDOW")
	check(c["RHYTHM_WINDOW"] < 1, "crusader RHYTHM_WINDOW")
	# The beat games slower for the squire; the crusader keeps the tempo: his narrower window is his difficulty.
	check(s["RHYTHM_TEMPO"] < 1, "squire RHYTHM_TEMPO")
	check_bits(c["RHYTHM_TEMPO"], 1.0, "crusader RHYTHM_TEMPO")
	check(s["LADDERS_SPAWN"] > 1, "squire LADDERS_SPAWN")
	check(c["LADDERS_SPAWN"] < 1, "crusader LADDERS_SPAWN")
	# The flying bridge: wider openings and band for the squire, narrower for the crusader.
	check(s["BRIDGE_WINDOW"] > 1, "squire BRIDGE_WINDOW")
	check(c["BRIDGE_WINDOW"] < 1, "crusader BRIDGE_WINDOW")
	check(s["BOAT_SPLASH"] < 1, "squire BOAT_SPLASH")
	check(c["BOAT_SPLASH"] > 1, "crusader BOAT_SPLASH")
	check(s["ALERT_GAIN"] < 1, "squire ALERT_GAIN")
	check(c["ALERT_GAIN"] > 1, "crusader ALERT_GAIN")
	check_eq(s["FORGIVE_KNOCKDOWN"], true)
	check_eq(c["FORGIVE_KNOCKDOWN"], false)

func test_hearts_squire_adds_crusader_takes_away_but_never_below_min_hearts() -> void:
	var s: Dictionary = _level("squire")
	var c: Dictionary = _level("crusader")
	check_bits(CombatRules.hearts_for(Config.COMBAT.HEALTH, s), Config.COMBAT.HEALTH + float(s["HEARTS"]))
	check_bits(CombatRules.hearts_for(7, c), 7 + float(c["HEARTS"]))
	check_bits(CombatRules.hearts_for(Config.DIFFICULTY.MIN_HEARTS, c), Config.DIFFICULTY.MIN_HEARTS)
	check_bits(CombatRules.hearts_for(2, c), 2.0)
	var harder: Dictionary = c.duplicate()
	harder["HEARTS"] = -9.0
	check_bits(CombatRules.hearts_for(6, harder), Config.DIFFICULTY.MIN_HEARTS)

# --- Not in the TS test: the fixtures --------------------------------------------------------------------------------

## The foe's state as the dump writes it after each operation: [hp, stun, cooldown, windup, routed, isOpen, rush phase,
## maxHp, windupTime].
func _state(f: CombatRules.Foe) -> Array:
	return [f.hp, f.stun, f.cooldown, f.windup, 1.0 if f.routed else 0.0, 1.0 if CombatRules.is_open(f) else 0.0,
		f.rush.phase if f.rush != null else null, f.max_hp, f.windup_time]

## Exact equality of two decoded fixture values (doubles by their bits: -0 is not 0; any NaN equals any NaN).
static func _same(a: Variant, b: Variant) -> bool:
	if a is float and b is float:
		var x: float = a
		var y: float = b
		return (is_nan(x) and is_nan(y)) or JsNumber.raw(x) == JsNumber.raw(y)
	if a is Array and b is Array:
		var p: Array = a
		var q: Array = b
		if p.size() != q.size():
			return false
		for k: int in p.size():
			if not _same(p[k], q[k]):
				return false
		return true
	return typeof(a) == typeof(b) and a == b

## A fixture's integer-valued number (Godot's JSON reads numbers as floats) as a float, a "d:" text decoded.
static func _f(v: Variant) -> float:
	return Fixtures.num(v)

func test_fixture_foes_sequences_of_operations() -> void:
	var seqs: Array = Fixtures.load("combat/foes")
	check_eq(seqs.size(), 15, "sequences (the scripted one, then 14)")
	var rows_seen: int = 0
	var bad: int = 0
	var events: Dictionary = {}
	for s: int in seqs.size():
		var rows: Array = seqs[s]
		var f: CombatRules.Foe = null
		for k: int in rows.size():
			var row: Array = rows[k]
			var op: String = row[0]
			var result: Variant = null
			match op:
				"n":
					if row[1] == null:
						f = CombatRules.new_foe()
					elif row[2] == null:
						f = CombatRules.new_foe(_f(row[1]))
					else:
						f = CombatRules.new_foe(_f(row[1]), _f(row[2]))
				"s":
					result = CombatRules.step_foe(f, _f(row[1]), _f(row[2]))
				"d":
					if row[3] == null:
						result = CombatRules.damage_foe(f, _f(row[1]), _f(row[2]))
					else:
						result = CombatRules.damage_foe(f, _f(row[1]), _f(row[2]), _f(row[3]) == 1.0)
				"g":
					CombatRules.stagger_foe(f, _f(row[1]))
				"f":
					f.set(str(row[1]), _f(row[2]))
				"p":
					if row[1] == null:
						f.rush = null
					else:
						if f.rush == null:
							f.rush = CutOff.new_rush()
						f.rush.phase = str(row[1])
				"q":
					pass
				_:
					check(false, "unknown op %s" % op)
			rows_seen += 1
			if result != null:
				events[op + ":" + str(result)] = int(events.get(op + ":" + str(result), 0)) + 1
			var want: Array = row.slice(5)
			var got: Array = _state(f)
			if not _same(result, row[4]) or not _same(got, want):
				bad += 1
				if bad <= 10:
					check(false, "sequence %d op %d %s: got %s %s, expected %s %s" % [s, k, var_to_str(row.slice(0, 4)),
						result, var_to_str(got), row[4], var_to_str(want)])
	check_eq(bad, 0, "rows that differ")
	check_eq(rows_seen, 6 + 14 * 110, "rows")
	# The sequences reach every result of stepFoe and damageFoe.
	for e: String in ["s:none", "s:windup", "s:strike", "d:hit", "d:routed", "d:none"]:
		check(int(events.get(e, 0)) > 0, "the fixture reaches %s" % e)

## The ratio inArc compares with the cosine, as the TS computes it ((dx * fx + dy * fy) / (d * fl): exact here too).
static func _ratio(ox: float, oy: float, fx: float, fy: float, tx: float, ty: float) -> float:
	var dx: float = tx - ox
	var dy: float = ty - oy
	var d: float = JsMath.hypot(dx, dy)
	var h: float = JsMath.hypot(fx, fy)
	var fl: float = h if h != 0.0 and not is_nan(h) else 1.0
	return (dx * fx + dy * fy) / (d * fl)

## A boundary flip: Godot's cosine is not V8's and the ratio lies between them (inclusive), so `ratio >= cos` may answer
## either way (README, section 6).
static func _flip_ok(ratio: float, ts_cos: float, godot_cos: float) -> bool:
	return JsNumber.raw(ts_cos) != JsNumber.raw(godot_cos) and ratio >= minf(ts_cos, godot_cos) and ratio <= maxf(ts_cos, godot_cos)

func test_fixture_arcs_in_arc_and_shield_blocks() -> void:
	var fx_data: Dictionary = Fixtures.load("combat/arcs")
	var groups: Array = fx_data["groups"]
	check_eq(groups.size(), 48, "groups")
	var points: int = 0
	var inside: int = 0
	var bad: int = 0
	var flips: Array[String] = []
	for g: int in groups.size():
		var grp: Dictionary = groups[g]
		var ox: float = _f(grp["o"][0])
		var oy: float = _f(grp["o"][1])
		var fx: float = _f(grp["f"][0])
		var fy: float = _f(grp["f"][1])
		var reach: float = _f(grp["range"])
		var half: float = _f(grp["half"])
		var ts_cos: float = _f(grp["cos"])
		var godot_cos: float = JsMath.cos(half)
		check_near(godot_cos, ts_cos, "group %d: cos(%s)" % [g, half])
		for p: Array in grp["pts"]:
			var tx: float = _f(p[0])
			var ty: float = _f(p[1])
			var want: bool = _f(p[2]) == 1.0
			var got: bool = CombatRules.in_arc(ox, oy, fx, fy, tx, ty, reach, half)
			points += 1
			if want:
				inside += 1
			if got == want:
				continue
			if _flip_ok(_ratio(ox, oy, fx, fy, tx, ty), ts_cos, godot_cos):
				flips.append("group %d (%s, %s)" % [g, tx, ty])
				continue
			bad += 1
			if bad <= 10:
				check(false, "group %d: in_arc(%s, %s, %s, %s, %s, %s, %s, %s) gave %s, expected %s" % [g, ox, oy, fx, fy,
					tx, ty, reach, half, got, want])
	check_eq(bad, 0, "inArc answers that differ")
	check_eq(points, 48 * 36, "points")
	check(inside > 300 and points - inside > 300, "both answers well represented (%d of %d in)" % [inside, points])
	# The shield.
	var shield_cos: float = _f(fx_data["shieldCos"])
	var godot_shield_cos: float = JsMath.cos(Config.COMBAT.SHIELD.HALF_ARC)
	check_near(godot_shield_cos, shield_cos, "cos(SHIELD.HALF_ARC)")
	var rows: Array = fx_data["shield"]
	check_eq(rows.size(), 300, "shield rows")
	var blocked: int = 0
	for k: int in rows.size():
		var row: Array = rows[k]
		var v: Array[float] = []
		for x: Variant in row:
			v.append(_f(x))
		var want: bool = v[6] == 1.0
		var got: bool = CombatRules.shield_blocks(v[0], v[1], v[2], v[3], v[4], v[5])
		if want:
			blocked += 1
		if got == want:
			continue
		if _flip_ok(_ratio(v[0], v[1], v[2], v[3], v[4], v[5]), shield_cos, godot_shield_cos):
			flips.append("shield row %d" % k)
			continue
		bad += 1
		if bad <= 10:
			check(false, "shield row %d: shield_blocks%s gave %s, expected %s" % [k, var_to_str(v.slice(0, 6)), got, want])
	check_eq(bad, 0, "inArc and shieldBlocks answers that differ")
	check(blocked > 50 and blocked < 250, "blocked %d of 300" % blocked)
	# Boundary flips (README, section 6): none met so far; any here is listed with its point.
	check_eq(flips.size(), 0, "boundary flips: %s" % ", ".join(flips))

func test_fixture_hearts_over_the_difficulty_levels() -> void:
	var rows: Array = Fixtures.load("combat/hearts")
	check_eq(rows.size(), 10 * 13, "rows")
	for row: Array in rows:
		var level_name: String = row[0]
		var level: Dictionary
		if level_name == "custom":
			level = _level("crusader").duplicate()
			level["HEARTS"] = _f(row[1])
		else:
			level = _level(level_name)
			check_bits(float(level["HEARTS"]), _f(row[1]), level_name + " HEARTS")
		var health: float = _f(row[2])
		check_bits(CombatRules.hearts_for(health, level), _f(row[3]), "heartsFor(%s, %s HEARTS %s)" % [health, level_name,
			_f(row[1])])
