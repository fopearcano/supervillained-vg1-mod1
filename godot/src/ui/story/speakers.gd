## Port of src/ui/story/speakers.ts
## Who speaks in the story: name, colour and portrait.
##
## (A module with no class: `class_name Speakers`. A speaker is a Dictionary with the TS keys `name`, `color` (a CSS
## colour) and `portrait` (a CharacterKey, 'professor', or null). Renamed (GDScript names): `speakerOf` is the static
## `Speakers.speaker_of`; it returns the table's own entry (read-only, as the TS's is never changed), or a new one.)
class_name Speakers
extends RefCounted

const C := Config.C

## Speaker names, colors and portraits.
const SPEAKERS: Dictionary = {
	"zampano": {"name": "ZAMPANO", "color": C.white, "portrait": "zampano"},
	"sbrimbrulon": {"name": "SBRIMBRULON", "color": "#e08848", "portrait": "sbrimbrulon"},
	"bagnaskiz": {"name": "BAGNASKIZ", "color": C.orange, "portrait": "bagnaskiz"},
	"marshal": {"name": "THE MARSHAL", "color": C.orange, "portrait": "bagnaskizMarshal"},
	"emperor": {"name": "THE EMPEROR", "color": "#c070f0", "portrait": "bagnaskizEmperor"},
	"jack": {"name": "JACK", "color": "#ff8ab8", "portrait": "jack"},
	"watson": {"name": "WATSON", "color": "#d8d4c8", "portrait": "watson"},
	"santina": {"name": "SANTINA", "color": C.hotPink, "portrait": "santina"},
	"gomona": {"name": "GOMONA", "color": "#f16b8c", "portrait": "gomona"},
	"menomale": {"name": "MENOMALE", "color": "#f1a58f", "portrait": "menomale"},
	"confusione": {"name": "CONFUSIONE", "color": "#ffa040", "portrait": "confusione"},
	"professor": {"name": "PROFESSOR BEARDER", "color": "#f0d8a0", "portrait": "professor"},
	"doge": {"name": "THE DOGE", "color": "#e8c048", "portrait": "doge"},
	"king": {"name": "THE SAINTLY KING", "color": "#8ab0ff", "portrait": "king"},
	"emir": {"name": "THE EMIR", "color": "#f0f0f0", "portrait": "emir"},
	"legate": {"name": "THE LEGATE", "color": "#f4f0e4", "portrait": "legate"},
	"cellarer": {"name": "THE CELLARER", "color": "#c8a070", "portrait": "cellarer"},
	"clerkA": {"name": "BLACK CLERK", "color": "#9a9ab0", "portrait": "clerkA"},
	"clerkB": {"name": "WHITE CLERK", "color": "#ffffff", "portrait": "clerkB"},
	"preacher": {"name": "THE PREACHER", "color": "#d8b080", "portrait": "preacher"},
	"stranger": {"name": "A BAREFOOT MAN", "color": "#d8c0a0", "portrait": "stranger"},
	"burgher": {"name": "A BURGHER", "color": "#a8d0a8", "portrait": "burgher"},
	"marquis": {"name": "THE MARQUIS", "color": "#f08080", "portrait": "marquis"},
	"prince": {"name": "THE PRINCE", "color": "#f0e0b0", "portrait": "prince"},
	"lady": {"name": "A LADY", "color": "#d8a8f0", "portrait": "lady"},
	"greek": {"name": "A GREEK", "color": "#c890e0", "portrait": "greek"},
	"voice": {"name": "A VOICE", "color": C.cyan, "portrait": null},
	"crowd": {"name": "THE CROWD", "color": C.yellow, "portrait": "crowdA"},
	"knight": {"name": "A KNIGHT", "color": "#d0d8e8", "portrait": "knight"},
	# The Fourth Crusade dream (docs/STORY.md).
	"fulk": {"name": "FULK OF NEUILLY", "color": "#d8b080", "portrait": "fulk"},
	"clerk": {"name": "A CLERK", "color": "#ffffff", "portrait": "clerk"},
	"abbot": {"name": "THE ABBOT OF VAUX", "color": "#f4f0e4", "portrait": "abbot"},
	"envoy": {"name": "AN ENVOY", "color": "#f4f0e4", "portrait": "envoy"},
	"bishop": {"name": "A BISHOP", "color": "#f4f0e4", "portrait": "bishop"},
	"niketas": {"name": "NIKETAS", "color": "#c890e0", "portrait": "niketas"},
	"cook": {"name": "THE COOK", "color": "#c8a070", "portrait": "cook"},
	"sailmaker": {"name": "A SAILMAKER", "color": "#a8d0a8", "portrait": "sailmaker"},
	"householdWoman": {"name": "A WOMAN OF THE HOUSEHOLD", "color": "#d8a8f0", "portrait": "householdWoman"},
	"pilgrim": {"name": "A PILGRIM", "color": "#c8b090", "portrait": "pilgrim"},
	"venetian": {"name": "A VENETIAN", "color": "#d8b080", "portrait": "venetian"},
}


static func speaker_of(key: String) -> Dictionary:
	var sp: Variant = SPEAKERS.get(key)
	if sp != null:
		return sp
	return {"name": key.to_upper(), "color": C.white, "portrait": null}
