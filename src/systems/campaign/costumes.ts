/** Which costume he wears in the dream (pure). */
import { type CastKey, DREAM_ARMOUR, type PlayAs } from '../../core/assets/manifest';
import type { CampaignState } from './model';
import { isDreamChapter } from './rules';

/**
 * Skin Zampanò wears in the dream: the armour as soon as he has taken the cross (1.5; the dream
 * makes the rag a crusader's coat of mail), plain before. The sword and the shield come later,
 * with the `knight` ability (2.3).
 */
export function dreamSkin(state: CampaignState): 'zampano' | 'zampanoCross' | 'zampanoKnight' {
  if (state.abilities.includes('knight') || state.abilities.includes('cross')) return 'zampanoKnight';
  return 'zampano';
}

/**
 * Who a scene's character is in the dream: the cast wear their armour throughout it (the
 * owner's decision), so a cast key with an armoured sheet becomes that sheet (jack: jackKnight,
 * manifest DREAM_ARMOUR). Everything else is left as the script wrote it: levels 1 and 8, keys
 * already armoured, Bagnaskiz's faces, the cast without armour. `playAs`: the dog the player is
 * (`?as=`) already wears his own armour, so a plain copy of him in a script stays plain instead of
 * becoming a second armoured one. Pure (tested).
 */
export function dreamCostume<K extends string>(who: K, chapter: number, playAs: PlayAs = 'zampano'): K | CastKey {
  if (!isDreamChapter(chapter) || who === playAs) return who;
  return (DREAM_ARMOUR as Partial<Record<string, CastKey>>)[who] ?? who;
}
