## Port of src/ui/screens/story/storyChapterScene.ts
## One level's sub-levels: replay any finished scene, or go on with the next one.
##
## The TS `actions` object is a Dictionary of Callables `{"play" (sub: SubLevelDef), "back"}`; `state` is the campaign
## Dictionary (phase 07). Renamed (GDScript names): the private `time`, `sideways`, `longestWord`, `actions`,
## `layoutSideways` are `_time`, `_sideways`, `_longest_word`, `_actions`, `_layout_sideways`; `bg`, `title`, `note`,
## `menu`, `game` (private in the TS) are readable (tests and automation read them). JS's `split(/\s+/)`,
## `replace(/\s+\S*$/, '')` and `trimEnd()` (JS white space: `JsJson.is_space`) are written out
## (`_longest_word_of`, `_drop_last_word`, `_trim_end`). The rows' closures hold the Game, the actions and their
## sub-level, never the scene (no reference cycle).
class_name StoryChapterScene
extends SvScene

var bg: SvGraphics = SvGraphics.new()
var title: PixelText
var note: PixelText = PixelText.new("REPLAYS DO NOT CHANGE THE CAMPAIGN", {"color": "#9aa4c0", "shadow": "#000000",
	"align": "center"}).set_origin(0.5, 0)
var menu: Menu
var _time: float = 0.0
## The title is wrapped (and maybe doubled) for a view held sideways.
var _sideways: bool = false
## Its longest word (sideways, the title is drawn twice as big when that word fits the column).
var _longest_word: float
var game: Game
var _actions: Dictionary


## Math.max(...text.split(/\s+/).map((word) => word.length)): the longest run of characters that are not JS white
## space (0 when there is none: the split's empty pieces).
static func _longest_word_of(text: String) -> float:
	var longest: float = 0.0
	var run: float = 0.0
	for ch: String in text:
		if JsJson.is_space(ch):
			run = 0.0
		else:
			run += 1.0
			longest = maxf(longest, run)
	return longest


## `text.replace(/\s+\S*$/, '')`: the last run of white space and what follows it taken off (the match starts where
## that run starts); unchanged when there is no white space.
static func _drop_last_word(text: String) -> String:
	var j: int = text.length() - 1
	while j >= 0 and not JsJson.is_space(text[j]):
		j -= 1
	if j < 0:
		return text
	while j > 0 and JsJson.is_space(text[j - 1]):
		j -= 1
	return text.substr(0, j)


## JS's `trimEnd()`: white space and line terminators off the end.
static func _trim_end(text: String) -> String:
	var b: int = text.length()
	while b > 0 and JsJson.is_space(text[b - 1]):
		b -= 1
	return text.substr(0, b)


func _init(p_game: Game, state: Dictionary, ch: CampaignTypes.ChapterDef, p_actions: Dictionary) -> void:
	root = Node2D.new()
	pauses_below = true
	kind = "StoryChapterScene"
	game = p_game
	_actions = p_actions
	_longest_word = StoryChapterScene._longest_word_of("LEVEL %d %s" % [ch.number, ch.title])
	title = PixelText.new("LEVEL %d\n%s" % [ch.number, ch.title.to_upper()], {"color": Retro.C.yellow,
		"outline": "#120818", "glow": "self", "glow_alpha": 0.3, "align": "center", "line_gap": 4.0}).set_origin(0.5, 0)
	var completed: Array = state["completed"]
	var first_open: int = -1
	for i: int in ch.sub_levels.size():
		if not completed.has(ch.sub_levels[i].id):
			first_open = i
			break
	var g: Game = p_game
	var actions: Dictionary = p_actions
	var items: Array[Menu.MenuItem] = []
	for k: int in ch.sub_levels.size():
		var sub: CampaignTypes.SubLevelDef = ch.sub_levels[k]
		var done: bool = completed.has(sub.id)
		var open: bool = done or k == first_open
		# Fit the 200-px row: cut at a word boundary and mark the cut.
		var label: String = "%s %s" % [sub.id, sub.title.to_upper()]
		if label.length() > 24:
			var cut: String = label.substr(0, 22)
			label = StoryChapterScene._trim_end(cut if label[22] == " " else StoryChapterScene._drop_last_word(cut)) + ".."
		var action: Callable = func() -> void:
			if open:
				(actions["play"] as Callable).call(sub)
			else:
				g.audio.play("empty")
		items.append(Menu.item(label if open else "%s ? ? ?" % sub.id, action,
			"#5a5a6a" if not open else (Retro.C.cyan if done else Retro.C.yellow)))
	items.push_back(Menu.item("BACK", p_actions["back"], Retro.C.white))
	menu = Menu.new(items, 200, 14, 3)
	root.add_child(bg)
	root.add_child(title)
	root.add_child(note)
	root.add_child(menu.root)


func resize(w: float, h: float) -> void:
	bg.clear().rect(0, 0, w, h).fill(0x140a24)
	if Display.is_landscape(w, h):
		_layout_sideways(w, h)
		return
	if _sideways:
		_sideways = false
		title.set_style({"max_width": 0.0, "scale": 1.0})
	title.position = Vector2(JsMath.round(w / 2), 12)
	note.set_style({"max_width": w - 16})
	note.position = Vector2(JsMath.round(w / 2), 42)
	menu.layout(w / 2, 42 + note.text_height + 10)


## Sideways: the level's name and the note in a column on the left, its scenes on the right.
func _layout_sideways(w: float, h: float) -> void:
	var margin: float = 8
	var room: float = h - 12
	var menu_w: float = menu.width_within(room)
	var left_w: float = w - menu_w - margin * 3
	var cx: float = JsMath.round(margin + left_w / 2)
	_sideways = true
	title.set_style({"max_width": left_w, "scale": 2.0 if _longest_word * 16 <= left_w else 1.0})
	note.set_style({"max_width": left_w})
	var head_h: float = title.text_height + 12 + note.text_height
	var top: float = JsMath.max(margin, JsMath.round((h - head_h) / 2))
	title.position = Vector2(cx, top)
	note.position = Vector2(cx, top + title.text_height + 12)
	menu.layout(w - margin - menu_w / 2, JsMath.round((h - menu.height_within(room)) / 2), room)


## Android Back: back to the story menu, as Escape does.
func back() -> void:
	(_actions["back"] as Callable).call()


func update(dt: float) -> void:
	_time += dt
	var input: SvInput = game.input
	if input.consume("menu") or input.consume("back"):
		(_actions["back"] as Callable).call()
		return
	if _time > 0.3:
		menu.update(dt, input)
