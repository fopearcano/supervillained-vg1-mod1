extends TestCase
## Port of tests/configLock.test.ts: the number lock. Every leaf of tests/fixtures/config.json (dumped as
## godot/tests/fixtures/config/config.json with its doubles as bits) equals Config (godot/src/config/config.gd,
## generated from the TS config) bit for bit, and Config has no key the fixture lacks. The TS test reads the palette
## through ui/widgets/retro (`{ ...config, C }`): here the fixture's C is also compared with Retro.C
## (godot/src/ui/widgets/retro.gd), every key and value, none extra.

func _fixture() -> Dictionary:
	return Fixtures.load("config/config")

func _config() -> GDScript:
	return load("res://src/config/config.gd")

## it('exports the same config objects')
func test_exports_the_same_config_objects() -> void:
	var want: Array[String] = []
	for k: Variant in _fixture():
		want.append(str(k))
	# The constant map's keys are StringNames, which sort by identity, not by text.
	var got: Array[String] = []
	for k: Variant in _config().get_script_constant_map():
		got.append(str(k))
	want.sort()
	got.sort()
	check_eq(got, want)

## it(`${key} keeps every value`), for every key: each leaf bit for bit, no key missing, none extra.
func test_keeps_every_value() -> void:
	var diffs: Array[Dictionary] = ConfigWalk.diff(_fixture(), _config())
	for d: Dictionary in diffs.slice(0, 30):
		failures.append("%s: %s keeps every value: %s %s: want %s, got %s" % [current, str(d["path"]).get_slice(".", 0),
			d["kind"], d["path"], d["want"], d["got"]])
	check_eq(diffs.size(), 0, "differences between Config and the config fixture")
	# The lock covers the whole config: 947 leaves when the port began.
	var leaves: int = _count(_fixture())
	check(leaves >= 947, "only %d leaves in the config fixture" % leaves)

## The palette as ui/widgets/retro re-exports it (the TS test's `{ ...config, C }`): the fixture's C, key for key, in
## Retro.C, and nothing more.
func test_the_palette_read_through_retro_keeps_every_value() -> void:
	var want: Dictionary = _fixture()["C"]
	var diffs: Array[Dictionary] = ConfigWalk.diff(want, Retro.C)
	for d: Dictionary in diffs.slice(0, 30):
		failures.append("%s: C through Retro: %s %s: want %s, got %s" % [current, d["kind"], d["path"], d["want"], d["got"]])
	check_eq(diffs.size(), 0, "differences between Retro.C and the fixture's C")
	check(want.size() >= 12, "only %d colours in the fixture's C" % want.size())
	check_eq(Retro.C.yellow, "#ffe23a")

## A few leaves through the generated names, as the port's code reads them.
func test_reads_like_the_ts() -> void:
	check_bits(Config.LOOP.STEP, 1.0 / 60.0)
	check_bits(Config.DISPLAY.TARGET_WIDTH, 216.0)
	check_bits(Config.PLAYER.FACING_HYSTERESIS.BAND, (6.0 * PI) / 180.0)
	check_eq(Config.C.yellow, "#ffe23a")
	check_eq(Config.DEV.SKIP_SCENE, true)
	check_eq(Config.DIFFICULTIES, ["squire", "knight", "crusader"])
	check_bits(Config.DIFFICULTY.LEVELS["knight"]["FOE_SPEED"], 1.0)
	check_eq(Config.STORY.TEXT_CPS.size(), 4)

func _count(v: Variant) -> int:
	if v is Dictionary:
		var n: int = 0
		for k: Variant in v:
			n += _count((v as Dictionary)[k])
		return n
	if v is Array:
		var n: int = 0
		for x: Variant in v:
			n += _count(x)
		return n
	return 1
