## New, no TS twin: the smoke's fight groups (phase 10), the Godot side of scripts/story-smoke.mjs's `trickChecks` and
## `tollChecks`: called by Smoke's group_trick and group_toll (automation/smoke.gd), with the runner's helpers. Both are
## played by steps with the loop stopped (the TS's `__sv.step(n)` is `r.sv_step(n)`), check for check, with the TS's
## numbers and wording (every sub-level they play is ported since phase 13).
##
## The trick (Watson's dirty trick, systems/combat/dirty_trick.gd, in the walk's fight: story/walk/combat.gd): the TS
## plays 4.3's errand (the squall's stores, deck by deck: ch4.gd) and 6.3's (h: Watson by the road under the town,
## ch6.gd). Both are played as the TS plays them (4.3's since phase 11, phase 10 standing a development errand copying
## it onto 2.2's field in for it; 6.3's since phase 12). The TS counts the yucks by wrapping the fight's own `yuck`; a
## Godot method cannot be wrapped, so an engine of `YuckLog` (locked as the game's: nothing plays) stands in for the
## game's from the count's start to the group's end and counts the 'splash' that `_yuck` plays first, once per yuck (no
## other part of a story walk plays it).
##
## The toll (Bagnaskiz's toll, systems/combat/toll.gd): the TS plays 6.1's errand (cases a to e), 2.2's (f), 7.9's (g:
## the burned quarter, Bagnaskiz crowned with Jack's run-up beside him), and the foe set off and the walk skipped
## mid-take in 3.2 and 5.2 (h). All are played as the TS plays them (6.1 and 5.2 since phase 12: phases 10 and 11 stood
## 3.2's errand in for 6.1's cases a to e and left 5.2's out; 7.9's since phase 13). The TS records the scene's notices
## and says by wrapping its `notice` and `say`; here every step of the toll group is followed by a look at the scene's
## notice stack (each new Notice's words) and its popups (each new text popup's words and colour, its pool key:
## StoryEffects.say makes one popup per say), from `_listen` on (`_steps`: a look after each logic step, so none is
## missed, and one render after the steps, as the TS's `__sv.step(n)`: GameLoop.step_now).
class_name SmokeFights
extends RefCounted

var r: Smoke


func _init(p_runner: Smoke) -> void:
	r = p_runner


## The 'splash' sounds the game is asked to play: the fight's `_yuck` plays one at its start (the TS's wrapped `yuck`).
class YuckLog extends AudioEngine:
	var splashes: int = 0

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		if sound_name == "splash":
			splashes += 1
		return super.play(sound_name, opts)


# ------------------------------------------------------------------ the shared look at the walk

## The walk under way in the story scene on top, a ResumeStep unwrapped (the TS's `c`), or null.
func _walk() -> WalkStep:
	var t: SvScene = r.top()
	if not t is StoryScene:
		return null
	var c: Step = (t as StoryScene).current
	while c != null and c.kind == "ResumeStep":
		c = (c as Step.ResumeStep).inner
	return c as WalkStep if c is WalkStep else null


## The walk's foe with a toll (`toll`) or a trick, or null (`cb.foes.find((a) => a.foe && a.foe.toll)`).
static func _foe_of(c: WalkStep, toll: bool) -> Actor:
	if c == null:
		return null
	for a: Actor in c._combat.foes:
		if a.foe != null and ((a.foe.toll != null) if toll else (a.foe.trick != null)):
			return a
	return null


## The entities of kind 'poop' on the stage of the scene on top (`s.world.entities.filter((e) => e.kind === 'poop')`);
## -1 when the top is no story scene with a stage (the TS's read would throw there, failing the run).
func _poops() -> int:
	var t: SvScene = r.top()
	var world: World = (t as StoryScene).world if t is StoryScene else null
	if world == null:
		return -1
	var n: int = 0
	for e: Entity in world.entities:
		if e.get("kind") == "poop":
			n += 1
	return n


## `until(ok, n)`: the state (`state_of`) once `ok` holds of it, a step at a time (`step_by`), at most `n` looks; {}
## (the TS's null) when it never did.
func _until(state_of: Callable, ok: Callable, n: int, step_by: Callable) -> Dictionary:
	for k: int in n:
		var st: Dictionary = state_of.call()
		if not st.is_empty() and ok.call(st):
			return st
		step_by.call(1)
	return {}


## `Math.hypot(a.x - b.x, a.y - b.y)`.
static func _dist(a: SvProjection.Vec2, b: SvProjection.Vec2) -> float:
	return JsMath.hypot(a.x - b.x, a.y - b.y)


## Open ground for him: a walkable tile, nothing solid within 0.4.
static func _open(map: GameMap, x: float, y: float) -> bool:
	return map.is_walkable(floori(x), floori(y)) and not map.circle_blocked(x, y, 0.4)


## A number as JS writes it in a template literal, "null" for the TS's `st && st.x` when there was no state.
static func _n(st: Dictionary, key: String) -> String:
	return JsNumber.to_str(float(st[key])) if not st.is_empty() else "null"


# ------------------------------------------------------------------ trick

## The sub-level whose errand has Watson's trick (ch4.gd's 4.3: Watson the fifth of six foes, `errand43-4`).
const TRICK_SUB: String = "4.3"


## The TS's `state()` of trickChecks: the tricking foe and what the checks read ({} when the walk has none).
func _trick_state() -> Dictionary:
	var c: WalkStep = _walk()
	var w: Actor = SmokeFights._foe_of(c, false)
	if w == null:
		return {}
	var s: StoryScene = r.top() as StoryScene
	var cb: Combat = c._combat
	var k: DirtyTrick.Trick = w.foe.trick
	var p: Zampano = s.player
	var stores: Array = []
	if cb.pickup_spots.is_valid():
		stores.assign(cb.pickup_spots.call())
	return {
		"name": w.label,
		"key": w.animator.key if w.animator != null else "",
		"foes": float(cb.foes.size()),
		"phase": k.phase,
		"t": k.t,
		"left": k.left,
		"spot": SvProjection.Vec2.new(k.spot.x, k.spot.y),
		"hp": w.foe.hp,
		"routed": w.foe.routed,
		"piles": cb.pile_spots,
		"anim": w.animator.anim if w.animator != null else "",
		"rate": w.animator.speed if w.animator != null else NAN,
		"stores": stores,
		"health": cb.health,
		"collected": c.w.collected,
		"poops": float(_poops()),
		"pstate": p.state,
		"p": SvProjection.Vec2.new(p.gx, p.gy),
		"yucks": float((r.game.audio as YuckLog).splashes) if r.game.audio is YuckLog else 0.0,
	}


func _trick_until(ok: Callable, n: int = 200) -> Dictionary:
	return _until(_trick_state, ok, n, r.sv_step)


## `setOff(r)`: Zampanò `rr` tiles from Watson on open ground, at the first of 16 bearings that sets him off ('go').
func _trick_set_off(rr: float = 3.6) -> Dictionary:
	for k: int in 16:
		var s: StoryScene = r.top() as StoryScene
		var w: Actor = SmokeFights._foe_of(_walk(), false)
		if s == null or w == null:
			return {}
		var ang: float = (float(k) / 16) * PI * 2
		var x: float = w.gx + JsMath.cos(ang) * rr
		var y: float = w.gy + JsMath.sin(ang) * rr
		if not SmokeFights._open(s.world.map, x, y):
			continue
		s.player.set_grid_position(x, y)
		s.world.snap_camera()
		var go: Dictionary = _trick_until(func(st: Dictionary) -> bool: return st["phase"] == "go", 36)
		if not go.is_empty():
			return go
	return {}


## `away()`: Zampanò far off (at the start: Watson goes home), the trick's timer run down.
func _trick_away() -> void:
	var s: StoryScene = r.top() as StoryScene
	var w: Actor = SmokeFights._foe_of(_walk(), false)
	if s != null and w != null:
		var st: SvProjection.Vec2 = s.marker("S")
		s.player.set_grid_position(st.x, st.y)
		s.world.snap_camera()
		w.foe.trick.t = 0
	r.sv_step(4)


## `put(dx, dy)`: Zampanò at the pile's centre moved by (dx, dy).
func _put(pile: SvProjection.Vec2, dx: float, dy: float) -> void:
	var s: StoryScene = r.top() as StoryScene
	if s != null:
		s.player.set_grid_position(pile.x + dx, pile.y + dy)


## `toTrick(id)`: the sub-level played (`debugPlay`), then skips until the current walk has a tricking foe.
func _to_trick(id: String) -> bool:
	r.story().debug_play(id)
	r.sv_step(30)
	for k: int in 120:
		if not _trick_state().is_empty():
			return true
		if r.top() is StoryScene:
			(r.top() as StoryScene).debug_skip()
		r.sv_step(6)
	return false


## story-smoke.mjs's `trickChecks`: Watson's dirty trick in an errand, every way it can go: he sets off, a bark in the
## squat stops him (no pile), left alone he leaves one pile (no store, no heart), Zampanò walking into it recoils (once
## per entry, never while knocked about), a knockdown and the walk's end clear the piles: 4.3's errand (TRICK_SUB);
## then 6.3's (h): Watson, one of four, sets off and, left alone, leaves one pile (since phase 12, as the TS's).
## Godot-only, after the checks: back to the title (Smoke._leave), the game's own audio engine back.
func trick() -> bool:
	var f: Flow = r.flow() as Flow
	var s: StoryFlow = r.story()
	if not r.check(f != null and s != null, "the full game's flow and story"):
		return false
	r._fresh_page(f)
	r._settle()
	Runner._clear_dir(Storage.dir)
	s.debug_reset()
	var id: String = TRICK_SUB
	r.check(_to_trick(id), "%s: the errand has a tricking foe" % id)
	var st: Dictionary = _trick_state()
	r.check(not st.is_empty() and st["name"] == "errand43-4" and st["key"] == "watsonKnight" and st["foes"] == 6.0,
		"%s: he is Watson in arms, one of six (%s)" % [id, "%s %s %s" % [st["name"], st["key"], _n(st, "foes")]
		if not st.is_empty() else "null"])
	# `countYucks()`: from here on.
	r._stand_in(YuckLog.new(r.game.settings))

	# (a) He sets off for a spot beside a store, on screen, clear of every store.
	st = _trick_set_off()
	r.check(not st.is_empty(), "%s: Zampanò a few tiles off: he sets off (go)" % id)
	if not st.is_empty():
		var near: float = INF
		for q: SvProjection.Vec2 in st["stores"]:
			near = JsMath.min(near, SmokeFights._dist(q, st["spot"]))
		var seen: float = SmokeFights._dist(st["p"], st["spot"])
		r.check(near >= 1.3 - 1e-6 and seen <= 4.6 + 1e-6, "%s: the spot is clear of the stores (%s) and on screen (%s)" % [
			id, JsMath.to_fixed(near, 2), JsMath.to_fixed(seen, 2)])
		# (b) A bark in the squat: no pile.
		var sq: Dictionary = _trick_until(func(x: Dictionary) -> bool: return x["phase"] == "squat", 200)
		r.check(not sq.is_empty(), "%s: he squats on the spot" % id)
		if not sq.is_empty():
			var sc: StoryScene = r.top() as StoryScene
			var w: Actor = SmokeFights._foe_of(_walk(), false)
			var k: DirtyTrick.Trick = w.foe.trick
			var dx: float = w.gx - k.target.x
			var dy: float = w.gy - k.target.y
			var l: float = JsMath.hypot(dx, dy)
			if l == 0.0 or is_nan(l):
				l = 1
			sc.player.set_grid_position(w.gx + (dx / l) * 1.2, w.gy + (dy / l) * 1.2)
			r.game.input.trigger("bark")
			r.sv_step(2)
			st = _trick_state()
			r.check(not st.is_empty() and st["phase"] == "ready" and (st["piles"] as Array).is_empty() and st["poops"] == 0.0
				and absf(float(st["hp"]) - 0.5) < 1e-6 and not st["routed"],
				"%s: a bark in the squat stops him: no pile, hp %s (%s)" % [id, _n(st, "hp"),
				st["phase"] if not st.is_empty() else "null"])

	# (c) Left alone: one pile, no store taken, no heart lost.
	_trick_away()
	st = _trick_set_off()
	var dropped: Dictionary = {}
	if not st.is_empty():
		dropped = _trick_until(func(x: Dictionary) -> bool: return (x["piles"] as Array).size() == 1, 300)
	r.check(not dropped.is_empty() and dropped["left"] == 1.0 and dropped["collected"] == st["collected"]
		and dropped["health"] == st["health"] and dropped["poops"] == 1.0,
		"%s: left alone, one pile (%s, left %s, poops %s), no store, no heart" % [id,
		str((dropped["piles"] as Array).size()) if not dropped.is_empty() else "null", _n(dropped, "left"),
		_n(dropped, "poops")])
	if not dropped.is_empty():
		# No more swings: only the pile hurts here.
		SmokeFights._foe_of(_walk(), false).foe.cooldown = 1.0e9
		var pile: SvProjection.Vec2 = (dropped["piles"] as Array)[0]
		# (d) Walking into it: a yuck, a flinch, no heart; once per entry.
		_put(pile, 1, 0)
		r.sv_step(30)
		var h0: float = float(_trick_state().get("health", NAN))
		_put(pile, 0.1, 0)
		r.sv_step(2)
		st = _trick_state()
		r.check(st.get("yucks") == 1.0 and st.get("pstate") == "hurt" and st.get("health") == h0
			and (st.get("piles", []) as Array).size() == 1,
			"%s: stepped in: a yuck (%s), a flinch (%s), hearts kept (%s/%s)" % [id, _n(st, "yucks"), st.get("pstate"),
			_n(st, "health"), JsNumber.to_str(h0)])
		r.sv_step(40)
		_put(pile, 0.1, 0)
		r.sv_step(3)
		st = _trick_state()
		r.check(st.get("yucks") == 2.0, "%s: out and back in: another (%s)" % [id, _n(st, "yucks")])
		# Held in it, through the flinch and after: no more.
		r.sv_step(40)
		_put(pile, 0.1, 0)
		r.sv_step(1)
		for k: int in 40:
			_put(pile, 0.1, 0)
			r.sv_step(1)
		st = _trick_state()
		r.check(st.get("yucks") == 3.0, "%s: standing in it: one, then no more (%s)" % [id, _n(st, "yucks")])
		# (e) Knocked about (a flinch of his own) as he lands in it: no yuck, not even once he is free.
		_put(pile, 1, 0)
		r.sv_step(30)
		(r.top() as StoryScene).player.start_action("hurt", 0.5)
		for k: int in 50:
			_put(pile, 0.1, 0)
			r.sv_step(1)
		st = _trick_state()
		r.check(st.get("yucks") == 3.0 and st.get("pstate") != "hurt",
			"%s: landed in it while not free: none, even once free (%s, %s)" % [id, _n(st, "yucks"), st.get("pstate")])
		# (f) A knockdown in his next squat clears the piles, gives him his tricks back and ends the squat (not played
		# on at his start).
		_trick_away()
		var sq2: Dictionary = _trick_set_off()
		if not sq2.is_empty():
			sq2 = _trick_until(func(x: Dictionary) -> bool: return x["phase"] == "squat" and x["anim"] == "poop", 200)
		r.check(not sq2.is_empty() and sq2["rate"] != 1.0, "%s: a second trick: he squats (%s)" % [id,
			"%s x%s" % [sq2["anim"], JsMath.to_fixed(float(sq2["rate"]), 2)] if not sq2.is_empty() else "null"])
		var walk: WalkStep = _walk()
		if walk != null:
			walk._combat.on_knocked_down.call()
		r.sv_step(2)
		st = _trick_state()
		r.check((st.get("piles", [0]) as Array).is_empty() and st.get("poops") == 0.0 and st.get("phase") == "ready"
			and st.get("left") == 2.0,
			"%s: knocked down: no pile (%s, %s), tricks back (%s)" % [id,
			str((st["piles"] as Array).size()) if not st.is_empty() else "null", _n(st, "poops"), _n(st, "left")])
		r.check(not st.is_empty() and st["anim"] != "poop" and st["rate"] == 1.0,
			"%s: knocked down in the squat: the squat ends (%s x%s)" % [id, st.get("anim"), _n(st, "rate")])
	# (g) The walk's end mid-squat, with a pile down: no pile left behind.
	_trick_away()
	st = _trick_set_off()
	var one: Dictionary = {}
	if not st.is_empty():
		one = _trick_until(func(x: Dictionary) -> bool: return (x["piles"] as Array).size() == 1, 300)
	var mid: Dictionary = {}
	if not one.is_empty():
		_trick_away()
		mid = _trick_set_off()
		if not mid.is_empty():
			mid = _trick_until(func(x: Dictionary) -> bool: return x["phase"] == "squat", 200)
	if r.top() is StoryScene:
		(r.top() as StoryScene).debug_skip()
	r.sv_step(4)
	var poops_left: int = _poops()
	r.check(not one.is_empty() and not mid.is_empty() and poops_left == 0,
		"%s: the walk skipped mid-squat (%s) with a pile down: none left (%d)" % [id,
		mid["phase"] if not mid.is_empty() else "no squat", poops_left])

	# (h) 6.3: Watson by the road under the town.
	r.check(_to_trick("6.3"), "6.3: the errand has a tricking foe")
	st = _trick_state()
	r.check(not st.is_empty() and st["name"] == "errand63-1" and st["key"] == "watsonKnight" and st["foes"] == 4.0,
		"6.3: Watson, one of four (%s)" % ("%s %s %s" % [st["name"], st["key"], _n(st, "foes")] if not st.is_empty() else "null"))
	st = _trick_set_off()
	var six: Dictionary = {}
	if not st.is_empty():
		six = _trick_until(func(x: Dictionary) -> bool: return (x["piles"] as Array).size() == 1, 300)
	r.check(not six.is_empty() and six["poops"] == 1.0, "6.3: he sets off and, left alone, leaves one pile")
	# (The TS starts the page's loop again: the runner keeps it stopped.) Godot-only: the game's own engine back, the
	# title, nothing saved (the next group's start).
	r._leave(f, s)
	return true


# ------------------------------------------------------------------ toll

## The numbers the toll's checks read (story-smoke.mjs's TOLL: config/combat.ts COMBAT.TOLL; the eat clip lasts 0.88 s).
const TOLL: Dictionary = {"MIN": 2.4, "RANGE": 6.0, "REACH": 5.0, "STAND": 0.6, "TARGET_MIN": 2.5, "SEEN": 4.6,
	"COOLDOWN": 8.0, "FIRST": 3.0, "RATE": (2 * 0.88) / 1.5}

## What the scene said and noticed since `_listen` (the TS's `__svNotices`, `__svSaid`: {text, color}), and the notices
## and popups already seen (instance ids).
var _notices: Array[String] = []
var _said: Array[Dictionary] = []
var _seen: Dictionary = {}
## Why the last `_toll_set_off` found no toll (`lastWhy`).
var _last_why: String = ""


## `listen()`: the scene's notices and says recorded from now on (those showing already are not: the TS wraps the
## scene's methods here).
func _listen() -> void:
	_notices.clear()
	_said.clear()
	_seen.clear()
	_poll(false)


## The notices and says the scene on top made since the last look (see the header): a new Notice's words; a new text
## popup's words and colour (its pool key, "words|colour|scale|outline|glow"). `record` false: only marked as seen.
func _poll(record: bool = true) -> void:
	var t: SvScene = r.top()
	if not t is StoryScene:
		return
	var s: StoryScene = t
	for n: NoticeStack.Notice in s._notices.items:
		var id: int = n.get_instance_id()
		if not _seen.has(id):
			_seen[id] = true
			if record:
				_notices.append(n.words)
	for p: Popups.PopupEntry in s.popups._live:
		var id: int = p.get_instance_id()
		if _seen.has(id) or p.text == null:
			continue
		_seen[id] = true
		if record:
			var parts: PackedStringArray = p.key.split("|")
			_said.append({"text": parts[0], "color": parts[1] if parts.size() > 1 else ""})


## `steps(n)` for the toll: the TS's `__sv.step(n)` (GameLoop.step_now: `n` logic steps, then one render, its frame
## time one step's), each logic step followed by `_poll`.
func _steps(n: int) -> void:
	var loop: Loop.GameLoop = r.game.loop
	for k: int in n:
		loop._update.call(loop._fixed.step)
		_poll()
	loop._render.call(1.0, loop._fixed.step if n > 0 else 0.0)


## The TS's `state()` of tollChecks: the toll-taking foe and what the checks read ({} when the walk has none).
func _toll_state() -> Dictionary:
	var c: WalkStep = _walk()
	var w: Actor = SmokeFights._foe_of(c, true)
	if w == null:
		return {}
	var s: StoryScene = r.top() as StoryScene
	var cb: Combat = c._combat
	var k: Toll.TollState = w.foe.toll
	var st: Dictionary = s.state
	var p: Zampano = s.player
	var spare: Array = []
	if cb.toll_stores != null:
		spare.assign(cb.toll_stores.spare.call())
	return {
		"name": w.label,
		"key": w.animator.key if w.animator != null else "",
		"foes": float(cb.foes.size()),
		"phase": k.phase,
		"t": k.t,
		"target": SvProjection.Vec2.new(k.target.x, k.target.y),
		"stand": SvProjection.Vec2.new(k.stand.x, k.stand.y),
		"hp": w.foe.hp,
		"routed": w.foe.routed,
		"anim": w.animator.anim if w.animator != null else "",
		"rate": w.animator.speed if w.animator != null else NAN,
		"spare": spare,
		"taken": cb.tolls_taken,
		"collected": c.w.collected,
		"need": c._need,
		"remaining": float(c._pickups.size()),
		"saved": JsJson.stringify({"c": st["completed"], "m": st["meters"], "f": st["flags"], "b": st["book"],
			"a": st["abilities"], "coins": st["coins"]}),
		"notices": _notices.duplicate(),
		"said": _said.duplicate(),
		"health": cb.health,
		"foe": SvProjection.Vec2.new(w.gx, w.gy),
		"p": SvProjection.Vec2.new(p.gx, p.gy),
	}


func _toll_until(ok: Callable, n: int = 200) -> Dictionary:
	return _until(_toll_state, ok, n, _steps)


## `traced(ok, n)`: as `_toll_until`, with a trace of each change of phase (and his feet every 30 steps) for a failure's
## message: {st, log}.
func _traced(ok: Callable, n: int = 200) -> Dictionary:
	var log_lines: Array[String] = []
	var last: String = ""
	var f: Callable = func(q: SvProjection.Vec2) -> String:
		return "%s,%s" % [JsMath.to_fixed(q.x, 1), JsMath.to_fixed(q.y, 1)]
	for k: int in n:
		var st: Dictionary = _toll_state()
		if st.is_empty():
			break
		if st["phase"] != last or k % 30 == 0:
			log_lines.append("%d:%s t%s at %s stand %s store %s p %s %s" % [k, st["phase"], JsMath.to_fixed(float(st["t"]), 2),
				f.call(st["foe"]), f.call(st["stand"]), f.call(st["target"]), f.call(st["p"]), st["anim"]])
		last = st["phase"]
		if ok.call(st):
			return {"st": st, "log": " | ".join(log_lines)}
		_steps(1)
	return {"st": {}, "log": " | ".join(log_lines)}


## `st ? await traced(ok, 200) : { st: null, log: \`no set-off: ${lastWhy}\` }`.
func _traced_if(st: Dictionary, ok: Callable) -> Dictionary:
	if st.is_empty():
		return {"st": {}, "log": "no set-off: %s" % _last_why}
	return _traced(ok, 200)


## Where Bagnaskiz stood as the fight started (`cb.snapshots.find((x) => x.actor === w).at`).
static func _home(cb: Combat, w: Actor) -> SvProjection.Vec2:
	for x: Combat.Snapshot in cb._snapshots:
		if x.actor == w:
			return x.at
	return null


## The placings `setOff` tries (`spots`): round each spare store (the nearest his home first) within the fight's leash
## and SEEN, a point for Zampanò at 3, 3.6, 2.8 or 4.2 tiles (16 bearings) on open ground inside the leash, and a place
## for Bagnaskiz (his home, where he is, or two tiles from the store, 8 bearings) from which the store is in his REACH
## and Zampanò at a toll's distance: {at, q, x, y}.
func _toll_spots() -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	var s: StoryScene = r.top() as StoryScene
	var c: WalkStep = _walk()
	var w: Actor = SmokeFights._foe_of(c, true)
	if s == null or w == null or c._combat.toll_stores == null:
		return out
	var cb: Combat = c._combat
	var map: GameMap = s.world.map
	var h: SvProjection.Vec2 = SmokeFights._home(cb, w)
	var leash_v: Variant = (cb._def as Dictionary).get("leash")
	var leash: float = float(leash_v) if leash_v != null else INF
	var stores: Array = []
	for q: SvProjection.Vec2 in cb.toll_stores.spare.call():
		if SmokeFights._dist(q, h) < leash + TOLL["SEEN"]:
			stores.append(q)
	var nearer: Callable = func(a: SvProjection.Vec2, b: SvProjection.Vec2) -> float:
		return SmokeFights._dist(a, h) - SmokeFights._dist(b, h)
	StableSort.sort(stores, nearer)
	for q: SvProjection.Vec2 in stores:
		# Where Bagnaskiz may stand: his home, where he is, or two tiles from the store.
		var ats: Array[SvProjection.Vec2] = [SvProjection.Vec2.new(h.x, h.y), SvProjection.Vec2.new(w.gx, w.gy)]
		for b: int in 8:
			var bang: float = (float(b) / 8) * PI * 2
			ats.append(SvProjection.Vec2.new(q.x + JsMath.cos(bang) * 2, q.y + JsMath.sin(bang) * 2))
		for rr: float in [3.0, 3.6, 2.8, 4.2]:
			for k: int in 16:
				var ang: float = (float(k) / 16) * PI * 2
				var x: float = q.x + JsMath.cos(ang) * rr
				var y: float = q.y + JsMath.sin(ang) * rr
				if JsMath.hypot(x - h.x, y - h.y) >= leash - 0.3 or not SmokeFights._open(map, x, y):
					continue
				var at: SvProjection.Vec2 = null
				for a: SvProjection.Vec2 in ats:
					var d: float = JsMath.hypot(x - a.x, y - a.y)
					if (SmokeFights._dist(q, a) <= TOLL["REACH"] - 0.1 and d >= TOLL["MIN"] + 0.2 and d <= TOLL["RANGE"] - 0.3
							and SmokeFights._open(map, a.x, a.y)):
						at = a
						break
				if at != null:
					out.append({"at": at, "q": SvProjection.Vec2.new(q.x, q.y), "x": x, "y": y})
	return out


## One placing of `setOff`: false (and Zampanò put back) when Bagnaskiz is busy or the store would be off screen; else
## Zampanò there, the camera on him, Bagnaskiz's clock run down and Bagnaskiz at his place.
func _toll_place(spot: Dictionary) -> bool:
	var s: StoryScene = r.top() as StoryScene
	var w: Actor = SmokeFights._foe_of(_walk(), true)
	if s == null or w == null or w.foe.toll.phase != "ready":
		return false
	var p: Zampano = s.player
	var was: SvProjection.Vec2 = SvProjection.Vec2.new(p.gx, p.gy)
	p.set_grid_position(float(spot["x"]), float(spot["y"]))
	s.world.snap_camera()
	# Only a store on screen sets him off (storesInView): the view is narrow upright.
	var v: Depth.Rect = s.world.camera.view_rect()
	var q: SvProjection.Vec2 = spot["q"]
	var sx: float = (q.x - q.y) * 16
	var sy: float = (q.x + q.y) * 8
	if sx < v.x + 24 or sx > v.x + v.w - 24 or sy < v.y + 24 or sy > v.y + v.h - 24:
		p.set_grid_position(was.x, was.y)
		s.world.snap_camera()
		return false
	w.foe.toll.t = 0
	var at: SvProjection.Vec2 = spot["at"]
	w.set_grid_position(at.x, at.y)
	return true


## `setOff()`: Zampanò placed so that Bagnaskiz sets off (his clock run down): round a spare store (the nearest his
## home first), inside the fight's leash, the store on screen; Bagnaskiz at his home, where he stood when this was
## called, or two tiles from the store, at a toll's distance from Zampanò (he is put back there each time: he chases
## Zampanò meanwhile). A toll already under way: that one (its take over first, if he is taking). {} when none set off
## (`_last_why` says why).
func _toll_set_off() -> Dictionary:
	var now: Dictionary = _toll_state()
	if not now.is_empty() and now["phase"] == "go":
		return now
	if not now.is_empty() and now["phase"] == "take":
		_toll_until(func(st: Dictionary) -> bool: return st["phase"] == "ready", 200)
	var spots: Array[Dictionary] = _toll_spots()
	for spot: Dictionary in spots:
		if not _toll_place(spot):
			continue
		var go: Dictionary = _toll_until(func(st: Dictionary) -> bool: return st["phase"] == "go", 36)
		if not go.is_empty():
			return go
	# Why not (for the failure's message): the first spot again, one step, the gate's inputs.
	if not spots.is_empty():
		_last_why = _why(spots[0])
		_steps(1)
		var w: Actor = SmokeFights._foe_of(_walk(), true)
		_last_why += " -> " + ("%s t%s stun%s" % [w.foe.toll.phase, JsMath.to_fixed(w.foe.toll.t, 2),
			JsMath.to_fixed(w.foe.stun, 2)] if w != null else "null")
	else:
		_last_why = "no spot"
	return {}


## The gate's inputs at the first placing (the TS's `lastWhy` JSON), for a failure's message.
func _why(spot: Dictionary) -> String:
	var s: StoryScene = r.top() as StoryScene
	var c: WalkStep = _walk()
	var w: Actor = SmokeFights._foe_of(c, true)
	if s == null or w == null:
		return "no toll"
	var cb: Combat = c._combat
	var p: Zampano = s.player
	w.foe.toll.t = 0
	var at: SvProjection.Vec2 = spot["at"]
	w.set_grid_position(at.x, at.y)
	p.set_grid_position(float(spot["x"]), float(spot["y"]))
	s.world.snap_camera()
	var v: Depth.Rect = s.world.camera.view_rect()
	var spare: Array = cb.toll_stores.spare.call() if cb.toll_stores != null else []
	var in_view: int = 0
	for q: SvProjection.Vec2 in spare:
		var sx: float = (q.x - q.y) * 16
		var sy: float = (q.x + q.y) * 8
		if sx >= v.x + 18 and sx <= v.x + v.w - 18 and sy >= v.y + 18 and sy <= v.y + v.h - 18:
			in_view += 1
	var h: SvProjection.Vec2 = SmokeFights._home(cb, w)
	var f: CombatRules.Foe = w.foe
	var others: Array[String] = []
	for a: Actor in cb.foes:
		if a == w:
			continue
		var g: CombatRules.Foe = a.foe
		others.append("%s:%s%s%s" % [a.label, "R" if g != null and g.routed else "",
			g.rush.phase if g != null and g.rush != null else "", g.trick.phase if g != null and g.trick != null else ""])
	return JsJson.stringify({"phase": f.toll.phase, "t": f.toll.t, "stun": f.stun, "windup": f.windup, "routed": f.routed,
		"d": JsMath.to_fixed(JsMath.hypot(p.gx - w.gx, p.gy - w.gy), 2), "leash": (cb._def as Dictionary).get("leash"),
		"pHome": JsMath.to_fixed(JsMath.hypot(p.gx - h.x, p.gy - h.y), 2), "spare": float(spare.size()),
		"inView": float(in_view), "view": [v.x, v.y, v.w, v.h], "taken": cb.tolls_taken, "ctrl": p.controllable,
		"health": cb.health, "others": others, "active": true})


## `away()`: Zampanò far off (at the start: Bagnaskiz goes home), the toll's clock run down if he is ready.
func _toll_away() -> void:
	var s: StoryScene = r.top() as StoryScene
	var w: Actor = SmokeFights._foe_of(_walk(), true)
	if s != null and w != null:
		var st: SvProjection.Vec2 = s.marker("S")
		s.player.set_grid_position(st.x, st.y)
		s.world.snap_camera()
		if w.foe.toll.phase == "ready":
			w.foe.toll.t = 0
	_steps(4)


## `barkAt()`: Zampanò 1.2 tiles from him, on the far side from the store, and a bark.
func _bark_at() -> void:
	var s: StoryScene = r.top() as StoryScene
	var w: Actor = SmokeFights._foe_of(_walk(), true)
	if s == null or w == null:
		return
	var k: Toll.TollState = w.foe.toll
	var dx: float = w.gx - k.target.x
	var dy: float = w.gy - k.target.y
	var l: float = JsMath.hypot(dx, dy)
	if l == 0.0 or is_nan(l):
		l = 1
	s.player.set_grid_position(w.gx + (dx / l) * 1.2, w.gy + (dy / l) * 1.2)
	r.game.input.trigger("bark")


## `toToll(id)`: the sub-level played (`debugPlay`), then skips until the current walk has a toll-taking foe; the
## scene's notices and says recorded from then on.
func _to_toll(id: String) -> bool:
	r.story().debug_play(id)
	_steps(30)
	for k: int in 120:
		if not _toll_state().is_empty():
			_listen()
			return true
		if r.top() is StoryScene:
			(r.top() as StoryScene).debug_skip()
		_steps(6)
	return false


## The errors logged since the group started (the TS's page errors).
func _errors(from: int) -> PackedStringArray:
	return PackedStringArray(Runner._counter.errors.slice(from))


## `skipMidTake(id, seed, take)`: the walk skipped mid-take (or, `take` false, whatever he is doing): no error, his
## errand's foes gone.
func _skip_mid_take(id: String, seed_value: int, errors_from: int, take: bool = true) -> void:
	_toll_away()
	var mid: Dictionary = {}
	if take:
		mid = _toll_set_off()
		if not mid.is_empty():
			mid = _toll_until(func(x: Dictionary) -> bool: return x["phase"] == "take", 200)
	else:
		mid = _toll_state()
	if r.top() is StoryScene:
		(r.top() as StoryScene).debug_skip()
	_steps(6)
	# -1 when the top is no story scene (the TS's `__sv.top().actors.keys()` would throw there, failing the run).
	var left: int = -1
	if r.top() is StoryScene:
		left = 0
		for n: String in (r.top() as StoryScene).actors.keys():
			if n.begins_with("errand%d-" % seed_value):
				left += 1
	var errors: PackedStringArray = _errors(errors_from)
	r.check(not mid.is_empty() and left == 0 and errors.is_empty(),
		"%s: the walk skipped mid-take (%s): his errand's foes gone (%d), no error (%s)" % [id,
		mid["phase"] if not mid.is_empty() else "no take", left, " | ".join(errors)])


# --- 7.9's toll beside Jack (g)

## Jack among the 7.9 errand's foes (`cb.foes.find((a) => a.label === 'errand79-0')`).
const JACK: String = "errand79-0"


## Jack in the walk under way (his foe and its run-up), or null (the TS's reads of `j.foe.rush` throw there: a page
## error; here the checks that need him fail).
func _jack() -> Actor:
	var c: WalkStep = _walk()
	if c == null:
		return null
	for a: Actor in c._combat.foes:
		if a.label == JACK and a.foe != null and a.foe.rush != null:
			return a
	return null


## The first look of (g), each step while the toll is under way: null once Bagnaskiz's toll is over (`ready`); else
## Jack's run-up clock run down when he is ready, Zampanò three tiles from Jack at the first open bearing from `k`
## (never within a tile of the store: that would end the toll, not test the gate), and Jack's run-up phase. "" (never
## "ready") when the walk has no Bagnaskiz or no Jack (the TS's reads throw there).
func _jack_beside(k: int) -> Variant:
	var s: StoryScene = r.top() as StoryScene
	var w: Actor = SmokeFights._foe_of(_walk(), true)
	if s == null or w == null:
		return ""
	var j: Actor = _jack()
	if w.foe.toll.phase == "ready":
		return null
	if j == null:
		return ""
	if j.foe.rush.phase == "ready":
		j.foe.rush.t = 0
	var map: GameMap = s.world.map
	for b: int in 16:
		var ang: float = (float(k + b) / 16) * PI * 2
		var x: float = j.gx + JsMath.cos(ang) * 3
		var y: float = j.gy + JsMath.sin(ang) * 3
		if not SmokeFights._open(map, x, y):
			continue
		# Never on his store (that would end the toll, not test the gate).
		if JsMath.hypot(x - w.foe.toll.target.x, y - w.foe.toll.target.y) < 1:
			continue
		s.player.set_grid_position(x, y)
		break
	return j.foe.rush.phase


## `byStore(n)`: the `n`-th way to set him by a spare store (he 1.5 off it, Zampanò 3.2 off it, within the leash): his
## clock run down if he is ready, the camera on Zampanò; false when there is none (or no toll in the walk).
func _by_store(n: int) -> bool:
	var s: StoryScene = r.top() as StoryScene
	var c: WalkStep = _walk()
	var w: Actor = SmokeFights._foe_of(c, true)
	if s == null or w == null or c._combat.toll_stores == null:
		return false
	var cb: Combat = c._combat
	var map: GameMap = s.world.map
	var home: SvProjection.Vec2 = SmokeFights._home(cb, w)
	if home == null:
		return false
	var p: Zampano = s.player
	var k: int = 0
	for q: SvProjection.Vec2 in cb.toll_stores.spare.call():
		if JsMath.hypot(q.x - home.x, q.y - home.y) > 9:
			continue
		for a: int in 8:
			for b: int in 8:
				var fx: float = q.x + JsMath.cos((float(a) / 8) * PI * 2) * 1.5
				var fy: float = q.y + JsMath.sin((float(a) / 8) * PI * 2) * 1.5
				var px: float = q.x + JsMath.cos((float(b) / 8) * PI * 2) * 3.2
				var py: float = q.y + JsMath.sin((float(b) / 8) * PI * 2) * 3.2
				var d: float = JsMath.hypot(fx - px, fy - py)
				if (not SmokeFights._open(map, fx, fy) or not SmokeFights._open(map, px, py) or d < 2.6 or d > 5.5
						or JsMath.hypot(px - home.x, py - home.y) > 6.5):
					continue
				var before: int = k
				k += 1
				if before < n:
					continue
				w.set_grid_position(fx, fy)
				p.set_grid_position(px, py)
				s.world.snap_camera()
				if w.foe.toll.phase == "ready":
					w.foe.toll.t = 0
				return true
	return false


## The wound loop's look (an `ev` of the TS): Jack's run-up seen ('windup') and held there (its clock stopped): true;
## else his clock run down if he is ready, Zampanò three tiles from him at bearing `k` (where it is open), false.
func _wind_jack(k: int) -> bool:
	var s: StoryScene = r.top() as StoryScene
	var j: Actor = _jack()
	if s == null or j == null:
		return false
	if j.foe.rush.phase == "windup":
		j.foe.rush.t = 1.0e9
		return true
	if j.foe.rush.phase == "ready":
		j.foe.rush.t = 0
	var map: GameMap = s.world.map
	var ang: float = (float(k) / 16) * PI * 2
	var x: float = j.gx + JsMath.cos(ang) * 3
	var y: float = j.gy + JsMath.sin(ang) * 3
	if SmokeFights._open(map, x, y):
		s.player.set_grid_position(x, y)
	return false


## `jackRush(phase)`: Jack's run-up held ('windup', its clock stopped) or over ('ready', none to come).
func _jack_rush(phase: String) -> void:
	var j: Actor = _jack()
	if j == null:
		return
	j.foe.rush.phase = phase
	j.foe.rush.t = 1.0e9


## Whether a list of {text, color} has `text` said (in any colour).
static func _said_text(said: Array, text: String) -> bool:
	for x: Dictionary in said:
		if x["text"] == text:
			return true
	return false


## Whether a list of {text, color} has `text` said in `color`.
static func _said_in(said: Array, text: String, color: String) -> bool:
	for x: Dictionary in said:
		if x["text"] == text and x["color"] == color:
			return true
	return false


## How many of `notices` start with `prefix`.
static func _count_notices(notices: Array, prefix: String) -> int:
	var n: int = 0
	for t: String in notices:
		if t.begins_with(prefix):
			n += 1
	return n


## Whether a store of `spare` lies at `at` (within 1e-6).
static func _in_spare(spare: Array, at: SvProjection.Vec2) -> bool:
	for q: SvProjection.Vec2 in spare:
		if absf(q.x - at.x) < 1e-6 and absf(q.y - at.y) < 1e-6:
			return true
	return false


## story-smoke.mjs's `tollChecks`: Bagnaskiz's toll in the errands, every way it can go: he sets off for a spare store
## on screen and, left alone, takes it (one toll, a store gone, none counted, nothing saved changed, told once, his line
## in violet); a bark in the take stops him; Zampanò on the store first foils him; knocked down in the take, the paw
## comes off and the store and the count are kept; routed in the take, he runs with his own line; in 2.2, one toll and
## no other near him; in 7.9, crowned, one bully move at a time with Jack (his run-up held while the toll is under way,
## the toll waiting while the run-up is) and two tolls at most; the walk skipped as it stands or mid-take leaves no foe
## and no error. 6.1's cases (a to e) and 5.2's (h) are played as the TS plays them since phase 12, 7.9's (g) since
## phase 13 (see the header). Godot-only, after the checks: back to the title (Smoke._leave).
func toll() -> bool:
	var f: Flow = r.flow() as Flow
	var s: StoryFlow = r.story()
	if not r.check(f != null and s != null, "the full game's flow and story"):
		return false
	var errors_from: int = Runner._counter.errors.size()
	r._fresh_page(f)
	r._settle()
	Runner._clear_dir(Storage.dir)
	s.debug_reset()

	# 6.1: Bagnaskiz among the strays of Zara.
	var id: String = "6.1"
	r.check(_to_toll(id), "%s: the errand has a toll-taking foe" % id)
	var st: Dictionary = _toll_state()
	r.check(not st.is_empty() and st["name"] == "errand61-0" and st["key"] == "bagnaskiz" and st["foes"] == 6.0,
		"%s: he is Bagnaskiz, one of six (%s)" % [id, "%s %s %s" % [st["name"], st["key"], _n(st, "foes")]
		if not st.is_empty() else "null"])

	# (a) He sets off for a spare store on screen, and stands over it; left alone, he takes it.
	st = _toll_set_off()
	r.check(not st.is_empty(), "%s: Zampanò a few tiles off: he sets off (go)" % id)
	if not st.is_empty():
		var in_spare: bool = SmokeFights._in_spare(st["spare"], st["target"])
		var stand: float = SmokeFights._dist(st["stand"], st["target"])
		var dp: float = SmokeFights._dist(st["p"], st["target"])
		r.check(in_spare and absf(stand - TOLL["STAND"]) < 1e-6 and dp >= TOLL["TARGET_MIN"] - 1e-6 and dp <= TOLL["SEEN"] + 1e-6,
			"%s: a spare store (%s), his stand over it (%s), on screen (%s)" % [id, in_spare, JsMath.to_fixed(stand, 2),
			JsMath.to_fixed(dp, 2)])
		# Played alone (debugPlay) he has no sword yet: the bark-only notice; in the campaign, the other.
		r.check(SmokeFights._count_notices(st["notices"], "BAGNASKIZ'S TOLL") == 1,
			"%s: the toll told once (%s)" % [id, " / ".join(st["notices"])])
		var before: Dictionary = st
		var take: Dictionary = _toll_until(func(x: Dictionary) -> bool: return x["phase"] == "take" and x["anim"] == "eat", 200)
		r.check(not take.is_empty() and absf(float(take["rate"]) - TOLL["RATE"]) < 0.02,
			"%s: on the stand, his paw over it (%s)" % [id, "%s x%s" % [take["anim"], JsMath.to_fixed(float(take["rate"]), 3)]
			if not take.is_empty() else "null"])
		var done: Dictionary = {}
		if not take.is_empty():
			done = _toll_until(func(x: Dictionary) -> bool: return x["phase"] == "ready", 200)
		if not done.is_empty():
			_steps(80)
		st = _toll_state()
		var gone: bool = not st.is_empty() and not SmokeFights._in_spare(st["spare"], before["target"])
		r.check(not done.is_empty() and st["taken"] == 1.0 and st["remaining"] == float(before["remaining"]) - 1
			and st["collected"] == before["collected"] and st["saved"] == before["saved"] and gone,
			"%s: taken: one toll (%s), a store gone (%s/%s), none counted (%s), nothing saved changed (%s)" % [id,
			_n(st, "taken"), _n(st, "remaining"), _n(before, "remaining"), _n(st, "collected"),
			(st["saved"] == before["saved"]) if not st.is_empty() else "null"])
		r.check(not st.is_empty() and SmokeFights._count_notices(st["notices"], "HE TOOK HIS TOLL") == 1
			and SmokeFights._said_in(st["said"], "THE USUAL APOLOGY.", "#a77bff"), "%s: told once, his line said in violet" % id)

	# (b) A bark in the take stops it: the store stays.
	_toll_away()
	st = _toll_set_off()
	var taking: Callable = func(x: Dictionary) -> bool: return x["phase"] == "take"
	var tr: Dictionary = _traced_if(st, taking)
	var take_b: Dictionary = tr["st"]
	if not take_b.is_empty():
		_bark_at()
		_steps(2)
		st = _toll_state()
		r.check(st.get("phase") == "ready" and absf(float(st.get("t", NAN)) - TOLL["COOLDOWN"]) < 0.1
			and st.get("taken") == take_b["taken"] and st.get("remaining") == take_b["remaining"] and st.get("anim") != "eat",
			"%s: a bark in the take stops him (%s, wait %s): no store taken (%s, %s/%s), the paw off (%s)" % [id,
			st.get("phase"), JsMath.to_fixed(float(st.get("t", NAN)), 2), _n(st, "taken"), _n(st, "remaining"),
			_n(take_b, "remaining"), st.get("anim")])
	else:
		r.check(false, "%s: a second toll reaches the take (%s)" % [id, tr["log"]])

	# (c) Zampanò on the store first: foiled, and the store is his.
	_toll_away()
	_steps(70)
	st = _toll_set_off()
	if not st.is_empty():
		var sc: StoryScene = r.top() as StoryScene
		var w: Actor = SmokeFights._foe_of(_walk(), true)
		sc.player.set_grid_position(w.foe.toll.target.x, w.foe.toll.target.y)
		_steps(1)
		var after: Dictionary = _toll_state()
		r.check(after.get("phase") == "ready" and after.get("collected") == float(st["collected"]) + 1
			and after.get("taken") == st["taken"],
			"%s: Zampanò on the store first: foiled (%s), his to count (%s/%s), no toll (%s)" % [id, after.get("phase"),
			_n(after, "collected"), _n(st, "collected"), _n(after, "taken")])
	else:
		r.check(false, "%s: a third toll sets off" % id)

	# (d) Knocked down in the take: the paw off, the store kept, the toll's count kept, his clock back to FIRST.
	_toll_away()
	st = _toll_set_off()
	var eating: Callable = func(x: Dictionary) -> bool: return x["phase"] == "take" and x["anim"] == "eat"
	tr = _traced_if(st, eating)
	var take_d: Dictionary = tr["st"]
	if not take_d.is_empty():
		var walk: WalkStep = _walk()
		walk._combat.on_knocked_down.call()
		_steps(2)
		st = _toll_state()
		r.check(st.get("anim") != "eat" and st.get("rate") == 1.0 and st.get("remaining") == take_d["remaining"]
			and st.get("taken") == take_d["taken"] and st.get("phase") == "ready" and float(st.get("t", NAN)) > TOLL["FIRST"] - 0.1,
			"%s: knocked down in the take: the paw off (%s x%s), the store kept (%s/%s), tolls kept (%s), clock %s" % [id,
			st.get("anim"), _n(st, "rate"), _n(st, "remaining"), _n(take_d, "remaining"), _n(st, "taken"),
			JsMath.to_fixed(float(st.get("t", NAN)), 2)])
	else:
		r.check(false, "%s: a fourth toll reaches the take (%s)" % [id, tr["log"]])

	# (e) Routed in the take: he runs, the store stays, his own line.
	_toll_away()
	st = _toll_set_off()
	tr = _traced_if(st, taking)
	var take_e: Dictionary = tr["st"]
	if not take_e.is_empty():
		SmokeFights._foe_of(_walk(), true).foe.hp = 0.5
		_bark_at()
		_steps(2)
		st = _toll_state()
		r.check(st.get("routed") == true and st.get("anim") != "eat" and st.get("remaining") == take_e["remaining"]
			and SmokeFights._said_in(st.get("said", []), "SEE YOU AT THE BOWL.", "#a77bff"),
			"%s: routed in the take: he runs (%s, %s), the store stays (%s/%s), \"SEE YOU AT THE BOWL.\"" % [id,
			st.get("routed"), st.get("anim"), _n(st, "remaining"), _n(take_e, "remaining")])
	else:
		r.check(false, "%s: a fifth toll reaches the take (%s)" % [id, tr["log"]])
	_steps(120)

	# (f) 2.2: two spare alms, one toll; then none, however long he stays near.
	r.check(_to_toll("2.2"), "2.2: the errand has a toll-taking foe")
	st = _toll_state()
	r.check(not st.is_empty() and st["name"] == "errand22-1" and st["key"] == "bagnaskiz" and st["foes"] == 4.0,
		"2.2: he is Bagnaskiz among the cutpurses, one of four (%s)" % ("%s %s %s" % [st["name"], st["key"], _n(st, "foes")]
		if not st.is_empty() else "null"))
	st = _toll_set_off()
	r.check(not st.is_empty() and (st["notices"] as Array).has("BAGNASKIZ'S TOLL: BARK, OR TAKE IT FIRST"),
		"2.2: no sword yet: the bark-only notice (%s)" % (" / ".join(st["notices"]) if not st.is_empty() else "null"))
	var two: Dictionary = {}
	if not st.is_empty():
		two = _toll_until(func(x: Dictionary) -> bool: return x["taken"] == 1.0, 400)
	var over: float = (float(two["remaining"]) - (float(two["need"]) - float(two["collected"]))) if not two.is_empty() else NAN
	r.check(not two.is_empty() and (two["spare"] as Array).is_empty() and over == 1.0,
		"2.2: one toll taken (%s), none spare after it (%s), one over the quota (%s)" % [_n(two, "taken"),
		str((two["spare"] as Array).size()) if not two.is_empty() else "null", JsNumber.to_str(over) if not two.is_empty() else "null"])
	if not two.is_empty():
		var went: bool = false
		var k: int = 0
		while k < 60 and not went:
			var sc: StoryScene = r.top() as StoryScene
			var w: Actor = SmokeFights._foe_of(_walk(), true)
			if sc != null and w != null:
				for b: int in 16:
					var ang: float = (float(k + b) / 16) * PI * 2
					var x: float = w.gx + JsMath.cos(ang) * 3.6
					var y: float = w.gy + JsMath.sin(ang) * 3.6
					if not SmokeFights._open(sc.world.map, x, y):
						continue
					sc.player.set_grid_position(x, y)
					break
			_steps(10)
			went = _toll_state().get("phase") != "ready"
			k += 1
		r.check(not went, "2.2: 600 steps near him with one store over the quota: no other toll")
	# No toll left to take here: the walk skipped as it stands.
	_skip_mid_take("2.2", 22, errors_from, false)

	# (g) 7.9: crowned; two tolls at most; one bully move at a time with Jack.
	r.check(_to_toll("7.9"), "7.9: the errand has a toll-taking foe")
	st = _toll_state()
	r.check(not st.is_empty() and st["name"] == "errand79-5" and st["key"] == "bagnaskizEmperor" and st["foes"] == 7.0,
		"7.9: he is Bagnaskiz crowned, one of seven (%s)" % ("%s %s %s" % [st["name"], st["key"], _n(st, "foes")]
		if not st.is_empty() else "null"))
	# Jack's run-up held while the toll is under way.
	st = _toll_set_off()
	var held: bool = not st.is_empty()
	if not st.is_empty():
		for k: int in 120:
			var jack: Variant = _jack_beside(k)
			if jack == null:
				break
			if jack != "ready":
				held = false
			if jack == "":
				break
			_steps(1)
	r.check(held, "7.9: Jack's run-up waits while the toll is under way%s" % ("" if not st.is_empty()
		else " (no set-off: %s)" % _last_why))
	# ...and the toll waits while Jack's run-up or run is. Jack's real run-up, held (its clock stopped); Bagnaskiz set by
	# a spare store with Zampanò in reach, his clock run down, every step for 30: no toll. Then the control, the same
	# placing with the run-up over: the toll must set off, or the wait would prove nothing (the review). The first
	# placing that passes the control.
	_toll_away()
	var wound: bool = false
	var kw: int = 0
	while kw < 300 and not wound:
		wound = _wind_jack(kw)
		if not wound:
			_steps(1)
		kw += 1
	r.check(wound, "7.9: Jack's run-up seen (and held)")
	var gate: Dictionary = {}
	var placing: int = 0
	while wound and placing < 60 and gate.is_empty():
		var waited: bool = true
		var placed: bool = true
		var kp: int = 0
		while kp < 30 and placed:
			placed = _by_store(placing)
			_steps(1)
			if _toll_state().get("phase") != "ready":
				waited = false
			kp += 1
		if not placed:
			break
		# The control: the run-up over, the same placing.
		_jack_rush("ready")
		var set_off: bool = false
		var kc: int = 0
		while kc < 3 and not set_off:
			_by_store(placing)
			_steps(1)
			set_off = _toll_state().get("phase") == "go"
			kc += 1
		if set_off:
			gate = {"n": placing, "waited": waited}
		else:
			_jack_rush("windup")
		placing += 1
	r.check(not gate.is_empty() and gate["waited"],
		("7.9: the toll waits while Jack's run-up is under way, 30 steps by a spare store, and sets off once it is over"
		+ " (placing %s)") % (str(gate["n"]) if not gate.is_empty() else "null"))
	# Jack held off for the rest ('ready', his clock stopped), even if the check above failed with him held in his run-up:
	# only the tolls here (the review). The control's toll ends first.
	_jack_rush("ready")
	_toll_until(func(x: Dictionary) -> bool: return x["phase"] == "ready", 400)
	# Two tolls, then none although stores are still spare. His home has one store in reach; the second toll comes once
	# he has chased Zampanò elsewhere: here he is put by another spare store.
	_toll_away()
	var kt: int = 0
	while kt < 60 and float(_toll_state().get("taken", NAN)) < 2:
		if not _by_store(kt):
			break
		var go: Dictionary = _toll_until(func(x: Dictionary) -> bool: return x["phase"] == "go", 36)
		if not go.is_empty():
			_toll_until(func(x: Dictionary) -> bool: return x["phase"] == "ready", 400)
		kt += 1
	_steps(80)
	st = _toll_state()
	var over_quota: float = (float(st["remaining"]) - (float(st["need"]) - float(st["collected"]))) if not st.is_empty() \
		else NAN
	r.check(not st.is_empty() and st["taken"] == 2.0 and (st["spare"] as Array).is_empty() and over_quota >= 2
		and SmokeFights._said_text(st["said"], "AND THE OTHER ONE."),
		"7.9: two tolls (%s), then none (%s) with %s still over the quota; \"AND THE OTHER ONE.\"" % [_n(st, "taken"),
		str((st["spare"] as Array).size()) if not st.is_empty() else "null",
		JsNumber.to_str(over_quota) if not st.is_empty() else "null"])
	# Two tolls taken: none left; the walk skipped as it stands.
	_skip_mid_take("7.9", 79, errors_from, false)

	# (h) 3.2 and 5.2: the foe and one toll set off.
	for row: Array in [["3.2", "errand32-1", 6], ["5.2", "errand52-2", 6]]:
		var rid: String = row[0]
		r.check(_to_toll(rid), "%s: the errand has a toll-taking foe" % rid)
		st = _toll_state()
		r.check(not st.is_empty() and st["name"] == row[1] and st["key"] == "bagnaskiz" and st["foes"] == float(row[2]),
			"%s: he is Bagnaskiz, one of %d (%s)" % [rid, row[2], "%s %s %s" % [st["name"], st["key"], _n(st, "foes")]
			if not st.is_empty() else "null"])
		st = _toll_set_off()
		r.check(not st.is_empty(), "%s: he sets off for a store" % rid)
		_skip_mid_take(rid, 32 if rid == "3.2" else 52, errors_from)
	var errors: PackedStringArray = _errors(errors_from)
	r.check(errors.is_empty(), "no page error (%s)" % " | ".join(errors))
	# (The TS starts the page's loop again: the runner keeps it stopped.) Godot-only: the title, nothing saved.
	r._leave(f, s)
	return true
