## Port of tests/blockGap.test.ts
extends TestCase
## Every it() of tests/blockGap.test.ts (Helpers.block_gap, godot/src/content/campaign/chapters/helpers.gd) as a
## test_* method. The TS hands blockGap a stand-in scene (`{ time, player: { gx, gy, bounce } }`); the port's is typed
## (`ctx: StoryScene`, `p: Zampano`), so each case builds the real thing (a StoryScene over a headless Game, the study
## set as its stage) and swaps in, as the stage's player, a Zampano that records its bounces (`BounceLog`: the TS's
## `bounces`) instead of bouncing; the scene's `time` is the stand-in's.

const SCRATCH: String = "user://test-storage/block-gap/"

## The gap of the TS test: Jack between the two garden gates of 1.2 (6.55 < gx < 8.45, 2 < gy < 5).
const GAP: Dictionary = {"x0": 6.55, "x1": 8.45, "y0": 2, "y1": 5}

var _bank_was: String = ""


## A Zampano whose bounces are written down, not done (the TS's `bounce: (x, y) => bounces.push([x, y])`).
class BounceLog extends Zampano:
	var bounces: Array = []

	func _init(p_gx: float, p_gy: float) -> void:
		super(p_gx, p_gy)

	func bounce(nx: float, ny: float) -> void:
		bounces.append([nx, ny])


class Hooks extends StoryHooks:
	func on_finished(_scene: StoryScene) -> void:
		pass

	func on_menu(_scene: StoryScene) -> void:
		pass


## The TS's `scene(gx, gy)`: the scene, the player standing in for its stage's own.
class Stand extends RefCounted:
	var scene: StoryScene
	var player: BounceLog
	var own: Zampano


func _init() -> void:
	_bank_was = EnvironmentArt.active
	if not Textures.textures.has("zampano_idle_S_0"):
		Build.build_global_textures(_bank_was)


func _begin() -> Game:
	_wipe(SCRATCH)
	DirAccess.make_dir_recursive_absolute(SCRATCH)
	Storage.dir = SCRATCH
	Game.window_override = Vector2i(400, 860)
	EnvironmentArt.preload_environment_art(_bank_was)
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


## The scene with its stage, and the recording player at (gx, gy) in the stage's player's place.
static func _scene(game: Game, gx: float, gy: float) -> Stand:
	var sub: CampaignTypes.SubLevelDef = CampaignTypes.SubLevelDef.new("T.1", "Test scene", "A TEST.", "ADAPTATION",
		func() -> Array: return [])
	var chapter: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	chapter.number = 1
	chapter.title = "Test level"
	chapter.intro = "A TEST."
	chapter.cast = "NOBODY"
	chapter.theme = "study"
	chapter.music = "medieval"
	chapter.sub_levels = [sub]
	chapter.professor = {"text": "A TEST."}
	var s: Stand = Stand.new()
	s.scene = StoryScene.new(game, CampaignRules.new_campaign(), chapter, sub, Hooks.new())
	s.scene.resize(216, 400)
	s.scene.set_stage("study")
	s.own = s.scene.world.player
	s.player = BounceLog.new(gx, gy)
	s.scene.world.player = s.player
	s.scene.time = 0.0
	return s


static func _done(s: Stand) -> void:
	var w: World = s.scene.world
	w.player = s.own
	s.player.free()
	s.scene.exit()
	if is_instance_valid(w.root):
		var parent: Node = w.root.get_parent()
		if parent != null:
			parent.remove_child(w.root)
		w.root.free()
	for n: Variant in [s.scene.world_fx, s.scene.particles, s.scene.popups, s.scene.root]:
		if is_instance_valid(n) and (n as Node).is_queued_for_deletion():
			var parent: Node = (n as Node).get_parent()
			if parent != null:
				parent.remove_child(n)
			(n as Node).free()
	if is_instance_valid(s.scene.root):
		s.scene.root.free()


func test_leaves_the_player_alone_outside_the_gap() -> void:
	var game: Game = _begin()
	var s: Stand = _scene(game, 6.4, 3.5)
	check_eq(Helpers.block_gap(GAP).call(s.scene), false, "outside: no bump")
	check_eq(s.player.bounces, [], "no bounce")
	check_bits(s.player.gx, 6.4, "where he stood")
	_done(s)
	_end(game)


func test_puts_him_back_on_the_side_he_came_from_and_bounces_him_away() -> void:
	var game: Game = _begin()
	var west: Stand = _scene(game, 6.7, 3.5)
	check_eq(Helpers.block_gap(GAP).call(west.scene), true, "a bump")
	check_bits(west.player.gx, 6.55, "back out west")
	check_eq(west.player.bounces, [[-1.0, 0.0]], "bounced west")
	_done(west)
	var east: Stand = _scene(game, 8.3, 3.5)
	Helpers.block_gap(GAP).call(east.scene)
	check_bits(east.player.gx, 8.45, "back out east")
	check_eq(east.player.bounces, [[1.0, 0.0]], "bounced east")
	_done(east)
	_end(game)


func test_counts_one_bump_per_story_bump_every_seconds_however_long_he_pushes() -> void:
	var game: Game = _begin()
	var s: Stand = _scene(game, 6.6, 3.5)
	var hold: Callable = Helpers.block_gap(GAP)
	var bumps: int = 0
	# A second of pushing into the gap, every frame.
	for f: int in 60:
		s.scene.time = f / 60.0
		s.player.gx = 6.6
		if hold.call(s.scene):
			bumps += 1
	check_eq(s.player.bounces.size(), 60, "a bounce every frame")
	check_eq(bumps, int(ceilf(1 / Config.STORY.BUMP.EVERY)), "one bump per STORY.BUMP.EVERY")
	_done(s)
	_end(game)


## Godot-only (the mutation check's case: the TS test's second of pushing counts 2 bumps whether the bump due exactly
## STORY.BUMP.EVERY after the last one counts or waits a frame more): a push exactly EVERY after the last bump is a new
## bump, one a hair sooner is not.
func test_a_push_exactly_story_bump_every_after_the_last_bump_is_a_new_bump() -> void:
	var game: Game = _begin()
	var s: Stand = _scene(game, 6.6, 3.5)
	var hold: Callable = Helpers.block_gap(GAP)
	var every: float = Config.STORY.BUMP.EVERY
	var got: Array = []
	for t: float in [0.0, every / 2, every - 1.0 / 1024, every, every + every / 2, 2 * every]:
		s.scene.time = t
		s.player.gx = 6.6
		got.append(hold.call(s.scene))
	check_eq(got, [true, false, false, true, false, true], "bumps at 0, EVERY and 2 EVERY")
	check_eq(s.player.bounces.size(), 6, "bounced every time")
	_done(s)
	_end(game)
