## Port of src/ui/screens/confirmScene.ts
## A yes/no question, NO selected first: NEW GAME over a saved story, and the menus' RESTART / SKIP
## SCENE / QUIT TO TITLE / RETRY (the pauses, Level End, Game Over: core/flow/confirmOver.ts).
##
## The TS `actions` object is a Dictionary `{"yes": Callable, "no": Callable, "yes_label"?: String,
## "no_label"?: String}` (the TS `yesLabel`, `noLabel`). The private `heading`, `text`, `menu` are readable (scripts and
## tests read them); the private `onNo` is `_on_no`.
class_name ConfirmScene
extends Overlay

var heading: PixelText
var text: PixelText
var menu: Menu
var _on_no: Callable


func _init(p_game: Game, title: String, p_text: String, actions: Dictionary) -> void:
	super(p_game, 0.92)
	kind = "ConfirmScene"
	_on_no = actions["no"]
	heading = Overlay.big(title, Retro.C.yellow, 1)
	text = PixelText.new(p_text, {"color": Retro.C.white, "shadow": "#000000", "align": "center", "max_width": 180,
		"line_gap": 3}).set_origin(0.5, 0)
	var yes_label: Variant = actions.get("yes_label")
	var no_label: Variant = actions.get("no_label")
	var items: Array[Menu.MenuItem] = [
		Menu.item(yes_label if yes_label != null else "YES", actions["yes"], Retro.C.green),
		Menu.item(no_label if no_label != null else "NO", actions["no"], Retro.C.pink),
	]
	menu = Menu.new(items, 140, 18, 6)
	menu.selected = 1
	root.add_child(heading)
	root.add_child(text)
	root.add_child(menu.root)


func layout() -> void:
	if Display.is_landscape(w, h):
		# Sideways: higher up, so the buttons stay on the short screen.
		var y: float = JsMath.round(h * 0.18)
		heading.position = Vector2(JsMath.round(w / 2), y)
		text.position = Vector2(JsMath.round(w / 2), y + 16)
		var top: float = y + 30 + text.text_height
		menu.layout(w / 2, top, h - top - 6)
		return
	heading.position = Vector2(JsMath.round(w / 2), JsMath.round(h * 0.32))
	text.position = Vector2(JsMath.round(w / 2), JsMath.round(h * 0.32 + 16))
	menu.layout(w / 2, JsMath.round(h * 0.32 + 30 + text.text_height))


## Android Back: NO.
func back() -> void:
	_on_no.call()


func update(dt: float) -> void:
	super.update(dt)
	# Escape does what Android Back does.
	if game.input.consume("back"):
		back()
		return
	if menu_listens(dt):
		menu.update(dt, game.input)
