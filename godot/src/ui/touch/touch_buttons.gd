## Port of src/ui/touch/touchButtons.ts
## The touch controls' pieces: the floating joystick and the round buttons (PEE, the action button, RUN, the switcher),
## drawn into SvGraphics (godot/src/port/sv_graphics.gd, PIXI's Graphics).
##
## The module's classes Joystick and TouchButton are the inner classes `TouchButtons.Joystick` and
## `TouchButtons.TouchButton` (Node2D: the TS "extends Container"), the interface StickRunCue is
## `TouchButtons.StickRunCue`; the type TouchButtonKind is a String ("pee", "action", "run", "switch"), ActionMode too
## ("scene", "bark", "sword", "shield"). Renamed (GDScript names): Joystick's `draw` is `paint` (CanvasItem has a `draw`
## signal); TouchButton's `drawRing`, `setCaption`, `setCaptionColor`, `showIcon`, `drawModeIcon`, `placeDrops`,
## `setDrops`, `drawEnergy`, `drawRegen`, `drawSwitcher` are `draw_ring`, `set_caption`, `set_caption_color`,
## `show_icon`, `draw_mode_icon`, `place_drops`, `set_drops` (its `max` is `max_count`: GDScript's `max`), `draw_energy`,
## `draw_regen`, `draw_switcher`; the private `joy`, `ring`, `icon`, `modeIcon`, `caption`, `regen`, `energyRing`,
## `drops` are `_joy`, `_ring`, `_icon`, `_mode_icon`, `_caption`, `_regen`, `_energy_ring`, `_drops`; StickRunCue's
## `canRun` is `can_run`; the module's `DROP_GAP`, `DROP_ARC`, `drawChevrons`, `drawSwap`, `drawSword`, `drawShield`,
## `drawButton` are the statics `_DROP_GAP`, `_DROP_ARC`, `_draw_chevrons`, `_draw_swap`, `_draw_sword`, `_draw_shield`,
## `_draw_button`. Joystick.draw's `len` is `length` (GDScript's `len`). A PIXI `new Sprite(texture)` is `_sprite(tex)`
## (Sprite2D, its default anchor at the origin); a texture changed keeps the first one's anchor as a fraction, as PIXI's
## sprite does (`_retexture`).
class_name TouchButtons
extends RefCounted

## The PEE button's droplets: their centres on an arc DROP_GAP px outside the button's radius (so
## they clear its regen arc), from level with its centre on the joystick's side round to DROP_ARC
## half-turns past it, just over its top. That quarter turn holds 5 droplets a few pixels apart
## and keeps clear of RUN above and BARK beside the button (tests/touchControls.test.ts).
const _DROP_GAP: float = 8.0
const _DROP_ARC: float = 0.52

## What the joystick shows when a full push runs (CONTROLS > RUN: PUSH STICK, where running is
## allowed): the energy left (0..1), whether he can run now (false while tired), and whether the
## push runs him now.
class StickRunCue extends RefCounted:
	var energy: float
	var can_run: bool
	var running: bool

	func _init(p_energy: float, p_can_run: bool, p_running: bool) -> void:
		energy = p_energy
		can_run = p_can_run
		running = p_running

## The floating virtual joystick: its base and its knob, cleared and redrawn every frame (drawn
## only while a thumb holds it). With PUSH STICK, the RUN button's energy ring goes around the
## base and the knob turns green while the push runs. One Graphics; it stays at 0, 0.
class Joystick extends Node2D:
	var _joy: SvGraphics = SvGraphics.new()

	func _init() -> void:
		add_child(_joy)

	## `ghost`: where the resting joystick shows while no thumb is down (null: not shown). It is only
	## drawn, never hit: the pointer routing knows nothing of it.
	func paint(j: InputTypes.JoystickState, run: StickRunCue = null, ghost: SvProjection.Vec2 = null) -> void:
		_joy.clear()
		if not j.active and ghost != null:
			var R: float = Config.INPUT.JOYSTICK_RADIUS
			var a: float = Config.INPUT.GHOST_JOYSTICK.ALPHA
			var gx: float = JsMath.round(ghost.x)
			var gy: float = JsMath.round(ghost.y)
			_joy.circle(gx, gy, R).fill(0x000000, 0.18 * a).stroke(1, 0xffe23a, 0.8 * a)
			_joy.circle(gx, gy, 8).fill(0x3ff0ff, 0.55 * a).stroke(1, 0xffffff, 0.9 * a)
		if j.active:
			var R: float = Config.INPUT.JOYSTICK_RADIUS
			var bx: float = JsMath.round(j.base_x)
			var by: float = JsMath.round(j.base_y)
			_joy.circle(bx, by, R).fill(0x000000, 0.18).stroke(1, 0xffe23a, 0.8)
			_joy.circle(bx, by, R - 3.0).stroke(1, 0xff3b3b, 0.5)
			# Energy, as around RUN: full circle = full energy; orange while tired (recovering).
			if run != null and run.energy > 0.005:
				# From the ring's top: without a move there, the arc would join it with a line from the
				# pen's last point (a stray stroke across the screen).
				_joy.move_to(bx, by - (R + 2.0))
				_joy.arc(bx, by, R + 2.0, -PI / 2.0, -PI / 2.0 + PI * 2.0 * JsMath.min(1.0, run.energy)).stroke(2,
					0x4dff5a if run.can_run else 0xff9a1f, 0.9)
			var dx: float = j.knob_x - j.base_x
			var dy: float = j.knob_y - j.base_y
			var length: float = JsMath.hypot(dx, dy)
			var k: float = R / length if length > R else 1.0
			(_joy
				.circle(JsMath.round(j.base_x + dx * k), JsMath.round(j.base_y + dy * k), 8)
				.fill(0x4dff5a if run != null and run.running else 0x3ff0ff, 0.55)
				.stroke(1, 0xffffff, 0.9))

## Which round button: PEE, the action button (BARK, the scene's action, SWORD, SHIELD), RUN or the mode switcher. (The
## TS type TouchButtonKind: a String, "pee", "action", "run" or "switch".)

## One round touch button, placed at its button's centre by TouchControls. Its ring comes first,
## then what its kind shows:
## - PEE: [ring, icon, caption, regen arc, a charge droplet for each of BLADDER.MAX_CHARGES];
## - the action button: [ring, icon, mode icon (sword or shield), caption];
## - RUN: [ring, icon (the new art's, or drawn chevrons), caption, energy ring];
## - the switcher: [ring] (its arrows and dots are painted on the ring).
class TouchButton extends Node2D:
	## The round button (drawButton); the switcher's arrows and dots are painted on it too.
	var _ring: SvGraphics = SvGraphics.new()
	var _icon: Node2D = null
	## The action button: the SWORD or SHIELD mode's icon.
	var _mode_icon: SvGraphics = null
	## The button's word: PEE, the action (BARK, LOOK, SWORD...), RUN.
	var _caption: PixelText = null
	## PEE: the arc of the charge that regenerates.
	var _regen: SvGraphics = null
	## RUN: full circle = full energy.
	var _energy_ring: SvGraphics = null
	## PEE: the charge droplets, on an arc above the button.
	var _drops: Array[Sprite2D] = []

	func _init(kind: String) -> void:
		if kind == "pee":
			var pee_icon: Sprite2D = TouchButtons._sprite(Textures.textures.get_tex(Manifest.sprite_name("peeIcon")))
			_icon = pee_icon
			var pee_label: PixelText = PixelText.new("PEE", {"color": "#ffe23a", "shadow": "#000000"}).set_origin(0.5, 0)
			_caption = pee_label
			pee_label.position.y = 6
			pee_icon.position.y = -3
			_regen = SvGraphics.new()
			add_child(_ring)
			add_child(pee_icon)
			add_child(pee_label)
			add_child(_regen)
			var k: int = 0
			while float(k) < Config.BLADDER.MAX_CHARGES:
				var d: Sprite2D = TouchButtons._sprite(Textures.textures.get_tex(Manifest.sprite_name("drop", 0)))
				_drops.push_back(d)
				add_child(d)
				k += 1
		elif kind == "action":
			var bark_icon: Sprite2D = TouchButtons._sprite(Textures.textures.get_tex(Manifest.sprite_name("barkIcon")))
			_icon = bark_icon
			var bark_label: PixelText = PixelText.new("BARK", {"color": "#3ff0ff", "shadow": "#000000"}).set_origin(0.5, 0)
			_caption = bark_label
			bark_label.position.y = 7
			bark_icon.position.y = -4
			_mode_icon = SvGraphics.new()
			add_child(_ring)
			add_child(bark_icon)
			add_child(_mode_icon)
			add_child(bark_label)
		elif kind == "run":
			# The new art's icon (sprite update 1); the old version is the chevrons drawn here.
			var icon_tex: Textures.Tex = Build.run_icon_texture()
			var run_icon: Node2D
			if icon_tex != null:
				run_icon = TouchButtons._sprite(icon_tex)
				run_icon.position = Vector2(-floorf(icon_tex.width() / 2.0), -12)
			else:
				var g: SvGraphics = SvGraphics.new()
				TouchButtons._draw_chevrons(g, -4, -8, 0xffffff)
				run_icon = g
			_icon = run_icon
			var run_label: PixelText = PixelText.new("RUN", {"color": "#4dff5a", "outline": "#0a1a0a"}).set_origin(0.5, 0)
			_caption = run_label
			run_label.position.y = 5
			_energy_ring = SvGraphics.new()
			add_child(_ring)
			add_child(run_icon)
			add_child(run_label)
			add_child(_energy_ring)
		else:
			add_child(_ring)

	## Paints the round button (radius r): filled while pressed, its rings at `alpha`.
	func draw_ring(r: float, ring: float, ring2: float, pressed: bool, alpha: float) -> void:
		TouchButtons._draw_button(_ring, r, ring, ring2, pressed, alpha)

	## The action button: its word.
	func set_caption(text: String) -> void:
		_caption.set_text(text)

	func set_caption_color(color: String) -> void:
		_caption.set_style({"color": color})

	## The action button: its bark icon shows (the scene's own action and BARK).
	func show_icon(on: bool) -> void:
		_icon.visible = on

	## The action button: the sword or the shield over it (nothing in the other modes).
	func draw_mode_icon(mode: String) -> void:
		_mode_icon.clear()
		if mode == "sword":
			TouchButtons._draw_sword(_mode_icon, 0, -5)
		elif mode == "shield":
			TouchButtons._draw_shield(_mode_icon, 0, -5)

	## PEE: the charge droplets evenly spaced on an arc above-left of the button (above-right when
	## mirrored), the first one level with its centre; r is the button's radius.
	func place_drops(r: float, mirrored: bool) -> void:
		var steps: float = JsMath.max(1.0, float(_drops.size() - 1))
		for k: int in _drops.size():
			var d: Sprite2D = _drops[k]
			var a: float = PI * (1.0 + (TouchButtons._DROP_ARC * float(k)) / steps)
			var x: float = JsMath.round(JsMath.cos(a) * (r + TouchButtons._DROP_GAP))
			d.position = Vector2(-x if mirrored else x, JsMath.round(JsMath.sin(a) * (r + TouchButtons._DROP_GAP)))

	## PEE: the first `max_count` droplets show, the first `charges` of them full.
	func set_drops(charges: float, max_count: float) -> void:
		for k: int in _drops.size():
			var d: Sprite2D = _drops[k]
			d.visible = float(k) < max_count
			TouchButtons._retexture(d, Textures.textures.get_tex(Manifest.sprite_name("drop", 0 if float(k) < charges else 1)))

	## RUN: the energy ring around the button (radius r): full circle = full energy; orange while tired (recovering).
	func draw_energy(r: float, energy: float, can_run: bool) -> void:
		_energy_ring.clear()
		if energy > 0.005:
			(_energy_ring
				.arc(0, 0, r + 2.0, -PI / 2.0, -PI / 2.0 + PI * 2.0 * JsMath.min(1.0, energy))
				.stroke(2, 0x4dff5a if can_run else 0xff9a1f, 0.9))

	## PEE: the arc of the charge that regenerates, around the button (radius r).
	func draw_regen(r: float, charges: float, max_charges: float, regen_frac: float) -> void:
		_regen.clear()
		if charges < max_charges and regen_frac > 0.0:
			_regen.arc(0, 0, r + 2.0, -PI / 2.0, -PI / 2.0 + PI * 2.0 * regen_frac).stroke(1, 0xffe23a, 0.9)

	## The switcher: two arrows, and one dot per mode (the current one lit), over its ring.
	func draw_switcher(ring: float, mode_count: float, mode_index: float) -> void:
		var g: SvGraphics = _ring
		TouchButtons._draw_swap(g, 0, -2)
		var n: float = mode_count
		var k: float = 0.0
		while k < n:
			var x: float = JsMath.round((k - (n - 1.0) / 2.0) * 4.0)
			g.rect(x - 1.0, 6, 2, 2).fill(ring if k == mode_index else 0x6a6a7a)
			k += 1.0

## PIXI's `new Sprite(texture)`: the texture drawn with its default anchor at the node's origin (godot/CLAUDE.md,
## rule 9).
static func _sprite(tex: Textures.Tex) -> Sprite2D:
	var s: Sprite2D = Sprite2D.new()
	s.centered = false
	s.texture = tex.texture
	s.offset = Vector2(-tex.anchor_x, -tex.anchor_y)
	s.set_meta("anchor", PackedFloat64Array([tex.anchor_x / tex.width(), tex.anchor_y / tex.height()]))
	return s

## A PIXI sprite's `texture = t`: the sprite keeps its anchor as a fraction of the size (the first texture's).
static func _retexture(s: Sprite2D, tex: Textures.Tex) -> void:
	var anchor: PackedFloat64Array = s.get_meta("anchor")
	s.texture = tex.texture
	s.offset = Vector2(-anchor[0] * tex.width(), -anchor[1] * tex.height())

## ">>" made of pixel squares (crisp at any scale), top-left at (x, y).
static func _draw_chevrons(g: SvGraphics, x: float, y: float, color: float) -> void:
	for ox: float in [0.0, 4.0]:
		for p: Array in [[0.0, 0.0], [1.0, 1.0], [2.0, 2.0], [1.0, 3.0], [0.0, 4.0]]:
			var dx: float = p[0]
			var dy: float = p[1]
			g.rect(x + ox + dx, y + dy, 1, 1).fill(color)

## Two arrows, one to the right above one to the left, centred at (x, y).
static func _draw_swap(g: SvGraphics, x: float, y: float) -> void:
	var c: float = 0xffffff
	# →
	g.rect(x - 4.0, y - 2.0, 6, 1).fill(c)
	g.rect(x + 1.0, y - 4.0, 1, 5).fill(c)
	g.rect(x + 2.0, y - 3.0, 1, 3).fill(c)
	g.rect(x + 3.0, y - 2.0, 1, 1).fill(c)
	# ←
	g.rect(x - 1.0, y + 2.0, 6, 1).fill(c)
	g.rect(x - 2.0, y, 1, 5).fill(c)
	g.rect(x - 3.0, y + 1.0, 1, 3).fill(c)
	g.rect(x - 4.0, y + 2.0, 1, 1).fill(c)

## A small upright sword, centred at (x, y).
static func _draw_sword(g: SvGraphics, x: float, y: float) -> void:
	g.rect(x, y - 6.0, 1, 9).fill(0xe8f0ff)
	g.rect(x - 2.0, y + 3.0, 5, 1).fill(0xffc23a)
	g.rect(x, y + 4.0, 1, 2).fill(0x8a5a2a)

## A small kite shield with a cross, centred at (x, y).
static func _draw_shield(g: SvGraphics, x: float, y: float) -> void:
	(g.poly(PackedFloat64Array([x - 4.0, y - 5.0, x + 5.0, y - 5.0, x + 5.0, y + 1.0, x + 0.5, y + 5.0, x - 4.0, y + 1.0]))
		.fill(0x3050c0)
		.stroke(1, 0xffc23a))
	g.rect(x, y - 4.0, 1, 7).fill(0xffffff)
	g.rect(x - 2.0, y - 2.0, 5, 1).fill(0xffffff)

static func _draw_button(g: SvGraphics, r: float, ring: float, ring2: float, pressed: bool, alpha: float) -> void:
	g.clear()
	g.circle(0, 0, r).fill(ring if pressed else 0x000000, 0.45 if pressed else 0.28)
	g.circle(0, 0, r).stroke(1, ring, alpha)
	g.circle(1, 1, r - 2.0).stroke(1, ring2, alpha * 0.8)
