## Port of src/systems/campaign/costumes.ts
## Which costume he wears in the dream (pure).
class_name Costumes
extends RefCounted

## Skin Zampanò wears in the dream: the armour, from its first scene (2.1). He falls asleep in his
## dog bed (1.5) and the dream makes him a crusader; the sword and the shield come later, with the
## `knight` ability (2.3). (Version 2 dressed him from the rag cross of the old 1.5.)
static func dream_skin() -> String:
	return "zampanoKnight"

## Who a scene's character is in the dream: the cast wear their armour throughout it (the
## owner's decision), so a cast key with an armoured sheet becomes that sheet (jack: jackKnight,
## manifest DREAM_ARMOUR). Everything else is left as the script wrote it: levels 1 and 8, keys
## already armoured, Bagnaskiz's faces, the cast without armour. `play_as`: the dog the player is
## (`?as=`) already wears his own armour, so a plain copy of him in a script stays plain instead of
## becoming a second armoured one. Pure (tested).
static func dream_costume(who: String, chapter: float, play_as: String = "zampano") -> String:
	if not CampaignRules.is_dream_chapter(chapter) or who == play_as:
		return who
	return Manifest.DREAM_ARMOUR.get(who, who)
