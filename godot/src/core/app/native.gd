## Port of src/core/app/native.ts
## The app's own native bits. The TS calls its Capacitor plugin (android/.../QuitPlugin.java,
## ios/App/App/AppQuitPlugin.swift); Godot does each through its own platform layer: quitting the tree, the display
## server's orientation, OS.shell_open.
class_name Native
extends RefCounted

## Closes the app on Android. Returns false in a browser, which cannot close its tab, and on iOS,
## where apps do not close themselves: the caller shows its goodbye card instead.
## (QuitPlugin.quit finished the activity; Godot's quit does.)
static func quit_app() -> bool:
	if not OS.has_feature("android"):
		return false
	var tree: SceneTree = Engine.get_main_loop() as SceneTree
	if tree != null:
		tree.quit()
	return true

## The game runs as the Android or iOS app (not in a browser).
static func is_native_app() -> bool:
	return OS.has_feature("android") or OS.has_feature("ios")

## OPTIONS > LANDSCAPE on Android: `auto`, the app turns with the phone while its auto-rotate is on
## (and stays as the phone is locked when it is off); otherwise it stays portrait. A browser and
## the iOS app (portrait only, Info.plist) are left as they are.
## (QuitPlugin used SCREEN_ORIENTATION_USER; Godot's SCREEN_SENSOR is Android's FULL_USER, which also follows the
## phone's auto-rotate lock.)
static func set_auto_rotate(auto: bool) -> void:
	if not OS.has_feature("android"):
		return
	DisplayServer.screen_set_orientation(DisplayServer.SCREEN_SENSOR if auto else DisplayServer.SCREEN_PORTRAIT)

## Opens a web link: in the phone's browser on Android and iOS, in a new tab in a browser.
## (On the phones QuitPlugin refused anything but an http or https link, and the TS then sent the WebView to it;
## here such a link is not opened there.)
static func open_url(url: String) -> void:
	if is_native_app():
		if url.begins_with("https://") or url.begins_with("http://"):
			OS.shell_open(url)
		return
	OS.shell_open(url)
