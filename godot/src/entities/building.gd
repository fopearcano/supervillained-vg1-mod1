## Port of src/entities/building.ts
class_name BuildingColumn
extends Entity
## One 16 px column of a building's drawing, sorted at its own front edge.
##
## (The TS module's `BuildingGroup` is the inner class `BuildingColumn.BuildingGroup`, its getter `kind` the function
## `kind()`; `buildingColumns` is the static `BuildingColumn.building_columns`. A column's sprite shows its piece of the
## building's registered texture: the TS `subTexture(whole, ...)`, a `Textures.Tex` over the same image region,
## shifted by the piece's x0, with the piece's anchor as offset. PIXI's `whole.frame` is the texture's frame in its
## image, `Tex.region` here (a building's texture is never trimmed).)


## A building of the map bigger than a tile (systems/world/buildings.gd) as a group of columns: its
## pieces fade together, so the dog behind it never shows through a stripe of it.
class BuildingGroup extends RefCounted:
	## Any of its pieces hides the player this frame (World.render).
	var hides: bool = false
	var pieces: Array[BuildingColumn] = []
	## The middle of its footprint on the ground (world px): where the curved world reads the one drop
	## all its columns take, so it moves down whole, never in steps (World.render).
	var centre: SvProjection.Vec2
	var placement: Buildings.BuildingPlacement

	func _init(p_placement: Buildings.BuildingPlacement) -> void:
		placement = p_placement
		var d: Buildings.BuildingDef = Buildings.BUILDINGS[placement.kind]
		centre = SvProjection.grid_to_screen(placement.i + d.a / 2, placement.j + d.b / 2)

	## A BuildingKind.
	func kind() -> String:
		return placement.kind


var sprite: Sprite2D
var group: BuildingGroup
var column: int


func _init(p_group: BuildingGroup, p_column: int) -> void:
	group = p_group
	column = p_column
	var p: Buildings.BuildingPlacement = group.placement
	var whole: Textures.Tex = Textures.textures.get_tex(Buildings.building_texture(p.kind))
	var w: float = whole.region.w
	var h: float = whole.region.h
	var pieces: Array[Buildings.BuildingPiece] = Buildings.building_pieces(p.i, p.j, Buildings.BUILDINGS[p.kind], w, h)
	if column >= pieces.size():
		# The TS throws here (a drawing narrower than its footprint): building_pieces logged the error; the column
		# shows nothing and joins no group (godot/CLAUDE.md, rule 6).
		sprite = Sprite2D.new()
		add_child(sprite)
		return
	var piece: Buildings.BuildingPiece = pieces[column]
	var r: Textures.Region = whole.region
	var own: Textures.Tex = Textures.Tex.new(
		Textures.Region.new(r.texture, r.x + int(piece.x0), r.y, int(piece.x1 - piece.x0), int(h)), piece.anchor_x, piece.anchor_y)
	sprite = Entity.texture_sprite(own)
	# sprite.roundPixels = true: the logical view snaps.
	add_child(sprite)
	set_grid_position(piece.gx, piece.gy)
	fadeable = true
	cull_box = Depth.Rect.new(-piece.anchor_x, -piece.anchor_y, piece.x1 - piece.x0, h)
	group.pieces.push_back(self)
	sync(1)

## Its own frame of the building page goes with it (the page itself stays, shared). (The TS destroys its sub-texture,
## not its source: here the column's Tex is a RefCounted freed with it.)
func destroy() -> void:
	super.destroy()


## The columns of one placed building (as many as its footprint is wide: a + b).
static func building_columns(placement: Buildings.BuildingPlacement) -> Array[BuildingColumn]:
	var group: BuildingGroup = BuildingGroup.new(placement)
	var d: Buildings.BuildingDef = Buildings.BUILDINGS[placement.kind]
	var k: int = 0
	while k < d.a + d.b:
		var c: BuildingColumn = BuildingColumn.new(group, k)
		if group.pieces.size() == k:
			# It joined no group: the TS threw out of this loop at the first column (building_pieces logged the
			# error once). No more columns; this one is freed rather than left an orphan node.
			c.free()
			break
		k += 1
	return group.pieces
