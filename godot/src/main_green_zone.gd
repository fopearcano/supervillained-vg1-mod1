## Port of src/mainGreenZone.ts
## The Green Zone test edition's entry: main.gd hands over to it when the build is the edition (the export presets "Web
## Green Zone" and "Android Green Zone" carry the feature `greenzone`; the runners pass `--edition=greenzone`:
## Edition.is_greenzone()). It boots like the full game (core/app/boot.gd) with the walk's art only, then plays the Green
## Zone walk alone (GreenZoneFlow): no story, and none of the full game's debug options (`--story`, `--auto`, `--as`,
## `--debug`, `--skip`, `--level`); `--art=new|current` still picks the art bank this visit starts with.
##
## (`class_name MainGreenZone`: the TS module's `boot` is the static `boot`, called from main.gd's `_ready` with its
## node and the run's options, returning the flow the node keeps. The TS's `window.__sv` (game, flow, scene, top, step,
## art, world) is the autoload Sv, handed the game and the flow (Runner.attach_sv); the runners run as in the full game.
## No DEBUG menu: the TS edition has no debug URLs.)
class_name MainGreenZone
extends RefCounted


static func boot(parent: Node, args: Args) -> WalkFlow:
	var game: Game = Boot.boot_game(parent, GreenZoneEdition.EDITION_BOOT)
	var flow: GreenZoneFlow = GreenZoneFlow.new(game)
	# Android hardware back button (Game's back_requested: MainActivity's `svback` in the TS).
	game.back_requested.connect(flow.back)
	game.loop.start()
	flow.to_title()
	# Automation hook: checks drive the edition through it, as they drive the full game.
	Runner.attach_sv(game, args, flow)
	if args.runner != "":
		Runner.start(game, args)
	return flow
