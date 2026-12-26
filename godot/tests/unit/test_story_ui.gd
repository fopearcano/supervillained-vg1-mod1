extends TestCase
## The story's dialogue box, cards and close-up against the TS (no TS test: the fixtures of area story_ui,
## scripts/godot/dump/story_ui.dump.ts, made with real PIXI and the booted game's textures and font): the dialogue's
## wrapped lines for every say line, prompt and option label at 192, 216 and 270 px and the box's sideways text widths;
## its layout (box, portrait, name, text, the '>' marker) over a grid of views upright and sideways; every speaker's
## name, colour and portrait (with portrait_for, the dream costumes); the choices' rects, labels and boxes per view
## (2 to 5 options, long labels, locked ones, none); a scripted dialogue (typing, finish, choices by keys and taps, turns
## of the screen); the typing at every text speed; the card layer's layout per view for every card of the scripts and
## a sample; a scripted card (TAP's blink, a turn while it shows); a scripted close-up over its host's answers. Texts
## are [content, x, y, textWidth, textHeight, visible]; node positions are float32 (compared with the TS's doubles
## rounded so: every one is a whole number here); a Graphics' contents its instructions (a stroke's alignment: the
## close-up's frame strokes inside, Showcase.FrameGraphics). Every number exact.

const DT: float = 1.0 / 60.0


func _init() -> void:
	# The portraits the speakers show (their faces, their idle frames, the Professor's face, the sparkle).
	if not Textures.textures.has("sparkle_0") or not Textures.textures.has("professorFace_0"):
		Build.build_global_textures("current")


## Every portrait a speaker can show, made (the dump makes them first too).
static func _make_portraits() -> void:
	var keys: Array = []
	for sp: Dictionary in Speakers.SPEAKERS.values():
		var p: Variant = sp["portrait"]
		if p != null and p != "professor" and Manifest.CHARACTERS.has(str(p)) and not keys.has(p):
			keys.append(p)
	for k: String in MAPPED.values():
		if not keys.has(k):
			keys.append(k)
	Build.ensure_characters(keys)


## portrait_for's mapping in the `speakers` cases (the dump's MAPPED).
const MAPPED: Dictionary[String, String] = {"bagnaskiz": "bagnaskizMarshal", "jack": "jackKnight",
	"santina": "nobodyAtAll"}


static func _frame(keys: Array = [], go: bool = false, taps: Array = []) -> SvInput:
	var input: SvInput = SvInput.new()
	for k: String in keys:
		input.trigger(k)
	if go:
		input.trigger("confirm")
	for t: Array in taps:
		input.push_tap(t[0], t[1])
	return input


# --- Readers ----------------------------------------------------------------------------------------------------------

## A node's coordinate (float32) against the TS's double.
func _pos(got: float, want: Variant, what: String) -> void:
	check_bits(got, JsMath.fround(Fixtures.num(want)), what)


func _content(t: PixelText, want: Array, what: String) -> void:
	check_eq(t.content.size(), want.size(), what + ": spans")
	for k: int in mini(t.content.size(), want.size()):
		var sp: Dictionary = t.content[k]
		var w: Array = want[k]
		check_eq(str(sp["text"]), w[0], "%s: span %d text" % [what, k])
		check_eq(sp.get("color"), w[1], "%s: span %d colour" % [what, k])


## A text's state: [content, x, y, textWidth, textHeight, visible].
func _text(t: PixelText, want: Array, what: String) -> void:
	_content(t, want[0], what)
	_pos(t.position.x, want[1], what + ": x")
	_pos(t.position.y, want[2], what + ": y")
	check_bits(t.text_width, Fixtures.num(want[3]), what + ": width")
	check_bits(t.text_height, Fixtures.num(want[4]), what + ": height")
	check_eq(t.visible, want[5], what + ": visible")


## A number or null.
func _num_or_null(got: Variant, want: Variant, what: String) -> void:
	if want == null:
		check(got == null, what + ": null")
		return
	check(got != null, what + ": a number")
	if got != null:
		check_bits(float(got), Fixtures.num(want), what)


## An SvGraphics' instructions against PIXI's GraphicsContext as the fixture writes it (test_green_zone_hud.gd's, with
## a stroke's alignment: 1 for the close-up frame's inside stroke, else PIXI's default 0.5).
func _check_gfx(g: SvGraphics, want: Array, what: String) -> void:
	check_eq(g.instructions.size(), want.size(), what + ": instructions")
	for k: int in mini(g.instructions.size(), want.size()):
		var ins: SvGraphics.Instruction = g.instructions[k]
		var w: Array = want[k]
		var wh: String = "%s: instruction %d" % [what, k]
		check_eq("stroke" if ins is SvGraphics.Stroke else "fill", w[0], wh)
		check_bits(ins.color, Fixtures.num(w[1]), wh + " color")
		check_bits(ins.alpha, Fixtures.num(w[2]), wh + " alpha")
		if ins is SvGraphics.Stroke:
			check_bits((ins as SvGraphics.Stroke).width, Fixtures.num(w[3]), wh + " width")
			var inside: bool = g is Showcase.FrameGraphics and (g as Showcase.FrameGraphics)._inside.has(ins)
			check_bits(1.0 if inside else 0.5, Fixtures.num(w[5]), wh + " alignment")
		else:
			check(w[3] == null and w[5] == null, wh + ": a fill has no width nor alignment")
		var shapes: Array = w[4]
		check_eq(ins.shapes.size(), shapes.size(), wh + " shapes")
		for j: int in mini(ins.shapes.size(), shapes.size()):
			var s: SvGraphics.Shape = ins.shapes[j]
			var ws: Array = shapes[j]
			var sh: String = "%s shape %d" % [wh, j]
			check_eq(str(ws[0]), "rect", sh + ": a rect")
			if s is SvGraphics.RectShape and str(ws[0]) == "rect":
				var rs: SvGraphics.RectShape = s
				var got: Array[float] = [rs.x, rs.y, rs.w, rs.h]
				for i: int in 4:
					check_bits(got[i], Fixtures.num(ws[i + 1]), "%s [%d]" % [sh, i])
			else:
				check(false, sh + ": a rect expected")


# --- The dialogue box ---------------------------------------------------------------------------------------------------

## The one name wider than a phone's box held upright, and a line of text's height.
const LONG_NAME: String = "householdWoman"
const NAME_LINE: float = 10.0


func test_fixture_wrap() -> void:
	var f: Dictionary = Fixtures.load("story_ui/wrap")
	var views: Array = f["views"]
	var texts: Array = f["texts"]
	var cases: Array = f["cases"]
	check_eq(texts.size(), cases.size())
	check(texts.size() > 250, "%d lines" % texts.size())
	var adv: float = PixelFont.pixel_font().advance
	var long_name: int = 0
	for v: int in views.size():
		var w: float = Fixtures.num(views[v][0])
		var h: float = Fixtures.num(views[v][1])
		var box: DialogueBox = DialogueBox.new()
		box.layout(w, h)
		for k: int in texts.size():
			var speaker: String = texts[k][0]
			var text: String = texts[k][1]
			var want: Array = cases[k][v]
			var at: String = "%s x %s: %s" % [JsNumber.to_str(w), JsNumber.to_str(h), text]
			box.show_line(speaker, text)
			box.finish()
			# Changed on purpose (SV-Bowl prompt 14): A WOMAN OF THE HOUSEHOLD goes on over two lines on the views upright (the TS's ran off
			# them), and the box is that line taller unless its least height covers it.
			if speaker == LONG_NAME and w < 248.0:
				long_name += 1
				var taller: float = box._box_h - Fixtures.num(want[0])
				check(taller > 0.0 and taller <= NAME_LINE, "%s: a line taller for the name (%.0f)" % [at, taller])
			else:
				check_bits(box._box_h, Fixtures.num(want[0]), at + ": box height")
			var max_width: float = box._text.style["max_width"]
			check_bits(max_width, Fixtures.num(want[1]), at + ": max width")
			check_bits(box._text.text_width, Fixtures.num(want[2]), at + ": width")
			check_bits(box._text.text_height, Fixtures.num(want[3]), at + ": height")
			var glyphs: Array[PixelText.Glyph] = []
			for ch: String in text:
				glyphs.append(PixelText.Glyph.new(ch, "#fff"))
			var lines: Array = []
			for l: PixelText.Line in PixelText.layout_lines(glyphs, JsMath.max(1.0, floorf(max_width / adv))):
				lines.append(float(l.line.size()))
			check_eq(lines, want[4], at + ": the lines")
		box.free()
	check_eq(long_name, 6, "the long name's lines on the views upright")


## Every speaker's name is inside the box, its line under it and inside too, on every width a phone gives (SV-Bowl prompt 14: 7.5's
## A WOMAN OF THE HOUSEHOLD ran off the view upright), and only that name needs two lines.
func test_every_speaker_s_name_and_line_stay_in_the_box() -> void:
	_make_portraits()
	for v: Array in [[Config.DISPLAY.MIN_WIDTH, 430.0], [200.0, 430.0], [216.0, 468.0], [270.0, 480.0], [430.0, 200.0]]:
		var box: DialogueBox = DialogueBox.new()
		box.layout(float(v[0]), float(v[1]))
		for key: String in Speakers.SPEAKERS:
			box.show_line(key, "I CANNOT SEE MY STREET. YOU WALKED IT. TAKE ME BACK TO THE COURTYARD.")
			box.finish()
			var at: String = "%s at %.0f" % [key, float(v[0])]
			var name_of: PixelText = box._speaker_text
			check(name_of.position.x + name_of.text_width <= box._box_x + box._box_w, "%s: the name in the box (%.0f)" % [at, name_of.text_width])
			check(name_of.position.y + name_of.text_height <= box._text.position.y, "%s: the line under the name" % at)
			check(box._text.position.y + box._text.text_height <= float(box.open_top) + box._box_h, "%s: the line in the box" % at)
			check_eq(name_of.text_height > 12.0, key == LONG_NAME and float(v[0]) < 248.0, "%s: two lines only for the long name" % at)
		box.free()


## All a player sees of the box: where each part stands, its text's width, height and room, and the choices' buttons.
func _seen(box: DialogueBox) -> Array:
	var out: Array = [box._box_x, box._box_w, box._box_h, box.open_top, box._portrait.position, box._more.position]
	for t: PixelText in [box._speaker_text, box._text]:
		out.append([t.content[0]["text"] if t.content.size() > 0 else "", t.position, t.style["max_width"], t.text_width, t.text_height])
	for b: DialogueBox.ChoiceButton in box._choice_list.buttons:
		out.append([b.box_x, b.box_y, b.box_w, b.box_h, b._text.position, b._text.text_width, b._text.text_height])
	return out


## DECISIONS.md, "A turned phone's dialogue": whichever way the phone was held before, the box is the one it would be had it always been held so
## (7.5's long name kept the upright view's room sideways, and its second line lay over the first words of her line).
func test_a_turned_box_is_the_one_laid_out_there_for_every_speaker() -> void:
	_make_portraits()
	const LINE: String = "I CANNOT SEE MY STREET. YOU WALKED IT. TAKE ME BACK TO THE COURTYARD."
	var options: Array = [{"label": "YES."}, {"label": "NOT WITHOUT THE OTHERS, AND NOT BEFORE THE FIRE IS OUT."}, {"label": "NO."}]
	# The ways it was held, the last one last.
	for held: Array in [[[216.0, 468.0], [468.0, 216.0]], [[468.0, 216.0], [216.0, 468.0]], [[205.0, 445.0], [445.0, 205.0], [205.0, 445.0]], [[192.0, 320.0], [320.0, 198.0]], [[240.0, 533.0], [341.0, 211.0], [642.0, 270.0]]]:
		var now: Array = held[-1]
		for key: String in Speakers.SPEAKERS:
			var fresh: DialogueBox = DialogueBox.new()
			fresh.layout(now[0], now[1])
			fresh.show_line(key, LINE)
			fresh.finish()
			fresh.set_choices(options)
			# Turned with the line and the choices up, and turned before they came.
			var during: DialogueBox = DialogueBox.new()
			during.layout(held[0][0], held[0][1])
			during.show_line(key, LINE)
			during.finish()
			during.set_choices(options)
			var before: DialogueBox = DialogueBox.new()
			for v: Array in held:
				during.layout(v[0], v[1])
				before.layout(v[0], v[1])
			before.show_line(key, LINE)
			before.finish()
			before.set_choices(options)
			var want: Array = _seen(fresh)
			check_eq(_seen(during), want, "%s, turned while speaking %s" % [key, str(held)])
			check_eq(_seen(before), want, "%s, turned before speaking %s" % [key, str(held)])
			check(during._speaker_text.position.y + during._speaker_text.text_height <= during._text.position.y, "%s: the line under the name %s" % [key, str(held)])
			for b: DialogueBox in [fresh, during, before]:
				b.free()


func test_fixture_box() -> void:
	var f: Dictionary = Fixtures.load("story_ui/box")
	var views: Array = f["views"]
	var lines: Array = f["lines"]
	var cases: Array = f["cases"]
	var hidden: Array = f["hidden"]
	var gfx: Array = f["gfx"]
	_make_portraits()
	for v: int in views.size():
		var w: float = Fixtures.num(views[v][0])
		var h: float = Fixtures.num(views[v][1])
		var box: DialogueBox = DialogueBox.new()
		box.layout(w, h)
		for k: int in lines.size():
			var want: Array = cases[v][k]
			var at: String = "%s x %s, line %d" % [JsNumber.to_str(w), JsNumber.to_str(h), k]
			box.show_line(lines[k][0], lines[k][1])
			box.finish()
			_num_or_null(box.open_top, want[0], at + ": open top")
			check_bits(box._box_x, Fixtures.num(want[1]), at + ": box x")
			check_bits(box._box_w, Fixtures.num(want[2]), at + ": box w")
			check_bits(box._box_h, Fixtures.num(want[3]), at + ": box h")
			_pos(box._portrait.position.x, want[4][0], at + ": portrait x")
			_pos(box._portrait.position.y, want[4][1], at + ": portrait y")
			_text(box._speaker_text, want[5], at + ": name")
			_text(box._text, want[6], at + ": text")
			_text(box._more, want[7], at + ": more")
			_check_gfx(box._bg, gfx[int(want[8])], at + ": box")
		box.hide_line()
		check(box.open_top == null and hidden[v] == null, "hidden: no open top")
		box.free()


## The registry name of the texture a portrait shows (the dump's portraitName).
static func _portrait_name(tex: Textures.Tex, who: Variant) -> String:
	if tex == null:
		return "EMPTY"
	var candidates: Array[String] = []
	if who != null:
		candidates.append("%s_portrait" % who)
		candidates.append(Manifest.texture_name(str(who), "idle", "S", 0))
	candidates.append(Manifest.sprite_name("professorFace"))
	candidates.append(Manifest.sprite_name("sparkle"))
	for c: String in candidates:
		if Textures.textures.has(c) and Textures.textures.get_tex(c) == tex:
			return c
	if tex == Textures.white():
		return "WHITE"
	return "?"


func test_fixture_speakers() -> void:
	var f: Dictionary = Fixtures.load("story_ui/speakers")
	var views: Array = f["views"]
	var cases: Array = f["cases"]
	_make_portraits()
	var keys: Array = Speakers.SPEAKERS.keys()
	keys.append_array(["nobody", "the doge", "", "professor"])
	var n: int = 0
	for v: int in views.size():
		for mapped: bool in [false, true]:
			var box: DialogueBox = DialogueBox.new()
			if mapped:
				box.portrait_for = func(k: String) -> String: return MAPPED.get(k, k)
			box.layout(Fixtures.num(views[v][0]), Fixtures.num(views[v][1]))
			for key: String in keys:
				box.show_line(key, "A LINE.")
				var want: Array = cases[n]
				n += 1
				var at: String = "%s, %s, view %d" % [key, "mapped" if mapped else "as it is", v]
				check_eq(want[0], key, at)
				var sp: Dictionary = Speakers.speaker_of(key)
				var p: Variant = sp["portrait"]
				var who: Variant = null
				if p != null and p != "professor" and Manifest.CHARACTERS.has(str(p)):
					who = MAPPED.get(p, p) if mapped else p
				# Changed on purpose, as in test_fixture_wrap: held to the TS's name without the limit.
				if key == LONG_NAME:
					box._speaker_text.set_style({"max_width": 0.0})
				_text(box._speaker_text, want[3], at + ": name")
				check_eq(box._speaker_text.style["color"], want[4], at + ": colour")
				var pw: Array = want[5]
				check_eq(_portrait_name(box._portrait_tex, who), pw[0], at + ": portrait")
				_pos(box._portrait.position.x, pw[1], at + ": portrait x")
				_pos(box._portrait.position.y, pw[2], at + ": portrait y")
				_pos(box._portrait.scale.x, pw[3], at + ": portrait scale")
			box.free()
	check_eq(n, cases.size(), "cases")


## The choice buttons against [boxX, boxY, boxW, boxH, locked, text state, box gfx].
func _buttons(box: DialogueBox, want: Array, gfx: Array, at: String) -> void:
	var buttons: Array = box._choice_list.buttons
	check_eq(buttons.size(), want.size(), at + ": buttons")
	for k: int in mini(buttons.size(), want.size()):
		var b: DialogueBox.ChoiceButton = buttons[k]
		var w: Array = want[k]
		var bt: String = "%s, button %d" % [at, k]
		check_bits(b.box_x, Fixtures.num(w[0]), bt + " x")
		check_bits(b.box_y, Fixtures.num(w[1]), bt + " y")
		check_bits(b.box_w, Fixtures.num(w[2]), bt + " w")
		check_bits(b.box_h, Fixtures.num(w[3]), bt + " h")
		check_eq(b.locked, w[4], bt + " locked")
		_text(b._text, w[5], bt + " label")
		_check_gfx(b._box, gfx[int(w[6])], bt + " box")


func test_fixture_choices() -> void:
	var f: Dictionary = Fixtures.load("story_ui/choices")
	var views: Array = f["views"]
	var lines: Array = f["lines"]
	var options: Array = f["options"]
	var cases: Array = f["cases"]
	var gfx: Array = f["gfx"]
	_make_portraits()
	for c: Array in cases:
		var v: int = c[0]
		var w: float = Fixtures.num(views[v][0])
		var h: float = Fixtures.num(views[v][1])
		var line: Array = lines[int(c[1])]
		var opts: Array = options[int(c[2])]
		var want: Dictionary = c[3]
		var at: String = "%s x %s, options %d" % [JsNumber.to_str(w), JsNumber.to_str(h), int(c[2])]
		var box: DialogueBox = DialogueBox.new()
		box.layout(w, h)
		box.show_line(line[0], line[1])
		box.finish()
		box.set_choices(opts)
		check_bits(box._choice_list.selected, Fixtures.num(want["selected"]), at + ": selected")
		check_eq(box._choice_list.keyboard, want["keyboard"], at + ": keyboard")
		check_bits(box._choice_cols, Fixtures.num(want["cols"]), at + ": columns")
		check_eq(Array(box._choice_nav.dirs), want["dirs"], at + ": arrows")
		_buttons(box, want["buttons"], gfx, at)
		box.free()


func test_fixture_run() -> void:
	var f: Dictionary = Fixtures.load("story_ui/run")
	var ops: Array = f["ops"]
	var states: Array = f["states"]
	var gfx: Array = f["gfx"]
	check_eq(ops.size(), states.size())
	_make_portraits()
	var box: DialogueBox = DialogueBox.new()
	for i: int in ops.size():
		var op: Array = ops[i]
		var want: Array = states[i]
		var at: String = "op %d %s" % [i, str(op[0])]
		var pick: Variant = null
		match str(op[0]):
			"layout":
				box.layout(Fixtures.num(op[1]), Fixtures.num(op[2]))
			"cps":
				box.cps = Fixtures.num(op[1])
			"show":
				box.show_line(op[1], op[2])
			"finish":
				box.finish()
			"hide":
				box.hide_line()
			"choices":
				box.set_choices(op[1])
			"keys":
				pick = box.update_choices(_frame(op[1], op[2]))
			"tap":
				pick = box.update_choices(_frame([], false, [[Fixtures.num(op[1]), Fixtures.num(op[2])]]))
			"update":
				box.update(Fixtures.num(op[1]))
			_:
				check(false, at + ": unknown op")
		_num_or_null(pick, want[0], at + ": pick")
		check_eq(box.visible, want[1], at + ": visible")
		check_eq(box.typing, want[2], at + ": typing")
		check_bits(box._shown, Fixtures.num(want[3]), at + ": shown")
		_content(box._text, want[4], at + ": text")
		check_eq(box._more.visible, want[5], at + ": more")
		check_eq(box.has_choices, want[6], at + ": has choices")
		check_bits(box._choice_list.selected, Fixtures.num(want[7]), at + ": selected")
		check_eq(box._choice_list.keyboard, want[8], at + ": keyboard")
		_num_or_null(box.open_top, want[9], at + ": open top")
		var boxes: Array = want[10]
		check_eq(box._choice_list.buttons.size(), boxes.size(), at + ": buttons")
		for k: int in mini(box._choice_list.buttons.size(), boxes.size()):
			_check_gfx((box._choice_list.buttons[k] as DialogueBox.ChoiceButton)._box, gfx[int(boxes[k])],
				"%s: button %d" % [at, k])
	box.free()


func test_fixture_typing() -> void:
	var f: Dictionary = Fixtures.load("story_ui/typing")
	var lines: Array = f["lines"]
	var runs: Array = f["runs"]
	check(runs.size() >= 20, "%d runs" % runs.size())
	for r: Array in runs:
		var line: Array = lines[int(r[0])]
		var cps: float = Fixtures.num(r[1])
		var dt: float = Fixtures.num(r[2])
		var finish_at: int = -1 if r[3] == null else int(r[3])
		var steps: Array = r[4]
		var at: String = "%s at %s cps, dt %s" % [str(line[1]).left(24), JsNumber.to_str(cps), JsNumber.to_str(dt)]
		var box: DialogueBox = DialogueBox.new()
		box.layout(216, 400)
		box.cps = cps
		box.show_line(line[0], line[1])
		var bad: int = 0
		for k: int in steps.size():
			if k == finish_at:
				box.finish()
			box.update(dt)
			var want: Array = steps[k]
			var failures_before: int = failures.size()
			_content(box._text, want[0], "%s, step %d" % [at, k])
			check_eq(box.typing, want[1], "%s, step %d: typing" % [at, k])
			check_eq(box._more.visible, want[2], "%s, step %d: more" % [at, k])
			if failures.size() > failures_before:
				bad += 1
				if bad >= 3:
					break
		box.free()


# --- The cards ----------------------------------------------------------------------------------------------------------

## A card layer's state: [big state, big scale, big colour, small state, above state, tap [x, y], dim gfx] (the run's
## leaves out the scale and colour: `full` false).
func _card(c: CardLayer, want: Array, gfx: Array, at: String, full: bool) -> void:
	_text(c.big, want[0], at + ": big")
	var k: int = 1
	if full:
		check_bits(float(c.big.style["scale"]), Fixtures.num(want[1]), at + ": big scale")
		check_eq(c.big.style["color"], want[2], at + ": big colour")
		k = 3
	_text(c.small, want[k], at + ": small")
	_text(c.above, want[k + 1], at + ": above")
	_pos(c.tap.position.x, want[k + 2][0], at + ": tap x")
	_pos(c.tap.position.y, want[k + 2][1], at + ": tap y")
	_check_gfx(c._dim, gfx[int(want[k + 3])], at + ": dim")


## The small line above a card's title stays on the narrowest views (5.5's SOMEONE HAS ALREADY WRITTEN, 27 letters: it ran off both sides
## under 216 px, a 1440 px phone's 205 among them), over two lines there and on one from 216 px on.
func test_a_card_s_line_above_its_title_fits_every_width() -> void:
	for w: float in [Config.DISPLAY.MIN_WIDTH, 200.0, 205.0, 215.0, 216.0, 270.0]:
		var c: CardLayer = CardLayer.new()
		c.layout(w, 430.0)
		c.show_card("JERUSALEM", "36,000 OWED. NO MONEY FOR EGYPT. NO FOOD FOR SYRIA.", "#f0f0f0", 0.55, "SOMEONE HAS ALREADY WRITTEN")
		check(c.above.text_width <= w, "inside a view %.0f wide (%.0f)" % [w, c.above.text_width])
		check(c.above.position.y + c.above.text_height <= c.big.position.y - c.big.text_height / 2.0, "over the title at %.0f" % w)
		check_eq(c.above.text_height > 12.0, w < 216.0, "two lines only where one does not fit (%.0f)" % w)
		c.free()


func test_fixture_cards() -> void:
	var f: Dictionary = Fixtures.load("story_ui/cards")
	var views: Array = f["views"]
	var cards: Array = f["cards"]
	var sample: int = int(f["sample"])
	var few: int = int(f["few"])
	var cases: Array = f["cases"]
	var gfx: Array = f["gfx"]
	check_eq(cards.size(), cases.size())
	check(cards.size() > 100, "%d cards" % cards.size())
	var wide_above: int = 0
	for k: int in cards.size():
		var row: Array = cards[k]
		var n: int = views.size() if k < sample else few
		check_eq((cases[k] as Array).size(), n, "card %d: views" % k)
		for v: int in mini(n, (cases[k] as Array).size()):
			var w: float = Fixtures.num(views[v][0])
			var h: float = Fixtures.num(views[v][1])
			var c: CardLayer = CardLayer.new()
			c.layout(w, h)
			# Changed on purpose (SV-Bowl prompt 14): the line above a title goes on over two lines where the view is narrower than it; the
			# TS's ran off the sides there (one case: 5.5's card on the 192 px view), so that case is held to the TS's without the limit.
			if str(cards[k][4]).length() * 8.0 > w:
				wide_above += 1
				c.above.set_style({"max_width": 0.0})
			c.show_card(row[0], row[1], row[2], Fixtures.num(row[3]), row[4])
			_card(c, cases[k][v], gfx, "%s x %s, card %d %s" % [JsNumber.to_str(w), JsNumber.to_str(h), k, str(row[0])],
				true)
			c.free()
	check_eq(wide_above, 1, "one case of the fixture has a line above wider than its view")


func test_fixture_card_run() -> void:
	var f: Dictionary = Fixtures.load("story_ui/card_run")
	var ops: Array = f["ops"]
	var states: Array = f["states"]
	var gfx: Array = f["gfx"]
	check_eq(ops.size(), states.size())
	var c: CardLayer = CardLayer.new()
	for i: int in ops.size():
		var op: Array = ops[i]
		var want: Array = states[i]
		var at: String = "op %d %s" % [i, str(op[0])]
		match str(op[0]):
			"layout":
				c.layout(Fixtures.num(op[1]), Fixtures.num(op[2]))
			"show":
				c.show_card(op[1], op[2], op[3], Fixtures.num(op[4]), op[5])
			"showTap":
				c.show_tap = op[1]
			"hide":
				c.hide_card()
			"update":
				c.update(Fixtures.num(op[1]))
			_:
				check(false, at + ": unknown op")
		check_eq(c.visible, want[0], at + ": visible")
		check_eq(c.tap.visible, want[1], at + ": tap visible")
		_card(c, want.slice(2), gfx, at, false)
	c.free()


# --- The close-up -------------------------------------------------------------------------------------------------------

func test_fixture_showcase() -> void:
	var f: Dictionary = Fixtures.load("story_ui/showcase")
	var ops: Array = f["ops"]
	var states: Array = f["states"]
	var gfx: Array = f["gfx"]
	var sizes: Array = f["textures"]
	check_eq(ops.size(), states.size())
	var texs: Array[Textures.Tex] = []
	for sz: Array in sizes:
		var img: Image = Image.create_empty(int(sz[0]), int(sz[1]), false, Image.FORMAT_RGBA8)
		texs.append(Textures.Tex.new(Textures.Region.whole(ImageTexture.create_from_image(img)), 0.0, 0.0))
	var host: Dictionary = {"left": false, "x": null, "top": null, "hud": 0.0, "notices": 0.0}
	var s: Showcase = Showcase.new(Showcase.ShowcaseView.new(
		func() -> bool: return host["left"],
		func() -> Variant: return host["x"],
		func() -> Variant: return host["top"],
		func() -> float: return host["hud"],
		func() -> float: return host["notices"]))
	for i: int in ops.size():
		var op: Array = ops[i]
		var want: Array = states[i]
		var at: String = "op %d %s" % [i, str(op[0])]
		match str(op[0]):
			"view":
				host["left"] = op[1]
				host["x"] = null if op[2] == null else Fixtures.num(op[2])
				host["top"] = null if op[3] == null else Fixtures.num(op[3])
				host["hud"] = Fixtures.num(op[4])
				host["notices"] = Fixtures.num(op[5])
			"layout":
				s.layout(Fixtures.num(op[1]), Fixtures.num(op[2]))
			"show":
				s.show_texture(texs[int(op[1])], op[2], {} if op[3] == null else {"hold": op[3]})
			"hide":
				s.hide_showcase()
			"update":
				s.update(Fixtures.num(op[1]))
			_:
				check(false, at + ": unknown op")
		check_eq(s.visible, want[0], at + ": visible")
		check_bits(s.alpha, Fixtures.num(want[1]), at + ": alpha")
		check_bits(s._t, Fixtures.num(want[2]), at + ": t")
		check_eq(s._hold, want[3], at + ": hold")
		check_eq(s._at_left, want[4], at + ": at left")
		check_bits(s._placed["cx"], Fixtures.num(want[5]), at + ": placed cx")
		check_bits(s._placed["top"], Fixtures.num(want[6]), at + ": placed top")
		check_bits(s._notice_floor, Fixtures.num(want[7]), at + ": notice floor")
		check_eq(-1 if s._picture_tex == null else texs.find(s._picture_tex), -1 if want[8] == null else int(want[8]),
			at + ": texture")
		_pos(s._picture.position.x, want[9][0], at + ": picture x")
		_pos(s._picture.position.y, want[9][1], at + ": picture y")
		_pos(s._picture.scale.x, want[9][2], at + ": picture scale")
		_text(s._caption, want[10], at + ": caption")
		_check_gfx(s._frame, gfx[int(want[11])], at + ": frame")
		var nx: Variant = s._next
		check_eq(-1 if nx == null else texs.find((nx as Dictionary)["texture"]), -1 if want[12] == null else int(want[12]),
			at + ": next")
	s.free()


## Godot-only (the dump always gives a host and a texture): a Showcase made with no view is the TS's NO_VIEW (no one
## on stage, right-handed, no line, no HUD, no notices), and show_sprite (the TS `show(key, caption, opts)`) shows the
## registry's sprite of that key and passes `hold` on.
func test_no_view_and_a_sprite_by_its_key() -> void:
	var s: Showcase = Showcase.new()
	s.layout(480, 216)
	s.show_sprite("sparkle", "A SPARK", {"hold": true})
	check(s._picture_tex == Textures.textures.get_tex(Manifest.sprite_name("sparkle")), "the sparkle's texture")
	check(s._hold, "held")
	# No one on stage counts as the middle; right-handed: it stands at the left, at the sideways top (no line).
	check(s._at_left, "at the left")
	check_bits(s._notice_floor, 0, "no notices")
	check_bits(s._placed["top"], Sideways.SIDEWAYS_TOP, "sideways top")
	# Upright: under a HUD at 0 and no notices, it hangs at TOP.
	s.layout(216, 400)
	check_bits(s._placed["top"], Config.STORY.SHOWCASE.TOP, "upright top")
	check_bits(s._placed["cx"], 108, "upright centre")
	s.free()
