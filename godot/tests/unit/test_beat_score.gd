extends TestCase
## Port of tests/beatScore.test.ts (BeatScore: godot/src/systems/story/beat_score.gd; the beat games' sounds: godot/src/
## core/audio/beat_sounds.gd), each it() as a test_* method. The sounds' it()s read the sounds as Godot plays them too:
## the WAVs godot/tools/bake_sounds.gd baked from Synth (godot/art-baked/audio/, 16-bit at 22,050 Hz), where the TS reads
## the synth's definitions (`soundDuration`, checked here as well with Synth.sound_duration).
## Then the fixture checks (scripts/godot/dump/minigame_rules.dump.ts, area minigame_rules): `beat_score/scores`
## (VENI_CREATOR and ROWING_CALL note by note, exactly), `beat_score/due` (notesDue over every game's steps at each
## difficulty's tempo, over the TS test's step sizes, and over queries on, just off and between the notes: the notes'
## indices, exactly) and `beat_score/pitch` (pitchRate within check_near: `2 **` is transcendental).

const DT: float = 1.0 / 60.0


static func _beats() -> float:
	return Config.STORY.PARADE.BEATS


static func _sorted_by_beat(score: Array[BeatScore.ScoreNote]) -> bool:
	for k: int in range(1, score.size()):
		if not (score[k - 1].at <= score[k].at):
			return false
	return true


static func _of(score: Array[BeatScore.ScoreNote], voice: String) -> Array[BeatScore.ScoreNote]:
	var out: Array[BeatScore.ScoreNote] = []
	for n: BeatScore.ScoreNote in score:
		if n.voice == voice:
			out.append(n)
	return out


static func _is_integer(x: float) -> bool:
	return is_finite(x) and floorf(x) == x


# --- describe('the beat games: the scores (systems/story/beatScore.ts)') -----------------------------------------------

func test_4_1_veni_creator_the_plainchant_in_mode_8_sung_from_just_before_the_first_beat_to_its_final_g_on_the_last() -> void:
	var V: Array[BeatScore.ScoreNote] = BeatScore.VENI_CREATOR
	check(_sorted_by_beat(V), "sorted by beat")
	var chant: Array[BeatScore.ScoreNote] = _of(V, "chant")
	# Lines 1, 2 and 4 of the first strophe: 10 + 9 + 12 notes, the neumes split.
	check_eq(chant.size(), 31)
	check_bits(chant[0].at, -0.5)
	var last: BeatScore.ScoreNote = chant[chant.size() - 1]
	check_eq([last.at, last.voice, last.pitch, last.volume], [_beats() - 1.0, "chant", 0.0, 1.0])
	# Mode 8's range here, F to E (semitones from G).
	for n: BeatScore.ScoreNote in chant:
		check([-2.0, 0.0, 2.0, 4.0, 5.0, 7.0, 9.0].has(n.pitch), "pitch %s" % n.pitch)
	# The strong syllables full on the beats, the rest a little softer between.
	for n: BeatScore.ScoreNote in chant:
		check_bits(n.volume, 1.0 if _is_integer(n.at) else 0.8, "at %s" % n.at)
	# A syllable on every beat the player strikes.
	for k: int in int(_beats()):
		check(chant.any(func(n: BeatScore.ScoreNote) -> bool: return n.at == k), "beat %d" % k)
	# The first line, as the Liber Usualis has it: G A G-F G A-G C D C.
	var first: Array = []
	for n: BeatScore.ScoreNote in chant.slice(0, 10):
		first.append(n.pitch)
	check_eq(first, [0.0, 2.0, 0.0, -2.0, 0.0, 2.0, 0.0, 5.0, 7.0, 5.0])
	var drones: Array = []
	for n: BeatScore.ScoreNote in _of(V, "drone"):
		drones.append(n.at)
	check_eq(drones, [-2.0, 2.0, 6.0, 10.0])
	check(V.all(func(n: BeatScore.ScoreNote) -> bool: return n.voice == "chant" or n.voice == "drone"), "chant and drone only")


func test_4_3_the_rowing_the_horn_on_the_count_in_the_drum_on_it_and_on_every_beat() -> void:
	var R: Array[BeatScore.ScoreNote] = BeatScore.ROWING_CALL
	check(_sorted_by_beat(R), "sorted by beat")
	var calls: Array = []
	for n: BeatScore.ScoreNote in _of(R, "call"):
		calls.append([n.at, n.pitch])
	check_eq(calls, [[-2.0, 0.0], [-1.0, -7.0]])
	var drums: Array = []
	for n: BeatScore.ScoreNote in _of(R, "drum"):
		drums.append(n.at)
	var want: Array = [-2.0, -1.0]
	for k: int in int(_beats()):
		want.append(float(k))
	check_eq(drums, want)
	# Heavier on the first of each four.
	var heavy: Array = []
	for n: BeatScore.ScoreNote in _of(R, "drum"):
		if n.volume == 1.0:
			heavy.append(n.at)
	check_eq(heavy, [0.0, 4.0, 8.0])


func test_keeps_every_note_inside_the_game_from_the_count_in_s_first_click_to_the_last_beat() -> void:
	for score: Array[BeatScore.ScoreNote] in [BeatScore.VENI_CREATOR, BeatScore.ROWING_CALL]:
		for n: BeatScore.ScoreNote in score:
			check(n.at >= -Config.STORY.RHYTHM.COUNT_IN, "at %s" % n.at)
			check(n.at <= _beats() - 1.0, "at %s" % n.at)
			check(n.volume > 0.0, "volume %s" % n.volume)
			check(n.volume <= 1.0, "volume %s" % n.volume)
	check_eq(Config.STORY.ROWING.BEATS, _beats())


func test_gives_each_note_once_in_the_step_its_beat_position_reaches_half_open_windows_however_the_steps_fall() -> void:
	var COUNT_IN: float = Config.STORY.RHYTHM.COUNT_IN
	for score: Array[BeatScore.ScoreNote] in [BeatScore.VENI_CREATOR, BeatScore.ROWING_CALL]:
		for step: float in [1.0 / 50.0, 1.0 / 7.0, 0.25, 1.0]:
			var heard: Array[BeatScore.ScoreNote] = []
			var prev: float = -COUNT_IN - 1.0
			var now: float = prev + step
			while prev < _beats():
				heard.append_array(BeatScore.notes_due(score, prev, now))
				prev = now
				now += step
			# (toEqual([...score]): the same notes, in the same order.)
			check_eq(heard.size(), score.size(), "step %s" % step)
			var same: bool = heard.size() == score.size()
			for k: int in mini(heard.size(), score.size()):
				same = same and is_same(heard[k], score[k])
			check(same, "step %s: every note once, in order" % step)
	# Exactly on a note: it is due in the window that ends there, not the next.
	var on: Array = []
	for n: BeatScore.ScoreNote in BeatScore.notes_due(BeatScore.ROWING_CALL, -0.5, 0.0):
		on.append(n.at)
	check_eq(on, [0.0])
	check_eq(BeatScore.notes_due(BeatScore.ROWING_CALL, 0.0, 0.5).size(), 0)


func test_moves_a_sound_by_semitones() -> void:
	check_bits(BeatScore.pitch_rate(0.0), 1.0)
	check_bits(BeatScore.pitch_rate(12.0), 2.0)
	check_bits(BeatScore.pitch_rate(-12.0), 0.5)
	# toBeCloseTo(1.4983, 4): within 0.00005.
	check_abs(BeatScore.pitch_rate(7.0), 1.4983, 0.00005)


# --- describe('the beat games: their sounds (core/audio/beatSounds.ts)') -----------------------------------------------

## A baked WAV's sample count (16-bit PCM, mono), -1 when it is missing.
static func _wav_samples(sound_name: String) -> int:
	var path: String = AudioEngine.BAKED + sound_name + ".wav"
	if not ResourceLoader.exists(path):
		return -1
	var stream: AudioStreamWAV = load(path) as AudioStreamWAV
	return -1 if stream == null else stream.data.size() >> 1


func test_has_a_sound_for_every_voice_of_a_score() -> void:
	for score: Array[BeatScore.ScoreNote] in [BeatScore.VENI_CREATOR, BeatScore.ROWING_CALL]:
		for n: BeatScore.ScoreNote in score:
			var sound: Variant = BeatSounds.BEAT_VOICE_SOUND.get(n.voice)
			check(sound != null and BeatSounds.BEAT_SOUNDS.has(sound), "%s: a sound" % n.voice)
			# (Godot: and its WAV, baked by npm run godot:sounds.)
			check(sound != null and _wav_samples(sound) > 0, "%s: baked" % n.voice)


func test_lets_a_drone_die_away_before_the_next_four_beats_later_at_the_fastest_tempo() -> void:
	var fastest: float = -INF
	for bpm: float in [Config.STORY.PARADE.BPM, Config.STORY.ROWING.BPM]:
		for d: String in Config.DIFFICULTIES:
			fastest = JsMath.max(fastest, bpm * float(Config.DIFFICULTY.LEVELS[d]["RHYTHM_TEMPO"]))
	var room: float = (4.0 * 60.0) / fastest
	check(Synth.sound_duration(BeatSounds.BEAT_SOUNDS["beatDrone"]) < room, "the drone's duration under %s s" % room)
	# (Godot: the WAV holds render_sound's samples, ceil(duration * rate) + 1.)
	var samples: int = _wav_samples("beatDrone")
	check(samples > 0 and float(samples) / 22050.0 < room + 1.0 / 22050.0, "the drone's WAV under %s s" % room)


func test_keeps_the_closest_chant_notes_apart_enough_for_the_engine_to_play_both_they_bypass_its_throttle() -> void:
	var chant: Array[BeatScore.ScoreNote] = _of(BeatScore.VENI_CREATOR, "chant")
	var closest: float = INF
	for k: int in range(1, chant.size()):
		closest = JsMath.min(closest, chant[k].at - chant[k - 1].at)
	# toBeCloseTo(1 / 6, 9): within 5e-10.
	check_abs(closest, 1.0 / 6.0, 5e-10)


# --- Godot: the fixtures ----------------------------------------------------------------------------------------------

static func _score(key: String) -> Array[BeatScore.ScoreNote]:
	return BeatScore.VENI_CREATOR if key == "veni" else BeatScore.ROWING_CALL


static func _level(key: String) -> Dictionary:
	if key == "parade":
		return {"beats": Config.STORY.PARADE.BEATS, "bpm": Config.STORY.PARADE.BPM, "need": Config.STORY.PARADE.NEED}
	return {"beats": Config.STORY.ROWING.BEATS, "bpm": Config.STORY.ROWING.BPM, "need": Config.STORY.ROWING.NEED}


static func _indices(score: Array[BeatScore.ScoreNote], notes: Array[BeatScore.ScoreNote]) -> Array:
	var out: Array = []
	for n: BeatScore.ScoreNote in notes:
		out.append(float(score.find(n)))
	return out


func test_the_scores_are_the_ts_note_by_note() -> void:
	var f: Dictionary = Fixtures.load("minigame_rules/beat_score/scores")
	for key: String in ["veni", "rowing"]:
		var want: Array = f[key]
		var score: Array[BeatScore.ScoreNote] = _score(key)
		check_eq(score.size(), want.size(), key)
		for k: int in mini(score.size(), want.size()):
			var n: BeatScore.ScoreNote = score[k]
			var w: Array = want[k]
			check_bits(n.at, w[0], "%s %d: at" % [key, k])
			check_eq(n.voice, w[1], "%s %d: voice" % [key, k])
			check_bits(n.pitch, w[2], "%s %d: pitch" % [key, k])
			check_bits(n.volume, w[3], "%s %d: volume" % [key, k])


func test_the_notes_due_are_the_ts() -> void:
	var f: Dictionary = Fixtures.load("minigame_rules/beat_score/due")
	# Every game's steps at each difficulty (as RhythmGame.update asks: the beat position before and after the step).
	var games: Array = f["games"]
	check_eq(games.size(), 2 * 2 * 3, "games")
	for g: Array in games:
		var score: Array[BeatScore.ScoreNote] = _score(g[0])
		var D: Dictionary = Config.DIFFICULTY.LEVELS[g[2]]
		var cfg: RhythmRules.RhythmConfig = RhythmRules.rhythm_config(_level(g[1]), RhythmRules.tuned(), D["RHYTHM_WINDOW"],
			D["RHYTHM_TEMPO"])
		var s: RhythmRules.RhythmState = RhythmRules.new_rhythm(cfg)
		var interval: float = RhythmRules.beat_interval(cfg)
		var rows: Array = []
		var n: int = 0
		while not s.ended:
			var from: float = s.time / interval
			RhythmRules.step_rhythm(s, cfg, false, DT)
			n += 1
			var due: Array[BeatScore.ScoreNote] = BeatScore.notes_due(score, from, s.time / interval)
			if due.size() > 0:
				rows.append([float(n), _indices(score, due)])
		check_eq(rows, g[3], "%s %s %s" % [g[0], g[1], g[2]])
	# The TS test's step sizes.
	var COUNT_IN: float = Config.STORY.RHYTHM.COUNT_IN
	for st: Array in f["steps"]:
		var score: Array[BeatScore.ScoreNote] = _score(st[0])
		var step: float = st[1]
		var rows: Array = []
		var prev: float = -COUNT_IN - 1.0
		var k: int = 0
		var now: float = prev + step
		while prev < _beats():
			var due: Array[BeatScore.ScoreNote] = BeatScore.notes_due(score, prev, now)
			if due.size() > 0:
				rows.append([float(k), _indices(score, due)])
			prev = now
			k += 1
			now += step
		check_eq(rows, st[2], "%s step %s" % [st[0], step])
	# On, just off and between the notes.
	var queries: Array = f["queries"]
	check(queries.size() > 100, "%d queries" % queries.size())
	for q: Array in queries:
		var score: Array[BeatScore.ScoreNote] = _score(q[0])
		check_eq(_indices(score, BeatScore.notes_due(score, q[1], q[2])), q[3], "%s (%s, %s]" % [q[0], q[1], q[2]])


func test_the_pitch_rates_are_the_ts() -> void:
	var rows: Array = Fixtures.load("minigame_rules/beat_score/pitch")
	check_eq(rows.size(), 193 + 7)
	for r: Array in rows:
		check_near(BeatScore.pitch_rate(r[0]), r[1], "pitchRate(%s)" % r[0])
