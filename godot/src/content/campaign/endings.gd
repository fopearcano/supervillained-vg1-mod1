## Port of src/content/campaign/endings.ts
## The two voices at the oath and what the ending says about each meter.
class_name Endings
extends RefCounted

## The words spoken in 7.8, recorded in the Book, and quoted back in 8.2.
const KNIGHT_CALL: String = "NO HAND ON A WOMAN! YOU SWORE!"
const NIKETAS_CALL: String = "YOU SWORE AN OATH! LET HER GO!"

## The ending's two notes, Grace's then Standing's, by tier (SV-Bowl prompt 13, FRAMING.md "Exact meter copy"; the TS's
## longer sentences were replaced on purpose: DECISIONS.md, "The framing"). Keys: Grace "high" / "mid" / "low",
## Standing "fond" / "fair" / "marshal". The tiers and their thresholds are the TS's (Config.STORY.GRACE, STANDING).
const NOTES: Dictionary = {
	"high": "HE KEPT EVEN THE PROMISES NOBODY CHECKED.",
	"mid": "HE KEPT MOST. THE REST NEEDS A LONG EXPLANATION.",
	"low": "EVERYONE FORGAVE HIM. HE HASN'T QUITE MANAGED IT.",
	"fond": "THE CAMP REMEMBERS HIM FONDLY.",
	"fair": "THE CAMP REMEMBERS HIM. MORE OR LESS.",
	"marshal": "THE MARSHAL REMEMBERS WHO SPOKE AGAINST HIM.",
}


## Extra ending lines from Grace and Standing. `notes`: the copy by tier (NOTES; the tests hand the TS's sentences to
## hold the branches to the TS's fixtures).
static func ending_notes(state: Dictionary, notes: Dictionary = NOTES) -> Array[String]:
	var out: Array[String] = []
	var tier: String = CampaignRules.grace_tier(state)
	out.append(str(notes["high"]) if tier == "high" else str(notes["mid"]) if tier == "mid" else str(notes["low"]))
	# `st >= FOND` reads the saved value as JS does (ToNumber).
	var st: float = JsJson.to_number((state["meters"] as Dictionary).get("standing"))
	out.append(
		str(notes["fond"]) if st >= Config.STORY.STANDING.FOND
		else str(notes["fair"]) if st >= Config.STORY.STANDING.FAIR
		else str(notes["marshal"]))
	return out
