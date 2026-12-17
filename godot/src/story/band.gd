## Port of src/story/band.ts
## The One-Dog Band in the story scenes (systems/campaign/band.gd): the instruments' sounds, and finding one. A find
## belongs to the scene's attempt, saved with the scene like everything else (a replay's finds are merged into the save
## by StoryFlow); it never counts for the story: never a pickup, never a meter, a marvel or a flag. Each is played by
## the action button (or B) near it, in a calm walk the player can leave by its goal without playing it (`band_spot`,
## `band_walk`).
##
## Godot (the design note of phase 08): `class_name BandSteps` (CampaignBand is systems/campaign/band.gd). A `BandPart`
## is a String (a BandId or "radiator"); a BandSpotDef is a Dictionary with the TS's keys (`id`, `at`: (ctx) -> Vec2,
## `radius`, `hintRadius`, `hint`, `thing`: (ctx) -> BandThing, `play`: (ctx) -> void, `answer`: {after, play}); the
## TS's BandSpot (`{ onPerform, onUpdate }`, which a script spreads into a walk's options) is a Dictionary
## {"onPerform": Callable, "onUpdate": Callable}, in that order (`opts.merged(spot, true)` is the TS's spread). The
## spot's closure state (`hinted`, `answering`, `plays`) is the inner class `SpotState`, which its lambdas capture
## (godot/CLAUDE.md, rule 7). `bandSpot` and `bandWalk` are helpers of the recording mode (story/steps/s.gd's header):
## each notes its call first; `bandWalk` returns `S.walk(...)`, the factory's step (or its token while recording).
class_name BandSteps
extends RefCounted


## The instrument's (or the radiator's) sound, every time it is struck (`delay` s from now).
static func play_instrument(ctx: StoryScene, id: String, rate: float = 1, delay: float = 0) -> void:
	ctx.game.audio.play(BandSounds.BAND_SOUND[id], {"always": true, "rate": rate, "delay": delay})


## The radiator's knock, a little uneven (STORY.BAND.KNOCK_RATES, KNOCK_GAPS), and the thing shaking.
static func knock_radiator(ctx: StoryScene, thing: BandThing) -> void:
	for k: Dictionary in CampaignBand.radiator_knock(Config.STORY.BAND.KNOCK_RATES, Config.STORY.BAND.KNOCK_GAPS):
		BandSteps.play_instrument(ctx, "radiator", float(k["rate"]), float(k["at"]))
	if thing != null:
		thing.strike()


## Played in this attempt (or in the saved campaign, on a replay).
static func band_played(ctx: StoryScene, id: String) -> bool:
	return bool(ctx.state["band"]["radiator"]) if id == "radiator" else CampaignBand.has_instrument(ctx.state, id)


## The instrument of a BandId (INSTRUMENTS.find).
static func _instrument(id: String) -> CampaignBand.Instrument:
	for i: CampaignBand.Instrument in CampaignBand.INSTRUMENTS:
		if i.id == id:
			return i
	return null


## He found an instrument: told once, kept in the Wonders Book. Finding it again does nothing. `after`: seconds to wait
## before telling (a close-up showing first, in the same place).
static func discover_instrument(ctx: StoryScene, id: String, after: float = 0) -> bool:
	if not CampaignBand.find_instrument(ctx.state, id):
		return false
	var instrument_name: String = BandSteps._instrument(id).name
	ctx.notice("ONE-DOG BAND: %s" % instrument_name, Config.C.pink, after)
	# Where to play it: told with the first one found, and with the band complete.
	var band: Dictionary = ctx.state["band"]
	if (band["found"] as Array).size() == 1:
		ctx.notice("PLAY IT IN THE WONDERS BOOK (PAUSE)", Config.C.pink, after + 0.5)
	elif CampaignBand.finale_unlocked(band):
		ctx.notice("THE WHOLE BAND PLAYS IN THE WONDERS BOOK", Config.C.pink, after + 0.5)
	return true


## He struck the radiator: the band's drummer, told once (`after` as for an instrument), with how many instruments the
## band still lacks, and where the band is if he has found none yet.
static func discover_radiator(ctx: StoryScene, after: float = 0) -> bool:
	if not CampaignBand.strike_radiator(ctx.state):
		return false
	var band: Dictionary = ctx.state["band"]
	var missing: int = CampaignBand.BAND_IDS.size() - (band["found"] as Array).size()
	ctx.notice("ONE-DOG BAND: A DRUMMER", Config.C.pink, after)
	if CampaignBand.finale_unlocked(band):
		ctx.notice("THE WHOLE BAND PLAYS IN THE WONDERS BOOK", Config.C.pink, after + 0.5)
	else:
		ctx.notice("ONE MORE INSTRUMENT AND THE BAND PLAYS" if missing == 1
			else "%d MORE INSTRUMENTS AND THE BAND PLAYS" % missing, Config.C.pink, after + 0.5)
	if (band["found"] as Array).size() == 0:
		ctx.notice("THE BAND IS IN THE WONDERS BOOK (PAUSE)", Config.C.pink, after + 1)
	return true


## Played on the stage: found at once (the first time), its close-up after the playing's own words
## (STORY.BAND.SHOW_DELAY), told after the close-up (its own time), all in the same place on the screen and all on the
## scene's clock, so a walk that ends meanwhile loses nothing. `shown`: () -> bool, the close-up shows only if no later
## playing asked for it again (it would start over).
static func _found(ctx: StoryScene, id: String, shown: Callable) -> void:
	var after: float = Config.STORY.BAND.SHOW_DELAY + Config.STORY.SHOWCASE.SECONDS
	if id == "radiator":
		BandSteps.discover_radiator(ctx, after)
	else:
		BandSteps.discover_instrument(ctx, id, after)
	var scene: WeakRef = weakref(ctx)
	var show_later: Callable = func() -> void:
		var c: StoryScene = scene.get_ref()
		if c != null and shown.call():
			BandSteps.show_instrument(c, id)
	ctx.later(Config.STORY.BAND.SHOW_DELAY, show_later)


## The Book's drawing of it, close up over the walk, with its line.
static func show_instrument(ctx: StoryScene, id: String) -> void:
	var line: String = CampaignBand.RADIATOR.line if id == "radiator" else BandSteps._instrument(id).line
	ctx.showcase.show_texture(BandArt.close_up_art(id), line)


## A spot's closure state (the TS's `let`s of bandSpot).
class SpotState extends RefCounted:
	var hinted: bool = false
	## An answer is on its way (a second bark meanwhile gets no second one).
	var answering: bool = false
	## Playings so far: only the last one's close-up shows.
	var plays: int = 0
	var def: Dictionary

	func _init(p_def: Dictionary) -> void:
		def = p_def

	func reveal(ctx: StoryScene) -> void:
		plays += 1
		var n: int = plays
		var st: SpotState = self
		BandSteps._found(ctx, str(def["id"]), func() -> bool: return n == st.plays)


## A spot (made inside the sub-level's `script()`, so a restart starts it afresh): the action button or B within reach
## plays it, every time; the first time finds it for the attempt. Only a deliberate press does: walking past, a sword
## or a shield does nothing, and the autopilot never presses there. Gives {"onPerform": (ctx, w, mode) -> bool,
## "onUpdate": (ctx, w, dt) -> void}.
static func band_spot(def: Dictionary) -> Dictionary:
	if S.is_recording():
		S.note("bandSpot", [def])
	var st: SpotState = SpotState.new(def)
	var on_perform: Callable = func(ctx: StoryScene, _w: WalkStep.WalkState, mode: String) -> bool:
		return BandSteps._spot_perform(st, ctx, mode)
	var on_update: Callable = func(ctx: StoryScene, _w: WalkStep.WalkState, _dt: float) -> void:
		BandSteps._spot_update(st, ctx)
	return {"onPerform": on_perform, "onUpdate": on_update}


static func _spot_perform(st: SpotState, ctx: StoryScene, mode: String) -> bool:
	var def: Dictionary = st.def
	if mode != "scene" and mode != "bark":
		return false
	var p: SvProjection.Vec2 = (def["at"] as Callable).call(ctx)
	var dx: float = p.x - ctx.player.gx
	var dy: float = p.y - ctx.player.gy
	var radius: float = float(def["radius"]) if def.get("radius") != null else Config.STORY.BAND.INSPECT_RADIUS
	if JsMath.hypot(dx, dy) > radius:
		return false
	ctx.player.face(SvProjection.dir_from_grid_vector(dx, dy, ctx.player.facing))
	if not BandSteps.band_played(ctx, str(def["id"])):
		ctx.hush_music()
	(def["play"] as Callable).call(ctx)
	var answer: Variant = def.get("answer")
	if answer == null:
		st.reveal(ctx)
	elif not st.answering:
		st.answering = true
		var scene: WeakRef = weakref(ctx)
		var answer_later: Callable = func() -> void:
			var c: StoryScene = scene.get_ref()
			st.answering = false
			if c == null:
				return
			(answer["play"] as Callable).call(c)
			st.reveal(c)
		ctx.later(float(answer["after"]), answer_later)
	return true


static func _spot_update(st: SpotState, ctx: StoryScene) -> void:
	var def: Dictionary = st.def
	var played: bool = BandSteps.band_played(ctx, str(def["id"]))
	var thing_fn: Variant = def.get("thing")
	var t: BandThing = (thing_fn as Callable).call(ctx) if thing_fn is Callable and (thing_fn as Callable).is_valid() else null
	if t != null:
		t.cue = not played
	if st.hinted or played:
		return
	var p: SvProjection.Vec2 = (def["at"] as Callable).call(ctx)
	var hint_radius: float = float(def["hintRadius"]) if def.get("hintRadius") != null else Config.STORY.BAND.HINT_RADIUS
	if JsMath.hypot(p.x - ctx.player.gx, p.y - ctx.player.gy) <= hint_radius:
		# Said over the thing itself, clear of the close-up and the notices at the top.
		st.hinted = true
		ctx.say(str(def["hint"]), p, Config.C.pink)


## A calm walk of its own around an instrument: play it (the action, `action`, near it), or walk on to the goal: the
## goal ends the walk whether it was played or not. Elsewhere the action says "..." (a LOOK at nothing); with
## `action: 'BARK'` it is his plain bark. (`spot`: band_spot's Dictionary; `def`: {objective, goal, noRun, speed,
## forage, action?, onUpdate?}.)
static func band_walk(spot: Dictionary, def: Dictionary) -> Step:
	if S.is_recording():
		S.note("bandWalk", [spot, def])
	var action: String = str(def["action"]) if def.get("action") != null else "LOOK"
	var def_update: Variant = def.get("onUpdate")
	var spot_update: Callable = spot["onUpdate"]
	var on_update: Callable = func(ctx: StoryScene, w: WalkStep.WalkState, dt: float) -> void:
		spot_update.call(ctx, w, dt)
		if def_update is Callable and (def_update as Callable).is_valid():
			(def_update as Callable).call(ctx, w, dt)
	var on_action: Variant = null
	if action != "BARK":
		on_action = func(ctx: StoryScene, _w: WalkStep.WalkState) -> void:
			ctx.say("...", SvProjection.Vec2.new(ctx.player.gx, ctx.player.gy))
	return S.walk({
		"objective": def.get("objective"),
		"goal": def.get("goal"),
		"noRun": def.get("noRun"),
		"speed": def.get("speed"),
		"forage": def.get("forage"),
		"action": action,
		"onAction": on_action,
		"onPerform": spot["onPerform"],
		"onUpdate": on_update,
	})


## An instrument stood on the stage (gone with the stage), returned so the scene can play it.
static func place_thing(ctx: StoryScene, thing_kind: String, at: SvProjection.Vec2, z: float = 0) -> BandThing:
	var e: BandThing = BandThing.new(thing_kind, at.x, at.y, z)
	ctx.world.add_entity(e)
	return e
