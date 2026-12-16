## Godot-only (no TS twin): the actors (entities/actor.gd, with steed.gd, entity.gd's animator, GameMap.move_circle and
## ThreatLogic.flee_direction) replayed against the TS as scripted replays (docs/godot-port/README.md, section 6): the
## cases of scripts/godot/dump/actor.dump.ts (fixtures actor/traces.json + traces.bin + traces_discrete.json), dumped
## with the real Actor in the booted TS game: every behaviour kind (idle, patrol, chase, flee, follow with and without
## a trail, wander, flail, goto, fly), the special figures, knockback and the red flash, a foe's stagger and swing, a
## mounted man and a mounted dog, emotes, play_action, end_action, a sped-up action, sitting after 3 s still. Each case
## seeds SvRandom as the dump seeds Math.random, makes the actor, then steps it as the story does (the case's events,
## save_prev, the player along his path, step, sync). Discrete fields (the clip, its facing and frame, arrived, the patrol
## index, the trail's length, the action lock and clip, the horse's frame and side, the sprite's place, the mask, the
## tint, the mirror, the special figure's frame, the node's place, the draws, the foot shadow, the cull box) are
## compared exactly, step by step; continuous ones (position, lift, facing, the clocks and timers, the knockback, the
## flee direction, the wander target, the trail's waypoint) within 1e-6 (check_abs). Also, Godot-only, the rider's mask
## as a region of the frame: a mounted man shows the rows above the saddle line (the mask's place less the sprite's,
## plus the anchor), a dog or a man on foot the whole frame.
extends TestCase

const DT: float = 1.0 / 60.0
const EPS: float = 1e-6

var _maps: Dictionary[String, GameMap] = {}

func _init() -> void:
	# The textures the actors show (the special figures' frames are compared by texture; the rest is logic).
	if not Textures.textures.has("knight_idle_S_0") or not Textures.textures.has("falcon_0") or not Textures.textures.has("steed_0"):
		Build.build_global_textures("current")

## A story stage parsed as story/engine/stage.ts parses it.
func _stage(key: String) -> GameMap:
	if not _maps.has(key):
		var def: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[key]
		_maps[key] = GameMap.new(Level.parse_ascii_map(def.rows, def.base, false))
	return _maps[key]

## A fixture value as a Behavior: {x, y} as an SvProjection.Vec2 (in arrays too), the target "player" as the player.
static func _decode(v: Variant, player: Entity) -> Variant:
	if v is Dictionary:
		var src: Dictionary = v
		if src.size() == 2 and src.has("x") and src.has("y"):
			return SvProjection.Vec2.new(float(src["x"]), float(src["y"]))
		var out: Dictionary = {}
		for k: Variant in src:
			out[k] = player if (k == "target" and src[k] is String and src[k] == "player") else _decode(src[k], player)
		return out
	if v is Array:
		var list: Array = []
		for x: Variant in v:
			list.append(_decode(x, player))
		return list
	return v

func _apply(a: Actor, ev: Array, player: Entity) -> void:
	match str(ev[1]):
		"behavior":
			a.set_behavior(_decode(ev[2], player))
		"behaviorSpeed":
			a.behavior["speed"] = float(ev[2])
		"knock":
			a.knock(ev[2], ev[3])
		"flash":
			if ev[2] == null:
				a.flash()
			else:
				a.flash(ev[2])
		"emote":
			if ev[3] == null:
				a.emote(ev[2])
			else:
				a.emote(ev[2], ev[3])
		"playAction":
			a.play_action(ev[2], ev[3])
		"endAction":
			a.end_action()
		"mount":
			a.mount(ev[2])
		"dismount":
			a.dismount()
		"face":
			a.face(ev[2])
		"faceToward":
			a.face_toward(ev[2], ev[3])
		"speedScale":
			a.speed_scale = ev[2]
		"animSpeed":
			a.animator.speed = ev[2]
		"actionRate":
			a.animator.speed = AnimationTiming.animation_duration(Manifest.CHARACTERS[a.animator.key].anims[str(ev[2])]) / float(ev[3])
		"foe":
			var f: CombatRules.Foe = CombatRules.Foe.new()
			f.hp = ev[2]
			f.max_hp = 3.0
			f.stun = ev[3]
			f.cooldown = 0.0
			f.windup = ev[4]
			f.windup_time = 0.5
			f.routed = ev[5]
			a.foe = f
		"noFoe":
			a.foe = null
		"teleport":
			a.set_grid_position(ev[2], ev[3])
		_:
			check(false, "unknown event %s" % str(ev))

static func _b(x: bool) -> String:
	return "1" if x else "0"

static func _n(x: float) -> String:
	return JsNumber.to_str(x)

## The f of a special figure's texture `<figure>_<f>` (-1 for an animated character).
static func _special_frame(a: Actor) -> int:
	if a._special == "":
		return -1
	for f: int in Manifest.SPRITES[a._special].variants:
		if Textures.textures.get_tex(Manifest.sprite_name(a._special, f)).texture == a.sprite.texture:
			return f
	return -2

## The traces_discrete line of the dump for the step just made.
static func _discrete(a: Actor) -> String:
	var an: Entity.CharacterAnimator = a.animator
	var steed: Steed = a._steed
	var box: Depth.Rect = a.cull_box
	return "|".join([
		an.anim if an != null else "", an.dir if an != null else "",
		str(AnimationTiming.animation_frame(an.definition, an.time) if an != null else -1), _b(a.arrived),
		str(a._patrol_index), str(a._trail.size()), _b(a._action_locks_movement), a._emote_anim, _b(a.mounted),
		str(steed._frame if steed != null else -1), _b(steed.facing_right if steed != null else false), _n(a._sprite_x),
		_n(a._sprite_y), _n(a._rider_mask.y) if a._rider_mask != null else "", str(a.sprite.self_modulate.to_rgba32() >> 8),
		_n(a.sprite.scale.x), str(_special_frame(a)), _n(a.pos_x), _n(a.pos_y), str(SvRandom.draws),
		_b(a._foot_shadow.visible), "%s,%s,%s,%s" % [_n(box.x), _n(box.y), _n(box.w), _n(box.h)],
	])

static func _continuous(a: Actor) -> Array[float]:
	var wt: SvProjection.Vec2 = a._wander_target
	var tv: SvProjection.Vec2 = a._trail_via
	return [a.gx, a.gy, a.z, a.facing.x, a.facing.y, a._time, a._knock_x, a._knock_y, a._hit_flash, a._pause_left,
		a._wander_held, a._think, a._flee_dir.x, a._flee_dir.y, a._trail_look, a._emote_left, a._idle_seconds,
		a.animator.time if a.animator != null else 0.0, a.animator.speed if a.animator != null else 0.0,
		wt.x if wt != null else NAN, wt.y if wt != null else NAN, tv.x if tv != null else NAN, tv.y if tv != null else NAN]

## Godot-only: the rider's mask as the frame's region (see the top); "" when right.
func _region_problem(a: Actor) -> String:
	var tex: Texture2D = a.sprite.texture
	if a._rider_mask == null:
		return "" if not a.sprite.region_enabled else "a region with no mask"
	if not a.sprite.region_enabled:
		return "no region under a mask"
	var def: Manifest.CharacterDef = Manifest.CHARACTERS[a.animator.key]
	var want: Rect2 = Rect2(0, 0, tex.get_width(), a._rider_mask.y - a._sprite_y + def.anchor_y)
	if a.sprite.region_rect != want:
		return "region %s, not %s" % [str(a.sprite.region_rect), str(want)]
	# The mask's other edges lie outside the frame (actor.gd, the top): its left and top before the frame's, its right
	# past it.
	if a._rider_mask.x + Actor.RiderMask.RECT_X > a._sprite_x - def.anchor_x or a._rider_mask.y + Actor.RiderMask.RECT_Y > a._sprite_y - def.anchor_y \
			or a._rider_mask.x + Actor.RiderMask.RECT_X + Actor.RiderMask.RECT_W < a._sprite_x - def.anchor_x + def.frame_w:
		return "the mask cuts more than the frame's bottom"
	return ""

## Replays one case of the fixture; the first difference fails it.
func _replay(c: Dictionary, values: PackedFloat64Array, lines: Array, start: int, nf: int) -> void:
	var name: String = c["name"]
	var steps: int = int(c["steps"])
	var map: GameMap = _stage(c["map"])
	SvRandom.seed(c["seed"])
	var pl: Dictionary = c["player"]
	var player: Entity = Entity.new()
	player.set_grid_position(pl["at"][0], pl["at"][1])
	var at: Array = c["at"]
	var a: Actor = Actor.new(name, c["who"], at[0], at[1])
	a.set_behavior(_decode(c["behavior"], player))
	var path: Array = pl["path"]
	var speed: float = pl["speed"]
	var leg: int = 0
	var worst: float = 0.0
	var worst_at: String = ""
	var mounted_steps: int = 0
	for k: int in steps:
		for ev: Array in c["events"]:
			if int(ev[0]) == k:
				_apply(a, ev, player)
		a.save_prev()
		player.save_prev()
		if leg < path.size():
			var to: Array = path[leg]
			var dx: float = float(to[0]) - player.gx
			var dy: float = float(to[1]) - player.gy
			var dd: float = JsMath.hypot(dx, dy)
			var s: float = speed * DT
			if dd <= s:
				player.gx = to[0]
				player.gy = to[1]
				leg += 1
			else:
				player.gx += (dx / dd) * s
				player.gy += (dy / dd) * s
		a.step(DT, map, player)
		a.sync(1)
		var got: Array[float] = _continuous(a)
		var row: int = start + k
		for f: int in nf:
			var want: float = values[row * nf + f]
			if is_nan(want) and is_nan(got[f]):
				continue
			var diff: float = absf(got[f] - want)
			if diff > worst:
				worst = diff
				worst_at = "%s at step %d" % [c["fields"][f] if c.has("fields") else str(f), k]
			if not (diff <= EPS):
				check_abs(got[f], want, EPS, "%s: field %d at step %d" % [name, f, k])
				a.free()
				player.free()
				return
		var line: String = _discrete(a)
		if line != str(lines[row]):
			check_eq(line, str(lines[row]), "%s: discrete fields at step %d (anim|dir|frame|arrived|patrol|trail|locks|emote|mounted|steed frame|right|sprite x|y|mask y|tint|scale x|special|x|y|draws|shadow|box)" % [name, k])
			a.free()
			player.free()
			return
		var problem: String = _region_problem(a)
		if problem != "":
			check(false, "%s: %s at step %d" % [name, problem, k])
			a.free()
			player.free()
			return
		if a._rider_mask != null:
			mounted_steps += 1
	print("     %s: %d steps; largest continuous difference %s (%s)%s" % [name, steps, String.num_scientific(worst), worst_at,
		"; %d masked" % mounted_steps if mounted_steps > 0 else ""])
	a.free()
	player.free()

func _run(names: Array[String]) -> void:
	var layout: Dictionary = Fixtures.load("actor/traces")
	var values: PackedFloat64Array = Fixtures.doubles("actor/traces.bin")
	var lines: Array = Fixtures.load("actor/traces_discrete")
	var fields: Array = layout["fields"]
	var nf: int = fields.size()
	check_eq(values.size(), lines.size() * nf, "doubles")
	var start: int = 0
	var seen: int = 0
	for c: Dictionary in layout["cases"]:
		if str(c["name"]) in names:
			seen += 1
			var case_with_fields: Dictionary = c.duplicate()
			case_with_fields["fields"] = fields
			_replay(case_with_fields, values, lines, start, nf)
		start += int(c["steps"])
	check_eq(start, lines.size(), "steps in all")
	check_eq(seen, names.size(), "cases found")

func test_standing_turned_to_him_then_sitting_after_3_s_as_the_ts() -> void:
	_run(["idle"])

func test_a_patrol_pausing_and_looking_about_as_the_ts() -> void:
	_run(["patrol"])

func test_a_chase_with_home_leash_and_stop_then_without_as_the_ts() -> void:
	_run(["chase"])

func test_the_cat_fleeing_into_a_corner_as_the_ts() -> void:
	_run(["flee"])

func test_followers_with_and_without_a_trail_as_the_ts() -> void:
	_run(["follow_trail", "follow_straight", "follow"])

func test_the_wanderers_and_the_flailing_brawlers_as_the_ts() -> void:
	_run(["wander_pilgrim", "wander_knight", "flail_venetian", "flail_knight"])

func test_a_man_running_to_a_spot_an_action_and_speed_changes_as_the_ts() -> void:
	_run(["goto"])

func test_the_special_figures_falcon_stag_fortune_as_the_ts() -> void:
	_run(["fly", "stag", "fortune"])

func test_knockback_the_red_flash_and_a_foes_stagger_and_swing_as_the_ts() -> void:
	_run(["knock"])

func test_a_mounted_man_and_a_mounted_dog_as_the_ts() -> void:
	_run(["mounted", "mounted_dog"])

func test_actions_emotes_and_end_action_as_the_ts() -> void:
	_run(["actions"])

## Every case of the fixture is replayed by one of the tests above.
func test_every_case_is_replayed() -> void:
	var layout: Dictionary = Fixtures.load("actor/traces")
	var names: Array[String] = []
	for c: Dictionary in layout["cases"]:
		names.append(str(c["name"]))
	var replayed: Array[String] = ["idle", "patrol", "chase", "flee", "follow_trail", "follow_straight", "follow",
		"wander_pilgrim", "wander_knight", "flail_venetian", "flail_knight", "goto", "fly", "stag", "fortune", "knock",
		"mounted", "mounted_dog", "actions"]
	check_eq(names, replayed)
