## Port of src/story/walk/sackRace.ts
## 7.9, the sacks: the game glue of systems/story/sack_race.gd inside a walk (the burned quarter's
## errand). The runners are actors walking their paths; a sack is a prop over a runner's head,
## then lying in the street, then a label over Zampanò ("[A SACK]", the lamp's label back once it
## is declared), then a heap at the post. `walk()` gives the walk's hooks; `clear()` takes the
## runners and the sacks still about off the stage. One per play of the scene (a script makes it).
##
## Godot (docs/godot-port/reference/phase13-design-note.md): the TS interfaces SackPost and SackRaceDef are Dictionaries
## with the TS's keys in the TS literal's order: a SackPost {"at" (a marker String or an SvProjection.Vec2), "label",
## "who" (absent: none)}; a SackRaceDef {"paths" (an Array of Arrays of Vec2), "runners" (Who Strings), "lines",
## "special" (absent: none; {"run" (a float), "who", "line"}), "posts" (SackPosts)}. The TS's Runner is the inner class
## `SackRunner` (`Runner` is automation/runner.gd's global class; every number a float, `sack` a SackRaceRules.Sack or
## null); HeadSack the inner class `HeadSack` (its `runner` is `_runner`; `update(_dt)` is Entity's). The module's
## HEAD_Z, MAN_HEAD and HEAP are `_HEAD_Z`, `_MAN_HEAD` and `_HEAP` (a static var: Vec2s are objects). STORY.SACKS is
## `_cfg` (SackRaceRules.tuned(): the same constants). The TS's Map `props` (Sack -> PropEntity) and Set `told` are
## Dictionaries (insertion order; the Set's keys map to true); `saved` a Dictionary {"speed", "noRun"}; `before` a
## String or null. The private members are `_`-prefixed and snake_case (`_speed_of`, `_drop_prop`...). The walk's hooks
## are bound methods of this object taking exactly the walk's parameters (godot/CLAUDE.md, "Walks and level 1"):
## `_on_update` (ctx, w, dt), `_on_perform` (ctx, w, mode), `_on_blow` (ctx, w, kind), `_on_knocked_down` (ctx, w),
## `_done_when` (ctx, w), and the TS's private `pointer(ctx)` and `pilot(ctx, p)` are the hooks `_pointer(ctx, w)` and
## `_pilot(ctx, w, p)` themselves. A bound method holds no reference to its object: whoever builds the walk keeps the
## race (7.9's script: the closure that clears it). The race holds no scene: it reads the one each call hands it.
## `ctx.world!` is `ctx.world`. Godot-only helpers: `_special_of(k)` (the TS's `def.special?.run === k.run ? def.special
## : null`, written twice), `_near(xs, me)` (pointer's local `near`). A HeadSack keeps its place when its runner is
## freed (Godot-only guard: the TS reads a destroyed actor's last place, the same numbers).
class_name SackRace
extends RefCounted


## (The TS interface Runner: `Runner` is a global class of automation.)
class SackRunner extends RefCounted:
	var name: String
	var path: float
	## The point of his path he is going to.
	var leg: float
	## His sack while he has it (dropped: null, and he runs on empty-handed).
	var sack: SackRaceRules.Sack

	func _init(p_name: String, p_path: float, p_leg: float, p_sack: SackRaceRules.Sack) -> void:
		name = p_name
		path = p_path
		leg = p_leg
		sack = p_sack


## How high over a runner's feet his sack rides (px): on a dog's back, on a man's head (that far
## under the top of his body box, hat and all: the 120 px cast); and the heap's spacing at a post (tiles).
const _HEAD_Z: float = 24
const _MAN_HEAD: float = 22
static var _HEAP: Array[SvProjection.Vec2] = [
	SvProjection.Vec2.new(0.55, 0.25),
	SvProjection.Vec2.new(0.25, 0.6),
	SvProjection.Vec2.new(0.75, 0.65),
	SvProjection.Vec2.new(0.5, 0.95),
]


## A sack over a runner's head: it goes where he goes, each step of the world (World.end_step), so
## it stays on him while a card holds the walk (KNOCKED DOWN) and the runners run on.
class HeadSack extends PropEntity:
	var _runner: Actor

	func _init(runner: Actor) -> void:
		super("sack", 0, runner.gx + 0.02, runner.gy + 0.02, null, false)
		_runner = runner
		var body: Manifest.Body = Manifest.CHARACTERS[runner.animator.key].body if runner.animator != null else null
		z = -body.box.y - SackRace._MAN_HEAD if body != null else SackRace._HEAD_Z
		depth_bias = 0.6

	func update(_dt: float) -> void:
		# Godot-only: a freed runner (never in the TS's paths) leaves the sack where he was last.
		if not is_instance_valid(_runner):
			return
		gx = _runner.gx + 0.02
		gy = _runner.gy + 0.02
		# A man runner fades when Zampanò is behind him (the cast's dogs never do): his sack with him.
		fade = _runner.fade


var _cfg: Dictionary = SackRaceRules.tuned()
var _s: SackRaceRules.SackRaceState = SackRaceRules.new_sack_race(_cfg)
var _runners: Array[SackRunner] = []
## Sack -> PropEntity (the TS Map, insertion order).
var _props: Dictionary = {}
## The TS Set: key -> true.
var _told: Dictionary = {}
var _heaps: Array[float] = []
var _posts: Array[SvProjection.Vec2] = []
var _starts: Array[SvProjection.Vec2] = []
var _placed: bool = false
## What he carried before a sack (the lamp), and how he moved: a String or null.
var _before: Variant = null
var _saved: Dictionary = {"speed": 1.0, "noRun": false}
## A SackRaceDef (see the top).
var _def: Dictionary


func _init(def: Dictionary) -> void:
	_def = def


var declared: float:
	get:
		return _s.declared


var lost: float:
	get:
		return _s.lost


var kept: bool:
	get:
		return SackRaceRules.oath_kept(_s, _cfg)


## The walk's hooks (merged into the errand's `walk`): onUpdate, onPerform, onBlow, onKnockedDown, doneWhen, pointer,
## pilot, in the TS's order.
func walk() -> Dictionary:
	return {
		"onUpdate": _on_update,
		"onPerform": _on_perform,
		"onBlow": _on_blow,
		"onKnockedDown": _on_knocked_down,
		"doneWhen": _done_when,
		"pointer": _pointer,
		"pilot": _pilot,
	}


## `onUpdate: (ctx, w, dt) => this.update(ctx, w, dt)`.
func _on_update(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
	_update(ctx, w, dt)


## `onPerform: (ctx, _w, mode) => this.perform(ctx, mode)`.
func _on_perform(ctx: StoryScene, _w: WalkStep.WalkState, mode: String) -> bool:
	return _perform(ctx, mode)


## `onBlow: (ctx, _w, kind) => this.tell(ctx, blowAt(this.s, this.me(ctx), kind, STORY.SACKS))`.
func _on_blow(ctx: StoryScene, _w: WalkStep.WalkState, blow_kind: String) -> void:
	_tell(ctx, SackRaceRules.blow_at(_s, _me(ctx), blow_kind, _cfg))


## `onKnockedDown: (ctx) => this.tell(ctx, fall(this.s, this.me(ctx), STORY.SACKS))`.
func _on_knocked_down(ctx: StoryScene, _w: WalkStep.WalkState) -> void:
	_tell(ctx, SackRaceRules.fall(_s, _me(ctx), _cfg))


## `doneWhen: () => sackRaceDone(this.s, STORY.SACKS)`.
func _done_when(_ctx: StoryScene, _w: WalkStep.WalkState) -> bool:
	return SackRaceRules.sack_race_done(_s, _cfg)


## The runners and the sacks still about leave the stage (the heaps at the posts stay).
func clear(ctx: StoryScene) -> void:
	for r: SackRunner in _runners:
		if ctx.actors.has(r.name):
			ctx.remove_actor(r.name)
	_runners.clear()
	for k: Variant in _props.keys():
		var sack: SackRaceRules.Sack = k
		if sack.where == "declared":
			continue
		if ctx.world != null:
			ctx.world.remove_entity(_props[k])
		_props.erase(k)
	if SackRaceRules.carried_sack(_s) != null:
		_restore(ctx)


func _me(ctx: StoryScene) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy)


func _place(ctx: StoryScene) -> void:
	_placed = true
	_posts = []
	for p: Dictionary in _def["posts"]:
		_posts.append(ctx.marker(p["at"]))
	_starts = []
	for p: Array in _def["paths"]:
		_starts.append(p[0])
	var posts: Array = _def["posts"]
	for k: int in posts.size():
		var p: Dictionary = posts[k]
		_heaps.append(0.0)
		if WalkStep._truthy(p.get("who")):
			ctx.add_actor("sackPost%d" % k, str(p["who"]), _posts[k], {"kind": "idle", "face": "player"})


func _update(ctx: StoryScene, _w: WalkStep.WalkState, dt: float) -> void:
	if not _placed:
		_place(ctx)
	var ev: Array[Dictionary] = []
	# The runners: where they are, and on to the next point of their way (at the quay: gone).
	for n: int in range(_runners.size() - 1, -1, -1):
		var r: SackRunner = _runners[n]
		var a: Actor = ctx.actors.get(r.name)
		if a == null:
			_runners.remove_at(n)
			continue
		if r.sack != null:
			r.sack.x = a.gx
			r.sack.y = a.gy
		if not a.arrived:
			continue
		var path: Array = _def["paths"][int(r.path)]
		r.leg += 1
		if r.leg < path.size():
			a.set_behavior({"kind": "goto", "to": path[int(r.leg)], "speed": _speed_of(r), "run": true})
			continue
		if r.sack != null:
			ev.append_array(SackRaceRules.escaped(_s, r.sack))
			_drop_prop(ctx, r.sack)
		ctx.remove_actor(r.name)
		_runners.remove_at(n)
	ev.append_array(SackRaceRules.step_sack_race(_s, _me(ctx), _starts, _posts, dt, _cfg))
	_tell(ctx, ev)
	# Their pace (a sprint when he comes near); the sacks over their heads follow them by themselves.
	for r: SackRunner in _runners:
		var a: Actor = ctx.actors.get(r.name)
		if a != null and a.behavior.get("kind") == "goto":
			a.behavior["speed"] = _speed_of(r)


func _speed_of(r: SackRunner) -> float:
	return SackRaceRules.runner_speed(r.sack, _cfg) if r.sack != null else float(_cfg["SPRINT"])


## With a sack in his mouth he cannot bark: a muffled woof, nothing more.
func _perform(ctx: StoryScene, mode: String) -> bool:
	if SackRaceRules.carried_sack(_s) == null or (mode != "bark" and mode != "scene"):
		return false
	ctx.game.audio.play("bark", {"volume": 0.3, "rate": 0.6})
	ctx.say("MMPH!", _me(ctx))
	_once(ctx, "mouth", "YOUR MOUTH IS FULL: TAKE IT TO THE PILE OR A POST", Config.C.cyan)
	return true


func _once(ctx: StoryScene, key: String, text: String, color: String) -> void:
	if _told.has(key):
		return
	_told[key] = true
	ctx.notice(text, color)


## `def.special?.run === k.run ? def.special : null`.
func _special_of(k: SackRaceRules.Sack) -> Variant:
	var special: Variant = _def.get("special")
	return special if special != null and float(special["run"]) == k.run else null


func _tell(ctx: StoryScene, events: Array[Dictionary]) -> void:
	var world: World = ctx.world
	var audio: AudioEngine = ctx.game.audio
	for e: Dictionary in events:
		var k: SackRaceRules.Sack = e["sack"]
		match str(e["kind"]):
			"start":
				var special: Variant = _special_of(k)
				var runners: Array = _def["runners"]
				var who: String = str(special["who"]) if special != null and special.get("who") != null \
					else str(runners[int(JsMath.rem(k.run, runners.size()))])
				var actor_name: String = "sackRunner%s" % JsJson.number_text(k.run)
				var path: Array = _def["paths"][int(k.path)]
				ctx.add_actor(actor_name, who, path[0], {"kind": "goto", "to": path[1] if path.size() > 1 else path[0],
					"speed": float(_cfg["SPEED"]), "run": true})
				_runners.append(SackRunner.new(actor_name, k.path, 1, k))
				var head: HeadSack = HeadSack.new(ctx.actor(actor_name))
				world.add_entity(head)
				_props[k] = head
				audio.play("click", {"volume": 0.4})
				ctx.notice("ANOTHER SACK RUNS FOR THE SHIPS!" if _told.has("start") else "A LOOTER RUNS FOR THE SHIPS WITH A SACK!",
					Config.C.orange)
				_told["start"] = true
			"sprint":
				pass
			"stopped":
				var r: SackRunner = null
				for x: SackRunner in _runners:
					if x.sack == k:
						r = x
						break
				var a: Actor = ctx.actors.get(r.name) if r != null else null
				if r != null:
					r.sack = null
				# Off his head (the head sack follows him) and into the street.
				_drop_prop(ctx, k)
				var lying: PropEntity = PropEntity.new("sack", 0, k.x, k.y, null, false)
				lying.depth_bias = -0.2
				world.add_entity(lying)
				_props[k] = lying
				audio.play("hit")
				if a != null:
					_speak(ctx, a, k)
			"picked":
				var e2: Variant = _props.get(k)
				if e2 != null:
					world.remove_entity(e2)
				_props.erase(k)
				_before = CarrySteps.carrying(ctx)
				_saved = {"speed": ctx.player.speed_mul, "noRun": ctx.player.no_run}
				CarrySteps.set_carried(ctx, "A SACK", true)
				ctx.player.speed_mul = float(_saved["speed"]) * float(_cfg["CARRY_SPEED"])
				ctx.player.no_run = true
				audio.play("treat")
				_once(ctx, "picked", "A SACK: TO THE PILE, OR TO A POST", Config.C.cyan)
			"declared":
				_restore(ctx)
				var post: SvProjection.Vec2 = _posts[int(e["post"])]
				var n: float = _heaps[int(e["post"])]
				_heaps[int(e["post"])] = n + 1
				var o: SvProjection.Vec2 = _HEAP[int(JsMath.rem(n, _HEAP.size()))]
				var heap: PropEntity = PropEntity.new("sack", 0, post.x + o.x, post.y + o.y, null, false)
				world.add_entity(heap)
				_props[k] = heap
				audio.play("coin")
				ctx.notice("SACK DECLARED (%s)" % JsJson.number_text(_s.declared), Config.C.cyan)
			"lost":
				audio.play("hurt", {"volume": 0.5})
				ctx.notice("A SACK GOT AWAY", Config.C.red)
			"fell":
				_restore(ctx)
				var lying: PropEntity = PropEntity.new("sack", 0, k.x, k.y, null, false)
				lying.depth_bias = -0.2
				world.add_entity(lying)
				_props[k] = lying
				ctx.notice("THE SACK FALLS", Config.C.orange)


## Takes a sack's prop off the stage (it got away with its runner, or it leaves his head).
func _drop_prop(ctx: StoryScene, k: SackRaceRules.Sack) -> void:
	var e: Variant = _props.get(k)
	if e != null and ctx.world != null:
		ctx.world.remove_entity(e)
	_props.erase(k)


## His label and his pace as they were before the sack.
func _restore(ctx: StoryScene) -> void:
	CarrySteps.set_carried(ctx, _before)
	_before = null
	ctx.player.speed_mul = float(_saved["speed"])
	ctx.player.no_run = bool(_saved["noRun"])


func _speak(ctx: StoryScene, a: Actor, k: SackRaceRules.Sack) -> void:
	var special: Variant = _special_of(k)
	var lines: Array = _def["lines"]
	var line: String = str(special["line"]) if special != null and special.get("line") != null \
		else str(lines[int(JsMath.rem(k.run, lines.size()))])
	ctx.say(line, SvProjection.Vec2.new(a.gx, a.gy))


## `near(xs)` of pointer: the first of `xs` (Vec2s or Sacks) nearest `me` (Math.hypot), or null.
static func _near(xs: Array, me: SvProjection.Vec2) -> Variant:
	var best: Variant = null
	for x: Variant in xs:
		if best == null or JsMath.hypot(x.x - me.x, x.y - me.y) < JsMath.hypot(best.x - me.x, best.y - me.y):
			best = x
	return best


## The pointer: {at, label, ring?} (ring absent where the TS leaves it out), or null.
func _pointer(ctx: StoryScene, _w: WalkStep.WalkState) -> Variant:
	if not _placed:
		return null
	var me: SvProjection.Vec2 = _me(ctx)
	if SackRaceRules.carried_sack(_s) != null:
		var p: Variant = _near(_posts, me)
		return {"at": p, "label": _def["posts"][_posts.find(p)]["label"], "ring": true} if p != null else null
	var lying_list: Array = []
	for k: SackRaceRules.Sack in _s.sacks:
		if k.where == "lying":
			lying_list.append(k)
	var lying: Variant = _near(lying_list, me)
	if lying != null:
		return {"at": SvProjection.Vec2.new(lying.x, lying.y), "label": "A SACK"}
	var running_list: Array = []
	for k: SackRaceRules.Sack in _s.sacks:
		if k.where == "running":
			running_list.append(k)
	var runner: Variant = _near(running_list, me)
	return {"at": SvProjection.Vec2.new(runner.x, runner.y), "label": "A SACK FOR THE SHIPS"} if runner != null else null


## Autopilot: the race first (carry, pick up, chase a runner near enough); else the errand's. A PilotHint Dictionary
## {target, act, run}, or null.
func _pilot(ctx: StoryScene, _w: WalkStep.WalkState, p: Autopilot) -> Variant:
	if not _placed:
		return null
	var cfg: Dictionary = _cfg
	var ahead: Callable = func(k: SackRaceRules.Sack) -> SvProjection.Vec2:
		var r: SackRunner = null
		for x: SackRunner in _runners:
			if x.sack == k:
				r = x
				break
		var a: Actor = ctx.actors.get(r.name) if r != null else null
		var to: Variant = a.behavior.get("to") if a != null and a.behavior.get("kind") == "goto" else null
		if to == null:
			return SvProjection.Vec2.new(k.x, k.y)
		var d: float = JsMath.hypot(to.x - k.x, to.y - k.y)
		var lead: float = JsMath.min(d, SackRaceRules.runner_speed(k, cfg) * float(cfg["PILOT_LEAD"]))
		return SvProjection.Vec2.new(k.x + ((to.x - k.x) / d) * lead, k.y + ((to.y - k.y) / d) * lead) if d > 0 \
			else SvProjection.Vec2.new(k.x, k.y)
	var aim: SackRaceRules.SackAim = SackRaceRules.pilot_aim(_s, _me(ctx), _posts, ahead,
		float(cfg["PILOT_CHASE"]) * (0.5 + 0.5 * p.policy.skill), cfg)
	return {"target": aim.target, "act": aim.act, "run": aim.run} if aim != null else null
