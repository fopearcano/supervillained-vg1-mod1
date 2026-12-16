## Port of src/ui/effects/discoLights.ts
## The title's disco lights: the beat they follow (`follow_beat`, `beat_at`), how bright everything is on it
## (`light_levels`), the beam's lamp and line (`beam_at`), all pure (godot/tests/unit/test_disco_lights.gd), and the
## lights themselves (DiscoLights: a veil, one beam, mirror-ball specks and the beat's flash over the title's backdrop).
##
## The module's functions are statics of the class; its interfaces `LightLevels` and `Beam` are inner classes (snake
## case members: `inBar` is `in_bar`), the private `Speck` too. The class is a Node2D (the TS "extends Container") that
## is its own root; its four Graphics are SvGraphics, the three the TS blends with 'add' drawing through one
## CanvasItemMaterial in BLEND_MODE_ADD (PIXI's 'add' is ONE, ONE on premultiplied colours; Godot's ADD is SRC_ALPHA,
## ONE on straight ones: the same colour over the opaque logical view). Renamed (GDScript names): `followBeat`,
## `beatAt`, `lightLevels`, `beamAt`, `drawBeams`, `drawSpecks`, `drawFlash` are `follow_beat`, `beat_at`,
## `light_levels`, `beam_at`, `_draw_beams`, `_draw_specks`, `_draw_flash`; the private `veil`, `beams`, `specks`,
## `flash`, `dots`, `w`, `h`, `time`, `beatPos` are `_veil`, `_beams`, `_specks`, `_flash`, `_dots`, `_w`, `_h`,
## `_time`, `_beat_pos`. `update`'s `musicSeconds` (a number or null) is a Variant; `follow_beat`'s `target` too.
class_name DiscoLights
extends Node2D

const D := Config.TITLE.DISCO


## The beat the lights follow, in beats (the integer part counts beats): eased toward the music's
## own position when it plays (`target`), a steady clock at the same tempo when it does not (before
## the first tap, or with the music off). A gap of more than SNAP_BEATS (the track looped, or the
## music just started) snaps; smaller ones ease in, so the element's coarse clock does not jitter
## the lights. Pure (tested).
static func follow_beat(current: float, target: Variant, dt: float, bpm: float = D.BPM) -> float:
	var next: float = current + (dt * bpm) / 60
	if target == null:
		return next
	var t: float = target
	var gap: float = t - next
	return t if absf(gap) > D.SNAP_BEATS else next + gap * D.EASE


## The music's position (seconds into the title track) as a beat.
static func beat_at(seconds: float) -> float:
	return ((seconds - D.FIRST_BEAT) * D.BPM) / 60


## How bright everything is at a beat position (the TS interface `LightLevels`).
class LightLevels:
	extends RefCounted
	## Index of the current beat, and its place in the bar (0 = downbeat).
	var beat: float
	var in_bar: float
	## Alpha of the beams, of the coloured wash, of the white strobe (0 between flashes).
	var beam: float
	var wash: float
	var strobe: float
	## The colour of this beat (an index into TITLE.DISCO.COLORS).
	var color: float

	func _init(p_beat: float, p_in_bar: float, p_beam: float, p_wash: float, p_strobe: float, p_color: float) -> void:
		beat = p_beat
		in_bar = p_in_bar
		beam = p_beam
		wash = p_wash
		strobe = p_strobe
		color = p_color


## How bright everything is at a beat position: every beat the beams kick and a coloured wash
## flashes; the first beat of each bar is a white strobe instead of the wash. Pure (tested: never
## more than 3 flashes a second).
static func light_levels(beat_pos: float, bpm: float = D.BPM) -> LightLevels:
	var beat: float = floorf(beat_pos)
	var since_beat: float = ((beat_pos - beat) * 60) / bpm
	var in_bar: float = JsMath.rem(JsMath.rem(beat, 4) + 4, 4)
	var pulse: float = JsMath.exp(-since_beat * D.PULSE_DECAY)
	var downbeat: bool = in_bar == 0.0
	var n: float = D.COLORS.size()
	return LightLevels.new(
		beat,
		in_bar,
		D.BEAM_ALPHA + D.BEAM_PULSE * pulse,
		0.0 if downbeat else D.WASH_ALPHA * pulse,
		D.STROBE_ALPHA * JsMath.exp(-since_beat * D.STROBE_DECAY) if downbeat else 0.0,
		JsMath.rem(JsMath.rem(beat, n) + n, n),
	)


## A beam's lamp (above the screen) and the direction of its centre line (rad, PI/2 = straight down): the TS interface
## `Beam`.
class Beam:
	extends RefCounted
	var x0: float
	var y0: float
	var angle: float

	func _init(p_x0: float, p_y0: float, p_angle: float) -> void:
		x0 = p_x0
		y0 = p_y0
		angle = p_angle


## Beam `i` (crossing the top edge at `fx` of the width) at a beat position, in a w x h view:
## it turns every BEAM_SWEEP_BEATS beats (were there several, neighbours would sweep against each
## other); at rest a beam leans toward the middle, so it stays on the screen. The
## lamp sits BEAM_ORIGIN view heights above the top edge, on the line through (fx * w, 0), so the
## sweep on the screen is the same wherever the lamp hangs. Pure (tested).
static func beam_at(fx: float, i: int, beat_pos: float, w: float, h: float) -> Beam:
	var phase: float = (beat_pos / D.BEAM_SWEEP_BEATS) * PI * 2 + (PI if i % 2 != 0 else 0.0) + i * 0.7
	var angle: float = PI / 2 + JsMath.sin(phase) * D.BEAM_SWEEP + (fx - 0.5) * 0.6
	var rise: float = h * D.BEAM_ORIGIN
	return Beam.new(w * fx - (JsMath.cos(angle) / JsMath.sin(angle)) * rise, -rise, angle)


## A mirror-ball speck (the TS's private interface `Speck`).
class Speck:
	extends RefCounted
	var x: float
	var y: float
	var size: float
	var phase: float

	func _init(p_x: float, p_y: float, p_size: float, p_phase: float) -> void:
		x = p_x
		y = p_y
		size = p_size
		phase = p_phase


## It is its own root (callers read `.root`).
var root: DiscoLights:
	get:
		return self
## The darker room (normal blend), under the additive light.
var _veil: SvGraphics = SvGraphics.new()
var _beams: SvGraphics = SvGraphics.new()
var _specks: SvGraphics = SvGraphics.new()
var _flash: SvGraphics = SvGraphics.new()
var _dots: Array[Speck] = []
var _w: float = 216
var _h: float = 400
var _time: float = 0.0
var _beat_pos: float = 0.0


func _init() -> void:
	# PIXI's blendMode = 'add' (one material for the three).
	var add: CanvasItemMaterial = CanvasItemMaterial.new()
	add.blend_mode = CanvasItemMaterial.BLEND_MODE_ADD
	for g: SvGraphics in [_beams, _specks, _flash]:
		g.material = add
	root.add_child(_veil)
	root.add_child(_beams)
	root.add_child(_specks)
	root.add_child(_flash)
	# The same specks every time (a seeded scatter, not Math.random).
	var rng: Rng = Rng.new(0xd15c0)
	for k: int in int(D.SPECKS):
		var x: float = rng.next()
		var y: float = 0.06 + rng.next() * 0.9
		var size: float = 2.0 if rng.next() < 0.3 else 1.0
		_dots.push_back(Speck.new(x, y, size, rng.next() * PI * 2))


func resize(w: float, h: float) -> void:
	_w = w
	_h = h


## `music_seconds`: the title track's position when it plays (AudioEngine.music_position), else null.
func update(dt: float, music_seconds: Variant) -> void:
	_time += dt
	_beat_pos = DiscoLights.follow_beat(_beat_pos, null if music_seconds == null else DiscoLights.beat_at(music_seconds), dt)
	var fade: float = JsMath.min(1, _time / D.FADE_IN)
	var lv: LightLevels = DiscoLights.light_levels(_beat_pos)
	_veil.clear().rect(0, 0, _w, _h).fill(0x000000, D.DARKEN * fade)
	_draw_beams(lv, fade)
	_draw_specks(lv, fade)
	_draw_flash(lv, fade)


## The light cone from its lamp above the screen, sweeping on the beat, two tones (a brighter core).
func _draw_beams(lv: LightLevels, fade: float) -> void:
	var g: SvGraphics = _beams.clear()
	var w: float = _w
	var h: float = _h
	# Long enough to pass the bottom edge from the lamp, even leaning.
	var length: float = h * (1 + D.BEAM_ORIGIN) * 1.6
	# The TS's [[BEAM_SPREAD, 1], [BEAM_SPREAD * 0.4, 0.9]]: [spread, share] pairs.
	var spreads: PackedFloat64Array = PackedFloat64Array([D.BEAM_SPREAD, D.BEAM_SPREAD * 0.4])
	var shares: PackedFloat64Array = PackedFloat64Array([1.0, 0.9])
	for i: int in D.BEAM_X.size():
		var fx: float = D.BEAM_X[i]
		var beam: Beam = DiscoLights.beam_at(fx, i, _beat_pos, w, h)
		var x0: float = beam.x0
		var y0: float = beam.y0
		var angle: float = beam.angle
		var color: float = ColorUtil.hex(D.COLORS[int(JsMath.rem(lv.color + i * 2, D.COLORS.size()))])
		for k: int in spreads.size():
			var spread: float = spreads[k]
			var share: float = shares[k]
			var a: float = JsMath.max(0, lv.beam * share * fade)
			g.poly(PackedFloat64Array([
				x0, y0,
				x0 + JsMath.cos(angle - spread) * length, y0 + JsMath.sin(angle - spread) * length,
				x0 + JsMath.cos(angle + spread) * length, y0 + JsMath.sin(angle + spread) * length,
			])).fill(color, a)


## Mirror-ball specks: small squares drifting sideways, twinkling, brighter on the beat.
func _draw_specks(lv: LightLevels, fade: float) -> void:
	var g: SvGraphics = _specks.clear()
	var w: float = _w
	var h: float = _h
	var drift: float = _beat_pos * D.SPECK_DRIFT
	for d: Speck in _dots:
		var x: float = JsMath.round(JsMath.rem(JsMath.rem(d.x * (w + 20) + drift, w + 20) + (w + 20), w + 20)) - 10
		var y: float = JsMath.round(d.y * h)
		var twinkle: float = 0.45 + 0.35 * JsMath.sin(_time * 5 + d.phase) + 0.4 * (lv.beam - D.BEAM_ALPHA) / D.BEAM_PULSE
		g.rect(x, y, d.size, d.size).fill(0xffffff, JsMath.max(0, JsMath.min(1, twinkle)) * 0.7 * fade)


## The beat's flash: a coloured wash, or on the bar's first beat a short white strobe.
func _draw_flash(lv: LightLevels, fade: float) -> void:
	var g: SvGraphics = _flash.clear()
	if lv.strobe > 0.005:
		g.rect(0, 0, _w, _h).fill(0xffffff, lv.strobe * fade)
	elif lv.wash > 0.005:
		g.rect(0, 0, _w, _h).fill(ColorUtil.hex(D.COLORS[int(lv.color)]), lv.wash * fade)
