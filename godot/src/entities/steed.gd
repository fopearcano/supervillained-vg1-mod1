## Port of src/entities/steed.ts
class_name Steed
extends Node2D
## A war horse under a rider (7.3, the charge): a child of the rider's entity, drawn under his body,
## which sits on its saddle. Seen from the side, it faces the way its rider last went on screen
## (left or right) and canters as fast as he goes: one stride frame every STORY.RIDE.STRIDE tiles
## (times its size: a man's bigger horse takes longer strides);
## it stands once he has been still for STORY.RIDE.STAND s.
##
## Godot: the tables the TS imports from core/assets/placeholders/steedArt.ts (STEED_FRAMES, STEED_SADDLE,
## STEED_SCHEME_INDEX) are read from godot/data/manifest.json (the drawings themselves are the registered `steed_<n>`
## textures, baked in phase 03); a SteedScheme is a String. The private `body`, `shade`, `base`, `stride`, `frame`,
## `right`, `stillT` are `_body`, `_shade`, `_base`, `_stride`, `_frame`, `_right`, `_still_t`; the getters
## `facingRight` and `saddle` are read-only properties (`saddle` an `SvProjection.Vec2`). PIXI keeps the body's anchor
## as a fraction of its first texture's size across texture changes (`_body_fx`, `_body_fy`).

static var _data: Dictionary = JsData.load(Manifest.DATA)

## Frames per housing: frame 0 stands, frames 1..4 are the stride.
static var STEED_FRAMES: int = int(_data["STEED_FRAMES"])
## Where the rider's feet go, from the anchor (px; up is negative): on the saddle.
static var STEED_SADDLE: SvProjection.Vec2 = SvProjection.Vec2.new(float(_data["STEED_SADDLE"]["x"]), float(_data["STEED_SADDLE"]["y"]))
## A SteedScheme's housing (its row of the drawings).
static var STEED_SCHEME_INDEX: Dictionary[String, int] = _scheme_index()

static func _scheme_index() -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	var t: Dictionary = _data["STEED_SCHEME_INDEX"]
	for k: String in t:
		out[k] = int(t[k])
	return out


var _body: Sprite2D
var _shade: Sprite2D
var _base: int
var _stride: float = 0.0
var _frame: int = 0
var _right: bool = true
## How long it has been slower than STILL (s): it stands only after STAND, so a rider who
## stops for a step to keep his place in a line does not break his horse's canter.
var _still_t: float = 0.0
## A SteedScheme.
var scheme: String
var factor: float
var _body_fx: float = 0.0
var _body_fy: float = 0.0


## `p_factor`: how many times the drawn horse it is (a man's horse: STORY.RIDE.MAN_STEED).
func _init(p_scheme: String, p_factor: float = 1.0) -> void:
	scheme = p_scheme
	factor = p_factor
	_base = STEED_SCHEME_INDEX[scheme] * STEED_FRAMES
	_shade = Entity.texture_sprite(Textures.textures.get_tex(Manifest.sprite_name("shadowBig")))
	_shade.scale = Vector2(Config.STORY.RIDE.SHADOW_SCALE * factor, factor)
	_shade.modulate.a = 0.9
	var tex: Textures.Tex = Textures.textures.get_tex(Manifest.sprite_name("steed", _base))
	_body = Sprite2D.new()
	_body.centered = false
	_body_fx = tex.anchor_x / tex.width()
	_body_fy = tex.anchor_y / tex.height()
	_show_body(tex)
	# body.roundPixels = true: the logical view snaps.
	_body.scale = Vector2(factor, factor)
	add_child(_shade)
	add_child(_body)

## One step: it went `speed` tiles/s over the ground and `screen_dx` px/s across the screen (its
## sign turns the horse; standing still keeps the side it had).
func step(dt: float, speed: float, screen_dx: float) -> void:
	if screen_dx > Config.STORY.RIDE.TURN:
		_right = true
	elif screen_dx < -Config.STORY.RIDE.TURN:
		_right = false
	if speed < Config.STORY.RIDE.STILL:
		_still_t += dt
		if _still_t >= Config.STORY.RIDE.STAND:
			_frame = 0
			_stride = 0.0
	else:
		_still_t = 0.0
		_stride += (speed * dt) / (Config.STORY.RIDE.STRIDE * factor)
		_frame = 1 + int(JsMath.rem(floorf(_stride), float(STEED_FRAMES - 1)))
	_show_body(Textures.textures.get_tex(Manifest.sprite_name("steed", _base + _frame)))
	_body.scale.x = factor if _right else -factor

## The side it faces on screen.
var facing_right: bool:
	get:
		return _right

## Turns it to a side at once (a rider placed by a script).
func face_side(right: bool) -> void:
	_right = right
	_body.scale.x = factor if right else -factor

## Where the rider's feet go, in px from the entity's feet (the stride's push lifts him a pixel).
var saddle: SvProjection.Vec2:
	get:
		var lift: float = -factor if _frame == 1 or _frame == 3 else 0.0
		return SvProjection.Vec2.new(STEED_SADDLE.x * factor * (1.0 if _right else -1.0), STEED_SADDLE.y * factor + lift)

## The TS `body.texture = tex`, drawn with the kept anchor fraction.
func _show_body(tex: Textures.Tex) -> void:
	_body.texture = tex.texture
	_body.offset = Vector2(-_body_fx * tex.width(), -_body_fy * tex.height())
