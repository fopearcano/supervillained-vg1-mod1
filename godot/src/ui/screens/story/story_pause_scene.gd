## Port of src/ui/screens/story/storyPauseScene.ts
## Story pause menu: RESUME, RESTART SCENE, SKIP SCENE (only when given: DEV.SKIP_SCENE), WONDERS
## BOOK, SOUND, TEXT, CONTROLS, QUIT TO TITLE.
##
## The TS `actions` object is a Dictionary of Callables with snake_case keys: `resume`, `restart`, `book`, `sound`,
## `muted` () -> bool, `text_speed`, `text_speed_label` () -> String, `controls`, `skip` (optional: absent, null or an
## empty Callable is the TS's undefined, no row, as PauseScene does), `menu`. `dim`, `box`, `title`, `menu`, `game`,
## `actions` (private in the TS) are readable (tests and automation read `menu.rows`). The SOUND and TEXT rows'
## closures reach the menu through a small scope Dictionary filled once the menu is made (the TS's `this.menu`), so
## they hold no reference to the scene.
class_name StoryPauseScene
extends SvScene

var dim: SvGraphics = SvGraphics.new()
var box: SvGraphics = SvGraphics.new()
var title: PixelText = PixelText.new("PAUSED", {"color": Retro.C.yellow, "scale": 2.0, "outline": "#120818",
	"glow": "self", "glow_alpha": 0.3}).set_origin(0.5)
var menu: Menu
var game: Game
var actions: Dictionary
var _taps: Overlay.TapGuard = Overlay.TapGuard.new(true)


func _init(p_game: Game, p_actions: Dictionary) -> void:
	root = Node2D.new()
	pauses_below = true
	kind = "StoryPauseScene"
	game = p_game
	actions = p_actions
	var scope: Dictionary = {"menu": null}
	var items: Array[Menu.MenuItem] = [
		Menu.item("RESUME", p_actions["resume"], Retro.C.green),
		Menu.item("RESTART SCENE", p_actions["restart"], Retro.C.yellow),
	]
	# SKIP SCENE, a development aid (DEV.SKIP_SCENE): no row without it.
	var skip: Variant = p_actions.get("skip")
	if skip is Callable and not (skip as Callable).is_null():
		items.append(Menu.item("SKIP SCENE", skip, "#9aa4c0"))
	items.append(Menu.item("WONDERS BOOK", p_actions["book"], Retro.C.pink))
	var sound_label: Callable = func() -> String:
		return "SOUND: OFF" if bool((p_actions["muted"] as Callable).call()) else "SOUND: ON"
	var sound_action: Callable = func() -> void:
		(p_actions["sound"] as Callable).call()
		(scope["menu"] as Menu).refresh_labels()
	items.append(Menu.item(sound_label, sound_action, Retro.C.cyan))
	var text_label: Callable = func() -> String:
		return "TEXT: %s" % str((p_actions["text_speed_label"] as Callable).call())
	var text_action: Callable = func() -> void:
		(p_actions["text_speed"] as Callable).call()
		(scope["menu"] as Menu).refresh_labels()
	items.append(Menu.item(text_label, text_action, Retro.C.cyan))
	items.append(Menu.item("CONTROLS", p_actions["controls"], Retro.C.green))
	items.append(Menu.item("QUIT TO TITLE", p_actions["menu"], Retro.C.white))
	menu = Menu.new(items, 140, 16, 4)
	scope["menu"] = menu
	root.add_child(dim)
	root.add_child(box)
	root.add_child(title)
	root.add_child(menu.root)


func resize(w: float, h: float) -> void:
	dim.clear().rect(0, 0, w, h).fill(0x000000, 0.55)
	if Display.is_landscape(w, h):
		# Sideways: the rows in two columns (their usual gaps, room for the thumbs), fewer if the
		# screen is too short even for that.
		var per: float = ceilf(menu.count / 2.0)
		var room: float = JsMath.min(h - 8 - 32 - 12, per * 16 + (per - 1) * 4)
		var mw: float = menu.width_within(room)
		var side_bh: float = 32 + menu.height_within(room) + 12
		var bw: float = JsMath.max(160, mw + 24)
		# Clear of the dialogue box's speaker, and dark enough that no notice shows through PAUSED.
		var side_top: float = StoryHudLayout.sideways_pause_top(h, side_bh)
		box.clear()
		Retro.retro_box(box, JsMath.round(w / 2 - bw / 2), side_top, bw, side_bh, Retro.C.red, Retro.C.yellow,
			StoryHudLayout.SIDEWAYS_PAUSE.ALPHA)
		title.position = Vector2(JsMath.round(w / 2), side_top + 16)
		menu.layout(w / 2, side_top + 32, room)
		return
	var bh: float = 36 + menu.content_height + 10
	var top: float = JsMath.round(h / 2 - bh / 2)
	box.clear()
	Retro.retro_box(box, JsMath.round(w / 2 - 80), top, 160, bh, Retro.C.red, Retro.C.yellow, 0.65)
	title.position = Vector2(JsMath.round(w / 2), top + 16)
	menu.layout(w / 2, top + 32)


## Android Back: RESUME.
func back() -> void:
	(actions["resume"] as Callable).call()


func update(dt: float) -> void:
	var input: SvInput = game.input
	if input.consume("menu") or input.consume("back"):
		(actions["resume"] as Callable).call()
		return
	# Godot-only: the second tap of a double tap on a question's NO, or on CONTROLS' BACK, picks nothing here.
	_taps.update(dt, game)
	menu.update(dt, input)
