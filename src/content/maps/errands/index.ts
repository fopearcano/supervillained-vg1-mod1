import { LEVEL2_ERRAND_MAPS } from './level2';
import { LEVEL3_ERRAND_MAPS } from './level3';
import { LEVEL4_ERRAND_MAPS } from './level4';
import { LEVEL5_ERRAND_MAPS } from './level5';
import { LEVEL6_ERRAND_MAPS } from './level6';
import { LEVEL7_ERRAND_MAPS } from './level7';
import { LEVEL8_ERRAND_MAPS } from './level8';

/** Every level's errand stages (one file per level), added to STORY_MAPS. */
export const ERRAND_MAPS = {
  ...LEVEL2_ERRAND_MAPS,
  ...LEVEL3_ERRAND_MAPS,
  ...LEVEL4_ERRAND_MAPS,
  ...LEVEL5_ERRAND_MAPS,
  ...LEVEL6_ERRAND_MAPS,
  ...LEVEL7_ERRAND_MAPS,
  ...LEVEL8_ERRAND_MAPS,
};
