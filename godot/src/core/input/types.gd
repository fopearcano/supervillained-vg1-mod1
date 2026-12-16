## Port of src/core/input/types.ts
## The input vocabulary: actions, gestures, the on-screen buttons, the joystick, taps.
##
## The TS union types are Strings here (`Action`, `Gesture`; a `GestureAction` is an Action, "runToggle", or "" for the
## TS null); the TS interfaces are inner classes (RefCounted, fields in snake_case), each with a constructor taking its
## fields in the TS order (`{ x, y }` literals become `InputTypes.Tap.new(x, y)`...).
class_name InputTypes
extends RefCounted

## The TS type Action:
## - `action`: the round action button (J / X): BARK in the Green Zone; in the story whatever its
##   mode is (the scene's own action, BARK, SWORD or SHIELD; see StoryScene.actionMode).
## - `bark`, `strike` (sword), `guard` (shield): those three directly (B, U, I).
## - `switch`: the next mode of the action button (Q / Tab, the small switcher button).
const ACTIONS: Array[String] = [
	"pee",
	"action",
	"bark",
	"strike",
	"guard",
	"switch",
	"run",
	"menu",
	"confirm",
	"back",
	"up",
	"down",
	"left",
	"right",
]

## The TS type Gesture.
const GESTURES: Array[String] = ["swipeUp", "swipeDown", "doubleTap"]

## What a gesture does: an action, or "runToggle" (RUN on / off); "" stands for the TS null. (The TS type
## GestureAction.)

## The TS interface GestureEvent.
class GestureEvent extends RefCounted:
	var kind: String
	## Where it happened (logical px): the start of a swipe, the second tap.
	var x: float
	var y: float
	## Increases with every gesture (so a view can tell a new one from the last).
	var seq: int

	func _init(p_kind: String = "", p_x: float = 0.0, p_y: float = 0.0, p_seq: int = 0) -> void:
		kind = p_kind
		x = p_x
		y = p_y
		seq = p_seq

## The TS interface VirtualButton.
class VirtualButton extends RefCounted:
	var id: String
	var action: String
	## Circle hit area in logical px.
	var x: float
	var y: float
	var r: float
	var enabled: bool
	## Visual pressed state (held).
	var pressed: bool

	func _init(p_id: String = "", p_action: String = "", p_x: float = 0.0, p_y: float = 0.0, p_r: float = 0.0,
			p_enabled: bool = false, p_pressed: bool = false) -> void:
		id = p_id
		action = p_action
		x = p_x
		y = p_y
		r = p_r
		enabled = p_enabled
		pressed = p_pressed

## The TS interface JoystickState.
class JoystickState extends RefCounted:
	var active: bool
	var base_x: float
	var base_y: float
	var knob_x: float
	var knob_y: float

	func _init(p_active: bool = false, p_base_x: float = 0.0, p_base_y: float = 0.0, p_knob_x: float = 0.0,
			p_knob_y: float = 0.0) -> void:
		active = p_active
		base_x = p_base_x
		base_y = p_base_y
		knob_x = p_knob_x
		knob_y = p_knob_y

## The TS interface Tap.
class Tap extends RefCounted:
	var x: float
	var y: float

	func _init(p_x: float = 0.0, p_y: float = 0.0) -> void:
		x = p_x
		y = p_y

## A rectangle of the screen in logical px: where the joystick may appear, where gestures are read. (The TS interface
## Zone, its fields readonly: a zone is replaced whole, never changed.)
class Zone extends RefCounted:
	var x: float
	var y: float
	var w: float
	var h: float

	func _init(p_x: float = 0.0, p_y: float = 0.0, p_w: float = 0.0, p_h: float = 0.0) -> void:
		x = p_x
		y = p_y
		w = p_w
		h = p_h
