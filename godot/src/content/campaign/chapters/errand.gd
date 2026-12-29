## Port of src/content/campaign/chapters/errand.ts
## The errand: each level's long walk over a big stage, with period things to gather and foes to
## bark off or fight, as the Green Zone walk (1.0) has its treats and its bully. Every level from 2
## to 8 holds at least that walk's action time (`npm run playtest` checks it). The things lie where
## the script puts them (`at`) or scattered by the errand's seed (the same every time, spread
## evenly over `area`); the foes wait where they stand and come at him when he comes near. Knocked
## down, he gets up where he fell and the foes already routed stay routed.
##
## Godot (docs/godot-port/reference/phase10-design-note.md): `class_name Errand`. The TS's interfaces are Dictionaries
## with the TS's camelCase keys, in the TS literal's order: an ErrandDef (`objective`, `counter`, `things`, `need`,
## `seed`, `area`, `foes`, `fight`, `kit`, `walk`), an ErrandThing (`sprite`, `label`, `count`, `area`, `at`,
## `effects`, `kind`, `detail`), an ErrandFoe (`who`, `at`, `cutOff`, `trick`, `toll`), a Rect (`x`, `y`, `w`, `h`); a
## grid point a SvProjection.Vec2, a marker a String; an absent key the TS's undefined (read with `.get` and JS
## truthiness, `WalkStep._truthy`). A Pickup is phase 08's Dictionary, built in the TS's order (`kind`, `label`,
## `sprite`, `bob`, then `effects`, `detail` when given, then `at`). `errand()` is a helper of the recording mode
## (story/steps/s.gd's header): it notes its call (`errand`, [def]) and returns the `S.call_fn` step the TS returns,
## whose closure captures `def` and nothing that holds it back. The TS's throws are `push_error` with the TS's message
## and a return. A failed placement returns an empty list. No foe is added until all checks pass.
## A Rect's numbers are whole tiles (every area the chapters write): `freeTiles` walks them as
## ints; the loops over `count` and `CANDIDATES` count as the TS's (`n < count`).
class_name Errand
extends RefCounted

## What a foe who cuts across shouts as his run-up starts (in turn), unless the fight says otherwise.
const CUT_OFF_LINES: Array[String] = ["NOT THIS WAY, SIGNOR!", "THIS WAY IS SHUT!", "GO ROUND, LITTLE KNIGHT!"]

## What a foe who plays a dirty trick says (Watson's "..., MAN"), unless the fight says otherwise.
const TRICK_LINES: Dictionary = {
	"go": "BACK IN A MINUTE, MAN.",
	"drop": "OOPS, MAN.",
	"stopped": "ALL RIGHT, MAN. ALL RIGHT.",
	"foiled": "FAST, MAN.",
	"yuck": "MIND YOUR STEP, MAN.",
}

## What Bagnaskiz says over a toll (the 1.3 bowl: "SIGNOR VILLANO. YOU KNOW THE TOLL. THE USUAL APOLOGY."), unless the
## fight says otherwise.
const TOLL_LINES: Dictionary = {
	"go": "SIGNOR VILLANO. YOU KNOW THE TOLL.",
	"take": "THE USUAL APOLOGY.",
	"again": "AND THE OTHER ONE.",
	"stopped": "...",
	"foiled": "YOU CAN PAY, LATER.",
	"routed": "SEE YOU AT THE BOWL.",
}


## The free tiles a thing may lie on: walkable, no prop, reachable from where he stands.
static func _free_tiles(ctx: StoryScene, area: Dictionary, reach: PackedInt32Array) -> Array[SvProjection.Vec2]:
	var map: GameMap = ctx.world.map
	var p: Zampano = ctx.player
	var out: Array[SvProjection.Vec2] = []
	var ax: int = int(area["x"])
	var ay: int = int(area["y"])
	for j: int in range(ay, ay + int(area["h"])):
		for i: int in range(ax, ax + int(area["w"])):
			if not map.in_bounds(i, j) or not map.is_walkable(i, j) or map.prop_at(i, j) != null or reach[map.index(i, j)] < 0:
				continue
			var c: SvProjection.Vec2 = SvProjection.Vec2.new(i + 0.5, j + 0.5)
			if JsMath.hypot(c.x - p.gx, c.y - p.gy) < Config.STORY.ERRAND.START_CLEAR:
				continue
			out.append(c)
	return out


## Where each thing lies (pure given the map: tests and the lock rely on it). Scattered things are
## placed one by one at the best of a few random free tiles, the farthest from those already placed.
static func errand_pickups(ctx: StoryScene, def: Dictionary) -> Array:
	var map: GameMap = ctx.world.map
	var reach: PackedInt32Array = PackedInt32Array()
	var rng: Rng = Rng.new(float(def["seed"]))
	var placed: Array[SvProjection.Vec2] = []
	var out: Array = []
	var whole: Dictionary = {"x": 0.0, "y": 0.0, "w": float(map.width), "h": float(map.height)}
	for t: Dictionary in def["things"]:
		var base: Dictionary = {
			"kind": t["kind"] if t.get("kind") != null else "relic",
			"label": t["label"],
			"sprite": t["sprite"],
			"bob": true,
		}
		if WalkStep._truthy(t.get("effects")):
			base["effects"] = t["effects"]
		if WalkStep._truthy(t.get("detail")):
			base["detail"] = t["detail"]
		for m: Variant in (t["at"] if t.get("at") != null else []):
			var at: SvProjection.Vec2 = ctx.marker(m)
			placed.append(at)
			out.append(base.merged({"at": at}, true))
		if not WalkStep._truthy(t.get("count")):
			continue
		var area: Variant = t.get("area")
		if area == null:
			area = def.get("area")
		if area == null:
			area = whole
		# Every kind of scattered item uses the same start and the same map.
		if reach.is_empty():
			reach = map.bfs(floori(ctx.player.gx), floori(ctx.player.gy))
		var free: Array[SvProjection.Vec2] = Errand._free_tiles(ctx, area, reach)
		if free.is_empty():
			push_error("errand %s: no free tile for %s" % [JsJson.number_text(float(def["seed"])), t["label"]])
			return []
		var n: float = 0
		while n < float(t["count"]):
			n += 1
			var best: SvProjection.Vec2 = free[0]
			var bd: float = -1
			var k: float = 0
			while k < Config.STORY.ERRAND.CANDIDATES:
				k += 1
				var c: SvProjection.Vec2 = free[int(rng.int_in(0, free.size() - 1))]
				var d: float = INF
				for q: SvProjection.Vec2 in placed:
					d = JsMath.min(d, JsMath.hypot(c.x - q.x, c.y - q.y))
				if d > bd:
					best = c
					bd = d
			placed.append(best)
			out.append(base.merged({"at": best}, true))
	if out.is_empty():
		push_error("errand %s: nothing to gather" % JsJson.number_text(float(def["seed"])))
	return out


## The errand's steps: its foes take their places, then the walk; the foes leave after it.
static func errand(def: Dictionary) -> Step:
	if S.is_recording():
		S.note("errand", [def])
	return S.call_fn(func(ctx: StoryScene) -> void: Errand._start(ctx, def))


## Prepare the whole errand before changing the stage. An invalid definition has no walk to take its foes away.
static func _start(ctx: StoryScene, def: Dictionary) -> void:
	var foes: Array = def["foes"] if def.get("foes") != null else []
	var id: String = JsJson.number_text(float(def["seed"]))
	var names: Array = []
	var cut_off: Array = []
	var trick: Array = []
	var toll: Array = []
	for k: int in foes.size():
		var f: Dictionary = foes[k]
		var actor_name: String = "errand%s-%d" % [id, k]
		names.append(actor_name)
		if WalkStep._truthy(f.get("cutOff")):
			cut_off.append(actor_name)
		if WalkStep._truthy(f.get("trick")):
			trick.append(actor_name)
		if WalkStep._truthy(f.get("toll")):
			toll.append(actor_name)
	if toll.size() > 1:
		push_error("errand %s: only one foe can take a toll" % id)
		return
	for f: Dictionary in foes:
		if not WalkStep._truthy(f.get("toll")):
			continue
		if WalkStep._truthy(f.get("cutOff")) or WalkStep._truthy(f.get("trick")):
			push_error("errand %s: %s cannot take a toll and make another move" % [id, f["who"]])
			return
		# Without the paw drawn, the store would vanish out of nowhere.
		var key: String = ctx.dress(f["who"])
		if not Manifest.CHARACTERS.has(key) or Manifest.CHARACTERS[key].anims.get("eat") == null:
			push_error("errand %s: %s (%s) has no eat clip for a toll" % [id, f["who"], key])
			return
	for f: Dictionary in foes:
		if not WalkStep._truthy(f.get("trick")):
			continue
		if WalkStep._truthy(f.get("cutOff")):
			push_error("errand %s: %s cannot both cut across and play a dirty trick" % [id, f["who"]])
			return
		# Without the squat drawn, the trick would leave a pile out of nowhere.
		var key: String = ctx.dress(f["who"])
		if not Manifest.CHARACTERS.has(key) or Manifest.CHARACTERS[key].anims.get("poop") == null:
			push_error("errand %s: %s (%s) has no poop clip for a dirty trick" % [id, f["who"], key])
			return
	var pickups: Array = Errand.errand_pickups(ctx, def)
	if pickups.is_empty():
		return
	var need: float = minf(float(def["need"]) if def.get("need") != null else float(pickups.size()), float(pickups.size()))
	# A toll takes only stores over the quota plus KEEP: with none, it could never start.
	if not toll.is_empty() and pickups.size() - need <= Config.COMBAT.TOLL.KEEP:
		push_error("errand %s: a toll needs more stores than the quota plus KEEP (%d for %s)" % [
			id, pickups.size(), JsJson.number_text(need)])
		return
	var walk_def: Dictionary = (def["walk"] as Dictionary).duplicate() if def.get("walk") != null else {}
	walk_def["objective"] = def["objective"]
	walk_def["counter"] = def["counter"]
	walk_def["pickups"] = pickups
	walk_def["need"] = need
	walk_def["restartHere"] = true
	if WalkStep._truthy(def.get("kit")):
		walk_def["kit"] = def["kit"]
	if not names.is_empty():
		var own: Variant = def.get("fight")
		var fight: Dictionary = (own as Dictionary).duplicate() if own != null else {}
		fight["foes"] = names
		fight["keepRouted"] = true
		if not cut_off.is_empty():
			fight["cutOff"] = cut_off
			fight["cutOffLines"] = own["cutOffLines"] if own != null and own.get("cutOffLines") != null else CUT_OFF_LINES
		if not trick.is_empty():
			fight["trick"] = trick
			fight["trickLines"] = own["trickLines"] if own != null and own.get("trickLines") != null else TRICK_LINES
		if not toll.is_empty():
			fight["toll"] = toll
			fight["tollLines"] = own["tollLines"] if own != null and own.get("tollLines") != null else TOLL_LINES
		walk_def["fight"] = fight
	for k: int in foes.size():
		var f: Dictionary = foes[k]
		ctx.add_actor(names[k], f["who"], f["at"], {"kind": "idle", "face": "player"})
	var leave: Callable = func(c: StoryScene) -> void:
		for n: String in names:
			c.remove_actor(n)
	ctx.insert([S.walk(walk_def), S.call_fn(leave)] as Array[Step])
