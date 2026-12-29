## Port of src/content/campaign/home.ts
## The neighbourhood shared by levels 1 and 8. In 8.2, "What he can tell": each marvel of the dream is furniture of the study, borrowed (Wonders Book,
## the book of impressions). Nothing comes back from the dream; the dream took these from home.
## Pure data so it can be tested.
class_name Home
extends RefCounted

## The same lane in 1.3 and 8.3. On his return, the bowl starts where Watson dragged it and Jack where he sprang to.
static var LAWN_RIM: SvProjection.Vec2 = SvProjection.Vec2.new(13.5, 3.5)
static var LAWN_BOWL: SvProjection.Vec2 = SvProjection.Vec2.new(14.6, 2.4)
static var JACK_SPRING: SvProjection.Vec2 = SvProjection.Vec2.new(14.4, 4.3)
static var JACK_BACK: SvProjection.Vec2 = SvProjection.Vec2.new(16.5, 4.5)
static var WATSON_AT: SvProjection.Vec2 = SvProjection.Vec2.new(15.3, 2.6)
const LAWN_TOLL: String = "YOU KNOW THE TOLL."

## Where another dog drinks from (1.3 and, the same picture, 8.4): this far along both axes from the bowl, level with it on the
## screen on its right side, turned left to it: his muzzle comes down in the bowl and neither hides the other.
const SIP_SIDE: float = 0.5
const SIP_FACE: String = "W"


static func sip_at() -> SvProjection.Vec2:
	return SvProjection.Vec2.new(LAWN_RIM.x + SIP_SIDE, LAWN_RIM.y - SIP_SIDE)


## The same paw over the water, wherever the bowl now stands.
static func toll_stand(bowl: SvProjection.Vec2) -> SvProjection.Vec2:
	var lean: float = Config.COMBAT.TOLL.STAND / JsMath.SQRT2
	return SvProjection.Vec2.new(bowl.x - lean, bowl.y - lean)


const HOME_OBJECTS: Dictionary[String, String] = {
	"THE GREAT SHIPS": "A TOY SHIP ON THE SHELF",
	"THE HORSE TRANSPORTS": "A WOODEN HORSE",
	"THE GALLEYS": "A PAPER BOAT",
	"THE FLEET LEAVING VENICE": "A LITTLE FLAG ON THE DESK",
	"THE GREAT WALLS": "A ROW OF BOOKS LIKE TOWERS",
	"THE CITY OF ROOFS": "A PILE OF CUSHIONS",
	"THE GOLDEN DOMES": "THE LAMPSHADE (IT IS A DOME)",
	"THE PALACE OF THE LION'S MOUTH": "A SHINY BISCUIT TIN",
	"THE CARVED COLUMN": "THE CHAIR LEG, WITH HIS TOOTH MARKS ON IT",
	"THE BRONZE HERCULES": "THE PROFESSOR'S BOOKENDS",
	"A LAMP IN A COURTYARD": "THE DESK LAMP",
	"BREAD NOBODY PAID FOR": "HIS OWN BOWL (IT IS ALWAYS FULL)",
	"THE GREAT CHURCH": "AN UPTURNED GOLDEN BOWL",
	"THE HIPPODROME": "THE RUG (IT IS A RACETRACK)",
	"AN EMPTY PEDESTAL": "AN EMPTY SPOT ON THE SHELF",
}

static func home_object(marvel: String) -> String:
	# `marvel.replace(/^THE /, '')`: the prefix taken once, only at the start (trim_prefix).
	return HOME_OBJECTS.get(marvel, "A SOUVENIR OF %s" % marvel.trim_prefix("THE "))

## Every marvel name the campaign can award (for validation).
static var KNOWN_MARVELS: Array[String] = _keys()

## `Object.keys(HOME_OBJECTS)`.
static func _keys() -> Array[String]:
	var out: Array[String] = []
	for k: String in HOME_OBJECTS:
		out.append(k)
	return out
