## Port of src/ui/screens/gameOverScene.ts
## Game over: Retry / Quit.
##
## The TS `actions` object is a Dictionary `{"retry": Callable, "quit": Callable}`. `title`, `msg`, `score`, `menu`
## (private in the TS) are readable (scripts and tests read them). PIXI's `msg.y` (read back in the sideways layout) is
## the double set, kept in a local: a node's position is float32 (godot/CLAUDE.md, "Tests").
class_name GameOverScene
extends Overlay

var title: PixelText = Overlay.big("GAME OVER", Retro.C.red, 2, {"outline": "#ffffff"})
var msg: PixelText
var score: PixelText
var menu: Menu


func _init(p_game: Game, stats: Scoring.LevelStats, actions: Dictionary) -> void:
	super(p_game, 0.6)
	kind = "GameOverScene"
	msg = PixelText.new("ZAMPANO IS TOO HUNGRY\nTO GO ON...", {"color": Retro.C.paleRose, "align": "center",
		"line_gap": 4, "shadow": "#000000"}).set_origin(0.5, 0)
	score = Overlay.big("SCORE %s" % Scoring.format_score(stats.score), Retro.C.cyan, 1)
	var items: Array[Menu.MenuItem] = [
		Menu.item("RETRY", actions["retry"], Retro.C.yellow),
		Menu.item("QUIT TO TITLE", actions["quit"], Retro.C.pink),
	]
	menu = Menu.new(items, 132, 18, 6)
	root.add_child(title)
	root.add_child(msg)
	root.add_child(score)
	root.add_child(menu.root)


func layout() -> void:
	if Display.is_landscape(w, h):
		# Sideways: under the HUD's top band (and the walk's tip line in it), the lines closed up
		# so the buttons stay on the short screen, above the Level box at the bottom of a tablet.
		var cx: float = JsMath.round(w / 2)
		var half: float = ceilf(title.text_height / 2)
		var y: float = GreenZoneHudLayout.BAND_BOTTOM + 4 + half
		title.position = Vector2(cx, y)
		var msg_y: float = y + half + 8
		msg.position = Vector2(cx, msg_y)
		var score_y: float = JsMath.round(msg_y + msg.text_height + 5 + score.text_height / 2)
		score.position = Vector2(cx, score_y)
		var top: float = JsMath.round(score_y + score.text_height / 2 + 8)
		menu.layout(w / 2, top, h - top - 6)
		return
	title.position = Vector2(JsMath.round(w / 2), JsMath.round(h * 0.3))
	msg.position = Vector2(JsMath.round(w / 2), JsMath.round(h * 0.3 + 22))
	score.position = Vector2(JsMath.round(w / 2), JsMath.round(h * 0.3 + 52))
	menu.layout(w / 2, JsMath.round(h * 0.3 + 72))


func update(dt: float) -> void:
	super.update(dt)
	# The condition's draw first, then the jitter's (the TS's `a && b ? c : 0`).
	var jitter: float = 0.0
	if time < 1 and SvRandom.random() < 0.3:
		jitter = JsMath.round((SvRandom.random() * 2 - 1) * 3)
	title.position.x = JsMath.round(w / 2) + jitter
	menu.root.visible = time > 0.8
	if menu.root.visible:
		menu.update(dt, game.input)
