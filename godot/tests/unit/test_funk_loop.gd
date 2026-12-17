extends TestCase
## Port of tests/funkLoop.test.ts (FunkLoop: godot/src/systems/story/funk_loop.gd; BandFocus: godot/src/ui/story/band/
## focus.gd; the band's sounds: godot/src/core/audio/band_sounds.gd), each it() as a test_* method. The sounds' it()s read
## the sounds as Godot plays them: the WAVs godot/tools/bake_sounds.gd baked from Synth (godot/art-baked/audio/, 16-bit at
## 22,050 Hz; the bucket's stand-in as bandBucket_fallback.wav), where the TS renders the synth's buffers.
## Godot-only, with the fixtures of scripts/godot/dump/band.dump.ts: `band/funk/pattern` (LOOP_PARTS, STEPS_PER_BEAT,
## FUNK_PATTERN as the TS has them) and `band/funk/loops` (FunkLoop.due, toggle, isOn, isAsked, beatAt over four bars of
## the real loop by chunks and by frames with toggles, then made-up patterns, steps and BPMs (a loop of seven sixteenths
## handed out one at a time with toggles between them: a toggle waits for the loop's step 0 or 4, not every fourth
## sixteenth from the start): every note, its time and index exactly: only + - * / and floor make them).


static func _loop() -> FunkLoop:
	return FunkLoop.from_bpm(Config.STORY.BAND.BPM, int(Config.STORY.BAND.STEPS))


# --- the funk loop ----------------------------------------------------------------------------------------------------

func test_uses_all_six_instruments_and_the_radiator_the_radiator_on_every_beat() -> void:
	var parts: Dictionary = {}
	for n: FunkLoop.LoopNote in FunkLoop.FUNK_PATTERN:
		parts[n.part] = true
	var want: Dictionary = {}
	for p: String in FunkLoop.LOOP_PARTS:
		want[p] = true
	# (A Set's toEqual: the same members, in any order.)
	var got_keys: Array = parts.keys()
	got_keys.sort()
	var want_keys: Array = want.keys()
	want_keys.sort()
	check_eq(got_keys, want_keys, "the pattern's parts are LOOP_PARTS")
	var expected: Array[String] = ["radiator"]
	expected.append_array(CampaignBand.BAND_IDS)
	check_eq(FunkLoop.LOOP_PARTS, expected)
	var beat: int = 0
	while beat < int(Config.STORY.BAND.STEPS):
		var some: bool = false
		for n: FunkLoop.LoopNote in FunkLoop.FUNK_PATTERN:
			if n.part == "radiator" and n.step == beat:
				some = true
		check(some, "the radiator on step %d" % beat)
		beat += FunkLoop.STEPS_PER_BEAT
	for n: FunkLoop.LoopNote in FunkLoop.FUNK_PATTERN:
		check(n.step < Config.STORY.BAND.STEPS, "step %d < STEPS" % n.step)


func test_gives_each_part_room_no_instrument_shares_a_sixteenth_with_another_instrument() -> void:
	var by_step: Dictionary = {}
	for n: FunkLoop.LoopNote in FunkLoop.FUNK_PATTERN:
		if n.part != "radiator":
			var list: Array = by_step.get(n.step, [])
			by_step[n.step] = list + [n.part]
	for step: int in by_step:
		# The bucket (the kick) may meet the pot? No: they alternate. Only one instrument per sixteenth.
		var parts: Array = by_step[step]
		check_eq(parts.size(), 1, "step %d: %s" % [step, ", ".join(PackedStringArray(parts))])


func test_hands_out_every_note_once_in_time_order_across_loops() -> void:
	var l: FunkLoop = _loop()
	var seen: Array[FunkLoop.DueNote] = []
	seen.append_array(l.due(l.length * 0.37))
	seen.append_array(l.due(l.length))
	seen.append_array(l.due(l.length * 2))
	check_eq(seen.size(), FunkLoop.FUNK_PATTERN.size() * 2)
	for k: int in range(1, seen.size()):
		check(seen[k].time >= seen[k - 1].time, "note %d in time order" % k)
	check_eq(l.due(l.length * 2).size(), 0, "nothing more up to the same time")
	check_bits(seen[0].time, 0.0)


func test_drops_a_part_out_and_brings_it_back_on_the_next_beat_not_before() -> void:
	var l: FunkLoop = _loop()
	var beat: float = l.step_seconds * FunkLoop.STEPS_PER_BEAT
	l.due(beat * 0.5)
	l.toggle("campaign-pot")
	check_eq(l.is_asked("campaign-pot"), true)
	check_eq(l.is_on("campaign-pot"), true)
	# The pot plays on beat 2 (step 4) normally; dropped at beat 1, it is silent there.
	var next: Array[FunkLoop.DueNote] = l.due(beat * 2.5)
	check_eq(l.is_on("campaign-pot"), false)
	check_eq(l.is_asked("campaign-pot"), false)
	check_eq(next.any(func(n: FunkLoop.DueNote) -> bool: return n.part == "campaign-pot"), false)
	check_eq(next.any(func(n: FunkLoop.DueNote) -> bool: return n.part == "radiator"), true)
	# Back in: from the next beat on.
	l.toggle("campaign-pot")
	var after: Array[FunkLoop.DueNote] = l.due(l.length)
	check_eq(after.any(func(n: FunkLoop.DueNote) -> bool: return n.part == "campaign-pot"), true)
	var pots: Array[FunkLoop.DueNote] = after.filter(func(n: FunkLoop.DueNote) -> bool: return n.part == "campaign-pot")
	check_eq(pots.all(func(n: FunkLoop.DueNote) -> bool: return n.time >= beat * 3), true)


func test_asked_twice_before_the_beat_nothing_changes() -> void:
	var l: FunkLoop = _loop()
	l.toggle("mail-rings")
	l.toggle("mail-rings")
	l.due(l.length)
	check_eq(l.is_on("mail-rings"), true)


## A baked WAV's samples (16-bit PCM, mono) as the TS's floats (s16 / 32767, as bake_sounds.gd wrote them).
static func _samples(path: String) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	var stream: AudioStreamWAV = load(path) as AudioStreamWAV if ResourceLoader.exists(path) else null
	if stream == null:
		return out
	var data: PackedByteArray = stream.data
	out.resize(data.size() >> 1)
	for k: int in out.size():
		out[k] = float(data.decode_s16(k * 2)) / 32767.0
	return out


func test_every_band_sound_is_short_bounded_and_audible_each_part_has_its_own_sound() -> void:
	# The TS renders each sound (a DerivedSound's fallback) with renderSound at 22,050 Hz; Godot plays the WAV
	# bake_sounds.gd rendered from it (the fallback: <name>_fallback.wav).
	var checked: int = 0
	for sound_name: String in BandSounds.BAND_SOUNDS:
		var def: Variant = BandSounds.BAND_SOUNDS[sound_name]
		var derived: bool = BandSounds.is_derived(def)
		var sound: Variant = (def as Dictionary)["fallback"] if derived else def
		var path: String = AudioEngine.BAKED + sound_name + ("_fallback" if derived else "") + ".wav"
		var data: PackedFloat32Array = _samples(path)
		check(data.size() > 0, "%s: baked (npm run godot:sounds)" % path)
		var peak: float = 0.0
		for v: float in data:
			check(is_finite(v), sound_name)
			peak = JsMath.max(peak, absf(v))
		check(peak > 0.05, "%s: peak %s > 0.05" % [sound_name, String.num(peak, 4)])
		check(Synth.sound_duration(sound) < 0.9, "%s: shorter than 0.9 s" % sound_name)
		# (The WAV holds render_sound's samples: ceil(duration * rate) + 1.)
		check(float(data.size()) / 22050.0 < 0.9 + 1.0 / 22050.0, "%s: the WAV under 0.9 s" % sound_name)
		checked += 1
	check_eq(checked, 7, "the six instruments and the radiator")
	var names: Dictionary = {}
	for part: String in BandSounds.BAND_SOUND:
		names[BandSounds.BAND_SOUND[part]] = true
	check_eq(names.size(), FunkLoop.LOOP_PARTS.size())


func test_the_bucket_keeps_the_first_woof_only_lower_hollow_and_bounded() -> void:
	var rate: float = 8000
	var two: PackedFloat32Array = PackedFloat32Array()
	two.resize(int(rate))
	# Two woofs: 0.1-0.25 s and 0.5-0.65 s.
	for k: int in two.size():
		var t: float = k / rate
		if (t > 0.1 and t < 0.25) or (t > 0.5 and t < 0.65):
			two[k] = JsMath.sin(t * 2 * PI * 300) * 0.8
	var woof: PackedFloat32Array = BandSounds.first_woof(two, rate)
	check(woof.size() / rate > 0.15, "the first woof is longer than 0.15 s")
	check(woof.size() / rate < 0.3, "and shorter than 0.3 s")
	var out: PackedFloat32Array = BandSounds.bucket_bark(two, rate)
	check(out.size() / rate > woof.size() / rate, "the bucket rings on")
	check(out.size() / rate < 0.7, "under 0.7 s")
	var peak: float = 0.0
	for v: float in out:
		check(is_finite(v), "finite")
		peak = JsMath.max(peak, absf(v))
	# toBeCloseTo(0.9, 3): within 0.0005.
	check_abs(peak, 0.9, 0.0005, "peak 0.9")
	var silence: PackedFloat32Array = PackedFloat32Array()
	silence.resize(100)
	check_eq(BandSounds.first_woof(silence, rate).size(), 0)


# --- keyboard focus on the band page ----------------------------------------------------------------------------------

## Two columns of three pads, then a wide row of two buttons.
static func _rects() -> Array[BandFocus.FocusRect]:
	var out: Array[BandFocus.FocusRect] = []
	for r: Array in [[0, 0, 40, 30], [50, 0, 40, 30], [0, 40, 40, 30], [50, 40, 40, 30], [0, 80, 40, 30], [50, 80, 40, 30],
			[0, 120, 30, 14], [60, 120, 30, 14]]:
		out.append(BandFocus.FocusRect.new(r[0], r[1], r[2], r[3]))
	return out


func test_moves_by_direction_and_stays_at_the_edges() -> void:
	var rects: Array[BandFocus.FocusRect] = _rects()
	check_eq(BandFocus.next_focus(rects, 0, "right"), 1)
	check_eq(BandFocus.next_focus(rects, 1, "down"), 3)
	check_eq(BandFocus.next_focus(rects, 3, "left"), 2)
	check_eq(BandFocus.next_focus(rects, 5, "down"), 7)
	check_eq(BandFocus.next_focus(rects, 4, "down"), 6)
	check_eq(BandFocus.next_focus(rects, 6, "up"), 4)
	check_eq(BandFocus.next_focus(rects, 0, "up"), 0)
	check_eq(BandFocus.next_focus(rects, 1, "right"), 1)


func test_every_item_can_be_reached_from_the_first() -> void:
	var rects: Array[BandFocus.FocusRect] = _rects()
	var seen: Dictionary = {0: true}
	var queue: Array[int] = [0]
	while queue.size():
		var i: int = queue.pop_front()
		for d: String in ["up", "down", "left", "right"]:
			var j: int = BandFocus.next_focus(rects, i, d)
			if not seen.has(j):
				seen[j] = true
				queue.push_back(j)
	check_eq(seen.size(), rects.size())


# --- Godot: the fixtures ----------------------------------------------------------------------------------------------

## A note as the dump writes it: [part, step, rate | null, volume | null].
static func _note(n: FunkLoop.LoopNote) -> Array:
	return [n.part, n.step, n.rate, n.volume]


## Where `got` and `want` first differ ("" when they agree): Arrays item by item, numbers by their bits (any NaN equals
## any NaN), the rest exactly.
static func _diff(got: Variant, want: Variant, path: String) -> String:
	var gt: int = typeof(got)
	var wt: int = typeof(want)
	if (gt == TYPE_FLOAT or gt == TYPE_INT) and (wt == TYPE_FLOAT or wt == TYPE_INT):
		var a: float = float(got)
		var b: float = float(want)
		if (is_nan(a) and is_nan(b)) or JsNumber.raw(a) == JsNumber.raw(b):
			return ""
		return "%s: %s, want %s" % [path, JsNumber.to_str(a), JsNumber.to_str(b)]
	if gt == TYPE_ARRAY and wt == TYPE_ARRAY:
		var ga: Array = got
		var wa: Array = want
		if ga.size() != wa.size():
			return "%s: %d items, want %d (%s, want %s)" % [path, ga.size(), wa.size(), str(ga), str(wa)]
		for k: int in ga.size():
			var d: String = _diff(ga[k], wa[k], "%s[%d]" % [path, k])
			if d != "":
				return d
		return ""
	if gt != wt or got != want:
		return "%s: %s, want %s" % [path, str(got), str(want)]
	return ""


func test_the_pattern_and_the_parts_are_the_ts() -> void:
	var f: Dictionary = Fixtures.load("band/funk/pattern")
	check_eq(_diff(Array(FunkLoop.LOOP_PARTS), f["parts"], "LOOP_PARTS"), "")
	check_eq(FunkLoop.STEPS_PER_BEAT, int(f["stepsPerBeat"]), "STEPS_PER_BEAT")
	var pattern: Array = []
	for n: FunkLoop.LoopNote in FunkLoop.FUNK_PATTERN:
		pattern.append(_note(n))
	check_eq(_diff(pattern, f["pattern"], "FUNK_PATTERN"), "")
	check_eq(_diff(Array(CampaignBand.BAND_IDS), f["bandIds"], "BAND_IDS"), "")


## The dump's PARTS: LOOP_PARTS and one no loop knows.
static func _parts() -> Array[String]:
	var out: Array[String] = FunkLoop.LOOP_PARTS.duplicate()
	out.append("drum")
	return out


func test_the_loop_hands_out_the_notes_the_ts_hands_out() -> void:
	var cases: Array = Fixtures.load("band/funk/loops")
	check_eq(cases.size(), 7, "seven loops")
	var parts: Array[String] = _parts()
	var notes: int = 0
	var toggles: int = 0
	for c: Dictionary in cases:
		var pattern: Variant = null
		if c["pattern"] != null:
			var list: Array = []
			for p: Array in c["pattern"]:
				list.append(FunkLoop.LoopNote.new(str(p[0]), int(p[1]), p[2], p[3]))
			pattern = list
		var l: FunkLoop = FunkLoop.from_bpm(Fixtures.num(c["bpm"]), int(c["steps"]), pattern)
		check_bits(l.step_seconds, Fixtures.num(c["stepSeconds"]), "%s: stepSeconds" % c["name"])
		check_bits(l.length, Fixtures.num(c["length"]), "%s: length" % c["name"])
		var ops: Array = c["ops"]
		var outs: Array = c["out"]
		for k: int in ops.size():
			var op: Array = ops[k]
			var got: Variant = null
			match str(op[0]):
				"due":
					var due: Array = []
					for n: FunkLoop.DueNote in l.due(Fixtures.num(op[1])):
						due.append(_note(n) + [n.time, n.index])
						notes += 1
					got = due
				"toggle":
					l.toggle(str(op[1]))
					toggles += 1
				"beat":
					got = l.beat_at(Fixtures.num(op[1]))
			var on: String = ""
			var asked: String = ""
			for p: String in parts:
				on += "1" if l.is_on(p) else "0"
				asked += "1" if l.is_asked(p) else "0"
			var d: String = _diff([got, on, asked], outs[k], "%s, op %d %s" % [c["name"], k, str(op)])
			if d != "":
				check(false, d)
				break
	check(notes >= 80, "only %d notes" % notes)
	check(toggles >= 30, "only %d toggles" % toggles)
