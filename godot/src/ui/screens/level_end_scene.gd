## Port of src/ui/screens/levelEndScene.ts
## End of level: stats, stars popping one by one, bonuses, NEXT / RETRY.
##
## The TS interface `LevelResult` is the inner class `LevelEndScene.LevelResult` (its keys in snake_case: `time_bonus`,
## `star_bonus`, `new_best`, `coins_total` (a float, or null: nothing keeps them), `has_next`, `next_label` (a String,
## or null for the TS's undefined: NEXT)). `level` is the LevelDef Dictionary (its `number` read); the TS `actions`
## object is a Dictionary `{"next", "retry", "quit"}` of Callables. `on_star` is the TS `onStar` (an empty Callable is
## the TS null; called with the star's index as a float). Renamed (GDScript names): the private `r`, `titleStyle`,
## `starsShown`, `skip`, `titleSplit`, `subtitleText`, `subtitleStyle`, `subtitleSplit`, `splitTitle`,
## `layoutSideways`, `splitSubtitle` are `_r`, `_title_style`, `_stars_shown`, `_skip`, `_title_split`,
## `_subtitle_text`, `_subtitle_style`, `_subtitle_split`, `_split_title`, `_layout_sideways`, `_split_subtitle`; `box`,
## `title`, `subtitle`, `lines`, `stars`, `bonus`, `total`, `best`, `menu` (private in the TS) are readable (scripts and
## tests read them). The stars are Sprite2Ds with PIXI's anchor 0.5 (offset minus half the texture, kept through a
## change of texture); a star's scale, which the TS reads back (`s.scale.x`), is the double set, kept in `star_scales`
## (a node's scale is float32), and its texture (`stars[k].texture.width`) in `star_textures`. JS's `padEnd` and
## `padStart` with a one-space fill are `_pad_end`, `_pad_start`; `replace` (the first match only) is written out.
class_name LevelEndScene
extends Overlay


## What the walk's end shows (the TS interface `LevelResult`).
class LevelResult:
	extends RefCounted
	var stats: Scoring.LevelStats
	var health: float
	var stars: float
	var time_bonus: float
	var star_bonus: float
	var total: float
	var new_best: bool
	## The coins kept with this run's (the story's), shown in brackets; null: nothing keeps them (no total).
	var coins_total: Variant = null
	var has_next: bool
	## Label of the NEXT button (CONTINUE when the story goes on); null: the TS's undefined (NEXT).
	var next_label: Variant = null


var box: SvGraphics = SvGraphics.new()
var title: PixelText = Overlay.big("GOOD BOY!", Retro.C.yellow, 2)
## GOOD BOY!'s own alignment and line gap: what _split_title(false) puts back.
var _title_style: Dictionary = {"align": title.style["align"], "line_gap": title.style["line_gap"]}
var subtitle: PixelText
var lines: Array[PixelText] = []
var stars: Array[Sprite2D] = []
## Each star's scale (the double the TS reads back) and texture.
var star_scales: Array[float] = []
var star_textures: Array[Textures.Tex] = []
var bonus: PixelText
var total: PixelText
var best: PixelText = Overlay.big("NEW BEST!", Retro.C.green, 1)
var menu: Menu
var _stars_shown: int = 0
var _skip: bool = false
## GOOD BOY! on two lines (sideways, a left column too narrow for one).
var _title_split: bool = false
## LEVEL N COMPLETE, and its own alignment and line gap (what _split_subtitle(false) puts back).
var _subtitle_text: String
var _subtitle_style: Dictionary
## LEVEL N COMPLETE on two lines (sideways, a small tablet).
var _subtitle_split: bool = false
## Callback fired when a star pops (sound hook).
var on_star: Callable = Callable()
var _r: LevelResult


## JS's `s.padEnd(n, ' ')`.
static func _pad_end(s: String, n: int) -> String:
	return s + " ".repeat(n - s.length()) if s.length() < n else s


## JS's `s.padStart(n, ' ')`.
static func _pad_start(s: String, n: int) -> String:
	return " ".repeat(n - s.length()) + s if s.length() < n else s


## A star sprite showing `tex` with PIXI's anchor 0.5 (the TS `st.anchor.set(0.5)`).
static func _star_sprite(s: Sprite2D, tex: Textures.Tex) -> void:
	s.centered = false
	s.texture = tex.texture
	s.offset = Vector2(-0.5 * tex.width(), -0.5 * tex.height())


func _init(p_game: Game, level: Dictionary, p_r: LevelResult, actions: Dictionary) -> void:
	super(p_game, 0.55)
	kind = "LevelEndScene"
	_r = p_r
	_subtitle_text = "LEVEL %s COMPLETE" % JsNumber.to_str(float(level["number"]))
	subtitle = Overlay.big(_subtitle_text, Retro.C.cyan, 1)
	_subtitle_style = {"align": subtitle.style["align"], "line_gap": subtitle.style["line_gap"]}
	var s: Scoring.LevelStats = p_r.stats
	var coins: String = JsNumber.to_str(s.coins) if p_r.coins_total == null \
		else "%s  (%s)" % [JsNumber.to_str(s.coins), JsNumber.to_str(float(p_r.coins_total))]
	var rows: Array[Array] = [
		["TIME", Scoring.format_time(s.time), Retro.C.green],
		["TREATS", JsNumber.to_str(s.treats), Retro.C.pink],
		["PEES / POOPS", "%s / %s" % [JsNumber.to_str(s.pees), JsNumber.to_str(s.poops)], Retro.C.yellow],
		["COINS", coins, Retro.C.orange],
		["ZONE HEALTH", "%s%%" % JsNumber.to_str(JsMath.round(p_r.health * 100)), Retro.C.green],
	]
	for row: Array in rows:
		var k: String = row[0]
		var v: String = row[1]
		var color: String = row[2]
		var t: PixelText = PixelText.new([
			{"text": _pad_end(k, 14), "color": color},
			{"text": _pad_start(v, 9), "color": Retro.C.white},
		], {"shadow": "#000000"})
		lines.push_back(t)
	for _k: int in 5:
		var st: Sprite2D = Sprite2D.new()
		var tex: Textures.Tex = Textures.textures.get_tex(Manifest.sprite_name("star", 2))
		LevelEndScene._star_sprite(st, tex)
		st.scale = Vector2(2, 2)
		stars.push_back(st)
		star_scales.push_back(2.0)
		star_textures.push_back(tex)
	bonus = PixelText.new(
		[
			{"text": _pad_end("TIME BONUS", 14), "color": Retro.C.cyan},
			{"text": _pad_start("+%s" % JsNumber.to_str(p_r.time_bonus), 9), "color": Retro.C.white},
			{"text": "\n"},
			{"text": _pad_end("STAR BONUS", 14), "color": Retro.C.cyan},
			{"text": _pad_start("+%s" % JsNumber.to_str(p_r.star_bonus), 9), "color": Retro.C.white},
		],
		{"shadow": "#000000", "line_gap": 4},
	)
	total = PixelText.new([
		{"text": _pad_end("SCORE", 14), "color": Retro.C.yellow},
		{"text": _pad_start(Scoring.format_score(p_r.total), 9), "color": Retro.C.yellow},
	], {"shadow": "#000000", "glow": "self", "glow_alpha": 0.3})
	var items: Array[Menu.MenuItem] = []
	if p_r.has_next:
		items.push_back(Menu.item(p_r.next_label if p_r.next_label != null else "NEXT", actions["next"], Retro.C.green))
	items.push_back(Menu.item("RETRY", actions["retry"], Retro.C.yellow))
	if not p_r.has_next:
		items.push_back(Menu.item("TITLE", actions["quit"], Retro.C.pink))
	menu = Menu.new(items, 120, 16, 5)
	root.add_child(box)
	root.add_child(title)
	root.add_child(subtitle)
	for l: PixelText in lines:
		root.add_child(l)
	for st: Sprite2D in stars:
		root.add_child(st)
	root.add_child(bonus)
	root.add_child(total)
	root.add_child(best)
	root.add_child(menu.root)


func layout() -> void:
	if Display.is_landscape(w, h):
		_layout_sideways(w, h)
		return
	# Back from sideways: GOOD BOY! at its own size, on one line.
	if float(title.style["scale"]) != 2:
		title.set_style({"scale": 2})
	_split_title(false)
	_split_subtitle(false)
	var bw: float = JsMath.min(w - 8, 196)
	var bh: float = 222 + menu.content_height + 9
	var top: float = JsMath.max(4, JsMath.round(h / 2 - bh / 2))
	var left: float = JsMath.round(w / 2 - bw / 2)
	box.clear()
	Retro.retro_box(box, left, top, bw, bh, Retro.C.yellow, Retro.C.red, 0.65)
	title.position = Vector2(JsMath.round(w / 2), top + 16)
	subtitle.position = Vector2(JsMath.round(w / 2), top + 34)
	var tx: float = JsMath.round(w / 2 - (23 * 8) / 2.0)
	for k: int in lines.size():
		lines[k].position = Vector2(tx, top + 48 + k * 13)
	for k: int in stars.size():
		stars[k].position = Vector2(JsMath.round(w / 2 + (k - 2) * 26), top + 130)
	bonus.position = Vector2(tx, top + 156)
	total.position = Vector2(tx, top + 186)
	best.position = Vector2(JsMath.round(w / 2), top + 206)
	menu.layout(w / 2, top + 222)


## GOOD BOY! on one line in its own style, or on two (centred, at the same size).
func _split_title(split: bool) -> void:
	if split == _title_split:
		return
	_title_split = split
	title.set_style({"align": "center", "line_gap": 2} if split else _title_style)
	title.set_text("GOOD\nBOY!" if split else "GOOD BOY!")


## Sideways (a phone held sideways): one wide box, the title, the stars and NEW BEST on the
## left; the walk's figures, the bonuses, the score and the buttons in a column on the right.
## The box covers the whole view, the HUD's band included (a smaller one's edge would cut the
## HUD's texts in half); its contents keep to the middle, at most 420 x 190, and
## a margin in from the panel's edge (a 4:3 tablet: the columns spread out; ./level_end_layout.gd).
func _layout_sideways(width: float, height: float) -> void:
	# The left column's lines at their full width: LEVEL N COMPLETE on one line, GOOD BOY! at its size.
	_split_subtitle(false)
	if float(title.style["scale"]) != 2:
		title.set_style({"scale": 2})
	_split_title(false)
	var sub: String = _subtitle_text
	# The pixel font is monospaced: the subtitle on two lines is as wide as its longer half.
	var split_w: float = (subtitle.text_width * JsMath.max(float(sub.find(" COMPLETE")), float("COMPLETE".length()))) \
		/ float(sub.length())
	var lay: LevelEndLayout.LevelEndSideways = LevelEndLayout.level_end_sideways(width, height, subtitle.text_width,
		ceilf(split_w), star_textures[0].width() * 2)
	var top: float = lay.top
	var left: float = lay.left
	var bh: float = lay.bh
	var lx: float = lay.lx
	var tx: float = lay.tx
	box.clear()
	Retro.retro_box(box, GreenZoneHudLayout.COVER_INSET, GreenZoneHudLayout.COVER_INSET,
		width - GreenZoneHudLayout.COVER_INSET * 2, height - GreenZoneHudLayout.COVER_INSET * 2, Retro.C.yellow,
		Retro.C.red, 0.65)
	_split_subtitle(lay.split_subtitle)
	var rx: float = JsMath.round(tx + LevelEndLayout.LEVEL_END_FIGURES_W / 2)
	# GOOD BOY! on two lines where the left column is too narrow for one (a tablet held sideways):
	# at its size, still the biggest line.
	if title.text_width > tx - left - 12:
		_split_title(true)
	title.position = Vector2(lx, top + (36.0 if _title_split else 44.0))
	subtitle.position = Vector2(lx, top + 66)
	for k: int in stars.size():
		stars[k].position = Vector2(JsMath.round(lx + (k - 2) * lay.star_step), top + 100)
	best.position = Vector2(lx, top + 132)
	for k: int in lines.size():
		lines[k].position = Vector2(tx, top + 10 + k * 12)
	bonus.position = Vector2(tx, top + 76)
	total.position = Vector2(tx, top + 104)
	var menu_top: float = top + 122
	menu.layout(rx, menu_top, top + bh - 6 - menu_top)


## LEVEL N COMPLETE on one line, or on two (a narrow left column held sideways).
func _split_subtitle(split: bool) -> void:
	if split == _subtitle_split:
		return
	_subtitle_split = split
	subtitle.set_style({"align": "center", "line_gap": 2} if split else _subtitle_style)
	# JS's replace(' COMPLETE', '\nCOMPLETE'): the first match only.
	var at: int = _subtitle_text.find(" COMPLETE")
	var two: String = _subtitle_text if at < 0 \
		else _subtitle_text.substr(0, at) + "\nCOMPLETE" + _subtitle_text.substr(at + " COMPLETE".length())
	subtitle.set_text(two if split else _subtitle_text)


func update(dt: float) -> void:
	super.update(dt)
	var input: SvInput = game.input
	var t: float = 99.0 if _skip else time
	for k: int in lines.size():
		lines[k].visible = t > 0.3 + k * 0.15
	# Stars pop one by one (half star included).
	var star_start: float = 1.2
	var want: float = JsMath.min(5, JsMath.max(0, floorf((t - star_start) / 0.35) + 1))
	while _stars_shown < want:
		var k: int = _stars_shown
		_stars_shown += 1
		var v: int = 0 if _r.stars >= k + 1 else (1 if _r.stars >= k + 0.5 else 2)
		var tex: Textures.Tex = Textures.textures.get_tex(Manifest.sprite_name("star", v))
		LevelEndScene._star_sprite(stars[k], tex)
		star_textures[k] = tex
		star_scales[k] = 2.0 if v == 2 else 3.0
		stars[k].scale = Vector2(star_scales[k], star_scales[k])
		if v != 2 and not on_star.is_null():
			on_star.call(float(k))
	for k: int in stars.size():
		if star_scales[k] > 2:
			star_scales[k] = JsMath.max(2, star_scales[k] - dt * 8)
			stars[k].scale = Vector2(star_scales[k], star_scales[k])
	var after: float = star_start + 5 * 0.35
	bonus.visible = t > after
	total.visible = t > after + 0.3
	best.visible = _r.new_best and t > after + 0.5 and JsMath.rem(floorf(time * 3), 2) == 0
	menu.root.visible = t > after + 0.6
	if not menu.root.visible:
		if input.consume_taps().size() > 0 or input.consume_continue():
			_skip = true
		return
	menu.update(dt, input)
