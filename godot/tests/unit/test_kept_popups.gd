## Port of tests/keptPopups.test.ts: held sideways, the popups kept in view keep clear of the band's voices
## (Popups.keep_clear_of). The TS test mocks PIXI (a Container keeping no children, a PixelText 8 px a letter and 8 high,
## whose `width` and `height` are 0); here the real Popups and PixelText (the baked font: 8 px a letter, 8 high, checked
## below), and the last child added is the node's last child, as the mock records it. The upright case reads the
## objects' width and height, the real canvases' here: the places it checks are the same (the area is wide enough).
extends TestCase

const DT: float = 1.0 / 60.0

static func _area() -> Depth.Rect:
	return Depth.Rect.new(6, 60, 418, 140)

## The box of a kept text `n` letters long, as placed (bottom-centre origin).
static func _placed_box(p: Popups, n: int) -> Depth.Rect:
	var t: Node2D = p.get_child(p.get_child_count() - 1)
	return Depth.Rect.new(t.position.x - (n * 8) / 2.0, t.position.y - 8, n * 8, 8)

static func _apart(a: Depth.Rect, b: Depth.Rect) -> bool:
	var gap: float = KeptPlace.KEPT_GAP
	return a.x >= b.x + b.w + gap or b.x >= a.x + a.w + gap or a.y >= b.y + b.h + gap or b.y >= a.y + a.h + gap

static func _box_text(r: Depth.Rect) -> String:
	return "{x: %s, y: %s, w: %s, h: %s}" % [r.x, r.y, r.w, r.h]

## Two Popups as the Green Zone has them (GameFx): the band's voices, and the popups kept clear of them.
static func _pair() -> Array[Popups]:
	var voices: Popups = Popups.new()
	var popups: Popups = Popups.new()
	for p: Popups in [voices, popups]:
		p.keep_in = _area()
		var none: Array[Depth.Rect] = []
		p.keep_clear = none
	popups.keep_clear_of = voices
	return [voices, popups]

static func _free(list: Array[Popups]) -> void:
	for p: Popups in list:
		p.clear()
		p.free()

func test_a_pollution_surge_born_where_a_voice_is_goes_off_it_the_voice_stays_where_it_was() -> void:
	var pair: Array[Popups] = _pair()
	var voices: Popups = pair[0]
	var popups: Popups = pair[1]
	voices.text("HE'S COMING!", 200, 120, {"color": "#fff"}, 1.6, 0, true)
	popups.text("POLLUTION SURGE!", 210, 122, {"color": "#f80"}, 1.2, 0, true)
	# The mock's metrics: 8 px a letter, 8 high.
	var vt: PixelText = voices.get_child(0)
	check_eq(vt.text_width, 96.0, "HE'S COMING! is 12 letters of 8 px")
	check_eq(vt.text_height, 8.0, "one line of 8 px")
	for k: int in 10:
		voices.update(DT)
		popups.update(DT)
		var v: Depth.Rect = _placed_box(voices, 12)
		var s: Depth.Rect = _placed_box(popups, 16)
		check_eq(v.x + v.w / 2, 200.0, "step %d: the voice stays" % k)
		check(_apart(v, s), "step %d: %s, %s" % [k, _box_text(v), _box_text(s)])
	_free(pair)

func test_without_a_voice_it_stays_where_it_is_upright_no_keep_clear_nothing_is_placed() -> void:
	var pair: Array[Popups] = _pair()
	var voices: Popups = pair[0]
	var popups: Popups = pair[1]
	popups.text("POLLUTION SURGE!", 210, 122, {"color": "#f80"}, 1.2, 0, true)
	voices.update(DT)
	popups.update(DT)
	var b: Depth.Rect = _placed_box(popups, 16)
	check_eq([b.x, b.y, b.w, b.h], [210.0 - 64, 114.0, 128.0, 8.0], "where it is")
	_free(pair)
	# Upright: the voices place nothing for the popups to keep clear of.
	var up: Array[Popups] = _pair()
	up[0].keep_clear = null
	up[1].keep_clear = null
	up[0].text("HE'S COMING!", 200, 120, {"color": "#fff"}, 1.6, 0, true)
	up[1].text("POLLUTION SURGE!", 210, 122, {"color": "#f80"}, 1.2, 0, true)
	up[0].update(DT)
	up[1].update(DT)
	check_eq(_placed_box(up[1], 16).y, 114.0, "upright")
	_free(up)

## Godot-only: box_of says where the letters of a kept popup stand, as update places it (upright and in the story: no keep_clear):
## its own place, against each side, under the top, wider than the area, risen, and lower on a curved ground.
func test_the_box_of_a_popup_is_where_its_letters_are_placed() -> void:
	for dropped: bool in [false, true]:
		var p: Popups = Popups.new()
		if dropped:
			p.ground = Sunk.new()
		check(p.box_of(_said(p, "CLONG.", 200, 120)).y == 112 + (30 if dropped else 0), "no area yet: its own place")
		p.clear()
		p.keep_in = _area()
		for q: Array in [["CLONG.", 200, 120, "in the middle"], ["CLONG.", -50, 120, "off the left"], ["CLONG.", 999, 120, "off the right"], ["CLONG.", 200, 10, "over the top"],
				["A LINE OF MANY MORE WORDS THAN THE WHOLE AREA IS WIDE, SO IT IS SET IN ITS MIDDLE", 40, 120, "wider than it"]]:
			var e: Popups.PopupEntry = _said(p, q[0], q[1], q[2])
			for k: int in 20:
				p.update(DT)
			var b: Depth.Rect = p.box_of(e)
			check(JsMath.round(b.x + b.w / 2) == e.obj.position.x and JsMath.round(b.y + b.h) == e.obj.position.y, "%s: %s, drawn at %s" % [q[3], _box_text(b), e.obj.position])
			check_eq([b.w, b.h], [(q[0] as String).length() * 8.0, 8.0], "%s: the letters' size" % q[3])
			p.clear()
		p.free()

class Sunk extends SvCurve.CurvedGround:
	func drop_at(_x: float, y: float) -> float:
		return 30.0 if y == 160 else 0.0

## Words that rise, said over a place 40 px under them at y 160.
static func _said(p: Popups, words: String, x: float, y: float) -> Popups.PopupEntry:
	p.text(words, x, y, {"color": "#fff"}, 1.2, -16, true, 160)
	return p.last
