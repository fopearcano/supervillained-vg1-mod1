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

## Where the marquis's guest is talked about next (6.2): the cook, the tents, the council tent.
const NAME_TRAIL: Array = [
	{"at": "6", "text": "THE COOK: \"...THE GOOD WINE IS FOR THE MARQUIS BONIFACE...\""},
	{"at": "9", "text": "A TENT: \"...GERMANS, FROM KING PHILIP. ENVOYS...\""},
	{"at": "4", "text": "ANOTHER TENT: \"...A PRINCE. A GREEK PRINCE. HIS FATHER WAS DEPOSED...\""},
	{"at": "5", "text": "THE COUNCIL TENT: \"...BONIFACE SPEAKS FOR HIM...\""},
]

## 6.1's errand: bread, water and firewood across the winter quarters, the strays of Zara, and
## Bagnaskiz's toll (ADAPTATION). Exported for tests/errand.test.ts.
static var RATIONS_ERRAND: Dictionary = {
	"objective": "BRING IN BREAD, WATER AND FIREWOOD",
	"counter": "SUPPLIES",
	"seed": 61,
	"kit": "whetstone",
	"things": [
		# Bread from the stores on the quay and from the bakers by the south road.
		{"sprite": "loaf", "label": "A LOAF", "count": 8, "area": {"x": 7, "y": 12, "w": 16, "h": 43}},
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
	ch.intro = "ZARA, WINTER 1202-03. HALF A LOAF A DAY, SHIPS LEAVING FOR SYRIA WITHOUT THEM, AND A PRINCE NOBODY HAS MET WHO WILL PAY FOR EVERYTHING. ZAMPANO LEARNS ABOUT HIM LAST."
	ch.cast = "CONFUSIONE AS ALEAUME; JACK AT THE DICE; WATSON, A SAILOR OF THE FLEET; SBRIMBRULON AS PIERRE; THE YOUNG ALEXIOS; BAGNASKIZ AS THE MARSHAL"
	ch.theme = "winter"
	ch.music = "level6"
	# The bullies in costume at the treats, in turn (story/walk/forage.gd).
	ch.raiders = [Raiders.WATSON_AT_THE_TREATS, Raiders.JACK_AT_THE_TREATS] as Array[CampaignTypes.RaiderDef]
	ch.professor = {
		"text": "A PRINCE PROMISED TWO HUNDRED THOUSAND MARKS HE DID NOT HAVE, AND A HOST THAT COULD NOT PAY FOR ITS SHIPS WANTED VERY MUCH TO BELIEVE HIM. YOU WOULD HAVE TOO.",
	}
	ch.sub_levels = [Ch6._sub_6_1(), Ch6._sub_6_2(), Ch6._sub_6_3()]
	return ch


static func _sub_6_1() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"6.1",
		"Short rations",
		"ZARA, IN THE PILGRIMS' HALF OF THE CITY AND THE CAMP BY ITS WALLS. BRING IN THE DAY'S BREAD AND BISCUIT, WATER FROM THE WELLS AND WOOD FROM THE WOOD, PAST THE STRAYS, WHO ARE AS HUNGRY AS THE HOST. THE PUG AMONG THEM IS NOT HUNGRY: BAGNASKIZ IS HERE FOR HIS TOLL. THEN TAKE THE RATIONS ROUND THE TENTS, HALF A LOAF A MAN. AT THE LAST TENT THERE IS ALEAUME; AT THE FIRE THERE IS JACK, WITH DICE; AND ZAMPANO HAS HALF A LOAF OF HIS OWN.",
		"VILLEHARDOUIN PP. 25-26 (DESERTIONS OVER THE WINTER; A SHIP SENT TO SYRIA, AN OATH BROKEN) AND CLARI 16 / XVI (THE WINTER AT ZARA; NO MONEY OR FOOD TO REACH BABYLON OR ALEXANDRIA). THE RATIONS, THE DICE AND THE SHARED BREAD ARE ADAPTATION: THE NEW SETUP OF THE 'COMRADESHIP' FLAG READ AT THE BREACH (7.7). THE HOST WINTERED IN THE CONQUERED CITY, DIVIDED BETWEEN THE VENETIANS AND THE PILGRIMS (VILLEHARDOUIN PP. 21-22); THE CAMP BY ITS WALLS, THE ERRAND ACROSS THE WINTER QUARTERS (THE BREAD, THE WATER, THE FIREWOOD AND THE STRAY DOGS) ARE ADAPTATION; SO ARE BAGNASKIZ AND HIS TOLL IN THE ERRAND.",
		Ch6.script_6_1)


static func script_6_1() -> Array[Step]:
	return [
		# The day's bread, water and firewood, fetched across the winter quarters (an errand, the
		# Green Zone's treats and bully): ADAPTATION. Only dogs to fight (the strays and Bagnaskiz, a
		# pug): at Zara the sword stays off Christians (5.3).
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("wintercamp", {"at": "S", "face": "N"})
			ctx.add_actor("pierre", "sbrimbrulonKnight", "1", {"kind": "idle", "face": "player"})),
		S.card("WINTER QUARTERS", "AT ZARA. NOBODY SAILS IN WINTER, AND NOBODY EATS VERY MUCH EITHER.", {"color": "#9ad8ff", "seconds": 2.6}),
		S.say("sbrimbrulon", "BREAD FROM THE STORES ON THE QUAY AND THE OVENS BY THE SOUTH ROAD, LITTLE ONE. WATER FROM THE WELLS, WOOD FROM THE WOOD. BRING IT IN BEFORE DARK. IT IS DARK EARLY NOW."),
		S.say("voice", "THE STRAY DOGS OF ZARA ARE AS HUNGRY AS THE HOST, AND THEY KNOW WHERE THE BREAD IS. THE PUG KNOWS TOO. HE IS NOT HUNGRY. HE NEVER WAS."),
		Errand.errand(Ch6.RATIONS_ERRAND),
		S.card("FORTY LOADS", "FOR ALL OF PIERRE'S MEN. HALF A LOAF EACH, IF NOBODY COUNTS TOO CAREFULLY.", {"color": C.yellow, "seconds": 2.6}),
		S.stage("winter", [
			{"name": "k1", "who": "knight", "at": "4", "face": "SE"},
			{"name": "k2", "who": "knight", "at": "5", "face": "SW"},
			{"name": "k3", "who": "pilgrim", "at": "9", "face": "E"},
			{"name": "jack", "who": "jack", "at": "7", "face": "W"},
			{"name": "conf", "who": "confusione", "at": "3", "face": "NE"},
		]),
		S.say("voice", "THE TENTS. HALF A LOAF A MAN, AND THE REST FOR TOMORROW, WHICH WILL ALSO BE WINTER."),
		S.walk({
			"objective": "TAKE THE DAY'S RATIONS ROUND THE TENTS",
			"pickups": [
				{"at": SvProjection.Vec2.new(5.5, 6.5), "kind": "spot", "label": "A KNIGHT", "text": "\"HALF A LOAF. FOR A KNIGHT. IN VENICE MY HORSE ATE BETTER.\""},
				{"at": SvProjection.Vec2.new(14.5, 6.5), "kind": "spot", "label": "A SERGEANT", "text": "\"A SHIP LEFT FOR SYRIA THIS MORNING. THEY SWORE TO STAY WITH US.\""},
				{"at": SvProjection.Vec2.new(6.5, 9.5), "kind": "spot", "label": "A PILGRIM", "text": "\"BABYLON? ALEXANDRIA? WITH WHAT MONEY? WITH WHAT FOOD?\""},
			],
		}),
		S.walk({"objective": "THE LAST TENT", "goal": {"reach": "3", "radius": 1.4, "label": "ALEAUME"}}),
		S.say("confusione", "(SHIVERING) I GAVE MINE TO A BOY FROM ARRAS. CLERKS ARE NOT MEANT TO BE HUNGRY. WE ARE MEANT TO BE WISE."),
		S.say("confusione", "LI RIKE HOMME, THE RICH MEN, HAVE WINE IN THEIR TENTS. WE ARE LI POVRE CHEVALIER, THE POOR KNIGHTS. WE HAVE THIS."),
		S.say("jack", "(FROM THE FIRE) DICE! DICE! THE WINNER EATS TWICE! MAGNIFICENT!"),
		S.ask("confusione", "(HE LOOKS AT THE HALF LOAF. THEN HE LOOKS AWAY.)", [
			{
				"label": "(BREAK IT IN TWO. GIVE HIM THE BIGGER HALF.)",
				"cost": Config.STORY.COST.SHARE,
				"effects": {"supervillained": 8.0, "flags": {"comradeship": true}, "value": "Comradeship"},
				"then": [
					# Beside Aleaume, clear of the table at (7, 12): the old (7.9, 12.6) was inside it.
					S.move("zampano", SvProjection.Vec2.new(8.2, 12.85), 1.6),
					S.say("voice", "THEY EAT SITTING BACK TO BACK, FOR THE WARMTH. NOBODY SAYS ANYTHING."),
					S.say("confusione", "YOU WILL REGRET THIS AT ABOUT MIDNIGHT, BROTHER."),
				],
			},
			{
				"label": "(GO AND PLAY DICE WITH JACK.)",
				"effects": {"standing": 4.0, "flags": {"comradeship": false}},
				"then": [
					S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("conf").set_behavior({"kind": "goto", "to": ctx.marker("6"), "speed": 1.2})),
					S.say("jack", "THE LITTLE KNIGHT PLAYS! HE IS ONE OF US!"),
					S.say("voice", "ALEAUME WALKS OFF INTO THE COLD. HE DOES NOT LOOK BACK."),
				],
			},
		]),
		S.say("zampano", "THERE WAS HALF A LOAF, AND IT WAS NEVER ENOUGH.", {"remembered": true}),
	]


static func _sub_6_2() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"6.2",
		"A prince on credit",
		"THE MARQUIS HAS GUESTS FROM GERMANY, AND THE GOOD WINE IS OUT. SOMETHING IS BEING OFFERED TO THE LEADERS, AND NOBODY HAS TOLD THE CAMP. FOLLOW THE TALK FROM THE COOK TO THE COUNCIL TENT, THEN PIECE THE OFFER TOGETHER FROM WHAT LEAKS OUT, IN THE ORDER IT WAS MADE. IT COMES OUT OF THE TENT IN PIECES, AND SOME OF THE PIECES ARE VERY LARGE.",
		"VILLEHARDOUIN PP. 23-25: THE ENVOYS OF KING PHILIP; THE OFFER (OBEDIENCE TO ROME, 200,000 MARKS, FOOD FOR A YEAR, 10,000 MEN FOR A YEAR, 500 KNIGHTS FOR LIFE); THE DEBATE; ONLY TWELVE SWEAR FOR THE FRANKS. CLARI XVII (MUNRO): BONIFACE HAD MET THE YOUNG MAN AT PHILIP'S COURT. THE TRAIL, THE GARBLED PIECES AND THE SLIPS ARE ADAPTATION.",
		Ch6.script_6_2)


static func script_6_2() -> Array[Step]:
	var sc: Dictionary = {"next": 1}
	var spot: Callable = func(k: int) -> Dictionary: return {"at": Ch6.NAME_TRAIL[k]["at"], "kind": "spot", "label": "\"BONIFACE\"", "text": Ch6.NAME_TRAIL[k]["text"]}
	return [
		# The cook at the east camp's fire, by the start: the talk leads from him into the camp.
		S.stage("winter", [{"name": "cook", "who": "cook", "at": SvProjection.Vec2.new(27.2, 30.4), "face": "S", "behavior": {"kind": "idle", "face": "player"}}], {"at": "S"}),
		S.say("cook", "THE GOOD WINE IS FOR THE MARQUIS BONIFACE, THE LOMBARD. HE HAS GUESTS FROM GERMANY."),
		S.walk({
			"objective": "FOLLOW THE TALK TO THE COUNCIL TENT",
			"pickups": [spot.call(0)],
			"need": float(Ch6.NAME_TRAIL.size()),
			"onPickup": func(_ctx: StoryScene, _p: Dictionary, w: WalkStep.WalkState) -> void:
				if sc["next"] < Ch6.NAME_TRAIL.size():
					# spot(next++)
					var k: int = sc["next"]
					sc["next"] = k + 1
					w.spawn.call(spot.call(k)),
		}),
		S.mini(func() -> MiniGame: return WordGames.RumourGame.new(), {"won": {"supervillained": 3.0}, "rough": {"supervillained": 2.0}}),
		S.card("THE LEADERS SAY YES", "ONLY A DOZEN OF THEM SWEAR TO IT", {"color": C.yellow, "seconds": 2.2}),
		S.say("zampano", "SO THAT IS WHY THE FLEET IS TURNING EAST. AND THE MONEY?"),
		S.say("marshal", "THE PRINCE WILL PAY. ONCE HE IS EMPEROR."),
		S.say("zampano", "THERE WAS A PRINCE, AND HE WAS PAYING WITH A THRONE HE DID NOT HAVE.", {"remembered": true}),
	]


static func _sub_6_3() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"6.3",
		"On their knees at Corfu",
		"AT CORFU THE YOUNG ALEXIOS JOINS THE FLEET HIMSELF, AND HALF THE HOST HAS HAD ENOUGH: THEY WILL STAY ON THE ISLAND AND SEND FOR SHIPS TO SYRIA. PIERRE IS ONE OF THEM. FOLLOW HIM TO THE OTHER CAMP, AND SEE WHAT THE LEADERS WILL DO TO KEEP THEIR HOST. PIERRE WILL ASK WHAT ZAMPANO THINKS; PIERRE DECIDES. THEN FILL THE SHIPS BEFORE PENTECOST: WATER FROM THE SPRINGS, BISCUIT FROM THE TOWN, PAST JACK AT HIS DICE, WATSON AND HIS DIRTY TRICK, AND THE ISLAND'S DOGS.",
		"VILLEHARDOUIN PP. 27-30: THE YOUNG ALEXIUS JOINS AT CORFU; MORE THAN HALF THE HOST, PETER OF AMIENS AMONG THEM, MEANS TO STAY; THE CHIEFS GO ON THEIR KNEES; A COVENANT TO STAY TOGETHER UNTIL MICHAELMAS; SAILING ON THE EVE OF PENTECOST 1203. CLARI 31-33 AND 39: 'BAH! WHAT HAVE WE TO DO IN CONSTANTINOPLE?'; THE BISHOPS CALL IT 'A GOOD WORK OF GREAT MERIT'. ZAMPANO'S ADVICE IS ADAPTATION. SO ARE THE SHIPS FILLED WITH WATER AND BISCUIT, JACK'S DICE, WATSON'S DIRTY TRICK AND THE ISLAND'S DOGS.",
		Ch6.script_6_3)


static func script_6_3() -> Array[Step]:
	return [
		# The prince has just come ashore: he and the marquis stand beside the start, by the town,
		# east of Pierre's way up to '5'.
		S.stage("island", [
			{"name": "prince", "who": "prince", "at": SvProjection.Vec2.new(14.4, 22.4), "face": "SW"},
			{"name": "marquis", "who": "marquis", "at": SvProjection.Vec2.new(15.9, 24.2), "face": "W"},
		], {"at": "S"}),
		S.card("CORFU", "SPRING 1203. THE PRINCE IS HERE IN PERSON.", {"color": C.yellow, "seconds": 2.0}),
		S.say("prince", "(THE YOUNG ALEXIOS) MY FATHER WAS EMPEROR. I WILL BE EMPEROR. EVERYTHING I PROMISED, I WILL PAY."),
		S.say("voice", "HE IS SHORTER THAN HIS PROMISE."),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.add_actor("pierre", "sbrimbrulonKnight", SvProjection.Vec2.new(ctx.marker("S").x - 1, ctx.marker("S").y - 0.6), {"kind": "idle", "face": "player"})),
		S.say("sbrimbrulon", "BAH. WHAT HAVE WE TO DO IN CONSTANTINOPLE? WE STAY ON THIS ISLAND AND SEND FOR SHIPS TO SYRIA. COME, LITTLE ONE."),
		Helpers.follow_leader({
			"objective": "FOLLOW PIERRE TO THE CAMP OF THOSE WHO WANT TO STAY",
			"leader": "pierre",
			"path": ["5", "4", "6"],
			"speed": 1.6,
		}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.add_actor("l1", "marquis", SvProjection.Vec2.new(6.5, 12.5), {"kind": "idle", "face": "W"})
			ctx.add_actor("l2", "bagnaskizMarshal", SvProjection.Vec2.new(6.5, 11.5), {"kind": "idle", "face": "W"})
			for n: String in ["l1", "l2"]:
				ctx.actor(n).emote("hurt", 1.2)),
		S.card("THE LEADERS KNEEL", "IN FRONT OF THEIR OWN MEN, WEEPING. THEY WILL NOT GET UP UNTIL THE HOST STAYS TOGETHER.", {"color": "#f0d8a0", "seconds": 2.8}),
		S.say("marshal", "IF YOU GO, THE HOST IS LOST, AND JERUSALEM WITH IT. STAY."),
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
		S.say("sbrimbrulon", "WE STAY UNTIL MICHAELMAS. AFTER THAT, WE WILL SEE. THAT IS WHAT THEY HAVE SWORN."),
		S.card("A GOOD WORK, OF GREAT MERIT", "THE BISHOPS HAVE SAID SO. THE PRINCE HAS SWORN ON RELICS.", {"color": C.yellow, "seconds": 2.4}),
		# Filling the ships before Pentecost (an errand, the Green Zone's treats and bully): ADAPTATION.
		S.card("BEFORE PENTECOST", "THE SHIPS MUST BE FILLED FOR THE VOYAGE: WATER FROM THE SPRINGS, BISCUIT FROM THE OVENS IN THE TOWN.", {"color": C.yellow, "seconds": 2.6}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("corfu", {"at": "S", "face": "NE"})
			ctx.add_actor("pierre", "sbrimbrulonKnight", "1", {"kind": "idle", "face": "player"})),
		S.say("sbrimbrulon", "IF WE STAY TOGETHER, WE SAIL TOGETHER, AND NOBODY SAILS THIRSTY. WATER SKINS FROM THE SPRINGS, LITTLE ONE, AND BISCUIT FROM THE TOWN."),
		S.say("voice", "JACK IS PLAYING DICE FOR THE SHIPS' BISCUIT, WATSON IS MINDING THE STORES IN HIS OWN WAY, AND THE ISLAND'S DOGS HAVE FOUND THE OVENS."),
		Errand.errand({
			"objective": "FILL THE SHIPS: WATER AND BISCUIT",
			"counter": "STORES",
			"seed": 63,
			"kit": "seal",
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
		S.say("sbrimbrulon", "THE SHIPS ARE FULL, LITTLE ONE. NOBODY WILL SAY WE SAILED HUNGRY."),
		S.card("THE EVE OF PENTECOST", "THE FLEET SAILS FOR CONSTANTINOPLE", {"color": C.cyan, "seconds": 2.2}),
		S.say("zampano", "THERE WERE LORDS ON THEIR KNEES, AND I WAS TALLER THAN THEM FOR A MINUTE.", {"remembered": true}),
	]
