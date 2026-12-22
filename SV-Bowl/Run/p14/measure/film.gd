## Prompt 14's camera (worktrees only, never committed): the autopilot plays the campaign from --from to --to and the logical view is
## saved whenever a new text shows (line typed out, card, popup, notice, objective), plus every --every steps in the scenes --strip names.
class_name FilmRunner
extends ScreensRunner

var _n: int = 0


func run() -> bool:
	var story: StoryFlow = game_story() as StoryFlow
	var skill: float = JsJson.string_to_number(_p("skill", "0.7"))
	var strip: PackedStringArray = _p("strip", "").split(",", false)
	var only: PackedStringArray = _p("only", "").split(",", false)
	var every: int = int(_p("every", "30"))
	story.autopilot = Autopilot.PilotPolicy.new(args.choice if args.choice != "" else "first", skill, "alpha" if args.ending == "alpha" else "knight", 1.0)
	Runner._clear_dir(Storage.dir)
	story.debug_reset()
	for f: String in _p("flags", "").split(",", false):
		var kv: PackedStringArray = f.split(":")
		(story.state["flags"] as Dictionary)[kv[0]] = true if kv.size() < 2 else kv[1]
	story.debug_play(_p("from", "1.1"))
	var cur: StoryScene = null
	var last_step: int = 0
	var last_obj: String = ""
	var seen: Dictionary = {}
	var k: int = 0
	var due: Dictionary = {}
	while k < 60 * 60 * 60:
		k += 1
		sv_step(1)
		if k % 600 == 0:
			await tree_of().process_frame
		for e: Dictionary in story.play_log:
			if e["id"] == "ending" or e["id"] == _p("to", "none"):
				return true
		if not top() is StoryScene:
			continue
		var sc: StoryScene = top() as StoryScene
		if sc != cur:
			cur = sc
			last_step = 0
			last_obj = ""
			seen = {}
			due = {}
			StoryScene.m_log = []
		if not only.is_empty() and not only.has(sc.sub.id):
			continue
		var inner: Step = sc.current
		while inner != null and inner.kind == "ResumeStep":
			inner = (inner as Step.ResumeStep).inner
		if _p("toll", "") != "" and sc.actors.has(_p("toll", "")) and inner is WalkStep and (inner as WalkStep)._combat != null \
				and sc.actor(_p("toll", "")).foe != null and sc.actor(_p("toll", "")).foe.toll != null:
			return await _film_toll(sc, inner as WalkStep, sc.actor(_p("toll", "")))
		if _p("probe", "") != "" and sc.actors.has("girl") and inner is WalkStep:
			return await _probe_street(sc)
		if strip.has(sc.sub.id) and k % every == 0:
			await _take(sc, "strip")
		if inner != null and inner.get_instance_id() != last_step:
			last_step = inner.get_instance_id()
			if inner is DialogueSteps.SayStep or inner is DialogueSteps.AskStep:
				sc.dialogue.finish()
				await _take(sc, "say")
			elif inner is CardSteps.CardStep:
				due["card"] = k + 14
		if inner is DialogueSteps.AskStep and sc.dialogue.has_choices and not seen.has(inner):
			seen[inner] = true
			await _take(sc, "ask")
		var obj: String = ""
		for span: Variant in sc.hud._objective.content:
			obj += str((span as Dictionary).get("text", "")) if span is Dictionary else str(span)
		var obj_key: String = obj.split("  ")[0].rstrip("0123456789/ ")
		if obj != "" and obj_key != last_obj:
			last_obj = obj_key
			if not seen.has(obj_key):
				seen[obj_key] = true
				due["objective"] = k + 10
		for e: Array in StoryScene.m_log:
			if not seen.has(e[1]):
				seen[e[1]] = true
				due[e[0]] = k + 14
		StoryScene.m_log = []
		for d: String in due.keys().duplicate():
			if k >= int(due[d]):
				due.erase(d)
				await _take(sc, d)
	return fail("film: too long")


func _take(sc: StoryScene, what: String) -> void:
	await tree_of().process_frame
	await RenderingServer.frame_post_draw
	_n += 1
	var dir: String = args.out.path_join(sc.sub.id)
	DirAccess.make_dir_recursive_absolute(dir)
	var image: Image = game.logical_view.get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	image.save_png("%s/%04d_%06.2f_%s.png" % [dir, _n, sc.time, what])


func _p(name: String, fallback: String) -> String:
	var v: Variant = args.param(name)
	return v as String if v != null else fallback


## The pug's toll allowed: the other foes sent off, him left standing in the pug's reach of a spare store (test_vow_and_armour.gd's
## _stage_toll), filmed from the demand to the pug's leaving.
func _film_toll(sc: StoryScene, w: WalkStep, pug: Actor) -> bool:
	sc.pilot = null
	game.input.override = SvInput.Override.new(0.0, 0.0)
	for id: String in sc.actors:
		var f: Actor = sc.actors[id]
		if f != pug and f.foe != null:
			f.foe.routed = true
	sv_step(int(Config.COMBAT.TOLL.FIRST * 60.0) + 20)
	var map: GameMap = sc.world.map
	var spare: Array[SvProjection.Vec2] = w._toll_spare()
	var view: Depth.Rect = sc.world.camera.view_rect()
	for q: SvProjection.Vec2 in spare:
		var pug_at: SvProjection.Vec2 = SvProjection.Vec2.new(pug.gx, pug.gy)
		if JsMath.hypot(q.x - pug_at.x, q.y - pug_at.y) > Config.COMBAT.TOLL.REACH:
			continue
		for a: int in 16:
			var x: float = q.x + JsMath.cos(a * PI / 8.0) * 3.2
			var y: float = q.y + JsMath.sin(a * PI / 8.0) * 3.2
			var d: float = JsMath.hypot(x - pug_at.x, y - pug_at.y)
			if d < Config.COMBAT.TOLL.MIN + 0.3 or d > Config.COMBAT.TOLL.RANGE - 0.2 or map.circle_blocked(x, y, 0.4):
				continue
			var s: SvProjection.Vec2 = SvProjection.grid_to_screen(x, y)
			var there: Depth.Rect = Depth.Rect.new(s.x - view.w / 2.0, s.y - view.h / 2.0, view.w, view.h)
			if Toll.toll_target(map, pug_at, SvProjection.Vec2.new(x, y), Toll.stores_in_view(spare, there)) == null:
				continue
			sc.player.set_grid_position(x, y)
			for k: int in 40:
				sv_step(1)
				if pug.foe.toll.phase != "ready":
					for j: int in 40:
						await _take(sc, "toll-" + pug.foe.toll.phase)
						sv_step(12)
					return true
	return fail("film: no toll could be staged")


## 7.8's street: which ground shows a dog (d: 28 x 28 px) and a big man (m: 44 x 84 px) past the buildings: per tile centre, the tenth of
## his box that is covered by the building columns in front, '.' for none, '#' where nobody can stand. Then, with --layout=name:x:y,...
## the actors placed so and filmed.
func _probe_street(sc: StoryScene) -> bool:
	for id: String in sc.actors:
		print("actor %s %s at %.2f %.2f rect %s" % [id, sc.actor(id).animator.key, sc.actor(id).gx, sc.actor(id).gy, [sc.actor(id).screen_rect().w, sc.actor(id).screen_rect().h]])
	if _p("probe", "") == "map":
		for box: Array in [["dog", 28.0, 28.0], ["man", 44.0, 84.0]]:
			print("-- ", box[0], "  x 38..60 by 1, y 38..60 by 1")
			for yy: int in range(38, 60):
				var line: String = "%2d " % yy
				for xx: int in range(38, 60):
					line += _cover(sc, xx + 0.5, yy + 0.5, box[1], box[2]) + " "
				print(line)
	if _p("layout", "") != "":
		sc.pilot = null
		game.input.override = SvInput.Override.new(0.0, 0.0)
		for one: String in _p("layout", "").split(","):
			var f: PackedStringArray = one.split(":")
			var e: Entity = sc.player if f[0] == "player" else sc.actor(f[0])
			e.set_grid_position(f[1].to_float(), f[2].to_float())
			if e is Actor:
				(e as Actor).set_behavior({"kind": "idle", "face": f[3] if f.size() > 3 else "S"})
		sc.world.snap_camera()
		for k: int in 3:
			sv_step(30)
			await _take(sc, "layout")
	return true


func _cover(sc: StoryScene, x: float, y: float, w: float, h: float) -> String:
	if sc.world.map.circle_blocked(x, y, 0.3):
		return "#"
	var s: SvProjection.Vec2 = SvProjection.grid_to_screen(x, y)
	var rect: Depth.Rect = Depth.Rect.new(s.x - w / 2.0, s.y - h, w, h)
	var subject: Depth.Sortable = Depth.Sortable.new(x, y, 0.0, 9007199254740991)
	var front: Array[Depth.Rect] = []
	for e: Entity in sc.world.entities:
		if e is BuildingColumn and Depth.occludes(e, e.screen_rect(), subject, rect):
			front.append(e.screen_rect())
	var hit: int = 0
	for i: int in 10:
		for j: int in 10:
			var px: float = rect.x + (i + 0.5) * w / 10.0
			var py: float = rect.y + (j + 0.5) * h / 10.0
			for r: Depth.Rect in front:
				if px >= r.x and px < r.x + r.w and py >= r.y and py < r.y + r.h:
					hit += 1
					break
	return "." if hit == 0 else str(mini(9, floori(hit / 10.0)))
