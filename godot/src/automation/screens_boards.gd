## New, no TS twin: the mini-games' boards, the sprite viewer, every chapter's stage (capture_environment_screens.mjs) and the exit thresholds (captureExitLandmarks.mjs) scenarios for the screens runner (phase 15; ScreensRunner.TS_SCENARIOS): each a method
## `scenario_<name>` playing the TS scenario of that name recipe for recipe in the ScreensPage vocabulary, its shots named
## as the TS's files. Loaded by its path only when one of its scenarios runs (no class_name).
extends ScreensPage


func scenario_minigames() -> bool:
	return r.fail("screens: the scenario minigames is not written yet")


func scenario_sprites() -> bool:
	return r.fail("screens: the scenario sprites is not written yet")


func scenario_environments() -> bool:
	return r.fail("screens: the scenario environments is not written yet")


func scenario_exits() -> bool:
	return r.fail("screens: the scenario exits is not written yet")
