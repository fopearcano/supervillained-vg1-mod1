## Port of src/content/campaign/chapters/ch2.ts
## Level 2 — On the edge of dreams: becoming the small knight. Under the desk the dream starts
## (after the sleep boundary of 1.5). The lecture's lessons, the bucket and his hunger to be
## admired become a preacher, a list of names, borrowed armour and the road to Venice. He is a
## small knight of Picardy in Robert de Clari's position: the destination is Jerusalem, the plan
## is decided by others (docs/STORY.md, chapter 2).
##
## Godot (godot/CLAUDE.md, "Walks and level 1"; ch1.gd is the model): `CH2` is a CampaignTypes.ChapterDef made by
## `_chapter()`; each sub-level's SubLevelDef is made just before its script (`_sub_2_N()`, then `script_2_N()`), so
## the text stays in the TS's order (the literals check reads this file's string literals in order). `ALMS_ERRAND` is
## an ErrandDef Dictionary (errand.gd's header), a static var (its foes' places are SvProjection.Vec2s), before CH2 as
## in the TS. The steps are made through `S` and the helpers (Helpers, Errand); run-time calls stay on their modules
## (HeadGearSteps). A walk hook takes the walk's parameters (`onAction` (ctx, w), `onUpdate` (ctx, w, dt)), a
## lullWalk's `onGood` (ctx, w, n), a followLeader's `onReach` (ctx, k).
class_name Ch2
extends RefCounted

const C := Config.C

## 2.2's errand: the alms in the mud of the tourney field, the cutpurses, and Bagnaskiz
## taking his toll among them (ADAPTATION). Exported for tests/errand.test.ts.
##
## The alms lie in six pockets round the field instead of anywhere (SV-Bowl prompt 03; the same eighteen, sixteen to find, the
## same cutpurses and the one toll): two by the south entrance, three in each of the four corners (the outside of the ring
## road with them) and four on the lists where the pug stands. A way round by the west and a way round by the east both come
## to the lists through his reach, from different sides; the treat arcs run outside the ring, from corner to corner.
static var ALMS_ARCS: Array[SvProjection.Vec2] = Ch2._alms_arcs()

static var ALMS_ERRAND: Dictionary = {
	"objective": "GET THE ALMS TO THE BOX BEFORE THE CUTPURSES DO.",
	"counter": "COINS",
	"seed": 22,
	"kit": "pennon",
	"things": [
		{"sprite": "coin", "kind": "coin", "label": "A DENIER", "count": 2, "area": {"x": 15, "y": 30, "w": 11, "h": 4}},
		{"sprite": "coin", "kind": "coin", "label": "A DENIER", "count": 3, "area": {"x": 2, "y": 24, "w": 10, "h": 11}},
		{"sprite": "coin", "kind": "coin", "label": "A DENIER", "count": 3, "area": {"x": 2, "y": 2, "w": 10, "h": 12}},
		{"sprite": "coin", "kind": "coin", "label": "A DENIER", "count": 4, "area": {"x": 16, "y": 13, "w": 9, "h": 9}},
		{"sprite": "coin", "kind": "coin", "label": "A DENIER", "count": 3, "area": {"x": 28, "y": 2, "w": 10, "h": 12}},
		{"sprite": "coin", "kind": "coin", "label": "A DENIER", "count": 3, "area": {"x": 28, "y": 24, "w": 10, "h": 11}},
	],
	"need": 16,
	"foes": [
		{"who": "crowdA", "at": SvProjection.Vec2.new(10.5, 20.5)},
		{"who": "bagnaskiz", "at": SvProjection.Vec2.new(21.5, 17.5), "toll": true},
		{"who": "crowdC", "at": SvProjection.Vec2.new(21.5, 33.5)},
		{"who": "crowdA", "at": SvProjection.Vec2.new(4.5, 30.5)},
	],
	# No sword and no shield yet (2.3): a bark-only fight is a slow one, so two barks (hp 1, a bark does 0.5) see one off.
	"fight": {
		"hp": 1,
		"speed": 1.2,
		"routLines": ["THAT DOG HAS TAKEN THE CROSS!", "IT WAS ON THE GROUND!", "KEEP YOUR HOLY LAND!"],
		"knockedText": "UP AGAIN. NO SHIELD YET: BARK BEFORE THEY COME TOO CLOSE.",
	},
	"walk": {"treatArcs": ALMS_ARCS},
}


static func _alms_arcs() -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for xy: Array in [
			[4.6, 33.2], [4.9, 30.4], [5.3, 27.6], [4.7, 24.8], [5.2, 22.4], [4.9, 19.4], [5.3, 16.0], [4.8, 13.4], [5.2, 10.6],
			[4.7, 8.0],
			[35.0, 33.0], [35.3, 30.2], [34.8, 27.4], [35.4, 24.0], [34.9, 21.0], [35.3, 18.0], [34.8, 15.2], [35.2, 12.2],
			[34.8, 9.4], [35.3, 6.8]]:
		out.append(SvProjection.Vec2.new(float(xy[0]), float(xy[1])))
	return out


static var CH2: CampaignTypes.ChapterDef = Ch2._chapter()


static func _chapter() -> CampaignTypes.ChapterDef:
	var ch: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	ch.number = 2
	ch.title = Titles.CHAPTER_TITLES[1]
	ch.menu_title = "Edge of dreams"
	ch.intro = "THE FOURTH CRUSADE. DREAMING, ZAMPANO TAKES CLARI'S PLACE."
	ch.cast = "CONFUSIONE AS ALEAUME, A CLERK; SBRIMBRULON AS PIERRE D'AMIENS, HIS LORD; BAGNASKIZ AS THE MARSHAL, GEOFFROI DE VILLEHARDOUIN; FULK OF NEUILLY"
	ch.theme = "jerusalem"
	ch.music = "level2"
	# The bullies in costume at the treats, in turn (story/walk/forage.gd).
	ch.raiders = [Raiders.JACK_AT_THE_TREATS] as Array[CampaignTypes.RaiderDef]
	ch.professor = {
		"text": "VILLEHARDOUIN SIGNED FOR THE SHIPS. LITTLE KNIGHTS LIKE CLARI HAD TO PAY.",
	}
	ch.sub_levels = [Ch2._sub_2_1(), Ch2._sub_2_2(), Ch2._sub_2_3()]
	return ch


static func _sub_2_1() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"2.1",
		"One step from Jerusalem",
		"WALK TO THE CITY GATE. KEEP YOUR HEAD UP.",
		"DREAM PROLOGUE (ADAPTATION; THE HELMET IS THE BUCKET OF 1.1). JERUSALEM AS THE PROMISED DESTINATION, NEVER REACHED. VILLEHARDOUIN (MARZIALS P. 8): THE COUNCIL WAS TOLD THE REAL OBJECTIVE WAS BABYLON (EGYPT), THE PEOPLE ONLY 'OVERSEAS'.",
		Ch2.script_2_1)


## 2.1's walk: the treats the scene reserves for the stage's first walk (the walk option `treatArcs`, story/walk/forage.gd;
## ADAPTATION): the bucket's lawn trail again under the helmet. They lie on the bends of the way, not in a straight run, so
## keeping the visor up and turning on the move is what collects them: the gap in the south wall, along the long corridor
## (one to a stride), the climb through the west gap, the turn east along the foot of the tree wall, the opening, and then
## weaving across the plain to the gate, a little to either side of the line; and the shorter way's (COURT_ARCS). Twenty-five of the
## stage's; the rest lie where the stage's own placement puts them.
static var GATE_ARCS: Array[SvProjection.Vec2] = Ch2._gate_arcs()

## 2.1's shorter way (ADAPTATION): the tiles the scene lays over the stage. A gap in the long wall, three wide, with the road's stones
## leading into it, straight ahead of where he comes up from the south; then, in the court the road goes round, five rows of columns
## (dream_columns.gd), each across the screen, two steps from one column to the next. Tiles [i, j].
const GAP_TILES: Array = [[34, 26], [35, 26], [36, 26]]
const GAP_STONES: Array = [[34, 28], [35, 28], [36, 28], [34, 27], [35, 27], [36, 27], [34, 25], [35, 25], [33, 25]]
const COLUMN_TILES: Array = [
	[33, 24], [35, 22], [37, 20],
	[27, 25], [29, 23], [31, 21],
	[25, 22], [27, 20], [29, 18],
	[23, 19], [25, 17], [29, 13],
	[22, 15], [24, 13],
]
## What stood where a column steps (or in a lane), gone from there: a palm, the tents, a rock, the old columns.
const CLEARED_TILES: Array = [[34, 23], [36, 22], [30, 24], [28, 19], [24, 20], [29, 16], [25, 16], [29, 11], [25, 12]]
## The house among the columns, and its door: the voices again, for whoever comes this way.
const COURT_HOUSE: Array = [31, 18]
## The treats that way: one at the mouth of the gap and one behind a column of each row but the last, where the way opens as it steps.
const COURT_ARCS: Array = [[34.5, 25.5], [32.3, 23.3], [30.3, 20.3], [26.3, 19.3], [24.3, 16.3]]
## How far round a column's second place no treat of the stage's own lies.
const COLUMN_CLEAR: float = 0.75


## StageOptions' `tiles` for 2.1.
static func _court_tiles() -> Array:
	var out: Array = []
	for t: Array in Ch2.GAP_TILES + Ch2.GAP_STONES:
		out.append([t[0], t[1], ":"])
	for t: Array in Ch2.CLEARED_TILES:
		out.append([t[0], t[1], "-"])
	for t: Array in Ch2.COLUMN_TILES:
		out.append([t[0], t[1], "C"])
	out.append(Ch2.COURT_HOUSE + ["H"])
	return out


## The two houses whose doors the leaders are behind (2.1's overheard plan): the one on the corridor (the stage's 'H' at column 18, row 28)
## and the one among the columns. He hears it once, at the one he passes first.
const DOOR_X: float = 18.5
const DOOR_Y: float = 28.5
## How close he comes to the corridor's house before the voices start, the seconds between the two lines, and how far off he no longer waits
## to see before he hears them.
const DOOR_RANGE: float = 6.0
const DOOR_GAP: float = 1.4
const DOOR_PASSED: float = 8.0
## The court: its left and near edges, and the line across the screen (x + y) past which its house's voices start.
const COURT_LEFT: float = 22.0
const COURT_FOOT: float = 26.0
const COURT_DOOR_LINE: float = 55.0
## He sees: the helmet is no further down than this.
const HELMET_UP: float = 0.2
## Where he is when the gate begins to move back (tiles from marker 1), how far it goes (tiles along the line away from
## the marker: one step) and the seconds it takes.
const GATE_STARTS_AT: float = 6.0
const GATE_STEP: float = 1.5
const GATE_SLIDE: float = 1.0
## 2.3: how close he comes to Jack, on the road, before the taunt (Jack stands at (8.5, 21.5)).
const TAUNT_RANGE: float = 9.0


## 2.3's supply run: the treats the scene reserves for the farms (the walk option `treatArcs`; ADAPTATION): three on the
## approach along the bottom road from the start and three after its bend north up the middle strip, short of the junction
## where Jack waits. Six of the stage's; the rest lie where the stage's own placement puts them (a longer trail shortened the
## autopilot's walk: SV-Bowl prompt 03, DECISIONS.md).
static var FARM_ARCS: Array[SvProjection.Vec2] = Ch2._farm_arcs()


static func _farm_arcs() -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for xy: Array in [
			[10.2, 51.6], [16.6, 51.7], [23.0, 51.7],
			[26.0, 49.6], [27.6, 46.6], [28.2, 43.6]]:
		out.append(SvProjection.Vec2.new(float(xy[0]), float(xy[1])))
	return out


## 2.3's errand: the bread and the water for Pierre's men, the farm dogs, Jack's lads and the pilgrims on the road south.
static var FARMS_ERRAND: Dictionary = {
	"objective": "BREAD FROM FARMS. WATER FROM THE STREAM.",
	"counter": "FOOD",
	"seed": 23,
	"kit": "spurs",
	"things": [
		# The bread lies over the farms, scattered by the errand's seed as it always was: forty of the forty-four are needed, so
		# every farm has to be crossed (a layout by farm pockets was tried: its route was shorter by a seventh, see DECISIONS.md).
		{"sprite": "loaf", "label": "A LOAF", "count": 30},
		# Water skins by the stream.
		{"sprite": "waterskin", "label": "A WATER SKIN", "count": 14, "area": {"x": 32, "y": 1, "w": 14, "h": 54}},
	],
	"need": 40,
	"foes": [
		{"who": "jack", "at": SvProjection.Vec2.new(27.5, 27.5), "cutOff": true},
		{"who": "pilgrim", "at": SvProjection.Vec2.new(27.5, 16.5)},
		{"who": "pilgrim", "at": SvProjection.Vec2.new(16.5, 27.5)},
		{"who": "pilgrim", "at": SvProjection.Vec2.new(44.5, 27.5)},
		{"who": "hound", "at": SvProjection.Vec2.new(13.5, 14.5)},
		{"who": "hound", "at": SvProjection.Vec2.new(46.5, 13.5)},
		{"who": "hound", "at": SvProjection.Vec2.new(13.5, 38.5)},
		{"who": "hound", "at": SvProjection.Vec2.new(21.5, 45.5)},
		{"who": "hound", "at": SvProjection.Vec2.new(46.5, 39.5)},
	],
	"fight": {"hp": 2, "speed": 1.5, "routLines": ["MAD DOG IN A TIN COAT!", "KEEP YOUR BREAD!", "WE WERE ONLY ASKING!", "YIP! YIP!"]},
	"walk": {"treatArcs": Ch2.FARM_ARCS},
}


static func _gate_arcs() -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for xy: Array in [
			[36.3, 34.0], [35.4, 32.3], [34.5, 30.6],
			[31.0, 29.7], [27.5, 30.3], [24.0, 29.6], [13.5, 30.3], [10.0, 29.7],
			[6.4, 26.6], [6.9, 24.9], [10.0, 24.2], [20.0, 23.2],
			[21.4, 20.1], [18.5, 17.2], [15.3, 17.6], [15.7, 14.3], [12.4, 14.7], [12.8, 11.5], [9.5, 11.9], [9.9, 8.6]] + Ch2.COURT_ARCS:
		out.append(SvProjection.Vec2.new(float(xy[0]), float(xy[1])))
	return out


## The great helm's gate: the city's gate prop (the stage's 'Q'), the one a script moves.
static func _gate_prop(ctx: StoryScene) -> PropEntity:
	for e: Entity in ctx.world.entities:
		if e is PropEntity and (e as PropEntity).kind == "gate":
			return e as PropEntity
	return null


static func script_2_1() -> Array[Step]:
	# `gate`: the gate prop; `home`: where it stands; `slide`: seconds of its going back (0 not begun); `heard`: the voices
	# behind the door (0 none, 1 the first said, 2 both); `heardAt`: the walk's clock at the first; `door`: the door they are behind; `columns`:
	# the ones on the shorter way (DreamColumns).
	var sc: Dictionary = {"gate": null, "home": null, "slide": 0.0, "heard": 0, "heardAt": 0.0, "door": null, "columns": null}
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("jerusalem", {"tiles": Ch2._court_tiles()})
			sc["columns"] = DreamColumns.new(ctx.world)
			# The bucket of 1.1, much grander: a great helm far too big for him. It has slipped before he moves.
			HeadGearSteps.put_on_head_gear(ctx, "helmet")
			ctx.visor = Config.STORY.VISOR.MAX),
		S.prof("JERUSALEM, YOU UNDERSTAND. THAT WAS WHAT THEY PREACHED."),
		S.walk({
			"objective": "WALK TO THE GATE. KEEP YOUR HEAD UP.",
			"goal": {"reach": "1"},
			"treatArcs": Ch2.GATE_ARCS,
			"treatClear": {"at": Ch2._column_steps(), "radius": Ch2.COLUMN_CLEAR},
			"noRun": true,
			"action": "BARK",
			"onAction": func(ctx: StoryScene, w: WalkStep.WalkState) -> void:
				Helpers.bark(ctx, "JERUSALEM!")
				w.data["bow"] = 0.8,
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				# The helmet (the bucket of 1.1, much grander) slides down whenever he lowers his head: standing still or
				# barking. It starts down: nothing has moved it yet.
				const V := Config.STORY.VISOR
				var p: Zampano = ctx.player
				var still: bool = JsMath.hypot(p.vx, p.vy) < 0.2
				var still_t: float = float(w.data.get("stillT", V.STILL_AFTER)) + dt if still else 0.0
				var bow: float = JsMath.max(0, float(w.data.get("bow", 0.0)) - dt)
				w.data["stillT"] = still_t
				w.data["bow"] = bow
				var down: bool = still_t > V.STILL_AFTER or bow > 0
				ctx.visor = (JsMath.min(V.MAX, ctx.visor + V.DOWN_RATE * dt) if down
					else JsMath.max(0, ctx.visor - V.UP_RATE * dt))
				if down and not w.data.get("told", false):
					w.data["told"] = true
					ctx.notice("THE HELMET SLIPS DOWN. WALK ON TO PUSH IT UP", C.cyan)
				Ch2._among_the_columns(ctx, w, sc["columns"], dt)
				# Behind a door (the house on the corridor, or the one among the columns), the leaders use another name for the
				# destination: two short lines as he passes, once, on his way.
				# They wait for him to see again, if the helmet is down.
				if sc["door"] == null:
					sc["door"] = Ch2._door_near(p)
				if sc["door"] != null and (ctx.visor < Ch2.HELMET_UP or Helpers.dist_to(ctx, sc["door"]) > Ch2.DOOR_PASSED):
					if sc["heard"] == 0:
						sc["heard"] = 1
						sc["heardAt"] = w.time
						ctx.say("(BEHIND A DOOR) ...EGYPT FIRST...", sc["door"], "#9aa4c0")
					elif sc["heard"] == 1 and w.time - float(sc["heardAt"]) >= Ch2.DOOR_GAP:
						sc["heard"] = 2
						ctx.say("...NOT A WORD TO THE MEN.", sc["door"], "#9aa4c0")
				# The gate goes back as he comes up to it, as the bowl did.
				if sc["gate"] == null:
					sc["gate"] = Ch2._gate_prop(ctx)
					if sc["gate"] != null:
						sc["home"] = SvProjection.Vec2.new((sc["gate"] as PropEntity).gx, (sc["gate"] as PropEntity).gy)
				if sc["gate"] != null and (float(sc["slide"]) > 0 or Helpers.dist_to(ctx, ctx.marker("1")) < Ch2.GATE_STARTS_AT):
					sc["slide"] = JsMath.min(Ch2.GATE_SLIDE, float(sc["slide"]) + dt)
					Ch2._slide_gate(ctx, sc),
			"pilot": func(_ctx: StoryScene, w: WalkStep.WalkState, pl: Autopilot) -> Variant:
				# The first choice keeps to the road, the last goes through the columns, a random one either.
				if not w.data.has("way"):
					w.data["way"] = pl.pick_index(2)
				return {"avoid": Ch2.GAP_TILES if w.data["way"] == 0 else []},
		}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.visor = 0
			HeadGearSteps.take_off_head_gear(ctx, "lift")
			# However quickly he came, the gate has gone its one step.
			if sc["gate"] != null:
				sc["slide"] = Ch2.GATE_SLIDE
				Ch2._slide_gate(ctx, sc)),
		S.card("ONE STEP AWAY", "THE GATE MOVES BACK.", {"color": "#f6c8e0", "seconds": 2}),
		S.say("zampano", "NOBODY SAID ANYTHING ABOUT EGYPT."),
		S.say("voice", "NOBODY SAID ANYTHING TO YOU."),
		S.say("zampano", "THERE WAS A CITY, AND IT WAS ALWAYS ONE STEP AWAY.", {"remembered": true}),
	]


## 2.1: where the columns stand after their step (no treat there).
static func _column_steps() -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for t: Array in Ch2.COLUMN_TILES:
		out.append(SvProjection.Vec2.new(float(t[0]) + DreamColumns.STEP_X + 0.5, float(t[1]) + DreamColumns.STEP_Y + 0.5))
	return out


## 2.1: the door whose voices he comes to: the corridor's within DOOR_RANGE, the court's once he is past the first row of columns; null: none.
static func _door_near(p: Zampano) -> SvProjection.Vec2:
	if p.gx > Ch2.COURT_LEFT and p.gy < Ch2.COURT_FOOT and p.gx + p.gy < Ch2.COURT_DOOR_LINE:
		return SvProjection.Vec2.new(float(Ch2.COURT_HOUSE[0]) + 0.5, float(Ch2.COURT_HOUSE[1]) + 0.5)
	if JsMath.hypot(p.gx - Ch2.DOOR_X, p.gy - Ch2.DOOR_Y) < Ch2.DOOR_RANGE:
		return SvProjection.Vec2.new(Ch2.DOOR_X, Ch2.DOOR_Y)
	return null


## 2.1's shorter way: a row steps as he comes up to it; a column he walks into throws him back and the helmet drops.
static func _among_the_columns(ctx: StoryScene, w: WalkStep.WalkState, columns: DreamColumns, dt: float) -> void:
	var p: Zampano = ctx.player
	var q: GameMap.MapProp = columns.knocked(p, ctx.visor < Ch2.HELMET_UP)
	if q != null:
		p.bounce(p.gx - q.x, p.gy - q.y)
		ctx.visor = Config.STORY.VISOR.MAX
		w.data["bow"] = JsMath.max(float(w.data["bow"]), Config.STORY.COLUMNS.KNOCK)
		ctx.shake(1.5)
		ctx.game.audio.play("clang")
	if columns.update(p, ctx.world.map, dt):
		# Stone on stone: a low thud.
		ctx.game.audio.play("beatDrum", {"rate": 0.6})
		if not w.data.get("stepped", false):
			w.data["stepped"] = true
			ctx.notice("THE COLUMNS TAKE A STEP", C.cyan)


## The gate along the line from marker 1 through its home, `slide` of GATE_SLIDE of the way to GATE_STEP tiles past it.
static func _slide_gate(ctx: StoryScene, sc: Dictionary) -> void:
	var g: PropEntity = sc["gate"]
	var home: SvProjection.Vec2 = sc["home"]
	var m: SvProjection.Vec2 = ctx.marker("1")
	var dx: float = home.x - m.x
	var dy: float = home.y - m.y
	var d: float = JsMath.hypot(dx, dy)
	var k: float = float(sc["slide"]) / Ch2.GATE_SLIDE
	g.set_grid_position(home.x + dx / d * Ch2.GATE_STEP * k, home.y + dy / d * Ch2.GATE_STEP * k)


static func _sub_2_2() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"2.2",
		"Names on a list",
		"SHOUT YOUR VOW WHEN FULK PAUSES.",
		"VILLEHARDOUIN (MARZIALS PP. 1-4): FULK OF NEUILLY PREACHES; THE INDULGENCE IS PROCLAIMED; AT THE TOURNEY OF ECRI THIBAUT OF CHAMPAGNE AND LOUIS OF BLOIS TAKE THE CROSS; SIX ENVOYS, VILLEHARDOUIN AMONG THEM, GO TO VENICE. FULK'S WORDS, THE VOW IN THE LULLS AND THE LIST ARE ADAPTATION. THE ALMS IN THE MUD AND THE CUTPURSES ARE ADAPTATION. BAGNASKIZ AND HIS TOLL IN THE ERRAND ARE ADAPTATION. FULK DIED BEFORE THE DEPARTURE (P. 18).",
		Ch2.script_2_2)


## 2.2: where the vow must be heard, one place after the other: among the tents, by the joust, before Fulk (the counts and the clerk
## come there). `who`: the two who stand there and turn to him (the second answers); `heard`: what a vow heard there says next.
static var VOW_PLACES: Array[Dictionary] = [
	{"at": SvProjection.Vec2.new(5.7, 18.8), "label": "THE TENTS", "heard": "HEARD. NOW THE JOUST.",
		"who": [["householdWoman", 5.3, 16.9], ["cook", 3.9, 17.4]]},
	{"at": SvProjection.Vec2.new(25.2, 4.3), "label": "THE JOUST", "heard": "HEARD. NOW TO FULK.",
		"who": [["knight", 23.4, 3.6], ["prince", 25.8, 3.0]]},
	{"at": SvProjection.Vec2.new(9.5, 10.5), "label": "FULK"},
]


static func _little_one(ctx: StoryScene, who: String) -> void:
	var a: Actor = ctx.actor(who)
	ctx.say("THE LITTLE ONE TOO?", SvProjection.Vec2.new(a.gx, a.gy), C.yellow)


static func script_2_2() -> Array[Step]:
	# Stage the two banks on either side of the projected aisle. A pilgrim is
	# taller than the dog, so a clear tile directly in front of him hides him.
	var crowd: Array[SvProjection.Vec2] = [
		SvProjection.Vec2.new(4.5, 12.5), SvProjection.Vec2.new(4.5, 6.5),
		SvProjection.Vec2.new(12.5, 6.5), SvProjection.Vec2.new(13.5, 4.5),
		SvProjection.Vec2.new(14.5, 2.5), SvProjection.Vec2.new(6.5, 11.5),
	]
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("fair", {"at": "S"})
			ctx.add_actor("fulk", "fulk", "0", {"kind": "idle", "face": "SE"})
			for k: int in crowd.size():
				ctx.add_actor("c%d" % k, "pilgrim", crowd[k], {"kind": "idle", "face": "N"})
			for n: int in Ch2.VOW_PLACES.size():
				var who: Array = Ch2.VOW_PLACES[n].get("who", [])
				for k: int in who.size():
					ctx.add_actor("v%d%d" % [n, k], who[k][0], SvProjection.Vec2.new(who[k][1], who[k][2]), {"kind": "idle", "face": "N"})),
		S.card("CHAMPAGNE", "THE TOURNAMENT", {"color": C.yellow, "seconds": 2}),
		S.say("fulk", "TAKE THE CROSS FOR JERUSALEM! WHOEVER GOES, GOES FORGIVEN."),
		Helpers.lull_walk({
			"objective": "SHOUT YOUR VOW IN THE PAUSES.",
			"action": "VOW",
			"source": "fulk",
			"places": Ch2.VOW_PLACES,
			"range": 2.6,
			"far": "NOBODY LISTENS HERE. STAND IN THE YELLOW RING.",
			"noise": ["TAKE THE CROSS!", "REPENT!", "OVERSEAS!", "LEAVE YOUR FIELDS!", "GOD SEES YOU!"],
			"noiseLabel": "FULK IS PREACHING",
			"drowned": "FULK DROWNS HIM OUT. WAIT FOR A PAUSE",
			"actText": "I GO TOO! WOOF!",
			"need": 3,
			"onGood": func(ctx: StoryScene, w: WalkStep.WalkState, n: float) -> void:
				var place: Dictionary = Ch2.VOW_PLACES[int(n) - 1]
				ctx.apply({"sentiment": 2.0})
				if place.has("who"):
					# Two turn to him, and one answers once his shout has faded; then the next place.
					for k: int in 2:
						ctx.actor("v%d%d" % [int(n) - 1, k]).set_behavior({"kind": "idle", "face": "player"})
					w.data["heard"] = n
					w.data["answer"] = 1.0
					ctx.notice(place["heard"], C.yellow, 2.2)
					return
				# Give the small knight the crowd's attention before the counts take it.
				for k: int in crowd.size():
					ctx.actor("c%d" % k).set_behavior({"kind": "idle", "face": "player"})
				# This is the one that binds: said aloud, it counts now.
				ctx.notice("A VOW. HE HAS SAID IT ALOUD.", C.yellow, 0.5),
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				var left: float = w.data.get("answer", 0.0)
				w.data["answer"] = left - dt
				if left > 0 and left <= dt:
					Ch2._little_one(ctx, "v%d1" % (int(w.data["heard"]) - 1)),
		}),
		S.fx({"unlock": "sermon", "grace": 5.0, "flags": {"vow": true}}),
		S.wait(0.6),
		S.call_fn(func(ctx: StoryScene) -> void:
			# Let the 1.2 s shout finish. The answer follows him as he steps aside,
			# without holding up the counts or the next choice.
			ctx.later(0.65, func() -> void:
				if ctx.actors.has("c5"):
					Ch2._little_one(ctx, "c5"))
			# Part to either side of the aisle before turning to the counts.
			for k: int in crowd.size():
				var a: Actor = ctx.actor("c%d" % k)
				var x: float = a.gx + (2.0 if a.gx >= 9.5 else -2.0)
				a.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(x, a.gy), "speed": 2.0})),
		S.wait(1.0),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.add_actor("count1", "marquis", SvProjection.Vec2.new(7.5, 5.5), {"kind": "idle", "face": "S"})
			ctx.add_actor("count2", "knight", SvProjection.Vec2.new(9.5, 5.5), {"kind": "idle", "face": "S"})
			for k: int in crowd.size():
				var c: Actor = ctx.actor("c%d" % k)
				c.set_behavior({"kind": "idle"})
				c.face_toward(8.5, 5.5)
			# The faces that turned to him turn to them: the line shows as they do, and has its time before the clerk asks.
			ctx.notice("THE COUNTS OF CHAMPAGNE AND BLOIS TAKE THE CROSS.", C.yellow)),
		S.wait(1.6),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.add_actor("clerk", "clerk", SvProjection.Vec2.new(11.5, 8.5), {"kind": "idle", "face": "player"})),
		S.ask("clerk", "NAME, AND WHOSE MAN YOU ARE.", [
			{
				"label": "A KNIGHT OF PICARDY. PUT ME NEAR THE TOP.",
				"effects": {"supervillained": 3.0, "standing": -2.0},
				"then": [S.say("clerk", "RANK FIRST. YOU GO AT THE BOTTOM.")],
			},
			{
				"label": "(JUST BE GLAD TO BE ON IT.)",
				"effects": {"sentiment": 3.0, "standing": 2.0},
				"then": [S.say("clerk", "(AT THE BOTTOM, VERY SMALL.)")],
			},
		]),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.add_actor("marshal", "bagnaskizMarshal", SvProjection.Vec2.new(5.5, 9.5), {"kind": "idle", "face": "player"})),
		S.card("BAGNASKIZ", "VILLEHARDOUIN, THE MARSHAL", {"color": C.orange, "seconds": 2.6}),
		S.say("marshal", "SIX OF US GO TO VENICE TO HIRE SHIPS."),
		S.say("zampano", "CAN I COME?"),
		S.say("marshal", "YOU CAN PAY, LATER. EVERYONE WILL PAY, LATER."),
		# The alms in the mud, the cutpurses and Bagnaskiz's toll (an errand, the Green Zone's treats and bully): ADAPTATION.
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("tourney", {"at": "S", "face": "N"})
			ctx.add_actor("fulk", "fulk", SvProjection.Vec2.new(19.5, 35.5), {"kind": "idle", "face": "player"})),
		S.card("BARK TWICE", "ROUND BUTTON, DOUBLE TAP OVER BUTTONS, OR B. DRIVE OFF A CUTPURSE.", {"color": C.cyan, "seconds": 3}),
		Errand.errand(Ch2.ALMS_ERRAND),
		S.say("fulk", "GOD COUNTS EVERY DENIER. SO WILL THE VENETIANS."),
		# The memory is kept here, in the Book, with no line to dismiss.
		S.fx({"remembered": "THERE WAS A LIST, AND I WAS AT THE BOTTOM OF IT."}),
	]


static func _sub_2_3() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"2.3",
		"A coat of mail too big",
		"BARK JACK AND HIS LADS OFF THE ROAD.",
		"ADAPTATION. CLARI SIGNS HIMSELF 'ROBERT OF CLARI, KNIGHT' (CLARI 120) AND RIDES IN PIERRE D'AMIENS'S BATTALION (CLARI 45-47, 75); ALEAUME OF CLARI, A CLERK, IS ROBERT'S BROTHER (CLARI 75-76). THE BORROWED ARMOUR AND ARMS, THE ROAD, JACK'S LADS, THE SPARRING AND THE FARMS ON THE ROAD SOUTH ARE INVENTED.",
		Ch2.script_2_3)


static func script_2_3() -> Array[Step]:
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("road", {"at": "S"})
			ctx.add_actor("conf", "confusione", SvProjection.Vec2.new(9.5, 26.5), {"kind": "follow", "target": ctx.player, "distance": 1.4, "speed": 3, "side": -0.8})),
		S.card("CONFUSIONE", "ALEAUME, CLARI'S BROTHER", {"color": C.cyan, "seconds": 2.4}),
		S.say("confusione", "BROTHER, I BORROWED A SWORD, A BELT AND A SHIELD. FETCH!"),
		# The first fight: barking only (no sword and no shield yet).
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.add_actor("jack", "jack", SvProjection.Vec2.new(8.5, 21.5), {"kind": "idle", "face": "player"})
			ctx.add_actor("lad1", "pilgrim", SvProjection.Vec2.new(6.5, 23.5), {"kind": "idle", "face": "player"})
			ctx.add_actor("lad2", "pilgrim", SvProjection.Vec2.new(5.5, 25.5), {"kind": "idle", "face": "player"})),
		S.card("BARK", "ROUND BUTTON, DOUBLE TAP OVER BUTTONS, OR B. PUSH THEM BACK.", {"color": C.cyan, "seconds": 3}),
		S.walk({
			"objective": "BARK JACK AND HIS LADS OFF THE ROAD.",
			# Jack's taunt is on the approach, over his head, once.
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, _dt: float) -> void:
				if not w.data.get("taunted", false) and Helpers.dist_to(ctx, SvProjection.Vec2.new(8.5, 21.5)) < Ch2.TAUNT_RANGE:
					w.data["taunted"] = true
					ctx.say("THE ROAD IS OURS. LIKE THE GATE.", SvProjection.Vec2.new(8.5, 21.5), C.orange),
			"fight": {
				"foes": ["jack", "lad1", "lad2"],
				"hp": 1,
				"speed": 1.4,
				"routLines": ["MAD DOG!", "KEEP YOUR TIN COAT!", "ALL RIGHT! ALL RIGHT!"],
				"knockedText": "UP AGAIN. NO SHIELD YET: BARK BEFORE THEY COME TOO CLOSE.",
			},
		}),
		S.call_fn(func(ctx: StoryScene) -> void:
			for n: String in ["jack", "lad1", "lad2"]:
				ctx.remove_actor(n)),
		S.walk({
			"objective": "GET THE SWORD, BELT AND SHIELD.",
			"pickups": [
				{"at": "2", "kind": "spot", "label": "A SWORD", "text": "BLUNT. HE HOLDS IT LIKE A BONE.", "sprite": "sword"},
				{"at": "3", "kind": "spot", "label": "A SWORD BELT", "text": "TWO SIZES TOO BIG. CLINK.", "sprite": "belt"},
				{"at": "4", "kind": "spot", "label": "A SHIELD", "text": "STILL WET.", "sprite": "shieldItem"},
			],
		}),
		S.fx({"unlock": "knight", "supervillained": 8.0}),
		S.sound("star"),
		S.skin("zampanoKnight"),
		S.emote("zampano", "bark"),
		S.say("zampano", "WOOF. (DEEPER.)"),
		S.say("confusione", "IT IS THE HELMET. IT ECHOES."),
		S.walk({
			"objective": "CHARGE! RUN DOWN THE ROAD.",
			"goal": {"reach": "6", "label": "CHARGE!"},
			"onUpdate": func(ctx: StoryScene, _w: WalkStep.WalkState, _dt: float) -> void:
				# The armour is heavy: walking is slower, and only a charge feels grand.
				ctx.player.speed_mul = 1.0 if ctx.player.running else 0.8,
		}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.player.speed_mul = 1
			ctx.add_actor("pierre", "sbrimbrulonKnight", SvProjection.Vec2.new(ctx.player.gx + 1, ctx.player.gy - 0.6), {"kind": "idle", "face": "player"})),
		S.card("SBRIMBRULON", "PIERRE D'AMIENS, YOUR LORD", {"color": C.cyan, "seconds": 2}),
		S.say("sbrimbrulon", "TRY SOMETHING THAT HITS BACK. MY SQUIRES HAVE STICKS."),
		# The second fight: sword and shield, against wooden swords.
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.add_actor("sq1", "knight", SvProjection.Vec2.new(10.5, 9.5), {"kind": "idle", "face": "player"})
			ctx.add_actor("sq2", "pilgrim", SvProjection.Vec2.new(5.5, 11.5), {"kind": "idle", "face": "player"})
			ctx.add_actor("sq3", "knight", SvProjection.Vec2.new(10.5, 12.5), {"kind": "idle", "face": "player"})
			ctx.actor("pierre").set_behavior({"kind": "idle", "face": "player"})),
		S.card("SWORD AND SHIELD", "SWIPE UP OVER BUTTONS TO STRIKE (U). SWIPE DOWN TO SHIELD (HOLD I). SMALL BUTTON OR Q SWITCHES ACTION.", {"color": C.cyan, "seconds": 3.6}),
		S.card("RED RING", "SHIELD AS IT FILLS. STRIKE WHEN HE STAGGERS. HE PARRIES AN EARLY BLOW.", {"color": C.yellow, "seconds": 3.2}),
		S.walk({
			"objective": "SPAR UNTIL ALL THREE SQUIRES YIELD",
			"fight": {"foes": ["sq1", "sq2", "sq3"], "hp": 2, "speed": 1.2, "health": 6, "parry": true, "routLines": ["I YIELD!", "MERCY, SIR DOG!", "ENOUGH, MESSIRE!"]},
		}),
		S.call_fn(func(ctx: StoryScene) -> void:
			for n: String in ["sq1", "sq2", "sq3"]:
				ctx.remove_actor(n)),
		S.say("zampano", "TO THE CRUSADE!"),
		S.say("confusione", "THE HOLY VOYAGE, BROTHER. WE ARE PILGRIMS."),
		# Pierre's order is given on the way, as he sets off.
		S.call_fn(func(ctx: StoryScene) -> void:
			var a: Actor = ctx.actor("pierre")
			ctx.say("GOOD. NOW WALK. VENICE IS A LONG WAY.", SvProjection.Vec2.new(a.gx, a.gy - 1), C.cyan)),
		Helpers.follow_leader({
			"objective": "FOLLOW PIERRE TO VENICE.",
			"leader": "pierre",
			"waits": "PIERRE WAITS",
			"path": ["7", "8", "9"],
			"speed": 1.6,
			"onReach": func(ctx: StoryScene, k: int) -> void:
				var lines: Array[String] = ["THEY SAY THE VENETIANS HAVE BUILT A WHOLE FLEET FOR US.", "THEY SAY IT IS ALREADY PAID FOR.", ""]
				var a: Actor = ctx.actor("pierre")
				if k >= 0 and k < lines.size() and lines[k] != "":
					ctx.say(lines[k], SvProjection.Vec2.new(a.gx, a.gy - 1), C.cyan),
		}),
		# The road south, weeks of it: the errand (the Green Zone's treats and bully): ADAPTATION.
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("farms", {"at": "S", "face": "NE"})
			ctx.add_actor("pierre", "sbrimbrulonKnight", "1", {"kind": "idle", "face": "player"})
			ctx.add_actor("conf", "confusione", "2", {"kind": "follow", "target": ctx.player, "distance": 1.4, "speed": 3, "side": -0.8})),
		Errand.errand(Ch2.FARMS_ERRAND),
		S.say("sbrimbrulon", "THE SHIPS WILL COST MORE THAN BREAD."),
		# The memory is kept here, in the Book, with no line to dismiss.
		S.fx({"remembered": "THERE WAS A COAT OF MAIL, AND I WAS INSIDE IT SOMEWHERE."}),
	]
