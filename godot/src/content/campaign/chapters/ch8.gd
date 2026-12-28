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
const CITY_MARVELS: Array[String] = ["THE GREAT WALLS", "THE CITY OF ROOFS", "THE GOLDEN DOMES", "THE PALACE OF THE LION'S MOUTH", "THE CARVED COLUMN", "THE BRONZE HERCULES", "A LAMP IN A COURTYARD", "BREAD NOBODY PAID FOR", "THE GREAT CHURCH", "THE HIPPODROME"]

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
	ch.intro = "THE DREAM IS COMING APART."
	ch.cast = "EVERYONE AS THEMSELVES AGAIN"
	ch.theme = "greenzone"
	ch.music = "level8"
	ch.professor = {
		"text": "CLARI SWORE HE TOLD THE TRUTH. I THINK HE BELIEVED IT.",
	}
	ch.sub_levels = [Ch8._sub_8_1(), Ch8._sub_8_2(), Ch8._sub_8_3(), Ch8._sub_8_4()]
	return ch


static func _sub_8_1() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"8.1",
		"Falling to pieces",
		"COLLECT 16 DREAM SCRAPS. WATCH THE STRAYS.",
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
		# SV-Bowl 12: the roll call of places and the strays' explanation are cut (the stage and the hounds show them); the
		# card's flash stays with the glitch.
		S.sound("glitch"),
		S.flash(),
		S.say("zampano", "WAIT. I HAVE NOT FINISHED. I HAVE TO TELL IT, AFTER. ALL OF IT."),
		Errand.errand({
			"objective": "GET THE DREAM SCRAPS BEFORE THE STRAYS.",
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
		# The two shattering cards are one loss now: what he tried to carry. The shatter's flash stays at the change of stage.
		S.card("THROUGH HIS PAWS", "HE CAN ONLY KEEP WHAT HE CAN TELL.", {"color": "#b070ff", "seconds": 2.4}),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.set_stage("shattered")),
		S.sound("glitch"),
		S.flash(),
		S.walk({
			"objective": "FOLLOW THE KNOCKING AND THE SCENT OF YOUR BED.",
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
		S.card("THE STUDY", "THE FLOOR HOLDS STILL.", {"color": "#f0d8a0", "seconds": 2}),
		S.say("voice", "THERE WAS A DOG, AND HE WAS WAKING UP.", {"remembered": true}),
	]


static func _sub_8_2() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"8.2",
		"What he can tell",
		"LOOK AROUND THE STUDY.",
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
		# SV-Bowl 12: the bed's inventory card is cut (the bed and the ball are on the floor beside him).
		S.shake(2),
		S.call_fn(func(ctx: StoryScene) -> void:
			# The study's own objects: each is a marvel's furniture only if he saw that marvel.
			var book: Dictionary = ctx.state["book"]
			var marvels: Array = book["marvels"]
			var pickups: Array = []
			for s: Dictionary in Ch8.STUDY_SPOTS:
				var seen: bool = marvels.has(s["marvel"])
				pickups.append({"at": s["at"], "kind": "spot", "label": s["marvel"] if seen else str(s["plain"]).split(".")[0], "text": "%s. HE KNOWS EXACTLY WHAT IT WAS." % Home.home_object(s["marvel"]) if seen else s["plain"]})
			# In any order; the card of the one that ends the walk is heard too (Ch4.hold_last_card).
			ctx.insert([
				S.walk(Ch4.hold_last_card({"objective": "LOOK AROUND THE STUDY", "action": "LOOK", "pickups": pickups, "onAction": func(c: StoryScene, _w: WalkStep.WalkState) -> void: c.say("...", SvProjection.Vec2.new(c.player.gx, c.player.gy)), "onPerform": knock["onPerform"], "onUpdate": knock["onUpdate"]})),
			] as Array[Step])),
		S.call_fn(func(ctx: StoryScene) -> void:
			# Not knocked on yet (in this attempt or a saved one): the radiator knocks by itself,
			# and he can knock back before he sits down on the rug to tell it.
			if BandSteps.band_played(ctx, "radiator"):
				return
			BandSteps.knock_radiator(ctx, sc["radiator"])
			ctx.say("TONK-TONK. TONK.", Ch8.RADIATOR_AT, "#e8dcc0")
			ctx.insert([BandSteps.band_walk(knock, {"objective": "KNOCK ON THE RADIATOR, OR SIT DOWN TO TELL IT", "goal": {"reach": "1", "label": "THE RUG"}})] as Array[Step])),
		S.prof("CLARI WENT HOME AND WROTE IT DOWN. HIS WAY."),
		S.say("confusione", "WHEN JACK TOOK HER, WHO MADE THEM LISTEN?"),
		S.branch(
			func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("oath") == "enforced",
			[S.say("zampano", "\"NO HAND ON A WOMAN! YOU SWORE!\""), S.say("zampano", "I SAID THAT. IN THE LULL. IN MY OWN WORDS."), S.say("confusione", "I HEARD YOU. YOU BARK IN YOUR SLEEP.")],
			[
				S.say("zampano", "\"YOU SWORE AN OATH! LET HER GO!\""),
				# Whatever he tried (a call lost in the noise, or none), the words they heard were Niketas's.
				S.say("zampano", "...THAT WAS NIKETAS. HIS DOORWAY. HIS WORDS."),
				S.say("confusione", "THEN THAT IS THE STORY. TELL IT THAT WAY."),
			],
		),
		S.branch(func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("lamp") == "kept", [S.say("zampano", "I KEPT THE LAMP. IT IS NOT HERE. IT WAS NEVER MINE.")]),
		S.branch(func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("lamp") == "declared", [S.say("zampano", "I DECLARED THE LAMP. WHOSE HOUSE IS IT IN NOW?")]),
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
				S.ask("confusione", "WHAT GOES UNDER THE DESK FOR TOMORROW?", [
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
		# The door's caption is cut: the cat goes to it and holds it open.
		S.wait(1.2),
		S.say("zampano", "THERE WAS A STORY, AND I WAS IN IT, SMALLER THAN I THOUGHT.", {"remembered": true}),
	]


static func _sub_8_3() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"8.3",
		"The vanguard of the lawn",
		"TAKE THE DIRECT PATH TO THE BOWL. WALK.",
		"ORIGINAL GREENZONE SCENE: THE TITLE CARD (BOARD, 11:52:06). PIERRE'S WALK OF 7.3 REPLAYED ON THE LAWN, WITH HIS FRIENDS AS THEMSELVES.",
		Ch8.script_8_3)


## 8.3 (SV-Bowl prompt 12, ADAPTATION): the lawn as 1.3 left it (ch1.gd's `script_1_3`): the bowl where Watson dragged it,
## Bagnaskiz over it at the toll's stand (COMBAT.TOLL.STAND toward the top of the screen from it, turned to it, the paw
## down: 1.3's cover), Jack where he sprang from, Watson at the bowl's far side. Where the pug steps aside to (the lane's
## upper edge, beside the way he walks on) and Jack back to (where he stood in 1.3 before the prank); the rim, where a
## DRINK leaves the bowl (1.3's marker "1").
static var LAWN_BOWL: SvProjection.Vec2 = SvProjection.Vec2.new(14.6, 2.4)
static var LAWN_STAND: SvProjection.Vec2 = Ch8._lawn_stand()
static var LAWN_ASIDE: SvProjection.Vec2 = SvProjection.Vec2.new(12.6, 2.0)
static var JACK_SPRING: SvProjection.Vec2 = SvProjection.Vec2.new(14.4, 4.3)
static var JACK_BACK: SvProjection.Vec2 = SvProjection.Vec2.new(16.5, 4.5)
static var WATSON_AT: SvProjection.Vec2 = SvProjection.Vec2.new(15.3, 2.6)
static var LAWN_RIM: SvProjection.Vec2 = SvProjection.Vec2.new(13.5, 3.5)
## The demand, said once the pug is on the view (his feet DEMAND_SIDE px inside its sides and DEMAND_TOP below its top);
## he yields only when the demand has been up DEMAND_READ s and Zampano walks on within YIELD_NEAR tiles of him (moving, not
## stepping back: standing in front of him, barking, wins nothing); Watson's MAN comes MAN_AFTER s after the pug has moved.
const DEMAND_SIDE: float = 18.0
const DEMAND_TOP: float = 64.0
const DEMAND_READ: float = 1.0
const YIELD_NEAR: float = 3.4
const MAN_AFTER: float = 0.8
## How fast they step aside (the TS's Bagnaskiz).
const ASIDE_SPEED: float = 1.4
## DRINK: how long he drinks, where Confusione steps to meanwhile (the lane, clear of the rim on the screen) and how long the
## bowl is seen back at the rim before the title.
const DRINK_TIME: float = 0.8
static var CONF_ROOM: SvProjection.Vec2 = SvProjection.Vec2.new(12.4, 4.3)
const RIM_SEEN: float = 1.0
## The lawn's toll colour (1.3's popups).
const GANG: String = "#f0b060"


static func _lawn_stand() -> SvProjection.Vec2:
	var lean: float = Config.COMBAT.TOLL.STAND / JsMath.SQRT2
	return SvProjection.Vec2.new(14.6 - lean, 2.4 - lean)


## The bowl on its way back from where Watson dragged it (LAWN_BOWL) to the rim (LAWN_RIM), `k` of the way there.
static func _slide_bowl(sc: Dictionary, k: float) -> void:
	(sc["bowl"] as PropEntity).set_grid_position(Ch8.LAWN_BOWL.x + (Ch8.LAWN_RIM.x - Ch8.LAWN_BOWL.x) * k,
		Ch8.LAWN_BOWL.y + (Ch8.LAWN_RIM.y - Ch8.LAWN_BOWL.y) * k)


## Whether a point of the ground is on the view, `side` px inside its sides and the bottom and `top` px below its top.
static func _on_view(ctx: StoryScene, at: SvProjection.Vec2, side: float, top: float) -> bool:
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(at.x, at.y)
	var v: Depth.Rect = ctx.world.camera.view_rect()
	return s.x >= v.x + side and s.x <= v.x + v.w - side and s.y >= v.y + top and s.y <= v.y + v.h - side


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
	# Where he drinks from: the bowl's lane side (the autopilot's spot).
	var drink_at: Callable = func() -> SvProjection.Vec2:
		var bowl: PropEntity = sc["bowl"]
		return SvProjection.Vec2.new(bowl.gx - 0.6, bowl.gy + 0.6)
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("neighborhood", {"skin": "plain", "at": "S", "face": "E"})
			sc["bowl"] = Helpers.place_object(ctx, "bowl", Ch8.LAWN_BOWL)
			ctx.add_actor("bag", "bagnaskiz", Ch8.LAWN_STAND, {"kind": "idle", "face": "S"})
			ctx.add_actor("jack", "jack", Ch8.JACK_SPRING, {"kind": "idle", "face": "player"})
			ctx.add_actor("watson", "watson", Ch8.WATSON_AT, {"kind": "idle", "face": "W"})
			ctx.add_actor("sbrim", "sbrimbrulon", SvProjection.Vec2.new(3.4, 4.4), {"kind": "idle", "face": "E"})
			ctx.add_actor("conf", "confusione", SvProjection.Vec2.new(3.4, 2.4), {"kind": "idle", "face": "E"})),
		# The friends fall in from the start (the cut door line, the three gang lines and the card are the walk now).
		S.call_fn(func(ctx: StoryScene) -> void: beside.call(ctx, false)),
		# The approach, at a walk: the demand and the paw over the bowl as in 1.3; a flinch and the friends wait; walking on,
		# the pug steps aside and Jack steps back; the walk ends once the pug stands where he stepped to: the way is clear.
		S.walk({
			"objective": "NO ARMOUR. AT A WALK, TO THE BOWL.",
			"noRun": true,
			"forage": false,
			"pointer": func(_ctx: StoryScene, _w: WalkStep.WalkState) -> Variant: return {"at": Ch8.LAWN_BOWL, "ring": true, "label": "THE BOWL"},
			"pilot": func(_ctx: StoryScene, w: WalkStep.WalkState, _p: Autopilot) -> Variant:
				# Up the lane to the gang; once the demand has been read, on to the bowl.
				if w.data.get("demandT") == null or w.time - float(w.data["demandT"]) < Ch8.DEMAND_READ:
					return {"target": SvProjection.Vec2.new(12.4, 3.5)}
				return {"target": drink_at.call()},
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				var p: Zampano = ctx.player
				var bag: Actor = ctx.actor("bag")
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
					ctx.notice("SBRIMBRULON AND CONFUSIONE FALL IN BESIDE HIM", C.green)
				# The demand, once he can see it: the same four words and the same paw as the morning's.
				if w.data.get("demandT") == null and Ch8._on_view(ctx, Ch8.LAWN_STAND, Ch8.DEMAND_SIDE, Ch8.DEMAND_TOP):
					w.data["demandT"] = w.time
					bag.face("S")
					bag.play_action("eat", 1.4)
					ctx.say("YOU KNOW THE TOLL.", Ch8.LAWN_STAND, Ch8.GANG)
					# Watson leans to the bowl, as when he dragged it.
					var watson_at: Actor = ctx.actor("watson")
					watson_at.set_behavior({"kind": "idle", "face": SvProjection.dir_from_grid_vector(Ch8.LAWN_BOWL.x - watson_at.gx,
						Ch8.LAWN_BOWL.y - watson_at.gy, "W")})
				# He walks on (not stopped, not stepping back), and they give way: no bark, no sword.
				if w.data.get("demandT") != null and w.data.get("yieldT") == null and w.time - float(w.data["demandT"]) >= Ch8.DEMAND_READ \
						and not flinch and JsMath.hypot(bag.gx - p.gx, bag.gy - p.gy) <= Ch8.YIELD_NEAR:
					w.data["yieldT"] = w.time
					bag.end_action()
					bag.set_behavior({"kind": "goto", "to": Ch8.LAWN_ASIDE, "speed": Ch8.ASIDE_SPEED})
					ctx.actor("jack").set_behavior({"kind": "goto", "to": Ch8.JACK_BACK, "speed": Ch8.ASIDE_SPEED})
				if w.data.get("yieldT") != null and not w.data.get("man", false) and w.time - float(w.data["yieldT"]) >= Ch8.MAN_AFTER:
					w.data["man"] = true
					var watson: Actor = ctx.actor("watson")
					watson.face_toward(p.gx, p.gy)
					ctx.say_over(watson, "MAN. HE STEPPED ASIDE.", Ch8.GANG)
				# The way is clear once the pug stands where he stepped to.
				if w.data.get("yieldT") != null and bag.arrived and not w.data.get("clear", false):
					w.data["clear"] = true
					bag.set_behavior({"kind": "idle", "face": "player"})
					if w.data.get("waiting", false):
						w.data["waiting"] = false
						beside.call(ctx, false)
					w.complete = true,
		}),
		# The last of the way is his: DRINK beside the bowl (and only there) slides it back onto the lane.
		S.walk({
			"objective": "DRINK. LEAVE THE BOWL FOR THE NEXT DOG.",
			"action": "DRINK",
			"noRun": true,
			"forage": false,
			"pointer": func(_ctx: StoryScene, _w: WalkStep.WalkState) -> Variant:
				var bowl: PropEntity = sc["bowl"]
				return {"at": SvProjection.Vec2.new(bowl.gx, bowl.gy), "ring": true, "label": "THE BOWL"},
			"pilot": func(ctx: StoryScene, _w: WalkStep.WalkState, _p: Autopilot) -> Variant:
				var bowl: PropEntity = sc["bowl"]
				return {"target": SvProjection.Vec2.new(bowl.gx - 0.6, bowl.gy + 0.6), "hold": true, "act": Helpers.dist_to(ctx, SvProjection.Vec2.new(bowl.gx, bowl.gy)) < 1.4} if bowl != null else null,
			"onAction": func(ctx: StoryScene, w: WalkStep.WalkState) -> void:
				var bowl: PropEntity = sc["bowl"]
				if bowl == null or Helpers.dist_to(ctx, SvProjection.Vec2.new(bowl.gx, bowl.gy)) > 1.6:
					return
				ctx.player.start_action("eat", Ch8.DRINK_TIME)
				ctx.game.audio.play("drink")
				# Confusione gives the rim room, so the bowl is seen when it comes back to it.
				ctx.actor("conf").set_behavior({"kind": "goto", "to": Ch8.CONF_ROOM, "speed": 2.6})
				w.complete = true,
		}),
		# He is seen drinking, then the bowl goes back to the rim, before the title comes over it (SV-Bowl prompt 14: the card
		# used to cover both on the press's own step). Moves and waits: nothing to press, nothing a tap can skip.
		S.wait(Ch8.DRINK_TIME),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.say("(HE DRINKS. THE BOWL GOES BACK ON THE LANE.)", Ch8.LAWN_RIM, C.cyan)),
		S.call_fn(func(_ctx: StoryScene) -> void: Ch8._slide_bowl(sc, 0.5)),
		S.wait(0.15),
		S.call_fn(func(_ctx: StoryScene) -> void: Ch8._slide_bowl(sc, 1.0)),
		S.wait(Ch8.RIM_SEEN),
		S.fx({"supervillained": 25.0, "value": "Resistance", "flags": {"lawnHeld": true}}),
		S.sound("glitch"),
		S.flash(0xff2bd6),
		S.card("SUPER\nVILLAINED", "", {"above": "YOU HAVE BEEN", "color": C.hotPink, "seconds": 3.4, "dim": 0.85, "flash": true}),
		S.say("zampano", "THERE WAS A BOWL, AND ANY DOG COULD REACH IT.", {"remembered": true}),
	]


static func _sub_8_4() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"8.4",
		"At Santina's gate, again",
		"CARRY THE BALL. EAT 27 TREATS ON THE WAY.",
		"ORIGINAL GREENZONE SCENE, ANSWERING 1.4: SHE ONLY EVER WANTED THE BALL, AND THIS TIME HE GIVES IT BACK (THE RETURN OF THE TWO BULLIES: ADAPTATION). THE LONG WAY ROUND, ITS TREATS, STRAYS AND CATS ARE ADAPTATION (AN ERRAND, LIKE THE GREEN ZONE WALK OF 1.0). HIS STORY OF THE WOMEN ON THE WALLS IS HIS VERSION OF CLARI 47; WHAT SHE THINKS STAYS HER OWN.",
		Ch8.script_8_4)


## 8.4 (SV-Bowl prompt 12, ADAPTATION): the bowl where 8.3 left it (LAWN_RIM), staged again on the reloaded lawn if the
## stage has none; the dog that drinks from it while Santina waits (Sbrimbrulon, 1.3's drinker: the cast's dogs with an
## `eat` clip are the only ones whose sip can be seen), where he sips from (1.3's: level with the rim on its right, turned
## left to it: the bowl, his muzzle in it, him, Zampano and Santina in one line), the turn he walks in by (over the bowl on
## the screen, so he never covers it) and how long he drinks; where the camera looks
## while he does (between the rim and Santina's gate, so the bowl, Zampano and Santina are all on the narrowest view).
static var SIP_AT: SvProjection.Vec2 = Ch8._sip_at()
static var DOG_FROM: SvProjection.Vec2 = SvProjection.Vec2.new(9.5, 3.5)
static var DOG_TURN: SvProjection.Vec2 = SvProjection.Vec2.new(13.3, 2.7)
static var GATE_VIEW: SvProjection.Vec2 = SvProjection.Vec2.new(18.75, 3.75)
const DOG_SPEED: float = 1.6
const SIP: float = 1.4
const SIP_HOLD: float = 1.8
## The bullies' lines, said over them as they come and go (1.4's pair).
const BULLY: String = "#f0b060"


static func _sip_at() -> SvProjection.Vec2:
	return SvProjection.Vec2.new(13.5 + Ch1.SIP_SIDE, 3.5 - Ch1.SIP_SIDE)


## The lawn's bowl as the stage has it: the bowl prop already standing on the reloaded stage, else the same prop placed
## at the rim (no second reward, nothing to press: a prop).
static func stage_bowl(ctx: StoryScene) -> PropEntity:
	for e: Entity in ctx.world.entities:
		if e is PropEntity and (e as PropEntity).kind == "bowl":
			return e
	return Helpers.place_object(ctx, "bowl", Ch8.LAWN_RIM)


## 8.4's long way round (ADAPTATION): twelve of its 34 treats laid on two forks of the north half, each a faster line past a
## stray and a safer turn round him, three treats a track: east, the lane under the gardens past the hound there or the top
## road behind them; west, the lane past the hound in it or the yard below it. The other 22 are scattered by the errand's
## seed as all 34 were (the farthest from those already lying). A layout with its second fork in the south-east yard cut the
## autopilot's walk by 14 s and was not kept.
static var LONG_WAY_FORKS: Array = Ch8._long_way_forks()


static func _long_way_forks() -> Array:
	var out: Array = []
	for xy: Array in [[41.5, 14.5], [43.5, 14.5], [47.5, 15.5], [41.5, 5.5], [44.5, 5.5], [47.5, 5.5],
			[12.5, 14.5], [14.5, 15.5], [18.5, 14.5], [15.5, 17.5], [17.5, 19.5], [20.5, 17.5]]:
		out.append(SvProjection.Vec2.new(float(xy[0]), float(xy[1])))
	return out


static func script_8_4() -> Array[Step]:
	var sc: Dictionary = {"ball": null}
	return [
		# The long way round to her gate (an errand: the Green Zone's treats, the strays and the cats): ADAPTATION.
		# SV-Bowl 12: the arrival card and the briefing's voice line are cut (the stage, the treats and the strays show them).
		S.call_fn(func(ctx: StoryScene) -> void: ctx.set_stage("longWayRound", {"skin": "plain", "at": "S", "face": "NE"})),
		S.carry("SANTINA'S BALL"),
		S.card("BARK TWICE", "ROUND BUTTON, DOUBLE TAP OVER BUTTONS, OR B. DRIVE OFF A STRAY.", {"color": C.cyan, "seconds": 3}),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.say("MMF. NO SWORD. JUST ME.", SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy), C.white)),
		Errand.errand({
			"objective": "EAT TREATS. BARK OFF STRAYS AND CATS.",
			"counter": "TREATS",
			"seed": 84,
			# Twelve of the 34 lie on the two ways round the far side's strays (LONG_WAY_FORKS); the rest scattered as before.
			"things": [{"sprite": "treat", "label": "A TREAT", "at": Ch8.LONG_WAY_FORKS, "count": 22}],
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
		# Her gate (the arrival card, the pose's caption and her first line are cut): the lawn again, and the bowl on it.
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("neighborhood", {"skin": "plain", "at": SvProjection.Vec2.new(19.5, 3.5), "face": "E"})
			Ch8.stage_bowl(ctx)
			ctx.add_actor("santina", "santina", "9", {"kind": "idle", "face": "W"})
			sc["ball"] = Helpers.place_object(ctx, "ball", SvProjection.Vec2.new(21.4, 4.2), 0xff4040)),
		S.move("zampano", SvProjection.Vec2.new(20.6, 3.9), 1.8),
		S.say("santina", "HOW WAS YOUR DAY?"),
		S.branch(func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("vanguard") == true, [S.say("zampano", "THEY WERE SHOUTING. WE WENT ON. AT A WALK.")]),
		S.say("zampano", "AND THE LADIES ON THE WALLS... THEY THOUGHT I LOOKED LIKE AN ANGEL."),
		S.say("santina", "WHO HEARD THEM?"),
		S.walk({
			"objective": "PUSH THE BALL THROUGH THE BARS.",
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
		# The ball rolls through the bars (its caption cut: it is seen rolling).
		S.wait(0.3),
		S.call_fn(func(_ctx: StoryScene) -> void:
			if sc["ball"] != null:
				(sc["ball"] as PropEntity).set_grid_position(23.1, 3.7)),
		S.wait(1.2),
		S.say("santina", "THANK YOU, ZAMPANO."),
		S.say("zampano", "I STAYED."),
		S.branch(func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("santinaBall") == "ranOff", [S.say("santina", "YOU DID NOT RUN OFF WITH IT THIS TIME. STATISTICALLY, THAT IS ALMOST A MEANING.")]),
		# Gomona and Menomale come back down the lane, see who is at the gate, and remember the bark (1.4): their lines
		# over them as they come and run (Gomona comes in beside the bowl, not on it).
		S.branch(func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("bulliesRouted") == true, [
			S.call_fn(func(ctx: StoryScene) -> void:
				ctx.add_actor("gomona", "gomona", SvProjection.Vec2.new(13.5, 4.4), {"kind": "goto", "to": SvProjection.Vec2.new(16.2, 3.5), "speed": Config.STORY.BULLIES.WANDER_SPEED})
				ctx.add_actor("menomale", "menomale", SvProjection.Vec2.new(12.6, 4.2), {"kind": "goto", "to": SvProjection.Vec2.new(15.2, 4.2), "speed": Config.STORY.BULLIES.WANDER_SPEED})),
			S.wait(1.4),
			S.call_fn(func(ctx: StoryScene) -> void: ctx.say_over(ctx.actor("gomona"), "UGH. THE BARKER.", Ch8.BULLY)),
			S.wait(1.2),
			S.call_fn(func(ctx: StoryScene) -> void:
				ctx.say_over(ctx.actor("menomale"), "IT'S HIM AGAIN!", Ch8.BULLY)
				ctx.actor("gomona").set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(1.5, 3.5), "speed": Config.STORY.BULLIES.FLEE_SPEED, "run": true})
				ctx.actor("menomale").set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(1.5, 4.4), "speed": Config.STORY.BULLIES.FLEE_SPEED, "run": true})),
			S.wait(1.0),
			S.say("santina", "THEY HAVEN'T BEEN NEAR MY GATE SINCE THIS MORNING. I WAS BORED. IT WAS NICE."),
		]),
		S.say("santina", "AND WHO TOLD YOU THEY SAID THAT?"),
		# No answer is written. He opens his mouth; behind him the lane is open, and another dog walks up to the bowl and
		# drinks while Santina waits: the view takes in the bowl, him and her, and nothing on it can be tapped away.
		S.call_fn(func(ctx: StoryScene) -> void:
			var view: Entity = Entity.new()
			view.set_grid_position(Ch8.GATE_VIEW.x, Ch8.GATE_VIEW.y)
			ctx.world.add_entity(view)
			ctx.world.camera_target = view
			ctx.add_actor("dog", "sbrimbrulon", Ch8.DOG_FROM, {"kind": "idle", "face": "E"})
			ctx.player.start_action("bark", 0.4)),
		S.move("dog", Ch8.DOG_TURN, Ch8.DOG_SPEED),
		S.move("dog", Ch8.SIP_AT, Ch8.DOG_SPEED),
		S.call_fn(func(ctx: StoryScene) -> void:
			var dog: Actor = ctx.actor("dog")
			dog.set_behavior({"kind": "idle", "face": Ch1.SIP_FACE})
			dog.face(Ch1.SIP_FACE)
			dog.play_action("eat", Ch8.SIP)
			ctx.game.audio.play("drink", {"volume": 0.7})),
		S.wait(Ch8.SIP_HOLD),
		S.fx({"flags": {"ballReturned": true, "courtesy84": "unanswered"}}),
		S.card("CUT.", "", {"color": "#ffffff", "seconds": 1.6, "dim": 1}),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.apply({"remembered": "WHO TOLD YOU THEY SAID THAT?"})),
	]
