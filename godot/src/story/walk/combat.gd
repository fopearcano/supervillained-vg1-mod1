## STUB until phase 10
## Port of src/story/walk/combat.ts (docs/godot-port/FILES.md, "Stubs"): what the TS `Combat` does when its `def` is
## null, ported from its `if (!this.def)` paths, for the walks of phase 08 (level 1 has no fight). BARK, the SWORD and
## the SHIELD work in every walk: a bark is a bark (the sound, the clip, the WOOF!), a swing at nothing is a swing (the
## clip, the swish), the shield goes up; with no FightDef nobody takes a blow, swings back or counts hearts. A walk given
## a `fight` logs an error (fights are phase 10's, with `CombatMarkers`, the foes' rules in the scene and the knockdown).
## What the stub leaves out of the null-def path: the drawing of the sword's arc and the raised shield
## (`CombatMarkers.marks`, phase 10): only a knighted Zampano swings or raises a shield, never in level 1. The arc's
## fade (`swing`) still runs down as the TS's `draw` runs it down.
##
## Names: `tollStores` is `toll_stores` (a `Combat.TollStores` of three Callables: the walk's bound methods, so the
## stub holds no reference to the walk), `pickupSpots` `pickup_spots`, `onKnockedDown` `on_knocked_down`, `pileSpots`
## `pile_spots` (a read-only property), `forgivesKnockdown` `forgives_knockdown`, `nearestStanding` `nearest_standing`,
## `raiseShield` `raise_shield`; `foes` an `Array[Actor]` (empty without a fight).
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


var foes: Array[Actor] = []
var health: float = 0.0
var max_health: float = 0.0
## OPTIONS > DIFFICULTY as the fight started (config/difficulty.ts): hearts, swings, chase, knockdowns. With no fight
## it stays the TS's default, KNIGHT's.
var _level: Dictionary = Config.DIFFICULTY.LEVELS["knight"]
var routed: float = 0.0
## The shield is up this step.
var guarding: bool = false
var _strike_cd: float = 0.0
var _bark_cd: float = 0.0
var _guard_pulse: float = 0.0
var _was_guarding: bool = false
var _swing: float = 0.0
var _swing_angle: float = 0.0
var _bark_ring: float = 0.0
var _invuln: float = 0.0
var _told: Dictionary = {}
## Stores taken by tolls this walk (none without a fight).
var tolls_taken: float = 0.0
## Set by the walk: the stores a toll may take now (read by a fight's toll only: phase 10).
var toll_stores: TollStores = null
## Set by the walk: where the stores still wanted lie (read by a fight's trick only: phase 10). () -> Array.
var pickup_spots: Callable = Callable()
## Set by the walk: put him back at the start (the foes are reset by `reset`). () -> void.
var on_knocked_down: Callable = Callable()
## The FightDef, a Dictionary (null: no fight).
var _def: Variant = null


func _init(def: Variant) -> void:
	_def = def
	if def != null:
		push_error("walk({ fight }): fights come with phase 10 (story/walk/combat.gd is a stub)")


var active: bool:
	get:
		return _def != null


## Knocked down at SQUIRE (DifficultyLevel.FORGIVE_KNOCKDOWN), as the fight started.
var forgives_knockdown: bool:
	get:
		return bool(_level["FORGIVE_KNOCKDOWN"])


## How many routed foes finish the fight (0 without one).
var need: float:
	get:
		return 0.0


var won: bool:
	get:
		return _def == null or routed >= need


func start(_ctx: StoryScene) -> void:
	# The TS attaches its markers to the world's layers here (phase 10); with no fight that is all.
	pass


## Knocked down: with no fight nothing to put back.
func reset(_ctx: StoryScene) -> void:
	if _def == null:
		return


## The nearest foe still to be routed (none without a fight).
func nearest_standing(_x: float, _y: float) -> Actor:
	return null


## He has the SWORD and the SHIELD. If not: in the dream before the armourer's road (Level 2) he is told where they
## are, once each; elsewhere (the real lawn, the return) nothing is said.
func _knighted(ctx: StoryScene, what: String) -> bool:
	if ctx.knighted:
		return true
	if ctx.chapter.number == 2 and not _told.has(what):
		_told[what] = true
		ctx.notice("NO %s YET: THE ARMOURER LEFT THEM ON THE ROAD (2.3)" % what, "#9aa4c0")
	return false


## Turns him toward the nearest fighting foe within `range` (no foe without a fight).
func _face_nearest(_ctx: StoryScene, _range_tiles: float) -> Actor:
	return null


## BARK: a woof everywhere. False: still cooling down (only in a fight).
func bark(ctx: StoryScene, text: String = "WOOF!") -> bool:
	var p: Zampano = ctx.player
	if _def != null and _bark_cd > 0:
		return false
	p.start_action("bark", 0.3)
	ctx.game.audio.play("bark")
	ctx.say(text, SvProjection.Vec2.new(p.gx, p.gy))
	return true


## SWORD: a swing in front of him (knights only). False: no swing.
func strike(ctx: StoryScene) -> bool:
	if not _knighted(ctx, "SWORD") or _strike_cd > 0:
		return false
	var p: Zampano = ctx.player
	_strike_cd = Config.COMBAT.SWORD.COOLDOWN
	_face_nearest(ctx, Config.COMBAT.SWORD.RANGE + 0.6)
	p.start_action("bark", Config.COMBAT.SWORD.ACTION_TIME, "slash")
	p.bump(0.25)
	ctx.game.audio.play("swish")
	var f: SvProjection.Vec2 = SvProjection.dir_to_grid_vector(p.facing)
	var sf: SvProjection.Vec2 = SvProjection.grid_to_screen(f.x, f.y)
	_swing_angle = JsMath.atan2(sf.y, sf.x)
	_swing = 1
	return true


## SHIELD: up for a moment (held: as long as it is held).
func raise_shield(ctx: StoryScene) -> void:
	if not _knighted(ctx, "SHIELD"):
		return
	_guard_pulse = Config.COMBAT.SHIELD.PULSE


## One logic step: the shield and the drawing (no foes, piles or lines without a fight).
func update(dt: float, ctx: StoryScene, guard_held: bool) -> void:
	var p: Zampano = ctx.player
	_strike_cd = maxf(0.0, _strike_cd - dt)
	_bark_cd = maxf(0.0, _bark_cd - dt)
	var pulsed: bool = _guard_pulse > 0
	_guard_pulse = maxf(0.0, _guard_pulse - dt)
	_invuln = maxf(0.0, _invuln - dt)
	# With no foe there is no run coming (incomingRusher) and no swing beside him (swingComing).
	guarding = ctx.knighted and (guard_held or _guard_pulse > 0)
	p.guarding = guarding
	if guarding:
		_face_nearest(ctx, 2.6)
		if not _was_guarding:
			ctx.game.audio.play("click")
	_was_guarding = guarding
	_draw_marks(dt, ctx)


## The TS's draw: the sword's arc fades (drawn by CombatMarkers in phase 10), the bark's ring (set only in a fight).
func _draw_marks(dt: float, _ctx: StoryScene) -> void:
	if _swing > 0:
		_swing = maxf(0.0, _swing - dt / (Config.COMBAT.SWORD.ACTION_TIME * 1.6))
	if _bark_ring > 0:
		_bark_ring = maxf(0.0, _bark_ring - dt * 2.5)


## Where the piles lie (none without a fight).
var pile_spots: Array[SvProjection.Vec2]:
	get:
		return []


func stop(ctx: StoryScene) -> void:
	ctx.player.guarding = false
