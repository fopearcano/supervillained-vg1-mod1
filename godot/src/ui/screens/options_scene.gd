## Port of src/ui/screens/optionsScene.ts
## OPTIONS from the title: sound on/off, music and sounds levels, CONTROLS, ART, WORLD, LANDSCAPE; in the full
## game also the story's DIFFICULTY and text speed, replaying levels and the book (MoreOptions).
##
## The TS interfaces `OptionsActions` (with `SoundActions`) and `MoreOptions` are one Dictionary, `actions`, of
## Callables with snake_case keys: the sound rows' (sound_items.gd: `toggle_sound`, `muted`, `music`, `cycle_music`,
## `sounds`, `cycle_sounds`), `controls`, `new_art` (-> bool), `toggle_art`, `world_look` (-> String), `cycle_world`,
## `landscape` (-> bool), `toggle_landscape`, `back`; and MoreOptions' optional `settings` and `screens`, each an
## Array of Menu.MenuItem. Renamed: `worldLabel` is the static `OptionsScene.world_label`; the private `onBack` is
## `_on_back`. `menu` and `heading` (private in the TS) are readable: scripts read `menu.rows`; `actions` keeps the
## Dictionary it was built with.
class_name OptionsScene
extends Overlay

var heading: PixelText = Overlay.big("OPTIONS", Retro.C.yellow, 2)
var menu: Menu
var actions: Dictionary
var _on_back: Callable


## The WORLD row's label for `look`.
static func world_label(look: String) -> String:
	return "WORLD: FLAT" if look == "flat" else ("WORLD: CURVED" if look == "curved" else "WORLD: GLOBE")


func _init(p_game: Game, p_actions: Dictionary) -> void:
	# Nearly opaque: the title's own buttons must not show through.
	super(p_game, 0.94)
	kind = "OptionsScene"
	actions = p_actions
	_on_back = p_actions["back"]
	# A row whose label is a function is redrawn after its action (MoreOptions).
	var more: Callable = func(rows: Variant) -> Array[Menu.MenuItem]:
		var out: Array[Menu.MenuItem] = []
		if rows == null:
			return out
		for r: Menu.MenuItem in (rows as Array):
			if r.label is Callable:
				var row: Menu.MenuItem = r
				out.append(Menu.item(row.label, func() -> void:
					row.action.call()
					menu.refresh_labels(), row.color))
			else:
				out.append(r)
		return out
	var items: Array[Menu.MenuItem] = []
	items.append_array(SoundItems.sound_items(p_actions, func() -> void: menu.refresh_labels()))
	items.append_array(more.call(p_actions.get("settings")))
	items.append(Menu.item("CONTROLS", p_actions["controls"], Retro.C.green))
	items.append_array(more.call(p_actions.get("screens")))
	items.append(Menu.item(
		func() -> String: return "ART: NEW (TEST)" if (p_actions["new_art"] as Callable).call() else "ART: CURRENT",
		func() -> void:
			(p_actions["toggle_art"] as Callable).call()
			menu.refresh_labels(),
		Retro.C.cyan,
	))
	items.append(Menu.item(
		func() -> String: return OptionsScene.world_label((p_actions["world_look"] as Callable).call()),
		func() -> void:
			(p_actions["cycle_world"] as Callable).call()
			menu.refresh_labels(),
		Retro.C.cyan,
	))
	items.append(Menu.item(
		func() -> String: return "LANDSCAPE: ON" if (p_actions["landscape"] as Callable).call() else "LANDSCAPE: OFF",
		func() -> void:
			(p_actions["toggle_landscape"] as Callable).call()
			menu.refresh_labels(),
		Retro.C.cyan,
	))
	items.append(Menu.item("BACK", p_actions["back"], Retro.C.white))
	menu = Menu.new(items, 160, 18, 6)
	root.add_child(heading)
	root.add_child(menu.root)


func layout() -> void:
	# A third of the way down, raised on short screens so the last row (BACK) stays on screen;
	# on the shortest, the rows close up, and the heading makes way when columns would not fit
	# across (options_place).
	var p: OptionsLayout.OptionsPlace = OptionsLayout.options_place(w, h,
		func(room: float) -> float: return menu.width_within(room),
		func(room: float) -> float: return menu.height_within(room))
	heading.visible = p.heading_y != null
	if p.heading_y != null:
		heading.position = Vector2(JsMath.round(w / 2), float(p.heading_y))
	menu.layout(w / 2, p.top, p.room)


## Android Back: BACK to the title.
func back() -> void:
	_on_back.call()


func update(dt: float) -> void:
	super.update(dt)
	# Escape does what Android Back does.
	if game.input.consume("back"):
		back()
		return
	if menu_listens(dt):
		menu.update(dt, game.input)
