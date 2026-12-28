## Port of src/ui/screens/pauseScene.ts
## The Green Zone walk's pause menu (MENU button, Esc, or app sent to background): RESUME, RESTART,
## SKIP SCENE (only when given: the walk played as the story's 1.0, and DEV.SKIP_SCENE), SOUND,
## MUSIC, SOUNDS, CONTROLS (the same CONTROLS screen as OPTIONS and the story's pause), QUIT TO TITLE.
##
## The TS `actions` object (SoundActions and the menu's own) is a Dictionary of Callables with snake_case keys: the
## sound rows' (sound_items.gd: `toggle_sound`, `muted`, `music`, `cycle_music`, `sounds`, `cycle_sounds`), `resume`,
## `restart`, `skip` (optional: absent, null or an empty Callable is the TS's undefined, no row), `controls`, `quit`.
## `box`, `title`, `menu`, `actions` (private in the TS) are readable (scripts and tests read `menu.rows`).
class_name PauseScene
extends Overlay

var box: SvGraphics = SvGraphics.new()
var title: PixelText = Overlay.big("PAUSED", Retro.C.yellow, 2)
var menu: Menu
var actions: Dictionary


func _init(p_game: Game, p_actions: Dictionary) -> void:
	super(p_game, 0.5)
	_taps = TapGuard.new(true)
	kind = "PauseScene"
	actions = p_actions
	var items: Array[Menu.MenuItem] = [
		Menu.item("RESUME", p_actions["resume"], Retro.C.green),
		Menu.item("RESTART", p_actions["restart"], Retro.C.yellow),
	]
	# SKIP SCENE, a development aid (DEV.SKIP_SCENE): no row without it.
	var skip: Variant = p_actions.get("skip")
	if skip is Callable and not (skip as Callable).is_null():
		items.append(Menu.item("SKIP SCENE", skip, "#9aa4c0"))
	items.append_array(SoundItems.sound_items(p_actions, func() -> void: menu.refresh_labels()))
	items.append(Menu.item("CONTROLS", p_actions["controls"], Retro.C.green))
	items.append(Menu.item("QUIT TO TITLE", p_actions["quit"], Retro.C.pink))
	menu = Menu.new(items, 132, 18, 6)
	root.add_child(box)
	root.add_child(title)
	root.add_child(menu.root)


func layout() -> void:
	if Display.is_landscape(w, h):
		# Sideways: the rows in columns if they need them, in the middle; the box covers the whole
		# view, the HUD's band included (a smaller one's edge would cut through the HUD's texts).
		var room: float = h - 8 - 36 - 10
		var side_bh: float = 36 + menu.height_within(room) + 10
		var side_top: float = JsMath.max(4, JsMath.round(h / 2 - side_bh / 2))
		box.clear()
		Retro.retro_box(box, GreenZoneHudLayout.COVER_INSET, GreenZoneHudLayout.COVER_INSET,
			w - GreenZoneHudLayout.COVER_INSET * 2, h - GreenZoneHudLayout.COVER_INSET * 2, Retro.C.red, Retro.C.yellow,
			0.6)
		title.position = Vector2(JsMath.round(w / 2), side_top + 18)
		menu.layout(w / 2, side_top + 36, room)
		return
	var bh: float = 36 + menu.content_height + 10
	var top: float = JsMath.round(h / 2 - bh / 2)
	box.clear()
	Retro.retro_box(box, JsMath.round(w / 2 - 78), top, 156, bh, Retro.C.red, Retro.C.yellow, 0.6)
	title.position = Vector2(JsMath.round(w / 2), top + 18)
	menu.layout(w / 2, top + 36)


## Android Back: RESUME.
func back() -> void:
	(actions["resume"] as Callable).call()


func update(dt: float) -> void:
	super.update(dt)
	var input: SvInput = game.input
	if input.consume("menu") or input.consume("back"):
		(actions["resume"] as Callable).call()
		return
	# Godot-only: the second tap of a double tap on a question's NO, or on CONTROLS' BACK, picks nothing here.
	_taps.update(dt, game)
	menu.update(dt, input)
