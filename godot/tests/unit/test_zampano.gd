## Godot-only (no TS twin): Zampanò's movement (entities/zampano.gd, with stride.gd, needs.gd's Energy, the steed and
## GameMap.slide_circle) replayed against the TS as a scripted replay (docs/godot-port/README.md, section 6): the
## phase's 30-second walk on LEVEL_1 (fixtures player/walk.json + walk.bin + walk_discrete.json) and a short mounted
## ride (player/ride), dumped by scripts/godot/dump/player.dump.ts with the real Zampano in the booted TS game; also
## what the walk leaves out (player/rest + rest.bin + rest_discrete: a long rest through every idle phase, the states
## drink, poop and exit, a clip the skin lacks, a fetch from the joystick, the 'cat' skin with no seated idle). The
## segments (intents, events) come from the fixture; the joystick's wobble is drawn here from the same Rng as the dump
## draws it. Discrete fields (held back, facing, state, the animator's clip, facing and frame, exhausted, tremble,
## running, the energy event, the blink; on the ride the steed's frame and side, the saddle, the body's place) are
## compared exactly, step by step; continuous ones (position, velocity, motion, energy, squash, the animator's clock and
## speed) within 1e-6 (check_abs). Facings that flip on the joystick's hysteresis edge right after values within
## tolerance: none (FACING_EDGE_FLIPS lists them, with their step and reason, if one ever appears).
extends TestCase

const DT: float = 1.0 / 60.0
const EPS: float = 1e-6
## Steps whose facing may differ from the TS's because the input sat on the hysteresis edge within tolerance
## (README, section 6): none found.
const FACING_EDGE_FLIPS: Array[int] = []

var _map: GameMap = null

func _init() -> void:
	# The textures the walk shows (the logic does not read them; without them the registry warns).
	if not Textures.textures.has("zampano_idle_S_0") or not Textures.textures.has("steed_0"):
		Build.build_global_textures("current")

func _green_zone() -> GameMap:
	if _map == null:
		_map = GameMap.new(Level.load_level(Levels.LEVEL_1))
	return _map

func _apply(z: Zampano, ev: Array) -> void:
	match str(ev[0]):
		"teleport":
			z.set_grid_position(ev[1], ev[2])
		"knockback":
			z.knockback(ev[1], ev[2], ev[3])
		"bounce":
			z.bounce(ev[1], ev[2])
		"bump":
			z.bump(ev[1])
		"action":
			z.start_action(ev[1], ev[2], ev[3])
		"invulnerable":
			z.invulnerable = ev[1]
		"push":
			z.push_x = ev[1]
			z.push_y = ev[2]
		"skin":
			z.set_skin(ev[1])
		"mount":
			z.mount(ev[1])
		"dismount":
			z.dismount()
		_:
			check(false, "unknown event %s" % str(ev))

## The dump's `play`: each segment's events, then its steps (speedMul, noRun, guarding, savePrev, setIntent,
## updateMovement), `record` called after each step.
func _play(z: Zampano, segments: Array, rng: Rng, record: Callable) -> void:
	var map: GameMap = _green_zone()
	for sg: Dictionary in segments:
		for ev: Array in sg["at"]:
			_apply(z, ev)
		var jitter: float = sg["jitter"]
		for k: int in int(sg["n"]):
			var mx: float = sg["mx"]
			var my: float = sg["my"]
			if jitter > 0:
				mx += (rng.next() * 2 - 1) * jitter
				my += (rng.next() * 2 - 1) * jitter
			z.speed_mul = sg["speedMul"]
			z.no_run = sg["noRun"]
			z.guarding = sg["guarding"]
			z.save_prev()
			z.set_intent(mx, my, sg["run"], sg["analog"])
			z.update_movement(DT, map)
			record.call()

## Same type and value; a double by its bits (any NaN equals any NaN).
static func _same(a: Variant, b: Variant) -> bool:
	if typeof(a) != typeof(b):
		return false
	if a is float:
		return (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b)
	return a == b

static func _b(x: bool) -> String:
	return "1" if x else "0"

static func _frame(z: Zampano) -> int:
	return AnimationTiming.animation_frame(z.animator.definition, z.animator.time)

## The walk_discrete line of the dump for the step just made.
static func _discrete(z: Zampano) -> String:
	return "|".join([_b(z.held_back), z.facing, z.state, z.animator.anim, z.animator.dir, str(_frame(z)),
		_b(z.energy.exhausted), str(int(z.tremble_x)), _b(z.running), z.energy_event,
		_b(z.animator.sprite.modulate.a != 1.0)])

## Replays the fixture `<name>` (.json layout + .bin doubles) and `<name>_discrete` step by step.
func _replay(name: String) -> void:
	var layout: Dictionary = Fixtures.load("player/" + name)
	var values: PackedFloat64Array = Fixtures.doubles("player/%s.bin" % name)
	var lines: Array = Fixtures.load("player/%s_discrete" % name)
	var fields: Array = layout["fields"]
	var nf: int = fields.size()
	var steps: int = int(layout["steps"])
	check_eq(lines.size(), steps, "discrete lines")
	check_eq(values.size(), steps * nf, "doubles")
	var start: Array = layout["start"]
	var z: Zampano = Zampano.new(start[0], start[1])
	var rng: Rng = Rng.new(float(layout["seed"]))
	var st: Dictionary = {"step": 0, "first": -1, "worst": 0.0, "worst_at": ""}
	var record: Callable = func() -> void:
		var s: int = st["step"]
		st["step"] = s + 1
		if st["first"] >= 0 or s >= steps:
			return
		var got: Array[float] = [z.gx, z.gy, z.vx, z.vy, z.motion_x, z.motion_y, z.energy.value, z.squash_x,
			z.squash_y, z.animator.time, z.animator.speed]
		for f: int in nf:
			var want: float = values[s * nf + f]
			var diff: float = absf(got[f] - want)
			if diff > st["worst"]:
				st["worst"] = diff
				st["worst_at"] = "%s at step %d" % [fields[f], s]
			if not (diff <= EPS):
				st["first"] = s
				check_abs(got[f], want, EPS, "%s: %s at step %d" % [name, fields[f], s])
				return
		var line: String = _discrete(z)
		if line != str(lines[s]):
			if name == "walk" and s in FACING_EDGE_FLIPS:
				return
			st["first"] = s
			check_eq(line, str(lines[s]), "%s: discrete fields at step %d (held|facing|state|anim|dir|frame|exhausted|tremble|running|energyEvent|blink)" % [name, s])
	_play(z, layout["segments"], rng, record)
	check_eq(st["step"], steps, "steps played")
	print("     %s: %d steps; largest continuous difference %s (%s)" % [name, steps, String.num_scientific(st["worst"]), st["worst_at"]])
	z.free()

func test_the_30_second_walk_on_level_1_as_the_ts() -> void:
	_replay("walk")

## What the walk leaves out: every idle phase (idle, sit, sniff, sit, sniff), drink, poop, exit (no clip of its own),
## an eat asked with a clip the plain skin lacks, a fetch from the joystick (its facing by the plain rule), the 'cat'
## skin (no seated idle, no sniff: idle throughout) and its run.
func test_a_long_rest_the_other_states_and_a_skin_with_no_seat_as_the_ts() -> void:
	_replay("rest")

func test_a_mounted_ride_and_the_dismount_as_the_ts() -> void:
	var data: Dictionary = Fixtures.load("player/ride")
	var rows: Array = data["steps"]
	var z: Zampano = Zampano.new(86.5, 92.5)
	var rng: Rng = Rng.new(4404)
	var st: Dictionary = {"step": 0, "first": -1}
	var record: Callable = func() -> void:
		var s: int = st["step"]
		st["step"] = s + 1
		if st["first"] >= 0 or s >= rows.size():
			return
		var want: Array = rows[s]
		var steed: Steed = z._steed
		var cont: Array[float] = [z.gx, z.gy, z.vx, z.vy]
		for f: int in 4:
			if not (absf(cont[f] - float(want[f])) <= EPS):
				st["first"] = s
				check_abs(cont[f], want[f], EPS, "ride field %d at step %d" % [f, s])
				return
		var saddle: SvProjection.Vec2 = steed.saddle if steed != null else SvProjection.Vec2.new(0.0, 0.0)
		var got: Array = [
			float(steed._frame if steed != null else -1), steed.facing_right if steed != null else false, saddle.x, saddle.y,
			z.animator.anim, z.animator.dir, float(z.animator.sprite.position.x), float(z.animator.sprite.position.y),
			z.cull_box.w, z.shadow.visible, z.mounted,
		]
		var expect: Array = want.slice(4, 15)
		var same: bool = got.size() == expect.size()
		for k: int in mini(got.size(), expect.size()):
			same = same and _same(got[k], expect[k])
		if not same:
			st["first"] = s
			check_eq(str(got), str(expect), "ride at step %d (frame, right, saddle x, y, anim, dir, body x, y, cull w, shadow, mounted)" % s)
			return
		if not (absf(z.energy.value - float(want[15])) <= EPS):
			st["first"] = s
			check_abs(z.energy.value, want[15], EPS, "energy at step %d" % s)
	_play(z, data["segments"], rng, record)
	check_eq(st["step"], rows.size(), "steps played")
	z.free()
