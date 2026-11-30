/** The SOUND, MUSIC and SOUNDS rows shared by OPTIONS and the walk's pause. */
import { levelLabel } from '../text/format';
import type { MenuItem } from '../widgets/menu';
import { C } from '../widgets/retro';

/** What the SOUND, MUSIC and SOUNDS rows read and do (OPTIONS and the walk's pause menu). */
export interface SoundActions {
  toggleSound: () => void;
  muted: () => boolean;
  music: () => number;
  cycleMusic: () => void;
  sounds: () => number;
  cycleSounds: () => void;
}

/** The SOUND: ON/OFF, MUSIC: x and SOUNDS: x rows; `refresh` redraws the labels after a change. */
export function soundItems(actions: SoundActions, refresh: () => void): MenuItem[] {
  const row = (label: () => string, change: () => void): MenuItem => ({
    label,
    action: () => {
      change();
      refresh();
    },
    color: C.cyan,
  });
  return [
    row(() => (actions.muted() ? 'SOUND: OFF' : 'SOUND: ON'), actions.toggleSound),
    row(() => `MUSIC: ${levelLabel(actions.music())}`, actions.cycleMusic),
    row(() => `SOUNDS: ${levelLabel(actions.sounds())}`, actions.cycleSounds),
  ];
}
