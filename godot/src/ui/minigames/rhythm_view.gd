## Port of src/ui/minigames/rhythmView.ts
## The beat games' screen (ui/minigames/sideways.gd lays it out: rhythm_upright, rhythm_sideways):
## a dark veil over the stage, the box, the title, the hit frame and the track the cues come down,
## Zampanò at the box's left (set_figure: ui/minigames/beat_figure.gd), the status, the score with
## what it needs, the hint, and a banner rising beside the track on every beat struck, falling a
## little and fading. Upright, the title steps aside while a notice is over it.
##
## Godot (a Node2D, the TS Container): the interface RhythmFrame is the inner class `RhythmFrame` (its keys in
## snake_case: `count_in`, `hit_at`, `notices_bottom`; `marks` an Array of BeatMark Strings or null). `RHYTHM_HINT` is
## a Dictionary {"touch", "keys"}; `rhythmScore` is `rhythm_score`; the module's `PULSE`, `CUE_FADE`, `BANNER_POOL` are
## `_PULSE`, `_CUE_FADE`, `_BANNER_POOL`. The privates keep their names (`bg`, `lane`, `title`, `status`, `score`,
## `hint`, `cues`, `banners`, `figure`); the TS's `L` is `lay`, `scoreWon` is `_score_won`, `drawBanners` is
## `_draw_banners`; `setFigure` is `set_figure`; the TS's `draw(f)` is `paint(f)` (CanvasItem has a `draw` signal). A
## banner is a Sprite2D with `centered` off and no offset (PIXI's `anchor.set(0)`); PIXI's `position.set` sets the
## node's position (float32: nothing reads it back), a container's `alpha` is `modulate.a`. The figure's
## `destroy({ children: true })` takes it out of the view now and queue_free()s it. `${n}` of a number is
## `JsJson.number_text`.
class_name RhythmView
extends Node2D

const C := Config.C


## What the view draws (story/minigames/rhythm.gd RhythmGame, from its state: RhythmGame.redraw).
class RhythmFrame:
	extends RefCounted
	## Seconds from beat 0 (negative before it).
	var time: float
	## Seconds from one beat to the next.
	var interval: float
	## Clicks before beat 0 (the hit frame pulses on them too).
	var count_in: float
	var need: float
	var hits: float
	## Each beat's mark once judged (its cue gone), null while it comes ("hit", "miss" or null).
	var marks: Array
	## When each beat struck was struck (s): its banner rises then.
	var hit_at: Array[float]
	## The status line (a beat's feedback while it shows, else "").
	var status: String
	## The player plays by touch: the hint says where to tap, else it names the key.
	var touch: bool
	## Upright, the bottom of the story's notices over the board (0: none): the title steps aside under them.
	var notices_bottom: float

	func _init(p_time: float = 0.0, p_interval: float = 0.0, p_count_in: float = 0.0, p_need: float = 0.0,
			p_hits: float = 0.0, p_marks: Array = [], p_hit_at: Array[float] = [], p_status: String = "",
			p_touch: bool = false, p_notices_bottom: float = 0.0) -> void:
		time = p_time
		interval = p_interval
		count_in = p_count_in
		need = p_need
		hits = p_hits
		marks = p_marks
		hit_at = p_hit_at
		status = p_status
		touch = p_touch
		notices_bottom = p_notices_bottom


## The hint under the track: by touch, by keys.
const RHYTHM_HINT: Dictionary = {"touch": "TAP ON THE BEAT", "keys": "SPACE ON THE BEAT"}

## The hit frame pulses this close to a beat (s).
const _PULSE: float = 0.08
## A cue fades in over its first px down the track.
const _CUE_FADE: float = 12
## The banners shown at once, at most (each lives STORY.RHYTHM.BANNER.LIFE s, a beat apart).
const _BANNER_POOL: int = 4


## The score as it reads: struck of all, and the beats a win needs.
static func rhythm_score(hits: float, beats: float, need: float) -> String:
	return "%s/%s  NEED %s" % [JsJson.number_text(hits), JsJson.number_text(beats), JsJson.number_text(need)]


var bg: SvGraphics = SvGraphics.new()
var lane: SvGraphics = SvGraphics.new()
var title: PixelText
var status: PixelText = PixelText.new("", {"color": C.white, "shadow": "#000000", "align": "center"}).set_origin(0.5)
var score: PixelText = PixelText.new("", {"color": C.yellow, "shadow": "#000000"}).set_origin(0.5, 0)
var hint: PixelText = PixelText.new("", {"color": C.cyan, "shadow": "#000000"}).set_origin(0.5)
var cues: Array[PixelText] = []
var banners: Array[Sprite2D] = []
var lay: Sideways.RhythmLayout = Sideways.rhythm_upright(216, 400)
## The score is drawn in the colour of a win (enough beats struck).
var _score_won: bool = false
## Zampanò on the board (null until the game sets him: set_figure).
var figure: BeatFigure = null


## `cue`: the word on each cue (RAISE, ROW).
func _init(p_title: String, beats: float, cue: String) -> void:
	title = PixelText.new(p_title, {"color": C.yellow, "outline": "#120818", "glow": "self", "glow_alpha": 0.3,
		"align": "center"}).set_origin(0.5, 0)
	var k: int = 0
	while float(k) < beats:
		cues.append(PixelText.new(cue, {"color": C.white, "outline": "#000000"}).set_origin(0.5))
		k += 1
	for b: int in _BANNER_POOL:
		var s: Sprite2D = Sprite2D.new()
		s.centered = false
		s.texture = Textures.textures.get_tex(Manifest.sprite_name("banner", JsMath.shr(b, 1) % 2)).texture
		# Placed by its top-left corner, as the layout's zones are, not by the world prop's foot (its texture's anchor).
		s.offset = Vector2.ZERO
		s.visible = false
		banners.append(s)
	add_child(bg)
	add_child(lane)
	for banner: Sprite2D in banners:
		add_child(banner)
	for cue_text: PixelText in cues:
		add_child(cue_text)
	add_child(title)
	add_child(score)
	add_child(status)
	add_child(hint)


## Zampanò on the board, dressed as `skin`, marching or rowing (RhythmGame.start).
func set_figure(skin: String, pose: String) -> void:
	if figure != null:
		var parent: Node = figure.get_parent()
		if parent != null:
			parent.remove_child(figure)
		figure.queue_free()
	figure = BeatFigure.new(skin, pose)
	# Over the veil, the box and the lane; under the banners, the cues and the texts.
	add_child(figure)
	move_child(figure, 2)
	figure.position = Vector2(lay.figure_x, lay.figure_y)


## Places everything for a `w` x `h` screen (the track, the box and the texts; the moving parts are drawn by paint).
func layout(w: float, h: float) -> void:
	var L: Sideways.RhythmLayout = Sideways.rhythm_sideways(w, h) if Display.is_landscape(w, h) \
		else Sideways.rhythm_upright(w, h)
	lay = L
	if figure != null:
		figure.position = Vector2(L.figure_x, L.figure_y)
	bg.clear().rect(0, 0, w, h).fill(0x000000, 0.35)
	Retro.retro_box(bg, L.box.x, L.box.y, L.box.w, L.box.h, C.red, C.yellow, 0.6)
	var cx: float = JsMath.round(w / 2.0)
	title.position = Vector2(cx, L.title_y)
	score.position = Vector2(cx, L.score_y)
	status.position = Vector2(cx, L.status_y)
	status.set_style({"max_width": L.status_w})
	hint.position = Vector2(cx, L.hint_y)


## The TS's `draw(f)`.
func paint(f: RhythmFrame) -> void:
	var L: Sideways.RhythmLayout = lay
	var g: SvGraphics = lane
	g.clear()
	var y: float = L.hit_y
	var x: float = L.hit_x
	if L.dy != 0.0 and not is_nan(L.dy):
		# Upright: the hit line across the box from right of Zampanò, the rails up the track.
		g.rect(L.line_x0, y - 1, L.box.x + L.box.w - 4 - L.line_x0, 2).fill(ColorUtil.hex(C.yellow))
		var far: float = y - L.track - 4
		for rx: float in [x - Sideways.RHYTHM_RAIL, x + Sideways.RHYTHM_RAIL]:
			g.rect(rx, far, 1, JsMath.max(0.0, y - Sideways.RHYTHM_FRAME_HALF - 2 - far)).fill(ColorUtil.hex(C.yellow), 0.3)
	else:
		# Sideways: the track along the box from the frame to where the cues come in, the bar at the frame.
		g.rect(x + Sideways.RHYTHM_FRAME_HALF, y + 10, L.track + Sideways.RHYTHM_CUE_HALF - Sideways.RHYTHM_FRAME_HALF, 1) \
			.fill(ColorUtil.hex(C.yellow), 0.4)
		g.rect(x - 1, y - 18, 2, 36).fill(ColorUtil.hex(C.yellow))
	# The frame pulses on the beats, the count-in's too.
	var near: float = JsMath.round(f.time / f.interval)
	var on_beat: bool = near >= -f.count_in and near < float(f.marks.size()) \
		and absf(f.time - near * f.interval) < _PULSE
	var pulse: float = Sideways.RHYTHM_FRAME_HALF - 12 if on_beat else 0.0
	Retro.frame_rect(g, x - 12 - pulse, y - 12 - pulse, 24 + pulse * 2, 24 + pulse * 2, ColorUtil.hex(C.red))
	# The cues still to judge, down the track.
	var speed: float = Config.STORY.RHYTHM.CUE_SPEED
	for k: int in cues.size():
		var t: PixelText = cues[k]
		var d: float = (k * f.interval - f.time) * speed
		# (A beat with no mark entry is the TS's `undefined !== null`: not shown.)
		t.visible = k < f.marks.size() and f.marks[k] == null and d <= L.track
		if not t.visible:
			continue
		t.modulate.a = JsMath.min(1.0, (L.track - d) / _CUE_FADE)
		t.position = Vector2(JsMath.round(x + L.dx * d), JsMath.round(y + L.dy * d))
	hint.set_text(RHYTHM_HINT["touch"] if f.touch else RHYTHM_HINT["keys"])
	score.set_text(RhythmView.rhythm_score(f.hits, float(f.marks.size()), f.need))
	var won: bool = f.hits >= f.need
	if won != _score_won:
		_score_won = won
		score.set_style({"color": C.green if won else C.yellow})
	status.set_text(f.status)
	title.visible = Sideways.rhythm_title_clear(L, f.notices_bottom)
	if figure != null:
		figure.paint(f.time, f.hit_at[f.hit_at.size() - 1] if not f.hit_at.is_empty() else -INF, f.hits)
	_draw_banners(f)


## The banners of the last beats struck: each where its beat put it, fallen a little, fading, never below the floor.
func _draw_banners(f: RhythmFrame) -> void:
	var L: Sideways.RhythmLayout = lay
	var life: float = Config.STORY.RHYTHM.BANNER.LIFE
	var fall: float = Config.STORY.RHYTHM.BANNER.FALL
	for banner: Sprite2D in banners:
		banner.visible = false
	for i: int in range(maxi(0, f.hit_at.size() - _BANNER_POOL), f.hit_at.size()):
		var age: float = f.time - f.hit_at[i]
		if age < 0.0 or age >= life:
			continue
		var s: Sprite2D = banners[i % _BANNER_POOL]
		var zone: Sideways.Column = L.tear_zones[i % 2]
		var top: float = L.tear_top + JsMath.rem(float(i * 53), L.tear_band + 1)
		s.visible = true
		s.modulate.a = 1 - age / life
		s.position = Vector2(zone.x + JsMath.rem(float(i * 37), JsMath.max(0.0, zone.w) + 1),
			JsMath.round(JsMath.min(top + age * fall, L.tear_floor - Sideways.RHYTHM_BANNER.H)))
