## Port of src/systems/campaign/kit.ts
## The knight's kit (pure, tested): twelve pieces of a knight's harness, one hidden on each dream
## errand's stage, found by going round the stage as a dog does, by the nose (story/walk/forage.gd).
## The finds are optional: like the One-Dog Band's (band.gd) they never touch the story's choices,
## meters, quotas, fights or the ending, only the kit's page in the Wonders Book. Nothing physical
## comes back from the dream: the Book keeps what he found, as it keeps the marvels. The ids are
## stable save keys, independent of the names shown.
##
## A Kit is a Dictionary {"found": Array of KitIds (Strings, untyped)}, as the save holds it. KitId: a String of
## KIT_IDS.
class_name Kit
extends RefCounted

## The twelve pieces, in the order the story meets them (and the Book shows them).
const KIT_IDS: Array[String] = ["pennon", "spurs", "surcoat", "lance", "saddle", "coif", "mittens", "bridle", "whetstone", "seal", "horseshoe", "horn"]

## A piece of the kit (the TS interface KitPiece).
class KitPiece extends RefCounted:
	var id: String
	## Its name (the notice and the Book).
	var name: String
	## The Book's line about it.
	var line: String
	## The scene whose errand hides it (`ErrandDef.kit` there; tests/forage.test.ts checks it).
	var scene: String
	## How it is drawn, lying where it was left (a SpriteKey).
	var sprite: String

	func _init(p_id: String, p_name: String, p_line: String, p_scene: String, p_sprite: String) -> void:
		id = p_id
		name = p_name
		line = p_line
		scene = p_scene
		sprite = p_sprite

## The pieces, in KIT_IDS order: one per dream errand, from the tourney field to the dream's last scraps.
static var KIT_PIECES: Array[KitPiece] = [
	KitPiece.new("pennon", "A PENNON", "A KNIGHT'S LITTLE FLAG, FOR THE TIP OF A LANCE. LEFT ON THE TOURNEY FIELD.", "2.2", "kitPennon"),
	KitPiece.new("spurs", "GILT SPURS", "THE FIRST THING BUCKLED ON A NEW KNIGHT. HE HAS FOUR FEET AND TWO SPURS.", "2.3", "kitSpurs"),
	KitPiece.new("surcoat", "A SURCOAT", "A CLOTH COAT OVER THE MAIL, AGAINST THE SUN AND THE RAIN. IT REACHES THE GROUND.", "3.2", "kitSurcoat"),
	KitPiece.new("lance", "A LANCE", "TEN FEET OF ASH WITH AN IRON POINT. HE CAN LIFT ONE END.", "3.4", "kitLance"),
	KitPiece.new("saddle", "A WAR SADDLE", "HIGH IN FRONT AND HIGH BEHIND, SO A KNIGHT STAYS ON. THE HORSE IS ANOTHER MATTER.", "4.1", "kitSaddle"),
	KitPiece.new("coif", "A MAIL COIF", "A HOOD OF RINGS FOR UNDER THE HELMET. IT SMELLS OF SOMEBODY ELSE.", "4.3", "kitCoif"),
	KitPiece.new("mittens", "MAIL MITTENS", "RINGS FOR THE HANDS. HE HAS PAWS. HE KEPT THEM.", "5.2", "kitMittens"),
	KitPiece.new("bridle", "A BRIDLE", "FOR A HORSE HE DOES NOT HAVE. YET.", "5.3", "kitBridle"),
	KitPiece.new("whetstone", "A WHETSTONE", "FOR THE SWORD'S EDGE IN THE LONG WINTER. HE LICKED IT. SALT.", "6.1", "kitWhetstone"),
	KitPiece.new("seal", "A KNIGHT'S SEAL", "A KNIGHT ON HORSEBACK, IN WAX, ON A STRING. NOT HIM. NOT YET.", "6.3", "kitSeal"),
	KitPiece.new("horseshoe", "A HORSESHOE", "IRON, STILL WARM FROM THE FIRE. NOBODY SWEARS AN OATH OVER A HORSESHOE.", "7.9", "kitHorseshoe"),
	KitPiece.new("horn", "A HORN", "THE DREAM'S LAST SCRAP: A HUNTING HORN, TO CALL THE OTHERS. HE BLEW IT. IT SAID WOOF.", "8.1", "kitHorn"),
]

static func is_kit_id(v: Variant) -> bool:
	return v is String and KIT_IDS.has(v)

## The piece of an id (null for an unknown one, the TS's undefined behind its `!`).
static func kit_piece(id: String) -> KitPiece:
	for p: KitPiece in KIT_PIECES:
		if p.id == id:
			return p
	return null

static func new_kit() -> Dictionary:
	return {"found": []}

## A kit as a save holds it, made safe: only known ids, each once, in the Book's order. Anything
## else (missing, damaged, a save from before the kit) is an empty kit.
static func clean_kit(raw: Variant) -> Dictionary:
	# `raw && typeof raw === 'object'`: an array too, whose `found` is undefined.
	var r: Dictionary = raw if raw is Dictionary else {}
	var list: Array = r.get("found") if r.get("found") is Array else []
	return {"found": _ids_in(KIT_IDS, func(id: String) -> bool: return list.has(id))}

## He found a piece: true the first time, false (and nothing changes) after.
static func find_piece(state: Dictionary, id: String) -> bool:
	var kit: Dictionary = state["kit"]
	if (kit["found"] as Array).has(id):
		return false
	var found: Array = kit["found"]
	kit["found"] = _ids_in(KIT_IDS, func(k: String) -> bool: return k == id or found.has(k))
	return true

static func has_piece(state: Dictionary, id: String) -> bool:
	return (state["kit"]["found"] as Array).has(id)

## Every piece found: a knight, from the spurs to the horn.
static func kit_complete(kit: Dictionary) -> bool:
	var found: Array = kit["found"]
	return KIT_IDS.all(func(id: String) -> bool: return found.has(id))

## A finished replay keeps only what it newly found for the kit: the pieces are added to the saved
## campaign; nothing else of the replay is (as the band's finds, band.gd `merge_band`). Returns the
## pieces added.
static func merge_kit(into: Dictionary, from: Dictionary) -> Array:
	var kit: Dictionary = into["kit"]
	var from_found: Array = from["found"]
	var into_found: Array = kit["found"]
	var added: Array = _ids_in(KIT_IDS, func(id: String) -> bool: return from_found.has(id) and not into_found.has(id))
	if added.size() > 0:
		kit["found"] = _ids_in(KIT_IDS, func(id: String) -> bool: return into_found.has(id) or added.has(id))
	return added

## `IDS.filter(keep)` as the plain (untyped) Array the state holds (a filter of a typed Array stays typed).
static func _ids_in(ids: Array[String], keep: Callable) -> Array:
	var out: Array = []
	for id: String in ids:
		if keep.call(id):
			out.append(id)
	return out
