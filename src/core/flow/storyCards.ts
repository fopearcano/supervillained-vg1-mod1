/**
 * What the story's cards say (StoryCardScene, shown by storyFlow.ts): the blocks of each, pure, so
 * tests/campaign.test.ts can check that every card fits above TAP TO CONTINUE or goes on over pages.
 */
import { endingNotes } from '../../content/campaign/endings';
import type { ChapterDef, SubLevelDef } from '../../content/campaign/types';
import { withNames } from '../../story/names';
import type { CampaignState, StoryNotice } from '../../systems/campaign/model';
import { ending } from '../../systems/campaign/rules';
import type { CardLine } from '../../ui/screens/story/storyCardScene';
import { C } from '../../ui/widgets/retro';

/** A save from before a rewrite (migrateV1, migrateV2): what was kept. */
export function noticeCard(notice: StoryNotice): CardLine[] {
  const text =
    notice === 'dream-rewritten'
      ? {
          title: 'THE DREAM HAS BEEN REWRITTEN',
          body: 'ZAMPANO NOW DREAMS ONE STORY: THE FOURTH CRUSADE, FROM VENICE TO CONSTANTINOPLE, AS A SMALL KNIGHT SEES IT. YOUR WALK IN THE GREEN ZONE AND THE BOWL (1.3) ARE KEPT, WITH YOUR COINS AND PLAY TIME; THE REST OF LEVEL 1 IS NEW. THE STORY STARTS AGAIN FROM 1.1, WITH FRESH METERS, BOOK AND COSTUMES.',
        }
      : {
          title: 'LEVEL 1 HAS BEEN REWRITTEN',
          body: "THREE SCENES OF LEVEL 1 ARE NEW: THE KNIGHT'S LESSONS UNDER THE DESK (1.2), SANTINA'S BALL (1.4) AND HIS OWN BED (1.5). PLAY THEM FIRST; EVERYTHING ELSE YOU PLAYED IS KEPT. COMMOZIONE IS NOW SENTIMENT, SUPERVILLAIN IS SUPERVILLAINED, AND THE MERAVIGLIA BOOK IS THE WONDERS BOOK.",
        };
  return [
    { text: text.title, color: C.yellow, scale: 1, gap: 14 },
    { text: text.body, color: C.white, align: 'justify', gap: 12 },
    { text: 'YOUR OLD SAVE IS KEPT ASIDE, UNTOUCHED.', color: '#9aa4c0' },
  ];
}

/** A level's card, before its first scene (the cast list and the scenes' sources in the chapter data are design information, not shown). */
export function levelCard(ch: ChapterDef): CardLine[] {
  return [
    { text: `LEVEL ${ch.number}`, color: C.hotPink, scale: 3, gap: 6 },
    { text: ch.title, color: C.green, scale: 2, gap: 16 },
    { text: withNames(ch.intro, C.white), color: C.white },
  ];
}

/**
 * A sub-level's card: what happens in it, and a note when it is replayed. The Green Zone walk's
 * (1.0) is one page with its level and what the walk is.
 */
export function subLevelCard(ch: ChapterDef, sub: SubLevelDef, replaying: boolean): CardLine[] {
  const replayNote = replaying ? [{ text: 'REPLAY: THE CAMPAIGN WILL NOT CHANGE', color: C.cyan }] : [];
  if (sub.greenZone)
    return [
      { text: `LEVEL ${ch.number}`, color: C.hotPink, scale: 3, gap: 6 },
      { text: ch.title, color: C.green, scale: 2, gap: 16 },
      { text: withNames(sub.happens, C.white), color: C.white, gap: 12 },
      ...replayNote,
    ];
  return [
    { text: `LEVEL ${ch.number}`, color: '#9aa4c0' },
    { text: `${sub.id} ${sub.title.toUpperCase()}`, color: C.yellow, scale: 1, gap: 14 },
    { text: withNames(sub.happens, C.white), color: C.white, gap: 14 },
    ...replayNote,
  ];
}

/** The Professor's aside at the end of a level. */
export function professorCard(ch: ChapterDef): CardLine[] {
  return [
    { text: '', portrait: true, gap: 10 },
    { text: ch.professor.after ? `PROFESSOR BEARDER (AFTER ${ch.professor.after})` : 'PROFESSOR BEARDER', color: '#f0d8a0', gap: 12 },
    { text: withNames(ch.professor.text, C.white), color: C.white, align: 'justify' },
  ];
}

/** The ending (THE KNIGHT or THE WITNESS, decided at 7.8), with what it says about his meters. */
export function endingCard(state: CampaignState): CardLine[] {
  const e = ending(state);
  const lines =
    e === 'knight'
      ? 'IN A LULL IN THE LOOTING HE CALLED THE PILGRIMS TO THEIR OATH, IN HIS OWN WORDS, AND UNDER THE DESK HE TOLD IT THAT WAY. ON THE LAWN BAGNASKIZ STEPPED ASIDE AND THE LANE STAYED OPEN. ZAMPANO DID NOT BECOME A HERO. HE WAS A SMALL KNIGHT WHO SAID ONE TRUE THING AT THE RIGHT MOMENT, AND HE IS A SMALL DOG WHO CAN SAY IT AGAIN TOMORROW.'
      : 'HE STOOD SILENT WHILE NIKETAS CALLED THE PILGRIMS TO THEIR OATH, AND UNDER THE DESK HE GAVE THE LINE BACK TO ITS OWNER. ON THE LAWN BAGNASKIZ STEPPED ASIDE ANYWAY, AND THE LANE STAYED OPEN. THE GIRL IS WITH HER FAMILY EITHER WAY; WHAT DIFFERS IS THE STORY HE CAN HONESTLY TELL. HE TOLD THAT ONE.';
  return [
    { text: e === 'knight' ? 'THE KNIGHT' : 'THE WITNESS', color: e === 'knight' ? C.cyan : '#c8a0ff', scale: 2, gap: 14 },
    { text: withNames(lines, C.white), color: C.white, align: 'justify', gap: 10 },
    { text: withNames(endingNotes(state).join(' '), '#c8c0e0'), color: '#c8c0e0', align: 'justify', gap: 14 },
    { text: `VALUES: ${state.book.values.length}  MARVELS: ${state.book.marvels.length}`, color: C.yellow, gap: 6 },
    { text: `SUPERVILLAINED ${state.meters.supervillained}  GRACE ${state.meters.grace}`, color: C.pink, gap: 16 },
    { text: 'THE END', color: C.green, scale: 2 },
  ];
}
