## Port of src/core/audio/medievalMusic.ts
class_name MedievalMusic
extends RefCounted
## The synthesized medieval loop (rendered once into a buffer).
##
## Godot: rendered once by godot/tools/bake_sounds.gd into godot/art-baked/audio/medieval.wav (at the TS's MUSIC_RATE,
## 22,050 Hz), which AudioEngine loops.


## Medieval loop for the dream (D dorian): a recorder-like lead over a drone fifth and a tabor.
## Estampie-ish, 6/8 feel, 8 bars.
static func render_medieval_music(sample_rate: float) -> PackedFloat32Array:
	var bpm: float = 104.0
	var beat: float = 60.0 / bpm / 2.0 # eighth notes, 6 per bar
	var bars: int = 8
	var out: PackedFloat32Array = PackedFloat32Array()
	out.resize(ceili(float(bars * 6) * beat * sample_rate))
	var lead: PackedStringArray = [
		"D5 E5 F5 E5 D5 A4",
		"C5 D5 E5 D5 C5 A4",
		"D5 F5 G5 A5 G5 F5",
		"E5 D5 C5 D5 - -",
		"A5 G5 F5 G5 A5 C6",
		"B5 A5 G5 A5 F5 E5",
		"D5 E5 F5 G5 E5 C5",
		"D5 - A4 D5 - -",
	]
	for bar: int in bars:
		var notes: PackedStringArray = lead[bar].split(" ")
		for i: int in notes.size():
			var n: String = notes[i]
			if n == "-":
				continue
			var at: float = float(bar * 6 + i) * beat
			Synth.render_voice(
				{"wave": "triangle", "freq": Synth.note_freq(n), "attack": 0.02, "sustain": beat * 0.7, "decay": beat * 0.25, "volume": 0.2, "vibratoRate": 5.0, "vibratoDepth": 0.012},
				sample_rate,
				out,
				floori(at * sample_rate),
			)
		# Drone: D3 + A3, re-struck each bar.
		for n: String in ["D3", "A3"]:
			Synth.render_voice({"wave": "saw", "freq": Synth.note_freq(n), "attack": 0.08, "sustain": beat * 5.2, "decay": beat * 0.6, "volume": 0.05, "lowpass": 0.08}, sample_rate, out, floori(float(bar * 6) * beat * sample_rate))
		# Tabor: strong on 1 and 4, light on 6.
		for hit: Array in [
			[0, 0.32],
			[3, 0.24],
			[5, 0.1],
		]:
			var i: int = hit[0]
			var v: float = hit[1]
			Synth.render_voice({"wave": "sine", "freq": 120.0, "freqEnd": 60.0, "attack": 0.002, "sustain": 0.02, "decay": 0.09, "volume": v}, sample_rate, out, floori(float(bar * 6 + i) * beat * sample_rate))
			Synth.render_voice({"wave": "noise", "freq": 2400.0, "attack": 0.001, "sustain": 0.01, "decay": 0.04, "volume": v * 0.25}, sample_rate, out, floori(float(bar * 6 + i) * beat * sample_rate), bar * 6 + i + 3)
	for k: int in out.size():
		out[k] = JsMath.tanh(out[k] * 1.1)
	return out
