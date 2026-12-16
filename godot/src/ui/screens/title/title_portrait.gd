## Port of src/ui/screens/title/titlePortrait.ts
## Zampanò's animated portrait over the title's buttons: the GIF's frames for one width, played as
## soon as they are decoded. It stays at (0, 0); TitleScene places and shows the portrait.
##
## Godot: the frames come from TitleAnim.title_frames, synchronous (phase 03: the frames are there at once), so the
## branches for frames not decoded yet are kept but never taken after a layout (`first_frame_arrived` stays false).
## The TS Sprite `dog` (anchor (0.5, 0)) is a Sprite2D whose offset is minus half its frame's width; PIXI's
## Texture.EMPTY is no texture. Renamed (GDScript names): `layoutDog`, `placeDog`, `showDog`, `firstFrameArrived` are
## `layout_dog`, `place_dog`, `show_dog`, `first_frame_arrived`; the private `dog`, `frames`, `player`, `animWidth`,
## `dogSized` are `dog` (readable: scripts and tests read the portrait's place), `_frames`, `_player`, `_anim_width`,
## `_dog_sized`.
class_name TitlePortrait
extends Node2D

## Zampanò's animated portrait over the buttons.
var dog: Sprite2D = Sprite2D.new()
## The animated portrait's frames (filled while the GIF decodes) and its player.
var _frames: TitleAnim.TitleFrames = null
var _player: TitleAnim.TitlePlayer = null
## Width the frames were asked for (frames are made for one width).
var _anim_width: float = 0
## The layout has room for the real frame size (not just the reserved space).
var _dog_sized: bool = false


func _init() -> void:
	# this.dog.anchor.set(0.5, 0): the offset follows the texture (_set_texture).
	dog.centered = false
	add_child(dog)


## Sets the portrait for this width; returns the height it takes.
func layout_dog(width: float) -> float:
	if _anim_width != width or _player == null:
		_anim_width = width
		# The frames play as soon as they are decoded (titleAnim.ts).
		_frames = TitleAnim.title_frames(width)
		_player = TitleAnim.TitlePlayer.new(_frames)
	var f: TitleAnim.TitleFrames = _frames
	_dog_sized = f.frames.size() > 0
	if not _dog_sized:
		# Not decoded yet: keep its place.
		_set_texture(null)
		return JsMath.round(width * Config.TITLE.DOG_ASPECT)
	_set_texture(f.frames[0])
	return f.height


## The portrait's top centre.
func place_dog(x: float, y: float) -> void:
	dog.position = Vector2(x, y)


## Its entrance: hidden for the title's first moments.
func show_dog(on: bool) -> void:
	dog.visible = on


## The frames have been asked for (layout_dog): they play.
var playing: bool:
	get:
		return _player != null


## The first frame has arrived while the layout still reserves the space: lay out again.
var first_frame_arrived: bool:
	get:
		return not _dog_sized and _frames.frames.size() > 0


## The frame due now.
func play(dt: float) -> void:
	var tex: Texture2D = _player.update(dt)
	if tex != null:
		_set_texture(tex)


## PIXI's `dog.texture = tex` with the anchor (0.5, 0) kept as a fraction of the frame (null: Texture.EMPTY).
func _set_texture(tex: Texture2D) -> void:
	dog.texture = tex
	dog.offset = Vector2(-0.5 * tex.get_width(), 0) if tex != null else Vector2.ZERO
