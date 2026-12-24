## Who looks at whom in 7.1 (ADAPTATION; that the crews wonder at the city and that its people watch from the walls and the roofs is Clari's).
## Along the quay stand a few of our own men, busy, and none of them has looked up: each has a word as Zampano comes by. The scene's own LOOK
## beside one is caught: the man turns to the city and says what he sees. At the sight he stands by (`sight`) he looks up by himself. And at one
## sight (`turns`) the city looks back: its people come out on the walls and the roofs, one after the other from the nearest on, and from there on
## look at Zampano wherever he goes. They never say a word (in 7.3 and 8.4 nobody hears what the walls say).
## Nothing is counted, given or kept: who goes by loses nothing, and the walk ends with its three sights.
##
## The scene gives the men, the people and the words (its level data, `def`): `men` ({name, who, at: [x, y], hear: from how far his word is
## heard, busy, looks, sight?}; `toWork` and `toCity`, the ways they face), `turns`, `people` ([who, x, y] each, on a building) and `ways`
## ({to, room, at}: where the walk's arrow points while he is in that room, on his way to that sight). The numbers are STORY.LOOKERS. The walk holds it through its hooks; of the scene it holds only the last words said and
## the people it brought out (the World owns them, and frees them).
class_name Lookers
extends RefCounted

const L := Config.STORY.LOOKERS


## One of our men.
class Man extends RefCounted:
	## His level data.
	var def: Dictionary
	## His word is said (or there is no more need of it); he has looked up.
	var heard: bool = false
	var looks: bool = false
	## Seconds until he turns to the city, and until he says what he sees (-1: not to come, or done).
	var turn: float = -1.0
	var speak: float = -1.0

	func _init(p_def: Dictionary) -> void:
		def = p_def


var def: Dictionary
var men: Array[Man] = []
## The sights he has seen, in their order.
var seen: Array[String] = []
## The city's people, once they are out.
var people: Array[RoofWatcher] = []
## The last words said (their popup), whose they were, and from when another man may begin (the scene's time).
var _word: Popups.PopupEntry = null
var _by: Man = null
var _free: float = 0.0
## Until when the words of who looked up are to be read.
var _read: float = 0.0


func _init(p_def: Dictionary) -> void:
	def = p_def
	for d: Dictionary in def["men"]:
		men.append(Man.new(d))


## Our men at their places, before the walk begins.
func stand(ctx: StoryScene) -> void:
	var cast: Array[String] = []
	for q: Array in def["people"]:
		if not cast.has(q[0]):
			cast.append(q[0])
	Build.ensure_characters(cast)
	for m: Man in men:
		ctx.add_actor(m.def["name"], m.def["who"], SvProjection.Vec2.new(float(m.def["at"][0]), float(m.def["at"][1])),
			{"kind": "idle", "face": def["toWork"]})


## The walk's onUpdate (the walk's data keeps it as "lookers", for the checks).
func update(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
	w.data["lookers"] = self
	var answers: bool = false
	for m: Man in men:
		if m.turn >= 0:
			m.turn -= dt
			if m.turn < 0:
				_turn(ctx, m)
		if m.speak >= 0:
			answers = true
			m.speak -= dt
			if m.speak < 0:
				_says(ctx, m, m.def["looks"])
				_read = ctx.time + Lookers.reading(m.def["looks"])
	if answers or ctx.time < _free:
		return
	for m: Man in men:
		if not m.heard and far(ctx, m) < float(m.def["hear"]):
			m.heard = true
			_says(ctx, m, m.def["busy"])
			return


## LOOK: the man beside him, if there is one who has not looked up yet, does.
func look(ctx: StoryScene) -> void:
	var m: Man = _beside(ctx)
	if m == null:
		return
	m.looks = true
	m.heard = true
	m.turn = L.TURN
	m.speak = L.SPEAK


## The walk's onPickup: the man who stands by this sight looks up too (his words wait for the card), and at one of them the city looks back.
func sight(ctx: StoryScene, label: String) -> void:
	seen.append(label)
	for m: Man in men:
		if m.def.get("sight") == label and not m.looks:
			m.looks = true
			m.heard = true
			_turn(ctx, m)
			m.speak = L.AFTER
	if label == def["turns"]:
		_come_out(ctx)


## The walk's pointer: to the nearest sight not seen yet (`sights`: the walk's own), as the walk's own arrow, but by the scene's way to it where
## he is in a room of `ways`; null otherwise (the walk's own).
func pointer(ctx: StoryScene, sights: Array) -> Variant:
	var p: Zampano = ctx.player
	var next: Dictionary = _nearest(ctx, sights)
	for q: Dictionary in def["ways"]:
		var room: Array = q["room"]
		if q["to"] == next.get("label") and p.gx >= float(room[0]) and p.gy >= float(room[1]) and p.gx < float(room[2]) and p.gy < float(room[3]):
			return {"at": SvProjection.Vec2.new(float(q["at"][0]), float(q["at"][1])), "label": null}
	return null


## The nearest sight not seen yet: {label, away} (tiles); {} when none is left.
func _nearest(ctx: StoryScene, sights: Array) -> Dictionary:
	var out: Dictionary = {}
	for d: Dictionary in sights:
		var at: SvProjection.Vec2 = ctx.marker(d["at"])
		var away: float = JsMath.hypot(at.x - ctx.player.gx, at.y - ctx.player.gy)
		if not seen.has(d["label"]) and (out.is_empty() or away < out["away"]):
			out = {"label": d["label"], "away": away}
	return out


## Somebody has looked up and his words are still to come, or to be read: the walk does not end over them.
func answering(ctx: StoryScene) -> bool:
	return ctx.time < _read or men.any(func(m: Man) -> bool: return m.speak >= 0)


## The autopilot's: whose first choice is always the first goes by; the others LOOK beside each man, unless a sight is nearer.
func pilot(ctx: StoryScene, p: Autopilot, sights: Array) -> Variant:
	if p.policy.choice == "first":
		return null
	var m: Man = null
	for q: Man in men:
		if not q.looks and (m == null or far(ctx, q) < far(ctx, m)):
			m = q
	var next: Dictionary = _nearest(ctx, sights)
	if m == null or (not next.is_empty() and next["away"] < far(ctx, m)):
		return null
	return {"target": SvProjection.Vec2.new(float(m.def["at"][0]), float(m.def["at"][1])), "act": far(ctx, m) < L.NEAR * L.PILOT_NEAR}


## Where our men stand (no Treat is to lie under them).
func spots() -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for m: Man in men:
		out.append(SvProjection.Vec2.new(float(m.def["at"][0]), float(m.def["at"][1])))
	return out


## How far he is from a man (tiles).
func far(ctx: StoryScene, m: Man) -> float:
	return JsMath.hypot(float(m.def["at"][0]) - ctx.player.gx, float(m.def["at"][1]) - ctx.player.gy)


## How long a line stands (seconds): by its length, as a card's (STORY.CARD_READ).
static func reading(words: String) -> float:
	return JsMath.max(L.READ, Config.STORY.CARD_READ.BASE + words.length() / Config.STORY.CARD_READ.CPS)


func _beside(ctx: StoryScene) -> Man:
	var best: Man = null
	for m: Man in men:
		if not m.looks and far(ctx, m) < L.NEAR and (best == null or far(ctx, m) < far(ctx, best)):
			best = m
	return best


func _turn(ctx: StoryScene, m: Man) -> void:
	ctx.actor(m.def["name"]).set_behavior({"kind": "idle", "face": def["toCity"]})


## His last words give way to these; another man's stand on for their time. Upright they stand under a notice that shows (sideways they keep under
## it by themselves); sideways beside him, away from the view's side: over his head there is no room for them.
func _says(ctx: StoryScene, m: Man, words: String) -> void:
	if _word != null and _by == m:
		_word.life = 0
	var a: Actor = ctx.actor(m.def["name"])
	ctx.say_over(a, words, Config.C.white)
	ctx.popups.hold_last(Lookers.reading(words), L.RISE)
	_word = ctx.popups.last
	_by = m
	_free = ctx.time + L.GIVE
	var v: Depth.Rect = ctx.world.camera.view_rect()
	if ctx.notices_bottom > 0:
		_word.y = JsMath.max(_word.y, v.y + ctx.notices_bottom + L.UNDER + _word.text.text_height)
	if Display.is_landscape(ctx.w, ctx.h):
		var aside: float = _word.text.text_width / 2.0 + L.BESIDE
		_word.x += -aside if _word.x - aside * 2.0 > v.x else aside


func _come_out(ctx: StoryScene) -> void:
	for q: Array in def["people"]:
		var x: float = q[1]
		var y: float = q[2]
		var on: BuildingColumn.BuildingGroup = _under(ctx.world, x, y)
		if on == null:
			push_error("[story] 7.1: no building under %s at %s, %s" % [q[0], JsJson.number_text(x), JsJson.number_text(y)])
			continue
		var e: RoofWatcher = RoofWatcher.new(q[0], x, y, on, ctx.player, JsMath.hypot(x - ctx.player.gx, y - ctx.player.gy) * L.SPREAD)
		people.append(e)
		ctx.world.add_entity(e)


## The building whose footprint holds the point, or null.
static func _under(world: World, x: float, y: float) -> BuildingColumn.BuildingGroup:
	for g: BuildingColumn.BuildingGroup in world.buildings:
		var p: Buildings.BuildingPlacement = g.placement
		var d: Buildings.BuildingDef = Buildings.BUILDINGS[p.kind]
		if x >= p.i and x < p.i + d.a and y >= p.j and y < p.j + d.b:
			return g
	return null
