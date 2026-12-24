## What lies in the streets of 7.8 (ADAPTATION), on the way to the two sights: things dropped from the landing up to the bread seller's stall
## of 7.4, where nobody stands, and a few places where he may stop. Near one a ring shows round what lies there, lit once he is in it;
## the scene's own LOOK there has him turn to it and sniff, and one short line stands over it (STORY.LOST.READ seconds). Pressed again,
## the same line. Beside anything else that was dropped he sniffs and has nothing to say. Nothing is counted, given or kept: who goes by loses
## nothing, and the walk ends with its two sights. The loose things go with the page.
##
## The scene gives the places and the words (its level data, `def`): `dropped`, the things along the way ([key, x, y]); `tiles`, the big ones,
## laid with the stage ([i, j, symbol]: the scene does it); and `places`, each with its `at`, its `things`, its `line` and, where he may
## have been before, `known`: [a marvel of the Book, the line for who has it]. The numbers are STORY.LOST. The walk holds it through its
## hooks; it holds nothing of the scene but what it laid there.
class_name LostThings
extends RefCounted

const L := Config.STORY.LOST

var def: Dictionary
## Which places he has looked at, in their order.
var looked: Array[bool] = []
## The place whose line stands (-1: none yet), until when (the scene's time), and the last word LOOK got (its popup).
var _last: int = -1
var _until: float = 0.0
var _word: Popups.PopupEntry = null
var _laid: Array[PropEntity] = []


func _init(p_def: Dictionary) -> void:
	def = p_def
	for q: Dictionary in def["places"]:
		looked.append(false)


## The things on the ground, before the walk begins.
func lay(ctx: StoryScene) -> void:
	var things: Array = (def["dropped"] as Array).duplicate()
	for place: Dictionary in def["places"]:
		things.append_array(place["things"])
	for q: Array in things:
		_laid.append(Helpers.place_object(ctx, q[0], _vec(q[1], q[2])))


## The page turns: none of the loose things is left (the big ones are the stage's now, far from the next street).
func clear(ctx: StoryScene) -> void:
	for e: PropEntity in _laid:
		ctx.world.remove_entity(e)
	_laid.clear()


## LOOK: true when it was for something that lies here.
func look(ctx: StoryScene) -> bool:
	var p: Zampano = ctx.player
	var n: int = _in_ring(ctx)
	var at: SvProjection.Vec2 = _at(n) if n >= 0 else _under_his_nose(ctx)
	if at == null:
		return false
	# Its line still stands, or he is at it already, or he cannot (hurt, squatting). A bite or a bark does not keep him from it.
	if (n >= 0 and n == _last and ctx.time < _until) or p.state == "sniff" or not p.controllable:
		return true
	p.face(SvProjection.dir_from_grid_vector(at.x - p.gx, at.y - p.gy, p.facing))
	p.start_action("sniff", L.SNIFF)
	if n < 0:
		return true
	looked[n] = true
	says(ctx, line_of(ctx, n), at, Config.C.white)
	ctx.popups.hold_last(L.READ, L.RISE)
	_last = n
	_until = ctx.time + L.READ
	return true


## LOOK's words, one at a time: the last ones give way to these.
func says(ctx: StoryScene, words: String, at: SvProjection.Vec2, color: String) -> void:
	if _word != null:
		_word.life = 0
	_until = 0
	ctx.say(words, at, color)
	_word = ctx.popups.last


func line_of(ctx: StoryScene, n: int) -> String:
	var place: Dictionary = def["places"][n]
	var known: Variant = place.get("known")
	if known != null and ((ctx.state["book"] as Dictionary)["marvels"] as Array).has(known[0]):
		return known[1]
	return place["line"]


## The walk's rings: the places near him he has not looked at.
func rings(ctx: StoryScene) -> Array[Dictionary]:
	var out: Array[Dictionary] = []
	for n: int in looked.size():
		var away: float = _far(ctx, _at(n))
		if not looked[n] and away < L.SHOWN:
			out.append({"at": _at(n), "reach": L.RING, "open": away < L.RING})
	return out


## The autopilot's: whose first choice is always the first goes by; the others stop at each place in turn.
func pilot(ctx: StoryScene, p: Autopilot) -> Variant:
	var n: int = looked.find(false)
	if p.policy.choice == "first" or n < 0:
		return null
	return {"target": Helpers.clear_near(ctx, _at(n)), "act": _far(ctx, _at(n)) < L.RING}


## Where each place and each thing is (no Treat is to lie on them).
func spots() -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = _others()
	for n: int in looked.size():
		out.append(_at(n))
	return out


## Where the things with no line of their own are.
func _others() -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for q: Array in def["dropped"]:
		out.append(_vec(q[1], q[2]))
	for q: Array in def["tiles"]:
		out.append(_vec(q[0] + 0.5, q[1] + 0.5))
	return out


## The place in whose ring he stands (they lie far apart), or -1.
func _in_ring(ctx: StoryScene) -> int:
	for n: int in looked.size():
		if _far(ctx, _at(n)) < L.RING:
			return n
	return -1


## The nearest of the other things, right beside him, or null.
func _under_his_nose(ctx: StoryScene) -> SvProjection.Vec2:
	var best: SvProjection.Vec2 = null
	for q: SvProjection.Vec2 in _others():
		if _far(ctx, q) < L.NOSE and (best == null or _far(ctx, q) < _far(ctx, best)):
			best = q
	return best


func _at(n: int) -> SvProjection.Vec2:
	var at: Array = def["places"][n]["at"]
	return _vec(at[0], at[1])


static func _far(ctx: StoryScene, q: SvProjection.Vec2) -> float:
	return JsMath.hypot(q.x - ctx.player.gx, q.y - ctx.player.gy)


static func _vec(x: float, y: float) -> SvProjection.Vec2:
	return SvProjection.Vec2.new(x, y)
