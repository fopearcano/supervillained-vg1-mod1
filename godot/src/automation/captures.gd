## New, no TS twin: the pixel lock's list (scripts/lockCaptures.mjs's CAPTURES, phase 15), capture for capture in its
## order: each capture's id, the shots it takes and the ScreensRunner recipe that plays it step for step (the TS's step
## counts, inputs and batch sizes: a shot renders without stepping, `__sv.step(0)`, and the render clocks move once per
## batch, so the batches are part of the baseline). The recipes are ScreensRunner's (automation/screens.gd: each names
## its capture), written phase by phase from 05 on; `gz-art-new` is phase 15's (recipe_gz_art_new).
##
## The Godot locks (`npm run godot:lock`, scripts/godot/lock.mjs) run each capture once under Xvfb with OpenGL 3
## (`--runner=screens --capture=<id> --out=<folder>`: every shot of the capture saved there), hash every PNG (SHA-256)
## and keep it with its Math.random draws in docs/baselines-godot/captures.json; `--runner=screens --list-captures`
## prints this list (`capture <id> <shot>...`), headless too. A capture's page is the lock's (ScreensRunner._lock_page:
## upright 400 x 860, seed 1, the full game, no option but those the recipe sets itself), where every shot's draws must
## also equal the TS lock's (docs/baselines/captures.json): a recipe at another moment fails.
##
## A recipe is part of its baseline: changing a step count or an input changes its shots, which are then recorded again
## (`npm run godot:lock -- record pixels --only <ids>`), never together with a change of the game.
class_name LockCaptures
extends RefCounted

## scripts/lockCaptures.mjs's CAPTURES in order: {id, shots, recipe (a ScreensRunner method)}.
const CAPTURES: Array[Dictionary] = [
	{"id": "title", "shots": ["title"], "recipe": "recipe_title"},
	{"id": "options", "shots": ["options", "controls"], "recipe": "recipe_options"},
	{"id": "couch", "shots": ["couch"], "recipe": "recipe_couch"},
	{"id": "glossary", "shots": ["glossary-1", "glossary-crusader", "glossary-bullying"], "recipe": "recipe_glossary"},
	{"id": "gz-walk", "shots": ["gz-walk", "gz-behind-tree"], "recipe": "recipe_gz_walk"},
	{"id": "gz-digestion", "shots": ["gz-hud", "gz-warning", "gz-poop", "gz-pee"], "recipe": "recipe_gz_digestion"},
	{"id": "gz-attack", "shots": ["gz-attack-title", "gz-attack", "gz-bark", "gz-cat-ball"], "recipe": "recipe_gz_attack"},
	{"id": "gz-ambush", "shots": ["gz-ambush-voices", "gz-ambush-waiting", "gz-ambush-now", "gz-ambush-rush",
		"gz-ambush-scare", "gz-ambush-after"], "recipe": "recipe_gz_ambush"},
	{"id": "gz-flow", "shots": ["gz-card", "gz-briefing", "gz-pause", "gz-snap", "gz-supervillained", "gz-level-end"],
		"recipe": "recipe_gz_flow"},
	{"id": "story-3.4", "shots": ["story-3.4"], "recipe": "recipe_story_3_4"},
	{"id": "story-4.1", "shots": ["story-4.1"], "recipe": "recipe_story_4_1"},
	{"id": "story-5.4", "shots": ["story-5.4"], "recipe": "recipe_story_5_4"},
	{"id": "story-6.2", "shots": ["story-6.2"], "recipe": "recipe_story_6_2"},
	{"id": "story-7.5", "shots": ["story-7.5"], "recipe": "recipe_story_7_5"},
	{"id": "story-8.1", "shots": ["story-8.1"], "recipe": "recipe_story_8_1"},
	{"id": "story-3.4-new", "shots": ["story-3.4-new"], "recipe": "recipe_story_3_4_new"},
	{"id": "story-7.1", "shots": ["story-7.1"], "recipe": "recipe_story_7_1"},
	{"id": "story-6.3", "shots": ["story-6.3"], "recipe": "recipe_story_6_3"},
	{"id": "story-7.5-fog", "shots": ["story-7.5-fog"], "recipe": "recipe_story_7_5_fog"},
	{"id": "story-1.1", "shots": ["story-1.1-visor", "story-1.1-walking"], "recipe": "recipe_story_1_1"},
	{"id": "story-2.1", "shots": ["story-2.1-helm"], "recipe": "recipe_story_2_1"},
	{"id": "story-2.3", "shots": ["story-2.3-second-pickup"], "recipe": "recipe_story_2_3"},
	{"id": "story-pause", "shots": ["story-pause", "story-pause-resumed"], "recipe": "recipe_story_pause"},
	{"id": "story-snap", "shots": ["story-snap", "story-professor"], "recipe": "recipe_story_snap"},
	{"id": "art-new", "shots": ["art-new-title"], "recipe": "recipe_art_new_title"},
	{"id": "gz-art-new", "shots": ["gz-walk-art-new"], "recipe": "recipe_gz_art_new"},
	{"id": "gz-world-curved", "shots": ["gz-walk-curved"], "recipe": "recipe_gz_world_curved"},
	{"id": "story-3.4-globe", "shots": ["story-3.4-globe"], "recipe": "recipe_story_3_4_globe"},
]


## The capture `id` of the list, or an empty Dictionary.
static func capture(id: String) -> Dictionary:
	for c: Dictionary in CAPTURES:
		if c["id"] == id:
			return c
	return {}


## Every shot the lock takes, in the list's order.
static func shots() -> Array[String]:
	var out: Array[String] = []
	for c: Dictionary in CAPTURES:
		for s: String in c["shots"]:
			out.append(s)
	return out
