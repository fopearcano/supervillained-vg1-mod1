## Godot-only (no TS twin): the World (godot/src/core/stage/world.gd) with its camera, map renderer and curved world
## (world_curve.gd) against the TS's, fixtures of scripts/godot/dump/stage.dump.ts (`world_<key>`, `walk_<key>`:
## computed with src/core/stage/world.ts in the booted game, bank "new") for the Green Zone, venice and city:
## - the entities the World makes (kind, variant, grid position, fadeable, depth bias, cull box: FNV-1a, count, how
##   many of each kind, the first and last as rows), walkableBounds(4), the camera's bounds, hidesSpot over seeded spots;
## - a 600-step walk of a seeded input, Zampanò driven as the Green Zone scene drives him (begin_step, set_intent,
##   update_movement, end_step, then render(1, 1/60), the view 200 x 430): per step his gx, gy and the camera's x, y
##   (continuous, within 1e-6: README, section 6), his facing, the view's origin, the entities drawn in draw order
##   (the object layer's visible children: kind, position, fade) and how many are faded (discrete, exactly);
## - the same walk curved and as a globe (OPTIONS > WORLD): WorldCurve.begin's reach and the drawn entities where the
##   drop moved them;
## - `world_extras`: Standing things through flat, curved and globe frames (stand layer, home, removed, destroyed), the
##   camera on another entity and a teleport, the backdrop's tiling, replaceBuilding on the city (refused, done, a
##   no-op) and hidesSpot with things to ignore.
## And what the TS shows only on screen: the ground layer drawn through the curve's viewport while curved, back home flat.
extends TestCase

const VIEW_W: float = 200
const VIEW_H: float = 430
const DIRS: Array = [[1, 0], [-1, 0], [0, 1], [0, -1], [0.6, 0.8], [-0.6, 0.8], [0.8, -0.6], [-0.8, -0.6], [0, 0]]
const WALKS: Array = [["greenzone", 0.0], ["venice", 3.0], ["city", 7.0]]
const HIDE_SPOTS: int = 150

var _bank_was: String = ""

func _init() -> void:
	_bank_was = EnvironmentArt.active
	# The registered textures the entities show (built as the game builds them).
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)


## The walk's input (the dump's Walker).
class Walker extends RefCounted:
	var rng: Rng
	var mx: float = 0.0
	var my: float = 0.0
	var run: bool = false
	var analog: bool = false

	func _init(seed_value: float) -> void:
		rng = Rng.new(seed_value)

	func step(w: World) -> void:
		if rng.next() < 0.04:
			var dir: Array = DIRS[floori(rng.next() * DIRS.size())]
			var mag: float = 0.5 if rng.next() < 0.3 else 1.0
			mx = float(dir[0]) * mag
			my = float(dir[1]) * mag
			run = rng.next() < 0.3
			analog = rng.next() < 0.5
		w.begin_step()
		w.player.set_intent(mx, my, run, analog)
		w.player.update_movement(1.0 / 60.0, w.map)
		w.end_step(1.0 / 60.0)


func _stage(key: String, chapter: float) -> StageCases.Stage:
	return StageCases.green_zone() if key == "greenzone" else StageCases.story_stage(key, chapter)

## The World a scene makes for the stage (`shape`: the WORLD look's, null for flat), its camera set as the dump's.
func _world_for(s: StageCases.Stage, shape: Variant) -> World:
	var opts: World.WorldOptions = World.WorldOptions.new()
	opts.curve = func() -> Variant: return shape
	if s.story:
		opts.player_skin = "zampano"
		opts.forest = true
		opts.floor_design = s.design
		opts.apron = s.apron
		opts.buildings = s.buildings
		opts.top_reach = Camera.TopReach.new(Config.CAMERA.STORY_TOP_REACH, Config.CAMERA.LANDSCAPE_STORY_TOP_REACH)
	var w: World = World.new(s.level, s.palette, opts)
	w.camera.set_view(VIEW_W, VIEW_H)
	w.snap_camera()
	return w

static func _kind_of(e: Entity) -> String:
	if e is Zampano:
		return "player"
	if e is BuildingColumn:
		var c: BuildingColumn = e
		return "building:%s:%d" % [c.group.kind(), c.column]
	if e is PropEntity:
		return (e as PropEntity).kind
	return "?"

static func _variant_of(e: Entity) -> int:
	if not e is PropEntity:
		return -1
	var p: PropEntity = e
	for v: int in Manifest.SPRITES[p.kind].variants:
		if p.sprite.texture == Textures.textures.get_tex(Manifest.sprite_name(p.kind, v)).texture:
			return v
	return -2

static func _entity_text(e: Entity) -> String:
	var c: Depth.Rect = e.cull_box
	return "%s,%d,%s,%s,%s,%s,%s,%s,%s,%s;" % [_kind_of(e), _variant_of(e), StageCases.n(e.gx), StageCases.n(e.gy),
		str(e.fadeable), StageCases.n(e.depth_bias), StageCases.n(c.x), StageCases.n(c.y), StageCases.n(c.w), StageCases.n(c.h)]

static func _entity_row(e: Entity) -> Array:
	var c: Depth.Rect = e.cull_box
	return [_kind_of(e), float(_variant_of(e)), e.gx, e.gy, e.fadeable, e.depth_bias, c.x, c.y, c.w, c.h]

## The drawn entities in draw order: the object layer's visible children.
static func _drawn(w: World) -> Array[Entity]:
	var out: Array[Entity] = []
	for ch: Node in w.object_layer.get_children():
		var e: Entity = ch as Entity
		if e != null and e.visible:
			out.append(e)
	return out

static func _drawn_text(list: Array[Entity]) -> String:
	var parts: PackedStringArray = PackedStringArray()
	for e: Entity in list:
		parts.append("%s,%s,%s,%s;" % [_kind_of(e), StageCases.n(e.pos_x), StageCases.n(e.pos_y),
			StageCases.n(e.fade) if e.fadeable else "-"])
	return "".join(parts)

func _check_rect(got: Depth.Rect, want: Dictionary, msg: String) -> void:
	check_bits(got.x, Fixtures.num(want["x"]), msg + " x")
	check_bits(got.y, Fixtures.num(want["y"]), msg + " y")
	check_bits(got.w, Fixtures.num(want["w"]), msg + " w")
	check_bits(got.h, Fixtures.num(want["h"]), msg + " h")


func test_worlds_and_their_walks_match_the_ts() -> void:
	EnvironmentArt.preload_environment_art("new")
	for walk: Array in WALKS:
		_world_case(walk[0], walk[1])
	EnvironmentArt.preload_environment_art(_bank_was)

func _world_case(key: String, chapter: float) -> void:
	var data: Variant = Fixtures.load("stage/world_" + key)
	var values: PackedFloat64Array = Fixtures.doubles("stage/walk_%s.bin" % key)
	if data == null or values.is_empty():
		check(false, "fixture stage/world_" + key)
		return
	var s: StageCases.Stage = _stage(key, chapter)
	Entity.reset_ids_for_tests()
	var w: World = _world_for(s, null)
	# The entities as made.
	var texts: PackedStringArray = PackedStringArray()
	var kinds: Dictionary = {}
	for e: Entity in w.entities:
		texts.append(_entity_text(e))
		kinds[_kind_of(e)] = float(kinds.get(_kind_of(e), 0.0)) + 1.0
	check_eq([StageCases.fnv("".join(texts)), w.entities.size()], StageCases.ints(data["entities"]), key + ": entities")
	check_eq(kinds, data["kinds"], key + ": kinds")
	var first: Array = []
	for e: Entity in w.entities.slice(0, 8):
		first.append(_entity_row(e))
	check_eq(first, data["first"], key + ": the first entities")
	var last: Array = []
	for e: Entity in w.entities.slice(-3):
		last.append(_entity_row(e))
	check_eq(last, data["last"], key + ": the last entities")
	_check_rect(w.walkable_bounds(4), data["walkable"], key + ": walkableBounds")
	_check_rect(w.camera.bounds, data["camera"], key + ": the camera's bounds")
	var hides_rng: Rng = Rng.new(4703)
	var walkable: Array = []
	for j: int in w.map.height:
		for i: int in w.map.width:
			if w.map.is_walkable(i, j):
				walkable.append([i, j])
	var hides: String = ""
	var box: Depth.Rect = Depth.Rect.new(-10, -30, 20, 30)
	for k: int in HIDE_SPOTS:
		var t: Array = walkable[floori(hides_rng.next() * walkable.size())]
		hides += "1" if w.hides_spot(int(t[0]) + hides_rng.next(), int(t[1]) + hides_rng.next(), box) else "0"
	check_eq(hides, data["hides"], key + ": hidesSpot")
	# The walk, flat.
	var seed_value: float = data["seed"]
	var steps: Array = data["steps"]
	var samples: Dictionary = {}
	for sm: Array in data["samples"]:
		samples[int(sm[0])] = sm[1]
	var walker: Walker = Walker.new(seed_value)
	var worst: float = 0.0
	var first_diff: String = ""
	for k: int in steps.size():
		walker.step(w)
		var view: Depth.Rect = w.render(1, 1.0 / 60.0)
		var list: Array[Entity] = _drawn(w)
		var got_c: Array[float] = [w.player.gx, w.player.gy, w.camera.x, w.camera.y]
		for f: int in 4:
			var diff: float = absf(got_c[f] - values[k * 4 + f])
			worst = maxf(worst, diff)
			if not (diff <= 1e-6) and first_diff == "":
				first_diff = "step %d continuous field %d: got %s, expected %s" % [k, f, got_c[f], values[k * 4 + f]]
		var faded: int = 0
		for e: Entity in list:
			if e.fade < 1.0:
				faded += 1
		var want: Array = steps[k]
		var got: Array = [w.player.facing, view.x, view.y, float(list.size()), float(StageCases.fnv(_drawn_text(list))), float(faded)]
		if got != want and first_diff == "":
			first_diff = "step %d: got %s, expected %s (largest continuous difference before it %s)" % [k, got, want, worst]
		if samples.has(k):
			var rows: Array = []
			for e: Entity in list.slice(0, 25):
				rows.append([_kind_of(e), e.pos_x, e.pos_y, e.fade if e.fadeable else "-"])
			check_eq(rows, samples[k], "%s: the drawn entities at step %d" % [key, k])
	check(first_diff == "", "%s, flat: %s" % [key, first_diff])
	check_eq(w.entities.size(), int(data["entities_after"]), key + ": entities after the walk")
	_free_world(w)
	# The same walk in each curved look.
	for look: String in ["curved", "globe"]:
		var shape: Variant = Config.WORLD_CURVE.CURVED if look == "curved" else Config.WORLD_CURVE.GLOBE
		var cw: World = _world_for(s, shape)
		var lw: Walker = Walker.new(seed_value)
		var rows: Array = data[look]
		var diff_at: String = ""
		for k: int in rows.size():
			lw.step(cw)
			var view: Depth.Rect = cw.render(1, 1.0 / 60.0)
			var reach: float = SvCurve.curve_reach(cw.curve._curve, view.w, view.h, cw.curve._lift)
			var list: Array[Entity] = _drawn(cw)
			var got: Array = [reach, float(list.size()), float(StageCases.fnv(_drawn_text(list)))]
			if got != rows[k] and diff_at == "":
				diff_at = "step %d: got %s, expected %s" % [k, got, rows[k]]
		check(diff_at == "", "%s, %s: %s" % [key, look, diff_at])
		_free_world(cw)


## World.destroy() queues the nodes (queue_free): the test runner never flushes the queue, so they are freed here.
static func _free_world(w: World) -> void:
	var display: Sprite2D = w.curve._filter.display if w.curve._filter != null else null
	w.destroy()
	w.root.free()
	if display != null and is_instance_valid(display):
		display.free()


## While curved, the ground layer is drawn through the curve's viewport (the display in its place, the area following
## the view); flat again, it is back where it stood and the viewport is no longer drawn.
func test_the_ground_goes_through_the_curve_viewport_only_while_curved() -> void:
	EnvironmentArt.preload_environment_art("new")
	var look: Array = [null]
	var s: StageCases.Stage = StageCases.green_zone()
	var opts: World.WorldOptions = World.WorldOptions.new()
	opts.curve = func() -> Variant: return look[0]
	var w: World = World.new(s.level, s.palette, opts)
	w.camera.set_view(VIEW_W, VIEW_H)
	w.snap_camera()
	var index: int = w.ground_layer.get_index()
	w.render(1, 1.0 / 60.0)
	check(w.ground_layer.get_parent() == w.root, "flat: the ground in the world's root")
	check(not w.curve.on and not w.curve.wanted, "flat")
	look[0] = Config.WORLD_CURVE.CURVED
	check(w.curve.wanted, "wanted from now on")
	var view: Depth.Rect = w.render(1, 1.0 / 60.0)
	check(w.curve.on, "curved")
	var f: CurveFilter = w.curve._filter
	check(f != null and w.ground_layer.get_parent() == f.viewport, "curved: the ground drawn in the viewport")
	check(f.display.get_parent() == w.root and f.display.get_index() == index, "the display where the ground stood")
	var reach: float = SvCurve.curve_reach(w.curve._curve, view.w, view.h, w.curve._lift)
	check(reach > 0.0, "a reach above the view")
	check_eq(f.viewport.size, Vector2i(int(view.w), int(view.h + reach)), "the viewport is the view and the reach")
	check_eq(f.display.position, Vector2(view.x, view.y - reach), "the display at the area's top-left")
	# (Its canvas transform and the display's texture are set once the world is on a stage: the viewport's canvas exists
	# only inside the tree, which the test runner has none of; the screens and the smoke's stages show them.)
	check_eq(f.viewport.render_target_update_mode, SubViewport.UPDATE_ALWAYS, "drawn every frame")
	check_eq(f.material.get_shader_parameter("uCentre"), Vector2(view.w / 2, view.h / 2 + reach), "the dome's centre in the area")
	look[0] = null
	w.render(1, 1.0 / 60.0)
	check(w.ground_layer.get_parent() == w.root and w.ground_layer.get_index() == index, "flat again: the ground back home")
	check(f.display.get_parent() == null, "the display out")
	check_eq(f.viewport.render_target_update_mode, SubViewport.UPDATE_DISABLED, "the viewport no longer drawn")
	_free_world(w)
	EnvironmentArt.preload_environment_art(_bank_was)


## The painter's sort is applied as the object layer's child order: the visible entities first, back to front.
func test_the_visible_entities_are_drawn_back_to_front() -> void:
	EnvironmentArt.preload_environment_art("new")
	var s: StageCases.Stage = StageCases.green_zone()
	var w: World = _world_for(s, null)
	w.render(1, 1.0 / 60.0)
	var list: Array[Entity] = _drawn(w)
	check(list.size() > 10, "something drawn")
	for k: int in list.size():
		check_eq(list[k].get_index(), k, "the %d-th drawn is the %d-th child" % [k, k])
		if k > 0:
			check(Depth.compare_depth(list[k - 1], list[k]) <= 0.0, "in depth order at %d" % k)
	_free_world(w)
	EnvironmentArt.preload_environment_art(_bank_was)


# --- world_extras: what the walks leave out -------------------------------------------------------------------------

## A Standing thing (the dump's Stand; the walk's fire in the game): its stand() calls, the drop at its point or "null".
class Stand extends Node2D:
	var px: float
	var py: float
	var calls: Array = []

	func _init(p_px: float, p_py: float) -> void:
		px = p_px
		py = p_py

	func stand(ground: Variant) -> void:
		calls.append("null" if ground == null else (ground as SvCurve.CurvedGround).drop_at(px, py))

## The backdrop (the TS TilingSprite) as the dump writes it: [x, y, width, height, tilePosition x, y], null for none.
static func _backdrop_row(w: World) -> Variant:
	var b: World.Backdrop = w._backdrop
	if b == null:
		return null
	return [float(b.position.x), float(b.position.y), b.area_w, b.area_h, b.tile_x, b.tile_y]

## The fixture's backdrop row (null, or six numbers: ±0 compare equal, as they draw the same).
func _check_backdrop(got: Variant, want: Variant, msg: String) -> void:
	if want == null or got == null:
		check_eq(got == null, want == null, msg + ": a backdrop")
		return
	check_eq(got, want, msg)

## The Green Zone with its WORLD look switched frame by frame (STAND_FRAMES): four Standing things go to the stand
## layer while curved and home when flat (at their index, or the end of a shorter container), one removed, one
## destroyed; Zampanò lifted (z 9.5) meanwhile, where the drop puts him and what is drawn; then the camera on a fountain
## while Zampanò walks, and a teleport.
func test_standing_things_a_camera_target_and_a_teleport_as_the_ts() -> void:
	var data: Variant = Fixtures.load("stage/world_extras")
	if data == null:
		check(false, "fixture stage/world_extras")
		return
	EnvironmentArt.preload_environment_art("new")
	var s: StageCases.Stage = StageCases.green_zone()
	var look: Array = [null]
	var opts: World.WorldOptions = World.WorldOptions.new()
	opts.curve = func() -> Variant: return look[0]
	var w: World = World.new(s.level, s.palette, opts)
	w.camera.set_view(VIEW_W, VIEW_H)
	w.snap_camera()
	var px: float = (w.map.start.x - w.map.start.y) * 16
	var py: float = (w.map.start.x + w.map.start.y) * 8
	var a: Stand = Stand.new(px, py)
	var b: Stand = Stand.new(px + 40, py - 20)
	var c: Stand = Stand.new(px - 30, py + 60)
	var e: Stand = Stand.new(px, py + 100)
	var things: Array[Stand] = [a, b, c, e]
	w.decal_layer.add_child(Node2D.new())
	w.decal_layer.add_child(a)
	w.decal_layer.add_child(Node2D.new())
	w.decal_layer.add_child(b)
	w.map_renderer.root.add_child(c)
	for t: Stand in things:
		w.add_standing(t)
	w.add_standing(a)
	var names: Dictionary = {w.decal_layer: "decal", w.stand_layer: "stand", w.map_renderer.root: "map"}
	var frames: Array = data["standing"]
	check_eq(frames.size(), 12, "frames")
	# Zampanò lifted (z: the curve holds his feet, below z, and drops him by the drop there).
	w.player.z = 9.5
	for f: int in frames.size():
		var want: Array = frames[f]
		var look_name: Variant = want[0]
		look[0] = Config.WORLD_CURVE.CURVED if look_name == "curved" else (Config.WORLD_CURVE.GLOBE if look_name == "globe" else null)
		var event: String = want[1]
		if event == "drop-filler":
			var first: Node = w.decal_layer.get_child(0)
			w.decal_layer.remove_child(first)
			first.free()
		elif event == "remove-b":
			w.remove_standing(b)
		elif event == "destroy-c":
			# PIXI's c.destroy(): out of its container now, freed later (as Entity.destroy).
			c.get_parent().remove_child(c)
			c.queue_free()
		w.render(1, 1.0 / 60.0)
		var at: String = "frame %d (%s %s)" % [f, look_name, event]
		check_eq(w._standing.size(), int(want[2]), at + ": things held")
		for k: int in things.size():
			var t: Stand = things[k]
			var row: Array = want[3][k]
			var parent: Node = t.get_parent()
			var label: String = "abce"[k]
			check_eq(str(names.get(parent, "other")) if parent != null else "none", row[0], "%s: %s's container" % [at, label])
			check_eq(t.get_index() if parent != null else -1, int(row[1]), "%s: %s's index" % [at, label])
			var calls: Array = row[2]
			check_eq(t.calls.size(), calls.size(), "%s: %s's stand() calls" % [at, label])
			for n: int in mini(t.calls.size(), calls.size()):
				if calls[n] is String or t.calls[n] is String:
					check_eq(t.calls[n], calls[n], "%s: %s's call %d" % [at, label, n])
				else:
					check_near(t.calls[n], calls[n], "%s: %s's drop" % [at, label])
			t.calls.clear()
		var list: Array[Entity] = _drawn(w)
		check_eq([w.player.pos_x, w.player.pos_y, float(list.size()), float(StageCases.fnv(_drawn_text(list)))],
			[want[4][0], want[4][1], want[5], want[6]], at + ": Zampanò lifted, and what is drawn")
	w.player.z = 0.0
	look[0] = null
	# The camera on another entity (the first fountain) while Zampanò walks.
	var tc: Dictionary = data["target"]
	var target: Entity = w.entities[int(tc["index"])]
	check(target is PropEntity and (target as PropEntity).kind == "fountain", "the target is the first fountain")
	w.camera_target = target
	var follow: Array = tc["follow"]
	var diff_at: String = ""
	for k: int in follow.size():
		# Zampanò walks on (the look-ahead is his, never the target's): down-right, then left, running at the end.
		var half: bool = k < follow.size() / 2.0
		w.begin_step()
		w.player.set_intent(0.6 if half else -1.0, 0.8 if half else 0.0, k >= 30, false)
		w.player.update_movement(1.0 / 60.0, w.map)
		w.end_step(1.0 / 60.0)
		var v: Depth.Rect = w.render(0.5, 1.0 / 60.0)
		var want: Array = follow[k]
		var got_f: Array[float] = [w.camera.x, w.camera.y, v.x, v.y, w.player.gx, w.player.gy]
		for f: int in got_f.size():
			var discrete: bool = f == 2 or f == 3
			var ok: bool = got_f[f] == float(want[f]) if discrete else absf(got_f[f] - float(want[f])) <= 1e-6
			if not ok and diff_at == "":
				diff_at = "step %d field %d: got %s, expected %s" % [k, f, got_f, want]
	check(diff_at == "", "the camera on the fountain: " + diff_at)
	w.camera_target = null
	w.teleport(w.map.start.x + 4.25, w.map.start.y - 3.5)
	var tp: Array = tc["teleported"]
	var cam: Camera = w.camera
	var got_tp: Array[float] = [w.player.gx, w.player.gy, cam.x, cam.y, cam.prev_x, cam.prev_y]
	for f: int in got_tp.size():
		check_bits(got_tp[f], float(tp[f]), "teleported, field %d" % f)
	check_eq([cam.clamped_x, cam.clamped_y], [tp[6], tp[7]], "teleported: the clamps")
	var tv: Depth.Rect = w.render(1, 1.0 / 60.0)
	check_eq([tv.x, tv.y], tc["view"], "the view after the teleport")
	_check_backdrop(_backdrop_row(w), tc["backdrop"], "the backdrop after the teleport")
	_free_world(w)
	for t: Stand in things:
		if is_instance_valid(t):
			t.free()
	EnvironmentArt.preload_environment_art(_bank_was)


## The backdrop (TERRAIN_BACKDROP tiled behind the ground) over the view, its tiles offset by -round(view / 5): in each
## world after its first render, and in venice after two teleports.
func test_the_backdrop_tiles_as_the_ts() -> void:
	var data: Variant = Fixtures.load("stage/world_extras")
	if data == null:
		check(false, "fixture stage/world_extras")
		return
	EnvironmentArt.preload_environment_art("new")
	var backdrop: Dictionary = data["backdrop"]
	var teleports: Array = data["teleports"]
	for walk: Array in WALKS:
		var key: String = walk[0]
		var w: World = _world_for(_stage(key, walk[1]), null)
		w.render(1, 1.0 / 60.0)
		var rows: Array = [_backdrop_row(w)]
		if key == "venice":
			for t: Array in teleports:
				w.teleport(w.map.start.x + float(t[0]), w.map.start.y + float(t[1]))
				w.render(1, 1.0 / 60.0)
				rows.append(_backdrop_row(w))
		var want: Array = backdrop[key]
		check_eq(rows.size(), want.size(), key + ": rows")
		for k: int in mini(rows.size(), want.size()):
			_check_backdrop(rows[k], want[k], "%s: backdrop %d" % [key, k])
		_free_world(w)
	EnvironmentArt.preload_environment_art(_bank_was)


## replaceBuilding on the city (7.9: the Hercules gone from his pedestal): refused for another footprint (the TS's
## throw: its message, nothing changed), then hercules drawn as pedestal (the buildings' kinds, the entities, the new
## columns last), a second time nothing left to replace; the drawn view beside it; hidesSpot ignoring every column.
func test_replace_building_and_hides_spot_ignoring_as_the_ts() -> void:
	var data: Variant = Fixtures.load("stage/world_extras")
	if data == null:
		check(false, "fixture stage/world_extras")
		return
	EnvironmentArt.preload_environment_art("new")
	var r: Dictionary = data["replace"]
	var w: World = _world_for(_stage("city", 7.0), null)
	var entity_hash: Callable = func() -> Array:
		var texts: PackedStringArray = PackedStringArray()
		for e: Entity in w.entities:
			texts.append(_entity_text(e))
		return [StageCases.fnv("".join(texts)), w.entities.size()]
	var herc: Buildings.BuildingDef = Buildings.BUILDINGS["hercules"]
	var other: String = ""
	for k: String in Buildings.BUILDINGS:
		var def: Buildings.BuildingDef = Buildings.BUILDINGS[k]
		if def.a != herc.a or def.b != herc.b:
			other = k
			break
	check_eq(other, r["other"], "the first kind of another footprint")
	var hercules: BuildingColumn.BuildingGroup = null
	for g: BuildingColumn.BuildingGroup in w.buildings:
		if g.kind() == "hercules":
			hercules = g
			break
	check(hercules != null, "the city has its Hercules")
	if hercules == null:
		_free_world(w)
		EnvironmentArt.preload_environment_art(_bank_was)
		return
	var before: int = logged_errors.size()
	w.replace_building("hercules", str(r["other"]))
	var logged: int = logged_errors.size() - before
	check_eq(logged, 1, "another footprint: one error")
	var text: String = logged_errors[before] if logged >= 1 else ""
	logged_errors.resize(before)
	check(text.contains(str(r["error"])), "the TS's message: %s in %s" % [r["error"], text])
	check_eq(entity_hash.call(), StageCases.ints(r["afterError"]), "nothing changed")
	w.replace_building("hercules", "pedestal")
	var kinds: Array = []
	for g: BuildingColumn.BuildingGroup in w.buildings:
		kinds.append(g.kind())
	check_eq(kinds, r["kinds"], "the buildings' kinds")
	check_eq(entity_hash.call(), StageCases.ints(r["entities"]), "the entities")
	var last: Array = []
	for e: Entity in w.entities.slice(-4):
		last.append(_entity_row(e))
	check_eq(last, r["last"], "the pedestal's columns, last")
	w.replace_building("hercules", "pedestal")
	check_eq(entity_hash.call(), StageCases.ints(r["again"]), "again: nothing left to replace")
	w.teleport(hercules.placement.i + 3.5, hercules.placement.j + 3.5)
	var rv: Depth.Rect = w.render(1, 1.0 / 60.0)
	var list: Array[Entity] = _drawn(w)
	check_eq([rv.x, rv.y, float(list.size()), float(StageCases.fnv(_drawn_text(list)))], r["drawn"], "drawn beside it")
	var ignore: Array[Entity] = []
	for e: Entity in w.entities:
		if e is BuildingColumn:
			ignore.append(e)
	var walkable: Array = []
	for j: int in w.map.height:
		for i: int in w.map.width:
			if w.map.is_walkable(i, j):
				walkable.append([i, j])
	var rng: Rng = Rng.new(4705)
	var box: Depth.Rect = Depth.Rect.new(-10, -30, 20, 30)
	var hides: String = ""
	for k: int in HIDE_SPOTS:
		var t: Array = walkable[floori(rng.next() * walkable.size())]
		hides += "1" if w.hides_spot(int(t[0]) + rng.next(), int(t[1]) + rng.next(), box, ignore) else "0"
	check_eq(hides, r["hides"], "hidesSpot ignoring the columns")
	_free_world(w)
	EnvironmentArt.preload_environment_art(_bank_was)
