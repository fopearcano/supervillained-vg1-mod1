## Port of src/ui/screens/goodbyeScene.ts
## QUIT in a browser tab (a web page cannot close its own tab): a goodbye card, tap to go back.
##
## The private `heading`, `text` are readable (tests read them); the private `onBack` is `_on_back`.
class_name GoodbyeScene
extends Overlay

var heading: PixelText = Overlay.big("THANKS FOR PLAYING", Retro.C.yellow, 1)
var text: PixelText = PixelText.new("YOU CAN CLOSE THIS TAB NOW.\nTAP TO GO BACK TO THE TITLE.", {"color": Retro.C.white,
	"shadow": "#000000", "align": "center", "line_gap": 4}).set_origin(0.5, 0)
var _on_back: Callable


func _init(p_game: Game, on_back: Callable) -> void:
	super(p_game, 0.85)
	kind = "GoodbyeScene"
	_on_back = on_back
	root.add_child(heading)
	root.add_child(text)


func layout() -> void:
	heading.position = Vector2(JsMath.round(w / 2), JsMath.round(h * 0.42))
	text.position = Vector2(JsMath.round(w / 2), JsMath.round(h * 0.42 + 18))


## Android Back: closes the card.
func back() -> void:
	_on_back.call()


func update(dt: float) -> void:
	super.update(dt)
	var input: SvInput = game.input
	# `input.consumeTaps().length || input.consumeContinue() || input.consume('back')`: in that order, each only while
	# the ones before it found nothing.
	if time > 0.5 and (input.consume_taps().size() > 0 or input.consume_continue() or input.consume("back")):
		_on_back.call()
