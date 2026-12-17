## New, no TS twin: DEBUG > GAMES in the smoke's `debug-menu` group (phase 11; README D13: the DEBUG menu is a development
## aid of the debug builds), called by Smoke's group_debug_menu (automation/smoke.gd) with the runner's helpers.
##
## From the title, as a player would: F2's DEBUG menu (Smoke.open_debug_menu), GAMES by the keys (the list:
## automation/debug_games.gd's games in order, then BACK); each game picked by the keys in turn: its story scene over the
## list (the list hidden), the sub-level's id, the stage its chapter plays it on, its `mini()` step running the game of
## its kind, the board drawn in the scene's game layer (graphics with instructions, sprites with a texture, texts with
## something to say), the stage hidden when the game hides it, its level's music, no texture missing (the registry's
## misses since the pick); then a few presses (Space's actions), and MENU (Escape) back to the list under a glitch, the
## music before put back. Then the parade played to its end: nothing pressed, lost, TRY AGAIN / GO ON under its banner,
## TRY AGAIN by the keys (Enter lights it, Enter picks it: a fresh count-in), lost again, GO ON (two arrows, Enter): the
## scene's end comes back to the list, and the lost result's reward was applied to the scene's own campaign, not saved
## (the save as it was). The list's BACK to the DEBUG menu, Back to the title, as the group found it.
class_name SmokeGames
extends RefCounted

var r: Smoke


func _init(p_runner: Smoke) -> void:
	r = p_runner


## What each game must show (DebugGames.KEYS): [the sub-level's id, the stage, the game's kind].
const GAMES: Dictionary[String, Array] = {
	"parade": ["4.1", "ship", "RhythmGame"],
	"skiff": ["4.2", "ship", "BoatGame"],
	"rowing": ["4.3", "deckToDeck", "RhythmGame"],
	"ladders": ["5.2", "zara", "LaddersGame"],
	"tug-row": ["7.1", "city", "TugGame"],
	"bridge": ["7.7", "breach", "BridgeGame"],
	"tug": ["7.7", "breach", "TugGame"],
}

## The steps from a pick to the checks: the stage built, the game started and drawn a few times.
const SETTLE: int = 30
## The glitch back to the list (StoryFlow's leaving a scene): its midpoint and the rest.
const GLITCH: int = 90
## The parade played to its end: at most so many steps for each loss (its count-in and beats at 72 a minute, the
## slowest difficulty's tempo, then the end held: under 30 s).
const PARADE_MAX: int = 1800


func _check(ok: bool, what: String) -> bool:
	return r.check(ok, "games: %s" % what)


## The list's games in order, every one played (see the header). False when it could not go on.
func games() -> bool:
	if not r.open_debug_menu():
		return false
	if not r.open_row("GAMES"):
		return false
	if not _check(r.top_kind() == "DebugListScene" and _list_shown(), "GAMES opens its list (%s)" % r.top_kind()):
		return false
	var want: PackedStringArray = PackedStringArray()
	for key: String in DebugGames.KEYS:
		want.append(DebugGames.label(key))
	want.append("BACK")
	_check(Runner.row_labels(r.top_menu()) == want, "the list: every game, then BACK (%s)"
		% ", ".join(Runner.row_labels(r.top_menu())))
	var saved_before: String = JsJson.stringify(Storage.get_value(CampaignSave.KEY, null))
	var track_before: String = r.game.audio.current_track()
	for key: String in DebugGames.KEYS:
		if not _play(key, track_before):
			return false
	if not _parade_to_its_end(track_before):
		return false
	_check(JsJson.stringify(Storage.get_value(CampaignSave.KEY, null)) == saved_before, "nothing saved")
	# The list's BACK, then the DEBUG menu's Back: the title, as the group found it.
	r.open_row("BACK")
	if not _check(r.debug_menu_shown(), "the list's BACK comes back to the DEBUG menu (%s)" % r.top_kind()):
		return false
	r.press("back", 30)
	return _check(r.title_shown(), "Back on the DEBUG menu goes back to the title (%s)" % r.top_kind())


## Whether the GAMES list is on top and shown.
func _list_shown() -> bool:
	var t: SvScene = r.top()
	return t is DebugListScene and t.root.visible and (t as DebugListScene).names == PackedStringArray(DebugGames.KEYS)


## One game picked from the list by the keys, checked, a few presses, and MENU back to the list.
func _play(key: String, track_before: String) -> bool:
	var want: Array = GAMES[key]
	var missing_before: PackedStringArray = r.missing_textures()
	if not r.open_row(DebugGames.label(key), false, SETTLE):
		return false
	var scene: StoryScene = r.top() as StoryScene
	if not _check(scene != null and not _list_under_shown(), "%s: its scene over the list, the list hidden (%s)" % [key, r.top_kind()]):
		return false
	_check(scene.sub.id == want[0], "%s: the sub-level %s (%s)" % [key, want[0], scene.sub.id])
	_check(scene.map_key == want[1], "%s: the stage %s (%s)" % [key, want[1], scene.map_key])
	_check(r.game.audio.current_track() == scene.chapter.music, "%s: its level's music %s (%s)"
		% [key, scene.chapter.music, r.game.audio.current_track()])
	var step: MiniGame.MiniGameStep = scene.current as MiniGame.MiniGameStep
	if not _check(step != null and step.game != null, "%s: its mini-game running (%s)"
			% [key, scene.current.kind if scene.current != null else "nothing"]):
		return false
	var g: MiniGame = step.game
	_check(g.kind == want[2], "%s: the game %s (%s)" % [key, want[2], g.kind])
	_check(g.root.get_parent() == scene.game_layer and g.root.visible, "%s: the board in the scene's game layer" % key)
	var drawn: int = SmokeGames.drawn(g.root)
	_check(drawn > 0, "%s: the board draws (%d things)" % [key, drawn])
	_check(scene.stage_layer.visible == (not g.hides_stage), "%s: the stage %s" % [key, "hidden" if g.hides_stage else "shown"])
	# A few presses (Space: the games' press), then MENU (Escape): the list again under a glitch.
	for k: int in 4:
		r.key("Space", 10)
	_check(r.top() == scene, "%s: still playing after a few presses (%s)" % [key, r.top_kind()])
	var missing: PackedStringArray = PackedStringArray()
	for n: String in r.missing_textures():
		if not missing_before.has(n):
			missing.append(n)
	_check(missing.is_empty(), "%s: no texture missing (%s)" % [key, ", ".join(missing) if not missing.is_empty() else "none"])
	r.press("menu", GLITCH)
	if not _check(_list_shown(), "%s: MENU comes back to the list (%s)" % [key, r.top_kind()]):
		return false
	return _check(r.game.audio.current_track() == track_before, "%s: the music before put back (%s)"
		% [key, r.game.audio.current_track()])


## Whether the GAMES list is shown under the scene on top (it must be hidden while a game plays).
func _list_under_shown() -> bool:
	var all: Array = r.game.scenes.all
	for s: Variant in all:
		if s is DebugListScene and (s as DebugListScene).root.visible:
			return true
	return false


## The parade played to its end by the keys (see the header).
func _parade_to_its_end(track_before: String) -> bool:
	if not r.open_row(DebugGames.label("parade"), false, SETTLE):
		return false
	var scene: StoryScene = r.top() as StoryScene
	var step: MiniGame.MiniGameStep = scene.current as MiniGame.MiniGameStep if scene != null else null
	if not _check(step != null, "parade: its mini-game running (%s)" % r.top_kind()):
		return false
	var sentiment: float = float((scene.state["meters"] as Dictionary)["sentiment"])
	# Nothing pressed: lost, its banner and TRY AGAIN / GO ON under it.
	if not _until_choice(step, "the first loss"):
		return false
	var lost_line: String = Smoke.text_of(step.banner.line) if step.banner != null else ""
	_check(lost_line == RhythmGame.PARADE_RHYTHM["lost"], "parade: lost, its banner (%s)" % lost_line)
	_check(step.choice.buttons.size() == 2, "parade: TRY AGAIN and GO ON (%d buttons)" % step.choice.buttons.size())
	# TRY AGAIN: with nothing lit, Enter only lights it; Enter again picks it: a fresh count-in.
	r.key("Enter", 10)
	_check(step.choice != null and step.choice.picker.cursor.current(2) == 0, "parade: Enter lights TRY AGAIN")
	r.key("Enter", 10)
	_check(step.choice == null and step.game != null and step.game.time < 0, "parade: TRY AGAIN starts it again (%s)"
		% ("the choice still up" if step.choice != null else "time %s" % JsNumber.to_str(step.game.time)))
	if not _until_choice(step, "the second loss"):
		return false
	# GO ON: an arrow shows the highlight (on TRY AGAIN), the next moves it to GO ON, Enter picks it. The scene's end:
	# the list again under a glitch.
	r.key("ArrowDown", 10)
	r.key("ArrowDown", 10)
	_check(step.choice != null and step.choice.picker.cursor.current(2) == 1, "parade: the arrows light GO ON")
	r.key("Enter", 2)
	_check(r.game.transition.busy, "parade: GO ON ends the scene (a glitch)")
	var minis: Array = scene.metrics["minis"]
	_check(minis.size() == 2 and minis[0] == "RhythmGame:lost" and minis[1] == "RhythmGame:lost",
		"parade: lost twice (%s)" % JsJson.stringify(minis))
	var after: float = float((scene.state["meters"] as Dictionary)["sentiment"])
	_check(after == sentiment + 2.0, "parade: GO ON pays the lost result, +2 SENTIMENT (%s -> %s)"
		% [JsNumber.to_str(sentiment), JsNumber.to_str(after)])
	r.step(GLITCH)
	if not _check(_list_shown(), "parade: its end comes back to the list (%s)" % r.top_kind()):
		return false
	return _check(r.game.audio.current_track() == track_before, "parade: the music before put back")


## Steps until the parade's TRY AGAIN / GO ON can be picked (its choice live), at most PARADE_MAX steps.
func _until_choice(step: MiniGame.MiniGameStep, what: String) -> bool:
	var n: int = 0
	while n < PARADE_MAX and (step.choice == null or not step.choice.live):
		r.step(10)
		n += 10
	return _check(step.choice != null and step.choice.live, "parade: %s offers TRY AGAIN / GO ON (%d steps)" % [what, n])


## How many things are drawn under `n` (the visible ones): graphics with instructions, sprites with a texture, texts with
## something to say.
static func drawn(n: Node) -> int:
	var count: int = 0
	if n is CanvasItem and not (n as CanvasItem).visible:
		return 0
	if n is SvGraphics and not (n as SvGraphics).instructions.is_empty():
		count += 1
	elif n is Sprite2D and (n as Sprite2D).texture != null:
		count += 1
	elif n is PixelText and not (n as PixelText).content.is_empty():
		count += 1
	for c: Node in n.get_children():
		count += SmokeGames.drawn(c)
	return count
