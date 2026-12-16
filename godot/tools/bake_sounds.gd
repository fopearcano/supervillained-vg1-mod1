extends SceneTree
## npm run godot:sounds          the synthesized sounds baked into godot/art-baked/audio/<name>.wav
## npm run godot:sounds:check    the same rendered in memory and compared with what is committed (exit 1 if stale)
##   godot --headless --path godot -s res://tools/bake_sounds.gd [-- --check]   (after an import: the class_name cache)
##
## docs/godot-port/phases/03-assets-audio.md, step E. The TS synthesizes its sounds at run time (src/core/audio/
## synth.ts); the port renders them once, with the port of that synthesizer (godot/src/core/audio/synth.gd, checked
## sample by sample against the TS's renders by test_synth.gd), into 16-bit mono PCM WAVs that AudioEngine plays:
## - every sound of Patches.SOUNDS, BeatSounds.BEAT_SOUNDS and BandSounds.BAND_SOUNDS, at 22,050 Hz (engine.ts's
##   SFX_RATE), as <name>.wav;
## - the medieval loop (MedievalMusic, engine.ts's MUSIC_RATE: 22,050 Hz) as medieval.wav;
## - the band's bucket (a DerivedSound: made from a recorded sound once that is decoded): its recording
##   (assets/sounds/<file of Files.SOUND_FILES[from]>) decoded by ffmpeg, channel 0 (the TS's getChannelData(0)), at
##   48,000 Hz (the AudioContext's rate on the phones the game ships to: the TS runs the DSP at the context's rate,
##   which sets its filters' and echoes' timing), its leading silence skipped as engine.ts skips it, then `make`
##   (BandSounds.bucket_bark): <name>.wav at 48,000 Hz; and its stand-in (`fallback`, played while the file is not
##   decoded) as <name>_fallback.wav.
## A sample is written as round(clamp(x, -1, 1) * 32767). The bytes are deterministic; a file is rewritten only when
## it is stale: its header or length differs, or a sample by more than TOLERANCE steps (the platform's pow, sin and
## tanh, and another ffmpeg, may move a value across a rounding step). `--check` lists the stale files (and any other
## file in the folder but a made WAV's .import, which Godot writes and which is committed beside it) and exits 1.
## A new WAV gets an .import asking for no compression (compress/mode=0: the PCM as baked; Godot's default is QOA),
## which the next import (npm run godot:prepare) completes. The bucket needs ffmpeg on the PATH; `--check` without it
## leaves the committed bucket unchecked (and says so) rather than failing.

const OUT: String = "res://art-baked/audio/"
const RATE: float = 22050.0
const DECODE_RATE: float = 48000.0
const TOLERANCE: int = 1
const IMPORT: String = "[remap]\n\nimporter=\"wav\"\ntype=\"AudioStreamWAV\"\n\n[params]\n\ncompress/mode=0\n"


func _init() -> void:
	quit(2)
	var check: bool = OS.get_cmdline_user_args().has("--check")
	var made: Dictionary = {}
	var errors: Array[String] = []
	for sound_name: String in Patches.SOUNDS:
		made[sound_name + ".wav"] = _wav(Synth.render_sound(Patches.SOUNDS[sound_name], RATE), RATE)
	for sound_name: String in BeatSounds.BEAT_SOUNDS:
		made[sound_name + ".wav"] = _wav(Synth.render_sound(BeatSounds.BEAT_SOUNDS[sound_name], RATE), RATE)
	for sound_name: String in BandSounds.BAND_SOUNDS:
		var def: Variant = BandSounds.BAND_SOUNDS[sound_name]
		if BandSounds.is_derived(def):
			var derived: Dictionary = def
			made[sound_name + "_fallback.wav"] = _wav(Synth.render_sound(derived["fallback"], RATE), RATE)
			if check and OS.execute("ffmpeg", ["-version"], [], false) != 0 and FileAccess.file_exists(OUT + sound_name + ".wav"):
				# No ffmpeg here (scripts/godot/setup.sh does not install it): the committed file is taken as it is.
				print("bake_sounds --check: no ffmpeg: %s.wav not checked" % sound_name)
				made[sound_name + ".wav"] = FileAccess.get_file_as_bytes(OUT + sound_name + ".wav")
				continue
			var data: Variant = _decode(Files.SOUND_FILES[derived["from"]])
			if data == null:
				errors.append("%s: the recording could not be decoded (is ffmpeg installed?)" % sound_name)
				continue
			var decoded: PackedFloat32Array = data
			var first: int = -1
			for i: int in decoded.size():
				if absf(decoded[i]) > Config.AUDIO.TRIM_LEVEL:
					first = i
					break
			var offset: float = AudioEngine.leading_silence(first, DECODE_RATE)
			var make: Callable = derived["make"]
			var out: PackedFloat32Array = make.call(decoded.slice(floori(offset * DECODE_RATE)), DECODE_RATE)
			print("bake_sounds: %s from %s: %d samples at %d Hz, the first loud one %d (the TS's measure in Chromium: %d)" % [
				sound_name, derived["from"], decoded.size(), int(DECODE_RATE), first, int(Files.FIRST_LOUD.get(derived["from"], -1))])
			made[sound_name + ".wav"] = _wav(out, DECODE_RATE)
		else:
			made[sound_name + ".wav"] = _wav(Synth.render_sound(def, RATE), RATE)
	made["medieval.wav"] = _wav(MedievalMusic.render_medieval_music(RATE), RATE)

	var stale: Array[String] = []
	for file: String in made:
		var why: String = _stale(OUT + file, made[file])
		if why != "":
			stale.append("%s (%s)" % [file, why])
			if not check:
				_write(OUT + file, made[file])
		if not check and not FileAccess.file_exists(OUT + file + ".import"):
			var f: FileAccess = FileAccess.open(OUT + file + ".import", FileAccess.WRITE)
			f.store_string(IMPORT)
			f.close()
	if DirAccess.dir_exists_absolute(OUT):
		for file: String in DirAccess.get_files_at(OUT):
			if made.has(file) or (file.ends_with(".wav.import") and made.has(file.trim_suffix(".import"))):
				continue
			stale.append("%s (no sound makes it)" % file)
			if not check:
				DirAccess.remove_absolute(OUT + file)
	for e: String in errors:
		printerr("bake_sounds: " + e)
	if check:
		if stale.is_empty():
			print("bake_sounds --check: %d sounds up to date" % made.size())
		else:
			printerr("bake_sounds --check: stale (run npm run godot:sounds):\n  " + "\n  ".join(stale))
	else:
		print("bake_sounds: %d sounds, %d written or removed%s" % [made.size(), stale.size(), (":\n  " + "\n  ".join(stale)) if not stale.is_empty() else ""])
	quit(1 if not errors.is_empty() or (check and not stale.is_empty()) else 0)


## 16-bit mono PCM WAV bytes of `samples` at `rate` (at least one sample: the TS makes a buffer of max(1, length)).
static func _wav(samples: PackedFloat32Array, rate: float) -> PackedByteArray:
	var n: int = maxi(1, samples.size())
	var out: PackedByteArray = PackedByteArray()
	out.resize(44 + n * 2)
	out.encode_u32(0, 0x46464952) # "RIFF"
	out.encode_u32(4, 36 + n * 2)
	out.encode_u32(8, 0x45564157) # "WAVE"
	out.encode_u32(12, 0x20746d66) # "fmt "
	out.encode_u32(16, 16)
	out.encode_u16(20, 1) # PCM
	out.encode_u16(22, 1) # mono
	out.encode_u32(24, int(rate))
	out.encode_u32(28, int(rate) * 2)
	out.encode_u16(32, 2)
	out.encode_u16(34, 16)
	out.encode_u32(36, 0x61746164) # "data"
	out.encode_u32(40, n * 2)
	for k: int in samples.size():
		out.encode_s16(44 + k * 2, _pcm(samples[k]))
	return out


static func _pcm(x: float) -> int:
	if is_nan(x):
		return 0
	return int(JsMath.round(clampf(x, -1.0, 1.0) * 32767.0))


## Why the file at `path` is stale against `want` ("" when it is up to date).
static func _stale(path: String, want: PackedByteArray) -> String:
	if not FileAccess.file_exists(path):
		return "missing"
	var have: PackedByteArray = FileAccess.get_file_as_bytes(path)
	if have == want:
		return ""
	if have.size() != want.size():
		return "%d bytes, %d made" % [have.size(), want.size()]
	if have.slice(0, 44) != want.slice(0, 44):
		return "its header differs"
	var worst: int = 0
	for k: int in range(44, want.size(), 2):
		worst = maxi(worst, absi(have.decode_s16(k) - want.decode_s16(k)))
	return "" if worst <= TOLERANCE else "a sample differs by %d" % worst


static func _write(path: String, bytes: PackedByteArray) -> void:
	DirAccess.make_dir_recursive_absolute(path.get_base_dir())
	var f: FileAccess = FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(bytes)
	f.close()


## A recorded sound (its res:// path under art/sounds/) decoded from the repository's assets/sounds/ by ffmpeg: channel
## 0 at DECODE_RATE as float32, or null.
static func _decode(res_path: String) -> Variant:
	var root: String = ProjectSettings.globalize_path("res://").path_join("..").simplify_path()
	var source: String = root.path_join("assets/sounds").path_join(res_path.get_file())
	var tmp: String = root.path_join("build/bake_sounds_%s.f32" % res_path.get_file().get_basename())
	DirAccess.make_dir_recursive_absolute(tmp.get_base_dir())
	var output: Array = []
	var code: int = OS.execute("ffmpeg", ["-nostdin", "-v", "error", "-y", "-i", source, "-af", "pan=mono|c0=c0",
		"-ar", str(int(DECODE_RATE)), "-f", "f32le", "-c:a", "pcm_f32le", tmp], output, true)
	if code != 0 or not FileAccess.file_exists(tmp):
		printerr("bake_sounds: ffmpeg failed (exit %d) on %s: %s" % [code, source, "".join(output)])
		return null
	var data: PackedFloat32Array = FileAccess.get_file_as_bytes(tmp).to_float32_array()
	DirAccess.remove_absolute(tmp)
	return data
