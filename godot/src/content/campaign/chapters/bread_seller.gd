## The bread seller of 7.4 (ADAPTATION): a fifth sight, off the way, for whoever goes; the walk ends without it. As he comes by the foot of her
## lane his friend smells the bread, once. She turns to him as he comes up and asks him to sit: he lets go inside the ring, sits, and she
## sets a loaf down before him: a page of the Book (the walk's own pickup, `extra`: it is never one of the sights the walk counts) and its card;
## then he eats it, and his friend has a word to say.
##
## The scene gives the places and the words (its level data, `def`): `who`, `at` (hers), `sit` (his), `lane` (where the bread is smelt),
## `friend`, `smells`, `asks`, `after`, and `loaf`, the pickup. The numbers are STORY.BREAD. The walk holds it through its hooks; it holds
## nothing of the scene.
class_name BreadSeller
extends RefCounted

const B := Config.STORY.BREAD

var def: Dictionary
var smelt: bool = false
var asked: bool = false
var given: bool = false
## He is sitting in the ring.
var seated: bool = false
## Seconds he has sat there.
var _sat: float = 0.0
## Seconds since she gave it (the card aside).
var _since: float = 0.0
## The loaf before him, until he eats it.
var _loaf: PropEntity = null


func _init(p_def: Dictionary) -> void:
	def = p_def


func update(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
	var p: Zampano = ctx.player
	if not smelt and not given and _far(ctx, def["lane"]) < B.SMELL:
		smelt = true
		_says(ctx, def["friend"], def["smells"])
	if not asked and _far(ctx, def["at"]) < B.ASK:
		asked = true
		smelt = true
		ctx.actor(def["who"]).set_behavior({"kind": "idle", "face": "player"})
		_says(ctx, def["who"], def["asks"])
	seated = asked and not given and p.state == "free" and _far(ctx, def["sit"]) < B.RING and JsMath.hypot(p.vx, p.vy) < Config.PLAYER.MOVING_SPEED
	if seated:
		p.sit_down()
		_sat += dt
		if _sat >= B.SIT:
			_give(ctx, w)
	else:
		_sat = 0.0
	if given and _since < B.AFTER:
		_since += dt
		if _loaf != null and _since >= B.EAT:
			ctx.world.remove_entity(_loaf)
			_loaf = null
			var f: Forage = Forage.peek(ctx)
			if f != null:
				f.ate_thing(ctx)
		if _since >= B.AFTER:
			_says(ctx, def["friend"], def["after"])


func _give(ctx: StoryScene, w: WalkStep.WalkState) -> void:
	given = true
	seated = false
	var p: Zampano = ctx.player
	# On his side of her, at his feet (before him, as he looks at her).
	var to: SvProjection.Vec2 = SvProjection.Vec2.new(float(def["at"][0]) - p.gx, float(def["at"][1]) - p.gy)
	var d: float = JsMath.max(0.01, JsMath.hypot(to.x, to.y))
	_loaf = Helpers.place_object(ctx, "loaf", SvProjection.Vec2.new(p.gx + to.x / d * B.BEFORE + 0.2, p.gy + to.y / d * B.BEFORE + 0.2))
	var loaf: Dictionary = (def["loaf"] as Dictionary).duplicate()
	loaf["at"] = SvProjection.Vec2.new(p.gx, p.gy)
	loaf["extra"] = true
	w.spawn.call(loaf)


## The walk's pointer: where he sits, lit while he does, once he has come near; null (the walk's own) otherwise.
func pointer(ctx: StoryScene) -> Variant:
	if given or _far(ctx, def["sit"]) > B.SHOWN:
		return null
	return {"at": _vec(def["sit"]), "label": null, "reach": B.RING, "open": seated}


## The autopilot's: whose first choice is always the first keeps to the four sights; the others go up the lane once the bread is smelt.
func pilot(p: Autopilot) -> Variant:
	if p.policy.choice == "first" or not smelt or given:
		return null
	return {"target": _vec(def["sit"]), "hold": true}


func _far(ctx: StoryScene, at: Array) -> float:
	return JsMath.hypot(float(at[0]) - ctx.player.gx, float(at[1]) - ctx.player.gy)


func _says(ctx: StoryScene, who: String, text: String) -> void:
	var a: Actor = ctx.actor(who)
	ctx.say(text, SvProjection.Vec2.new(a.gx, a.gy), def["colors"][0 if who == def["who"] else 1])


static func _vec(q: Array) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(float(q[0]), float(q[1]))
