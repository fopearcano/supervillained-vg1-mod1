## Port of src/content/campaign/chapters/ch1.ts
## Level 1 — The Greenzone (reality). Zampanò walks home through a neighborhood where every other dog can walk straight
## to the water bowl. Nothing in this level is a dream: it plants what the dream will use (the bucket that will be a
## helmet, the bowl's clang that will be a harbor bell, the gates that will be walls, the knight's lessons of the
## Professor's lecture, Santina's ball) and ends when he falls asleep in his dog bed under the Professor's desk
## (docs/STORY.md).
##
## Godot (godot/CLAUDE.md, "The story engine"): `CH1` is a CampaignTypes.ChapterDef made by `_chapter()`; each
## sub-level's SubLevelDef is made just before its script (`_sub_1_N()`, then `script_1_N()`), so the text stays in
## the TS's order (the literals check reads this file's string literals in order). The steps are made through `S`
## (the factories) and the helpers (Helpers, BandSteps); run-time calls stay on their modules (HeadGearSteps). The
## `let`s the TS's closures share are a Dictionary per script (`sc`), which the lambdas capture (godot/CLAUDE.md, rule
## 7). A walk hook takes the walk's parameters (`onAction` (ctx, w), `onUpdate` (ctx, w, dt), `pilot` (ctx, w, p));
## a branch's condition takes the state.
class_name Ch1
extends RefCounted

const C := Config.C


## Heads popping up along the fences to watch (Jack calls them).
static func heads(ctx: StoryScene) -> void:
	ctx.add_actor("h1", "crowdA", "3", {"kind": "idle", "face": "player"})
	ctx.add_actor("h2", "crowdB", "4", {"kind": "idle", "face": "player"})
	for n: String in ["h1", "h2"]:
		ctx.actor(n).emote("bark")


static var CH1: CampaignTypes.ChapterDef = Ch1._chapter()


static func _chapter() -> CampaignTypes.ChapterDef:
	var ch: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	ch.number = 1
	ch.title = Titles.CHAPTER_TITLES[0]
	ch.menu_title = "The Greenzone"
	ch.intro = "ZAMPANO IS A SMALL WHITE DOG IN A NEIGHBOURHOOD WHERE EVERY OTHER DOG WALKS STRAIGHT TO THE WATER BOWL. HE GOES THE LONG WAY ROUND."
	ch.cast = "EVERYONE AS THEMSELVES"
	ch.theme = "greenzone"
	ch.music = "greenzone"
	ch.professor = {
		"text": "CLARI, YOU UNDERSTAND, WAS A SMALL KNIGHT FROM PICARDY. HE HEARD MOST THINGS AFTER OTHER PEOPLE HAD DECIDED THEM, AND WROTE THEM DOWN AS IF HE HAD BEEN IN THE ROOM.",
	}
	ch.sub_levels = [Ch1._sub_1_0(), Ch1._sub_1_1(), Ch1._sub_1_2(), Ch1._sub_1_3(), Ch1._sub_1_4(), Ch1._sub_1_5()]
	return ch


static func _sub_1_0() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"1.0",
		"The Green Zone",
		"ZAMPANO IS A SMALL WHITE DOG IN A NEIGHBOURHOOD WHERE EVERY OTHER DOG WALKS STRAIGHT TO THE WATER BOWL. HE GOES THE LONG WAY ROUND. TODAY, A WALK IN THE PARK: EAT THE TREATS BEFORE HUNGER WINS, PEE CLEAN WHAT THE POOPS SPOIL, CATCH CATS FOR COINS, AND DO NOT LOOK AT THE BALLS. WHEN BAGNASKIZ THE PUG COMES TO FOUL THE ZONE, BARK HIM OFF.",
		"SPEC: THE GREEN ZONE (FROM THE VIDEO). BOARD: THE GREENZONE, BAGNASKIZ THE BULLY. REALITY.",
		Ch1.script_1_0,
		1)


static func script_1_0() -> Array[Step]:
	return []


static func _sub_1_1() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"1.1",
		"A bucket on his head",
		"HE DOZES OFF ON THE LAWN AFTER THE WALK, AND WAKES IN THE DARK: SOMEBODY HAS DROPPED A CHILD'S SAND BUCKET OVER HIS HEAD. THE IVY GATE AND HOME ARE SOMEWHERE AHEAD. KEEP WALKING AND THE BUCKET RIDES UP; STOP OR BARK, AND IT SLIDES DOWN OVER HIS EYES. THE WHOLE LANE IS WATCHING. KEEP YOUR HEAD UP.",
		"ORIGINAL GREENZONE SCENE, REWORKED FROM THE OLD PREMATURE JERUSALEM DREAM: CONFUSIONE'S SLAP (BOARD PHOTOS, 16 NOVEMBER). THE BUCKET PLANTS THE HELMET OF 2.1. THE BUCKET'S BWOOF (THE ONE-DOG BAND'S ECHO BUCKET) IS ADAPTATION.",
		Ch1.script_1_1)


static func script_1_1() -> Array[Step]:
	return [
		# On the park's lawn by the children's sandpit, below the lane: the ivy gate is a long walk up.
		S.stage("neighborhood", [{"name": "watson", "who": "watson", "at": SvProjection.Vec2.new(4.5, 19.4), "face": "NW"}],
			{"skin": "plain", "at": SvProjection.Vec2.new(3.5, 18.5), "face": "E"}),
		# Keep the original creation point (before the card) for deterministic entity order. The
		# walk goal below asks for the same key and StoryStage deduplicates it.
		S.call_fn(func(ctx: StoryScene) -> void: ctx.ensure_exit_landmark({"style": "ivy", "orientation": "NE"}, ctx.marker("6"))),
		S.card("", "AFTER THE WALK, ON THE LAWN, HE DOZES OFF...", {"color": C.green, "seconds": 1.8, "dim": 0.9}),
		S.sound("hit"),
		S.shake(3),
		S.call_fn(func(ctx: StoryScene) -> void:
			# The bucket lands on his head, right down over his eyes.
			HeadGearSteps.put_on_head_gear(ctx, "bucket")
			ctx.visor = Config.STORY.VISOR.MAX),
		S.card("CLONK", "SOMETHING HAS COME DOWN OVER HIS HEAD", {"color": C.yellow, "seconds": 1.6, "dim": 0.2}),
		S.say("watson", "OOPS, MAN. THE KIDS LEFT THEIR SAND BUCKET. IT SUITS YOU."),
		S.walk({
			"objective": "WALK HOME TO THE IVY GATE. KEEP YOUR HEAD UP",
			"goal": {"reach": "6", "label": "THE IVY GATE", "landmark": {"style": "ivy", "orientation": "NE"}},
			"noRun": true,
			"action": "BARK",
			"onAction": func(ctx: StoryScene, w: WalkStep.WalkState) -> void:
				# Every bark in here is the bucket's: hollow and low, never an ordinary bark under it.
				# The first is heard cleanly (the music lowered) and joins the One-Dog Band.
				ctx.player.start_action("bark", 0.3)
				BandSteps.play_instrument(ctx, "echo-bucket")
				ctx.say("BWOOF! (IT ECHOES INSIDE THE BUCKET.)", SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy))
				if not w.data.get("bwoof", false):
					w.data["bwoof"] = true
					ctx.hush_music()
				BandSteps.discover_instrument(ctx, "echo-bucket")
				w.data["bow"] = 0.8,
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				# The bucket slips down whenever he lowers his head: standing still or barking.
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
				if not w.data.get("told", false) and w.time > 0.6:
					w.data["told"] = true
					ctx.notice("WALK ON TO PUSH THE BUCKET UP. STOP AND IT SLIDES DOWN", C.cyan),
		}),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.add_actor("conf", "confusione", SvProjection.Vec2.new(ctx.player.gx + 2.6, ctx.player.gy - 1.4), {"kind": "goto", "to": SvProjection.Vec2.new(ctx.player.gx + 0.6, ctx.player.gy - 0.3), "speed": 8, "run": true})),
		S.card("", "A PAW COMES IN FROM OUTSIDE THE FRAME", {"color": C.green, "seconds": 0.9, "dim": 0}),
		S.sound("hurt"),
		S.flash(),
		S.shake(8),
		S.call_fn(func(ctx: StoryScene) -> void:
			# Slapped off: it tumbles away from the paw across the lane and lies there.
			ctx.visor = 0
			var paw: Actor = ctx.actor("conf")
			HeadGearSteps.take_off_head_gear(ctx, "knock", SvProjection.Vec2.new(paw.gx, paw.gy))),
		S.card("SLAP!", "THE BUCKET ROLLS AWAY ACROSS THE LANE", {"color": C.red, "seconds": 1.4, "dim": 0.2}),
		S.say("confusione", "YOU WERE WALKING INTO THE HEDGE WITH A BUCKET ON. THE WHOLE LANE SAW."),
		S.say("zampano", "I WAS KEEPING MY HEAD UP."),
		S.say("confusione", "THE GATE IS RIGHT HERE. IT IS ALWAYS RIGHT HERE. GO HOME."),
		# Home through the ivy gate: up to the gap, then under the arch to the lane beyond.
		S.move("zampano", SvProjection.Vec2.new(12.5, 7.4)),
		S.move("zampano", SvProjection.Vec2.new(12.5, 5.4)),
		S.say("zampano", "THERE WAS A BUCKET, AND IT FELT LIKE A HELMET.", {"remembered": true}),
	]


static func _sub_1_2() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"1.2",
		"What a knight is made of",
		"PROFESSOR ALEX BEARDER, HIS FATHER, IS A MEDIEVAL HISTORIAN, AND HE IS REHEARSING A LECTURE: BEFORE THE FOURTH CRUSADE, WHAT WAS A KNIGHT? UNDER THE DESK, ZAMPANO TAKES EVERY WORD PERSONALLY. FIVE LESSONS, FIVE SMALL TESTS: A DARK CORNER, A RACE TO THE DESK, A BISCUIT TOO HIGH, A DOG IN THE GLASS. THE FIFTH IS WAITING OUTSIDE BETWEEN TWO GARDEN GATES, AND IT IS JACK.",
		"ADAPTATION. THE PROFESSOR'S LECTURE IS ORIGINAL WRITING AFTER EPISODES A. BARBERO TELLS IN HIS LECTURE ON THE FOURTH CRUSADE (THE REPOSITORY TRANSCRIPT; PARAPHRASE, NOT QUOTATION): NOBODY SO BRAVE THAT HIS FLESH DID NOT TREMBLE (VILLEHARDOUIN, AS BARBERO READS HIM); THE OLD BLIND DOGE'S GREAT HEART, PUT ASHORE FIRST; THE COUNT OF FLANDERS' COUNSELLORS ASKING WHETHER IT WAS PRUDENT, AND HIS RETURN FOR SHAME; CLARI A POOR KNIGHT, NOT ONE OF THE RICH MEN; HONOUR AND SHAME AS REAL FORCES, AND KNIGHTLY VANITY. THE LESSONS PLANT 7.3 (AT A WALK, NOT TURNING BACK). SELF-RESPECT AS A KNIGHTLY VALUE IS THE GAME'S READING, NOT BARBERO'S.",
		Ch1.script_1_2)


static func script_1_2() -> Array[Step]:
	const L := Config.STORY.LESSONS
	var sc: Dictionary = {"echoes": 0, "open": false, "bumps": 0, "turnedBack": false, "lostRace": false}
	# Jack in the gap between the two garden gates (he stands at marker '2', 7.5 3.5).
	var jack_gate: Callable = Helpers.block_gap({"x0": 6.55, "x1": 8.45, "y0": 2, "y1": 5})
	var let_through: Callable = func(ctx: StoryScene) -> void:
		if sc["open"]:
			return
		sc["open"] = true
		ctx.say("CREAK...", SvProjection.Vec2.new(1.5, 1.5), "#f0d8a0")
	var DESK: SvProjection.Vec2 = SvProjection.Vec2.new(4.5, 3.6)
	var CORNER: SvProjection.Vec2 = SvProjection.Vec2.new(3.5, 12.4)
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("study", {"skin": "plain", "at": "S", "face": "NW"})
			ctx.add_actor("prof", "professor", SvProjection.Vec2.new(ctx.marker("S").x - 0.8, ctx.marker("S").y - 0.6), {"kind": "idle", "face": "player"})
			ctx.add_actor("conf", "confusione", "5", {"kind": "idle", "face": "player"})),
		S.say("professor", "NOW. BEFORE THE FOURTH CRUSADE: WHAT WAS A KNIGHT? NOT WHAT YOU THINK. AGAIN, FROM THE TOP."),
		Helpers.follow_leader({
			"objective": "FOLLOW YOUR FATHER INTO THE STUDY",
			"leader": "prof",
			"path": ["3", "7"],
			"speed": 1.4,
			"onReach": func(ctx: StoryScene, k: int) -> void:
				var lines: Array[String] = ["A KNIGHT, YOU UNDERSTAND, FOUGHT ON A HORSE, AND EXPECTED TO BE PAID FOR IT.", "AND HE HAD IDEAS ABOUT HIMSELF. THE IDEAS ARE THE INTERESTING PART."]
				ctx.say_over(ctx.actor("prof"), lines[k % lines.size()], "#f0d8a0"),
		}),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("prof").set_behavior({"kind": "idle", "face": "player"})),

		# I. Courage: going on, afraid (at a walk: no charging, no turning back).
		S.card("I. COURAGE", "", {"color": C.yellow, "seconds": 1.2}),
		S.prof("BEFORE THE WALLS OF CONSTANTINOPLE, NOBODY WAS SO BRAVE THAT HE DID NOT TREMBLE. COURAGE WAS NOT HAVING NO FEAR. IT WAS GOING ON WITH IT. AT A WALK. NOT CHARGING LIKE A FOOL."),
		S.say("confusione", "SOMETHING IS MOVING IN THE DARK CORNER, BEHIND THE ARMCHAIR. GO AND SEE, SIR KNIGHT."),
		S.walk({
			"objective": "GO TO THE DARK CORNER. TREMBLE IF YOU MUST. DO NOT STOP, DO NOT CHARGE",
			"goal": {"reach": CORNER, "label": "THE DARK CORNER"},
			"pace": {"pressure": L.FEAR, "broken": {"title": "HE RAN BACK", "text": "GO ON AFRAID: NO STOPPING, NO CHARGING, NO TURNING BACK"}},
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				var t: float = float(w.data.get("creak", L.CREAK_EVERY)) - dt
				w.data["creak"] = t
				if t <= 0:
					w.data["creak"] = L.CREAK_EVERY
					ctx.say("CREAK.", CORNER, "#9aa4c0")
					ctx.shake(1.5),
		}),
		S.card("", "IT IS ONE OF THE PROFESSOR'S SLIPPERS.", {"color": "#f0d8a0", "seconds": 1.8}),
		S.say("zampano", "I TREMBLED ALL THE WAY. I WENT ANYWAY."),
		S.fx({"shard": "COURAGE: GO ON, EVEN TREMBLING", "supervillained": L.GAIN}),

		# II. Bravery: a great heart in an old blind body, first ashore.
		S.card("II. A GREAT HEART", "", {"color": C.yellow, "seconds": 1.2}),
		S.prof("THE DOGE OF VENICE WAS OLD AND BLIND. HE COULD HAVE STAYED AT HOME. HE TOOK THE CROSS, AND AT THE ASSAULT HE HAD HIMSELF PUT ASHORE FIRST, WITH THE BANNER. THE CHRONICLER CALLS IT A GREAT HEART."),
		S.say("confusione", "A GREAT HEART, IN THAT LITTLE BODY? RACE YOU TO THE DESK. FIRST ASHORE."),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("conf").set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(DESK.x + 0.9, DESK.y + 0.4), "speed": L.RACE_SPEED, "run": true})),
		S.walk({
			"objective": "FIRST TO THE DESK!",
			"goal": {"reach": DESK, "label": "THE DESK"},
			"onUpdate": func(ctx: StoryScene, _w: WalkStep.WalkState, _dt: float) -> void:
				var c: Actor = ctx.actor("conf")
				if JsMath.hypot(c.gx - DESK.x - 0.9, c.gy - DESK.y - 0.4) < 0.4:
					sc["lostRace"] = true,
		}),
		# First ashore: the whole lesson; second, a little of it.
		S.call_fn(func(ctx: StoryScene) -> void: ctx.apply({"shard": "A GREAT HEART: SIZE DOES NOT COUNT", "supervillained": 1.0 if sc["lostRace"] else L.GAIN})),
		S.branch(
			func(_s: Dictionary) -> bool: return not sc["lostRace"],
			[S.say("confusione", "ASHORE FIRST. WELL. THE HEART WAS BIGGER THAN THE LEGS.")],
			[S.say("confusione", "SECOND ASHORE. STILL ASHORE. THE DOGE WOULD HAVE WAITED FOR YOU.")],
		),

		# III. Wisdom: is it prudent? Counsel before glory.
		S.card("III. WISDOM", "", {"color": C.yellow, "seconds": 1.2}),
		S.prof("WHEN THE EMPEROR CAME OUT AGAINST THEM, THE COUNT OF FLANDERS' COUNSELLORS ASKED HIM: IS IT PRUDENT TO GO AND MEET HIM? A KNIGHT TOOK COUNSEL BEFORE HE CHARGED, AND THEN HE STILL HAD TO CHOOSE. GLORY WAS NOT THE ONLY THING."),
		S.say("confusione", "(ON THE DESK) HALF A BISCUIT UP HERE. A REAL KNIGHT WOULD JUST JUMP."),
		S.ask("confusione", "WELL, SIR KNIGHT?", [
			{
				"label": "(JUMP FOR IT. GLORY!)",
				"then": [S.sound("hurt"), S.shake(4), S.say("voice", "THE DESK IS VERY HIGH. HE IS VERY SMALL. HE LANDS ON HIS BACK."), S.say("confusione", "GLORY. MM.")],
			},
			{
				"label": "(LOOK FIRST. IS IT PRUDENT?)",
				"effects": {"supervillained": L.GAIN},
				"then": [S.say("voice", "HE LOOKS. THE CHAIR IS A STEP. CHAIR, THEN DESK, THEN BISCUIT."), S.say("confusione", "HUH. A KNIGHT WHO THINKS.")],
			},
			{
				"label": "COUNSEL, PLEASE: PUSH IT DOWN TO ME.",
				"effects": {"supervillained": L.GAIN, "sentiment": 2.0},
				"then": [S.say("confusione", "(HE PUSHES IT OFF THE EDGE.) COUNSEL. HOW MEDIEVAL.")],
			},
		]),
		S.fx({"shard": "WISDOM: ASK IF IT IS PRUDENT"}),

		# IV. Self-respect: the poor knight is still a knight (the game's reading).
		S.card("IV. A POOR KNIGHT", "", {"color": C.yellow, "seconds": 1.2}),
		S.prof("CLARI WAS A POOR KNIGHT, YOU UNDERSTAND. NOT ONE OF THE RICH MEN, WHO KEPT THE GOLD. AND STILL HE CALLED HIMSELF A KNIGHT, AND HE WROTE THE STORY HIMSELF, AS HE SAW IT."),
		S.walk({"objective": "LOOK IN THE GLASS OF THE BOOKCASE", "goal": {"reach": "2", "label": "THE GLASS"}}),
		S.face("zampano", "N"),
		S.say("voice", "IN THE GLASS: A SMALL WHITE DOG. VERY SMALL. QUITE WHITE. ONE EAR INSIDE OUT."),
		S.ask("voice", "WHAT DOES HE SEE?", [
			{
				"label": "(STAND UP STRAIGHT. SMALL, AND A KNIGHT.)",
				"effects": {"supervillained": L.GAIN, "sentiment": 2.0},
				"then": [S.say("zampano", "(HE STANDS UP STRAIGHT. SO DOES THE DOG IN THE GLASS.) GOOD DOG.")],
			},
			{
				"label": "(LOOK AWAY. TOO SMALL FOR ALL THAT.)",
				"then": [S.say("confusione", "THE POOR KNIGHT WROTE THE WHOLE BOOK, SMALL ONE. NOBODY GAVE HIM PERMISSION.")],
			},
		]),
		S.fx({"shard": "SELF-RESPECT: A POOR KNIGHT IS STILL A KNIGHT"}),

		# V. Honour: shame of turning back (and vanity). Put to the test at Jack's gate.
		S.card("V. HONOUR", "", {"color": C.yellow, "seconds": 1.2}),
		S.prof("AND HONOUR. THEY MINDED SHAME MORE THAN WOUNDS. WHEN THE COUNT OF FLANDERS TURNED BACK, THE OTHERS CALLED IT SHAMEFUL, AND HE CAME BACK, FOR SHAME. VAIN, TOO: THEY THOUGHT THEY WERE VERY HANDSOME."),
		S.say("professor", "DREAMS ARE FURNISHED WITH DAILY LIFE, YOU KNOW. A SAILOR DREAMS ROPES; A COMMUTER DREAMS TRAINS AND SUITCASES."),
		S.say("zampano", "AND A DOG DREAMS LECTURES.", {"remembered": true}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("neighborhood", {"skin": "plain", "at": "S", "face": "NE"})
			ctx.add_actor("jack", "jack", "2", {"kind": "idle", "face": "W"})
			ctx.add_actor("d1", "crowdC", SvProjection.Vec2.new(4.5, 3.5), {"kind": "goto", "to": SvProjection.Vec2.new(11.5, 3.5), "speed": 2})),
		S.card("OUTSIDE", "TWO GARDEN GATES, AND JACK IN BETWEEN", {"color": C.green, "seconds": 1.8}),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("jack").set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(8.5, 4.5), "speed": 3})),
		S.say("jack", "GO ON, GO ON. EVERYBODY PASSES. (THE OTHER DOG TROTS THROUGH.)"),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("jack").set_behavior({"kind": "goto", "to": ctx.marker("2"), "speed": 3})),
		S.wait(0.6),
		S.say("jack", "EVERYBODY EXCEPT YOU."),
		S.walk({
			"objective": "GET THROUGH THE GARDEN GATES TO THE BOWL. DO NOT TURN BACK",
			"goal": {"reach": "1", "label": "THE BOWL"},
			"pilot": func(ctx: StoryScene, _w: WalkStep.WalkState, _p: Autopilot) -> Variant: return null if sc["open"] else {"target": SvProjection.Vec2.new(6.2, 3.5), "act": Helpers.dist_to(ctx, SvProjection.Vec2.new(6.2, 3.5)) < 1.2, "hold": true},
			"onAction": func(ctx: StoryScene, _w: WalkStep.WalkState) -> void:
				Helpers.bark(ctx, "WOOF!")
				if sc["open"] or Helpers.dist_to(ctx, ctx.marker("2")) > 3:
					return
				sc["echoes"] += 1
				var j: Actor = ctx.actor("jack")
				ctx.say("WOOF!" if sc["echoes"] == 1 else ("WOOF! WOOF!" if sc["echoes"] == 2 else '"WOOF," HE SAYS. "WOOF!"'), SvProjection.Vec2.new(j.gx, j.gy), "#f0b060")
				j.emote("bark")
				if sc["echoes"] == 2:
					Ch1.heads(ctx)
				if sc["echoes"] >= 3:
					let_through.call(ctx),
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, _dt: float) -> void:
				# The window creaked: Jack steps aside (below), then the way to the bowl is free.
				if sc["open"]:
					w.complete = true
					return
				# Honour: walking away from the gate would be the count of Flanders turning back.
				if not sc["turnedBack"] and ctx.player.gx < ctx.marker("S").x - 0.2:
					sc["turnedBack"] = true
					ctx.notice("TURN BACK? THE COUNT OF FLANDERS CAME BACK, FOR SHAME", C.orange)
				if not jack_gate.call(ctx):
					return
				sc["bumps"] += 1
				ctx.say("NOPE!", ctx.marker("2"), "#f0b060")
				ctx.actor("jack").emote("bark")
				if sc["bumps"] == 3 or sc["bumps"] == 8:
					ctx.notice("JACK WILL NOT MOVE. BARK?", C.orange)
				# Nobody stays stuck: pushing long enough gets him through too.
				if sc["bumps"] >= 14:
					let_through.call(ctx),
		}),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("jack").set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(8.5, 4.5), "speed": 2.5})),
		S.say("jack", "(A CREAK FROM THE PROFESSOR'S WINDOW. HE STEPS ASIDE.) I WAS LEAVING ANYWAY."),
		S.fx({"shard": "HONOUR: DO NOT TURN BACK", "supervillained": L.GAIN}),
		S.walk({
			"objective": "GO THROUGH TO THE BOWL",
			"goal": {"reach": "1", "label": "THE BOWL"},
		}),
		S.say("zampano", "THERE WAS A GATE, AND IT WAS A CHIHUAHUA.", {"remembered": true}),
	]


static func _sub_1_3() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"1.3",
		"The toll at the bowl",
		"THE WATER BOWL ON THE COMMON LAWN IS EVERYBODY'S. BAGNASKIZ THE PUG DECIDES WHO EVERYBODY IS. FOR ZAMPANO THERE IS A TOLL: A PAW, AND THE USUAL APOLOGY, WITH JACK TO CALL THE FENCES TO WATCH AND WATSON TO MIND THE BOWL. PAY IT, OR FIND ANOTHER WAY HOME.",
		"ORIGINAL GREENZONE SCENE: BAGNASKIZ'S CHARACTER CARD (BOARD, 11:52:06). THE BOWL'S CLANG BECOMES THE HARBOR BELL OF VENICE; THE BOWL ALWAYS ONE STEP AWAY, THE FLEET BOUGHT ON CREDIT.",
		Ch1.script_1_3)


## 1.3's escape: the treats the scene reserves for the walk that lays the stage (the walk option `treatArcs`,
## story/walk/forage.gd; ADAPTATION): three at the hedge mouth, then the lane forks at the corner of the lower lawn: the
## quick inside bend along the path (five) or the outer sweep through the south opening and back up the far side (seven),
## both rejoining at the far gap (two). Sixteen of the stage's twenty; the rest lie where the stage's own placement puts them.
static var BOWL_ARCS: Array[SvProjection.Vec2] = Ch1._bowl_arcs()


static func _bowl_arcs() -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for xy: Array in [
			[12.5, 5.0], [12.5, 6.2], [12.5, 7.4],
			[13.6, 10.4], [14.8, 10.5], [16.2, 10.5], [17.6, 10.5], [19.0, 10.2],
			[20.5, 8.8], [20.5, 7.6],
			[13.9, 11.5], [14.5, 12.5], [15.7, 13.5], [17.6, 13.6], [19.6, 13.6], [21.3, 12.8], [21.4, 11.4]]:
		out.append(SvProjection.Vec2.new(float(xy[0]), float(xy[1])))
	return out


## The optional exchange at the bowl, only on a deliberate return to Bagnaskiz (the walk's `onPerform`): the old paw
## question with both answers and their effects.
static func _paw_ask() -> Step:
	return S.ask("bagnaskiz", "THE PAW, ZAMPANO.", [
		{
			"label": "(OFFER THE PAW) PARDON.",
			"effects": {"supervillained": -3.0, "flags": {"pawOffered": true}},
			"then": [S.say("bagnaskiz", "AND THE OTHER ONE.")],
		},
		{"label": "(LOOK PAST HIM AT THE WATER)", "then": [S.say("bagnaskiz", "THE WATER IS NOT LOOKING AT YOU.")]},
	])


static func script_1_3() -> Array[Step]:
	# `paw`: the optional exchange's guards. `sb`: Sbrimbrulon's trot off past the east gate (0 none, 1 to the gate, 2 beyond).
	var sc: Dictionary = {"bowl": null, "cutOff": 0, "sb": 0,
		"paw": {"left": false, "near": 0.0, "armed": false, "armedAt": 0.0, "answered": false}}
	# The second garden gate on the lane, where Jack cuts him off.
	var cut_gate: Callable = Helpers.block_gap({"x0": 17.4, "x1": 18.9, "y0": 2, "y1": 5})
	# The toll's stand (combat.gd: 0.6 tiles toward the top of the screen from the store), the bowl as it starts,
	# where Watson drags it and where Sbrimbrulon sips (the far side of it).
	var lean: float = Config.COMBAT.TOLL.STAND / JsMath.SQRT2
	var rim: SvProjection.Vec2 = SvProjection.Vec2.new(13.5, 3.5)
	var stand: SvProjection.Vec2 = SvProjection.Vec2.new(rim.x - lean, rim.y - lean)
	var dragged: SvProjection.Vec2 = SvProjection.Vec2.new(14.6, 2.4)
	var sip_at: SvProjection.Vec2 = SvProjection.Vec2.new(rim.x + lean, rim.y + lean)
	# Sbrimbrulon, after the bowl is taken from him: along the lane, through the east gate, out of the scene.
	var sbrim_off: Callable = func(ctx: StoryScene) -> void:
		var sb: Actor = ctx.actor("sbrim") if ctx.actors.has("sbrim") else null
		if sb == null or sc["sb"] == 0:
			return
		if sc["sb"] == 1 and sb.arrived:
			sc["sb"] = 2
			sb.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(21.2, 3.7), "speed": 2.6})
		elif sc["sb"] == 2 and sb.arrived:
			sc["sb"] = 3
			ctx.remove_actor("sbrim")
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("neighborhood", {"skin": "plain", "at": SvProjection.Vec2.new(10.5, 3.5), "face": "E"})
			sc["bowl"] = Helpers.place_object(ctx, "bowl", "1")
			ctx.add_actor("bag", "bagnaskiz", SvProjection.Vec2.new(13.5, 2.6), {"kind": "idle", "face": "S"})
			ctx.add_actor("sbrim", "sbrimbrulon", sip_at, {"kind": "idle", "face": "N"})
			ctx.add_actor("jack", "jack", SvProjection.Vec2.new(16.5, 4.5), {"kind": "idle", "face": "player"})
			ctx.add_actor("watson", "watson", SvProjection.Vec2.new(15.3, 2.6), {"kind": "idle", "face": "W"})),
		# The prank: another dog drinks, the pug covers the water, the gang springs out. Nothing here waits for a tap.
		S.walk({
			"objective": "REACH THE WATER BOWL.",
			"goal": {"reach": SvProjection.Vec2.new(12.7, 3.5), "label": "THE WATER BOWL"},
			"forage": false,
			"doneWhen": func(_ctx: StoryScene, w: WalkStep.WalkState) -> bool: return bool(w.data.get("over", false)),
			"pilot": func(ctx: StoryScene, w: WalkStep.WalkState, _p: Autopilot) -> Variant:
				if w.data.get("phase", "approach") == "fright":
					# Bark back.
					return {"target": SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy), "act": true}
				return {"target": SvProjection.Vec2.new(12.7, 3.5)},
			"onBlow": func(ctx: StoryScene, w: WalkStep.WalkState, kind: String) -> void:
				# A bark in the fright cuts it short and the gang recoils; a bark before or after is only a bark.
				if kind != "bark" or w.data.get("phase", "approach") != "fright" or w.data.get("barked", false):
					return
				w.data["barked"] = true
				var p: Zampano = ctx.player
				for n: String in ["jack", "watson", "bag"]:
					var a: Actor = ctx.actor(n)
					a.emote("hurt", 0.5)
					a.knock(JsMath.sign(a.gx - p.gx) * 4.0, JsMath.sign(a.gy - p.gy) * 4.0)
				if float(w.time) - float(w.data["t1"]) > 1.0:
					ctx.say("YIP!", SvProjection.Vec2.new(ctx.actor("jack").gx, ctx.actor("jack").gy), "#f0b060"),
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				var p: Zampano = ctx.player
				var bag: Actor = ctx.actor("bag")
				var jack: Actor = ctx.actor("jack")
				var watson: Actor = ctx.actor("watson")
				var bowl: PropEntity = sc["bowl"]
				var phase: String = w.data.get("phase", "approach")
				sbrim_off.call(ctx)
				if phase == "approach":
					# Sbrimbrulon sips, as long as it takes; the pug says his invitation once.
					var sb: Actor = ctx.actor("sbrim")
					w.data["sipT"] = float(w.data.get("sipT", 0.0)) - dt
					if float(w.data["sipT"]) <= 0.0:
						w.data["sipT"] = 1.6
						sb.face("N")
						sb.play_action("eat", 1.4)
						ctx.game.audio.play("drink", {"volume": 0.7})
					if not w.data.get("invited", false) and w.time > 0.3:
						w.data["invited"] = true
						ctx.say("DRINK, SBRIMBRULON. TAKE YOUR TIME.", SvProjection.Vec2.new(bag.gx, bag.gy), "#f0b060")
					# He comes up to the water (once the invitation has had its moment): the pug covers it.
					if w.time >= 2.2 and Helpers.dist_to(ctx, rim) < 2.6:
						w.data["phase"] = "cover"
						w.data["t0"] = w.time
						var sb2: Actor = ctx.actor("sbrim")
						sb2.end_action()
						sb2.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(18.5, 3.5), "speed": 2.6})
						sc["sb"] = 1
						bag.set_behavior({"kind": "goto", "to": stand, "speed": 3.4})
				elif phase == "cover":
					var d0: float = w.time - float(w.data["t0"])
					if d0 >= 0.4 and not w.data.get("covered", false):
						# The same pose as the toll in the dream: at the store's stand, turned to it, the paw down.
						w.data["covered"] = true
						bag.set_grid_position(stand.x, stand.y)
						bag.set_behavior({"kind": "idle", "face": "S"})
						bag.play_action("eat", 1.4)
						ctx.say("YOU KNOW THE TOLL.", SvProjection.Vec2.new(stand.x, stand.y), "#f0b060")
					if d0 >= 1.8:
						w.data["phase"] = "fright"
						w.data["t1"] = w.time
						p.face(SvProjection.dir_from_grid_vector(stand.x - p.gx, stand.y - p.gy, p.facing))
						p.start_action("scared", Config.AMBUSH.SCARE_TIME)
						ctx.game.audio.play("hurt")
						ctx.shake(2.0)
						bag.emote("bark", 0.6)
						jack.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(14.4, 4.3), "speed": 7.0, "run": true})
				elif phase == "fright":
					var d1: float = w.time - float(w.data["t1"])
					if d1 >= 0.3 and not w.data.get("cued", false) and not w.data.get("barked", false):
						w.data["cued"] = true
						ctx.notice("BARK BACK!", Config.C.cyan)
					# Watson drags the rim out of reach, once: the hit, the slide, the CLONG.
					if d1 >= 0.55 and not w.data.get("shoved", false):
						w.data["shoved"] = true
						ctx.game.audio.play("hit")
						watson.face_toward(rim.x, rim.y)
						watson.emote("bark", 0.5)
					if d1 >= 0.55 and d1 < 0.85 and bowl != null:
						var k: float = (d1 - 0.55) / 0.3
						bowl.set_grid_position(rim.x + (dragged.x - rim.x) * k, rim.y + (dragged.y - rim.y) * k)
					if d1 >= 0.85 and not w.data.get("clonged", false):
						w.data["clonged"] = true
						if bowl != null:
							bowl.set_grid_position(dragged.x, dragged.y)
						ctx.say("CLONG.", SvProjection.Vec2.new(dragged.x, dragged.y), "#c8d0ff")
					# Jack laughs once the CLONG has been read, unless the bark has chased him.
					if d1 >= 1.3 and not w.data.get("laughed", false) and not w.data.get("barked", false):
						w.data["laughed"] = true
						ctx.say("HA! HE JUMPED!", SvProjection.Vec2.new(jack.gx, jack.gy), "#f0b060")
						jack.emote("bark", 0.6)
					# Over: he is free again (the fright ran out or the bark cut it) and the CLONG has sounded.
					if d1 >= 0.9 and p.state == "free" and w.data.get("clonged", false):
						w.data["phase"] = "over"
						w.data["over"] = true
						bag.set_behavior({"kind": "idle", "face": "player"})
						jack.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(18.5, 3.5), "speed": 3.5})
						watson.set_behavior({"kind": "idle", "face": "W"})
						w.complete = true,
		}),
		# The way home: Jack covers the straight road, so it is the hedge and the lower lawn. The treats show the turns.
		S.walk({
			"objective": "REACH SANTINA'S GATE.",
			"goal": {"reach": "8", "label": "SANTINA'S GATE"},
			"checkpoints": ["6"],
			"treatArcs": Ch1.BOWL_ARCS,
			"pilot": func(ctx: StoryScene, _w: WalkStep.WalkState, _p: Autopilot) -> Variant:
				# Through the hedge gap, along the lower lane, up through the far gap.
				var p: Zampano = ctx.player
				if p.gy < 7.2 and p.gx < 19:
					return {"target": SvProjection.Vec2.new(12.5, 7.8)}
				if p.gy >= 7.2 and p.gx < 19.8:
					return {"target": SvProjection.Vec2.new(20.5, 7.6)}
				return null,
			"onPerform": func(ctx: StoryScene, w: WalkStep.WalkState, mode: String) -> bool:
				# A deliberate return to the pug: left his side, back within reach for a moment, then a fresh press. Never
				# the press that was queued before, never a second time.
				var paw: Dictionary = sc["paw"]
				if mode != "scene" and mode != "bark":
					return false
				if not paw["armed"] or paw["answered"] or w.time - float(paw["armedAt"]) < 0.3:
					return false
				if Helpers.dist_to(ctx, SvProjection.Vec2.new(ctx.actor("bag").gx, ctx.actor("bag").gy)) > 2.0:
					return false
				paw["answered"] = true
				paw["armed"] = false
				ctx.player.face(SvProjection.dir_from_grid_vector(ctx.actor("bag").gx - ctx.player.gx,
					ctx.actor("bag").gy - ctx.player.gy, ctx.player.facing))
				ctx.interrupt([Ch1._paw_ask()] as Array[Step])
				return true,
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				var p: Zampano = ctx.player
				var bag: Actor = ctx.actor("bag")
				sbrim_off.call(ctx)
				# The optional exchange: arms only after he has left the pug and come back to stand by him.
				var paw: Dictionary = sc["paw"]
				var near: float = JsMath.hypot(bag.gx - p.gx, bag.gy - p.gy)
				if not paw["left"] and near > 3.4:
					paw["left"] = true
				if paw["left"] and not paw["answered"] and near < 1.8:
					paw["near"] = float(paw["near"]) + dt
				else:
					paw["near"] = 0.0
				if paw["left"] and not paw["armed"] and not paw["answered"] and float(paw["near"]) >= 0.5:
					paw["armed"] = true
					paw["armedAt"] = w.time
					ctx.notice("BAGNASKIZ WAITS. PRESS THE ROUND BUTTON TO FACE HIM" if ctx.game.input.using_touch
						else "BAGNASKIZ WAITS. PRESS J TO FACE HIM", Config.C.orange)
				elif paw["armed"] and near > 2.4:
					paw["armed"] = false
				# Jack cuts him off at the next opening on the direct path.
				if cut_gate.call(ctx):
					var jack: Actor = ctx.actor("jack")
					jack.set_grid_position(18.5, 3.5)
					jack.emote("bark")
					ctx.say("NOT THIS WAY, SIGNOR!", SvProjection.Vec2.new(18.5, 3.5), "#f0b060")
					var was: int = sc["cutOff"]
					sc["cutOff"] = was + 1
					if was == 0:
						ctx.notice("JACK CUTS HIM OFF. THE HEDGE IS ALWAYS OPEN", C.orange),
		}),
		# At the gate: the first bowl memory, shown and kept once, with no tap asked.
		S.fx({"flags": {"longWay": true}, "remembered": "THERE WAS A BOWL, AND IT WAS ALWAYS ONE STEP AWAY."}),
		S.card("", "THERE WAS A BOWL, AND IT WAS ALWAYS ONE STEP AWAY.", {"color": C.orange, "seconds": 2.6}),
	]


static func _sub_1_4() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"1.4",
		"Santina's ball",
		"AT SANTINA'S GATE, GOMONA (A POMERANIAN WHOSE DADDY BOUGHT HALF THE LANE) AND MENOMALE (HER THIN, HYSTERICAL SHADOW) ARE PLAYING KEEP-AWAY WITH SANTINA'S RED BALL. SANTINA BELIEVES IN NOTHING, SO SHE SAYS IT DOES NOT MATTER. BARK THE TWO OF THEM OFF, PICK UP THE BALL AND CARRY IT BACK TO HER GATE. IT IS ONLY A BALL.",
		"ORIGINAL GREENZONE SCENE (THE OWNER'S REWRITE OF THE OLD 1.4; GOMONA AND MENOMALE ARE NEW CHARACTERS). THE COURAGE OF 1.2 PUT TO THE TEST, AND THE DOG STRONGER THAN THE KNIGHT. HE BRINGS THE BALL BACK IN 8.4; THE WINDOW OF 7.3 REMEMBERS IT.",
		Ch1.script_1_4)


static func script_1_4() -> Array[Step]:
	var sc: Dictionary = {"ball": null}
	const B := Config.STORY.BULLIES
	# Barks still needed to send each bully running: Gomona stands her ground, Menomale panics.
	var left: Dictionary = {"gomona": B.GOMONA_BARKS, "menomale": B.MENOMALE_BARKS}
	var run_off: Callable = func(ctx: StoryScene, actor_name: String) -> void:
		var a: Actor = ctx.actor(actor_name)
		a.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(1.5, 3.5 if actor_name == "gomona" else 4.4), "speed": B.FLEE_SPEED, "run": true})
		ctx.say("THIS LANE IS NOT EVEN NICE!" if actor_name == "gomona" else "AAAH! I KNEW IT! I KNEW TODAY WAS THE DAY!", SvProjection.Vec2.new(a.gx, a.gy - 0.6), "#f16b8c" if actor_name == "gomona" else "#f1a58f")
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("neighborhood", {"skin": "plain", "at": SvProjection.Vec2.new(20.4, 3.5), "face": "W"})
			ctx.add_actor("santina", "santina", "9", {"kind": "idle", "face": "W"})
			ctx.add_actor("gomona", "gomona", SvProjection.Vec2.new(16.2, 3.4), {"kind": "wander", "speed": B.WANDER_SPEED, "center": SvProjection.Vec2.new(16.2, 3.5), "radius": 0.9})
			ctx.add_actor("menomale", "menomale", SvProjection.Vec2.new(15.2, 4.1), {"kind": "flail", "speed": B.WANDER_SPEED * 1.6, "center": SvProjection.Vec2.new(15.4, 3.8), "radius": 1.1})
			sc["ball"] = Helpers.place_object(ctx, "ball", SvProjection.Vec2.new(16.9, 3.7), 0xff4040)),
		S.card("SANTINA'S GATE", "SOMEBODY HAS HER BALL", {"color": C.hotPink, "seconds": 1.8}),
		S.say("gomona", "MINE NOW, FOUR-EYES. MY DADDY BOUGHT HALF THIS LANE. THE OTHER HALF IS SCARED OF ME."),
		S.say("menomale", "WE'RE SO MEAN. I HATE IT. I LOVE IT. GOMONA, AM I BEING MEAN ENOUGH?"),
		S.say("gomona", "BARELY, MENOMALE."),
		S.say("santina", "(BEHIND HER GATE, NOT LOOKING UP FROM HER BOOK) IT DOES NOT MATTER. A BALL IS A SPHERE ROLLING TOWARDS THE HEAT DEATH OF THE UNIVERSE."),
		S.say("santina", "HELLO, ZAMPANO. THEY TOOK MY BALL. NOTHING MEANS ANYTHING. IT WAS RED."),
		S.say("zampano", "(SHE SAYS IT DOES NOT MATTER. THEN IT HAS TO MATTER TO SOMEBODY ELSE. GO ON, EVEN TREMBLING.)"),
		S.walk({
			"objective": "BARK GOMONA AND MENOMALE AWAY FROM THE BALL",
			"action": "BARK",
			"pilot": func(ctx: StoryScene, _w: WalkStep.WalkState, _p: Autopilot) -> Variant:
				var p: Zampano = ctx.player
				var standing: Array = []
				for n: String in ["menomale", "gomona"]:
					if left[n] > 0:
						standing.append(ctx.actor(n))
				var by_distance: Callable = func(a: Actor, b: Actor) -> float: return JsMath.hypot(a.gx - p.gx, a.gy - p.gy) - JsMath.hypot(b.gx - p.gx, b.gy - p.gy)
				StableSort.sort(standing, by_distance)
				if standing.is_empty():
					return null
				var near: Actor = standing[0]
				return {"target": SvProjection.Vec2.new(near.gx, near.gy), "act": Helpers.dist_to(ctx, SvProjection.Vec2.new(near.gx, near.gy)) < B.RANGE * 0.8},
			"onAction": func(ctx: StoryScene, w: WalkStep.WalkState) -> void:
				Helpers.bark(ctx, "WOOF!")
				for actor_name: String in ["gomona", "menomale"]:
					if left[actor_name] <= 0:
						continue
					var a: Actor = ctx.actor(actor_name)
					if Helpers.dist_to(ctx, SvProjection.Vec2.new(a.gx, a.gy)) > B.RANGE:
						continue
					left[actor_name] -= 1
					a.emote("hurt", 0.5)
					if left[actor_name] <= 0:
						run_off.call(ctx, actor_name)
					else:
						ctx.say("TWICE? YOU WOULD NOT DARE A THIRD!" if left[actor_name] == 1 else "HOW DARE YOU! DO YOU KNOW WHO MY DADDY IS?", SvProjection.Vec2.new(a.gx, a.gy - 0.6), "#f16b8c")
				if left["gomona"] <= 0 and left["menomale"] <= 0:
					w.complete = true,
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, _dt: float) -> void:
				# Keep-away: the ball stays at Gomona's paws until she runs.
				if sc["ball"] != null and left["gomona"] > 0:
					var g: Actor = ctx.actor("gomona")
					(sc["ball"] as PropEntity).set_grid_position(g.gx + 0.45, g.gy + 0.25)
				if not w.data.get("told", false) and w.time > 0.8:
					w.data["told"] = true
					ctx.notice("GET CLOSE AND BARK. GOMONA NEEDS MORE THAN ONE", C.cyan),
		}),
		S.fx({"supervillained": B.COURAGE, "flags": {"bulliesRouted": true}}),
		S.call_fn(func(ctx: StoryScene) -> void:
			for n: String in ["gomona", "menomale"]:
				ctx.remove_actor(n)),
		# Gomona dropped it where she stood.
		S.call_fn(func(ctx: StoryScene) -> void:
			var ball: PropEntity = sc["ball"]
			var at: SvProjection.Vec2 = SvProjection.Vec2.new(ball.gx, ball.gy) if ball != null else SvProjection.Vec2.new(16.6, 3.7)
			ctx.insert([S.walk({"objective": "PICK UP SANTINA'S BALL", "goal": {"reach": at, "label": "THE BALL"}})] as Array[Step])),
		S.call_fn(func(ctx: StoryScene) -> void:
			if sc["ball"] != null:
				if ctx.world != null:
					ctx.world.remove_entity(sc["ball"])
				sc["ball"] = null
			ctx.game.audio.play("ball")),
		S.carry("SANTINA'S BALL"),
		S.walk({"objective": "BRING IT BACK TO SANTINA", "goal": {"reach": "8", "label": "SANTINA'S GATE"}}),
		S.face("zampano", "E"),
		S.say("santina", "OH. YOU GOT IT BACK. IT STILL MEANS NOTHING. BUT IT IS MY NOTHING."),
		S.say("santina", "YOU CAN PUT IT THROUGH THE BARS."),
		S.card("", "THE BALL IS RED. THE BALL IS ROUND. THE BALL IS IN HIS MOUTH.", {"color": C.hotPink, "seconds": 2}),
		S.shake(4),
		S.say("zampano", "SORRY! I CAN'T STOP IT!!"),
		S.move("zampano", SvProjection.Vec2.new(2.5, 3.5), 7.5, true),
		S.say("santina", "...OBVIOUSLY. EVERYTHING ROUND LEAVES."),
		S.fx({"flags": {"santinaBall": "ranOff"}}),
		S.say("zampano", "THERE WAS A BALL, AND IT WAS STRONGER THAN ME.", {"remembered": true}),
	]


static func _sub_1_5() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"1.5",
		"His own bed",
		"HOME AT LAST, WITH SANTINA'S BALL STILL IN HIS MOUTH AND THE WHOLE DAY IN HIS LEGS: THE WALK, THE BUCKET, THE BOWL, THE BULLIES. THE PROFESSOR IS STILL REHEARSING. FIND THE DOG BED UNDER THE DESK, PUT THE BALL IN IT AND CURL UP. THE LECTURE GOES ON OVER HIS HEAD. SOME OF IT GETS IN.",
		"ORIGINAL GREENZONE SCENE (THE OWNER'S REWRITE: NO RAG CROSS; THE DREAM DRESSES HIM ITSELF). THE SLEEP BOUNDARY: EVERYTHING AFTER THE LAST CARD IS DREAM. HIS CUSHION RETURNS IN 8.1.",
		Ch1.script_1_5)


static func script_1_5() -> Array[Step]:
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("study", {"skin": "plain", "at": "5", "face": "NE"})
			ctx.add_actor("conf", "confusione", "6", {"kind": "idle", "face": "player"})
			ctx.add_actor("prof", "professor", "2", {"kind": "idle", "face": "player"})
			Helpers.place_object(ctx, "dogBed", "0")),
		S.carry("SANTINA'S BALL"),
		S.card("HOME", "TIRED OF THE RUNS AND THE BULLIES", {"color": "#f0d8a0", "seconds": 1.8}),
		S.prof("...AND THEN THEY WENT TO SLEEP, YOU UNDERSTAND. EVEN KNIGHTS SLEEP. ESPECIALLY KNIGHTS."),
		S.ask("confusione", "IS THAT HER BALL?", [
			{
				"label": "I WILL GIVE IT BACK. TOMORROW.",
				"effects": {"sentiment": 3.0, "flags": {"ballPromise": true}},
				"then": [S.say("confusione", "TOMORROW. THE KNIGHT'S FAVOURITE DAY.")],
			},
			{
				"label": "(HOLD IT TIGHTER.)",
				"then": [S.say("confusione", "SO THE KNIGHT ROBS A GIRL WHO BELIEVES IN NOTHING. NOW SHE BELIEVES IN SOMETHING.")],
			},
		]),
		S.walk({
			"objective": "FIND YOUR DOG BED",
			"goal": {"reach": "0", "label": "HIS BED"},
			"noRun": true,
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, _dt: float) -> void:
				if not w.data.get("yawn", false) and w.time > 1.2:
					w.data["yawn"] = true
					ctx.say("(YAWN.)", SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy), "#f0d8a0"),
		}),
		S.drop_carried(),
		S.call_fn(func(ctx: StoryScene) -> void:
			# He drops the ball in the bed and curls up beside it.
			Helpers.place_object(ctx, "ball", SvProjection.Vec2.new(ctx.marker("0").x + 0.35, ctx.marker("0").y + 0.1), 0xff4040)),
		S.say("zampano", "THERE WAS A BED, AND IT WAS THE ONLY PLACE THAT WAS MINE.", {"remembered": true}),
		S.prof("...AND IN THE SPRING THEY SET OFF FOR VENICE, WHERE THE SHIPS WERE. THE MONEY WAS ANOTHER MATTER."),
		S.wait(0.8),
		S.card("UNDER THE DESK", "IN THE DARK, THE HEM OF HIS FATHER'S TROUSERS BECOMES THE EDGE OF A SAIL. THE UNDERSIDE OF THE DESK IS THE BOTTOM OF A SHIP. HE IS ASLEEP.", {"color": "#f0d8a0"}),
	]
