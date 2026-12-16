extends TestCase
## Port of tests/lives.test.ts (Lives, godot/src/systems/green_zone/lives.gd): each it() as a test_* method.

# --- describe('lives for speed (the title counter)') ----------------------------------------------------------------

func test_runs_from_the_start_value_to_9_then_back() -> void:
	check_bits(Config.LIVES.START, 2.0)
	check_bits(Lives.next_lives(2.0), 3.0)
	check_bits(Lives.next_lives(8.0), 9.0)
	check_bits(Lives.next_lives(9.0), 2.0)
	check_bits(Lives.next_lives(2.0, -1.0), 9.0)
	check_bits(Lives.next_lives(5.0, -1.0), 4.0)

func test_keeps_saved_values_in_range() -> void:
	check_bits(Lives.clamp_lives(0.0), 2.0)
	check_bits(Lives.clamp_lives(42.0), 9.0)
	check_bits(Lives.clamp_lives(NAN), 2.0)

func test_every_extra_life_costs_speed() -> void:
	check_bits(Lives.lives_speed(2.0), 1.0)
	# toBeCloseTo (2 digits): within 0.005.
	check_abs(Lives.lives_speed(3.0), 0.95, 0.005)
	check_abs(Lives.lives_speed(9.0), 0.65, 0.005)

## Not in the TS test: the halves of Math.round, the infinities and the steps around the counter.
func test_rounds_like_math_round() -> void:
	check_bits(Lives.clamp_lives(2.5), 3.0)
	check_bits(Lives.clamp_lives(3.5), 4.0)
	check_bits(Lives.clamp_lives(8.49), 8.0)
	check_bits(Lives.clamp_lives(8.5), 9.0)
	check_bits(Lives.clamp_lives(INF), 2.0)
	check_bits(Lives.clamp_lives(-INF), 2.0)
	check_bits(Lives.next_lives(9.0, 2.0), 3.0)
	check_bits(Lives.next_lives(2.0, -9.0), 9.0)
	check(is_nan(Lives.next_lives(2.0, NAN)), "a NaN step gives NaN, as in JS")
	check_bits(Lives.lives_speed(3.0), 1.0 - 1.0 * Config.LIVES.SPEED_COST)
