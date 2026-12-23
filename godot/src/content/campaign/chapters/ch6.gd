## Port of src/content/campaign/chapters/ch6.ts
## Level 6 — The long winter, Zara 1202-03 to Corfu, May 1203: a prince on credit. Scarcity,
## desertions and the young Alexios's offer, which turns the debt-ridden host towards
## Constantinople; at Corfu the host nearly breaks up and its leaders kneel to keep it together
## (Villehardouin pp. 22-30; Clari XVI-XVII and 31-39).
##
## Godot (godot/CLAUDE.md, "Walks and level 1", "Fights, the band, levels 2 and 3" and "Mini-games and level 4"; ch2.gd,
## ch3.gd and ch4.gd are the models): `CH6` is a CampaignTypes.ChapterDef made by `_chapter()`; each sub-level's
## SubLevelDef is made just before its script (`_sub_6_N()`, then `script_6_N()`), so the text stays in the TS's order
## (the literals check reads this file's string literals in order). `NAME_TRAIL` is a const Array of Dictionaries {at
## (a marker, a String: every one of the TS's is), text}; `RATIONS_ERRAND` an ErrandDef Dictionary (errand.gd's header),
## a static var (its foes' places are SvProjection.Vec2s), before CH6 as in the TS. 6.2's `let next` is a field of a
## Dictionary its closure shares (`sc["next"]`, godot/CLAUDE.md, rule 7) and its `spot` a lambda (k) -> Pickup; the
## rumour goes through `S.mini` with a factory lambda (`new RumourGame()` is `WordGames.RumourGame.new()`). A walk's
## `onPickup` takes the walk's parameters (ctx, the pickup, w); `w.spawn` is a Callable.
class_name Ch6
extends RefCounted

const C := Config.C

## Where the marquis's guest is talked about next (6.2): the cook, the tents, the council tent. The cook's own is where he stands,
## beside the start (`FIRST_CLUE_AT`; it was at marker 6 and he said it as well: told twice, SV-Bowl prompt 07).
const NAME_TRAIL: Array = [
	{"at": "", "text": "THE COOK: \"...THE GOOD WINE IS FOR THE MARQUIS BONIFACE...\""},
	{"at": "9", "text": "A TENT: \"...GERMANS, FROM KING PHILIP. ENVOYS...\""},
	{"at": "4", "text": "ANOTHER TENT: \"...A PRINCE. A GREEK PRINCE. HIS FATHER WAS DEPOSED...\""},
	{"at": "5", "text": "THE COUNCIL TENT: \"...BONIFACE SPEAKS FOR HIM...\""},
]

static func _points(xy: Array) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for q: Array in xy:
		out.append(SvProjection.Vec2.new(float(q[0]), float(q[1])))
	return out


## 6.1's errand: the treats the scene reserves for the rations' walk (the walk option `treatArcs`; ADAPTATION, SV-Bowl prompt 07).
## The safe line: up the road from the start, along the road under the camp and up the west strip by the quay's stores, every
## point outside the pug's range at the strip's head; and the inner cluster, a few treats by the hound that stands in the middle
## of the camp (its ground, a reason to bark). The stage's own treats fill the rest as before.
static var RATION_ARCS: Array[SvProjection.Vec2] = Ch6._points([
	[31.5, 45.5], [31.5, 42.0], [31.5, 38.5], [31.5, 35.0], [31.5, 31.5],
	[27.5, 30.5], [23.5, 30.5], [19.5, 30.5], [15.5, 30.5], [14.5, 27.5], [14.5, 24.5], [14.5, 21.5],
	[37.0, 19.5], [41.5, 19.5], [36.5, 22.5], [41.0, 23.0]])

## 6.1: the treats the scene reserves for the walk round the tents: up from the gap in the wall by the camp's south side
## to the first tents, then on to the three stops; the last tent (Aleaume's) is kept clear (`TENT_CLEAR`).
static var TENT_ARCS: Array[SvProjection.Vec2] = Ch6._points([
	[12.5, 17.5], [12.5, 15.0], [13.5, 12.5], [14.5, 9.5], [12.5, 7.5], [9.5, 6.0], [7.5, 5.0]])

## 6.1: nothing lies within `TENT_CLEAR_RADIUS` of the last tent: the choice is read with nothing to eat beside it.
static var TENT_CLEAR: Array[SvProjection.Vec2] = Ch6._points([[8.5, 13.5], [8.2, 12.85]])
const TENT_CLEAR_RADIUS: float = 3.2

## 6.1 (level data, seconds): Jack's call is made this long into the last approach; the run then settles for `SETTLE` before the
## first line and the choice; the dice's answer holds the scene `LEAVE` while Aleaume walks off (a level's pacing, not a tuning number).
const JACK_CALL_AT: float = 0.4
const SETTLE: float = 1.2
const LEAVE: float = 2.4

## 6.2: where the cook stands, by the east camp's fire, a few steps from the start, and where the first rumour lies: at his feet on the
## player's side, so that its label is not hidden behind him, 0.85 tiles from the start (a step, not already picked up).
const COOK_AT: Array = [27.2, 30.4]
const FIRST_CLUE_AT: Array = [27.7, 31.2]

## 6.2: the treats the scene reserves for the walk that follows the talk (`treatArcs`): up from the gap in the wall to the first
## tents (the second rumour), round the tent at the west to the third, and on east under the trees to the council tent.
static var TALK_ARCS: Array[SvProjection.Vec2] = Ch6._points([
	[12.5, 17.5], [11.0, 14.5], [9.5, 11.5], [8.5, 9.0],
	[4.0, 7.0], [7.0, 5.5], [10.5, 5.8], [12.0, 6.5]])

## 6.1: the two loaves that lie in the pug's yard (the road and the strip by the house wall, either side of him), each with a clear
## stand and a clear way for him from at least three of eight sides (tested); the toll's spare supply is four, these two the ones he may take.
const YARD_LOAVES: Array = [[14.5, 14.5], [9.5, 17.5]]

## 6.1's errand: bread, water and firewood across the winter quarters, the strays of Zara, and
## Bagnaskiz's toll (ADAPTATION). Exported for tests/errand.test.ts.
static var RATIONS_ERRAND: Dictionary = {
	"objective": "BRING IN BREAD, WATER AND FIREWOOD.",
	"counter": "SUPPLIES",
	"seed": 61,
	"kit": "whetstone",
	"walk": {"treatArcs": Ch6.RATION_ARCS},
	"things": [
		# Two loaves in the pug's yard, at the head of the west strip (YARD_LOAVES): the spare supply is the toll's to take, and a
		# wide route by the roads never starts it (41 of the others lie beyond his range, one more than the 40 it needs).
		{"sprite": "loaf", "label": "A LOAF", "at": Ch6._points(Ch6.YARD_LOAVES)},
		# Bread from the stores on the quay and from the bakers by the south road.
		{"sprite": "loaf", "label": "A LOAF", "count": 6, "area": {"x": 7, "y": 12, "w": 16, "h": 43}},
		{"sprite": "loaf", "label": "A LOAF", "count": 6, "area": {"x": 33, "y": 46, "w": 22, "h": 9}},
		{"sprite": "biscuit", "label": "A SHIP'S BISCUIT", "count": 8, "area": {"x": 7, "y": 12, "w": 5, "h": 43}},
		# Water skins at the camp's wells, firewood in the wood.
		{"sprite": "waterskin", "label": "A WATER SKIN", "count": 10, "area": {"x": 17, "y": 15, "w": 28, "h": 29}},
		{"sprite": "firewood", "label": "FIREWOOD", "count": 12, "area": {"x": 45, "y": 1, "w": 10, "h": 40}},
	],
	"need": 40,
	"foes": [
		{"who": "bagnaskiz", "at": SvProjection.Vec2.new(11.5, 14.5), "toll": true},
		{"who": "hound", "at": SvProjection.Vec2.new(9.5, 41.5)},
		{"who": "hound", "at": SvProjection.Vec2.new(39.5, 20.5)},
		{"who": "hound", "at": SvProjection.Vec2.new(49.5, 6.5)},
		{"who": "hound", "at": SvProjection.Vec2.new(50.5, 21.5)},
		{"who": "hound", "at": SvProjection.Vec2.new(41.5, 50.5)},
	],
	"fight": {"hp": 2, "speed": 1.4, "health": 7, "routLines": ["YIP! YIP!", "A DOG WITH A SWORD? NOT FAIR!", "KEEP YOUR BREAD, TIN DOG!", "KAI! KAI! KAI!"]},
}


static var CH6: CampaignTypes.ChapterDef = Ch6._chapter()


static func _chapter() -> CampaignTypes.ChapterDef:
	var ch: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	ch.number = 6
	ch.title = Titles.CHAPTER_TITLES[5]
	ch.intro = "ZARA, WINTER 1202-03."
	ch.cast = "CONFUSIONE AS ALEAUME; JACK AT THE DICE; WATSON, A SAILOR OF THE FLEET; SBRIMBRULON AS PIERRE; THE YOUNG ALEXIOS; BAGNASKIZ AS THE MARSHAL"
	ch.theme = "winter"
	ch.music = "level6"
	# The bullies in costume at the treats, in turn (story/walk/forage.gd).
	ch.raiders = [Raiders.WATSON_AT_THE_TREATS, Raiders.JACK_AT_THE_TREATS] as Array[CampaignTypes.RaiderDef]
	ch.professor = {
		"text": "A PRINCE PROMISED TWO HUNDRED THOUSAND MARKS. YOU WOULD HAVE BELIEVED HIM TOO.",
	}
	ch.sub_levels = [Ch6._sub_6_1(), Ch6._sub_6_2(), Ch6._sub_6_3()]
	return ch


static func _sub_6_1() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"6.1",
		"Short rations",
		"BRING IN BREAD, WATER AND FIREWOOD.",
		"VILLEHARDOUIN PP. 25-26 (DESERTIONS OVER THE WINTER; A SHIP SENT TO SYRIA, AN OATH BROKEN) AND CLARI 16 / XVI (THE WINTER AT ZARA; NO MONEY OR FOOD TO REACH BABYLON OR ALEXANDRIA). THE RATIONS, THE DICE AND THE SHARED BREAD ARE ADAPTATION: THE NEW SETUP OF THE 'COMRADESHIP' FLAG READ AT THE BREACH (7.7). THE HOST WINTERED IN THE CONQUERED CITY, DIVIDED BETWEEN THE VENETIANS AND THE PILGRIMS (VILLEHARDOUIN PP. 21-22); THE CAMP BY ITS WALLS, THE ERRAND ACROSS THE WINTER QUARTERS (THE BREAD, THE WATER, THE FIREWOOD AND THE STRAY DOGS) ARE ADAPTATION; SO ARE BAGNASKIZ AND HIS TOLL IN THE ERRAND.",
		Ch6.script_6_1)


static func script_6_1() -> Array[Step]:
	return [
		# The day's bread, water and firewood, fetched across the winter quarters (an errand, the
		# Green Zone's treats and bully): ADAPTATION. Only dogs to fight (the strays and Bagnaskiz, a
		# pug): at Zara the sword stays off Christians (5.3). Pierre's order is read in motion (a notice) and is the
		# objective's too (SV-Bowl prompt 07).
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("wintercamp", {"at": "S", "face": "N"})
			ctx.add_actor("pierre", "sbrimbrulonKnight", "1", {"kind": "idle", "face": "player"})
			ctx.notice("BRING IT IN BEFORE DARK. IT IS DARK EARLY NOW.", C.yellow)),
		Errand.errand(Ch6.RATIONS_ERRAND),
		S.card("FORTY LOADS", "HALF A LOAF EACH.", {"color": C.yellow, "seconds": 2.6}),
		S.stage("winter", [
			{"name": "k1", "who": "knight", "at": "4", "face": "SE"},
			{"name": "k2", "who": "knight", "at": "5", "face": "SW"},
			{"name": "k3", "who": "pilgrim", "at": "9", "face": "E"},
			{"name": "jack", "who": "jack", "at": "7", "face": "W"},
			{"name": "conf", "who": "confusione", "at": "3", "face": "NE"},
		]),
		# His own half loaf over his head from here to the choice (the label leaves room for a treat).
		S.carry("HALF A LOAF"),
		# The ration news is at the tents (a spot each): the knight, the sergeant, the pilgrim, the last one too (Ch4.hold_last_card).
		S.walk(Ch4.hold_last_card({
			"objective": "TAKE RATIONS ROUND THE TENTS.",
			"treatArcs": Ch6.TENT_ARCS,
			"pickups": [
				{"at": SvProjection.Vec2.new(5.5, 6.5), "kind": "spot", "label": "A KNIGHT", "text": "\"FOR A KNIGHT. IN VENICE MY HORSE ATE BETTER.\""},
				{"at": SvProjection.Vec2.new(14.5, 6.5), "kind": "spot", "label": "A SERGEANT", "text": "\"A SHIP LEFT FOR SYRIA THIS MORNING. THEY SWORE TO STAY WITH US.\""},
				{"at": SvProjection.Vec2.new(6.5, 9.5), "kind": "spot", "label": "A PILGRIM", "text": "\"BABYLON? ALEXANDRIA? WITH WHAT MONEY? WITH WHAT FOOD?\""},
			],
		})),
		# The last approach: Jack's call from the fire is heard on the way (a popup over him, 1.2 s), and nothing lies by Aleaume.
		S.walk({
			"objective": "FIND ALEAUME AT THE LAST TENT.",
			"goal": {"reach": "3", "radius": 1.4, "label": "ALEAUME"},
			"treatClear": {"at": Ch6.TENT_CLEAR, "radius": Ch6.TENT_CLEAR_RADIUS},
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, _dt: float) -> void:
				if w.time >= Ch6.JACK_CALL_AT and not WalkStep._truthy(w.data.get("called")):
					w.data["called"] = true
					var j: Actor = ctx.actor("jack")
					ctx.say("DICE! THE WINNER EATS TWICE!", SvProjection.Vec2.new(j.gx, j.gy), C.orange),
		}),
		# The run settles: nothing moves, nothing to collect, before the lines and the choice.
		S.wait(Ch6.SETTLE),
		S.say("confusione", "I GAVE MINE TO A BOY FROM ARRAS."),
		S.say("confusione", "THE RICH HAVE WINE. WE POOR KNIGHTS HAVE THIS."),
		S.ask("confusione", "(HE LOOKS AT THE HALF LOAF. THEN HE LOOKS AWAY.)", [
			{
				"label": "(BREAK IT IN TWO. GIVE HIM THE BIGGER HALF.)",
				"cost": Config.STORY.COST.SHARE,
				"effects": {"supervillained": 8.0, "flags": {"comradeship": true}, "value": "Comradeship"},
				"then": [
					S.drop_carried(),
					# Beside Aleaume, clear of the table at (7, 12): the old (7.9, 12.6) was inside it.
					S.move("zampano", SvProjection.Vec2.new(8.2, 12.85), 1.6),
					S.say("voice", "THEY EAT BACK TO BACK FOR WARMTH."),
					S.say("confusione", "YOU WILL REGRET THIS AT ABOUT MIDNIGHT, BROTHER."),
				],
			},
			{
				"label": "(GO AND PLAY DICE WITH JACK.)",
				"effects": {"standing": 4.0, "flags": {"comradeship": false}},
				"then": [
					S.drop_carried(),
					# He walks off into the cold without a word (6, the far side of the camp), and the scene waits for it.
					S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("conf").set_behavior({"kind": "goto", "to": ctx.marker("6"), "speed": 1.2})),
					S.say("jack", "ONE OF US!"),
					S.wait(Ch6.LEAVE),
				],
			},
		]),
		S.say("zampano", "THERE WAS HALF A LOAF, AND IT WAS NEVER ENOUGH.", {"remembered": true}),
	]


static func _sub_6_2() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"6.2",
		"A prince on credit",
		"FOLLOW THE TALK FROM THE COOK TO THE COUNCIL.",
		"VILLEHARDOUIN PP. 23-25: THE ENVOYS OF KING PHILIP; THE OFFER (OBEDIENCE TO ROME, 200,000 MARKS, FOOD FOR A YEAR, 10,000 MEN FOR A YEAR, 500 KNIGHTS FOR LIFE); THE DEBATE; ONLY TWELVE SWEAR FOR THE FRANKS. CLARI XVII (MUNRO): BONIFACE HAD MET THE YOUNG MAN AT PHILIP'S COURT. THE TRAIL, THE GARBLED PIECES AND THE SLIPS ARE ADAPTATION.",
		Ch6.script_6_2)


static func script_6_2() -> Array[Step]:
	var sc: Dictionary = {"next": 1}
	var spot: Callable = func(k: int) -> Dictionary:
		var at: Variant = SvProjection.Vec2.new(float(Ch6.FIRST_CLUE_AT[0]), float(Ch6.FIRST_CLUE_AT[1])) if k == 0 else Ch6.NAME_TRAIL[k]["at"]
		return {"at": at, "kind": "spot", "label": "\"BONIFACE\"", "text": Ch6.NAME_TRAIL[k]["text"]}
	return [
		# The cook at the east camp's fire, by the start: the talk begins at his feet (the first rumour), no second telling.
		S.stage("winter", [{"name": "cook", "who": "cook", "at": SvProjection.Vec2.new(float(Ch6.COOK_AT[0]), float(Ch6.COOK_AT[1])), "face": "S", "behavior": {"kind": "idle", "face": "player"}}], {"at": "S"}),
		S.walk({
			"objective": "FOLLOW THE TALK TO THE COUNCIL TENT.",
			"pickups": [spot.call(0)],
			"need": float(Ch6.NAME_TRAIL.size()),
			"treatArcs": Ch6.TALK_ARCS,
			# The card of the pickup that ends a walk is cut off by the walk's end (Ch4.hold_last_card): the council tent's too.
			"onPickup": func(_ctx: StoryScene, _p: Dictionary, w: WalkStep.WalkState) -> void:
				w.data["cardQueued"] = true
				if sc["next"] < Ch6.NAME_TRAIL.size():
					# spot(next++)
					var k: int = sc["next"]
					sc["next"] = k + 1
					w.spawn.call(spot.call(k)),
			"doneWhen": func(_ctx: StoryScene, w: WalkStep.WalkState) -> bool:
				if w.data.get("cardQueued", false):
					w.data["cardQueued"] = false
					return false
				return true,
		}),
		S.mini(func() -> MiniGame: return WordGames.RumourGame.new(), {"won": {"supervillained": 3.0}, "rough": {"supervillained": 2.0}}),
		S.card("THE LEADERS AGREE", "ONLY A DOZEN SWEAR.", {"color": C.yellow, "seconds": 2.2}),
		# Only now, after the puzzle: the host's money hangs on the prince's offer (Alexios, Isaac's son), and nothing is paid until
		# his father has the throne back.
		S.say("zampano", "SO WE TAKE ALEXIOS TO CONSTANTINOPLE, AND HIS FATHER ISAAC GETS HIS THRONE BACK. WHO PAYS FOR THE SHIPS?"),
		S.say("marshal", "THE PRINCE WILL PAY. ONCE HE IS EMPEROR."),
		S.say("zampano", "THERE WAS A PRINCE, AND HE WAS PAYING WITH A THRONE HE DID NOT HAVE.", {"remembered": true}),
	]


static func _sub_6_3() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"6.3",
		"On their knees at Corfu",
		"FOLLOW PIERRE TO THE DISSENTERS' CAMP.",
		"VILLEHARDOUIN PP. 27-30: THE YOUNG ALEXIUS JOINS AT CORFU; MORE THAN HALF THE HOST, PETER OF AMIENS AMONG THEM, MEANS TO STAY; THE CHIEFS GO ON THEIR KNEES; A COVENANT TO STAY TOGETHER UNTIL MICHAELMAS; SAILING ON THE EVE OF PENTECOST 1203. CLARI 31-33 AND 39: 'BAH! WHAT HAVE WE TO DO IN CONSTANTINOPLE?'; THE BISHOPS CALL IT 'A GOOD WORK OF GREAT MERIT'. ZAMPANO'S ADVICE IS ADAPTATION. SO ARE PIERRE'S MEN, THE SHIPS FILLED WITH WATER AND BISCUIT, JACK'S DICE, WATSON'S DIRTY TRICK AND THE ISLAND'S DOGS.",
		Ch6.script_6_3)


## 6.3's loading run: the treats the scene reserves for the walk (`treatArcs`; ADAPTATION, SV-Bowl prompt 07): two linked arcs between
## the springs in the east and the ovens in the north. The southern one runs along the road under the town past the lane Jack
## cuts across; the northern one skirts the corner where Watson squats, three tiles and more from him.
static var CORFU_ARCS: Array[SvProjection.Vec2] = Ch6._points([
	[36.5, 26.5], [33.5, 24.0], [30.5, 22.0], [27.5, 20.5], [23.5, 21.0], [22.5, 24.0],
	[36.5, 16.5], [33.5, 12.5], [30.5, 10.0], [28.5, 8.5], [24.5, 6.5]])


## 6.3's walk behind Pierre (ADAPTATION): the long way to the camp, by the shore and the wood, with six of his men to call and to keep
## together (chapters/stragglers.gd). The points of his way; at the third and the ninth he stops.
static var PIERRES_WAY: Array = [
	SvProjection.Vec2.new(15.0, 23.35), SvProjection.Vec2.new(18.4, 23.4), SvProjection.Vec2.new(20.6, 22.9),
	SvProjection.Vec2.new(18.7, 20.4), SvProjection.Vec2.new(17.0, 18.4), SvProjection.Vec2.new(17.0, 14.2), SvProjection.Vec2.new(17.2, 12.7),
	SvProjection.Vec2.new(19.2, 11.6), SvProjection.Vec2.new(21.6, 11.3),
	SvProjection.Vec2.new(19.2, 11.6), SvProjection.Vec2.new(17.2, 12.7), "5", "4", "6"]
const PIERRES_MEN: Dictionary = {
	"leader": "pierre",
	"speaks": "sbrimbrulon",
	"objective": "FOLLOW PIERRE TO THE DISSENTERS' CAMP.",
	"call": "BARK BESIDE PIERRE'S MEN.",
	"fetch": ["A MAN TURNS BACK. BARK BESIDE HIM.", "TWO MEN TURN BACK. BARK BESIDE THEM."],
	"stops": [
		{"at": 2, "asks": "OURS CAME DOWN HERE TO LOOK AT THE WATER. CALL THEM, LITTLE ONE.", "men": [
			{"name": "barefoot", "who": "stranger", "at": [23.6, 19.7], "face": "NE", "says": "JERUSALEM, THEY SAID."},
			{"name": "count", "who": "clerkA", "at": [26.0, 21.7], "face": "E", "says": "I CAN COUNT. THEY CANNOT."},
			{"name": "wine", "who": "cellarer", "at": [20.5, 24.5], "face": "S", "says": "THE WINE IS GONE TOO."},
		], "tells": ["stranger", "TWICE THEY SAID ONE LAST THING. THIS IS THE THIRD."]},
		{"at": 8, "asks": "MORE OF OURS IN THE WOOD. ONE OF THEM SNORES.", "men": [
			{"name": "zara", "who": "preacher", "at": [25.4, 11.5], "face": "E", "says": "ZARA WAS ENOUGH FOR ME."},
			{"name": "burgher", "who": "burgher", "at": [22.5, 8.6], "face": "N", "says": "IS THERE A SHIP TO SYRIA?"},
			{"name": "sleeper", "who": "crowdA", "at": [19.5, 7.5], "face": "S", "asleep": "FIVE MORE MINUTES.", "says": "I WAS IN JERUSALEM. ASLEEP."},
		], "tells": ["burgher", "TWO HUNDRED THOUSAND MARKS, HE SAYS. WHO HAS SEEN ONE?"]},
	],
	"turns": [
		{"at": 5, "men": [{"way": [[17.0, 20.2], [16.3, 21.4], [15.5, 22.6], [15.2, 23.4]], "says": "THE PRINCE PAYS, THOUGH.", "lost": "HE SAILS WITH THE PRINCE."}]},
		{"at": 10, "men": [{"way": [[20.6, 11.3], [24.5, 11.3]], "says": "I LEFT MY HAT.", "lost": "HE STAYS WITH HIS HAT."}]},
		{"at": 12, "men": [
			{"way": [[11.4, 15.4], [11.4, 19.4]], "says": "ONE CUP. IN THE TOWN.", "lost": "HE STAYS FOR THE CUP."},
			{"way": [[12.5, 9.5], [13.5, 5.5]], "says": "I HEARD SHEEP.", "lost": "HE STAYS WITH THE SHEEP."},
		]},
	],
	"back": ["ALL RIGHT, ALL RIGHT.", "A SMALL DOG. A BIG VOICE.", "SYRIA, THEN.", "COMING. COMING."],
	"camp_at": 13,
	"camp": [[2.7, 10.3], [3.6, 9.6], [4.6, 9.2], [6.2, 9.2], [8.2, 10.5], [9.8, 10.6]],
}


static func script_6_3() -> Array[Step]:
	var men: Stragglers = Stragglers.new(Ch6.PIERRES_MEN)
	return [
		# The prince has just come ashore: he and the marquis stand beside the start, by the town,
		# east of Pierre's way up to '5'.
		S.stage("island", [
			{"name": "prince", "who": "prince", "at": SvProjection.Vec2.new(14.4, 22.4), "face": "SW"},
			{"name": "marquis", "who": "marquis", "at": SvProjection.Vec2.new(15.9, 24.2), "face": "W"},
		], {"at": "S"}),
		S.card("CORFU", "SPRING 1203", {"color": C.yellow, "seconds": 2.0}),
		S.say("prince", "I AM ALEXIOS, SON OF ISAAC. PUT MY FATHER BACK ON HIS THRONE AND I WILL PAY."),
		S.say("voice", "HE IS SHORTER THAN HIS PROMISE."),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.add_actor("pierre", "sbrimbrulonKnight", SvProjection.Vec2.new(ctx.marker("S").x - 1, ctx.marker("S").y - 0.6), {"kind": "idle", "face": "player"})),
		S.say("sbrimbrulon", "BAH. WHAT HAVE WE TO DO IN CONSTANTINOPLE? WE STAY AND SEND FOR SHIPS TO SYRIA."),
		Helpers.follow_leader({
			"objective": "FOLLOW PIERRE TO THE DISSENTERS' CAMP.",
			"leader": "pierre",
			"path": Ch6.PIERRES_WAY,
			"speed": 2.4,
			"action": "BARK",
			"onAction": func(ctx: StoryScene, w: WalkStep.WalkState) -> void: men.bark(ctx, w),
			"onReach": func(ctx: StoryScene, k: int) -> void: men.reach(ctx, k),
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void: men.update(ctx, w, dt),
			"stays": func(ctx: StoryScene) -> bool: return men.stays(ctx),
			"pointer": func(ctx: StoryScene, _w: WalkStep.WalkState) -> Variant: return men.pointer(ctx),
			"pilot": func(ctx: StoryScene, p: Autopilot) -> Variant: return men.pilot(ctx, p),
		}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.add_actor("l1", "marquis", SvProjection.Vec2.new(6.5, 12.5), {"kind": "idle", "face": "W"})
			ctx.add_actor("l2", "bagnaskizMarshal", SvProjection.Vec2.new(6.5, 11.5), {"kind": "idle", "face": "W"})
			for n: String in ["l1", "l2"]:
				ctx.actor(n).emote("hurt", 1.2)),
		S.card("THE LEADERS KNEEL", "THEY WILL NOT RISE UNTIL THE HOST AGREES TO STAY.", {"color": "#f0d8a0", "seconds": 2.8}),
		S.say("marshal", "IF YOU GO, JERUSALEM IS LOST. STAY."),
		S.ask("sbrimbrulon", "THEY ARE ON THEIR KNEES, LITTLE ONE. WHAT DO WE DO?", [
			{
				"label": "LET THEM GET UP. WE STAY TOGETHER.",
				"effects": {"standing": 6.0, "flags": {"corfu": "stay"}},
				"then": [S.say("sbrimbrulon", "YOU ARE SOFTER THAN YOU LOOK.")],
			},
			{
				"label": "WE SAID SYRIA. A WORD IS A WORD.",
				"effects": {"supervillained": 3.0, "standing": -3.0, "flags": {"corfu": "syria"}},
				"then": [S.say("sbrimbrulon", "YOU ARE HARDER THAN YOU LOOK.")],
			},
		]),
		S.say("sbrimbrulon", "WE STAY UNTIL MICHAELMAS. THEY SWORE IT."),
		S.card("THE BISHOPS APPROVE", "THE PRINCE SWEARS ON RELICS.", {"color": C.yellow, "seconds": 2.4}),
		# Filling the ships before Pentecost (an errand, the Green Zone's treats and bully): ADAPTATION. The order is the objective.
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("corfu", {"at": "S", "face": "NE"})
			ctx.add_actor("pierre", "sbrimbrulonKnight", "1", {"kind": "idle", "face": "player"})),
		Errand.errand({
			"objective": "LOAD WATER FROM SPRINGS AND BISCUIT FROM TOWN.",
			"counter": "STORES",
			"seed": 63,
			"kit": "seal",
			"walk": {"treatArcs": Ch6.CORFU_ARCS},
			"things": [
				# Biscuit from the ovens in the town and the camp under it; water at the springs by the hills.
				{"sprite": "biscuit", "label": "A SHIP'S BISCUIT", "count": 12, "area": {"x": 6, "y": 1, "w": 30, "h": 20}},
				{"sprite": "waterskin", "label": "A WATER SKIN", "count": 10, "area": {"x": 26, "y": 12, "w": 17, "h": 26}},
			],
			"need": 20,
			"foes": [
				{"who": "jack", "at": SvProjection.Vec2.new(19.5, 26.5), "cutOff": true},
				# Watson's dirty trick (systems/combat/dirty_trick.gd): ADAPTATION.
				{"who": "watson", "at": SvProjection.Vec2.new(25.5, 12.5), "trick": true},
				{"who": "hound", "at": SvProjection.Vec2.new(40.5, 4.5)},
				{"who": "hound", "at": SvProjection.Vec2.new(39.5, 24.5)},
			],
			"fight": {"hp": 2, "speed": 1.4, "health": 7, "routLines": ["MY DICE! MY BISCUIT!", "TAKE IT TO YOUR SHIPS, THEN!", "YIP! YIP!", "MAD DOG IN A TIN COAT!"]},
		}),
		S.card("EVE OF PENTECOST", "FOR CONSTANTINOPLE", {"color": C.cyan, "seconds": 2.2}),
		S.say("zampano", "THERE WERE LORDS ON THEIR KNEES, AND I WAS TALLER THAN THEM FOR A MINUTE.", {"remembered": true}),
	]
