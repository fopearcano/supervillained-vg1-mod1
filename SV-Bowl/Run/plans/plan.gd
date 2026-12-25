## The plans' runner (worktrees only, never committed to the game): --maps draws every stage whole, seen from above, to --out; else the
## autopilot plays --from to --to and each walk is written with its route, foes, things and treats, its stage drawn as the walk finds it.
class_name PlanRunner
extends ScreensRunner

const PAD: int = 48


func run() -> bool:
	DirAccess.make_dir_recursive_absolute(args.out)
	if _p("maps", "") != "":
		return await _maps()
	if _p("park", "") != "":
		return await _park()
	var story: StoryFlow = game_story() as StoryFlow
	story.autopilot = Autopilot.PilotPolicy.new("first", 0.7, "knight", Autopilot.DEFAULT_POLICY.seed_value)
	Runner._clear_dir(Storage.dir)
	story.debug_reset()
	story.debug_play(_p("from", "1.1"))
	var scenes: Array = []
	var rec: Dictionary = {}
	var leg: Dictionary = {}
	var cur: StoryScene = null
	var last_walk: int = 0
	var drawn: Dictionary = {}
	var k: int = 0
	while k < 60 * 60 * 40:
		k += 1
		sv_step(1)
		if k % 600 == 0:
			await tree_of().process_frame
		var done: bool = false
		for e: Dictionary in story.play_log:
			if e["id"] == "ending" or e["id"] == _p("to", "none"):
				done = true
		if done:
			break
		if not top() is StoryScene:
			continue
		var sc: StoryScene = top() as StoryScene
		if sc != cur:
			cur = sc
			last_walk = 0
			leg = {}
			rec = {"id": sc.sub.id, "legs": []}
			scenes.append(rec)
			if sc.sub.id == _p("last", "none"):          # --last=2.1: from there the bot takes the last choice (the way through the columns)
				sc.pilot.policy.choice = "last"
		rec["time"] = sc.time
		rec["walk"] = sc.metrics["walkTime"]
		rec["mini"] = sc.metrics["miniTime"]
		var s: Step = sc.current
		while s != null and s.kind == "ResumeStep":
			s = (s as Step.ResumeStep).inner
		if not s is WalkStep:
			continue
		var walk: WalkStep = s as WalkStep
		if sc.sub.id == "6.3" and walk._def.has("onAction") and not walk.w.data.has("stragglers"):          # 6.3: Pierre's men stand from its first step on
			continue
		if walk.get_instance_id() != last_walk:
			last_walk = walk.get_instance_id()
			leg = _leg(sc, walk)
			(rec["legs"] as Array).append(leg)
			var id: String = "%s-%s" % [sc.sub.id, sc.map_key]
			if not drawn.has(id):
				drawn[id] = true
				for n: Node2D in [sc.ui_layer, sc.world.fx_layer]:
					n.visible = false
				leg["image"] = await _draw(sc.world, id, sc)
				if sc.sub.id == _p("bare", "none"):          # --bare=2.1: the same stage with nobody and nothing on it, for the board
					for e: Entity in sc.world.entities:
						if not e is PropEntity:
							e.visibility_layer = 0
					leg["bare"] = await _draw(sc.world, "bare-" + id, sc)
					for e: Entity in sc.world.entities:
						e.visibility_layer = 1
				for n: Node2D in [sc.ui_layer, sc.world.fx_layer]:
					n.visible = true
		leg["t1"] = sc.time
		leg["walk1"] = sc.metrics["walkTime"]
		leg["collected"] = walk.w.collected
		var v: Volleys = walk.w.data.get("volleys") as Volleys          # 7.2: each volley as its rings show, and where the banner stood
		if v != null and not v.rings.is_empty() and v.fallen == (leg["bolts"] as Array).size():
			var q: SvProjection.Vec2 = v.banner(sc)
			(leg["bolts"] as Array).append({"banner": [q.x, q.y], "at": v.rings.map(func(r: SvProjection.Vec2) -> Array: return [r.x, r.y])})
		if sc.sub.id == "7.3" and sc.hud._mode != null and str(walk._def.get("objective", "")).begins_with("RIDE"):          # 7.3: where Pierre is at each call
			_calls(sc, leg)
		if sc.sub.id == "2.2" and walk.w.data.has("lull"):          # 2.2: where he stood as each vow was heard, and Fulk's pauses
			_vows(sc, walk, leg)
		var men: Stragglers = walk.w.data.get("stragglers") as Stragglers          # 6.3: where a man turned back, how far he got, and where Pierre stopped
		if men != null:
			_men(sc, men, leg)
		var eyes: Lookers = walk.w.data.get("lookers") as Lookers          # 7.1: our men with their words, who looked up, and the city's people once they are out
		if eyes != null:
			leg["eyes"] = {"near": Config.STORY.LOOKERS.NEAR, "men": eyes.men.map(func(m: Lookers.Man) -> Array: return [m.def["at"][0], m.def["at"][1], m.def["busy"], m.def["looks"], m.heard, m.looks]),
				"people": eyes.people.map(func(q: RoofWatcher) -> Array: return [q.gx, q.gy, q.z]), "seen": eyes.seen.duplicate()}
		if sc.visor - float(leg.get("visor", sc.visor)) > 0.3:          # 2.1: the helmet dropped all at once, a column
			leg["knocks"] = int(leg.get("knocks", 0)) + 1
		leg["visor"] = sc.visor
		if k % 6 == 0:
			(leg["path"] as Array).append([snappedf(sc.time, 0.01), snappedf(sc.player.gx, 0.01), snappedf(sc.player.gy, 0.01)])
			for a: Dictionary in leg["actors"]:
				var who: Actor = sc.actors.get(a["name"])
				if who != null and k % 30 == 0:
					(a["path"] as Array).append([snappedf(who.gx, 0.01), snappedf(who.gy, 0.01)])
	return _write("scenes.json", scenes)


func _calls(sc: StoryScene, leg: Dictionary) -> void:
	var said: String = sc.hud._mode.label
	if said != str(leg.get("call", "NERVE - AT A WALK")):
		if not leg.has("calls"):
			leg["calls"] = []
		(leg["calls"] as Array).append([sc.actor("sbrim").gx, sc.actor("sbrim").gy, said.trim_prefix("NERVE - "), snappedf(sc.time, 0.01), sc.player.gx, sc.player.gy])
	leg["call"] = said


func _vows(sc: StoryScene, walk: WalkStep, leg: Dictionary) -> void:
	if not leg.has("vows"):
		leg["vows"] = []
		leg["pauses"] = []
		leg["rings"] = Ch2.VOW_PLACES.map(func(q: Dictionary) -> Array: return [q["at"].x, q["at"].y, q["label"]])
	var sent: float = float(sc.state["meters"]["sentiment"])
	if sent - float(leg.get("sent", sent)) >= 2.0:
		(leg["vows"] as Array).append([snappedf(sc.player.gx, 0.01), snappedf(sc.player.gy, 0.01), snappedf(sc.time, 0.01)])
	leg["sent"] = sent
	var open: bool = walk.w.data["lull"]
	if open and not bool(leg.get("open", false)):
		(leg["pauses"] as Array).append(snappedf(sc.time, 0.01))
	leg["open"] = open


func _men(sc: StoryScene, men: Stragglers, leg: Dictionary) -> void:
	if not leg.has("men"):
		leg["men"] = men.men.map(func(m: Stragglers.Man) -> Array: return [m.name, sc.actor(m.name).gx, sc.actor(m.name).gy, 2 if m.def.has("asleep") else 1])
		leg["strays"] = []
		leg["stops"] = []
	var pierre: Actor = sc.actor("pierre")
	if men.stop >= (leg["stops"] as Array).size():
		(leg["stops"] as Array).append([pierre.gx, pierre.gy])
	var out: Array = leg["strays"]
	for m: Stragglers.Man in men.men:
		var at: Array = [snappedf(sc.actor(m.name).gx, 0.01), snappedf(sc.actor(m.name).gy, 0.01)]
		var open: Array = out.filter(func(q: Dictionary) -> bool: return q["name"] == m.name and not q.has("end"))
		if m.state == "astray":
			if open.is_empty():
				open = [{"name": m.name, "path": [], "to": m.way.back()}]
				out.append(open[0])
			(open[0]["path"] as Array).append(at)
		elif not open.is_empty():
			open[0]["end"] = m.state


func _leg(sc: StoryScene, walk: WalkStep) -> Dictionary:
	var d: Dictionary = walk._def
	var out: Dictionary = {"stage": sc.map_key, "size": [sc.world.map.width, sc.world.map.height], "t0": sc.time,
		"walk0": sc.metrics["walkTime"], "path": [], "start": [sc.player.gx, sc.player.gy], "objective": str(d.get("objective", "")),
		"need": d.get("need"), "counter": str(d.get("counter", "")), "survive": d.get("survive"), "things": [], "treats": [], "actors": [], "bolts": []}
	if walk._goal != null:
		out["goal"] = [walk._goal.x, walk._goal.y, str((d["goal"] as Dictionary).get("label", ""))]
	for e: WalkStep.PickupEntity in walk._pickups:
		out["things"].append([e.gx, e.gy, str(e.def.get("label", "")), str(e.def["kind"])])
	if sc.sub.id == "7.8" and d.has("rings"):          # 7.8: what lies in the streets: the places with their lines, the rest, the big things
		out["lost"] = {"places": Ch7.LOST["places"].map(func(q: Dictionary) -> Array: return [q["at"][0], q["at"][1], q["line"]]),
			"others": Ch7.LOST["dropped"].map(func(q: Array) -> Array: return [q[1], q[2], q[0]]) + Ch7.LOST["tiles"].map(func(q: Array) -> Array: return [q[0] + 0.5, q[1] + 0.5, q[2]])}
	if walk._forage != null:
		for t: Items.Treat in walk._forage._treats:
			out["treats"].append([t.gx, t.gy])
		if walk._forage._kit != null:
			out["kit"] = [walk._forage._kit.item.gx, walk._forage._kit.item.gy, walk._forage._kit.id]
	for n: String in sc.actors:
		var a: Actor = sc.actors[n]
		var kind: String = ""
		if a.foe != null:
			kind = "cut" if a.foe.rush != null else "trick" if a.foe.trick != null else "toll" if a.foe.toll != null else "foe"
		elif a.hostile or a.sight != null:
			kind = "watch"
		out["actors"].append({"name": n, "who": a.who, "label": a.label, "at": [a.gx, a.gy], "foe": kind, "path": []})
	return out


func _maps() -> bool:
	var out: Array = []
	for key: String in _p("maps", "").split(","):
		var scene: StageWalkScene = DebugMenuScene.stage_walk(game, key)
		game.scenes.replace_all(scene)
		sv_step(2)
		for c: Node in scene.root.get_children():
			if c != scene.world.root:
				(c as CanvasItem).visible = false
		scene.world.player.off_stage = true
		var im: Dictionary = await _draw(scene.world, key)
		im["key"] = key
		im["size"] = [scene.world.map.width, scene.world.map.height]
		out.append(im)
	return _write("maps-%s.json" % _p("maps", "").split(",")[0], out)


## The whole stage drawn in tiles of one view each, put together: saved as <name>.png; [x0, y0] is the picture's corner in screen space.
## `sc`: the story scene, whose bleach (7.1) must follow the camera too, as its own render has it do.
func _draw(world: World, name_: String, sc: StoryScene = null) -> Dictionary:
	var cam: Camera = world.camera
	var keep: Array = [cam.x, cam.y, cam.prev_x, cam.prev_y, cam.bounds, cam.shake_x, cam.shake_y, cam.clamped_x, cam.clamped_y, world.camera_target]
	var vw: int = int(cam.view_w)
	var vh: int = int(cam.view_h)
	var up: int = 220 if not world.buildings.is_empty() else 90
	var x0: int = -int(world.map.height) * 16 - PAD
	var y0: int = -up
	var w: int = (int(world.map.width) + int(world.map.height)) * 16 + 2 * PAD
	var h: int = (int(world.map.width) + int(world.map.height)) * 8 + up + PAD
	var sheet: Image = Image.create_empty(w, h, false, Image.FORMAT_RGB8)
	cam.bounds = null
	cam.shake_x = 0.0
	cam.shake_y = 0.0
	cam.clamped_x = true
	cam.clamped_y = true
	for ty: int in ceili(float(h) / vh):
		for tx: int in ceili(float(w) / vw):
			cam.x = x0 + tx * vw + vw / 2.0
			cam.y = y0 + ty * vh + vh / 2.0
			cam.prev_x = cam.x
			cam.prev_y = cam.y
			world.render(1.0, 0.0)
			if sc != null:
				sc._effects.follow_bleach()
			await tree_of().process_frame
			await RenderingServer.frame_post_draw
			var im: Image = game.logical_view.get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			sheet.blit_rect(im, Rect2i(0, 0, vw, vh), Vector2i(tx * vw, ty * vh))
	sheet.save_png(args.out.path_join(name_ + ".png"))
	cam.x = keep[0]
	cam.y = keep[1]
	cam.prev_x = keep[2]
	cam.prev_y = keep[3]
	cam.bounds = keep[4]
	cam.shake_x = keep[5]
	cam.shake_y = keep[6]
	cam.clamped_x = keep[7]
	cam.clamped_y = keep[8]
	return {"file": name_ + ".png", "x0": x0, "y0": y0, "w": w, "h": h}


func _write(name_: String, what: Variant) -> bool:
	var f: FileAccess = FileAccess.open(args.out.path_join(name_), FileAccess.WRITE)
	f.store_string(JSON.stringify(what))
	f.close()
	return true


func _p(name: String, fallback: String) -> String:
	var v: Variant = args.param(name)
	return v as String if v != null else fallback


## 1.0, which the autopilot does not play: the park as the walk finds it, and where its road stands at each tenth of the way.
func _park() -> bool:
	var scene: GameScene = top() as GameScene
	if scene == null:
		push_error("the park is not on (--skip=game)")
		return false
	sv_step(2)
	scene.ui_layer.visible = false
	scene.world.fx_layer.visible = false
	var out: Dictionary = {"image": await _draw(scene.world, "1.0-greenzone"), "treats": [], "others": [], "progress": [],
		"size": [scene.world.map.width, scene.world.map.height], "start": [scene.player.gx, scene.player.gy]}
	for e: Entity in scene.entities:
		if e is Items.Treat:
			out["treats"].append([e.gx, e.gy])
		elif not e is PropEntity:
			out["others"].append([(e.get_script() as GDScript).get_global_name(), e.gx, e.gy])
	for j: int in int(scene.map.height):
		for i: int in int(scene.map.width):
			if i == j:
				out["progress"].append([i, j, scene.map.progress_at(i + 0.5, j + 0.5)])
	return _write("park.json", out)
