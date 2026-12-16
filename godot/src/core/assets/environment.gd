## STUB until phase 03
## Port of src/core/assets/environment.ts (stub): chosenArtBank, the one function boot calls, ported as it is (it
## decides nothing else before phase 03 loads the banks).
class_name EnvironmentArt
extends RefCounted


## The environment art bank of this visit: `?art=new|current` in the page's query (not saved), else OPTIONS > ART.
static func chosen_art_bank(new_art: bool, search: String = "") -> String:
	var asked: Variant = JsUrl.search_param(search, "art")
	if asked == "new" or asked == "current":
		return asked
	return "new" if new_art else "current"
