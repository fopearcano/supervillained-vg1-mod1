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
  /**
   * Watson's dirty trick (systems/combat/dirtyTrick.ts): a foe marked `trick` in a fight (the dream
   * errands 4.3 and 6.3) breaks off, trots to a spot beside a store near him on Zampanò's side (an
   * orange ring) and squats (the ring fills). A bark or a blow before it is full, a shove off the
   * spot or that store taken first stops him; otherwise one pile is left, "OOPS, MAN.". Stepped
   * in: a recoil and a flinch, never a heart. The same at every OPTIONS > DIFFICULTY level.
   */
  TRICK: {
    /** A trick starts only this far from him: just out of a bark's reach (BARK.RADIUS 2.3), as CUT_OFF.MIN. */
    MIN: 2.4,
    /** Only stores within this of his feet (his own patch: FOE.CHASE_RADIUS)... */
    REACH: 5,
    /** ...and not one Zampanò is about to take (tiles from him). */
    TARGET_MIN: 2.5,
    /**
     * The spot's distance from its store, and the room every store keeps from a spot or a pile:
     * STORY.PICKUP_RADIUS 0.7 + CONTACT 0.45 + 0.15 (a store can always be taken clean).
     */
    BESIDE: 1.3,
    /** Bearings tried round the store (radians from the way to Zampanò), in turn. */
    TURNS: [0, 0.6, -0.6, 1.2, -1.2],
    /** Clear ground round the spot: never in a way narrower than twice this (a gangplank, a pier). */
    ROOM: 1.1,
    /** Between two piles: always a way between them, and a recoil never lands in the next. */
    PILE_GAP: 2.5,
    /**
     * The spot is never nearer Zampanò than CLEAR, nor farther than SEEN: on screen (about 104 px
     * at most to a side, inside the 108 px half-view of DISPLAY.TARGET_WIDTH with the camera on him).
     */
    CLEAR: 1.5,
    SEEN: 4.6,
    /** His trot (tiles/s): faster than his chase, slower than Zampanò walks (PLAYER.WALK_SPEED 4.4). */
    SPEED: 3.2,
    /** Seconds to spare over the way at SPEED before the trot gives up. */
    SLACK: 0.5,
    /** The squat (s): the time to bark, strike or get there first. His poop clip is fitted to it. */
    SQUAT: 1.5,
    /** Shoved farther than this off his spot during the squat (a shield bash): stopped. */
    SPOT_SLACK: 0.35,
    /** Seconds before his first trick, and after any trick (done, stopped or not). */
    FIRST: 2,
    COOLDOWN: 6,
    /** No spot: he looks again after this long. */
    RETRY: 0.5,
    /** Piles he can leave until a knockdown (which clears them). */
    PILES: 2,
    /** Feet this near a pile's centre: he stepped in it (its ring is drawn this size). */
    CONTACT: 0.45,
    /** Stepped in: pushed back out (tiles/s, decaying: about 0.67 tiles) and a flinch (s, = HURT.TIME). */
    YUCK_KNOCK: 6,
    YUCK_TIME: 0.3,
    /** He says his line about it only from this near. */
    TAUNT: 8,
    /**
     * His lines one at a time (s, = a story popup's life, effects.say): a line waits until the last
     * one has gone, and his yuck line until the "YUCK!" has, so they never stack.
     */
    LINE_GAP: 1.2,
    /** Autopilot: it goes for a trick it saw this near; tiles this near a pile cost PILOT_COST. */
    PILOT_RANGE: 8,
    PILOT_CLEAR: 1,
    PILOT_COST: 30,
  },
  /**
   * Bagnaskiz's toll (systems/combat/toll.ts): a foe marked `toll` in a fight (the dream errands
   * 2.2, 3.2, 5.2, 6.1 and 7.9) breaks off, trots to a store near him (a violet ring round it, a
   * tether from his feet) and puts his paw over it (the ring fills). A bark or a blow before it is
   * full, a shove off his spot or that store taken first stops him; otherwise the store is gone, not
   * counted. Only spare stores, at most TAKES a walk. Never a heart, a meter or a flag. The same at
   * every OPTIONS > DIFFICULTY level.
   */
  TOLL: {
    /** A toll starts only this far from him: just out of a bark's reach (BARK.RADIUS 2.3), as TRICK.MIN. */
    MIN: 2.4,
    /** ...and only this near (over FOE.CHASE_RADIUS: he leaves his patch for a store; the leash still holds). */
    RANGE: 6,
    /** Only stores within this of his feet... */
    REACH: 5,
    /** ...not one Zampanò is about to take (over STORY.PICKUP_RADIUS 0.7)... */
    TARGET_MIN: 2.5,
    /** ...and near him (as TRICK.SEEN: inside the 108 px half-view with the camera on Zampanò)... */
    SEEN: 4.6,
    /**
     * ...and in the view as it is (px): the store this far inside its edges, the ring's half-width
     * (STORY.PICKUP_RADIUS × √2 × 16 ≈ 15.8) and a little. The camera leads Zampanò as he walks, so
     * SEEN alone could pick a store just off screen (the review).
     */
    VIEW_INSET: 18,
    /** Where he stands, from the store (tiles): his paws over it. */
    STAND: 0.6,
    /**
     * Bearings tried for the stand (radians from screen-up): behind the store only, so it is drawn
     * in front of his paws (beside or below it he would be drawn over it, the review). A store
     * with none of them clear is skipped.
     */
    TURNS: [0, 0.79, -0.79],
    /** His trot (tiles/s): faster than his chase, slower than Zampanò walks (PLAYER.WALK_SPEED 4.4). */
    SPEED: 3.2,
    /** Seconds to spare over the way at SPEED before the trot gives up. */
    SLACK: 0.5,
    /** The take (s): the time to bark, strike or get there first. His eat clip plays BITES times in it. */
    TAKE: 1.5,
    BITES: 2,
    /** Shoved farther than this off his spot during the take (a shield bash): stopped. */
    SPOT_SLACK: 0.35,
    /** Seconds before his first toll; after one stopped or foiled; after one taken or given up. */
    FIRST: 3,
    COOLDOWN: 8,
    AGAIN: 4,
    /** No store to take: he looks again after this long (only then). */
    RETRY: 0.25,
    /** Stores he may take in one walk (a knockdown does not give them back)... */
    TAKES: 2,
    /** ...and only while more than KEEP spare stores are left over the quota. */
    KEEP: 1,
    /** Autopilot: it goes for a toll it saw this near. */
    PILOT_RANGE: 8,
  },
  /** Autopilot: how often it swings, how close it goes, how often it raises the shield in time (× skill). */
  PILOT: { STRIKE_EVERY: 0.42, CLOSE: 0.95, GUARD_REACT: 0.9 },
} as const;
