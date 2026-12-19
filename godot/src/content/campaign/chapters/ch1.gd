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
		"EAT THE TREATS BEFORE HUNGER WINS.",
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


## 1.1's walk home: the treats the scene reserves for the lawn it opens on (the walk option `treatArcs`, as 1.3's escape;
## ADAPTATION). A short line up the lawn to the left opening of the lane, then the lane forks inside the yard: the rising
## curve along the yard's far side (the trees, the bush and the hedge) and the shorter turn along the foot of it round the
## near trees, both rejoining at the strip that climbs to the ivy gap. Twelve of the stage's fourteen; the rest lie where
## the stage's own placement puts them.
static var LAWN_ARCS: Array[SvProjection.Vec2] = Ch1._lawn_arcs()


static func _lawn_arcs() -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for xy: Array in [
			[4.0, 16.4], [4.3, 14.6], [4.5, 12.9],
			[6.3, 11.3], [6.4, 9.9], [7.1, 8.5], [8.3, 7.7],
			[5.5, 11.6], [7.0, 11.5], [8.1, 10.6], [9.4, 9.9], [11.2, 9.5]]:
		out.append(SvProjection.Vec2.new(float(xy[0]), float(xy[1])))
	return out


static func script_1_1() -> Array[Step]:
	return [
		# On the park's lawn by the children's sandpit, below the lane: the ivy gate is a long walk up.
		S.stage("neighborhood", [{"name": "watson", "who": "watson", "at": SvProjection.Vec2.new(4.5, 19.4), "face": "NW"}],
			{"skin": "plain", "at": SvProjection.Vec2.new(3.5, 18.5), "face": "E"}),
		# Keep the original creation point (before the card) for deterministic entity order. The
		# walk goal below asks for the same key and StoryStage deduplicates it.
		S.call_fn(func(ctx: StoryScene) -> void: ctx.ensure_exit_landmark({"style": "ivy", "orientation": "NE"}, ctx.marker("6"))),
		S.card("", "HE DOZES OFF.", {"color": C.green, "seconds": 1.8, "dim": 0.9}),
		S.sound("hit"),
		S.shake(3),
		S.call_fn(func(ctx: StoryScene) -> void:
			# The bucket lands on his head, right down over his eyes.
			HeadGearSteps.put_on_head_gear(ctx, "bucket")
			ctx.visor = Config.STORY.VISOR.MAX),
		S.card("CLONK", "", {"color": C.yellow, "seconds": 1.6, "dim": 0.2}),
		S.say("watson", "OOPS, MAN. IT SUITS YOU."),
		S.walk({
			"objective": "WALK TO THE IVY GATE. KEEP YOUR HEAD UP.",
			"goal": {"reach": "6", "label": "THE IVY GATE", "landmark": {"style": "ivy", "orientation": "NE"}},
			"treatArcs": Ch1.LAWN_ARCS,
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
		# The time Confusione needs to get into position (the card that held it is gone; he runs in at speed 8).
		S.wait(0.9),
		S.sound("hurt"),
		S.flash(),
		S.shake(8),
		S.call_fn(func(ctx: StoryScene) -> void:
			# Slapped off: it tumbles away from the paw across the lane and lies there.
			ctx.visor = 0
			var paw: Actor = ctx.actor("conf")
			HeadGearSteps.take_off_head_gear(ctx, "knock", SvProjection.Vec2.new(paw.gx, paw.gy))),
		S.card("SLAP!", "", {"color": C.red, "seconds": 1.4, "dim": 0.2}),
		S.say("confusione", "THE WHOLE LANE SAW."),
		S.say("zampano", "I WAS KEEPING MY HEAD UP."),
		# Home through the ivy gate: up to the gap, then under the arch to the lane beyond.
		S.move("zampano", SvProjection.Vec2.new(12.5, 7.4)),
		S.move("zampano", SvProjection.Vec2.new(12.5, 5.4)),
		# The memory is kept here, in the Book, with no line to dismiss.
		S.fx({"remembered": "THERE WAS A BUCKET, AND IT FELT LIKE A HELMET."}),
	]


static func _sub_1_2() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"1.2",
		"What a knight is made of",
		"PROFESSOR ALEX BEARDER, HIS FATHER, IS A MEDIEVAL HISTORIAN, AND HE IS REHEARSING A LECTURE: BEFORE THE FOURTH CRUSADE, WHAT WAS A KNIGHT? UNDER THE DESK, ZAMPANO TAKES EVERY WORD PERSONALLY. FIVE LESSONS, FIVE SMALL TESTS: A DARK CORNER, A RACE TO THE DESK, A BISCUIT TOO HIGH, A DOG IN THE GLASS. THE FIFTH IS WAITING OUTSIDE BETWEEN TWO GARDEN GATES, AND IT IS JACK.",
		"ADAPTATION. THE PROFESSOR'S LECTURE IS ORIGINAL WRITING AFTER EPISODES A. BARBERO TELLS IN HIS LECTURE ON THE FOURTH CRUSADE (THE REPOSITORY TRANSCRIPT; PARAPHRASE, NOT QUOTATION): NOBODY SO BRAVE THAT HIS FLESH DID NOT TREMBLE (VILLEHARDOUIN, AS BARBERO READS HIM); THE OLD BLIND DOGE'S GREAT HEART, PUT ASHORE FIRST; THE COUNT OF FLANDERS' COUNSELLORS ASKING WHETHER IT WAS PRUDENT, AND HIS RETURN FOR SHAME; CLARI A POOR KNIGHT, NOT ONE OF THE RICH MEN; HONOUR AND SHAME AS REAL FORCES, AND KNIGHTLY VANITY. THE LESSONS PLANT 7.3 (AT A WALK, NOT TURNING BACK). SELF-RESPECT AS A KNIGHTLY VALUE IS THE GAME'S READING, NOT BARBERO'S.",
		Ch1.script_1_2)


## Where scene 1.3 begins (its `set_stage` places him here, facing E): 1.2 ends on this spot so the player never walks
## the gate, or a stretch of treats, twice.
const BOWL_SPAWN_X: float = 10.5
const BOWL_SPAWN_Y: float = 3.5

## 1.2's outdoor lane (ADAPTATION): a short line of treats up to Jack's gate and the first of the way on, just past him,
## towards the water; the last of it ends where 1.3 begins. Six of the stage's fifteen.
static var LANE_ARCS: Array[SvProjection.Vec2] = Ch1._lane_arcs()


static func _lane_arcs() -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for xy: Array in [[3.6, 3.5], [4.5, 3.5], [5.4, 3.5], [8.8, 3.5], [9.4, 3.5], [10.0, 3.5]]:
		out.append(SvProjection.Vec2.new(float(xy[0]), float(xy[1])))
	return out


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
	# The armchair the corner cue is spoken at (the study's `A`), and the spot 1.3 starts on.
	var CHAIR: SvProjection.Vec2 = SvProjection.Vec2.new(2.5, 11.5)
	var SPAWN: SvProjection.Vec2 = SvProjection.Vec2.new(Ch1.BOWL_SPAWN_X, Ch1.BOWL_SPAWN_Y)
	return [
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("study", {"skin": "plain", "at": "S", "face": "NW"})
			ctx.add_actor("prof", "professor", SvProjection.Vec2.new(ctx.marker("S").x - 0.8, ctx.marker("S").y - 0.6), {"kind": "idle", "face": "player"})
			ctx.add_actor("conf", "confusione", "5", {"kind": "idle", "face": "player"})),
		S.say("professor", "BEFORE THE FOURTH CRUSADE, WHAT WAS A KNIGHT?"),
		Helpers.follow_leader({
			"objective": "FOLLOW YOUR FATHER.",
			"leader": "prof",
			"path": ["3", "7"],
			"speed": 1.4,
			"onReach": func(ctx: StoryScene, k: int) -> void:
				var lines: Array[String] = ["HE EXPECTED PAY.", "HE HAD IDEAS ABOUT HIMSELF."]
				ctx.say_over(ctx.actor("prof"), lines[k % lines.size()], "#f0d8a0"),
		}),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("prof").set_behavior({"kind": "idle", "face": "player"})),

		# I. Courage: going on, afraid (at a walk: no charging, no turning back). The Professor names it; no heading card.
		S.prof("COURAGE? EVEN THE BRAVEST TREMBLED. THEY WENT ON AT A WALK."),
		S.walk({
			"objective": "DARK CORNER. WALK WITHOUT STOPPING OR CHARGING.",
			"goal": {"reach": CORNER, "label": "THE DARK CORNER"},
			"pace": {"pressure": L.FEAR, "broken": {"title": "HE RAN BACK", "text": "KEEP WALKING. DON'T STOP, CHARGE OR TURN BACK."}},
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
				# Confusione's cue, spoken in motion at the armchair (it was a blocking line before the walk).
				if not w.data.get("cued", false) and w.time > 0.4:
					w.data["cued"] = true
					ctx.say("BEHIND THE ARMCHAIR, SIR KNIGHT.", CHAIR, "#ffa040")
				var t: float = float(w.data.get("creak", L.CREAK_EVERY)) - dt
				w.data["creak"] = t
				if t <= 0:
					w.data["creak"] = L.CREAK_EVERY
					ctx.say("CREAK.", CORNER, "#9aa4c0")
					ctx.shake(1.5),
		}),
		S.card("", "THE PROFESSOR'S SLIPPER.", {"color": "#f0d8a0", "seconds": 1.8}),
		S.say("zampano", "I TREMBLED ALL THE WAY. I WENT ANYWAY."),
		S.fx({"shard": "COURAGE: GO ON, EVEN TREMBLING", "supervillained": L.GAIN}),

		# II. Bravery: a great heart in an old blind body, first ashore.
		S.prof("THE DOGE WAS OLD AND BLIND. HE ASKED TO GO ASHORE FIRST."),
		S.say("confusione", "A GREAT HEART IN THAT LITTLE BODY? RACE YOU TO THE DESK. FIRST ASHORE!"),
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
			[S.say("confusione", "THE HEART WAS BIGGER THAN THE LEGS.")],
			[S.say("confusione", "SECOND ASHORE. STILL ASHORE.")],
		),

		# III. Wisdom: is it prudent? Counsel before glory.
		S.prof("A WISE KNIGHT TOOK COUNSEL. THEN HE STILL HAD TO CHOOSE."),
		S.say("confusione", "HALF A BISCUIT. A REAL KNIGHT WOULD JUMP."),
		S.ask("confusione", "WELL, SIR KNIGHT?", [
			{
				"label": "(JUMP FOR IT. GLORY!)",
				"then": [S.sound("hurt"), S.shake(4), S.say("voice", "HE LANDS ON HIS BACK."), S.say("confusione", "GLORY. MM.")],
			},
			{
				"label": "(LOOK FIRST. IS IT PRUDENT?)",
				"effects": {"supervillained": L.GAIN},
				"then": [S.say("voice", "CHAIR. DESK. BISCUIT."), S.say("confusione", "HUH. A KNIGHT WHO THINKS.")],
			},
			{
				"label": "COUNSEL, PLEASE: PUSH IT DOWN TO ME.",
				"effects": {"supervillained": L.GAIN, "sentiment": 2.0},
				"then": [S.say("confusione", "(HE PUSHES IT OFF.) COUNSEL. HOW MEDIEVAL.")],
			},
		]),
		S.fx({"shard": "WISDOM: ASK IF IT IS PRUDENT"}),

		# IV. Self-respect: the poor knight is still a knight (the game's reading).
		S.prof("A POOR KNIGHT IS STILL A KNIGHT. ROBERT DE CLARI WROTE HIS OWN STORY."),
		S.walk({"objective": "LOOK IN THE BOOKCASE GLASS.", "goal": {"reach": "2", "label": "THE GLASS"}}),
		S.face("zampano", "N"),
		S.say("voice", "ONE SMALL WHITE DOG. ONE EAR INSIDE OUT."),
		S.ask("voice", "WHAT DOES HE SEE?", [
			{
				"label": "(STAND UP STRAIGHT. SMALL, AND A KNIGHT.)",
				"effects": {"supervillained": L.GAIN, "sentiment": 2.0},
				"then": [S.say("zampano", "(HE STANDS STRAIGHT.) GOOD DOG.")],
			},
			{
				"label": "(LOOK AWAY. TOO SMALL FOR ALL THAT.)",
				"then": [S.say("confusione", "CLARI WROTE THE BOOK. NOBODY GAVE HIM PERMISSION.")],
			},
		]),
		S.fx({"shard": "SELF-RESPECT: A POOR KNIGHT IS STILL A KNIGHT"}),

		# V. Honour: shame of turning back (and vanity). Put to the test at Jack's gate.
		S.prof("AND HONOUR. FLANDERS TURNED BACK. SHAME BROUGHT HIM ROUND AGAIN."),
		S.say("professor", "A SAILOR DREAMS OF ROPES. A COMMUTER DREAMS OF TRAINS."),
		S.say("zampano", "AND A DOG DREAMS LECTURES.", {"remembered": true}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("neighborhood", {"skin": "plain", "at": "S", "face": "NE"})
			ctx.add_actor("jack", "jack", "2", {"kind": "idle", "face": "W"})
			ctx.add_actor("d1", "crowdC", SvProjection.Vec2.new(4.5, 3.5), {"kind": "goto", "to": SvProjection.Vec2.new(11.5, 3.5), "speed": 2})),
		# The lane, with the other dog trotting up to Jack (the card that held this beat is gone).
		S.wait(0.8),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("jack").set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(8.5, 4.5), "speed": 3})),
		S.say("jack", "GO ON. EVERYBODY PASSES."),
		# The other dog (2 tiles a second from x 4.5) is through the gap, past x 8.45, 1.98 s after it set off: Jack steps back
		# in only then, and EVERYBODY EXCEPT YOU comes after.
		S.wait(1.1),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("jack").set_behavior({"kind": "goto", "to": ctx.marker("2"), "speed": 3})),
		S.wait(0.6),
		S.say("jack", "EVERYBODY EXCEPT YOU."),
		S.walk({
			"objective": "GET PAST JACK. DO NOT TURN BACK.",
			"goal": {"reach": "1", "label": "THE BOWL"},
			"treatArcs": Ch1.LANE_ARCS,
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
		S.say("jack", "(A CREAK AT THE WINDOW.) I WAS LEAVING ANYWAY."),
		S.fx({"shard": "HONOUR: DO NOT TURN BACK", "supervillained": L.GAIN}),
		# The last stretch ends where 1.3 begins (BOWL_SPAWN), on the lane's side of Jack's gate and facing the bowl. It has no
		# `goal` (a goal clears the treats round it: the ones just past Jack are part of this stretch); the scene's own
		# pointer rings the spot and the walk ends when he is on it.
		S.walk({
			"objective": "THROUGH THE GATE TO THE BOWL.",
			"pointer": func(_ctx: StoryScene, _w: WalkStep.WalkState) -> Variant: return {"at": SPAWN, "ring": true, "label": "THE LAWN"},
			"pilot": func(_ctx: StoryScene, _w: WalkStep.WalkState, _p: Autopilot) -> Variant: return {"target": SPAWN},
			"onUpdate": func(ctx: StoryScene, w: WalkStep.WalkState, _dt: float) -> void:
				if Helpers.dist_to(ctx, SPAWN) < Config.STORY.GOAL_RADIUS:
					w.complete = true,
		}),
		S.fx({"remembered": "THERE WAS A GATE, AND IT WAS A CHIHUAHUA."}),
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


## 1.4's treats round the pair's play space (the walk option `treatArcs`; ADAPTATION): from inside the second garden gate
## (x 18.5) an arc over the top of the room (y about 2), down its far end and back along the bottom (y about 5), outside the
## ground the two of them range over (Gomona within 1.3 tiles of (16.4, 3.4), Menomale within 1.5 of (14.9, 3.7)). Ten of the stage's
## fourteen.
static var KEEP_AWAY_ARCS: Array[SvProjection.Vec2] = Ch1._keep_away_arcs()


static func _keep_away_arcs() -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for xy: Array in [
			[17.2, 2.2], [16.3, 1.7], [14.4, 1.7], [13.0, 2.0],
			[12.1, 3.0], [12.1, 4.1],
			[13.1, 4.9], [14.5, 5.45], [15.4, 5.45], [17.1, 4.9]]:
		out.append(SvProjection.Vec2.new(float(xy[0]), float(xy[1])))
	return out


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
			ctx.add_actor("gomona", "gomona", SvProjection.Vec2.new(16.2, 3.4), {"kind": "wander", "speed": B.WANDER_SPEED, "center": SvProjection.Vec2.new(16.4, 3.4), "radius": 1.3})
			ctx.add_actor("menomale", "menomale", SvProjection.Vec2.new(15.2, 4.1), {"kind": "flail", "speed": B.WANDER_SPEED * 1.6, "center": SvProjection.Vec2.new(14.9, 3.7), "radius": 1.5})
			sc["ball"] = Helpers.place_object(ctx, "ball", SvProjection.Vec2.new(16.9, 3.7), 0xff4040)),
		S.say("gomona", "MINE NOW, FOUR-EYES."),
		S.say("santina", "THEY TOOK MY BALL. NOTHING MATTERS. IT WAS RED."),
		S.walk({
			"objective": "BARK GOMONA AND MENOMALE OFF THE BALL.",
			"action": "BARK",
			"treatArcs": Ch1.KEEP_AWAY_ARCS,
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
				# The pair's banter, in motion (it was two blocking lines before the walk): once, while both still stand and
				# the bubbles are clear of each other and of the bully's own cry.
				var gom: Actor = ctx.actor("gomona")
				var men: Actor = ctx.actor("menomale")
				if left["gomona"] > 0 and left["menomale"] > 0:
					if not w.data.get("asked", false) and w.time > 1.2:
						w.data["asked"] = true
						ctx.say("AM I BEING MEAN ENOUGH?", SvProjection.Vec2.new(men.gx, men.gy - 0.6), "#f1a58f")
					elif w.data.get("asked", false) and not w.data.get("answered", false) and w.time > 3.4:
						w.data["answered"] = true
						ctx.say("BARELY, MENOMALE.", SvProjection.Vec2.new(gom.gx, gom.gy - 0.6), "#f16b8c")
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
		S.walk({"objective": "BRING THE BALL TO SANTINA.", "goal": {"reach": "8", "label": "SANTINA'S GATE"}}),
		S.face("zampano", "E"),
		S.say("santina", "IT STILL MEANS NOTHING. BUT IT IS MY NOTHING."),
		S.say("santina", "THROUGH THE BARS, PLEASE."),
		S.shake(4),
		S.say("zampano", "SORRY! I CAN'T STOP IT!!"),
		S.move("zampano", SvProjection.Vec2.new(2.5, 3.5), 7.5, true),
		S.say("santina", "...OBVIOUSLY. EVERYTHING ROUND LEAVES."),
		S.fx({"flags": {"santinaBall": "ranOff"}}),
		S.fx({"remembered": "THERE WAS A BALL, AND IT WAS STRONGER THAN ME."}),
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
		S.prof("EVEN KNIGHTS SLEEP. ESPECIALLY KNIGHTS."),
		S.ask("confusione", "IS THAT HER BALL?", [
			{
				"label": "I WILL GIVE IT BACK. TOMORROW.",
				"effects": {"sentiment": 3.0, "flags": {"ballPromise": true}},
				"then": [S.say("confusione", "TOMORROW. THE KNIGHT'S FAVOURITE DAY.")],
			},
			{
				"label": "(HOLD IT TIGHTER.)",
				"then": [S.say("confusione", "THE KNIGHT ROBS A GIRL WHO BELIEVES IN NOTHING. NOW SHE BELIEVES IN THIEVES.")],
			},
		]),
		S.walk({
			"objective": "FIND YOUR BED.",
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
		# The bed memory is kept in the Book with no line to dismiss.
		S.fx({"remembered": "THERE WAS A BED, AND IT WAS THE ONLY PLACE THAT WAS MINE."}),
		S.prof("IN SPRING, VENICE. THE SHIPS WERE THERE. THE MONEY WAS ANOTHER MATTER."),
		# The one thought (the author's, approved: docs/STORY.md, "If I were a knight"): once, after either answer, with the
		# ball beside him, the memory kept and the Professor done, and a beat of its own before the sail.
		S.say("zampano", "IF I WERE A KNIGHT, THEY'D LET ME DRINK."),
		S.wait(0.8),
		S.card("UNDER THE DESK", "THE HEM OF HIS FATHER'S TROUSERS BECOMES A SAIL.", {"color": "#f0d8a0"}),
	]
