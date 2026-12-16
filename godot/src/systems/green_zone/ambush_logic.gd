## Port of src/systems/greenZone/ambushLogic.ts
## The band's ambush, as a sequence (pure: tests/ambush.test.ts). The runtime side (actors, poop,
## fright) is systems/green_zone/ambush.gd; this only decides what happens when.
##
##  waiting  the band is out of sight, silent
##  voices   from `warn_from`: their lines from off-screen, more and more often as he gets closer
##  jump     he reached `at`: NOW! and, at the same moment, they rush in from outside the view
##  scare    he is frozen with fright; they bark around him and poop (SCARE_TIME, less what his
##           bark-backs cut: bark_back)
##  leave    they run off
##  done     gone (or skipped: he got past `until` without triggering it, e.g. a teleport)
##
## (`class_name AmbushDirector`, the class the TS file exports; its types are inner classes: `AmbushTiming` (the TS
## interface, built with `AmbushTiming.new(warn_from, at, until, lines)`) and `AmbushSignal` (`kind` one of "voice",
## "now", "jump", "scare", "leave", "done", "skipped"; `line` and `loud` are a voice's, 0 for the others). An
## AmbushPhase is a String: "waiting", "voices", "jump", "scare", "leave" or "done". The TS getters are read-only
## properties: `holds_attack`, `closeness`, `cut_by`, `scare_length`, `phase_time`, `was_skipped`. The private members
## are `_t`, `_reached`, `_voice_timer`, `_voices`, `_grace`, `_skipped`, `_cut`, `_rng`; the module's `lerp` is
## `_lerp` (a bare `lerp` is Godot's global); `barkBack` is `bark_back`, `enter` is `_enter`. `voices` and `lines` are
## counts, so ints, and a voice's `line` is the int `voices % lines`.)
class_name AmbushDirector
extends RefCounted

## What `update` returns: one thing to do this step (the TS union AmbushSignal).
class AmbushSignal extends RefCounted:
	## "voice", "now", "jump", "scare", "leave", "done" or "skipped".
	var kind: String
	## A voice: the index of the line in `voices`, and how loud (0 at warn_from .. 1 at `at`).
	var line: int
	var loud: float

	func _init(p_kind: String, p_line: int = 0, p_loud: float = 0.0) -> void:
		kind = p_kind
		line = p_line
		loud = p_loud

class AmbushTiming extends RefCounted:
	var warn_from: float
	var at: float
	var until: float
	## Number of lines the voices take turns with.
	var lines: int

	func _init(p_warn_from: float, p_at: float, p_until: float, p_lines: int) -> void:
		warn_from = p_warn_from
		at = p_at
		until = p_until
		lines = p_lines

static func _lerp(a: float, b: float, t: float) -> float:
	return a + (b - a) * t

var phase: String = "waiting"
## Seconds in the current phase.
var _t: float = 0.0
## The farthest he has been (progress dips on loops and when he steps back).
var _reached: float = 0.0
var _voice_timer: float = 0.0
var _voices: int = 0
## Seconds left of the grace after they leave, before Bagnaskiz's usual attack may start.
var _grace: float = 0.0
var _skipped: bool = false
## Seconds his bark-backs have cut off the fright (bark_back).
var _cut: float = 0.0

## readonly
var timing: AmbushTiming
var _rng: Rng

func _init(p_timing: AmbushTiming, rng: Rng) -> void:
	timing = p_timing
	_rng = rng

## Bagnaskiz is busy with the ambush (or it just ended): his usual attack must wait.
var holds_attack: bool:
	get:
		return phase != "done" or _grace > 0

## How close the voices are: 0 at warn_from, 1 at `at`.
var closeness: float:
	get:
		var warn_from: float = timing.warn_from
		var at: float = timing.at
		return JsMath.max(0.0, JsMath.min(1.0, (_reached - warn_from) / JsMath.max(1e-6, at - warn_from)))

## One logic step. `progress` is Zampanò's route progress; `arrived` says the band has reached
## him (the jump may end early). Returns what to do this step, in order.
func update(dt: float, progress: float, arrived: bool) -> Array[AmbushSignal]:
	var out: Array[AmbushSignal] = []
	var warn_from: float = timing.warn_from
	var at: float = timing.at
	var until: float = timing.until
	var lines: int = timing.lines
	_t += dt
	if phase == "done":
		if _grace > 0:
			_grace = JsMath.max(0.0, _grace - dt)
		return out
	_reached = JsMath.max(_reached, progress)
	if phase == "waiting" or phase == "voices":
		# Got past the middle without being caught there (a teleport, a debug jump): no ambush.
		if _reached > until:
			_skipped = true
			_enter("done")
			out.push_back(AmbushSignal.new("skipped"))
			return out
		if _reached >= at:
			# The shout and the rush are one moment: nothing between NOW! and their running in.
			_enter("jump")
			out.push_back(AmbushSignal.new("now"))
			out.push_back(AmbushSignal.new("jump"))
			return out
	match phase:
		"waiting":
			if _reached >= warn_from:
				_enter("voices")
				_voice_timer = 0.4
		"voices":
			_voice_timer -= dt
			if _voice_timer <= 0 and lines > 0:
				var u: float = closeness
				out.push_back(AmbushSignal.new("voice", _voices % lines, u))
				_voices += 1
				var every: float = _lerp(Config.AMBUSH.VOICE_EVERY[0], Config.AMBUSH.VOICE_EVERY[1], u)
				_voice_timer = every * (1 + _rng.range(-Config.AMBUSH.VOICE_JITTER, Config.AMBUSH.VOICE_JITTER))
		"jump":
			if arrived or _t >= Config.AMBUSH.JUMP_MAX:
				_enter("scare")
				out.push_back(AmbushSignal.new("scare"))
		"scare":
			if _t >= scare_length:
				_enter("leave")
				out.push_back(AmbushSignal.new("leave"))
		"leave":
			if _t >= Config.AMBUSH.LEAVE_TIME:
				_enter("done")
				_grace = Config.AMBUSH.ATTACK_GRACE
				out.push_back(AmbushSignal.new("done"))
	return out

## He barked back at the band (it reached one of them): the fright ends `seconds` sooner, never
## shorter than AMBUSH.SCARE_MIN. Taken in the rush, it counts in the fright to come; before the
## rush or once they leave, it is ignored.
func bark_back(seconds: float) -> void:
	if phase == "jump" or phase == "scare":
		_cut += JsMath.max(0.0, seconds)

## Seconds cut off the fright so far by his bark-backs.
var cut_by: float:
	get:
		return _cut

## How long the fright lasts: SCARE_TIME with no bark-back (as it always did), less the cuts.
var scare_length: float:
	get:
		return JsMath.max(JsMath.min(Config.AMBUSH.SCARE_MIN, Config.AMBUSH.SCARE_TIME), Config.AMBUSH.SCARE_TIME - _cut)

## Seconds since the current phase began (scare: for timing barks and poops).
var phase_time: float:
	get:
		return _t

## It never happened (he got past without triggering it).
var was_skipped: bool:
	get:
		return _skipped

func _enter(p_phase: String) -> void:
	phase = p_phase
	_t = 0.0
