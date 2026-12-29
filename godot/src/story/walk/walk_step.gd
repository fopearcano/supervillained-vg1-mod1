## Port of src/story/walk/walkStep.ts
## The dream walk: Zampanò moves freely on the stage toward an objective. One configurable step covers reach /
## collect / wonder hunt / stealth / chase / pace (nerve) / thirst / scramble / fire.
##
## Godot (the design note of phase 08): the TS's `walk(def)` is `WalkStep.walk(def)` (and `S.walk`, the factory the
## chapters call); `lineOfSight`, `canSee` are `line_of_sight`, `can_see`. A WalkDef, a Pickup, a goal, a PaceDef, a
## PilotHint and a FightDef are Dictionaries with the TS's keys (camelCase, in the TS literals' order); a hook is a
## Callable with the TS's parameters; an absent key (or null, or an empty Callable) is the TS's undefined, read with
## JS truthiness (`_truthy`). `WalkState` is the inner class (`w.data` a Dictionary; `spawn` a Callable taking a
## Pickup). The TS's `PilotFight` is the inner class `PilotFight` (`target`, `dodge`: a Vec2 or null); a cut-off
## reaction (the TS's `{ seen, out }`) is the inner class `RushReact`, whose `out` (Point, null or undefined) keeps the
## three states: a Vec2, null, or `false` for the TS's undefined. The private members are
## `_`-prefixed (`_start0`, `_alert_gain`, `_goal_top`, `_scramble_angle`...); the TS's getter `need` is `_need`,
## fixed at the start, `objectiveText` `_objective_text`. The TS's Map keyed by an Actor (`reacts`, `rushReacts`,
## `trickReacts`, `tollReacts`) is a Dictionary keyed by the Actor (insertion order). What the TS's closures read of
## the scene comes from `_ctx_ref`, a WeakRef made in `start` (and the `world` they captured from `_world_ref`, the
## World the walk started on): `w.spawn`, the toll stores, `pickupSpots` and
## `onKnockedDown` are bound methods of the step (godot/CLAUDE.md: a bound-method Callable holds no reference), so the
## Combat and the WalkState the step holds hold nothing back. automation/trace.gd reads the member `w` by name.
class_name WalkStep
extends Step

## Press order. The round button uses the selected mode. Space ("pee") always does the scene's action.
const PRESS_MODES: Dictionary[String, String] = {
	"action": "", "pee": "scene", "bark": "bark", "strike": "sword", "guard": "shield",
}

## The kinds of pickup and the sprite each lies as (null: a spot is only marked by a ring).
const PICKUP_SPRITE: Dictionary = {
	"shard": "shard",
	"marvel": "sparkle",
	"coin": "coin",
	"relic": "relic",
	"spot": null,
	"tear": "tear",
}


## The walk's state, as scripts see it (the TS interface WalkState).
class WalkState extends RefCounted:
	var time: float = 0.0
	var collected: float = 0.0
	var nerve: float = 1.0
	var thirst: float = 1.0
	## Free slots for scripts.
	var data: Dictionary = {}
	## Set true from a script to finish the walk.
	var complete: bool = false
	## Adds a pickup at runtime (e.g. shards falling from the Professor's sentences): (p: Pickup Dictionary) -> void.
	var spawn: Callable = func(_p: Dictionary) -> void: pass
	## The objective once a script has changed it on the way ("": the walk's own).
	var objective: String = ""
	## Is this tile burning? (i, j) -> bool (a walk with `fire`).
	var burning: Callable = func(_i: int, _j: int) -> bool: return false
	## Godot-only: does the walk's pointer, its arrow or a name, lie over this box now? (Depth.Rect, view px) -> bool.
	var pointer_over: Callable = func(_box: Depth.Rect) -> bool: return false


## The autopilot's fight (the TS interface PilotFight): the foe to go for, the shield, a step out of a cut-off's lane.
class PilotFight extends RefCounted:
	var target: SvProjection.Vec2
	var guard: bool
	var dodge: SvProjection.Vec2

	func _init(p_target: SvProjection.Vec2, p_guard: bool, p_dodge: SvProjection.Vec2) -> void:
		target = p_target
		guard = p_guard
		dodge = p_dodge


## Per cut-off run: did the pilot see it (skill), and which way out of the lane (`out`: a Vec2, null: stay put, or
## `false`: the TS's undefined, no way out).
class RushReact extends RefCounted:
	var seen: bool
	var out: Variant

	func _init(p_seen: bool, p_out: Variant) -> void:
		seen = p_seen
		out = p_out


## A pickup lying on the stage (the TS's PickupEntity).
class PickupEntity extends Entity:
	var _t: float = SvRandom.random() * 6
	## (readonly)
	var sprite: Sprite2D = null
	## (readonly) The Pickup Dictionary.
	var def: Dictionary
	## A thing on the ground (sword, lamp...): it lies still instead of floating like a token.
	var _lying: bool

	func _init(p_def: Dictionary, x: float, y: float) -> void:
		def = p_def
		var key: Variant = def.get("sprite") if def.get("sprite") != null else WalkStep.PICKUP_SPRITE[def["kind"]]
		_lying = WalkStep._truthy(def.get("sprite")) and not WalkStep._truthy(def.get("bob"))
		sprite = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name(str(key)))) if WalkStep._truthy(key) else null
		if sprite != null:
			var sh: Sprite2D = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name("shadowSmall")))
			add_child(sh)
			add_child(sprite)
			if def["kind"] == "marvel":
				sprite.scale = Vector2(2, 2)
		set_grid_position(x, y)
		cull_box = Depth.Rect.new(-8, -24, 16, 26)
		depth_bias = -0.2

	func update(dt: float) -> void:
		_t += dt
		if sprite != null and _lying:
			sprite.position.y = 0
			return
		if sprite != null:
			sprite.position.y = -6 - JsMath.round((JsMath.sin(_t * 3) + 1) * 2)
			if def["kind"] == "marvel":
				sprite.modulate.a = 0.6 + 0.4 * JsMath.sin(_t * 6)


## JS truthiness of an option's value: null (the TS's undefined), false, 0, NaN, "" and an empty Callable are false;
## an object, an array or a dictionary (even empty) true.
static func _truthy(v: Variant) -> bool:
	if v == null:
		return false
	match typeof(v):
		TYPE_BOOL:
			return v
		TYPE_INT:
			return v != 0
		TYPE_FLOAT:
			return v != 0.0 and not is_nan(v)
		TYPE_STRING, TYPE_STRING_NAME:
			return str(v) != ""
		TYPE_CALLABLE:
			return (v as Callable).is_valid()
	return true


## `x || 1` on a number (0 and NaN give 1).
static func _or1(x: float) -> float:
	return x if x != 0.0 and not is_nan(x) else 1.0


## Line of sight between two grid points (walls, solid tall props and bushes block it).
static func line_of_sight(map: GameMap, ax: float, ay: float, bx: float, by: float) -> bool:
	var d: float = JsMath.hypot(bx - ax, by - ay)
	var n: float = ceilf(d / 0.25)
	var k: float = 1
	while k < n:
		var x: float = ax + ((bx - ax) * k) / n
		var y: float = ay + ((by - ay) * k) / n
		var i: int = floori(x)
		var j: int = floori(y)
		if map.is_blocked_tile(i, j):
			return false
		var p: GameMap.MapProp = map.prop_at(i, j)
		if p != null and p.info.tall and (k < n - 2 or p.kind != "bush"):
			return false
		k += 1
	return true


## Can the actor see the point? (range, cone, line of sight; hiding in a bush works.)
static func can_see(map: GameMap, a: Actor, x: float, y: float) -> bool:
	if a.sight == null:
		return false
	var dx: float = x - a.gx
	var dy: float = y - a.gy
	var d: float = JsMath.hypot(dx, dy)
	if d > a.sight.sight_range:
		return false
	var cos_a: float = (dx * a.facing.x + dy * a.facing.y) / WalkStep._or1(d)
	if d > 0.8 and cos_a < JsMath.cos(a.sight.half_angle):
		return false
	var here: GameMap.MapProp = map.prop_at(floori(x), floori(y))
	if here != null and here.kind == "bush" and d > Config.STORY.BUSH_HIDE:
		return false
	return WalkStep.line_of_sight(map, a.gx, a.gy, x, y)


var w: WalkState = WalkState.new()
var _pickups: Array[PickupEntity] = []
## The quota defaults to the initial non-extra pickups in a walk without a destination.
var _need: float = 0.0
var _deco: Node2D = Node2D.new()
var _cones: SightCones = SightCones.new()
## OPTIONS > DIFFICULTY: how fast a sight cone that sees him fills (DifficultyLevel.ALERT_GAIN; set in start).
var _alert_gain: float = 1
var _ring: GoalMarkers = GoalMarkers.new()
var _arrow: OffscreenArrow = OffscreenArrow.new()
var _start0: SvProjection.Vec2 = SvProjection.Vec2.new(0, 0)
var _goal: SvProjection.Vec2 = null
## Where the goal caption clears a tall landmark (explicit `top`, or the landmark contract).
var _goal_top: float = 0
var _forward: SvProjection.Vec2 = SvProjection.Vec2.new(0, -1)
var _warn_t: float = 0
var _scramble_angle: float = 0
var _scramble_t: float = 0
var _scramble_settled: bool = false
var _mirage: SvProjection.Vec2 = null
## The burning tiles and their flames (in the deco, after the cones and the rings).
var _fire: Flames = Flames.new()
var _fire_t: float = 0
var _fire_on: bool = false
## Where he last stood clear of the flames.
var _fire_safe: SvProjection.Vec2 = null
## The tiles that still lead to the goal clear of the flames (FireWay.clear_from), and how many burned when they were found.
var _fire_open: PackedByteArray = PackedByteArray()
var _fire_open_at: int = -1
## The tiles the scene set alight (its first one and its `lights`), by map index.
var _fire_laid: Dictionary[int, bool] = {}
var _passed: Dictionary = {}
var _combat: Combat
var _resumed: bool = false
## Autopilot: for each foe's swing, whether it saw it coming (decided once per swing). Actor -> bool.
var _reacts: Dictionary = {}
## Per cut-off run: did the pilot see it (skill), and which way out of the lane. Actor -> RushReact.
var _rush_reacts: Dictionary = {}
## Autopilot: for each dirty trick under way, whether it saw it coming (decided once per trick). Actor -> bool.
var _trick_reacts: Dictionary = {}
## Autopilot: whether it saw each toll under way (decided once per toll, by skill). Actor -> bool.
var _toll_reacts: Dictionary = {}
## The stage's treats, his digestion, the bullies at the treats, the kit (set in start).
var _forage: Forage = null
## (readonly) The WalkDef.
var _def: Dictionary
## Godot-only: the scene the walk runs in, for what the TS's closures read of it.
var _ctx_ref: WeakRef = null
## Godot-only: the stage's World as the walk started (the `world` the TS's closures in `start` captured: `w.spawn` and
## the toll's `take` add to and take from that one, even if a script has changed the stage since).
var _world_ref: WeakRef = null


func _init(def: Dictionary) -> void:
	kind = "WalkStep"
	play = "walk"
	_def = def
	_combat = Combat.new(def.get("fight"))


func _ctx() -> StoryScene:
	return _ctx_ref.get_ref() if _ctx_ref != null else null


## The World the walk started on (see `_world_ref`).
func _world() -> World:
	return _world_ref.get_ref() if _world_ref != null else null


func start(ctx: StoryScene) -> void:
	_ctx_ref = weakref(ctx)
	var world: World = ctx.world
	if world == null:
		push_error("walk() needs a stage")
		return
	_world_ref = weakref(world)
	_start0 = SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy)
	_alert_gain = float(Config.DIFFICULTY.LEVELS[ctx.game.difficulty]["ALERT_GAIN"])
	var goal_def: Variant = _def.get("goal")
	_goal = ctx.marker(goal_def["reach"]) if goal_def != null else null
	_goal_top = float(goal_def.get("top")) if goal_def != null and goal_def.get("top") != null else 0.0
	if _goal != null and _truthy(goal_def.get("landmark")):
		var top: float = ctx.ensure_exit_landmark(goal_def["landmark"], _goal)
		if goal_def.get("top") == null:
			_goal_top = top
	var pace: Variant = _def.get("pace")
	if _truthy(pace):
		if _truthy(pace.get("forward")):
			_forward = pace["forward"]
		elif _goal != null:
			var dx: float = _goal.x - _start0.x
			var dy: float = _goal.y - _start0.y
			var l: float = _or1(JsMath.hypot(dx, dy))
			_forward = SvProjection.Vec2.new(dx / l, dy / l)
	w.spawn = _spawn
	w.pointer_over = _arrow.lies_over
	var pickups: Variant = _def.get("pickups")
	for p: Variant in (pickups if pickups != null else []):
		w.spawn.call(p)
	if _def.get("need") != null:
		_need = float(_def["need"])
	elif _goal == null:
		_need = _stores_left()
	if _truthy(_def.get("thirst")):
		_mirage = ctx.marker(_def["thirst"]["mirage"])
	world.decal_layer.add_child(_deco)
	_deco.add_child(_cones)
	_deco.add_child(_ring)
	_deco.add_child(_fire)
	# Upright: on the curved world the flames stand on the dome instead of bending with it.
	world.add_standing(_fire)
	if _truthy(_def.get("fire")):
		# The burning tiles themselves, not the flames' node: a script may ask after the walk has freed it.
		var tiles: Dictionary[int, Sprite2D] = _fire.tiles()
		var stage_map: GameMap = world.map
		w.burning = func(i: int, j: int) -> bool: return tiles.has(stage_map.index(i, j))
	# Just above the screen overlay (over the visor's bands), under the controls, the HUD, the dialogue and the
	# cards: a card or a line cutting in covers the pointer.
	ctx.ui_layer.add_child(_arrow)
	ctx.ui_layer.move_child(_arrow, ctx.screen_overlay.get_index() + 1)
	ctx.hud.set_objective(_objective_text())
	ctx.player.speed_mul = float(_def["speed"]) if _def.get("speed") != null else 1.0
	ctx.player.no_run = _truthy(_def.get("noRun")) or _truthy(_def.get("pace"))
	# A dirty trick goes beside a store still wanted (none once the quota is met).
	_combat.pickup_spots = _pickup_spots
	# Bagnaskiz's toll takes only spare stores, never past TAKES, never a marvel, a spot or one with a text or effects.
	_combat.toll_stores = Combat.TollStores.new(_toll_spare, _toll_lies, _toll_take)
	_combat.start(ctx)
	# The treats (laid by the stage's first walk), the kit piece; the bullies only in a free walk: nobody watching
	# him or chasing him to catch him (a fight's foes are fought, the bully barked off), no nerve, no action of the
	# scene's own on the buttons.
	var d: Dictionary = _def
	var free: bool = (not _truthy(d.get("pace")) and not _truthy(d.get("onAction")) and not _truthy(d.get("onPerform"))
		and not _truthy(d.get("caught")) and not _truthy(d.get("noRun")) and not _truthy(d.get("fire"))
		and not _truthy(d.get("scramble")) and not _truthy(d.get("thirst")) and d.get("survive") == null)
	var watched: bool = false
	for a: Actor in ctx.actors.values():
		if a.sight != null or (a.hostile and a.foe == null):
			watched = true
			break
	_forage = Forage.of(ctx)
	if _forage != null:
		var things: Array[SvProjection.Vec2] = []
		for e: PickupEntity in _pickups:
			things.append(SvProjection.Vec2.new(e.gx, e.gy))
		var arcs: Array[SvProjection.Vec2] = []
		for q: Variant in (d["treatArcs"] if d.get("treatArcs") != null else []):
			arcs.append(q)
		var clear_at: Array[SvProjection.Vec2] = []
		var clear: Variant = d.get("treatClear")
		if clear != null:
			for q: Variant in (clear as Dictionary)["at"]:
				clear_at.append(q)
		_forage.begin(ctx, Forage.ForageWalk.new(d.get("forage") != false, _goal, things,
			str(d.get("kit")) if _truthy(d.get("kit")) else "",
			d.get("forage") != false and free and not watched and not ctx.player.mounted, arcs, clear_at,
			float((clear as Dictionary)["radius"]) if clear != null else 0.0))
	_combat.on_knocked_down = _on_knocked_down
	resume(ctx)


## `w.spawn` (the TS's closure over ctx and the world).
func _spawn(p: Dictionary) -> void:
	var ctx: StoryScene = _ctx()
	var at: SvProjection.Vec2 = ctx.marker(p["at"])
	var e: PickupEntity = PickupEntity.new(p, at.x, at.y)
	_pickups.push_back(e)
	_world().add_entity(e)


## The combat's `pickupSpots`: where the stores still wanted lie (none once the quota is met).
func _pickup_spots() -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	if _need > 0 and w.collected >= _need:
		return out
	for e: PickupEntity in _pickups:
		if not _truthy(e.def.get("extra")):
			out.append(SvProjection.Vec2.new(e.gx, e.gy))
	return out


## Optional discoveries such as the bread seller's loaf never satisfy or increase the quota.
func _stores_left() -> float:
	var n: float = 0.0
	for e: PickupEntity in _pickups:
		if not _truthy(e.def.get("extra")):
			n += 1
	return n


static func _tollable(d: Dictionary) -> bool:
	return (d["kind"] == "coin" or d["kind"] == "relic") and not _truthy(d.get("extra")) \
		and not _truthy(d.get("text")) and not _truthy(d.get("effects"))


func _spare() -> bool:
	return Toll.toll_allowed(Toll.spare_for(_stores_left(), _need, w.collected), _combat.tolls_taken)


static func _lying_at(e: PickupEntity, q: SvProjection.Vec2) -> bool:
	return absf(e.gx - q.x) < 1e-6 and absf(e.gy - q.y) < 1e-6


func _toll_spare() -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	if not _spare():
		return out
	for e: PickupEntity in _pickups:
		if _tollable(e.def):
			out.append(SvProjection.Vec2.new(e.gx, e.gy))
	return out


## Two pickups can share a tile. Only the store that was eligible for the toll can disappear.
func _toll_index(q: SvProjection.Vec2) -> int:
	for i: int in _pickups.size():
		if _lying_at(_pickups[i], q) and _tollable(_pickups[i].def):
			return i
	return -1


func _toll_lies(q: SvProjection.Vec2) -> bool:
	return _toll_index(q) >= 0


## Gone, not counted: no sound, no sparkle, no effects, no onPickup (the fight plays his).
func _toll_take(q: SvProjection.Vec2) -> bool:
	if not _spare():
		return false
	var k: int = _toll_index(q)
	if k < 0:
		return false
	var e: PickupEntity = _pickups[k]
	_pickups.remove_at(k)
	_world().remove_entity(e)
	return true


func _on_knocked_down() -> void:
	var ctx: StoryScene = _ctx()
	_reset(ctx, true)
	_combat.reset(ctx)
	var hook: Variant = _def.get("onKnockedDown")
	if _truthy(hook):
		hook.call(ctx, w)


func resume(ctx: StoryScene) -> void:
	# After a card or a line, the action button keeps the mode it had.
	ctx.set_controls(true, _action(), not _truthy(_def.get("noRun")) and not _truthy(_def.get("pace")),
		{"own": _truthy(_def.get("onAction")), "fight": _truthy(_def.get("fight")), "keepMode": _resumed})
	_resumed = true
	ctx.hud.set_objective(_objective_text())


## `def.action ?? 'BARK'`.
func _action() -> String:
	return str(_def["action"]) if _def.get("action") != null else "BARK"


## The objective, and the count of what is gathered when the walk keeps one (`counter`).
func _objective_text() -> String:
	var c: Variant = _def.get("counter")
	if _truthy(c):
		return "%s - %s %s/%s" % [_def["objective"], c, JsJson.number_text(JsMath.min(w.collected, _need)),
			JsJson.number_text(_need)]
	return w.objective if w.objective != "" else str(_def["objective"])


## The round button, keys and gestures can all arrive on one tick. Keep the selected mode first, and
## dispatch each distinct action once. Space and B also coincide for the bucket, helm and band spots.
func _actions(ctx: StoryScene, input: SvInput) -> void:
	if input.consume("switch"):
		ctx.cycle_action_mode()
	var button: String = ""
	var shared_bark: bool = false
	for key: String in PRESS_MODES:
		if not input.consume(key):
			continue
		var mode: String = ctx.action_mode if key == "action" else PRESS_MODES[key]
		var voice: bool = mode == "scene" or mode == "bark"
		if mode == button or (voice and shared_bark):
			continue
		var handled: bool = _perform(ctx, mode)
		if w.complete or ctx.interrupt_pending:
			return
		if key == "action":
			button = mode
		if voice:
			shared_bark = handled or _action() == "BARK"


## True if the scene intercepted the press (e.g. LOOK and BARK play the same instrument beside it).
func _perform(ctx: StoryScene, mode: String) -> bool:
	var on_perform: Variant = _def.get("onPerform")
	if _truthy(on_perform) and on_perform.call(ctx, w, mode):
		return true
	var on_action: Variant = _def.get("onAction")
	if mode == "scene":
		if _truthy(on_action):
			on_action.call(ctx, w)
		else:
			_blow(ctx, "bark", _combat.bark(ctx))
	elif mode == "bark":
		if _truthy(on_action) and _action() == "BARK":
			on_action.call(ctx, w)
		else:
			_blow(ctx, "bark", _combat.bark(ctx))
	elif mode == "sword":
		_blow(ctx, "sword", _combat.strike(ctx))
	else:
		_combat.raise_shield(ctx)
	return false


## A bark or a swing happened (`did`): the walk's `onBlow`.
func _blow(ctx: StoryScene, blow_kind: String, did: bool) -> void:
	if not did:
		return
	if blow_kind == "bark" and _forage != null:
		_forage.barked(ctx)
	var on_blow: Variant = _def.get("onBlow")
	if _truthy(on_blow):
		on_blow.call(ctx, w, blow_kind)


## Back to the start of the walk (caught, nerve broken), or, knocked down in a `restartHere` walk (or at SQUIRE:
## DifficultyLevel.FORGIVE_KNOCKDOWN), up again where he fell.
func _reset(ctx: StoryScene, fell: bool = false) -> void:
	ctx.metrics["restarts"] = float(ctx.metrics["restarts"]) + 1
	if not (fell and (_truthy(_def.get("restartHere")) or _combat.forgives_knockdown)):
		ctx.player.set_grid_position(_start0.x, _start0.y)
		ctx.world.snap_camera()
		# He did not walk here: no way he came to be thrown back along.
		_fire_safe = null
	for a: Actor in ctx.actors.values():
		a.alert = 0
	w.nerve = 1
	var on_reset: Variant = _def.get("onReset")
	if _truthy(on_reset):
		on_reset.call(ctx, w)


## `call(() => this.reset(ctx))` after a card: the scene it is called with is the walk's.
func _reset_after_card(ctx: StoryScene) -> void:
	_reset(ctx)


func update(dt: float, ctx: StoryScene) -> String:
	var world: World = ctx.world
	var p: Zampano = ctx.player
	var input: SvInput = ctx.game.input
	w.time += dt

	# Movement intent (optionally scrambled).
	var mx: float = input.move.x
	var my: float = input.move.y
	if _truthy(_def.get("scramble")):
		_update_scramble(dt, ctx)
	if _truthy(_scramble_angle):
		var c: float = JsMath.cos(_scramble_angle)
		var s: float = JsMath.sin(_scramble_angle)
		var rx: float = mx * c - my * s
		var ry: float = mx * s + my * c
		mx = rx
		my = ry
	p.set_intent(mx, my, input.run_held, input.move_analog)

	_actions(ctx, input)
	_combat.update(dt, ctx, input.guard_held or (ctx.action_mode == "shield" and input.action_held))

	# Pickups
	var k: int = _pickups.size() - 1
	while k >= 0:
		var e: PickupEntity = _pickups[k]
		if JsMath.hypot(e.gx - p.gx, e.gy - p.gy) > Config.STORY.PICKUP_RADIUS:
			k -= 1
			continue
		_pickups.remove_at(k)
		world.remove_entity(e)
		var d: Dictionary = e.def
		# (`extra`: found besides what the walk asks for: 7.4's bread.)
		if not _truthy(d.get("extra")):
			w.collected += 1
		ctx.game.audio.play("star" if d["kind"] == "marvel" else ("coin" if d["kind"] == "coin" else "treat"))
		if _truthy(d.get("effects")):
			ctx.apply(d["effects"])
		if _truthy(d.get("label")):
			ctx.say(str(d["label"]), SvProjection.Vec2.new(e.gx, e.gy), Config.C.yellow if d["kind"] == "marvel" else Config.C.cyan)
		if _truthy(d.get("detail")):
			ctx.showcase.show_sprite(str(d["detail"]), str(d["label"]) if d.get("label") != null else "")
		var sp: SvProjection.Vec2 = SvProjection.grid_to_screen(e.gx, e.gy)
		ctx.particles.burst(sp.x, sp.y - 10, {"count": 10, "textures": ["sparkle", "pixel"],
			"colors": [0xffffff, 0xffe23a, 0x5ac8ff], "speed": [30, 70], "life": [0.4, 0.8], "drag": 3})
		# A treat gathered as a thing (8.4) is eaten all the same: his digestion.
		if d.get("sprite") == "treat" and _forage != null:
			_forage.ate_thing(ctx)
		var on_pickup: Variant = _def.get("onPickup")
		if _truthy(on_pickup):
			on_pickup.call(ctx, d, w)
		if _truthy(_def.get("counter")):
			ctx.hud.set_objective(_objective_text())
		if _truthy(d.get("text")):
			ctx.interrupt([CardSteps.card(str(d["label"]) if d.get("label") != null else "", str(d["text"]),
				{"color": Config.C.yellow, "seconds": 3.2, "dim": 0.35})] as Array[Step])
		k -= 1

	# The treats lying on the stage, the digestion (no squat while his nerve is held), the bully, the kit.
	if _forage != null:
		_forage.update(dt, ctx, not _truthy(_def.get("pace")))

	var checkpoints: Variant = _def.get("checkpoints")
	for c: Variant in (checkpoints if checkpoints != null else []):
		var at: SvProjection.Vec2 = ctx.marker(c)
		var key: String = "%s,%s" % [JsJson.number_text(at.x), JsJson.number_text(at.y)]
		if _passed.has(key) or JsMath.hypot(at.x - p.gx, at.y - p.gy) > 1.2:
			continue
		_passed[key] = true
		_start0 = SvProjection.Vec2.new(at.x, at.y)
		ctx.notice("CHECKPOINT", Config.C.green)
		ctx.game.audio.play("star")
	# A catch owns this tick. Advancing a leader here can award a checkpoint after the catch;
	# in the palace, checking for a run as well used to queue a second failure and reset.
	if _update_detection(dt, ctx):
		_draw_goal(ctx)
		return "running"
	if _truthy(_def.get("pace")):
		_update_pace(dt, ctx)
	if _truthy(_def.get("thirst")):
		_update_thirst(dt, ctx)
	if _truthy(_def.get("fire")):
		_update_fire(dt, ctx)
	var on_update: Variant = _def.get("onUpdate")
	if _truthy(on_update):
		on_update.call(ctx, w, dt)
	_draw_goal(ctx)

	# Completion
	var need: float = _need
	var goal_def: Variant = _def.get("goal")
	var radius: float = Config.STORY.GOAL_RADIUS
	if goal_def != null and goal_def.get("radius") != null:
		radius = float(goal_def["radius"])
	var reached: bool = _goal == null or JsMath.hypot(_goal.x - p.gx, _goal.y - p.gy) < radius
	var survived: bool = _def.get("survive") == null or w.time >= float(_def["survive"])
	var counted: bool = true if need == 0 else w.collected >= need
	var fought: bool = _combat.won
	var done_when: Variant = _def.get("doneWhen")
	var also: bool = true
	if _truthy(done_when):
		var r: Variant = done_when.call(ctx, w)
		also = true if r == null else bool(r)
	# A fight with nothing else to do (a stand: `survive`) also ends when everyone has run.
	if _combat.active and _goal == null and need == 0 and _combat.routed >= _combat.foes.size() and also:
		return "done"
	if w.complete or (reached and survived and counted and fought and also
			and (_goal != null or need > 0 or _def.get("survive") != null or _combat.active)):
		return "done"
	return "running"


func _update_detection(dt: float, ctx: StoryScene) -> bool:
	var world: World = ctx.world
	var p: Zampano = ctx.player
	var caught: bool = false
	_cones.clear()
	for a: Actor in ctx.actors.values():
		# Fighters (story/walk/combat.gd) swing instead of catching him.
		if a.hostile and a.foe == null and JsMath.hypot(a.gx - p.gx, a.gy - p.gy) < Config.STORY.HOSTILE_TOUCH:
			caught = true
		if a.sight == null:
			continue
		var seen: bool = WalkStep.can_see(world.map, a, p.gx, p.gy)
		a.alert = JsMath.max(0, JsMath.min(1, a.alert + (dt * Config.STORY.ALERT_GAIN * _alert_gain if seen
			else -dt * Config.STORY.ALERT_DECAY)))
		if a.alert >= 1:
			caught = true
		_cones.draw_cone(a)
	var caught_def: Variant = _def.get("caught")
	if caught and _truthy(caught_def):
		var text: String = str(_def["caughtText"]) if _def.get("caughtText") != null else "SPOTTED!"
		ctx.game.audio.play("hurt")
		ctx.shake(3)
		for a: Actor in ctx.actors.values():
			a.alert = 0
		ctx.metrics["caught"] = float(ctx.metrics["caught"]) + 1
		if caught_def is String and caught_def == "restart":
			var back_fn: Variant = _def.get("caughtBack")
			var back: Variant = back_fn.call(ctx, w) if _truthy(back_fn) else null
			ctx.interrupt([CardSteps.card(text, str(back) if back != null else "BACK TO WHERE YOU STARTED",
				{"color": Config.C.red, "seconds": 1.6}), ControlSteps.call_fn(_reset_after_card)] as Array[Step])
		else:
			var steps: Array[Step] = []
			steps.assign(caught_def.call(ctx, w))
			ctx.interrupt(steps)
		return true
	return false


func _update_pace(dt: float, ctx: StoryScene) -> void:
	var p: Zampano = ctx.player
	var input: SvInput = ctx.game.input
	var pace: Dictionary = _def["pace"]
	var mag: float = JsMath.hypot(input.move.x, input.move.y)
	var v: float = JsMath.hypot(p.vx, p.vy)
	var fwd: float = (p.vx * _forward.x + p.vy * _forward.y) / v if v > 0.2 else 0.0
	var delta: float = Config.STORY.PACE.GAIN
	var warn: String = ""
	if mag >= Config.STORY.PACE.CHARGE_MAG:
		delta = Config.STORY.PACE.CHARGE
		warn = "DO NOT CHARGE!"
	elif v > 0.3 and fwd < Config.STORY.PACE.BACK_DOT:
		delta = Config.STORY.PACE.TURN_BACK
		warn = "DO NOT TURN BACK!"
	elif v < Config.STORY.PACE.STILL_SPEED:
		delta = Config.STORY.PACE.STILL
		warn = "KEEP THE PACE"
	# Only companions who fell in (following him) steady his nerve, not bystanders on the path.
	var beside: float = 0
	var companions: Variant = pace.get("companions")
	for n: Variant in (companions if companions != null else []):
		var a: Actor = ctx.actors.get(str(n))
		if (a != null and a.behavior.get("kind") == "follow" and a.behavior.get("target") == p
				and JsMath.hypot(a.gx - p.gx, a.gy - p.gy) < Config.STORY.PACE.COMPANION_RANGE):
			beside += 1
	var pressure: float = float(pace["pressure"]) if pace.get("pressure") != null else 0.0
	delta -= JsMath.max(0, pressure - beside * Config.STORY.PACE.COMPANION_RELIEF)
	if delta < 0 and CampaignRules.unshakeable(ctx.state):
		delta *= Config.STORY.PACE.UNSHAKEABLE
	w.nerve = JsMath.max(0, JsMath.min(1, w.nerve + delta * dt))
	_warn_t -= dt
	if warn != "" and _warn_t <= 0:
		_warn_t = Config.STORY.PACE.WARN_EVERY
		ctx.notice(warn, Config.C.orange)
	ctx.hud.set_mode(StoryHud.Mode.new("NERVE (UNSHAKEABLE)" if CampaignRules.unshakeable(ctx.state) else "NERVE",
		w.nerve, 0xff7a1f))
	if w.nerve <= 0:
		ctx.metrics["nerveBroken"] = float(ctx.metrics["nerveBroken"]) + 1
		var b: Variant = pace.get("broken")
		var title: String = str(b["title"]) if b != null else "THE LINE BROKE"
		var text: String = str(b["text"]) if b != null else "HOLD THE PACE: NO CHARGE, NO TURNING BACK"
		ctx.interrupt([CardSteps.card(title, text, {"color": Config.C.red, "seconds": 2.2}),
			ControlSteps.call_fn(_reset_after_card)] as Array[Step])


func _update_thirst(dt: float, ctx: StoryScene) -> void:
	var t: Dictionary = _def["thirst"]
	var p: Zampano = ctx.player
	w.thirst = JsMath.max(0, w.thirst - float(t["drain"]) * dt)
	var speed: float = float(_def["speed"]) if _def.get("speed") != null else 1.0
	p.speed_mul = speed * (Config.STORY.THIRST.MIN_SPEED + (1 - Config.STORY.THIRST.MIN_SPEED) * w.thirst)
	ctx.hud.set_mode(StoryHud.Mode.new("THIRST", w.thirst, 0x5ac8ff))
	var m: SvProjection.Vec2 = _mirage
	# The lake is always one hill away.
	if JsMath.hypot(m.x - p.gx, m.y - p.gy) < Config.STORY.THIRST.MIRAGE_NEAR:
		var dir: SvProjection.Vec2 = (SvProjection.Vec2.new(_goal.x - m.x, _goal.y - m.y) if _goal != null
			else SvProjection.Vec2.new(-1, -1))
		var l: float = _or1(JsMath.hypot(dir.x, dir.y))
		m.x += (dir.x / l) * Config.STORY.THIRST.MIRAGE_JUMP
		m.y += (dir.y / l) * Config.STORY.THIRST.MIRAGE_JUMP
		ctx.notice("THE LAKE MOVED", Config.C.cyan)


func _update_scramble(dt: float, ctx: StoryScene) -> void:
	if _scramble_settled:
		return
	var p: Zampano = ctx.player
	if _goal != null:
		var total: float = _or1(JsMath.hypot(_goal.x - _start0.x, _goal.y - _start0.y))
		var left: float = JsMath.hypot(_goal.x - p.gx, _goal.y - p.gy)
		if left / total < Config.STORY.SCRAMBLE.SETTLE_AT:
			_scramble_settled = true
			_scramble_angle = 0
			ctx.notice("THE CONTROLS SETTLE", Config.C.green)
			return
	_scramble_t -= dt
	if _scramble_t <= 0:
		_scramble_t = Config.STORY.SCRAMBLE.EVERY
		var options: Array[float] = [PI / 2, PI, -PI / 2, PI * 0.75]
		_scramble_angle = options[floori(SvRandom.random() * options.size())]
		ctx.notice("THE CONTROLS SCRAMBLE", "#b070ff")
		ctx.game.audio.play("glitch")


func _update_fire(dt: float, ctx: StoryScene) -> void:
	var f: Dictionary = _def["fire"]
	var map: GameMap = ctx.world.map
	# `still`: a fire that already burns there (7.2's road): no card, and it never spreads by itself.
	var still: bool = _truthy(f.get("still"))
	if not _fire_on:
		if not bool((f["startAfter"] as Callable).call(w)):
			return
		_fire_on = true
		var at: SvProjection.Vec2 = ctx.marker(f["from"])
		_ignite(ctx, floori(at.x), floori(at.y))
		_fire_laid[map.index(floori(at.x), floori(at.y))] = true
		if still:
			return
		ctx.interrupt([CardSteps.card("FIRE!", "A FIRE EATS A GREAT PART OF THE CITY. RUN!",
			{"color": Config.C.orange, "seconds": 2.0})] as Array[Step])
		ctx.game.audio.play("siren")
		return
	_fire_t -= dt
	if _fire_t <= 0 and not still:
		_fire_t = float(f["spread"])
		var burning: Array[int] = _fire.keys()
		var n: int = 0
		while n < Config.STORY.FIRE.PER_TICK and burning.size() > 0:
			var k: int = burning[floori(SvRandom.random() * burning.size())]
			var i: int = k % map.width
			var j: int = int(float(k - i) / map.width)
			var dirs: Array = [[1, 0], [-1, 0], [0, 1], [0, -1]]
			var dij: Array = dirs[floori(SvRandom.random() * 4)]
			var ni: int = i + int(dij[0])
			var nj: int = j + int(dij[1])
			# `within` [x0, y0, x1, y1]: the tiles the fire may spread to by itself (a way stays open).
			var within: Variant = f.get("within")
			if within == null or (ni >= int(within[0]) and nj >= int(within[1]) and ni <= int(within[2]) and nj <= int(within[3])):
				_ignite(ctx, ni, nj)
			n += 1
	# `lights` (ctx, w) -> Array of [i, j]: the tiles the scene sets alight this step.
	var lights: Variant = f.get("lights")
	if _truthy(lights):
		for q: Array in lights.call(ctx, w):
			_ignite(ctx, int(q[0]), int(q[1]))
			_fire_laid[map.index(int(q[0]), int(q[1]))] = true
	# The frame (0-2) from the time and the flame's screen x (Flames.animate).
	_fire.animate(ctx.time)
	var p: Zampano = ctx.player
	var here: int = map.index(floori(p.gx), floori(p.gy))
	# (Not in the corner of a rock's or a column's own tile, where he fits: it never burns, and leads nowhere.)
	if not _fire.has(here) and map.is_walkable(floori(p.gx), floori(p.gy)):
		_fire_safe = SvProjection.Vec2.new(p.gx, p.gy)
	if _fire.has(here) and p.state != "hurt":
		# Back towards the start; where the scene lays the fire, back the way he came.
		var back: SvProjection.Vec2 = _fire_back(map, p) if _truthy(lights) else _start0
		p.knockback(back.x - p.gx, back.y - p.gy, Config.STORY.FIRE.KNOCKBACK)
		p.start_action("hurt", Config.STORY.FIRE.HURT_TIME)
		ctx.notice("HOT!", Config.C.red)
		ctx.game.audio.play("hurt")


## Where the flames of a fire the scene lays throw him: back the way he came, never through them. But that place may burn by now, or the fire
## have shut it in: then by the next tile toward the nearest clear ground that still leads to the goal (FireWay.back).
func _fire_back(map: GameMap, p: Zampano) -> SvProjection.Vec2:
	var came: SvProjection.Vec2 = _fire_safe if _fire_safe != null else _start0
	if _goal == null:
		return came
	var burning: Dictionary[int, Sprite2D] = _fire.tiles()
	if _fire_open_at != burning.size():
		_fire_open_at = burning.size()
		_fire_open = FireWay.clear_from(map, burning, map.index(floori(_goal.x), floori(_goal.y)))
	var out: SvProjection.Vec2 = FireWay.back(map, _fire_open, _fire_laid, floori(came.x), floori(came.y), floori(p.gx), floori(p.gy))
	return out if out != null else came


func _ignite(ctx: StoryScene, i: int, j: int) -> void:
	var map: GameMap = ctx.world.map
	if not map.is_walkable(i, j):
		return
	if _goal != null and floori(_goal.x) == i and floori(_goal.y) == j:
		return
	var k: int = map.index(i, j)
	if _fire.has(k):
		return
	_fire.light(k, i, j)


## The arrow and the pilot agree on the nearest thing still needed. Ties keep placement order.
func _nearest_pickup(p: Zampano) -> PickupEntity:
	var best: PickupEntity = null
	var distance: float = INF
	for e: PickupEntity in _pickups:
		if _truthy(e.def.get("extra")):
			continue
		var d: float = JsMath.hypot(e.gx - p.gx, e.gy - p.gy)
		if d < distance:
			best = e
			distance = d
	return best


## Exactly one target, in the same form as a chapter's pointer. A scene can take priority
## (7.9's sacks), and a hidden destination (7.7) never gives away the way in.
func _pointer_target(ctx: StoryScene) -> Dictionary:
	var pointer: Variant = _def.get("pointer")
	var own: Variant = pointer.call(ctx, w) if _truthy(pointer) else null
	if own != null:
		return own
	var goal_def: Variant = _def.get("goal")
	if goal_def != null and _truthy(goal_def.get("hidden")):
		return {}
	var p: Zampano = ctx.player
	if w.collected < _need or (_goal == null and _need == 0):
		var nearest: PickupEntity = _nearest_pickup(p)
		if nearest != null:
			var kind_name: String = nearest.def["kind"]
			var named: bool = kind_name == "spot" or kind_name == "shard"
			return {"at": SvProjection.Vec2.new(nearest.gx, nearest.gy), "label": nearest.def.get("label") if named else null}
	if _goal != null:
		return {"at": _goal, "label": goal_def.get("label"), "ring": true, "top": _goal_top}
	if not _combat.won:
		# In an errand, name the foe after the quota. On the armourer's road or in a dream
		# trial, only an edge arrow is needed when the last foe is out of sight.
		var foe: Actor = _combat.nearest_standing(p.gx, p.gy)
		if foe != null:
			return {"at": SvProjection.Vec2.new(foe.gx, foe.gy), "label": "STILL STANDING" if _need > 0 else null}
	return {}


func _draw_goal(ctx: StoryScene) -> void:
	var r: GoalMarkers = _ring
	r.clear()
	_arrow.clear()
	if _mirage != null:
		r.draw_mirage(_mirage, ctx.time)
	var target: Dictionary = _pointer_target(ctx)
	# Spots (a person to hear, a horse to feed, an empty berth, a thing to pick up): a ring on the ground, so the place
	# is always visible.
	for e: PickupEntity in _pickups:
		if e.def["kind"] != "spot":
			continue
		r.draw_spot(e, ctx.time)
	# `rings` (ctx, w) -> [{at, reach, open}...]: places of the scene's own to stop at (7.8's things in the street). The pointer
	# stays the walk's.
	var rings: Variant = _def.get("rings")
	if _truthy(rings):
		for q: Dictionary in rings.call(ctx, w):
			r.draw_reach(SvProjection.grid_to_screen(q["at"].x, q["at"].y), q["reach"], q["open"])
	_arrow.set_caption(target.get("label"))
	if target.is_empty():
		return
	var t: SvProjection.Vec2 = target["at"]
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(t.x, t.y)
	if t == _goal or _truthy(target.get("ring")):
		r.draw_goal_ring(s, ctx.time)
	elif target.has("reach"):
		r.draw_reach(s, target["reach"], target["open"])
	# Under the visor a target in view can still be behind a band (the slit as last drawn).
	var view: VisorSlit.Slit = ctx.screen_overlay.slit
	var slit: VisorSlit.Slit = view if ctx.visor > 0.01 and view.bottom > view.top else null
	var p: Zampano = ctx.player
	var near: bool = JsMath.hypot(t.x - p.gx, t.y - p.gy) < Config.STORY.GOAL_POINTER.CAPTION_NEAR
	var shown: SvProjection.Vec2 = SvProjection.Vec2.new(s.x, s.y + ctx.world.curve.drop_near(s.x, s.y, ctx.world.camera.view_rect()))
	_arrow.point_at(shown, ctx.world.camera, ctx.w, ctx.h, slit, near, float(target.get("top", 0.0)), ctx.hud.bottom)


## Autopilot: reach pickups and the goal, keep out of sight, away from hostiles and fire.
func pilot(_dt: float, ctx: StoryScene, pl: Autopilot) -> void:
	var world: World = ctx.world
	if world == null:
		return
	var pilot_fn: Variant = _def.get("pilot")
	var hint: Variant = pilot_fn.call(ctx, w, pl) if _truthy(pilot_fn) else null
	# Space: the scene's own action, whatever mode the action button is in.
	if hint != null and _truthy(hint.get("act")):
		pl.every(ctx, "walk-act", 0.35, "pee")
	var fight: PilotFight = _pilot_fight(ctx, pl) if _combat.active else PilotFight.new(null, false, null)
	var forage: Forage.Advice = _pilot_forage(ctx, pl, hint, fight)
	if forage.bark:
		pl.every(ctx, "forage-bark", Config.STORY.PILOT.FORAGE.BARK_EVERY, "bark")
	_pilot_move(ctx, pl, hint, fight, forage.target)
	# After the movement (which sets the override): the shield (the fight's, or `guard` in the scene's hint: 7.2's bolts).
	if (fight.guard or (hint != null and _truthy(hint.get("guard")))) and ctx.game.input.override != null:
		ctx.game.input.override.guard = true


## Autopilot: the treats, the bully at them, the hiding place, a knight's scent (story/walk/forage.gd), only when
## nothing presses: no dodge, no target of the scene's or the fight's, no nerve to hold, nobody watching him or chasing
## him to catch him (the fight's foes it routes first: `fight.target`).
func _pilot_forage(ctx: StoryScene, pl: Autopilot, hint: Variant, fight: PilotFight) -> Forage.Advice:
	var none: Forage.Advice = Forage.Advice.new(null, false)
	# Nothing more pressing: no nerve to hold, no blow to dodge, no foe or target of the scene's, no fire about him.
	if (_forage == null or _truthy(_def.get("pace")) or _fire_on or fight.dodge != null or fight.target != null
			or (hint != null and _truthy(hint.get("target"))) or (hint != null and _truthy(hint.get("hold")))):
		return none
	for a: Actor in ctx.actors.values():
		if a.sight != null or (a.hostile and a.foe == null):
			return none
	return _forage.pilot_advice(ctx, pl)


func _pilot_move(ctx: StoryScene, pl: Autopilot, hint: Variant, fight: PilotFight, forage: SvProjection.Vec2) -> void:
	var world: World = ctx.world
	var p: Zampano = ctx.player
	# Out of a cut-off's lane first, then what the scene or the fight wants, then a treat on the way.
	var hint_target: Variant = hint.get("target") if hint != null else null
	var target: SvProjection.Vec2 = fight.dodge
	if target == null:
		target = hint_target
	if target == null:
		target = fight.target
	if target == null:
		target = forage
	if target == null and (_goal == null or w.collected < _need):
		var best: PickupEntity = _nearest_pickup(p)
		if best != null:
			target = SvProjection.Vec2.new(best.gx, best.gy)
	if target == null and _goal != null:
		target = _goal
	if target == null:
		return
	var hold: bool = hint != null and _truthy(hint.get("hold"))
	if hold and JsMath.hypot(target.x - p.gx, target.y - p.gy) < 0.6:
		return
	var map: GameMap = world.map
	var guards: Array[Actor] = []
	for a: Actor in ctx.actors.values():
		if a.sight != null:
			guards.append(a)
	# Foes he is going for are not obstacles.
	var hostiles: Array[Actor] = []
	for a: Actor in ctx.actors.values():
		if a.hostile and not (fight.target != null and a.foe != null):
			hostiles.append(a)
	var fire: Flames = _fire
	# Round a dirty trick's piles (a finite cost: a store beside one is still worth the way).
	var piles: Array[SvProjection.Vec2] = _combat.pile_spots
	# `avoid` in the scene's hint: tiles he does not go through ([i, j] each: 2.1's gap, for the one who keeps to the road).
	var avoid: Array = hint["avoid"] if hint != null and _truthy(hint.get("avoid")) else []
	var danger: Callable = func(i: int, j: int) -> float:
		if fire.has(map.index(i, j)):
			return INF
		var d: float = 0
		for n: int in [map.index(i + 1, j), map.index(i - 1, j), map.index(i, j + 1), map.index(i, j - 1)]:
			if fire.has(n):
				d += Config.STORY.PILOT.DANGER.NEAR_FIRE
		for h: Actor in hostiles:
			var r: float = JsMath.hypot(h.gx - (i + 0.5), h.gy - (j + 0.5))
			if r < Config.STORY.PILOT.DANGER.HOSTILE_RADIUS:
				d += (Config.STORY.PILOT.DANGER.HOSTILE_RADIUS - r) * Config.STORY.PILOT.DANGER.HOSTILE_COST
		for g: Actor in guards:
			if WalkStep.can_see(map, g, i + 0.5, j + 0.5):
				d += Config.STORY.PILOT.DANGER.SEEN
		for q: SvProjection.Vec2 in piles:
			if JsMath.hypot(q.x - (i + 0.5), q.y - (j + 0.5)) < Config.COMBAT.TRICK.PILOT_CLEAR:
				d += Config.COMBAT.TRICK.PILOT_COST
		if avoid.has([i, j]):
			return INF
		return d
	# `walk` in the scene's hint: he may run and must not (7.6).
	var run: bool = (not _truthy(_def.get("pace")) and not _truthy(_def.get("noRun")) and not fight.guard
		and not (hint != null and _truthy(hint.get("walk")))
		and (fight.dodge != null or hostiles.size() > 0 or _fire_on or (hint != null and _truthy(hint.get("run")))))
	var arrive: float = 0.3
	if fight.dodge != null:
		arrive = 0.3
	elif hold:
		arrive = 0.5
	elif fight.target != null:
		arrive = Config.COMBAT.PILOT.CLOSE
	pl.navigate(ctx, target, Autopilot.NavOptions.new(run, danger, arrive, _scramble_angle, guards.size() > 0))


## Autopilot in a fight: go for the nearest foe while some still have to be routed, swing (or bark) when one is in
## reach, and raise the shield when a swing is coming (if it saw it: skill).
func _pilot_fight(ctx: StoryScene, pl: Autopilot) -> PilotFight:
	var p: Zampano = ctx.player
	var c: Combat = _combat
	var knight: bool = ctx.knighted
	var active: Array[Actor] = []
	for a: Actor in c.foes:
		if a.foe != null and not a.foe.routed:
			active.append(a)
	var nearest: Actor = null
	var nd: float = INF
	for a: Actor in active:
		var d: float = JsMath.hypot(a.gx - p.gx, a.gy - p.gy)
		if d < nd:
			nd = d
			nearest = a
	var guard: bool = false
	for a: Actor in active:
		var f: CombatRules.Foe = a.foe
		if f.windup <= 0:
			_reacts.erase(a)
			continue
		if not _reacts.has(a):
			_reacts[a] = pl.random() < Config.COMBAT.PILOT.GUARD_REACT * (0.5 + 0.5 * pl.policy.skill)
		if knight and _reacts[a] and JsMath.hypot(a.gx - p.gx, a.gy - p.gy) < Config.COMBAT.FOE.REACH + 0.4:
			guard = true
	# A cut-off whose lane he stands in (if it saw it: skill): a knight raises the shield (the run breaks on it, an
	# opening); without one, a step out of the lane.
	var dodge: SvProjection.Vec2 = null
	for a: Actor in active:
		var r: CutOff.Rush = a.foe.rush
		if r == null or (r.phase != "windup" and r.phase != "run"):
			_rush_reacts.erase(a)
			continue
		if r.landed or not CutOff.in_lane(r, p.gx, p.gy, SvProjection.Vec2.new(a.gx, a.gy), Config.COMBAT.CUT_OFF.PILOT_MARGIN):
			continue
		var react: RushReact = _rush_reacts.get(a)
		if react == null:
			var seen: bool = pl.random() < Config.COMBAT.PILOT.GUARD_REACT * (0.5 + 0.5 * pl.policy.skill)
			react = RushReact.new(seen, _dodge_side(ctx, r) if seen and not knight else null)
			_rush_reacts[a] = react
		if not react.seen:
			continue
		if knight:
			guard = true
			continue
		if dodge == null and not (react.out is bool):
			var out_at: SvProjection.Vec2 = _dodge_target(ctx, r, react.out) if react.out != null else null
			dodge = out_at if out_at != null else SvProjection.Vec2.new(p.gx, p.gy)
	# A dirty trick under way (if it saw it: skill): go for the trickster and bark or strike before he has squatted.
	# Decided once per trick: the dice are thrown only while one is on.
	for a: Actor in active:
		var tk: DirtyTrick.Trick = a.foe.trick
		if tk == null or tk.phase == "ready":
			_trick_reacts.erase(a)
			continue
		if not _trick_reacts.has(a):
			_trick_reacts[a] = pl.random() < Config.COMBAT.PILOT.GUARD_REACT * (0.5 + 0.5 * pl.policy.skill)
		var d: float = JsMath.hypot(a.gx - p.gx, a.gy - p.gy)
		if _trick_reacts[a] and d < Config.COMBAT.TRICK.PILOT_RANGE and nearest != a:
			nearest = a
			nd = d
			break
	# Bagnaskiz's toll under way (if it saw it: skill): go for him and bark or strike before the take is over.
	# Decided once per toll: the dice are thrown only while one is on.
	for a: Actor in active:
		var tl: Toll.TollState = a.foe.toll
		if tl == null or tl.phase == "ready":
			_toll_reacts.erase(a)
			continue
		if not _toll_reacts.has(a):
			_toll_reacts[a] = pl.random() < Config.COMBAT.PILOT.GUARD_REACT * (0.5 + 0.5 * pl.policy.skill)
		var d: float = JsMath.hypot(a.gx - p.gx, a.gy - p.gy)
		if _toll_reacts[a] and d < Config.COMBAT.TOLL.PILOT_RANGE and nearest != a:
			nearest = a
			nd = d
			break
	if nearest != null and not guard:
		var reach: float = Config.COMBAT.SWORD.RANGE * 0.9 if knight else Config.COMBAT.BARK.RADIUS * 0.8
		# Against a foe who parries, strike only when he is open.
		var fight_def: Variant = _def.get("fight")
		var open: bool = not (fight_def != null and _truthy(fight_def.get("parry"))) or CombatRules.is_open(nearest.foe)
		if nd <= reach and (not knight or open):
			pl.every(ctx, "fight-hit", Config.COMBAT.PILOT.STRIKE_EVERY, "strike" if knight else "bark")
	var chasing: bool = c.routed < c.need and nearest != null
	return PilotFight.new(SvProjection.Vec2.new(nearest.gx, nearest.gy) if chasing else null, guard, dodge)


## Autopilot: which way out of a cut-off's lane, chosen once per run: his own side if there is ground for it, else
## (only if he stands where the run would reach him) across the lane. Null: stay put (he is already beyond its reach,
## in the pilot's margin); `false` (the TS's undefined): no way out, and he is in reach: fight on as without the
## cut-off.
func _dodge_side(ctx: StoryScene, r: CutOff.Rush) -> Variant:
	var p: Zampano = ctx.player
	var own: SvProjection.Vec2 = CutOff.lane_side(r.lane, p.gx, p.gy)
	if _dodge_target(ctx, r, own) != null:
		return own
	var off: float = absf((p.gx - r.lane.from.x) * own.x + (p.gy - r.lane.from.y) * own.y)
	if off > Config.COMBAT.CUT_OFF.CONTACT:
		return null
	var other: SvProjection.Vec2 = SvProjection.Vec2.new(-own.x, -own.y)
	return other if _dodge_target(ctx, r, other) != null else false


## Where to step out of a cut-off's lane on side `out` (a unit vector across it): out from the lane's line, as far as
## PILOT_DODGE past its edge if the ground allows, else less (never a spot he is already beyond), and only a spot he
## can walk to straight (no wall between); null: no clear spot that way.
func _dodge_target(ctx: StoryScene, r: CutOff.Rush, out: SvProjection.Vec2) -> SvProjection.Vec2:
	var p: Zampano = ctx.player
	var u: CutOff.LaneDir = CutOff.lane_dir(r.lane)
	var along: float = (p.gx - r.lane.from.x) * u.x + (p.gy - r.lane.from.y) * u.y
	var foot: SvProjection.Vec2 = SvProjection.Vec2.new(r.lane.from.x + u.x * along, r.lane.from.y + u.y * along)
	var off: float = (p.gx - foot.x) * out.x + (p.gy - foot.y) * out.y
	for k: float in [1.0, 0.6, 0.3]:
		var d: float = Config.COMBAT.CUT_OFF.CONTACT + Config.COMBAT.CUT_OFF.BODY + Config.COMBAT.CUT_OFF.PILOT_DODGE * k
		if d <= off:
			break
		var q: SvProjection.Vec2 = SvProjection.Vec2.new(foot.x + out.x * d, foot.y + out.y * d)
		if CutOff.clear_way(ctx.world.map, SvProjection.Vec2.new(p.gx, p.gy), q):
			return q
	return null


func stop(ctx: StoryScene) -> void:
	if _forage != null:
		_forage.end(ctx)
	_combat.stop(ctx)
	ctx.set_controls(false)
	ctx.hud.hide_objective()
	ctx.hud.set_mode(null)
	ctx.player.speed_mul = 1
	ctx.player.no_run = false
	for e: PickupEntity in _pickups:
		if ctx.world != null:
			ctx.world.remove_entity(e)
	_pickups = []
	if ctx.world != null:
		ctx.world.remove_standing(_fire)
	# this.deco.destroy({ children: true })
	_free_node(_deco)
	_arrow.destroy()


## Godot-only: a walk built and never started (a script is built whole, and a restart builds it again) or one whose
## nodes outlive it keeps none: its drawings, made with it as the TS's are, are freed with it when no parent holds them
## (JS's collector took them; a Godot node is freed only by hand). A node queued for deletion by `stop` is left to that.
func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	for n: Variant in [_deco, _cones, _ring, _fire, _arrow]:
		if is_instance_valid(n) and (n as Node).get_parent() == null and not (n as Node).is_queued_for_deletion():
			(n as Node).free()


## PIXI's `destroy()`: out of its parent now, freed (with its children) at the end of the frame.
static func _free_node(n: Node) -> void:
	if not is_instance_valid(n):
		return
	var parent: Node = n.get_parent()
	if parent != null:
		parent.remove_child(n)
	n.queue_free()


## The TS's `walk(def)`: the dream walk step (story/steps/s.gd's `S.walk` is the factory the chapters call).
static func walk(def: Dictionary) -> Step:
	return WalkStep.new(def)
