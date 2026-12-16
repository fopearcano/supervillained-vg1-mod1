## Port of src/systems/campaign/model.ts
## The story campaign's persistent state and its rules (pure, unit-tested).
##
## Meters (VG1 "systems taken from the board", re-anchored by the Fourth Crusade rewrite):
##  - Sentiment (formerly Commozione): filled by weeping, wonder and caring; big actions spend it;
##    an unmoved Zampanò cannot act.
##  - Supervillained (formerly Supervillain): character, what a knight is made of; rises with
##    courage, comradeship and kept oaths. It stops at 99 in the dream and is full (100) only after
##    it; he cannot leave the dream below 90 (7.9), and from 90 he cannot be pushed off the lawn.
##  - Grace: the forms he swore to or was given (his vow, the pope's prohibition at Zara, the oath
##    before the assault, declaring what he picks up). Breaking a form costs Grace even when every
##    authority forgives. It measures his observance, not divine favour.
##  - Standing: what the camp and its leaders think of him (dissent costs standing, not the level).
##
## The TS module is types and one constant; GDScript has no type aliases, so the types are documented here and the
## values are plain data (docs/godot-port design note of phase 07, section 1):
##
## - MeterKey: a String, 'sentiment' | 'supervillained' | 'grace' | 'standing'.
## - Ability: a String, 'knight' (sword and shield, 2.3) | 'sermon'. (Version 2 had `cross`, the rag cross of the old
##   1.5.)
## - FlagValue: a String, a float or a bool.
## - Effects: a Dictionary with the TS keys, each optional (a key absent is the TS undefined): `sentiment`,
##   `supervillained`, `grace`, `standing` (floats), `flags` (a Dictionary String -> FlagValue), `marvel` (a String or
##   an Array of Strings), `item`, `value`, `remembered`, `shard` (Strings), `unlock` (an Ability), `coins` (a float).
## - Book: a Dictionary {
##     `marvels`: Wonders Book: marvels found by looking. Each one becomes an object at home in 8.2.
##     `items`: Things he carries home: the fresco, the identity card...
##     `values`: Values learned (Comradeship, Physical courage, Kept oaths, An honest share, Resistance).
##     `remembered`: The one line per dream scene that makes no sense, and is remembered.
##     `shards`: The knight's lessons he takes to heart under the Professor's lecture (1.2; key kept from v2's lecture
##       scraps).
##   } (untyped Arrays of Strings).
## - CampaignState: a Dictionary with the TS keys in the order newCampaign() writes them (CampaignRules.new_campaign):
##     `version`: 3.0.
##     `completed`: the scenes done (an Array of Strings).
##     `meters`: a Dictionary MeterKey -> float.
##     `flags`: a Dictionary String -> FlagValue.
##     `book`: a Book.
##     `band`: The One-Dog Band (systems/campaign/band.gd): optional finds, outside the story's choices and meters.
##       Added inside version 3 (older saves open with an empty band); a replay keeps them.
##     `kit`: The knight's kit (systems/campaign/kit.gd): pieces found by the nose on the dream errands' stages,
##       optional like the band's finds. Added inside version 3 (older saves open with none).
##     `belly`: The treats eaten in the story's walks, the poops and the digestion carried from scene to scene
##       (systems/campaign/belly.gd). Added inside version 3 (older saves open with an empty belly).
##     `abilities`: an Array of Abilities.
##     `coins`: a float.
##     `playTime`: Seconds played (story scenes and the Green Zone walk; replays not counted).
##     `savedAt`: When it was last saved (ms since 1970), null before the first save.
##     `notice`: Shown once on CONTINUE or the story menu, then cleared (see migrateV1, migrateV2), or null.
##   Every number in it is a float (JSON reads every number as a float); lists are untyped Arrays.
## - StoryNotice: A one-time message shown before the story continues: 'dream-rewritten' | 'level1-rewritten'.
## - Change: A human-readable change, used for popups ("+10 SENTIMENT"): a Dictionary {"label": String,
##   "positive": bool}.
## - Ending: The 7.8 choice decides the ending: he called the pilgrims to their oath himself (THE KNIGHT, 'knight'), or
##   stood silent while Niketas did (THE WITNESS; internal key 'alpha', kept for save compatibility).
## - GraceTier: Grace, as the telling in 8.2 and the ending show it: 'high' | 'mid' | 'low'.
class_name CampaignModel
extends RefCounted

## Save format: 3 = Level 1 rewritten (the knight's lessons in 1.2, Santina's ball in 1.4, the dog
## bed in 1.5) and the meters renamed (Sentiment, Supervillained); 2 = the Fourth Crusade dream
## (docs/STORY.md); 1 = the earlier anthology dream. Migrations: core/state/campaign_save.gd.
const STORY_VERSION: float = 3.0
