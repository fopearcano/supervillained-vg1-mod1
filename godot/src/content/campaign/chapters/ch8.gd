## Port of src/content/campaign/chapters/ch8.ts
## Level 8 — Back to the Greenzone: what he can tell. Waking is a small bodily continuation of the
## dream; nothing physical comes back from it. Under the desk he finds the ordinary objects the
## dream borrowed, tells the oath honestly (his own words, or somebody else's), walks the direct
## path to the bowl beside his friends and finally gives Santina her ball back.
##
## Godot (godot/CLAUDE.md, "Walks and level 1", "Fights, the band, levels 2 and 3" and "Level 7 and the city's speed";
## ch4.gd, ch5.gd and ch7.gd are the models): `CH8` is a CampaignTypes.ChapterDef made by `_chapter()`; each sub-level's
## SubLevelDef is made just before its script (`_sub_8_N()`, then `script_8_N()`), so the text stays in the TS's order
## (the literals check reads this file's string literals in order). `RADIATOR_AT` (a SvProjection.Vec2) and
## `STUDY_SPOTS` (an Array of Dictionaries {marvel, at, plain}, the TS literal's key order) are static vars (objects),
## `SHIP_MARVELS` and `CITY_MARVELS` const Arrays, in the TS's order before CH8; the TS's `scrapOf` is `_scrap_of(col,
## row)`, an errand's Rect Dictionary {x, y, w, h}. The `let`s the TS's closures share are a Dictionary per script
## (`sc`, godot/CLAUDE.md, rule 7): 8.1's `smellT`, `jerusalem`, `jT`; 8.2's `radiator`; 8.3's `bowl`, `flinchT`; 8.4's
## `ball` (the TS's names as keys). 8.1's `smell` and 8.3's `beside` are lambdas over the scope. A walk hook takes the
## walk's parameters (`onAction` (ctx, w), `onUpdate` (ctx, w, dt), `pilot` (ctx, w, p)), a band spot's `at`, `thing`
## and `play` (ctx); 8.2's band spot (`knock`) is band_spot's Dictionary, its `onPerform` and `onUpdate` handed to the
## walk as the TS hands them. A chosen drawing the TS leaves unlocked (`locked: undefined`) has "locked" null.
class_name Ch8
extends RefCounted

const C := Config.C

## 8.2: the Professor's radiator against the study's left wall, between two shelves (the One-Dog
## Band's drummer): clear of the Professor, who would stand in front of it on the back wall.
static var RADIATOR_AT: SvProjection.Vec2 = SvProjection.Vec2.new(1.5, 5.5)

const SHIP_MARVELS: Array[String] = ["THE GREAT SHIPS", "THE HORSE TRANSPORTS", "THE GALLEYS", "THE FLEET LEAVING VENICE"]
const CITY_MARVELS: Array[String] = ["THE GREAT WALLS", "THE CITY OF ROOFS", "THE GOLDEN DOMES", "THE PALACE OF THE LION'S MOUTH", "THE CARVED COLUMN", "THE BRONZE HERCULES", "A LAMP IN A COURTYARD", "THE GREAT CHURCH", "THE HIPPODROME"]

## 8.2: the study objects the dream borrowed, by the marvel that borrowed them.
static var STUDY_SPOTS: Array = [
	{"marvel": "THE CARVED COLUMN", "at": SvProjection.Vec2.new(4.5, 3.5), "plain": "THE CHAIR LEG. HE HAS CHEWED IT."},
	{"marvel": "THE GOLDEN DOMES", "at": SvProjection.Vec2.new(10.5, 4.5), "plain": "THE LAMPSHADE. IT IS DUSTY."},
	{"marvel": "THE HIPPODROME", "at": SvProjection.Vec2.new(6.5, 9.5), "plain": "THE RUG. IT HAS A STAIN."},
	{"marvel": "A LAMP IN A COURTYARD", "at": SvProjection.Vec2.new(3.5, 9.5), "plain": "THE DESK LAMP. IT IS OFF."},
]


## 8.1's errand stage (errands/level8.ts, `dreamScraps`): one of its nine floating scraps of place.
static func _scrap_of(col: float, row: float) -> Dictionary:
	return {"x": 2 + 14 * col, "y": 2 + 14 * row, "w": 12.0, "h": 12.0}


## Level 8 — Back to the Greenzone: what he can tell. Waking is a small bodily continuation of the
## dream; nothing physical comes back from it. Under the desk he finds the ordinary objects the
## dream borrowed, tells the oath honestly (his own words, or somebody else's), walks the direct
## path to the bowl beside his friends and finally gives Santina her ball back.
static var CH8: CampaignTypes.ChapterDef = Ch8._chapter()


static func _chapter() -> CampaignTypes.ChapterDef:
	var ch: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	ch.number = 8
	ch.title = Titles.CHAPTER_TITLES[7]
	ch.menu_title = "Back to Greenzone"
	ch.intro = "THE DREAM IS COMING APART, AND NOTHING IN IT CAN BE CARRIED OUT. WHAT IS LEFT UNDER THE DESK IS A DOG BED, A RED BALL AND A STORY TO TELL. AND OUTSIDE, ON THE LAWN, THE BOWL."
	ch.cast = "EVERYONE AS THEMSELVES AGAIN"
	ch.theme = "greenzone"
	ch.music = "level8"
	ch.professor = {
		"text": "CLARI ENDS BY SWEARING THAT HE HAS TOLD THE STRICT TRUTH. HE PROBABLY BELIEVED IT, YOU UNDERSTAND. THAT IS WHAT MAKES HIM WORTH READING.",
	}
	ch.sub_levels = [Ch8._sub_8_1(), Ch8._sub_8_2(), Ch8._sub_8_3(), Ch8._sub_8_4()]
	return ch


static func _sub_8_1() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"8.1",
		"Falling to pieces",
		"THE DREAM IS COMING LOOSE. ITS PLACES FLOAT IN THE DARK IN SCRAPS, JOINED BY WHITE BRIDGES: PICK THEM UP BEFORE THE STRAYS DO (OUTSIDE THE WINDOW, THE DOGS OF THE STREET ARE BARKING). THEN HIS LEGS STOP DOING WHAT HE TELLS THEM. FOLLOW THE KNOCKING, AND THE SMELL OF HIS OWN BED. JERUSALEM IS STILL THERE, ONE STEP AWAY.",
		"DREAM EXIT (ADAPTATION): BOARD, THE FINAL SHATTERING (11:55:10). THE KNOCK IS THE STUDY RADIATOR, THE PURPLE CUSHION IS HIS DOG BED, THE STRAYS ARE THE STREET'S DOGS BARKING OUTSIDE THE WINDOW; WAKING CONTINUES THE DREAM IN THE BODY. THE SCRAPS OF THE DREAM'S PLACES AND THE STRAYS ARE ADAPTATION (AN ERRAND). NOTHING HISTORICAL IS CLAIMED.",
		Ch8.script_8_1)


static func script_8_1() -> Array[Step]:
	var knock: Callable = Helpers.sounder("KNOCK.", C.yellow, 1.3)
	var sc: Dictionary = {"smellT": 0.0, "jerusalem": SvProjection.Vec2.new(7.5, 24.5), "jT": 0.0}
	var smell: Callable = func(ctx: StoryScene, dt: float) -> void:
		sc["smellT"] = float(sc["smellT"]) - dt
		if float(sc["smellT"]) > 0:
			return
		sc["smellT"] = 0.5
		var at: SvProjection.Vec2 = ctx.marker("5")
		var s: SvProjection.Vec2 = SvProjection.grid_to_screen(at.x, at.y)
		ctx.particles.burst(s.x, s.y - 6, {"count": 5, "textures": ["pixel"], "colors": [0xa050e0, 0x7a2ab0], "speed": [8, 20], "life": [0.8, 1.4], "drag": 2})
	return [
		# The last of the dream comes loose (an errand: the scraps of its places, the strays): ADAPTATION.
		S.call_fn(func(ctx: StoryScene) -> void: ctx.set_stage("dreamScraps", {"at": "S", "face": "SE"})),
		S.sound("glitch"),
		S.card("THE LAST OF THE DREAM", "CHAMPAGNE, VENICE, THE SEA, ZARA, THE SNOW AND THE CITY COME LOOSE AND FLOAT IN THE DARK", {"color": "#b070ff", "seconds": 2.6, "flash": true}),
		S.say("zampano", "WAIT. I HAVE NOT FINISHED. I HAVE TO TELL IT, AFTER. ALL OF IT."),
		S.say("voice", "OUTSIDE THE WINDOW THE DOGS OF THE STREET ARE BARKING. IN HERE THEY ARE STRAYS, AND THEY WANT THE SCRAPS TOO."),
		Errand.errand({
			"objective": "PICK UP THE SCRAPS OF THE DREAM BEFORE THE STRAYS DO",
			"counter": "SCRAPS",
			"seed": 81,
			"kit": "horn",
			"things": [
				{"sprite": "shard", "label": "A SCRAP OF THE TOURNEY", "count": 3, "area": Ch8._scrap_of(0, 0)},
				{"sprite": "shard", "label": "A SCRAP OF VENICE", "count": 3, "area": Ch8._scrap_of(1, 0)},
				{"sprite": "shard", "label": "A SCRAP OF SAIL", "count": 3, "area": Ch8._scrap_of(2, 0)},
				{"sprite": "shard", "label": "A SCRAP OF ZARA", "count": 3, "area": Ch8._scrap_of(0, 1)},
				{"sprite": "shard", "label": "A SCRAP OF SNOW", "count": 3, "area": Ch8._scrap_of(2, 1)},
				{"sprite": "shard", "label": "A SCRAP OF THE PLAIN", "count": 3, "area": Ch8._scrap_of(0, 2)},
				{"sprite": "shard", "label": "A SCRAP OF ROOF", "count": 3, "area": Ch8._scrap_of(1, 2)},
				{"sprite": "shard", "label": "A SCRAP OF GOLD", "count": 3, "area": Ch8._scrap_of(2, 2)},
			],
			"need": 16,
			"foes": [
				{"who": "hound", "at": SvProjection.Vec2.new(7.5, 6.5)},
				{"who": "hound", "at": SvProjection.Vec2.new(35.5, 7.5)},
				{"who": "hound", "at": SvProjection.Vec2.new(7.5, 33.5)},
				{"who": "hound", "at": SvProjection.Vec2.new(35.5, 37.5)},
			],
			"fight": {"hp": 1, "speed": 1.2, "routLines": ["YIP! YIP!", "KEEP YOUR SCRAPS!", "IT WAS ONLY A DREAM ANYWAY!"]},
		}),
		S.card("THROUGH HIS PAWS", "THE SCRAPS RUN OUT LIKE WATER. NOTHING CAN BE CARRIED OUT OF A DREAM. ONLY WHAT HE CAN TELL.", {"color": "#b070ff", "seconds": 2.8}),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.set_stage("shattered")),
		S.sound("glitch"),
		S.card("FALLING TO PIECES", "THE HELMET, THE WALLS AND THE PURPLE CUSHION BREAK INTO SCRAPS", {"color": "#b070ff", "seconds": 2.2, "flash": true}),
		S.walk({
			"objective": "FOLLOW THE KNOCKING AND THE SMELL OF YOUR BED",
			"goal": {"reach": "E", "label": "THE CHAIR LEG", "landmark": {"style": "shattered", "orientation": "NE"}},
			"scramble": true,
			"onUpdate": func(ctx: StoryScene, _w: WalkStep.WalkState, dt: float) -> void:
				var p: Zampano = ctx.player
				knock.call(ctx, ctx.marker("2") if p.gy > 18 else ctx.marker("4"), dt)
				smell.call(ctx, dt)
				# Jerusalem: always one step away, never in reach.
				sc["jT"] = float(sc["jT"]) - dt
				if Helpers.dist_to(ctx, sc["jerusalem"]) < 2.2:
					sc["jerusalem"] = SvProjection.Vec2.new(10.5 if p.gx < 8 else 5.5, JsMath.max(4.5, p.gy - 4))
					ctx.notice("JERUSALEM MOVES ONE STEP AWAY", "#f6c0e0")
				if float(sc["jT"]) <= 0:
					sc["jT"] = 1.6
					ctx.say("JERUSALEM", sc["jerusalem"], "#f6c0e0"),
		}),
		S.card("THE STUDY FLOOR", "THE FLOOR HOLDS STILL. HIS CHAIR LEG.", {"color": "#f0d8a0", "seconds": 2}),
		S.say("voice", "THERE WAS A DOG, AND HE WAS WAKING UP.", {"remembered": true}),
	]


static func _sub_8_2() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"8.2",
		"What he can tell",
		"AWAKE. LOOK AROUND THE STUDY: A CHAIR LEG, A LAMPSHADE, A RUG, A DESK LAMP. THEY ARE ONLY THEMSELVES, UNLESS HE SAW WHAT THE DREAM MADE OF THEM. CONFUSIONE WANTS THE WHOLE STORY, AND THE OATH MOST OF ALL: WHO SAID WHAT. TELL IT THE WAY IT HAPPENED. THEN CHOOSE ONE DRAWING TO LEAVE UNDER THE DESK.",
		"ADAPTATION, REPLACING THE OLD RELIC ALTAR AND CHAPEL: ORDINARY OBJECTS, MEMORIES AND A DRAWING; NOTHING MEDIEVAL IS BROUGHT INTO REALITY. THE WONDERS BOOK'S MARVELS MAP TO THE STUDY'S OBJECTS (CAMPAIGN/HOME.TS). CLARI 120: HIS CLAIM TO HAVE TOLD 'THE STRICT TRUTH'. THE PROFESSOR'S RADIATOR KNOCKING BACK (THE ONE-DOG BAND'S DRUMMER) IS ADAPTATION.",
		Ch8.script_8_2)


static func script_8_2() -> Array[Step]:
	var sc: Dictionary = {"radiator": null}
	# The radiator: LOOK (or B) beside it and he knocks on it; it knocks back, a little
	# unevenly. Optional, apart from the four things to look at and the drawing.
	var knock: Dictionary = BandSteps.band_spot({
		"id": "radiator",
		"at": func(_ctx: StoryScene) -> SvProjection.Vec2: return Ch8.RADIATOR_AT,
		"hint": "THE RADIATOR KNOCKS",
		"thing": func(_ctx: StoryScene) -> BandThing: return sc["radiator"],
		"play": func(ctx: StoryScene) -> void:
			ctx.player.start_action("sniff", 0.5)
			BandSteps.knock_radiator(ctx, sc["radiator"])
			ctx.say("TONK-TONK. TONK.", Ch8.RADIATOR_AT, "#e8dcc0"),
	})
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("study", {"skin": "plain", "at": "0", "face": "SE"})
			# He wakes where he fell asleep (1.5): his bed, with Santina's ball in it.
			Helpers.place_object(ctx, "dogBed", "0")
			Helpers.place_object(ctx, "ball", SvProjection.Vec2.new(ctx.marker("0").x + 0.35, ctx.marker("0").y + 0.1), 0xff4040)
			var radiator: BandThing = BandSteps.place_thing(ctx, "radiator", Ch8.RADIATOR_AT)
			sc["radiator"] = radiator
			radiator.cue = not BandSteps.band_played(ctx, "radiator")
			ctx.add_actor("prof", "professor", "2", {"kind": "idle", "face": "player"})
			ctx.add_actor("conf", "confusione", "5", {"kind": "idle", "face": "player"})),
		S.shake(2),
		S.card("UNDER THE DESK", "HIS BED, AND THE RED BALL IN IT. NO ARMOUR. NOTHING CAME BACK WITH HIM, EXCEPT THE STORY.", {"color": "#f0d8a0", "seconds": 2.4}),
		S.call_fn(func(ctx: StoryScene) -> void:
			# The study's own objects: each is a marvel's furniture only if he saw that marvel.
			var book: Dictionary = ctx.state["book"]
			var marvels: Array = book["marvels"]
			var pickups: Array = []
			for s: Dictionary in Ch8.STUDY_SPOTS:
				var seen: bool = marvels.has(s["marvel"])
				pickups.append({"at": s["at"], "kind": "spot", "label": s["marvel"] if seen else str(s["plain"]).split(".")[0], "text": "%s. HE KNOWS EXACTLY WHAT IT WAS." % Home.home_object(s["marvel"]) if seen else s["plain"]})
			ctx.insert([
				S.walk({"objective": "LOOK AROUND THE STUDY", "action": "LOOK", "pickups": pickups, "onAction": func(c: StoryScene, _w: WalkStep.WalkState) -> void: c.say("...", SvProjection.Vec2.new(c.player.gx, c.player.gy)), "onPerform": knock["onPerform"], "onUpdate": knock["onUpdate"]}),
			] as Array[Step])),
		S.call_fn(func(ctx: StoryScene) -> void:
			# Not knocked on yet (in this attempt or a saved one): the radiator knocks by itself,
			# and he can knock back before he sits down on the rug to tell it.
			if BandSteps.band_played(ctx, "radiator"):
				return
			BandSteps.knock_radiator(ctx, sc["radiator"])
			ctx.say("TONK-TONK. TONK.", Ch8.RADIATOR_AT, "#e8dcc0")
			ctx.insert([BandSteps.band_walk(knock, {"objective": "KNOCK ON THE RADIATOR, OR SIT DOWN TO TELL IT", "goal": {"reach": "1", "label": "THE RUG"}})] as Array[Step])),
		S.prof("...AND CLARI WENT HOME TO PICARDY AND WROTE IT ALL DOWN. HIS WAY."),
		S.say("confusione", "SO. TELL IT. FROM THE BEGINNING. AND THE OATH: WHO SAID WHAT?"),
		S.branch(
			func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("oath") == "enforced",
			[S.say("zampano", "\"NO HAND ON A WOMAN! YOU SWORE!\""), S.say("zampano", "I SAID THAT. IN THE LULL. IN MY OWN WORDS."), S.say("confusione", "I HEARD YOU. YOU BARK IN YOUR SLEEP.")],
			[
				S.say("zampano", "\"YOU SWORE AN OATH! LET HER GO!\""),
				S.say("zampano", "...THAT WAS NIKETAS. IT WAS HIS DOORWAY. I SAID NOTHING."),
				S.say("confusione", "THEN THAT IS THE STORY. TELL IT THAT WAY."),
			],
		),
		S.branch(func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("lamp") == "kept", [S.say("zampano", "I KEPT A LAMP UNDER MY CLOAK. IT IS NOT HERE. IT WAS NEVER MINE.")]),
		S.branch(func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("lamp") == "declared", [S.say("zampano", "I CARRIED A LAMP TO A PILE. I DO NOT KNOW WHOSE HOUSE IT IS IN NOW.")]),
		S.call_fn(func(ctx: StoryScene) -> void:
			var b: Dictionary = ctx.state["book"]
			var marvels: Array = b["marvels"]
			var ship: bool = false
			for m: Variant in marvels:
				if m is String and Ch8.SHIP_MARVELS.has(m):
					ship = true
					break
			var city: bool = false
			for m: Variant in marvels:
				if m is String and Ch8.CITY_MARVELS.has(m):
					city = true
					break
			var pedestal: bool = marvels.has("AN EMPTY PEDESTAL")
			ctx.insert([
				S.ask("confusione", "AND WHAT GOES UNDER THE DESK, FOR TOMORROW?", [
					{"label": "A DRAWING OF THE SHIPS.", "locked": null if ship else "HE NEVER LOOKED AT THE SHIPS", "effects": {"item": "A DRAWING OF THE SHIPS", "flags": {"drawing": "ships"}}},
					{"label": "A DRAWING OF THE CITY.", "locked": null if city else "HE NEVER LOOKED AT THE CITY", "effects": {"item": "A DRAWING OF THE CITY", "flags": {"drawing": "city"}}},
					{"label": "A DRAWING OF AN EMPTY PEDESTAL.", "locked": null if pedestal else "HE NEVER SAW IT EMPTY", "effects": {"item": "A DRAWING OF AN EMPTY PEDESTAL", "flags": {"drawing": "pedestal"}}},
					{"label": "A DRAWING OF THE BOWL.", "effects": {"item": "A DRAWING OF THE BOWL", "flags": {"drawing": "bowl"}}},
				]),
			] as Array[Step])),
		S.fx({"sentiment": 10.0, "flags": {"told": true}}),
		# Grace: how faithfully he kept the forms he swore to shows in how he tells it.
		S.call_fn(func(ctx: StoryScene) -> void:
			var tier: String = CampaignRules.grace_tier(ctx.state)
			var big: String
			var small: String
			if tier == "high":
				big = "HE TELLS IT STRAIGHT"
				small = "EVEN THE PARTS WHERE HE IS VERY SMALL"
			elif tier == "mid":
				big = "HE TELLS IT MOSTLY STRAIGHT"
				small = "AND A LITTLE TALLER THAN HE WAS"
			else:
				big = "HE TELLS IT BEAUTIFULLY"
				small = "IT IS NOT QUITE WHAT HAPPENED, AND HE KNOWS IT"
			ctx.apply({"flags": {"tellingTier": tier}})
			if tier == "high":
				var s: SvProjection.Vec2 = SvProjection.grid_to_screen(ctx.marker("4").x, ctx.marker("4").y)
				ctx.particles.burst(s.x, s.y - 14, {"count": 18, "textures": ["sparkle", "pixel"], "colors": [0xffffff, 0xffe23a], "speed": [20, 60], "life": [0.8, 1.6], "drag": 2})
			ctx.insert([S.card(big, small, {"color": C.yellow if tier == "high" else "#f0d8a0" if tier == "mid" else "#c8a070", "seconds": 2.6})] as Array[Step])),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("conf").set_behavior({"kind": "goto", "to": ctx.marker("S"), "speed": 1.6})),
		S.wait(1.2),
		S.card("THE DOOR", "THE CAT HOLDS IT OPEN", {"color": C.green, "seconds": 1.8}),
		S.say("zampano", "THERE WAS A STORY, AND I WAS IN IT, SMALLER THAN I THOUGHT.", {"remembered": true}),
	]


static func _sub_8_3() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"8.3",
		"The vanguard of the lawn",
		"THE LAWN AGAIN. THE THREE OF THEM ARE WHERE THEY WERE THIS MORNING: BAGNASKIZ WITH THE TOLL, JACK WITH THE IMITATION, WATSON WITH THE OOPS. THIS TIME, THE DIRECT PATH TO THE BOWL. NO ARMOUR, NO SWORD: AT A WALK, AND NO TURNING BACK. HE WILL NOT BE WALKING ALONE.",
		"ORIGINAL GREENZONE SCENE: THE TITLE CARD (BOARD, 11:52:06). PIERRE'S WALK OF 7.3 REPLAYED ON THE LAWN, WITH HIS FRIENDS AS THEMSELVES.",
		Ch8.script_8_3)


static func script_8_3() -> Array[Step]:
	var sc: Dictionary = {"bowl": null, "flinchT": 0.0}
	var beside: Callable = func(ctx: StoryScene, wait_up: bool) -> void:
		var p: Zampano = ctx.player
		for pair: Array in [["sbrim", -0.9], ["conf", 0.9]]:
			var n: String = pair[0]
			var side: float = pair[1]
			var a: Actor = ctx.actor(n)
			if wait_up:
				a.set_behavior({"kind": "idle", "face": "player"})
			elif a.behavior["kind"] != "follow":
				a.set_behavior({"kind": "follow", "target": p, "distance": 1.0, "speed": 3.6, "side": side})
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("neighborhood", {"skin": "plain", "at": "S", "face": "E"})
			sc["bowl"] = Helpers.place_object(ctx, "bowl", SvProjection.Vec2.new(14.6, 2.4))
			ctx.add_actor("bag", "bagnaskiz", SvProjection.Vec2.new(13.5, 3.4), {"kind": "idle", "face": "player"})
			ctx.add_actor("jack", "jack", SvProjection.Vec2.new(12.5, 2.4), {"kind": "idle", "face": "player"})
			ctx.add_actor("watson", "watson", SvProjection.Vec2.new(15.3, 2.6), {"kind": "idle", "face": "W"})
			ctx.add_actor("sbrim", "sbrimbrulon", SvProjection.Vec2.new(3.4, 4.4), {"kind": "idle", "face": "E"})
			ctx.add_actor("conf", "confusione", SvProjection.Vec2.new(3.4, 2.4), {"kind": "idle", "face": "E"})),
		S.say("voice", "THROUGH THE OPEN DOOR, THE BOWL. EXACTLY WHERE WATSON LEFT IT."),
		S.say("bagnaskiz", "SIGNOR VILLANO. THE PAW. YOU KNOW THE TOLL."),
		S.say("jack", "(OFFERING A PAW, VERY SLOWLY) PAAARDON..."),
		S.say("watson", "(LEANING IN TO TAKE THE BOWL) OOPS, MAN..."),
		S.call_fn(func(ctx: StoryScene) -> void: beside.call(ctx, false)),
		S.card("THE DIRECT PATH", "NO ARMOUR. AT A WALK.", {"color": C.cyan, "seconds": 1.6}),
		S.walk({
			"objective": "WALK TO THE BOWL BY THE DIRECT PATH. KEEP PACE",
			"goal": {"reach": SvProjection.Vec2.new(12.4, 3.5), "label": "THE BOWL"},
			"noRun": true,
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				var p: Zampano = ctx.player
				# A flinch (stopping, or stepping back) and the friends wait for him.
				var flinch: bool = JsMath.hypot(p.vx, p.vy) < 0.25 or p.vx < -0.3
				sc["flinchT"] = float(sc["flinchT"]) + dt if flinch else 0.0
				if float(sc["flinchT"]) > 0.6 and not w.data.get("waiting", false):
					w.data["waiting"] = true
					beside.call(ctx, true)
					ctx.notice("HE FLINCHES. THEY WAIT FOR HIM", C.orange)
				elif not flinch and w.data.get("waiting", false):
					w.data["waiting"] = false
					beside.call(ctx, false)
				if not w.data.get("said", false) and p.gx > 7.5:
					w.data["said"] = true
					ctx.notice("SBRIMBRULON AND CONFUSIONE FALL IN BESIDE HIM", C.green),
		}),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("bag").set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(14.5, 4.6), "speed": 1.4})),
		S.say("bagnaskiz", "..."),
		S.card("BAGNASKIZ STEPS ASIDE", "NO TOOTH IS DRAWN", {"color": C.cyan, "seconds": 2}),
		S.say("watson", "MAN. HE STEPPED ASIDE."),
		S.walk({
			"objective": "DRINK. THEN LEAVE THE BOWL WHERE THE NEXT DOG CAN REACH IT",
			"action": "DRINK",
			"pilot": func(ctx: StoryScene, _w: WalkStep.WalkState, _p: Autopilot) -> Variant:
				var bowl: PropEntity = sc["bowl"]
				return {"target": SvProjection.Vec2.new(bowl.gx - 0.6, bowl.gy + 0.6), "hold": true, "act": Helpers.dist_to(ctx, SvProjection.Vec2.new(bowl.gx, bowl.gy)) < 1.4} if bowl != null else null,
			"onAction": func(ctx: StoryScene, w: WalkStep.WalkState) -> void:
				var bowl: PropEntity = sc["bowl"]
				if bowl == null or Helpers.dist_to(ctx, SvProjection.Vec2.new(bowl.gx, bowl.gy)) > 1.6:
					return
				ctx.player.start_action("eat", 0.8)
				ctx.game.audio.play("drink")
				bowl.set_grid_position(13.5, 3.5)
				ctx.say("(HE DRINKS, AND PUSHES THE BOWL BACK ONTO THE LANE)", SvProjection.Vec2.new(13.5, 3.5), C.cyan)
				w.complete = true,
		}),
		S.fx({"supervillained": 25.0, "value": "Resistance", "flags": {"lawnHeld": true}}),
		S.say("voice", "THE LANE STAYS OPEN."),
		S.sound("glitch"),
		S.flash(0xff2bd6),
		S.card("SUPER\nVILLAINED", "", {"above": "YOU HAVE BEEN", "color": C.hotPink, "seconds": 3.4, "dim": 0.85, "flash": true}),
		S.say("zampano", "THERE WAS A BOWL, AND ANY DOG COULD REACH IT.", {"remembered": true}),
	]


static func _sub_8_4() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"8.4",
		"At Santina's gate, again",
		"THE LONG WAY ROUND TO SANTINA'S GATE, WITH HER BALL IN HIS MOUTH, THROUGH THE GREEN ZONE AS IT WAS THIS MORNING: EAT THE TREATS IN THE GRASS, BARK OFF THE STRAYS OF THE STREET AND THE CATS OF THE GARDENS. NO SWORD, NO SHIELD, ONLY HIS BARK. AT THE GATE SHE WILL ASK HOW HIS DAY WENT, AND THIS TIME HE STAYS TO TELL HER. THEN THERE IS A RED BALL TO PUSH THROUGH THE BARS, WITH HIS NOSE, AND TO LET GO OF.",
		"ORIGINAL GREENZONE SCENE, ANSWERING 1.4: SHE ONLY EVER WANTED THE BALL, AND THIS TIME HE GIVES IT BACK (THE RETURN OF THE TWO BULLIES: ADAPTATION). THE LONG WAY ROUND, ITS TREATS, STRAYS AND CATS ARE ADAPTATION (AN ERRAND, LIKE THE GREEN ZONE WALK OF 1.0). HIS STORY OF THE WOMEN ON THE WALLS IS HIS VERSION OF CLARI 47; WHAT SHE THINKS STAYS HER OWN.",
		Ch8.script_8_4)


static func script_8_4() -> Array[Step]:
	var sc: Dictionary = {"ball": null}
	return [
		# The long way round to her gate (an errand: the Green Zone's treats, the strays and the cats): ADAPTATION.
		S.call_fn(func(ctx: StoryScene) -> void: ctx.set_stage("longWayRound", {"skin": "plain", "at": "S", "face": "NE"})),
		S.carry("SANTINA'S BALL"),
		S.card("THE LONG WAY ROUND", "HER GATE IS ON THE FAR SIDE OF THE NEIGHBOURHOOD. THE GREEN ZONE IS AS IT WAS THIS MORNING.", {"color": C.green, "seconds": 2.4}),
		S.say("voice", "THE TREATS ARE BACK IN THE GRASS. SO ARE THE STRAYS OF THE STREET, AND THE CATS ON THE GARDEN WALLS."),
		S.say("zampano", "(THROUGH THE BALL) MMF. NO SWORD. NO SHIELD. JUST ME."),
		S.card("BARK!", "THE ROUND BUTTON, A DOUBLE TAP OVER THE BUTTONS, OR B. TWO GOOD BARKS SEND A STRAY RUNNING.", {"color": C.cyan, "seconds": 3}),
		Errand.errand({
			"objective": "EAT THE TREATS ON THE WAY. BARK OFF THE STRAYS AND THE CATS",
			"counter": "TREATS",
			"seed": 84,
			"things": [{"sprite": "treat", "label": "A TREAT", "count": 34}],
			"need": 27,
			# Its treats are the errand's things (eaten all the same: his digestion); none laid besides.
			"walk": {"forage": false},
			"foes": [
				{"who": "cat", "at": SvProjection.Vec2.new(20.5, 46.5)},
				{"who": "hound", "at": SvProjection.Vec2.new(10.5, 36.5)},
				{"who": "hound", "at": SvProjection.Vec2.new(16.5, 14.5)},
				{"who": "hound", "at": SvProjection.Vec2.new(40.5, 40.5)},
				{"who": "cat", "at": SvProjection.Vec2.new(34.5, 9.5)},
				{"who": "hound", "at": SvProjection.Vec2.new(45.5, 14.5)},
				{"who": "hound", "at": SvProjection.Vec2.new(46.5, 21.5)},
			],
			# No armour on the lawn: bark only, so they give way after two good barks, and a long walk
			# with seven of them gets a heart more.
			"fight": {
				"hp": 1,
				"speed": 1.2,
				"health": 6,
				"routLines": ["YIP! YIP!", "KEEP YOUR TREATS!", "ALL RIGHT! ALL RIGHT!", "NOT WORTH IT!"],
				"knockedText": "UP AGAIN. NO SHIELD ON THE LAWN: BARK BEFORE THEY COME TOO CLOSE.",
			},
		}),
		S.drop_carried(),
		S.card("SANTINA'S GATE", "AT LAST. THE BALL IS STILL IN HIS MOUTH.", {"color": C.hotPink, "seconds": 2}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("neighborhood", {"skin": "plain", "at": SvProjection.Vec2.new(19.5, 3.5), "face": "E"})
			ctx.add_actor("santina", "santina", "9", {"kind": "idle", "face": "W"})
			sc["ball"] = Helpers.place_object(ctx, "ball", SvProjection.Vec2.new(21.4, 4.2), 0xff4040)),
		S.move("zampano", SvProjection.Vec2.new(20.6, 3.9), 1.8),
		S.say("voice", "HIS BEST KNIGHTLY POSE. ONE PAW ON THE RED BALL HE RAN OFF WITH."),
		S.say("santina", "(SHE LOOKS UP FROM HER BOOK.) ZAMPANO. AND MY BALL. I HAD ACCEPTED ITS LOSS. LOSS IS THE ONLY THING YOU CAN COUNT ON."),
		S.say("santina", "HOW WAS YOUR DAY?"),
		S.say("zampano", "THERE WAS A CITY, AND IT WAS MADE OF ROOFS."),
		S.branch(func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("vanguard") == true, [S.say("zampano", "THERE WERE A LOT OF THEM, AND THEY WERE SHOUTING. AND WE WENT ON. AT A WALK.")]),
		S.say("zampano", "AND THE LADIES ON THE WALLS... THEY THOUGHT I LOOKED LIKE AN ANGEL."),
		S.say("santina", "WHO HEARD THEM?"),
		S.walk({
			"objective": "PUSH THE BALL THROUGH THE BARS",
			"action": "PUSH",
			"pilot": func(ctx: StoryScene, _w: WalkStep.WalkState, _p: Autopilot) -> Variant:
				var ball: PropEntity = sc["ball"]
				return {"target": SvProjection.Vec2.new(ball.gx - 0.6, ball.gy), "hold": true, "act": Helpers.dist_to(ctx, SvProjection.Vec2.new(ball.gx, ball.gy)) < 1.2} if ball != null else null,
			"onAction": func(ctx: StoryScene, w: WalkStep.WalkState) -> void:
				var ball: PropEntity = sc["ball"]
				if ball == null or Helpers.dist_to(ctx, SvProjection.Vec2.new(ball.gx, ball.gy)) > 1.4:
					ctx.say("(HE STRIKES A POSE INSTEAD.)", SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy), C.hotPink)
					return
				ctx.player.start_action("eat", 0.5)
				ball.set_grid_position(22.4, 3.9)
				ctx.game.audio.play("ball")
				w.complete = true,
		}),
		S.wait(0.3),
		S.call_fn(func(_ctx: StoryScene) -> void:
			if sc["ball"] != null:
				(sc["ball"] as PropEntity).set_grid_position(23.1, 3.7)),
		S.wait(1.2),
		S.card("", "THE BALL ROLLS THROUGH THE BARS TO HER AT LAST. HE PUSHED IT HIMSELF.", {"color": C.hotPink, "seconds": 2.2}),
		S.say("santina", "THANK YOU, ZAMPANO."),
		S.say("zampano", "(HE STRAIGHTENS UP.) IT WAS QUITE A PUSH. AND I DID NOT RUN."),
		S.branch(func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("santinaBall") == "ranOff", [S.say("santina", "YOU DID NOT RUN OFF WITH IT THIS TIME. STATISTICALLY, THAT IS ALMOST A MEANING.")]),
		# Gomona and Menomale come back down the lane, see who is at the gate, and remember the bark (1.4).
		S.branch(func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("bulliesRouted") == true, [
			S.call_fn(func(ctx: StoryScene) -> void:
				ctx.add_actor("gomona", "gomona", SvProjection.Vec2.new(13.5, 3.5), {"kind": "goto", "to": SvProjection.Vec2.new(16.2, 3.5), "speed": Config.STORY.BULLIES.WANDER_SPEED})
				ctx.add_actor("menomale", "menomale", SvProjection.Vec2.new(12.6, 4.2), {"kind": "goto", "to": SvProjection.Vec2.new(15.2, 4.2), "speed": Config.STORY.BULLIES.WANDER_SPEED})),
			S.wait(1.4),
			S.say("gomona", "UGH. THE BARKER."),
			S.say("menomale", "IT'S HIM. IT'S HIM AGAIN. I CAN'T. GOMONA, I CAN'T."),
			S.call_fn(func(ctx: StoryScene) -> void:
				ctx.actor("gomona").set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(1.5, 3.5), "speed": Config.STORY.BULLIES.FLEE_SPEED, "run": true})
				ctx.actor("menomale").set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(1.5, 4.4), "speed": Config.STORY.BULLIES.FLEE_SPEED, "run": true})),
			S.say("santina", "THEY HAVE NOT COME NEAR THE GATE SINCE THIS MORNING. I HAVE BEEN BORED. IT WAS NICE."),
		]),
		S.say("santina", "AND WHO TOLD YOU THEY SAID THAT?"),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.add_actor("dog", "crowdC", SvProjection.Vec2.new(9.5, 3.5), {"kind": "goto", "to": SvProjection.Vec2.new(12.6, 3.5), "speed": 1.6})
			ctx.player.start_action("bark", 0.4)),
		S.say("voice", "ZAMPANO OPENS HIS MOUTH. BEHIND HIM, ANOTHER DOG CROSSES THE LAWN AND TAKES A DRINK. SANTINA RESTS A PAW ON THE BALL AND WAITS."),
		S.fx({"flags": {"ballReturned": true, "courtesy84": "unanswered"}}),
		S.card("CUT.", "", {"color": "#ffffff", "seconds": 1.6, "dim": 1}),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.apply({"remembered": "WHO TOLD YOU THEY SAID THAT?"})),
	]
