## Godot-only (no TS twin): the entity base and the entities of phase 04 (entities/entity.gd, prop.gd, building.gd,
## steed.gd). `screen_point`, `sync` (JsMath.round: halves up) and `screen_rect` against the TS over seeded states
## (fixture player/entity), `set_grid_position`, the id counter, CharacterAnimator's play/update against the TS
## (player/animator) and the frame its sprite shows, PropEntity's cull box and texture, every BuildingColumn of the city's
## and Venice's placements against Buildings.building_pieces, the Steed's step and saddle, and destroy().
extends TestCase

func _init() -> void:
	# The registered textures the entities show (built as the game builds them).
	if not Textures.textures.has("zampano_idle_S_0") or not Textures.textures.has("steed_0"):
		Build.build_global_textures("current")

# --- the entity base --------------------------------------------------------------------------------------------------

func test_screen_point_sync_and_screen_rect_as_the_ts() -> void:
	var rows: Array = Fixtures.load("player/entity")
	check(rows.size() > 100, "cases")
	var e: Entity = Entity.new()
	for row: Array in rows:
		e.prev_x = row[0]
		e.prev_y = row[1]
		e.prev_z = row[2]
		e.gx = row[3]
		e.gy = row[4]
		e.z = row[5]
		var alpha: float = row[6]
		e.cull_box = Depth.Rect.new(row[7], row[8], row[9], row[10])
		e.fade = row[11]
		var p: SvProjection.Vec2 = e.screen_point(alpha)
		e.sync(alpha)
		var r: Depth.Rect = e.screen_rect()
		var what: String = str(row.slice(0, 7))
		check_bits(p.x, row[12], "point x " + what)
		check_bits(p.y, row[13], "point y " + what)
		check_bits(e.pos_x, row[14], "position x " + what)
		check_bits(e.pos_y, row[15], "position y " + what)
		check_eq(e.position, Vector2(row[14], row[15]), "the node " + what)
		check_abs(e.modulate.a, row[11], 1e-7, "alpha " + what)
		check_bits(r.x, row[16], "rect x " + what)
		check_bits(r.y, row[17], "rect y " + what)
		check_bits(r.w, row[18], "rect w " + what)
		check_bits(r.h, row[19], "rect h " + what)
	e.free()

func test_sync_rounds_halves_up_as_math_round() -> void:
	var e: Entity = Entity.new()
	# (gx - gy) * 16 = 8.5 and -8.5; (gx + gy) * 8 = 4.25 and -4.25.
	e.set_grid_position(0.53125, 0.0)
	e.sync(1)
	check_bits(e.pos_x, 9.0, "8.5 -> 9")
	check_bits(e.pos_y, 4.0, "4.25 -> 4")
	e.set_grid_position(-0.53125, 0.0)
	e.sync(1)
	check_bits(e.pos_x, -8.0, "-8.5 -> -8 (round() would give -9)")
	check_bits(e.pos_y, -4.0, "-4.25 -> -4")
	# z lifts the point: 4.25 - 0.75 = 3.5 -> 4.
	e.set_grid_position(0.53125, 0.0)
	e.z = 0.75
	e.prev_z = 0.75
	e.sync(1)
	check_bits(e.pos_y, 4.0, "3.5 -> 4")
	e.free()

func test_set_grid_position_puts_the_previous_point_there_too() -> void:
	var e: Entity = Entity.new()
	e.z = 2.0
	e.prev_z = 1.0
	e.set_grid_position(3.25, -1.5)
	check_eq([e.gx, e.gy, e.prev_x, e.prev_y, e.z, e.prev_z], [3.25, -1.5, 3.25, -1.5, 2.0, 1.0])
	# Interpolation from there: half way to a new point.
	e.gx = 4.25
	var p: SvProjection.Vec2 = e.screen_point(0.5)
	var want: SvProjection.Vec2 = SvProjection.grid_to_screen(3.75, -1.5)
	check_bits(p.x, want.x)
	check_bits(p.y, want.y - 1.5)
	e.save_prev()
	check_eq([e.prev_x, e.prev_y, e.prev_z], [4.25, -1.5, 2.0])
	check_eq([e.alive, e.fadeable, e.fade, e.fade_target, e.off_stage, e.depth_bias], [true, false, 1.0, 1.0, false, 0.0])
	check_eq([e.cull_box.x, e.cull_box.y, e.cull_box.w, e.cull_box.h], [-16.0, -32.0, 32.0, 32.0])
	e.free()

func test_ids_count_up_from_one_in_creation_order() -> void:
	Entity.reset_ids_for_tests()
	var a: Entity = Entity.new()
	var b: Entity = Entity.new()
	var z: Zampano = Zampano.new(1.5, 1.5)
	check_eq([a.id, b.id, z.id], [1, 2, 3])
	# They sort as Sortables: by depth, then gx, then id.
	b.set_grid_position(0.5, 0.5)
	a.set_grid_position(0.5, 0.5)
	check(Depth.compare_depth(a, b) < 0, "the same place: the older first")
	check(Depth.compare_depth(z, a) > 0, "deeper")
	a.free()
	b.free()
	z.free()

func test_destroy_takes_it_out_of_its_parent_and_frees_it() -> void:
	var parent: Node2D = Node2D.new()
	var e: Entity = Entity.new()
	parent.add_child(e)
	e.destroy()
	check(not e.alive, "not alive")
	check_eq(parent.get_child_count(), 0, "out of its parent now")
	check(e.is_queued_for_deletion(), "freed at the end of the frame")
	parent.free()
	var lone: Zampano = Zampano.new(0.5, 0.5)
	lone.destroy()
	check(lone.is_queued_for_deletion() and not lone.alive, "without a parent too")
	# Freed now rather than at a frame's end the test runner never reaches (the deletion queue holds ids: safe).
	e.free()
	lone.free()

# --- the animator -----------------------------------------------------------------------------------------------------

func test_character_animator_plays_and_updates_as_the_ts() -> void:
	var rows: Array = Fixtures.load("player/animator")
	check(rows.size() > 100, "cases")
	var animators: Dictionary[String, Entity.CharacterAnimator] = {}
	for row: Array in rows:
		var key: String = row[0]
		if not animators.has(key):
			animators[key] = Entity.CharacterAnimator.new(key)
			# Its first frame: idle S 0, with that texture's anchor.
			var first: Textures.Tex = Textures.textures.get_tex(Manifest.texture_name(key, "idle", "S", 0))
			check(animators[key].sprite.texture == first.texture, "%s: idle S 0 at first" % key)
			check_eq(animators[key].sprite.offset, Vector2(-first.anchor_x, -first.anchor_y), "%s: its anchor" % key)
		var a: Entity.CharacterAnimator = animators[key]
		var op: Array = row[1]
		match str(op[0]):
			"play":
				a.play(op[1], "" if op[2] == null else str(op[2]), op[3])
			"update":
				a.update(op[1])
			"speed":
				a.speed = op[1]
		var what: String = "%s %s" % [key, str(op)]
		check_eq(a.anim, row[2], what)
		check_eq(a.dir, row[3], what)
		check_bits(a.time, row[4], "time " + what)
		check_bits(a.speed, row[5], "speed " + what)
		var frame: int = AnimationTiming.animation_frame(a.definition, a.time)
		check_eq(frame, int(row[6]), "frame " + what)
		check_eq(a.finished, row[7], "finished " + what)
		if str(op[0]) == "update":
			var tex: Textures.Tex = Textures.textures.get_tex(Manifest.texture_name(key, a.anim, a.dir, frame))
			check(a.sprite.texture == tex.texture, "the frame shown " + what)
	for a: Entity.CharacterAnimator in animators.values():
		a.sprite.free()

# --- props and buildings ----------------------------------------------------------------------------------------------

func test_a_prop_shows_its_registered_texture_with_its_box() -> void:
	# The Green Zone's palette as the game builds it (paletteForChapter(1, 'greenzone', LEVEL_1.palette): BakedPixels).
	Build.build_level_textures(BakedPixels.green_zone_palettes()[0])
	var cases: Array = [["tree", 1, 10.5, 12.5, true], ["bush", 0, 3.5, 4.5, false], ["fountain", 0, 0.5, 0.5, false],
		["exitLandmark", EnvironmentLandmarks.exit_landmark_variant("park", "NE", "front"), 7.5, 2.5, false]]
	for c: Array in cases:
		var kind: String = c[0]
		var prop: PropEntity = PropEntity.new(kind, c[1], c[2], c[3], null, c[4])
		var tex: Textures.Tex = Textures.textures.get_tex(Manifest.sprite_name(kind, c[1]))
		var def: Manifest.SpriteDef = Manifest.SPRITES[kind]
		check(prop.sprite.texture == tex.texture, kind)
		check_eq(prop.sprite.offset, Vector2(-tex.anchor_x, -tex.anchor_y), kind)
		check_eq([prop.cull_box.x, prop.cull_box.y, prop.cull_box.w, prop.cull_box.h],
			[-def.anchor_x, -def.anchor_y, float(def.w), float(def.h)], kind)
		check_eq([prop.kind, prop.map_prop, prop.fadeable, prop.gx, prop.gy, prop.prev_x, prop.prev_y], [kind, null, c[4], c[2], c[3], c[2], c[3]], kind)
		var s: SvProjection.Vec2 = SvProjection.grid_to_screen(c[2], c[3])
		check_eq([prop.pos_x, prop.pos_y], [JsMath.round(s.x), JsMath.round(s.y)], kind + ": placed by sync(1)")
		prop.free()
	var map: GameMap = GameMap.new(Level.load_level(Levels.LEVEL_1))
	var mp: GameMap.MapProp = null
	for q: GameMap.MapProp in map.props:
		if q.kind == "tree":
			mp = q
			break
	var on_map: PropEntity = PropEntity.new(mp.kind, 0, mp.x, mp.y, mp, true)
	check(on_map.map_prop == mp, "its map prop")
	on_map.free()

func _check_buildings(map_key: String) -> int:
	var sm: StoryMaps.StoryMap = StoryMaps.STORY_MAPS[map_key]
	var kinds: Array = []
	for p: Buildings.BuildingPlacement in sm.buildings:
		kinds.append(p.kind)
	Build.build_building_textures(StoryMaps.THEMES[sm.theme], kinds)
	var columns: int = 0
	for p: Buildings.BuildingPlacement in sm.buildings:
		var def: Buildings.BuildingDef = Buildings.BUILDINGS[p.kind]
		var whole: Textures.Tex = Textures.textures.get_tex(Buildings.building_texture(p.kind))
		var h: float = whole.region.h
		var pieces: Array[Buildings.BuildingPiece] = Buildings.building_pieces(p.i, p.j, def, whole.region.w, h)
		var cols: Array[BuildingColumn] = BuildingColumn.building_columns(p)
		var what: String = "%s %s at %d, %d" % [map_key, p.kind, int(p.i), int(p.j)]
		check_eq(cols.size(), int(def.a + def.b), what)
		check_eq(cols.size(), pieces.size(), what)
		if cols.is_empty():
			continue
		var group: BuildingColumn.BuildingGroup = cols[0].group
		check_eq(group.kind(), p.kind, what)
		check(group.placement == p and not group.hides, what)
		var centre: SvProjection.Vec2 = SvProjection.grid_to_screen(p.i + def.a / 2, p.j + def.b / 2)
		check_eq([group.centre.x, group.centre.y], [centre.x, centre.y], what)
		for k: int in mini(cols.size(), pieces.size()):
			var c: BuildingColumn = cols[k]
			var piece: Buildings.BuildingPiece = pieces[k]
			var at: String = "%s column %d" % [what, k]
			check(c.group == group and c.column == k and c.fadeable, at)
			check_eq([c.gx, c.gy, c.prev_x, c.prev_y], [piece.gx, piece.gy, piece.gx, piece.gy], at)
			check_eq([c.cull_box.x, c.cull_box.y, c.cull_box.w, c.cull_box.h], [-piece.anchor_x, -piece.anchor_y, piece.x1 - piece.x0, h], at)
			check_eq(c.sprite.offset, Vector2(-piece.anchor_x, -piece.anchor_y), at)
			var t: AtlasTexture = c.sprite.texture
			check(t != null and t.atlas == whole.region.texture, at + ": a piece of the building's page")
			if t != null:
				check_eq(t.region, Rect2(whole.region.x + piece.x0, whole.region.y, piece.x1 - piece.x0, h), at)
			var s: SvProjection.Vec2 = SvProjection.grid_to_screen(piece.gx, piece.gy)
			check_eq([c.pos_x, c.pos_y], [JsMath.round(s.x), JsMath.round(s.y)], at + ": placed by sync(1)")
			columns += 1
		for c: BuildingColumn in cols:
			c.free()
	return columns

func test_building_columns_are_the_buildings_pieces_city_and_venice() -> void:
	var city: int = _check_buildings("city")
	var venice: int = _check_buildings("venice")
	var st_marks: int = _check_buildings("stMarks")
	check(city > 660 and venice > 156 and st_marks > 29, "columns: %d, %d, %d" % [city, venice, st_marks])

func test_a_drawing_narrower_than_its_footprint_gives_one_error_and_no_column() -> void:
	# The TS throws out of buildingColumns at its first column ('building drawing narrower than its footprint'): here
	# building_pieces logs it once, and no column is made or left behind.
	var p: Buildings.BuildingPlacement = StoryMaps.STORY_MAPS["city"].buildings[0]
	var name: String = Buildings.building_texture(p.kind)
	var kept: Variant = Textures.textures.map.get(name)
	var narrow: Textures.Tex = Textures.Tex.new(
		Textures.Region.whole(ImageTexture.create_from_image(Image.create_empty(8, 8, false, Image.FORMAT_RGBA8))), 0.0, 8.0)
	Textures.textures.set_tex(name, narrow)
	var cols: Array[BuildingColumn] = []
	expect_errors(1, func() -> void: cols.append_array(BuildingColumn.building_columns(p)), "one error, as the TS's one throw")
	check(cols.is_empty(), "no column")
	if kept == null:
		Textures.textures.map.erase(name)
	else:
		Textures.textures.set_tex(name, kept)

# --- the steed --------------------------------------------------------------------------------------------------------

func test_the_steed_canters_turns_stands_and_carries_the_saddle() -> void:
	check_eq([Steed.STEED_FRAMES, Steed.STEED_SADDLE.x, Steed.STEED_SADDLE.y], [5, -1.0, -21.0])
	check_eq(Steed.STEED_SCHEME_INDEX, {"zampano": 0, "pierre": 1, "stpol": 2, "flanders": 3, "greek": 4})
	var s: Steed = Steed.new("pierre", 3)
	var body: Sprite2D = s.get_child(1)
	var shade: Sprite2D = s.get_child(0)
	check(body.texture == Textures.textures.get_tex("steed_5").texture, "its first frame: the stand of its housing")
	check_eq(body.scale, Vector2(3, 3))
	check_eq(shade.scale, Vector2(Config.STORY.RIDE.SHADOW_SCALE * 3, 3))
	check_abs(shade.modulate.a, 0.9, 1e-7)
	check(s.facing_right, "faces right at first")
	check_eq([s.saddle.x, s.saddle.y], [-3.0, -63.0], "standing: no lift")
	# Cantering: one stride frame every STRIDE * factor tiles, frames 1..4 in turn.
	var dt: float = 1.0 / 60.0
	var stride: float = 0.0
	var frames: Array[int] = []
	for k: int in 120:
		s.step(dt, 5.0, 10.0)
		stride += (5.0 * dt) / (Config.STORY.RIDE.STRIDE * 3)
		frames.append(s._frame)
		check_eq(s._frame, 1 + int(JsMath.rem(floorf(stride), 4.0)), "frame at step %d" % k)
	check(frames.has(1) and frames.has(2) and frames.has(3) and frames.has(4), "every stride frame")
	check(body.texture == Textures.textures.get_tex("steed_%d" % (5 + s._frame)).texture, "the frame shown")
	# The push lifts the rider a pixel (times the factor) on frames 1 and 3.
	var lifted: float = -3.0 if s._frame == 1 or s._frame == 3 else 0.0
	check_eq([s.saddle.x, s.saddle.y], [-3.0, -63.0 + lifted])
	# Turning: past TURN px/s only; standing still keeps the side.
	s.step(dt, 5.0, -Config.STORY.RIDE.TURN)
	check(s.facing_right, "at -TURN: still right")
	s.step(dt, 5.0, -Config.STORY.RIDE.TURN - 0.01)
	check(not s.facing_right and body.scale.x == -3.0, "past -TURN: left")
	check_eq(s.saddle.x, 3.0, "the saddle mirrored")
	# Slower than STILL: it stands only after STAND s.
	var before: int = s._frame
	s.step(Config.STORY.RIDE.STAND / 2, 0.0, 0.0)
	check_eq(s._frame, before, "not yet")
	s.step(Config.STORY.RIDE.STAND / 2, 0.0, 0.0)
	check_eq(s._frame, 0, "stands")
	check(body.texture == Textures.textures.get_tex("steed_5").texture, "the stand shown")
	s.face_side(true)
	check(s.facing_right and body.scale.x == 3.0, "face_side")
	s.free()
	# On Zampanò: drawn under his body, over his (hidden) shadow; off again.
	var z: Zampano = Zampano.new(2.5, 2.5)
	z.mount("greek")
	check(z.mounted and z.get_child(1) is Steed and z.get_child(2) == z.animator.sprite, "under him")
	check(not z.shadow.visible, "his shadow hidden")
	check_eq([z.cull_box.x, z.cull_box.y, z.cull_box.w, z.cull_box.h], [-26.0, -62.0, 52.0, 66.0])
	var steed: Steed = z._steed
	z.mount("pierre")
	check(z._steed == steed, "one horse at a time")
	z.dismount()
	check(not z.mounted and z.shadow.visible and z.get_child_count() == 2, "off")
	check(steed.is_queued_for_deletion(), "the horse freed")
	steed.free()
	check_eq([z.cull_box.x, z.cull_box.y, z.cull_box.w, z.cull_box.h], [-15.0, -32.0, 30.0, 35.0])
	z.free()
