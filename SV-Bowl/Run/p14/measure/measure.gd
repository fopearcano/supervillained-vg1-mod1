## Prompt 14's measurement runner (worktrees only, never committed): the autopilot plays the campaign as the playtest does, and every
## step, popup, notice and objective that ran is written with its time, per scene, to --out=<json>.
class_name MeasureRunner
extends PlaytestRunner


func run() -> bool:
	var story: StoryFlow = _story()
	var skill: float = JsJson.string_to_number(_flag("skill", "0.7"))
	var ending: String = "alpha" if args.ending == "alpha" else "knight"
	var choice: String = args.choice if ["first", "last", "random"].has(args.choice) else "first"
	story.autopilot = Autopilot.PilotPolicy.new(choice, skill, ending, Autopilot.DEFAULT_POLICY.seed_value)
	Runner._clear_dir(Storage.dir)
	story.debug_reset()
	story.debug_play(_flag("from", "1.1"))
	var scenes: Array = []
	var cur: StoryScene = null
	var rec: Dictionary = {}
	var last_step: int = 0
	var last_obj: String = ""
	var done: bool = false
	var guard: int = 0
	while not done and guard < 60 * 60 * 90:
		for k: int in 600:
			guard += 1
			sv().call("step", 1)
			var top_scene: SvScene = sv().call("top")
			if not top_scene is StoryScene:
				continue
			var sc: StoryScene = top_scene
			if sc != cur:
				cur = sc
				last_step = 0
				last_obj = ""
				rec = {"id": sc.sub.id, "first_control": -1.0, "events": [], "time": 0.0}
				scenes.append(rec)
				StoryScene.m_log = rec["events"]
			var inner: Step = sc.current
			while inner != null and inner.kind == "ResumeStep":
				inner = (inner as Step.ResumeStep).inner
			if float(rec["first_control"]) < 0.0 and sc.controls_wanted:
				rec["first_control"] = sc.time
			if inner != null and inner.get_instance_id() != last_step:
				last_step = inner.get_instance_id()
				(rec["events"] as Array).append(_event(inner, sc))
			var obj: String = _text_of(sc.hud._objective)
			if obj != last_obj:
				last_obj = obj
				if obj != "":
					(rec["events"] as Array).append(["objective", obj, sc.time])
			rec["time"] = sc.time
			rec["walk"] = sc.metrics["walkTime"]
			rec["mini"] = sc.metrics["miniTime"]
			rec["choices"] = (sc.metrics["choices"] as Array).duplicate()
			rec["flags"] = (sc.state["flags"] as Dictionary).duplicate(true)
			rec["meters"] = (sc.state["meters"] as Dictionary).duplicate(true)
			rec["treats"] = (sc.state["belly"] as Dictionary)["treats"]
		for e: Dictionary in story.play_log:
			if e["id"] == "ending" or e["id"] == _flag("to", "none"):
				done = true
		await tree_of().process_frame
	var cards: Array = []
	for ch: CampaignTypes.ChapterDef in Chapters.CHAPTERS:
		for s: CampaignTypes.SubLevelDef in ch.sub_levels:
			cards.append({"id": s.id, "happens": s.happens, "intro": ch.intro if ch.sub_levels[0] == s else "",
				"professor": ch.professor if ch.sub_levels[-1] == s else ""})
	var f: FileAccess = FileAccess.open(args.out, FileAccess.WRITE)
	f.store_string(JSON.stringify({"scenes": scenes, "cards": cards, "draws": SvRandom.draws, "cps": Config.STORY.TEXT_CPS["normal"]})) 
	f.close()
	return done


func _event(s: Step, sc: StoryScene) -> Array:
	if s is DialogueSteps.SayStep:
		var y: DialogueSteps.SayStep = s
		return ["say", y._text, sc.time, y._speaker, bool(y._opts.get("remembered", false))]
	if s is DialogueSteps.AskStep:
		var a: DialogueSteps.AskStep = s
		var labels: Array = []
		for o: Dictionary in a._options:
			labels.append(o["label"])
		return ["ask", a._prompt, sc.time, a._speaker, labels]
	if s is CardSteps.CardStep:
		var c: CardSteps.CardStep = s
		return ["card", c._big + (" / " + c._small if c._small != "" else ""), sc.time, c._timing.seconds, str(c._opts.get("above", ""))]
	return ["step", s.kind, sc.time]


func _text_of(t: PixelText) -> String:
	var out: String = ""
	for span: Variant in t.content if t.content is Array else [t.content]:
		out += str((span as Dictionary).get("text", "")) if span is Dictionary else str(span)
	return out
