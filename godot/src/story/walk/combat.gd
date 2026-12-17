## Port of src/story/walk/combat.ts
## A fight inside a walk (`walk({ fight })`): these actors chase Zampanò and swing at him.
## Rules in systems/combat/index.ts, numbers in COMBAT (config/).
##
## (Replaces the phase 08 stub; its public names stay, as walk_step.gd and its autopilot call them. A FightDef, a
## TrickLines and a TollLines are Dictionaries with the TS's camelCase keys (docs/godot-port/reference/
## phase10-design-note.md): `foes`, `rout`, `health`, `hp`, `speed`, `radius`, `leash`, `routLines`, `swordCost`,
## `swordCostText`, `knockedText`, `parry`, `cutOff`, `cutOffLines`, `trick`, `trickLines`, `toll`, `tollLines`,
## `keepRouted`; an absent key is the TS's undefined, read with `.get` and JS truthiness (`_truthy`); `d.hp ??
## COMBAT.FOE.HP` is a null check. A DifficultyLevel is its Dictionary in Config.DIFFICULTY.LEVELS.
## Names: `maxHealth` is `max_health`, `tollsTaken` `tolls_taken`, `tollStores` `toll_stores` (a `Combat.TollStores` of
## three Callables: the walk's bound methods), `pickupSpots` `pickup_spots` (a Callable, () -> Array of Vec2),
## `onKnockedDown` `on_knocked_down` (a Callable, () -> void), `pileSpots` `pile_spots` (a read-only property),
## `forgivesKnockdown` `forgives_knockdown`, `nearestStanding` `nearest_standing`, `raiseShield` `raise_shield`; the
## getters `active`, `forgives_knockdown`, `need`, `won` are read-only properties; the privates `_`-prefixed in
## snake_case (`_level`, `_markers`, `_snapshots`, `_strike_cd`, `_bark_cd`, `_guard_pulse`, `_was_guarding`, `_swing`,
## `_swing_angle`, `_bark_ring`, `_invuln`, `_told`, `_last_at`, `_cut_off_line`, `_has_tricks`, `_piles`,
## `_trick_voice`, `_trick_line`, `_has_tolls`, `_def`; `_arm`, `_chase`, `_show_health`, `_knighted`, `_face_nearest`,
## `_land`, `_update_foes`, `_hurt`, `_update_rush`, `_is_engaged`, `_toll_engaged`, `_update_trick`, `_update_toll`,
## `_drop`, `_update_piles`, `_yuck`, `_trick_say`, `_update_trick_voice`, `_end_squats`, `_end_tolls`, `_clear_piles`,
## `_swing_coming`, `_incoming_rusher`). The private `draw` is `_draw_marks` (the stub's name; CanvasItem owns `_draw`).
## The TS's `Set<string>` told is a Dictionary of String -> true, its `Map<Actor, Point>` lastAt a Dictionary keyed by
## the Actor; `foes.map((x) => x.foe)` is `_foe_states()`. The TS interfaces and the object types it builds are inner
## classes: `Snapshot` (actor, at, behavior, cut_off, trick, toll), `Pile` (DirtyTrick.Pile plus its prop `e`: the TS's
## `Pile & { e }`), `TrickLine` (actor, text, color), `Coming` (actor, due: swingComing's and incomingRusher's result).
## The TS's local `const S = COMBAT.SWORD` is `SWORD` (a local named `S` shadows the story's global class S).
## A TS `throw` is `push_error` with the TS message and a return. The knockdown's `call(() => this.onKnockedDown?.())`
## is a ControlSteps step whose Callable is the bound method `_knocked_down_call`: Combat stores no lambda over itself
## and holds nothing of the scene (it is held by the WalkStep, the steps by the scene's runner).
## `animationDuration(clip)` is `AnimationTiming.animation_duration(def)`, `CHARACTERS[key].anims.poop`
## `Manifest.CHARACTERS[key].anims.get("poop")`; `a.sprite.tint = 0xffffff` is `self_modulate` white.)
class_name Combat
extends RefCounted


## The walk's view of its stores for a toll (the TS's `{ spare(), lies(at), take(at) }`): `spare` () -> Array of
## SvProjection.Vec2, `lies` (Vec2) -> bool, `take` (Vec2) -> bool.
class TollStores extends RefCounted:
	var spare: Callable
	var lies: Callable
	var take: Callable

	func _init(p_spare: Callable, p_lies: Callable, p_take: Callable) -> void:
		spare = p_spare
		lies = p_lies
		take = p_take


## A foe as the fight started (the TS interface Snapshot).
class Snapshot extends RefCounted:
	var actor: Actor
	var at: SvProjection.Vec2
	## A Behavior (a Dictionary, as Actor keeps it).
	var behavior: Dictionary
	## He cuts across (FightDef.cutOff).
	var cut_off: bool
	## He plays a dirty trick (FightDef.trick).
	var trick: bool
	## He takes a toll (FightDef.toll).
	var toll: bool

	func _init(p_actor: Actor, p_at: SvProjection.Vec2, p_behavior: Dictionary, p_cut_off: bool, p_trick: bool,
			p_toll: bool) -> void:
		actor = p_actor
		at = p_at
		behavior = p_behavior
		cut_off = p_cut_off
		trick = p_trick
		toll = p_toll


## A pile left by a dirty trick and its prop (the TS's `Pile & { e: PropEntity }`).
class Pile extends DirtyTrick.Pile:
	var e: PropEntity

	func _init(p_at: SvProjection.Vec2, p_inside: bool, p_e: PropEntity) -> void:
		super(p_at, p_inside)
		e = p_e


## A tricking foe's line waiting (the TS's `{ actor, text, color }`).
class TrickLine extends RefCounted:
	var actor: Actor
	var text: String
	var color: String

	func _init(p_actor: Actor, p_text: String, p_color: String) -> void:
		actor = p_actor
		text = p_text
		color = p_color


## A blow coming and the seconds before it lands (the TS's `{ actor, due }`).
class Coming extends RefCounted:
	var actor: Actor
	var due: float

	func _init(p_actor: Actor, p_due: float) -> void:
		actor = p_actor
		due = p_due


var foes: Array[Actor] = []
var health: float = 0.0
var max_health: float = 0.0
## OPTIONS > DIFFICULTY as the fight started (config/difficulty.ts): hearts, swings, chase, knockdowns.
var _level: Dictionary = Config.DIFFICULTY.LEVELS["knight"]
var routed: float = 0.0
## The shield is up this step.
var guarding: bool = false
## The rings under the foes (decal layer) and the blows, shield and pips (fx layer).
var _markers: CombatMarkers = CombatMarkers.new()
var _snapshots: Array[Snapshot] = []
var _strike_cd: float = 0.0
var _bark_cd: float = 0.0
var _guard_pulse: float = 0.0
var _was_guarding: bool = false
var _swing: float = 0.0
var _swing_angle: float = 0.0
var _bark_ring: float = 0.0
var _invuln: float = 0.0
var _told: Dictionary = {}
## The cutting foes' feet at the last step (a run that makes no way has hit something). Actor -> Vec2.
var _last_at: Dictionary = {}
## The next of FightDef.cutOffLines.
var _cut_off_line: int = 0
## A foe of this fight plays a dirty trick (FightDef.trick): a cut-off waits for his trick to end.
var _has_tricks: bool = false
## The piles left by dirty tricks (until a knockdown or the walk's end).
var _piles: Array[Pile] = []
## A tricking foe's lines, one at a time (TRICK.LINE_GAP): the wait left, and the newest line waiting.
var _trick_voice: float = 0.0
var _trick_line: TrickLine = null
## A foe of this fight takes a toll (FightDef.toll): a cut-off waits for his toll to end too.
var _has_tolls: bool = false
## Stores taken by tolls this walk: never given back, kept over a knockdown (COMBAT.TOLL.TAKES).
var tolls_taken: float = 0.0
## Set by the walk: the stores a toll may take now (spare ones; none past TAKES or the quota),
## whether a store still lies at a point, and taking it (false: not allowed any more).
var toll_stores: TollStores = null
## Set by the walk: where the stores still wanted lie (grid points; none once its quota is met).
## A trick goes beside one; taken first, it foils the trick. () -> Array of Vec2.
var pickup_spots: Callable = Callable()
## The FightDef, a Dictionary (null: no fight).
var _def: Variant = null


func _init(def: Variant) -> void:
	_def = def


var active: bool:
	get:
		return _def != null


## Knocked down at SQUIRE (DifficultyLevel.FORGIVE_KNOCKDOWN), as the fight started: the walk
## reads it here so one knockdown follows one level (WalkStep.reset).
var forgives_knockdown: bool:
	get:
		return bool(_level["FORGIVE_KNOCKDOWN"])


## How many routed foes finish the fight.
var need: float:
	get:
		if _def == null:
			return 0.0
		var rout: Variant = (_def as Dictionary).get("rout")
		return JsMath.min(float(rout) if rout != null else float(foes.size()), float(foes.size()))


var won: bool:
	get:
		return _def == null or routed >= need


func start(ctx: StoryScene) -> void:
	var world: World = ctx.world
	_markers.attach(world.decal_layer, world.fx_layer)
	if _def == null:
		return
	var d: Dictionary = _def
	_level = Config.DIFFICULTY.LEVELS[ctx.game.difficulty]
	max_health = CombatRules.hearts_for(float(d["health"]) if d.get("health") != null else Config.COMBAT.HEALTH, _level)
	health = max_health
	for foe_name: String in d["foes"]:
		var a: Actor = ctx.actor(foe_name)
		var cut_off: bool = d.get("cutOff") != null and (d["cutOff"] as Array).has(foe_name)
		var trick: bool = d.get("trick") != null and (d["trick"] as Array).has(foe_name)
		var toll: bool = d.get("toll") != null and (d["toll"] as Array).has(foe_name)
		if cut_off and trick:
			push_error("fight: %s cannot both cut across and play a dirty trick" % foe_name)
			return
		if toll and (cut_off or trick):
			push_error("fight: %s cannot take a toll and make another move" % foe_name)
			return
		foes.push_back(a)
		_snapshots.push_back(Snapshot.new(a, SvProjection.Vec2.new(a.gx, a.gy), a.behavior, cut_off, trick, toll))
	var tolls: int = 0
	for s: Snapshot in _snapshots:
		if s.toll:
			tolls += 1
	if tolls > 1:
		push_error("fight: only one foe can take a toll")
		return
	_has_tricks = false
	for s: Snapshot in _snapshots:
		if s.trick:
			_has_tricks = true
			break
	_has_tolls = false
	for s: Snapshot in _snapshots:
		if s.toll:
			_has_tolls = true
			break
	_arm(ctx)


## Every foe at full HP, hostile, coming for him (with `keepRouted`, every foe not routed).
func _arm(ctx: StoryScene, keep_routed: bool = false) -> void:
	var d: Dictionary = _def
	for s: Snapshot in _snapshots:
		var a: Actor = s.actor
		if keep_routed and a.foe != null and a.foe.routed:
			continue
		a.foe = CombatRules.new_foe(float(d["hp"]) if d.get("hp") != null else Config.COMBAT.FOE.HP,
			Config.COMBAT.FOE.WINDUP * float(_level["FOE_WINDUP"]))
		if s.cut_off:
			a.foe.rush = CutOff.new_rush()
		if s.trick:
			a.foe.trick = DirtyTrick.new_trick()
		if s.toll:
			a.foe.toll = Toll.new_toll()
		a.hostile = true
		_chase(s)
	if not keep_routed:
		routed = 0
	_show_health(ctx)


## Coming for him (from where he started, within the fight's radius and leash).
func _chase(s: Snapshot) -> void:
	var d: Dictionary = _def
	s.actor.set_behavior({
		"kind": "chase",
		"speed": (float(d["speed"]) if d.get("speed") != null else Config.COMBAT.FOE.CHASE_SPEED) * float(_level["FOE_SPEED"]),
		"radius": float(d["radius"]) if d.get("radius") != null else Config.COMBAT.FOE.CHASE_RADIUS,
		"home": SvProjection.Vec2.new(s.at.x, s.at.y),
		"leash": d.get("leash"),
		"stopAt": Config.COMBAT.FOE.STOP_AT,
	})


## Knocked down: everyone back where they started, hearts full (the walk puts him back too), the
## piles gone; with `keepRouted` (or at SQUIRE, DifficultyLevel.FORGIVE_KNOCKDOWN), the routed
## stay routed and gone.
func reset(ctx: StoryScene) -> void:
	if _def == null:
		return
	_clear_piles(ctx)
	_trick_voice = 0
	_trick_line = null
	# A squat cut short by the knockdown ends with it (not played on at his start).
	_end_squats()
	_end_tolls()
	var keep: bool = _truthy((_def as Dictionary).get("keepRouted")) or bool(_level["FORGIVE_KNOCKDOWN"])
	for s: Snapshot in _snapshots:
		if not (keep and s.actor.foe != null and s.actor.foe.routed):
			s.actor.set_grid_position(s.at.x, s.at.y)
	health = max_health
	_invuln = 0
	_last_at.clear()
	_arm(ctx, keep)


## The nearest foe still to be routed (the walk's pointer, once nothing else is left to do).
func nearest_standing(x: float, y: float) -> Actor:
	var best: Actor = null
	var bd: float = INF
	for a: Actor in foes:
		if a.foe == null or a.foe.routed:
			continue
		var d: float = JsMath.hypot(a.gx - x, a.gy - y)
		if d < bd:
			best = a
			bd = d
	return best


func _show_health(ctx: StoryScene) -> void:
	if _def == null:
		return
	var label: String = ("HEALTH  ROUTED %s/%s" % [JsJson.number_text(routed), JsJson.number_text(need)]) if need > 0 \
		else "HEALTH"
	ctx.hud.set_mode(StoryHud.Mode.new(label, health / max_health, 0xff4a4a))


## He has the SWORD and the SHIELD. If not: in the dream before the armourer's road (Level 2)
## he is told where they are, once each; elsewhere (the real lawn, the return) nothing is said.
## (`what`: "SWORD" or "SHIELD".)
func _knighted(ctx: StoryScene, what: String) -> bool:
	if ctx.knighted:
		return true
	if ctx.chapter.number == 2 and not _told.has(what):
		_told[what] = true
		ctx.notice("NO %s YET: THE ARMOURER LEFT THEM ON THE ROAD (2.3)" % what, "#9aa4c0")
	return false


## Turns him toward the nearest fighting foe within `range` (aim help for thumbs). (`range` is `range_tiles`: a
## GDScript global.)
func _face_nearest(ctx: StoryScene, range_tiles: float) -> Actor:
	var p: Zampano = ctx.player
	var best: Actor = null
	var bd: float = range_tiles
	for a: Actor in foes:
		if a.foe == null or a.foe.routed:
			continue
		var d: float = JsMath.hypot(a.gx - p.gx, a.gy - p.gy)
		if d < bd:
			bd = d
			best = a
	if best != null:
		p.face(SvProjection.dir_from_grid_vector(best.gx - p.gx, best.gy - p.gy, p.facing))
	return best


## BARK: a woof everywhere; in a fight it staggers and pushes back everyone near. False: still cooling down.
func bark(ctx: StoryScene, text: String = "WOOF!") -> bool:
	var p: Zampano = ctx.player
	if _def != null and _bark_cd > 0:
		return false
	p.start_action("bark", 0.3)
	ctx.game.audio.play("bark")
	ctx.say(text, SvProjection.Vec2.new(p.gx, p.gy))
	if _def == null:
		return true
	_bark_cd = Config.COMBAT.BARK.COOLDOWN
	_bark_ring = 1
	const B := Config.COMBAT.BARK
	for a: Actor in foes:
		if a.foe == null or a.foe.routed:
			continue
		var dx: float = a.gx - p.gx
		var dy: float = a.gy - p.gy
		var d: float = JsMath.hypot(dx, dy)
		if d > B.RADIUS:
			continue
		a.knock((dx / _or1(d)) * B.KNOCK, (dy / _or1(d)) * B.KNOCK)
		_land(ctx, a, CombatRules.damage_foe(a.foe, B.DAMAGE, B.STUN, false))
	return true


## SWORD: a swing in front of him (knights only). Foes in the arc are hit and pushed back. False: no swing.
func strike(ctx: StoryScene) -> bool:
	if not _knighted(ctx, "SWORD") or _strike_cd > 0:
		return false
	const SWORD := Config.COMBAT.SWORD
	var p: Zampano = ctx.player
	_strike_cd = SWORD.COOLDOWN
	_face_nearest(ctx, SWORD.RANGE + 0.6)
	p.start_action("bark", SWORD.ACTION_TIME, "slash")
	p.bump(0.25)
	ctx.game.audio.play("swish")
	var f: SvProjection.Vec2 = SvProjection.dir_to_grid_vector(p.facing)
	var sf: SvProjection.Vec2 = SvProjection.grid_to_screen(f.x, f.y)
	_swing_angle = JsMath.atan2(sf.y, sf.x)
	_swing = 1
	if _def == null:
		return true
	var def: Dictionary = _def
	var landed: bool = false
	for a: Actor in foes:
		if a.foe == null or a.foe.routed:
			continue
		if not CombatRules.in_arc(p.gx, p.gy, f.x, f.y, a.gx, a.gy, SWORD.RANGE, SWORD.HALF_ARC):
			continue
		var dx: float = a.gx - p.gx
		var dy: float = a.gy - p.gy
		var d: float = _or1(JsMath.hypot(dx, dy))
		if _truthy(def.get("parry")) and not CombatRules.is_open(a.foe):
			# Parried: wood on wood (or steel on steel), both give a step.
			a.knock((dx / d) * SWORD.PARRY_KNOCK, (dy / d) * SWORD.PARRY_KNOCK)
			p.knockback(-dx, -dy, SWORD.PARRY_KNOCK)
			ctx.game.audio.play("clang")
			ctx.say("PARRIED", SvProjection.Vec2.new(a.gx, a.gy), "#9aa4c0")
			if not _told.has("parry"):
				_told["parry"] = true
				ctx.notice("HE PARRIES: BLOCK HIS BLOW, OR CATCH HIM MID-SWING, THEN STRIKE", "#9ad8ff")
			continue
		a.knock((dx / d) * SWORD.KNOCK, (dy / d) * SWORD.KNOCK)
		_land(ctx, a, CombatRules.damage_foe(a.foe, SWORD.DAMAGE, SWORD.STUN))
		landed = true
	if landed and _truthy(def.get("swordCost")):
		ctx.apply(def["swordCost"])
		if _truthy(def.get("swordCostText")) and not _told.has("cost"):
			_told["cost"] = true
			ctx.notice(def["swordCostText"], Config.C.orange)
	return true


## SHIELD: up for a moment (held: as long as it is held); raising it shoves whoever is in front.
func raise_shield(ctx: StoryScene) -> void:
	if not _knighted(ctx, "SHIELD"):
		return
	_guard_pulse = Config.COMBAT.SHIELD.PULSE


## `result`: "hit", "routed" or "none".
func _land(ctx: StoryScene, a: Actor, result: String) -> void:
	if result == "none":
		return
	a.flash()
	a.emote("hurt", 0.3)
	ctx.game.audio.play("hit")
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(a.gx, a.gy)
	# Where the blow lands: a dog's flank, a man's middle.
	var mid: float = JsMath.max(14, JsMath.round(-a.cull_box.y * 0.45))
	ctx.particles.burst(s.x, s.y - mid, {"count": 6, "textures": ["pixel"], "colors": [0xffffff, 0xffe23a], "speed": [30, 80],
		"life": [0.2, 0.4], "drag": 4})
	if result != "routed":
		return
	routed += 1
	a.hostile = false
	a.set_behavior({"kind": "flee", "speed": 3.2, "radius": 99})
	var rout_lines: Variant = (_def as Dictionary).get("routLines") if _def != null else null
	var lines: Array = rout_lines if rout_lines != null else ["ENOUGH!"]
	# Drawn whoever is routed: the seeded stream stays as it was.
	var line: String = lines[floori(SvRandom.random() * lines.size())]
	var toll_lines: Variant = (_def as Dictionary).get("tollLines") if _def != null else null
	var own: Variant = (toll_lines as Dictionary).get("routed") if a.foe != null and a.foe.toll != null and toll_lines != null \
		else null
	ctx.say(own if own != null else line, SvProjection.Vec2.new(a.gx, a.gy), Config.C.violet if _truthy(own) else Config.C.orange)
	ctx.game.audio.play("flee")
	_show_health(ctx)


## One logic step: the shield, the foes' swings, the hearts, the drawing.
func update(dt: float, ctx: StoryScene, guard_held: bool) -> void:
	var p: Zampano = ctx.player
	_strike_cd = JsMath.max(0, _strike_cd - dt)
	_bark_cd = JsMath.max(0, _bark_cd - dt)
	var pulsed: bool = _guard_pulse > 0
	_guard_pulse = JsMath.max(0, _guard_pulse - dt)
	_invuln = JsMath.max(0, _invuln - dt)
	# A cut-off whose run can reach him (in the lane, within CONTACT of what is left of it). A
	# shield raised (tapped) against it stays up until that run has come: a run-up and a run last
	# longer than a tap's SHIELD.PULSE.
	var shielded: bool = ctx.knighted and (pulsed or guard_held)
	var threat: Coming = _incoming_rusher(ctx, 0) if shielded else null
	if pulsed and threat != null:
		_guard_pulse = JsMath.max(_guard_pulse, dt)
	guarding = ctx.knighted and (guard_held or _guard_pulse > 0)
	p.guarding = guarding
	if guarding:
		# Behind the shield he turns to the blow that comes first (the shield faces it): a run that
		# can reach him or a swing beside him. With no such run, as without cut-offs: the nearest
		# foe, unless a run is coming close by (GUARD_MARGIN) and no swing is.
		var swing: Coming = _swing_coming(ctx)
		var near: Coming = null if threat != null else _incoming_rusher(ctx, Config.COMBAT.CUT_OFF.GUARD_MARGIN)
		var turn_to: Actor = null
		if threat != null:
			turn_to = swing.actor if swing != null and swing.due <= threat.due else threat.actor
		elif near != null and swing == null:
			turn_to = near.actor
		if turn_to != null:
			p.face(SvProjection.dir_from_grid_vector(turn_to.gx - p.gx, turn_to.gy - p.gy, p.facing))
		else:
			_face_nearest(ctx, 2.6)
		if not _was_guarding:
			ctx.game.audio.play("click")
			# The bash: whoever stands right in front is shoved back (room, not an opening:
			# the opening is a blow taken on the shield).
			var f: SvProjection.Vec2 = SvProjection.dir_to_grid_vector(p.facing)
			const Sh := Config.COMBAT.SHIELD
			for a: Actor in foes:
				if a.foe == null or a.foe.routed:
					continue
				if not CombatRules.in_arc(p.gx, p.gy, f.x, f.y, a.gx, a.gy, Sh.BASH_RANGE, Sh.HALF_ARC):
					continue
				var dx: float = a.gx - p.gx
				var dy: float = a.gy - p.gy
				var d: float = _or1(JsMath.hypot(dx, dy))
				a.knock((dx / d) * Sh.BASH_KNOCK, (dy / d) * Sh.BASH_KNOCK)
	_was_guarding = guarding
	if _def != null:
		_update_foes(dt, ctx)
	if _piles.size() > 0 and health > 0:
		_update_piles(ctx)
	if _trick_voice > 0 or _trick_line != null:
		_update_trick_voice(dt, ctx)
	_draw_marks(dt, ctx)


func _update_foes(dt: float, ctx: StoryScene) -> void:
	var p: Zampano = ctx.player
	const F := Config.COMBAT.FOE
	for s: Snapshot in _snapshots:
		var a: Actor = s.actor
		var f: CombatRules.Foe = a.foe
		if f == null or f.routed:
			continue
		var d: float = JsMath.hypot(a.gx - p.gx, a.gy - p.gy)
		# A cutting foe mid run-up, mid run or winded: no swing (stepRush keeps his timers).
		if f.rush != null and f.rush.phase != "ready":
			if _update_rush(dt, ctx, s, f, f.rush, d):
				return
			continue
		# A tricking foe on his way or squatting: no swing either (stepTrick keeps his cooldown).
		if f.trick != null and f.trick.phase != "ready":
			_update_trick(dt, ctx, s, f, f.trick, d)
			continue
		# A toll-taking foe on his way or taking: no swing either (stepToll keeps his cooldown).
		if f.toll != null and f.toll.phase != "ready":
			_update_toll(dt, ctx, s, f, f.toll, d)
			continue
		var ev: String = CombatRules.step_foe(f, dt, d)
		if ev == "windup":
			a.emote("bark", f.windup_time)
		if ev == "none" and f.rush != null:
			if _update_rush(dt, ctx, s, f, f.rush, d):
				return
			continue
		if ev == "none" and f.trick != null:
			_update_trick(dt, ctx, s, f, f.trick, d)
			continue
		if ev == "none" and f.toll != null:
			_update_toll(dt, ctx, s, f, f.toll, d)
			continue
		if ev != "strike" or d > F.REACH:
			continue
		var face: SvProjection.Vec2 = SvProjection.dir_to_grid_vector(p.facing)
		if guarding and CombatRules.shield_blocks(p.gx, p.gy, face.x, face.y, a.gx, a.gy):
			const Sh := Config.COMBAT.SHIELD
			ctx.game.audio.play("clang")
			CombatRules.stagger_foe(f, Sh.BLOCK_STUN)
			a.knock(((a.gx - p.gx) / _or1(d)) * Sh.BLOCK_KNOCK, ((a.gy - p.gy) / _or1(d)) * Sh.BLOCK_KNOCK)
			# (The TS's block-local `s`, which shadows the loop's, is `m`.)
			var m: SvProjection.Vec2 = SvProjection.grid_to_screen((a.gx + p.gx) / 2, (a.gy + p.gy) / 2)
			ctx.particles.burst(m.x, m.y - 14, {"count": 8, "textures": ["pixel"], "colors": [0xffffff, 0xffe23a, 0x9ad8ff],
				"speed": [40, 100], "life": [0.15, 0.35], "drag": 5})
			ctx.say("CLANG!", SvProjection.Vec2.new(p.gx, p.gy), Config.C.yellow)
			continue
		if _hurt(ctx, p.gx - a.gx, p.gy - a.gy, Config.COMBAT.HURT.KNOCK):
			return


## A blow reaches him (unless he has just been hit): a heart less, pushed along (dx, dy).
## True when that was the last heart (knocked down: the fight's step stops here; `knocked` is
## the card's second line unless the fight has its own).
func _hurt(ctx: StoryScene, dx: float, dy: float, knock: float,
		knocked: String = "UP AGAIN. RAISE THE SHIELD WHEN THE RING FILLS.") -> bool:
	if _invuln > 0:
		return false
	var p: Zampano = ctx.player
	health = JsMath.max(0, health - 1)
	_invuln = Config.COMBAT.HURT.INVULN
	p.knockback(dx, dy, knock)
	p.start_action("hurt", Config.COMBAT.HURT.TIME)
	ctx.game.audio.play("hurt")
	ctx.shake(2)
	ctx.metrics["caught"] = float(ctx.metrics["caught"]) + 1
	_show_health(ctx)
	if health > 0:
		return false
	# The walk's reset (onKnockedDown) counts the restart: counted once, not twice.
	var knocked_text: Variant = (_def as Dictionary).get("knockedText")
	ctx.interrupt([
		CardSteps.card("KNOCKED DOWN", knocked_text if knocked_text != null else knocked, {"color": Config.C.red, "seconds": 1.8}),
		ControlSteps.call_fn(_knocked_down_call),
	] as Array[Step])
	return true


## The knockdown's `call(() => this.onKnockedDown?.())`: the walk's hook as it is when the card is over.
func _knocked_down_call(_ctx: StoryScene) -> void:
	if on_knocked_down.is_valid():
		on_knocked_down.call()


## A cutting foe's step (systems/combat/cutOff.ts): the run-up (he stops, turned down the lane,
## and shouts), the run (a dash to the lane's end), the blow or the shield when he reaches
## Zampanò, winded after a miss. True when the blow knocked Zampanò down.
func _update_rush(dt: float, ctx: StoryScene, s: Snapshot, f: CombatRules.Foe, r: CutOff.Rush, d: float) -> bool:
	const CO := Config.COMBAT.CUT_OFF
	var def: Dictionary = _def
	var p: Zampano = ctx.player
	var a: Actor = s.actor
	var last: SvProjection.Vec2 = _last_at.get(a)
	var moved: float = JsMath.hypot(a.gx - last.x, a.gy - last.y) if last != null else 0.0
	_last_at[a] = SvProjection.Vec2.new(a.gx, a.gy)
	# In a fight with a tricking or toll-taking foe, no run-up while his move is under way (one bully move at a time).
	var engaged: bool = _is_engaged(ctx, s, d) and not ((_has_tricks or _has_tolls) and DirtyTrick.others_busy(_foe_states(), f))
	var map: GameMap = ctx.world.map
	var input: CutOff.RushInput = CutOff.RushInput.new()
	input.dt = dt
	input.dist = d
	input.engaged = engaged
	# Led by where he is heading (systems/player/stride.ts): his own way, or what he moves while
	# a wall holds him back; never a knockback (a blow's push is not where he is going).
	input.lane = func() -> CutOff.Lane:
		return CutOff.cut_off_lane(map, SvProjection.Vec2.new(a.gx, a.gy), SvProjection.Vec2.new(p.gx, p.gy), p.ahead)
	input.moved = moved
	input.arrived = a.arrived
	var ev: String = CutOff.step_rush(r, f, input)
	match ev:
		"windup":
			a.set_behavior({"kind": "idle"})
			a.face_toward(r.lane.to.x, r.lane.to.y)
			a.emote("bark", CO.WINDUP)
			ctx.game.audio.play("warning")
			var lines: Variant = def.get("cutOffLines")
			if lines != null and (lines as Array).size() > 0:
				var at: int = _cut_off_line % (lines as Array).size()
				_cut_off_line += 1
				ctx.say(lines[at], SvProjection.Vec2.new(a.gx, a.gy), Config.C.orange)
			if not _told.has("cutoff"):
				_told["cutoff"] = true
				ctx.notice("HE CUTS ACROSS: KEEP OUT OF THE RED LANE, OR RAISE THE SHIELD" if ctx.knighted
					else "HE CUTS ACROSS: KEEP OUT OF THE RED LANE", "#9ad8ff")
		"run":
			a.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(r.lane.to.x, r.lane.to.y), "speed": CO.SPEED, "run": true})
			ctx.game.audio.play("swish")
		"missed":
			# Past him and into nothing: winded, an opening.
			a.set_behavior({"kind": "idle", "face": "player"})
			a.play_action("tired", CO.WINDED)
		"done", "recovered", "cancel":
			_chase(s)
	if r.phase != "run" or r.landed:
		return false
	var face: SvProjection.Vec2 = SvProjection.dir_to_grid_vector(p.facing)
	var blocks: bool = guarding and CombatRules.shield_blocks(p.gx, p.gy, face.x, face.y, a.gx, a.gy)
	# Just hit (invulnerable): the run goes through him as through air, and can still end in a miss.
	if not blocks and _invuln > 0:
		return false
	var u: CutOff.LaneDir = CutOff.lane_dir(r.lane)
	if not CutOff.rush_contact(r, d, (p.gx - a.gx) * u.x + (p.gy - a.gy) * u.y):
		return false
	if blocks:
		# The run breaks on the shield: he reels back, open.
		ctx.game.audio.play("clang")
		CombatRules.stagger_foe(f, CO.BLOCK_STUN)
		a.knock(((a.gx - p.gx) / _or1(d)) * CO.BLOCK_KNOCK, ((a.gy - p.gy) / _or1(d)) * CO.BLOCK_KNOCK)
		var m: SvProjection.Vec2 = SvProjection.grid_to_screen((a.gx + p.gx) / 2, (a.gy + p.gy) / 2)
		ctx.particles.burst(m.x, m.y - 14, {"count": 10, "textures": ["pixel"], "colors": [0xffffff, 0xffe23a, 0x9ad8ff],
			"speed": [40, 110], "life": [0.15, 0.35], "drag": 5})
		ctx.say("CLANG!", SvProjection.Vec2.new(p.gx, p.gy), Config.C.yellow)
		return false
	# Run down: shoved off the lane, to the side he stood on.
	var side: SvProjection.Vec2 = CutOff.lane_side(r.lane, p.gx, p.gy)
	return _hurt(ctx, side.x, side.y, CO.SHOVE, "UP AGAIN. KEEP OUT OF THE RED LANE, OR RAISE THE SHIELD." if ctx.knighted
		else "UP AGAIN. KEEP OUT OF THE RED LANE.")


## He is fighting (Zampanò within his chase radius and leash), not going home.
func _is_engaged(ctx: StoryScene, s: Snapshot, d: float) -> bool:
	var def: Dictionary = _def
	var p: Zampano = ctx.player
	var leash: Variant = def.get("leash")
	return (d < (float(def["radius"]) if def.get("radius") != null else Config.COMBAT.FOE.CHASE_RADIUS)
		and (leash == null or JsMath.hypot(p.gx - s.at.x, p.gy - s.at.y) < float(leash)))


## A toll reaches farther than a chase (COMBAT.TOLL.RANGE), within the fight's leash.
func _toll_engaged(ctx: StoryScene, s: Snapshot, d: float) -> bool:
	var p: Zampano = ctx.player
	var leash: Variant = (_def as Dictionary).get("leash")
	return d < Config.COMBAT.TOLL.RANGE and (leash == null or JsMath.hypot(p.gx - s.at.x, p.gy - s.at.y) < float(leash))


## A tricking foe's step (systems/combat/dirtyTrick.ts): he breaks off and trots to a spot beside
## a store (the warning, his line, an orange ring), squats there (his poop clip, fitted to the
## squat; the ring fills), and leaves a pile, unless a bark or a blow staggers him, a shove moves
## him off the spot, or the store is taken first. Then he fights on.
func _update_trick(dt: float, ctx: StoryScene, s: Snapshot, f: CombatRules.Foe, k: DirtyTrick.Trick, d: float) -> void:
	const TR := Config.COMBAT.TRICK
	var p: Zampano = ctx.player
	var a: Actor = s.actor
	var lines: Variant = (_def as Dictionary).get("trickLines")
	var spots: Callable = pickup_spots
	var stores: Callable = func() -> Array[SvProjection.Vec2]:
		var got: Array[SvProjection.Vec2] = []
		if spots.is_valid():
			var v: Variant = spots.call()
			if v != null:
				got.assign(v)
		return got
	var ready: bool = k.phase == "ready"
	var input: DirtyTrick.TrickInput = DirtyTrick.TrickInput.new()
	input.dt = dt
	input.dist = d
	input.engaged = _is_engaged(ctx, s, d)
	input.quiet = not ready or not DirtyTrick.others_busy(_foe_states(), f)
	input.at = SvProjection.Vec2.new(a.gx, a.gy)
	input.spot = func() -> DirtyTrick.TrickSpot:
		return DirtyTrick.trick_spot(ctx.world.map, SvProjection.Vec2.new(a.gx, a.gy), SvProjection.Vec2.new(p.gx, p.gy),
			stores.call(), pile_spots)
	var there: bool = ready
	if not there:
		for q: SvProjection.Vec2 in stores.call():
			if absf(q.x - k.target.x) < 1e-6 and absf(q.y - k.target.y) < 1e-6:
				there = true
				break
	input.target_there = there
	input.arrived = a.arrived
	var ev: String = DirtyTrick.step_trick(k, f, input)
	match ev:
		"go":
			a.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(k.spot.x, k.spot.y), "speed": TR.SPEED, "run": true})
			ctx.game.audio.play("warning")
			_say_line(ctx, a, lines.get("go") if lines != null else null)
			if not _told.has("trick"):
				_told["trick"] = true
				ctx.notice("A DIRTY TRICK: BARK OR STRIKE BEFORE HE SQUATS" if ctx.knighted
					else "A DIRTY TRICK: BARK BEFORE HE SQUATS", "#9ad8ff")
		"squat":
			# Turned to him (the action's lock keeps the idle behaviour from turning him), the whole
			# clip fitted to the squat (as the Green Zone band's squat).
			a.set_behavior({"kind": "idle", "face": "player"})
			a.face_toward(p.gx, p.gy)
			a.play_action("poop", TR.SQUAT)
			var clip: Manifest.AnimDef = Manifest.CHARACTERS[a.animator.key].anims.get("poop") if a.animator != null else null
			if clip != null and a.animator != null:
				a.animator.speed = AnimationTiming.animation_duration(clip) / TR.SQUAT
		"dropped":
			_drop(ctx, k.spot)
			_say_line(ctx, a, lines.get("drop") if lines != null else null)
			_chase(s)
		"stopped":
			# A flinch (it also ends the squat when a shove, not a blow, broke it).
			a.emote("hurt", 0.3)
			_say_line(ctx, a, lines.get("stopped") if lines != null else null)
			_chase(s)
		"foiled":
			a.emote("bark", 0.4)
			_say_line(ctx, a, lines.get("foiled") if lines != null else null)
			_chase(s)
		"abort":
			_chase(s)


## The TS's local `say` of updateTrick: `if (line) this.trickSay(ctx, a, line)`.
func _say_line(ctx: StoryScene, a: Actor, line: Variant) -> void:
	if _truthy(line):
		_trick_say(ctx, a, line)


## A toll-taking foe's step (systems/combat/toll.ts): he trots to a store near him (the warning,
## his line, a violet ring and a tether), puts his paw over it (his eat clip, BITES times; the ring
## fills) and the walk takes the store away, unless a bark or a blow staggers him, a shove moves
## him off his spot, or Zampanò takes it first. Then he fights on. Never a heart, a meter or a flag.
func _update_toll(dt: float, ctx: StoryScene, s: Snapshot, f: CombatRules.Foe, k: Toll.TollState, d: float) -> void:
	const TL := Config.COMBAT.TOLL
	var p: Zampano = ctx.player
	var a: Actor = s.actor
	var lines: Variant = (_def as Dictionary).get("tollLines")
	var hook: TollStores = toll_stores
	var ready: bool = k.phase == "ready"
	var target: SvProjection.Vec2 = k.target
	var same: Callable = func(q: SvProjection.Vec2) -> bool:
		return absf(q.x - target.x) < 1e-6 and absf(q.y - target.y) < 1e-6
	var store: String
	if ready:
		store = "there"
	elif hook == null:
		store = "closed"
	elif not hook.lies.call(k.target):
		store = "gone"
	elif (hook.spare.call() as Array).any(same):
		store = "there"
	else:
		store = "closed"
	var input: Toll.TollInput = Toll.TollInput.new()
	input.dt = dt
	input.dist = d
	input.engaged = _toll_engaged(ctx, s, d)
	input.quiet = not ready or not DirtyTrick.others_busy(_foe_states(), f)
	input.at = SvProjection.Vec2.new(a.gx, a.gy)
	input.player = SvProjection.Vec2.new(p.gx, p.gy)
	# Only a store in the view as it is: the camera leads him as he walks.
	input.pick = func() -> Toll.TollTarget:
		if hook == null:
			return null
		var spare: Array[SvProjection.Vec2] = []
		spare.assign(hook.spare.call())
		return Toll.toll_target(ctx.world.map, SvProjection.Vec2.new(a.gx, a.gy), SvProjection.Vec2.new(p.gx, p.gy),
			Toll.stores_in_view(spare, ctx.world.camera.view_rect()))
	input.store = store
	input.arrived = a.arrived
	var ev: String = Toll.step_toll(k, f, input)
	match ev:
		"go":
			a.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(k.stand.x, k.stand.y), "speed": TL.SPEED, "run": true})
			ctx.game.audio.play("warning")
			_say_toll_line(ctx, a, lines.get("go") if lines != null else null)
			if not _told.has("toll"):
				_told["toll"] = true
				ctx.notice("BAGNASKIZ'S TOLL: BARK OR STRIKE, OR TAKE IT FIRST" if ctx.knighted
					else "BAGNASKIZ'S TOLL: BARK, OR TAKE IT FIRST", "#9ad8ff")
		"take":
			# Paw over the store, turned to it (the action's lock keeps the idle behaviour from turning him).
			a.set_behavior({"kind": "idle", "face": "player"})
			a.face_toward(k.target.x, k.target.y)
			a.play_action("eat", TL.TAKE)
			var clip: Manifest.AnimDef = Manifest.CHARACTERS[a.animator.key].anims.get("eat") if a.animator != null else null
			if clip != null and a.animator != null:
				a.animator.speed = (TL.BITES * AnimationTiming.animation_duration(clip)) / TL.TAKE
		"taken":
			a.end_action()
			if hook != null and hook.take.call(k.target):
				tolls_taken += 1
				ctx.game.audio.play("laser")
				var said: Variant = null
				if lines != null:
					said = lines.get("again") if tolls_taken > 1 else lines.get("take")
				_say_toll_line(ctx, a, said)
				if not _told.has("tollTaken"):
					_told["tollTaken"] = true
					ctx.notice("HE TOOK HIS TOLL. THERE ARE STILL ENOUGH TO FIND", "#9ad8ff")
			_chase(s)
		"stopped":
			# A flinch (it also ends the take when a shove, not a blow, broke it).
			a.emote("hurt", 0.3)
			_say_toll_line(ctx, a, lines.get("stopped") if lines != null else null)
			_chase(s)
		"foiled":
			a.emote("bark", 0.4)
			_say_toll_line(ctx, a, lines.get("foiled") if lines != null else null)
			_chase(s)
		"abort":
			a.end_action()
			_chase(s)


## The TS's local `say` of updateToll: `if (line) this.trickSay(ctx, a, line, 0, C.violet)`.
func _say_toll_line(ctx: StoryScene, a: Actor, line: Variant) -> void:
	if _truthy(line):
		_trick_say(ctx, a, line, 0, Config.C.violet)


## A pile at the grid point `at`: the 'poop' prop on the ground (non-solid), its ring drawn round it.
func _drop(ctx: StoryScene, at: SvProjection.Vec2) -> void:
	var p: Zampano = ctx.player
	var e: PropEntity = PropEntity.new("poop", 0, at.x, at.y, null, false)
	e.depth_bias = -0.3
	ctx.world.add_entity(e)
	_piles.push_back(Pile.new(SvProjection.Vec2.new(at.x, at.y),
		JsMath.hypot(p.gx - at.x, p.gy - at.y) < Config.COMBAT.TRICK.CONTACT, e))
	ctx.game.audio.play("poop")


## Where the piles lie (grid points, copies).
var pile_spots: Array[SvProjection.Vec2]:
	get:
		var out: Array[SvProjection.Vec2] = []
		for q: Pile in _piles:
			out.append(SvProjection.Vec2.new(q.at.x, q.at.y))
		return out


## Walked into a pile under his own steam (not knocked about, not just hit): yuck.
func _update_piles(ctx: StoryScene) -> void:
	var p: Zampano = ctx.player
	var free: bool = p.controllable and _invuln <= 0
	for q: Pile in _piles:
		if DirtyTrick.step_pile(q, p.gx, p.gy, free):
			_yuck(ctx, q)
			break


## Stepped in it: pushed back out (away from its middle, back the way he came) with a flinch as
## short as a blow's (the shield, the bark and the sword still answer). No heart, no meter, no
## store: a nuisance, never progress lost.
func _yuck(ctx: StoryScene, q: DirtyTrick.Pile) -> void:
	const TR := Config.COMBAT.TRICK
	var p: Zampano = ctx.player
	var dx: float = p.gx - q.at.x
	var dy: float = p.gy - q.at.y
	if JsMath.hypot(dx, dy) < 1e-3:
		var ax: float = -p.ahead.x
		var ay: float = -p.ahead.y
		dx = ax
		dy = ay
	if JsMath.hypot(dx, dy) > 1e-6:
		p.knockback(dx, dy, TR.YUCK_KNOCK)
	p.start_action("hurt", TR.YUCK_TIME)
	ctx.game.audio.play("splash")
	ctx.say("YUCK!", SvProjection.Vec2.new(p.gx, p.gy), "#b8783a")
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(p.gx, p.gy)
	ctx.particles.burst(s.x, s.y - 4, {"count": 6, "textures": ["pixel"], "colors": [0x8a5422, 0x5a3210, 0xb8783a],
		"speed": [20, 60], "life": [0.2, 0.4], "drag": 4})
	var trick_lines: Variant = (_def as Dictionary).get("trickLines") if _def != null else null
	var line: Variant = (trick_lines as Dictionary).get("yuck") if trick_lines != null else null
	if _truthy(line):
		var who: Actor = null
		var bd: float = TR.TAUNT
		for x: Snapshot in _snapshots:
			var a: Actor = x.actor
			if not x.trick or a.foe == null or a.foe.routed:
				continue
			var dd: float = JsMath.hypot(a.gx - p.gx, a.gy - p.gy)
			if dd < bd:
				who = a
				bd = dd
		# After the "YUCK!" has gone (a popup over his head), not on top of it.
		if who != null:
			_trick_say(ctx, who, line, TR.LINE_GAP)
	if not _told.has("pile"):
		_told["pile"] = true
		ctx.notice("YUCK! GO ROUND THE PILES", "#9ad8ff")


## A tricking foe says `text` now, or (another of these lines still up, or `wait`) once it has
## gone; only the newest waiting line is kept.
func _trick_say(ctx: StoryScene, a: Actor, text: String, wait: float = 0, color: String = Config.C.orange) -> void:
	if _trick_voice > 0 or wait > 0:
		_trick_line = TrickLine.new(a, text, color)
		_trick_voice = JsMath.max(_trick_voice, wait)
		return
	ctx.say(text, SvProjection.Vec2.new(a.gx, a.gy), color)
	_trick_voice = Config.COMBAT.TRICK.LINE_GAP


## The wait between those lines runs down; the waiting line is said then (not by a routed foe).
func _update_trick_voice(dt: float, ctx: StoryScene) -> void:
	_trick_voice = JsMath.max(0, _trick_voice - dt)
	var w: TrickLine = _trick_line
	if _trick_voice > 0 or w == null:
		return
	_trick_line = null
	if w.actor.foe != null and not w.actor.foe.routed:
		_trick_say(ctx, w.actor, w.text, 0, w.color)


## A tricking foe squatting stops (his poop clip, its lock and its rate).
func _end_squats() -> void:
	for s: Snapshot in _snapshots:
		var f: CombatRules.Foe = s.actor.foe
		if s.trick and f != null and not f.routed and f.trick != null and f.trick.phase == "squat":
			s.actor.end_action()


## A toll-taking foe mid-take stops (his eat clip, its lock and its rate).
func _end_tolls() -> void:
	for s: Snapshot in _snapshots:
		var f: CombatRules.Foe = s.actor.foe
		if s.toll and f != null and not f.routed and f.toll != null and f.toll.phase == "take":
			s.actor.end_action()


## The piles off the ground.
func _clear_piles(ctx: StoryScene) -> void:
	for q: Pile in _piles:
		if ctx.world != null:
			ctx.world.remove_entity(q.e)
	_piles = []


## The swing beside him (within FOE.REACH) that comes down first, with its seconds left; null: none.
func _swing_coming(ctx: StoryScene) -> Coming:
	var p: Zampano = ctx.player
	var best: Coming = null
	for a: Actor in foes:
		var f: CombatRules.Foe = a.foe
		if f == null or f.routed or f.windup <= 0 or JsMath.hypot(a.gx - p.gx, a.gy - p.gy) > Config.COMBAT.FOE.REACH:
			continue
		if best == null or f.windup < best.due:
			best = Coming.new(a, f.windup)
	return best


## The cutting foe (in his run-up or his run, not yet through to him) whose lane Zampanò stands
## in (within CONTACT + `margin` of what is left of it) and who will reach him first, with the
## seconds before he does.
func _incoming_rusher(ctx: StoryScene, margin: float) -> Coming:
	var p: Zampano = ctx.player
	var best: Coming = null
	for a: Actor in foes:
		var r: CutOff.Rush = a.foe.rush if a.foe != null else null
		var at: SvProjection.Vec2 = SvProjection.Vec2.new(a.gx, a.gy)
		if r == null or a.foe.routed or r.landed or not CutOff.in_lane(r, p.gx, p.gy, at, margin):
			continue
		var due: float = CutOff.rush_due(r, p.gx, p.gy, at)
		if best == null or due < best.due:
			best = Coming.new(a, due)
	return best


## Set by the walk: put him back at the start (the foes are reset by `reset`). () -> void.
var on_knocked_down: Callable = Callable()


## The TS's private `draw` (CanvasItem owns `_draw`; Combat is no node, but the stub's name stays).
func _draw_marks(dt: float, ctx: StoryScene) -> void:
	var p: Zampano = ctx.player
	# The marks over the fight are in the fx layer: drawn where the curved world shows their feet.
	var ground: WorldCurve = ctx.world.curve if ctx.world != null else null
	var shown: Callable = func(v: SvProjection.Vec2) -> SvProjection.Vec2:
		return SvProjection.Vec2.new(v.x, v.y + JsMath.round(ground.drop_at(v.x, v.y))) if ground != null else v
	var feet: SvProjection.Vec2 = SvProjection.grid_to_screen(p.gx, p.gy)
	var ps: SvProjection.Vec2 = shown.call(feet)
	var g: CombatMarkers.FightMarks = _markers.marks
	g.clear()
	# The sword's arc.
	if _swing > 0:
		# A crescent sweeping across the front, fading.
		_swing = JsMath.max(0, _swing - dt / (Config.COMBAT.SWORD.ACTION_TIME * 1.6))
		g.draw_sword_arc(ps, _swing_angle, _swing)
	# The bark's ring.
	if _bark_ring > 0:
		_bark_ring = JsMath.max(0, _bark_ring - dt * 2.5)
		g.draw_bark_ring(ps, _bark_ring)
	# The raised shield: a kite in front of him.
	if guarding and (p.animator == null or p.animator.anim != "guard"):
		g.draw_shield(p, ps.y - feet.y)
	# Under each foe: the swing's ring filling (red), stagger stars (yellow).
	var r: CombatMarkers.FoeRings = _markers.rings
	r.clear()
	# The piles' rings: exactly where stepping in counts.
	for q: Pile in _piles:
		r.draw_pile(SvProjection.grid_to_screen(q.at.x, q.at.y))
	for a: Actor in foes:
		var f: CombatRules.Foe = a.foe
		if f == null or f.routed:
			continue
		var s: SvProjection.Vec2 = SvProjection.grid_to_screen(a.gx, a.gy)
		var rush: CutOff.Rush = f.rush
		if rush != null and (rush.phase == "windup" or rush.phase == "run"):
			# A cut-off: its lane, filling through the run-up; in the run, what is left of it ahead of him.
			if rush.phase == "run":
				r.draw_lane(CutOff.Lane.new(SvProjection.Vec2.new(a.gx, a.gy), rush.lane.to), 1, true)
			else:
				r.draw_lane(rush.lane, 1 - rush.t / Config.COMBAT.CUT_OFF.WINDUP, false)
		elif f.trick != null and f.trick.phase != "ready":
			# A dirty trick: the spot where he will squat, filling as he squats.
			var kt: DirtyTrick.Trick = f.trick
			r.draw_trick(SvProjection.grid_to_screen(kt.spot.x, kt.spot.y),
				1 - JsMath.max(0, kt.t) / Config.COMBAT.TRICK.SQUAT if kt.phase == "squat" else 0.0)
		elif f.toll != null and f.toll.phase != "ready":
			# Bagnaskiz's toll: the store's ring (with a tether while he goes), filling as he takes it.
			var kl: Toll.TollState = f.toll
			r.draw_toll(SvProjection.grid_to_screen(kl.target.x, kl.target.y), s if kl.phase == "go" else null,
				1 - JsMath.max(0, kl.t) / Config.COMBAT.TOLL.TAKE if kl.phase == "take" else 0.0)
		elif f.windup > 0:
			var k: float = 1 - f.windup / f.windup_time
			r.draw_windup(s, k)
		elif f.stun > 0 or (rush != null and rush.phase == "winded"):
			r.draw_stun(s)
		# HP pips over the head.
		g.draw_pips(shown.call(s), f, -a.cull_box.y)


func stop(ctx: StoryScene) -> void:
	ctx.player.guarding = false
	_clear_piles(ctx)
	_trick_voice = 0
	_trick_line = null
	_end_squats()
	_end_tolls()
	for a: Actor in foes:
		var was_routed: bool = a.foe.routed if a.foe != null else false
		a.foe = null
		a.hostile = false
		a.sprite.self_modulate = Color.hex(0xffffffff)
		if not was_routed:
			a.set_behavior({"kind": "idle", "face": "player"})
	_markers.destroy()


## `foes.map((x) => x.foe)`: each foe's fight state (null for one disarmed), in order.
func _foe_states() -> Array:
	var out: Array = []
	for x: Actor in foes:
		out.append(x.foe)
	return out


## `x || 1` on a number: 0 and NaN take 1.
static func _or1(x: float) -> float:
	return x if x != 0.0 and not is_nan(x) else 1.0


## JS truthiness of a FightDef value (an absent key is null; an empty Callable is no function).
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
