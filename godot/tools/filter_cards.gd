extends SceneTree
## The Godot side of scripts/godot/filter_cards.mjs (phase 02, step C): the same test card through the ported shaders
## (godot/shaders/, driven by godot/src/core/render/filters/), at the uniforms of the TS run's cards.json.
##
##   flock build/godot.lock timeout 120 xvfb-run -a -s "-screen 0 1280x1024x24" godot --path godot \
##     --rendering-driver opengl3 --audio-driver Dummy --resolution 400x400 -s res://tools/filter_cards.gd \
##     -- --out="$PWD/build/shots/filters"
##
## Reads <out>/card.png (RGBA, not premultiplied) and <out>/cards.json; writes <out>/godot-<name>.png for every card,
## and godot-glitch-x3.png: the first glitch card drawn as the transition draws it, at three times the size on a
## TextureRect over the logical view's texture (nearest), which must be godot-glitch.png scaled up three times.
## As PIXI's filters receive it, the card is first drawn 1:1 into a transparent SubViewport (premultiplied colours);
## each filter's material is on a Sprite2D drawing that texture 1:1 (linear sampling, as PIXI's filter textures) into a
## transparent SubViewport, whose image (premultiplied, as the TS side reads the GPU) is saved. The blur draws through
## BlurFilter.Chain. Needs a renderer (Xvfb); quits by itself (0 when every image is written, 1 on an error, 2 if no
## frame comes in 600).

var _out: String = ""
var _frames: int = 0
var _caps: Dictionary = {}

func _initialize() -> void:
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--out="):
			_out = a.substr(6)
	if _out == "" or not FileAccess.file_exists(_out.path_join("cards.json")):
		printerr("filter_cards: --out=<folder> holding card.png and cards.json (node scripts/godot/filter_cards.mjs first)")
		quit(1)
		return
	if DisplayServer.get_name() == "headless":
		printerr("filter_cards: needs a renderer (xvfb-run ... --rendering-driver opengl3), not --headless")
		quit(1)
		return
	_run()

func _process(_delta: float) -> bool:
	_frames += 1
	if _frames > 600:
		printerr("filter_cards: no result after 600 frames")
		quit(2)
	return false

## A transparent SubViewport of w x h that renders every frame.
static func _viewport(w: int, h: int) -> SubViewport:
	var vp: SubViewport = SubViewport.new()
	vp.size = Vector2i(w, h)
	vp.transparent_bg = true
	vp.disable_3d = true
	vp.gui_disable_input = true
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.canvas_item_default_texture_filter = Viewport.DEFAULT_CANVAS_ITEM_TEXTURE_FILTER_NEAREST
	return vp

## The card drawn 1:1 into a transparent SubViewport (its texture: the card as PIXI's filter input holds it).
static func _card_source(card: Texture2D, w: int, h: int) -> SubViewport:
	var src: SubViewport = _viewport(w, h)
	var s: Sprite2D = Sprite2D.new()
	s.centered = false
	s.texture = card
	src.add_child(s)
	return src

func _filter(spec: Dictionary, w: int, h: int) -> RefCounted:
	var u: Dictionary = spec["uniforms"]
	var f: RefCounted = null
	match String(spec["filter"]):
		"glitch":
			f = GlitchFilter.new()
		"text-glitch":
			f = TextGlitchFilter.new()
		"title-glitch":
			f = TitleGlitchFilter.new()
			(f as TitleGlitchFilter).film = spec["film"] if spec.has("film") else Config.TITLE.FILM
		_:
			return BlurFilter.new(float(u["strength"]), int(u["quality"]))
	for k: String in u:
		f.set(k, float(u[k]))
	f.call("set_input_size", float(w), float(h))
	return f

func _run() -> void:
	var spec: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(_out.path_join("cards.json")))
	var w: int = int(spec["width"])
	var h: int = int(spec["height"])
	var card: ImageTexture = ImageTexture.create_from_image(Image.load_from_file(_out.path_join("card.png")))
	var pending: Array = []  # [capture SubViewport, Sprite2D or TextureRect, source SubViewport] whose texture to set
	var keep: Array = []  # the filters, alive until the images are saved
	for c: Dictionary in spec["cards"]:
		var cap: SubViewport = _viewport(w, h)
		root.add_child(cap)
		var f: RefCounted = _filter(c, w, h)
		keep.append(f)
		if f is BlurFilter:
			# PIXI grows the frame (the card: its filterArea) by the blur's padding, the card drawn inside it.
			var pad: int = int((f as BlurFilter).padding)
			var chain: BlurFilter.Chain = BlurFilter.Chain.new(f as BlurFilter, w + 2 * pad, h + 2 * pad)
			chain.position = Vector2(-pad, -pad)
			var s: Sprite2D = Sprite2D.new()
			s.centered = false
			s.position = Vector2(pad, pad)
			s.texture = card
			chain.source.add_child(s)
			cap.add_child(chain)
		else:
			var src: SubViewport = _card_source(card, w, h)
			cap.add_child(src)
			var drawn: Sprite2D = Sprite2D.new()
			drawn.centered = false
			drawn.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
			drawn.material = f.get("material")
			cap.add_child(drawn)
			pending.append([drawn, src])
		_caps[String(c["name"])] = cap
	# The transition's way: the glitch on a TextureRect showing the logical view three times as big (nearest).
	var first_glitch: Dictionary = {}
	for c: Dictionary in spec["cards"]:
		if String(c["filter"]) == "glitch":
			first_glitch = c
			break
	if not first_glitch.is_empty():
		var cap3: SubViewport = _viewport(w * 3, h * 3)
		root.add_child(cap3)
		var src3: SubViewport = _card_source(card, w, h)
		cap3.add_child(src3)
		var present: TextureRect = TextureRect.new()
		present.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		present.stretch_mode = TextureRect.STRETCH_SCALE
		present.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
		present.size = Vector2(w * 3, h * 3)
		var g: RefCounted = _filter(first_glitch, w, h)
		keep.append(g)
		present.material = g.get("material")
		cap3.add_child(present)
		pending.append([present, src3])
		_caps[String(first_glitch["name"]) + "-x3"] = cap3
	for p: Array in pending:
		p[0].set("texture", (p[1] as SubViewport).get_texture())
	# One frame renders every SubViewport, inner ones first (a SubViewport inside another renders before it): the
	# images are read after the first frame is drawn, which also proves that order (a pass drawn before its input would
	# show an empty or stale input).
	await RenderingServer.frame_post_draw
	var written: int = 0
	for name_c: String in _caps:
		var img: Image = (_caps[name_c] as SubViewport).get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		var path: String = _out.path_join("godot-%s.png" % name_c)
		if img.save_png(path) == OK:
			written += 1
		else:
			printerr("filter_cards: cannot write %s" % path)
	print("filter_cards: %d Godot cards in %s" % [written, _out])
	keep.clear()
	quit(0 if written == _caps.size() else 1)
