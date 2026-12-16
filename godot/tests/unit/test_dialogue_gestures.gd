## Port of tests/dialogueGestures.test.ts
extends TestCase
## The it()s of tests/dialogueGestures.test.ts on DialogueGestures.play_dialogue_gesture itself
## (godot/src/systems/story/dialogue_gestures.gd), with fake targets standing for the TS's (`vi.fn()` for playAction:
## the calls are recorded). The it.each over the behaviours loops inside one test. Godot-only: the set of the cast who
## gesture is the TS's, and real Actors (entities/actor.gd) are read through the same members as the fakes.
## "%s resolves the canonical portrait rather than the local actor name" for 'say' and 'ask' runs on a real StoryScene
## (the step's `ctx` is typed): a Game built headless outside the tree (Storage in a scratch folder), the scene never
## entered, its actor 'legate' the bishop (a real Actor put among the scene's actors, as the TS's fake ctx holds it in
## its `actors` Map): the bishop's bark played once (its gesture under way), the dialogue shown with ('bishop',
## 'SWEAR.') (the box's line and the speaker's name).

## The TS DialogueGestureTarget: who, alive, behavior.kind, animator.anim, playAction (recorded).
class Target extends RefCounted:
	var who: String
	var alive: bool = true
	var behavior: Dictionary
	var animator: Variant
	var calls: Array[String] = []

	func _init(p_who: String, kind: String, anim: String) -> void:
		who = p_who
		behavior = {"kind": kind}
		animator = Anim.new(anim)

	func play_action(anim: String, _seconds: Variant = null) -> void:
		calls.append(anim)

## The animator's `anim`.
class Anim extends RefCounted:
	var anim: String

	func _init(p_anim: String) -> void:
		anim = p_anim

static func target(who: String, kind: String = "idle", anim: String = "idle") -> Target:
	return Target.new(who, kind, anim)

# describe('on-stage speaking gestures')

func test_plays_one_authored_gesture_for_the_matching_stationary_character() -> void:
	var abbot: Target = target("abbot")
	var bishop: Target = target("bishop")
	check_eq(DialogueGestures.play_dialogue_gesture("bishop", [abbot, bishop]), true)
	check_eq(bishop.calls, ["bark"] as Array[String])
	check_eq(abbot.calls.size(), 0)

func test_does_not_interrupt_a_behavior_each() -> void:
	for kind: String in ["follow", "chase", "goto", "patrol", "flee", "wander"]:
		var actor: Target = target("householdWoman", kind)
		check_eq(DialogueGestures.play_dialogue_gesture("householdWoman", [actor]), false, kind)
		check_eq(actor.calls.size(), 0, kind)

func test_does_not_interrupt_an_existing_action_or_a_dead_actor() -> void:
	var hurt: Target = target("knight", "idle", "hurt")
	var gone: Target = target("knight")
	gone.alive = false
	check_eq(DialogueGestures.play_dialogue_gesture("knight", [hurt, gone]), false)
	check_eq(hurt.calls.size(), 0)
	check_eq(gone.calls.size(), 0)

func test_leaves_off_stage_voices_and_animal_performances_alone() -> void:
	check_eq(DialogueGestures.play_dialogue_gesture(null, []), false)
	check_eq(DialogueGestures.play_dialogue_gesture("fulk", []), false)
	for who: String in ["zampano", "sbrimbrulon", "bagnaskiz", "doge"]:
		var actor: Target = target(who)
		check_eq(DialogueGestures.play_dialogue_gesture(who, [actor]), false, who)
		check_eq(actor.calls.size(), 0, who)

# --- Godot-only: the parts the TS cases leave implicit ---------------------------------------------------------------

func test_a_sitting_actor_gestures_one_without_an_animator_does_not_and_only_the_first_match_plays() -> void:
	var sitting: Target = target("bishop", "idle", "sit")
	var second: Target = target("bishop")
	check_eq(DialogueGestures.play_dialogue_gesture("bishop", [sitting, second]), true)
	check_eq(sitting.calls, ["bark"] as Array[String])
	check_eq(second.calls.size(), 0)
	var bare: Target = target("abbot")
	bare.animator = null
	check_eq(DialogueGestures.play_dialogue_gesture("abbot", [bare]), false)
	check_eq(bare.calls.size(), 0)
	check_eq(DialogueGestures.play_dialogue_gesture("", [target("")]), false)

## The TS's HUMAN_GESTURE_KEYS, in its order (src/systems/story/dialogueGestures.ts).
const TS_KEYS: Array[String] = ["professor", "niketas", "fulk", "clerk", "abbot", "envoy", "bishop", "cook", "sailmaker",
	"prince", "householdWoman", "knight", "pilgrim", "venetian", "greek"]

func test_the_human_cast_that_gestures_is_the_ts_set_and_no_other_speaker_does() -> void:
	var keys: Array[String] = []
	for k: Variant in DialogueGestures.HUMAN_GESTURE_KEYS:
		keys.append(str(k))
	check_eq(keys, TS_KEYS)
	for who: String in TS_KEYS:
		var actor: Target = target(who)
		check_eq(DialogueGestures.play_dialogue_gesture(who, [actor]), true, who)
		check_eq(actor.calls, ["bark"] as Array[String], who)
	# Every other portrait a speaker has (the dogs, the other men and women, the crowd), speakers' keys that are no
	# portrait ('marshal' and 'emperor' are Bagnaskiz's costumes, 'voice' has none) and an unknown one: nobody gestures.
	var others: Array[String] = ["marshal", "emperor", "voice", "nobody"]
	for k: Variant in Speakers.SPEAKERS:
		var portrait: Variant = (Speakers.SPEAKERS[k] as Dictionary)["portrait"]
		if portrait != null and not TS_KEYS.has(str(portrait)):
			others.append(str(portrait))
	for who: String in others:
		var actor: Target = target(who)
		check_eq(DialogueGestures.play_dialogue_gesture(who, [actor]), false, who)
		check_eq(actor.calls.size(), 0, who)

func test_a_real_actor_on_stage_gestures_through_its_own_members() -> void:
	# The cast's textures (Actor builds its sprites from them; without them the registry warns).
	if not Textures.textures.has("bishop_idle_S_0"):
		Build.build_global_textures("current")
	var legate: Actor = Actor.new("legate", "bishop", 0, 0)
	var walking: Actor = Actor.new("envoy", "envoy", 1, 0)
	walking.set_behavior({"kind": "wander"})
	check_eq(legate.animator.anim, "idle")
	check_eq(DialogueGestures.play_dialogue_gesture("bishop", [walking, legate]), true)
	check_eq(legate.animator.anim, "bark")
	# Its gesture under way, the next line leaves it alone; the wandering envoy is never stopped.
	check_eq(DialogueGestures.play_dialogue_gesture("bishop", [legate]), false)
	check_eq(DialogueGestures.play_dialogue_gesture("envoy", [walking]), false)
	check(walking.animator.anim != "bark", "the envoy walks on")
	legate.free()
	walking.free()

const SCRATCH: String = "user://test-storage/dialogue-gestures/"

func test_say_and_ask_resolve_the_canonical_portrait_rather_than_the_local_actor_name_each() -> void:
	if not Textures.textures.has("bishop_idle_S_0"):
		Build.build_global_textures("current")
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	var game: Game = Game.new()
	for kind: String in ["say", "ask"]:
		var sub: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new("T.1", "Test scene", "A TEST.", "ADAPTATION",
			func() -> Array: return [])
		var chapter: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
		chapter.number = 1
		chapter.sub_levels = [sub]
		var ctx: StoryScene = StoryScene.new(game, CampaignRules.new_campaign(), chapter, sub, StoryHooks.new())
		var bishop: Actor = Actor.new("legate", "bishop", 0, 0)
		ctx.actors["legate"] = bishop
		var step: Step = S.say("bishop", "SWEAR.") if kind == "say" \
			else S.ask("bishop", "SWEAR.", [{"label": "I SWEAR."}])
		check_eq(bishop.animator.anim, "idle", kind)
		step.start(ctx)
		# playAction('bark') once: its gesture under way (a second call would find it busy).
		check_eq(bishop.animator.anim, "bark", kind)
		check_eq(DialogueGestures.play_dialogue_gesture("bishop", [bishop]), false, kind)
		# dialogue.show('bishop', 'SWEAR.')
		check_eq(ctx.dialogue._full, "SWEAR.", kind)
		var speaker: String = ""
		for span: Variant in ctx.dialogue._speaker_text.content:
			speaker += str((span as Dictionary)["text"])
		check_eq(speaker, "A BISHOP", kind)
		check(ctx.dialogue.visible, "%s: the box shows" % kind)
		bishop.free()
		ctx.root.free()
	game.free()
	Game.window_override = Vector2i.ZERO
	for f: String in DirAccess.get_files_at(SCRATCH):
		DirAccess.remove_absolute(SCRATCH.path_join(f))
	DirAccess.remove_absolute(SCRATCH)
	if DirAccess.dir_exists_absolute("user://test-storage/") and DirAccess.get_files_at("user://test-storage/").is_empty() \
			and DirAccess.get_directories_at("user://test-storage/").is_empty():
		DirAccess.remove_absolute("user://test-storage/")
	Storage.dir = "user://storage/"
