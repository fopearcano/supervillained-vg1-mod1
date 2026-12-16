## Port of src/core/audio/synth.ts
class_name Synth
extends RefCounted
## Tiny sfxr-style synthesizer. Pure functions that render samples into a PackedFloat32Array (the TS Float32Array), so
## the sounds are deterministic, cheap to play (pre-rendered buffers) and unit-testable.
##
## Godot: the port renders nothing at run time; godot/tools/bake_sounds.gd renders every sound with these functions into
## godot/art-baked/audio/<name>.wav once, and AudioEngine plays those files. The TS types are plain data here:
## - `Wave`: a String, 'square' | 'saw' | 'triangle' | 'sine' | 'noise'.
## - `SfxDef`: a Dictionary with the TS keys: wave, duty?, freq, freqEnd?, attack, sustain, decay, punch?, vibratoRate?,
##   vibratoDepth?, arp? (an Array of [time, multiplier]), volume?, lowpass?, crush?. A key left out is the TS's
##   undefined (`_get_or` stands for `??`).
##     duty: square duty cycle 0..1 (default 0.5); freq: start frequency (Hz); freqEnd: end frequency (Hz): exponential
##     slide over the whole sound; punch: extra loudness during sustain (0..1); vibratoDepth: vibrato depth as a
##     fraction of the frequency; arp: frequency multipliers applied from a given time on: [time, multiplier];
##     lowpass: one-pole low-pass amount 0..1 (1 = off); crush: sample-and-hold factor for a crunchy, lo-fi sound
##     (1 = off).
## - `SfxPart`: a Dictionary {at, def}.
## - `Sound`: an SfxDef (a Dictionary) or an Array of SfxParts.


## Deterministic PRNG for noise (so renders are reproducible): xorshift32 with JS's 32-bit operators. The TS closure
## keeps `s` in its scope; GDScript lambdas capture by value (godot/CLAUDE.md, rule 7), so the state is this object.
class NoiseGen:
	var s: int

	func _init(seed_value: float) -> void:
		s = JsMath.u32(seed_value)
		if s == 0:
			s = 1

	func next() -> float:
		s = JsMath.i32(s ^ JsMath.shl(s, 13))
		s = JsMath.i32(s ^ JsMath.ushr(s, 17))
		s = JsMath.i32(s ^ JsMath.shl(s, 5))
		return (float(JsMath.u32(s)) / 4294967296.0) * 2.0 - 1.0


## The TS's `def.key ?? fallback`: the value, or `fallback` when the key is missing or null.
static func _get_or(def: Dictionary, key: String, fallback: Variant) -> Variant:
	var v: Variant = def.get(key)
	return fallback if v == null else v


static func sound_duration(sound: Variant) -> float:
	if sound is Array:
		var longest: float = 0.0
		for p: Dictionary in sound:
			var def: Dictionary = p["def"]
			longest = JsMath.max(longest, float(p["at"]) + float(def["attack"]) + float(def["sustain"]) + float(def["decay"]))
		return longest
	var one: Dictionary = sound
	return float(one["attack"]) + float(one["sustain"]) + float(one["decay"])


## Renders one voice, mixing into `out` starting at sample `offset`.
static func render_voice(def: Dictionary, sample_rate: float, out: PackedFloat32Array, offset: int = 0, seed_value: int = 1) -> void:
	var attack: float = def["attack"]
	var sustain: float = def["sustain"]
	var decay: float = def["decay"]
	var total: float = attack + sustain + decay
	var n: int = floori(total * sample_rate)
	var noise: NoiseGen = NoiseGen.new(seed_value)
	var phase: float = 0.0
	var noise_value: float = noise.next()
	var lp: float = 0.0
	var held: float = 0.0
	var crush: int = int(maxf(1.0, floorf(float(_get_or(def, "crush", 1.0)))))
	var vol: float = _get_or(def, "volume", 0.5)
	var duty: float = _get_or(def, "duty", 0.5)
	var lp_a: float = _get_or(def, "lowpass", 1.0)
	var f0: float = def["freq"]
	var f1: float = _get_or(def, "freqEnd", def["freq"])
	var punch: float = _get_or(def, "punch", 0.0)
	var vibrato_rate: float = _get_or(def, "vibratoRate", 0.0)
	var vibrato_depth: float = _get_or(def, "vibratoDepth", 0.0)
	var arp: Array = _get_or(def, "arp", [])
	var has_arp: bool = def.get("arp") != null
	var wave: String = def["wave"]
	var length: int = out.size()
	var k: int = 0
	while k < n and offset + k < length:
		var t: float = float(k) / sample_rate
		# Envelope
		var env: float
		if t < attack:
			env = t / maxf(1e-6, attack)
		elif t < attack + sustain:
			env = 1.0 + punch * (1.0 - (t - attack) / maxf(1e-6, sustain))
		else:
			env = maxf(0.0, 1.0 - (t - attack - sustain) / maxf(1e-6, decay))
		# Frequency: exponential slide, vibrato, arpeggio
		var f: float = f0 * JsMath.pow(f1 / f0, t / total)
		# (The TS tests `def.vibratoRate && def.vibratoDepth`: 0, NaN and a missing key are false.)
		if _truthy(vibrato_rate) and _truthy(vibrato_depth):
			f *= 1.0 + JsMath.sin(t * vibrato_rate * PI * 2.0) * vibrato_depth
		if has_arp:
			for step: Array in arp:
				if t >= float(step[0]):
					f = f * float(step[1])
		var prev: float = phase
		phase = JsMath.rem(phase + f / sample_rate, 1.0)
		var v: float = 0.0
		match wave:
			"square":
				v = 1.0 if phase < duty else -1.0
			"saw":
				v = phase * 2.0 - 1.0
			"triangle":
				v = phase * 4.0 - 1.0 if phase < 0.5 else 3.0 - phase * 4.0
			"sine":
				v = JsMath.sin(phase * PI * 2.0)
			"noise":
				if phase < prev:
					noise_value = noise.next()
				v = noise_value
		lp += (v - lp) * lp_a
		if k % crush == 0:
			held = lp
		out[offset + k] += held * env * vol
		k += 1


## A JS number's truthiness: false for 0, -0 and NaN.
static func _truthy(x: float) -> bool:
	return x != 0.0 and not is_nan(x)


## Renders a full sound (single voice or several parts) into a new buffer, soft-clipped.
static func render_sound(sound: Variant, sample_rate: float) -> PackedFloat32Array:
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(ceili(sound_duration(sound) * sample_rate) + 1)
	if sound is Array:
		var parts: Array = sound
		for i: int in parts.size():
			var p: Dictionary = parts[i]
			render_voice(p["def"], sample_rate, out, floori(float(p["at"]) * sample_rate), 7 + i)
	else:
		render_voice(sound, sample_rate, out)
	for k: int in out.size():
		out[k] = JsMath.tanh(out[k])
	return out


static var _note: RegEx = RegEx.create_from_string("^([A-G])(#?)(-?[0-9])\\z")
const _SEMIS: Dictionary = {"C": -9, "D": -7, "E": -5, "F": -4, "G": -2, "A": 0, "B": 2}

## Note name (e.g. 'A4', 'C#5') to frequency. A name that is no note logs "bad note <name>" (the TS throws) and gives
## NaN.
static func note_freq(note: String) -> float:
	# (JS's \d is [0-9]; its $ is the very end, PCRE's \z: PCRE's $ also matches before a final line break.)
	var m: RegExMatch = _note.search(note)
	if m == null:
		push_error("bad note %s" % note)
		return NAN
	var n: float = float(_SEMIS[m.get_string(1)]) + (1.0 if m.get_string(2) != "" else 0.0) + (float(m.get_string(3).to_int()) - 4.0) * 12.0
	return 440.0 * JsMath.pow(2.0, n / 12.0)
