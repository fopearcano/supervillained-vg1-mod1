extends TestCase
## Port of tests/sbrimbrulonActor.test.ts (entities/actor.gd's actions and gestures for the dogs with action clips;
## entities/critters.gd's Bagnaskiz flinching through his stun). The TS's describe.each over the dogs is a loop over
## ACTION_ACTORS inside each test_* method (one per it(); the it.each over the actions loops too). The TS's map mock (a
## `moveCircle` that moves freely, a `vi.fn` counting its calls; for the pug also a `stampDirt` that does nothing) is
## FreeMap.

const ACTION_ACTORS: Array[String] = [
	"sbrimbrulon", "sbrimbrulonKnight", "bagnaskiz", "bagnaskizEmperor",
	# The Jack, Watson, Santina and Confusione animation deliveries.
	"jack", "jackKnight", "watson", "watsonKnight", "santina", "santinaKnight", "confusione", "confusioneKnight",
]

## The TS's map mock: every move goes through (`moveCircle` counted), `stampDirt` does nothing.
class FreeMap extends GameMap:
	var calls: int = 0

	func _init() -> void:
		super(Level.parse_ascii_map(["S"], ".", false))

	func move_circle(x: float, y: float, dx: float, dy: float, _r: float) -> GameMap.MoveResult:
		calls += 1
		return GameMap.MoveResult.new(x + dx, y + dy, false)

	func stamp_dirt(_cx: float, _cy: float, _radius: float, _strength: float) -> int:
		return 0

## The TS's `context(key)`: an Actor at (0, 0), its map and Zampanò at (10, 10).
class Context extends RefCounted:
	var actor: Actor
	var map: FreeMap = FreeMap.new()
	var player: Entity = Entity.new()

	func _init(key: String) -> void:
		actor = Actor.new("sbrim", key, 0, 0)
		player.gx = 10
		player.gy = 10

	func step(dt: float) -> void:
		actor.step(dt, map, player)

	func free_nodes() -> void:
		actor.free()
		player.free()

func _init() -> void:
	# The dogs' delivered clips (the tired clip's frames are compared by texture).
	if not Textures.textures.has("sbrimbrulon_tired_S_1") or not Textures.textures.has("bagnaskiz_hurt_S_1"):
		Build.build_global_textures("current")

# describe.each(actionActors)('%s actor action selection')

func test_a_sped_up_actions_playback_rate_ends_with_it_the_bands_squat_then_the_run() -> void:
	for key: String in ACTION_ACTORS:
		var c: Context = Context.new(key)
		c.actor.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(30, 0), "speed": 6.0, "run": true})
		c.actor.play_action("poop", 0.6)
		c.actor.animator.speed = AnimationTiming.animation_duration(Manifest.CHARACTERS[key].anims["poop"]) / 0.6
		c.step(0.3)
		check_eq(c.actor.animator.anim, "poop", key)
		check(c.actor.animator.speed > 1, "%s: speed %s" % [key, str(c.actor.animator.speed)])
		c.step(0.31)
		c.step(0.1)
		check_eq(c.actor.animator.anim, "run", key)
		check_eq(c.actor.animator.speed, 1.0, key)
		c.free_nodes()

func test_end_action_ends_an_action_at_once_its_lock_and_its_rate_a_squat_cut_short_by_a_knockdown() -> void:
	for key: String in ACTION_ACTORS:
		var c: Context = Context.new(key)
		c.actor.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(30, 0), "speed": 6.0, "run": true})
		c.actor.play_action("poop", 1.5)
		c.actor.animator.speed = 2
		c.step(0.1)
		check_eq(c.actor.animator.anim, "poop", key)
		check_eq(c.map.calls, 0, "%s: moveCircle not called" % key)
		c.actor.end_action()
		check_eq(c.actor.animator.speed, 1.0, key)
		c.step(0.02)
		check_eq(c.actor.animator.anim, "run", key)
		check(c.map.calls > 0, "%s: moveCircle called" % key)
		c.free_nodes()

func test_walks_stands_when_stopping_sits_after_three_seconds_and_stands_again_on_movement() -> void:
	for key: String in ACTION_ACTORS:
		var c: Context = Context.new(key)
		c.actor.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(3, 0), "speed": 1.0})
		c.step(0.1)
		check_eq(c.actor.animator.anim, "walk", key)
		c.actor.set_behavior({"kind": "idle"})
		c.step(1)
		check_eq(c.actor.animator.anim, "idle", key)
		c.step(1)
		check_eq(c.actor.animator.anim, "idle", key)
		c.step(1)
		check_eq(c.actor.animator.anim, "sit", key)
		c.actor.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(3, 0), "speed": 1.0})
		c.step(0.1)
		check_eq(c.actor.animator.anim, "walk", key)
		c.free_nodes()

## it.each(['pee', 'poop', 'bark', 'fetch', 'hurt'])('plays all of %s in place before resuming movement').
func test_plays_all_of_each_action_in_place_before_resuming_movement() -> void:
	for key: String in ACTION_ACTORS:
		for action: String in ["pee", "poop", "bark", "fetch", "hurt"]:
			var what: String = "%s %s" % [key, action]
			var c: Context = Context.new(key)
			c.actor.set_behavior({"kind": "goto", "to": SvProjection.Vec2.new(3, 0), "speed": 1.0})
			c.actor.play_action(action)
			var duration: float = AnimationTiming.animation_duration(Manifest.CHARACTERS[key].anims[action])
			c.step(duration * 0.5)
			check_eq(c.actor.animator.anim, action, what)
			check_eq(c.actor.animator.finished, false, what)
			c.step(duration * 0.5)
			check_eq(c.actor.animator.anim, action, what)
			check_eq(c.actor.animator.finished, not (key == "bagnaskiz" and action == "hurt"), what)
			check_eq(c.map.calls, 0, "%s: moveCircle not called" % what)
			check_eq([c.actor.gx, c.actor.gy], [0.0, 0.0], what)
			c.step(0.01)
			check_eq(c.actor.animator.anim, "walk", what)
			check_eq(c.map.calls, 1, "%s: moveCircle called once" % what)
			check(c.actor.gx > 0, what)
			c.free_nodes()

func test_plays_the_tired_clip_and_returns_to_standing_instead_of_a_stale_seated_animation() -> void:
	for key: String in ACTION_ACTORS:
		var c: Context = Context.new(key)
		c.step(3)
		check_eq(c.actor.animator.anim, "sit", key)
		c.actor.play_action("tired", 0.5)
		c.step(0.1)
		check_eq(c.actor.animator.anim, "tired", key)
		var first: Texture2D = c.actor.animator.sprite.texture
		c.step(0.25)
		check(c.actor.animator.sprite.texture != first, "%s: the tired clip's frame changes" % key)
		c.step(0.2)
		c.step(0.01)
		check_eq(c.actor.animator.anim, "idle", key)
		c.free_nodes()

func test_keeps_the_green_zone_pug_flinching_throughout_the_stun_and_then_resumes_roaming() -> void:
	var pug: Critters.Bagnaskiz = Critters.Bagnaskiz.new(0, 0)
	var map: FreeMap = FreeMap.new()
	var pick: Callable = func() -> SvProjection.Vec2: return SvProjection.Vec2.new(10, 0)
	pug.hit(-1, 0)
	pug.step(0.15, map, -10, 0, pick)
	var first: Texture2D = pug.animator.sprite.texture
	pug.step(0.1, map, -10, 0, pick)
	check_eq(pug.state, "stunned")
	check_eq(pug.animator.anim, "hurt")
	check(pug.animator.sprite.texture != first, "the hurt clip's frame changes")
	check_eq(pug.animator.finished, false)
	pug.step(Config.BAGNASKIZ.STUN_TIME, map, -10, 0, pick)
	pug.step(0.01, map, -10, 0, pick)
	check_eq(pug.state, "roam")
	check_eq(pug.animator.anim, "walk")
	pug.free()
