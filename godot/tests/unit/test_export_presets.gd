extends TestCase
## The export presets (godot/export_presets.cfg), Godot-only: the platforms of docs/godot-port/README.md, D10, as phase 17
## made them and phase 18 gave them the real ids and names (the TypeScript game's apps': com.zampano.supervillained
## "SUPERVILLAINED: CRUSADER", com.zampano.supervillained.greenzone "SV GREEN ZONE TEST"; ".godot" ids and "SV GODOT",
## "SV GZ GODOT" during the port): every preset named once, the apps' ids and names, the
## ABIs (debug arm64 only, release both), the icons and the boot splash from godot/branding/ (scripts/gen-android-assets.mjs),
## one version for every app (scripts/godot/version.json, scripts/godot/app_version.py), the PWA on in both web builds,
## the iOS project's options, LICENSES.txt packed everywhere and the tests, tools and branding files nowhere.

const PRESETS: Array[String] = ["Web", "Android", "Web Green Zone", "Android Green Zone", "Android Release",
	"Android Green Zone Release", "iOS"]
const GAME_ID: String = "com.zampano.supervillained"
const EDITION_ID: String = "com.zampano.supervillained.greenzone"
const GAME_NAME: String = "SUPERVILLAINED: CRUSADER"
const EDITION_NAME: String = "SV GREEN ZONE TEST"


## Every preset as name -> {key: value} (its options too).
func _presets() -> Dictionary:
	var cfg: ConfigFile = ConfigFile.new()
	check_eq(cfg.load("res://export_presets.cfg"), OK, "export_presets.cfg")
	var out: Dictionary = {}
	for section: String in cfg.get_sections():
		if section.ends_with(".options"):
			continue
		var p: Dictionary = {}
		for k: String in cfg.get_section_keys(section):
			p[k] = cfg.get_value(section, k)
		if cfg.has_section(section + ".options"):
			for k: String in cfg.get_section_keys(section + ".options"):
				p[k] = cfg.get_value(section + ".options", k)
		out[String(p.get("name", ""))] = p
	return out


## The version every app carries (scripts/godot/version.json, the one place).
func _version() -> Dictionary:
	var path: String = ProjectSettings.globalize_path("res://").path_join("../scripts/godot/version.json").simplify_path()
	check(FileAccess.file_exists(path), "scripts/godot/version.json")
	var v: Variant = JsJson.parse(FileAccess.get_file_as_string(path))
	return v if v is Dictionary else {}


func _filters(text: String) -> PackedStringArray:
	var out: PackedStringArray = PackedStringArray()
	for f: String in text.split(","):
		if f.strip_edges() != "":
			out.append(f.strip_edges())
	return out


func test_every_preset_of_the_plan_once() -> void:
	var presets: Dictionary = _presets()
	check_eq(presets.keys(), PRESETS, "the presets, in order (README D10)")
	var platforms: Dictionary = {"Web": "Web", "Android": "Android", "Web Green Zone": "Web", "Android Green Zone": "Android",
		"Android Release": "Android", "Android Green Zone Release": "Android", "iOS": "iOS"}
	for n: String in platforms:
		check_eq(presets.get(n, {}).get("platform"), platforms[n], n + "'s platform")


func test_what_every_preset_packs_and_leaves_out() -> void:
	var presets: Dictionary = _presets()
	check(FileAccess.file_exists("res://LICENSES.txt"), "godot/LICENSES.txt is there (npm run licenses)")
	for n: String in presets:
		var p: Dictionary = presets[n]
		check_eq(p.get("export_filter"), "all_resources", n + ": every resource, minus the filter")
		check_eq(p.get("include_filter"), "*.json, LICENSES.txt", n + ": the data and the licences")
		var ex: PackedStringArray = _filters(String(p.get("exclude_filter", "")))
		check(ex.size() >= 3 and ex[0] == "tests/*" and ex[1] == "tools/*" and ex[2] == "branding/*",
			n + ": no tests, tools or branding files (%s)" % ", ".join(ex.slice(0, 3)))
		var edition: bool = n.contains("Green Zone")
		check_eq(p.get("custom_features"), "greenzone" if edition else "", n + "'s feature")
		check_eq(ex.size() > 3, edition, n + ": the edition's own filter, or none")
	var gz: String = String(presets["Web Green Zone"].get("exclude_filter"))
	for n: String in ["Android Green Zone", "Android Green Zone Release"]:
		check_eq(presets[n].get("exclude_filter"), gz, n + ": the edition's filter, as the web edition's")


func test_the_android_apps() -> void:
	var presets: Dictionary = _presets()
	var want: Dictionary = {
		"Android": [GAME_ID, GAME_NAME, "../build/apk/SUPERVILLAINED-debug.apk", false],
		"Android Green Zone": [EDITION_ID, EDITION_NAME, "../build/apk/SUPERVILLAINED-greenzone-debug.apk", false],
		"Android Release": [GAME_ID, GAME_NAME, "../build/apk/SUPERVILLAINED-release.apk", true],
		"Android Green Zone Release": [EDITION_ID, EDITION_NAME, "../build/apk/SUPERVILLAINED-greenzone-release.apk", true],
	}
	var v: Dictionary = _version()
	for n: String in want:
		var p: Dictionary = presets.get(n, {})
		var w: Array = want[n]
		check_eq(p.get("package/unique_name"), w[0], n + "'s id")
		check_eq(p.get("package/name"), w[1], n + "'s name")
		check_eq(p.get("export_path"), w[2], n + "'s APK")
		# Debug arm64 only (half the size), release both 32 and 64-bit ARM (README, section 11, question 6).
		check_eq(p.get("architectures/arm64-v8a"), true, n + ": arm64")
		check_eq(p.get("architectures/armeabi-v7a"), w[3], n + ": 32-bit ARM in the release builds only")
		check_eq(p.get("architectures/x86"), false, n + ": no x86")
		check_eq(p.get("architectures/x86_64"), false, n + ": no x86_64")
		check_eq(p.get("package/signed"), true, n + " is signed (export.sh passes the port key)")
		for k: String in ["keystore/debug", "keystore/release", "keystore/debug_password", "keystore/release_password"]:
			check_eq(p.get(k), "", n + ": no key or password in the presets (" + k + ")")
		check_eq(p.get("screen/immersive_mode"), true, n + ": full screen")
		check_eq(p.get("gradle_build/use_gradle_build"), false, n + ": the prebuilt template")
		check_eq(p.get("version/code"), int(v.get("code", -1.0)), n + ": the version code of version.json")
		check_eq(p.get("version/name"), v.get("name"), n + ": the version name of version.json")
		var icons: Dictionary = {
			"launcher_icons/main_192x192": "res://branding/icon-192.png",
			"launcher_icons/adaptive_foreground_432x432": "res://branding/adaptive-foreground-432.png",
			"launcher_icons/adaptive_background_432x432": "res://branding/adaptive-background-432.png",
			"launcher_icons/adaptive_monochrome_432x432": "res://branding/adaptive-monochrome-432.png",
		}
		for k: String in icons:
			check_eq(p.get(k), icons[k], n + ": " + k)
	for f: String in ["icon-192.png", "adaptive-foreground-432.png", "adaptive-background-432.png", "adaptive-monochrome-432.png"]:
		check(FileAccess.file_exists("res://branding/" + f), "branding/" + f)


## A PNG of branding/ read from its bytes (not the imported texture).
static func _png(path: String) -> Image:
	if not FileAccess.file_exists(path):
		return null
	var img: Image = Image.new()
	return img if img.load_png_from_buffer(FileAccess.get_file_as_bytes(path)) == OK else null


func test_the_icons_sizes() -> void:
	var sizes: Dictionary = {"icon-192.png": 192, "adaptive-foreground-432.png": 432, "adaptive-background-432.png": 432,
		"adaptive-monochrome-432.png": 432, "web/icon-144.png": 144, "web/icon-180.png": 180, "web/icon-512.png": 512}
	for n: int in [40, 58, 60, 76, 80, 87, 114, 120, 128, 136, 152, 167, 180, 192, 1024]:
		sizes["ios/icon-%d.png" % n] = n
	for f: String in sizes:
		var img: Image = _png("res://branding/" + f)
		check(img != null and img.get_width() == sizes[f] and img.get_height() == sizes[f], "branding/%s is %d px" % [f, sizes[f]])
		if img != null and f.begins_with("ios/"):
			check(not img.detect_alpha() and img.get_format() == Image.FORMAT_RGB8, "branding/%s has no alpha (the App Store's rule)" % f)
	var splash: Image = _png("res://branding/splash.png")
	check(splash != null and splash.get_width() == 1080 and splash.get_height() == 1920, "the boot splash, 1080 x 1920")
	if splash != null:
		check_eq(splash.get_pixel(0, 0), Color(1, 1, 1, 1), "on white")


func test_the_web_builds_are_installable_pages() -> void:
	var presets: Dictionary = _presets()
	for n: String in ["Web", "Web Green Zone"]:
		var p: Dictionary = presets.get(n, {})
		check_eq(p.get("variant/thread_support"), false, n + ": the non-threaded build (no COOP/COEP headers: Pages)")
		check_eq(p.get("progressive_web_app/enabled"), true, n + ": the PWA (manifest, service worker, offline page)")
		check_eq(p.get("progressive_web_app/ensure_cross_origin_isolation_headers"), false, n + ": no isolation headers")
		check_eq(p.get("progressive_web_app/display"), 0, n + ": installed, full screen")
		check_eq(p.get("progressive_web_app/orientation"), 0, n + ": any orientation (OPTIONS > LANDSCAPE decides)")
		check_eq(p.get("progressive_web_app/background_color"), Color(0, 0, 0, 1), n + ": on black, as the page")
		for s: String in ["144", "180", "512"]:
			var path: String = "res://branding/web/icon-%s.png" % s
			check_eq(p.get("progressive_web_app/icon_%sx%s" % [s, s]), path, n + ": the PWA icon " + s)
			check(FileAccess.file_exists(path), path)
	check_eq(presets["Web"].get("export_path"), "../build/web/index.html", "the full game's web build")
	check_eq(presets["Web Green Zone"].get("export_path"), "../build/web-greenzone/index.html", "the edition's web build")


func test_the_ios_project() -> void:
	var p: Dictionary = _presets().get("iOS", {})
	var v: Dictionary = _version()
	check_eq(p.get("application/bundle_identifier"), GAME_ID, "the app's bundle id")
	check_eq(p.get("application/export_project_only"), true, "the Xcode project only (built by the workflow)")
	check_eq(p.get("application/min_ios_version"), "15.0", "iOS 15 and later")
	check_eq(p.get("application/targeted_device_family"), 2, "iPhone and iPad")
	check_eq(p.get("architectures/arm64"), true, "arm64")
	# A placeholder team: the export refuses an empty one; the workflow builds unsigned.
	var team: String = String(p.get("application/app_store_team_id", ""))
	check(team.length() == 10, "a placeholder team id of 10 characters (%s)" % team)
	check_eq(p.get("application/version"), "%d" % int(v.get("code", -1.0)), "CFBundleVersion: the version code")
	var name_text: String = String(v.get("name", ""))
	var short: String = "0." + name_text.trim_prefix("port-") if name_text.begins_with("port-") else name_text
	check_eq(p.get("application/short_version"), short, "CFBundleShortVersionString from the version name")
	check_eq(p.get("export_path"), "../build/ios/SUPERVILLAINED.ipa", "into build/ios/ (the project named SUPERVILLAINED)")
	var icon_count: int = 0
	for k: String in p:
		if k.begins_with("icons/") and not k.ends_with("_dark") and not k.ends_with("_tinted"):
			icon_count += 1
			var path: String = String(p[k])
			var side: String = k.get_slice("_", k.get_slice_count("_") - 1).get_slice("x", 0)
			check_eq(path, "res://branding/ios/icon-%s.png" % side, k)
			check(FileAccess.file_exists(path), path)
	check_eq(icon_count, 17, "every iOS icon set")
	# Portrait, full screen, no status bar, the screen kept on (as MainViewController.swift and Info.plist): the
	# project's settings, which the iOS export writes into its Info.plist.
	check_eq(ProjectSettings.get_setting("display/window/handheld/orientation"), 1, "portrait")
	check_eq(ProjectSettings.get_setting("display/window/ios/hide_status_bar"), true, "no status bar")
	check_eq(ProjectSettings.get_setting("display/window/energy_saving/keep_screen_on"), true, "the idle timer off")
