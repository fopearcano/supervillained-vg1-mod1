## Port of scripts/godot/debug_games.ts
## DEBUG > GAMES (README D13: a development aid of the debug builds, not game UI): each mini-game of the levels played
## alone, as a `mini()` step in a StoryScene on its scene's stage, so that it can be tried on a phone before (and after)
## the level that holds it is ported (5.2 comes in phase 12, 7.1 and 7.7 in phase 13). The TS game has no such scene; its
## TS twin, scripts/godot/debug_games.ts, was written first with the TS game's modules, so that the screenshots of
## scripts/godot/ts_shots.mjs (mg-ladders, mg-tug-row, mg-tug, upright and -landscape) show the same moment as the Godot
## ones (automation/screens.gd; the side-by-side sheets of the port). This file is its port, statement for statement: the same table,
## the same scripts. The DEBUG menu (automation/debug_menu.gd, GAMES) opens a game over its list; the screens runner and
## the tests mount it as the game's only scene (`mount_debug_game`).
##
## Every step is copied from its level's script (src/content/campaign/chapters/ch4.ts, ch5.ts, ch7.ts) as level data:
## the steps that set the stage the game is played on (a `stage()`, or the `call()` that sets it), then the `mini()`
## with the options and rewards the chapter gives it. No new game text: the HUD shows the sub-level's id and title, as
## in the level.
##
##   parade   PARADE (4.1)   ch4.ts 4.1: stage('ship', [watson at '7' N, trumpeter (venetian) at '8' SE], { at: '4' }),
##                           mini(parade, { won: { sentiment: 8, marvel }, lost: { sentiment: 2, marvel } })
##   skiff    SKIFF (4.2)    ch4.ts 4.2: stage('ship', [watson at '5' W], { at: '1' }),
##                           mini(BoatGame({ objective, won: 'ALONGSIDE!', mate: 'watson' }), { won: 4, rough: 2 })
##   rowing   ROWING (4.3)   ch4.ts 4.3: call(setStage('deckToDeck', { at: 'S', face: 'N' }), the marshal at '1'),
##                           mini(rowing, { won: { sentiment: 4 }, lost: { sentiment: 1 } })
##   ladders  LADDERS (5.2)  ch5.ts 5.2: stage('zara', [], { at: '4' }),
##                           mini(LaddersGame({ rungs: 99, ... }), { won: { supervillained: 4 }, rough: 2 })
##   tug-row  TUG ROW (7.1)  ch7.ts 7.1: call(setStage('city', { at: CITY_SPOTS.start71 }), bleach -0.6),
##                           mini(TugGame({ ..., friend: 'prince' }), { lost: { sentiment: 3 } })
##   bridge   BRIDGE (7.7)   ch7.ts 7.7: stage('breach', [the legate, Aleaume, Jack]),
##                           mini(BridgeGame, { won: { supervillained: 3 }, rough: { supervillained: 2 } })
##   tug      TUG (7.7)      ch7.ts 7.7: stage('breach', [the legate, Aleaume, Jack]),
##                           mini(TugGame({ ..., friend: 'confusioneKnight' }), { lost: { sentiment: 6 } })
##
## The scene: `StoryScene.new(game, CampaignRules.new_campaign(), debug_game_chapter(key), debug_game_sub(key), hooks)`
## (a fresh campaign of its own, never saved: no flow commits it), the chapter's number, theme and music as its level's
## (the number is what the scene reads: the palette, the costumes, the Sentiment fade on entering a scene of the dream).
## Its hooks: on finished and on menu, back to where it came from (the DEBUG menu: `Hooks`, its two Callables); mounted
## alone (`mount_debug_game`), nothing.
##
## (Names: the TS module's `DEBUG_GAMES`, `debugGameScript`, `debugGameSub`, `debugGameChapter`, `debugGameScene`,
## `mountDebugGame` are `DEBUG_GAMES`, `debug_game_script`, `debug_game_sub`, `debug_game_chapter`, `debug_game_scene`,
## `mount_debug_game`; the TS DebugGameKey union is a String, one of KEYS (Godot-only: DEBUG_GAMES' keys in order, which
## the TS reads with Object.keys); the TS interface DebugGame a Dictionary {label, chapter, theme, music, id, title}.
## `CITY_SPOTS.start71` is read from StoryMaps.CITY_PLAN (godot/data/plans/city.json, cityPlan.ts's exports). Godot-only:
## `Hooks`, the StoryHooks the DEBUG menu gives (the TS's object literal of two arrow functions), calling its two
## Callables.)
class_name DebugGames
extends RefCounted


## The StoryHooks the DEBUG menu gives the scene (Godot-only: the TS's object literal of two arrow functions): its
## Callables (bound methods of the menu: a bound-method Callable holds no reference) take nothing.
class Hooks extends StoryHooks:
	var _finished: Callable
	var _menu: Callable

	func _init(p_finished: Callable, p_menu: Callable) -> void:
		_finished = p_finished
		_menu = p_menu

	func on_finished(_scene: StoryScene) -> void:
		_finished.call()

	func on_menu(_scene: StoryScene) -> void:
		_menu.call()


## The games, in the list's order (DEBUG_GAMES' keys).
const KEYS: Array[String] = ["parade", "skiff", "rowing", "ladders", "tug-row", "bridge", "tug"]

## What DEBUG > GAMES shows and builds for a game: its row, and the level and sub-level it is copied from.
const DEBUG_GAMES: Dictionary[String, Dictionary] = {
	"parade": {"label": "PARADE (4.1)", "chapter": 4, "theme": "sea", "music": "level4", "id": "4.1", "title": "Veni Creator"},
	"skiff": {"label": "SKIFF (4.2)", "chapter": 4, "theme": "sea", "music": "level4", "id": "4.2", "title": "Horses below deck"},
	"rowing": {"label": "ROWING (4.3)", "chapter": 4, "theme": "sea", "music": "level4", "id": "4.3", "title": "Rumours on deck"},
	"ladders": {"label": "LADDERS (5.2)", "chapter": 5, "theme": "zara", "music": "level5", "id": "5.2", "title": "A cross above the wall"},
	"tug-row": {"label": "TUG ROW (7.1)", "chapter": 7, "theme": "constantinople", "music": "level7", "id": "7.1", "title": "Looking both ways"},
	"bridge": {"label": "BRIDGE (7.7)", "chapter": 7, "theme": "constantinople", "music": "level7", "id": "7.7", "title": "The hole in the wall"},
	"tug": {"label": "TUG (7.7)", "chapter": 7, "theme": "constantinople", "music": "level7", "id": "7.7", "title": "The hole in the wall"},
}


## The game's script: its scene's stage, then its mini-game (see the header). A fresh list every time; an unknown key
## logs an error and gives none.
static func debug_game_script(key: String) -> Array[Step]:
	match key:
		"parade":
			# ch4.ts 4.1 (the deck before the singing; the walk to the bow and the trumpet left out).
			var steps: Array[Step] = [
				S.stage(
					"ship",
					[
						{"name": "watson", "who": "watson", "at": "7", "face": "N"},
						{"name": "trumpeter", "who": "venetian", "at": "8", "face": "SE"},
					],
					{"at": "4"},
				),
				S.mini(func() -> MiniGame: return RhythmGame.parade(), {"won": {"sentiment": 8.0, "marvel": "THE FLEET LEAVING VENICE"}, "lost": {"sentiment": 2.0, "marvel": "THE FLEET LEAVING VENICE"}}),
			]
			return steps
		"skiff":
			# ch4.ts 4.2.
			var steps: Array[Step] = [
				S.stage("ship", [{"name": "watson", "who": "watson", "at": "5", "face": "W"}], {"at": "1"}),
				S.mini(func() -> MiniGame: return ActionGames.BoatGame.new({"objective": "EASE THE SKIFF ALONGSIDE THE TRANSPORT WITHOUT SWAMPING IT", "won": "ALONGSIDE!", "mate": "watson"}), {"won": {"sentiment": 4.0}, "rough": {"sentiment": 2.0}}),
			]
			return steps
		"rowing":
			# ch4.ts 4.3 (the decks after the squall; the errand left out).
			var steps: Array[Step] = [
				S.call_fn(func(ctx: StoryScene) -> void:
					ctx.set_stage("deckToDeck", {"at": "S", "face": "N"})
					ctx.add_actor("marshal", "bagnaskizMarshal", "1", {"kind": "idle", "face": "player"})),
				S.mini(func() -> MiniGame: return RhythmGame.rowing(), {"won": {"sentiment": 4.0}, "lost": {"sentiment": 1.0}}),
			]
			return steps
		"ladders":
			# ch5.ts 5.2 (its card left out).
			var steps: Array[Step] = [
				S.stage("zara", [], {"at": "4"}),
				S.mini(func() -> MiniGame: return ActionGames.LaddersGame.new({"rungs": 99.0, "objective": "CLIMB THE LADDER, AVOID THE STONES", "won": "UP AND OVER!"}), {"won": {"supervillained": 4.0}, "rough": {"supervillained": 2.0}}),
			]
			return steps
		"tug-row":
			# ch7.ts 7.1 (the quay outside the sea wall; the walk, the card and the lines left out).
			var steps: Array[Step] = [
				S.call_fn(func(ctx: StoryScene) -> void:
					ctx.set_stage("city", {"at": DebugGames._city_spot("start71")})
					ctx.bleach = -0.6),
				S.mini(func() -> MiniGame: return ActionGames.TugGame.new({"objective": "ROW THE YOUNG ALEXIOS ALONG THE WALLS", "label": {"touch": "ROW! (TAP)", "keys": "ROW! (SPACE)"}, "lost": "THE SHOUTS SEND THE BOAT BACK", "friend": "prince"}), {"lost": {"sentiment": 3.0}}),
			]
			return steps
		"bridge":
			# ch7.ts 7.7 (the breach; the oath, the cards and the tug left out).
			var steps: Array[Step] = [
				S.stage("breach", [
					{"name": "legate", "who": "bishop", "at": "3", "face": "SE"},
					{"name": "conf", "who": "confusioneKnight", "at": "4", "face": "SW"},
					{"name": "jack", "who": "jackKnight", "at": SvProjection.Vec2.new(9.5, 10.5), "face": "N"},
				]),
				S.mini(func() -> MiniGame: return BridgeGame.new(), {"won": {"supervillained": 3.0}, "rough": {"supervillained": 2.0}}),
			]
			return steps
		"tug":
			# ch7.ts 7.7 (the breach; the oath, the cards and the flying bridge left out).
			var steps: Array[Step] = [
				S.stage("breach", [
					{"name": "legate", "who": "bishop", "at": "3", "face": "SE"},
					{"name": "conf", "who": "confusioneKnight", "at": "4", "face": "SW"},
					{"name": "jack", "who": "jackKnight", "at": SvProjection.Vec2.new(9.5, 10.5), "face": "N"},
				]),
				S.mini(func() -> MiniGame: return ActionGames.TugGame.new({"objective": "HOLD ALEAUME BACK BY THE FOOT", "label": {"touch": "MASH TO HOLD HIM BACK!", "keys": "SPACE! HOLD HIM BACK!"}, "lost": "HE WRIGGLES FREE", "friend": "confusioneKnight"}), {"lost": {"sentiment": 6.0}}),
			]
			return steps
	push_error("[games] no game '%s'" % key)
	var none: Array[Step] = []
	return none


## A place of cityPlan.ts's CITY_SPOTS (godot/data/plans/city.json: StoryMaps.CITY_PLAN) as a grid point.
static func _city_spot(spot: String) -> SvProjection.Vec2:
	var p: Dictionary = (StoryMaps.CITY_PLAN["CITY_SPOTS"] as Dictionary)[spot]
	return SvProjection.Vec2.new(float(p["x"]), float(p["y"]))


## The game's sub-level: its level's id and title (the HUD shows them); its card is never shown.
static func debug_game_sub(key: String) -> CampaignTypes.SubLevelDef:
	var g: Dictionary = DEBUG_GAMES[key]
	return CampaignTypes.SubLevelDef.new(g["id"], g["title"], "", "",
		func() -> Array[Step]: return DebugGames.debug_game_script(key))


## Its level: the number, title, theme and music of the level it is copied from.
static func debug_game_chapter(key: String) -> CampaignTypes.ChapterDef:
	var g: Dictionary = DEBUG_GAMES[key]
	var chapter: CampaignTypes.ChapterDef = CampaignTypes.ChapterDef.new()
	chapter.number = int(g["chapter"])
	chapter.title = Titles.CHAPTER_TITLES[int(g["chapter"]) - 1]
	chapter.intro = ""
	chapter.cast = ""
	chapter.theme = g["theme"]
	chapter.music = g["music"]
	chapter.sub_levels = [DebugGames.debug_game_sub(key)]
	chapter.professor = {"text": ""}
	return chapter


## The scene on a fresh campaign, with `hooks` (the DEBUG menu's: back to it on finished and on menu).
static func debug_game_scene(game: Game, key: String, hooks: StoryHooks) -> StoryScene:
	var chapter: CampaignTypes.ChapterDef = DebugGames.debug_game_chapter(key)
	return StoryScene.new(game, CampaignRules.new_campaign(), chapter, chapter.sub_levels[0], hooks)


## The scene as the game's only scene (Game.start without the loop, which the runner holds stopped); its hooks do
## nothing.
static func mount_debug_game(game: Game, key: String) -> StoryScene:
	var scene: StoryScene = DebugGames.debug_game_scene(game, key, StoryHooks.new())
	game.scenes.replace_all(scene)
	return scene


## A GAMES row (Godot-only: the TS reads DEBUG_GAMES[key].label).
static func label(key: String) -> String:
	return str((DEBUG_GAMES[key] as Dictionary)["label"]) if DEBUG_GAMES.has(key) else key.to_upper()
