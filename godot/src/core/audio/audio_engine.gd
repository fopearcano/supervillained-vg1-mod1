## STUB until phase 03
## The stub of the port of src/core/audio/engine.ts (FILES.md target: this file): the AudioEngine's members that Game and the phase 02 screens use
## (docs/godot-port/FILES.md, "Stubs"), doing nothing: no sound plays before phase 03 ports the engine (it stays
## silent, as the TS engine is while audio is locked, before the first tap).
class_name AudioEngine
extends RefCounted

var _settings: Settings


func _init(settings: Settings) -> void:
	_settings = settings


## The TS applySettings: the buses follow SOUND, MUSIC and SOUNDS. Nothing to set yet.
func apply_settings(s: Settings) -> void:
	_settings = s


## The TS play(name, opts): a sound effect; returns its Voice, or null when nothing plays (always, for now).
func play(_name: String, _opts: Dictionary = {}) -> Variant:
	return null
