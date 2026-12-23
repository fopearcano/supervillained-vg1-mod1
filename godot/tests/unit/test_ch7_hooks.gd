extends TestCase
## Godot-only (phase 13: level 7 has no TS test of its own; its scripts are compared by test_chapter_scripts, its errand
## by test_errand, its games by the action and bridge game tests, the sacks by test_sack_race_walk and its play by the
## traces, `npm run trace -- --story=7.1`, under the autopilot): level 7's closures
## (godot/src/content/campaign/chapters/ch7.gd: the run-time steps, the walk hooks and pilot hints, the band spots of 7.3
## and 7.7, the race's lines, the dream's hold) driven as the TS dump drives src/content/campaign/chapters/ch7.ts (the
## fixture `level_7/hooks`, scripts/godot/dump/level_7.dump.ts; test_ch5_6_hooks.gd is the model): 7.1's OOOH; 7.2's
## landing (onReach at each waypoint, the axe-men and the notice at k 1, the banner following the Doge), the skipped
## landing's parapet, the stand's fight and the axe-men going back up; 7.3's charge played whole beside Pierre, and hook
## by hook: Flanders out, back, home (0.59, 0 and 0.61 from the camp's line, then 0.5), spurred (legT exactly 3, then
## over it) and level (his gy exactly 1 from Pierre's, then 0.14); the envoys coming, spoken, Jack's taunt exactly at
## 1.2 s (and never twice), at 1.3, gone after 2.6 s (exactly 2.6 and just under it: not yet); Pierre's legs (the hold to
## exactly HOLD, the walk, the gallop's drawRein from far, 2 and 0.5 tiles, the halt 0.16 and 0.14 from the hillock);
## Saint-Pol and the battalion kept level (0.14 and 0.16 from their places); the herd's pull in each case; the line's
## notices (ahead exactly at REACT, aside with warnT 1.2 and exactly 0, behind at the ride out and at the hold); the nerve
## broken (OUT OF THE LINE, the rejoin, the walk resumed), out of step within REACT of a call (nothing lost); the window's
## lines past the fourth; the halt held to exactly R.HALT (back to 0 out of the line); the pilot walking and at a gallop;
## the pot set down by a far cook, a near one and at l = 0, its band spot
## (KLANG); 7.4's visit; 7.5's chests and the Doge placed beside him, the woman (doneWhen exactly at WITH and under it,
## the pointer exactly at BEHIND and past it, the hint once, the wait at the gate to exactly WAIT), the fire's startAfter
## at 0.6 and over it and its start; 7.6's stick hint (touch and keys, RUN by the stick or held, before 0.4 s and exactly
## at it, once), YOU RAN, the usurper's tint; 7.7's oath with and without the cloth route, the voice and the rattle
## (exactly at its 0), the rings' band spot, Aleaume facing him once arrived; 7.8's lull walk (the pilot's act for the
## knight's and the alpha's ending, a call drowned, onGood with and without the Sentiment for the cost), the silence
## (exactly 16 s: not yet; past it), both branches; 7.9's lamp both ways, the burned quarter's set-up and the Hercules
## replaced, the race's lines after (lost 0 and more, kept and not: the race's state stood in on the SackRace whose
## bound methods the errand's walk holds), the dream's hold (47.5: the card, the shadows, +10, NOT YET; at EXIT nothing)
## and the showcase. And level 7's `mini()` steps (the fixture `level_7/games`).
## Each case: the sub-level's script built once (Ch7.script_7_N: their closures share the script's `sc`), the steps at
## the fixture's `picks` run in a StoryScene over a Game built headless (the dump's view, art bank and seed; a fresh
## campaign; entered by hand), then the dump's ops applied in turn (an op the dump computed from the scene is replayed as
## it wrote it) and each record compared whole: the fixture's records are expanded first (a "=" is the case's previous
## value; a list or a table written element by element has "=" for each element the same), then compared with the
## record Godot makes: the draws, the popups' words, the notices (words, life and colour), the actors (who plays him,
## place, behaviour key by key, facing, emote, sight, steed, tint), the band's things, the objects a script or a walk put
## on the stage, the scene's says and the sounds asked for since the last record (with their options), the head gear,
## the visor, the music's duck, the HUD's mode, Zampanò (place, facing, state, speed factor, skin, push, running, noRun,
## steed), the running step (a card's texts and options), the running walk's state and live pickups, debug_state()
## (without `forage`), the campaign's flags, the label he carries, the showcase, the stage's buildings (where the case
## watches them) and the answers of the pilot, the pointer, doneWhen, startAfter and onPerform: all exact.

const SCRATCH: String = "user://test-storage/ch7-hooks/"
const DT: float = 1.0 / 60.0
## What a record's key (or a list's element, or a table's value) holds where it has not changed (the dump's).
const SAME: String = "="

## SV-Bowl prompt 08 rewrote 7.1 to 7.3 on purpose (cards and lines cut, objectives shortened, the guard roll call and the crowd notices
## shorter, Flanders called in the crowd's chatter, the line across the canal turning back as the halt is held, a beat to see it, two
## arcs of Treats in 7.1 and 7.2). The fixture is the TS's, frozen, and stays as it is; the cases are held to what the TS recorded for
## everything the rewrite did not mean to move, with the differences named:
## - `PICKS`: the steps a case runs, as indices into the live script (the fixture's `picks` index the TS's);
## - `RENAMED`: the words that changed (objectives, notices); applied to the expectation;
## - `ADDED_SAYS`: what the rewrite says that the TS did not (Flanders's call), left out of the live record's popups and says;
## - `STOP_AT`: a case runs its first ops and stops where the rewrite moved on purpose: "7.3-charge" (op 35) and "7.3-legs" (op 62):
##   the line across the canal now turns back once the halt has been held for a second, the TS's only after it was over (test_pierre.gd
##   holds the yield);
## - `RETIRED`: "7.2-landing" walked the Doge to the end of his path with the player on top of him: the first walk's treats now lie in
##   other places (the two ways back take their share of the stage's own and the rest are laid again clear of them), and the player
##   eats the one the TS's layout left on the path, a state ("eat") the TS's record has as "free", and the forage raider comes for a
##   treat elsewhere; the landing (the notice at the second waypoint, the three axe-men at the parapet facing him, the banner at the
##   Doge's side) is held by test_pierre.gd.
const PICKS: Dictionary = {
	"7.1-look": [0, 1],
	"7.4-visit": [0, 3, 4],
	"7.5-lead": [0, 8, 10],
	"7.6-stick": [0, 1, 4],
	"7.6-hold": [0, 1],
	"7.6-ran": [0, 1, 7],
	"7.7-voice": [0, 13, 15, 16, 18, 20],
	"7.7-rattle": [0, 13, 15],
	"7.3-charge": [0, 4, 5],
	"7.3-legs": [0, 4, 5],
	"7.3-envoys": [0, 4],
	"7.3-line": [0, 4],
	"7.3-pot-far": [0, 12, 13],
	"7.3-pot-near": [0, 12, 13],
	"7.3-pot-zero": [0, 12, 13],
	"7.9-race-none": [7, 11, 12],
	"7.9-race-kept": [7, 11, 12],
	"7.9-race-short": [7, 11, 12],
	"7.9-hold": [7, 30],
	"7.9-showcase": [7, 19, 20, 21, 22, 23],
}
const RENAMED: Dictionary = {
	"LOOK FROM THE CAMP TOWARDS THE DOMES": "LOOK AT WALLS, ROOFS AND DOMES.",
	"FOLLOW THE DOGE'S BANNER THROUGH THE LANDING": "FOLLOW THE DOGE'S BANNER ASHORE.",
	"HOLD YOUR GROUND BY THE BANNER": "HOLD BY THE BANNER. SHIELD UP.",
	"THE AXE-BEARING BARBARIANS, DANES AND ENGLISH, AT THE PARAPET": "AXE-MEN ON THE PARAPET",
	"RIDE LEVEL WITH PIERRE, AT HIS CALL": "RIDE LEVEL WITH PIERRE, AT HIS CALL.",
	"LOOK AT THE COOK'S POT, OR RIDE ON TO THE CANAL": "LOOK AT THE POT OR RIDE TO THE CANAL.",
	"THE COUNT OF FLANDERS TURNS BACK! HIS HORSES STREAM PAST": "FLANDERS TURNS BACK. HIS HORSES STREAM PAST.",
	"THE GROOMS AND COOKS COME TOO, WITH POTS AND PESTLES": "THE COOKS COME TOO, WITH POTS AND PESTLES.",
	"ONE BOOK SAYS AT A WALK, ANOTHER AT FULL SPEED. THE DREAM RIDES BOTH": "ONE BOOK SAYS AT A WALK. ANOTHER, AT FULL SPEED. THE DREAM RIDES BOTH.",
	"THE GREAT CANAL LIES BETWEEN THEM AND THE EMPEROR": "THE GREAT CANAL LIES BETWEEN THEM.",
	"SHAMED BY HIS OWN KNIGHTS, FLANDERS SPURS AFTER THEM": "FLANDERS SPURS AFTER THEM.",
	"FLANDERS OVERTAKES THEM AND RIDES BESIDE THEM": "FLANDERS RIDES BESIDE THEM.",
	"VISIT THE CITY. LOOK AT EVERYTHING": "EXPLORE THE CITY. LOOK AROUND.",
	"A PALACE BY THE SEA, WITH MORE ROOMS THAN THE CAMP HAS TENTS": "MORE ROOMS THAN THE CAMP HAS TENTS",
	"LEAD HER BACK TO THE COURTYARD ALONG THE STREET YOU LEARNED": "LEAD HER BACK TO THE COURTYARD.",
	"WALK INTO THE THRONE ROOM WITH THE ENVOYS": "WALK IN WITH THE ENVOYS. DO NOT RUN.",
	"WALK OUT AT THE SAME PACE. DO NOT RUN": "WALK OUT AT THE SAME PACE. DO NOT RUN.",
	"(FROM INSIDE THE WALL) BROTHER! THIS WAY! I OWE YOU HALF A LOAF. FOLLOW MY VOICE.": "BROTHER! THIS WAY! I OWE YOU HALF A LOAF. FOLLOW MY VOICE.",
	"HE IS GONE INTO THE DARK WITHOUT A WORD. ONLY HIS MAIL RATTLES.": "ONLY THE RATTLE OF MAIL.",
	"(THE PILGRIMS) HE IS RIGHT. WE SWORE. LET HER GO, JACK.": "HE IS RIGHT. WE SWORE. LET HER GO, JACK.",
	"(THE PILGRIMS) THE GREEK IS RIGHT. WE SWORE. LET HER GO, JACK.": "THE GREEK IS RIGHT. WE SWORE. LET HER GO, JACK.",
	"ZAMPANO SAID NOTHING. HE HEARD EVERY WORD.": "ZAMPANO HEARD EVERY WORD NIKETAS SAID.",
	"FOLLOW HIS VOICE IN": "FOLLOW HIS VOICE IN.",
	"FOLLOW THE RATTLE OF HIS MAIL": "FOLLOW THE RATTLE OF HIS MAIL.",
	"LOOK AT ALEAUME'S SLEEVE, OR GO TO THE GATE": "LOOK AT ALEAUME'S SLEEVE OR GO TO THE GATE.",
	"FILL THE WONDERS BOOK": "LOOK AT THE CHURCH AND THE HIPPODROME.",
	"WAIT FOR A LULL AND CALL THE PILGRIMS TO THEIR OATH, OR STAND SILENT": "CALL THEM TO THEIR OATH IN A LULL OR STAND SILENT.",
	"THE LAMP IS LYING IN THE STREET. PICK IT UP": "PICK UP THE LAMP.",
	"GO BY THE PLACES YOU VISITED": "REVISIT THE PEDESTAL AND COLUMN.",
	"GATHER WHAT LIES IN THE ASHES": "GATHER TREASURE IN THE ASHES.",
	"GO TO THE COMMON PILE": "GO TO THE COMMON PILE.",
	"IT WILL END UP IN SOMEBODY ELSE'S HOUSE. BUT NOT BY US.": "IT WILL END UP IN SOMEBODY ELSE'S HOUSE. NOT BY US.",
	"THAT AFTERNOON THE COUNT OF SAINT-POL HANGS A KNIGHT WHO KEPT THINGS BACK, WITH HIS SHIELD AT HIS NECK": "SAINT-POL HANGS A KNIGHT WHO KEPT SOMETHING BACK.",
	"(UNDER THE CLOAK, THE LAMP IS VERY HEAVY.)": "(THE LAMP IS VERY HEAVY.)",
	"(FROM THE DECK OF A SHIP, WAVING) EVERYONE PAYS, SIGNOR VILLANO. SOME OF THEM PAY ME.": "(FROM THE DECK OF A SHIP, WAVING) EVERYONE PAYS, SIGNOR VILLANO. SOME PAY ME.",
	"MOST OF IT REACHED THE PILE, BROTHER. WE SWORE, AND WE KEPT IT.": "MOST REACHED THE PILE. WE KEPT OUR OATH.",
	"THE FOUR BRONZE HORSES COME DOWN FROM THE HIPPODROME. THEY GO TO VENICE, ON OUR SHIPS.": "THE FOUR BRONZE HORSES GO TO VENICE, ON OUR SHIPS.",
	"AND THE FOUR KINGS OF RED STONE, HOLDING EACH OTHER. A CORNER OF SAN MARCO IS WAITING FOR THEM.": "THE FOUR RED KINGS TOO. SAN MARCO HAS A CORNER FOR THEM.",
	"HE CANNOT WAKE UP YET. SUPERVILLAINED 47.5: 42.5 SHORT OF 90. WHAT HE IS AFRAID OF COMES TO MEET HIM. STAND.": "SUPERVILLAINED 47.5. 42.5 SHORT OF 90. STAND.",
	"HE CANNOT WAKE UP YET. SUPERVILLAINED 57.5: 32.5 SHORT OF 90. WHAT HE IS AFRAID OF COMES TO MEET HIM. STAND.": "SUPERVILLAINED 57.5. 32.5 SHORT OF 90. STAND.",
}
## SV-Bowl prompt 10 (7.7, 7.8): 7.7's voice and rattle cases pick two steps earlier (the SUNDAY card and the ship's card are cut), and
## the household of 7.8's street is the woman of 7.4 and 7.5 (`householdWoman`) where the TS stood a `greek`: the live record is read as the
## TS's for that one sprite.
const RECAST: Dictionary = {"family": "greek"}
## SV-Bowl prompt 09 (7.4 to 7.6): Watson's warning is a popup in the visit's walk, the pilgrims cry once in the Embolos.
const ADDED_SAYS: Array[String] = ["FLANDERS FIRST!", "VISITORS NOW, MAN. DO NOT TOUCH.", "BURN IT!", "EVEN NOW, SIGNOR VILLANO."]
## What the rewrite put on the stage that the TS did not, by case (actor names): 7.4's household woman in the courtyard, the pilgrims and the
## neighbour in the Embolos in the escort; 7.6's axe-men in the hall's side openings and rooms (axe_men.gd: the way out leads past them).
const AXE_MEN: Array[String] = ["b0", "b1", "b2", "a0", "a1", "a2", "a3", "a4"]
const ADDED_ACTORS: Dictionary = {"7.6-stick": AXE_MEN, "7.6-hold": AXE_MEN, "7.6-ran": AXE_MEN,
	"7.4-visit": ["woman"], "7.5-lead": ["mob1", "mob2", "defender"], "7.9-declared": ["woman"], "7.9-kept": ["woman"]}
## What the walks keep in their data that the TS did not (the card held back by `Ch4.hold_last_card`, 7.4's warning, the pilgrims' cry).
const ADDED_DATA: Array[String] = ["cardQueued", "warned", "mobCry", "taunted"]
## The draws of the global stream those actors cost (each actor placed draws once: its idle phase), by case.
const ADDED_DRAWS: Dictionary = {"7.6-stick": 8.0, "7.6-hold": 8.0, "7.6-ran": 8.0, "7.4-visit": 1.0, "7.5-lead": 3.0, "7.9-declared": 1.0, "7.9-kept": 1.0}
## SV-Bowl prompt 11 (7.9): Niketas's gate drawn in the lamp's street (the threshold of 7.4, 7.5 and 7.8), by case (prop kinds).
const ADDED_PROPS: Dictionary = {"7.9-declared": ["exitLandmark"], "7.9-kept": ["exitLandmark"]}
## - "7.9-declared" and "7.9-kept" (SV-Bowl prompt 11) stop where the lamp is picked up: its card is now held (`Ch4.hold_last_card`: STILL
##   WARM FROM LAST NIGHT was cut off by the walk's own end), so the walk no longer ends in the update of its pickup and the later ops meet
##   another step; test_lamp.gd holds the lamp's card, the carry, both answers and their effects, the hanged knight and the burned quarter.
## - "7.6-stick" stops where the walk out begins (op 10): it is another walk now, past the axe-men; test_courtyard.gd holds it, and the hint on it.
const STOP_AT: Dictionary = {"7.6-stick": 10, "7.3-charge": 35, "7.3-legs": 62, "7.9-declared": 4, "7.9-kept": 2}
## - "7.5-chests" (prompt 09): the last chest's card is held (`Ch4.hold_last_card`: the empty chest's apology was cut off when it came last), so
##   the walk no longer ends in the update of its last pickup and the case's later ops meet another step; test_courtyard.gd holds the three
##   chests, their cards, the empty chest heard last, the carry and the Doge.
const RETIRED: Array[String] = ["7.2-landing", "7.5-chests"]

var _bank_was: String = ""


## The TS dump's hooks (`{ onFinished: () => {}, onMenu: () => {} }`).
class Hooks extends StoryHooks:
	pass


## The AudioEngine with its `play` calls written down (the dump wraps `game.audio.play` the same way): [name, options
## or null].
class SoundLog extends AudioEngine:
	var played: Array = []

	func _init(s: Settings) -> void:
		super(s)

	func play(sound_name: String, opts: Dictionary = {}) -> Voice:
		played.append([sound_name, null if opts.is_empty() else opts.duplicate(true)])
		return super.play(sound_name, opts)


## A scene whose says are written down (the dump wraps `scene.say`): [text, x, y, colour].
class LogScene extends StoryScene:
	var says: Array = []

	func _init(p_game: Game, p_state: Dictionary, p_chapter: CampaignTypes.ChapterDef, p_sub: CampaignTypes.SubLevelDef,
			p_hooks: StoryHooks) -> void:
		super(p_game, p_state, p_chapter, p_sub, p_hooks)

	func say(text: String, at: SvProjection.Vec2, color: String = Config.C.white) -> void:
		says.append([text, at.x, at.y, color])
		super.say(text, at, color)


func _init() -> void:
	_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)


func _begin(bank: String) -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art(bank)
	return Game.new()


func _end(game: Game) -> void:
	game.input.override = null
	game.free()
	SvRandom.seed(1)
	Game.window_override = Vector2i.ZERO
	EnvironmentArt.preload_environment_art(_bank_was)
	_wipe(SCRATCH)
	if DirAccess.dir_exists_absolute("user://test-storage/") and DirAccess.get_files_at("user://test-storage/").is_empty() \
			and DirAccess.get_directories_at("user://test-storage/").is_empty():
		DirAccess.remove_absolute("user://test-storage/")
	Storage.dir = "user://storage/"


static func _wipe(path: String) -> void:
	if not DirAccess.dir_exists_absolute(path):
		return
	for f: String in DirAccess.get_files_at(path):
		DirAccess.remove_absolute(path.path_join(f))
	for d: String in DirAccess.get_directories_at(path):
		_wipe(path.path_join(d))
	DirAccess.remove_absolute(path)


## The nodes a scene's exit queues (the test runner never flushes the queue): freed here, its world's root too.
static func _free_scene(scene: StoryScene) -> void:
	_free_queued(scene.world_fx)
	_free_queued(scene.particles)
	_free_queued(scene.popups)
	_free_queued(scene.root)
	if is_instance_valid(scene.root):
		scene.root.free()


static func _free_queued(n: Variant) -> void:
	if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
		var parent: Node = (n as Node).get_parent()
		if parent != null:
			parent.remove_child(n)
		(n as Node).free()


## The running walk (a resumed one's inner step), or null.
static func _walk_of(scene: StoryScene) -> WalkStep:
	var cur: Step = scene.current
	if cur is Step.ResumeStep:
		cur = (cur as Step.ResumeStep).inner
	return cur as WalkStep if cur is WalkStep else null


## A PixelText's words (its spans' text joined).
static func _text_of(t: PixelText) -> String:
	var out: String = ""
	for s: Variant in t.content:
		out += str((s as Dictionary)["text"])
	return out


## A behaviour's value as the dump writes it: a point [x, y], a list of them, an entity by name ("player": Zampanò).
static func _value_of(scene: StoryScene, v: Variant) -> Variant:
	if v is int or v is float:
		return float(v)
	if v is SvProjection.Vec2:
		return [(v as SvProjection.Vec2).x, (v as SvProjection.Vec2).y]
	if v is Array:
		var out: Array = []
		for x: Variant in v:
			out.append(_value_of(scene, x))
		return out
	if v is Dictionary:
		var o: Dictionary = {}
		for k: Variant in v:
			o[k] = _value_of(scene, (v as Dictionary)[k])
		return o
	if v is Object:
		if v == scene.player:
			return "player"
		if v is Actor:
			return (v as Actor).label
	return v


## The variant a prop's sprite shows (its texture is the registry's `<kind>_<v>`), or -1.
static func _variant_of(e: PropEntity) -> float:
	var n: int = Manifest.SPRITES[e.kind].variants
	for v: int in n:
		var t: Textures.Tex = Textures.textures.get_tex(Manifest.sprite_name(e.kind, v))
		if t.texture == e.sprite.texture:
			return float(v)
	return -1.0


## PIXI's `tint` of a sprite (0xRRGGBB) from its self_modulate.
static func _tint_of(s: Sprite2D) -> float:
	var c: Color = s.self_modulate
	return float((c.r8 << 16) | (c.g8 << 8) | c.b8)


## The running step as the dump writes it: a walk [kind, objective, reach], a card [kind, big, small, options], any
## other [kind, its text or null]; null with none.
static func _step_of(scene: StoryScene) -> Variant:
	var cur: Step = scene.current
	if cur == null:
		return null
	var walk: WalkStep = _walk_of(scene)
	if walk != null:
		var goal: Variant = walk._def.get("goal")
		var reach: Variant = (goal as Dictionary).get("reach") if goal != null else null
		return [cur.kind, walk._def["objective"], reach if reach == null or reach is String
			else [(reach as SvProjection.Vec2).x, (reach as SvProjection.Vec2).y]]
	if cur is CardSteps.CardStep:
		var card: CardSteps.CardStep = cur
		return [cur.kind, card._big, card._small, card._opts]
	var text: Variant = cur.get("_text")
	return [cur.kind, text if text is String else null]


## The record the dump writes after an op (its `record`), every value written.
static func _record(game: Game, scene: LogScene, sounds: SoundLog, watch: Array, extra: Dictionary) -> Dictionary:
	var popups: Array = []
	for p: Popups.PopupEntry in scene.popups._live:
		popups.append(_text_of(p.text) if p.text != null else null)
	var notices: Array = []
	for n: NoticeStack.Notice in scene._notices.items:
		notices.append([n.words, n.life, n.color])
	var actors: Array = []
	for a: Actor in scene.actors.values():
		var b: Dictionary = {}
		for k: Variant in a.behavior:
			b[k] = _value_of(scene, a.behavior[k])
		actors.append([a.label, a.who, a.gx, a.gy, b, [a.facing.x, a.facing.y], [a._emote_anim, a._emote_left],
			[a.sight.sight_range, a.sight.half_angle] if a.sight != null else null,
			a._steed.scheme if a._steed != null else null, _tint_of(a.sprite)])
	var things: Array = []
	var props: Array = []
	var gear: Array = []
	if scene.world != null:
		for e: Entity in scene.world.entities:
			if e is BandThing:
				var t: BandThing = e
				things.append([t.kind, t.gx, t.gy, t.z, t.cue, t._struck, t.lowered, t.mirrored])
			elif e is PropEntity and (e as PropEntity).map_prop == null and not e.fadeable:
				var pe: PropEntity = e
				props.append([pe.kind, _variant_of(pe), pe.gx, pe.gy])
			elif e is HeadGear:
				gear.append([(e as HeadGear).kind, (e as HeadGear)._mode])
	var mode: StoryHud.Mode = scene.hud._mode
	var walk: WalkStep = _walk_of(scene)
	var pickups: Variant = null
	if walk != null:
		var live: Array = []
		for e: WalkStep.PickupEntity in walk._pickups:
			live.append([e.def.get("label"), e.def.get("text"), e.gx, e.gy])
		pickups = live
	var debug: Dictionary = scene.debug_state()
	debug.erase("forage")
	var p: Zampano = scene.player if scene.world != null else null
	var says: Array = scene.says.duplicate()
	scene.says.clear()
	var played: Array = sounds.played.duplicate()
	sounds.played.clear()
	var show: Showcase = scene.showcase
	var out: Dictionary = {
		"draws": float(SvRandom.draws),
		"popups": popups,
		"notices": notices,
		"actors": actors,
		"things": things,
		"props": props,
		"says": says,
		"sounds": played,
		"gear": [scene.visor_style, gear],
		"visor": scene.visor,
		"duck": game.audio._duck,
		"hud": [mode.label, mode.value, mode.color] if mode != null else null,
		"player": [p.gx, p.gy, p.facing, p.state, p.speed_mul, p.animator.key, p.push_x, p.push_y, p.running, p.no_run,
			p._steed.scheme if p._steed != null else null] if p != null else null,
		"step": _step_of(scene),
		"walk": [walk.w.complete, walk.w.data, walk.w.time] if walk != null else null,
		"pickups": pickups,
		"debug": debug,
		"flags": scene.state["flags"],
		"carried": CarrySteps.carrying(scene) if scene.world != null else null,
		"showcase": [show.visible, _text_of(show._caption), show._hold],
	}
	if watch.has("buildings"):
		var kinds: Variant = null
		if scene.world != null:
			kinds = []
			for g: BuildingColumn.BuildingGroup in scene.world.buildings:
				(kinds as Array).append(g.kind())
		out["buildings"] = kinds
	out.merge(extra, true)
	return out


## The fixture's record expanded against the case's previous one (`last`, every key so far): a "=" is the previous
## value; a list of the previous one's length element by element, a table with the previous one's keys in the same
## order key by key ("=" for each one the same); `last` takes the new values. `draws` and a key first met as written.
static func _expand(rec: Dictionary, last: Dictionary) -> Dictionary:
	var out: Dictionary = {}
	for k: Variant in rec:
		var v: Variant = rec[k]
		if str(k) != "draws" and last.has(k):
			v = _expand_value(last[k], v)
		out[k] = v
		last[k] = v
	return out


static func _expand_value(was: Variant, v: Variant) -> Variant:
	if v is String and v == SAME:
		return was
	if was is Array and v is Array and (was as Array).size() == (v as Array).size():
		var out: Array = []
		for k: int in (v as Array).size():
			out.append(was[k] if v[k] is String and v[k] == SAME else v[k])
		return out
	if was is Dictionary and v is Dictionary and (was as Dictionary).keys() == (v as Dictionary).keys():
		var o: Dictionary = {}
		for k: Variant in v:
			o[k] = was[k] if v[k] is String and v[k] == SAME else v[k]
		return o
	return v


## Deep equality as the fixture reads: numbers as floats, exactly (any NaN equals any NaN); dictionaries by their keys
## whatever the order; the rest with ==. The path of the first difference, or "".
static func _diff(got: Variant, want: Variant, path: String) -> String:
	if (got is int or got is float) and (want is int or want is float):
		var g: float = float(got)
		var w: float = float(want)
		return "" if g == w or (is_nan(g) and is_nan(w)) else "%s: %s, want %s" % [path, JsNumber.to_str(g), JsNumber.to_str(w)]
	if got is Array and want is Array:
		if (got as Array).size() != (want as Array).size():
			return "%s: %s, want %s" % [path, JSON.stringify(got), JSON.stringify(want)]
		for k: int in (got as Array).size():
			var d: String = _diff(got[k], want[k], "%s[%d]" % [path, k])
			if d != "":
				return d
		return ""
	if got is Dictionary and want is Dictionary:
		var gk: Array = (got as Dictionary).keys()
		var wk: Array = (want as Dictionary).keys()
		gk.sort()
		wk.sort()
		if gk != wk:
			return "%s: keys %s, want %s" % [path, str(gk), str(wk)]
		for k: Variant in wk:
			var d: String = _diff(got[k], want[k], "%s.%s" % [path, k])
			if d != "":
				return d
		return ""
	if typeof(got) != typeof(want) or got != want:
		return "%s: %s, want %s" % [path, str(got), str(want)]
	return ""


## The dump's pilot for ["pilot", ending]: an Autopilot whose policy has that ending (["pilot"]: null).
static func _pilot_for(op: Array) -> Autopilot:
	if op.size() < 2:
		return null
	return Autopilot.new(Autopilot.PilotPolicy.new("first", 0.7, str(op[1])))


## 7.8's street as the fixture recorded it (the TS game's places). The street was laid out again on purpose (SV-Bowl prompt 14: the houses
## and the big figures hid Jack, the girl and Zampano): its places are held by test_oath.gd and test_city_plan.gd, and these cases go on
## checking what the hooks do, on the old ones.
static func _recorded_street() -> Dictionary:
	var at: Dictionary = {"venetian": [46.4, 51.4], "family": [46.9, 52.3], "jack": [46.6, 50.2], "girl": [47.0, 50.6], "jackTo": [50.5, 49.35],
		"girlBack": [47.4, 52.5], "p1": [48.5, 52.3], "p2": [51.5, 51.4], "player": [50.8, 51.3], "stand": [48.0, 50.6]}
	var out: Dictionary = {}
	for k: String in at:
		out[k] = SvProjection.Vec2.new(float(at[k][0]), float(at[k][1]))
	return out


## The expectation with the changed words in place.
static func _expected(v: Variant) -> Variant:
	if v is String:
		return RENAMED.get(v, v)
	if v is Array:
		var out: Array = []
		for x: Variant in v:
			out.append(_expected(x))
		return out
	if v is Dictionary:
		var d: Dictionary = {}
		for key: Variant in v:
			d[key] = _expected(v[key])
		return d
	return v


## The live record without what the rewrite says that the TS did not (ADDED_SAYS): popups and says.
static func _without_additions(rec: Dictionary, name_of: String = "") -> Dictionary:
	var actors: Array = []
	for a: Variant in rec["actors"]:
		if not (ADDED_ACTORS.get(name_of, []) as Array).has((a as Array)[0]):
			if RECAST.has((a as Array)[0]) and name_of.begins_with("7.8"):
				(a as Array)[1] = RECAST[(a as Array)[0]]
			actors.append(a)
	rec["actors"] = actors
	var props: Array = []
	for e: Variant in rec["props"]:
		if not (ADDED_PROPS.get(name_of, []) as Array).has((e as Array)[0]):
			props.append(e)
	rec["props"] = props
	rec["draws"] = float(rec["draws"]) - float(ADDED_DRAWS.get(name_of, 0.0))
	if rec["walk"] != null:
		# A copy: the record holds the walk's own data, and the walk goes on with it.
		var data: Dictionary = ((rec["walk"] as Array)[1] as Dictionary).duplicate()
		for k: String in ADDED_DATA:
			data.erase(k)
		(rec["walk"] as Array)[1] = data
	var popups: Array = []
	for t: Variant in rec["popups"]:
		if not ADDED_SAYS.has(str(t)):
			popups.append(t)
	rec["popups"] = popups
	var says: Array = []
	for e: Variant in rec["says"]:
		if not ADDED_SAYS.has(str((e as Array)[0])):
			says.append(e)
	rec["says"] = says
	return rec


func _case(c: Dictionary, fx: Dictionary) -> void:
	var name_of: String = c["name"]
	if RETIRED.has(name_of):
		return
	var game: Game = _begin(str(fx["bank"]))
	var audio_was: AudioEngine = game.audio
	var sounds: SoundLog = SoundLog.new(game.settings)
	game.audio = sounds
	SvRandom.seed(float(fx["seed"]))
	var sub: CampaignTypes.SubLevelDef = null
	for s: CampaignTypes.SubLevelDef in Ch7.CH7.sub_levels:
		if s.id == str(c["sub"]):
			sub = s
	check(sub != null, "%s: sub-level %s" % [name_of, c["sub"]])
	if sub == null:
		game.audio = audio_was
		sounds.free()
		_end(game)
		return
	var all: Array[Step] = sub.script_fn.call()
	var picked: Array[Step] = []
	for k: Variant in PICKS.get(name_of, c["picks"]):
		picked.append(all[int(k)])
	var mine: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new(sub.id, sub.title, sub.happens, sub.source,
		func() -> Array[Step]: return picked)
	var scene: LogScene = LogScene.new(game, CampaignRules.new_campaign(), Ch7.CH7, mine, Hooks.new())
	scene.resize(float(fx["w"]), float(fx["h"]))
	scene.enter()
	var ops: Array = c["ops"]
	var records: Array = c["records"]
	var watch: Array = c["watch"]
	check_eq(ops.size(), records.size(), "%s: a record per op" % name_of)
	var last: Dictionary = {}
	for k: int in int(STOP_AT.get(name_of, ops.size())):
		var op: Array = ops[k]
		var walk: WalkStep = _walk_of(scene)
		var extra: Dictionary = {}
		var what: String = str(op[0])
		if walk == null and what in ["time", "action", "hook", "hooks", "pilot", "complete", "perform", "pointer", "done",
				"startAfter", "pickup", "race"]:
			failures.append("%s: %s op %d %s with no walk running" % [current, name_of, k, JSON.stringify(op)])
			break
		match what:
			"update":
				for s: int in int(op[1]):
					scene.update(DT)
			"at":
				scene.player.set_grid_position(float(op[1]), float(op[2]))
			"mark":
				var m: SvProjection.Vec2 = scene.marker(str(op[1]))
				scene.player.set_grid_position(m.x + float(op[2]), m.y + float(op[3]))
			"rel":
				var a: Actor = scene.actor(str(op[1]))
				scene.player.set_grid_position(a.gx + float(op[2]), a.gy + float(op[3]))
			"actor":
				scene.actor(str(op[1])).set_grid_position(float(op[2]), float(op[3]))
			"actorRel":
				scene.actor(str(op[1])).set_grid_position(scene.player.gx + float(op[2]), scene.player.gy + float(op[3]))
			"arrived":
				scene.actor(str(op[1])).arrived = bool(op[2])
			"time":
				walk.w.time = float(op[1])
			"action":
				(walk._def["onAction"] as Callable).call(scene, walk.w)
			"hook":
				(walk._def["onUpdate"] as Callable).call(scene, walk.w, float(op[1]))
			"hooks":
				for s: int in int(op[1]):
					(walk._def["onUpdate"] as Callable).call(scene, walk.w, float(op[2]))
			"pilot":
				var h: Variant = (walk._def["pilot"] as Callable).call(scene, walk.w, _pilot_for(op))
				if h == null:
					extra["hint"] = null
				else:
					var target: SvProjection.Vec2 = (h as Dictionary)["target"]
					extra["hint"] = [target.x, target.y, (h as Dictionary).get("act"), (h as Dictionary).get("hold"),
						(h as Dictionary).get("run")]
			"pointer":
				var q: Variant = (walk._def["pointer"] as Callable).call(scene, walk.w)
				if q == null:
					extra["pointer"] = null
				else:
					var at: SvProjection.Vec2 = (q as Dictionary)["at"]
					extra["pointer"] = [at.x, at.y, (q as Dictionary)["label"], (q as Dictionary).get("ring")]
			"done":
				extra["done"] = (walk._def["doneWhen"] as Callable).call(scene, walk.w)
			"startAfter":
				extra["startAfter"] = ((walk._def["fire"] as Dictionary)["startAfter"] as Callable).call(walk.w)
			"complete":
				walk.w.complete = true
			"perform":
				extra["performed"] = (walk._def["onPerform"] as Callable).call(scene, walk.w, str(op[1]))
			"pickup":
				var e: WalkStep.PickupEntity = walk._pickups[int(op[1])]
				scene.player.set_grid_position(e.gx, e.gy)
			"thing":
				for e: Entity in scene.world.entities:
					if e is BandThing and (e as BandThing).kind == str(op[1]):
						scene.player.set_grid_position(e.gx + float(op[2]), e.gy + float(op[3]))
						break
			"race":
				# The errand's walk holds the race's bound methods (the TS dump catches the script's SackRace); its onUpdate is a lambda
				# since SV-Bowl prompt 11 (the race's, then the crowned Bagnaskiz's presence): doneWhen is still the race's own.
				var race: SackRace = (walk._def["doneWhen"] as Callable).get_object() as SackRace
				race._s.lost = float(op[1])
				race._s.declared = float(op[2])
			"skip":
				scene.debug_skip()
			"flag":
				(scene.state["flags"] as Dictionary)[str(op[1])] = op[2]
			"meter":
				(scene.state["meters"] as Dictionary)[str(op[1])] = float(op[2])
			"touch":
				game.input.using_touch = bool(op[1])
			"runMode":
				game.settings.controls.run = str(op[1])
			"running":
				scene.player.running = bool(op[1])
			"force":
				if not scene.current is DialogueSteps.AskStep:
					failures.append("%s: %s op %d %s with no choice running" % [current, name_of, k, JSON.stringify(op)])
					break
				(scene.current as DialogueSteps.AskStep)._forced = int(op[1])
			"lead":
				for s: int in int(op[1]):
					var a: Actor = scene.actor(str(op[2]))
					scene.player.set_grid_position(a.gx, a.gy)
					scene.update(DT)
			"beside":
				for s: int in int(op[1]):
					var a: Actor = scene.actor(str(op[2]))
					scene.player.set_grid_position(a.gx + float(op[3]), a.gy + float(op[4]))
					scene.update(DT)
			_:
				failures.append("%s: unknown op %s" % [current, what])
		var want: Dictionary = _expand(records[k], last)
		var d: String = _diff(_without_additions(_record(game, scene, sounds, watch, extra), name_of), _expected(want), "%s op %d %s" % [name_of, k, JSON.stringify(op)])
		if d != "":
			failures.append("%s: %s" % [current, d])
			break
	scene.exit()
	_free_scene(scene)
	game.audio = audio_was
	sounds.free()
	_end(game)


func _run(name_of: String) -> void:
	var fx: Dictionary = Fixtures.load("level_7/hooks")
	for c: Dictionary in fx["cases"]:
		if c["name"] == name_of:
			var street: Dictionary = Ch7.OATH_STREET
			if name_of.begins_with("7.8"):
				Ch7.OATH_STREET = _recorded_street()
			_case(c, fx)
			Ch7.OATH_STREET = street
			return
	failures.append("%s: no case %s in the fixture" % [current, name_of])


func test_every_case_of_the_fixture_has_its_test() -> void:
	var names: Array = []
	for c: Dictionary in Fixtures.load("level_7/hooks")["cases"]:
		names.append(c["name"])
	check_eq(names, ["7.1-look", "7.2-landing", "7.2-skipped", "7.3-charge", "7.3-legs", "7.3-envoys", "7.3-line",
		"7.3-pot-far", "7.3-pot-near", "7.3-pot-zero", "7.4-visit", "7.5-chests", "7.5-lead", "7.6-stick", "7.6-hold",
		"7.6-ran", "7.7-oath-cloth", "7.7-oath", "7.7-voice", "7.7-rattle", "7.8-called", "7.8-poor", "7.8-silent",
		"7.9-declared", "7.9-kept", "7.9-race-none", "7.9-race-kept", "7.9-race-short", "7.9-hold", "7.9-showcase"])


## The expansion of the dump's records: "=" the previous value, a list of the same length and a table with the same keys
## element by element, anything else as written; `draws` and a key first met as written.
func test_a_record_is_expanded_from_the_previous_one() -> void:
	var last: Dictionary = {}
	check_eq(_expand({"draws": 1.0, "a": [1.0, 2.0], "b": {"x": 1.0, "y": 2.0}, "c": null}, last),
		{"draws": 1.0, "a": [1.0, 2.0], "b": {"x": 1.0, "y": 2.0}, "c": null}, "the first")
	check_eq(_expand({"draws": 1.0, "a": SAME, "b": {"x": SAME, "y": 3.0}, "c": [5.0]}, last),
		{"draws": 1.0, "a": [1.0, 2.0], "b": {"x": 1.0, "y": 3.0}, "c": [5.0]}, "the same, a value of a table, a whole new one")
	check_eq(_expand({"draws": 2.0, "a": [SAME, 4.0], "b": {"y": 3.0}, "c": [5.0, 6.0], "d": SAME}, last),
		{"draws": 2.0, "a": [1.0, 4.0], "b": {"y": 3.0}, "c": [5.0, 6.0], "d": SAME},
		"an element of a list, a table of other keys, a list of another length, a key first met")


## 7.1: the look's OOOH over him, in yellow.
func test_7_1_the_look() -> void:
	_run("7.1-look")


## 7.2: the Doge led to the end of his path: onReach at each waypoint (the axe-men at 8, 9 and 7 and the notice at k 1
## only), the banner kept beside him every step; the axe-men turned to face Zampano.
func test_7_2_the_landing() -> void:
	_run("7.2-landing")


## 7.2: the landing skipped: the axe-men put at the parapet, facing him; the stand's fight with him below the parapet;
## two of them come down, then sent back up to the wall (their own gx, y 3.5).
func test_7_2_the_skipped_landing_and_the_stand() -> void:
	_run("7.2-skipped")


## 7.3: the charge played whole with Zampano level at Pierre's right every step: Flanders out, back, home, spurred and
## level; the envoys and Jack; the hold, the walk, the gallop drawing rein, the halt held; the window; the pilot walking
## and at a gallop; the emperor turns for the city.
func test_7_3_the_charge_played_whole() -> void:
	_run("7.3-charge")


## 7.3 hook by hook: the start; Flanders back (the hold called, the herd's sway at w.time 1.3), the battalion sent to
## the camp one by one, home only when each is less than 0.6 from its line; the envoys; Jack's taunt exactly at 1.2,
## once (its pull); 1.2 + 1.4 (just under 2.6): still spoken, then gone; the hold to HOLD (just under, exactly); at a
## walk (the cooks, the window); legT exactly 3 (no spur), over it (SHAMED...); Flanders exactly 1 from Pierre's gy
## (spurred), 0.14 (level, idle within 0.15), f1 0.16 (goto), Saint-Pol 0.14 and 0.16; the gallop (both books once, the
## pilot running), drawRein from far, 2 and 0.5; the window's lines past the fourth; 0.16 from the hillock (on), 0.14
## (HALT, halted from that step's 0.5); out of the line (halted 0), 1.25, 2.25 (not yet), exactly 2.5 (done); the emperor
## turns for the city.
func test_7_3_the_charge_hook_by_hook() -> void:
	_run("7.3-legs")


## 7.3: Jack's taunt crossing 1.2 at 1.3; spokenT exactly 2.6 (still spoken), then over it (gone: the envoys ride back).
func test_7_3_the_envoys() -> void:
	_run("7.3-envoys")


## 7.3: the line: ahead exactly at REACT after the start (REIN IN, the nerve losing), aside (warnT 1.2: no notice;
## exactly 0: BACK INTO THE LINE), level (gaining), behind at the ride out (SPUR ON), no pull; Flanders back, behind 0.6 s
## after the call (nothing lost), then 2.4 s more at the hold (HOLD HIM): the nerve broken, OUT OF THE LINE; the rejoin
## (beside Pierre, restarts + 1), the walk resumed.
func test_7_3_the_line_and_the_nerve() -> void:
	_run("7.3-line")


## 7.3: the pot set down 1.1 in front of a far cook, toward Zampano (in the tile before the one 1.2 would reach); its
## band walk: SCENE far, the hint near, LOOK,
## SCENE (KLANG. over the pot, struck, found), BARK.
func test_7_3_the_pot_of_a_far_cook() -> void:
	_run("7.3-pot-far")


## 7.3: the pot half way to Zampano standing 1 from the cook.
func test_7_3_the_pot_of_a_near_cook() -> void:
	_run("7.3-pot-near")


## 7.3: Zampano on the cook's spot (l = 0, `|| 1`): the pot at the cook's feet.
func test_7_3_the_pot_with_zampano_on_the_cook() -> void:
	_run("7.3-pot-zero")


## 7.4: Watson following by his trail; OOOH.
func test_7_4_the_visit() -> void:
	_run("7.4-visit")


## 7.5: the three chests (their lines, cards and coins), set down; the Doge placed beside him (inSightNear over
## DOGE_BESIDE), his line, gone.
func test_7_5_the_chests_and_the_doge() -> void:
	_run("7.5-chests")


## 7.5: the woman led: no pointer near, done; startAfter at 0.6 (no) and over it; exactly LEAD_HOME.WITH away (not done)
## and under it (done); exactly BEHIND (no pointer, no hint), past it (SHE IS BEHIND, the hint once); at the gate with her
## away: waited 3, then exactly WAIT (she comes out beside him, waited 0); away from the gate: waited 0; FIRE!
func test_7_5_leading_the_woman_home() -> void:
	_run("7.5-lead")


## 7.6: RUN by the stick on a touch screen: nothing before 0.4 s, the hint exactly at 0.4 s, once; the walk out by keys:
## the flag, no hint.
func test_7_6_the_stick_hint() -> void:
	_run("7.6-stick")


## 7.6: RUN held on a touch screen: no hint.
func test_7_6_no_hint_with_run_held() -> void:
	_run("7.6-hold")


## 7.6: he ran: YOU RAN (ran + 1), back at S, the walk again; the usurper beside him, tinted 0xffd890.
func test_7_6_you_ran_and_the_usurper() -> void:
	_run("7.6-ran")


## 7.7: the oath sworn (grace, sworn) with the cloth route behind him: EVERYTHING BROUGHT IN.
func test_7_7_the_oath_after_the_cloth() -> void:
	_run("7.7-oath-cloth")


## 7.7: no cloth route: no notice.
func test_7_7_the_oath_without_the_cloth() -> void:
	_run("7.7-oath")


## 7.7: comradeship: his voice, the walk in, the fx; inside, Aleaume facing him only once arrived; his sleeve: SCENE far,
## the hint near, SCENE (CHIK-A-CHIK., his hurt for 0.5 s, the grit's burst, found), BARK.
func test_7_7_his_voice_and_his_sleeve() -> void:
	_run("7.7-voice")


## 7.7: no comradeship: the rattle of his mail at once, not at 0.8, exactly at 0, again 1.6 later.
func test_7_7_the_rattle() -> void:
	_run("7.7-rattle")


## 7.8: the street; the pilot talking (no act); drowned; a lull: the knight's pilot acts, the alpha's does not; the call:
## -5 SENTIMENT, enforced, the walk done; no silence after; the flee and the girl back; the enforced branch.
func test_7_8_the_oath_called() -> void:
	_run("7.8-called")


## 7.8: the call with 4 Sentiment: IT TAKES ALL HE HAS LEFT.
func test_7_8_the_call_without_the_sentiment() -> void:
	_run("7.8-poor")


## 7.8: silence: nothing at 16 s exactly; past it Niketas's line, silent, done; the silent branch.
func test_7_8_the_silence() -> void:
	_run("7.8-silent")


## 7.9: the Hercules replaced by the pedestal; the lamp picked up, carried, declared; the burned quarter set (the
## actors, the pile, the horses and the kings); the lamp carried again.
func test_7_9_the_lamp_declared() -> void:
	_run("7.9-declared")


## 7.9: the lamp kept: the label dropped, the hanged knight, his line; nothing carried after.
func test_7_9_the_lamp_kept() -> void:
	_run("7.9-kept")


## 7.9: no sack lost, none declared: 0 SACKS WENT TO THE SHIPS.
func test_7_9_the_race_with_nothing_lost_nor_kept() -> void:
	_run("7.9-race-none")


## 7.9: two lost, five declared (GOOD): the emperor's line, MOST OF IT REACHED THE PILE, +2 grace.
func test_7_9_the_race_kept() -> void:
	_run("7.9-race-kept")


## 7.9: one lost, four declared: the emperor's line, 1 SACKS WENT TO THE SHIPS.
func test_7_9_the_race_short_of_the_oath() -> void:
	_run("7.9-race-short")


## 7.9: the dream holds him at 47.5: the glitch, THE DREAM HOLDS HIM (42.5 SHORT OF 90, the flash), the shadows placed,
## the fight, +10; NOT YET (no flash), the next shadows, +10; at 90 nothing more.
func test_7_9_the_dream_holds_him() -> void:
	_run("7.9-hold")


## 7.9: the horses close up held over the Venetian's line, the kings, let go.
func test_7_9_the_showcase() -> void:
	_run("7.9-showcase")


## One `mini()` step as the dump writes it: the game its factory makes (none started; its root freed with it) and what
## the step's results earn.
static func _game_record(id: String, k: int, st: MiniGame.MiniGameStep) -> Dictionary:
	var g: MiniGame = st._factory.call()
	var o: Variant = g.get("_o")
	var rewards: Variant = g.get("_rewards")
	return {"sub": id, "k": float(k), "kind": g.kind, "objective": g.objective, "keyObjective": g.key_objective,
		"ending": g.ending.duplicate(), "outro": g.outro, "retry": g.retry, "hidesStage": g.hides_stage,
		"hidesPlayer": g.hides_player, "hushMusic": g.hush_music, "o": o, "rewards": rewards, "options": st.options}


## Every `mini()` step of level 7 at its place in the script: 7.1's tug, 7.7's bridge and tug, each game's class,
## objective, ending, outro, retry, what it hides, the music held, its options, and what each result earns, as the TS's.
func test_level_7_s_mini_steps_make_the_ts_games() -> void:
	var want: Array = Fixtures.load("level_7/games")["games"]
	# 7.1's tug sits two steps earlier since the card and the voice's order are cut (SV-Bowl prompt 08): the fixture's index is the TS's.
	for g: Dictionary in want:
		if str(g["sub"]) == "7.1" and int(g["k"]) == 7:
			g["k"] = 5.0
		# 7.7's bridge and tug sit two steps earlier (SV-Bowl prompt 10): the SUNDAY card and the ship's card are cut.
		if str(g["sub"]) == "7.7":
			g["k"] = float(int(g["k"]) - 2)
	var got: Array = []
	for sub: CampaignTypes.SubLevelDef in Ch7.CH7.sub_levels:
		var steps: Array[Step] = sub.script_fn.call()
		for k: int in steps.size():
			if steps[k] is MiniGame.MiniGameStep:
				got.append(_game_record(sub.id, k, steps[k] as MiniGame.MiniGameStep))
	var d: String = _diff(got, want, "games")
	check(d == "", d)
	check_eq(got.size(), 3, "the tug of 7.1, the bridge and the tug of 7.7")
