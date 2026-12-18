## Port of tests/exitLandmarkContent.test.ts: which of the story's walks carry an exit landmark (a WalkDef's
## `goal.landmark`: WalkStep's `_def`, the TS's private `def`, read as the TS test reads it), the old manual ivy
## placement gone from level 1, and the neighbourhood's wicket and Jerusalem's city gate where the walks end.
## The TS's cases by sub-level are a table (CASES), every one run over the real chapters (Chapters.CHAPTERS: all eight
## since phase 14; each chapter phase ran its own: level 1 in 08, 2 and 3 in 10, 5 in 12 (levels 4 and 6 have no case in
## the TS test), 7 in 13: 7.2 ['camp'], 7.5 ['courtyard'], 7.6 ['palace'], 7.7 ['brokenGate'], 7.3, 7.4, 7.8, 7.9 none;
## level 8 in 14: 8.1 ['shattered'], 8.2, 8.3, 8.4 none). The second it() reads the port's chapters where the TS test
## reads ch7.ts and ch1.ts: ch7.gd's two breach walks of 7.7 (`"landmark": {"style": "breach"`, the TS's `landmark: {
## style: 'breach'`), and the ivy placement gone from ch1.gd. The third it() is whole (every map is ported).
extends TestCase

const CH1_SOURCE: String = "res://src/content/campaign/chapters/ch1.gd"
const CH7_SOURCE: String = "res://src/content/campaign/chapters/ch7.gd"

## The TS's expectations: [sub-level id, its direct walks' landmark styles in script order].
const CASES: Array = [
	["1.1", ["ivy"]],
	["3.4", ["gangplank"]],
	["5.5", ["storehouse", "camp"]],
	["7.2", ["camp"]],
	["7.5", ["courtyard"]],
	# 7.6: one door at the foot of the carpet, placed with the stage, reached by the walk out.
	["7.6", ["palace"]],
	["7.7", ["brokenGate"]],
	["8.1", ["shattered"]],
	["1.2", []], ["1.3", []], ["1.4", []], ["1.5", []], ["2.1", []], ["3.1", []], ["3.2", []], ["3.3", []], ["7.3", []],
	["7.4", []], ["7.8", []], ["7.9", []], ["8.2", []], ["8.3", []], ["8.4", []],
]


## The landmark styles of a sub-level's direct walks (the steps its script returns, in order; a walk inserted at run
## time is not one): `(step as StepWithDef).def?.goal?.landmark?.style`, the undefined ones left out.
static func _direct_landmarks(id: String) -> Array[String]:
	var found: Variant = Chapters.find_sub_level(id)
	if found == null:
		push_error("missing scene %s" % id)
		return []
	var ch: CampaignTypes.ChapterDef = (found as Dictionary)["chapter"]
	var steps: Array[Step] = ch.sub_levels[int((found as Dictionary)["index"])].script_fn.call()
	var out: Array[String] = []
	for step: Step in steps:
		var def: Variant = step.get("_def")
		var goal: Variant = (def as Dictionary).get("goal") if def is Dictionary else null
		var landmark: Variant = (goal as Dictionary).get("landmark") if goal is Dictionary else null
		var style: Variant = (landmark as Dictionary).get("style") if landmark is Dictionary else null
		if style != null:
			out.append(style)
	return out


func test_annotates_only_direct_walks_whose_destination_is_a_physical_threshold() -> void:
	var ran: int = 0
	for c: Array in CASES:
		var id: String = c[0]
		var want: Array[String] = []
		want.assign(c[1])
		check_eq(_direct_landmarks(id), want, id)
		ran += 1
	check_eq(ran, 23, "the TS's 23 cases")
	# Level 8 (phase 14): 8.1's shattered walk, the only one of its four scenes.
	check_eq(_direct_landmarks("8.1"), ["shattered"] as Array[String], "8.1")
	for id: String in ["8.2", "8.3", "8.4"]:
		check_eq(_direct_landmarks(id), [] as Array[String], id)


## Godot-only: a sub-level no chapter has is the TS's `throw new Error('missing scene ...')`.
func test_a_missing_scene_is_an_error() -> void:
	expect_errors(1, func() -> void:
		check_eq(_direct_landmarks("9.9"), [] as Array[String])
		check(str(logged_errors.back()).contains("missing scene 9.9"), str(logged_errors.back())))


func test_marks_both_possible_7_7_breach_walks_and_removes_the_old_manual_ivy_placement() -> void:
	# ch7.gd's two breach walks (7.7's branch on comradeship: FOLLOW HIS VOICE IN, or FOLLOW THE RATTLE OF HIS MAIL):
	# the TS's `ch7.match(/landmark: \{ style: 'breach'/g)` of length 2.
	var ch7: String = FileAccess.get_file_as_string(CH7_SOURCE)
	check(ch7.length() > 0, "ch7.gd read")
	check_eq(ch7.count("\"landmark\": {\"style\": \"breach\""), 2, "two breach walks in ch7.gd")
	var ch1: String = FileAccess.get_file_as_string(CH1_SOURCE)
	check(ch1.length() > 0, "ch1.gd read")
	check(not ch1.contains("func ivy_gate"), "no ivy_gate function")
	check(not ch1.contains("call_fn(ivy_gate)"), "no call of it")
	check(not ch1.contains("func ivyGate") and not ch1.contains("call_fn(ivyGate)"), "nor under the TS's name")
	# The ivy now comes with the walk's goal (and 1.1's call that keeps its creation point): the landmark is asked for
	# through ensure_exit_landmark, never placed as a prop.
	check(ch1.contains("ensure_exit_landmark({\"style\": \"ivy\", \"orientation\": \"NE\"}"), "1.1 asks for the ivy landmark")


func test_reuses_the_existing_neighborhood_wicket_and_jerusalem_city_gate_without_duplicates() -> void:
	var nb: StoryMaps.StoryMap = StoryMaps.STORY_MAPS["neighborhood"]
	var neighborhood: Level.LevelData = Level.parse_ascii_map(Array(nb.rows), nb.base, false)
	check(neighborhood.markers.has("8"), "marker 8")
	var santina: Level.TilePoint = neighborhood.markers.get("8")
	var wicket_distance: float = INF
	var wickets: int = 0
	for prop: Level.PropPlacement in neighborhood.props:
		if prop.kind == "wicket":
			wickets += 1
			wicket_distance = minf(wicket_distance, JsMath.hypot(prop.i - santina.i, prop.j - santina.j))
	check(wickets > 0, "wickets: %d" % wickets)
	check(wicket_distance <= 5, "the nearest wicket %s from Santina's gate" % JsNumber.to_str(wicket_distance))

	var jm: StoryMaps.StoryMap = StoryMaps.STORY_MAPS["jerusalem"]
	var jerusalem: Level.LevelData = Level.parse_ascii_map(Array(jm.rows), jm.base, false)
	check(jerusalem.markers.has("1"), "marker 1")
	var approach: Level.TilePoint = jerusalem.markers.get("1")
	var gate: Level.PropPlacement = null
	for prop: Level.PropPlacement in jerusalem.props:
		if prop.kind == "gate":
			gate = prop
			break
	check(gate != null, "a gate")
	if gate != null and approach != null:
		check(JsMath.hypot(gate.i - approach.i, gate.j - approach.j) <= 5, "the gate by the approach")
