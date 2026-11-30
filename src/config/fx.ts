/** Screen effects. */

export const FX = {
  SHAKE_DECAY: 9,
  SHAKE_POOP: 2,
  SHAKE_HURT: 4,
  SHAKE_BARK: 1.2,
  SHAKE_HIT: 3,
  POPUP_TIME: 1.1,
  SCORE_POPUP_TIME: 0.9,
  TRANSITION_TIME: 0.45,
  /**
   * Seconds a Green Zone tip (PEE TO CLEAN IT!, POOP IN A BUSH!...) stays on the hint line. Tips
   * that come together wait in turn (systems/greenZone/tipQueue.ts), TIP_GAP seconds apart.
   */
  TIP_TIME: 3,
  TIP_GAP: 0.25,
  /** Seconds the HUD's star row blinks when the zone's stars change. */
  STAR_FLASH: 0.9,
} as const;
