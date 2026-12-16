## New, no TS twin (docs/godot-port/phases/04-world.md, steps E and F): the walk runner, `--runner=walk
## --stage=<key> [--steps=N]` (key: "greenzone" or a story stage, StageWalkScene). It opens the stage's walk as DEBUG >
## STAGES does (DebugMenuScene.stage_walk, the only scene: the stack replaced), in the art bank and WORLD look of the run
## (`--art=`, `--world=`, else the saved ones), walks Zampanò N steps (600 by default) on a fixed input (WALK_INPUT: the
## joystick held several ways, a light push walking, a push to the rim running, let go), one logic step and one frame per
## frame of the tree, and prints what they cost:
## - the stage's build (the World, its textures, the controls) and the first frame (the apron's cover, every chunk);
## - per logic step, the walk (StageWalkScene.update_usec: World.begin_step, the intent, the movement, World.end_step);
## - per frame, the drawing the game does (StageWalkScene.render_usec: World.render, the controls), and the whole frame
##   of the tree (the wall time from one frame to the next: the step, the frame and, with a renderer, Godot drawing it;
##   headless it draws nothing).
## Mean, 95th percentile and worst, the first frame apart, and the frames whose drawing passed SLOW_MS (the phase's
## limit; at which steps). Exit 0, or 1 on an error logged, a missing texture or a bad option (Runner). The numbers of
## phase 04's step F (docs/godot-port/STATUS.md), headless or under Xvfb (shot.sh's xvfb-run line), from the root:
##   timeout 300 godot --headless --path godot --fixed-fps 60 --audio-driver Dummy -- --runner=walk --stage=city
##   timeout 300 xvfb-run -a -s "-screen 0 1280x1024x24" godot --path godot --rendering-driver opengl3 \
##     --audio-driver Dummy --fixed-fps 60 --resolution 400x860 -- --runner=walk --stage=city --size=400x860 [--world=curved]
class_name WalkRunner
extends Runner

## Steps walked when `--steps` is not given.
const DEFAULT_STEPS: int = 600
## A frame slower than this (ms) is listed (phase 04, step F: a frame of the city under 8 ms in the container).
const SLOW_MS: float = 8.0

## The fixed input: [x, y, steps]: the joystick held with its knob at (x, y) times INPUT.JOYSTICK_RADIUS from its base
## (screen px, y down) for `steps` steps; (0, 0) lets go. A push from INPUT.STICK_RUN_AT (0.8) of the radius runs (RUN
## by the stick, the default CONTROLS), a lighter one walks. 600 steps in all, then again from the top.
const WALK_INPUT: Array = [
	[0.0, -0.6, 90],    # N, walking
	[0.7, -0.7, 90],    # NE, to the rim: running
	[0.5, 0.0, 60],     # E, walking
	[0.0, 1.0, 90],     # S, running
	[0.0, 0.0, 30],     # let go: he stops
	[-0.7, 0.0, 90],    # W, walking
	[-0.7, -0.7, 60],   # NW, running
	[0.45, 0.45, 90],   # SE, walking
]


## The joystick of `input` held as WALK_INPUT's segment `seg` says (its base where the resting joystick shows on a
## `w` x `h` view, TouchLayout.ghost_joystick_at), or let go.
static func hold_stick(input: SvInput, seg: Array, w: float, h: float) -> void:
	var x: float = float(seg[0])
	var y: float = float(seg[1])
	var j: InputTypes.JoystickState = input.joystick
	if x == 0.0 and y == 0.0:
		j.active = false
		return
	var at: SvProjection.Vec2 = TouchLayout.ghost_joystick_at(w, h, input.left_handed)
	j.active = true
	j.base_x = at.x
	j.base_y = at.y
	j.knob_x = at.x + x * Config.INPUT.JOYSTICK_RADIUS
	j.knob_y = at.y + y * Config.INPUT.JOYSTICK_RADIUS


## WALK_INPUT's segment for step `k` (from 0; the script repeats).
static func segment_at(k: int) -> Array:
	var total: int = 0
	for seg: Array in WALK_INPUT:
		total += int(seg[2])
	var at: int = k % total
	for seg: Array in WALK_INPUT:
		if at < int(seg[2]):
			return seg
		at -= int(seg[2])
	return WALK_INPUT[0]


## Times in microseconds as "mean / p95 / max ms".
static func summary(usec: PackedInt64Array) -> String:
	if usec.is_empty():
		return "none"
	var sorted: Array = StableSort.sort(Array(usec), func(a: int, b: int) -> int: return a - b)
	var sum: int = 0
	for u: int in usec:
		sum += u
	var p95: int = sorted[mini(sorted.size() - 1, floori(sorted.size() * 0.95))]
	return "%.3f / %.3f / %.3f ms" % [float(sum) / usec.size() / 1000.0, p95 / 1000.0, sorted[sorted.size() - 1] / 1000.0]


func run() -> bool:
	var key: String = args.stage
	if key == "":
		return fail("walk: --stage=<key> is missing (greenzone or a story stage: %s)" % ", ".join(StoryMaps.MAP_KEYS))
	var n: int = DEFAULT_STEPS
	if args.steps != "":
		if not args.steps.is_valid_int() or args.steps.to_int() <= 0:
			return fail("walk: --steps=%s is not a whole number above 0" % args.steps)
		n = args.steps.to_int()
	var t0: int = Time.get_ticks_usec()
	var scene: StageWalkScene = DebugMenuScene.stage_walk(game, key)
	if scene == null:
		return fail("walk: no stage \"%s\" (greenzone or %s)" % [key, ", ".join(StoryMaps.MAP_KEYS)])
	game.scenes.replace_all(scene)
	var build_usec: int = Time.get_ticks_usec() - t0
	var tree: SceneTree = Runner.tree_of()
	var w: World = scene.world
	var start_x: float = w.player.gx
	var start_y: float = w.player.gy
	# The first frame: the apron's cover and every chunk in view drawn for the first time.
	sv_step(0)
	var first_usec: int = scene.render_usec
	await tree.process_frame
	var logic: PackedInt64Array = PackedInt64Array()
	var render: PackedInt64Array = PackedInt64Array()
	var whole: PackedInt64Array = PackedInt64Array()
	var last: int = Time.get_ticks_usec()
	for k: int in n:
		WalkRunner.hold_stick(game.input, WalkRunner.segment_at(k), game.width, game.height)
		# One logic step, then one frame (GameLoop.step_now(1)); the tree draws it before the next.
		sv_step(1)
		logic.append(scene.update_usec)
		render.append(scene.render_usec)
		await tree.process_frame
		var now: int = Time.get_ticks_usec()
		whole.append(now - last)
		last = now
	game.input.joystick.active = false
	var moved: float = JsMath.hypot(w.player.gx - start_x, w.player.gy - start_y)
	print("walk %s: %d steps, %d entities, bank %s, world %s%s, view %sx%s, %s" % [key, n, w.entities.size(),
		EnvironmentArt.environment_art_bank(), game.world_look, " (curved)" if w.curve.on else "",
		JsNumber.to_str(game.width), JsNumber.to_str(game.height), DisplayServer.get_name()])
	print("  build %.1f ms; first frame %.3f ms" % [build_usec / 1000.0, first_usec / 1000.0])
	print("  logic per step (mean / p95 / max): %s" % WalkRunner.summary(logic))
	print("  render per frame: %s" % WalkRunner.summary(render))
	print("  whole frame: %s" % WalkRunner.summary(whole))
	var slow: PackedStringArray = PackedStringArray()
	for k: int in render.size():
		if render[k] > SLOW_MS * 1000.0:
			slow.append("%d (%.1f ms)" % [k, render[k] / 1000.0])
	print("  frames drawn in more than %.0f ms: %d%s" % [SLOW_MS, slow.size(),
		(" at steps " + ", ".join(slow.slice(0, 12))) if not slow.is_empty() else ""])
	print("  Zampano moved %.2f tiles (from %.2f, %.2f to %.2f, %.2f)" % [moved, start_x, start_y, w.player.gx, w.player.gy])
	var missing: PackedStringArray = Textures.textures.missing()
	check(missing.is_empty(), "no texture missing (%s)" % (", ".join(missing) if not missing.is_empty() else "none"))
	return true
