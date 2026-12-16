## Port of src/ui/screens/soundItems.ts
## The SOUND, MUSIC and SOUNDS rows shared by OPTIONS and the walk's pause.
##
## The TS interface `SoundActions` (what the rows read and do) is a Dictionary of Callables with the keys
## `toggle_sound`, `muted` (-> bool), `music` (-> float), `cycle_music`, `sounds` (-> float), `cycle_sounds` (the TS
## `toggleSound`, `muted`, `music`, `cycleMusic`, `sounds`, `cycleSounds`). Renamed: `soundItems` is
## `SoundItems.sound_items`.
class_name SoundItems
extends RefCounted


## The SOUND: ON/OFF, MUSIC: x and SOUNDS: x rows; `refresh` redraws the labels after a change.
static func sound_items(actions: Dictionary, refresh: Callable) -> Array[Menu.MenuItem]:
	var row: Callable = func(label: Callable, change: Callable) -> Menu.MenuItem:
		return Menu.item(label, func() -> void:
			change.call()
			refresh.call(), Retro.C.cyan)
	# The labels read `actions` when they are drawn (the TS `actions.muted()`); the changes are taken now.
	var out: Array[Menu.MenuItem] = [
		row.call(func() -> String: return "SOUND: OFF" if (actions["muted"] as Callable).call() else "SOUND: ON",
			actions["toggle_sound"]),
		row.call(func() -> String: return "MUSIC: %s" % Format.level_label((actions["music"] as Callable).call()),
			actions["cycle_music"]),
		row.call(func() -> String: return "SOUNDS: %s" % Format.level_label((actions["sounds"] as Callable).call()),
			actions["cycle_sounds"]),
	]
	return out
