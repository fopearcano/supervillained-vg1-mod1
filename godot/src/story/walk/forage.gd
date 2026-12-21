## Port of src/story/walk/forage.ts
## The dog's foraging in the story's walks: treats stay the collectible in the dream too (a dog
## dreaming of food). One layer per stage of a scene, made by the first walk on it and kept for the
## walks after, and for the stage visited again in the same scene (a treat eaten stays eaten; his
## piles stay where they fell):
## - the treats, laid as the Green Zone lays them (systems/green_zone/placement.gd) from where that
##   first walk starts, as many for the ground he can reach (systems/story/forage.gd treat_count),
##   eaten as he eats them there (TREAT: radius, eat clip, hop);
## - the Green Zone's digestion (systems/player/needs.gd): a warning, the hiding place pulsing (a
##   bush or tall grass, where a stage has some), the squat and the pile, with its stain. The meter
##   goes on from scene to scene (CampaignState.belly); no hunger, no pee, no score;
## - in the dream, the bullies in costume (ChapterDef.raiders) coming for the treats one at a
##   time: bark them off (STORY.RAIDER);
## - an errand's piece of the knight's kit (systems/campaign/kit.gd), hidden off the beaten track
##   and found by the nose (STORY.KIT).
## WalkStep drives it: `begin` when a walk starts, `update` every step, `barked`, `end`.
##
## (`class_name Forage`; the TS interfaces are inner classes: `ForageWalk` (its optional `kit` is "" when the walk
## hides none, `goal` null when it has none), `Advice` (pilotAdvice's `{ target, bark }`), `Raider`, `KitHold` (the TS's
## inline type of `kit`: `{ id, item, scented, follow, chase }`, `follow` null until decided) and `LeftStage` (its
## treats `{ x, y, phase }` and piles `{ x, y, age }` are Dictionaries with those keys). The TS module's WeakMaps and
## WeakSet keyed by the scene are the scene's own metadata (`LAYERS`: the Forage; `LEFT`: a Dictionary[String,
## LeftStage] by map key; `HIDE_TIPPED`: true), read with `has_meta` first. A RaiderDef is `CampaignTypes.RaiderDef`;
## the treats, piles and the kit piece are `Items.Treat`, `Items.PoopPile`, `Items.HiddenItem`; a Point an
## `SvProjection.Vec2`; a Raider's `skip` (a Set of treats) a Dictionary keyed by the treat; `fled` a float or null.
## The `fx` Container is a Node2D in the scene's `world_fx`; PIXI's `destroy({ children: true })` is a removal plus
## `queue_free`, and the `destroyed` check `is_instance_valid` and not queued. Renamed (GDScript names): the TS
## camelCase members are snake_case and the private ones `_`-prefixed (`treats` is `_treats`, `hideMarker`
## `_hide_marker`, `raidIn` `_raid_in`, `wispT` `_wisp_t`, `ateThing` `ate_thing`, `pilotAdvice` `pilot_advice`,
## `debugState` `debug_state`, `clearAround` `_clear_around`, `raiderDefs` `_raider_defs`, `hideKit` `_hide_kit`...);
## the TS's private `lay` is `_lay`, `leave` `_leave`; the private readonly `world` is `_world`, `seed` `_seed`.
##
## Godot-only: what a stage left holds is read from the doubles the layer laid its treats and dropped its piles at,
## kept beside them (`_treat_marks`, `_pile_marks`, a pile's age copied after each of its steps): the TS reads them off
## the Treat and PoopPile objects of the world it left, which Godot frees with that world (World.destroy queue_frees
## its root). The values are the same doubles (a treat and a pile never move; a pile's age changes only in its
## `step`). The layer's fx node, if the scene took it out of its `world_fx` (a stage changed) and no walk left the stage
## since, is freed with the layer (NOTIFICATION_PREDELETE), as JS's collector would drop it.)
class_name Forage
extends RefCounted


## What a walk tells the forage when it starts (story/walk/walk_step.gd).
class ForageWalk extends RefCounted:
	## The walk lays the treats on its stage if no walk has yet (false: 7.3's ride, 8.4's errand).
	var lay: bool
	## The walk's goal: no treat is laid within TREAT.ROUTE_END_GAP of it (null: none).
	var goal: SvProjection.Vec2
	## Where the walk's things lie: no treat within STORY.FORAGE.PICKUP_CLEAR of one.
	var things: Array[SvProjection.Vec2]
	## The piece of the knight's kit this walk's stage hides (a dream errand's; "" none).
	var kit: String
	## Bullies in costume may come for the treats in this walk (the level names them).
	var raiders: bool
	## Godot-only, opt-in (the walk's `treatArcs`; 1.3's escape): points the scene reserves for treats on the walk that
	## lays the stage. Each legal one (see `_reserve`) takes one of the stage's own treats and the rest are laid as
	## before, clear of them; empty (every other walk) changes nothing.
	var arcs: Array[SvProjection.Vec2]
	## Godot-only, opt-in (the walk's `treatClear`; 3.4's stealth walks, SV-Bowl prompt 04): the treats lying within `clear_radius`
	## of any of these points are removed when the walk starts, so that none lies on the way he must keep quiet on. Empty
	## (every other walk) changes nothing.
	var clear_at: Array[SvProjection.Vec2]
	var clear_radius: float

	func _init(p_lay: bool, p_goal: SvProjection.Vec2, p_things: Array[SvProjection.Vec2], p_kit: String,
			p_raiders: bool, p_arcs: Array[SvProjection.Vec2] = [], p_clear_at: Array[SvProjection.Vec2] = [],
			p_clear_radius: float = 0.0) -> void:
		lay = p_lay
		goal = p_goal
		things = p_things
		kit = p_kit
		raiders = p_raiders
		arcs = p_arcs
		clear_at = p_clear_at
		clear_radius = p_clear_radius


## The autopilot's advice (the TS's `{ target: Point | null; bark: boolean }`).
class Advice extends RefCounted:
	var target: SvProjection.Vec2
	var bark: bool

	func _init(p_target: SvProjection.Vec2, p_bark: bool) -> void:
		target = p_target
		bark = p_bark


## A bully in costume at the treats (an actor of the scene while he is on the stage).
class Raider extends RefCounted:
	var def: CampaignTypes.RaiderDef
	var actor: Actor
	## Where he came in: he runs back there when he is barked off.
	var home: SvProjection.Vec2
	var target: Items.Treat
	## The nearest he has been to his target, and the seconds since he got nearer.
	var best: float
	var held: float
	## Treats he gave up on (he could not get nearer): the keys.
	var skip: Dictionary[Items.Treat, bool]
	var barks: float
	var jeer: float
	var line: int
	## Barked off: seconds he has been running (null: not barked off).
	var fled: Variant

	func _init(p_def: CampaignTypes.RaiderDef, p_actor: Actor, p_home: SvProjection.Vec2, p_target: Items.Treat,
			p_best: float, p_held: float, p_skip: Dictionary[Items.Treat, bool], p_barks: float, p_jeer: float,
			p_line: int, p_fled: Variant) -> void:
		def = p_def
		actor = p_actor
		home = p_home
		target = p_target
		best = p_best
		held = p_held
		skip = p_skip
		barks = p_barks
		jeer = p_jeer
		line = p_line
		fled = p_fled


## The stage's kit piece while it lies there (the TS's `{ id, item, scented, follow, chase }`).
class KitHold extends RefCounted:
	var id: String
	var item: Items.HiddenItem
	var scented: bool
	## Whether the autopilot follows its scent: null until decided (once a piece).
	var follow: Variant
	var chase: float

	func _init(p_id: String, p_item: Items.HiddenItem, p_scented: bool, p_follow: Variant, p_chase: float) -> void:
		id = p_id
		item = p_item
		scented = p_scented
		follow = p_follow
		chase = p_chase


## What a stage the scene has left holds (by map key): a stage visited again is as he left it.
class LeftStage extends RefCounted:
	var laid: bool
	## `{ x, y, phase }` each.
	var treats: Array[Dictionary]
	## `{ x, y, age }` each.
	var piles: Array[Dictionary]

	func _init(p_laid: bool, p_treats: Array[Dictionary], p_piles: Array[Dictionary]) -> void:
		laid = p_laid
		treats = p_treats
		piles = p_piles


## The scene's forage layer, for the stage it is on now (made again when the stage changes): the TS's WeakMap `layers`.
const LAYERS: StringName = &"forage_layers"
## What a stage the scene has left holds (by map key): the TS's WeakMap `left`.
const LEFT: StringName = &"forage_left"
## Scenes where the hiding tip has been shown (once a scene): the TS's WeakSet `hideTipped`.
const HIDE_TIPPED: StringName = &"forage_hide_tipped"

const RAIDER_NAME: String = "forage-raider"

var _treats: Array[Items.Treat] = []
var _piles: Array[Items.PoopPile] = []
var _digestion: Needs.Digestion = Needs.Digestion.new()
## The bubble and the hiding rings, in the scene's fx layer (over the props and characters).
var _fx: Node2D = Node2D.new()
var _bubble: DigestionBubble = DigestionBubble.new()
var _hide_marker: HideMarker = HideMarker.new()
var _hide_spot: SvProjection.Vec2 = null
var _laid: bool = false
var _walk: ForageWalk = null
var _kit: KitHold = null
var _raider: Raider = null
## Seconds before the next bully comes (INF: none in this walk).
var _raid_in: float = INF
var _raids: int = 0
var _seed: float
var _rng: Rng
var _map_key: String
var _wisp_t: float = 0.0
var _world: World
## Godot-only: each treat's `{ x, y, phase }` and each pile's `{ x, y, age }`, beside `_treats` and `_piles` (the
## header says why).
var _treat_marks: Array[Dictionary] = []
var _pile_marks: Array[Dictionary] = []


## The scene's layer for its stage now, made if there is none yet (null without a stage).
static func of(ctx: StoryScene) -> Forage:
	var world: World = ctx.world
	if world == null:
		return null
	var f: Forage = ctx.get_meta(LAYERS) if ctx.has_meta(LAYERS) else null
	if f != null and f._world != world:
		f._leave(ctx)
		f = null
	if f == null:
		f = Forage.new(ctx, world)
		ctx.set_meta(LAYERS, f)
	return f


## The scene's layer for its stage now, if a walk made one.
static func peek(ctx: StoryScene) -> Forage:
	var f: Forage = ctx.get_meta(LAYERS) if ctx.has_meta(LAYERS) else null
	return f if f != null and f._world == ctx.world else null


func _init(ctx: StoryScene, p_world: World) -> void:
	_world = p_world
	_map_key = ctx.map_key
	_seed = ForageRules.forage_seed(ctx.sub.id, _map_key)
	_rng = Rng.new(float(JsMath.i32(_seed) ^ 0x5eed))
	_digestion.meter = ctx.state["belly"]["digestion"]
	# A stage the scene comes back to: what was left on it, nothing laid again.
	var stages: Dictionary = ctx.get_meta(LEFT) if ctx.has_meta(LEFT) else {}
	var was: LeftStage = stages.get(_map_key)
	if was != null:
		_laid = was.laid
		for q: Dictionary in was.treats:
			_add_treat(q["x"], q["y"], q["phase"])
		for q: Dictionary in was.piles:
			# Its stain spreads on from where it had got to (the next tick stamps it at that size).
			var pile: Items.PoopPile = Items.drop_pile(p_world, q["x"], q["y"])
			pile.age = q["age"]
			_piles.push_back(pile)
			_pile_marks.push_back({"x": float(q["x"]), "y": float(q["y"]), "age": pile.age})
	_bubble.ground = p_world.curve
	_hide_marker.ground = p_world.curve
	_fx.add_child(_hide_marker)
	_fx.add_child(_bubble)
	_fx.visible = false
	ctx.world_fx.add_child(_fx)


## The digestion warning: seconds left, 0 when the poop is due, -1 when there is none.
var warning: float:
	get:
		return _digestion.warning_left if _digestion.warning else (0.0 if _digestion.due else -1.0)


## Godot-only (SV-Bowl prompt 10, 7.8's page turn): nothing lying within `radius` of `at` on the scene's stage now, so that a decision
## is made on bare ground (the treats of an earlier walk go with the page). No layer made yet, no effect.
static func clear_near(ctx: StoryScene, at: SvProjection.Vec2, radius: float) -> void:
	var f: Forage = Forage.peek(ctx)
	if f == null:
		return
	f._clear_near(ForageWalk.new(false, null, [] as Array[SvProjection.Vec2], "", false, [] as Array[SvProjection.Vec2],
		[at] as Array[SvProjection.Vec2], radius))


## A walk starts on this stage: the treats laid (the first walk) or cleared off its things, its kit piece hidden.
func begin(ctx: StoryScene, walk: ForageWalk) -> void:
	_walk = walk
	if not _laid and walk.lay:
		_laid = true
		_lay(ctx, walk)
	else:
		_clear_around(walk)
	if not walk.clear_at.is_empty():
		_clear_near(walk)
	if walk.kit != "":
		_hide_kit(ctx, walk)
	_raid_in = Config.STORY.RAIDER.AFTER if walk.raiders and not _raider_defs(ctx).is_empty() else INF
	_fx.visible = true


## The walk is over: the bully goes, the bubble and the rings with him; the treats and piles stay.
func end(ctx: StoryScene) -> void:
	_walk = null
	if _raider != null:
		ctx.remove_actor(RAIDER_NAME)
	_raider = null
	_raid_in = INF
	_fx.visible = false


## One step of a walk. `squat`: the walk lets the warning run and him squat (not while his nerve
## is held, a pace walk).
func update(dt: float, ctx: StoryScene, squat: bool) -> void:
	var p: Zampano = ctx.player
	var map: GameMap = _world.map
	# On horseback, or with a sack in his mouth (7.9), he cannot eat, nor squat.
	var busy: bool = p.mounted or CarrySteps.mouth_full(ctx)
	if not busy:
		for k: int in range(_treats.size() - 1, -1, -1):
			var t: Items.Treat = _treats[k]
			if JsMath.hypot(t.gx - p.gx, t.gy - p.gy) > Config.TREAT.PICKUP_RADIUS:
				continue
			_remove_treat(t)
			ctx.game.audio.play("treat")
			ForageFx.treat_fx(ctx.popups, ctx.particles, t.gx, t.gy)
			_digest(ctx)
	# As in the Green Zone: the warning waits while he cannot move, and the poop comes when he is free.
	var can: bool = squat and not busy
	# A warning the last stage or scene left running (only the meter is kept) starts again, once
	# he can squat (not on horseback, nor in a walk that holds his nerve).
	if can and p.controllable and _digestion.resume() == "warning":
		_warned(ctx)
	_digestion.update(dt if can and p.controllable else 0.0)
	if _digestion.due and can and p.state == "free":
		_poop(ctx)
	for k: int in range(_piles.size() - 1, -1, -1):
		var pile: Items.PoopPile = _piles[k]
		var stays: bool = pile.step(dt, map)
		_pile_marks[k]["age"] = pile.age
		if stays:
			continue
		_piles.remove_at(k)
		_pile_marks.remove_at(k)
		_world.remove_entity(pile)
	_update_raider(dt, ctx)
	_update_kit(dt, ctx)
	_hide_marker.update(dt, _hide_spot, warning > 0)
	_bubble.update(warning, p, ctx.time)


## A treat he ate as one of a walk's things (8.4's errand gathers them): the digestion and the
## count, as for one lying on the stage (the walk plays its own sound and sparkle).
func ate_thing(ctx: StoryScene) -> void:
	_digest(ctx)


## A bark happened (BARK, or the action button barking): a bully near enough counts it.
func barked(ctx: StoryScene) -> void:
	var r: Raider = _raider
	if r == null or r.fled != null:
		return
	var a: Actor = r.actor
	var p: Zampano = ctx.player
	if JsMath.hypot(a.gx - p.gx, a.gy - p.gy) > Config.STORY.RAIDER.BARK_RADIUS:
		return
	r.barks += 1.0
	a.emote("hurt", 0.4)
	if r.barks < Config.STORY.RAIDER.BARKS:
		return
	# Off he runs, back where he came from; the treats are his no more.
	r.fled = 0.0
	r.target = null
	a.set_behavior({"kind": "goto", "to": r.home, "speed": Config.STORY.RAIDER.FLEE_SPEED, "run": true})
	ctx.say_over(a, "YELP!", Speakers.speaker_of(r.def.speaker)["color"])
	ctx.game.audio.play("flee")
	var belly: Dictionary = ctx.state["belly"]
	belly["shooed"] = float(belly["shooed"]) + 1.0
	ctx.notice("%s RUNS OFF!" % Speakers.speaker_of(r.def.speaker)["name"], Config.C.green)


## The autopilot, when the walk asks nothing more pressing: where to go (a bully at the treats,
## the hiding place in a warning, a knight's scent it chose to follow, a treat within reach), and
## whether to bark (a bully within BARK_REACH). Only places he can walk to straight.
func pilot_advice(ctx: StoryScene, pl: Autopilot) -> Advice:
	const F := Config.STORY.PILOT.FORAGE
	var p: Zampano = ctx.player
	var map: GameMap = _world.map
	var here: SvProjection.Vec2 = SvProjection.Vec2.new(p.gx, p.gy)
	var straight: Callable = func(q: SvProjection.Vec2) -> bool: return CutOff.clear_way(map, here, q)
	var r: Raider = _raider
	if r != null and r.fled == null:
		var a: Actor = r.actor
		var at: SvProjection.Vec2 = SvProjection.Vec2.new(a.gx, a.gy)
		var d: float = JsMath.hypot(a.gx - p.gx, a.gy - p.gy)
		if d <= F.BARK_REACH:
			return Advice.new(null, true)
		if d <= F.BARK_REACH * 3 and straight.call(at):
			return Advice.new(at, false)
	var busy: bool = p.mounted or CarrySteps.mouth_full(ctx)
	if warning > 0 and _hide_spot != null and not busy and straight.call(_hide_spot):
		return Advice.new(_hide_spot, false)
	var k: KitHold = _kit
	if k != null and k.scented:
		if k.follow == null:
			# Decided once a piece, by a hash (the pilot's own dice are the fights').
			var roll: float = Rng.hash2(float(Kit.KIT_IDS.find(k.id)), JsMath.round(pl.policy.skill * 100),
				float(pl.policy.seed_value) if pl.policy.seed_value != null else 1.0)
			k.follow = roll < F.KIT_FOLLOW * (0.5 + 0.5 * pl.policy.skill)
		if k.follow and k.chase < F.GIVE_UP:
			return Advice.new(SvProjection.Vec2.new(k.item.gx, k.item.gy), false)
	if busy:
		return Advice.new(null, false)
	var best: Items.Treat = null
	var bd: float = F.TREAT_REACH
	for t: Items.Treat in _treats:
		var d: float = JsMath.hypot(t.gx - p.gx, t.gy - p.gy)
		if d < bd and straight.call(SvProjection.Vec2.new(t.gx, t.gy)):
			bd = d
			best = t
	return Advice.new(SvProjection.Vec2.new(best.gx, best.gy) if best != null else null, false)


## The playtest's and the smoke's view: treats lying, piles, the bully, the kit piece.
func debug_state() -> Variant:
	return {
		"treats": float(_treats.size()),
		"piles": float(_piles.size()),
		"digestion": JsNumber.parse_decimal(JsMath.to_fixed(_digestion.meter, 1)),
		"warning": JsNumber.parse_decimal(JsMath.to_fixed(warning, 2)),
		"raider": {"who": _raider.def.who, "fled": _raider.fled != null} if _raider != null else null,
		"kit": {"id": _kit.id, "at": {"x": _kit.item.gx, "y": _kit.item.gy}} if _kit != null else null,
	}


# ------------------------------------------------------------------ treats and digestion

func _lay(ctx: StoryScene, walk: ForageWalk) -> void:
	var p: Zampano = ctx.player
	var map: GameMap = _world.map
	var from: Level.TilePoint = Level.TilePoint.new(floori(p.gx), floori(p.gy))
	var count: float = ForageRules.treat_count(ForageRules.reachable_tiles(map, from.i, from.j))
	if count == 0.0 or is_nan(count):
		return
	var ends: Array[SvProjection.Vec2] = [SvProjection.Vec2.new(p.gx, p.gy)]
	if walk.goal != null:
		ends.push_back(walk.goal)
	var things: Array[SvProjection.Vec2] = walk.things
	var reserved: Array[SvProjection.Vec2] = []
	if not walk.arcs.is_empty():
		# A scene's own arcs take their share of the stage's treats; the rest are laid as before, clear of them.
		reserved = _reserve(map, from, walk, int(count))
		things = walk.things.duplicate()
		things.append_array(reserved)
	var points: Array[SvProjection.Vec2] = []
	var rest: float = count - reserved.size()
	if rest > 0.0:
		points = Placement.place_treats(map, {"count": rest}, _seed,
			Placement.TreatRoute.new(from, ends, things, Config.STORY.FORAGE.PICKUP_CLEAR))
	var bob: Rng = Rng.new(_seed)
	for q: SvProjection.Vec2 in reserved:
		_add_treat(q.x, q.y, bob.next() * 6)
	for q: SvProjection.Vec2 in points:
		_add_treat(q.x, q.y, bob.next() * 6)


## The walk's `arcs` that can hold a treat, in their order, at most `limit` of them: dry ground the dog can reach from
## `from`, no prop on its tile, the clearance round it free (the stage's own rule), not near the goal (an exit's
## clearance), nor within PICKUP_CLEAR of a thing of the walk, nor within a pickup radius of an arc point kept before it.
func _reserve(map: GameMap, from: Level.TilePoint, walk: ForageWalk, limit: int) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	var reach: PackedInt32Array = map.bfs(from.i, from.j)
	var c: float = Config.TREAT.CLEARANCE
	var end2: float = Config.TREAT.ROUTE_END_GAP * Config.TREAT.ROUTE_END_GAP
	var clear2: float = Config.STORY.FORAGE.PICKUP_CLEAR * Config.STORY.FORAGE.PICKUP_CLEAR
	var kept_gap2: float = Config.TREAT.PICKUP_RADIUS * Config.TREAT.PICKUP_RADIUS
	for q: SvProjection.Vec2 in walk.arcs:
		if out.size() >= limit:
			break
		var i: int = floori(q.x)
		var j: int = floori(q.y)
		if not map.in_bounds(i, j) or reach[map.index(i, j)] < 0 or not map.is_walkable(i, j) \
				or map.ground_at(i, j) == Tiles.Ground.WATER or map.prop_at(i, j) != null:
			continue
		if map.circle_blocked(q.x, q.y, c):
			continue
		if walk.goal != null and (q.x - walk.goal.x) * (q.x - walk.goal.x) + (q.y - walk.goal.y) * (q.y - walk.goal.y) < end2:
			continue
		var near: bool = false
		for t: SvProjection.Vec2 in walk.things:
			if (q.x - t.x) * (q.x - t.x) + (q.y - t.y) * (q.y - t.y) < clear2:
				near = true
				break
		for k: SvProjection.Vec2 in out:
			if (q.x - k.x) * (q.x - k.x) + (q.y - k.y) * (q.y - k.y) < kept_gap2:
				near = true
				break
		if not near:
			out.append(q)
	return out


func _add_treat(x: float, y: float, phase: float) -> void:
	var t: Items.Treat = Items.Treat.new(x, y, phase)
	_treats.push_back(t)
	_treat_marks.push_back({"x": x, "y": y, "phase": phase})
	_world.add_entity(t)


## A later walk on the stage: nothing lying on its goal or on its things.
func _clear_around(walk: ForageWalk) -> void:
	var end2: float = Config.TREAT.ROUTE_END_GAP * Config.TREAT.ROUTE_END_GAP
	var clear2: float = Config.STORY.FORAGE.PICKUP_CLEAR * Config.STORY.FORAGE.PICKUP_CLEAR
	var near: Callable = func(t: Items.Treat, q: SvProjection.Vec2, r2: float) -> bool:
		return (t.gx - q.x) * (t.gx - q.x) + (t.gy - q.y) * (t.gy - q.y) < r2
	for t: Items.Treat in _treats.duplicate():
		# (walk.goal && near(t, walk.goal, end2)) || walk.things.some((q) => near(t, q, clear2))
		var hit: bool = walk.goal != null and near.call(t, walk.goal, end2)
		if not hit:
			for q: SvProjection.Vec2 in walk.things:
				if near.call(t, q, clear2):
					hit = true
					break
		if hit:
			_remove_treat(t)


## Godot-only (the walk's `treatClear`): nothing lying within the walk's clear radius of the points it names.
func _clear_near(walk: ForageWalk) -> void:
	var r2: float = walk.clear_radius * walk.clear_radius
	for t: Items.Treat in _treats.duplicate():
		for q: SvProjection.Vec2 in walk.clear_at:
			if (t.gx - q.x) * (t.gx - q.x) + (t.gy - q.y) * (t.gy - q.y) < r2:
				_remove_treat(t)
				break


func _remove_treat(t: Items.Treat) -> void:
	var k: int = _treats.find(t)
	if k < 0:
		return
	_treats.remove_at(k)
	_treat_marks.remove_at(k)
	_world.remove_entity(t)


## He ate one: the clip and the hop, the meter, the count (the Green Zone's Rules.checkTreats, without hunger or score).
func _digest(ctx: StoryScene) -> void:
	var p: Zampano = ctx.player
	var belly: Dictionary = ctx.state["belly"]
	belly["treats"] = float(belly["treats"]) + 1.0
	if p.state == "free":
		p.start_action("eat", Config.TREAT.EAT_TIME)
	p.bump(Config.TREAT.EAT_BUMP)
	if _digestion.add(Config.TREAT.DIGESTION) == "warning":
		_warned(ctx)
	belly["digestion"] = _digestion.meter


## The warning starts: the nearest bush or tall grass pulses (the first time a scene, the tip).
func _warned(ctx: StoryScene) -> void:
	var p: Zampano = ctx.player
	ctx.game.audio.play("warning")
	_hide_spot = HideSpot.nearest_hide_spot(_world.map, p.gx, p.gy, Config.DIGESTION.HIDE_SEARCH)
	if _hide_spot != null and not ctx.has_meta(HIDE_TIPPED):
		ctx.set_meta(HIDE_TIPPED, true)
		ctx.notice("POOP IN A BUSH!", Config.C.hotPink)


## The Green Zone's Rules.doPoop: the pile just behind him, its stain, the squat.
func _poop(ctx: StoryScene) -> void:
	var p: Zampano = ctx.player
	var v: SvProjection.Vec2 = Needs.poop_offset(p.vx, p.vy)
	var pile: Items.PoopPile = Items.drop_pile(_world, p.gx + v.x, p.gy + v.y)
	_piles.push_back(pile)
	_pile_marks.push_back({"x": p.gx + v.x, "y": p.gy + v.y, "age": pile.age})
	p.start_action("poop", Config.DIGESTION.SQUAT_TIME)
	p.bump(Config.DIGESTION.SQUAT_BUMP)
	var belly: Dictionary = ctx.state["belly"]
	belly["poops"] = float(belly["poops"]) + 1.0
	_hide_spot = null
	var next: String = _digestion.done()
	belly["digestion"] = _digestion.meter
	ctx.game.audio.play("poop")
	ForageFx.poop_fx(ctx.popups, ctx.particles, pile.gx, pile.gy, pile.surface)
	ctx.shake(Config.FX.SHAKE_POOP)
	if next == "warning":
		_warned(ctx)


# ------------------------------------------------------------------ the bullies at the treats

## The level's bullies, without any whose figure is already on the stage (one Jack at a time).
func _raider_defs(ctx: StoryScene) -> Array[CampaignTypes.RaiderDef]:
	var on: Dictionary[String, bool] = {}
	var actors: Dictionary[String, Actor] = ctx.actors
	for actor_name: String in actors:
		var a: Actor = actors[actor_name]
		if actor_name != RAIDER_NAME and a.animator != null:
			on[a.animator.key] = true
	var out: Array[CampaignTypes.RaiderDef] = []
	var raiders: Array = ctx.chapter.raiders if ctx.chapter.raiders != null else []
	for d: CampaignTypes.RaiderDef in raiders:
		if not on.has(str(ctx.dress(d.who))):
			out.push_back(d)
	return out


func _update_raider(dt: float, ctx: StoryScene) -> void:
	const R := Config.STORY.RAIDER
	var r: Raider = _raider
	if r == null:
		if _walk == null or not _walk.raiders:
			return
		_raid_in -= dt
		if _raid_in > 0:
			return
		_raid_in = R.AGAIN
		if _treats.size() >= R.MIN_TREATS:
			_raid(ctx)
		return
	var a: Actor = r.actor
	if r.fled != null:
		r.fled = float(r.fled) + dt
		# His last moments fade him out (`fade`: the world draws an entity's alpha from it).
		a.fade = JsMath.max(0, JsMath.min(1, (R.FLEE_TIME - float(r.fled)) / R.FADE))
		if float(r.fled) >= R.FLEE_TIME:
			_dismiss(ctx)
		return
	if r.target == null or not _treats.has(r.target):
		_aim(r, ctx)
	if r.target == null or _treats.size() < R.MIN_TREATS:
		# Nothing left he can get at: he goes, and comes back later.
		r.fled = 0.0
		a.set_behavior({"kind": "goto", "to": r.home, "speed": R.SPEED})
		return
	var t: Items.Treat = r.target
	var d: float = JsMath.hypot(t.gx - a.gx, t.gy - a.gy)
	if d <= R.REACH:
		_remove_treat(t)
		a.play_action("eat", R.EAT_TIME)
		r.target = null
	elif d < r.best - 0.1:
		r.best = d
		r.held = 0.0
	else:
		r.held += dt
		if r.held > R.STUCK:
			r.skip[t] = true
			r.target = null
	r.jeer -= dt
	if r.jeer <= 0 and not r.def.lines.is_empty():
		r.jeer = R.JEER_EVERY
		var line: String = r.def.lines[r.line % r.def.lines.size()]
		r.line += 1
		ctx.say_over(a, line, Speakers.speaker_of(r.def.speaker)["color"])


## His next treat: one of those nearest Zampano he can walk to straight, or else his own nearest.
func _aim(r: Raider, ctx: StoryScene) -> void:
	var map: GameMap = _world.map
	var a: Actor = r.actor
	var p: Zampano = ctx.player
	var open: Array[Items.Treat] = []
	for t: Items.Treat in _treats:
		if not r.skip.has(t):
			open.push_back(t)
	var here: SvProjection.Vec2 = SvProjection.Vec2.new(a.gx, a.gy)
	var lying: Array[SvProjection.Vec2] = []
	for t: Items.Treat in open:
		lying.push_back(SvProjection.Vec2.new(t.gx, t.gy))
	var k: int = ForageRules.raider_target(map, here, lying, SvProjection.Vec2.new(p.gx, p.gy))
	if k < 0:
		k = ForageRules.raider_target(map, here, lying)
	r.target = open[k] if k >= 0 else null
	r.best = INF
	r.held = 0.0
	if r.target != null:
		a.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(r.target.gx, r.target.gy),
			"speed": Config.STORY.RAIDER.SPEED})


## A bully comes in, SPAWN tiles away, where a treat lies in a straight line from him.
func _raid(ctx: StoryScene) -> void:
	var defs: Array[CampaignTypes.RaiderDef] = _raider_defs(ctx)
	if defs.is_empty():
		return
	var def: CampaignTypes.RaiderDef = defs[_raids % defs.size()]
	var map: GameMap = _world.map
	var p: Zampano = ctx.player
	var near: float = Config.STORY.RAIDER.SPAWN[0]
	var far: float = Config.STORY.RAIDER.SPAWN[1]
	var reach: PackedInt32Array = map.bfs(floori(p.gx), floori(p.gy))
	var spots: Array[SvProjection.Vec2] = []
	for j: int in map.height:
		for i: int in map.width:
			if reach[map.index(i, j)] < 0 or not map.is_walkable(i, j) or map.prop_at(i, j) != null:
				continue
			var x: float = i + 0.5
			var y: float = j + 0.5
			var d: float = JsMath.hypot(x - p.gx, y - p.gy)
			if d < near or d > far or map.circle_blocked(x, y, Config.STORY.SPOT_ROOM + 0.3):
				continue
			spots.push_back(SvProjection.Vec2.new(x, y))
	# He comes in where a straight line takes him to the treats under Zampano's nose (else to any).
	var lying: Array[SvProjection.Vec2] = []
	for t: Items.Treat in _treats:
		lying.push_back(SvProjection.Vec2.new(t.gx, t.gy))
	var here: SvProjection.Vec2 = SvProjection.Vec2.new(p.gx, p.gy)
	var at: SvProjection.Vec2 = null
	var fallback: SvProjection.Vec2 = null
	var tries: int = 0
	while tries < 12 and not spots.is_empty() and at == null:
		var q: SvProjection.Vec2 = spots.pop_at(int(_rng.int_in(0, spots.size() - 1)))
		if ForageRules.raider_target(map, q, lying, here) >= 0:
			at = q
		elif fallback == null and ForageRules.raider_target(map, q, lying) >= 0:
			fallback = q
		tries += 1
	if at == null:
		at = fallback
	if at != null:
		_raids += 1
		var actor: Actor = ctx.add_actor(RAIDER_NAME, def.who, at)
		var r: Raider = Raider.new(def, actor, at, null, INF, 0.0, {}, 0.0, 0.0, 0, null)
		_raider = r
		_aim(r, ctx)
		var s: SvProjection.Vec2 = SvProjection.grid_to_screen(at.x, at.y)
		ctx.particles.burst(s.x, s.y - 8, {"count": 8, "textures": ["pixel"], "colors": [0xd8d4c8, 0xa8a49a],
			"speed": [15, 35], "life": [0.3, 0.6], "drag": 2})
		ctx.notice("%s IS AT YOUR TREATS: BARK!" % Speakers.speaker_of(def.speaker)["name"], Config.C.orange)


func _dismiss(ctx: StoryScene) -> void:
	if _raider != null:
		ctx.remove_actor(RAIDER_NAME)
	_raider = null
	_raid_in = Config.STORY.RAIDER.AGAIN


# ------------------------------------------------------------------ the knight's kit

## The stage's piece, hidden off the beaten track (not if he already has it: a replay).
func _hide_kit(ctx: StoryScene, walk: ForageWalk) -> void:
	var id: String = walk.kit
	if _kit != null or Kit.has_piece(ctx.state, id):
		return
	var p: Zampano = ctx.player
	var map: GameMap = _world.map
	var avoid: Array[SvProjection.Vec2] = [SvProjection.Vec2.new(p.gx, p.gy)]
	avoid.append_array(walk.things)
	if walk.goal != null:
		avoid.push_back(walk.goal)
	var at: SvProjection.Vec2 = ForageRules.kit_hideout(map, Level.TilePoint.new(floori(p.gx), floori(p.gy)), avoid,
		float(JsMath.i32(_seed) ^ (Kit.KIT_IDS.find(id) + 1)))
	if at == null:
		return
	var item: Items.HiddenItem = Items.HiddenItem.new(Kit.kit_piece(id).sprite, at.x, at.y)
	_world.add_entity(item)
	_kit = KitHold.new(id, item, false, null, 0.0)
	# Nothing else lies on it.
	for t: Items.Treat in _treats.duplicate():
		if JsMath.hypot(t.gx - at.x, t.gy - at.y) < 1:
			_remove_treat(t)


func _update_kit(dt: float, ctx: StoryScene) -> void:
	var k: KitHold = _kit
	if k == null:
		return
	const K := Config.STORY.KIT
	var p: Zampano = ctx.player
	var it: Items.HiddenItem = k.item
	var d: float = JsMath.hypot(it.gx - p.gx, it.gy - p.gy)
	it.reveal = d <= K.SHOW
	if d <= K.SCENT:
		if not k.scented:
			k.scented = true
			if p.state == "free":
				p.start_action("sniff", 0.6)
			ctx.notice("A SCENT... SOMETHING OF A KNIGHT", Config.C.yellow)
		if k.follow:
			k.chase += dt
		# The scent rises from where it lies: a pale wisp now and then.
		_wisp_t -= dt
		if _wisp_t <= 0:
			_wisp_t = K.WISP_EVERY
			var s: SvProjection.Vec2 = SvProjection.grid_to_screen(it.gx, it.gy)
			ctx.particles.burst(s.x, s.y - 4, {"count": 1, "textures": ["pixel"], "colors": [0xfff4b0, 0xffffff],
				"speed": [6, 14], "life": [0.8, 1.2], "angle": [-PI * 0.6, -PI * 0.4], "drag": 0.5})
	if d > K.RADIUS:
		return
	# His.
	var piece: Kit.KitPiece = Kit.kit_piece(k.id)
	_world.remove_entity(it)
	_kit = null
	if not Kit.find_piece(ctx.state, k.id):
		return
	ctx.game.audio.play("star")
	# Close up, the count in its caption (a notice would print over it).
	var n: int = (ctx.state["kit"]["found"] as Array).size()
	ctx.showcase.show_sprite(piece.sprite, "THE KNIGHT'S KIT: %s (%d/%d)" % [piece.name, n, Kit.KIT_IDS.size()])
	# Whole: said as the close-up ends.
	if Kit.kit_complete(ctx.state["kit"]):
		ctx.notice("THE KNIGHT'S KIT IS WHOLE", Config.C.green, Config.STORY.SHOWCASE.SECONDS)
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(it.gx, it.gy)
	ctx.particles.burst(s.x, s.y - 10, {"count": 12, "textures": ["sparkle", "pixel"],
		"colors": [0xffffff, 0xffe23a, 0xe8c040], "speed": [30, 70], "life": [0.4, 0.8], "drag": 3})


## The scene moves to another stage: what is left here is kept for a visit again, the fx go.
func _leave(ctx: StoryScene) -> void:
	var stages: Dictionary = ctx.get_meta(LEFT) if ctx.has_meta(LEFT) else {}
	if not ctx.has_meta(LEFT):
		ctx.set_meta(LEFT, stages)
	var treats: Array[Dictionary] = []
	for q: Dictionary in _treat_marks:
		treats.push_back({"x": q["x"], "y": q["y"], "phase": q["phase"]})
	var piles: Array[Dictionary] = []
	for q: Dictionary in _pile_marks:
		piles.push_back({"x": q["x"], "y": q["y"], "age": q["age"]})
	stages[_map_key] = LeftStage.new(_laid, treats, piles)
	if is_instance_valid(_fx) and not _fx.is_queued_for_deletion():
		var parent: Node = _fx.get_parent()
		if parent != null:
			parent.remove_child(_fx)
		_fx.queue_free()


func _notification(what: int) -> void:
	if what != NOTIFICATION_PREDELETE:
		return
	# Godot-only: the fx node the scene took out of its world_fx (a stage changed) and nothing freed (header).
	if is_instance_valid(_fx) and _fx.get_parent() == null and not _fx.is_queued_for_deletion():
		_fx.free()
