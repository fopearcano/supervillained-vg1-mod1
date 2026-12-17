## Port of src/content/campaign/chapters/ch4.ts
## Level 4 — The sea, autumn 1202: a departure with conditions. The fleet leaves Venice singing
## (Clari 13) and crosses the Adriatic to Zara. On deck Zampanò does small practical jobs and
## collects rumours about the destination until the marshal names the one that counts. The
## shipboard tasks are invented connective scenes (docs/STORY.md marks them as adaptation), and so
## are the level's two errands (errand.gd): the stores carried over the quays of Venice to the
## galleys on the day of sailing (4.1), and the stores a squall scattered over the fleet, gathered
## from deck to deck (4.3; stages in the TS's content/maps/errands/level4.ts, StoryMaps' data here).
##
## Godot (godot/CLAUDE.md, "Walks and level 1" and "Fights, the band, levels 2 and 3"; ch2.gd and ch3.gd are the
## models): `CH4` is a CampaignTypes.ChapterDef made by `_chapter()`; each sub-level's SubLevelDef is made just before
## its script (`_sub_4_N()`, then `script_4_N()`), so the text stays in the TS's order (the literals check reads this
## file's string literals in order). `TRUMPET_HAND` is a Dictionary {x, y, z}. The `let trumpet` 4.1's closures share is
## a field of a Dictionary (`sc["trumpet"]`, godot/CLAUDE.md, rule 7). The mini-games go through `S.mini` with a factory
## lambda (`mini(parade, ...)` is `S.mini(func() -> MiniGame: return RhythmGame.parade(), {...})`, `new BoatGame({...})`
## is `ActionGames.BoatGame.new({...})`); 4.3's `{ ...TRICK_LINES, yuck: ... }` is `Errand.TRICK_LINES.merged({"yuck":
## ...}, true)` (the TS spread's key order: yuck keeps its place). A band spot's `at`, `thing` and `play` and its
## answer's `play` take (ctx); a bandWalk's `onUpdate` takes the walk's parameters (ctx, w, dt).
class_name Ch4
extends RefCounted

const C := Config.C

## Where the 4.1 trumpeter holds his trumpet: a little in front of him (tiles) and up at his mouth (px).
const TRUMPET_HAND: Dictionary = {"x": 0.12, "y": 0.12, "z": 62.0}


static var CH4: CampaignTypes.ChapterDef = Ch4._chapter()


static func _chapter() -> CampaignTypes.ChapterDef:
	var ch: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	ch.number = 4
	ch.title = Titles.CHAPTER_TITLES[3]
	ch.intro = "THE FLEET LEAVES VENICE IN THE AUTUMN OF 1202. EVERY SHIP IS SINGING, EVERY HORSE IS SEASICK, AND EVERY MAN ON DECK HAS HEARD A DIFFERENT NAME FOR WHERE THEY ARE GOING."
	ch.cast = "WATSON AS A VENETIAN SAILOR; BAGNASKIZ AS THE MARSHAL; JACK, SPREADING RUMOURS"
	ch.theme = "sea"
	ch.music = "level4"
	# The bullies in costume at the treats, in turn (story/walk/forage.gd).
	ch.raiders = [Raiders.WATSON_AT_THE_TREATS, Raiders.JACK_AT_THE_TREATS] as Array[CampaignTypes.RaiderDef]
	ch.professor = {
		"text": "NOT ALL THE MEN OF THE HOST KNEW OF THE PLAN, CLARI SAYS: ONLY THE MEN OF HIGHEST ESTATE. HE WRITES IT DOWN QUITE CALMLY, YOU UNDERSTAND, AS IF IT WERE THE WEATHER.",
	}
	ch.sub_levels = [Ch4._sub_4_1(), Ch4._sub_4_2(), Ch4._sub_4_3()]
	return ch


static func _sub_4_1() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"4.1",
		"Veni Creator",
		"THE FLEET SAILS TODAY, AND IT IS NOT LOADED YET. CARRY BISCUIT FROM THE OVENS, WATER FROM THE WELLS AND ROPE FROM THE ROPEWALK TO THE GALLEYS, PAST THE STRAYS OF THE QUAY, THE TOUGHS OF THE TAVERNS AND JACK'S DICE PLAYERS. THEN THE PRIESTS CLIMB INTO THE CASTLES OF THE SHIPS AND SING VENI CREATOR SPIRITUS, AND THE TRUMPETS ANSWER. WALK THE DECK AND RAISE SHIELDS AND BANNERS ON THE BEAT. A SAILOR HE KNOWS WILL KEEP HIM IN TIME.",
		"CLARI 13 (DEREMILITARI): THE PRIESTS AND CLERKS GO UP INTO THE CASTLES OF THE SHIPS AND CHANT THE 'VENI CREATOR SPIRITUS'; SILVER TRUMPETS; BANNERS ON THE CASTLES. VILLEHARDOUIN P. 19: THE FLEET SAILS IN OCTOBER 1202. THE SAILOR AND THE RHYTHM ARE ADAPTATION. THE STORES ON THE QUAYS, THE DOGS, THE TOUGHS AND JACK'S DICE ARE ADAPTATION. THE TRUMPETER WHO ANSWERS A BARK (THE ONE-DOG BAND) IS ADAPTATION. THE HYMN'S PLAINCHANT MELODY, MODE 8 (THE LIBER USUALIS, 1961, P. 885, AS TRANSCRIBED AT GREGOBASE, CHANT 2923), PLAYED WITHOUT ITS WORDS; ITS MEASURING TO THE GAME'S BEATS IS ADAPTATION.",
		Ch4.script_4_1)


static func script_4_1() -> Array[Step]:
	# The One-Dog Band: after the singing, a trumpeter on the deck with his silver trumpet
	# still out; he lowers the bell at Zampano, and a bark gets an answer (ADAPTATION). Never
	# needed: the stern ends the walk either way.
	var sc: Dictionary = {"trumpet": null}
	var blast: Dictionary = BandSteps.band_spot({
		"id": "silver-trumpet",
		"at": func(ctx: StoryScene) -> SvProjection.Vec2:
			var t: Actor = ctx.actor("trumpeter")
			return SvProjection.Vec2.new(t.gx, t.gy),
		# A bark is heard as far as he lowers the bell (and asks for it), not only up close.
		"radius": Config.STORY.BAND.LOWER_RADIUS,
		"hintRadius": Config.STORY.BAND.LOWER_RADIUS,
		"hint": "HIS TRUMPET IS STILL OUT. BARK?",
		"thing": func(_ctx: StoryScene) -> BandThing: return sc["trumpet"],
		"play": func(ctx: StoryScene) -> void: Helpers.bark(ctx),
		"answer": {
			"after": Config.STORY.BAND.ANSWER_DELAY,
			"play": func(ctx: StoryScene) -> void:
				var trumpet: BandThing = sc["trumpet"]
				if trumpet != null:
					trumpet.strike()
				BandSteps.play_instrument(ctx, "silver-trumpet")
				ctx.say("BAH!", SvProjection.Vec2.new(trumpet.gx if trumpet != null else ctx.player.gx, trumpet.gy if trumpet != null else ctx.player.gy), C.yellow),
		},
	})
	return [
		# The day of sailing: the stores on the quays (an errand, the Green Zone's treats and bully): ADAPTATION.
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("sailingQuays", {"at": "S", "face": "N"})
			ctx.add_actor("watson", "watson", "1", {"kind": "idle", "face": "player"})),
		S.card("A FAMILIAR FACE", "WATSON IS A VENETIAN SAILOR HERE. HE STILL SAYS \"MAN\".", {"color": C.cyan, "seconds": 2.2}),
		S.card("THE DAY OF SAILING", "THE GALLEYS ARE READY. THE STORES ARE STILL ON THE QUAYS.", {"color": C.cyan, "seconds": 2.4}),
		S.say("watson", "BISCUIT FROM THE OVENS, WATER FROM THE WELLS, ROPE FROM THE ROPEWALK, MAN. ALL OF IT TO THE GALLEYS BEFORE THE PRIESTS START SINGING."),
		S.say("watson", "MIND THE DOGS ON THE QUAY, MAN. AND THE TOUGHS FROM THE TAVERNS, WHO WANT THE STORES MORE THAN WE DO. AND JACK, WHO IS PLAYING DICE FOR THEM."),
		Errand.errand({
			"objective": "CARRY THE STORES TO THE GALLEYS BEFORE THE FLEET SAILS",
			"counter": "STORES",
			"seed": 41,
			"kit": "saddle",
			"things": [
				# Biscuit from the bakers' ovens (west), water skins from the wells of the square
				# (middle), rope from the ropewalk (east) and at three pier heads, by the galleys.
				{"sprite": "biscuitSack", "label": "A SACK OF BISCUIT", "count": 11, "area": {"x": 1, "y": 13, "w": 17, "h": 42}},
				{"sprite": "waterskin", "label": "A WATER SKIN", "count": 7, "area": {"x": 20, "y": 17, "w": 17, "h": 38}},
				{"sprite": "rope", "label": "A COIL OF ROPE", "count": 5, "area": {"x": 39, "y": 13, "w": 16, "h": 42}},
				{"sprite": "rope", "label": "A COIL OF ROPE", "at": [SvProjection.Vec2.new(13.5, 3.5), SvProjection.Vec2.new(31.5, 3.5), SvProjection.Vec2.new(48.5, 3.5)]},
			],
			"need": 22,
			"foes": [
				{"who": "hound", "at": SvProjection.Vec2.new(12.5, 15.5)},
				{"who": "hound", "at": SvProjection.Vec2.new(45.5, 14.5)},
				{"who": "hound", "at": SvProjection.Vec2.new(6.5, 41.5)},
				{"who": "hound", "at": SvProjection.Vec2.new(53.5, 50.5)},
				{"who": "jack", "at": SvProjection.Vec2.new(29.5, 29.5), "cutOff": true},
				{"who": "pilgrim", "at": SvProjection.Vec2.new(32.5, 27.5)},
				{"who": "venetian", "at": SvProjection.Vec2.new(7.5, 24.5)},
				{"who": "venetian", "at": SvProjection.Vec2.new(46.5, 22.5)},
				{"who": "venetian", "at": SvProjection.Vec2.new(45.5, 43.5)},
			],
			"fight": {"hp": 1, "speed": 1.3, "health": 6, "routLines": ["MAD DOG IN A TIN COAT!", "KEEP YOUR BISCUIT, FRANK!", "MY DICE! MY DICE!", "THE DOGE WILL HEAR OF THIS!", "YIP! YIP!"]},
		}),
		S.say("watson", "ALL ABOARD, MAN. NOW THEY SING."),
		S.stage(
			"ship",
			[
				{"name": "watson", "who": "watson", "at": "7", "face": "N"},
				{"name": "trumpeter", "who": "venetian", "at": "8", "face": "SE"},
			],
			{"at": "4"},
		),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.actor("watson").set_behavior({"kind": "follow", "target": ctx.player, "distance": 1.2, "speed": 2.6, "side": 0.8})
			# His trumpet, raised while they sing (its note shows only once it can be played).
			var t: Actor = ctx.actor("trumpeter")
			var trumpet: BandThing = BandSteps.place_thing(ctx, "trumpet", SvProjection.Vec2.new(t.gx + float(Ch4.TRUMPET_HAND["x"]), t.gy + float(Ch4.TRUMPET_HAND["y"])), float(Ch4.TRUMPET_HAND["z"]))
			sc["trumpet"] = trumpet
			trumpet.cue = false),
		S.walk({"objective": "WALK THE LENGTH OF THE DECK", "goal": {"reach": "3", "label": "THE BOW"}}),
		S.say("watson", "WHEN THEY SING, MAN, YOU RAISE THE SHIELD. ON THE BEAT. I WILL BE RIGHT HERE."),
		S.mini(func() -> MiniGame: return RhythmGame.parade(), {"won": {"sentiment": 8.0, "marvel": "THE FLEET LEAVING VENICE"}, "lost": {"sentiment": 2.0, "marvel": "THE FLEET LEAVING VENICE"}}),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("trumpeter").set_behavior({"kind": "idle", "face": "player"})),
		BandSteps.band_walk(blast, {
			"objective": "GO TO THE STERN AND WATCH VENICE GO",
			"action": "BARK",
			"goal": {"reach": "4", "label": "THE STERN"},
			# He lowers the bell at Zampano when he comes near, the trumpet on the side he is on.
			"onUpdate": func(ctx: StoryScene, _w: WalkStep.WalkState, _dt: float) -> void:
				var t: Actor = ctx.actor("trumpeter")
				if sc["trumpet"] == null:
					return
				var trumpet: BandThing = sc["trumpet"]
				var near: bool = JsMath.hypot(t.gx - ctx.player.gx, t.gy - ctx.player.gy) < Config.STORY.BAND.LOWER_RADIUS
				trumpet.lowered = near
				trumpet.mirrored = near and ctx.player.gx - ctx.player.gy < t.gx - t.gy,
		}),
		S.call_fn(func(_ctx: StoryScene) -> void:
			if sc["trumpet"] != null:
				(sc["trumpet"] as BandThing).lowered = false),
		S.card("THE SAIL FILLS", "AND CRACKS LIKE A RAG IN THE WIND", {"color": C.cyan, "seconds": 2.2}),
		S.say("zampano", "WHERE ARE WE GOING?"),
		S.say("watson", "WHERE THE DOGE STEERS, MAN."),
		S.say("zampano", "THERE WAS A SHIP, AND IT WAS SINGING.", {"remembered": true}),
	]


static func _sub_4_2() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"4.2",
		"Horses below deck",
		"THE HORSES ARE IN THE TRANSPORTS, SEASICK AND THIRSTY, AND SOMEBODY SMALL HAS TO SEE TO THEM. EASE A SKIFF OF HAY AND WATER ALONGSIDE WITHOUT SWAMPING IT, THEN FEED THE HORSES BELOW DECK. IT IS THIRSTY WORK, AND NOBODY THANKS HIM. WATSON IS MINDING THE BUCKET.",
		"ADAPTATION: AN INVENTED CONNECTIVE SCENE. CLARI 10 AND 13 NAME THE TRANSPORTS THAT CARRY THE HORSES (EACH GREAT MAN HAS HIS OWN); NOTHING HERE IS CLAIMED AS SOMETHING CLARI RECORDS HIMSELF DOING.",
		Ch4.script_4_2)


static func script_4_2() -> Array[Step]:
	return [
		S.stage("ship", [{"name": "watson", "who": "watson", "at": "5", "face": "W"}], {"at": "1"}),
		S.say("watson", "THE HORSES ARE IN THE UISSIERS, MAN, AND THEY ARE THIRSTY. THE SKIFF IS ALREADY LOADED. GENTLY."),
		S.mini(func() -> MiniGame: return ActionGames.BoatGame.new({"objective": "EASE THE SKIFF ALONGSIDE THE TRANSPORT WITHOUT SWAMPING IT", "won": "ALONGSIDE!", "mate": "watson"}), {"won": {"sentiment": 4.0}, "rough": {"sentiment": 2.0}}),
		S.carry("HAY AND WATER"),
		S.call_fn(func(ctx: StoryScene) -> void:
			# The horses stand where he feeds them: grey, bay, and Pierre's tall chestnut.
			var marks: Array[String] = ["8", "2", "7"]
			for k: int in marks.size():
				Helpers.place_object(ctx, "horse", marks[k], null, k)),
		S.walk({
			"objective": "FEED THE HORSES BELOW DECK",
			"pickups": [
				{"at": "8", "kind": "spot", "label": "A GREY HORSE", "text": "HE EATS FROM THE PAW, THEN BITES IT A LITTLE"},
				{"at": "2", "kind": "spot", "label": "A BAY HORSE", "text": "TOO SICK TO EAT. HE DRINKS"},
				{"at": "7", "kind": "spot", "label": "PIERRE'S HORSE", "text": "TALLER THAN EVERYONE. HE LOOKS DOWN AT THE DOG"},
			],
		}),
		S.drop_carried(),
		S.call_fn(func(ctx: StoryScene) -> void:
			var b: PropEntity = Helpers.place_object(ctx, "bowl", SvProjection.Vec2.new(ctx.player.gx + 0.8, ctx.player.gy + 0.4))
			ctx.insert([
				S.say("zampano", "(NOW I AM THIRSTY TOO.)"),
				S.call_fn(func(c: StoryScene) -> void:
					b.set_grid_position(b.gx + 1.6, b.gy + 0.8)
					c.game.audio.play("hit")
					c.say("CLONG.", SvProjection.Vec2.new(b.gx, b.gy), "#c8d0ff")),
				S.say("watson", "(HE DRAGS THE BUCKET JUST OUT OF REACH.) OOPS, MAN."),
			] as Array[Step])),
		S.say("zampano", "THERE WAS A BUCKET, AND IT WAS ALWAYS ONE STEP AWAY.", {"remembered": true}),
	]


static func _sub_4_3() -> CampaignTypes.SubLevelDef:
	return CampaignTypes.SubLevelDef.new(
		"4.3",
		"Rumours on deck",
		"NOBODY HAS TOLD THE MEN WHERE THE FLEET IS GOING, SO EVERY MAN ON DECK HAS HEARD: EGYPT, ALEXANDRIA, JERUSALEM BY TUESDAY. ASK THEM ALL, THEN ASK THE MARSHAL AT THE BOW, WHO KNOWS. IN THE NIGHT A SQUALL SCATTERS THE STORES, AND IN THE DREAM THE SHIPS SAIL SO CLOSE THAT A DOG CAN WALK FROM DECK TO DECK: GATHER THE BISCUIT, ROPE AND WATER, PAST JACK'S DICE, THE SAILORS, WATSON AND HIS DIRTY TRICK, AND THE SHIP'S DOG. THEN ROW THE FLEET INTO HARBOUR.",
		"VILLEHARDOUIN P. 8 (THE LEADERS' REAL OBJECTIVE: BABYLON, THAT IS EGYPT) AND PP. 16, 19-20 (ZARA, HELD BY THE KING OF HUNGARY; ARRIVAL ON THE EVE OF SAINT MARTIN, 10 NOVEMBER 1202). CLARI 13-14: WINTER; ZARA; ARRIVAL ON THE NIGHT OF SAINT MARTIN. THE RUMOURS AND THE ROWING, ITS HORN AND DRUM, ARE ADAPTATION. THE SQUALL, THE WALK FROM DECK TO DECK, THE SCATTERED STORES, JACK'S DICE AND WATSON'S DIRTY TRICK ARE ADAPTATION.",
		Ch4.script_4_3)


static func script_4_3() -> Array[Step]:
	return [
		S.stage("ship", [
			{"name": "m1", "who": "knight", "at": "8", "face": "S"},
			{"name": "m2", "who": "pilgrim", "at": "1", "face": "E"},
			{"name": "jack", "who": "jack", "at": "2", "face": "W"},
			{"name": "m4", "who": "knight", "at": "7", "face": "N"},
			{"name": "marshal", "who": "bagnaskizMarshal", "at": "3", "face": "S"},
		], {"at": "S"}),
		S.say("voice", "A CROWDED DECK. EVERYONE KNOWS WHERE THEY ARE GOING. NOBODY AGREES."),
		S.walk({
			"objective": "ASK THEM WHERE THE FLEET IS GOING",
			"pickups": [
				{"at": SvProjection.Vec2.new(8.5, 6.9), "kind": "spot", "label": "A SERGEANT", "text": "\"BABYLON. THAT IS EGYPT, MY COUSIN SAYS.\""},
				{"at": SvProjection.Vec2.new(8.5, 9.9), "kind": "spot", "label": "A PILGRIM", "text": "\"ALEXANDRIA. THE RICHEST PORT IN THE WORLD.\""},
				{"at": SvProjection.Vec2.new(11.5, 9.9), "kind": "spot", "label": "JACK", "text": "\"JERUSALEM! BY TUESDAY! I HEARD IT FROM A COOK!\""},
				{"at": SvProjection.Vec2.new(11.5, 11.9), "kind": "spot", "label": "A KNIGHT", "text": "\"NOWHERE, UNTIL THE DEBT IS PAID.\""},
			],
		}),
		S.walk({"objective": "ASK THE MARSHAL AT THE BOW", "goal": {"reach": "3", "radius": 1.1, "label": "THE MARSHAL"}}),
		S.say("marshal", "ZARA. A CITY ON THIS COAST THAT THE KING OF HUNGARY TOOK FROM VENICE. WE TAKE IT BACK FOR THE DOGE, AND HE WAITS FOR HIS MONEY."),
		S.say("zampano", "AND JERUSALEM?"),
		S.say("marshal", "IF THE HOST BREAKS UP, NOBODY GOES ANYWHERE. KEEP THE HOST TOGETHER. THAT IS THE WHOLE ART."),
		S.fx({"flags": {"heardZara": true}}),
		# The last nights at sea: the stores a squall scattered (an errand, the Green Zone's treats and bully): ADAPTATION.
		S.card("A SQUALL IN THE NIGHT", "IN THE DREAM THE SHIPS SAIL SO CLOSE THAT A DOG CAN WALK FROM DECK TO DECK", {"color": C.cyan, "seconds": 2.8}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("deckToDeck", {"at": "S", "face": "N"})
			ctx.add_actor("marshal", "bagnaskizMarshal", "1", {"kind": "idle", "face": "player"})),
		S.say("marshal", "THE WIND HAS THROWN THE STORES ALL OVER THE FLEET: BISCUIT, ROPE, WATER SKINS. A HOST THAT STARVES BREAKS UP. GO FROM DECK TO DECK AND BRING THEM BACK."),
		S.say("marshal", "JACK IS ALREADY PLAYING DICE FOR THE BISCUIT. THE SAILORS HAVE THEIR OWN IDEAS, WATSON MOST OF ALL, AND SO HAS THE SHIP'S DOG."),
		Errand.errand({
			"objective": "GATHER THE STORES THE SQUALL SCATTERED, DECK BY DECK",
			"counter": "STORES",
			"seed": 43,
			"kit": "coif",
			"things": [
				{"sprite": "biscuitSack", "label": "A SACK OF BISCUIT", "count": 8},
				{"sprite": "rope", "label": "A COIL OF ROPE", "count": 6},
				{"sprite": "waterskin", "label": "A WATER SKIN", "count": 5},
			],
			"need": 18,
			"foes": [
				{"who": "jack", "at": SvProjection.Vec2.new(3.5, 11.5), "cutOff": true},
				{"who": "pilgrim", "at": SvProjection.Vec2.new(5.5, 12.5)},
				{"who": "venetian", "at": SvProjection.Vec2.new(18.5, 8.5)},
				{"who": "venetian", "at": SvProjection.Vec2.new(33.5, 9.5)},
				# Watson's dirty trick (systems/combat/dirty_trick.gd): ADAPTATION.
				{"who": "watson", "at": SvProjection.Vec2.new(33.5, 28.5), "trick": true},
				{"who": "hound", "at": SvProjection.Vec2.new(5.5, 28.5)},
			],
			"fight": {
				"hp": 1,
				"speed": 1.3,
				"health": 6,
				"routLines": ["MY DICE! MY DICE!", "KEEP YOUR BISCUIT, FRANK!", "MAD DOG IN A TIN COAT!", "YIP! YIP!"],
				"trickLines": Errand.TRICK_LINES.merged({"yuck": "MIND THE DECK, MAN."}, true),
			},
		}),
		S.say("marshal", "GOOD. THAT IS WHAT KEEPING THE HOST TOGETHER LOOKS LIKE, MOSTLY. BISCUIT."),
		S.mini(func() -> MiniGame: return RhythmGame.rowing(), {"won": {"sentiment": 4.0}, "lost": {"sentiment": 1.0}}),
		S.card("ZARA", "THE EVE OF SAINT MARTIN, 1202", {"color": C.orange, "seconds": 2.2}),
		S.say("zampano", "THERE WERE FOUR DESTINATIONS, AND WE WENT TO A FIFTH.", {"remembered": true}),
	]
