extends TestCase
## Port of tests/professorActor.test.ts (entities/actor.gd for a figure bigger than the cast: CharacterDef.body, the
## manifest's Body). Each it() (and each case of an it.each) is a test_* method. The TS's map mock (a `moveCircle`
## that moves freely) is FreeMap.

const MEN: Array[String] = ["bishop", "cook", "greek", "householdWoman", "envoy", "venetian", "sailmaker", "knight",
	"prince", "pilgrim", "clerk", "fulk"]

## The TS's `{ moveCircle: vi.fn((x, y, dx, dy) => ({ x: x + dx, y: y + dy, blocked: false })) }`: a map where every
## move goes through, counting the calls.
class FreeMap extends GameMap:
	var calls: int = 0

	func _init() -> void:
		super(Level.parse_ascii_map(["S"], ".", false))

	func move_circle(x: float, y: float, dx: float, dy: float, _r: float) -> GameMap.MoveResult:
		calls += 1
		return GameMap.MoveResult.new(x + dx, y + dy, false)

func _init() -> void:
	# The cast's textures (the logic does not read them; without them the registry warns).
	if not Textures.textures.has("knight_idle_S_0") or not Textures.textures.has("professor_idle_S_0"):
		Build.build_global_textures("current")

## The cull box as the TS's toEqual compares it ({ x, y, w, h }).
static func _box(r: Depth.Rect) -> Array[float]:
	return [r.x, r.y, r.w, r.h]

# describe('the Professor on stage (a figure bigger than the cast: CharacterDef.body)')

func test_takes_his_own_box_and_step_and_fades_like_a_tall_prop_when_zampano_is_behind_him() -> void:
	var prof: Actor = Actor.new("prof", "professor", 0, 0)
	check_eq(_box(prof.cull_box), _box(Manifest.CHARACTERS["professor"].body.box))
	check_eq(prof.fadeable, true)
	prof.free()

func test_leaves_the_cast_as_it_was_their_30_x_35_box_no_fade() -> void:
	var jack: Actor = Actor.new("jack", "jack", 0, 0)
	check_eq(_box(jack.cull_box), [-15.0, -32.0, 30.0, 35.0] as Array[float])
	check_eq(jack.fadeable, false)
	jack.free()

func test_plays_his_talk_the_bark_slot_and_goes_back_to_idle_facing_zampano() -> void:
	var prof: Actor = Actor.new("prof", "professor", 0, 0)
	var map: FreeMap = FreeMap.new()
	var player: Entity = Entity.new()
	player.gx = -3
	player.gy = 0
	prof.set_behavior({"kind": "idle", "face": "player"})
	prof.play_action("bark")
	prof.step(0.1, map, player)
	check_eq(prof.animator.anim, "bark")
	for k: int in 10:
		prof.step(0.1, map, player)
	check_eq(prof.animator.anim, "idle")
	# Zampanò straight up the screen's left: he turns that way (grid -x).
	check(prof.facing.x < 0, "facing x %s" % str(prof.facing.x))
	prof.free()
	player.free()

# describe('the delivered 120 px men (core/assets/nativeCast.ts)')

## it.each(MEN): '%s stands as a man: his measured box, a man's step, fading when Zampanò is behind him'.
func test_each_man_stands_as_a_man_his_measured_box_a_mans_step_fading_when_zampano_is_behind_him() -> void:
	for key: String in MEN:
		var man: Actor = Actor.new(key, key, 0, 0)
		var body: Manifest.Body = Manifest.CHARACTERS[key].body
		check(body != null, key)
		if body == null:
			man.free()
			continue
		check_eq(_box(man.cull_box), _box(body.box), key)
		check(man.cull_box.h > 97, "%s: h %s" % [key, str(man.cull_box.h)])
		check_bits(body.radius, 0.45, key)
		check_eq(man.fadeable, true, key)
		man.free()

func test_the_blind_doge_stays_a_hound_at_the_dogs_scale() -> void:
	var doge: Actor = Actor.new("doge", "doge", 0, 0)
	check(Manifest.CHARACTERS["doge"].body == null, "doge's body")
	check_eq([Manifest.CHARACTERS["doge"].frame_w, Manifest.CHARACTERS["doge"].anchor_y], [40, 36.0])
	check_eq(doge.fadeable, false)
	doge.free()
