## Port of src/systems/story/miniGrade.ts
## How a mini-game's result pays (pure: tests/minigameFrame.test.ts). The games history decides
## cannot be lost (the boat, the ladders, the rumour, the flying bridge): played roughly, they still
## end won, for a smaller reward. A game that can be lost and offers a retry (the beat games) asks
## TRY AGAIN or GO ON; the autopilot's answer is here too. The frame that reads these is
## story/minigames/mini_game.gd (MiniGame.MiniGameStep); DECISIONS.md, "Losing, retrying, rewards".
##
## Godot: the TS types MiniGrade ('clean' | 'rough') and RetryPick ('retry' | 'on') are Strings with the TS text; the
## interface MiniTally is the inner class `MiniTally`; miniReward's options are a Dictionary with the TS keys (`won`,
## `rough`, `lost`: Effects Dictionaries), an absent key the TS's undefined (null).
class_name MiniGrade
extends RefCounted


## How a won game went: its own count of mistakes against the most a clean game has.
class MiniTally:
	extends RefCounted
	## The boat's swamps, the ladders' stones taken, the rumour's pieces out of turn, the bridge's misses.
	var mistakes: float
	## The most mistakes a clean game has (STORY.<GAME>.CLEAN): more is rough.
	var clean: float
	## What made it rough, uppercase, at most 18 letters (one line of the end's banner at 180 px: bannerTextWidth(180) / 8).
	var line: String

	func _init(p_mistakes: float, p_clean: float, p_line: String) -> void:
		mistakes = p_mistakes
		clean = p_clean
		line = p_line


## Clean unless the tally has more mistakes than its clean count (no tally: every win is clean).
static func mini_grade(t: MiniTally) -> String:
	return "rough" if t != null and t.mistakes > t.clean else "clean"


## The effects a result earns: `lost` when lost; `rough` for a rough win (`won` when it has none); else `won`.
## (null: the TS's undefined.)
static func mini_reward(o: Dictionary, result: String, grade: String) -> Variant:
	if result == "lost":
		return o.get("lost")
	if grade == "rough":
		# (o.rough ?? o.won)
		return o.get("rough") if o.get("rough") != null else o.get("won")
	return o.get("won")


## The autopilot's answer to TRY AGAIN / GO ON: retry while `tries` (attempts started) is at most `retries`, then go on.
static func retry_pick(tries: float, retries: float) -> String:
	return "retry" if tries <= retries else "on"
