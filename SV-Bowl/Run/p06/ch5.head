## Port of src/content/campaign/chapters/ch5.ts
## Level 5 — Zara, November 1202 to spring 1203: the first diversion. A Christian city, held by
## the King of Hungary, is attacked for the Venetians in exchange for time on the debt. The pope
## forbids it; the host is divided; the city falls; the host quarrels inside it and winters there,
## still owing the money (Villehardouin pp. 16-27; Clari 13-16).
##
## Godot (godot/CLAUDE.md, "Walks and level 1", "Fights, the band, levels 2 and 3" and "Mini-games and level 4"; ch2.gd,
## ch3.gd and ch4.gd are the models): `CH5` is a CampaignTypes.ChapterDef made by `_chapter()`; each sub-level's
## SubLevelDef is made just before its script (`_sub_5_N()`, then `script_5_N()`), so the text stays in the TS's order
## (the literals check reads this file's string literals in order). `QUARRELS_ERRAND` is an ErrandDef Dictionary
## (errand.gd's header), a static var (its foes' places are SvProjection.Vec2s), before CH5 as in the TS; the letter's
## tables (`LETTER_REWARDS`: LetterTone -> Effects, `LETTER_NOTICE`, `LETTER_BARONS`: LetterTone -> String) are const
## Dictionaries. The `let`s the TS's closures share are a Dictionary per script (`sc`): 5.2's `clothT`, 5.3's `brawlT`,
## 5.5's `stub` (godot/CLAUDE.md, rule 7); 5.5's `BOARD` and `STUB` are locals. The mini-games go through `S.mini`
## with a factory lambda (`new LaddersGame({...})` is `ActionGames.LaddersGame.new({...})`, `new LetterGame({...})`
## `WordGames.LetterGame.new({...})`). 5.3's brawl line draws from SvRandom where the TS draws its Math.random, at the
## same place. A walk hook takes the walk's parameters (`onAction` (ctx, w), `onUpdate` (ctx, w, dt), `pilot` (ctx, w,
## p)), a followLeader's `onUpdate` (ctx, w, dt), a band spot's `at`, `thing` and `play` (ctx).
class_name Ch5
extends RefCounted

const C := Config.C

## 5.2's errand: the spent quarrels below the walls of Zara, the strays, and Bagnaskiz's toll
## among them (ADAPTATION). Exported for tests/errand.test.ts.
static var QUARRELS_ERRAND: Dictionary = {
	"objective": "GATHER THE SPENT QUARRELS BELOW THE WALLS",
	"counter": "QUARRELS",
	"seed": 52,
	"kit": "mittens",
	# The strip under the wall and the siege lines, where the shooting was.
	"area": {"x": 6, "y": 5, "w": 41, "h": 22},
	"things": [{"sprite": "bolt", "label": "A CROSSBOW QUARREL", "count": 26}],
	"need": 24,
	"foes": [
		{"who": "hound", "at": SvProjection.Vec2.new(15.5, 7.5)},
		{"who": "hound", "at": SvProjection.Vec2.new(33.5, 8.5)},
		{"who": "bagnaskiz", "at": SvProjection.Vec2.new(23.5, 18.5), "toll": true},
		{"who": "hound", "at": SvProjection.Vec2.new(41.5, 22.5)},
		{"who": "hound", "at": SvProjection.Vec2.new(9.5, 30.5)},
		{"who": "hound", "at": SvProjection.Vec2.new(44.5, 38.5)},
	],
	# Hungry, not fierce: two barks or one blow send a stray running.
	"fight": {"hp": 1, "speed": 1.5, "routLines": ["YIP! YIP!", "GRRR... YIP!", "(IT RUNS FOR THE WOODS)"]},
}

## 5.4: what the barons' letter is worth, by how the whole of it reads (LetterGame: each word owns
## what was done at Zara or excuses it; ADAPTATION). Honest, Grace as before and Standing lost: the
## barons did not want it read. Excusing, the barons like it; it still asks forgiveness. Between, the
## barons' own draft among them, half of it.
const LETTER_REWARDS: Dictionary = {
	"honest": {"grace": 4.0, "standing": -2.0},
	"mixed": {"grace": 2.0},
	"excusing": {"grace": 1.0, "standing": 2.0},
}
## 5.4: the letter named after it is read, in yellow.
const LETTER_NOTICE: Dictionary = {
	"honest": "AN HONEST LETTER",
	"mixed": "A HALF-HONEST LETTER",
	"excusing": "A LETTER OF EXCUSES",
}
## 5.4: the envoy on how the barons took it (invented dialogue, ADAPTATION).
const LETTER_BARONS: Dictionary = {
	"honest": "THE BARONS WINCED AT EVERY WORD. ROME WILL KNOW WHAT WE DID, AND WHY.",
	"mixed": "THE BARONS NODDED AT HALF OF IT. ROME WILL READ ALL OF IT.",
	"excusing": "THE BARONS NODDED AT EVERY WORD. IN THIS LETTER, NOBODY DID ANYTHING.",
}


static var CH5: CampaignTypes.ChapterDef = Ch5._chapter()


static func _chapter() -> CampaignTypes.ChapterDef:
	var ch: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	ch.number = 5
	ch.title = Titles.CHAPTER_TITLES[4]
	ch.intro = "ZARA HAS CHURCH TOWERS WITH CROSSES ON TOP, LIKE THE ONE SEWN ON HIS BACK. THE HOST IS GOING TO TAKE IT FOR THE VENETIANS, BECAUSE OF THE DEBT. ZAMPANO WILL CLIMB A LADDER AND HEAR THE REASONS AFTERWARDS."
	ch.cast = "BAGNASKIZ AS THE MARSHAL; THE DOGE; SBRIMBRULON AS PIERRE; CONFUSIONE AS ALEAUME; AN ABBOT WITH A LETTER"
	ch.theme = "zara"
	ch.music = "level5"
	# The bullies in costume at the treats, in turn (story/walk/forage.gd).
	ch.raiders = [Raiders.JACK_AT_THE_TREATS, Raiders.WATSON_AT_THE_TREATS] as Array[CampaignTypes.RaiderDef]
	ch.professor = {
		"text": "THE ABBOT FORBADE IT IN THE POPE'S NAME. THE CITY FELL ANYWAY. THEN THE ABSOLUTION CAME BACK FROM ROME, AND CLARI AND VILLEHARDOUIN DO NOT EVEN AGREE ON WHO IT WAS FOR.",
	}
	ch.sub_levels = [Ch5._sub_5_1(), Ch5._sub_5_2(), Ch5._sub_5_3(), Ch5._sub_5_4(), Ch5._sub_5_5()]
	return ch


static func _sub_5_1() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"5.1",
		"A small favour for Venice",
		"AN ABBOT READS OUT THE POPE'S PROHIBITION: THE PEOPLE OF ZARA ARE CHRISTIANS. THE DOGE WILL NOT HEAR OF STOPPING. THERE ARE TWO GROUPS ON THE QUAY NOW, AND NEITHER WILL CROSS TO THE OTHER: CARRY THEIR MESSAGES. THEN HE WILL HAVE TO SAY ONE OF THEM ALOUD HIMSELF, WITH BOTH SIDES LISTENING. THE MARSHAL HAS A LONG MEMORY.",
		"VILLEHARDOUIN PP. 20-21: THE ABBOT OF VAUX FORBIDS THE ATTACK 'ON THE PART OF THE POPE OF ROME'; THE PARTY THAT WANTED THE HOST BROKEN UP; THE BARONS PERSIST. CLARI 14: ZARA HAS A LETTER FROM ROME THREATENING EXCOMMUNICATION, AND THE DOGE WILL NOT REFRAIN FOR IT. THE MESSENGER ROLE IS ADAPTATION.",
		Ch5.script_5_1)


static func script_5_1() -> Array[Step]:
	return [
		S.stage("zara", [
			{"name": "k1", "who": "knight", "at": "8", "face": "E"},
			{"name": "k2", "who": "pilgrim", "at": SvProjection.Vec2.new(4.5, 9.5), "face": "E"},
			{"name": "abbot", "who": "abbot", "at": SvProjection.Vec2.new(6.5, 7.5), "face": "SE"},
			{"name": "marshal", "who": "bagnaskizMarshal", "at": "9", "face": "W"},
			{"name": "doge", "who": "doge", "at": SvProjection.Vec2.new(15.5, 8.2), "face": "W"},
			# Between the two groups on the quay, where the start used to be (it moved to the camp).
		], {"at": SvProjection.Vec2.new(15.5, 16.5)}),
		S.say("voice", "ABOVE THE WALLS: CHURCH TOWERS, AND CROSSES ON THEM."),
		S.say("abbot", "(AN ABBOT, WITH A LETTER) LORDS, ON THE POPE'S BEHALF I FORBID YOU TO ATTACK THIS CITY. THE PEOPLE IN IT ARE CHRISTIANS."),
		S.say("doge", "NOT FOR ALL THE LETTERS IN ROME. THIS CITY IS MINE AND IT WAS TAKEN FROM ME."),
		S.say("voice", "TWO GROUPS ON THE QUAY. NEITHER WILL WALK OVER TO THE OTHER. A SMALL DOG CAN."),
		S.walk({"objective": "HEAR THE FIRST GROUP", "goal": {"reach": "8", "radius": 1.4, "label": "THE FIRST GROUP"}}),
		S.say("knight", "WE TOOK THE CROSS TO GO TO JERUSALEM. NOT TO TAKE A CHRISTIAN CITY FOR VENICE. TELL THEM THAT."),
		S.carry("THE MESSAGE"),
		S.walk({"objective": "CARRY THE MESSAGE TO THE OTHER GROUP", "goal": {"reach": "9", "radius": 1.4, "label": "THE MARSHAL"}}),
		S.say("marshal", "TELL THEM THE HOST FALLS APART UNLESS WE HELP THE DOGE. NO ZARA, NO SHIPS, NO JERUSALEM."),
		S.carry("THE ANSWER"),
		S.walk({"objective": "CARRY THE ANSWER BACK", "goal": {"reach": "8", "radius": 1.4, "label": "THE FIRST GROUP"}}),
		S.drop_carried(),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.actor("marshal").set_grid_position(ctx.marker("7").x, ctx.marker("7").y)
			ctx.actor("marshal").face("W")),
		S.say("voice", "NOW BOTH GROUPS ARE LISTENING TO THE DOG."),
		S.ask("marshal", "WELL, LITTLE KNIGHT? SAY IT OUT LOUD.", [
			{
				"label": "WE TOOK THE CROSS TO GO TO JERUSALEM.",
				"cost": Config.STORY.COST.SPEAK_UP,
				"effects": {"standing": -12.0, "supervillained": 5.0, "grace": 4.0, "flags": {"dissent": true}},
				"then": [S.say("marshal", "I WILL REMEMBER WHO SAID THAT.")],
			},
			{"label": "THE HOST FALLS APART UNLESS WE HELP THE DOGE.", "effects": {"standing": 5.0}, "then": [S.say("marshal", "GOOD DOG.")]},
		]),
		S.say("doge", "A SMALL FAVOUR FOR VENICE. THEN JERUSALEM."),
		S.card("THE SIEGE BEGINS", "SOME LORDS PITCH THEIR TENTS AWAY FROM THE OTHERS", {"color": C.orange, "seconds": 2.2}),
		S.say("zampano", "THERE WAS A MESSAGE, AND IT WAS HEAVIER EACH WAY.", {"remembered": true}),
	]


static func _sub_5_2() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"5.2",
		"A cross above the wall",
		"THE ASSAULT ON ZARA, BY LADDER. CLIMB, THEN STEADY THE LADDER FOR THE NEXT SMALL BODY. WHEN THE CITY GIVES IN, ITS GOODS ARE CARRIED OUT: FOLLOW ONE BOLT OF RED CLOTH FROM ITS HOUSE TO THE COMMON PILE, AND REMEMBER THE HOUSE. BELOW THE WALLS THE SPENT QUARRELS LIE EVERYWHERE, AND NOBODY HAS MONEY FOR NEW ONES: GATHER THEM, PAST THE STRAYS OF THE SIEGE LINES. ONE OF THE STRAYS IS A PUG FROM THE LAWN. BAGNASKIZ TAKES HIS TOLL HERE TOO.",
		"VILLEHARDOUIN PP. 21-22: THE SIEGE, THE SURRENDER, THE CITY DIVIDED BETWEEN VENETIANS AND FRANKS. THE LADDER, THE STONES AND THE BOLT OF CLOTH ARE ADAPTATION; THE CLOTH PREPARES THE COMMON PILE OF 1204. THE QUARRELS BELOW THE WALLS AND THE STRAY DOGS (AN ERRAND) ARE ADAPTATION. BAGNASKIZ AND HIS TOLL IN THE ERRAND ARE ADAPTATION.",
		Ch5.script_5_2)


static func script_5_2() -> Array[Step]:
	var sc: Dictionary = {"clothT": 0.0}
	return [
		S.stage("zara", [], {"at": "4"}),
		S.card("HIS CROSS CATCHES ON THE LADDER", "\"GET A MOVE ON!\"", {"color": C.yellow, "seconds": 1.8}),
		S.mini(func() -> MiniGame: return ActionGames.LaddersGame.new({"rungs": 99.0, "objective": "CLIMB THE LADDER, AVOID THE STONES", "won": "UP AND OVER!"}), {"won": {"supervillained": 4.0}, "rough": {"supervillained": 2.0}}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("zara", {"at": SvProjection.Vec2.new(9.5, 5.5)})
			ctx.add_actor("sbrim", "sbrimbrulonKnight", SvProjection.Vec2.new(10.5, 5.5), {"kind": "idle", "face": "W"})),
		S.say("sbrimbrulon", "HOLD IT STEADY, LITTLE ONE. THE NEXT ONE IS EVEN SMALLER THAN YOU."),
		S.walk({
			"objective": "STEADY THE LADDER: STAND STILL",
			"survive": 3.0,
			"pilot": func(_ctx: StoryScene, _w: WalkStep.WalkState, _p: Autopilot) -> Variant: return {"target": SvProjection.Vec2.new(9.5, 5.5), "hold": true},
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, _dt: float) -> void:
				ctx.hud.set_mode(StoryHud.Mode.new("STEADY...", JsMath.min(1, w.time / 3), 0x5ac8ff))
				if JsMath.hypot(ctx.player.vx, ctx.player.vy) > 0.3:
					w.time = 0.0
					if not WalkStep._truthy(w.data.get("warned")):
						w.data["warned"] = true
						ctx.notice("IT WOBBLES! STAND STILL", C.orange),
		}),
		S.card("THE CITY SURRENDERS", "THE GOODS ARE CARRIED OUT", {"color": C.orange, "seconds": 2.4}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("zara", {"at": SvProjection.Vec2.new(5.5, 11.5)})
			ctx.add_actor("porter", "burgher", "2", {"kind": "idle", "face": "player"})),
		Helpers.follow_leader({
			"objective": "KEEP THE BOLT OF CLOTH IN VIEW, FROM THE HOUSE TO THE PILE",
			"leader": "porter",
			"path": ["4", "6"],
			"speed": 1.6,
			"onUpdate": func(ctx: StoryScene, _w: WalkStep.WalkState, dt: float) -> void:
				sc["clothT"] -= dt
				if sc["clothT"] > 0:
					return
				sc["clothT"] = 1.4
				var a: Actor = ctx.actor("porter")
				ctx.say("[A BOLT OF RED CLOTH]", SvProjection.Vec2.new(a.gx, a.gy), "#ff6a6a"),
		}),
		S.card("THE COMMON PILE", "ONE BOLT OF CLOTH, FROM A HOUSE TO THE PILE", {"color": "#d8d8e8", "seconds": 2.2}),
		S.fx({"coins": 5.0, "flags": {"clothRoute": true}}),
		# Below the walls: the spent quarrels, the strays and Bagnaskiz's toll (an errand, the Green Zone's treats and bully): ADAPTATION.
		S.card("BELOW THE WALLS", "THE SIEGE HAS LEFT THE GROUND BRISTLING WITH QUARRELS", {"color": C.orange, "seconds": 2.4}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("zarawalls", {"at": "S", "face": "N"})
			ctx.add_actor("sbrim", "sbrimbrulonKnight", "1", {"kind": "idle", "face": "player"})
			ctx.add_actor("conf", "confusione", "2", {"kind": "idle", "face": "player"})),
		S.say("sbrimbrulon", "EVERY QUARREL OUR CROSSBOWMEN SHOT AT ZARA IS LYING UNDER ITS WALLS, LITTLE ONE, AND NOBODY HAS THE MONEY FOR NEW ONES. BRING THEM BACK."),
		S.say("confusione", "THE STRAY DOGS OF THE SIEGE LINES ARE HUNGRY, BROTHER. BARK THEM OFF, OR THE SWORD: THE POPE SAID NOTHING ABOUT DOGS."),
		S.say("voice", "AMONG THE STRAYS, THE PUG FROM THE LAWN. THE POPE SAID NOTHING ABOUT HIM EITHER."),
		Errand.errand(Ch5.QUARRELS_ERRAND),
		S.say("sbrimbrulon", "EVERY ONE COUNTED, LITTLE ONE. THE CROSSBOWMEN WILL SHOOT THEM AGAIN, AT WHOEVER THE DOGE NAMES NEXT."),
		S.say("zampano", "THERE WAS A CLOTH, AND I WATCHED IT ALL THE WAY.", {"remembered": true}),
	]


static func _sub_5_3() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"5.3",
		"Whose orders?",
		"INSIDE THE CITY THE VENETIANS AND THE PILGRIMS FALL OUT, AND FIGHT IN THE STREETS ALL NIGHT. ON THE WAY THROUGH, THREE MEN TELL HIM WHAT HE OWES: AN ABBOT, THE MARSHAL, A VENETIAN. ALEAUME WILL ASK WHICH ONE HE BELIEVES. THEN GET HIM HOME THROUGH THE BRAWL WITH BARK AND SHIELD: THESE ARE CHRISTIANS, AND EVERY SWORD BLOW THAT LANDS COSTS GRACE. BY MORNING THE STREETS ARE FULL OF TORN-OFF CROSSES. PICK THEM UP, PAST JACK, THE BRAWLERS AND THE LOOTERS.",
		"VILLEHARDOUIN P. 22 (A FRAY BETWEEN VENETIANS AND FRANKS; PEACE AFTER A WEEK) AND PP. 20-21; CLARI 15 (A GREAT CONTENTION BETWEEN THE VENETIANS AND THE BASER SORT OF PILGRIMS, A NIGHT AND HALF A DAY). REPLACES THE OLD PENITENTIAL/URBAN II EXCURSUS. THE THREE SPEECHES, THE CHOICE, THE FIGHT THROUGH THE BRAWL AND THE GRACE IT COSTS TO USE THE SWORD ARE ADAPTATION. THE CROSSES TORN OFF IN THE FRAY, THE LOOTERS AND JACK IN THE STREETS (AN ERRAND) ARE ADAPTATION.",
		Ch5.script_5_3)


static func script_5_3() -> Array[Step]:
	var sc: Dictionary = {"brawlT": 0.0}
	return [
		S.stage("zara", [
			# Beside the start, up and to the left of it.
			{"name": "conf", "who": "confusione", "at": SvProjection.Vec2.new(26.5, 27.5), "face": "NW"},
			# Off the tent at (10, 11), still face to face with b2 across the way.
			{"name": "b1", "who": "venetian", "at": SvProjection.Vec2.new(10.6, 12.4), "face": "E"},
			{"name": "b2", "who": "knight", "at": SvProjection.Vec2.new(11.5, 11.5), "face": "W"},
			{"name": "abbot", "who": "abbot", "at": "6", "face": "S"},
			{"name": "marshal", "who": "bagnaskizMarshal", "at": "2", "face": "S"},
			{"name": "venetian", "who": "venetian", "at": "1", "face": "S"},
		]),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.actor("conf").set_behavior({"kind": "follow", "target": ctx.player, "distance": 1.2, "speed": 3, "side": 0.8})
			for n: String in ["b1", "b2"]:
				ctx.actor(n).set_behavior({"kind": "flail", "speed": 1.4, "center": SvProjection.Vec2.new(11, 11.5), "radius": 1.2})),
		S.say("confusione", "BROTHER, THE VENETIANS AND OUR PEOPLE ARE FIGHTING IN THE STREETS. AND EVERYONE HAS AN OPINION ABOUT WHAT WE OWE."),
		S.walk({
			"objective": "HEAR THE ABBOT, THE MARSHAL AND THE VENETIAN",
			"pickups": [
				{"at": SvProjection.Vec2.new(13.5, 13.5), "kind": "spot", "label": "THE ABBOT", "text": "\"YOU WERE FORBIDDEN. YOU OWE THE POPE AN APOLOGY, AND THE PEOPLE OF THIS CITY MORE.\""},
				{"at": SvProjection.Vec2.new(6.5, 9.5), "kind": "spot", "label": "THE MARSHAL", "text": "\"YOU OWE THE HOST. IF WE SCATTER, NOBODY GETS ANYWHERE.\""},
				{"at": SvProjection.Vec2.new(9.5, 7.5), "kind": "spot", "label": "A VENETIAN", "text": "\"YOU OWE US THIRTY-SIX THOUSAND MARKS. THE REST IS SERMONS.\""},
			],
			"onUpdate": func(ctx: StoryScene, _w: WalkStep.WalkState, dt: float) -> void:
				sc["brawlT"] -= dt
				if sc["brawlT"] > 0:
					return
				sc["brawlT"] = 1.5
				ctx.say(["YOU CHEATED US!", "GET OFF MY STREET!", "VENICE!", "PICARDY!"][floori(SvRandom.random() * 4)], SvProjection.Vec2.new(11, 11.5), C.orange),
		}),
		S.ask("confusione", "SO, BROTHER. WHO DO WE OWE?", [
			{
				"label": "THE POPE. WE WERE FORBIDDEN, AND WE DID IT.",
				"effects": {"grace": 5.0, "standing": -3.0, "flags": {"zaraOwe": "pope"}},
				"then": [S.say("confusione", "THEN WE HAVE ALREADY FAILED TO PAY. GOOD TO KNOW.")],
			},
			{
				"label": "THE HOST. WITHOUT IT NOBODY REACHES ANYTHING.",
				"effects": {"standing": 4.0, "flags": {"zaraOwe": "host"}},
				"then": [S.say("confusione", "THE MARSHAL WILL BE PLEASED. THE MARSHAL IS ALWAYS PLEASED WITH THE HOST.")],
			},
			{
				"label": "VENICE. WE OWE THEM MONEY. THAT IS ALL.",
				"effects": {"supervillained": 2.0, "grace": -3.0, "flags": {"zaraOwe": "debt"}},
				"then": [S.say("confusione", "AT LEAST MONEY CAN BE COUNTED.")],
			},
		]),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.add_actor("b3", "pilgrim", SvProjection.Vec2.new(12.5, 12.5), {"kind": "idle", "face": "player"})
			ctx.notice("THE BRAWL SPILLS INTO YOUR STREET", C.orange)),
		S.say("confusione", "THE POPE FORBADE US TO DRAW ON CHRISTIANS, BROTHER. A BARK, A SHIELD. NOT THE SWORD."),
		S.walk({
			"objective": "GET BACK TO YOUR QUARTERS THROUGH THE BRAWL",
			"goal": {"reach": "S", "label": "QUARTERS"},
			"fight": {
				"foes": ["b1", "b2", "b3"],
				"rout": 0,
				"hp": 2,
				"speed": 1.3,
				"radius": 3.5,
				"leash": 5,
				"routLines": ["VENICE!", "PICARDY!", "NOT WORTH IT!"],
				"swordCost": {"grace": -1.0},
				"swordCostText": "A SWORD ON A CHRISTIAN, AT ZARA: THE FORBIDDEN THING",
				"knockedText": "UP AGAIN. BARK THEM BACK OR RAISE THE SHIELD AND PUSH THROUGH.",
			},
		}),
		# The morning after: the crosses torn off in the fray (an errand, the Green Zone's treats and bully): ADAPTATION.
		S.card("THE NEXT MORNING", "THE FRAY GOES ON INTO THE DAY. THE STREETS ARE FULL OF TORN-OFF CROSSES.", {"color": C.orange, "seconds": 2.6}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("zarastreets", {"at": "S", "face": "NE"})
			ctx.add_actor("conf", "confusione", "1", {"kind": "idle", "face": "player"})),
		S.say("confusione", "LOOK, BROTHER: CROSSES. TORN OFF IN THE NIGHT, OURS AND THE VENETIANS' ALIKE. EVERY ONE OF THEM WAS A VOW."),
		S.say("confusione", "PICK THEM UP AND I WILL SEW THEM BACK ON, HERE ON THE QUAY. JACK AND HIS KIND ARE GOING THROUGH THE HOUSES. BARK THEM OFF, AND THE SHIELD IF THEY COME TOO CLOSE: NOT THE SWORD."),
		Errand.errand({
			"objective": "PICK UP THE CROSSES TORN OFF IN THE FRAY",
			"counter": "CROSSES",
			"seed": 53,
			"kit": "bridle",
			"things": [{"sprite": "clothCross", "label": "A CLOTH CROSS", "count": 34}],
			"need": 30,
			"foes": [
				{"who": "jack", "at": SvProjection.Vec2.new(25.5, 29.5), "cutOff": true},
				{"who": "venetian", "at": SvProjection.Vec2.new(14.5, 17.5)},
				{"who": "venetian", "at": SvProjection.Vec2.new(27.5, 10.5)},
				{"who": "pilgrim", "at": SvProjection.Vec2.new(38.5, 22.5)},
				{"who": "pilgrim", "at": SvProjection.Vec2.new(47.5, 42.5)},
				{"who": "crowdA", "at": SvProjection.Vec2.new(25.5, 46.5)},
				{"who": "crowdB", "at": SvProjection.Vec2.new(38.5, 5.5)},
			],
			# Christians, as in the brawl: two barks send one running; a sword blow does it at once, and costs Grace.
			"fight": {
				"hp": 1,
				"speed": 1.4,
				"routLines": ["VENICE!", "PICARDY!", "NOT WORTH IT!", "KEEP YOUR CROSSES!"],
				"swordCost": {"grace": -1.0},
				"swordCostText": "A SWORD ON A CHRISTIAN, AT ZARA: THE FORBIDDEN THING",
				"knockedText": "UP AGAIN. BARK THEM OFF: THE SHIELD ONLY HOLDS THEM BACK.",
			},
		}),
		S.say("confusione", "(SEWING) THIRTY CROSSES. NOBODY WILL EVER KNOW WHICH BACK EACH ONE CAME OFF."),
		S.card("A WEEK LATER", "THE STREETS MAKE PEACE. NOBODY MAKES PEACE WITH THE DEBT.", {"color": "#9aa4c0", "seconds": 2.2}),
		S.say("zampano", "THERE WERE THREE DEBTS, AND I COULD ONLY PAY ONE.", {"remembered": true}),
	]


static func _sub_5_4() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"5.4",
		"A letter for Rome",
		"THE BARONS ARE SENDING ENVOYS TO ROME TO ASK FORGIVENESS, AND THE LETTER IS NOT WRITTEN YET. ASSEMBLE THEIR ACCOUNT FROM THE WORDS ON THE WRITING TABLE AND READ IT ALOUD: IT CAN OWN WHAT WAS DONE AT ZARA, OR EXCUSE IT. THEN WAIT FOR THE ANSWER. THERE WILL BE MORE THAN ONE.",
		"VILLEHARDOUIN PP. 26-27: ENVOYS TO ROME; THE POPE ABSOLVES THE PILGRIMS. THE ENVOYS NAMED BY VILLEHARDOUIN: NEVELON BISHOP OF SOISSONS, JOHN OF NOYON, JOHN OF FRIAIZE AND ROBERT OF BOVES (WHO DOES NOT COME BACK). CLARI 15: LETTERS 'WHEREBY ALL THE PILGRIMS AND ALL THE VENETIANS WERE ABSOLVED'. THE TWO ACCOUNTS DIFFER AND THE SCENE KEEPS BOTH. NO PAPAL WORDS ARE QUOTED. THE WRITING TABLE, WHICH WORDS OWN OR EXCUSE WHAT WAS DONE, WHAT THE LETTER IS WORTH AND THE ENVOY'S WORDS ARE ADAPTATION.",
		Ch5.script_5_4)


static func script_5_4() -> Array[Step]:
	return [
		S.stage("zara", [{"name": "envoy", "who": "envoy", "at": "7", "face": "SE"}], {"at": "1"}),
		S.say("envoy", "THE BARONS' WRITING TABLE. THE WORDS ARE ALL THERE. YOU READ IT ALOUD, LITTLE ONE; YOUR VOICE IS THE BIGGEST THING ABOUT YOU."),
		# The letter pays by how it reads, inside the game (LETTER_REWARDS): no `won` here.
		S.mini(func() -> MiniGame: return WordGames.LetterGame.new({"rewards": Ch5.LETTER_REWARDS})),
		S.call_fn(func(ctx: StoryScene) -> void:
			var flag: Variant = (ctx.state["flags"] as Dictionary).get("letterTone")
			var tone: String = flag if flag != null else "mixed"
			# After the meters' notices (at 0 and 0.25 s).
			ctx.notice(Ch5.LETTER_NOTICE[tone], C.yellow, 0.5)
			ctx.insert([S.say("envoy", Ch5.LETTER_BARONS[tone])] as Array[Step])),
		S.say("marshal", "THE POPE HAS ABSOLVED THE PILGRIMS. THAT IS WHAT MATTERS."),
		S.say("voice", "(THE CAMP) EVERYONE IS ABSOLVED. THE VENETIANS TOO, THEY SAY."),
		S.say("doge", "(FROM THE QUAY) WE CAN WAIT."),
		S.say("zampano", "THERE WAS A LETTER, AND IT SAID WHAT I READ. THE ANSWER SAID TWO THINGS.", {"remembered": true}),
	]


static func _sub_5_5() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"5.5",
		"Winter at Zara",
		"NOBODY SAILS IN WINTER. ON THE QUAY THE SAILMAKERS ARE TAKING DOWN THE CANVAS: CARRY THE LAST ROLLED SAIL INTO THE STOREHOUSE. THE STREET WHERE THE GOODS WERE COUNTED IS THE WINTER CAMP NOW. THERE IS AN ACCOUNT BOARD IN IT, AND A PIECE OF CHALK. WRITE DOWN WHAT IS STILL OWED.",
		"CLARI 13 AND 16: IT IS WINTER; THE PILGRIMS WINTER AT ZARA AND LOSE HEART; THEY CANNOT REACH BABYLON OR ALEXANDRIA WITHOUT MONEY AND FOOD (CLARI XVI, MUNRO). THE SAIL, THE STOREHOUSE AND THE BOARD ARE ADAPTATION. THE LAST STUB OF CHALK (THE ONE-DOG BAND) IS ADAPTATION.",
		Ch5.script_5_5)


static func script_5_5() -> Array[Step]:
	# The One-Dog Band: the chalk is worn to a stub at the board's foot. LOOK at it, or walk
	# on to the camp (ADAPTATION; never needed).
	var BOARD: SvProjection.Vec2 = SvProjection.Vec2.new(9.6, 6.6)
	var STUB: SvProjection.Vec2 = SvProjection.Vec2.new(10.4, 7.2)
	var sc: Dictionary = {"stub": null}
	var scrape: Dictionary = BandSteps.band_spot({
		"id": "last-chalk",
		"at": func(_ctx: StoryScene) -> SvProjection.Vec2: return STUB,
		"hint": "THE CHALK, WORN TO A STUB",
		"thing": func(_ctx: StoryScene) -> BandThing: return sc["stub"],
		"play": func(ctx: StoryScene) -> void:
			ctx.player.start_action("sniff", 0.6)
			if sc["stub"] != null:
				(sc["stub"] as BandThing).strike()
			BandSteps.play_instrument(ctx, "last-chalk")
			ctx.say("SKRITCH-KA.", STUB, "#f4f0e6"),
	})
	return [
		# The sailmaker brings the last sail out to him in the camp; the storehouse is in the town.
		S.stage("zara", [{"name": "sailmaker", "who": "sailmaker", "at": SvProjection.Vec2.new(26.3, 28.9), "face": "E", "behavior": {"kind": "idle", "face": "player"}}], {"at": "S"}),
		S.say("sailmaker", "THE LAST SAIL. NOBODY SAILS IN WINTER. TAKE IT TO THE STOREHOUSE."),
		S.carry("THE LAST ROLLED SAIL"),
		S.walk({"objective": "CARRY THE LAST SAIL INTO THE STOREHOUSE", "goal": {"reach": "3", "label": "STOREHOUSE", "landmark": {"style": "storehouse", "orientation": "NE"}}}),
		S.drop_carried(),
		S.card("THE WINTER CAMP", "THE STREET WHERE THE GOODS WERE COUNTED", {"color": "#9aa4c0", "seconds": 2.0}),
		S.call_fn(func(ctx: StoryScene) -> void:
			BandSteps.place_thing(ctx, "board", BOARD).cue = false),
		S.walk({
			"objective": "CHALK THE UNPAID BALANCE ON THE ACCOUNT BOARD",
			"action": "CHALK",
			"goal": {"reach": "1", "label": "ACCOUNT BOARD"},
			# Reaching the board is not enough: only the chalk finishes the walk.
			"survive": 1.0e9,
			"pilot": func(ctx: StoryScene, _w: WalkStep.WalkState, _p: Autopilot) -> Variant: return {"target": ctx.marker("1"), "hold": true, "act": Helpers.dist_to(ctx, ctx.marker("1")) < 1.2},
			"onAction": func(ctx: StoryScene, w: WalkStep.WalkState) -> void:
				if Helpers.dist_to(ctx, ctx.marker("1")) > 1.5:
					return
				w.complete = true,
		}),
		S.card("JERUSALEM", "STILL OWED TO VENICE: 36,000 MARKS. NO MONEY FOR EGYPT. NO FOOD FOR SYRIA.", {"above": "SOMEONE HAS ALREADY WRITTEN", "color": "#f0f0f0"}),
		S.call_fn(func(ctx: StoryScene) -> void:
			sc["stub"] = BandSteps.place_thing(ctx, "stub", STUB)),
		BandSteps.band_walk(scrape, {"objective": "LOOK AT THE CHALK STUB, OR GO ON TO THE CAMP", "goal": {"reach": "4", "label": "THE CAMP", "landmark": {"style": "camp", "orientation": "NW"}}}),
		S.say("zampano", "THERE WAS A BOARD, AND JERUSALEM WAS AT THE TOP OF IT.", {"remembered": true}),
	]
