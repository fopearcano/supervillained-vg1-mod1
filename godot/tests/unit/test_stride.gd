## Port of tests/stride.test.ts: his legs, facing and look-ahead follow where he goes (systems/player/stride.gd).
## Each it() as a test_* method in its order. `toBe` of a number is check_bits; `toEqual` of a vector checks both
## coordinates exactly; `toBeCloseTo` (2 decimals by default: |a - b| < 0.005) is check_abs.
extends TestCase

const W: float = Config.PLAYER.WALK_SPEED

func _free(vx: float, vy: float, knock: float = 0.0) -> Stride.Travel:
	return Stride.Travel.new(vx, vy, vx, vy, false, knock)

func _check_vec(v: SvProjection.Vec2, x: float, y: float, msg: String) -> void:
	check(v != null, "%s: a vector" % msg)
	if v != null:
		check_bits(v.x, x, msg + " x")
		check_bits(v.y, y, msg + " y")

func test_in_the_open_everything_follows_the_velocity_as_before() -> void:
	var t: Stride.Travel = _free(W, 0)
	check_bits(Stride.stride_speed(t), W)
	_check_vec(Stride.facing_vector(t), W, 0, "facing")
	_check_vec(Stride.ahead_vector(t), W, 0, "ahead")
	# A push (the ball's magnet) or a knockback in the open does not change the legs.
	check_bits(Stride.stride_speed(Stride.Travel.new(t.vx, t.vy, W + 2, t.motion_y, t.held_back, 3)), W)

func test_pushed_straight_into_a_wall_no_stride_he_keeps_facing_the_wall_the_camera_does_not_look_into_it() -> void:
	var t: Stride.Travel = Stride.Travel.new(0, W, 0, 1e-13, true, 0)
	check(Stride.stride_speed(t) < Config.PLAYER.MOVING_SPEED, "no stride")
	_check_vec(Stride.facing_vector(t), 0, W, "facing")
	_check_vec(Stride.ahead_vector(t), 0, 0, "ahead")

func test_sliding_along_a_wall_the_stride_is_the_slide_he_faces_the_slide_the_camera_looks_along_it() -> void:
	# Pressed in at 18 degrees to the wall (grid +x): he slides along +x at W cos 72.
	var a: float = (72 * PI) / 180
	var slide: float = W * JsMath.cos(a)
	var t: Stride.Travel = Stride.Travel.new(W * JsMath.cos(a), W * JsMath.sin(a), slide, 0, true, 0)
	check_abs(Stride.stride_speed(t), slide, 0.005)
	_check_vec(Stride.facing_vector(t), slide, 0, "facing")
	_check_vec(Stride.ahead_vector(t), slide, 0, "ahead")

func test_the_stride_never_exceeds_the_velocity_a_push_along_the_wall_does_not_speed_the_legs_up() -> void:
	var t: Stride.Travel = Stride.Travel.new(1, 0, 3, 0, true, 0)
	check_bits(Stride.stride_speed(t), 1)

func test_knocked_back_into_a_wall_the_facing_keeps_to_the_velocity_rule() -> void:
	var t: Stride.Travel = Stride.Travel.new(2, 0, 0, 2, true, Config.PLAYER.FACE_SLIDE_MAX_KNOCK + 1)
	_check_vec(Stride.facing_vector(t), 2, 0, "facing")

func test_too_slow_to_turn_keep_the_facing() -> void:
	check(Stride.facing_vector(_free(Config.PLAYER.FACE_MIN_SPEED * 0.9, 0)) == null, "too slow")
	var creeping: Stride.Travel = Stride.Travel.new(0, 0.2, 0.1, 0, true, 0)
	check(Stride.facing_vector(creeping) == null, "creeping")
