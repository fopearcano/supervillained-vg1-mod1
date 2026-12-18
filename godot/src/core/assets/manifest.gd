## Port of src/core/assets/manifest.ts
class_name Manifest
extends RefCounted
## Sprite manifest: the single place that describes every sprite the game uses.
##
## Game logic only ever asks for textures by name (see `texture_name`). Each entry here says
## how big a frame is, where its anchor is, which animations/directions exist and, optionally,
## which PNG to load instead of the code-generated placeholder. See ASSETS.md.
##
## Texture names:
##   characters: `<key>_<anim>_<dir>_<frame>`   e.g. zampano_walk_NE_2
##   sprites:    `<key>_<variant>`              e.g. tree_1
##
## Godot (DATA+PORT): the tables are data, exported from the booted TS game into godot/data/manifest.json in phases 03
## to 15 (the source since phase 16) and read here once (JsData); the functions are ported.
## The TS builds CHARACTERS and SPRITES with private helpers (timedAnimation, brief, castDefs, the tables DELIVERED,
## BATTLE_ANIMS, BATTLE_COSTUMES, SUPPORTING_CAST, ZAMPANO_ANIMS, CAST_ANIMS, FULL_SET_KEYS): the export holds their
## result, so they are not ported, but for `brief()` (`apply_brief`: briefArt.ts's BRIEF_STRIPS is godot/data/
## brief_art.json, which the importer writes since phase 16; SPRITES applies it as it loads).
##
## Types: the TS string unions (AnimName, CastKey, CharacterKey, PlayableCharacterKey, ZampanoCostume, PlayAs,
## SpriteKey, Dir8) are Strings; the interfaces are the inner classes below (`AnimDef`, `CharacterDef`, `Body` for its
## `body`, `SpriteDef`, `HeadFit`, `GearFit` for GEAR_FIT's `{ rest }`); a TS optional string (`sheet`, `atlas`,
## `file`) is "" when absent, an optional table (`animSheets`, `frameDurationsMs`) empty, `body` null (every TS
## reader tests them for truthiness or reads them with `?.` / `?? {}`, and no entry holds an empty one).

const DATA: String = "res://data/manifest.json"

## One animation clip of a character.
class AnimDef extends RefCounted:
	var frames: int
	var fps: float
	var loop: bool
	## Optional authored frame holds, in playback order (empty: none; the TS leaves the field out).
	var frame_durations_ms: PackedFloat64Array = PackedFloat64Array()

	func _init(p_frames: int = 0, p_fps: float = 0.0, p_loop: bool = true,
			p_frame_durations_ms: PackedFloat64Array = PackedFloat64Array()) -> void:
		frames = p_frames
		fps = p_fps
		loop = p_loop
		frame_durations_ms = p_frame_durations_ms

	## An AnimDef as the data export writes it ({ frames, fps, loop, frameDurationsMs? }).
	static func from_data(d: Dictionary) -> AnimDef:
		var holds: PackedFloat64Array = PackedFloat64Array()
		if d.has("frameDurationsMs"):
			for ms: Variant in d["frameDurationsMs"]:
				holds.append(float(ms))
		return AnimDef.new(int(d["frames"]), float(d["fps"]), bool(d["loop"]), holds)

	## A table of clips by AnimName, in the data's order (the sheets' row order).
	static func table_from_data(d: Dictionary) -> Dictionary[String, AnimDef]:
		var out: Dictionary[String, AnimDef] = {}
		for anim: Variant in d:
			out[str(anim)] = AnimDef.from_data(d[anim])
		return out


## A figure bigger than the 40 x 40 cast (the TS CharacterDef's `body`): its cull box (pixels from the anchor), which
## is also what it hides, and its collision radius (tiles).
class Body extends RefCounted:
	var box: Depth.Rect
	var radius: float

	func _init(p_box: Depth.Rect, p_radius: float) -> void:
		box = p_box
		radius = p_radius

	static func from_data(d: Dictionary) -> Body:
		var b: Dictionary = d["box"]
		return Body.new(Depth.Rect.new(float(b["x"]), float(b["y"]), float(b["w"]), float(b["h"])), float(d["radius"]))


class CharacterDef extends RefCounted:
	var key: String
	var frame_w: int
	var frame_h: int
	## Anchor in pixels from the frame's top-left: the ground contact point between the feet.
	var anchor_x: float
	var anchor_y: float
	var anims: Dictionary[String, AnimDef] = {}
	## The delivered sprite sheet (path relative to /public); without one the art is procedural ("" here).
	## Layout: one row per (anim, dir) in the order of `anims` x SHEET_DIRS, one column per frame.
	## Anims in `anim_sheets` are skipped here; anims past the sheet's last row (an animation it
	## predates) show the idle frames.
	var sheet: String = ""
	## Anims delivered as sheets of their own (8 rows = SHEET_DIRS, one column per frame).
	var anim_sheets: Dictionary[String, String] = {}
	## Instead of sheets: one packed atlas (path of its .json, relative to /public; the PNG beside
	## it), its frames trimmed and placed by their offset in the frame_w x frame_h cell, with the
	## 40 x 40 dialogue face (`<key>_portrait`). scripts/pack_cast_atlas.py; the human cast. "" when none.
	var atlas: String = ""
	## A figure bigger than the 40 x 40 cast (the Professor): its cull box (pixels from the anchor),
	## which is also what it hides, and its collision radius (tiles); it stands on the big shadow and
	## fades like a tall prop while Zampanò is behind it. Without it (null), the cast's (no fade).
	var body: Body = null

	## A CharacterDef as the data export writes it.
	static func from_data(d: Dictionary) -> CharacterDef:
		var c: CharacterDef = CharacterDef.new()
		c.key = str(d["key"])
		c.frame_w = int(d["frameW"])
		c.frame_h = int(d["frameH"])
		c.anchor_x = float(d["anchorX"])
		c.anchor_y = float(d["anchorY"])
		c.anims = AnimDef.table_from_data(d["anims"])
		c.sheet = str(d.get("sheet", ""))
		if d.has("animSheets"):
			var own: Dictionary = d["animSheets"]
			for anim: Variant in own:
				c.anim_sheets[str(anim)] = str(own[anim])
		c.atlas = str(d.get("atlas", ""))
		if d.has("body"):
			c.body = Body.from_data(d["body"])
		return c

	## A table of characters by key, in the data's order.
	static func table_from_data(d: Dictionary) -> Dictionary[String, CharacterDef]:
		var out: Dictionary[String, CharacterDef] = {}
		for k: Variant in d:
			out[str(k)] = CharacterDef.from_data(d[k])
		return out


class SpriteDef extends RefCounted:
	var key: String
	var w: int
	var h: int
	var anchor_x: float
	var anchor_y: float
	var variants: int
	## Optional PNG strip (variants side by side, each w x h), path relative to /public ("" when none).
	var file: String = ""

	static func from_data(d: Dictionary) -> SpriteDef:
		var s: SpriteDef = SpriteDef.new()
		s.key = str(d["key"])
		s.w = int(d["w"])
		s.h = int(d["h"])
		s.anchor_x = float(d["anchorX"])
		s.anchor_y = float(d["anchorY"])
		s.variants = int(d["variants"])
		s.file = str(d.get("file", ""))
		return s


## Where a dog's eyes are in each direction, in px from its frame's anchor (the feet), and how much
## lower they go while it sniffs: measured on the delivered sheets (tests/unit/test_head_gear.gd checks
## them against the pixels; the TS comment names tests/headFit.test.ts, which is headGear.test.ts now). The bucket
## and the great helm sit on them (entities/head_gear.gd).
## `eyes[dir]` is the TS tuple [x, y]; `sniff` holds only the directions the TS lists.
class HeadFit extends RefCounted:
	var eyes: Dictionary[String, PackedFloat64Array] = {}
	var sniff: Dictionary[String, float] = {}

	static func from_data(d: Dictionary) -> HeadFit:
		var f: HeadFit = HeadFit.new()
		var eye_table: Dictionary = d["eyes"]
		for dir: Variant in eye_table:
			var xy: Array = eye_table[dir]
			f.eyes[str(dir)] = PackedFloat64Array([float(xy[0]), float(xy[1])])
		var sniff_table: Dictionary = d["sniff"]
		for dir: Variant in sniff_table:
			f.sniff[str(dir)] = float(sniff_table[dir])
		return f


## How a piece of head gear sits (GEAR_FIT's `{ rest }`).
class GearFit extends RefCounted:
	var rest: float

	func _init(p_rest: float) -> void:
		rest = p_rest


## The exported tables, read once (JsData caches the file; it is not changed here).
static var _data: Dictionary = _load()

static func _load() -> Dictionary:
	var d: Variant = JsData.load(DATA)
	return d if d is Dictionary else {}

static func _strings(v: Variant) -> Array[String]:
	var out: Array[String] = []
	if v is Array:
		for s: Variant in v:
			out.append(str(s))
	return out


static var ANIMS: Array[String] = _strings(_data.get("ANIMS"))
static var COMBAT_ANIMS: Array[String] = _strings(_data.get("COMBAT_ANIMS"))
## AnimName: an entry of ANIMS or COMBAT_ANIMS (a String).

## Row order of directions inside a sprite sheet.
static var SHEET_DIRS: Array[String] = _strings(_data.get("SHEET_DIRS"))

## The story cast (generated on demand; same 40x40 frame and anchor as Zampanò).
## (CastKey: an entry of CAST_KEYS; CharacterKey: 'zampano', 'bagnaskiz', 'cat' or a CastKey.)
static var CAST_KEYS: Array[String] = _strings(_data.get("CAST_KEYS"))

## Skins with the complete action set needed by the player controller.
## Campaign scripts still select Zampanò's costumes; the other dogs are ready for authored
## playable sections without adding or changing any story progression here.
## (PlayableCharacterKey: an entry of this list.)
static var PLAYABLE_CHARACTER_KEYS: Array[String] = _strings(_data.get("PLAYABLE_CHARACTER_KEYS"))

## Zampanò's costumes (ZampanoCostume): plain, and the armour (`zampanoCross` is an alias of the knight's sheet).
## Who the player controls (PlayAs): Zampanò, or (`?as=`, for authored sections and testing) another dog.
static var PLAY_AS: Array[String] = _strings(_data.get("PLAY_AS"))

## The skins in armour: they carry the sword and the shield (story/walk/combat.gd). A Set: key -> true.
static var ARMOURED_SKINS: Dictionary[String, bool] = _key_set(_data.get("ARMOURED_SKINS"))

static func _key_set(v: Variant) -> Dictionary[String, bool]:
	var out: Dictionary[String, bool] = {}
	for s: String in _strings(v):
		out[s] = true
	return out


## The skin for a costume of Zampanò's when someone else is played: Sbrimbrulòn wears his own
## armour in the dream, Bagnaskiz the Byzantine one (he is the emperors' face). Pure (tested).
static func costume_for(play_as: String, costume: String) -> String:
	if play_as == "zampano" or not (costume in ["zampano", "zampanoCross", "zampanoKnight"]):
		return costume
	var armoured: bool = costume == "zampanoKnight"
	if play_as == "sbrimbrulon":
		return "sbrimbrulonKnight" if armoured else "sbrimbrulon"
	return "bagnaskizEmperor" if armoured else "bagnaskiz"


## The armour each of the cast wears in the dream (levels 2 to 7): their delivered armoured
## sheets, with the same twelve actions as the plain ones. Zampanò's costume follows the campaign
## (systems/campaign/costumes.gd dream_skin); Bagnaskiz is not here: his dream faces (the marshal, the
## emperors) are chosen by the scripts. The rule: systems/campaign/costumes.gd dream_costume.
## (The TS comment names core/state/campaignSave.ts, where these no longer live.)
static var DREAM_ARMOUR: Dictionary[String, String] = _string_table(_data.get("DREAM_ARMOUR"))

static func _string_table(v: Variant) -> Dictionary[String, String]:
	var out: Dictionary[String, String] = {}
	if v is Dictionary:
		var d: Dictionary = v
		for k: Variant in d:
			out[str(k)] = str(d[k])
	return out


## RUN button icon (sprite update 1; without it the button draws chevrons in code).
static var RUN_ICON: String = str(_data.get("RUN_ICON", ""))

## Every character: the TS `CHARACTERS` (zampano, bagnaskiz, cat, then castDefs(CAST_KEYS), over which the TS spreads
## the timing and cast modules' entries in their places: gomona and menomale (their deliveries carry their own holds,
## so they replace castDefs' entry), the professor (his delivery: a man three times the dog's height, 120 x 120
## frames), the native deliveries (twelve humans at the Professor's scale, packed atlases, and the Doge)).
## Godot: the whole table is the exported one. Those entries equal the modules' exports (GomonaCharacter,
## MenomaleCharacter, ProfessorCharacter, NativeCast; tests/unit/test_sprites.gd compares them field by field) but are
## not the same objects: taking them from the modules here would make the static initializers depend on each other
## (whichever class loads first would read the other's table before it is set), and nothing compares them by identity.
static var CHARACTERS: Dictionary[String, CharacterDef] = _characters()

static func _characters() -> Dictionary[String, CharacterDef]:
	var v: Variant = _data.get("CHARACTERS")
	return CharacterDef.table_from_data(v) if v is Dictionary else {}


static var SPRITES: Dictionary[String, SpriteDef] = _sprites()

static func _sprites() -> Dictionary[String, SpriteDef]:
	var out: Dictionary[String, SpriteDef] = {}
	var v: Variant = _data.get("SPRITES")
	if v is Dictionary:
		var d: Dictionary = v
		for k: Variant in d:
			out[str(k)] = SpriteDef.from_data(d[k])
	apply_brief(out, _brief_strips())
	return out


## The sprites the TS wraps in `brief()` (manifest.ts: the knight's kit and the One-Dog Band's strips), in its order.
const BRIEF_KEYS: Array[String] = ["kitPennon", "kitSpurs", "kitSurcoat", "kitLance", "kitSaddle", "kitCoif", "kitMittens",
	"kitBridle", "kitWhetstone", "kitSeal", "kitHorseshoe", "kitHorn", "bandPulley", "bandNote", "bookPulley"]
## The strips the art brief has delivered (briefArt.ts's BRIEF_STRIPS, key -> file under godot/art/): written by the
## importer (scripts/art/import_brief.py) since phase 16, where the TS's importer wrote briefArt.ts.
const BRIEF_DATA: String = "res://data/brief_art.json"

static func _brief_strips() -> Dictionary:
	var d: Variant = JsData.load(BRIEF_DATA)
	var strips: Variant = (d as Dictionary).get("BRIEF_STRIPS") if d is Dictionary else null
	return strips if strips is Dictionary else {}

## The TS's `brief(def)`, applied as the module loads, as the TS's is: a sprite of BRIEF_KEYS takes its delivered strip
## once the importer lists one (`file`), else none (it keeps its drawing in code). The export held its result until phase
## 16; an import since lists a strip in brief_art.json alone, so the game applies the list itself.
static func apply_brief(sprites: Dictionary[String, SpriteDef], strips: Dictionary) -> void:
	for key: String in BRIEF_KEYS:
		if not sprites.has(key):
			continue
		var file: Variant = strips.get(key)
		sprites[key].file = String(file) if file is String and file != "" else ""


## Zampanò in armour: the conical helmet's tip is 11 px over the eyes, the head near the middle.
static var KNIGHT_HEAD: HeadFit = HeadFit.from_data(_data.get("defaultHeadFit", {"eyes": {}, "sniff": {}}))

## Per skin; the others (other dogs played with `?as=`) use the knight's, close enough.
## (The plain Maltese: a big fluffy head, its top 10 px over the eyes; lower and pushed forward
## in the three-quarter views (looking down: the eyes lower still under the fringe).)
static var HEAD_FITS: Dictionary[String, HeadFit] = _head_fits()

static func _head_fits() -> Dictionary[String, HeadFit]:
	var out: Dictionary[String, HeadFit] = {}
	var v: Variant = _data.get("HEAD_FITS")
	if v is Dictionary:
		var d: Dictionary = v
		for k: Variant in d:
			out[str(k)] = HeadFit.from_data(d[k])
	return out


static func head_fit(key: String) -> HeadFit:
	var fit: Variant = HEAD_FITS.get(key)
	return fit if fit != null else KNIGHT_HEAD


## How each piece of head gear sits: `rest` is the px from his eyes to the sprite's anchor while it
## is pushed up (its rim just over his eyes, so he can see); it slides STORY.HEAD_GEAR.DROP px lower
## at the visor's MAX, the rim down over his eyes and the top still over his head (and the tip of
## his own helmet): tests/unit/test_head_gear.gd checks both on the delivered sheets.
static var GEAR_FIT: Dictionary[String, GearFit] = _gear_fit()

static func _gear_fit() -> Dictionary[String, GearFit]:
	var out: Dictionary[String, GearFit] = {}
	var v: Variant = _data.get("GEAR_FIT")
	if v is Dictionary:
		var d: Dictionary = v
		for k: Variant in d:
			out[str(k)] = GearFit.new(float((d[k] as Dictionary)["rest"]))
	return out


## (SpriteKey: a key of SPRITES.)

## The plunder of 1204 (Constantinople_1204_Objects.zip): each in the world and close up.
static var PLUNDER_KEYS: Array[String] = _strings(_data.get("PLUNDER_KEYS"))

## The story's items (drawn in code; a delivered strip for some, the Professor's face). The Green
## Zone test edition does not load their strips (`BootArt.storyStrips`) and does not ship them.
static var STORY_ITEM_KEYS: Array[String] = _strings(_data.get("STORY_ITEM_KEYS"))

## The band's strips (SPRITES, `brief`): loaded at boot when delivered, never drawn there (their
## drawings in code are the band's own, made on first use); the story's, so the Green Zone test edition
## does not load them (`BootArt.storyStrips`).
static var BAND_STRIP_KEYS: Array[String] = _strings(_data.get("BAND_STRIP_KEYS"))


static func texture_name(key: String, anim: String, dir: String, frame: int) -> String:
	return "%s_%s_%s_%d" % [key, anim, dir, frame]


static func sprite_name(key: String, variant: int = 0) -> String:
	return "%s_%d" % [key, variant]


## Ground tile texture names (generated per level palette).
## path: 16 edge masks x 2 variants -> `path_<mask>_<v>`.
static var TILE_VARIANTS: Dictionary[String, int] = _tile_variants()

static func _tile_variants() -> Dictionary[String, int]:
	var out: Dictionary[String, int] = {}
	var v: Variant = _data.get("TILE_VARIANTS")
	if v is Dictionary:
		var d: Dictionary = v
		for k: Variant in d:
			out[str(k)] = int(d[k])
	return out
