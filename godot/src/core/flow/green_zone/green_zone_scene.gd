## Port of src/core/flow/greenZone/greenZoneScene.ts
## The gameplay scene: world, entities, rules, camera, HUD, effects.
##
## (`class_name GameScene`, kind "GameScene", an SvScene (core/scene/scene.gd). The TS interface GameSceneHooks is the
## inner class `GameScene.Hooks`: its optional members `onComplete`, `onGameOver`, `onMenu` are the Callables
## `on_complete`, `on_game_over`, `on_menu` (an empty Callable: absent), each called with the scene, or without it when
## it takes no parameter (JS ignores extra arguments). A LevelDef is the level's Dictionary (godot/data/levels: camelCase
## keys). The TS getters `worldRoot`, `map`, `player`, `camera`, `entities` are read-only properties (`world_root`); the
## TS `levelDef`, `uiLayer`, `debugState`, `setControlsEnabled` are `level_def`, `ui_layer`, `debug_state`,
## `set_controls_enabled`; the private `attackFilter`, `attackFx`, `burst`, `exitMarker`, `magnetRings`, `time`,
## `endNotified`, `tipsGiven` (the TS Set: a Dictionary of id -> true), `keepOut` (the inner class `GameScene.KeepOut`,
## or null), `tip`, `keepOutFor`, `updateAttackFx`, `drawMagnetFields`, `hudState` are `_attack_filter`, `_attack_fx`,
## `_burst`, `_exit_marker`, `_magnet_rings`, `_time`, `_end_notified`, `_tips_given`, `_keep_out`, `_tip`,
## `_keep_out_for`, `_update_attack_fx`, `_draw_magnet_fields`, `_hud_state`. A Box is a `Depth.Rect`; the HUD's state
## and dots are `Hud.HudState`, `Hud.RadarDot` (ui/hud/green_zone_hud.gd). `+x.toFixed(n)` is
## `JsNumber.parse_decimal(JsMath.to_fixed(x, n))`; debug_state's numbers are floats (a JSON number).
##
## Godot-only (each marked so below):
## - the controllers' WorldAccess: the TS hands Rules, Threats and Ambush `this`; here `GameScene.Access`, the scene's
##   own delegates (map, player, events, add_entity, remove_entity) over the same World and Emitter, without the scene
##   itself, so that they do not hold the scene that holds them (a cycle Godot's reference counting never frees:
##   godot/CLAUDE.md, "Tests"); the closures the TS writes over `this` (`attackHeld`, the ambush's view, the bubble's
##   state, the footsteps' terrain) read the same objects through locals for the same reason; the handlers the scene
##   adds to its own Emitter hold it until `exit` clears the Emitter, as in the TS;
## - the attack glitch: the TS puts a GlitchFilter on the world's root (`worldRoot.filters = [f]`); here the world's
##   root is drawn through the GlitchFilter's material by `GameScene.WorldGlitch` (a SubViewport of the view and a
##   Sprite2D in the root's place), on and off exactly when the TS adds and removes the filter;
## - `play_alone`: the walk alone (DEBUG > GREEN ZONE, `--skip=game`) until the flow comes (phase 06), as WalkFlow.play
##   does it, its hooks returning to the DEBUG menu.)
class_name GameScene
extends SvScene

## Callbacks the scene flow (title → briefing → game → end) plugs in (the TS GameSceneHooks).
class Hooks extends RefCounted:
	var on_complete: Callable = Callable()
	var on_game_over: Callable = Callable()
	var on_menu: Callable = Callable()


## Held sideways: what the kept popups keep out of, and for which view, RUN and hand (the TS `{ w, h, run, left, boxes }`).
class KeepOut extends RefCounted:
	var w: float
	var h: float
	var run: bool
	var left: bool
	var boxes: Array[Depth.Rect]

	func _init(p_w: float, p_h: float, p_run: bool, p_left: bool, p_boxes: Array[Depth.Rect]) -> void:
		w = p_w
		h = p_h
		run = p_run
		left = p_left
		boxes = p_boxes


## Godot-only: the WorldAccess the scene hands its controllers (see the header): the scene's delegates over its World
## and its Emitter.
class Access extends RefCounted:
	var world: World
	var events: Emitter

	func _init(p_world: World, p_events: Emitter) -> void:
		world = p_world
		events = p_events

	var map: GameMap:
		get:
			return world.map

	var player: Zampano:
		get:
			return world.player

	func add_entity(e: Entity) -> void:
		world.add_entity(e)

	func remove_entity(e: Entity) -> void:
		world.remove_entity(e)


## Godot-only (README, D6): the TS's `worldRoot.filters = [attackFilter]`. PIXI draws a filtered container into a texture
## of its frame (the view: the world covers it) and runs the filter's shader over it; here the world's root moves into
## `viewport`, a SubViewport of the view's size (transparent, nearest, pixel-snapped like the logical view), and
## `display`, a Sprite2D showing its texture through the glitch's material, takes the root's place in its parent. The
## viewport renders only while the world is drawn through it; its texture is shown once it is inside the tree (a
## viewport's canvas exists there alone), as CurveFilter's (core/render/filters/curve_filter.gd).
class WorldGlitch extends RefCounted:
	var viewport: SubViewport = SubViewport.new()
	var display: Sprite2D = Sprite2D.new()
	## The node drawn through it (the TS `worldRoot.filters[0] === f`), null when none.
	var _layer: Node2D = null

	func _init(material: ShaderMaterial) -> void:
		viewport.disable_3d = true
		viewport.transparent_bg = true
		viewport.snap_2d_transforms_to_pixel = true
		viewport.snap_2d_vertices_to_pixel = true
		viewport.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		viewport.gui_disable_input = true
		viewport.size = Vector2i(1, 1)
		display.centered = false
		display.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		display.material = material
		display.add_child(viewport)
		viewport.tree_entered.connect(_follow)

	## The view's size (the filter's frame).
	func resize(w: float, h: float) -> void:
		var size: Vector2i = Vector2i(int(w), int(h))
		if viewport.size != size:
			viewport.size = size

	func _follow() -> void:
		if viewport.is_inside_tree() and display.texture == null:
			display.texture = viewport.get_texture()

	## Whether `layer` is drawn through it (the TS `layer.filters?.length === 1 && layer.filters[0] === f`).
	func is_on(layer: Node2D) -> bool:
		return _layer != null and _layer == layer

	## The TS `layer.filters = [f]`: the layer leaves its parent for the viewport, the display takes its place.
	func apply_to(layer: Node2D) -> void:
		if _layer != null:
			remove_from(_layer)
		var parent: Node = layer.get_parent()
		var index: int = layer.get_index() if parent != null else 0
		if parent != null:
			parent.remove_child(layer)
			parent.add_child(display)
			parent.move_child(display, index)
		viewport.add_child(layer)
		_layer = layer
		viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		_follow()

	## The TS `layer.filters = []`: the layer back in the display's place, the viewport no longer drawn.
	func remove_from(layer: Node2D) -> void:
		if _layer != layer:
			return
		viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED
		var parent: Node = display.get_parent()
		var index: int = display.get_index() if parent != null else 0
		if layer.get_parent() == viewport:
			viewport.remove_child(layer)
		if parent != null:
			parent.remove_child(display)
			parent.add_child(layer)
			parent.move_child(layer, index)
		_layer = null

	## PIXI's `filter.destroy()`: the display and its viewport freed (with the layer, if it is still drawn through them
	## and its owner has not taken it out: World.destroy does).
	func destroy() -> void:
		if not is_instance_valid(display):
			return
		var parent: Node = display.get_parent()
		if parent != null:
			parent.remove_child(display)
		display.queue_free()
		_layer = null

	## The display and its viewport, out of the tree while the glitch is off, go with it when the scene goes without
	## `exit` (the app quitting on the walk): a node is not reference-counted (inside the scene's root, the root's
	## freeing takes them).
	func _notification(what: int) -> void:
		if what == NOTIFICATION_PREDELETE and is_instance_valid(display) and display.get_parent() == null \
				and not display.is_queued_for_deletion():
			display.free()


## readonly
var game: Game
## readonly: the LevelDef.
var level_def: Dictionary
## readonly
var world: World
## readonly
var ui_layer: Node2D = Node2D.new()
## readonly
var events: Emitter = Emitter.new()
## readonly
var rules: Rules
## readonly
var threats: Threats
## Bagnaskiz's band, rushing in from off-screen half way (level data `events.ambush`), or null. (readonly)
var ambush: Ambush
## readonly
var hud: Hud
## readonly
var banner: AttackBanner = AttackBanner.new()
## The band's big NOW! (over the world, under the buttons). (readonly)
var shout: Shout = Shout.new()
var _attack_filter: GlitchFilter = GlitchFilter.new()
## Smoothed visual intensity of the "under attack" effects.
var _attack_fx: float = 0.0
var _burst: float = 0.0
## readonly
var fx: GameFx
## readonly
var controls: TouchControls
var hooks: Hooks = Hooks.new()
## When false, gameplay is frozen (title/briefing shown over the level).
var active: bool = true
## The exit's flag, ring and label.
var _exit_marker: ExitMarker
var _magnet_rings: MagnetRings = MagnetRings.new()
var _time: float = 0.0
var _end_notified: bool = false
## The one-time tips already given in this walk: queued on the banner, which shows each in turn
## once no attack has its line. One that comes during an attack lasting to the exit is not seen
## in this walk; every walk is a new scene, so it is given again the next time its moment comes
## in a later walk (tests/tipQueue.test.ts).
var _tips_given: Dictionary[String, bool] = {}
## Held sideways: what the kept popups keep out of (view px: the thumbs' corners...), and for which view, RUN and hand.
var _keep_out: KeepOut = null
## Godot-only: the controllers' WorldAccess (see the header).
var _access: Access
## Godot-only: what draws the world through the attack glitch (see the header).
var _world_glitch: WorldGlitch = WorldGlitch.new(_attack_filter.material)


func _init(p_game: Game, p_level_def: Dictionary) -> void:
	kind = "GameScene"
	pauses_below = true
	root = Node2D.new()
	game = p_game
	level_def = p_level_def
	var level: Level.LevelData = Level.load_level(p_level_def)
	var palette: Dictionary = EnvironmentArt.palette_for_chapter(float(p_level_def["number"]), "greenzone",
		p_level_def["palette"])
	# The redesigned park uses its own ground layout, with Color Ink materials selected per tile.
	var opts: World.WorldOptions = World.WorldOptions.new()
	opts.curve = p_game.world_curve
	world = World.new(level, palette, opts)
	root.add_child(world.root)
	root.add_child(ui_layer)
	# Godot-only: the controllers' WorldAccess (see the header).
	_access = Access.new(world, events)

	# Exit: flag + glowing ring + label.
	_exit_marker = ExitMarker.new(self)

	# Lives from the title's counter; each extra life costs speed (systems/green_zone/lives.gd).
	var lives: float = Lives.clamp_lives(p_game.settings.lives)
	rules = Rules.new(_access, p_level_def, lives)
	player.speed_mul = Lives.lives_speed(lives)
	threats = Threats.new(_access, rules, p_level_def)
	var level_events: Dictionary = p_level_def["events"]
	var ambush_def: Variant = level_events.get("ambush")
	if ambush_def != null:
		ambush = Ambush.new(_access, rules, ambush_def, float(p_level_def["seed"]),
			func() -> Dictionary: return {"w": p_game.width, "h": p_game.height})
	else:
		ambush = null
	# While his band lies in wait (and a little after they leave), Bagnaskiz does not also roam.
	var band: Ambush = ambush
	threats.attack_held = func() -> bool: return band.holds_attack if band != null else false
	# Frightened by them, he can bark back: his bark reaches the band too.
	threats.band = ambush
	var walk_rules: Rules = rules
	fx = GameFx.new(events, player, camera, func() -> float: return walk_rules.poop_warning)
	world.decal_layer.add_child(fx.below)
	world.decal_layer.add_child(_magnet_rings)
	var walk_map: GameMap = map
	fx.terrain_at = func(x: float, y: float) -> String:
		var i: int = floori(x)
		var j: int = floori(y)
		if walk_map.is_water_at(x, y):
			return "water"
		var prop: GameMap.MapProp = walk_map.prop_at(i, j)
		if prop != null and prop.kind == "bush":
			return "bush"
		return "tall" if walk_map.ground_at(i, j) == Tiles.Ground.TALL_GRASS else "ground"
	world.fx_layer.add_child(fx.above)
	# The effects go where the curved world shows their point (no change while flat).
	fx.ground = world.curve

	hud = Hud.new(p_game.input)
	controls = TouchControls.new(p_game.input)
	ui_layer.add_child(shout.root)
	ui_layer.add_child(controls.root)
	ui_layer.add_child(hud.root)
	ui_layer.add_child(banner.root)
	events.on("ambushNow", func(e: Dictionary) -> void: shout.show_word(e["text"]))
	# The walk's loop, taught once each when it first matters: brown ground is cleaned with pee,
	# a poop is hidden in a bush, water refills pee (hunger: in update).
	var clean: Callable = func() -> void:
		_tip("clean", "PEE TO CLEAN IT!" if game.input.using_touch else "PEE (SPACE) TO CLEAN IT!")
	events.on("pollutionSurge", clean)
	events.on("ambushLeave", clean)
	var on_poop: Callable = func() -> void:
		fx.hide_spot = null
		clean.call()
	events.on("poop", on_poop)
	var on_warning: Callable = func() -> void:
		fx.hide_spot = HideSpot.nearest_hide_spot(map, player.gx, player.gy, Config.DIGESTION.HIDE_SEARCH)
		_tip("hide", "POOP IN A BUSH!")
	events.on("digestWarning", on_warning)
	events.on("peeEmpty", func() -> void: _tip("drink", "DRINK TO REFILL PEE!"))

	events.on("levelComplete", func() -> void: controls.set_enabled(false))
	var on_attack: Callable = func() -> void:
		banner.start()
		_burst = 0.6
	events.on("attackStart", on_attack)
	events.on("attackEnd", func() -> void: banner.end())
	events.on("barkHit", func() -> void: _burst = JsMath.max(_burst, 0.15))


## Queues a tip for the banner's hint line, once per walk for each `id`.
func _tip(id: String, text: String) -> void:
	if _tips_given.has(id):
		return
	_tips_given[id] = true
	banner.tip(text)


# Delegates kept for the rules, threats and automation scripts.
var world_root: Node2D:
	get:
		return world.root

var map: GameMap:
	get:
		return world.map

var player: Zampano:
	get:
		return world.player

var camera: Camera:
	get:
		return world.camera

var entities: Array[Entity]:
	get:
		return world.entities


func add_entity(e: Entity) -> void:
	world.add_entity(e)


func remove_entity(e: Entity) -> void:
	world.remove_entity(e)


func enter() -> void:
	world.snap_camera()
	set_controls_enabled(active)


func set_controls_enabled(on: bool) -> void:
	controls.set_enabled(on)
	hud.set_menu_enabled(on)


func resize(w: float, h: float) -> void:
	camera.set_view(w, h)
	# Upright as always; sideways (OPTIONS > LANDSCAPE) in from the edges (ui/touch/touch_layout.gd).
	var touch: TouchLayout.Layout = TouchLayout.green_zone_touch_layout(w, h)
	controls.set_layout(touch.buttons, touch.view)
	hud.layout(w, h)
	banner.layout(w, h)
	shout.layout(w, h)
	# Godot-only: the attack glitch's frame is the view (PIXI takes the world's bounds, clipped to the screen).
	_world_glitch.resize(w, h)
	_attack_filter.set_input_size(w, h)


## Android Back during the walk: the pause menu (Flow.pause decides whether it may open).
func back() -> void:
	_call_hook(hooks.on_menu)


## The TS `hook?.(this)`: nothing when absent; a hook that takes no parameter is called without the scene (JS ignores
## extra arguments, a Callable refuses them).
func _call_hook(h: Callable) -> void:
	if not h.is_valid():
		return
	if h.get_argument_count() == 0:
		h.call()
	else:
		h.call(self)


func update(dt: float) -> void:
	_time += dt
	world.begin_step()
	var input: SvInput = game.input
	if active:
		if input.consume("menu") and rules.state == "playing":
			_call_hook(hooks.on_menu)
		rules.update(dt, input)
		if rules.state == "playing":
			threats.update(dt, input)
			if ambush != null:
				ambush.update(dt)
			if rules.hunger.value <= Config.HUNGER.LOW_WARNING:
				_tip("eat", "EAT TREATS!")
	else:
		player.set_intent(0, 0)
	world.end_step(dt)
	# Voices from off screen stay readable: kept inside the view, below the HUD.
	var v: Depth.Rect = camera.view_rect()
	var top: float = Config.AMBUSH.VOICE_INSET.LANDSCAPE_TOP if Display.is_landscape(v.w, v.h) else Config.AMBUSH.VOICE_INSET.TOP
	var side: float = Config.AMBUSH.VOICE_INSET.SIDE
	fx.voices.keep_in = Depth.Rect.new(v.x + side, v.y + top, v.w - side * 2, v.h - top)
	# The popups made with `keep` (POLLUTION SURGE!) too.
	fx.popups.keep_in = fx.voices.keep_in
	# Held sideways they also keep off the thumbs' corners and off each other, off the banner's
	# GREEN ZONE / UNDER ATTACK while those show (a surge comes with them), and the popups off the
	# voices (GameFx places those first).
	var title: Variant = banner.title_boxes() if Display.is_landscape(v.w, v.h) else null
	var clear: Variant = null
	if Display.is_landscape(v.w, v.h):
		var out: Array[Depth.Rect] = []
		out.append_array(_keep_out_for(v.w, v.h))
		if title != null:
			var boxes: Array[Depth.Rect] = []
			boxes.assign(title)
			out.append_array(boxes)
		var moved: Array[Depth.Rect] = []
		for b: Depth.Rect in out:
			moved.push_back(Depth.Rect.new(v.x + b.x, v.y + b.y, b.w, b.h))
		clear = moved
	fx.voices.keep_clear = clear
	fx.popups.keep_clear = clear
	fx.update(dt)
	_update_attack_fx(dt)

	if not _end_notified and rules.state != "playing" and rules.ended_for > 1.1:
		_end_notified = true
		if rules.state == "complete":
			_call_hook(hooks.on_complete)
		else:
			_call_hook(hooks.on_game_over)


## What the kept popups keep out of on a `w` x `h` view held sideways (view px): the thumbs'
## corners, taller with the RUN button, the radar on the joystick's side (CONTROLS can change
## both mid-walk), MENU's label, and the Level box at the bottom of a tablet.
func _keep_out_for(w: float, h: float) -> Array[Depth.Rect]:
	var input: SvInput = game.input
	var run: bool = input.run_mode != "stick"
	var left: bool = input.left_handed
	var o: KeepOut = _keep_out
	if o != null and o.w == w and o.h == h and o.run == run and o.left == left:
		return o.boxes
	var boxes: Array[Depth.Rect] = GreenZoneHudLayout.landscape_keep_out(w, h, Config.AMBUSH.VOICE_INSET.LANDSCAPE_CORNER_W,
		Config.AMBUSH.VOICE_INSET.LANDSCAPE_CORNER_RUN_H if run else Config.AMBUSH.VOICE_INSET.LANDSCAPE_CORNER_H, left,
		Radar.RADAR_R)
	_keep_out = KeepOut.new(w, h, run, left, boxes)
	return boxes


## Sepia palette shift + glitch bursts on the world while the zone is under attack.
func _update_attack_fx(dt: float) -> void:
	var target: float = threats.director.intensity(map.health())
	var rate: float = 2.5 if target > _attack_fx else 0.8
	_attack_fx += (target - _attack_fx) * JsMath.min(1, rate * dt)
	if _attack_fx < 0.005 and target == 0:
		_attack_fx = 0
	if _burst > 0:
		_burst -= dt
	elif _attack_fx > 0 and SvRandom.random() < 0.006 + 0.02 * _attack_fx:
		_burst = 0.08 + SvRandom.random() * 0.15
	var f: GlitchFilter = _attack_filter
	f.time = _time
	f.sepia = JsMath.min(0.9, _attack_fx * 0.95)
	f.scanlines = _attack_fx * 0.35
	f.glitch = 0.35 + _attack_fx * 0.5 if _burst > 0 else 0.0
	f.rgb = 2 + _attack_fx * 2 if _burst > 0 else (1.0 if _attack_fx > 0.5 else 0.0)
	f.flash = 0
	if not active:
		return
	var want: bool = _attack_fx > 0
	# Godot-only: the TS's `worldRoot.filters` (see WorldGlitch).
	var has: bool = _world_glitch.is_on(world_root)
	if want and not has:
		_world_glitch.apply_to(world_root)
	elif not want and has:
		_world_glitch.remove_from(world_root)
	var pug: Critters.Bagnaskiz = threats.pug
	var hint: Variant = null
	if pug != null and pug.active:
		hint = "BARK AT BAGNASKIZ!" if game.input.using_touch else "BARK (J) AT BAGNASKIZ!"
	elif map.health() < threats.director.threshold:
		hint = "PEE TO HEAL THE ZONE!"
	banner.update(dt, hint)
	shout.update(dt)


## Godot-only: whether the world is drawn through the attack glitch (the TS's `worldRoot.filters` holding it).
func world_glitched() -> bool:
	return _world_glitch.is_on(world_root)


## Godot-only: the TS's `scene.worldRoot.filters = []` (WalkFlow.startPlaying): the world no longer drawn through the
## attack glitch.
func clear_world_filters() -> void:
	if _world_glitch.is_on(world_root):
		_world_glitch.remove_from(world_root)


func render(alpha: float, frame_dt: float) -> void:
	world.render(alpha, frame_dt)
	_exit_marker.render(_time)
	_draw_magnet_fields()
	controls.update(frame_dt)
	controls.set_pee_charges(rules.bladder.charges, rules.bladder.max_charges, rules.bladder.regen_fraction)
	controls.set_bark_ready(threats.bark_readiness)
	controls.set_energy(player.energy.fraction, player.can_run)
	hud.update(_hud_state(), frame_dt)


## Pulsing rings converging on nearby balls: shows the magnet pull area.
func _draw_magnet_fields() -> void:
	_magnet_rings.paint(threats.balls, player, _time)


func _hud_state() -> Hud.HudState:
	var st: Scoring.LevelStats = rules.stats
	var p: Zampano = player
	var radar: Array[Hud.RadarDot] = []
	for t: Items.Treat in rules.treats:
		var d: SvProjection.Vec2 = SvProjection.grid_vec_to_screen(t.gx - p.gx, t.gy - p.gy)
		if absf(d.x) < 260 and absf(d.y) < 260:
			radar.push_back(Hud.RadarDot.new(d.x, d.y, 0xff3b6b))
	for poop: Items.PoopPile in rules.poops:
		var d: SvProjection.Vec2 = SvProjection.grid_vec_to_screen(poop.gx - p.gx, poop.gy - p.gy)
		if not poop.cleaned:
			radar.push_back(Hud.RadarDot.new(d.x, d.y, 0x8a5422))
	for c: Critters.Cat in threats.cats:
		var d: SvProjection.Vec2 = SvProjection.grid_vec_to_screen(c.gx - p.gx, c.gy - p.gy)
		radar.push_back(Hud.RadarDot.new(d.x, d.y, 0x3ff0ff, 3.0))
	for b: Critters.Ball in threats.balls:
		var d: SvProjection.Vec2 = SvProjection.grid_vec_to_screen(b.gx - p.gx, b.gy - p.gy)
		radar.push_back(Hud.RadarDot.new(d.x, d.y, 0xffe23a, 2.0))
	var pug: Critters.Bagnaskiz = threats.pug
	if pug != null:
		var d: SvProjection.Vec2 = SvProjection.grid_vec_to_screen(pug.gx - p.gx, pug.gy - p.gy)
		radar.push_back(Hud.RadarDot.new(d.x, d.y, 0xff7a1f, 4.0, true))
	if ambush != null and ambush.revealed:
		for m: Ambush.Member in ambush.band:
			var d: SvProjection.Vec2 = SvProjection.grid_vec_to_screen(m.actor.gx - p.gx, m.actor.gy - p.gy)
			radar.push_back(Hud.RadarDot.new(d.x, d.y, 0xff7a1f, 3.0, true))
	var exit_at: SvProjection.Vec2 = SvProjection.grid_vec_to_screen(map.exit.x - p.gx, map.exit.y - p.gy)
	var s: Hud.HudState = Hud.HudState.new()
	s.pees = st.pees
	s.poops = st.poops
	s.treats = st.treats
	s.stars = rules.stars
	s.lives = st.lives
	s.hunger = rules.hunger.fraction
	s.score = st.score
	s.time = st.time
	s.zone_name = level_def["zoneName"]
	s.level = float(level_def["number"])
	s.radar = radar
	s.exit = Hud.Offset.new(exit_at.x, exit_at.y)
	return s


func exit() -> void:
	for e: Entity in entities:
		e.alive = false
	events.clear()
	# The MENU button belongs to Input (shared): off until the next HUD turns it on.
	hud.set_menu_enabled(false)
	# Pooled popup texts are out of the display tree: root.destroy does not reach them.
	fx.popups.destroy()
	fx.voices.destroy()
	# PIXI leaves a container's filters alone when it is destroyed: the world frees its curved
	# ground's filter (World.destroy, as a story stage's world does), the scene its attack glitch.
	world.destroy()
	_world_glitch.destroy()


## Debug/test summary.
func debug_state() -> Dictionary:
	var st: Scoring.LevelStats = rules.stats
	var stats: Dictionary = st.entries()
	stats["time"] = JsNumber.parse_decimal(JsMath.to_fixed(st.time, 1))
	var pug: Critters.Bagnaskiz = threats.pug
	return {
		"player": {"gx": JsNumber.parse_decimal(JsMath.to_fixed(player.gx, 2)),
			"gy": JsNumber.parse_decimal(JsMath.to_fixed(player.gy, 2)), "facing": player.facing, "state": player.state},
		"health": JsNumber.parse_decimal(JsMath.to_fixed(map.health(), 4)),
		"stars": rules.stars,
		"hunger": JsNumber.parse_decimal(JsMath.to_fixed(rules.hunger.value, 1)),
		"charges": rules.bladder.charges,
		"progress": JsNumber.parse_decimal(JsMath.to_fixed(map.progress_at(player.gx, player.gy), 3)),
		"state": rules.state,
		"stats": stats,
		"treatsLeft": float(rules.treats.size()),
		"attack": threats.director.state,
		"pug": {"state": pug.state, "hits": pug.hits} if pug != null else null,
		"ambush": ambush.director.phase if ambush != null else null,
		"cats": float(threats.cats.size()),
		"balls": float(threats.balls.size()),
	}


## Debug/test helper: teleport Zampanò.
func teleport(gx: float, gy: float) -> void:
	world.teleport(gx, gy)


# --- Godot-only: the walk alone, until the flow (phase 06) ------------------------------------------------------------

## The walk of `p_level_def` alone, as WalkFlow.play does it (src/core/flow/walkFlow.ts: `newGameScene`, the stack
## replaced, `startPlaying`): the loops stopped (a new run never inherits the previous run's siren), the scene built, its
## sounds bound (GreenZoneAudio), its hooks set, the stack replaced by it; then no filter on the world, the HUD shown,
## the scene active, the controls shown and enabled, the Green Zone's music. Its hooks stand for the flow's until phase
## 06: the end of the walk (`on_complete` and `on_game_over`, 1.1 s after it, when the TS's level end or game over would
## open) and the MENU button, Escape or Android Back (`on_menu`, the TS's pause, under its guard: the walk on top,
## active and playing) go back to the DEBUG menu (`back_to_debug_menu`). DEBUG > GREEN ZONE and `--skip=game` play the
## walk so. (The hooks take the scene as their parameter and hold nothing of it: no cycle.)
static func play_alone(p_game: Game, p_level_def: Dictionary) -> GameScene:
	# A new run (title, retry, restart) never inherits the previous run's siren.
	p_game.audio.stop_all_loops()
	var scene: GameScene = GameScene.new(p_game, p_level_def)
	GreenZoneAudio.bind_game_audio(scene.events, p_game.audio)
	var leave: Callable = func(s: GameScene) -> void: GameScene.back_to_debug_menu(p_game, s)
	var pause: Callable = func(s: GameScene) -> void:
		# WalkFlow.pause's guard.
		if p_game.scenes.top != s or not s.active or s.rules.state != "playing":
			return
		GameScene.back_to_debug_menu(p_game, s)
	scene.hooks.on_menu = pause
	scene.hooks.on_complete = leave
	scene.hooks.on_game_over = leave
	p_game.scenes.replace_all(scene)
	# startPlaying (nothing over the walk to pop yet).
	scene.clear_world_filters()
	scene.hud.root.visible = true
	scene.active = true
	scene.controls.root.visible = true
	scene.set_controls_enabled(true)
	p_game.audio.play_track("greenzone")
	return scene


## Godot-only, until the flow (phase 06): the walk `scene` played alone goes back to the DEBUG menu: its controls off at
## once and the joystick let go (as WalkFlow.pause and gameOver do), then a glitch (WalkFlow's `glitch`: its sound and
## the transition), the stack replaced by a new DebugMenuScene at its midpoint; the siren and the music stopped and the
## duck lifted there (the DEBUG menu is silent, as at boot). Nothing while a transition runs (a second press of MENU, or
## the end coming during it).
static func back_to_debug_menu(p_game: Game, scene: GameScene) -> void:
	if p_game.transition.busy:
		return
	scene.set_controls_enabled(false)
	p_game.input.joystick.active = false
	var mid: Callable = func() -> void:
		p_game.audio.stop_all_loops()
		p_game.audio.stop_music()
		p_game.audio.set_duck(1)
		p_game.scenes.replace_all(DebugMenuScene.new(p_game))
	p_game.audio.play("glitch")
	p_game.transition.play(mid)
