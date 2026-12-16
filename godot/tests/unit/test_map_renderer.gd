## Godot-only (no TS twin): the map renderer (godot/src/core/stage/map_renderer.gd) against the TS's, fixtures of
## scripts/godot/dump/stage.dump.ts (computed with src/core/stage/mapRenderer.ts in the booted game):
## - `renderer`: every story stage and the Green Zone in both art banks, built as the game builds them (StageCases):
##   every map chunk's draws in order (FNV-1a of "name,x,y;" and the count), the chunks, the bounds, the apron's
##   tiles and draws `cover` gives for four views, the chunks `update` culls; the first chunk's first draws with their
##   anchors (the first bank);
## - `pollution`: LEVEL_1 through a seeded stampDirt / clean / map.update sequence, each followed by the renderer's
##   update: the base tint, the dirt and fresh overlays' alphas of every changed tile (the dirt's exactly, the fresh
##   one's through pow: check_near) and the overlays' draw order;
## - `animated`: the tall grass, water and deep tiles' frames over seeded frame times (LEVEL_1, venice).
## And what the TS shows only on screen: a chunk's records in draw order, redrawn only on a change, an overlay's place.
extends TestCase

var _bank_was: String = ""

func _init() -> void:
	_bank_was = EnvironmentArt.active

## The art bank `bank` active (as the dump's page switches it).
func _use_bank(bank: String) -> void:
	EnvironmentArt.preload_environment_art(bank)

## The bank the suite found, back.
func _restore_bank() -> void:
	EnvironmentArt.preload_environment_art(_bank_was)


func test_every_map_draws_its_chunks_and_apron_as_the_ts() -> void:
	var data: Variant = Fixtures.load("stage/renderer")
	if data == null:
		return
	var chapters: Dictionary = data["chapters"]
	var stages: Dictionary = {}
	var done: int = 0
	for row: Dictionary in data["maps"]:
		var bank: String = row["bank"]
		if not stages.has(bank):
			_use_bank(bank)
			var by_key: Dictionary = {}
			for s: StageCases.Stage in StageCases.all(chapters):
				by_key[s.key] = s
			stages[bank] = by_key
		_use_bank(bank)
		var s: StageCases.Stage = stages[bank][row["key"]]
		var at: String = "%s %s" % [bank, s.key]
		var r: MapRenderer = StageCases.renderer_for(s)
		var map_chunks: Array[MapRenderer.Chunk] = r._chunks.duplicate()
		var sprites: Array[MapRenderer.TileSprite] = []
		for c: MapRenderer.Chunk in map_chunks:
			sprites.append_array(StageCases.chunk_sprites(c))
		check_eq([StageCases.fnv(StageCases.draw_text(sprites)), sprites.size()], [int(row["draws"][0]), int(row["draws"][1])], at + ": draws")
		check_eq(map_chunks.size(), int(row["chunks"]), at + ": chunks")
		var b: Depth.Rect = r.bounds
		var want_b: Array = row["bounds"]
		check_bits(b.x, want_b[0], at + ": bounds x")
		check_bits(b.y, want_b[1], at + ": bounds y")
		check_bits(b.w, want_b[2], at + ": bounds w")
		check_bits(b.h, want_b[3], at + ": bounds h")
		var first: Depth.Rect = StageCases.start_view(r._map)
		var views: Array[Depth.Rect] = [first, Depth.Rect.new(b.x - 150, b.y - 300, 200, 430),
			Depth.Rect.new(b.x + b.w - 50, b.y + b.h - 130, 200, 430), first]
		for v: int in views.size():
			var before: int = r._chunks.size()
			var tiles: Array[MapRenderer.ApronTile] = r.cover(views[v])
			var added: Array[MapRenderer.TileSprite] = []
			for c: MapRenderer.Chunk in r._chunks.slice(before):
				added.append_array(StageCases.chunk_sprites(c))
			var tile_text: PackedStringArray = PackedStringArray()
			for t: MapRenderer.ApronTile in tiles:
				tile_text.append("%d,%d,%d;" % [t.i, t.j, t.ground])
			check_eq([StageCases.fnv("".join(tile_text)), tiles.size(), StageCases.fnv(StageCases.draw_text(added)), added.size()],
				StageCases.ints(row["covers"][v]), "%s: cover of view %d" % [at, v])
		r.update(0, first)
		var visible: String = ""
		for c: MapRenderer.Chunk in r._chunks:
			visible += "1" if c.visible else "0"
		check_eq(visible, row["visible"], at + ": the chunks culled")
		if row.has("sample"):
			var got: Array = []
			for sp: MapRenderer.TileSprite in StageCases.chunk_sprites(map_chunks[0]).slice(0, 6):
				got.append([sp.name, sp.x, sp.y, sp.anchor_fx, sp.anchor_fy])
			check_eq(got, row["sample"], at + ": the first draws")
		r.root.free()
		done += 1
	check(done >= 68, "maps compared: %d" % done)
	_restore_bank()


func test_pollution_tints_and_overlays_as_the_ts() -> void:
	var rows: Variant = Fixtures.load("stage/pollution")
	if rows == null:
		return
	_use_bank("new")
	var r: MapRenderer = StageCases.renderer_for(StageCases.green_zone())
	var map: GameMap = r._map
	var view: Depth.Rect = r.bounds
	var rng: Rng = Rng.new(4701)
	var walkable: PackedInt32Array = PackedInt32Array()
	for j: int in map.height:
		for i: int in map.width:
			if map.is_walkable(i, j):
				walkable.append(map.index(i, j))
	var focus: int = walkable[floori(rng.next() * walkable.size())]
	check_eq((rows as Array).size(), 70, "calls")
	var k: int = 0
	for row: Array in rows:
		var fi: int = focus % map.width
		var fj: int = floori(float(focus - fi) / float(map.width))
		var c: float = rng.next()
		var op: String
		if c < 0.45:
			op = "stamp"
			map.stamp_dirt(fi + 0.5 + (rng.next() * 2 - 1) * 4, fj + 0.5 + (rng.next() * 2 - 1) * 4, 0.5 + rng.next() * 3, rng.next() * 1.1)
		elif c < 0.75:
			op = "clean"
			map.clean(fi + 0.5 + (rng.next() * 2 - 1) * 4, fj + 0.5 + (rng.next() * 2 - 1) * 4, 0.5 + rng.next() * 3)
		else:
			op = "update"
			map.update(1.0 / 60.0 if rng.next() < 0.6 else rng.next() * 0.8)
		if rng.next() < 0.2:
			focus = walkable[floori(rng.next() * walkable.size())]
		var changed: Array[int] = []
		changed.assign(map.changed.keys())
		r.update(1.0 / 60.0 if rng.next() < 0.5 else 0.3, view)
		var at: String = "call %d (%s)" % [k, op]
		check_eq(op, row[0], at)
		var want: Array = row[1]
		check_eq(changed.size(), want.size(), at + ": changed tiles")
		for n: int in mini(changed.size(), want.size()):
			var t: int = changed[n]
			var w: Array = want[n]
			check_eq(t, int(w[0]), at + ": tile")
			var base: MapRenderer.TileSprite = r._base[t]
			check_eq(base.tint if base != null else null, null if w[1] == null else int(w[1]), at + ": tint of %d" % t)
			var ov: MapRenderer.TileOverlay = r._overlays.get(t)
			var dirt: Variant = ov.dirt.alpha if ov != null and ov.dirt != null else null
			var fresh: Variant = ov.fresh.alpha if ov != null and ov.fresh != null else null
			check_eq(dirt == null, w[2] == null, at + ": dirt overlay of %d" % t)
			if dirt != null and w[2] != null:
				check_bits(dirt, w[2], at + ": dirt alpha of %d" % t)
			check_eq(fresh == null, w[3] == null, at + ": fresh overlay of %d" % t)
			if fresh != null and w[3] != null:
				check_near(fresh, w[3], at + ": fresh alpha of %d" % t)
		var seen: Dictionary[int, bool] = {}
		var order: String = ""
		for t: int in changed:
			var ci: int = r._chunk_of[t]
			if ci < 0 or seen.has(ci):
				continue
			seen[ci] = true
			order += StageCases.draw_text(r._chunks[ci].overlays)
		check_eq(StageCases.fnv(order), int(row[2]), at + ": the overlays' order")
		k += 1
	r.root.free()
	_restore_bank()


func test_animated_tiles_change_frames_as_the_ts() -> void:
	var data: Variant = Fixtures.load("stage/animated")
	if data == null:
		return
	_use_bank("new")
	var dts: Array = data["dts"]
	for m: Dictionary in data["maps"]:
		var key: String = m["key"]
		var s: StageCases.Stage = StageCases.green_zone() if key == "greenzone" else StageCases.story_stage(key, 3)
		var r: MapRenderer = StageCases.renderer_for(s)
		check_eq([r._tall_grass.size(), r._water.size(), r._deep.size()], StageCases.ints(m["sizes"]), key + ": sizes")
		var rng: Rng = Rng.new(4702)
		var frames: Array = m["frames"]
		var first: String = ""
		for f: int in frames.size():
			r.update(dts[floori(rng.next() * dts.size())], r.bounds)
			var names: PackedStringArray = PackedStringArray()
			for list: Array[MapRenderer.AnimatedTile] in [r._tall_grass, r._water, r._deep]:
				for t: MapRenderer.AnimatedTile in list:
					names.append(t.sprite.name + ";")
			if StageCases.fnv("".join(names)) != int(frames[f]) and first == "":
				first = "frame %d" % f
		check(first == "", "%s: the animated tiles' frames differ from %s" % [key, first])
		r.root.free()
	_restore_bank()


## A chunk draws its sprites in the order they were added, then its overlays in creation order; a record changes
## (and the chunk is asked to redraw) only through its setters.
func test_a_chunk_keeps_its_draws_as_records_in_order() -> void:
	_use_bank("new")
	var r: MapRenderer = StageCases.renderer_for(StageCases.green_zone())
	var c: MapRenderer.Chunk = r._chunks[0]
	var recs: Array = c.records()
	check_eq(recs.size(), c.sprites.size() + c.overlays.size(), "records")
	for k: int in c.sprites.size():
		check_eq(recs[k], c.sprites[k].record(), "record %d" % k)
		check(c.sprites[k].chunk == c, "sprite %d knows its chunk" % k)
	# An overlay goes after the sprites; removed, it leaves the records.
	var s: MapRenderer.TileSprite = c.sprites[0]
	var o: MapRenderer.TileSprite = MapRenderer.TileSprite.new("fresh_0", Textures.textures.get_tex("fresh_0"), s.x, s.y)
	c.add_overlay(o)
	check_eq(c.records().back(), ["fresh_0", s.x, s.y, 0xffffff, 1.0], "the overlay is drawn last")
	o.set_alpha(0.5)
	check_eq(c.records().back()[4], 0.5, "its alpha")
	c.remove_overlay(o)
	check_eq(c.records().size(), recs.size(), "removed")
	# PIXI keeps the first texture's anchor as a fraction: a new frame of another size keeps it.
	var t: Textures.Tex = Textures.textures.get_tex("tallGrass_0")
	var ts: MapRenderer.TileSprite = MapRenderer.TileSprite.new("tallGrass_0", t, 0, 0)
	check_eq([ts.anchor_fx, ts.anchor_fy], [t.anchor_x / t.width(), t.anchor_y / t.height()], "the anchor fraction")
	ts.set_texture("water_1", Textures.textures.get_tex("water_1"))
	check_eq([ts.anchor_fx, ts.anchor_fy], [t.anchor_x / t.width(), t.anchor_y / t.height()], "kept")
	check_eq(ts.name, "water_1", "the new frame's name")
	r.root.free()
	_restore_bank()
