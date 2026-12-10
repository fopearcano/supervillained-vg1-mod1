import type { RaiderDef } from '../types';

/**
 * The bullies in costume who come for the treats in the dream's walks (ChapterDef.raiders;
 * story/walk/forage.ts): the lawn's bully pug's job, done by the cast in the level's armour. Bark
 * them off. Their jeers keep their own voices: Jack's SIGNOR and LITTLE KNIGHT (errand.ts
 * CUT_OFF_LINES), Watson's MAN (TRICK_LINES), Bagnaskiz's SIGNOR VILLANO and his toll (TOLL_LINES).
 * ADAPTATION (docs/STORY.md, Systems).
 */
export const JACK_AT_THE_TREATS: RaiderDef = {
  who: 'jack',
  speaker: 'jack',
  lines: ['THESE ARE MINE, SIGNOR!', 'TOO SLOW, LITTLE KNIGHT!', 'A KNIGHT SHARES HIS BREAD, NO?'],
};

export const WATSON_AT_THE_TREATS: RaiderDef = {
  who: 'watson',
  speaker: 'watson',
  lines: ['FINDERS KEEPERS, MAN.', 'YOU WERE NOT EATING THAT, MAN.', 'CRUNCHY, MAN.'],
};

/** Bagnaskiz in the Emperor's face (level 7): his toll, taken in treats. */
export const EMPEROR_AT_THE_TREATS: RaiderDef = {
  who: 'bagnaskizEmperor',
  speaker: 'emperor',
  lines: ['SIGNOR VILLANO. THE EMPEROR TAKES HIS SHARE.', 'TRIBUTE, LITTLE DOG.', 'THE USUAL APOLOGY.'],
};
