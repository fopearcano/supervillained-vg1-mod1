## Port of src/content/campaign/endings.ts
## What the ending says about each meter.
class_name Endings
extends RefCounted

## Extra ending lines from Grace and Standing.
static func ending_notes(state: Dictionary) -> Array[String]:
	var out: Array[String] = []
	var tier: String = CampaignRules.grace_tier(state)
	out.append(
		"HE KEPT THE FORMS HE SWORE TO, EVEN THE SMALL ONES NOBODY CHECKS." if tier == "high"
		else "HE KEPT MOST OF THE FORMS HE SWORE TO. ABOUT THE REST HE HAS A LONG EXPLANATION." if tier == "mid"
		else "HE BROKE THE FORMS HE SWORE TO, AND EVERY AUTHORITY FORGAVE HIM. HE HAS NOT QUITE FORGIVEN HIMSELF.")
	# `st >= FOND` reads the saved value as JS does (ToNumber).
	var st: float = JsJson.to_number((state["meters"] as Dictionary).get("standing"))
	out.append(
		"THE CAMP REMEMBERS HIM FONDLY. THE DOGS AT THE FENCES WATCH HIM DRINK AND SAY NOTHING."
		if st >= Config.STORY.STANDING.FOND
		else "THE CAMP REMEMBERS HIM, MORE OR LESS." if st >= Config.STORY.STANDING.FAIR
		else "THE MARSHAL REMEMBERS WHO SPOKE AGAINST HIM. HE WALKED ON ANYWAY.")
	return out
