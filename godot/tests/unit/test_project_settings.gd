extends TestCase
## The project settings the port depends on (docs/godot-port/SETUP.md, section 4): a setting changed by hand
## or by the editor fails here before it changes what the game draws or how it takes input.


func _setting(key: String) -> Variant:
	return ProjectSettings.get_setting(key)


func test_compatibility_renderer() -> void:
	# The only web renderer (README, D3), on phones too.
	check_eq(_setting("rendering/renderer/rendering_method"), "gl_compatibility", "rendering_method")
	check_eq(_setting("rendering/renderer/rendering_method.mobile"), "gl_compatibility", "rendering_method.mobile")


func test_etc2_astc_for_android_and_ios() -> void:
	# Android and iOS exports refuse to run without it.
	check_eq(_setting("rendering/textures/vram_compression/import_etc2_astc"), true, "import_etc2_astc")


func test_pixel_art_drawing() -> void:
	check_eq(_setting("rendering/textures/canvas_textures/default_texture_filter"), 0, "nearest filter")
	check_eq(_setting("rendering/2d/snap/snap_2d_transforms_to_pixel"), true, "snap transforms")
	check_eq(_setting("rendering/2d/snap/snap_2d_vertices_to_pixel"), true, "snap vertices")


func test_the_game_scales_its_own_view() -> void:
	# The game draws in a SubViewport at the size computeViewport picks (README, D6): no stretch mode.
	check_eq(_setting("display/window/stretch/mode"), "disabled", "stretch mode")


func test_phone_window() -> void:
	check_eq(_setting("display/window/handheld/orientation"), 1, "portrait (LANDSCAPE turns it at run time)")
	check_eq(_setting("display/window/energy_saving/keep_screen_on"), true, "keep screen on")
	check_eq(_setting("application/config/quit_on_go_back"), false, "Back goes to the scenes' back()")


func test_input_reads_touches_and_the_mouse_itself() -> void:
	# Otherwise every touch arrives twice.
	check_eq(_setting("input_devices/pointing/emulate_touch_from_mouse"), false, "emulate touch from mouse")
	check_eq(_setting("input_devices/pointing/emulate_mouse_from_touch"), false, "emulate mouse from touch")


func test_typed_gdscript_warnings_are_errors() -> void:
	for warning: String in ["untyped_declaration", "integer_division", "shadowed_global_identifier"]:
		check_eq(_setting("debug/gdscript/warnings/" + warning), 2, warning + " is an error")


func test_project_identity() -> void:
	check_eq(_setting("application/config/name"), "SUPERVILLAINED", "name")
	# The iOS app's home-screen name (the iOS exporter's CFBundleDisplayName): since the switch-over (port phase 18) the
	# TypeScript game's app's name, as the Android apps' package/name; "SV GODOT" during the port.
	check_eq(_setting("application/config/name.ios"), "SUPERVILLAINED: CRUSADER", "the iOS app's name")
	check_eq(_setting("application/run/main_scene"), "res://main.tscn", "main scene")
	check_eq(_setting("application/config/icon"), "res://branding/icon-192.png", "icon")
	check(ResourceLoader.exists("res://branding/icon-192.png"), "res://branding/icon-192.png is there")


func test_the_boot_splash_is_the_apps_splash() -> void:
	# Phase 17: the logo on white, as the Capacitor app's splash.png (scripts/gen-android-assets.mjs), shown whole on
	# white whatever the screen (Keep), smoothed (the logo is no pixel art); Godot packs the image raw in every export.
	check_eq(_setting("application/boot_splash/image"), "res://branding/splash.png", "the splash image")
	check(FileAccess.file_exists("res://branding/splash.png"), "branding/splash.png is there")
	check_eq(_setting("application/boot_splash/bg_color"), Color(1, 1, 1, 1), "on white")
	check_eq(_setting("application/boot_splash/stretch_mode"), 1, "kept whole (Keep)")
	check_eq(_setting("application/boot_splash/show_image"), true, "the image shown")
	check_eq(_setting("application/boot_splash/use_filter"), true, "smoothed")
	check_eq(_setting("application/boot_splash/minimum_display_time"), 0, "no wait added")


func test_art_imports_the_same_everywhere() -> void:
	# The .import files committed in godot/art/ were made with these defaults (so a new delivery imports the same way).
	var texture: Dictionary = _setting("importer_defaults/texture")
	check_eq(texture.get("compress/mode"), 0, "lossless")
	check_eq(texture.get("mipmaps/generate"), false, "no mipmaps")
	check_eq(texture.get("process/fix_alpha_border"), false, "alpha border kept")
	check_eq(texture.get("detect_3d/compress_to"), 0, "never VRAM-compressed for 3D")


func test_the_automation_bridge_is_the_one_autoload() -> void:
	# Sv (automation/sv.gd) stands for the TS's window.__sv; it starts with every run, the tests' too, and stays passive
	# until the entry attaches the Game. Game itself is no autoload: Boot.boot_game makes it (as bootGame makes `new Game`).
	check_eq(_setting("autoload/Sv"), "*res://src/automation/sv.gd", "autoload Sv")
	check(not ProjectSettings.has_setting("autoload/Game"), "Game is not an autoload")
	# Passive: a fresh instance has no game and no scene (the test runner's _init runs before the autoloads join the tree,
	# so the script is checked on an instance of its own).
	var script: GDScript = load("res://src/automation/sv.gd") as GDScript
	check(script != null and script.can_instantiate(), "automation/sv.gd loads")
	if script == null or not script.can_instantiate():
		return
	var sv: Node = script.new()
	check_eq(sv.call("attached"), false, "Sv is passive until the entry attaches the game")
	check_eq(sv.call("top"), null, "no top scene before attach")
	# `__sv.art()`: the environment art's diagnostics (EnvironmentArt.environment_diagnostics), with the TS's keys.
	check_eq((sv.call("art") as Dictionary).keys(), ["bank", "loadedZones", "warnings"], "the art diagnostics' keys")
	sv.free()
