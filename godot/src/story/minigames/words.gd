## Port of src/story/minigames/words.ts
## The word games: the barons' letter (5.4) and the rumour of young Alexios's offer (6.2). The rules are pure
## (godot/src/systems/story/letter.gd, rumour.gd), the boards lay themselves out for the screen
## (godot/src/ui/minigames/words_view.gd), the buttons are picked by taps or keys (ButtonPicker).
##
## Godot (docs/godot-port/reference/phase12-design-note.md): the module's classes are inner classes of `WordGames`, as
## `ActionGames`'s: `WordGames.WordGame` (the TS's module-private abstract class `WordGame<V>`, `extends MiniGame`),
## `WordGames.LetterGame` (`kind` "LetterGame") and `WordGames.RumourGame` (`kind` "RumourGame"), both `extends
## WordGame`. The TS's re-export of ButtonPicker and KeyCursor is dropped (use `ButtonPicker`, `ButtonPicker.KeyCursor`).
## The module's constants are statics of `WordGames`: `LETTER_SLOTS` (a static var: LetterSlot Dictionaries {before,
## options, owns} in the TS literal's key order, `owns` arrays of floats), `COUNTS` `_COUNTS`, `DEBT` `_DEBT`,
## `LETTER_PILOT` `_LETTER_PILOT`, `LETTER_BUTTONS` `_LETTER_BUTTONS`, `RUMOUR` `_RUMOUR`, `GARBLE` `_GARBLE` (its keys
## ints), `HEADING` `_HEADING`, `OUT_OF_TURN` `_OUT_OF_TURN`, `WON_CLEAN` `_WON_CLEAN`, `WON_ROUGH` `_WON_ROUGH`,
## `BANNER_CLEAR` `_BANNER_CLEAR`. LetterOptions {rewards?} is a Dictionary (`rewards`: a Dictionary LetterTone ->
## Effects). WordGame's `picker` and `guardT` (`guard_t`) are public (the scripts read them: docs/SCRIPT-CONTRACT.md,
## section 7), as `view` (typed as the base of both views, `WordsView.WordView`; each game casts it to its own); the
## getters `buttons`, `picks` (LetterGame) and `placed` (RumourGame) are read-only properties; the private `started`,
## `s`, `rewards`, `wrong`, `wordedFor` are `_started`, `_s`, `_rewards`, `_wrong`, `_worded_for`; the private getters
## `answer` and `notes` are the methods `_answer()` and `_notes()`. The TS's protected `onLayout` is `on_layout()` (the
## base's). An ArrowStep is a Callable (k: float, n: float, dir: String) -> float: `arrows()` gives a lambda made by a
## static function (`_column_arrows`, `_grid_arrows`: no game held), as ButtonPicker's own default is a lambda (a static
## method passed as a value is unreliable). The rumour's `{ id, t }` is the inner class `WordGames.Wrong`. The views'
## `draw` is `paint` (CanvasItem owns `draw`). `this.rng` handed to the rumour's rules is the bound method `rng`.
class_name WordGames
extends RefCounted

# The buttons' picker moved to buttonPicker.ts (the frame's TRY AGAIN / GO ON uses it too); still
# reached from here by the tests and the views. (Godot: the re-export is dropped.)


## A word game (the letter, the rumour): text buttons over a paper, on a board that hides the
## stage, picked by taps or keys (ButtonPicker); the rules are pure (systems/story/letter.gd,
## rumour.gd) and the view lays itself out for the screen (ui/minigames/words_view.gd). For
## STORY.CHOICE_GUARD s after it starts and after each change of phase, taps and confirm keys are
## dropped: a press then was meant for what came before (the line, the button that changed it).
class WordGame extends MiniGame:
	## (readonly)
	var picker: ButtonPicker = ButtonPicker.new()
	## Seconds left of the guard (scripts/story-smoke.mjs waits it out).
	var guard_t: float = 0
	var _started: bool = false
	## The game's board (readonly; the TS's `protected readonly view: V`).
	var view: WordsView.WordView

	func _init(p_view: WordsView.WordView) -> void:
		view = p_view
		hides_stage = true
		root.add_child(view)

	## The buttons on screen, in reading order (scripts/story-smoke.mjs and the tests read their ids and rects).
	var buttons: Array[ButtonList.ListButton]:
		get:
			return view.buttons

	func start(_ctx: StoryScene) -> void:
		begin()
		_started = true
		hold()
		rebuild()

	## Text widths and the arrows follow the screen (set here, not every frame); a turned screen lays the buttons out again.
	func on_layout() -> void:
		view.layout(w, h)
		picker.arrows = arrows()
		if _started:
			rebuild()

	func update(dt: float, ctx: StoryScene) -> String:
		guard_t = JsMath.max(0.0, guard_t - dt)
		var r: String = play(dt, ctx)
		redraw()
		return r

	## The guard from now on (a start, a phase change).
	func hold() -> void:
		guard_t = Config.STORY.CHOICE_GUARD

	## The button picked this step, by a tap or with the keys, else null. (`o`: PickOptions without `guard`.)
	func pick(ctx: StoryScene, o: Dictionary = {}) -> ButtonPicker.Picked:
		return picker.pick(ctx.game.input, buttons, o.merged({"guard": guard_t > 0.0}, true))

	## How the arrows move over the buttons as they are laid out: one column.
	func arrows() -> Callable:
		return WordGames._column_arrows()

	## Its state at the start (its random numbers are seeded by then). (Abstract in the TS.)
	func begin() -> void:
		push_error("WordGame.begin: abstract")

	## Lays the buttons and texts out again from the state. (Abstract in the TS.)
	func rebuild() -> void:
		push_error("WordGame.rebuild: abstract")

	## One step of play; the board is drawn after it. (Abstract in the TS.)
	func play(_dt: float, _ctx: StoryScene) -> String:
		push_error("WordGame.play: abstract")
		return "running"


## The TS's `columnStep` as an ArrowStep (one column).
static func _column_arrows() -> Callable:
	return func(k: float, n: float, dir: String) -> float: return PickList.column_step(k, n, dir)


## The TS's `(k, n, dir) => gridStep(k, n, 2, dir)` (two pieces a row).
static func _grid_arrows() -> Callable:
	return func(k: float, n: float, dir: String) -> float: return StoryLayout.grid_step(k, n, 2.0, dir)


# ---------------------------------------------------------------------------- letter

## The barons' writing table (ADAPTATION): each slot's words either own what was done at Zara
## (`owns`) or excuse it, and the whole letter is read for it (letter_tone: honest, mixed, excusing).
## Slot 1 also pleads necessity or names the debt outright (DEBT, the `letter` flag).
static var LETTER_SLOTS: Array = [
	# The deed. TOOK THE CITY owns it; WERE COMPELLED excuses it by compulsion, CORRECTED THE CITY by
	# a euphemism, STAYED A WHILE by evasion.
	{"before": "HOLY FATHER, AT ZARA WE ", "options": ["WERE COMPELLED", "TOOK THE CITY", "CORRECTED THE CITY",
		"STAYED A WHILE"], "owns": [1.0]},
	# Its cause. OUR DEBT TO VENICE owns it; NECESSITY, THE WINTER and A MISUNDERSTANDING excuse it (a
	# necessity, the season, a mistake).
	{"before": ", BY ", "options": ["NECESSITY", "OUR DEBT TO VENICE", "THE WINTER", "A MISUNDERSTANDING"],
		"owns": [1.0]},
	# The penance. PENITENT and DEEPLY SORRY own it; AVAILABLE FOR PENANCE offers it as a service,
	# STILL PILGRIMS puts a claim in place of a confession.
	{"before": ". WE ARE ", "options": ["PENITENT", "DEEPLY SORRY", "AVAILABLE FOR PENANCE", "STILL PILGRIMS"],
		"owns": [0.0, 1.0]},
]
static var _COUNTS: Array = LETTER_SLOTS.map(func(s: Dictionary) -> float: return float((s["options"] as Array).size()))

## The version read aloud names the city and the debt outright: OUR DEBT TO VENICE in slot 1.
const _DEBT: Dictionary = {"slot": 1.0, "word": 1.0}

## The autopilot's letter for each `--choice`, one word per slot (no random draw): `first` the honest
## letter, `random` today's taps (the first word stepped on: half-honest), `last` a letter of excuses.
const _LETTER_PILOT: Dictionary = {
	"first": [1.0, 1.0, 0.0],
	"random": [1.0, 0.0, 0.0],
	"last": [0.0, 0.0, 3.0],
}

# What a letter is worth, by how it reads (the scene's level data: ch5.gd): LetterOptions, a Dictionary {rewards?}
# (`rewards`: a Dictionary LetterTone -> Effects).

## The buttons' labels and colours (the slots show their word between < and >).
const _LETTER_BUTTONS: Dictionary = {
	"send": {"label": "READ IT ALOUD AND SEND IT", "color": Config.C.yellow},
	"again": {"label": "WRITE IT AGAIN", "color": Config.C.cyan},
	"accept": {"label": "HEAR THE ANSWER OUT", "color": Config.C.green},
}


## 5.4: assemble the barons' account from the words on their writing table and read it aloud.
## The whole letter counts: it owns what was done at Zara, or excuses it, or something between
## (letter_tone), and pays what the scene gives that reading (`rewards`, applied here, as the answer
## is heard out: the frame's own `won` stays unset). "Necessity" or the debt named outright is the
## `letter` flag, as before; the reply that comes back from Rome is the same whatever was written,
## in two versions (Villehardouin: the pilgrims absolved; Clari 15: everyone, the Venetians too). A
## word is changed by a tap (its left third: back one word) or, highlighted, by < > or a confirm key.
class LetterGame extends WordGame:
	var _s: Letter.LetterState = Letter.new_letter(float(WordGames.LETTER_SLOTS.size()))
	## What each reading of the letter pays (none given: only the flags are set). (readonly; LetterTone -> Effects)
	var _rewards: Dictionary

	func _init(opts: Dictionary = {}) -> void:
		super(WordsView.LetterView.new())
		kind = "LetterGame"
		var rewards: Variant = opts.get("rewards")
		_rewards = rewards if rewards != null else {"honest": {}, "mixed": {}, "excusing": {}}
		objective = "ASSEMBLE THE BARONS' ACCOUNT (TAP A WORD TO CHANGE IT)"
		key_objective = "ASSEMBLE THE BARONS' ACCOUNT (< > CHANGE A WORD)"
		# The answer was just heard out: the scene goes on at once.
		outro = 0

	## Each slot's word (scripts/story-smoke.mjs reads them).
	var picks: Array[float]:
		get:
			return _s.picks

	## The answer from Rome, as the camp hears it.
	func _answer() -> String:
		return "LETTER " + JsJson.number_text(_s.sent) + ". THE ENVOYS COME BACK FROM ROME. THE MARSHAL SAYS THE POPE " \
			+ "HAS ABSOLVED THE PILGRIMS. THE CAMP SAYS THE LETTERS ABSOLVE EVERYONE, THE VENETIANS TOO. ZAMPANO HEARS " \
			+ "BOTH ON THE SAME DAY."

	func begin() -> void:
		_s = Letter.new_letter(float(WordGames.LETTER_SLOTS.size()))

	func rebuild() -> void:
		var rows: Array = []
		for id: String in Letter.letter_buttons(_s):
			var k: float = Letter.slot_of(id)
			if k >= 0.0:
				var options: Array = (WordGames.LETTER_SLOTS[int(k)] as Dictionary)["options"]
				rows.append({"id": id, "label": "< " + str(options[int(_s.picks[int(k)])]) + " >", "color": Config.C.cyan})
			else:
				var button: Dictionary = WordGames._LETTER_BUTTONS[id]
				rows.append({"id": id, "label": button["label"], "color": button["color"]})
		(view as WordsView.LetterView).build(rows, Letter.letter_text(WordGames.LETTER_SLOTS, _s.picks),
			_answer() if _s.phase == "answer" else null)

	func play(_dt: float, ctx: StoryScene) -> String:
		var steps: Callable = func(id: String) -> bool: return Letter.slot_of(id) >= 0.0
		var p: ButtonPicker.Picked = pick(ctx, {"first": Letter.letter_default(_s), "steps": steps})
		if p == null:
			return "running"
		ctx.game.audio.play("click")
		var got: Variant = Letter.letter_pick(_s, p.id, WordGames._COUNTS, p.back)
		# (LetterEvent: a String, or null: "" here.)
		var e: String = got if got != null else ""
		if e == "accepted":
			var tone: String = Letter.letter_tone(WordGames.LETTER_SLOTS, _s.picks)
			var fx: Dictionary = _rewards[tone]
			# { ...fx, flags: { ...fx.flags, letter, letterTone } }: fx's keys in their order, `flags` last if new.
			var fx_flags: Variant = fx.get("flags")
			var flags: Dictionary = fx_flags if fx_flags is Dictionary else {}
			ctx.apply(fx.merged({"flags": flags.merged({"letter": Letter.letter_outcome(_s.picks, WordGames._DEBT),
				"letterTone": tone}, true)}, true))
			return "won"
		if e == "sent":
			ctx.game.audio.play("star")
		if e == "sent" or e == "again":
			hold()
		if e != "":
			rebuild()
		return "running"

	func redraw() -> void:
		(view as WordsView.LetterView).paint(picker.cursor, time)

	## Autopilot: writes its `--choice`'s letter (LETTER_PILOT), a word at a time the shorter way round
	## (a tap on a word's left third steps it back), then sends it and hears the answer out, a button
	## every STORY.PILOT.LETTER_EVERY s. No random draw.
	func pilot(_dt: float, ctx: StoryScene, p: Autopilot) -> void:
		if guard_t > 0 or not p.tick("letter", Config.STORY.PILOT.LETTER_EVERY):
			return
		var want: Array = WordGames._LETTER_PILOT[p.policy.choice]
		var id: String = "accept"
		var back: bool = false
		if _s.phase == "write":
			# this.s.picks.findIndex((pick, j) => pick !== want[j])
			var k: int = -1
			for j: int in _s.picks.size():
				if j >= want.size() or _s.picks[j] != float(want[j]):
					k = j
					break
			if k < 0:
				id = "send"
			else:
				id = Letter.slot_id(float(k))
				var at: float = _s.picks[k]
				var to: float = want[k]
				var n: float = WordGames._COUNTS[k]
				back = JsMath.rem(at - to + n, n) < JsMath.rem(to - at + n, n)
		var b: ButtonList.ListButton = null
		for q: ButtonList.ListButton in buttons:
			if q.id == id:
				b = q
				break
		if b != null:
			p.tap(ctx, b.x + b.w / 6 if back else b.x + b.w / 2, b.y + b.h / 2)


# ---------------------------------------------------------------------------- rumour

## The offer's pieces in the order the envoys put it to the barons (Villehardouin pp. 23-25, the
## scene's source): who asks and what for, then the terms, obedience to Rome first, then the
## money, the food, the men. A player who knows the chronicle places them as it tells them.
const _RUMOUR: Array[String] = [
	"YOUNG ALEXIOS, SON OF THE DEPOSED EMPEROR ISAAC II",
	"\"HELP ME PUT MY FATHER BACK ON HIS THRONE\"",
	"\"THE GREEK CHURCH WILL OBEY ROME\"",
	"\"TWO HUNDRED THOUSAND MARKS\"",
	"\"FOOD FOR THE WHOLE HOST FOR A YEAR\"",
	"\"TEN THOUSAND MEN FOR EGYPT, FIVE HUNDRED KNIGHTS FOR LIFE\"",
]

const _GARBLE: Dictionary = {
	0: "ALEXIOS... ISAAC... DEPOSED?",
	1: "...FATHER... THRONE... HELP?",
	2: "...GREEKS... CHURCH... ROME?",
	3: "...TWO HUNDRED... THOUSAND?",
	4: "...FOOD... A WHOLE YEAR?",
	5: "...MEN... EGYPT... KNIGHTS?",
}

const _HEADING: String = "ALEXIOS'S PROMISE, AS IT REACHED HIM"
## In the heading's place while a piece picked out of turn blinks red.
const _OUT_OF_TURN: String = "GARBLED: THAT CAME LATER"
## The end's lines, each one line on the narrowest board (banner_text_width(180), 18 letters): the
## whole offer with one slip at most (STORY.RUMOUR.CLEAN), or in order at last after more.
const _WON_CLEAN: String = "THE WHOLE OFFER"
const _WON_ROUGH: String = "IN ORDER, AT LAST"
## The end's banner stands this far above the notes' first line (px), in the heading's place:
## upright a story notice rises from UPRIGHT_NOTICE_TOP (the notes' first line, y 84) to 6 px
## above it, and the plate stays clear of it.
const _BANNER_CLEAR: float = 6


## The piece picked out of turn (the TS's `{ id, t }`): its button's id, and the seconds it still blinks.
class Wrong:
	extends RefCounted
	var id: String
	var t: float

	func _init(p_id: String, p_t: float) -> void:
		id = p_id
		t = p_t


## 6.2: piece together young Alexios's offer (Villehardouin pp. 23-25), garbled on its way from the council tent.
class RumourGame extends WordGame:
	var _s: Rumour.RumourState = Rumour.RumourState.new()
	## The piece picked out of turn, blinking red for STORY.RUMOUR.MISTAKE s (or null).
	var _wrong: WordGames.Wrong = null
	## The input the empty paper's line was last worded for (null, true or false).
	var _worded_for: Variant = null

	func _init() -> void:
		super(WordsView.RumourView.new())
		kind = "RumourGame"
		objective = "PUT THE GARBLED NEWS IN ORDER"
		# Over the heading's place, the paper with the six lines under it (banner_top); a rough win (more
		# slips than STORY.RUMOUR.CLEAN) says its own line on the yellow plate, one line as the clean one.
		ending["won"] = WordGames._WON_CLEAN
		ending["rough"] = WordGames._WON_ROUGH

	## The pieces placed so far (scripts/story-smoke.mjs and scripts/screenshot.mjs read them).
	var placed: Array[float]:
		get:
			return _s.placed

	## Its slips (pieces picked out of turn, once each while the same piece is next) against STORY.RUMOUR.CLEAN.
	func tally() -> MiniGrade.MiniTally:
		return MiniGrade.MiniTally.new(_s.mistakes, Config.STORY.RUMOUR.CLEAN, JsJson.number_text(_s.mistakes) + " SLIPS")

	## The order the pieces arrive in, drawn from the game's own random numbers.
	func begin() -> void:
		_s = Rumour.new_rumour(float(WordGames._RUMOUR.size()), rng)
		_wrong = null

	## Sideways the pieces stand two by two: the arrows go across and down the grid.
	func arrows() -> Callable:
		return WordGames._grid_arrows() if Display.is_landscape(w, h) else WordGames._column_arrows()

	## The pieces placed so far, numbered, or how to start (by touch, or with the keys). The keys'
	## line wraps to no more lines than the touch one at any width (godot/tests/unit/test_word_games.gd): the
	## paper is as tall as it, and on the narrowest upright screens (192 x 310; narrower only on a
	## window under 192 device px) one more line pushes the last of six pieces off the bottom.
	func _notes() -> String:
		if _s.placed.size() > 0:
			var lines: PackedStringArray = []
			for n: int in _s.placed.size():
				lines.append(JsJson.number_text(float(n + 1)) + ". " + WordGames._RUMOUR[int(_s.placed[n])])
			return "\n".join(lines)
		return "TAP THE PIECES IN THE ORDER THEY HAPPENED..." if touch else "ARROWS, SPACE: IN THE ORDER THEY HAPPENED..."

	func rebuild() -> void:
		_worded_for = touch
		var pieces: Array = []
		for k: float in Rumour.rumour_waiting(_s):
			pieces.append({"id": JsJson.number_text(k), "label": WordGames._GARBLE[int(k)]})
		(view as WordsView.RumourView).build(WordGames._HEADING, WordGames._OUT_OF_TURN, _notes(), pieces)
		# Right away, not at the next key: a piece placed from the end of the list must not leave the
		# highlight past it, where the next piece to arrive would light up by itself.
		picker.cursor.clamp(buttons.size())

	func play(dt: float, ctx: StoryScene) -> String:
		if _wrong != null:
			_wrong.t -= dt
			if _wrong.t <= 0:
				_wrong = null
		# (this.touch !== this.wordedFor: null is neither.)
		var changed: bool = not (_worded_for is bool and touch == _worded_for)
		if Rumour.rumour_tick(_s, dt, Config.STORY.RUMOUR.ARRIVE_EVERY):
			ctx.game.audio.play("click")
			changed = true
		if changed:
			rebuild()
		var p: ButtonPicker.Picked = pick(ctx)
		if p != null:
			if Rumour.rumour_place(_s, JsJson.string_to_number(p.id)):
				_wrong = null
				ctx.game.audio.play("treat")
				rebuild()
				# The list reflows under the finger: the second tap of a double tap would land on another
				# piece and count as a slip. Taps and confirm keys wait STORY.CHOICE_GUARD (the arrows not).
				hold()
			else:
				_wrong = WordGames.Wrong.new(p.id, Config.STORY.RUMOUR.MISTAKE)
				ctx.game.audio.play("empty")
		return "won" if Rumour.rumour_done(_s) else "running"

	func redraw() -> void:
		(view as WordsView.RumourView).paint(picker.cursor, time, _wrong.id if _wrong != null else null,
			Rumour.rumour_done(_s))

	## Its end's banner in the heading's place, above the paper with the whole offer (the heading is
	## hidden then): upright y 58 to 78 for a one-line plate; sideways the frame keeps it under the
	## HUD's band, 52 to 72, the notes starting at 74. It never covers the offer.
	func banner_top(banner_h: float) -> Variant:
		return (view as WordsView.RumourView).notes_top - WordGames._BANNER_CLEAR - banner_h

	## Autopilot: read for a moment, then tap the piece that comes next (sometimes the wrong one below full skill).
	func pilot(_dt: float, ctx: StoryScene, p: Autopilot) -> void:
		const P := Config.STORY.PILOT
		if not p.tick("rumour", P.RUMOUR_READ - p.policy.skill * P.RUMOUR_READ_SKILL):
			return
		var next: String = JsJson.number_text(Rumour.rumour_next(_s))
		var right: ButtonList.ListButton = null
		for q: ButtonList.ListButton in buttons:
			if q.id == next:
				right = q
				break
		var wrong: ButtonList.ListButton = null
		for q: ButtonList.ListButton in buttons:
			if q.id != next:
				wrong = q
				break
		var b: ButtonList.ListButton = wrong if wrong != null \
			and p.random() > P.RUMOUR_RIGHT + P.RUMOUR_RIGHT_SKILL * p.policy.skill else right
		if b != null:
			p.tap(ctx, b.x + b.w / 2, b.y + b.h / 2)
