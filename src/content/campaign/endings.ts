/** What the ending says about each meter. */
import { STORY } from '../../config';
import type { CampaignState } from '../../systems/campaign/model';
import { graceTier } from '../../systems/campaign/rules';

/** Extra ending lines from Grace and Standing. */
export function endingNotes(state: CampaignState): string[] {
  const out: string[] = [];
  const tier = graceTier(state);
  out.push(
    tier === 'high'
      ? 'HE KEPT THE FORMS HE SWORE TO, EVEN THE SMALL ONES NOBODY CHECKS.'
      : tier === 'mid'
        ? 'HE KEPT MOST OF THE FORMS HE SWORE TO. ABOUT THE REST HE HAS A LONG EXPLANATION.'
        : 'HE BROKE THE FORMS HE SWORE TO, AND EVERY AUTHORITY FORGAVE HIM. HE HAS NOT QUITE FORGIVEN HIMSELF.',
  );
  const st = state.meters.standing;
  out.push(
    st >= STORY.STANDING.FOND
      ? 'THE CAMP REMEMBERS HIM FONDLY. THE DOGS AT THE FENCES WATCH HIM DRINK AND SAY NOTHING.'
      : st >= STORY.STANDING.FAIR
        ? 'THE CAMP REMEMBERS HIM, MORE OR LESS.'
        : 'THE MARSHAL REMEMBERS WHO SPOKE AGAINST HIM. HE WALKED ON ANYWAY.',
  );
  return out;
}
