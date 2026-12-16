## Test-only (tests/unit/test_chapter_scripts.gd): a made-up level, 9, scripted through S with every factory and every
## shape the skeleton records, for the chapters' checks to run on before any chapter is ported. Its expected records
## were written by hand from docs/godot-port/reference/skeleton-format.md, as the TS dump would write them for a TS
## twin of this file: samples/campaign/skeleton/9.1.json and 9.2.json, text/9.1.json and 9.2.json, chapters.json, and
## literals/ch9.json (this file's uppercase string literals, as scripts/godot/chapter_strings.mjs lists a TS
## chapter's, with the template parts a TS twin would have where this file formats with `%` or joins with `+`).
## `walk` and `mini` (phases 08 and 10) and the helpers (errand, lullWalk, bandSpot, sounder, blockGap) are stood in
## for by `S.record` and `S.note`, as their ports will record them.
extends RefCounted

const C := Config.C


## The level, as a chapter file builds its ChapterDef.
static func chapter() -> CampaignTypes.ChapterDef:
	var ch := CampaignTypes.ChapterDef.new()
	ch.number = 9
	ch.title = "The sample"
	ch.menu_title = "Sample"
	ch.intro = "A LEVEL THE TESTS MADE UP. NOBODY PLAYS IT."
	ch.cast = "WATSON AS HIMSELF; JACK AS A SAMPLE"
	ch.theme = "greenzone"
	ch.music = "greenzone"
	var lines: Array[String] = ["MINE, SIGNOR!", "TOO SLOW!"]
	var raiders: Array[CampaignTypes.RaiderDef] = [CampaignTypes.RaiderDef.new("jack", "jack", lines)]
	ch.raiders = raiders
	ch.professor = {"text": "A SAMPLE, YOU UNDERSTAND, IS NOT A LEVEL.", "after": "9.1"}
	var none: Callable = func() -> Array[Step]: return []
	var every: Callable = func() -> Array[Step]: return _every_factory()
	var text: Callable = func() -> Array[Step]: return _text_everywhere()
	ch.sub_levels.append(CampaignTypes.SubLevelDef.new("9.0", "The sample walk", "A WALK, NOT A SCRIPT.",
		"ADAPTATION.", none, 1))
	ch.sub_levels.append(CampaignTypes.SubLevelDef.new("9.1", "Every factory", "EVERY STEP OF THE VOCABULARY, ONCE.",
		"ADAPTATION. TEST ONLY.", every))
	ch.sub_levels.append(CampaignTypes.SubLevelDef.new("9.2", "Text everywhere", "EVERY KIND OF TEXT THE SKELETON HOLDS.",
		"ADAPTATION. TEST ONLY.", text))
	return ch


## 9.1: every factory of S once (some twice), with the shapes their arguments take, and every factory with a default
## called once without it.
static func _every_factory() -> Array[Step]:
	var nothing: Callable = func(_ctx: StoryScene) -> void: pass
	var left: Callable = func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("choice") == "left"
	var never: Callable = func(_s: Dictionary) -> bool: return false
	var timed: Dictionary = {"color": C.green, "seconds": 1.8}
	return [
		S.stage("neighborhood", [{"name": "watson", "who": "watson", "at": SvProjection.Vec2.new(4.5, 19.4), "face": "NW"},
			{"name": "jack", "who": "jack", "at": "3", "behavior": {"kind": "idle", "face": "player"}}],
			{"skin": "plain", "at": SvProjection.Vec2.new(3.5, 18.5), "face": "E"}),
		S.call_fn(nothing),
		S.card("", "A CARD WITH NO TITLE", timed.merged({"dim": 0.9, "seconds": 2}, true)),
		S.card("ONLY A TITLE"),
		S.card("ABOVE", "AND BELOW", {"above": "SOMEONE HAS ALREADY WRITTEN", "seconds": 2}),
		S.say("watson", "OOPS, MAN."),
		S.say("zampano", "A LINE WITH EFFECTS.", {"fx": {"sentiment": -5, "marvel": ["A MARVEL", "ANOTHER MARVEL"],
			"item": "AN ITEM", "flags": {"seen": true, "count": 2.5}}}),
		S.prof("A LESSON, YOU UNDERSTAND."),
		S.ask("jack", "WHICH WAY?", [
			{"label": "LEFT.", "then": [S.say("jack", "LEFT IT IS."), S.sound("hit")]},
			{"label": "RIGHT.", "locked": "THE RIGHT IS SHUT", "effects": {"standing": 1, "value": "A VALUE"}},
			{"label": "NEITHER.", "saysInstead": "I STAY HERE.", "cost": 10,
				"effects": {"remembered": "A MEMORY", "shard": "A SHARD", "unlock": "x", "coins": 3}},
		]),
		S.fx({"supervillained": 2, "grace": -1, "marvel": "ONE MARVEL", "flags": {"choice": "left"}}),
		S.wait(1.2),
		S.branch(left, [S.say("zampano", "LEFT."), S.shake()], [S.flash(0xff0000)]),
		S.branch(never, [S.objective("AN OBJECTIVE")]),
		S.sound("hurt"),
		S.shake(3),
		S.flash(),
		S.actor("cat", "cat", "4"),
		S.actor("dog", "jack", SvProjection.Vec2.new(-1.5, 0), {"kind": "wander", "radius": 2}, "SW"),
		S.behave("cat", {"kind": "flee", "speed": 3.25}),
		S.remove("dog"),
		S.move("zampano", SvProjection.Vec2.new(12.5, 7.4)),
		S.move_async("watson", "5", 8, true),
		S.face("watson", "S"),
		S.skin("zampanoKnight"),
		S.emote("watson"),
		S.emote("zampano", "hurt"),
		S.carry("A BUCKET"),
		S.drop_carried(),
		S.stage("home"),
		S.move_async("cat", "6"),
		S.say("zampano", "THERE WAS A SAMPLE, AND IT FELT LIKE A LEVEL.", {"remembered": true}),
	]


## 9.2: the later phases' factories and the helpers (stood in for), every kind of text, the notes before a call and
## after the last one, a step no script reaches, `%` formats and `+` joins.
static func _text_everywhere() -> Array[Step]:
	var nothing: Callable = func(_ctx: StoryScene) -> void: pass
	var heard: Callable = _sounder("...A RATTLE...", C.cyan)
	var lost: int = 3
	var told: Callable = func(ctx: StoryScene) -> void: ctx.notice(
		"%d SACKS WENT TO THE SHIPS. WE SWORE. THEY DID NOT." % lost, C.orange)
	var short: Callable = func(ctx: StoryScene) -> void: ctx.notice(
		"HE CANNOT WAKE UP YET. SUPERVILLAINED %d: %d SHORT OF %d." % [91, 1, 90], C.orange)
	var left: Callable = func(ctx: StoryScene) -> void: ctx.notice(str(lost) + " TREATS LEFT", C.cyan)
	var unused: Step = S.say("nobody", "A LINE NO SCRIPT REACHES.")
	var steps: Array[Step] = [
		S.say("santina", "HELLO, " + "ZAMPANO."),
		_walk({"objective": "FIND THE BALL", "goal": {"reach": "6", "label": "THE BALL"}, "action": "SNIFF",
			"counter": "BALLS", "pickups": [
				{"at": "1", "label": "A BONE", "text": "IT IS OLD.", "effects": {"item": "A BONE"}},
				{"at": "2", "label": "A STICK"},
				{"at": "3", "kind": "spot", "effects": {"coins": 1}},
			],
			"caughtText": "CAUGHT!", "caught": "restart", "pace": {"broken": {"title": "TOO FAST", "text": "SLOW DOWN."}, "max": 3},
			"thirst": {"mirage": "WATER?"},
			"fight": {"routLines": ["OFF!", "AWAY!"], "knockedText": "DOWN!", "swordCostText": "A SWORD COSTS",
				"swordCost": {"sentiment": -2, "remembered": "A BLADE"}, "cutOffLines": ["CUT!"],
				"trickLines": {"squat": "SQUAT!", "yuck": "YUCK!"}, "tollLines": {"took": "MINE!", "stopped": 3}},
			"noRun": null, "onUpdate": heard, "onAction": told}),
		_mini(func() -> Variant: return null, {"won": {"marvel": "A WON MARVEL"}, "rough": {"sentiment": -1},
			"lost": {"item": "A LOST THING"}, "music": "level3"}),
		_errand({"seed": 7, "objective": "FETCH THREE " + "THINGS", "counter": "THINGS", "things": [
				{"label": "A JUG", "effects": {"value": "A JUG'S WORTH"}}, {"label": "A ROPE"}, 5],
			"fight": {"knockedText": "OUCH!"}, "walk": {"action": "TAKE", "onUpdate": short}}),
		_lull_walk({"objective": "SPEAK IN THE LULL", "action": "SPEAK", "source": "preacher",
			"noise": ["TAKE THE CROSS!", "GO!"], "noiseLabel": "SERMON", "need": 2, "onGood": nothing,
			"drowned": "NOBODY HEARS", "actText": "HEAR ME!"}),
		_lead({"path": ["1", "2"], "action": null, "onAction": null, "pickups": null}),
		S.card("THE END", "OF THE SAMPLE", {"color": C.yellow, "seconds": 1.6}),
	]
	_block_gap({"x0": 1, "x1": 2.5, "y0": 3, "y1": 4})
	_band_spot({"id": "radiator", "at": nothing, "hint": "THE RADIATOR KNOCKS", "play": left})
	return steps


# The stand-ins: `walk` and `mini` as S will record them (phases 08 and 10), the helpers' notes as their ports will
# write them (S's header), each returning what the TS returns.

static func _walk(def: Dictionary) -> Step:
	return S.record("walk", [def])


static func _mini(factory: Callable, opts: Dictionary = {}) -> Step:
	return S.record("mini", [factory, opts])


static func _sounder(text: String, color: String = C.cyan, every: float = 1.6) -> Callable:
	if S.is_recording(): S.note("sounder", [text, color, every])
	return func(_ctx: StoryScene, _where: SvProjection.Vec2, _dt: float) -> void: pass


static func _errand(def: Dictionary) -> Step:
	if S.is_recording(): S.note("errand", [def])
	return S.call_fn(func(_ctx: StoryScene) -> void: pass)


static func _lull_walk(o: Dictionary) -> Step:
	if S.is_recording(): S.note("lullWalk", [o])
	return _walk({"objective": o["objective"], "action": o["action"], "need": 0, "pilot": o["onGood"]})


static func _lead(o: Dictionary) -> Step:
	if S.is_recording(): S.note("followLeader", [o])
	return _walk({"objective": "FOLLOW HIM", "action": o.get("action"), "onAction": o.get("onAction"),
		"pickups": o.get("pickups")})


static func _block_gap(gap: Dictionary) -> Callable:
	if S.is_recording(): S.note("blockGap", [gap])
	return func(_ctx: StoryScene) -> bool: return false


static func _band_spot(def: Dictionary) -> Dictionary:
	if S.is_recording(): S.note("bandSpot", [def])
	return {"onPerform": def["play"], "onUpdate": def["at"]}
