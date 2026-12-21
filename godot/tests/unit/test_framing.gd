extends TestCase
## Godot-only (SV-Bowl prompt 13, the reading between scenes: SV-Bowl/FRAMING.md): the cards StoryFlow shows around the
## scenes, as the live copy has them. What it holds:
## - every scene's entry card (`happens`) is one short cue (60 characters at most: never a sideways body), shown once on
##   its card and never again as a card inside its own scene; 1.0's park page stays the level's and the walk's;
## - a level entered fresh at its first scene (levels 2 to 8) shows one card: LEVEL N, the level's title, its opening line,
##   then the scene's id, title and cue; the scene's card alone is three blocks with no opening; level_card is the TS's;
## - the Professor's card keeps the portrait, the name (and an `after` attribution when one is given) over his one line;
## - the ending's title follows the 7.8 oath alone (THE KNIGHT only for `enforced`; the meters, the lamp, the lawn and the
##   drawing never choose it), its body is the title's, the two notes pair one Grace line (high / mid / low) with one
##   Standing line (fond / fair / the marshal) at the configured thresholds (40 and 70, 35 and 60, both sides of each),
##   then the Values and Marvels counts, Supervillained and Grace, THE END;
## - every ending (both titles, the meters' extremes) keeps its meter group (the notes, the counts, the meters) together
##   on one page and above TAP TO CONTINUE, upright and sideways, on one page wherever it fits;
## - the bedtime thought (1.5) is in 1.5 alone: in no card, opening, aside, ending or other scene's text; no card of level
##   8 or of the ending mentions the last drink or a bowl, and no ending body explains the lawn or calls the witness silent.

const THOUGHT: String = "IF I WERE A KNIGHT, THEY'D LET ME DRINK."
## FRAMING.md "After 8.4".
const KNIGHT_BODY: String = "ZAMPANO SPOKE WHEN THE STREET FELL QUIET. TOMORROW HE CAN DO IT AGAIN."
const WITNESS_BODY: String = "NIKETAS SPOKE. UNDER THE DESK, ZAMPANO GAVE HIM BACK HIS WORDS."
## FRAMING.md "Exact meter copy": Grace's column, then Standing's.
const GRACE_LINES: Dictionary = {
	"high": "HE KEPT EVEN THE PROMISES NOBODY CHECKED.",
	"mid": "HE KEPT MOST. THE REST NEEDS A LONG EXPLANATION.",
	"low": "EVERYONE FORGAVE HIM. HE HASN'T QUITE MANAGED IT.",
}
const STANDING_LINES: Dictionary = {
	"high": "THE CAMP REMEMBERS HIM FONDLY.",
	"mid": "THE CAMP REMEMBERS HIM. MORE OR LESS.",
	"low": "THE MARSHAL REMEMBERS WHO SPOKE AGAINST HIM.",
}


func _init() -> void:
	# The Professor's face (the cards' portrait, measured by the layouts).
	if not Textures.textures.has("professorFace_0"):
		Build.build_global_textures("current")


## A card line's text: a String, or the spans Names.with_names made, joined.
static func _text(line: Dictionary) -> String:
	var t: Variant = line["text"]
	if t is Array:
		var out: String = ""
		for sp: Dictionary in (t as Array):
			out += str(sp["text"])
		return out
	return str(t)


static func _texts(lines: Array) -> Array[String]:
	var out: Array[String] = []
	for l: Dictionary in lines:
		out.append(_text(l))
	return out


## A scene's player-facing strings as recorded (campaign/text/<id>.json): the cases.
static func _scene_text(id: String) -> Array:
	return (Fixtures.load("campaign/text/" + id) as Array) if FileAccess.file_exists(
		"res://tests/fixtures/campaign/text/%s.json" % id) else []


static func _state(oath: Variant, grace: float, standing: float) -> Dictionary:
	var s: Dictionary = CampaignRules.new_campaign()
	if oath != null:
		(s["flags"] as Dictionary)["oath"] = oath
	(s["meters"] as Dictionary)["grace"] = grace
	(s["meters"] as Dictionary)["standing"] = standing
	return s


## The six notes.
static func _notes() -> Array[String]:
	var out: Array[String] = []
	for d: Dictionary in [GRACE_LINES, STANDING_LINES]:
		for k: String in d:
			out.append(str(d[k]))
	return out


# --- the entry cards ------------------------------------------------------------------------------------------------

func test_every_scene_s_entry_card_is_one_short_cue_shown_once_and_not_again_as_a_card_in_its_scene() -> void:
	var n: int = 0
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		for sub: CampaignTypes.SubLevelDef in ch.sub_levels:
			n += 1
			var cue: String = sub.happens
			check(cue.length() <= int(StoryCardScene.LONG_TEXT), "%s: a short cue (%d characters)" % [sub.id, cue.length()])
			check_eq(cue, cue.to_upper(), sub.id + ": uppercase")
			check(cue.ends_with("."), sub.id + ": one or two whole sentences")
			for replaying: bool in [false, true]:
				var shown: int = 0
				for t: String in _texts(StoryCards.sub_level_card(ch, sub, replaying)):
					shown += t.count(cue)
				check_eq(shown, 1, "%s%s: the cue once on its card" % [sub.id, " replayed" if replaying else ""])
			for c: Variant in _scene_text(sub.id):
				var rec: Array = c
				if str(rec[0]) == "card":
					check(not str(rec[1]).contains(cue) and not str(rec[2]).contains(cue),
						"%s: no card in the scene repeats the cue (%s / %s)" % [sub.id, rec[1], rec[2]])
	check_eq(n, 37, "the 37 scenes")
	# 1.0: the park's own page (the level, its title, the walk's cue), the replay note under it on a replay.
	var one: CampaignTypes.ChapterDef = Chapters.CHAPTERS[0]
	check_eq(_texts(StoryCards.sub_level_card(one, one.sub_levels[0], false)),
		["LEVEL 1", one.title, "EAT THE TREATS BEFORE HUNGER WINS."] as Array[String], "1.0's page")
	check_eq(_texts(StoryCards.sub_level_card(one, one.sub_levels[0], true)), ["LEVEL 1", one.title,
		"EAT THE TREATS BEFORE HUNGER WINS.", "REPLAY: THE CAMPAIGN WILL NOT CHANGE"] as Array[String], "1.0 replayed")
	check_eq(_texts(StoryCards.sub_level_card(one, one.sub_levels[0], false, true)),
		_texts(StoryCards.sub_level_card(one, one.sub_levels[0], false)), "1.0: no opening line over the park's page")


func test_a_level_entered_fresh_shows_its_opening_over_its_first_scene_on_one_card() -> void:
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		if ch.number == 1:
			continue
		var first: CampaignTypes.SubLevelDef = ch.sub_levels[0]
		var at: String = "level %d" % ch.number
		check(ch.intro.length() <= int(StoryCardScene.LONG_TEXT) and ch.intro.ends_with("."),
			at + ": a short opening line (%s)" % ch.intro)
		var lines: Array = StoryCards.sub_level_card(ch, first, false, true)
		check_eq(_texts(lines), ["LEVEL %d" % ch.number, ch.title, ch.intro, "%s %s" % [first.id, first.title.to_upper()],
			first.happens] as Array[String], at + ": one card, the level over the scene")
		check_eq([(lines[0] as Dictionary)["color"], (lines[1] as Dictionary)["color"], (lines[3] as Dictionary)["color"]],
			[Config.C.hotPink, Config.C.green, Config.C.yellow], at + ": the level's colours, the scene's title in yellow")
		check_eq([(lines[0] as Dictionary)["scale"], (lines[1] as Dictionary)["scale"]], [3.0, 2.0], at + ": the level's sizes")
		# The scene's card alone (in the middle of a level, a replay, a migrated save's next scene): no opening.
		for replaying: bool in [false, true]:
			var alone: Array[String] = _texts(StoryCards.sub_level_card(ch, first, replaying))
			check(not alone.has(ch.intro) and not alone.has(ch.title), at + ": the scene's card alone has no opening")
			check_eq(alone[0], "LEVEL %d" % ch.number, at + ": its level in grey over it")
		for sub: CampaignTypes.SubLevelDef in ch.sub_levels:
			check(not _texts(StoryCards.sub_level_card(ch, sub, false)).has(ch.intro), sub.id + ": no opening")
		# level_card is the TS's (the card fixtures' renderer), shown by no flow now.
		check_eq(_texts(StoryCards.level_card(ch)), ["LEVEL %d" % ch.number, ch.title, ch.intro] as Array[String],
			at + ": level_card's blocks")


func test_the_professor_keeps_his_portrait_and_name_over_one_line_and_an_attribution_when_given() -> void:
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		var lines: Array = StoryCards.professor_card(ch)
		check_eq(lines.size(), 3, "level %d: three blocks" % ch.number)
		check((lines[0] as Dictionary).get("portrait", false), "level %d: the portrait first" % ch.number)
		check_eq(_texts(lines).slice(1), ["PROFESSOR BEARDER", str(ch.professor["text"])] as Array[String],
			"level %d: his name over his line" % ch.number)
		check(str(ch.professor["text"]).length() <= 80, "level %d: one short observation" % ch.number)
	var copy: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	copy.number = 3
	copy.professor = {"text": "A LINE.", "after": "VILLEHARDOUIN"}
	check_eq(_text(StoryCards.professor_card(copy)[1]), "PROFESSOR BEARDER (AFTER VILLEHARDOUIN)", "the attribution")


# --- the endings ----------------------------------------------------------------------------------------------------

func test_the_ending_s_title_and_body_follow_the_oath_alone() -> void:
	var cases: int = 0
	for oath: Variant in ["enforced", "silent", "undecided", "", null]:
		for grace: float in [0.0, 50.0, 100.0]:
			for standing: float in [0.0, 50.0, 100.0]:
				for lamp: Variant in ["kept", "declared", null]:
					for lawn: bool in [false, true]:
						var s: Dictionary = _state(oath, grace, standing)
						var flags: Dictionary = s["flags"]
						if lamp != null:
							flags["lamp"] = lamp
						flags["lawnHeld"] = lawn
						flags["vanguard"] = lawn
						(s["meters"] as Dictionary)["supervillained"] = 100.0 if lawn else 90.0
						var knight: bool = oath is String and oath == "enforced"
						var lines: Array = StoryCards.ending_card(s)
						var at: String = "oath %s, grace %s, standing %s, lamp %s, lawn %s" % [oath, grace, standing, lamp, lawn]
						check_eq(_text(lines[0]), "THE KNIGHT" if knight else "THE WITNESS", at + ": the title")
						check_eq(_text(lines[1]), KNIGHT_BODY if knight else WITNESS_BODY, at + ": the body")
						check_eq(CampaignRules.ending(s), "knight" if knight else "alpha", at + ": the internal id")
						cases += 1
	check_eq(cases, 5 * 3 * 3 * 3 * 2, "every case")
	check_eq(StoryCards.ENDING_BODY, {"knight": KNIGHT_BODY, "alpha": WITNESS_BODY}, "the two bodies")


func test_the_notes_pair_one_grace_line_with_one_standing_line_on_both_sides_of_each_threshold() -> void:
	var high: float = Config.STORY.GRACE.HIGH
	var low: float = Config.STORY.GRACE.LOW
	var fond: float = Config.STORY.STANDING.FOND
	var fair: float = Config.STORY.STANDING.FAIR
	check_eq([low, high, fair, fond], [40.0, 70.0, 35.0, 60.0], "the configured thresholds")
	var below: float = 1.0 / 1024.0
	var graces: Array = [[0.0, "low"], [low - below, "low"], [low, "mid"], [high - below, "mid"], [high, "high"],
		[100.0, "high"]]
	var standings: Array = [[0.0, "low"], [fair - below, "low"], [fair, "mid"], [fond - below, "mid"], [fond, "high"],
		[100.0, "high"]]
	for oath: String in ["enforced", "silent"]:
		for g: Array in graces:
			for st: Array in standings:
				var s: Dictionary = _state(oath, g[0], st[0])
				var want: Array[String] = [GRACE_LINES[g[1]], STANDING_LINES[st[1]]]
				var at: String = "%s, grace %s, standing %s" % [oath, g[0], st[0]]
				check_eq(Endings.ending_notes(s), want, at + ": the two notes, Grace's first")
				check_eq(_text(StoryCards.ending_card(s)[2]), " ".join(want), at + ": on the card")


func test_the_ending_card_keeps_its_counts_its_meters_and_the_end() -> void:
	var s: Dictionary = _state("enforced", 72.0, 61.0)
	(s["meters"] as Dictionary)["supervillained"] = 100.0
	s["book"]["values"] = ["COMRADESHIP", "RESISTANCE"]
	s["book"]["marvels"] = ["THE GREAT WALLS", "THE GREAT CHURCH", "THE HIPPODROME"]
	var lines: Array = StoryCards.ending_card(s)
	check_eq(_texts(lines), ["THE KNIGHT", KNIGHT_BODY, GRACE_LINES["high"] + " " + STANDING_LINES["high"],
		"VALUES: 2  MARVELS: 3", "SUPERVILLAINED 100  GRACE 72", "THE END"] as Array[String], "the six blocks")
	check_eq((lines[5] as Dictionary)["scale"], 2.0, "THE END at 2x")
	s["flags"]["oath"] = "silent"
	check_eq((StoryCards.ending_card(s)[0] as Dictionary)["color"], "#c8a0ff", "THE WITNESS in its violet")
	# A damaged save lacking a meter: the TS's "undefined", as before.
	(s["meters"] as Dictionary).erase("grace")
	check_eq(_text(StoryCards.ending_card(s)[4]), "SUPERVILLAINED 100  GRACE undefined", "a meter the save lacks")


func test_every_ending_keeps_its_meter_group_together_above_tap_to_continue_upright_and_sideways() -> void:
	var face_h: float = Manifest.SPRITES["professorFace"].h * 2
	var upright: Array[Array] = [[192, 310], [270, 436], [211, 341], [216, 384], [200, 430], [216, 432], [216, 456],
		[192, 457]]
	var sideways: Array[Array] = [[430, 200], [457, 206], [480, 216], [523, 235], [341, 211], [320, 198]]
	var uc: Dictionary = StoryCardLayout.UPRIGHT_CARD
	var sc: Dictionary = StoryCardLayout.SIDEWAYS_CARD
	var pages: Dictionary = {}
	for oath: String in ["enforced", "silent"]:
		for grace: float in [0.0, 50.0, 100.0]:
			for standing: float in [0.0, 50.0, 100.0]:
				var s: Dictionary = _state(oath, grace, standing)
				(s["meters"] as Dictionary)["supervillained"] = 100.0
				s["book"]["values"] = ["COMRADESHIP", "PHYSICAL COURAGE", "KEPT OATHS", "AN HONEST SHARE", "RESISTANCE"]
				var marvels: Array = []
				marvels.assign(Home.KNOWN_MARVELS)
				s["book"]["marvels"] = marvels
				var lines: Array = StoryCards.ending_card(s)
				for side: bool in [false, true]:
					var blocks: Array[StoryCardLayout.CardBlock] = StoryCardScene.sideways_blocks(lines, 8, 8, face_h) \
						if side else StoryCardScene.upright_blocks(lines, 8, 8, face_h)
					for v: Array in (sideways if side else upright):
						var w: float = v[0]
						var h: float = v[1]
						var plan: StoryCardLayout.CardPlan = StoryCardLayout.plan_sideways_card(blocks, w, h) if side \
							else StoryCardLayout.plan_upright_card(blocks, w, h)
						var at: String = "%s G%d S%d %dx%d%s" % [oath, grace, standing, w, h, " sideways" if side else ""]
						var bottom_limit: float = h - float((sc if side else uc)["BOTTOM"])
						# The page of each piece of the group (2: the notes, 3: the counts, 4: the meters).
						var group_pages: Array[int] = []
						for k: int in plan.pages.size():
							for p: StoryCardLayout.CardPiece in (plan.pages[k] as Array[StoryCardLayout.CardPiece]):
								var b: StoryCardLayout.CardBlock = blocks[p.block]
								var bottom: float = p.y + (p.lines.count * (b.long.line_h + b.long.line_gap)
									- b.long.line_gap if p.lines != null else float(b.height.call(p.width, p.left)))
								check(bottom <= bottom_limit, "%s: block %d above TAP (%s)" % [at, p.block, bottom])
								if p.block >= 2 and p.block <= 4 and not group_pages.has(k):
									group_pages.append(k)
						check_eq(group_pages.size(), 1, at + ": the notes, counts and meters on one page")
						pages[at] = plan.pages.size()
	# Every ending on one page on every view (the TS's paragraphs went on over two on most phones).
	var over: Array[String] = []
	for k: String in pages:
		if int(pages[k]) != 1:
			over.append("%s: %d pages" % [k, pages[k]])
	check_eq(over, [] as Array[String], "one page everywhere")
	check_eq(pages.size(), 2 * 3 * 3 * (8 + 6), "every case and view")


# --- what the framing never says ------------------------------------------------------------------------------------

func test_the_bedtime_thought_is_in_1_5_alone_and_no_framing_card_foreshadows_or_explains_the_last_drink() -> void:
	var framing: Array[String] = []
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		framing.append(ch.intro)
		framing.append(str(ch.professor["text"]))
		for sub: CampaignTypes.SubLevelDef in ch.sub_levels:
			framing.append(sub.happens)
			if sub.id != "1.5":
				for c: Variant in _scene_text(sub.id):
					check(not JsJson.stringify(c).contains("IF I WERE A KNIGHT"), sub.id + ": not the bedtime thought")
	framing.append_array([KNIGHT_BODY, WITNESS_BODY])
	framing.append_array(_notes())
	for t: String in framing:
		check(not t.contains("IF I WERE A KNIGHT"), "no card has the thought: " + t)
	var in_1_5: int = 0
	for c: Variant in _scene_text("1.5"):
		in_1_5 += JsJson.stringify(c).count(THOUGHT)
	check_eq(in_1_5, 1, "1.5's text holds it once")
	# Level 8's opening, its scenes' cards after the lawn (8.4), the Professor's last line and both endings: no drink, no
	# bowl, no lane; the witness's body is no failure.
	var eight: CampaignTypes.ChapterDef = Chapters.CHAPTERS[7]
	var last: Array[String] = [eight.intro, eight.sub_levels[3].happens, str(eight.professor["text"]), KNIGHT_BODY,
		WITNESS_BODY]
	last.append_array(_notes())
	for t: String in last:
		for word: String in ["DRINK", "DRANK", "BOWL", "LANE", "WATER", "LAWN"]:
			check(not t.contains(word), "%s: no %s" % [t, word])
	for word: String in ["SILENT", "FAIL", "NOTHING", "DID NOT"]:
		check(not WITNESS_BODY.contains(word), "THE WITNESS: no " + word)
