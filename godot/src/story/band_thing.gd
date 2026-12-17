## Port of src/story/bandThing.ts
## One of the One-Dog Band's instruments standing on the stage (the pulley's hoist, a trumpet in a trumpeter's hands,
## the chalk stub, the cook's pot, the radiator): not solid, depth-sorted like a prop, with a pink note bobbing over it
## while it has not been played in this attempt (`cue`). `strike()` moves it for STORY.BAND.THING_ANIM: the pulley
## turns, the stub scrapes, the pestle comes down on the dent, the radiator shakes; the trumpet is raised or `lowered`.
##
## Godot: a `WorldThing` is a String (`kind`); the sprites are Sprite2Ds with `centered = false` and their offset the
## PIXI anchor's fraction of the texture (`_anchor_offset`: PIXI keeps the fraction when the texture changes); the
## TS's `time` is `_time`, `struck` `_struck`. `roundPixels` is the logical view's own snap.
class_name BandThing
extends Entity

## How far the note bobs over a thing not yet played, and how fast (px, Hz).
const NOTE_BOB: float = 2
const NOTE_RATE: float = 1.3

var _body: Sprite2D
var _note: Sprite2D
var _time: float = 0.0
var _struck: float = 0.0
## The note shows over it (the scene clears it once the thing is played).
var cue: bool = true
## The trumpet's bell lowered, at whoever is near.
var lowered: bool = false
## Drawn the other way round (a trumpet held to the left).
var mirrored: bool = false
var kind: String


func _init(p_kind: String, p_gx: float, p_gy: float, p_z: float = 0) -> void:
	kind = p_kind
	var tex: Textures.Tex = BandWorldArt.world_art(p_kind, 0)
	var a: Dictionary = BandWorldArt.WORLD_ANCHOR[p_kind]
	_body = Sprite2D.new()
	_body.centered = false
	_set_texture(_body, tex, float(a["x"]), float(a["y"]))
	_note = Sprite2D.new()
	_note.centered = false
	_set_texture(_note, BandWorldArt.world_art("note", 0), 0.5, 1)
	add_child(_body)
	add_child(_note)
	set_grid_position(p_gx, p_gy)
	z = p_z
	var top: float = JsMath.round(tex.height() * float(a["y"])) + 14
	cull_box = Depth.Rect.new(-JsMath.round(tex.width() * float(a["x"])) - 2, -top, tex.width() + 4,
		top + JsMath.round(tex.height() * (1 - float(a["y"]))))
	_place()
	sync(1)


## A sprite shows `tex` with its anchor at the fraction (ax, ay) of the texture (PIXI's `anchor.set(ax, ay)`).
static func _set_texture(s: Sprite2D, tex: Textures.Tex, ax: float, ay: float) -> void:
	s.texture = tex.texture
	s.offset = Vector2(-tex.width() * ax, -tex.height() * ay)


## Played: it moves for a moment (sound and words are the scene's).
func strike() -> void:
	_struck = Config.STORY.BAND.THING_ANIM


func update(dt: float) -> void:
	_time += dt
	_struck = maxf(0.0, _struck - dt)
	_place()


## The frame, the shake and the note, from the time and the strike.
func _place() -> void:
	var k: float = _struck / Config.STORY.BAND.THING_ANIM
	var tick: int = floori(_time * 20)
	var frame: int = 0
	var dx: float = 0
	match kind:
		"pulley":
			frame = floori(_time * 14) if k > 0 else 0
		"trumpet":
			frame = 1 if lowered else 0
			dx = -1 if k > 0.6 else 0
		"stub":
			frame = (1 if tick % 2 == 0 else 0) if k > 0 else 0
		"pot":
			frame = 1 if k > 0.55 else 0
			dx = (1 if tick % 2 == 0 else -1) if k > 0 and k <= 0.55 else 0
		"radiator":
			dx = (1 if tick % 2 == 0 else -1) if k > 0 else 0
		"board":
			pass
	var a: Dictionary = BandWorldArt.WORLD_ANCHOR[kind]
	var tex: Textures.Tex = BandWorldArt.world_art(kind, frame)
	_set_texture(_body, tex, float(a["x"]), float(a["y"]))
	_body.scale.x = -1 if mirrored else 1
	_body.position.x = dx
	var top: float = JsMath.round(tex.height() * float(a["y"]))
	_note.visible = cue
	_set_texture(_note, BandWorldArt.world_art("note", floori(_time * NOTE_RATE * 2) % 2), 0.5, 1)
	_note.position = Vector2(0, -top - 3 - JsMath.round((JsMath.sin(_time * NOTE_RATE * PI * 2) + 1) * NOTE_BOB * 0.5))
