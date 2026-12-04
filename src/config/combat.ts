/** BARK, SWORD and SHIELD in the story walks. */

/**
 * Fighting in the story (story/walk/combat.ts, rules in systems/combat/index.ts): BARK from the start, the
 * SWORD and the SHIELD once Zampanò is a knight (2.3). Nobody dies: a foe who runs out of
 * HP is routed (runs off); Zampanò at 0 HEALTH is knocked down and the walk starts again.
 * Distances in tiles, times in seconds, angles in radians.
 */
export const COMBAT = {
  /** Zampanò's hearts in a fight walk (a fight may set its own). */
  HEALTH: 5,
  SWORD: {
    RANGE: 1.45,
    /** Half the swing's arc in front of him. */
    HALF_ARC: 1.15,
    DAMAGE: 1,
    /** Shorter than the cooldown: one opening, one blow (no chains). */
    STUN: 0.3,
    /** Speed the blow pushes a foe back (tiles/s, decaying). */
    KNOCK: 2.6,
    COOLDOWN: 0.42,
    /** A parried blow (a guarded foe): both step back a little. */
    PARRY_KNOCK: 1.6,
    /** The swing's pose and its arc on screen. */
    ACTION_TIME: 0.22,
  },
  /** A bark is never parried, but staggers only briefly: a bark-only fight is a slow one. */
  BARK: { RADIUS: 2.3, DAMAGE: 0.5, STUN: 0.3, KNOCK: 3.2, COOLDOWN: 1.1 },
  SHIELD: {
    /** Blows from within this half-angle of where he faces are blocked. */
    HALF_ARC: 1.35,
    /** Walking speed with the shield up. */
    SPEED: 0.55,
    /** A tap (button, swipe, I pressed once) raises it this long; holding keeps it up. */
    PULSE: 0.8,
    /** Raising it shoves whoever is right in front (no stagger). */
    BASH_RANGE: 1.2,
    BASH_KNOCK: 4,
    /** A blocked blow staggers the attacker. */
    BLOCK_STUN: 0.6,
    BLOCK_KNOCK: 3,
  },
  FOE: {
    HP: 2,
    CHASE_SPEED: 1.6,
    CHASE_RADIUS: 5,
    /** They stop this close to him and swing. */
    STOP_AT: 0.75,
    ATTACK_RANGE: 0.95,
    /** A swing lands if he is still this close when it comes down. */
    REACH: 1.25,
    /** The raised arm before the blow (the ring under them fills): time to raise the shield. */
    WINDUP: 0.5,
    COOLDOWN: 1.5,
    /** Right after a swing they are open (no parry) this long. */
    RECOVER: 0.6,
    KNOCK_DECAY: 9,
  },
  HURT: { KNOCK: 4.5, INVULN: 0.9, TIME: 0.3 },
  /**
   * Jack's cut-off (systems/combat/cutOff.ts): a foe marked `cutOff` in a fight stops between MIN
   * and MAX tiles from Zampanò, a red lane fills on the ground from his feet across the place
   * where they would meet if Zampanò kept going (WINDUP), and he dashes along it (SPEED). Out of
   * the lane, he misses and stands winded (an opening); in it, one blow per run unless the shield
   * faces him. Closer than MIN he swings like any other foe.
   */
  CUT_OFF: {
    /** The run-up starts this far from him: just out of a bark's reach (BARK.RADIUS 2.3)... */
    MIN: 2.4,
    /** ...and no farther than this. */
    MAX: 4.5,
    /** Seconds before his first run-up, and between two of them. */
    FIRST: 0.8,
    COOLDOWN: 2.8,
    /** No clear lane: he looks again after this long. */
    RETRY: 0.4,
    /** The lane fills (s): the time to stop, turn, raise the shield, or close in and bark. */
    WINDUP: 0.9,
    /** Tiles/s: faster than Zampanò runs (PLAYER.RUN_SPEED 7.5), so stepping aside beats running. */
    SPEED: 8.5,
    /**
     * He aims where Zampanò, going on as he goes, would be when the run reaches him (the run-up
     * plus the run), at most LEAD tiles ahead of him (a walk covers about 6 in that time), and
     * never past the line across Jack's own feet (the lane never points away from Zampanò)...
     */
    LEAD: 4.5,
    /** ...but when Zampanò's way passes this near Jack (tiles), he is coming for him: a lane straight at him. */
    HEAD_ON: 1.25,
    /** ...and runs on past that point this far, unless something stops him first. */
    OVERSHOOT: 2.5,
    /** Reached within this (tiles): the lane is drawn twice as wide. */
    CONTACT: 0.6,
    /** His body along the lane (tiles): the ground has to be clear for it; behind his back by more, no contact. */
    BODY: 0.3,
    /** The lane is tried every LANE_STEP tiles (it ends up to this much short of a wall). */
    LANE_STEP: 0.25,
    /** The run gives up when a step makes less than this share of its way (a wall, a corner)... */
    STALL: 0.35,
    /** ...after its first STALL_GRACE seconds (he has only just set off). */
    STALL_GRACE: 0.05,
    /** Seconds to spare over the lane's length at SPEED before the run ends anyway. */
    RUN_SLACK: 0.25,
    /** A miss: seconds he stands winded (open to the sword even where foes parry). */
    WINDED: 1.6,
    /** A run broken on the shield: stagger (s) and push back (tiles/s); a swing's is 0.6 and 3. */
    BLOCK_STUN: 1.1,
    BLOCK_KNOCK: 4,
    /** A run that reaches him shoves him off the lane (tiles/s; a swing's knock is HURT.KNOCK). */
    SHOVE: 5.5,
    /** Behind the shield he turns to a cutting foe when he stands this near his lane (over CONTACT). */
    GUARD_MARGIN: 0.3,
    /** Autopilot: how near the lane counts as in it (over CONTACT), and how far it steps aside. */
    PILOT_MARGIN: 0.6,
    PILOT_DODGE: 1.8,
  },
  /** Autopilot: how often it swings, how close it goes, how often it raises the shield in time (× skill). */
  PILOT: { STRIKE_EVERY: 0.42, CLOSE: 0.95, GUARD_REACT: 0.9 },
} as const;
