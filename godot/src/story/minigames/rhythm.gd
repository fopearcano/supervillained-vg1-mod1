## Port of src/story/minigames/rhythm.ts
## The beat games: 4.1 Veni Creator (raise the banners as the clergy sing) and 4.3 into the
## harbour of Zara (row). Cues come down a track to the hit frame; press on the beat. The rules
## (count-in, windows, what a press out of time costs, the end) are systems/story/rhythm.gd; this is
## the glue: presses (a finger anywhere, judged where it goes down; Space, Enter, J, X or an arrow),
## the sounds and the game's own music on its beats (systems/story/beat_score.gd, core/audio/
## beat_sounds.gd), the lines, the view with Zampanò on the board (ui/minigames/rhythm_view.gd) and
## the autopilot.
##
## Godot (docs/godot-port/reference/phase11-design-note.md): the TS interface RhythmOptions (a RhythmLevel: beats, bpm,
## need; then title, objective, cue?, hit?, miss?, won, lost, score?, figure?) is a Dictionary with the TS's keys in the
## TS literal's order (an absent optional key the TS's undefined: `?? 'RAISE'` is a null check of `.get`); its `score`
## an `Array[BeatScore.ScoreNote]`, its `figure` a BeatPose String ("march", "row"). `rhythmStatuses` is
## `rhythm_statuses`, `parade`/`rowing` the statics of RhythmGame; the privates are `_`-prefixed (`o` is `_o`, `view`
## `_view`, `cfg` `_cfg`, `s` `_s`, `feedbackText` `_feedback_text`, `feedbackUntil` `_feedback_until`, `plan` `_plan`
## (null or an Array of `PlanPress`, the TS's `{ at, done }`), `voices` `_voices` (a Dictionary "chant"/"drone" ->
## AudioEngine.Voice or null: the TS's `v ?? undefined` keeps the key), `sound` `_sound`, `note` `_note`, `feedback`
## `_feedback`). The TS's `end()` takes no scene: here the base's `end(_ctx)`, its scene unused. The view's `draw` is
## `paint` (CanvasItem owns `draw`), handed a `RhythmView.RhythmFrame`. The game's clock is the judging's: notes and
## clicks are played in the logic step that reaches their beat (the engine starts them on the logic clock).
class_name RhythmGame
extends MiniGame


## A beat's first press too early (it loses that beat), a press after a beat already judged that
## costs nothing, and one press too many for a beat (it loses the next): systems/story/rhythm.gd.
const RHYTHM_EARLY: String = "TOO EARLY"
const RHYTHM_LATE: String = "TOO LATE"
const RHYTHM_EXTRA: String = "ONE PRESS A BEAT"


## Every status line a beat game can show (tests/rhythm.test.ts: each fits on one line).
static func rhythm_statuses(o: Dictionary) -> Array[String]:
	return [RhythmGame._or(o.get("hit"), "ON THE BEAT!"), RhythmGame._or(o.get("miss"), "OFF BEAT"), RHYTHM_EARLY,
		RHYTHM_LATE, RHYTHM_EXTRA]


## The TS's `x ?? fallback` for an optional text.
static func _or(x: Variant, fallback: String) -> String:
	return str(x) if x != null else fallback


## An autopilot's press (the TS's `{ at, done }`): when, and whether it was made.
class PlanPress:
	extends RefCounted
	var at: float
	var done: bool

	func _init(p_at: float, p_done: bool) -> void:
		at = p_at
		done = p_done


## Backdrop, box, track, cues, labels and banners: ui/minigames/rhythm_view.gd.
var _view: RhythmView
var _cfg: RhythmRules.RhythmConfig
var _s: RhythmRules.RhythmState
var _feedback_text: String = ""
## The feedback shows until this time (s, the game's clock).
var _feedback_until: float = -INF
## Autopilot: one press per beat, each off by its own noise. (null, or an Array of PlanPress.)
var _plan: Variant = null
## The chant's and the drone's notes still sounding (a chant note is cut at the next one's onset).
var _voices: Dictionary = {}
## (readonly) RhythmOptions.
var _o: Dictionary


func _init(o: Dictionary) -> void:
	kind = "RhythmGame"
	_o = o
	_view = RhythmView.new(str(o["title"]), float(o["beats"]), RhythmGame._or(o.get("cue"), "RAISE"))
	objective = o["objective"]
	ending["won"] = o["won"]
	ending["lost"] = o["lost"]
	hush_music = true
	# Lost, TRY AGAIN from the count-in (a fresh game from its factory) or GO ON (DECISIONS.md).
	retry = true
	# The board has its own Zampanò: the stage's is kept off while it runs.
	hides_player = true
	# As tuned until start() reads OPTIONS > DIFFICULTY.
	_cfg = RhythmRules.rhythm_config(o, RhythmRules.tuned(), 1.0)
	_s = RhythmRules.new_rhythm(_cfg)
	time = _s.time
	root.add_child(_view)


func on_layout() -> void:
	_view.layout(w, h)


func start(ctx: StoryScene) -> void:
	var D: Dictionary = Config.DIFFICULTY.LEVELS[ctx.game.difficulty]
	_cfg = RhythmRules.rhythm_config(_o, RhythmRules.tuned(), float(D["RHYTHM_WINDOW"]), float(D["RHYTHM_TEMPO"]))
	_s = RhythmRules.new_rhythm(_cfg)
	time = _s.time
	_voices = {}
	var figure: Variant = _o.get("figure")
	if figure != null and str(figure) != "":
		_view.set_figure(ctx.costume(Costumes.dream_skin()), str(figure))


func pilot(_dt: float, ctx: StoryScene, p: Autopilot) -> void:
	if _plan == null:
		const P := Config.STORY.PILOT
		var sigma: float = P.RHYTHM_SIGMA + (1 - p.policy.skill) * P.RHYTHM_SIGMA_UNSKILLED
		# Array.from({ length: beats }, ...): ToLength of the count.
		var length: int = int(floorf(_cfg.beats)) if _cfg.beats > 0.0 else 0
		var plan: Array = []
		for k: int in length:
			plan.append(PlanPress.new(RhythmRules.beat_at(_cfg, k) + p.gauss(sigma), false))
		_plan = plan
	for q: PlanPress in _plan:
		if q.done or time < q.at:
			continue
		q.done = true
		p.press(ctx, "confirm")
		break


func update(dt: float, ctx: StoryScene) -> String:
	var input: SvInput = ctx.game.input
	# A finger anywhere (MENU is a button of its own: it never comes here), or a key; both queues drained.
	var finger: bool = input.consume_presses().size() > 0
	var key: bool = input.consume_any(["confirm", "action", "pee", "up", "left", "right"])
	var interval: float = RhythmRules.beat_interval(_cfg)
	var from: float = _s.time / interval
	var events: Array[RhythmRules.RhythmEvent] = RhythmRules.step_rhythm(_s, _cfg, finger or key, dt)
	time = _s.time
	for e: RhythmRules.RhythmEvent in events:
		_sound(e, ctx)
	# The music's notes whose beat position this step reached: in the same step as their beat's click.
	var score: Variant = _o.get("score")
	if score != null:
		for n: BeatScore.ScoreNote in BeatScore.notes_due(score, from, _s.time / interval):
			_note(n, ctx)
	redraw()
	if not _s.ended:
		return "running"
	return "won" if RhythmRules.rhythm_won(_s, _cfg) else "lost"


## A note of the game's music, heard (on the sound-effects bus: OPTIONS > SOUNDS; nothing without
## an AudioContext, where play gives null). A chant note cuts the one before it (legato); a drone
## is gone before the next.
func _note(n: BeatScore.ScoreNote, ctx: StoryScene) -> void:
	var held: String = n.voice if n.voice == "chant" or n.voice == "drone" else ""
	if held != "":
		var was: Variant = _voices.get(held)
		if was != null:
			(was as AudioEngine.Voice).stop()
	var v: AudioEngine.Voice = ctx.game.audio.play(BeatSounds.BEAT_VOICE_SOUND[n.voice],
		{"volume": n.volume, "rate": BeatScore.pitch_rate(n.pitch), "always": true})
	if held != "":
		_voices[held] = v


## Over or torn down (TRY AGAIN, the pause's RESTART, SKIP, QUIT, the step's end after the hold):
## the music still sounding stops. (During the hold the last note and the drone ring out.)
func end(_ctx: StoryScene) -> void:
	for v: Variant in _voices.values():
		if v != null:
			(v as AudioEngine.Voice).stop()
	_voices = {}


## What a step did, heard and read.
func _sound(e: RhythmRules.RhythmEvent, ctx: StoryScene) -> void:
	const R := Config.STORY.RHYTHM
	var audio: AudioEngine = ctx.game.audio
	match e.kind:
		"click":
			# The metronome, softer once the beats start (the music carries them).
			audio.play("click", {"volume": R.CLICK.COUNT_IN if e.beat < 0 else R.CLICK.BEAT})
		"hit":
			audio.play("treat")
			_feedback(RhythmGame._or(_o.get("hit"), "ON THE BEAT!"), R.FEEDBACK)
		"miss":
			audio.play("empty")
			_feedback(RhythmGame._or(_o.get("miss"), "OFF BEAT"), R.FEEDBACK)
		"early":
			audio.play("empty")
			_feedback(RHYTHM_EARLY, R.FEEDBACK)
		"extra":
			audio.play("empty")
			_feedback(RHYTHM_EXTRA, R.FEEDBACK)
		"late":
			_feedback(RHYTHM_LATE, R.FEEDBACK_SHORT)


func _feedback(text: String, seconds: float) -> void:
	_feedback_text = text
	_feedback_until = _s.time + seconds


func redraw() -> void:
	var s: RhythmRules.RhythmState = _s
	_view.paint(RhythmView.RhythmFrame.new(
		s.time,
		RhythmRules.beat_interval(_cfg),
		_cfg.count_in,
		_cfg.need,
		s.hits,
		s.marks,
		s.hit_at,
		_feedback_text if s.time < _feedback_until else "",
		touch,
		notices_bottom,
	))


## 4.1: raise shields and banners as the clergy sing (their Veni Creator is the game's music); a sailor quietly sets him right.
static var PARADE_RHYTHM: Dictionary = {
	"beats": Config.STORY.PARADE.BEATS,
	"bpm": Config.STORY.PARADE.BPM,
	"need": Config.STORY.PARADE.NEED,
	"title": "VENI CREATOR",
	"objective": "RAISE SHIELDS AND BANNERS ON THE BEAT",
	"miss": "RIGHTED BY A SAILOR",
	"won": "THE BANNERS RISE AS ONE",
	"lost": "THE FLEET SAILS ALL THE SAME",
	"score": BeatScore.VENI_CREATOR,
	"figure": "march",
}

## 4.3: rowing the galleys into the harbour of Zara, on the eve of Saint Martin (a horn calls the stroke, a drum keeps it).
static var ROWING_RHYTHM: Dictionary = {
	"beats": Config.STORY.ROWING.BEATS,
	"bpm": Config.STORY.ROWING.BPM,
	"need": Config.STORY.ROWING.NEED,
	"title": "INTO THE HARBOUR",
	"objective": "ROW ON THE BEAT",
	"cue": "ROW",
	"hit": "STROKE!",
	"miss": "OUT OF TIME",
	"won": "IN STROKE, INTO THE HARBOUR",
	"lost": "INTO THE HARBOUR, OUT OF TIME",
	"score": BeatScore.ROWING_CALL,
	"figure": "row",
}


static func parade() -> RhythmGame:
	return RhythmGame.new(PARADE_RHYTHM)


static func rowing() -> RhythmGame:
	return RhythmGame.new(ROWING_RHYTHM)
