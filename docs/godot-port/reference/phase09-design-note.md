# Phase 09 design note (shared representations; every agent of this phase follows it)

Read first: docs/godot-port/phases/09-story-flow.md, godot/CLAUDE.md (the porting rules, to the letter: every
`Math.round` is `JsMath.round`, every `Math.*` is `JsMath.*`, `Math.floor` for an index `floori` else `floorf`, `%` on
floats `JsMath.rem`, every `.sort` `StableSort.sort`, every number shown as text through `JsNumber.to_str` or
`JsJson.number_text` as the TS writes it (`${n}` of a whole number is its digits: `str(int(n))` only where n is
whole), no `Vector2` in logic, typed everything, `## Port of src/<path>.ts` on top), docs/godot-port/phases/COMMON.md
("Method"). The TS is the reference: never edit src/. Do not commit: the session commits. Do not edit
docs/godot-port/FILES.md, STATUS.md or godot/CLAUDE.md (the session does); DO list, in your final answer, the files you
wrote, the class names, any rename of a member (Node2D clashes etc.), any deviation, and the test counts.

## Locks and commands (from the repository root /home/user/supervillained-vg1-mod1)

Several agents and the session work in the tree at once: EVERY Godot or dump command runs under the one lock:
- `flock build/godot.lock npm run godot:prepare`  (after adding or renaming a class_name: the global class cache)
- `flock build/godot.lock npm run godot:test -- <test stem>`  (one test file, e.g. test_story_card_layout)
- `flock build/godot.lock npm run godot:dump -- --only=<area>`  (your fixtures; then `godot:dump:check -- --only=<area>`)
Never run the whole suite, verify or the smoke (the session does). Never run two Godot commands at once. Scratch files:
a folder of your own under /tmp/claude-0/s/605661603328/scratchpad/<your-label>/. A mutation check (rule of godot/CLAUDE.md,
"Fixtures that bite"): one plausible mutation applied, the test run and the file restored INSIDE ONE hold of the lock
(`flock build/godot.lock bash -c '...'`), never leaving a mutant behind.

## Names (class_name unique, never a Godot class; grep `class_name X$` first)

| TS file | Godot file | class_name | notes |
|---|---|---|---|
| src/core/flow/storyCards.ts | godot/src/core/flow/story_cards.gd | StoryCards | statics `notice_card(notice: String)`, `level_card(ch)`, `sub_level_card(ch, sub, replaying)`, `professor_card(ch)`, `ending_card(state)`, each returning an `Array` of CardLine Dictionaries |
| src/ui/screens/story/storyCardLayout.ts | godot/src/ui/screens/story/story_card_layout.gd | StoryCardLayout | inner classes below; consts `SIDEWAYS_CARD`, `UPRIGHT_CARD` (Dictionaries with the TS keys: `SIDEWAYS_CARD["MARGIN"]`); statics `left_wish_of`, `paginate`, `plan_sideways_card`, `plan_upright_card`, `page_after_replan` |
| src/ui/screens/story/storyCardScene.ts | godot/src/ui/screens/story/story_card_scene.gd | StoryCardScene (extends SvScene, kind "StoryCardScene", pauses_below) | `_init(game, bg_color: int, lines: Array, on_done: Callable)`; statics `upright_blocks(lines, advance, cell_h, face_h)`, `sideways_blocks(...)` |
| src/ui/screens/story/storyMenuScene.ts | godot/src/ui/screens/story/story_menu_scene.gd | StoryMenuScene (SvScene, "StoryMenuScene") | `_init(game, state: Dictionary, chapters: Array[CampaignTypes.ChapterDef], actions: Dictionary)`; static `sideways_meters(rows: Array, max_chars: float) -> Variant` (a String or an Array of spans; rows are `[name, value]` pairs) |
| src/ui/screens/story/storyChapterScene.ts | godot/src/ui/screens/story/story_chapter_scene.gd | StoryChapterScene (SvScene, "StoryChapterScene") | `_init(game, state, ch, actions)` |
| src/ui/screens/story/storyPauseScene.ts | godot/src/ui/screens/story/story_pause_scene.gd | StoryPauseScene (SvScene, "StoryPauseScene") | `_init(game, actions)` |
| src/ui/screens/story/bookScene.ts | godot/src/ui/screens/story/book_scene.gd | BookScene (SvScene, "BookScene") | `_init(game, state: Dictionary, on_close: Callable)`; `exit()` stops the band |
| src/ui/story/band/bandPage.ts (STUB until 10) | godot/src/ui/story/band/band_page.gd | BandPage (Node2D) | `## STUB until phase 10` on top; inner `BandPage.PaperButton` ported whole (the TS PaperButton); const `PAPER` (bandPad.ts's PAPER, which phase 10 moves to band_pad.gd); see "The band page stub" |
| src/ui/screens/couchScene.ts | godot/src/ui/screens/couch_scene.gd | CouchScene (SvScene, "CouchScene", pauses_below false) | `_init(game, on_close: Callable)` |
| src/ui/screens/glossaryEntries.ts | godot/src/ui/screens/glossary_entries.gd | GlossaryEntries | inner classes for the TS interfaces; `GLOSSARY_SECTIONS`, `GLOSSARY_PAGES` static vars |
| src/ui/screens/glossaryScene.ts | godot/src/ui/screens/glossary_scene.gd | GlossaryScene (SvScene, "GlossaryScene", pauses_below false) | inner `HandRing` (its TS `draw(pageTime)` is `paint(page_time)`: CanvasItem has a `draw` signal) |

`storyOptions.ts` is already ported (phase 06, `StoryOptions`). The flows (`flow.gd`, `story_flow.gd`) are the
session's (step B): they will call the constructors above exactly as written here.

## Shapes

- **CardLine** (storyCardScene.ts): a Dictionary with the TS keys, absent when the TS leaves them out: `text` (a String
  or an Array of span Dictionaries `{"text", "color"}` as `Names.with_names` returns them), `color` (String), `scale`
  (float), `gap` (float), `align` ("center" | "justify" | "left"), `portrait` (bool). Read with `.get(key)` and the TS
  defaults (`l.gap ?? 8` is `l.get("gap", 8.0)` only where the key is absent or null).
- **CardBlock** (storyCardLayout.ts, an interface of functions): `StoryCardLayout.CardBlock` RefCounted with
  `height: Callable` ((width: float, left: bool) -> float; GDScript: name it `height_fn` if `height` clashes with
  nothing it may stay `height`), `gap: float`, `left_wish: Callable` (empty Callable: absent), `long: LongText` (null:
  absent) where `StoryCardLayout.LongText` has `lines: Callable` ((width) -> float), `line_h`, `line_gap`.
- **CardPiece**: `StoryCardLayout.CardPiece` (block: int, x, y, width: float, lines: `LineRange` or null (from, count),
  left: bool). **CardPlan**: `StoryCardLayout.CardPlan` (side: bool, pages: Array of `Array[CardPiece]`, tap_x, tap_y).
  `paginate` returns an Array of `StoryCardLayout.Page` (items: Array[Placed], height); `Placed` (block, y, h, lines).
- Screen actions objects are Dictionaries of Callables with snake_case keys of the TS names: the story menu's
  `play` (ch) / `cont` / `book` / `back` / `unlocked` (ch) -> bool; the chapter screen's `play` (sub) / `back`; the story
  pause's `resume`, `restart`, `skip` (absent, null or an empty Callable: no row, as PauseScene does), `book`, `sound`,
  `muted` () -> bool, `text_speed`, `text_speed_label` () -> String, `controls`, `menu`.
- The campaign state is the phase 07 Dictionary (camelCase keys, every number a float, lists untyped Arrays):
  `state["meters"]["sentiment"]`, `state["completed"]`, `state["book"]["values"]`, `state["kit"]["found"]`,
  `state["belly"]["treats"]`, `state["band"]`, `state["coins"]`, `state["playTime"]`. A meter's text `${m.grace}` is
  `JsJson.number_text(x)` (meters are whole; keep the TS's text for any number).
- Colours: the TS's CSS strings stay Strings (`Retro.C.yellow`, `"#9aa4c0"`); the TS numbers (`0x140a24`) are what the
  ported SvGraphics' `fill` takes in the existing screens (look at pause_scene.gd, level_end_scene.gd, paper_card.gd).
- Node2D clashes (rule 1): a TS member `title`, `box`, `menu`, `bg` may stay; `scale`, `position`, `visible`, `name`,
  `width`, `height`, `draw`, `show`, `hide`, `w`/`h` of an SvScene (Overlay already has `w`, `h`) need care: rename and
  list them. PIXI's `destroy({children: true})` is `remove_child` + `queue_free()` (rule 9).
- Chapters: `Chapters.CHAPTERS` lists level 1 only until phase 14; the TS has eight. A screen that reads CHAPTERS
  (COUCH, the story menu given `chapters`) is compared against the TS with the eight levels: the test helper
  `godot/tests/story_chapters.gd` (`StoryChaptersFixture.chapters()`, `swap(list)`, `restore(old)`) builds the TS's
  eight ChapterDefs (no scripts) from the fixture `story_chapters/chapters` (scripts/godot/dump/story_chapters.dump.ts,
  already written: number, title, menuTitle, intro, cast, theme, music, professor, the sub-levels' id, title, happens,
  source, greenZone). Use it; never edit it without saying so in your answer.

## Fixtures (one dump area per group; doubles as `d:` bits through `_lib.ts`'s `d`)

Each group writes its own `scripts/godot/dump/<area>.dump.ts` (computed in the harness's Chromium on the booted game:
real textures, the real pixel font) and its Godot test. Record what the screens draw, not only the pure functions:
for a screen built and resized through a list of views (upright, sideways and the narrow ones: reuse `SIZES` of
`layout.dump.ts` and add a negative or odd one where a rounding can show), every PixelText's content, style keys that
matter (color, scale, max_width, align), position and origin, every menu row's box and text, and every Graphics' fill
instructions (as `layout.dump.ts` records `paint`); the Godot test builds the same screen and compares exactly
(positions are whole or halves: `check_bits`). Keep a fixture under 1 MB (binary if bigger).

## The band page stub (until phase 10)

`BookScene` (bookScene.ts) holds a `BandPage` (the Book's last page) and a `PaperButton` (BAND >). Phase 10 ports
bandPage.ts whole. Until then `godot/src/ui/story/band/band_page.gd`: `class_name BandPage extends Node2D`, `## STUB until
phase 10` on top, with:
- `PaperButton` (inner class, the TS class ported exactly: `w`, `h`, `focused`, `set_word`, `contains`, its `draw` as
  `paint` (CanvasItem has `draw`), `_fit`), and `PAPER` (bandPad.ts's object: ink, head, faint, pad, padOn, padOut,
  edge, focus, and the rest of its keys) as a const Dictionary;
- `BandPage`: `_init(game, band: Dictionary)`; the heading THE ONE-DOG BAND, `< BACK` and `CLOSE` PaperButtons placed as
  the TS's `layout(w, h, wide)` places them (heading, prevButton, closeButton only: no pads, drummer, PLAY, status or
  caption); `update(dt, input) -> Variant` ("prev" | "close" | null): taps on < BACK and CLOSE as the TS presses them,
  nothing else; `stop()` does nothing. The page shows nothing more (a deviation the session writes in STATUS.md).

## What to answer

Files written (paths), class names, renames, deviations from the TS (each with the reason), fixture areas and sizes,
test files and their counts (passing), and the mutations you tried and that the tests caught.
