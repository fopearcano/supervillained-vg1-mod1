## Port of src/ui/screens/title/titleScene.ts
## Title page over the blurred, glitching Green Zone: the SUPERVILLAINED logo and CRUSADER at the
## top (and the test edition's tag under them), Zampanò's portrait, the rows (NEW GAME / CONTINUE /
## COUCH / OPTIONS / GLOSSARY / QUIT in the full game), SUPERVOID.CODE at the bottom.
## (The "You've been supervillained" logo is kept for the end of each level: SupervillainedScene.)
##
## The TS interfaces `TitleRows` and `TitleActions` are one Dictionary, `actions`, with their keys in snake case:
## "new_game", "play", "cont", "couch", "glossary", "options", "quit", "publisher" (Callables), "continue_label" (a String
## or null), "tag" (an Array of Strings) and "glitch" (the backdrop's TitleGlitchFilter); a key absent, null or an empty
## Callable is the TS's omitted (undefined) member: no row, no tag, no backdrop glitch.
##
## Godot: the footer's glow (a PixelText with a BlurFilter in the TS) is drawn through a BlurFilter.Chain standing at
## the glow's place among the root's children: `footer_glow` is in `_footer_glow_holder`, under the chain's `source`,
## at its TS position; the chain covers PIXI's filter frame (the glow's bounds clipped to the screen, grown to whole
## pixels, then by the blur's padding: `_place_footer_glow`). Its alpha (`modulate.a`) is applied as the glow is drawn
## into the chain, as PIXI applies a filtered sprite's alpha when it draws it into the filter's texture. exit() lets go
## of the blur's passes (BlurFilter.destroy_blur); the chain and its SubViewports, the lettering's filter (TitleLogo)
## and the lights' material go with the root.
##
## Renamed (GDScript names): the private `lights`, `portrait`, `logo`, `best`, `livesCounter`, `menuShine`, `speedText`,
## `menu`, `tag`, `footer`, `footerGlow`, `actions` are readable members `lights`, `portrait`, `logo`, `best`,
## `lives_counter`, `menu_shine`, `speed_text`, `menu`, `tag`, `footer`, `footer_glow`, `actions` (scripts and tests read
## them); the private `burstLeft`, `nextBurst`, `footerBlur`, `footerFlash`, `logoCx`, `layoutSideways`, `fitTag`,
## `changeLives`, `showLives`, `layoutLives`, `animateGlitch` are `_burst_left`, `_next_burst`, `_footer_blur`,
## `_footer_flash`, `_logo_cx`, `_layout_sideways`, `_fit_tag`, `_change_lives`, `_show_lives`, `_layout_lives`,
## `_animate_glitch`; the closures `rnd` are the static `_rnd`.
class_name TitleScene
extends Overlay

## Its spacing between letters when it fits (none, or a shorter text, on narrow screens: _fit_tag).
const TAG_SPACING: float = 1

## Disco lights on the title music's beat, over the backdrop and under everything else.
var lights: DiscoLights = DiscoLights.new()
## Zampanò's animated portrait over the buttons.
var portrait: TitlePortrait = TitlePortrait.new()
var _burst_left: float = 0.0
var _next_burst: float = 1.0
## The title's lettering (SUPERVILLAINED + CRUSADER), glitching now and then.
var logo: TitleLogo
## Where Continue goes.
var best: PixelText
## The lives counter right of INSERT BRAIN (tap, or LEFT/RIGHT): more lives, less speed.
var lives_counter: LivesCounter = LivesCounter.new()
## A slow glint crossing one button now and then (masked to that button).
var menu_shine: MenuShine = MenuShine.new()
## Under INSERT BRAIN, blinking with it.
var speed_text: PixelText = PixelText.new("LIFE FOR SPEED", {"color": "#8ad4ff", "shadow": "#000000",
	"letter_spacing": 1}).set_origin(0.5, 0)
var menu: Menu
## The test edition's line under CRUSADER ("TEST: THE GREEN ZONE"), or null (the full game).
var tag: PixelText
## Publisher line (a link to its site): the smallest crisp size of the pixel font.
var footer: PixelText = PixelText.new("SUPERVOID.CODE", {"color": Retro.C.green, "shadow": "#000000",
	"letter_spacing": 1}).set_origin(0.5, 1)
## Its slow glow: a blurred pale copy behind it, breathing.
var footer_glow: PixelText = PixelText.new("SUPERVOID.CODE", {
	"color": Config.TITLE.FOOTER_GLOW_COLOR,
	"outline": Config.TITLE.FOOTER_GLOW_COLOR,
	"outline_width": 2,
	"letter_spacing": 1,
}).set_origin(0.5, 1)
## The glow's blur (destroyed in exit).
var _footer_blur: BlurFilter
## The blur's passes drawing the glow (Godot: the TS `footerGlow.filters = [footerBlur]`), and the glow's holder in it.
var _footer_glow_chain: BlurFilter.Chain
var _footer_glow_holder: Node2D = Node2D.new()
## The chain's size (PIXI's filter frame).
var _glow_w: int = 1
var _glow_h: int = 1
## Seconds left of the footer's flash after a tap.
var _footer_flash: float = 0.0
## Where the lettering is centred (the middle; sideways, the middle of the left side).
var _logo_cx: float = 0.0
## The footer's place (the TS reads `footer.x`, `footer.y` back: the doubles it set).
var _footer_x: float = 0.0
var _footer_y: float = 0.0
var actions: Dictionary


func _init(p_game: Game, p_actions: Dictionary) -> void:
	super(p_game, 0.15)
	kind = "TitleScene"
	actions = p_actions
	logo = TitleLogo.new()
	var can_continue: bool = actions.get("continue_label") != null
	# Under the buttons, blinking like an arcade cabinet's INSERT COIN.
	best = PixelText.new("INSERT BRAIN", {"color": Retro.C.white, "shadow": "#000000", "letter_spacing": 1})
	best.set_origin(0.5, 0)
	var rows: Array[Array] = [
		["NEW GAME", _action("new_game"), Retro.C.red],
		["PLAY", _action("play"), Retro.C.red],
		# Always yellow: with no saved story, CONTINUE simply starts it (see Flow.toTitle).
		["CONTINUE", _action("cont"), Retro.C.yellow],
		["COUCH", _action("couch"), Retro.C.orange],
		["OPTIONS", _action("options"), Retro.C.cyan],
		["GLOSSARY", _action("glossary"), Retro.C.violet],
		["QUIT", _action("quit"), Retro.C.pink],
	]
	var items: Array[Menu.MenuItem] = []
	for row: Array in rows:
		var action: Callable = row[1]
		if not action.is_null():
			items.push_back(Menu.item(row[0], action, row[2]))
	menu = Menu.new(items, 150, 18, 6)
	var cont: int = -1
	for k: int in items.size():
		if items[k].label is String and items[k].label == "CONTINUE":
			cont = k
			break
	if can_continue and cont >= 0:
		menu.selected = cont
	var tags: Array = _tags()
	var first_tag: String = str(tags[0]) if tags.size() > 0 and tags[0] != null else ""
	tag = null
	if first_tag != "":
		tag = PixelText.new(first_tag, {"color": Retro.C.yellow, "outline": "#000000", "letter_spacing": TAG_SPACING})
		tag.set_origin(0.5, 0)
	_footer_blur = BlurFilter.new(Config.TITLE.FOOTER_GLOW_BLUR, 3)
	_footer_glow_chain = BlurFilter.Chain.new(_footer_blur, _glow_w, _glow_h)
	_footer_glow_chain.source.add_child(_footer_glow_holder)
	_footer_glow_holder.add_child(footer_glow)
	best.set_origin(0, 0)
	root.add_child(logo)
	root.add_child(portrait)
	root.add_child(best)
	root.add_child(lives_counter)
	root.add_child(speed_text)
	root.add_child(menu.root)
	root.add_child(menu_shine)
	root.add_child(_footer_glow_chain)
	root.add_child(footer)
	if tag != null:
		root.add_child(tag)
	# Right over the dim (index 0): the backdrop is lit, the lettering and buttons are not.
	root.add_child(lights.root)
	root.move_child(lights.root, 1)
	_show_lives()


## An action of `actions` (an empty Callable for the TS's undefined: absent, null or empty).
func _action(key: String) -> Callable:
	var a: Variant = actions.get(key)
	return a if a is Callable else Callable()


## The tag's lines, longest first (the TS `actions.tag ?? []`: absent or null, none).
func _tags() -> Array:
	var t: Variant = actions.get("tag")
	return t if t is Array else []


func layout() -> void:
	lights.resize(w, h)
	logo.set_view(w, h)
	if Display.is_landscape(w, h):
		_layout_sideways(w, h)
		return
	logo.fit_width(w)
	var cx: float = JsMath.round(w / 2)
	_logo_cx = cx
	# The title near the top (TITLE.TOP). Under it, one block (the portrait, the buttons, INSERT
	# BRAIN with its lives counter, LIFE FOR SPEED) centered between CRUSADER and the publisher
	# line: the same space above and below it.
	var half_title: float = JsMath.round(logo.logo_height / 2)
	var title_y: float = JsMath.round(h * Config.TITLE.TOP) + half_title
	var edition_y: float = title_y + half_title + 10
	# The test edition's tag right under CRUSADER, inside the header, fitted to the width.
	var tag_y: float = edition_y + 11
	_fit_tag(w)
	var header_bottom: float = tag_y + tag.text_height + 2 if tag != null else edition_y + 5
	if tag != null:
		tag.position = Vector2(cx, tag_y)
	var footer_top: float = h - 6 - footer.text_height
	var row_h: float = 12
	var below: float = Config.TITLE.DOG_MENU_GAP + menu.content_height + Config.TITLE.INSERT_BRAIN_GAP + row_h + 5 \
		+ speed_text.text_height
	var space: float = footer_top - header_bottom
	# The portrait takes DOG_WIDTH of the screen, smaller if the block would not fit (short screens).
	var max_dog_h: float = space - below - 2 * Config.TITLE.BLOCK_MIN_MARGIN
	var dog_w: float = JsMath.max(24, JsMath.min(JsMath.round(w * Config.TITLE.DOG_WIDTH),
		floorf(max_dog_h / Config.TITLE.DOG_ASPECT)))
	var dog_h: float = portrait.layout_dog(dog_w)
	# The animated portrait's frame has a sliver of transparent space over the dog's head (the
	# crop margin): center what is seen, not the frame.
	var my: float = Config.TITLE.DOG_CROP_MARGIN[1]
	var top_pad: float = JsMath.round((dog_h * my) / (1 + 2 * my))
	var margin: float = JsMath.max(0, JsMath.round((space - (dog_h - top_pad) - below) / 2))
	var dog_y: float = header_bottom + margin - top_pad
	var menu_y: float = dog_y + dog_h + Config.TITLE.DOG_MENU_GAP
	var best_y: float = menu_y + menu.content_height + Config.TITLE.INSERT_BRAIN_GAP
	var speed_y: float = best_y + row_h + 5
	logo.place(cx, title_y, edition_y)
	portrait.place_dog(cx, dog_y)
	menu.layout(w / 2, menu_y)
	_layout_lives(cx, best_y, row_h)
	speed_text.position = Vector2(cx, speed_y)
	_place_footer(cx, h - 6)
	_place_footer_glow(cx, h - 6)


## A phone held sideways (OPTIONS > LANDSCAPE): the lettering, the portrait and the publisher
## line on the left; the buttons, INSERT BRAIN and LIFE FOR SPEED on the right, centred top to
## bottom (their gaps close up on the shortest screens). On a view whose left side is too narrow
## for the lettering at double size (a 4:3 tablet: it would be smaller than CRUSADER under it),
## the lettering goes across the top, at double size, and both sides start under it.
func _layout_sideways(width: float, height: float) -> void:
	var m: float = 10
	var menu_w: float = 150
	var menu_cx: float = JsMath.round(width - m - menu_w / 2)
	var left_w: float = width - menu_w - 3 * m
	var cx: float = JsMath.round(m + left_w / 2)
	var banner: bool = TitleLogo.scale_for(left_w) < 2 and TitleLogo.scale_for(width - 2 * m) >= 2
	var head_cx: float = JsMath.round(width / 2) if banner else cx
	_logo_cx = head_cx
	if banner:
		logo.fit_width(width - 2 * m, 2)
	else:
		logo.fit_width(left_w)
	var half_title: float = JsMath.round(logo.logo_height / 2)
	var title_y: float = (2.0 if banner else JsMath.round(height * Config.TITLE.TOP)) + half_title
	var edition_y: float = title_y + half_title + 10
	var tag_y: float = edition_y + 11
	_fit_tag(width - 2 * m if banner else left_w)
	var header_bottom: float = tag_y + tag.text_height + 2 if tag != null else edition_y + 5
	if tag != null:
		tag.position = Vector2(head_cx, tag_y)
	# The portrait between the header and the publisher line, as big as fits.
	var footer_top: float = height - 6 - footer.text_height
	var space: float = footer_top - header_bottom - 2 * 4
	var dog_w: float = JsMath.max(24, JsMath.min(JsMath.round(left_w * 0.5), floorf(space / Config.TITLE.DOG_ASPECT)))
	var dog_h: float = portrait.layout_dog(dog_w)
	var my: float = Config.TITLE.DOG_CROP_MARGIN[1]
	var top_pad: float = JsMath.round((dog_h * my) / (1 + 2 * my))
	var dog_y: float = header_bottom + JsMath.max(0, JsMath.round((footer_top - header_bottom - (dog_h - top_pad)) / 2)) \
		- top_pad
	logo.place(head_cx, title_y, edition_y)
	portrait.place_dog(cx, dog_y)
	_place_footer(cx, height - 6)
	_place_footer_glow(cx, height - 6)
	# The buttons with INSERT BRAIN and LIFE FOR SPEED under them, centred top to bottom (under
	# the lettering when it goes across the top).
	var row_h: float = 12
	var tail: float = Config.TITLE.INSERT_BRAIN_GAP + row_h + 5 + speed_text.text_height
	var col_top: float = header_bottom + 2 if banner else m
	var room: float = height - col_top - (4.0 if banner else m) - tail
	# Godot-only: on the lowest views (198 and 199 px: a 16:10 tablet, 320 x 198) the six rows are 2 px short of one column
	# under the lettering, and two columns are wider than the side they are on: the margin under them gives the 2 px.
	if banner and menu.width_within(room) > menu_w:
		room += 2.0
	var menu_h: float = menu.height_within(room)
	var menu_y: float = col_top + JsMath.max(0, JsMath.round((room - menu_h) / 2)) if banner \
		else JsMath.max(m, JsMath.round((height - menu_h - tail) / 2))
	menu.layout(menu_cx, menu_y, room)
	var best_y: float = menu_y + menu_h + Config.TITLE.INSERT_BRAIN_GAP
	_layout_lives(menu_cx, best_y, row_h)
	speed_text.position = Vector2(menu_cx, best_y + row_h + 5)


## The tag's text and letter spacing that fit `width` with 2 px to spare on each side (fit_line).
func _fit_tag(width: float) -> void:
	var t: PixelText = tag
	if t == null:
		return
	var lines: Array[String] = []
	for line: Variant in _tags():
		lines.push_back(str(line))
	var fit: Dictionary = Format.fit_line(lines, width - 4, PixelFont.pixel_font().advance, TAG_SPACING)
	t.set_text(fit["text"])
	if float(t.style["letter_spacing"]) != float(fit["letter_spacing"]):
		t.set_style({"letter_spacing": fit["letter_spacing"]})


## The footer at (x, y) (its doubles kept for the tap).
func _place_footer(x: float, y: float) -> void:
	_footer_x = x
	_footer_y = y
	footer.position = Vector2(x, y)


## The footer's glow at (x, y), and the blur's frame around it (PIXI's FilterSystem: the glow's bounds, a sprite of its
## canvas drawn from minus its pivot, fitted to the screen, grown to whole pixels and by the blur's padding).
func _place_footer_glow(x: float, y: float) -> void:
	footer_glow.position = Vector2(x, y)
	var min_x: float = maxf(0, x - footer_glow.pivot_x)
	var min_y: float = maxf(0, y - footer_glow.pivot_y)
	var max_x: float = minf(w, x - footer_glow.pivot_x + footer_glow.canvas_width)
	var max_y: float = minf(h, y - footer_glow.pivot_y + footer_glow.canvas_height)
	var pad: float = float(int(_footer_blur.padding))
	var fx: float = floorf(min_x) - pad
	var fy: float = floorf(min_y) - pad
	var fw: int = maxi(1, int(ceilf(max_x) + pad - fx))
	var fh: int = maxi(1, int(ceilf(max_y) + pad - fy))
	if fw != _glow_w or fh != _glow_h:
		_glow_w = fw
		_glow_h = fh
		_footer_glow_chain.resize(fw, fh)
	_footer_glow_chain.position = Vector2(fx, fy)
	_footer_glow_holder.position = Vector2(-fx, -fy)


## Android Back on the title: QUIT (closes the app on Android).
func back() -> void:
	_action("quit").call()


## Off the stack: the footer's blur (and its two passes) goes with the title (PIXI leaves a
## container's filters alone when it is destroyed). The backdrop's glitch is the park's
## (WalkFlow.showTitle).
func exit() -> void:
	BlurFilter.destroy_blur(_footer_blur)


func update(dt: float) -> void:
	super.update(dt)
	var music: AudioEngine.MusicPosition = game.audio.music_position()
	var music_seconds: Variant = null
	if music != null and music.track == "intro":
		music_seconds = music.seconds
	lights.update(dt, music_seconds)
	if portrait.playing:
		# The first frame has arrived: lay out with its real size.
		if portrait.first_frame_arrived:
			layout()
		portrait.play(dt)
	# INSERT BRAIN blinks (on 0.6 s, off 0.4 s).
	var on: bool = time > 0.6 and JsMath.rem(time, Config.TITLE.INSERT_BRAIN_BLINK) \
		< Config.TITLE.INSERT_BRAIN_BLINK * 0.6
	best.visible = on
	speed_text.visible = on
	# The counter itself stays visible (it is a control).
	var show_counter: bool = time > 0.5
	lives_counter.show_counter(show_counter)
	# Glitchy entrance: jitter for the first moments.
	logo.enter(time, _logo_cx)
	if tag != null:
		tag.visible = time > 0.25
	portrait.show_dog(time > 0.35)
	menu.root.visible = time > 0.5
	_animate_glitch(dt)
	logo.animate_glitch(dt, time)
	menu_shine.update(dt, menu)
	_footer_flash = JsMath.max(0, _footer_flash - dt)
	footer.modulate.a = 0.55 if _footer_flash > 0 else 1.0
	var fa: float = Config.TITLE.FOOTER_GLOW_ALPHA[0]
	var fb: float = Config.TITLE.FOOTER_GLOW_ALPHA[1]
	footer_glow.modulate.a = fa + (fb - fa) * (0.5 - 0.5 * JsMath.cos(time * Config.TITLE.FOOTER_GLOW_SPEED))
	# Covered by the glossary card: it keeps animating, but the card has the input.
	if game.scenes.top != self:
		return
	if time > 0.6:
		# SUPERVOID.CODE opens the publisher's site.
		var f: PixelText = footer
		var input: SvInput = game.input
		var hit: bool = false
		for t: InputTypes.Tap in input.peek_taps():
			if absf(t.x - _footer_x) <= f.text_width / 2 + 6 and t.y >= _footer_y - f.text_height - 8 \
					and t.y <= _footer_y + 6:
				hit = true
				break
		if hit:
			input.consume_taps()
			_footer_flash = 0.25
			_action("publisher").call()
		# The lives counter: a tap adds a life (back to the start after the most); LEFT/RIGHT too.
		var r: Depth.Rect = lives_counter.tap_rect
		var on_lives: bool = false
		for t: InputTypes.Tap in input.peek_taps():
			if t.x >= r.x - 6 and t.x <= r.x + r.w + 6 and t.y >= r.y - 5 and t.y <= r.y + r.h + 5:
				on_lives = true
				break
		if on_lives:
			input.consume_taps()
			_change_lives(1)
		if input.consume("right"):
			_change_lives(1)
		if input.consume("left"):
			_change_lives(-1)
		menu.update(dt, input)


func _change_lives(step: float) -> void:
	game.update_settings(func(s: Settings) -> void: s.lives = Lives.next_lives(s.lives, step))
	game.audio.play("click")
	_show_lives()
	layout()


## The counter's text: the lives, then the dog's face (as in the walk's HUD).
func _show_lives() -> void:
	lives_counter.set_lives(game.settings.lives)


## INSERT BRAIN and the counter, centered together on one row at `y`.
func _layout_lives(cx: float, y: float, row_h: float) -> void:
	var text_w: float = best.text_width
	var box_w: float = lives_counter.box_width
	var gap: float = 8
	var x0: float = JsMath.round(cx - (text_w + gap + box_w) / 2)
	best.position = Vector2(x0, y + JsMath.round((row_h - best.text_height) / 2))
	var bx: float = x0 + text_w + gap
	lives_counter.place(bx, y, box_w, row_h)


## The TS closure `rnd`: a draw in [r[0], r[1]).
static func _rnd(r: Array[float]) -> float:
	return r[0] + SvRandom.random() * (r[1] - r[0])


## The background: an old dirty film that glitches now and then, mostly vertically.
func _animate_glitch(dt: float) -> void:
	var g: Variant = actions.get("glitch")
	if g == null:
		return
	var f: TitleGlitchFilter = g
	f.time = time
	_next_burst -= dt
	if _next_burst <= 0:
		_next_burst = TitleScene._rnd(Config.TITLE.GLITCH_EVERY)
		_burst_left = TitleScene._rnd(Config.TITLE.GLITCH_TIME)
	_burst_left -= dt
	# A burst flickers: its strength jumps around while it lasts.
	f.burst = TitleScene._rnd(Config.TITLE.GLITCH_BURST) if _burst_left > 0 else 0.0
	f.idle = Config.TITLE.GLITCH_IDLE
	f.film = Config.TITLE.FILM
