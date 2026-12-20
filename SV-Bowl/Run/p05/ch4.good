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

## 4.1: the treats the scene reserves for the quays' walk (the walk option `treatArcs`; ADAPTATION, SV-Bowl prompt 05): from the
## start the plaza forks round Jack, who stands in the middle of it (29.5, 29.5) and cuts across anyone who comes within five
## tiles: a western sweep and an eastern one (six each, about six tiles from him) that meet again, past the building blocks, at
## the mouths of the lanes south of him. Sixteen of the stage's own; the rest lie where the stage's placement puts them.
static var QUAY_ARCS: Array[SvProjection.Vec2] = Ch4._points([
	[26.5, 18.5], [25.0, 21.0],
	[23.5, 23.5], [22.5, 26.5], [22.5, 29.5], [23.5, 32.0], [25.5, 34.5], [26.0, 37.5],
	[30.5, 18.5], [33.0, 20.5],
	[34.5, 23.5], [35.5, 26.5], [35.5, 29.0], [34.5, 31.5], [31.5, 34.5], [31.5, 37.5]])

## 4.3: the treats the scene reserves for the squall's walk: the planks that join the ships, from the ship the walk starts on
## (the lower middle one) to those beside it and the ones above it; two ways on to the lower right one, where Watson squats:
## along the plank beside him, or the long way round by the upper planks.
static var DECK_ARCS: Array[SvProjection.Vec2] = Ch4._points([
	[20.0, 22.5], [20.0, 20.5], [20.0, 18.8],
	[14.0, 30.5], [12.0, 30.5], [10.0, 30.5],
	[24.5, 29.5], [26.5, 29.5], [28.5, 29.5],
	[24.5, 11.5], [26.5, 11.5], [28.5, 11.5],
	[33.5, 17.0], [33.5, 19.0], [33.5, 21.0]])

## 4.3: where the four men on deck are asked, from the stern to the bow (a speaker's spot is 0.4 south of him): a sergeant on
## the port side, a pilgrim on the starboard, Jack at his dice by a crate, a knight at the rail. The marshal waits at the bow.
const RUMOUR_AT: Array = [[7.5, 18.5], [12.5, 16.5], [11.5, 13.5], [7.5, 10.5]]


static func _points(xy: Array) -> Array[SvProjection.Vec2]:
	var out: Array[SvProjection.Vec2] = []
	for q: Array in xy:
		out.append(SvProjection.Vec2.new(float(q[0]), float(q[1])))
	return out


## A walk whose pickups speak (each with a `text`, its card): the card of the pickup that ends the walk is cut off by the walk's
## end in the same update (the runner starts the card, then reads the walk's "done" and moves on past it), so the last rumour and
## the last horse were never heard. Holds the end one update when a card has just been queued, so that the card plays first
## (ADAPTATION, SV-Bowl prompt 05: the knight's debt objection and Pierre's horse are lines to keep).
static func hold_last_card(def: Dictionary) -> Dictionary:
	def["onPickup"] = func(_ctx: StoryScene, _d: Dictionary, w: WalkStep.WalkState) -> void:
		w.data["cardQueued"] = true
	def["doneWhen"] = func(_ctx: StoryScene, w: WalkStep.WalkState) -> bool:
		if w.data.get("cardQueued", false):
			w.data["cardQueued"] = false
			return false
		return true
	return def


## Whether the grid point is inside the view the camera has now (its screen point).
static func _in_view(ctx: StoryScene, at: SvProjection.Vec2) -> bool:
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(at.x, at.y)
	var v: Depth.Rect = ctx.world.camera.view_rect()
	return s.x >= v.x and s.x <= v.x + v.w and s.y >= v.y and s.y <= v.y + v.h


## Whether a bucket's feet (grid point) are drawn before a horse standing at `h` (its body: 40 px wide, 31 px above its feet),
## that is, behind it, on the screen where the horse covers it: where a bucket could not be seen. (One at the same height or
## nearer the viewer is drawn over the horse's legs, and is seen.)
static func _behind_horse(b: SvProjection.Vec2, h: SvProjection.Vec2) -> bool:
	var bs: SvProjection.Vec2 = SvProjection.grid_to_screen(b.x, b.y)
	var hs: SvProjection.Vec2 = SvProjection.grid_to_screen(h.x, h.y)
	return absf(bs.x - hs.x) < 27.0 and bs.y <= hs.y + 1.0 and bs.y + 2.0 > hs.y - 31.0


## 4.2's last beat, worked out from where he stands after the last horse: the bucket appears beside him on his right (as the
## bowl lay on the lawn), Watson stands beyond it, and the bucket slides to him as the bowl did (the same 1.1 tiles along the
## screen's width, or 0.7 of it where the deck's edge is near); on his left, or in front of him, when the right has no room (the
## deck's edge, a mast, a horse drawn over it, out of the view).
## {"from", "to", "watson"}: the grid points.
static func shove_plan(ctx: StoryScene, horses: Array[SvProjection.Vec2]) -> Dictionary:
	var p: SvProjection.Vec2 = SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy)
	var map: GameMap = ctx.world.map
	var fits: Callable = func(q: SvProjection.Vec2, r: float) -> bool:
		return map.is_walkable(floori(q.x), floori(q.y)) and map.ground_at(floori(q.x), floori(q.y)) != Tiles.Ground.WATER \
			and not map.circle_blocked(q.x, q.y, r) and Ch4._in_view(ctx, q)
	var first: Dictionary = {}
	# Where it starts (grid offsets from him) and which way it slides: level with him on his right and then his left, then the
	# same a little in front of him (nearer the viewer than a horse behind him), then further out on each side.
	for c: Array in [[1.0, 0.9, -0.9, 1.1], [-1.0, -0.9, 0.9, 1.1], [1.0, 1.5, -0.3, 1.1], [-1.0, -0.3, 1.5, 1.1], [1.0, 1.3, -1.3, 1.1],
			[-1.0, -1.3, 1.3, 1.1], [1.0, 0.9, -0.9, 0.7], [1.0, 1.5, -0.3, 0.7], [-1.0, -0.9, 0.9, 0.7]]:
		var side: float = float(c[0])
		var from: SvProjection.Vec2 = SvProjection.Vec2.new(p.x + float(c[1]), p.y + float(c[2]))
		var to: SvProjection.Vec2 = SvProjection.Vec2.new(from.x + side * float(c[3]), from.y - side * float(c[3]))
		if not fits.call(from, 0.2) or not fits.call(to, 0.2):
			continue
		# Watson's reach beyond it: 0.7 along and 0.2 down on the right, as on the lawn (mirrored on the left); else nearer the
		# viewer, where the deck's edge leaves room.
		var at: SvProjection.Vec2 = null
		for o: Array in [[0.7, 0.2], [0.4, 0.8], [0.0, 1.0], [0.9, 0.9]]:
			var cand: SvProjection.Vec2 = SvProjection.Vec2.new(to.x + float(o[0 if side > 0.0 else 1]), to.y + float(o[1 if side > 0.0 else 0]))
			if fits.call(cand, Actor.CAST_RADIUS):
				at = cand
				break
		if at == null:
			continue
		var plan: Dictionary = {"from": from, "to": to, "watson": at}
		if first.is_empty():
			first = plan
		var seen: bool = true
		for h: SvProjection.Vec2 in horses:
			if Ch4._behind_horse(from, h) or Ch4._behind_horse(to, h):
				seen = false
		if seen:
			return plan
	if not first.is_empty():
		return first
	var q: SvProjection.Vec2 = Helpers.walkable_near(ctx, SvProjection.Vec2.new(p.x + 0.9, p.y - 0.9))
	return {"from": q, "to": q, "watson": Helpers.walkable_near(ctx, SvProjection.Vec2.new(q.x + 0.7, q.y + 0.2))}


## 4.2's bucket going out of reach, as the bowl's did on the lawn (ADAPTATION, SV-Bowl prompt 05): Watson (sent to his place
## beyond it as the thirst was read) takes the rim at once: the hit, the slide along the screen's width in 0.3 s and the CLONG.,
## then the beat the lawn's Jack took to laugh; with a limit so that a Watson who cannot arrive does not hold the scene.
class ShoveStep extends Step:
	var bucket: PropEntity
	var to: SvProjection.Vec2
	var watson: String
	var _from: SvProjection.Vec2
	var _phase: String = "wait"
	var _t: float = 0.0

	const WAIT_MAX: float = 1.6
	const SLIDE: float = 0.3
	const HOLD: float = 0.5

	func _init(p_bucket: PropEntity, p_to: SvProjection.Vec2, p_watson: String) -> void:
		kind = "ShoveStep"
		bucket = p_bucket
		to = p_to
		watson = p_watson
		_from = SvProjection.Vec2.new(p_bucket.gx, p_bucket.gy)

	func update(dt: float, ctx: StoryScene) -> String:
		_t += dt
		var w: Actor = ctx.actor(watson)
		if _phase == "wait":
			if not (w.arrived or _t >= WAIT_MAX):
				return "running"
			_phase = "slide"
			_t = 0.0
			ctx.game.audio.play("hit")
			w.face_toward(bucket.gx, bucket.gy)
			w.emote("bark", 0.5)
		if _phase == "slide":
			var k: float = minf(_t / SLIDE, 1.0)
			bucket.set_grid_position(_from.x + (to.x - _from.x) * k, _from.y + (to.y - _from.y) * k)
			if k < 1.0:
				return "running"
			_phase = "hold"
			_t = 0.0
			ctx.say("CLONG.", SvProjection.Vec2.new(to.x, to.y), "#c8d0ff")
		return "done" if _t >= HOLD else "running"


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
		# Watson's first order, over him (its words are the objective's too): he is known by it ("MAN").
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("sailingQuays", {"at": "S", "face": "N"})
			ctx.add_actor("watson", "watson", "1", {"kind": "idle", "face": "player"})
			var w: Actor = ctx.actor("watson")
			ctx.say("BISCUIT, WATER, ROPE. TO THE GALLEYS, MAN.", SvProjection.Vec2.new(w.gx, w.gy), "#d8d4c8")),
		Errand.errand({
			"objective": "BISCUIT, WATER AND ROPE TO THE GALLEYS.",
			"counter": "STORES",
			"seed": 41,
			"kit": "saddle",
			# The plaza forks round Jack (QUAY_ARCS): the sweeps are the way round him; the short way cuts across his run.
			"walk": {"treatArcs": Ch4.QUAY_ARCS},
			"things": [
				# Biscuit from the bakers' ovens (west), water skins from the wells of the square
				# (middle), rope from the ropewalk (east) and at three pier heads, by the galleys.
				{"sprite": "biscuitSack", "label": "A SACK OF BISCUIT", "count": 11, "area": {"x": 1, "y": 13, "w": 17, "h": 42}},
				{"sprite": "waterskin", "label": "A WATER SKIN", "count": 7, "area": {"x": 20, "y": 36, "w": 17, "h": 18}},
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
		S.walk({"objective": "WALK TO THE BOW.", "goal": {"reach": "3", "label": "THE BOW"}}),
		S.say("watson", "SHIELD UP ON THE BEAT, MAN."),
		S.mini(func() -> MiniGame: return RhythmGame.parade(), {"won": {"sentiment": 8.0, "marvel": "THE FLEET LEAVING VENICE"}, "lost": {"sentiment": 2.0, "marvel": "THE FLEET LEAVING VENICE"}}),
		S.call_fn(func(ctx: StoryScene) -> void: ctx.actor("trumpeter").set_behavior({"kind": "idle", "face": "player"})),
		BandSteps.band_walk(blast, {
			"objective": "GO TO THE STERN. WATCH VENICE GO.",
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
	# Where the three horses stand (the pickups' markers): the bucket's staging keeps clear of them.
	var stalls: Array[String] = ["8", "2", "7"]
	return [
		S.stage("ship", [{"name": "watson", "who": "watson", "at": "5", "face": "W"}], {"at": "1"}),
		S.say("watson", "THIRSTY HORSES BELOW, MAN. EASY WITH THAT SKIFF."),
		S.mini(func() -> MiniGame: return ActionGames.BoatGame.new({"objective": "EASE THE SKIFF ALONGSIDE THE TRANSPORT WITHOUT SWAMPING IT", "won": "ALONGSIDE!", "mate": "watson"}), {"won": {"sentiment": 4.0}, "rough": {"sentiment": 2.0}}),
		S.carry("HAY AND WATER"),
		S.call_fn(func(ctx: StoryScene) -> void:
			# The horses stand where he feeds them: grey, bay, and Pierre's tall chestnut.
			for k: int in stalls.size():
				Helpers.place_object(ctx, "horse", stalls[k], null, k)
			# Watson comes aboard after the skiff and keeps beside him while he feeds them (ADAPTATION: so that he is by when
			# the bucket goes).
			var m: SvProjection.Vec2 = ctx.marker("1")
			var w: Actor = ctx.actor("watson")
			w.set_grid_position(m.x + 1.4, m.y - 0.3)
			w.set_behavior({"kind": "follow", "target": ctx.player, "distance": 1.4, "speed": 2.6, "side": 0.8})),
		S.walk(Ch4.hold_last_card({
			"objective": "FEED THE THREE HORSES BELOW DECK.",
			"pickups": [
				{"at": "8", "kind": "spot", "label": "A GREY HORSE", "text": "HE BITES THE PAW A LITTLE."},
				{"at": "2", "kind": "spot", "label": "A BAY HORSE", "text": "TOO SICK TO EAT. HE DRINKS."},
				{"at": "7", "kind": "spot", "label": "PIERRE'S HORSE", "text": "HE LOOKS DOWN A LONG WAY."},
			],
		})),
		S.drop_carried(),
		# The last horse is fed, whichever it was: the thirst, and the bucket beside him goes out of reach as the bowl did on the
		# lawn (the hit, the slide, the CLONG.), then Watson (ADAPTATION; no DRINK, no toll, no input asked).
		S.call_fn(func(ctx: StoryScene) -> void:
			var horses: Array[SvProjection.Vec2] = []
			for m: String in stalls:
				horses.append(ctx.marker(m))
			var plan: Dictionary = Ch4.shove_plan(ctx, horses)
			var b: PropEntity = Helpers.place_object(ctx, "bowl", plan["from"])
			var w: Actor = ctx.actor("watson")
			w.set_behavior({"kind": "goto", "to": plan["watson"], "speed": 3.4})
			ctx.insert([
				S.say("zampano", "(NOW I AM THIRSTY TOO.)"),
				Ch4.ShoveStep.new(b, plan["to"], "watson"),
				S.say("watson", "OOPS, MAN."),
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
	var at: Array = Ch4.RUMOUR_AT
	return [
		# Four men to ask along the deck, each where he stands (their spots are a little south of them); the marshal is at the bow.
		S.stage("ship", [
			{"name": "m1", "who": "knight", "at": SvProjection.Vec2.new(float(at[0][0]), float(at[0][1])), "face": "S"},
			{"name": "m2", "who": "pilgrim", "at": SvProjection.Vec2.new(float(at[1][0]), float(at[1][1])), "face": "E"},
			{"name": "jack", "who": "jack", "at": SvProjection.Vec2.new(float(at[2][0]), float(at[2][1])), "face": "W"},
			{"name": "m4", "who": "knight", "at": SvProjection.Vec2.new(float(at[3][0]), float(at[3][1])), "face": "N"},
			{"name": "marshal", "who": "bagnaskizMarshal", "at": "3", "face": "S"},
		], {"at": "S"}),
		S.say("voice", "EVERYBODY KNOWS. NOBODY AGREES."),
		S.walk(Ch4.hold_last_card({
			"objective": "ASK FOUR MEN WHERE THE FLEET IS GOING.",
			"pickups": [
				{"at": SvProjection.Vec2.new(float(at[0][0]), float(at[0][1]) + 0.4), "kind": "spot", "label": "A SERGEANT", "text": "\"BABYLON. THAT IS EGYPT, MY COUSIN SAYS.\""},
				{"at": SvProjection.Vec2.new(float(at[1][0]), float(at[1][1]) + 0.4), "kind": "spot", "label": "A PILGRIM", "text": "\"ALEXANDRIA. THE RICHEST PORT IN THE WORLD.\""},
				{"at": SvProjection.Vec2.new(float(at[2][0]), float(at[2][1]) + 0.4), "kind": "spot", "label": "JACK", "text": "\"JERUSALEM! BY TUESDAY! I HEARD IT FROM A COOK!\""},
				{"at": SvProjection.Vec2.new(float(at[3][0]), float(at[3][1]) + 0.4), "kind": "spot", "label": "A KNIGHT", "text": "\"NOWHERE, UNTIL THE DEBT IS PAID.\""},
			],
		})),
		S.walk({"objective": "ASK THE MARSHAL AT THE BOW.", "goal": {"reach": "3", "radius": 1.1, "label": "THE MARSHAL"}}),
		S.say("marshal", "ZARA FOR VENICE. IN RETURN THE DOGE WAITS FOR HIS MONEY."),
		S.say("zampano", "AND JERUSALEM?"),
		S.say("marshal", "IF THE HOST BREAKS UP, NOBODY GOES ANYWHERE."),
		S.fx({"flags": {"heardZara": true}}),
		# The last nights at sea: the stores a squall scattered (an errand, the Green Zone's treats and bully): ADAPTATION.
		S.card("A SQUALL", "THE DECKS ARE CLOSE ENOUGH TO CROSS.", {"color": C.cyan, "seconds": 2.4}),
		S.call_fn(func(ctx: StoryScene) -> void:
			ctx.set_stage("deckToDeck", {"at": "S", "face": "N"})
			ctx.add_actor("marshal", "bagnaskizMarshal", "1", {"kind": "idle", "face": "player"})
			# His one order, over him (its words are the objective's too).
			var m: Actor = ctx.actor("marshal")
			ctx.say("BRING BACK BISCUIT, ROPE AND WATER SKINS.", SvProjection.Vec2.new(m.gx, m.gy), Config.C.orange)),
		Errand.errand({
			"objective": "CROSS THE DECKS FOR BISCUIT, ROPE AND WATER.",
			"counter": "STORES",
			"seed": 43,
			"kit": "coif",
			# The planks that join the ships are laid with treats (DECK_ARCS), two ways on to where Watson squats.
			"walk": {"treatArcs": Ch4.DECK_ARCS},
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
		S.say("marshal", "THAT IS WHAT HOLDS US TOGETHER. BISCUIT."),
		S.mini(func() -> MiniGame: return RhythmGame.rowing(), {"won": {"sentiment": 4.0}, "lost": {"sentiment": 1.0}}),
		S.card("ZARA", "THE EVE OF SAINT MARTIN, 1202", {"color": C.orange, "seconds": 2.2}),
		S.say("zampano", "THERE WERE FOUR DESTINATIONS, AND WE WENT TO A FIFTH.", {"remembered": true}),
	]
