/**
 * Every chapter of the TS campaign as the story's screens and cards read it (phase 09: godot/tests/story_chapters.gd,
 * StoryChaptersFixture, builds ChapterDefs of them, so the Godot tests of the cards, the story menu, a level's screen,
 * COUCH and the summary cover the eight levels while CHAPTERS lists the ported ones only): number, title, menuTitle
 * (absent: null), intro, cast, theme, music, professor { text, after (absent: null) }, and the sub-levels { id, title,
 * happens, source, greenZone (absent: 0) } in order. Computed in the harness's Chromium (src/content/campaign/chapters).
 */
import { CHAPTERS } from '../../../src/content/campaign/chapters';
import { fixture, type Fixture } from './_lib';

export function dump(): Fixture[] {
  const cases = CHAPTERS.map((ch) => ({
    number: ch.number,
    title: ch.title,
    menuTitle: ch.menuTitle ?? null,
    intro: ch.intro,
    cast: ch.cast,
    theme: ch.theme,
    music: ch.music,
    professor: { text: ch.professor.text, after: ch.professor.after ?? null },
    subLevels: ch.subLevels.map((s) => ({ id: s.id, title: s.title, happens: s.happens, source: s.source, greenZone: s.greenZone ?? 0 })),
  }));
  return [fixture('story_chapters', 'chapters', 'src/content/campaign/chapters/index.ts', cases)];
}
