extends TestCase
## Port of tests/summary.test.ts: the scene after a finished one (Progression.next_unfinished), COUCH's progress summary
## (Progression.progress_summary), the play time and the save date (CampaignSave, Format), the names in the card texts
## (Names.with_names). Where the TS reads CHAPTERS the test reads the real Chapters.CHAPTERS (all eight levels since phase
## 14; phases 09 to 13 read the eight of StoryChaptersFixture, godot/tests/story_chapters.gd). Godot-only beside them:
## that fixture equals CHAPTERS field by field (`test_the_fixture_s_chapters_are_the_real_ones`), so the screens' tests
## that still build their chapters from it read what the game reads. The TS's memory localStorage is a scratch Storage
## (CampaignCases.begin / end). The dates: the TS builds them with `new Date(y, m, d, h, min)` and formats them in the
## same local zone, so its checks hold in any zone; here the local zone is Format's (Format.time_zone_bias, the
## system's when NaN), and the test builds each date in it and checks the TS's texts in the system's zone and four set
## ones (UTC, +2:00, -10:00, +5:45).
##
## Godot-only: COUCH itself (CouchScene, godot/src/ui/screens/couch_scene.gd) against the TS from the fixtures couch/*
## (scripts/godot/dump/couch.dump.ts, made in the harness's Chromium on the booted game: its pixel font): the card built
## over seven saves (nothing saved; half way with fractional and negative meters and a Green Zone best; finished with
## each ending, one with a best and one without; three damaged version-3 saves: counts, coins and meters of every JSON
## type, a falsy record and a record that is a string) on the eight levels of CHAPTERS (its kind, pausesBelow and the root's
## children in order checked too), resized through
## upright, sideways (roomy and narrow columns), odd and negative views in the dump's order: the dim, the card, the
## body's place, cardRect, closeRect, and every child of the body in order (the graphics' fills, each text's spans,
## colour, max width, line gap, scale, position and size, each bold text and its two texts, CLOSE's caption and box);
## and scripted runs of its closing rules (Escape and Back at once, a continue key and taps only after a quarter second,
## taps on the card's edges and CLOSE's margins, a turn of the phone). The dump's page runs in UTC with Date.now() the
## harness's FIXED_NOW (1 January 2026 12:00 UTC): the test sets Format.time_zone_bias to 0 and CampaignSave.clock to
## that time (CouchScene reads Date.now() through CampaignSave.date_now()). Only + - * /, Math.round, floor, min and
## max make these numbers: every one is exact (bits; node positions plus 0, as the dump writes them).

const DT: float = 1.0 / 60.0


## The AudioEngine with its `play` calls written into a log (the dump's audio: "sound:<name>", nothing played).
class SoundLog extends AudioEngine:
	var log_to: Array

	func _init(st: Settings, p_log: Array) -> void:
		super(st)
		log_to = p_log

	func play(sound_name: String, _opts: Dictionary = {}) -> Voice:
		log_to.append("sound:" + sound_name)
		return null


static func _all(chapters: Array[CampaignTypes.ChapterDef]) -> Array[String]:
	var out: Array[String] = []
	for c: CampaignTypes.ChapterDef in chapters:
		for s: CampaignTypes.SubLevelDef in c.sub_levels:
			out.append(s.id)
	return out


static func _without(list: Array[String], id: String) -> Array[String]:
	var out: Array[String] = []
	for x: String in list:
		if x != id:
			out.append(x)
	return out

# --- The scene after a finished one ---------------------------------------------------------------------------------

## The TS's `after(completed, id)`: the id of the scene after `id` once it and `completed` are done, or null.
static func _after(chapters: Array[CampaignTypes.ChapterDef], completed: Array[String], id: String) -> Variant:
	var s: Dictionary = CampaignRules.new_campaign()
	for c: String in completed:
		CampaignRules.mark_complete(s, c)
	CampaignRules.mark_complete(s, id)
	var n: Variant = Progression.next_unfinished(s, chapters, id)
	return null if n == null else ((n as Dictionary)["sub"] as CampaignTypes.SubLevelDef).id


func test_the_scene_after_is_the_next_scene_of_the_story() -> void:
	var ch: Array[CampaignTypes.ChapterDef] = Chapters.CHAPTERS
	var all: Array[String] = _all(ch)
	check_eq(_after(ch, [], "1.0"), "1.1")
	check_eq(_after(ch, ["1.0", "1.1", "1.2", "1.3", "1.4"], "1.5"), "2.1")
	check_eq(_after(ch, _without(all, "8.4"), "8.4"), null)


func test_the_scene_after_skips_the_scenes_already_done() -> void:
	# A migrated save replays only its rewritten scenes.
	var ch: Array[CampaignTypes.ChapterDef] = Chapters.CHAPTERS
	var all: Array[String] = _all(ch)
	var kept: Array[String] = ["1.0", "1.1", "1.3", "2.1", "2.2", "2.3", "2.4", "3.1", "3.2", "3.3", "3.4", "4.1"]
	check_eq(_after(ch, kept, "1.2"), "1.4")
	var with_12: Array[String] = kept.duplicate()
	with_12.append("1.2")
	check_eq(_after(ch, with_12, "1.4"), "1.5")
	var s: Dictionary = CampaignRules.new_campaign()
	var done: Array[String] = kept.duplicate()
	done.append_array(["1.2", "1.4", "1.5"] as Array[String])
	for c: String in done:
		CampaignRules.mark_complete(s, c)
	var next: Variant = Progression.next_unfinished(s, ch, "1.5")
	check(next != null, "a next scene")
	if next != null:
		check_eq(((next as Dictionary)["chapter"] as CampaignTypes.ChapterDef).number, 4)
		check_eq(((next as Dictionary)["sub"] as CampaignTypes.SubLevelDef).id, "4.2")
	# A finished story whose Level 1 was rewritten: after the last replayed scene, nothing is left.
	check_eq(_after(ch, _without(all, "1.5"), "1.5"), null)


func test_the_scene_after_does_not_look_back() -> void:
	# A playtest started in the middle goes on from there.
	var ch: Array[CampaignTypes.ChapterDef] = Chapters.CHAPTERS
	check_eq(_after(ch, [], "5.1"), "5.2")
	check_eq(_after(ch, [], "4.3"), "5.1")

# --- COUCH: progress summary ----------------------------------------------------------------------------------------

func test_a_new_story_nothing_done_next_is_the_green_zone_walk() -> void:
	var ch: Array[CampaignTypes.ChapterDef] = Chapters.CHAPTERS
	var s: Dictionary = Progression.progress_summary(CampaignRules.new_campaign(), ch)
	check_eq(s["started"], false)
	check_bits(s["done"], 0)
	check_bits(s["total"], 37)
	check_eq((s["levels"] as Array).size(), 8)
	check_eq(s["next"], {"level": 1.0, "id": "1.0", "title": ch[0].sub_levels[0].title})
	check_eq(s["ending"], null)
	check_eq(s["costume"], null)
	check_eq(s["savedAt"], null)


func test_half_way_counts_per_level_and_the_next_unfinished_scene() -> void:
	var ch: Array[CampaignTypes.ChapterDef] = Chapters.CHAPTERS
	var all: Array[String] = _all(ch)
	var st: Dictionary = CampaignRules.new_campaign()
	for id: String in all.slice(0, 7):
		CampaignRules.mark_complete(st, id)
	var s: Dictionary = Progression.progress_summary(st, ch)
	check_eq(s["started"], true)
	check_bits(s["done"], 7)
	var n1: float = ch[0].sub_levels.size()
	check_eq((s["levels"] as Array)[0], {"number": 1.0, "done": n1, "total": n1})
	check_bits(((s["levels"] as Array)[1] as Dictionary)["done"], 7 - n1)
	check_eq((s["next"] as Dictionary)["id"], all[7])
	# Into the dream: he wears the mail (the arms come with `knight`, 2.3).
	check_eq(s["costume"], "mail")


func test_finished_no_next_scene_the_ending_is_named() -> void:
	var ch: Array[CampaignTypes.ChapterDef] = Chapters.CHAPTERS
	var st: Dictionary = CampaignRules.new_campaign()
	for id: String in _all(ch):
		CampaignRules.mark_complete(st, id)
	(st["flags"] as Dictionary)["oath"] = "enforced"
	var s: Dictionary = Progression.progress_summary(st, ch)
	check_eq(s["next"], null)
	check_eq(s["ending"], "knight")

# --- COUCH: play time and save date ---------------------------------------------------------------------------------

func test_saving_stamps_the_date_play_time_survives_a_reload_old_saves_get_defaults() -> void:
	CampaignCases.begin()
	var st: Dictionary = CampaignRules.new_campaign()
	st["playTime"] = 125.5
	CampaignSave.save_campaign(st, 1700000000000.0)
	var back: Dictionary = CampaignSave.load_campaign()
	check_bits(back["savedAt"], 1700000000000.0)
	check_bits(back["playTime"], 125.5)
	CampaignCases.put("story", JsJson.stringify({"version": 1.0, "completed": ["1.0"]}))
	var old: Dictionary = CampaignSave.load_campaign()
	check_bits(old["playTime"], 0)
	check_eq(old["savedAt"], null)
	CampaignCases.end()


## `new Date(y, m, d, h, min).getTime()` in Format's local zone (the bias it reads: `time_zone_bias`, else the
## system's); `month` 0-based as JS's.
static func _local(y: int, month: int, d: int, hr: int = 0, mn: int = 0) -> float:
	var utc: float = float(Time.get_unix_time_from_datetime_dict({"year": y, "month": month + 1, "day": d, "hour": hr,
		"minute": mn, "second": 0})) * 1000.0
	var bias: float = Format.time_zone_bias if not is_nan(Format.time_zone_bias) \
		else float(Time.get_time_zone_from_system()["bias"])
	return utc - bias * 60000.0


func test_formats_play_time_and_the_date() -> void:
	check_eq(Format.format_play_time(45), "45S")
	check_eq(Format.format_play_time(12 * 60 + 5), "12M")
	check_eq(Format.format_play_time(3600 + 5 * 60), "1H 05M")
	check_eq(Format.format_saved_at(null), "NEVER")
	var saved: float = Format.time_zone_bias
	for bias: float in [NAN, 0.0, 120.0, -600.0, 345.0]:
		Format.time_zone_bias = bias
		var zone: String = "system zone" if is_nan(bias) else "bias %s" % JsNumber.to_str(bias)
		var now: float = _local(2026, 10, 20)
		check_eq(Format.format_saved_at(_local(2026, 10, 17, 18, 52), now), "17 NOV 18:52", zone)
		check_eq(Format.format_saved_at(_local(2025, 0, 3, 9, 5), now), "3 JAN 2025", zone)
	Format.time_zone_bias = saved

# --- Names in the card texts ----------------------------------------------------------------------------------------

func test_names_colors_whole_word_names_and_their_possessive_not_other_words() -> void:
	var text: String = "AND BARK AWAY BAGNASKIZ. ZAMPANO'S JACKET, PIERRE D'AMIENS."
	var spans: Array = Names.with_names(text, "#fff", "#ff0")
	var yellow: Array = []
	var joined: String = ""
	for sp: Dictionary in spans:
		if sp["color"] == "#ff0":
			yellow.append(sp["text"])
		joined += str(sp["text"])
	check_eq(yellow, ["BAGNASKIZ", "ZAMPANO'S", "PIERRE", "D'AMIENS"])
	check_eq(joined, text)

# --- The fixture's chapters (godot/tests/story_chapters.gd) -----------------------------------------------------------

## Godot-only: StoryChaptersFixture.chapters() (the fixture story_chapters/chapters, the TS's CHAPTERS as the screens read
## them) equals Chapters.CHAPTERS field by field: each level's number, title, menu title (null when absent), intro,
## cast, theme, music and Professor's aside (`text`, `after` when there is one), and each sub-level's id, title,
## happens, source and green_zone, in order.
## Sub-levels whose entry card `happens` was rewritten on purpose since the switch-over (the TS's text stays in the fixture:
## the card layouts were recorded on it). The live copy must be exactly this, and this must differ from the TS's. SV-Bowl
## prompt 02: 1.0's entry card is the one cue (DECISIONS.md, "The park and the neighbourhood"); prompt 13: every other
## scene's is its entry cue (the scene sheets' "Entry cue"; DECISIONS.md, "The framing").
const DELIBERATE_HAPPENS: Dictionary = {
	"1.0": "EAT THE TREATS BEFORE HUNGER WINS.",
	"1.1": "WALK TO THE IVY GATE. KEEP YOUR HEAD UP.",
	"1.2": "FOLLOW YOUR FATHER INTO THE STUDY.",
	"1.3": "REACH THE WATER BOWL.",
	"1.4": "GET CLOSE AND BARK THE TWO BULLIES AWAY.",
	"1.5": "FIND YOUR BED UNDER THE DESK.",
	"2.1": "WALK TO THE CITY GATE. KEEP YOUR HEAD UP.",
	"2.2": "SHOUT YOUR VOW WHEN FULK PAUSES.",
	"2.3": "BARK JACK AND HIS LADS OFF THE ROAD.",
	"3.1": "FOLLOW PIERRE TO THE QUAY.",
	"3.2": "TAKE THE BOWL ROUND THE TENTS.",
	"3.3": "TAKE THE MARSHAL'S PLACE AT THE FRONT.",
	"3.4": "GATHER THE BOATS' FOOD FOR PIERRE'S MEN.",
	"4.1": "LOAD THE GALLEYS BEFORE THE SINGING STARTS.",
	"4.2": "ROW GENTLY. BRING THE HAY AND WATER ALONGSIDE.",
	"4.3": "ASK FOUR MEN WHERE THE FLEET IS GOING.",
	"5.1": "CARRY WORD BETWEEN THE TWO CAMPS.",
	"5.2": "CLIMB THE LADDER. DODGE THE STONES.",
	"5.3": "HEAR THE ABBOT, THE MARSHAL AND THE VENETIAN.",
	"5.4": "WRITE THE BARONS' LETTER AND READ IT ALOUD.",
	"5.5": "CARRY THE LAST SAIL INTO THE STOREHOUSE.",
	"6.1": "BRING IN BREAD, WATER AND FIREWOOD.",
	"6.2": "FOLLOW THE TALK FROM THE COOK TO THE COUNCIL.",
	"6.3": "FOLLOW PIERRE TO THE DISSENTERS' CAMP.",
	"7.1": "LOOK AT THE WALLS, ROOFS AND DOMES.",
	"7.2": "FOLLOW THE DOGE'S BANNER ASHORE.",
	"7.3": "STAY LEVEL WITH PIERRE. RIDE AT HIS CALL.",
	"7.4": "EXPLORE THE CITY WITH WATSON. LOOK AROUND.",
	"7.5": "CARRY THE CHESTS OUT OF THE PALACE.",
	"7.6": "WALK WITH THE ENVOYS. DO NOT RUN.",
	"7.7": "SWEAR THE OATH. DROP AND HOLD THE BRIDGE.",
	"7.8": "LOOK AT THE GREAT CHURCH AND THE HIPPODROME.",
	"7.9": "THE LAMP FROM NIKETAS'S COURTYARD. DECLARE IT OR HIDE IT.",
	"8.1": "COLLECT 16 DREAM SCRAPS. WATCH THE STRAYS.",
	"8.2": "LOOK AROUND THE STUDY.",
	"8.3": "TAKE THE DIRECT PATH TO THE BOWL. WALK.",
	"8.4": "CARRY THE BALL. EAT 27 TREATS ON THE WAY.",
}
## Levels whose opening (`intro`, the first card of a level entered fresh) and Professor's aside were rewritten on
## purpose (SV-Bowl prompt 13: FRAMING.md, with FINAL-VOICE.md's level 7 opening; DECISIONS.md, "The framing"). Level
## 1's opening is never shown (its first scene is the park's own page) and stays the TS's.
const DELIBERATE_INTRO: Dictionary = {
	2: "THE FOURTH CRUSADE. DREAMING, ZAMPANO TAKES CLARI'S PLACE.",
	3: "VENICE, SUMMER 1202.",
	4: "AUTUMN 1202. EVERY HORSE IS SEASICK.",
	5: "THE SAME CROSS ON HIS BACK AND THEIR TOWERS.",
	6: "ZARA, WINTER 1202-03.",
	7: "CONSTANTINOPLE, JUNE 1203.",
	8: "THE DREAM IS COMING APART.",
}
## A source that goes on past the TS's: [the TS's end, what stands there now] (7.5: DECISIONS.md, "The streets that burn").
const DELIBERATE_SOURCE_END: Dictionary = {
	"6.3": ["THE SHIPS FILLED WITH WATER AND BISCUIT, JACK'S DICE, WATSON'S DIRTY TRICK AND THE ISLAND'S DOGS.",
		"PIERRE'S MEN, THE SHIPS FILLED WITH WATER AND BISCUIT, JACK'S DICE, WATSON'S DIRTY TRICK AND THE ISLAND'S DOGS."],
	"7.1": ["HIS LINES ARE ORIGINAL.", "HIS LINES ARE ORIGINAL. THE WALK ALONG THE QUAY, THE FOUR MEN ON IT AND THEIR WORDS ARE ADAPTATION."],
	"7.2": ["THE STAND BY THE BANNER AGAINST THE AXE-MEN IS ADAPTATION.",
		"THE BOLTS FROM THE TOWERS, THE STAND BY THE BANNER AGAINST THE AXE-MEN, THE FIRE ACROSS THE ROAD AND THE WAY BACK BY THE TENTS ARE ADAPTATION."],
	"7.3": ["PIERRE'S CALLS AS A RIDE, JACK AS AN ENVOY, THE EMPEROR'S WORDS, THE WINDOW AND SANTINA'S FACE ARE ADAPTATION. THE COOK'S POT SET DOWN AFTER THE RIDE (THE ONE-DOG BAND) IS ADAPTATION.",
		"PIERRE'S CALLS AS A RIDE, THE TWO WATERS THE LINE BENDS ROUND, JACK AS AN ENVOY, THE EMPEROR'S WORDS, THE WINDOW AND SANTINA'S FACE ARE ADAPTATION. THE COOK'S POT SET DOWN AFTER THE RIDE (THE ONE-DOG BAND) IS ADAPTATION."],
	"7.4": ["NIKETAS'S COURTYARD, THE LAMP AND THE VISIT ARE ADAPTATION.", "NIKETAS'S COURTYARD, THE LAMP, THE BREAD SELLER AND THE VISIT ARE ADAPTATION."],
	"7.5": [" ARE ADAPTATION.", " ARE ADAPTATION; SO ARE THE STREETS IT CLOSES ON THEIR WAY."],
	"7.8": ["ZAMPANO'S CALL AND JACK'S ROLE ARE INVENTED.",
		"WHAT LIES IN THE STREETS, THE STALL WITH NOBODY AT IT, ZAMPANO'S CALL AND JACK'S ROLE ARE INVENTED."],
}
const DELIBERATE_PROFESSOR: Dictionary = {
	1: "CLARI USUALLY HEARD ABOUT DECISIONS AFTERWARDS.",
	2: "VILLEHARDOUIN SIGNED FOR THE SHIPS. LITTLE KNIGHTS LIKE CLARI HAD TO PAY.",
	3: "THE MARSHAL SAYS THEY OWED 34,000 MARKS. CLARI SAYS 36,000.",
	4: "ONLY THE GREAT MEN KNEW THE PLAN, SAYS CLARI.",
	5: "EVEN OUR TWO CHRONICLERS DISAGREE ABOUT WHO WAS ABSOLVED.",
	6: "A PRINCE PROMISED TWO HUNDRED THOUSAND MARKS. YOU WOULD HAVE BELIEVED HIM TOO.",
	7: "NO HARM, SAYS CLARI. ASK NIKETAS IN HIS OWN DOORWAY.",
	8: "CLARI SWORE HE TOLD THE TRUTH. I THINK HE BELIEVED IT.",
}


func test_the_fixture_s_chapters_are_the_real_ones() -> void:
	var want: Array[CampaignTypes.ChapterDef] = StoryChaptersFixture.chapters()
	var got: Array[CampaignTypes.ChapterDef] = Chapters.CHAPTERS
	check_eq(got.size(), 8, "eight levels")
	check_eq(got.size(), want.size(), "as many as the fixture's")
	var subs: int = 0
	for k: int in mini(got.size(), want.size()):
		var g: CampaignTypes.ChapterDef = got[k]
		var w: CampaignTypes.ChapterDef = want[k]
		var at: String = "level %d" % w.number
		check_eq(g.number, w.number, at + ": number")
		check_eq(g.title, w.title, at + ": title")
		check_eq(g.menu_title, w.menu_title, at + ": menu title")
		if DELIBERATE_INTRO.has(w.number):
			check_eq(g.intro, DELIBERATE_INTRO[w.number], at + ": intro (changed on purpose)")
			check(g.intro != w.intro, at + ": the list names a level whose opening still equals the TS's")
		else:
			check_eq(g.intro, w.intro, at + ": intro")
		check_eq(g.cast, w.cast, at + ": cast")
		check_eq(g.theme, w.theme, at + ": theme")
		check_eq(g.music, w.music, at + ": music")
		if DELIBERATE_PROFESSOR.has(w.number):
			check_eq(g.professor, {"text": DELIBERATE_PROFESSOR[w.number]}, at + ": the Professor's aside (changed on purpose)")
			check(g.professor["text"] != w.professor["text"], at + ": the list names a level whose aside still equals the TS's")
		else:
			check_eq(g.professor, w.professor, at + ": the Professor's aside")
		check_eq(g.professor.keys(), w.professor.keys(), at + ": the aside's keys")
		check_eq(g.sub_levels.size(), w.sub_levels.size(), at + ": its sub-levels")
		for j: int in mini(g.sub_levels.size(), w.sub_levels.size()):
			var gs: CampaignTypes.SubLevelDef = g.sub_levels[j]
			var ws: CampaignTypes.SubLevelDef = w.sub_levels[j]
			check_eq(gs.id, ws.id, "%s, sub-level %d: id" % [at, j])
			check_eq(gs.title, ws.title, ws.id + ": title")
			if DELIBERATE_HAPPENS.has(ws.id):
				check_eq(gs.happens, DELIBERATE_HAPPENS[ws.id], ws.id + ": happens (changed on purpose)")
				check(gs.happens != ws.happens, ws.id + ": the list names a sub-level whose copy still equals the TS's")
			else:
				check_eq(gs.happens, ws.happens, ws.id + ": happens")
			var ends: Array = DELIBERATE_SOURCE_END.get(ws.id, ["", ""])
			check(ws.source.ends_with(str(ends[0])), ws.id + ": the TS's source's end")
			check_eq(gs.source, ws.source.trim_suffix(str(ends[0])) + str(ends[1]), ws.id + ": source")
			check_eq(gs.green_zone, ws.green_zone, ws.id + ": green_zone")
			# The real ones are played: a script for each (the walk's, 1.0, builds nothing; the fixture's have none).
			check(gs.script_fn.is_valid(), ws.id + ": a script")
			check(not ws.script_fn.is_valid(), ws.id + ": the fixture's, none")
			subs += 1
	check_eq(subs, 37, "the 37 sub-levels")
	check_eq(DELIBERATE_HAPPENS.size(), 37, "every scene's entry card is its cue")


# --- COUCH against the TS (fixtures couch/*) ------------------------------------------------------------------------

var _sounds: SoundLog = null
var _audio_was: AudioEngine = null
var _bias_was: float = NAN


func _begin(log_to: Array) -> Game:
	CampaignCases.begin()
	_bias_was = Format.time_zone_bias
	Format.time_zone_bias = 0.0
	Game.window_override = Vector2i(400, 860)
	var game: Game = Game.new()
	_audio_was = game.audio
	_sounds = SoundLog.new(game.settings, log_to)
	game.audio = _sounds
	game.input = SvInput.new()
	return game


func _end(game: Game) -> void:
	game.audio = _audio_was
	_sounds.free()
	_sounds = null
	_audio_was = null
	game.free()
	Game.window_override = Vector2i.ZERO
	Format.time_zone_bias = _bias_was
	CampaignCases.end()


## The save's items as the dump put them into localStorage (null removes).
static func _put(save: Dictionary) -> void:
	CampaignCases.put("story", save["story"])
	CampaignCases.put("records", save["records"])


## The dump's fillsOf: [[color, alpha, [[x, y, w, h], ...]], ...].
static func _fills(g: SvGraphics) -> Array:
	var out: Array = []
	for f: SvGraphics.Fill in g.fills:
		var rects: Array = []
		for sh: SvGraphics.Shape in f.shapes:
			var r: SvGraphics.RectShape = sh
			rects.append([r.x, r.y, r.w, r.h])
		out.append([f.color, f.alpha, rects])
	return out


## The dump's textState: [spans [[text, color | null]], color, maxWidth, lineGap, scale, x, y, textWidth, textHeight].
static func _text_state(t: PixelText) -> Array:
	var spans: Array = []
	for sp: Dictionary in t.content:
		spans.append([str(sp["text"]), sp.get("color")])
	var st: Dictionary = t.style
	return [spans, st["color"], float(st["max_width"]), float(st["line_gap"]), float(st["scale"]), t.position.x + 0.0,
		t.position.y + 0.0, t.text_width, t.text_height]


static func _rect(r: Depth.Rect) -> Array:
	return [r.x, r.y, r.w, r.h]


## The dump's frame: what the scene shows after resize(w, h).
static func _frame(scene: CouchScene, w: float, h: float) -> Dictionary:
	scene.resize(w, h)
	var children: Array = []
	for c: Node in scene.body.get_children():
		if c == scene.gfx:
			children.append(["g", _fills(scene.gfx)])
		elif c == scene.close_button:
			var caption: PixelText = scene.close_button.get_child(1)
			children.append(["c", caption.position.x + 0.0, caption.position.y + 0.0, scene.close_button.caption_width,
				_fills(scene.close_button.get_child(0) as SvGraphics)])
		elif c is PixelText:
			children.append(["t", _text_state(c as PixelText)])
		elif c is PaperCard.BoldText:
			var b: PaperCard.BoldText = c
			var texts: Array = []
			for t: Node in b.get_children():
				texts.append(_text_state(t as PixelText))
			children.append(["b", b.position.x + 0.0, b.position.y + 0.0, PaperCard.text_w(b), PaperCard.text_h(b), texts])
		else:
			children.append(["?", c.get_class()])
	return {
		"w": w,
		"h": h,
		"dim": _fills(scene.dim),
		"card": _fills(scene.card),
		"body": [scene.body.position.x + 0.0, scene.body.position.y + 0.0],
		"cardRect": _rect(scene.card_rect),
		"closeRect": _rect(scene.close_rect),
		"children": children,
	}


## Where `got` and `want` first differ ("" when they agree): Arrays item by item, Dictionaries key by key (the keys of
## `want`), numbers by their bits (any NaN equals any NaN), the rest exactly (null for the dump's null).
static func _diff(got: Variant, want: Variant, path: String) -> String:
	var gt: int = typeof(got)
	var wt: int = typeof(want)
	if (gt == TYPE_FLOAT or gt == TYPE_INT) and (wt == TYPE_FLOAT or wt == TYPE_INT):
		var a: float = float(got)
		var b: float = float(want)
		if (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b):
			return ""
		return "%s: %s (%s), want %s (%s)" % [path, JsNumber.to_str(a), JsNumber.bits(a), JsNumber.to_str(b),
			JsNumber.bits(b)]
	if gt == TYPE_ARRAY and wt == TYPE_ARRAY:
		var ga: Array = got
		var wa: Array = want
		if ga.size() != wa.size():
			return "%s: %d items, want %d (%s, want %s)" % [path, ga.size(), wa.size(), str(ga), str(wa)]
		for k: int in ga.size():
			var d: String = _diff(ga[k], wa[k], "%s[%d]" % [path, k])
			if d != "":
				return d
		return ""
	if gt == TYPE_DICTIONARY and wt == TYPE_DICTIONARY:
		var gd: Dictionary = got
		var wd: Dictionary = want
		for k: Variant in wd.keys():
			if not gd.has(k):
				return "%s: no %s" % [path, str(k)]
			var d: String = _diff(gd[k], wd[k], "%s.%s" % [path, str(k)])
			if d != "":
				return d
		if gd.size() != wd.size():
			return "%s: %d keys, want %d" % [path, gd.size(), wd.size()]
		return ""
	if gt != wt or got != want:
		return "%s: %s, want %s" % [path, str(got), str(want)]
	return ""


func test_couch_shows_each_save_as_the_ts_lays_it_out() -> void:
	var calls: Array = []
	var game: Game = _begin(calls)
	var cases: Array = Fixtures.load("couch/screens")
	check_eq(cases.size(), 7, "saves")
	var frames: int = 0
	var sideways: int = 0
	var narrow: int = 0
	for c: Dictionary in cases:
		_put(c)
		var scene: CouchScene = CouchScene.new(game, func() -> void: pass)
		check_eq(scene.kind, "CouchScene")
		check_eq(scene.pauses_below, c["pausesBelow"], "%s: pausesBelow" % c["name"])
		var root: Array = []
		for n: Node in scene.root.get_children():
			root.append("dim" if n == scene.dim else "card" if n == scene.card else "body" if n == scene.body else "?")
		check_eq(root, c["root"], "%s: the root's children" % c["name"])
		for f: Dictionary in c["frames"]:
			# Both TS saves finished 2.3 without the unlock. The corrected ARMOUR row
			# is two glyphs wider than MAIL and keeps its right edge in every layout.
			if c["name"] in ["half", "witness"]:
				for child: Array in f["children"]:
					if child[0] == "t" and child[1][0][0][0] == "MAIL":
						child[1][0][0][0] = "ARMOUR"
						child[1][5] -= 16.0
						child[1][7] += 16.0
			var before: Array[Node] = scene.body.get_children()
			var got: Dictionary = _frame(scene, f["w"], f["h"])
			# The layout destroyed the body's old children but its graphics and CLOSE (PIXI's destroy: remove_child plus
			# queue_free); the queue is never flushed here, so the test frees them.
			for n: Node in before:
				if n == scene.gfx or n == scene.close_button:
					check(not n.is_queued_for_deletion(), "%s: the graphics or CLOSE destroyed" % c["name"])
				else:
					check(n.is_queued_for_deletion() and n.get_parent() == null, "%s: an old child kept" % c["name"])
					n.free()
			frames += 1
			if Display.is_landscape(f["w"], f["h"]):
				sideways += 1
				if scene._pad == 6:
					narrow += 1
			var d: String = _diff(got, f, "%s at %s x %s" % [c["name"], JsNumber.to_str(f["w"]), JsNumber.to_str(f["h"])])
			check(d == "", d)
		scene.root.free()
	check(frames >= 50, "only %d frames" % frames)
	check(sideways >= 15 and narrow >= 5, "sideways %d, narrow %d" % [sideways, narrow])
	_end(game)


## Godot-only: the card's SAVED row reads Date.now() from the campaign's clock (CampaignSave.date_now(): the harness's
## fixed time under the runners), not the system's: a save of this year reads with its time, one of another year with
## its year (the fixtures cannot tell while the system's year is the harness's, 2026).
func test_couch_reads_the_date_now_of_the_campaign_clock() -> void:
	var calls: Array = []
	var game: Game = _begin(calls)
	var saves: Dictionary = {}
	for c: Dictionary in Fixtures.load("couch/screens"):
		saves[c["name"]] = c
	_put(saves["witness"])
	for clock: Array in [[CampaignCases.FIXED_NOW, "1 JAN 12:00"], [1924992000000.0, "1 JAN 2026"],
			[1767225599000.0, "1 JAN 2026"]]:
		CampaignSave.clock = func() -> float: return clock[0]
		for view: Array in [[216.0, 400.0], [523.0, 235.0]]:
			var scene: CouchScene = CouchScene.new(game, func() -> void: pass)
			scene.resize(view[0], view[1])
			var shown: Array[String] = []
			for c: Node in scene.body.get_children():
				if c is PixelText:
					shown.append(str(((c as PixelText).content[0] as Dictionary)["text"]))
			var at: int = shown.find("SAVED")
			check(at >= 0 and at + 1 < shown.size() and shown[at + 1] == clock[1],
				"now %s at %s: %s" % [JsNumber.to_str(clock[0]), str(view), str(shown.slice(at, at + 2))])
			scene.root.free()
	_end(game)


func test_couch_closes_as_the_ts_closes() -> void:
	var calls: Array = []
	var game: Game = _begin(calls)
	var saves: Dictionary = {}
	for c: Dictionary in Fixtures.load("couch/screens"):
		saves[c["name"]] = c
	var runs: Array = Fixtures.load("couch/runs")
	check(runs.size() >= 10, "only %d runs" % runs.size())
	var closes: int = 0
	var opens: int = 0
	for r: Dictionary in runs:
		_put(saves[r["save"]])
		game.input = SvInput.new()
		var scene: CouchScene = CouchScene.new(game, func() -> void: calls.append("close"))
		var ops: Array = r["ops"]
		var states: Array = r["states"]
		check_eq(ops.size(), states.size(), "%s: states" % r["save"])
		for k: int in mini(ops.size(), states.size()):
			var op: Array = ops[k]
			calls.clear()
			match str(op[0]):
				"resize":
					# The old children the layout destroys are queued (never flushed here): the test frees them.
					var before: Array[Node] = scene.body.get_children()
					scene.resize(op[1], op[2])
					for n: Node in before:
						if n.is_queued_for_deletion():
							n.free()
				"key":
					game.input.trigger(str(op[1]))
				"update":
					game.input.update(DT)
					scene.update(DT)
				"tap":
					game.input.push_tap(op[1], op[2])
				"back":
					scene.back()
				"reopen":
					scene._closed = false
				_:
					check(false, "unknown op %s" % str(op))
			var got: Array = [calls.duplicate(), scene._time, _rect(scene.card_rect), _rect(scene.close_rect)]
			var d: String = _diff(got, states[k], "%s run, op %d %s" % [r["save"], k, str(op)])
			if d != "":
				check(false, d)
				break
			if calls.has("close"):
				closes += 1
			elif str(op[0]) == "update" and k > 0 and str((ops[k - 1] as Array)[0]) == "tap":
				opens += 1
		scene.root.free()
	check(closes >= 100 and opens >= 100, "taps that closed %d, that did not %d" % [closes, opens])
	_end(game)
