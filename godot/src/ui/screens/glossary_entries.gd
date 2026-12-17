## Port of src/ui/screens/glossaryEntries.ts
## The GLOSSARY's pages (godot/src/ui/screens/glossary_scene.gd) as data, and their layout as a pure function so
## the card's size can be measured before anything is drawn (tested).
##
## Sources (docs/STORY-SOURCES.md, "The glossary"):
## - THE CRUSADE: Alessandro Barbero's lecture on the Fourth Crusade (the Italian transcript in the
##   repository root), paraphrased in English, not quoted.
## - BULLYING: the owner's glossary drawn from Alberto Pellai and Barbara Tamborini, "Io dico no al
##   bullismo" (Mondadori, 2021): its 37 entries, in English, shortened to fit the card.
##
## Text is upper case ASCII (the pixel font has no other glyphs, but for the pronunciation marks of
## godot/src/core/render/text/pixel_font.gd).
##
## (A module with no class: `class_name GlossaryEntries`, its functions static. The TS interfaces are inner classes:
## `Sense` (GlossarySense: `ring`, `faded` false when absent), `Entry` (GlossaryEntry: `sub`, `note` "" when absent, the
## TS's undefined: both are only read for their truthiness), `Section` (GlossarySection: `source` "" when absent), `Page`
## (a GLOSSARY_PAGES entry: `entry`, `section`, `section_index`), the GlossaryItem union as `Item` (`kind` "text", "rule"
## or "ring") and its three shapes `TextItem` (`style`, `lines`, `x`, `y`, `w`, `h`, `gap`), `RuleItem` (`x`, `y`, `w`)
## and `RingItem` (`cx`, `cy`, `rx`, `ry`, `n`: also what ring_points, ring_below and the HandRing take, the TS's
## `{ cx, cy, rx, ry, n }`), `Layout` (GlossaryLayout: `columns_top` null when absent), `CardFit` (`heading` null when
## absent: upright), `Columns` (sidewaysColumns' result) and `SidewaysRing` (sidewaysRing's). A TS `string[]` of lines
## is a PackedStringArray; the TS's `Array<[number, number]>` of a ring's points is a PackedFloat64Array of x, y pairs
## (point k at 2k, 2k + 1). The spacings NORMAL, COMPACT and SIDEWAYS_GAPS are Dictionaries with the TS keys.
## Renamed (GDScript names): `sectionStart`, `wrapText`, `balancedWrap`, `ringPoints`, `ringBelow`, `sidewaysRing`,
## `ringExponent`, `layoutPage`, `tallestPage`, `cardHeight`, `fitCard`, `sidewaysColumns`, `layoutPageSideways`,
## `tallestPageSideways`, `cardHeightSideways`, `fitCardSideways` are `section_start`, `wrap_text`, `balanced_wrap`,
## `ring_points`, `ring_below`, `sideways_ring`, `ring_exponent`, `layout_page`, `tallest_page`, `card_height`,
## `fit_card`, `sideways_columns`, `layout_page_sideways`, `tallest_page_sideways`, `card_height_sideways`,
## `fit_card_sideways`; the module's `word`, `key`, `insideLoop`, `lineBoxes` are the statics `_word`, `_key`,
## `_inside_loop`, `_line_boxes`; the closures `text` and `chars` of layoutPage and layoutPageSideways are
## `_PageBuilder.text_upright`, `_PageBuilder.text_sideways` (the running `y` and `bottom` held by the builder: a lambda
## captures by value) and `_chars`, their `Math.max(0, ...lines.map((l) => l.length))` is `_longest`, and their local
## `S` (the spacing) is `sp` (`S` is a global class: story/steps/s.gd); sidewaysRing's `right` is `_ring_right`;
## ringExponent's `fits` is `_ring_fits`; CardFit's `textH`, `cardH` are `text_h`, `card_h`; sidewaysColumns' `leftW`,
## `rightX`, `rightW` are `left_w`, `right_x`, `right_w`. GLOSSARY_SECTIONS and GLOSSARY_PAGES are static vars (the TS's
## readonly constants: objects made with `new`). section_start returns a float, the TS's number, and takes any
## number as the TS does.)
class_name GlossaryEntries
extends RefCounted

const G := Config.GLOSSARY


## One sense of a headword: a label (A) NOUN, VALUES, ...) and its text.
class Sense:
	extends RefCounted
	var label: String
	var text: String
	## Circled by hand in red: the sense the game is about.
	var ring: bool
	## Greyed out: a sense the game is not about.
	var faded: bool

	func _init(p_label: String, p_text: String, p_ring: bool = false, p_faded: bool = false) -> void:
		label = p_label
		text = p_text
		ring = p_ring
		faded = p_faded


class Entry:
	extends RefCounted
	var id: String
	## The headword (may hold '\n').
	var head: String
	## Under the rule: the pronunciation, or where the word comes from ("": absent).
	var sub: String
	var senses: Array[Sense]
	## A last faded line (the book's story, the order of the moves; "": absent).
	var note: String

	func _init(p_id: String, p_head: String, p_sub: String, p_senses: Array[Sense], p_note: String = "") -> void:
		id = p_id
		head = p_head
		sub = p_sub
		senses = p_senses
		note = p_note


class Section:
	extends RefCounted
	var title: String
	## Shown at the foot of each of its pages ("": absent).
	var source: String
	var entries: Array[Entry]

	func _init(p_title: String, p_source: String, p_entries: Array[Entry]) -> void:
		title = p_title
		source = p_source
		entries = p_entries


## A page: its entry, its section and the section's index (a GLOSSARY_PAGES entry).
class Page:
	extends RefCounted
	var entry: Entry
	var section: Section
	var section_index: int

	func _init(p_entry: Entry, p_section: Section, p_section_index: int) -> void:
		entry = p_entry
		section = p_section
		section_index = p_section_index


## A placed piece of a page, in px from the card's inner top-left corner (the TS GlossaryItem; `kind` tells its shape).
class Item:
	extends RefCounted
	var kind: String


## A piece of text (`gap`: between lines).
class TextItem:
	extends Item
	var style: String
	var lines: PackedStringArray
	var x: float
	var y: float
	var w: float
	var h: float
	var gap: float

	func _init(p_style: String, p_lines: PackedStringArray, p_x: float, p_y: float, p_w: float, p_h: float,
			p_gap: float) -> void:
		kind = "text"
		style = p_style
		lines = p_lines
		x = p_x
		y = p_y
		w = p_w
		h = p_h
		gap = p_gap


## The rule under the headword.
class RuleItem:
	extends Item
	var x: float
	var y: float
	var w: float

	func _init(p_x: float, p_y: float, p_w: float) -> void:
		kind = "rule"
		x = p_x
		y = p_y
		w = p_w


## The hand-drawn ring around the circled sense (a superellipse of exponent `n`).
class RingItem:
	extends Item
	var cx: float
	var cy: float
	var rx: float
	var ry: float
	var n: float

	func _init(p_cx: float, p_cy: float, p_rx: float, p_ry: float, p_n: float) -> void:
		kind = "ring"
		cx = p_cx
		cy = p_cy
		rx = p_rx
		ry = p_ry
		n = p_n


class Layout:
	extends RefCounted
	var items: Array[Item]
	## Height of the page's text (the counter and buttons go under it).
	var height: float
	## Sideways: where the two columns start (under the GLOSSARY heading when there is one); null: absent (upright).
	var columns_top: Variant

	func _init(p_items: Array[Item], p_height: float, p_columns_top: Variant = null) -> void:
		items = p_items
		height = p_height
		columns_top = p_columns_top


const BARBERO: String = "AFTER A. BARBERO"
const PELLAI: String = "AFTER PELLAI AND TAMBORINI (2021)"


## A bullying entry: its meaning and the key idea, circled (`note` "": none, the TS's `...(note ? { note } : {})`).
static func _word(id: String, head: String, pos: String, meaning: String, idea: String, note: String = "") -> Entry:
	return Entry.new(id, head, "", [Sense.new(pos, meaning), Sense.new("KEY IDEA,", idea, true)] as Array[Sense], note)


## A key word of the book: one per chapter, each with the chapter's story.
static func _key(id: String, head: String, pos: String, meaning: String, idea: String, story: String) -> Entry:
	return GlossaryEntries._word(id, head, pos, meaning, idea, "IN THE BOOK: %s" % story)


static var GLOSSARY_SECTIONS: Array[Section] = GlossaryEntries._sections()


static func _sections() -> Array[Section]:
	return [
		Section.new("THE GAME", "", [
			Entry.new("supervillain", "SUPERVILLAIN,\nSUPERVILLAINED", "/ˈsuːpərvilən/", [
				Sense.new("A) NOUN,", "A FICTIONAL VILLAIN HAVING EXTRAORDINARY OR SUPERHUMAN POWERS", false, true),
				Sense.new("B) VERB,", "TO GROW UP STRONG;\nTO GET CHARACTER", true),
			] as Array[Sense]),
		] as Array[Entry]),
		Section.new("THE CRUSADE", BARBERO, [
			Entry.new("crusader", "CRUSADER", "LATIN: CRUCESIGNATUS", [
				Sense.new("NOUN,", "SIGNED WITH THE CROSS: ONE WHO VOWED TO GO, A CLOTH CROSS SEWN ON HIS CLOTHES."),
				Sense.new("VALUES,", "A PROMISE ALL CAN SEE; FAITH; THE PARDON OF HIS SINS, WORTH RISKING HIS SKIN.", true),
			] as Array[Sense], "'CRUSADE' IS A MODERN WORD. TO THEM, JERUSALEM WAS WORTH DYING FOR."),
			Entry.new("knight", "KNIGHT", "CLARI'S OLD FRENCH:\nLI POVRE CHEVALIER", [
				Sense.new("NOUN,", "A LORD TO THE PEASANTS, BUT A POOR KNIGHT NEXT TO LI RIKE HOMME, THE RICH MEN."),
				Sense.new("VALUES,", "HONOUR AND SHAME; LOYALTY TO HIS LORD; THE VANGUARD; NEVER TURNING BACK.", true),
			] as Array[Sense], "THE RICH MEN TOOK THE BEST HOUSES AND THE FINEST LOOT; THE POOR KNIGHTS, ONLY SILVER."),
			Entry.new("journey", "JOURNEY,\nPILGRIMAGE", "", [
				Sense.new("NOUN,", "THE HOLY VOYAGE TO JERUSALEM: THE CRUSADERS CALLED THEMSELVES PILGRIMS."),
				Sense.new("VALUES,", "LEAVING HOME FOR GOD; ADVENTURE; WONDER AT THE WORLD; COMING HOME TO GIVE.", true),
			] as Array[Sense], "ROBERT CAME HOME TO PICARDY WITH RELICS, AND GAVE THEM TO HIS PARISH."),
		] as Array[Entry]),
		Section.new("BULLYING: KEY WORDS", PELLAI, [
			_key("courage", "COURAGE", "NOUN,", "CHOOSING TO HELP SOMEONE IN TROUBLE INSTEAD OF LOOKING AWAY.", "IT WORKS WHEN MANY SHARE IT: IF THE GROUP STEPS IN, THE BULLY ENDS UP ALONE.", "WILLY MONTEIRO DUARTE"),
			_key("resilience", "RESILIENCE", "NOUN,", "TURNING A PAINFUL EXPERIENCE INTO A CHANCE TO BRING OUT YOUR BEST.", "DON'T STAY UNDER THE WAVE: LEARN TO RIDE IT.", "MIKA"),
			_key("awareness", "AWARENESS", "NOUN,", "UNDERSTANDING THE WEIGHT YOUR ACTIONS HAVE ON OTHER PEOPLE'S LIVES.", "EVEN A BULLY CAN CHANGE, BY THINKING OVER HIS MISTAKES.", "DANIEL ZACCARO"),
			_key("power", "POWER", "NOUN,", "THE ABILITY TO LEAVE A MARK AND TO INFLUENCE OTHERS.", "NOT GOOD OR BAD IN ITSELF: WHAT COUNTS IS HOW YOU CHOOSE TO USE IT.", "GANDHI AND HITLER"),
			_key("victim", "VICTIM", "NOUN,", "SOMEONE SINGLED OUT AS THE TARGET OF REPEATED ATTACKS.", "NOTHING IS WRONG WITH YOU: BREAK THE SILENCE AND ASK FOR HELP.", "SUSAN BOYLE"),
			_key("team-or-pack", "TEAM OR PACK?", "PHRASE,", "A TEAM WORKS TOGETHER AND PROTECTS EVERYONE; A PACK COMPETES AND CRUSHES THE WEAKEST.", "BULLYING IS PREVENTED BY TURNING THE GROUP INTO A TEAM.", "THE VOLLEYBALL MATCH"),
			_key("cyberbullying", "CYBERBULLYING", "NOUN,", "BULLYING ONLINE: INSULTS, PHOTOS OR VIDEOS SPREAD TO HUMILIATE.", "WHAT HAPPENS ONLINE HURTS IN REAL LIFE, AND A CLICK CAN'T STOP IT.", "CAROLINA PICCHIO"),
			_key("diversity", "DIVERSITY", "NOUN,", "WHAT SETS YOU APART FROM OTHERS AND FROM IMPOSED STANDARDS.", "IT BECOMES A STRENGTH WHEN YOU STOP SEEING YOURSELF THROUGH OTHERS' EYES.", "WINNIE HARLOW"),
			_key("self-esteem", "SELF-ESTEEM", "NOUN,", "THE VALUE YOU GIVE YOURSELF, LIMITS AND STRENGTHS INCLUDED.", "BELIEVING IN YOURSELF MAKES YOU A HARD TARGET, AND MAKES OTHERS STRONGER TOO.", "DANIELE CASSIOLI"),
			_key("i-say-no", "I SAY NO", "PHRASE,", "SPEAKING OUT AGAINST AN INJUSTICE INSTEAD OF PUTTING UP WITH IT OR IGNORING IT.", "EVEN THE YOUNGEST CAN CHANGE THINGS, ABOVE ALL TOGETHER.", "GRETA THUNBERG, CLAUDETTE COLVIN, ERIN BROCKOVICH, #METOO"),
		] as Array[Entry]),
		Section.new("BULLYING: ROLES", PELLAI, [
			_word("bully", "BULLY", "NOUN,", "SOMEONE WHO USES FORCE, WORDS OR EXCLUSION TO DOMINATE OTHERS.", "BULLYING HIDES WEAKNESS: ANGER AND PAIN WITH NO WORDS BECOME FISTS. NOT A LABEL FOR LIFE."),
			_word("bystander", "BYSTANDER", "NOUN,", "SOMEONE WHO WATCHES AND KEEPS QUIET, OFTEN AFRAID OF BEING THE NEXT TARGET.", "SILENCE LEAVES THE FIELD TO THE BULLY; THE BYSTANDER'S CHOICE CAN TURN THE SCENE AROUND."),
			_word("trusted-adult", "TRUSTED ADULT", "NOUN,", "A PARENT, A TEACHER, THE HEAD TEACHER OR THE SCHOOL COUNSELLOR.", "THEY MUST KNOW WHAT IS HAPPENING: THEY ARE ON YOUR SIDE, EVEN IF YOU GOT INTO TROUBLE."),
			_word("keyboard-warrior", "KEYBOARD WARRIOR", "NOUN,", "SOMEONE WHO FEELS FREE TO INSULT FROM BEHIND A SCREEN OR A FAKE PROFILE.", "'I DIDN'T THINK ABOUT IT' DOES NOT UNDO THE HARM."),
		] as Array[Entry]),
		Section.new("BULLYING: DYNAMICS", PELLAI, [
			_word("bullying", "BULLYING", "NOUN,", "MAKING SOMEONE SUFFER ON PURPOSE, AGAIN AND AGAIN, TO FEEL STRONGER.", "IT AIMS TO FRIGHTEN: IF EVERYONE RUNS AWAY, THE BULLY WINS."),
			_word("target", "TARGET", "NOUN,", "THE ONE PICKED ON FOR A WEAK SPOT OR A DIFFERENCE.", "ACCEPTING YOUR WEAK SPOTS TAKES POWER FROM THOSE WHO USE THEM AGAINST YOU."),
			_word("exclusion", "EXCLUSION", "NOUN,", "BULLYING MADE OF THINGS THAT DON'T HAPPEN: NO INVITATION, SILENCES, ROLLED EYES.", "YOU CAN HURT SOMEONE WITHOUT TOUCHING OR INSULTING THEM."),
			_word("silence", "SILENCE", "NOUN,", "THE MOST COMMON REACTION OF VICTIMS AND BYSTANDERS, OUT OF SHAME OR FEAR.", "IT LETS BULLYING GO ON: BREAK IT BY TALKING TO SOMEONE."),
			_word("joke", "JOKE", "NOUN,", "SOMETHING THAT MAKES THE ONE ON THE RECEIVING END SMILE TOO.", "IF IT HUMILIATES OR SHAMES, IT'S NOT A JOKE."),
			_word("stereotype", "STEREOTYPE", "NOUN,", "ONE MODEL OF BEAUTY OR STRENGTH THAT EVERYONE IS SUPPOSED TO MATCH.", "PERFECT PICTURES ARE RETOUCHED; CHASING THEM ERASES WHAT MAKES YOU UNIQUE."),
		] as Array[Entry]),
		Section.new("BULLYING: POWER", PELLAI, [
			_word("power-to-act", "POWER TO ACT", "NOUN,", "YOUR OWN ABILITY TO LEAVE A MARK: AT SCHOOL, IN SPORT, IN ART, WITH OTHERS.", "WE ALL NEED IT; WHAT COUNTS IS HOW YOU EARN IT."),
			_word("power-of-service", "POWER OF SERVICE", "NOUN,", "POWER AT THE SERVICE OF OTHERS: WITH ALLIES, FOR THOSE IN NEED, THROUGH YOUR SKILLS, OVER THOSE YOU LEAD.", "USED WELL IT BECOMES COMPETENCE; USED BADLY IT STAYS A FORCE THAT OPPRESSES."),
			_word("domination", "DOMINATION", "NOUN,", "FEELING STRONG BY CRUSHING OTHERS.", "IT'S THE SHORTCUT: IT MAKES YOU FEARED, NOT CAPABLE."),
			_word("competence", "COMPETENCE", "NOUN,", "FEELING STRONG THROUGH WHAT YOU CAN DO AND SHARE.", "IT MAKES YOUR LIFE BETTER, AND THE LIVES OF THOSE AROUND YOU."),
			_word("responsibility", "RESPONSIBILITY", "NOUN,", "THE DUTY THAT COMES WITH ALL POWER.", "THE MORE POWER YOU HAVE, THE HARDER YOU MUST WORK SO THAT EVERYONE TAKES PART."),
		] as Array[Entry]),
		Section.new("BULLYING: WHAT TO DO", PELLAI, [
			_word("say-stop", "SAY STOP", "PHRASE,", "A FIRM, CLEAR MESSAGE THAT BLOCKS THE BULLY'S ACTION.", "THE FIRST MOVE. IF YOU CAN'T DO IT ALONE, GO TO THE SECOND.", "MOVE 1 OF 3"),
			_word("tell-someone", "TELL SOMEONE", "PHRASE,", "TELLING A TRUSTED ADULT EVERYTHING.", "ONCE AN ADULT KNOWS, HELP GETS MOVING.", "MOVE 2 OF 3"),
			_word("get-support", "GET SUPPORT", "PHRASE,", "GETTING HELP TO LEAVE THE ROLE OF VICTIM AND TO HEAL THE WOUNDS INSIDE.", "ASKING FOR HELP IS THE MOST IMPORTANT THING TO DO.", "MOVE 3 OF 3"),
			_word("empathy", "EMPATHY", "NOUN,", "IMAGINING AND FEELING WHAT THE OTHER PERSON FEELS.", "IT STOPS THE HAND BEFORE IT STRIKES."),
			_word("two-chairs", "THE TWO CHAIRS GAME", "NOUN,", "AN ACTIVITY IN WHICH THE BULLY AND THE VICTIM SWAP PLACES.", "IN SOMEONE ELSE'S SHOES YOU FEEL THE WEIGHT OF YOUR ACTIONS."),
			_word("three-rs", "THE THREE RS", "NOUN,", "RESPONSIBILITY, RESPECT, RECIPROCITY: THE RULES FOR EVERY CLICK.", "THINK BEFORE YOU POST; YOUR WORDS SAY A LOT ABOUT YOU; HOW WOULD YOU FEEL IN THEIR PLACE?"),
			_word("virtual-is-real", "VIRTUAL IS REAL", "PHRASE,", "THE FIRST POINT OF THE MANIFESTO OF NON-HOSTILE COMMUNICATION.", "ONLINE, DO ONLY WHAT YOU WOULD HAVE THE COURAGE TO DO IN PERSON."),
			_word("postal-police", "POSTAL POLICE", "NOUN,", "IN ITALY, THE POLICE WHO DEAL WITH WHAT HAPPENS ONLINE.", "AGAINST CYBERBULLYING THERE IS REAL HELP."),
			_word("all-for-one", "ALL FOR ONE,\nONE FOR ALL", "PHRASE,", "THE MOTTO OF A GROUP THAT WORKS AS A TEAM.", "A UNITED GROUP IS WORTH MORE THAN THE SUM OF ITS MEMBERS."),
			_word("cooperation", "COOPERATION", "NOUN,", "PUTTING YOUR SKILLS AT THE SERVICE OF THE GROUP.", "THE OPPOSITE OF THE PACK, AND THE REAL PREVENTION."),
			_word("inclusion", "INCLUSION", "NOUN,", "WELCOMING EVERYONE, WHATEVER THEIR ORIGIN, RELIGION, GENDER, ORIENTATION, HEALTH OR MEANS.", "THERE ARE NO SECOND-CLASS PEOPLE."),
			_word("seeing-with-the-heart", "SEEING WITH\nTHE HEART", "PHRASE,", "SEEING PEOPLE BEYOND THEIR LOOKS.", "LOOK AT WHAT IS ESSENTIAL, NOT AT THE FLAW."),
		] as Array[Entry]),
	]


## Every page in order, with its section.
static var GLOSSARY_PAGES: Array[Page] = GlossaryEntries._pages()


static func _pages() -> Array[Page]:
	var out: Array[Page] = []
	for section_index: int in GLOSSARY_SECTIONS.size():
		var section: Section = GLOSSARY_SECTIONS[section_index]
		for entry: Entry in section.entries:
			out.append(Page.new(entry, section, section_index))
	return out


## The page that `step` sections away from `page` starts on (wrapping around). A `page` that names no page (out of
## range, not whole: the TS's `GLOSSARY_PAGES[page]?.sectionIndex ?? 0`) counts as section 0; -1 when no section is
## `step` away (a step that is not whole).
static func section_start(page: float, step: float) -> float:
	var n: float = GLOSSARY_SECTIONS.size()
	var current: float = 0.0
	if page >= 0 and page < GLOSSARY_PAGES.size() and page == floorf(page):
		current = GLOSSARY_PAGES[int(page)].section_index
	var target: float = JsMath.rem(JsMath.rem(current + step, n) + n, n)
	for k: int in GLOSSARY_PAGES.size():
		if float(GLOSSARY_PAGES[k].section_index) == target:
			return k
	return -1


## Press Start 2P at 8 px (godot/src/core/render/text/pixel_font.gd): advance and line height of a glyph at scale 1.
const GLYPH: float = 8
## Gap between lines of the card's text (px).
const LINE_GAP: float = 3


## Greedy word wrap at `max_chars` (as PixelText does), keeping '\n'; long words are cut.
static func wrap_text(text: String, max_chars: float) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	var max_len: float = JsMath.max(1, max_chars)
	for para: String in text.split("\n"):
		var line: String = ""
		for w: String in para.split(" ", false):
			if line == "":
				line = w
			elif line.length() + 1 + w.length() <= max_len:
				line += " %s" % w
			else:
				out.append(line)
				line = w
			while line.length() > max_len:
				# `slice` takes the whole part of a number (max_len is at least 1 here).
				out.append(line.substr(0, int(max_len)))
				line = line.substr(int(max_len))
		out.append(line)
	return out


## The styles of a page's texts (the TS GlossaryTextStyle): "heading", "section", "head", "sub", "label",
## "labelFaded", "body", "faded", "ringed", "small".


## Greedy word wrap at `max_chars`, as wrap_text, but as narrow as it can be in as many lines (no word left alone on the
## last).
static func balanced_wrap(text: String, max_chars: float) -> PackedStringArray:
	var lines: PackedStringArray = GlossaryEntries.wrap_text(text, max_chars)
	if lines.size() < 2 or text.contains("\n"):
		return lines
	var longest: float = -INF
	for w: String in text.split(" "):
		longest = maxf(longest, w.length())
	var c: float = maxf(longest, ceilf(float(text.length()) / lines.size()))
	while c < max_chars:
		var narrower: PackedStringArray = GlossaryEntries.wrap_text(text, c)
		if narrower.size() == lines.size():
			return narrower
		c += 1
	return lines


## Steps of the hand-drawn ring's one loop (glossary_scene.gd HandRing), its end overshooting its start by
## G.RING_OVERSHOOT more.
const RING_STEPS: float = 64


## The points of the hand-drawn ring around a circled sense, in drawing order: a superellipse
## (exponent `n`) that wobbles a little and whose end overshoots its start, a little higher. Pure:
## the scene strokes them (glossary_scene.gd HandRing), the sideways layout checks they clear the text.
## (x, y pairs: point k at 2k, 2k + 1.)
static func ring_points(item: RingItem) -> PackedFloat64Array:
	var pts: PackedFloat64Array = PackedFloat64Array()
	var steps: float = RING_STEPS
	var e: float = 2 / item.n
	var k: float = 0
	while k <= steps + G.RING_OVERSHOOT:
		var a: float = -PI * 0.9 + (k / steps) * PI * 2
		var wob: float = 1 + 0.035 * JsMath.sin(a * 3 + 0.6) + (k / steps) * 0.05
		var c: float = JsMath.cos(a)
		var s: float = JsMath.sin(a)
		pts.append(item.cx + JsMath.sign(c) * JsMath.pow(absf(c), e) * item.rx * wob)
		pts.append(item.cy + JsMath.sign(s) * JsMath.pow(absf(s), e) * item.ry * wob - (k / steps) * 2)
		k += 1
	return pts


## Whether (x, y) is inside the ring's first loop (ray casting over its points).
static func _inside_loop(pts: PackedFloat64Array, x: float, y: float) -> bool:
	var inside: bool = false
	var n: int = int(RING_STEPS) + 1
	var j: int = n - 1
	for i: int in n:
		var xi: float = pts[2 * i]
		var yi: float = pts[2 * i + 1]
		var xj: float = pts[2 * j]
		var yj: float = pts[2 * j + 1]
		if (yi > y) != (yj > y) and x < ((xj - xi) * (y - yi)) / (yj - yi) + xi:
			inside = not inside
		j = i
	return inside


## The ink of `lines` centred in a block whose top-left is (x, y) and `w` wide, 8-px cells `gap` apart: [x0, y0, x1, y1]
## each (one PackedFloat64Array of four per line).
static func _line_boxes(lines: PackedStringArray, x: float, y: float, w: float, gap: float) -> Array[PackedFloat64Array]:
	var out: Array[PackedFloat64Array] = []
	for k: int in lines.size():
		var lw: float = lines[k].length() * GLYPH
		var x0: float = x + JsMath.round((w - lw) / 2)
		var y0: float = y + k * (GLYPH + gap)
		out.append(PackedFloat64Array([x0, y0, x0 + lw - 1, y0 + GLYPH - 1]))
	return out


## Clear space kept between the ring's line (its 1.5-px stroke and soft shadow) and a glyph's ink, sideways (px).
const RING_CLEAR: float = 2
## How far the ring's drawn line reaches past its points: half its 1.5-px stroke and its shadow, 0.6 px across and 0.5
## down (px).
const RING_STROKE: float = 1.5


## How far (px, whole) a ring drawn as `item` must go down for its line, the start's tail and the
## end's overshoot included (ring_points), to keep RING_CLEAR under a box from `x0` to `x1` whose
## lower edge is `bottom` (the sense's label above it, sideways). Pure (tested).
static func ring_below(item: RingItem, x0: float, x1: float, bottom: float) -> float:
	var pts: PackedFloat64Array = GlossaryEntries.ring_points(item)
	var top: float = INF
	for k: int in range(1, int(pts.size() / 2.0)):
		var ax: float = pts[2 * (k - 1)]
		var ay: float = pts[2 * (k - 1) + 1]
		var bx: float = pts[2 * k]
		var by: float = pts[2 * k + 1]
		# A stretch of the line that reaches over the box (with RING_CLEAR either side).
		if maxf(ax, bx) >= x0 - RING_CLEAR and minf(ax, bx) <= x1 + RING_CLEAR:
			top = JsMath.min(JsMath.min(top, ay), by)
	return 0.0 if top == INF else JsMath.max(0, ceilf(bottom + RING_CLEAR - top))


## sidewaysRing's result: the ring's radii, its exponent and how much taller it grew (px each way).
class SidewaysRing:
	extends RefCounted
	var rx: float
	var ry: float
	var n: float
	var grow: float

	func _init(p_rx: float, p_ry: float, p_n: float, p_grow: float) -> void:
		rx = p_rx
		ry = p_ry
		n = p_n
		grow = p_grow


## sidewaysRing's closure `right`: the right side of the rings of exponents 2 and 8 of radius `r` (their wobble, stroke
## and shadow).
static func _ring_right(cx: float, cy: float, r: float, ry0: float) -> float:
	var most: float = -INF
	for n: float in [2.0, 8.0]:
		var pts: PackedFloat64Array = GlossaryEntries.ring_points(RingItem.new(cx, cy, r, ry0, n))
		for k: int in int(pts.size() / 2.0):
			most = maxf(most, pts[2 * k])
	return most + RING_STROKE


## The ring around a circled sense held sideways: `lines` centred in a block `w` x `h` whose
## top-left is (x, y). As upright (the text's size plus RING_PAD_X, RING_PAD_Y, a rounder ring
## first), but checked against the ring as it is drawn (its wobble and drift) so it clears every
## glyph by RING_CLEAR, kept left of `max_right` (the card's inner frame), and taller (`grow` px each
## way) when it cannot clear them otherwise. Pure (tested).
static func sideways_ring(lines: PackedStringArray, x: float, y: float, w: float, h: float, gap: float,
		max_right: float) -> SidewaysRing:
	var cx: float = x + w / 2
	var boxes: Array[PackedFloat64Array] = GlossaryEntries._line_boxes(lines, x, y, w, gap)
	var ry0: float = h / 2 + G.RING_PAD_Y
	var rx: float = w / 2 + G.RING_PAD_X
	# Narrower while its right side (wobble, stroke and shadow) would reach the frame.
	while rx > w / 2 + RING_CLEAR and GlossaryEntries._ring_right(cx, y + h / 2, rx, ry0) > max_right:
		rx -= 0.5
	for grow: int in 17:
		for n: float in [2.0, 4.0, 6.0, 8.0]:
			var pts: PackedFloat64Array = GlossaryEntries.ring_points(RingItem.new(cx, y + h / 2, rx, ry0 + grow, n))
			var clear: bool = true
			for b: PackedFloat64Array in boxes:
				var x0: float = b[0]
				var y0: float = b[1]
				var x1: float = b[2]
				var y1: float = b[3]
				if not (GlossaryEntries._inside_loop(pts, x0 - RING_CLEAR, y0 - RING_CLEAR)
						and GlossaryEntries._inside_loop(pts, x1 + RING_CLEAR, y0 - RING_CLEAR)
						and GlossaryEntries._inside_loop(pts, x0 - RING_CLEAR, y1 + RING_CLEAR)
						and GlossaryEntries._inside_loop(pts, x1 + RING_CLEAR, y1 + RING_CLEAR)):
					clear = false
					break
			if clear:
				return SidewaysRing.new(rx, ry0 + grow, n, grow)
	return SidewaysRing.new(rx, ry0 + 16, 8, 16)


## Spacing of a page (px). COMPACT is for short views (a desktop window, at most 0.62 as wide as
## it is tall, can be only about 300 px high): no GLOSSARY heading, tighter gaps and lines.
const NORMAL: Dictionary = {"heading": true, "section": 9.0, "head": 3.0, "rule": 5.0, "sub": 10.0, "label": 4.0,
	"labelRing": 10.0, "body": 11.0, "ring": 14.0, "note": 8.0, "source": 8.0, "line": LINE_GAP}
const COMPACT: Dictionary = {"heading": false, "section": 6.0, "head": 2.0, "rule": 4.0, "sub": 5.0, "label": 2.0,
	"labelRing": 8.0, "body": 6.0, "ring": 10.0, "note": 4.0, "source": 4.0, "line": 2.0}


## ringExponent's closure `fits`: every line's ends inside the superellipse of exponent `n`.
static func _ring_fits(lines: PackedStringArray, rx: float, ry: float, gap: float, h: float, n: float) -> bool:
	for k: int in lines.size():
		var hx: float = maxf(0, (lines[k].length() * GLYPH) / 2 - 4)
		var top: float = k * (GLYPH + gap)
		for y: float in [top + 1, top + GLYPH - 1]:
			if not (JsMath.pow(absf(hx / rx), n) + JsMath.pow(absf((y - h / 2) / ry), n) <= 1):
				return false
	return true


## The exponent of the hand-drawn ring (a superellipse |x/rx|^n + |y/ry|^n = 1) around centred
## lines: the roundest of 2 (an ellipse), 4, 6, 8 that keeps every line's ends inside it. A glyph
## does not fill its cell, so a corner may graze the ring by a few px.
static func ring_exponent(lines: PackedStringArray, rx: float, ry: float, gap: float = LINE_GAP) -> float:
	var h: float = lines.size() * GLYPH + (lines.size() - 1) * gap
	for n: float in [2.0, 4.0, 6.0]:
		if GlossaryEntries._ring_fits(lines, rx, ry, gap, h, n):
			return n
	return 8


## The closures of layoutPage and layoutPageSideways: the page's items so far, the running `y` and, sideways, the
## lowest edge of the column so far (`bottom`).
class _PageBuilder:
	extends RefCounted
	var items: Array[Item] = []
	var y: float = 0.0
	var bottom: float = 0.0
	## The spacing's gap between lines (S.line).
	var line: float

	func _init(p_line: float) -> void:
		line = p_line

	## layoutPage's `text`: `x` a number or "center" (centred in `inner`).
	func text_upright(inner: float, style: String, lines: PackedStringArray, x: Variant, text_scale: float = 1,
			bold: bool = false) -> TextItem:
		var w: float = GlossaryEntries._longest(lines) * GLYPH * text_scale + (1 if bold else 0)
		var h: float = lines.size() * GLYPH * text_scale + maxf(0, lines.size() - 1) * line
		var px: float = JsMath.round((inner - w) / 2) if x is String else float(x)
		var item: TextItem = TextItem.new(style, lines, px, y, w, h, line)
		items.append(item)
		return item

	## layoutPageSideways' `text`: in the column from `x0`, `col_w` wide (`x` a number or "center"); `bottom` follows.
	func text_sideways(style: String, lines: PackedStringArray, x0: float, col_w: float, x: Variant,
			text_scale: float = 1, bold: bool = false) -> TextItem:
		var w: float = GlossaryEntries._longest(lines) * GLYPH * text_scale + (1 if bold else 0)
		var h: float = lines.size() * GLYPH * text_scale + maxf(0, lines.size() - 1) * line
		var px: float = x0 + (JsMath.round((col_w - w) / 2) if x is String else float(x))
		var item: TextItem = TextItem.new(style, lines, px, y, w, h, line)
		items.append(item)
		bottom = JsMath.max(bottom, y + h)
		return item


## `Math.max(0, ...lines.map((l) => l.length))`.
static func _longest(lines: PackedStringArray) -> float:
	var most: float = 0
	for l: String in lines:
		most = maxf(most, l.length())
	return most


## The closure `chars`: whole glyphs in `w` px.
static func _chars(w: float) -> float:
	return floorf(w / GLYPH)


## Lays a page out in a card whose inner width is `inner` px (compact: for short views). Pure.
static func layout_page(page: int, inner: float, compact: bool = false) -> Layout:
	var entry: Entry = GLOSSARY_PAGES[page].entry
	var section: Section = GLOSSARY_PAGES[page].section
	var sp: Dictionary = COMPACT if compact else NORMAL
	var b: _PageBuilder = _PageBuilder.new(sp["line"])
	if sp["heading"]:
		b.y += b.text_upright(inner, "heading", PackedStringArray(["GLOSSARY"]), "center", 2, true).h + 4
	b.y += b.text_upright(inner, "section", GlossaryEntries.wrap_text(section.title, _chars(inner)), "center").h \
		+ float(sp["section"])
	b.y += b.text_upright(inner, "head", GlossaryEntries.wrap_text(entry.head, _chars(inner - 1)), 0.0, 1, true).h \
		+ float(sp["head"])
	b.items.append(RuleItem.new(0, b.y, inner))
	b.y += float(sp["rule"])
	if entry.sub != "":
		b.y += b.text_upright(inner, "sub", GlossaryEntries.wrap_text(entry.sub, _chars(inner)), 0.0).h + float(sp["sub"])
	for sense: Sense in entry.senses:
		b.y += b.text_upright(inner, "labelFaded" if sense.faded else "label", PackedStringArray([sense.label]), 0.0, 1,
			true).h + float(sp["labelRing"] if sense.ring else sp["label"])
		if sense.ring:
			var lines: PackedStringArray = GlossaryEntries.wrap_text(sense.text, _chars(inner - G.RING_PAD_X * 2))
			var t: TextItem = b.text_upright(inner, "ringed", lines, "center")
			var rx: float = t.w / 2 + G.RING_PAD_X
			var ry: float = t.h / 2 + G.RING_PAD_Y
			b.items.append(RingItem.new(t.x + t.w / 2, b.y + t.h / 2, rx, ry,
				GlossaryEntries.ring_exponent(lines, rx, ry, sp["line"])))
			b.y += t.h + float(sp["ring"])
		else:
			b.y += b.text_upright(inner, "faded" if sense.faded else "body", GlossaryEntries.wrap_text(sense.text,
				_chars(inner - 8)), 8.0).h + float(sp["body"])
	if entry.note != "":
		b.y += b.text_upright(inner, "small", GlossaryEntries.wrap_text(entry.note, _chars(inner)), 0.0).h \
			+ float(sp["note"])
	if section.source != "":
		b.y += b.text_upright(inner, "small", GlossaryEntries.wrap_text(section.source, _chars(inner)), 0.0).h \
			+ float(sp["source"])
	return Layout.new(b.items, b.y)


## Height of the tallest page at this inner width: the card keeps one size as the pages turn.
static func tallest_page(inner: float, compact: bool = false) -> float:
	var most: float = -INF
	for k: int in GLOSSARY_PAGES.size():
		most = maxf(most, GlossaryEntries.layout_page(k, inner, compact).height)
	return most


## The card's padding (less when compact), its page counter (not when compact), its button row (px).
const CARD_PAD: float = 10
const COMPACT_PAD: float = 6
const COUNTER_H: float = 8
const COUNTER_GAP: float = 6
const BUTTON_H: float = 15
const COMPACT_BUTTON_GAP: float = 5


## The card's height around `text_h` px of text.
static func card_height(text_h: float, compact: bool) -> float:
	return (COMPACT_PAD if compact else CARD_PAD) * 2 + text_h \
		+ (COMPACT_BUTTON_GAP if compact else COUNTER_H + COUNTER_GAP) + BUTTON_H


class CardFit:
	extends RefCounted
	var compact: bool
	## Card width, padding, and the text's width inside.
	var cw: float
	var pad: float
	var inner: float
	## Height of the text area (every page fits, unless clipped).
	var text_h: float
	## Even compact, the tallest page is cut at the bottom (only in views under about 300 px).
	var clipped: bool
	var card_h: float
	## Sideways: the GLOSSARY heading over the two columns (layout_page_sideways); upright it goes with `compact` (null:
	## absent, as fit_card leaves it).
	var heading: Variant

	func _init(p_compact: bool, p_cw: float, p_pad: float, p_inner: float, p_text_h: float, p_clipped: bool,
			p_card_h: float, p_heading: Variant = null) -> void:
		compact = p_compact
		cw = p_cw
		pad = p_pad
		inner = p_inner
		text_h = p_text_h
		clipped = p_clipped
		card_h = p_card_h
		heading = p_heading


## How the card fits a `view_w` x `view_h` view: the normal layout (8 px margins) if it fits, else
## the compact one (no heading, no counter, tighter gaps, 4 px margins, less padding), else the
## compact one cut to the view, so the buttons always stay on the screen. Pure (tested).
static func fit_card(view_w: float, view_h: float, card_width: float = G.CARD_WIDTH) -> CardFit:
	var cw: float = JsMath.min(view_w - 16, card_width)
	var inner: float = cw - CARD_PAD * 2
	var normal: float = GlossaryEntries.tallest_page(inner, false)
	if GlossaryEntries.card_height(normal, false) <= view_h - 16:
		return CardFit.new(false, cw, CARD_PAD, inner, normal, false, GlossaryEntries.card_height(normal, false))
	var ccw: float = JsMath.min(view_w - 8, card_width)
	var cinner: float = ccw - COMPACT_PAD * 2
	var tall: float = GlossaryEntries.tallest_page(cinner, true)
	var text_h: float = JsMath.min(tall, JsMath.max(40, view_h - 8 - GlossaryEntries.card_height(0, true)))
	return CardFit.new(true, ccw, COMPACT_PAD, cinner, text_h, text_h < tall, GlossaryEntries.card_height(text_h, true))


## Held sideways (a view wider than tall): the card about twice as wide and two columns, the word
## on the left (its section, the headword, the rule, the pronunciation or origin, the senses the
## game is not about), the circled sense, the note and the source on the right; the page counter at
## the right column's top right corner, < CLOSE > under both columns.
const SIDEWAYS_CARD_WIDTH: float = 440
## Between the two columns (px).
const SIDEWAYS_GUTTER: float = 16


## The two columns of a sideways card (sidewaysColumns' result).
class Columns:
	extends RefCounted
	var left_w: float
	var right_x: float
	var right_w: float

	func _init(p_left_w: float, p_right_x: float, p_right_w: float) -> void:
		left_w = p_left_w
		right_x = p_right_x
		right_w = p_right_w


## The two columns of a sideways card whose inner width is `inner` px.
static func sideways_columns(inner: float) -> Columns:
	var left_w: float = floorf((inner - SIDEWAYS_GUTTER) / 2)
	var right_x: float = left_w + SIDEWAYS_GUTTER
	return Columns.new(left_w, right_x, inner - right_x)


## Sideways, the space under the GLOSSARY heading (double size, across the card's top) (px).
const SIDEWAYS_HEADING_GAP: float = 3
## Sideways spacing of the right column (px). The ring goes down to clear its label (ring_below);
## the note follows it as close as it reads well: `ringAfter` under the ring's line at its lowest
## (compact, as close as the ring keeps to the glyphs inside it, RING_CLEAR); `note`, between the
## note and the source (compact, a pixel less than upright: the ring's way under its label takes it,
## and the smallest tablet, 320 x 198, has no pixel more to give).
const SIDEWAYS_GAPS: Dictionary = {"normal": {"ringAfter": 5.0, "note": 8.0},
	"compact": {"ringAfter": RING_CLEAR, "note": 3.0}}


## Lays a page out sideways, in two columns (see SIDEWAYS_CARD_WIDTH), under the GLOSSARY heading
## when `heading` (where the view has room for it: fit_card_sideways). Pure.
static func layout_page_sideways(page: int, inner: float, compact: bool = false, heading: bool = false) -> Layout:
	var entry: Entry = GLOSSARY_PAGES[page].entry
	var section: Section = GLOSSARY_PAGES[page].section
	var sp: Dictionary = COMPACT if compact else NORMAL
	var gaps: Dictionary = SIDEWAYS_GAPS["compact"] if compact else SIDEWAYS_GAPS["normal"]
	var cols: Columns = GlossaryEntries.sideways_columns(inner)
	var left_w: float = cols.left_w
	var right_x: float = cols.right_x
	var right_w: float = cols.right_w
	var b: _PageBuilder = _PageBuilder.new(sp["line"])
	# The card's padding: the ring keeps inside its inner frame (3 px in from its edge).
	var pad: float = COMPACT_PAD if compact else CARD_PAD
	b.y = 0
	# The lowest edge of the column so far (its text, or its ring with the ring's wobble).
	b.bottom = 0
	# The heading across the top, where there is room.
	var top: float = b.text_sideways("heading", PackedStringArray(["GLOSSARY"]), 0, inner, "center", 2, true).h \
		+ SIDEWAYS_HEADING_GAP if heading else 0.0
	b.y = top
	# The word, on the left (its section's title in balanced lines: no word alone on the second).
	b.y += b.text_sideways("section", GlossaryEntries.balanced_wrap(section.title, _chars(left_w)), 0, left_w,
		"center").h + float(sp["section"])
	b.y += b.text_sideways("head", GlossaryEntries.wrap_text(entry.head, _chars(left_w - 1)), 0, left_w, 0.0, 1,
		true).h + float(sp["head"])
	b.items.append(RuleItem.new(0, b.y, left_w))
	b.y += float(sp["rule"])
	if entry.sub != "":
		b.y += b.text_sideways("sub", GlossaryEntries.wrap_text(entry.sub, _chars(left_w)), 0, left_w, 0.0).h \
			+ float(sp["sub"])
	var plain: Array[Sense] = []
	var circled: Array[Sense] = []
	for sense: Sense in entry.senses:
		if not sense.ring:
			plain.append(sense)
	for sense: Sense in entry.senses:
		if sense.ring:
			circled.append(sense)
	for sense: Sense in plain:
		b.y += b.text_sideways("labelFaded" if sense.faded else "label", PackedStringArray([sense.label]), 0, left_w,
			0.0, 1, true).h + float(sp["label"])
		b.y += b.text_sideways("faded" if sense.faded else "body", GlossaryEntries.wrap_text(sense.text,
			_chars(left_w - 8)), 0, left_w, 8.0).h + float(sp["body"])
	var left_h: float = b.bottom
	# The circled sense, the note and the source, on the right (the counter beside the first label).
	b.y = top
	b.bottom = 0
	for sense: Sense in circled:
		var label_y: float = b.y
		var label: TextItem = b.text_sideways("labelFaded" if sense.faded else "label", PackedStringArray([sense.label]),
			right_x, right_w, 0.0, 1, true)
		b.y += label.h + float(sp["labelRing"])
		var lines: PackedStringArray = GlossaryEntries.wrap_text(sense.text, _chars(right_w - G.RING_PAD_X * 2))
		# The ring clears the text as drawn (sideways_ring); taller, the text goes down as much.
		var tw: float = GlossaryEntries._longest(lines) * GLYPH
		var th: float = lines.size() * GLYPH + maxf(0, lines.size() - 1) * float(sp["line"])
		var tx: float = right_x + JsMath.round((right_w - tw) / 2)
		var ring: SidewaysRing = GlossaryEntries.sideways_ring(lines, tx, b.y, tw, th, sp["line"], inner + pad - 4)
		b.y += ring.grow
		# Its top and its tails keep under the label (KEY IDEA,): lower, the text goes down with it.
		b.y += GlossaryEntries.ring_below(RingItem.new(tx + tw / 2, b.y + th / 2, ring.rx, ring.ry, ring.n), label.x,
			label.x + label.w, label_y + label.h)
		var t: TextItem = b.text_sideways("ringed", lines, right_x, right_w, "center")
		var item: RingItem = RingItem.new(t.x + t.w / 2, b.y + t.h / 2, ring.rx, ring.ry, ring.n)
		b.items.append(item)
		# Its lowest point as drawn (glossary_scene.gd HandRing: the wobble, the 1.5-px stroke and its
		# shadow); what follows (the note) starts SIDEWAYS_GAPS.ringAfter under its line.
		var pts: PackedFloat64Array = GlossaryEntries.ring_points(item)
		var low: float = -INF
		for k: int in int(pts.size() / 2.0):
			low = maxf(low, pts[2 * k + 1])
		b.bottom = JsMath.max(b.bottom, ceilf(low + RING_STROKE))
		b.y = ceilf(low + float(gaps["ringAfter"]))
	if entry.note != "":
		b.y += b.text_sideways("small", GlossaryEntries.wrap_text(entry.note, _chars(right_w)), right_x, right_w,
			0.0).h + float(gaps["note"])
	if section.source != "":
		b.y += b.text_sideways("small", GlossaryEntries.wrap_text(section.source, _chars(right_w)), right_x, right_w,
			0.0).h + float(sp["source"])
	return Layout.new(b.items, JsMath.max(left_h, b.bottom), top)


## Height of the tallest sideways page at this inner width.
static func tallest_page_sideways(inner: float, compact: bool = false, heading: bool = false) -> float:
	var most: float = -INF
	for k: int in GLOSSARY_PAGES.size():
		most = maxf(most, GlossaryEntries.layout_page_sideways(k, inner, compact, heading).height)
	return most


## The sideways card's height around `text_h` px of text (no counter row: it sits in the right column).
static func card_height_sideways(text_h: float, compact: bool) -> float:
	return (COMPACT_PAD if compact else CARD_PAD) * 2 + text_h + (COMPACT_BUTTON_GAP if compact else COUNTER_GAP) \
		+ BUTTON_H


## How the sideways card fits a `view_w` x `view_h` view: as fit_card, normal spacing if it fits, else
## compact, else compact and cut (the buttons always on the screen); with the GLOSSARY heading over
## the columns when the card still fits with it (`heading`). Pure (tested).
static func fit_card_sideways(view_w: float, view_h: float, card_width: float = SIDEWAYS_CARD_WIDTH) -> CardFit:
	var cw: float = JsMath.min(view_w - 16, card_width)
	var inner: float = cw - CARD_PAD * 2
	for heading: bool in [true, false]:
		var normal: float = GlossaryEntries.tallest_page_sideways(inner, false, heading)
		if GlossaryEntries.card_height_sideways(normal, false) <= view_h - 16:
			return CardFit.new(false, cw, CARD_PAD, inner, normal, false,
				GlossaryEntries.card_height_sideways(normal, false), heading)
	var ccw: float = JsMath.min(view_w - 8, card_width)
	var cinner: float = ccw - COMPACT_PAD * 2
	var with_heading: float = GlossaryEntries.tallest_page_sideways(cinner, true, true)
	if GlossaryEntries.card_height_sideways(with_heading, true) <= view_h - 8:
		return CardFit.new(true, ccw, COMPACT_PAD, cinner, with_heading, false,
			GlossaryEntries.card_height_sideways(with_heading, true), true)
	var tall: float = GlossaryEntries.tallest_page_sideways(cinner, true)
	var text_h: float = JsMath.min(tall, JsMath.max(40, view_h - 8 - GlossaryEntries.card_height_sideways(0, true)))
	return CardFit.new(true, ccw, COMPACT_PAD, cinner, text_h, text_h < tall,
		GlossaryEntries.card_height_sideways(text_h, true), false)
