## New, no TS twin (docs/godot-port/README.md, D13): a long list of the DEBUG menu (automation/debug_menu.gd) to pick
## from, a page at a time: DEBUG > SPRITES (every character, the sprite viewer for the pick) and DEBUG > SOUNDS (every
## effect and music track, played by the pick). A development aid of the debug exports, not game UI: the TS game reaches
## these through debug URLs (`?debug=sprites&char=<key>`) and the console, which a phone has not.
##
## The entries are a Menu of retro buttons (ui/widgets/menu.gd: keys, taps, the arrows), as many to a page as the view
## holds (in columns when it is wide enough, so it fits a phone upright and sideways), then a row "PAGE n/N" that turns
## to the next page (the last back to the first) when the list is longer than a page, and BACK. Android Back and Escape
## are BACK. A pick calls `on_pick` with the entry's index; an entry's label is asked again after every pick (a track
## playing says so). Scripts pick by name (`pick(name)`) and read `menu.rows` and `page` as for any menu.
class_name DebugListScene
extends Overlay

## The buttons: as wide as OPTIONS' (the longest character key, SBRIMBRULONKNIGHT, is 136 px of text), a little lower.
const ITEM_W: float = 160
const ITEM_H: float = 18
const GAP: float = 4
## The heading's centre line and where the rows start; the margin kept at the bottom and the sides.
const HEADING_Y: float = 16
const TOP: float = 34
const MARGIN: float = 4
## As the debug menu's: no pick for the first moments, so the press that opened the list does not pick here too.
const GUARD: float = 0.25

var heading: PixelText
var menu: Menu = null
## The entries (their names: a character key, a sound or a track).
var names: PackedStringArray
## The page shown (from 0) and how many entries a page holds (set by layout from the view).
var page: int = 0
var per_page: int = 0
## What a pick does: (index: int) -> void; what an entry's row says: (index: int) -> String.
var on_pick: Callable
var label_of: Callable
var _on_back: Callable


func _init(p_game: Game, title: String, color: String, p_names: PackedStringArray, p_label_of: Callable,
		p_on_pick: Callable, p_on_back: Callable) -> void:
	# Opaque: the debug menu's rows under it are hidden anyway (DebugMenuScene.over_title).
	super(p_game, 1)
	kind = "DebugListScene"
	names = p_names
	label_of = p_label_of
	on_pick = p_on_pick
	_on_back = p_on_back
	heading = Overlay.big(title, color, 2)
	root.add_child(heading)


## How many entries a page holds in a view `width` x `height`, the page row and BACK counted out: the columns of
## buttons that fit across times the rows that fit down (gaps closed to Menu.MIN_GAP); the whole list when it fits with
## BACK alone. At least one. Pure (tested).
static func page_size(count: int, width: float, height: float) -> int:
	var cols: int = maxi(1, floori((width - 2 * MARGIN + Menu.COLUMN_GAP) / (ITEM_W + Menu.COLUMN_GAP)))
	var rows: int = maxi(1, floori((height - TOP - MARGIN + Menu.MIN_GAP) / (ITEM_H + Menu.MIN_GAP)))
	var room: int = cols * rows
	if count + 1 <= room:
		return maxi(1, count)
	return maxi(1, room - 2)


## The number of pages.
func pages() -> int:
	return maxi(1, ceili(float(names.size()) / float(maxi(1, per_page))))


func layout() -> void:
	heading.position = Vector2(JsMath.round(w / 2), HEADING_Y)
	var size: int = DebugListScene.page_size(names.size(), w, h)
	if size != per_page or menu == null:
		# The first entry of the page shown stays on screen.
		var first: int = page * per_page
		per_page = size
		page = mini(floori(float(first) / float(per_page)), pages() - 1)
		_build(menu.selected if menu != null else -1.0)
	menu.layout(w / 2, TOP, h - TOP - MARGIN)


## The rows of the page shown: its entries, the page row (when there is more than one page) and BACK; the keyboard's
## selection on row `select` (clamped; -1: the new menu's own, the first).
func _build(select: float = -1.0) -> void:
	if menu != null:
		root.remove_child(menu)
		menu.queue_free()
	var items: Array[Menu.MenuItem] = []
	var first: int = page * per_page
	for k: int in range(first, mini(names.size(), first + per_page)):
		var i: int = k
		items.append(Menu.item(func() -> String: return str(label_of.call(i)), func() -> void: _pick(i), Retro.C.white))
	if pages() > 1:
		items.append(Menu.item(func() -> String: return "PAGE %d/%d" % [page + 1, pages()], _next_page, Retro.C.cyan))
	items.append(Menu.item("BACK", back, Retro.C.pink))
	menu = Menu.new(items, ITEM_W, ITEM_H, GAP)
	root.add_child(menu.root)
	if select >= 0.0:
		menu.selected = JsMath.min(select, float(items.size() - 1))


## The entries of the page shown.
func page_count() -> int:
	return mini(names.size(), (page + 1) * per_page) - page * per_page


func _pick(i: int) -> void:
	on_pick.call(i)
	if menu != null:
		menu.refresh_labels()


## The page row: the next page (the last turns to the first), the selection kept on the page row (a key held on it
## turns page after page).
func _next_page() -> void:
	page = (page + 1) % pages()
	_build()
	menu.selected = page_count()
	menu.layout(w / 2, TOP, h - TOP - MARGIN)


## Picks the entry named `entry_name` (scripts and tests): turns to its page and calls `on_pick`. False when the list
## has no such entry.
func pick(entry_name: String) -> bool:
	var i: int = names.find(entry_name)
	if i < 0:
		return false
	if per_page > 0 and floori(float(i) / float(per_page)) != page:
		page = floori(float(i) / float(per_page))
		_build()
		menu.layout(w / 2, TOP, h - TOP - MARGIN)
	_pick(i)
	return true


## Android Back (and Escape): BACK.
func back() -> void:
	_on_back.call()


func update(dt: float) -> void:
	super.update(dt)
	# Covered by another screen (the sprite viewer): that one has the input.
	if game.scenes.top != self:
		return
	if game.input.consume("back"):
		back()
		return
	if time > GUARD:
		menu.update(dt, game.input)
