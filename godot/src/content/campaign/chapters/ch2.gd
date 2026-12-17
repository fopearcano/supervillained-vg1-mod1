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
static var ALMS_ERRAND: Dictionary = {
	"objective": "PICK UP THE ALMS BEFORE THE CUTPURSES DO",
	"counter": "COINS",
	"seed": 22,
	"kit": "pennon",
	"things": [{"sprite": "coin", "kind": "coin", "label": "A DENIER", "count": 18}],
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
}


static var CH2: CampaignTypes.ChapterDef = Ch2._chapter()


static func _chapter() -> CampaignTypes.ChapterDef:
	var ch: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	ch.number = 2
	ch.title = Titles.CHAPTER_TITLES[1]
	ch.menu_title = "Edge of dreams"
	ch.intro = "UNDER THE DESK THE DARK FILLS WITH PEOPLE: A PREACHER, A LIST OF NAMES, A BORROWED COAT OF MAIL. ZAMPANO IS A SMALL KNIGHT OF PICARDY NOW, AND JERUSALEM IS ALWAYS ONE STEP AWAY."
	ch.cast = "CONFUSIONE AS ALEAUME, A CLERK; SBRIMBRULON AS PIERRE D'AMIENS, HIS LORD; BAGNASKIZ AS THE MARSHAL, GEOFFROI DE VILLEHARDOUIN; FULK OF NEUILLY"
	ch.theme = "jerusalem"
	ch.music = "level2"
	# The bullies in costume at the treats, in turn (story/walk/forage.gd).
	ch.raiders = [Raiders.JACK_AT_THE_TREATS] as Array[CampaignTypes.RaiderDef]
	ch.professor = {
		"text": "VILLEHARDOUIN WAS ONE OF THE SIX ENVOYS WHO SIGNED FOR THE SHIPS. CLARI WAS IN THE CROWD THAT WOULD HAVE TO PAY FOR THEM. READ THEM SIDE BY SIDE, YOU UNDERSTAND, AND YOU CAN HEAR A DOOR CLOSING.",
	}
	ch.sub_levels = [Ch2._sub_2_1(), Ch2._sub_2_2(), Ch2._sub_2_3()]
	return ch


static func _sub_2_1() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"2.1",
		"One step from Jerusalem",
		"ASLEEP UNDER THE DESK. THE DARK OPENS INTO A PASTEL COUNTRY, AND ON THE HORIZON THERE IS A CITY. HE HAS A HELMET NOW, FAR TOO BIG, AND IT SLIDES DOWN WHENEVER HE STOPS. WALK TO THE GATE. BEHIND A DOOR, SOMEBODY IS USING ANOTHER NAME FOR WHERE THEY ARE GOING.",
		"DREAM PROLOGUE (ADAPTATION; THE HELMET IS THE BUCKET OF 1.1). JERUSALEM AS THE PROMISED DESTINATION, NEVER REACHED. VILLEHARDOUIN (MARZIALS P. 8): THE COUNCIL WAS TOLD THE REAL OBJECTIVE WAS BABYLON (EGYPT), THE PEOPLE ONLY 'OVERSEAS'.",
		Ch2.script_2_1)


static func script_2_1() -> Array[Step]:
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("jerusalem")
			# The bucket of 1.1, much grander: a great helm far too big for him.
			HeadGearSteps.put_on_head_gear(ctx, "helmet")),
		S.card("", "THE BOTTOM OF THE SHIP OPENS...", {"color": "#f6c8e0", "seconds": 1.8, "dim": 0.9}),
		S.card("JERUSALEM", "WHERE EVERYONE SAYS THEY ARE GOING", {"color": "#f6c8e0", "seconds": 2.2, "dim": 0.3}),
		S.prof("JERUSALEM, YOU UNDERSTAND. THAT IS WHAT THEY PREACHED. THAT IS WHAT THEY SEWED ON."),
		S.walk({
			"objective": "WALK TO THE CITY GATE. KEEP YOUR HEAD UP",
			"goal": {"reach": "1"},
			"noRun": true,
			"action": "BARK",
			"onAction": func(ctx: StoryScene, w: WalkStep.WalkState) -> void:
				Helpers.bark(ctx, "JERUSALEM!")
				w.data["bow"] = 0.8,
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				# The helmet (the bucket of 1.1, much grander) slides down whenever he lowers his head.
				const V := Config.STORY.VISOR
				var p: Zampano = ctx.player
				var still: bool = JsMath.hypot(p.vx, p.vy) < 0.2
				var still_t: float = float(w.data.get("stillT", 0.0)) + dt if still else 0.0
				var bow: float = JsMath.max(0, float(w.data.get("bow", 0.0)) - dt)
				w.data["stillT"] = still_t
				w.data["bow"] = bow
				var down: bool = still_t > V.STILL_AFTER or bow > 0
				ctx.visor = (JsMath.min(V.MAX, ctx.visor + V.DOWN_RATE * dt) if down
					else JsMath.max(0, ctx.visor - V.UP_RATE * dt))
				if down and not w.data.get("told", false):
					w.data["told"] = true
					ctx.notice("THE HELMET SLIPS DOWN. WALK ON TO PUSH IT UP", C.cyan)
				# Behind a door, the leaders use another name for the destination.
				w.data["t"] = float(w.data.get("t", 0.0)) + dt
				if float(w.data["t"]) > 3.2:
					w.data["t"] = 0.0
					ctx.say("(BEHIND A DOOR) ...BABYLON... EGYPT FIRST... DO NOT TELL THE MEN...", SvProjection.Vec2.new(ctx.player.gx + 2, ctx.player.gy - 2), "#9aa4c0"),
		}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.visor = 0
			HeadGearSteps.take_off_head_gear(ctx, "lift")),
		S.card("ONE STEP AWAY", "THE GATE MOVES BACK BY EXACTLY ONE STEP", {"color": "#f6c8e0", "seconds": 2}),
		S.say("zampano", "NOBODY SAID ANYTHING ABOUT EGYPT."),
		S.say("voice", "NOBODY SAID ANYTHING TO YOU."),
		S.card("FIRST", "A PREACHER. THEN A LIST. THEN THE SHIPS. THEN THE MONEY.", {"color": "#9aa4c0", "seconds": 2.4}),
		S.say("zampano", "THERE WAS A CITY, AND IT WAS ALWAYS ONE STEP AWAY.", {"remembered": true}),
	]


static func _sub_2_2() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"2.2",
		"Names on a list",
		"CHAMPAGNE, AT A TOURNAMENT, AND THE FIELD BELONGS TO A PREACHER: FULK OF NEUILLY IS PREACHING THE CROSS. SHOUT ZAMPANO'S VOW IN THE PAUSES BETWEEN HIS PHRASES, UNTIL SOMEBODY HEARS IT. THEN THE GREAT COUNTS TAKE THE CROSS, AND A CLERK STARTS A LIST OF NAMES. AFTERWARDS THE CROWD'S ALMS FOR THE HOLY LAND LIE ALL OVER THE FIELD: PICK THEM UP BEFORE THE CUTPURSES DO. ONE OF THE CUTPURSES IS A PUG. BAGNASKIZ HAS FOLLOWED HIM INTO THE DREAM.",
		"VILLEHARDOUIN (MARZIALS PP. 1-4): FULK OF NEUILLY PREACHES; THE INDULGENCE IS PROCLAIMED; AT THE TOURNEY OF ECRI THIBAUT OF CHAMPAGNE AND LOUIS OF BLOIS TAKE THE CROSS; SIX ENVOYS, VILLEHARDOUIN AMONG THEM, GO TO VENICE. FULK'S WORDS, THE VOW IN THE LULLS AND THE LIST ARE ADAPTATION. THE ALMS IN THE MUD AND THE CUTPURSES ARE ADAPTATION. BAGNASKIZ AND HIS TOLL IN THE ERRAND ARE ADAPTATION. FULK DIED BEFORE THE DEPARTURE (P. 18).",
		Ch2.script_2_2)


static func script_2_2() -> Array[Step]:
	var crowd: Array[String] = ["1", "2", "3", "4", "5", "7"]
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("fair", {"at": "S"})
			ctx.add_actor("fulk", "fulk", "0", {"kind": "idle", "face": "SE"})
			for k: int in crowd.size():
				ctx.add_actor("c%d" % k, "pilgrim", crowd[k], {"kind": "idle", "face": "N"})),
		S.card("A TOURNAMENT IN CHAMPAGNE", "A PREACHER HAS TAKEN OVER THE FIELD", {"color": C.yellow, "seconds": 2}),
		S.say("fulk", "TAKE THE CROSS! THE HOLY VOYAGE, THE GENERAL PASSAGE! WHOEVER GOES, GOES FORGIVEN. LORDS FIRST, AND THEN EVERYBODY."),
		Helpers.lull_walk({
			"objective": "SHOUT YOUR VOW IN THE PAUSES BETWEEN HIS PHRASES",
			"action": "VOW",
			"source": "fulk",
			"range": 6,
			"stand": SvProjection.Vec2.new(9.5, 10.5),
			"noise": ["TAKE THE CROSS!", "REPENT!", "OVERSEAS!", "LEAVE YOUR FIELDS!", "GOD SEES YOU!"],
			"noiseLabel": "FULK IS PREACHING",
			"drowned": "FULK DROWNS HIM OUT. WAIT FOR A PAUSE",
			"actText": "I GO TOO! WOOF!",
			"need": 3,
			"onGood": func(ctx: StoryScene, _w: WalkStep.WalkState, n: float) -> void:
				# The crowd turns, two at a time, and makes room.
				for k: float in [2 * (n - 1), 2 * (n - 1) + 1]:
					var a: Actor = ctx.actors.get("c%s" % JsJson.number_text(k))
					if a == null:
						continue
					a.face_toward(ctx.player.gx, ctx.player.gy)
					ctx.say("THE LITTLE ONE TOO?", SvProjection.Vec2.new(a.gx, a.gy), C.yellow)
					a.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(a.gx + (2.5 if JsMath.rem(k, 2) != 0 else -2.5), a.gy), "speed": 1.6})
				ctx.apply({"sentiment": 2.0}),
		}),
		S.fx({"unlock": "sermon", "grace": 5.0, "flags": {"vow": true}}),
		S.card("A VOW", "HE HAS SAID IT OUT LOUD. IT COUNTS NOW.", {"color": C.yellow, "seconds": 2}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.add_actor("count1", "marquis", SvProjection.Vec2.new(7.5, 5.5), {"kind": "idle", "face": "S"})
			ctx.add_actor("count2", "knight", SvProjection.Vec2.new(9.5, 5.5), {"kind": "idle", "face": "S"})
			for k: int in 6:
				var c: Actor = ctx.actors.get("c%d" % k)
				if c != null:
					c.face_toward(8.5, 5.5)),
		S.say("voice", "THEN THE COUNTS OF CHAMPAGNE AND BLOIS TAKE THE CROSS ON THE PLATFORM, AND EVERY HEAD THAT HAD TURNED TO HIM TURNS TO THEM."),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.add_actor("clerk", "clerk", SvProjection.Vec2.new(11.5, 8.5), {"kind": "idle", "face": "player"})),
		S.say("clerk", "(A CLERK, WRITING) CRUCESIGNATI: SIGNED WITH THE CROSS. THE COUNTS. THEIR KNIGHTS. THEIR KNIGHTS' KNIGHTS. AND YOU ARE?"),
		S.ask("clerk", "NAME, AND WHOSE MAN YOU ARE.", [
			{
				"label": "A KNIGHT OF PICARDY. PUT ME NEAR THE TOP.",
				"effects": {"supervillained": 3.0, "standing": -2.0},
				"then": [S.say("clerk", "THE LIST GOES BY RANK. (HE WRITES AT THE BOTTOM.)")],
			},
			{
				"label": "(JUST BE GLAD TO BE ON IT.)",
				"effects": {"sentiment": 3.0, "standing": 2.0},
				"then": [S.say("clerk", "(HE WRITES AT THE BOTTOM, VERY SMALL.)")],
			},
		]),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.add_actor("marshal", "bagnaskizMarshal", SvProjection.Vec2.new(5.5, 9.5), {"kind": "idle", "face": "player"})),
		S.card("A FAMILIAR FACE", "BAGNASKIZ IS THE MARSHAL HERE: GEOFFROI DE VILLEHARDOUIN, WHO WILL WRITE IT ALL DOWN", {"color": C.orange, "seconds": 2.6}),
		S.say("marshal", "SIX OF US RIDE TO VENICE TO HIRE THE SHIPS. I AM ONE OF THE SIX."),
		S.say("zampano", "CAN I COME?"),
		S.say("marshal", "YOU CAN PAY, LATER. EVERYONE WILL PAY, LATER."),
		# The alms in the mud, the cutpurses and Bagnaskiz's toll (an errand, the Green Zone's treats and bully): ADAPTATION.
		S.card("THE ALMS", "AFTER THE SERMON THE CROWD THROWS ITS COINS FOR THE HOLY LAND. HALF OF THEM MISS THE BOX.", {"color": C.yellow, "seconds": 2.6}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("tourney", {"at": "S", "face": "N"})
			ctx.add_actor("fulk", "fulk", SvProjection.Vec2.new(19.5, 35.5), {"kind": "idle", "face": "player"})),
		S.say("fulk", "LITTLE DOG! THE ALMS FOR THE HOLY LAND ARE ROLLING ALL OVER THE FIELD, AND THE CUTPURSES ARE QUICKER THAN MY CLERKS. BRING THEM TO THE BOX."),
		S.say("voice", "THE MARSHAL HAS LEFT FOR VENICE. HIS FACE HAS STAYED BEHIND: AMONG THE CUTPURSES THERE IS A PUG, WAITING BY THE COINS AS HE WAITS BY THE BOWL."),
		S.card("BARK!", "THE ROUND BUTTON, A DOUBLE TAP OVER THE BUTTONS, OR B. TWO GOOD BARKS SEND A CUTPURSE RUNNING.", {"color": C.cyan, "seconds": 3}),
		Errand.errand(Ch2.ALMS_ERRAND),
		S.say("fulk", "(COUNTING) GOD WILL REMEMBER EVERY DENIER. SO WILL THE VENETIANS."),
		S.say("zampano", "THERE WAS A LIST, AND I WAS AT THE BOTTOM OF IT.", {"remembered": true}),
	]


static func _sub_2_3() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"2.3",
		"A coat of mail too big",
		"THE ROAD SOUTH, IN A COAT OF MAIL TWO SIZES TOO BIG AND NOTHING IN HIS PAWS. THE ARMOURER HAS LEFT A SWORD, A BELT AND A SHIELD ALONG THE ROAD, AND JACK AND HIS LADS SAW THEM FIRST: BARK THEM OFF. CONFUSIONE IS HERE AS ALEAUME, A CLERK, AND CALLS HIM BROTHER. SBRIMBRULON IS PIERRE D'AMIENS, HIS LORD, WHOSE SQUIRES HAVE STICKS. THEN THE ROAD ITSELF, WEEKS OF IT: BREAD AND WATER FROM THE FARMS FOR PIERRE'S MEN, PAST JACK'S LADS AND THE FARM DOGS.",
		"ADAPTATION. CLARI SIGNS HIMSELF 'ROBERT OF CLARI, KNIGHT' (CLARI 120) AND RIDES IN PIERRE D'AMIENS'S BATTALION (CLARI 45-47, 75); ALEAUME OF CLARI, A CLERK, IS ROBERT'S BROTHER (CLARI 75-76). THE BORROWED ARMOUR AND ARMS, THE ROAD, JACK'S LADS, THE SPARRING AND THE FARMS ON THE ROAD SOUTH ARE INVENTED.",
		Ch2.script_2_3)


static func script_2_3() -> Array[Step]:
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("road", {"at": "S"})
			ctx.add_actor("conf", "confusione", SvProjection.Vec2.new(9.5, 26.5), {"kind": "follow", "target": ctx.player, "distance": 1.4, "speed": 3, "side": -0.8})),
		S.card("A FAMILIAR FACE", "CONFUSIONE IS ALEAUME HERE: ROBERT OF CLARI'S BROTHER, A CLERK. IN THE DREAM HE CALLS ZAMPANO BROTHER. ON THE LAWN HE NEVER WOULD.", {"color": C.cyan, "seconds": 3}),
		S.say("confusione", "BROTHER. A COAT OF MAIL IS NOT A KNIGHT. A KNIGHT CARRIES A SWORD AND A SHIELD. THE ARMOURER LEFT THEM ALONG THE ROAD."),
		# The first fight: barking only (no sword and no shield yet).
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.add_actor("jack", "jack", SvProjection.Vec2.new(8.5, 21.5), {"kind": "idle", "face": "player"})
			ctx.add_actor("lad1", "pilgrim", SvProjection.Vec2.new(6.5, 23.5), {"kind": "idle", "face": "player"})
			ctx.add_actor("lad2", "pilgrim", SvProjection.Vec2.new(5.5, 25.5), {"kind": "idle", "face": "player"})),
		S.say("jack", "A DOG IN A TIN COAT, GOING TO JERUSALEM? THE ARMOURER'S THINGS ARE OURS NOW. LIKE THE GATE."),
		S.card("BARK!", "THE ROUND BUTTON, A DOUBLE TAP OVER THE BUTTONS, OR B. A BARK PUSHES BACK EVERYONE NEAR.", {"color": C.cyan, "seconds": 3}),
		S.walk({
			"objective": "BARK JACK AND HIS LADS OFF THE ROAD",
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
		S.say("confusione", "THEY WILL BE BACK, BROTHER. THEIR KIND ALWAYS COMES BACK."),
		S.walk({
			"objective": "PICK UP THE SWORD, THE SHIELD AND THE BELT",
			"pickups": [
				{"at": "2", "kind": "spot", "label": "A SWORD", "text": "BORROWED. BLUNT. HE HOLDS IT LIKE A BONE.", "sprite": "sword"},
				{"at": "3", "kind": "spot", "label": "A SWORD BELT", "text": "TWO SIZES TOO BIG, LIKE THE MAIL. IT CLINKS.", "sprite": "belt"},
				{"at": "4", "kind": "spot", "label": "A SHIELD", "text": "PAINTED LAST NIGHT. STILL WET.", "sprite": "shieldItem"},
			],
		}),
		S.fx({"unlock": "knight", "supervillained": 8.0}),
		S.sound("star"),
		S.skin("zampanoKnight"),
		S.card("A KNIGHT", "ARMED, HEAVY, CLINKING AND MAGNIFICENT", {"color": C.cyan, "seconds": 2.2}),
		S.emote("zampano", "bark"),
		S.say("zampano", "WOOF. (DEEPER.)"),
		S.say("confusione", "IT IS THE HELMET. IT ECHOES."),
		S.walk({
			"objective": "TRY OUT THE CHARGE: RUN DOWN THE ROAD",
			"goal": {"reach": "6", "label": "CHARGE!"},
			"onUpdate": func(ctx: StoryScene, _w: WalkStep.WalkState, _dt: float) -> void:
				# The armour is heavy: walking is slower, and only a charge feels grand.
				ctx.player.speed_mul = 1.0 if ctx.player.running else 0.8,
		}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.player.speed_mul = 1
			ctx.add_actor("pierre", "sbrimbrulonKnight", SvProjection.Vec2.new(ctx.player.gx + 1, ctx.player.gy - 0.6), {"kind": "idle", "face": "player"})),
		S.card("A FAMILIAR FACE", "SBRIMBRULON IS PIERRE D'AMIENS HERE: THE LORD WHOSE MEN HE RIDES WITH", {"color": C.cyan, "seconds": 2.4}),
		S.say("sbrimbrulon", "THAT WAS A FINE CHARGE AT NOTHING, LITTLE ONE. NOW TRY SOMETHING THAT HITS BACK. MY SQUIRES HAVE STICKS."),
		# The second fight: sword and shield, against wooden swords.
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.add_actor("sq1", "knight", SvProjection.Vec2.new(10.5, 9.5), {"kind": "idle", "face": "player"})
			ctx.add_actor("sq2", "pilgrim", SvProjection.Vec2.new(5.5, 11.5), {"kind": "idle", "face": "player"})
			ctx.add_actor("sq3", "knight", SvProjection.Vec2.new(10.5, 12.5), {"kind": "idle", "face": "player"})
			ctx.actor("pierre").set_behavior({"kind": "idle", "face": "player"})),
		S.card("SWORD AND SHIELD", "SWIPE UP OVER THE BUTTONS TO STRIKE (U), SWIPE DOWN TO RAISE THE SHIELD (I, HOLD IT). THE SMALL BUTTON BY THE ROUND ONE SWITCHES WHAT IT DOES (Q).", {"color": C.cyan, "seconds": 3.6}),
		S.card("THE RING", "WHEN THE RING UNDER A SQUIRE FILLS RED, HIS STICK IS COMING DOWN: SHIELD UP, THEN STRIKE WHILE HE STAGGERS. SQUIRES PARRY A BLOW THEY SEE COMING.", {"color": C.yellow, "seconds": 3.2}),
		S.walk({
			"objective": "SPAR UNTIL ALL THREE SQUIRES YIELD",
			"fight": {"foes": ["sq1", "sq2", "sq3"], "hp": 2, "speed": 1.2, "health": 6, "parry": true, "routLines": ["I YIELD!", "MERCY, SIR DOG!", "ENOUGH, MESSIRE!"]},
		}),
		S.call_fn(func(ctx: StoryScene) -> void:
			for n: String in ["sq1", "sq2", "sq3"]:
				ctx.remove_actor(n)),
		S.say("sbrimbrulon", "GOOD. THE SWORD IS THE EASY PART. NOW WALK. VENICE IS A LONG WAY."),
		S.say("zampano", "YES, MESSIRE PIERRE. TO THE CRUSADE!"),
		S.say("confusione", "NOBODY SAYS CRUSADE, BROTHER. IT IS THE HOLY VOYAGE. AND WE ARE PILGRIMS."),
		Helpers.follow_leader({
			"objective": "FALL IN BEHIND PIERRE. TO VENICE",
			"leader": "pierre",
			"path": ["7", "8", "9"],
			"speed": 1.6,
			"onReach": func(ctx: StoryScene, k: int) -> void:
				var lines: Array[String] = ["THEY SAY THE VENETIANS HAVE BUILT A WHOLE FLEET FOR US.", "THEY SAY IT IS ALREADY PAID FOR.", ""]
				var a: Actor = ctx.actor("pierre")
				if k >= 0 and k < lines.size() and lines[k] != "":
					ctx.say(lines[k], SvProjection.Vec2.new(a.gx, a.gy - 1), C.cyan),
		}),
		S.card("A MUCH HARDER TRICK", "WILL BE TO WALK", {"color": C.yellow, "seconds": 2.2}),
		# The road south, weeks of it: the errand (the Green Zone's treats and bully): ADAPTATION.
		S.card("THE ROAD SOUTH", "WEEKS OF IT. EVERY PILGRIM PAYS FOR HIS OWN BREAD.", {"color": C.yellow, "seconds": 2.4}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("farms", {"at": "S", "face": "NE"})
			ctx.add_actor("pierre", "sbrimbrulonKnight", "1", {"kind": "idle", "face": "player"})
			ctx.add_actor("conf", "confusione", "2", {"kind": "follow", "target": ctx.player, "distance": 1.4, "speed": 3, "side": -0.8})),
		S.say("sbrimbrulon", "MY MEN MUST EAT, LITTLE ONE, AND THE MONEY IS FOR THE SHIPS. GO TO THE FARMS: BRING BACK BREAD, AND WATER FROM THE STREAM."),
		S.say("confusione", "JACK AND HIS LADS ARE ON THIS ROAD TOO, BROTHER. AND THE FARM DOGS DO NOT LIKE TIN COATS."),
		Errand.errand({
			"objective": "BRING BREAD AND WATER FOR PIERRE'S MEN",
			"counter": "FOOD",
			"seed": 23,
			"kit": "spurs",
			"things": [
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
		}),
		S.card("BREAD AND WATER", "THE MEN EAT ON THE GRASS. PIERRE'S SQUIRES COUNT WHAT IS LEFT OF THEIR MONEY.", {"color": C.yellow, "seconds": 2.6}),
		S.say("sbrimbrulon", "WELL CARRIED, LITTLE ONE. THE SHIPS WILL COST MORE THAN BREAD."),
		S.say("zampano", "THERE WAS A COAT OF MAIL, AND I WAS INSIDE IT SOMEWHERE.", {"remembered": true}),
	]
