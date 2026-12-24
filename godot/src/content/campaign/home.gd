## Port of src/content/campaign/home.ts
## 8.2 "What he can tell": each marvel of the dream is furniture of the study, borrowed (Wonders Book,
## the book of impressions). Nothing comes back from the dream; the dream took these from home.
## Pure data so it can be tested.
class_name Home
extends RefCounted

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
