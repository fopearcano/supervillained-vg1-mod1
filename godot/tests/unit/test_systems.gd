extends TestCase
## Port of tests/systems.test.ts: describe('hunger'), describe('digestion'), describe('bladder') and describe('Energy')
## (Needs.Hunger, Needs.Digestion, Needs.Bladder, Needs.Energy and Needs.is_hungry, godot/src/systems/player/needs.gd),
## each it() as a test_* method in its order. `toBe` of a number is check_bits; `toBeCloseTo(x, n)` is check_abs within
## 10^-n / 2 (the default n is 2). A TS `null` event is "" here. The two `while` loops that wait for a meter carry a
## cap the TS does not (a broken port would hang the runner instead of failing).
## Coming with their phase: describe('scoring and stars') (systems/greenZone/scoring), describe('treat group shapes')
## and describe('treat placement') (systems/greenZone/placement) in phase 05.
## The same meters are also replayed against the TS over seeded call sequences in test_needs.gd (fixture player/needs).

## The cap of the `while` loops (the TS loops run about 420 and 180 steps).
const LOOP_CAP: int = 100000

# --- hunger -----------------------------------------------------------------------------------------------------------

func test_hunger_drains_faster_when_running() -> void:
	var idle: Needs.Hunger = Needs.Hunger.new()
	var run: Needs.Hunger = Needs.Hunger.new()
	idle.update(10, "idle")
	run.update(10, "run")
	check(run.value < idle.value, "running drains more")
	check_abs(Config.HUNGER.START - idle.value, Config.HUNGER.DRAIN_IDLE * 10, 5e-7)

func test_hunger_reports_starvation_once() -> void:
	var h: Needs.Hunger = Needs.Hunger.new()
	h.value = 0.5
	check_eq(h.update(1, "walk"), true)
	check_eq(h.update(1, "walk"), false)

func test_hunger_feeding_is_clamped_to_the_max() -> void:
	var h: Needs.Hunger = Needs.Hunger.new()
	h.value = Config.HUNGER.MAX - 1
	h.feed(Config.TREAT.HUNGER)
	check_bits(h.value, Config.HUNGER.MAX)

## Seconds (at 60 steps a second, as the game runs) until he is hungry and until he starves: [hungry, starved].
func _timeline(activity: String) -> Array[float]:
	var h: Needs.Hunger = Needs.Hunger.new()
	var dt: float = 1.0 / 60.0
	var hungry: float = -1.0
	var starved: float = -1.0
	var k: int = 1
	while k <= 400 * 60 and starved < 0:
		if h.update(dt, activity):
			starved = k * dt
		if hungry < 0 and h.hungry:
			hungry = k * dt
		k += 1
	return [hungry, starved]

func test_hunger_at_a_walk_from_full_hungry_after_20_s_starving_after_40_s_the_owners_timeline() -> void:
	check_bits(Needs.Hunger.new().value, Config.HUNGER.MAX)
	check_eq([Config.HUNGER.SATED_TIME, Config.HUNGER.HUNGRY_TIME], [20.0, 20.0])
	var t: Array[float] = _timeline("walk")
	check_abs(t[0], 20, 0.05, "hungry")
	check_abs(t[1], 40, 0.05, "starved")
	# The threshold behind it: hungry at half the bar.
	check_abs(Config.HUNGER.LOW_WARNING, 50, 5e-10)

func test_hunger_running_drains_as_walking_does_the_owners_seconds_hold_at_a_full_push_standing_lasts_longer() -> void:
	check_bits(Config.HUNGER.DRAIN_RUN, Config.HUNGER.DRAIN_WALK)
	check_abs(Config.HUNGER.DRAIN_IDLE / Config.HUNGER.DRAIN_WALK, 1.6 / 3.6, 5e-10)
	var run: Array[float] = _timeline("run")
	check_abs(run[0], 20, 0.05, "hungry")
	check_abs(run[1], 40, 0.05, "starved")
	# Standing he lasts 90 s.
	check_abs(_timeline("idle")[1], 90, 0.5, "standing")

func test_hunger_a_life_lost_refills_the_bar_halfway_hungry_again() -> void:
	check_bits(Config.HUNGER.REFILL_ON_LIFE_LOST, Config.HUNGER.MAX / 2)
	check_eq(Needs.is_hungry(Config.HUNGER.REFILL_ON_LIFE_LOST), true)

# --- digestion --------------------------------------------------------------------------------------------------------

func test_digestion_warns_when_full_then_makes_a_poop_due_after_the_warning() -> void:
	var d: Needs.Digestion = Needs.Digestion.new()
	var treats_to_fill: int = ceili(Config.DIGESTION.MAX / Config.TREAT.DIGESTION)
	var ev: String = ""
	for k: int in treats_to_fill:
		ev = d.add(Config.TREAT.DIGESTION)
	check_eq(ev, "warning")
	check_eq(d.update(Config.DIGESTION.WARNING_TIME - 0.1), "")
	check_eq(d.update(0.2), "poop")
	check_eq(d.due, true)
	d.done()
	check_eq(d.due, false)
	check(d.meter < Config.DIGESTION.MAX, "under the max after the poop")

func test_digestion_the_warning_waits_while_the_step_passes_no_time_he_cannot_move() -> void:
	var d: Needs.Digestion = Needs.Digestion.new()
	check_eq(d.add(Config.DIGESTION.MAX), "warning")
	d.update(1)
	var left: float = d.warning_left
	var events: int = 0
	for k: int in 600:
		if d.update(0) != "":
			events += 1
	check_eq(events, 0, "no event while no time passes")
	check_bits(d.warning_left, left)
	check_eq(d.warning, true)
	check_eq(d.due, false)

func test_digestion_carries_overflow_into_a_second_warning() -> void:
	var d: Needs.Digestion = Needs.Digestion.new()
	d.add(Config.DIGESTION.MAX)
	d.add(Config.DIGESTION.MAX)
	d.update(Config.DIGESTION.WARNING_TIME + 0.01)
	check_eq(d.done(), "warning")

# --- bladder ----------------------------------------------------------------------------------------------------------

func test_bladder_holds_5_pees_and_starts_full() -> void:
	var b: Needs.Bladder = Needs.Bladder.new()
	check_bits(b.max_charges, 5)
	check_bits(b.charges, 5)

func test_bladder_uses_charges_and_regenerates_over_time() -> void:
	var b: Needs.Bladder = Needs.Bladder.new()
	for k: int in int(Config.BLADDER.START_CHARGES):
		check_eq(b.use(), true, "use %d" % k)
	check_eq(b.use(), false)
	b.update(Config.BLADDER.REGEN_TIME * 0.5)
	check_abs(b.regen_fraction, 0.5, 5e-7)
	b.update(Config.BLADDER.REGEN_TIME * 0.5 + 0.001)
	check_bits(b.charges, 1)

func test_bladder_drinking_refills_instantly_with_a_cooldown() -> void:
	var b: Needs.Bladder = Needs.Bladder.new()
	var n: int = 0
	while b.use() and n < LOOP_CAP:
		n += 1
	check_eq(b.drink(), true)
	check_bits(b.charges, b.max_charges)
	b.use()
	check_eq(b.drink(), false)
	b.update(Config.BLADDER.DRINK_COOLDOWN + 0.01)
	check_eq(b.drink(), true)

# --- Energy -----------------------------------------------------------------------------------------------------------

func test_energy_drains_while_running_and_empties_after_a_full_sprint() -> void:
	var e: Needs.Energy = Needs.Energy.new()
	var sprint: float = Config.ENERGY.MAX / Config.ENERGY.DRAIN_RUN
	var event: String = ""
	var t: float = 0.0
	while t < sprint + 0.1:
		# `e.update(0.05, 'run') ?? event`: null ("") keeps the last event.
		var got: String = e.update(0.05, "run")
		if got != "":
			event = got
		t += 0.05
	check_eq(event, "empty")
	check_bits(e.value, 0)
	check_eq(e.can_run, false)

func test_energy_a_sprint_from_full_lasts_7_s_and_walking_refills_it_from_empty_in_3_s_the_owners_numbers() -> void:
	check_eq([Config.ENERGY.SPRINT_TIME, Config.ENERGY.RECHARGE_TIME], [7.0, 3.0])
	var dt: float = 1.0 / 60.0
	var e: Needs.Energy = Needs.Energy.new()
	var ran: float = 0.0
	var n: int = 0
	while e.update(dt, "run") != "empty" and n < LOOP_CAP:
		ran += dt
		n += 1
	check(n < LOOP_CAP, "it empties")
	check_abs(ran + dt, 7, 0.05, "the sprint")
	var walked: float = 0.0
	n = 0
	while e.value < Config.ENERGY.MAX and n < LOOP_CAP:
		e.update(dt, "walk")
		walked += dt
		n += 1
	check(n < LOOP_CAP, "it fills")
	check_abs(walked, 3, 0.05, "the refill")
	# Standing still keeps recovering faster in the old proportion (24 to 13): full in 1.6 s.
	check_abs(Config.ENERGY.RECOVER_IDLE / Config.ENERGY.RECOVER_WALK, 24.0 / 13.0, 5e-10)
	check_abs(Config.ENERGY.MAX / Config.ENERGY.RECOVER_IDLE, 1.625, 5e-4)

func test_energy_stays_tired_until_it_recovers_to_min_to_run() -> void:
	var e: Needs.Energy = Needs.Energy.new()
	e.value = 0.5
	check_eq(e.update(1, "run"), "empty")
	var needed: float = Config.ENERGY.MIN_TO_RUN / Config.ENERGY.RECOVER_IDLE
	check_eq(e.update(needed * 0.9, "idle"), "")
	check_eq(e.can_run, false)
	check_eq(e.update(needed * 0.2, "idle"), "ready")
	check_eq(e.can_run, true)

func test_energy_recovers_faster_standing_than_walking_slower_when_hungry() -> void:
	var idle: Needs.Energy = Needs.Energy.new()
	var walk: Needs.Energy = Needs.Energy.new()
	var hungry: Needs.Energy = Needs.Energy.new()
	for e: Needs.Energy in [idle, walk, hungry]:
		e.value = 10
	hungry.recovery = Config.ENERGY.HUNGRY_RECOVERY
	idle.update(1, "idle")
	walk.update(1, "walk")
	hungry.update(1, "idle")
	check(idle.value > walk.value, "standing recovers faster")
	check(hungry.value < idle.value, "slower when hungry")
	check(idle.value <= Config.ENERGY.MAX, "never past the max")
