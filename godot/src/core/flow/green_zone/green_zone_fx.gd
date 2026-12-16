## Port of src/core/flow/greenZone/greenZoneFx.ts
## Visual reactions to gameplay events: popups, particles, pee rings, the digestion bubble,
## screen shake. Everything here is cosmetic.
##
## (`class_name GameFx`, the class the TS file exports: a plain class (RefCounted) holding its two containers, `below`
## and `above` (Node2Ds), as the TS holds them. The events are the Green Zone's (systems/green_zone/events.gd:
## Dictionary payloads with the TS's keys). The TS's `terrainAt` is `terrain_at`, a Callable taking (x, y) and returning
## "water", "bush", "tall" or "ground"; the constructor's `bubbleState` is `bubble_state`, a Callable returning the
## digestion warning (a float); `hideSpot` is `hide_spot`, an `SvProjection.Vec2` or null; the setter `ground` (no
## getter in the TS) a property whose setter hands the CurvedGround on. The private `player`, `camera`, `bubbleState`,
## `rings`, `waves`, `bubble`, `hideMarker`, `time`, `streamTimer`, `stepTimer` are `_player`, `_camera`,
## `_bubble_state`, `_rings`, `_waves`, `_bubble`, `_hide_marker`, `_time`, `_stream_timer`, `_step_timer`; the
## constructor's closure `at` is the static `_at`, its `{ x, y, gy }` a `ForageFx.At`; the module's `BAND_COLOR` and
## `DIRT` are `_BAND_COLOR` and `_DIRT`. The styles are PixelText's Dictionaries (snake_case keys: `glow_alpha`,
## `max_width`); a popup's tag left undefined is "". A Dir8 is a String. Numbers the TS writes into texts go through
## JsNumber.to_str.)
class_name GameFx
extends RefCounted

## Bagnaskiz's band, in the colours their lines have in the story (ui/story/dialogueBox.ts speakers).
const _BAND_COLOR: Dictionary[String, String] = {"bagnaskiz": Config.C.orange, "jack": "#ff8ab8", "watson": "#d8d4c8"}
const _DIRT: Array[float] = [0x6e4a1c, 0x8f6a30, 0x4a2e0e]

## readonly
var below: Node2D = Node2D.new()
## readonly
var above: Node2D = Node2D.new()
## readonly
var particles: Particles = Particles.new()
## readonly
var popups: Popups = Popups.new()
## The band's lines (the ambush): their own layer, cleared when Bagnaskiz shouts. (readonly)
var voices: Popups = Popups.new()
var _rings: RingLayer = RingLayer.new()
var _waves: BarkWaves = BarkWaves.new()
var _bubble: DigestionBubble
## The rings on hideSpot during the warning (over the props and characters).
var _hide_marker: HideMarker = HideMarker.new()
var _time: float = 0.0
var _stream_timer: float = 0.0
var _step_timer: float = 0.0
## Returns the terrain under Zampanò for footstep particles ("water", "bush", "tall" or "ground").
var terrain_at: Callable = func(_x: float, _y: float) -> String: return "ground"
## Where to hide the coming poop (grid: a bush or tall grass), pulsing while the warning lasts.
var hide_spot: SvProjection.Vec2 = null

## The curved world (World.curve): the popups, particles, waves, bubble and hide rings in the
## fx layer are shown where it shows their point. Flat until the scene sets it.
var ground: SvCurve.CurvedGround:
	set(g):
		particles.ground = g
		popups.ground = g
		voices.ground = g
		_waves.ground = g
		_bubble.ground = g
		_hide_marker.ground = g

## readonly
var _player: Zampano
## readonly
var _camera: Camera
## readonly: the digestion warning (below 0: none).
var _bubble_state: Callable


func _init(events: Emitter, p_player: Zampano, p_camera: Camera, p_bubble_state: Callable) -> void:
	_player = p_player
	_camera = p_camera
	_bubble_state = p_bubble_state
	below.add_child(_rings)
	above.add_child(_hide_marker)
	above.add_child(particles.root)
	above.add_child(popups.root)
	above.add_child(voices.root)
	# Held sideways a POLLUTION SURGE! or the fetch keeps clear of the band's voices.
	popups.keep_clear_of = voices
	_bubble = DigestionBubble.new()
	above.add_child(_bubble)
	# The waves were appended to `above` after the bubble: they keep that place, in their layer.
	above.add_child(_waves)

	# The bone and its confetti, the story's walks' too (entities/effects/forage_fx.gd).
	events.on("treat", func(e: Dictionary) -> void: ForageFx.treat_fx(popups, particles, e["x"], e["y"]))
	events.on("score", _on_score)
	events.on("poop", _on_poop)
	events.on("pee", _on_pee)
	events.on("peeEmpty", _on_pee_empty)
	events.on("tired", _on_tired)
	events.on("poopCleaned", _on_poop_cleaned)
	events.on("drink", _on_drink)
	events.on("bark", _on_bark)
	events.on("barkHit", _on_bark_hit)
	events.on("cat", _on_cat)
	events.on("fetch", _on_fetch)
	events.on("ballSpawn", _on_ball_spawn)
	events.on("bump", _on_bump)
	events.on("pollutionSurge", _on_pollution_surge)
	events.on("attackStart", func() -> void: _camera.shake(Config.FX.SHAKE_HURT))
	# The band's ambush (systems/green_zone/ambush.gd). Voices come from off-screen, from the side each one
	# will rush in from, kept in view at its edge (keepIn), brighter as he gets closer.
	events.on("ambushVoice", _on_ambush_voice)
	events.on("ambushNow", _on_ambush_now)
	events.on("ambushJump", func() -> void: _camera.shake(Config.AMBUSH.SHAKE))
	events.on("ambushScare", _on_ambush_scare)
	# His bark-back reached one of them: a yelp over it and a small burst (it flinches, pushed off).
	events.on("bandFlinch", _on_band_flinch)
	events.on("bandPoop", _on_band_poop)
	events.on("lifeLost", _on_life_lost)


## `gy`: the tile's own screen y, where the curved world takes the drop of what floats over it.
static func _at(x: float, y: float, lift: float = 0) -> ForageFx.At:
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(x, y)
	return ForageFx.At.new(s.x, s.y - lift, s.y)


func _on_score(e: Dictionary) -> void:
	# Above the big popup icons (bone, rainbow, poop).
	var p: ForageFx.At = GameFx._at(e["x"], e["y"], 62)
	var label_text: String = e["label"]
	var amount: String = JsNumber.to_str(e["amount"])
	var label: String = "%s +%s" % [label_text, amount] if label_text != "" else "+%s" % amount
	popups.text(label, p.x, p.y, {"color": Config.C.yellow if label_text != "" else Config.C.cyan, "glow": "self",
		"glow_alpha": 0.3}, Config.FX.SCORE_POPUP_TIME, -22, false, p.gy)


func _on_poop(e: Dictionary) -> void:
	ForageFx.poop_fx(popups, particles, e["x"], e["y"], e["surface"])
	_camera.shake(Config.FX.SHAKE_POOP)


func _on_pee(e: Dictionary) -> void:
	var p: ForageFx.At = GameFx._at(e["x"], e["y"], 30)
	popups.icon("rainbow", p.x, p.y, 2, Config.FX.POPUP_TIME, -10, "", p.gy)
	var g: ForageFx.At = GameFx._at(e["x"], e["y"])
	var marking: bool = e["marking"]
	var radius: float = e["radius"]
	_rings.add(RingLayer.Ring.new(g.x, g.y, radius, 0, 0.9 if marking else 0.7, 0xfff36a))
	if marking:
		_rings.add(RingLayer.Ring.new(g.x, g.y, radius * 0.6, -0.15, 0.8, 0x7aff4a))
	_stream_timer = 0.85 if marking else 0.65


func _on_pee_empty(e: Dictionary) -> void:
	var p: ForageFx.At = GameFx._at(e["x"], e["y"], 36)
	popups.text("EMPTY!", p.x, p.y, {"color": Config.C.orange, "glow": "self"}, 0.8, -14, false, p.gy)


func _on_tired(e: Dictionary) -> void:
	var p: ForageFx.At = GameFx._at(e["x"], e["y"], 36)
	popups.text("TIRED!", p.x, p.y, {"color": Config.C.cyan, "glow": "self"}, 0.8, -14, false, p.gy)


func _on_poop_cleaned(e: Dictionary) -> void:
	var g: ForageFx.At = GameFx._at(e["x"], e["y"], 4)
	particles.burst(g.x, g.y, {
		"count": 8,
		"textures": ["sparkle"],
		"colors": [0xffffff, 0xfff36a, 0x9dff7a],
		"speed": [20, 50],
		"life": [0.4, 0.8],
		"drag": 3,
	})


func _on_drink(e: Dictionary) -> void:
	var g: ForageFx.At = GameFx._at(e["x"], e["y"], 6)
	particles.burst(g.x, g.y, {
		"count": 10,
		"textures": ["pixel"],
		"colors": [0x8fd0ff, 0x3b8cff, 0xffffff],
		"speed": [20, 55],
		"life": [0.35, 0.6],
		"gravity": 140,
		"angle": [-PI * 0.9, -PI * 0.1],
	})
	var p: ForageFx.At = GameFx._at(e["x"], e["y"], 36)
	popups.text("PEE REFILL!", p.x, p.y, {"color": Config.C.yellow, "glow": "self"}, 1, -14, false, p.gy)


func _on_bark(e: Dictionary) -> void:
	var dir: String = e["dir"]
	var x: float = e["x"]
	var y: float = e["y"]
	var g: SvProjection.Vec2 = SvProjection.dir_to_grid_vector(dir)
	var start: ForageFx.At = GameFx._at(x + g.x * 0.5, y + g.y * 0.5, 12)
	var end: ForageFx.At = GameFx._at(x + g.x * Config.BARK.RANGE, y + g.y * Config.BARK.RANGE, 12)
	_waves.spawn(dir, start, end)
	var p: ForageFx.At = GameFx._at(x, y, 40)
	popups.text("WOOF!", p.x, p.y, {"color": Config.C.white, "glow": Config.C.cyan, "glow_alpha": 0.5}, 0.5, -30, false, p.gy)
	_camera.shake(Config.FX.SHAKE_BARK)


func _on_bark_hit(e: Dictionary) -> void:
	var g: ForageFx.At = GameFx._at(e["x"], e["y"], 18)
	particles.burst(g.x, g.y, {
		"count": 10,
		"textures": ["sparkle", "cross"],
		"colors": [0xffffff, 0x3ff0ff, 0xffe23a],
		"speed": [40, 80],
		"life": [0.3, 0.6],
		"drag": 4,
	})
	popups.text("HIT %s/3" % JsNumber.to_str(e["hits"]), g.x, g.y - 18, {"color": Config.C.cyan, "glow": "self"}, 0.8, -16,
		false, g.gy)
	_camera.shake(Config.FX.SHAKE_HIT)


func _on_cat(e: Dictionary) -> void:
	var g: ForageFx.At = GameFx._at(e["x"], e["y"], 12)
	particles.burst(g.x, g.y, {
		"count": 8,
		"textures": ["coin"],
		"colors": [0xffffff],
		"speed": [40, 80],
		"life": [0.5, 0.8],
		"gravity": 160,
		"angle": [-PI * 0.9, -PI * 0.1],
		"fade": true,
	})
	popups.text("+%s COINS" % JsNumber.to_str(e["coins"]), g.x, g.y - 28, {"color": Config.C.yellow, "glow": "self"}, 1.1, -12,
		false, g.gy)


func _on_fetch(e: Dictionary) -> void:
	var p: ForageFx.At = GameFx._at(e["x"], e["y"], 30)
	# Held sideways (keepClear set) kept in view and off the thumbs' corners: the ball draws him
	# anywhere, often beside the buttons. Upright as always.
	var keep: bool = popups.keep_clear != null
	popups.icon("ball", p.x, p.y, 3, 1.1, -10, "", p.gy, keep)
	popups.text("DISTRACTED! +%ss" % JsNumber.to_str(e["penalty"]), p.x, p.y - 22, {"color": Config.C.orange, "glow": "self"},
		1.4, -10, keep, p.gy)


func _on_ball_spawn(e: Dictionary) -> void:
	var g: ForageFx.At = GameFx._at(e["x"], e["y"], 6)
	particles.burst(g.x, g.y, {"count": 6, "textures": ["sparkle"], "colors": [0xdcf23a, 0xffffff], "speed": [20, 40],
		"life": [0.3, 0.6], "drag": 3})


func _on_bump(e: Dictionary) -> void:
	var p: ForageFx.At = GameFx._at(e["x"], e["y"], 36)
	popups.text("OUCH!", p.x, p.y, {"color": Config.C.red, "glow": "self"}, 0.8, -16, false, p.gy)
	_camera.shake(Config.FX.SHAKE_HURT)


func _on_pollution_surge(e: Dictionary) -> void:
	var g: ForageFx.At = GameFx._at(e["x"], e["y"])
	var p: ForageFx.At = GameFx._at(e["x"], e["y"], 32)
	_rings.add(RingLayer.Ring.new(g.x, g.y, e["radius"], 0, 0.9, 0x8f6a30))
	particles.burst(g.x, g.y, {
		"count": JsMath.min(18, 6 + float(e["tiles"])),
		"textures": ["pixel", "ring"],
		"colors": [0x6e4a1c, 0x8f6a30, 0x4a2e0e],
		"speed": [18, 48],
		"life": [0.45, 0.8],
		"gravity": 80,
		"angle": [-PI * 0.9, -PI * 0.1],
	})
	# Kept in the view (keepIn): the surge often starts at its edge.
	popups.text("POLLUTION SURGE!", p.x, p.y, {"color": Config.C.orange, "glow": "self"}, 1.2, -10, true, p.gy)
	_camera.shake(Config.FX.SHAKE_POOP)


func _on_ambush_voice(e: Dictionary) -> void:
	var p: ForageFx.At = GameFx._at(e["x"], e["y"], 44)
	var loud: float = e["loud"]
	var who: String = e["who"]
	# Four steps of glow (each its own pooled text: a reused text keeps its first glow).
	var glow_alpha: float = 0.2 + 0.4 * (JsMath.round(loud * 3) / 3)
	var style: Dictionary = {"color": _BAND_COLOR[who] if _BAND_COLOR.has(who) else Config.C.white, "glow": "self",
		"glow_alpha": glow_alpha, "align": "center", "max_width": 150.0}
	voices.text(e["text"], p.x, p.y, style, 1.1 + 0.5 * loud, -12, true, p.gy)


func _on_ambush_now() -> void:
	# The shout alone: the voices still floating are cut off by it. The word itself is the
	# scene's big NOW! (ui/effects/shout.gd), in screen space.
	voices.clear()
	_camera.shake(Config.AMBUSH.SHAKE * 1.4)


func _on_ambush_scare(e: Dictionary) -> void:
	var p: ForageFx.At = GameFx._at(e["x"], e["y"], 40)
	popups.text("!!", p.x, p.y, {"color": Config.C.white, "glow": "self", "scale": 2.0}, 1.3, -18, false, p.gy)
	var g: ForageFx.At = GameFx._at(e["x"], e["y"], 26)
	particles.burst(g.x, g.y, {"count": 8, "textures": ["pixel"], "colors": [0xaee0ff, 0xffffff], "speed": [30, 60],
		"life": [0.4, 0.7], "gravity": 160, "angle": [-PI * 0.9, -PI * 0.1]})
	_camera.shake(Config.AMBUSH.SHAKE)


func _on_band_flinch(e: Dictionary) -> void:
	var g: ForageFx.At = GameFx._at(e["x"], e["y"], 16)
	particles.burst(g.x, g.y, {"count": 6, "textures": ["sparkle", "cross"], "colors": [0xffffff, 0x3ff0ff],
		"speed": [30, 60], "life": [0.25, 0.45], "drag": 4})
	var p: ForageFx.At = GameFx._at(e["x"], e["y"], 34)
	var who: String = e["who"]
	popups.text("YIP!", p.x, p.y, {"color": _BAND_COLOR[who] if _BAND_COLOR.has(who) else Config.C.white, "glow": "self"},
		0.6, -18, false, p.gy)


func _on_band_poop(e: Dictionary) -> void:
	var p: ForageFx.At = GameFx._at(e["x"], e["y"], 26)
	popups.icon("poop", p.x, p.y, 2, Config.FX.POPUP_TIME, -8, "", p.gy)
	var g: ForageFx.At = GameFx._at(e["x"], e["y"])
	particles.burst(g.x, g.y, {"count": 6, "textures": ["pixel"], "colors": _DIRT, "speed": [18, 40], "life": [0.35, 0.6],
		"gravity": 120, "angle": [-PI * 0.95, -PI * 0.05]})


func _on_life_lost(e: Dictionary) -> void:
	var p: ForageFx.At = GameFx._at(e["x"], e["y"], 38)
	popups.text("STARVING! -1" if float(e["lives"]) > 0 else "STARVED!", p.x, p.y, {"color": Config.C.red, "glow": "self",
		"scale": 1.0}, 1.4, -10, false, p.gy)
	_camera.shake(Config.FX.SHAKE_HURT)


func update(dt: float) -> void:
	_time += dt
	particles.update(dt)
	# The voices first: held sideways the popups kept in view keep clear of where they are (keepClearOf).
	voices.update(dt)
	popups.update(dt)
	# Footsteps: dust when running, leaves in bushes, splashes in puddles.
	var p: Zampano = _player
	if p.moving:
		_step_timer -= dt
		if _step_timer <= 0:
			var terrain: String = terrain_at.call(p.gx, p.gy)
			_step_timer = 0.11 if p.running else 0.22
			var s: SvProjection.Vec2 = SvProjection.grid_to_screen(p.gx, p.gy)
			if terrain == "water":
				particles.burst(s.x, s.y - 1, {"count": 3, "textures": ["pixel"], "colors": [0x8fd0ff, 0xffffff],
					"speed": [15, 35], "life": [0.2, 0.35], "gravity": 160, "angle": [-PI * 0.85, -PI * 0.15]})
			elif terrain == "bush" or terrain == "tall":
				particles.burst(s.x, s.y - 6, {"count": 2, "textures": ["pixel"], "colors": [0x2cb02a, 0x82f24a, 0x14701a],
					"speed": [10, 30], "life": [0.3, 0.5], "gravity": 90, "angle": [-PI * 0.9, -PI * 0.1]})
			elif p.running:
				particles.burst(s.x, s.y - 1, {"count": 1, "textures": ["pixel"], "colors": [0xe8dcc0, 0xc8b894],
					"speed": [5, 15], "life": [0.25, 0.4], "gravity": -20, "drag": 4})
	# Pee stream: little yellow drops falling from Zampanò.
	if _stream_timer > 0:
		_stream_timer -= dt
		var s: SvProjection.Vec2 = SvProjection.grid_to_screen(_player.gx, _player.gy)
		var back: SvProjection.Vec2 = SvProjection.dir_to_screen_vector(_player.facing)
		particles.burst(s.x - back.x * 6, s.y - 8, {
			"count": 1,
			"textures": ["pixel"],
			"colors": [0xffe23a, 0xfff36a],
			"speed": [10, 25],
			"life": [0.18, 0.3],
			"gravity": 260,
			"angle": [PI * 0.3, PI * 0.7],
		})
	# Bark sound waves `)))` travelling in the facing direction.
	_waves.update(dt)
	# While the poop warning lasts: rings on the nearest hiding place (a bush or tall grass).
	_hide_marker.update(dt, hide_spot, float(_bubble_state.call()) > 0)
	# Rings: iso ellipses expanding to the cleaned radius (grid circle → screen ellipse).
	_rings.update(dt)
	# Digestion warning bubble above Zampanò's head.
	_bubble.update(float(_bubble_state.call()), _player, _time)
