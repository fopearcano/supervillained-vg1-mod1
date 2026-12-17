## Port of src/content/campaign/chapters/ch3.ts
## Level 3 — Venice, summer 1202: the price of passage. The fleet is ready and the army is not:
## fewer men came than the ships were built for, and the debt follows them onto the island.
## Villehardouin supplies the contract (he signed it); Clari supplies its lived consequences
## (the collections, the island, "no one knew the plan except the leaders").
##
## Godot (godot/CLAUDE.md, "Walks and level 1"; ch1.gd is the model): `CH3` is a CampaignTypes.ChapterDef made by
## `_chapter()`; each sub-level's SubLevelDef is made just before its script (`_sub_3_N()`, then `script_3_N()`), so
## the text stays in the TS's order (the literals check reads this file's string literals in order). The places of
## content/maps/venicePlan.ts (`LIDO_PLACES as L`, `ST_MARKS_PLACES as M`, `VENICE_PLACES`) are read from the data
## StoryMaps loads (godot/data/plans/venice.json, `StoryMaps.VENICE_PLAN_DATA`; JsData decodes the `d:` bits): each
## point a SvProjection.Vec2, each list an Array of them (`_places`). `FARES_ERRAND` is an ErrandDef Dictionary
## (errand.gd's header), a static var, after THE_MARSHAL as in the TS; `THE_MARSHAL` a static var too (a goal
## Dictionary the walks share, as the TS's one object). The TS's `DONE` is the static function `DONE()`; `tents` a
## static function whose `amount` is a Callable (k: int) -> String. The `let`s the TS's closures share are a Dictionary
## per script (`sc`): 3.1's `PULLEY` and `pulley`, 3.3's `moved` and `spreadT`, 3.4's `listen` (godot/CLAUDE.md, rule
## 7). A walk hook takes the walk's parameters (`onAction` (ctx, w), `onUpdate` (ctx, w, dt), `pilot` (ctx, w, p)), a
## lullWalk's `onGood` (ctx, w, n), a followLeader's `onReach` (ctx, k) and `onUpdate` (ctx, w, dt), a band spot's
## `at` and `thing` (ctx).
class_name Ch3
extends RefCounted

const C := Config.C

## content/maps/venicePlan.ts's LIDO_PLACES (L), ST_MARKS_PLACES (M) and VENICE_PLACES, as points (see the header).
static var L: Dictionary = Ch3._places("LIDO_PLACES")
static var M: Dictionary = Ch3._places("ST_MARKS_PLACES")
static var VENICE_PLACES: Dictionary = Ch3._places("VENICE_PLACES")


## A table of places from the plan's data: every {x, y} a SvProjection.Vec2, every list an Array of them.
static func _places(key: String) -> Dictionary:
	var plan: Dictionary = JsData.load(StoryMaps.VENICE_PLAN_DATA)
	var out: Dictionary = {}
	var src: Dictionary = plan[key]
	for k: String in src:
		out[k] = Ch3._place(src[k])
	return out


static func _place(v: Variant) -> Variant:
	if v is Array:
		var list: Array = []
		for q: Variant in v:
			list.append(Ch3._place(q))
		return list
	var d: Dictionary = v
	return SvProjection.Vec2.new(float(d["x"]), float(d["y"]))


static func tents(spots: Array, who: String, amount: Callable) -> Array:
	var out: Array = []
	for k: int in spots.size():
		out.append({"at": spots[k], "kind": "coin", "label": "%s: %s" % [who, amount.call(k)]})
	return out


## The Venetians in Saint Mark's (stMarks), round the crossing, none standing in front of another
## (tests/venicePlan.test.ts); the first the nearest to THE FRONT ('2'). In 3.3, and in the church
## at the end of 3.4.
static var CROWD: Array = Ch3.M["CROWD"]

## A walk's objective done with: off the HUD while the scene goes on without one.
static func DONE() -> Step:
	return S.objective("")

## The marshal at the landing (lido), L.MARSHAL: he and the Doge wait there. Zampano hands him the
## bowl from in front of him, the landing's start S (30 px below him on screen): reaching the
## marshal's own spot from the camp, up-screen, left him behind the marshal, hidden.
static var THE_MARSHAL: Dictionary = {"reach": "S", "radius": 0.6, "label": "THE MARSHAL"}

## 3.2's errand: the fares over the whole island, the Venetian toughs, the island dogs and
## Bagnaskiz's toll (ADAPTATION). Exported for tests/errand.test.ts.
static var FARES_ERRAND: Dictionary = {
	"objective": "ROUND ONE: EVERY PILGRIM ON THE ISLAND PAYS HIS FARE",
	"counter": "FARES",
	"seed": 32,
	"kit": "surcoat",
	"things": [
		# The camp's two battalions; the second's (Bagnaskiz's beat); anywhere on the island.
		{"sprite": "coin", "kind": "coin", "label": "A PILGRIM: WHAT HE HAS", "count": 14, "area": {"x": 24, "y": 11, "w": 45, "h": 23}},
		{"sprite": "coin", "kind": "coin", "label": "A SQUIRE: HALF HIS WAGES", "count": 8, "area": {"x": 55, "y": 13, "w": 9, "h": 10}},
		{"sprite": "coin", "kind": "coin", "label": "A PILGRIM: HIS LAST DENIER", "count": 8},
	],
	"need": 26,
	"foes": [
		# By the landing; Bagnaskiz in the second battalion; the first lane; the dunes; the empty pitches.
		{"who": "venetian", "at": SvProjection.Vec2.new(38.5, 31.0)},
		{"who": "bagnaskiz", "at": SvProjection.Vec2.new(59.5, 16.5), "toll": true},
		{"who": "venetian", "at": SvProjection.Vec2.new(25.5, 19.5)},
		{"who": "hound", "at": SvProjection.Vec2.new(30.5, 9.0)},
		{"who": "hound", "at": SvProjection.Vec2.new(60.5, 9.0)},
		{"who": "hound", "at": SvProjection.Vec2.new(67.5, 20.5)},
	],
	"fight": {"hp": 1, "speed": 1.3, "health": 6, "routLines": ["MAD DOG OF THE PILGRIMS!", "THE DOGE WILL HEAR OF THIS!", "KEEP YOUR FARES, THEN!", "YIP! YIP!"]},
}


static var CH3: CampaignTypes.ChapterDef = Ch3._chapter()


static func _chapter() -> CampaignTypes.ChapterDef:
	var ch: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	ch.number = 3
	ch.title = Titles.CHAPTER_TITLES[2]
	ch.intro = "VENICE, SUMMER 1202. THE VENETIANS HAVE KEPT THEIR WORD: THE FLEET IS BUILT, EVERY PLANK OF IT. NOW THE PILGRIMS HAVE TO KEEP THEIRS."
	ch.cast = "SBRIMBRULON AS PIERRE D'AMIENS; BAGNASKIZ AS THE MARSHAL, VILLEHARDOUIN; AN OLD, BLIND, VERY SHREWD DOG AS THE DOGE, ENRICO DANDOLO"
	ch.theme = "venice"
	ch.music = "level3"
	# The bullies in costume at the treats, in turn (story/walk/forage.gd).
	ch.raiders = [Raiders.JACK_AT_THE_TREATS, Raiders.WATSON_AT_THE_TREATS] as Array[CampaignTypes.RaiderDef]
	ch.professor = {
		"text": "THIRTY-FOUR THOUSAND STILL OWED, SAYS THE MARSHAL. THIRTY-SIX, SAYS CLARI. TWO THOUSAND MARKS APART, AND BOTH OF THEM WERE COUNTING. ON THE ISLAND THE NUMBER THAT MATTERED WAS HOW MUCH BREAD CAME OVER.",
	}
	ch.sub_levels = [Ch3._sub_3_1(), Ch3._sub_3_2(), Ch3._sub_3_3(), Ch3._sub_3_4()]
	return ch


static func _sub_3_1() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"3.1",
		"Look at those ships",
		"THROUGH VENICE TO THE QUAY, BEHIND PIERRE. A BELL IS CLANGING SOMEWHERE, AND ZAMPANO KNOWS THAT SOUND. LOOK AT THE SHIPS: THE GREAT SHIPS, THE GALLEYS, THE TRANSPORTS WITH A DOOR IN THE SIDE FOR THE HORSES. WHAT HE LOOKS AT WITH WONDER GOES INTO A BOOK. THEN PIERRE WILL ASK HIM TO TURN AROUND.",
		"CLARI XI (MUNRO): FAR FEWER CAME THAN THE FLEET WAS BUILT FOR (HIS FIGURE, ABOUT 1,000 KNIGHTS, IS A CLAIM; THE TREATY WAS FOR 4,500, VILLEHARDOUIN PP. 6-7). CLARI 13: EACH HIGH MAN HAS 'HIS OWN TRANSPORT TO CARRY HIS HORSES'. VILLEHARDOUIN PP. 13-16: MANY SAILED FROM OTHER PORTS. THE DOOR IN THE TRANSPORT'S SIDE AND THE BELL THAT CLANGS LIKE THE BOWL ARE ADAPTATION, AND SO IS THE WAY THROUGH THE CAMPI TO THE QUAY. THE SQUEAKING PULLEY ON THE PIER (THE ONE-DOG BAND) IS ADAPTATION.",
		Ch3.script_3_1)


static func script_3_1() -> Array[Step]:
	# The One-Dog Band: a squeaking pulley on the tip of the last pier of the Molo ('8'), beside
	# the great ships, off Pierre's way (ADAPTATION). Played with LOOK or BARK beside it, in the
	# walk after his; never needed.
	var sc: Dictionary = {"PULLEY": SvProjection.Vec2.new(0, 0), "pulley": null}
	var squeak: Dictionary = BandSteps.band_spot({
		"id": "squeak-pulley",
		"at": func(_ctx: StoryScene) -> SvProjection.Vec2: return sc["PULLEY"],
		"hint": "SOMETHING ON THE PIER SQUEAKS",
		"thing": func(_ctx: StoryScene) -> BandThing: return sc["pulley"],
		"play": func(ctx: StoryScene) -> void:
			ctx.player.start_action("sniff", 0.7)
			if sc["pulley"] != null:
				(sc["pulley"] as BandThing).strike()
			BandSteps.play_instrument(ctx, "squeak-pulley")
			ctx.say("EE-YIK!", sc["PULLEY"], "#e0c890"),
	})
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("venice", {"at": "S"})
			ctx.add_actor("sbrim", "sbrimbrulonKnight", SvProjection.Vec2.new(ctx.marker("S").x - 0.8, ctx.marker("S").y - 0.6), {"kind": "idle", "face": "player"})
			sc["PULLEY"] = ctx.marker("8")
			sc["pulley"] = BandSteps.place_thing(ctx, "pulley", sc["PULLEY"])),
		S.say("sbrimbrulon", "STAY BEHIND ME, LITTLE ONE. AND LOOK AT THOSE SHIPS: THE RICH SHIPS, THE GREAT DROMONS, THE UISSIERS THAT CARRY THE HORSES, AND THE GALLEYS."),
		Helpers.follow_leader({
			"objective": "WALK THROUGH VENICE BEHIND PIERRE",
			"leader": "sbrim",
			# Inland from the squero: Campo Bragora, the calle to San Zaccaria, the canons' yard behind
			# the church, the Piazza, the Piazzetta, then the Molo ('7'), where the fleet is moored.
			"path": Ch3.VENICE_PLACES["LEAD"] + ["7"],
			"onReach": func(ctx: StoryScene, k: int) -> void:
				var lines: Dictionary = {1: "HALF A LOAF TODAY. THE COOK SAYS TOMORROW TOO.", 10: "THEY BUILT IT ALL FOR US. EVERY PLANK.", 11: "WE WAIT HERE UNTIL WE ARE TOLD."}
				var s: Actor = ctx.actor("sbrim")
				if WalkStep._truthy(lines.get(k)):
					ctx.say(lines[k], SvProjection.Vec2.new(s.gx, s.gy), C.cyan),
			# A bell somewhere, heard rather than seen until the campanile comes into view (ADAPTATION).
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				w.data["t"] = float(w.data.get("t", 0.0)) + dt
				if float(w.data["t"]) > Config.STORY.BELL_EVERY:
					w.data["t"] = 0.0
					ctx.game.audio.play("clang")
					ctx.say("CLONG.", SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy), "#c8d0ff"),
		}),
		# From here on Pierre keeps beside him, so what he says next is said at his side.
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("sbrim").set_behavior({"kind": "follow", "target": ctx.player, "distance": 1.6, "speed": 2.4, "trail": true})),
		S.walk({
			"objective": "LOOK AT THE SHIPS",
			"action": "LOOK",
			"pickups": [
				{"at": "1", "kind": "marvel", "label": "THE HORSE TRANSPORTS", "text": "THE UISSIERS. A DOOR IN THE SIDE. THE HORSES WALK IN; ONE DAY THE KNIGHTS WILL RIDE OUT OF IT", "effects": {"marvel": "THE HORSE TRANSPORTS", "sentiment": 3.0}},
				{"at": "2", "kind": "marvel", "label": "THE GALLEYS", "text": "LONG, LOW AND ALL OARS", "effects": {"marvel": "THE GALLEYS", "sentiment": 3.0}},
				{"at": "3", "kind": "marvel", "label": "THE GREAT SHIPS", "text": "TALLER THAN THE CHURCH AT HOME", "effects": {"marvel": "THE GREAT SHIPS", "sentiment": 3.0}},
			],
			"onAction": func(ctx: StoryScene, _w: WalkStep.WalkState) -> void: ctx.say("OOOH.", SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy), C.yellow),
		}.merged(squeak, true)),
		Ch3.DONE(),
		S.fx({"item": "THE WONDERS BOOK"}),
		S.card("WONDERS BOOK", "HIS BOOK OF MARVELS IS OPEN. EVERYTHING HE LOOKS AT GOES IN.", {"color": C.yellow, "seconds": 2.2}),
		S.say("sbrimbrulon", "NOW TURN AROUND. COUNT THE EMPTY BERTHS."),
		S.walk({
			"objective": "COUNT THE EMPTY BERTHS",
			# Back east along the riva, over the bridges, to the berths of the Castello shore.
			"pickups": [
				{"at": "4", "kind": "spot", "label": "AN EMPTY BERTH"},
				{"at": "5", "kind": "spot", "label": "ANOTHER EMPTY BERTH"},
				{"at": "6", "kind": "spot", "label": "EMPTY, EMPTY, EMPTY"},
			],
		}),
		Ch3.DONE(),
		S.card("EVERY SHIP", "AND ALMOST NONE OF THE MEN WHO WERE SUPPOSED TO PAY FOR THEM", {"color": C.orange, "seconds": 2.6}),
		S.say("zampano", "THERE WERE SHIPS, AND THEY WERE TALLER THAN THE CHURCH.", {"remembered": true}),
	]


static func _sub_3_2() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"3.2",
		"The price of passage",
		"THE MARSHAL EXPLAINS THE CONTRACT HE SIGNED: SO MUCH A HORSE, SO MUCH A MAN, 85,000 MARKS. NOT ENOUGH MEN CAME TO PAY IT. TAKE THE COLLECTING BOWL ROUND TWICE. FIRST THE PILGRIMS, TENT BY TENT ACROSS THE WHOLE ISLAND, PAST VENETIAN TOUGHS WHO SAY THE MONEY IS VENICE'S ALREADY, ISLAND DOGS WHO WANT ANYTHING THAT SHINES, AND BAGNASKIZ, WHO WANTS HIS TOLL. THEN THE GREAT LORDS AND THEIR PLATE. KEEP COUNT. THE MARSHAL IS KEEPING HIS OWN.",
		"VILLEHARDOUIN PP. 6-7 (THE TREATY: 4 MARKS A HORSE, 2 A MAN, 85,000 MARKS) AND PP. 15-16 (MORE THAN HALF MISSING; THE RICH GIVE THEIR PLATE; 34,000 STILL OWED). CLARI XI-XII (MUNRO): 50,000 STILL DUE AFTER THE FIRST COLLECTION, 36,000 AFTER THE SECOND. THE SCENE KEEPS BOTH COUNTS. THE CAMP ON THE ISLE OF SAINT NICHOLAS: CLARI 10-13 (SEE 3.4); VILLEHARDOUIN PP. 13-14: THE PILGRIMS ARE LODGED ON THE ISLAND OF SAINT NICHOLAS. THE MARKET ON THE ISLAND IS ADAPTATION. THE FARES GATHERED OVER THE WHOLE ISLAND, THE EMPTY PITCHES, THE VENETIAN TOUGHS AND THE ISLAND DOGS ARE ADAPTATION. BAGNASKIZ AND HIS TOLL IN THE ERRAND ARE ADAPTATION.",
		Ch3.script_3_2)


static func script_3_2() -> Array[Step]:
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("lido")
			ctx.add_actor("marshal", "bagnaskizMarshal", Ch3.L["MARSHAL"], {"kind": "idle", "face": "player"})),
		S.say("marshal", "I SIGNED IT MYSELF. FOUR MARKS A HORSE, TWO A MAN, FOOD FOR NINE MONTHS. EIGHTY-FIVE THOUSAND MARKS. WE PROMISED THE WHOLE ARMY WOULD COME."),
		S.say("marshal", "A MARK IS NOT A COIN, LITTLE KNIGHT. IT IS A WEIGHT OF SILVER. AND WHATEVER WE WIN, WE SHARE HALF AND HALF WITH VENICE, AS LONG AS OUR COMPANY LASTS."),
		S.say("marshal", "THE WHOLE ARMY DID NOT COME. TAKE THE BOWL AROUND."),
		S.carry("COLLECTING BOWL"),
		S.walk({"objective": "ROUND ONE: THE PILGRIMS PAY THEIR FARES", "pickups": Ch3.tents(["1", "2", "3", "4", "5", "6"], "A PILGRIM", func(_k: int) -> String: return "WHAT HE HAS")}),
		S.walk({"objective": "SHOW THE MARSHAL THE BOWL", "goal": Ch3.THE_MARSHAL}),
		Ch3.DONE(),
		S.say("marshal", "SIX TENTS. THE WHOLE ISLAND IS CAMP, FROM THE LAGOON TO THE SEA, AND EVERY PILGRIM ON IT OWES HIS FARE. GO ROUND ALL OF IT."),
		# The fares of the whole camp (an errand, the Green Zone's treats and bully): ADAPTATION.
		S.card("THE ISLAND OF SAINT NICHOLAS", "WHAT CAME OF THE ARMY IS CAMPED ON IT, TENT BY TENT. SOME PITCHES STAND EMPTY.", {"color": C.yellow, "seconds": 2.6}),
		# The same island from San Nicolo's precinct: the marshal stays at the landing.
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("lido", {"at": Ch3.L["NICOLO"], "face": "SE"})
			ctx.add_actor("pierre", "sbrimbrulonKnight", Ch3.L["PIERRE_NICOLO"], {"kind": "idle", "face": "player"})),
		S.carry("COLLECTING BOWL"),
		S.say("sbrimbrulon", "THE DOGE HAS MEN ON THE ISLAND, LITTLE ONE. THEY SAY THE FARES ARE VENICE'S ALREADY, AND THEY DO NOT WAIT FOR THE COUNT. AND THE ISLAND DOGS CARRY OFF ANYTHING THAT SHINES."),
		S.say("voice", "AMONG THE ISLAND DOGS, THE PUG AGAIN. THIS BOWL IS FOR COINS. HE DOES NOT MIND WHAT IS IN A BOWL."),
		Errand.errand(Ch3.FARES_ERRAND),
		Ch3.DONE(),
		S.card("50,000 STILL OWED", "BY CLARI'S COUNT", {"color": C.red, "seconds": 2.2}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("lido")
			ctx.add_actor("marshal", "bagnaskizMarshal", Ch3.L["MARSHAL"], {"kind": "idle", "face": "player"})
			ctx.add_actor("pierre", "sbrimbrulonKnight", "0", {"kind": "idle", "face": "player"})),
		S.say("sbrimbrulon", "A FULL BOWL, AND NOT HALF OF WHAT WE OWE. THE MEN WHO DID NOT COME DO NOT PAY."),
		S.carry("COLLECTING BOWL"),
		S.say("marshal", "AGAIN. THIS TIME THE GREAT LORDS. THEIR PLATE, THEIR CUPS, WHATEVER SHINES."),
		S.walk({"objective": "ROUND TWO: THE GREAT LORDS GIVE UP THEIR PLATE", "pickups": Ch3.tents(Ch3.L["LORD"], "A LORD", func(k: int) -> String: return "%s" % ["HIS CUPS", "HIS PLATE", "HIS SPURS", "HIS BELT", "HIS RINGS"][k])}),
		S.card("36,000 STILL OWED", "BY CLARI'S COUNT", {"color": C.red, "seconds": 2.2}),
		S.walk({"objective": "HAND THE BOWL TO THE MARSHAL", "goal": Ch3.THE_MARSHAL}),
		Ch3.DONE(),
		S.drop_carried(),
		S.say("marshal", "THIRTY-FOUR THOUSAND STILL OWED."),
		S.say("zampano", "I COUNTED THIRTY-SIX."),
		S.say("marshal", "THEN ONE OF US IS WRONG, AND IT IS NOT THE ONE WHO SIGNED. THIS IS THE FAULT OF THE MEN WHO SAILED FROM OTHER PORTS."),
		S.fx({"flags": {"shortfall": 36000.0}}),
		S.say("zampano", "THERE WAS A BOWL, AND IT WAS ALWAYS EMPTY.", {"remembered": true}),
	]


static func _sub_3_3() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"3.3",
		"The art of weeping",
		"HOW DID SIX ENVOYS WITH NO MONEY GET A FLEET? THE MARSHAL TELLS IT: SAINT MARK'S, 1201. ZAMPANO WAS NOT THERE, SO HE PLAYS IT AS HE IS TOLD IT. TAKE THE MARSHAL'S PLACE AT THE FRONT, KNEEL, WAIT UNTIL THE CHURCH FALLS QUIET, THEN WEEP. WEEPING IS AN ART, AND IT IS CATCHING.",
		"VILLEHARDOUIN PP. 7-8: THE ENVOYS ASK THE COUNCIL, THEN THE PEOPLE AT SAINT MARK'S, 1201; 'THE SIX ENVOYS KNELT AT THE FEET OF THE PEOPLE, WEEPING MANY TEARS' (P. 8). PLAYED AS THE MARSHAL'S RECOLLECTION, NOT AS SOMETHING ZAMPANO SAW; THE CHANT, THE CROWD'S NOISE AND THE SPREADING TEARS ARE ADAPTATION.",
		Ch3.script_3_3)


static func script_3_3() -> Array[Step]:
	var sc: Dictionary = {"moved": 0.0, "spreadT": 0.0}
	return [
		S.card("SAINT MARK'S, 1201", "THE MARSHAL REMEMBERS. ZAMPANO WAS NOT THERE.", {"color": "#f0d8a0", "seconds": 2.4}),
		S.call_fn(func(ctx: StoryScene) -> void:
			# Inside Saint Mark's, among the envoys at the crossing, the altar up-right (NE).
			ctx.set_stage("stMarks", {"at": "S"})
			ctx.add_actor("marshal", "bagnaskizMarshal", "7", {"kind": "idle", "face": "NE"})
			ctx.add_actor("e1", "knight", Ch3.M["ENVOY1"], {"kind": "idle", "face": "NE"})
			ctx.add_actor("e2", "knight", Ch3.M["ENVOY2"], {"kind": "idle", "face": "NE"})
			for k: int in Ch3.CROWD.size():
				ctx.add_actor("v%d" % k, "venetian", Ch3.CROWD[k], {"kind": "idle", "face": "player"})
			ctx.add_actor("cantor", "venetian", "4", {"kind": "idle", "face": "S"})),
		S.say("marshal", "I WAS AT THE FRONT. WE HAD NO MONEY, ONLY OUR CASE: OUTREMER, AND JERUSALEM IN THRALL TO THE TURKS. YOU TELL IT. TAKE MY PLACE."),
		S.walk({"objective": "TAKE HIS PLACE AT THE FRONT OF THE ENVOYS", "goal": {"reach": "2", "label": "THE FRONT"}, "forage": false}),
		Helpers.lull_walk({
			"objective": "KNEEL. WAIT UNTIL THE CHURCH FALLS QUIET, THEN WEEP",
			"action": "WEEP",
			"source": "cantor",
			"stand": "2",
			"range": 2.5,
			"noise": ["KYRIE ELEISON!", "THE DOGE! THE DOGE!", "MAKE WAY!", "MURMUR, MURMUR..."],
			"noiseLabel": "THE CROWD",
			"drowned": "A SOB UNDER A CHANT GETS LOST. WAIT",
			"actText": "(HE KNEELS AND WEEPS) PITY FOR JERUSALEM, IN THRALL TO THE TURKS!",
			"need": 2,
			"onGood": func(ctx: StoryScene, _w: WalkStep.WalkState, n: float) -> void:
				ctx.apply({"sentiment": 5.0})
				if n == 1:
					sc["moved"] = 1.0
					var v: Actor = ctx.actor("v0")
					v.emote("hurt", 1)
					ctx.say("SOB...", SvProjection.Vec2.new(v.gx, v.gy), C.cyan)
					ctx.notice("THE FIRST VENETIAN IS MOVED. HIS NEIGHBOUR LOOKS AT HIM", C.cyan)
				else:
					sc["moved"] = float(Ch3.CROWD.size()),
			"onUpdate": func(ctx: StoryScene, _w: WalkStep.WalkState, dt: float) -> void:
				sc["spreadT"] -= dt
				if sc["spreadT"] > 0 or sc["moved"] < 1:
					return
				sc["spreadT"] = 0.5
				var k: int = 0
				while k < minf(sc["moved"], Ch3.CROWD.size()):
					var v: Actor = ctx.actors.get("v%d" % k)
					if v != null and SvRandom.random() < 0.5:
						ctx.say("SOB!" if k % 2 != 0 else "YES!", SvProjection.Vec2.new(v.gx, v.gy), C.cyan)
					k += 1,
			"forage": false,
		}),
		Ch3.DONE(),
		S.card("YES! YES!", "THE WHOLE CHURCH ANSWERS", {"color": C.cyan, "seconds": 2.2}),
		S.fx({"flags": {"weptWell": true}}),
		S.say("marshal", "THAT IS HOW IT WAS. THE SHIPS WERE PROMISED THAT DAY. SO WAS THE MONEY."),
		S.card("THE ISLAND, 1202", "THE MEMORY ENDS. THE BILL DOES NOT.", {"color": "#9aa4c0", "seconds": 2}),
		S.say("zampano", "I WAS WEEPING VERY WELL, IN SOMEBODY ELSE'S STORY.", {"remembered": true}),
	]


static func _sub_3_4() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"3.4",
		"Nobody leaves the Lido",
		"THE DOGE WANTS HIS MONEY, AND UNTIL HE HAS IT THE ARMY STAYS ON THE ISLAND. HE THREATENS THE BREAD; HIS BOATMEN UNLOAD IT ALL THE SAME. AT THE LANDING, BRING BISCUIT, BREAD AND WATER FOR PIERRE'S MEN, PAST BOATMEN WHO WANT IT BACK AND THE HUNGRY DOGS OF THE ISLAND. THEN FOLLOW A BREAD SELLER, UNSEEN, TO THE COUNCIL AWNING, AND LISTEN. THE LEADERS ARE DECIDING SOMETHING, AND THEY ARE DECIDING IT QUIETLY.",
		"CLARI 10-13 (DEREMILITARI; XI-XIII IN MUNRO): THE ISLE OF SAINT NICHOLAS; THE DOGE DEMANDS THE SUM PROMISED AND THREATENS THE FOOD, WHICH STILL ARRIVES; THE DEBT TO BE PAID FROM CONQUESTS; WINTER; ZARA; 'NO ONE IN THE ARMY KNEW THIS PLAN, EXCEPT THE LEADERS'. VILLEHARDOUIN PP. 16-17: ZARA, HELD BY THE KING OF HUNGARY; THE DOGE TAKES THE CROSS AT SAINT MARK'S, SEWN ON 'A GREAT COTTON HAT' (P. 17): ON A SUNDAY HE SPEAKS TO THE PEOPLE FROM THE READING-DESK, THEN TAKES THE CROSS IN THE CHURCH (PP. 16-17). WHERE THE AMBO STANDS IN THE CHURCH IS CONJECTURE. THE MARKET ON THE ISLAND IS ADAPTATION. THE LANDING, THE SHIP'S BISCUIT, BREAD AND WATER CARRIED FROM THE BOATS, THE BOATMEN AND THE DOGS ARE ADAPTATION. SO IS THE BREAD SELLER FOLLOWED UNSEEN TO THE COUNCIL, WHO WAITS FOR THE GUARD TO TURN HIS BACK.",
		Ch3.script_3_4)


static func script_3_4() -> Array[Step]:
	var sc: Dictionary = {"listen": 0.0}
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("lido")
			ctx.add_actor("doge", "doge", Ch3.L["MARSHAL"], {"kind": "idle", "face": "player"})),
		S.say("doge", "YOU ORDERED SHIPS FOR AN ARMY. I BUILT THEM. FOR A YEAR AND A HALF NO MERCHANT OF MINE HAS TRADED. NOW PAY WHAT YOU PROMISED."),
		S.say("doge", "AND UNTIL YOU PAY, NOT A LOAF CROSSES THE LAGOON."),
		S.say("voice", "NOBODY LEAVES THE ISLAND. THE CAMP COUNTS ITS BREAD."),
		# The food the Doge threatens, which still arrives (an errand, the Green Zone's treats and bully): ADAPTATION.
		S.card("THE LANDING", "THE BOATS COME ALL THE SAME. ON THE LAGOON SIDE THEY UNLOAD BISCUIT, BREAD AND WATER, AND THE WHOLE ISLAND IS HUNGRY.", {"color": C.yellow, "seconds": 2.6}),
		# The Venetians' market by the boats' jetty, at the island's south end.
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("lido", {"at": Ch3.L["MARKET"], "face": "E"})
			ctx.add_actor("pierre", "sbrimbrulonKnight", Ch3.L["PIERRE_MARKET"], {"kind": "idle", "face": "player"})),
		S.say("sbrimbrulon", "THE DOGE SAYS NO BREAD, AND HIS BOATMEN UNLOAD IT ANYWAY. UNPAID, THEY WILL TAKE IT BACK IF THEY CAN. THE DOGS OF THE ISLAND ARE HUNGRY TOO. BRING WHAT YOU CAN TO OUR TENTS, LITTLE ONE."),
		Errand.errand({
			"objective": "BRING THE BOATS' FOOD FOR PIERRE'S MEN",
			"counter": "FOOD",
			"seed": 34,
			"kit": "lance",
			"things": [
				# Ship's biscuit along the shore and its jetties; bread at the market and the boats'
				# jetty; water from the monks' well in San Nicolo's precinct.
				{"sprite": "biscuit", "label": "SHIP'S BISCUIT", "count": 8, "area": {"x": 28, "y": 30, "w": 22, "h": 10}},
				{"sprite": "loaf", "label": "A LOAF", "count": 6, "area": {"x": 51, "y": 28, "w": 14, "h": 11}},
				{"sprite": "waterskin", "label": "A WATER SKIN", "count": 4, "area": {"x": 9, "y": 13, "w": 14, "h": 18}},
			],
			"need": 16,
			"foes": [
				# On the boats' jetty, on the lords' jetty, in the precinct, in the first battalion.
				{"who": "venetian", "at": SvProjection.Vec2.new(58.5, 36.5)},
				{"who": "venetian", "at": SvProjection.Vec2.new(31.5, 32.5)},
				{"who": "hound", "at": SvProjection.Vec2.new(20.5, 25.5)},
				{"who": "hound", "at": SvProjection.Vec2.new(47.5, 24.5)},
			],
			"fight": {"hp": 1, "speed": 1.3, "health": 6, "routLines": ["NO MONEY, NO BREAD!", "TAKE IT, THEN, AND PAY!", "MAD DOG OF THE PILGRIMS!", "YIP! YIP!"]},
		}),
		Ch3.DONE(),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("lido", {"at": Ch3.L["MARKET"]})
			ctx.add_actor("seller", "venetian", "9", {"kind": "idle", "face": "player"})
			var g: Actor = ctx.add_actor("g1", "knight", Ch3.L["GUARD_A"], Helpers.patrol(ctx, [Ch3.L["GUARD_A"], Ch3.L["GUARD_B"]], 1, 1.2))
			g.sight = Actor.Sight.new(3, 0.5)
			ctx.add_actor("pierre", "sbrimbrulonKnight", Ch3.L["PIERRE_MARKET"], {"kind": "idle", "face": "player"})),
		S.say("sbrimbrulon", "HALF A LOAF TODAY. TOMORROW TOO. AND STILL NOBODY LEAVES THE ISLAND."),
		S.say("voice", "A BREAD SELLER SLIPS PAST THE TENTS. HE KNOWS WHERE THE LEADERS SIT."),
		Helpers.follow_leader({
			"objective": "FOLLOW THE BREAD SELLER TO THE COUNCIL AWNING",
			"leader": "seller",
			# From the market up the camp's road, across the guard's beat, to the council awning. He
			# knows the guard's beat: he waits on the road for him to turn his back, then crosses
			# (`waitForGuards`). Seen, Zampano goes back to the last checkpoint the seller passed,
			# the seller waiting there for him (`checkpoints`). ADAPTATION.
			"path": ["9"] + Ch3.L["SEL"] + ["8"],
			"speed": 1.8,
			"caught": "restart",
			"caughtText": "A GUARD SAW YOU",
			"checkpoints": true,
			"waitForGuards": true,
		}),
		Ch3.DONE(),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.actor("seller").set_behavior({"kind": "goto", "to": Ch3.L["SELLER_AWAY"], "speed": 2})
			ctx.add_actor("council1", "doge", Ch3.L["COUNCIL_DOGE"], {"kind": "idle", "face": "SW"})
			ctx.add_actor("council2", "bagnaskizMarshal", Ch3.L["COUNCIL_MARSHAL"], {"kind": "idle", "face": "W"})),
		S.walk({
			"objective": "OVERHEAR THE COUNCIL (STAY CLOSE)",
			"pilot": func(ctx: StoryScene, _w: WalkStep.WalkState, _p: Autopilot) -> Variant: return {"target": ctx.marker("8"), "hold": true},
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				var close: bool = Helpers.dist_to(ctx, ctx.marker("8")) < 1.8
				if close:
					sc["listen"] += dt
				ctx.hud.set_mode(StoryHud.Mode.new("LISTENING..." if close else "GET CLOSE TO THE AWNING", sc["listen"] / 5, 0xffe23a))
				if close and SvRandom.random() < dt * 0.8:
					ctx.say(["...THE DEBT...", "...WINTER...", "...THE KING OF HUNGARY...", "...ZARA..."][floori(sc["listen"]) % 4], ctx.marker("8"), "#f0d8a0")
				if sc["listen"] >= 5:
					w.complete = true,
		}),
		Ch3.DONE(),
		S.card("ZARA", "\"WINTER IS COMING. HELP US TAKE BACK ZARA, AND THE DEBT CAN WAIT.\"", {"color": C.orange}),
		S.fx({"flags": {"zaraDeal": true}}),
		S.card("", "NOBODY IN THE ARMY KNOWS THE PLAN, EXCEPT THE LEADERS", {"color": "#9aa4c0", "seconds": 2.4}),
		# The plank runs from the jetty over its stub ('7') to the Doge's galley, up-left on screen.
		S.walk({"objective": "BACK TO THE GANGPLANK", "goal": {"reach": "7", "label": "GANGPLANK", "landmark": {"style": "gangplank", "orientation": "NW"}}}),
		Ch3.DONE(),
		S.card("SAINT MARK'S", "ON A SUNDAY THE OLD, BLIND DOGE TAKES THE CROSS, SEWN ON HIS GREAT COTTON HAT", {"color": "#f0d8a0", "seconds": 2.4}),
		# In the church, before the ambo the Doge speaks from (stMarks '0'), the people round the
		# crossing as in 3.3 (none in front of the Doge: tests/venicePlan.test.ts).
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("stMarks", {"at": "2", "face": "SE"})
			ctx.add_actor("doge2", "doge", "0", {"kind": "idle", "face": "player"})
			for k: int in Ch3.CROWD.size():
				ctx.add_actor("v%d" % k, "venetian", Ch3.CROWD[k], {"kind": "idle", "face": "player"})),
		S.say("doge", "I AM OLD AND I CANNOT SEE. I WILL COME WITH YOU. SOMEBODY HAS TO STEER."),
		S.say("zampano", "WHERE ARE THE TURKS?"),
		S.say("voice", "FIRST ZARA.", {"remembered": true}),
	]
