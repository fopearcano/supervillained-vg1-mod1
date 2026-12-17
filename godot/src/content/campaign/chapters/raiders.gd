## Port of src/content/campaign/chapters/raiders.ts
## The bullies in costume who come for the treats in the dream's walks (ChapterDef.raiders;
## story/walk/forage.gd): the lawn's bully pug's job, done by the cast in the level's armour. Bark
## them off. Their jeers keep their own voices: Jack's SIGNOR and LITTLE KNIGHT (errand.gd
## CUT_OFF_LINES), Watson's MAN (TRICK_LINES), Bagnaskiz's SIGNOR VILLANO and his toll (TOLL_LINES).
## ADAPTATION (docs/STORY.md, Systems).
##
## Godot (docs/godot-port/reference/phase10-design-note.md): `class_name Raiders`; each RaiderDef is a static var (an
## object made with `new` cannot be a const), made from literals only (no other class's static var: no load order).
class_name Raiders
extends RefCounted

static var JACK_AT_THE_TREATS: CampaignTypes.RaiderDef = CampaignTypes.RaiderDef.new(
	"jack",
	"jack",
	["THESE ARE MINE, SIGNOR!", "TOO SLOW, LITTLE KNIGHT!", "A KNIGHT SHARES HIS BREAD, NO?"] as Array[String])

static var WATSON_AT_THE_TREATS: CampaignTypes.RaiderDef = CampaignTypes.RaiderDef.new(
	"watson",
	"watson",
	["FINDERS KEEPERS, MAN.", "YOU WERE NOT EATING THAT, MAN.", "CRUNCHY, MAN."] as Array[String])

## Bagnaskiz in the Emperor's face (level 7): his toll, taken in treats.
static var EMPEROR_AT_THE_TREATS: CampaignTypes.RaiderDef = CampaignTypes.RaiderDef.new(
	"bagnaskizEmperor",
	"emperor",
	["SIGNOR VILLANO. THE EMPEROR TAKES HIS SHARE.", "TRIBUTE, LITTLE DOG.", "THE USUAL APOLOGY."] as Array[String])
