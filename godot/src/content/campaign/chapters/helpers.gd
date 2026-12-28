## Port of src/content/campaign/chapters/helpers.ts
## Small helpers shared by the chapter scripts.
##
## Godot (the design note of phase 08): `class_name Helpers`. The TS's variadic `at(ctx, ...markers)` takes an Array;
## a Behavior, a FollowOptions, a Gap and a LullOptions are Dictionaries with the TS's keys; a hook a Callable with the
## TS's parameters (the walk calls `pilot` with (ctx, w, pilot), `onReset` and `caughtBack` with (ctx, w), `onUpdate`
## with (ctx, w, dt), `onAction` with (ctx, w)). The TS's closures over `let`s are small RefCounted scopes their lambdas
## capture (godot/CLAUDE.md, rule 7): `FollowState` (followLeader), `LullState` (lullWalk), `GapState` (blockGap),
## `SounderState` (sounder). `followLeader`, `lullWalk`, `blockGap` and `sounder` are helpers of the recording mode
## (story/steps/s.gd's header): each notes its call first; `followLeader` and `lullWalk` return `S.walk(...)` (the
## factory's step, or its token while recording), their options' keys in the TS literal's order. `lullWalk` draws its
## first phase while it is built (2.2, 3.3, 7.8 draw once), as the TS's `Math.random()` there.
class_name Helpers
extends RefCounted


static func at(ctx: StoryScene, markers: Array) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for m: Variant in markers:
		out.append(ctx.marker(m))
	return out


## Up and down between markers or grid points (a guard's beat).
static func patrol(ctx: StoryScene, markers: Array, speed: float = 1.4, pause: float = 0.8) -> Dictionary:
	return {"kind": "patrol", "points": Helpers.at(ctx, markers), "speed": speed, "pause": pause}


static func wander(ctx: StoryScene, center: String, radius: float, speed: float = 1) -> Dictionary:
	return {"kind": "wander", "center": ctx.marker(center), "radius": radius, "speed": speed}


static func near(ctx: StoryScene, actor_name: String, radius: float) -> bool:
	var a: Actor = ctx.actors.get(actor_name)
	if a == null:
		return false
	return JsMath.hypot(a.gx - ctx.player.gx, a.gy - ctx.player.gy) <= radius


static func dist_to(ctx: StoryScene, p: SvProjection.Vec2) -> float:
	return JsMath.hypot(p.x - ctx.player.gx, p.y - ctx.player.gy)


## Zampanò's bark (sound, animation, popup).
static func bark(ctx: StoryScene, text: String = "WOOF!") -> void:
	ctx.player.start_action("bark", 0.3)
	ctx.game.audio.play("bark")
	ctx.say(text, SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy))


# ------------------------------------------------------------------ following someone

## The ground a sighted actor can look over: his beat's points (a wanderer's centre, else where he stands) and how far
## beyond them.
static func _watcher_of(a: Actor) -> Follow.Watcher:
	var b: Dictionary = a.behavior
	var reach: float = a.sight.sight_range + Config.STORY.LEAD.SIGHT_MARGIN
	if b["kind"] == "patrol":
		var beat: Array[SvProjection.Vec2] = []
		for q: Variant in b["points"]:
			beat.append(q)
		return Follow.Watcher.new(beat, reach)
	if b["kind"] == "wander":
		return Follow.Watcher.new([b["center"]] as Array[SvProjection.Vec2], reach + float(b["radius"]))
	return Follow.Watcher.new([SvProjection.Vec2.new(a.gx, a.gy)] as Array[SvProjection.Vec2], reach)


## followLeader's closure state (the TS's `let`s and the turns' Map).
class FollowState extends RefCounted:
	## The FollowOptions.
	var o: Dictionary
	var planned: bool
	## The waypoints the leader walks to (the path's points, and the plan's checkpoints and gates); null until planned.
	var wps: Variant = null
	var idx: int = 0
	## Waypoint index the leader is walking to (-1: none, re-issue the order).
	var current: int = -1
	var waiting: bool = false
	## Where the leader stood when the walk began.
	var home: SvProjection.Vec2 = null
	## The guards (sighted actors) and the ground each looks over, when the walk began.
	var guards: Array[Actor] = []
	var watchers: Array[Follow.Watcher] = []
	## Per gate (waypoint index) and guard: his back, as the leader has seen it ("k:i" -> Follow.Turn).
	var turns: Dictionary = {}
	## After a put-back: the leader stands facing him until he comes within CLOSE.
	var held: bool = false
	## The gate the leader stands at: seconds waited there with the dog close (-1: not holding at one).
	var gate_wait: float = -1
	## Waypoints the leader has reached, the one he stands at included (its checkpoint passed, announced).
	var reached: int = 0
	## `waits`: the scene's time when the dog was left behind (INF: he is with him) and when the leader's name came up (-INF: it
	## is not up); the place he was last looked at, and whether he is hidden there.
	var left_at: float = INF
	var named_at: float = -INF
	var looked: SvProjection.Vec2 = null
	var hidden: bool = false

	func _init(p_o: Dictionary) -> void:
		o = p_o
		planned = WalkStep._truthy(o.get("checkpoints")) or WalkStep._truthy(o.get("waitForGuards"))


## He follows someone through the stage (his father into the study, Sbrimbrulon along the quay, the bread seller, the
## bolt of cloth, the Doge's banner). The leader waits whenever Zampanò falls behind; the walk ends when both have
## arrived. Caught and sent back (`caught: 'restart'`), the leader goes back too, so the one to follow is beside him
## again, not standing off-screen where he was caught: to where he started, or with `checkpoints` to the last
## checkpoint he passed. With `waitForGuards` he waits for a guard to turn his back before crossing his beat.
## (`o`: {objective, leader, path, speed?, onReach?: (ctx, index) -> void, action?, onAction?, pickups?, onUpdate?,
## caught?, caughtText?, noRun?, checkpoints?, waitForGuards?}; and, for 6.3's men: `stays` (ctx) -> bool, the leader stands
## while it says so (no end of the walk either); `pilot` (ctx, p), a hint that comes before following him; `pointer`.
## `waits`: the words that name him while he waits out of sight, PIERRE WAITS (`_waiting_pointer`); a `pointer` of the scene's
## own comes instead.)
static func follow_leader(o: Dictionary) -> Step:
	if S.is_recording():
		S.note("followLeader", [o])
	var st: FollowState = FollowState.new(o)
	var caught_back: Variant = null
	if WalkStep._truthy(o.get("checkpoints")):
		caught_back = func(_ctx: StoryScene, _w: WalkStep.WalkState) -> String:
			return ("BACK TO THE LAST CHECKPOINT" if st.wps != null and Follow.last_checkpoint(st.wps, st.reached) >= 0
				else "BACK TO WHERE YOU STARTED")
	var pilot: Callable = func(ctx: StoryScene, _w: WalkStep.WalkState, p: Autopilot) -> Variant:
		var own: Variant = o.get("pilot")
		var hint: Variant = own.call(ctx, p) if WalkStep._truthy(own) else null
		return hint if hint != null else Helpers._follow_pilot(st, ctx)
	var on_reset: Callable = func(ctx: StoryScene, _w: WalkStep.WalkState) -> void:
		Helpers._follow_reset(st, ctx)
	var on_update: Callable = func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
		Helpers._follow_update(st, ctx, w, dt)
	var walk: Dictionary = {
		"objective": o.get("objective"),
		"action": o.get("action"),
		"onAction": o.get("onAction"),
		"pickups": o.get("pickups"),
		"need": 0.0,
		"caught": o.get("caught"),
		"caughtText": o.get("caughtText"),
		"caughtBack": caught_back,
		"noRun": o.get("noRun"),
		"pilot": pilot,
		"onReset": on_reset,
		"onUpdate": on_update,
	}
	# Godot-only, opt-in (SV-Bowl prompt 04): the treats a scene reserves on the walk that lays the stage, and the ones it
	# clears from a stealth walk's way (story/walk/forage.gd); absent, the walk is as it was.
	for k: String in ["treatArcs", "treatClear", "pointer"]:
		if o.has(k):
			walk[k] = o[k]
	if o.has("waits") and not o.has("pointer"):
		walk["pointer"] = func(ctx: StoryScene, _w: WalkStep.WalkState) -> Variant: return Helpers._waiting_pointer(st, ctx)
	return S.walk(walk)


## The walk's pointer to the leader once he has stood waiting for NAMED_AFTER s (the dog further behind than WAIT_DISTANCE;
## what he said last is over by then) and cannot be seen: the arrow and his name while he is off the view; his name alone,
## above his head, where a house or a tree stands before him. It stays NAMED_FOR s at least, time to read it, though the dog
## is back sooner. null: none (he is in sight, or the dog is with him).
static func _waiting_pointer(st: FollowState, ctx: StoryScene) -> Variant:
	const L := Config.STORY.LEAD
	var a: Actor = ctx.actors.get(str(st.o["leader"]))
	if a == null:
		return null
	var left: bool = JsMath.hypot(a.gx - ctx.player.gx, a.gy - ctx.player.gy) > L.WAIT_DISTANCE
	st.left_at = JsMath.min(st.left_at, ctx.time) if left else INF
	var due: bool = ctx.time - st.left_at >= L.NAMED_AFTER or ctx.time - st.named_at < L.NAMED_FOR
	if not due or Helpers._leader_in_sight(st, ctx, a, left):
		st.named_at = -INF
		return null
	if st.named_at == -INF:
		st.named_at = ctx.time
	return {"at": SvProjection.Vec2.new(a.gx, a.gy), "label": st.o["waits"], "top": -a.cull_box.y}


## Whether the player sees the leader: enough of his figure (IN_SIGHT) in the view below the HUD, his feet out of it or not,
## and nothing tall standing before him (World.hides_spot: by their boxes, so he may still show beside a roof). That is looked
## at once for each place he waits at (`waits`; every tall thing of the stage is asked); the people move on.
static func _leader_in_sight(st: FollowState, ctx: StoryScene, a: Actor, waits: bool) -> bool:
	if waits and (st.looked == null or st.looked.x != a.gx or st.looked.y != a.gy):
		st.looked = SvProjection.Vec2.new(a.gx, a.gy)
		var people: Array[Entity] = []
		for e: Actor in ctx.actors.values():
			people.append(e)
		st.hidden = ctx.world.hides_spot(a.gx, a.gy, a.cull_box, people)
	if st.hidden:
		return false
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(a.gx, a.gy)
	var x: float = s.x - (ctx.world.camera.x - ctx.w / 2)
	var y: float = s.y + ctx.world.curve.drop_at(s.x, s.y) - (ctx.world.camera.y - ctx.h / 2)
	var b: Depth.Rect = a.cull_box
	return GoalPointer.share_in_play(Depth.Rect.new(x + b.x, y + b.y, b.w, b.h), ctx.w, ctx.h, ctx.hud.bottom) >= Config.STORY.LEAD.IN_SIGHT


static func _follow_plan(st: FollowState, ctx: StoryScene, a: Actor) -> Array[Follow.FollowWaypoint]:
	var o: Dictionary = st.o
	var points: Array[SvProjection.Vec2] = [SvProjection.Vec2.new(a.gx, a.gy)]
	for m: Variant in o["path"]:
		points.append(ctx.marker(m))
	if not st.planned:
		return Follow.plan_follow(points, Follow.FollowPlanOptions.new(0, 0, 1, [] as Array[Follow.Watcher], false))
	st.guards = []
	for g: Actor in ctx.actors.values():
		if g.sight != null and g != a:
			st.guards.append(g)
	st.watchers = []
	for g: Actor in st.guards:
		st.watchers.append(Helpers._watcher_of(g))
	var world: World = ctx.world
	# Room for both of them, and neither hidden behind a house, a wall or a tree (the people standing about now will
	# have moved on), nor drawn against a guard standing at his beat.
	var people: Array[Entity] = []
	for e: Actor in ctx.actors.values():
		people.append(e)
	var posts: Array = []
	for i: int in st.guards.size():
		for q: SvProjection.Vec2 in st.watchers[i].beat:
			posts.append([q, st.guards[i].cull_box])
	var leader_box: Depth.Rect = a.cull_box
	var fits: Callable = func(p: SvProjection.Vec2, who: String) -> bool:
		var box: Depth.Rect = leader_box if who == "leader" else Actor.CAST_BOX
		if world.map.circle_blocked(p.x, p.y, Config.STORY.SPOT_ROOM) or world.hides_spot(p.x, p.y, box, people):
			return false
		for g: Array in posts:
			if Follow.screen_overlap(p, box, g[0], g[1], Config.STORY.SPOT_HIDDEN):
				return false
		return true
	const L := Config.STORY.LEAD
	return Follow.plan_follow(points, Follow.FollowPlanOptions.new(
		L.CHECKPOINT_EVERY if WalkStep._truthy(o.get("checkpoints")) else 0.0, L.BEHIND, L.STEP, st.watchers,
		WalkStep._truthy(o.get("waitForGuards")), fits))


## The pilot: stay a step behind the leader (never on top of where he is going).
static func _follow_pilot(st: FollowState, ctx: StoryScene) -> Variant:
	var a: Actor = ctx.actors.get(str(st.o["leader"]))
	if a == null:
		return null
	var dx: float = ctx.player.gx - a.gx
	var dy: float = ctx.player.gy - a.gy
	var l: float = WalkStep._or1(JsMath.hypot(dx, dy))
	return {"target": SvProjection.Vec2.new(a.gx + (dx / l) * 1.1, a.gy + (dy / l) * 1.1), "hold": l < 1.6}


static func _follow_reset(st: FollowState, ctx: StoryScene) -> void:
	var a: Actor = ctx.actors.get(str(st.o["leader"]))
	if a == null or st.home == null:
		return
	var k: int = (Follow.last_checkpoint(st.wps, st.reached)
		if WalkStep._truthy(st.o.get("checkpoints")) and st.wps != null else -1)
	if k >= 0:
		# At the last checkpoint he passed (where no guard sees them), the dog behind him on his path.
		var cp: Follow.FollowWaypoint = st.wps[k]
		a.set_grid_position(cp.at.x, cp.at.y)
		ctx.player.set_grid_position(cp.back.x, cp.back.y)
		ctx.player.face(SvProjection.dir_from_grid_vector(cp.at.x - cp.back.x, cp.at.y - cp.back.y))
		ctx.world.snap_camera()
		st.idx = k
		st.reached = k + 1
	else:
		a.set_grid_position(st.home.x, st.home.y)
		st.idx = 0
		st.reached = 0
	a.set_behavior({"kind": "idle", "face": "player"})
	st.current = -1
	st.waiting = false
	st.held = st.planned
	st.gate_wait = -1
	# The guards turned while the card was up, unseen: a back turned now is not a fresh turn.
	st.turns.clear()


static func _follow_update(st: FollowState, ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
	var o: Dictionary = st.o
	const L := Config.STORY.LEAD
	var on_update: Variant = o.get("onUpdate")
	var a: Actor = ctx.actor(str(o["leader"]))
	if st.home == null:
		st.home = SvProjection.Vec2.new(a.gx, a.gy)
	if st.wps == null:
		st.wps = Helpers._follow_plan(st, ctx, a)
	var wps: Array[Follow.FollowWaypoint] = st.wps
	var d: float = JsMath.hypot(a.gx - ctx.player.gx, a.gy - ctx.player.gy)
	# The guards' backs, watched all along (a turn just before he reaches the gate counts).
	if WalkStep._truthy(o.get("waitForGuards")):
		for k: int in wps.size():
			var wp: Follow.FollowWaypoint = wps[k]
			if wp.gate == null:
				continue
			for i: int in wp.gate.watchers:
				var g: Actor = st.guards[i]
				var key: String = "%d:%d" % [k, i]
				st.turns[key] = Follow.next_turn(st.turns.get(key), Follow.back_turned(SvProjection.Vec2.new(g.gx, g.gy),
					g.facing, wp.gate.stretch, st.watchers[i].reach), dt)
	if st.held and d > L.CLOSE:
		if WalkStep._truthy(on_update):
			on_update.call(ctx, w, dt)
		return
	st.held = false
	var stays: Variant = o.get("stays")
	if WalkStep._truthy(stays) and bool(stays.call(ctx)):
		# He stands, whatever the dog does (and sets off again by the order a waiting leader is given).
		if not st.waiting:
			st.waiting = true
			st.current = -1
			a.set_behavior({"kind": "idle", "face": "player"})
		if WalkStep._truthy(on_update):
			on_update.call(ctx, w, dt)
		return
	if st.idx < wps.size():
		var wp: Follow.FollowWaypoint = wps[st.idx]
		var to: SvProjection.Vec2 = wp.at
		if d > L.WAIT_DISTANCE:
			if not st.waiting:
				st.waiting = true
				st.current = -1
				st.gate_wait = -1
				a.set_behavior({"kind": "idle", "face": "player"})
		else:
			st.waiting = false
			if st.current != st.idx:
				st.current = st.idx
				if wp.src != null:
					ctx.check_spot(to, "%s's path, point %d" % [o["leader"], int(wp.src) + 1])
				var speed: float = float(o["speed"]) if o.get("speed") != null else L.SPEED
				a.set_behavior({"kind": "goto", "to": to, "speed": speed * (L.CROSS_PACE if wp.hurry else 1.0)})
			elif a.arrived or JsMath.hypot(a.gx - to.x, a.gy - to.y) < 0.5:
				if st.idx >= st.reached:
					st.reached = st.idx + 1
					if WalkStep._truthy(o.get("checkpoints")) and wp.back != null:
						ctx.notice("CHECKPOINT", Config.C.green)
						ctx.game.audio.play("star")
				var gate: Follow.Gate = wp.gate if WalkStep._truthy(o.get("waitForGuards")) else null
				if gate != null:
					# At the edge of a guard's beat: looking at him, until his back has just turned and the dog is close.
					if st.gate_wait < 0:
						st.gate_wait = 0
						a.set_behavior({"kind": "idle"})
					var ts: Array[Follow.Turn] = []
					for i: int in gate.watchers:
						ts.append(st.turns.get("%d:%d" % [st.idx, i]))
					var at_gate: Follow.AtGate = Follow.at_gate(st.gate_wait, ts, d <= L.CLOSE, dt, L.FRESH, L.MAX_WAIT)
					if not at_gate.go:
						var g: Actor = st.guards[gate.watchers[0]]
						a.face_toward(g.gx, g.gy)
						st.gate_wait = at_gate.waited
						if WalkStep._truthy(on_update):
							on_update.call(ctx, w, dt)
						return
					st.gate_wait = -1
				if wp.src != null:
					var on_reach: Variant = o.get("onReach")
					if WalkStep._truthy(on_reach):
						on_reach.call(ctx, int(wp.src))
				st.idx += 1
	elif d < L.ARRIVE:
		w.complete = true
	if WalkStep._truthy(on_update):
		on_update.call(ctx, w, dt)


# ------------------------------------------------------------------ someone in the way

## blockGap's closure state: the time of the last bump.
class GapState extends RefCounted:
	## A gap someone stands in (grid box: x0 < gx < x1, y0 < gy < y1): {x0, x1, y0, y1}.
	var gap: Dictionary
	var last: float = -INF

	func _init(p_gap: Dictionary) -> void:
		gap = p_gap


## Someone standing in a gap on an east-west lane (Jack in a garden gate): while the player is inside the box he is put
## back out on the side he came in from and bounced away. Call it every frame; it returns true on a new bump, at most
## once every STORY.BUMP.EVERY seconds however long he keeps pushing, so a script reacts once per bump (a line, a
## count), not once per frame. Gives (ctx) -> bool.
static func block_gap(gap: Dictionary) -> Callable:
	if S.is_recording():
		S.note("blockGap", [gap])
	var st: GapState = GapState.new(gap)
	return func(ctx: StoryScene) -> bool: return Helpers._gap_bump(st, ctx)


static func _gap_bump(st: GapState, ctx: StoryScene) -> bool:
	var gap: Dictionary = st.gap
	var p: Zampano = ctx.player
	var x0: float = float(gap["x0"])
	var x1: float = float(gap["x1"])
	if p.gx <= x0 or p.gx >= x1 or p.gy <= float(gap["y0"]) or p.gy >= float(gap["y1"]):
		return false
	var west: bool = p.gx - x0 < x1 - p.gx
	p.gx = x0 if west else x1
	p.bounce(-1 if west else 1, 0)
	if ctx.time - st.last < Config.STORY.BUMP.EVERY:
		return false
	st.last = ctx.time
	return true


# ------------------------------------------------------------------ acting in a lull

## lullWalk's closure state.
class LullState extends RefCounted:
	## The LullOptions.
	var o: Dictionary
	var talking: bool = true
	var phase_t: float
	var phrase_t: float = 0
	var k: int = 0
	## Good acts so far (a count the TS keeps as a number: a float, as the design note's game numbers).
	var good: float = 0
	var used_this_lull: bool = false
	var range_tiles: float

	func _init(p_o: Dictionary) -> void:
		o = p_o

	## The place he must be heard from now (null: the walk has no `places`).
	func place() -> Variant:
		var all: Variant = o.get("places")
		return all[mini(int(good), all.size() - 1)] if all != null else null


## `rand(r)`: a draw in [r[0], r[1]).
static func _rand(r: Array) -> float:
	return float(r[0]) + SvRandom.random() * (float(r[1]) - float(r[0]))


static func _lull_source_at(st: LullState, ctx: StoryScene) -> SvProjection.Vec2:
	var source: Variant = st.o["source"]
	if source is String and ctx.actors.has(source):
		var a: Actor = ctx.actor(source)
		return SvProjection.Vec2.new(a.gx, a.gy)
	return ctx.marker(source)


static func _lull_stand_at(st: LullState, ctx: StoryScene) -> SvProjection.Vec2:
	var place: Variant = st.place()
	if place != null:
		return place["at"]
	return ctx.marker(st.o["stand"]) if WalkStep._truthy(st.o.get("stand")) else Helpers._lull_source_at(st, ctx)


## A voice (a preacher, trumpets, a looting crowd) fills the air, then pauses. Only what he does in the pause is heard
## (2.3, 3.3, 7.8: "the player learns to wait for another voice"). (`o`: {objective, action, source, noise, noiseColor?,
## noiseLabel?, need, stand?, range?, onGood: (ctx, w, count) -> void, drowned?, actText?, pilotActs?: (p) -> bool,
## onUpdate?, forage?, far? (the notice of a call made too far off), places?: [{at, label}...] (in place of `stand`: where each
## call that counts must be made, in turn; the arrow names it, and a ring as wide as `range` lies round it, filled in the pause)}.)
static func lull_walk(o: Dictionary) -> Step:
	if S.is_recording():
		S.note("lullWalk", [o])
	const L := Config.STORY.LULL
	var st: LullState = LullState.new(o)
	st.phase_t = Helpers._rand(L.TALK) * 0.6
	st.range_tiles = float(o["range"]) if o.get("range") != null else L.RANGE
	var pilot: Callable = func(ctx: StoryScene, w: WalkStep.WalkState, p: Autopilot) -> Variant:
		return Helpers._lull_pilot(st, ctx, w, p)
	var on_action: Callable = func(ctx: StoryScene, w: WalkStep.WalkState) -> void:
		Helpers._lull_action(st, ctx, w)
	var on_update: Callable = func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
		Helpers._lull_update(st, ctx, w, dt)
	var opts: Dictionary = {"objective": o.get("objective"), "action": o.get("action"), "need": 0.0}
	if o.get("forage") == false:
		opts["forage"] = false
	opts["pilot"] = pilot
	opts["onAction"] = on_action
	opts["onUpdate"] = on_update
	if o.get("places") != null:
		opts["pointer"] = func(_ctx: StoryScene, _w: WalkStep.WalkState) -> Variant:
			var place: Dictionary = st.place()
			return {"at": place["at"], "label": place["label"], "reach": st.range_tiles, "open": not st.talking}
	return S.walk(opts)


static func _lull_pilot(st: LullState, ctx: StoryScene, w: WalkStep.WalkState, p: Autopilot) -> Dictionary:
	var s: SvProjection.Vec2 = Helpers._lull_stand_at(st, ctx)
	var d: float = Helpers.dist_to(ctx, s)
	var pilot_acts: Variant = st.o.get("pilotActs")
	var acts: bool = bool(pilot_acts.call(p)) if WalkStep._truthy(pilot_acts) else true
	return {"target": s, "hold": d < st.range_tiles - 0.6,
		"act": acts and w.data.get("lull") == true and not st.used_this_lull and d < st.range_tiles - 0.4}


static func _lull_action(st: LullState, ctx: StoryScene, w: WalkStep.WalkState) -> void:
	var o: Dictionary = st.o
	if Helpers.dist_to(ctx, Helpers._lull_stand_at(st, ctx)) > st.range_tiles:
		Helpers.bark(ctx, "WOOF?")
		ctx.notice(str(o["far"]) if o.get("far") != null else "TOO FAR: NOBODY HEARS HIM", Config.C.orange)
		return
	Helpers.bark(ctx, str(o["actText"]) if o.get("actText") != null else "WOOF!")
	if st.talking:
		ctx.notice(str(o["drowned"]) if o.get("drowned") != null else "LOST UNDER THE NOISE. WAIT FOR A LULL", Config.C.orange)
		return
	if st.used_this_lull:
		return
	st.used_this_lull = true
	st.good += 1
	(o["onGood"] as Callable).call(ctx, w, st.good)


static func _lull_update(st: LullState, ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
	var o: Dictionary = st.o
	const L := Config.STORY.LULL
	st.phase_t -= dt
	if st.phase_t <= 0:
		st.talking = not st.talking
		st.used_this_lull = false
		st.phase_t = Helpers._rand(L.TALK if st.talking else L.QUIET)
		st.phrase_t = 0
	if st.talking:
		st.phrase_t -= dt
		if st.phrase_t <= 0:
			st.phrase_t = L.PHRASE_EVERY
			var noise: Array = o["noise"]
			var line: String = str(noise[st.k % noise.size()])
			st.k += 1
			ctx.say(line, Helpers._lull_source_at(st, ctx), str(o["noiseColor"]) if o.get("noiseColor") != null else Config.C.orange)
	w.data["lull"] = not st.talking
	if st.talking:
		ctx.hud.set_mode(StoryHud.Mode.new(str(o["noiseLabel"]) if o.get("noiseLabel") != null else "NOISE",
			JsMath.min(1, st.phase_t / float(L.TALK[1])), 0xff7a1f))
	else:
		ctx.hud.set_mode(StoryHud.Mode.new("A LULL: NOW!", JsMath.min(1, st.phase_t / float(L.QUIET[1])), 0x5ac8ff))
	ctx.hud.set_objective("%s (%s/%s)" % [o["objective"], JsJson.number_text(st.good),
		JsJson.number_text(float(o["need"]))])
	if st.good >= float(o["need"]):
		w.complete = true
	var on_update: Variant = o.get("onUpdate")
	if WalkStep._truthy(on_update):
		on_update.call(ctx, w, dt)


# ------------------------------------------------------------------ heard, not seen

## sounder's closure state.
class SounderState extends RefCounted:
	var t: float = 0


## A sound popping up at a (moving) place every STORY.HEAR_EVERY seconds: for hidden goals. Gives
## (ctx, where: Vec2, dt) -> void.
static func sounder(text: String, color: String = Config.C.cyan, every: float = Config.STORY.HEAR_EVERY) -> Callable:
	if S.is_recording():
		S.note("sounder", [text, color, every])
	var st: SounderState = SounderState.new()
	var sound: Callable = func(ctx: StoryScene, where: SvProjection.Vec2, dt: float) -> void:
		st.t -= dt
		if st.t > 0:
			return
		st.t = every
		ctx.say(text, where, color)
	return sound


# ------------------------------------------------------------------ objects on the stage

## A loose object on the stage (the red ball, the water bowl, a crate): returned so it can move. (`tint`: a 0xRRGGBB
## number, or null.)
static func place_object(ctx: StoryScene, key: String, where: Variant, tint: Variant = null, variant: int = 0) -> PropEntity:
	var p: SvProjection.Vec2 = ctx.marker(where)
	var e: PropEntity = PropEntity.new(key, variant, p.x, p.y, null, false)
	if tint != null:
		e.sprite.self_modulate = Color.hex((int(tint) << 8) | 0xff)
	ctx.world.add_entity(e)
	return e


## `p` itself when someone can stand there (STORY.SPOT_ROOM of free ground, as the stage checks its spots), else the
## walkable tile centre nearest to it: for a place worked out from where the player happens to stand, which some ways of
## ending a walk put inside a wall or a solid prop.
static func clear_near(ctx: StoryScene, p: SvProjection.Vec2) -> SvProjection.Vec2:
	return Helpers.walkable_near(ctx, p) if ctx.world.map.circle_blocked(p.x, p.y, Config.STORY.SPOT_ROOM) else p


## Where someone who comes to speak beside the player stands, worked out from where the player happens to be
## (`around`): the first of `offsets` from it where a body of `radius` fits and no tall thing drawn in front of it (a
## house, a gate, a tree: they fade for the player only) hides a figure of `box` (World.hides_spot); else the walkable
## tile centre nearest to `around`, at least a tile from it, that passes both; else clear_near of the first offset.
static func in_sight_near(ctx: StoryScene, around: SvProjection.Vec2, offsets: Array, radius: float = Actor.CAST_RADIUS,
		box: Depth.Rect = null) -> SvProjection.Vec2:
	var the_box: Depth.Rect = box if box != null else Actor.CAST_BOX
	var world: World = ctx.world
	var ok: Callable = func(p: SvProjection.Vec2) -> bool:
		return not world.map.circle_blocked(p.x, p.y, radius) and not world.hides_spot(p.x, p.y, the_box)
	var spots: Array[SvProjection.Vec2] = []
	for o: Variant in offsets:
		spots.append(SvProjection.Vec2.new(around.x + float(o.x), around.y + float(o.y)))
	for s: SvProjection.Vec2 in spots:
		if ok.call(s):
			return s
	var best: SvProjection.Vec2 = null
	var bd: float = INF
	for j: int in range(floori(around.y) - 3, floori(around.y) + 4):
		for i: int in range(floori(around.x) - 3, floori(around.x) + 4):
			var p: SvProjection.Vec2 = SvProjection.Vec2.new(i + 0.5, j + 0.5)
			var d: float = JsMath.hypot(p.x - around.x, p.y - around.y)
			if d >= 1 and d < bd and world.map.is_walkable(i, j) and ok.call(p):
				best = p
				bd = d
	return best if best != null else Helpers.clear_near(ctx, spots[0])


## The walkable tile center nearest to a point (for things that land where a script puts them).
static func walkable_near(ctx: StoryScene, p: SvProjection.Vec2, max_r: int = 6) -> SvProjection.Vec2:
	var map: GameMap = ctx.world.map
	var i0: int = floori(p.x)
	var j0: int = floori(p.y)
	for r: int in range(0, max_r + 1):
		var best: SvProjection.Vec2 = null
		var bd: float = INF
		for j: int in range(j0 - r, j0 + r + 1):
			for i: int in range(i0 - r, i0 + r + 1):
				if maxi(absi(i - i0), absi(j - j0)) != r or not map.is_walkable(i, j):
					continue
				var d: float = JsMath.hypot(i + 0.5 - p.x, j + 0.5 - p.y)
				if d < bd:
					best = SvProjection.Vec2.new(i + 0.5, j + 0.5)
					bd = d
		if best != null:
			return best
	return SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy)
