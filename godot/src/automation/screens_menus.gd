## New, no TS twin: the menus and the saved story (progress, COUCH, the save migrations, GLOSSARY, CONTROLS) scenarios for the screens runner (phase 15; ScreensRunner.TS_SCENARIOS): each a method
## `scenario_<name>` playing the TS scenario of that name recipe for recipe in the ScreensPage vocabulary, its shots named
## as the TS's files. Loaded by its path only when one of its scenarios runs (no class_name).
extends ScreensPage


func scenario_progress() -> bool:
	return r.fail("screens: the scenario progress is not written yet")


func scenario_couch() -> bool:
	return r.fail("screens: the scenario couch is not written yet")


func scenario_migration() -> bool:
	return r.fail("screens: the scenario migration is not written yet")


func scenario_migration2() -> bool:
	return r.fail("screens: the scenario migration2 is not written yet")


func scenario_glossary() -> bool:
	return r.fail("screens: the scenario glossary is not written yet")


func scenario_controls() -> bool:
	return r.fail("screens: the scenario controls is not written yet")
