## Port of src/core/assets/index.ts
class_name Textures
extends RefCounted
## Texture registry + atlas packer.
## Every texture the game uses is registered under a string name (see core/assets/manifest.gd).
## Generated pixel buffers are packed into a few big atlas canvases so the renderer can batch.
##
## Godot: a texture is a `Textures.Tex`, the TS PIXI Texture as the game uses it: a frame of a loaded image (an
## `AtlasTexture` whose region is the frame and, for a trimmed piece, whose margin places it in its cell as PIXI's
## `orig` and `trim` do, so its size is the cell's) with its default anchor in pixels from the cell's top-left (PIXI
## keeps it as a fraction of the size: `defaultAnchor`). A sprite shows one as `Sprite2D.texture = t.texture`,
## `centered = false`, `offset = Vector2(-t.anchor_x, -t.anchor_y)` (godot/CLAUDE.md, rule 9).
##
## No art is drawn by code in the port (DECISIONS.md, "Art from ChatGPT, maps by Claude"): the placeholders the TS
## draws into pixel buffers are baked PNGs (godot/art-baked/placeholders/, `Build.baked`), so an entry's image is a
## `Region` of a loaded image, and `pack_atlas` registers each region where it lies, with no copy: Godot batches
## the pieces of one image itself. The names, sizes and anchors are the TS's (the registry fixtures,
## tests/fixtures/assets/registry_*, compare them name by name).

## A piece of a loaded image: the TS's `PixelBuffer` image of an atlas entry (and of a delivered frame), as the place it
## is drawn from. `texture` is the whole image (a delivered or baked PNG, or an ImageTexture made at run time: the
## labelled building block).
class Region:
	extends RefCounted
	var texture: Texture2D
	var x: int
	var y: int
	var w: int
	var h: int

	func _init(p_texture: Texture2D, p_x: int, p_y: int, p_w: int, p_h: int) -> void:
		texture = p_texture
		x = p_x
		y = p_y
		w = p_w
		h = p_h

	## The whole of an image.
	static func whole(t: Texture2D) -> Region:
		return Region.new(t, 0, 0, t.get_width(), t.get_height())

	## The image's pixels in this region (a copy: CPU side).
	func image() -> Image:
		return texture.get_image().get_region(Rect2i(x, y, w, h))


## One registered texture (the TS PIXI `Texture`): `texture` is what a sprite shows (an AtlasTexture of the frame, its
## size the cell's), `anchor_x`/`anchor_y` its default anchor in pixels from the cell's top-left. `region` and the trim
## (`trim_x`, `trim_y`: where the piece sits in its `cell_w` x `cell_h` cell; 0, 0 and the frame's size when untrimmed)
## say where it comes from, for the registry fixtures and Downscale's read-back.
class Tex:
	extends RefCounted
	var texture: Texture2D
	var region: Region
	var anchor_x: float
	var anchor_y: float
	var trim_x: int = 0
	var trim_y: int = 0
	var cell_w: int
	var cell_h: int
	var trimmed: bool = false

	func _init(p_region: Region, p_anchor_x: float, p_anchor_y: float) -> void:
		region = p_region
		anchor_x = p_anchor_x
		anchor_y = p_anchor_y
		cell_w = p_region.w
		cell_h = p_region.h
		texture = _atlas(p_region, Rect2())

	## The TS `texture.width` / `.height`: the cell's (PIXI's `orig`).
	func width() -> float:
		return float(cell_w)

	func height() -> float:
		return float(cell_h)

	## Places the region as a trimmed piece at (ox, oy) of a cw x ch cell (PIXI's `trim` and `orig`).
	func trim(ox: int, oy: int, cw: int, ch: int) -> Tex:
		trim_x = ox
		trim_y = oy
		cell_w = cw
		cell_h = ch
		trimmed = true
		texture = _atlas(region, Rect2(ox, oy, cw - region.w, ch - region.h))
		return self

	## The file the frame is cut from (its res:// path; "" for an image made at run time).
	func path() -> String:
		return region.texture.resource_path

	## As the registry fixtures write a texture: [file, x, y, w, h, anchorX, anchorY] and, when trimmed,
	## ox, oy, cellW, cellH after them.
	func describe() -> Array:
		var out: Array = [path(), region.x, region.y, region.w, region.h, anchor_x, anchor_y]
		if trimmed:
			out.append_array([trim_x, trim_y, cell_w, cell_h])
		return out

	static func _atlas(r: Region, margin: Rect2) -> Texture2D:
		if r.x == 0 and r.y == 0 and r.w == r.texture.get_width() and r.h == r.texture.get_height() and margin == Rect2():
			return r.texture
		var t: AtlasTexture = AtlasTexture.new()
		t.atlas = r.texture
		t.region = Rect2(r.x, r.y, r.w, r.h)
		t.margin = margin
		t.filter_clip = true
		return t


class TextureRegistry:
	extends RefCounted
	var map: Dictionary[String, Tex] = {}
	var warned: Dictionary[String, bool] = {}

	## The TS `set(name, tex)` (`set` is Object's in Godot).
	func set_tex(texture_name: String, tex: Tex) -> void:
		map[texture_name] = tex

	func has(texture_name: String) -> bool:
		return map.has(texture_name)

	## The TS `get(name)` (`get` is Object's in Godot): the texture, or, once warned, the white one.
	func get_tex(texture_name: String) -> Tex:
		var t: Variant = map.get(texture_name)
		if t != null:
			return t
		if not warned.has(texture_name):
			warned[texture_name] = true
			push_warning("[assets] missing texture '%s'" % texture_name)
		return Textures.white()

	## New, for the smoke (the TS smoke reads the warnings above in the console): the names asked for and missing.
	func missing() -> PackedStringArray:
		return PackedStringArray(warned.keys())


## The TS `export const textures`.
static var textures: TextureRegistry = TextureRegistry.new()

static var _white: Tex = null


## PIXI's `Texture.WHITE`: one white pixel (a sprite scales it).
static func white() -> Tex:
	if _white == null:
		var img: Image = Image.create_empty(1, 1, false, Image.FORMAT_RGBA8)
		img.set_pixel(0, 0, Color(1, 1, 1, 1))
		_white = Tex.new(Region.whole(ImageTexture.create_from_image(img)), 0.0, 0.0)
	return _white


class AtlasEntry:
	extends RefCounted
	var name: String
	var image: Region
	var anchor_x: float
	var anchor_y: float

	func _init(p_name: String, p_image: Region, p_anchor_x: float, p_anchor_y: float) -> void:
		name = p_name
		image = p_image
		anchor_x = p_anchor_x
		anchor_y = p_anchor_y


const ATLAS_SIZE: int = 1024
const PAD: int = 1


## Registers a texture per entry, in the order the TS packs them (tallest first, then widest; a stable sort), so a name
## given twice ends as the TS's does. The TS shelf-packs the entries' pixels into ATLAS_SIZE² pages and returns the
## pages (so a caller can destroy them later); here each entry's region is registered where it lies (see the top) and
## the list returned is empty.
static func pack_atlas(entries: Array[AtlasEntry], registry: TextureRegistry, _label: String) -> Array:
	var sorted: Array = StableSort.sort(entries.duplicate(), func(a: AtlasEntry, b: AtlasEntry) -> float:
		var dh: float = b.image.h - a.image.h
		return dh if dh != 0.0 else float(b.image.w - a.image.w))
	for e: AtlasEntry in sorted:
		registry.set_tex(e.name, Tex.new(e.image, e.anchor_x, e.anchor_y))
	return []


## The TS loads an image from /public (relative URL); null when missing or broken. Here: the copy sync_art.py makes in
## godot/art/ (public/sprites -> res://art/sprites, public/environment-ink* -> res://art/environment-ink*), loaded as
## Godot imported it.
static func try_load_texture(url: String) -> Texture2D:
	var path: String = url if url.begins_with("res://") else "res://art/" + url
	if not ResourceLoader.exists(path):
		return null
	var t: Variant = ResourceLoader.load(path)
	return t if t is Texture2D else null


## A frame of a packed atlas whose transparent margins were trimmed away: the piece (x, y, w, h) of the sheet, drawn at
## (ox, oy) of a cell_w x cell_h frame, so a sprite shows it exactly where the full cell would (same size, same anchor:
## PIXI's trimmed textures). `piece` holds x, y, w, h, ox, oy.
static func trimmed_sub_texture(sheet: Texture2D, piece: Dictionary, cell_w: int, cell_h: int, anchor_x: float, anchor_y: float) -> Tex:
	var at: Region = _frame_of(sheet)
	var r: Region = Region.new(at.texture, at.x + int(piece["x"]), at.y + int(piece["y"]), int(piece["w"]), int(piece["h"]))
	return Tex.new(r, anchor_x, anchor_y).trim(int(piece["ox"]), int(piece["oy"]), cell_w, cell_h)


## Cuts a frame out of a loaded sheet texture.
static func sub_texture(sheet: Texture2D, x: int, y: int, w: int, h: int, anchor_x: float, anchor_y: float) -> Tex:
	var at: Region = _frame_of(sheet)
	return Tex.new(Region.new(at.texture, at.x + x, at.y + y, w, h), anchor_x, anchor_y)


## A sheet's frame in its image (PIXI's `sheet.frame`): an AtlasTexture's region, or the whole image.
static func _frame_of(sheet: Texture2D) -> Region:
	if sheet is AtlasTexture:
		var a: AtlasTexture = sheet
		return Region.new(a.atlas, int(a.region.position.x), int(a.region.position.y), int(a.region.size.x), int(a.region.size.y))
	return Region.whole(sheet)
