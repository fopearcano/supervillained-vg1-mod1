## Port of src/ui/screens/supervillainedScene.ts
## The end of a level: "You've been supervillained" snaps in all at once over the frozen level
## (oversized, a white flash, a shake, a bark), a burst of sparkle and star sprites flies out of
## it, then `on_done` shows the level's final info (after SV.HOLD seconds, or a tap).
##
## Godot: the module's `SnapSparks` and `Spark` are the inner classes `SupervillainedScene.SnapSparks` and
## `SupervillainedScene.Spark`; `SV` is `Config.SUPERVILLAINED`. The sprites are Sprite2Ds with PIXI's anchor 0.5
## (offset minus half the texture); a PIXI `tint` is `self_modulate`, `alpha` is `modulate.a`. What the TS reads back
## from a sprite (a spark's `x`, `y`, `rotation`; the logo's texture size) is kept as the doubles set (a node's values
## are float32): `Spark.x`, `y`, `rot`, and `_logo_tex`.
## - The art: TitleArt.load_title_art() is synchronous here: the constructor takes it, and the layout the TS's `.then`
##   runs is the push's resize's own (SceneManager.push resizes before anything else runs). The TS's promise is settled
##   by the boot, but its `.then` still runs as a microtask, once the JS task that pushed the scene is over: after the
##   frame's steps and render (the game's loop), or after the whole batch (`__sv.step(n)`, a trace's batch). Until then
##   the TS's updates find `art` undefined and return at once (no time, no draw, no input read); here the snap starts at
##   the scene's first update. At the game's one step a frame the two agree; a frame of several steps, or an
##   automation batch that pushes the scene, starts the TS's snap that many steps later (godot/CLAUDE.md, "a TS load
##   landing at a batch's end": recorded where a trace crosses it). `art` null is the TS's null (the picture is
##   missing: straight to the info); the TS's undefined (not loaded yet) cannot happen.
## - The halo: PIXI draws `glow` through `glowBlur` (`glow.filters = [glowBlur]`); here the halo sprite is under the
##   source of a BlurFilter.Chain (`glow_chain`, at the halo's place in the stage) whose frame is centred on the stage's
##   origin and holds the halo at its largest visible size ((1 + SV.BOUNCE) * SV.GLOW_SCALE times the logo: the
##   bounce's bound) plus the blur's padding on every side, as PIXI's filter frame holds the halo's bounds plus the
##   padding. Only during the snap (t < SV.SNAP_TIME) is the halo larger (up to SV.SNAP_FROM times), and then its alpha
##   is 0: nothing of it shows either way. PIXI clips the frame to the screen first; the padding being the blur's
##   reach, what shows on the screen is the same. The source snaps transforms and vertices to whole pixels as the
##   logical view does (PIXI's roundPixels applies inside a filter's texture too).
## Renamed (GDScript names): the private `onDone`, `glowBlur`, `cy`, `time`, `finished`, `layout`, `snap`, `finish` are
## `_on_done`, `glow_blur`, `_cy`, `_time`, `_finished`, `_layout`, `_snap`, `_finish`; `dim`, `flash`, `stage`, `logo`,
## `glow`, `sparks`, `art`, `w`, `h` and SnapSparks' `sparks` (private in the TS) are readable (tests and screenshots
## read them); `glow_chain` and `_frame_halo` are new (the halo's blur as nodes).
class_name SupervillainedScene
extends SvScene

const SV := Config.SUPERVILLAINED

const SPARK_TINTS: Array[int] = [0xffffff, 0xd4ff3a, 0xffe23a, 0xff4fd8, 0x3ff0ff]


## A PIXI tint (0xRRGGBB) as a Godot colour.
static func _tint(c: int) -> Color:
	return Color.hex((c << 8) | 0xff)


## A Sprite2D showing `tex` with PIXI's anchor 0.5 (the TS `s.anchor.set(0.5)`); an empty texture draws nothing.
static func _centre(s: Sprite2D, tex: Texture2D) -> void:
	s.centered = false
	s.texture = tex
	if tex != null:
		s.offset = Vector2(-0.5 * tex.get_width(), -0.5 * tex.get_height())


## One spark (the TS interface `Spark`; its sprite's `x`, `y`, `rotation` kept here as doubles).
class Spark:
	extends RefCounted
	var s: Sprite2D
	var vx: float
	var vy: float
	var age: float
	var life: float
	var spin: float
	var x: float
	var y: float
	var rot: float = 0.0


## The burst of sparkle and star sprites flying out of the snapped logo. It stays at (0, 0) in the
## logo's stage, between the halo and the logo; the newest spark goes first (behind the others).
class SnapSparks:
	extends Node2D

	var sparks: Array[Spark] = []

	## SV.SPARKS sprites from the logo's edge outward (`half_w`, `half_h`: half the logo's size).
	func burst(half_w: float, half_h: float) -> void:
		var rnd: Callable = func(r: Array[float]) -> float: return r[0] + SvRandom.random() * (r[1] - r[0])
		for i: int in int(SV.SPARKS):
			var star: bool = i % 3 == 0
			var tex: Textures.Tex = Textures.textures.get_tex(
				Manifest.sprite_name("star", i % 3) if star else Manifest.sprite_name("sparkle"))
			var sp: Sprite2D = Sprite2D.new()
			sp.centered = false
			sp.texture = tex.texture
			sp.offset = Vector2(-0.5 * tex.width(), -0.5 * tex.height())
			sp.self_modulate = SupervillainedScene._tint(0xffffff if star else SPARK_TINTS[i % SPARK_TINTS.size()])
			var ang: float = (float(i) / SV.SPARKS) * PI * 2 + SvRandom.random() * 0.4
			var k: Spark = Spark.new()
			k.s = sp
			# From the logo's edge outward.
			k.x = JsMath.cos(ang) * half_w * 0.8
			k.y = JsMath.sin(ang) * half_h * 0.8
			sp.position = Vector2(k.x, k.y)
			var v: float = rnd.call(SV.SPARK_SPEED)
			k.vx = JsMath.cos(ang) * v
			k.vy = JsMath.sin(ang) * v - 40
			k.age = 0.0
			k.life = rnd.call(SV.SPARK_LIFE)
			k.spin = (SvRandom.random() * 2 - 1) * 6
			sparks.push_back(k)
			# The newest at the back: behind the logo, in front of its halo.
			add_child(sp)
			move_child(sp, 0)

	## They fly, spin, fall and fade out.
	func update(dt: float) -> void:
		for k: Spark in sparks:
			k.age += dt
			k.vy += SV.SPARK_GRAVITY * dt
			k.x += k.vx * dt
			k.y += k.vy * dt
			k.rot += k.spin * dt
			k.s.position = Vector2(k.x, k.y)
			k.s.rotation = k.rot
			var left: float = 1 - k.age / k.life
			k.s.modulate.a = JsMath.max(0, JsMath.min(1, left * 2))
			k.s.visible = left > 0


var dim: SvGraphics = SvGraphics.new()
var flash: SvGraphics = SvGraphics.new()
var stage: Node2D = Node2D.new()
var logo: Sprite2D = Sprite2D.new()
var glow: Sprite2D = Sprite2D.new()
## The halo's blur (destroyed in exit).
var glow_blur: BlurFilter
## The halo drawn through it (its passes as nodes).
var glow_chain: BlurFilter.Chain
var sparks: SnapSparks = SnapSparks.new()
var art: TitleArt = null
var w: float = 216
var h: float = 400
## The logo's centre y (unrounded): SV.Y of the height, low held sideways.
var _cy: float = 0.0
## Seconds since the snap (it starts once the picture is ready).
var _time: float = -1.0
var _finished: bool = false
## The logo's texture (null: none yet, PIXI's 1 x 1 EMPTY).
var _logo_tex: Texture2D = null
var game: Game
var _on_done: Callable


func _init(p_game: Game, on_done: Callable) -> void:
	kind = "SupervillainedScene"
	pauses_below = true
	root = Node2D.new()
	game = p_game
	_on_done = on_done
	logo.centered = false
	glow.centered = false
	# A pale halo (normal blending: an additive glow vanishes on bright backgrounds).
	glow.self_modulate = SupervillainedScene._tint(0xfff3a0)
	glow_blur = BlurFilter.new(SV.GLOW_BLUR, 3)
	glow_chain = BlurFilter.Chain.new(glow_blur, 2, 2)
	glow_chain.source.snap_2d_transforms_to_pixel = true
	glow_chain.source.snap_2d_vertices_to_pixel = true
	glow_chain.source.add_child(glow)
	stage.add_child(glow_chain)
	stage.add_child(sparks)
	stage.add_child(logo)
	root.add_child(dim)
	root.add_child(stage)
	root.add_child(flash)
	stage.visible = false
	art = TitleArt.load_title_art()


func resize(width: float, height: float) -> void:
	w = width
	h = height
	dim.clear().rect(0, 0, width, height).fill(0x000000, SV.DIM)
	flash.clear().rect(0, 0, width, height).fill(0xffffff)
	flash.modulate.a = 0.0
	_layout()


func _layout() -> void:
	if art == null:
		return
	var a: Texture2D = art.logo
	var sideways: bool = Display.is_landscape(w, h)
	var max_h: float = SV.LANDSCAPE_MAX_HEIGHT if sideways else SV.MAX_HEIGHT
	var width: float = JsMath.max(40, JsMath.min(JsMath.round(w * SV.WIDTH),
		floorf((h * max_h * float(a.get_width())) / float(a.get_height()))))
	var tex: Texture2D = TitleArt.title_texture(a, width)
	_logo_tex = tex
	SupervillainedScene._centre(logo, tex)
	SupervillainedScene._centre(glow, tex)
	_frame_halo(tex)
	# Sideways low, under him: the short view's middle is where he stands.
	_cy = h - SV.LANDSCAPE_BOTTOM - tex.get_height() / 2.0 if sideways else h * SV.Y
	stage.position = Vector2(JsMath.round(w / 2), JsMath.round(_cy))


## The halo's blur frame for the logo `tex` (Godot only: see the header): centred on the stage's origin, the halo in
## its middle.
func _frame_halo(tex: Texture2D) -> void:
	var reach: float = (1 + SV.BOUNCE) * SV.GLOW_SCALE
	var fw: int = 2 * int(ceilf(tex.get_width() * reach / 2 + glow_blur.padding))
	var fh: int = 2 * int(ceilf(tex.get_height() * reach / 2 + glow_blur.padding))
	glow_chain.resize(fw, fh)
	glow_chain.position = Vector2(-fw / 2.0, -fh / 2.0)
	glow.position = Vector2(fw / 2.0, fh / 2.0)


func update(dt: float) -> void:
	var input: SvInput = game.input
	if art == null:
		# The picture is missing: straight to the info.
		_finish()
		return
	if _time < 0:
		_snap()
	_time += dt
	var t: float = _time

	# The snap: from SNAP_FROM times the size down to it, then a decaying thump.
	var s: float
	if t < SV.SNAP_TIME:
		var p: float = t / SV.SNAP_TIME
		s = SV.SNAP_FROM + (1 - SV.SNAP_FROM) * (1 - JsMath.pow(1 - p, 3))
	else:
		var u: float = t - SV.SNAP_TIME
		s = 1 + SV.BOUNCE * JsMath.exp(-SV.BOUNCE_DECAY * u) * JsMath.sin(SV.BOUNCE_FREQ * u)
	logo.scale = Vector2(s, s)
	glow.scale = Vector2(s * SV.GLOW_SCALE, s * SV.GLOW_SCALE)
	var ga: float = SV.GLOW_ALPHA[0]
	var gb: float = SV.GLOW_ALPHA[1]
	glow.modulate.a = 0.0 if t < SV.SNAP_TIME else ga + (gb - ga) * (0.5 + 0.5 * JsMath.sin(t * SV.GLOW_SPEED))
	var shake: float = SV.SHAKE * (1 - t / SV.SHAKE_TIME) if t < SV.SHAKE_TIME else 0.0
	# x's draw, then y's.
	var sx: float = JsMath.round(w / 2 + (SvRandom.random() * 2 - 1) * shake)
	var sy: float = JsMath.round(_cy + (SvRandom.random() * 2 - 1) * shake)
	stage.position = Vector2(sx, sy)
	flash.modulate.a = JsMath.max(0, 1 - t / SV.FLASH_TIME) * 0.9

	sparks.update(dt)

	var taps: bool = input.consume_taps().size() > 0 or input.consume_continue()
	if t >= SV.HOLD or (taps and t >= SV.SKIP_AFTER):
		_finish()


## The moment it appears: sounds, the burst of sprites.
func _snap() -> void:
	_time = 0.0
	stage.visible = true
	game.audio.play("glitch")
	game.audio.play("bark")
	game.audio.play("star", {"rate": 1.5})
	var half_w: float = (float(_logo_tex.get_width()) if _logo_tex != null else 1.0) / 2
	var half_h: float = (float(_logo_tex.get_height()) if _logo_tex != null else 1.0) / 2
	sparks.burst(half_w, half_h)


func _finish() -> void:
	if _finished:
		return
	_finished = true
	_on_done.call()


## Off the stack: the halo's blur and its passes go with it (PIXI leaves a container's filters alone when it is
## destroyed; here the chain's nodes go with the root, and the filter lets go of its materials).
func exit() -> void:
	BlurFilter.destroy_blur(glow_blur)
