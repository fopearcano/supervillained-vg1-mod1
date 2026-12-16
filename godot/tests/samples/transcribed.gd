## Test-only (tests/unit/test_chapter_scripts.gd): two real sub-levels' scripts written through S statement for
## statement from the TS (src/content/campaign/chapters/ch1.ts's 1.1 and ch8.ts's 8.2), so that S's recording mode is
## compared with the TS dump's own records (godot/tests/fixtures/campaign/skeleton/1.1, 8.2 and text/1.1, 8.2) before
## any chapter is ported. Only what the skeleton records is written out: the closures (a `call`'s function, the walk's
## hooks, the band spot's) are stand-ins that do nothing (the records hold "<fn>" for any function), `walk` (phase 08)
## is stood in for by `S.record`, and `bandSpot` (phase 11) by its note. Not a port: ch1.gd (phase 08) and ch8.gd are.
extends RefCounted

const C := Config.C


## 1.1, A bucket on his head (ch1.ts).
static func script_1_1() -> Array[Step]:
	var call_stand_in: Callable = func(_ctx: StoryScene) -> void: pass
	var on_action: Callable = func(_ctx: StoryScene, _w: Variant) -> void: pass
	var on_update: Callable = func(_ctx: StoryScene, _w: Variant, _dt: float) -> void: pass
	return [
		# On the park's lawn by the children's sandpit, below the lane: the ivy gate is a long walk up.
		S.stage("neighborhood", [{"name": "watson", "who": "watson", "at": SvProjection.Vec2.new(4.5, 19.4), "face": "NW"}],
			{"skin": "plain", "at": SvProjection.Vec2.new(3.5, 18.5), "face": "E"}),
		S.call_fn(call_stand_in),
		S.card("", "AFTER THE WALK, ON THE LAWN, HE DOZES OFF...", {"color": C.green, "seconds": 1.8, "dim": 0.9}),
		S.sound("hit"),
		S.shake(3),
		S.call_fn(call_stand_in),
		S.card("CLONK", "SOMETHING HAS COME DOWN OVER HIS HEAD", {"color": C.yellow, "seconds": 1.6, "dim": 0.2}),
		S.say("watson", "OOPS, MAN. THE KIDS LEFT THEIR SAND BUCKET. IT SUITS YOU."),
		_walk({
			"objective": "WALK HOME TO THE IVY GATE. KEEP YOUR HEAD UP",
			"goal": {"reach": "6", "label": "THE IVY GATE", "landmark": {"style": "ivy", "orientation": "NE"}},
			"noRun": true,
			"action": "BARK",
			"onAction": on_action,
			"onUpdate": on_update,
		}),
		S.call_fn(call_stand_in),
		S.card("", "A PAW COMES IN FROM OUTSIDE THE FRAME", {"color": C.green, "seconds": 0.9, "dim": 0}),
		S.sound("hurt"),
		S.flash(),
		S.shake(8),
		S.call_fn(call_stand_in),
		S.card("SLAP!", "THE BUCKET ROLLS AWAY ACROSS THE LANE", {"color": C.red, "seconds": 1.4, "dim": 0.2}),
		S.say("confusione", "YOU WERE WALKING INTO THE HEDGE WITH A BUCKET ON. THE WHOLE LANE SAW."),
		S.say("zampano", "I WAS KEEPING MY HEAD UP."),
		S.say("confusione", "THE GATE IS RIGHT HERE. IT IS ALWAYS RIGHT HERE. GO HOME."),
		# Home through the ivy gate: up to the gap, then under the arch to the lane beyond.
		S.move("zampano", SvProjection.Vec2.new(12.5, 7.4)),
		S.move("zampano", SvProjection.Vec2.new(12.5, 5.4)),
		S.say("zampano", "THERE WAS A BUCKET, AND IT FELT LIKE A HELMET.", {"remembered": true}),
	]


## 8.2, What he can tell (ch8.ts).
static func script_8_2() -> Array[Step]:
	var stand_in: Callable = func(_ctx: StoryScene) -> void: pass
	var at_stand_in: Callable = func() -> Variant: return null
	var oath: Callable = func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("oath") == "enforced"
	var kept: Callable = func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("lamp") == "kept"
	var declared: Callable = func(s: Dictionary) -> bool: return (s["flags"] as Dictionary).get("lamp") == "declared"
	# The radiator: LOOK (or B) beside it and he knocks on it; it knocks back, a little unevenly.
	var _knock: Dictionary = _band_spot({
		"id": "radiator",
		"at": at_stand_in,
		"hint": "THE RADIATOR KNOCKS",
		"thing": at_stand_in,
		"play": stand_in,
	})
	return [
		S.call_fn(stand_in),
		S.shake(2),
		S.card("UNDER THE DESK", "HIS BED, AND THE RED BALL IN IT. NO ARMOUR. NOTHING CAME BACK WITH HIM, EXCEPT THE STORY.",
			{"color": "#f0d8a0", "seconds": 2.4}),
		S.call_fn(stand_in),
		S.call_fn(stand_in),
		S.prof("...AND CLARI WENT HOME TO PICARDY AND WROTE IT ALL DOWN. HIS WAY."),
		S.say("confusione", "SO. TELL IT. FROM THE BEGINNING. AND THE OATH: WHO SAID WHAT?"),
		S.branch(oath,
			[S.say("zampano", "\"NO HAND ON A WOMAN! YOU SWORE!\""), S.say("zampano", "I SAID THAT. IN THE LULL. IN MY OWN WORDS."),
				S.say("confusione", "I HEARD YOU. YOU BARK IN YOUR SLEEP.")],
			[
				S.say("zampano", "\"YOU SWORE AN OATH! LET HER GO!\""),
				S.say("zampano", "...THAT WAS NIKETAS. IT WAS HIS DOORWAY. I SAID NOTHING."),
				S.say("confusione", "THEN THAT IS THE STORY. TELL IT THAT WAY."),
			]),
		S.branch(kept, [S.say("zampano", "I KEPT A LAMP UNDER MY CLOAK. IT IS NOT HERE. IT WAS NEVER MINE.")]),
		S.branch(declared, [S.say("zampano", "I CARRIED A LAMP TO A PILE. I DO NOT KNOW WHOSE HOUSE IT IS IN NOW.")]),
		S.call_fn(stand_in),
		S.fx({"sentiment": 10, "flags": {"told": true}}),
		# Grace: how faithfully he kept the forms he swore to shows in how he tells it.
		S.call_fn(stand_in),
		S.call_fn(stand_in),
		S.wait(1.2),
		S.card("THE DOOR", "THE CAT HOLDS IT OPEN", {"color": C.green, "seconds": 1.8}),
		S.say("zampano", "THERE WAS A STORY, AND I WAS IN IT, SMALLER THAN I THOUGHT.", {"remembered": true}),
	]


## `walk` as S will record it (phase 08).
static func _walk(def: Dictionary) -> Step:
	return S.record("walk", [def])


## `bandSpot`'s note, as its port will write it (phase 11), and hooks standing for the TS's.
static func _band_spot(def: Dictionary) -> Dictionary:
	if S.is_recording(): S.note("bandSpot", [def])
	return {"onPerform": def["play"], "onUpdate": def["play"]}
