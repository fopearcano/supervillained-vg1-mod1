## Port of src/ui/minigames/beatFigure.ts
## Zampanò on a beat game's board (4.1, 4.3: ui/minigames/rhythm_view.gd), in the costume the scene
## gives him (`?as=`: the dog played): in the parade he marches a step for each beat struck; in the
## rowing he sits facing the track and pulls an oar, drawn in code, for each beat struck. Drawing
## only, from the game's clock and its beats struck. He stands inside RHYTHM_FIGURE around his foot
## (ui/minigames/sideways.gd), where the layouts keep room for him.
##
## Godot (a Node2D, the TS Container): BeatPose is a String ("march" or "row"). The module's `OAR_FROM` (`{ x, y }`)
## is the constants `_OAR_FROM_X`, `_OAR_FROM_Y`; `poseClock`, `marchFrame`, `oarStroke` are the statics `pose_clock`,
## `march_frame` (an int, or null), `oar_stroke`. The TS's `draw(time, lastHitAt, hits)` is `paint(time, last_hit_at,
## hits)` (CanvasItem has a `draw` signal); its local `pose` (the standing poses' clock) is `pose_t` (the member `pose`
## is the BeatPose). The body is a Sprite2D with `centered` off and its offset at minus PIXI's anchor (0.5, 0.9) of the
## texture it shows, kept as a fraction when the texture changes (`_show_body`, as PIXI keeps it). The TS's `void
## ensureCharacters([skin])` (async: the sheet arrives later) is the synchronous `Build.ensure_characters([skin])`: the
## sheet is there before the first texture is asked for. The oar is drawn in code as the TS draws it (SvGraphics).
class_name BeatFigure
extends Node2D

## Seconds an oar stroke lasts on the board (as the boat's: drawing only).
const OAR_STROKE: float = 0.34

## Where the oar's shaft starts, from his foot: his paws, sitting facing E (the delivered `sit`
## frames). A `row` pose delivered later replaces it with its own point on each frame.
const _OAR_FROM_X: float = 10
const _OAR_FROM_Y: float = -9


## The clock the standing poses (the parade's idle, the rowing's sit) loop on: seconds since the
## game started. The beat clock `time` is negative through the count-in (from -START_DELAY), where
## a looped animation would hold its first frame.
static func pose_clock(time: float) -> float:
	return JsMath.max(0.0, time + Config.STORY.RHYTHM.START_DELAY)


## The frame of his walk for a step started `since_hit` s ago (the beats struck so far: `hits`),
## or null when there is none (no beat struck yet, or the step is over: he stands). Each beat
## struck plays half of the walk cycle once, a left step then a right step, at its own holds. Pure.
## (`hits` a whole count, as the game gives it.)
static func march_frame(walk: Manifest.AnimDef, since_hit: float, hits: float) -> Variant:
	var half: int = floori(walk.frames / 2.0)
	if hits < 1.0 or since_hit < 0.0 or half < 1:
		return null
	var first: int = int(float(half) * JsMath.rem(hits - 1.0, 2.0))
	var holds: PackedFloat64Array
	if not walk.frame_durations_ms.is_empty():
		holds = walk.frame_durations_ms.slice(first, first + half)
	else:
		holds = PackedFloat64Array()
		for _k: int in half:
			holds.append(1000.0 / walk.fps)
	var t: float = since_hit * 1000.0
	for i: int in half:
		# Holds the sheet does not have (fewer than the frames): the TS's `t < undefined` is false and `t -= undefined`
		# NaN, so no later frame answers.
		if i >= holds.size():
			return null
		if t < holds[i]:
			return first + i
		t -= holds[i]
	return null


## The oar's swing for a stroke `since_hit` s ago: 0 held ready, up to 1 at the middle of the stroke. Pure.
static func oar_stroke(since_hit: float) -> float:
	if since_hit < 0.0 or since_hit >= OAR_STROKE:
		return 0.0
	return JsMath.sin((PI * since_hit) / OAR_STROKE)


var skin: String
var pose: String
var body: Sprite2D
## The rowing's oar, its plank and the sea under it (empty in the parade).
var oar: SvGraphics = SvGraphics.new()


func _init(p_skin: String, p_pose: String) -> void:
	skin = p_skin
	pose = p_pose
	Build.ensure_characters([skin])
	body = Sprite2D.new()
	body.centered = false
	_show_body(Textures.textures.get_tex(Manifest.texture_name(skin, "sit" if pose == "row" else "idle", "E", 0)))
	# The oar in front of him.
	add_child(body)
	add_child(oar)


## The TS `this.body.texture = t`: the anchor (0.5, 0.9) stays a fraction of the new texture's size.
func _show_body(t: Textures.Tex) -> void:
	body.texture = t.texture
	body.offset = Vector2(-0.5 * t.width(), -0.9 * t.height())


## Drawn at the game's clock `time` (s), the last beat struck at `last_hit_at` (-INF: none yet), `hits` struck.
func paint(time: float, last_hit_at: float, hits: float) -> void:
	var since: float = time - last_hit_at
	var pose_t: float = BeatFigure.pose_clock(time)
	var A: Dictionary[String, Manifest.AnimDef] = (Manifest.CHARACTERS[skin] as Manifest.CharacterDef).anims
	if pose == "march":
		var f: Variant = BeatFigure.march_frame(A.get("walk"), since, hits)
		_show_body(Textures.textures.get_tex(Manifest.texture_name(skin, "idle" if f == null else "walk", "E",
			int(f) if f != null else AnimationTiming.animation_frame(A.get("idle"), pose_t))))
		oar.clear()
		return
	_show_body(Textures.textures.get_tex(Manifest.texture_name(skin, "sit", "E",
		AnimationTiming.animation_frame(A.get("sit"), pose_t))))
	var s: float = BeatFigure.oar_stroke(since)
	# The blade swings out and up a little through the stroke, then waits ready in the water.
	var tx: float = JsMath.round(20.0 + 10.0 * s)
	var ty: float = JsMath.round(4.0 - 2.0 * s)
	var g: SvGraphics = oar
	g.clear()
	g.rect(-16, 3, 49, 2).fill(0x163a5a)
	g.rect(-16, 0, 45, 2).fill(0x7a5236)
	g.rect(-16, 0, 45, 1).fill(0xc49356)
	g.move_to(_OAR_FROM_X, _OAR_FROM_Y).line_to(tx, ty).stroke(2, 0x442d37)
	g.rect(tx - 2, ty - 1, 4, 2).fill(0xd5a96c)
	if s > 0.2:
		g.rect(tx - 3, 2, 1, 1).fill(0x578e96)
		g.rect(tx + 2, 2, 1, 1).fill(0x578e96)
