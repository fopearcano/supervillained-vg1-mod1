## Port of src/story/steps/stage.ts
## Script vocabulary: the stage, its actors and how they move.
##
## (A module of step factories: `class_name StageSteps`, its functions static (s.gd gives them to the scripts). Every
## step but `move` is a `call` (ControlSteps.call_fn: kind "Object"); `move`'s object literal is the inner class
## `MoveStep` (kind "Object"), its closure's `let target`, `let a`, `let t` the step's members (godot/CLAUDE.md, rule 7).
## A MapKey, a Who, a Dir8 and a PlayableCharacterKey are Strings; a Point is a SvProjection.Vec2, a TS `string | Point`
## a Variant holding a String (a marker) or a Vec2; a Behavior a Dictionary (as entities/actor.gd has it); StageOptions
## the Dictionary of story/engine/context.gd ("skin", "skinKey", "at", "face"). `stage`'s actors are Dictionaries with
## the TS's keys ("name", "who", "at", and "face", "behavior" where given). An optional TS parameter with no default
## (`actor`'s `behavior` and `face`) is a Variant null for the TS's undefined; StoryScene.add_actor takes a face "" for
## none. Renamed (GDScript names): `moveAsync` is `move_async`; the parameter `name` is `actor_name`. The TS's `void
## ensureCharacters([skin])` (asynchronous: the sheet comes later) is Build.ensure_characters, synchronous here (as
## StoryStage's own). A TS throw for an unknown actor (`ctx.actor(name)`, then a member of undefined) is StoryScene's
## push_error and, here, nothing done to the missing actor (godot/CLAUDE.md, rule 6): `move` of one waits out its time
## limit.)
class_name StageSteps
extends RefCounted


## `move`'s object literal: sends an actor (or Zampanò) to a spot and waits until it arrives.
class MoveStep extends Step:
	var actor_name: String
	## A marker (String) or a point (Vec2).
	var to: Variant
	var speed: float
	var run: bool
	var target: SvProjection.Vec2 = SvProjection.Vec2.new(0, 0)
	var a: Actor = null
	var t: float = 0.0

	func _init(p_actor_name: String, p_to: Variant, p_speed: float, p_run: bool) -> void:
		actor_name = p_actor_name
		to = p_to
		speed = p_speed
		run = p_run

	func start(ctx: StoryScene) -> void:
		t = 0.0
		target = ctx.marker(to)
		ctx.check_spot(target, "%s's move" % actor_name)
		if actor_name == "zampano":
			return
		a = ctx.actor(actor_name)
		if a != null:
			a.set_behavior({"kind": "goto", "to": target, "speed": speed, "run": run})

	func update(dt: float, ctx: StoryScene) -> String:
		t += dt
		if actor_name == "zampano":
			var p: Zampano = ctx.player
			var dx: float = target.x - p.gx
			var dy: float = target.y - p.gy
			var d: float = JsMath.hypot(dx, dy)
			if d < 0.2 or t > 8:
				p.set_intent(0, 0)
				return "done"
			# Scripted walk: feed a screen-space intent toward the target.
			var sx: float = dx - dy
			var sy: float = (dx + dy) / 2
			# `Math.hypot(sx, sy) || 1`
			var l: float = JsMath.hypot(sx, sy)
			if l == 0.0 or is_nan(l):
				l = 1.0
			var how: Variant = "scripted" if run else false
			p.set_intent((sx / l) * (1.0 if run else 0.7), (sy / l) * (1.0 if run else 0.7), how)
			return "running"
		# (`a!.arrived`: an unknown actor, which the TS's start threw on, only waits out the time limit here.)
		return "done" if (a != null and a.arrived) or t > 8 else "running"


## Builds the stage (map) and places actors.
static func stage(map: String, actors: Array = [], opts: Dictionary = {}) -> Step:
	var run: Callable = func(ctx: StoryScene) -> void:
		ctx.set_stage(map, opts)
		for a: Dictionary in actors:
			ctx.add_actor(a["name"], a["who"], a["at"], a.get("behavior"), StageSteps._face_or_none(a.get("face")))
	return ControlSteps.call_fn(run)


static func actor(actor_name: String, who: String, at: Variant, behavior: Variant = null, face_dir: Variant = null) -> Step:
	var run: Callable = func(ctx: StoryScene) -> void:
		ctx.add_actor(actor_name, who, at, behavior, StageSteps._face_or_none(face_dir))
	return ControlSteps.call_fn(run)


static func behave(actor_name: String, behavior: Dictionary) -> Step:
	var run: Callable = func(ctx: StoryScene) -> void:
		var a: Actor = ctx.actor(actor_name)
		if a != null:
			a.set_behavior(behavior)
	return ControlSteps.call_fn(run)


static func remove(actor_name: String) -> Step:
	return ControlSteps.call_fn(func(ctx: StoryScene) -> void: ctx.remove_actor(actor_name))


## Moves an actor (or Zampanò with name 'zampano') to a marker and waits until it arrives.
static func move(actor_name: String, to: Variant, speed: float = 2.4, run: bool = false) -> Step:
	return MoveStep.new(actor_name, to, speed, run)


## Moves without waiting (fire and forget).
static func move_async(actor_name: String, to: Variant, speed: float = 2.4, run: bool = false) -> Step:
	var go: Callable = func(ctx: StoryScene) -> void:
		var target: SvProjection.Vec2 = ctx.marker(to)
		ctx.check_spot(target, "%s's move" % actor_name)
		var a: Actor = ctx.actor(actor_name)
		if a != null:
			a.set_behavior({"kind": "goto", "to": target, "speed": speed, "run": run})
	return ControlSteps.call_fn(go)


static func face(actor_name: String, dir: String) -> Step:
	var run: Callable = func(ctx: StoryScene) -> void:
		if actor_name == "zampano":
			ctx.player.face(dir)
		else:
			var a: Actor = ctx.actor(actor_name)
			if a != null:
				a.face(dir)
	return ControlSteps.call_fn(run)


## Changes the controller's dog skin. This does not author a new playable campaign section.
static func skin(key: String) -> Step:
	var run: Callable = func(ctx: StoryScene) -> void:
		var worn: String = ctx.costume(key)
		Build.ensure_characters([worn])
		ctx.player.set_skin(worn)
	return ControlSteps.call_fn(run)


## (`anim`: "bark" or "hurt".)
static func emote(actor_name: String, anim: String = "bark") -> Step:
	var run: Callable = func(ctx: StoryScene) -> void:
		if actor_name == "zampano":
			ctx.player.start_action("bark" if anim == "bark" else "hurt", 0.5)
		else:
			var a: Actor = ctx.actor(actor_name)
			if a != null:
				a.emote(anim)
	return ControlSteps.call_fn(run)


## A face as StoryScene.add_actor takes it: the Dir8, or "" for none (the TS's undefined).
static func _face_or_none(face_dir: Variant) -> String:
	return str(face_dir) if face_dir != null else ""
