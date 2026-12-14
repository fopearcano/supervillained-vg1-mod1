/** The Green Zone walk (1.0): needs, treats, pollution, lives, score, critters, the attack and the band's ambush. */

/**
 * The hunger meter's timeline (the owner's numbers), in seconds from a full meter while he moves,
 * walking or running alike: SATED_TIME until he is hungry (the bar blinks, EAT TREATS!, slower
 * stamina recovery: ENERGY.HUNGRY_RECOVERY), then HUNGRY_TIME more until he starves (a life lost).
 * HUNGER's rates and thresholds are derived from these. Standing still lasts longer
 * (IDLE_DRAIN_RATIO).
 */
const HUNGER_TIMES = {
  MAX: 100,
  SATED_TIME: 20,
  HUNGRY_TIME: 20,
  /** Drain standing still as a share of moving, as it was (1.6 to 3.6 a second): a resting dog lasts 90 s. */
  IDLE_DRAIN_RATIO: 1.6 / 3.6,
  /**
   * Drain running as a share of walking. It was 6.1 / 3.6 (the same hunger a tile, so a run cost
   * more a second); 1 since the owner set the timeline in seconds: with RUN by the stick, the
   * default, a full push runs whenever the ENERGY meter allows (about 2/3 of the time), and the
   * seconds came out a third shorter.
   */
  RUN_DRAIN_RATIO: 1,
} as const;

/** Seconds moving from full to starving. */
const STARVE_TIME = HUNGER_TIMES.SATED_TIME + HUNGER_TIMES.HUNGRY_TIME;
const HUNGER_DRAIN_WALK = HUNGER_TIMES.MAX / STARVE_TIME;

export const HUNGER = {
  ...HUNGER_TIMES,
  /** He starts full. */
  START: HUNGER_TIMES.MAX,
  /** Drain per second by activity: 2.5 walking or running (100 / 40), 1.11 standing. */
  DRAIN_IDLE: HUNGER_DRAIN_WALK * HUNGER_TIMES.IDLE_DRAIN_RATIO,
  DRAIN_WALK: HUNGER_DRAIN_WALK,
  DRAIN_RUN: HUNGER_DRAIN_WALK * HUNGER_TIMES.RUN_DRAIN_RATIO,
  /** Hunger restored after losing a life: the bar refills halfway, which is the hungry threshold. */
  REFILL_ON_LIFE_LOST: HUNGER_TIMES.MAX / 2,
  /** At or below this he is hungry: 50, HUNGRY_TIME moving before he starves. */
  LOW_WARNING: (HUNGER_TIMES.MAX * HUNGER_TIMES.HUNGRY_TIME) / STARVE_TIME,
} as const;

export const TREAT = {
  /** Hunger per treat: a dog has to keep eating along the way (it was 16, and hunger never mattered). */
  HUNGER: 6,
  /**
   * Digestion per treat (DIGESTION.MAX makes a poop): one poop every ~29 treats, so eating all
   * 160 of the Green Zone makes 5 (560 / 100). It was 26, a poop every 4 treats.
   */
  DIGESTION: 3.5,
  SCORE: 50,
  PICKUP_RADIUS: 0.55,
  /** Eating one: seconds of the eat clip (it does not stop him) and the hop it gives him. */
  EAT_TIME: 0.3,
  EAT_BUMP: 0.22,
  /** No treat within this distance (tiles) of the start or the exit, the two ends of the walk. */
  ROUTE_END_GAP: 2.5,
  /**
   * Treats lie in groups, like the rings of a Sonic level (systems/greenZone/placement.ts): a shape is
   * drawn by weight, at one of its sizes (treats). A diamond is a square on the grid: 8 round
   * its outline, or 5 (corners and middle, turned an eighth for MIN_SCREEN_GAP). A circle of 7
   * never clears MIN_SCREEN_GAP: a 7 drawn is laid as a 6. An S is a trail standing upright on
   * screen, along the walk (S_SLOPE, S_SPACING): 57 × 90 px at 9, 66 × 112 px at 11. It needs a
   * long open stretch that way and does not always fit (then a smaller S, then a row): at weight
   * 1.75 the Green Zone has 3 of its 34 groups (31 of its 160 treats), a few trails, not a third
   * of the park.
   */
  GROUPS: [
    { shape: 'row', weight: 5, sizes: [3, 4, 5] },
    { shape: 'arc', weight: 3, sizes: [4, 5, 6] },
    { shape: 'circle', weight: 2, sizes: [6, 7, 8] },
    { shape: 'diamond', weight: 2, sizes: [5, 8] },
    { shape: 's', weight: 1.75, sizes: [9, 11] },
  ],
  /**
   * An S trail is one wave of a sine along its axis, running at most this many degrees off it (on
   * the ground), at its middle and at its two ends. Upright on screen its swing across is doubled
   * and its length halved: at 45 it is about 3 wide for 5 high, the letter's proportions; at 58 it
   * would already be as wide as high.
   */
  S_SLOPE: 45,
  /** The last treats of a level go one by one, alone, into the widest gaps left. */
  LONE: 6,
  /** Tiles between neighbouring treats of a group. */
  GROUP_SPACING: 0.9,
  /**
   * Tiles between neighbouring treats of an S trail, more than GROUP_SPACING: upright on screen an
   * S runs straight up at its bends, where 0.9 tiles is only 10 px, less than a bone is high. At
   * 1.2 a step in any direction keeps two bones apart (13 × 8 px, bobbing BOB): straight up it is
   * 13.6 px, and an S's bones are 1.5 px clear of each other at the least.
   */
  S_SPACING: 1.2,
  /** Pixels a treat's bone bobs up and down over the ground (entities/items.ts). */
  BOB: 3,
  /**
   * Pixels on screen at least between two treats of a group (systems/greenZone/placement.ts
   * `clearTurns`), a straight line: a bone's height (8) and its bob, so no bone of a group sits
   * within about 25 degrees of straight above another. Further round, two may still overlap a
   * pixel or two at the bob's extremes (a circle of 6: 9.8 px up and 5.3 across, 1.2 px at worst;
   * the bones' boxes, 13 px across or 11 up, would rule out almost every circle). At
   * GROUP_SPACING a step straight up the screen is only 10.2 px:
   * a shape is not laid at a turn that puts two of its bones that way. Rows (16.1 px at least) and
   * S trails (13.6) always clear it; arcs, circles and the diamond of 5 do not at every turn.
   */
  MIN_SCREEN_GAP: 11,
  /** Radius (tiles) of the circle an arc's treats sit on. */
  ARC_RADIUS: 2.2,
  /** Every treat of a group is at least this far (tiles) from every treat of another group. */
  GROUP_GAP: 4,
  /**
   * A group goes round a spot drawn among those at least this fraction of the farthest one's
   * distance from every treat: even coverage of the park, but no lattice.
   */
  CENTRE_SLACK: 0.85,
  /**
   * The park's edge counts as a treat this many times a spot's distance to the hedge (a mirror),
   * so groups sit out in the open rather than against the hedges; the hedge is looked for only
   * within EDGE_SCAN tiles.
   */
  EDGE_WEIGHT: 1.5,
  EDGE_SCAN: 8,
  /** Shifts (tiles, in 8 directions) tried when a shape does not fit round its spot. */
  FIT_SHIFTS: [0.5, 1, 1.5],
  /** Free ground (tiles) round a treat: no hedge, trunk, prop or water within it. */
  CLEARANCE: 0.3,
} as const;

export const DIGESTION = {
  MAX: 100,
  /** Seconds the "need to poop" warning lasts before the automatic poop. */
  WARNING_TIME: 3,
  /** Seconds Zampanò squats (no control). */
  SQUAT_TIME: 0.8,
  /** The pile lands this far (tiles, on each axis) behind him, and the squat gives this hop. */
  BEHIND: 0.15,
  SQUAT_BUMP: -0.25,
  /** During the warning, a ring pulses on the nearest bush or tall grass within this many tiles. */
  HIDE_SEARCH: 10,
  /** Seconds between two of those rings. */
  HIDE_PULSE: 0.45,
  /**
   * Each ring grows to HIDE_RADIUS tiles in HIDE_RING_TIME s, HIDE_RING_WIDTH px wide (over the
   * props and characters: entities/effects/hideMarker.ts).
   */
  HIDE_RADIUS: 1.1,
  HIDE_RING_TIME: 0.6,
  HIDE_RING_WIDTH: 2,
} as const;

/** Pollution footprint of a poop, by surface. Radius in tiles, strength = dirt at the center. */
export const POOP = {
  LOW: { radius: 0.9, strength: 0.75 },
  MEDIUM: { radius: 1.7, strength: 1 },
  HEAVY: { radius: 2.6, strength: 1 },
  /** Unattended poops slowly spread: radius grows by this factor over GROW_TIME. */
  GROW_FACTOR: 1.45,
  GROW_TIME: 35,
  GROW_TICK: 0.5,
  /** Points for cleaning a poop pile with pee. */
  CLEAN_SCORE: 100,
} as const;

export const BLADDER = {
  /** Pees he holds (the droplets over the PEE button); drinking refills them all. */
  MAX_CHARGES: 5,
  START_CHARGES: 5,
  /** Seconds to regenerate one charge. */
  REGEN_TIME: 18,
  PEE_TIME: 0.7,
  MARK_TIME: 0.9,
  RADIUS: 2.2,
  MARK_RADIUS: 3.2,
  SCORE: 20,
  MARK_SCORE: 150,
  /** Seconds between two drinks. */
  DRINK_COOLDOWN: 1.5,
  DRINK_TIME: 0.6,
} as const;

export const POLLUTION = {
  /** A tile counts as clean when its dirt is below this. */
  CLEAN_THRESHOLD: 0.3,
  /** Visual: overlay alpha = MIN + (MAX - MIN) * dirt (only drawn above VISIBLE). */
  VISIBLE: 0.04,
  OVERLAY_MIN_ALPHA: 0.3,
  OVERLAY_MAX_ALPHA: 0.95,
  /** Seconds the "freshly re-greened" highlight lasts. */
  FRESH_TIME: 1.2,
} as const;

export const ZONE = {
  /** Health (clean fraction) mapped to 0 stars and 5 stars. */
  HEALTH_ZERO_STARS: 0.8,
  HEALTH_FULL_STARS: 0.995,
  /** End-of-level health penalty per missing pee when PEES < POOPS. */
  PEE_DEFICIT_PENALTY: 0.012,
} as const;

export const LIVES = {
  START: 2,
  /** The title's counter (next to INSERT BRAIN) adds lives up to this many... */
  MAX: 9,
  /** ...each one above START costs this share of his speed in the Green Zone walk. */
  SPEED_COST: 0.05,
} as const;

export const SCORE = {
  /** Time bonus per second under the level's par time. */
  TIME_BONUS_PER_SECOND: 10,
  /** End-of-level bonus per star. */
  STAR_BONUS: 500,
} as const;

export const CAT = {
  /** Faster than Zampanò walking, slower than running: catching one takes a run. */
  SPEED: 3.9,
  RADIUS: 0.22,
  TOUCH_RADIUS: 0.55,
  /** Cats start fleeing when Zampanò is closer than this. */
  ALERT_DISTANCE: 5,
  LIFETIME: 16,
  COINS: 5,
  SCORE: 250,
  /** Seconds between flee-direction re-evaluations. */
  THINK_INTERVAL: 0.18,
  SPAWN_MIN_DISTANCE: 5,
  SPAWN_MAX_DISTANCE: 8,
} as const;

export const BALL = {
  MAGNET_RADIUS: 3.6,
  /** Max pull speed (tiles/s) at the ball: beats walking near the ball, not running. */
  MAGNET_STRENGTH: 5,
  GRAB_RADIUS: 0.45,
  LIFETIME: 22,
  FETCH_TIME: 2,
  FETCH_HUNGER: 8,
  TIME_PENALTY: 5,
  SPAWN_MIN_DISTANCE: 4,
  SPAWN_MAX_DISTANCE: 7,
} as const;

export const ATTACK = {
  /** Under-attack triggers when health drops below this... */
  HEALTH_THRESHOLD: 0.95,
  /** ...and ends only once health is back above threshold + hysteresis. */
  HYSTERESIS: 0.004,
  /** Minimum seconds between two attacks. */
  COOLDOWN: 25,
  /** Seconds the big flashing title is shown. */
  TITLE_TIME: 2.6,
  /** Health deficit (below threshold) at which effects reach full intensity. */
  FULL_INTENSITY_DEFICIT: 0.08,
  BASE_INTENSITY: 0.35,
} as const;

/**
 * The band's ambush in the Green Zone walk (systems/greenZone/ambush.ts; who, where and what they say is
 * level data: LevelDef.events.ambush).
 */
export const AMBUSH = {
  /** Seconds between two voices: when they start (at warnFrom) and just before they jump in. */
  VOICE_EVERY: [3.4, 0.55] as readonly [number, number],
  /** Random spread of that interval (fraction of it). */
  VOICE_JITTER: 0.2,
  /**
   * The voices' text, kept inside the view: below the HUD, inside the sides (px). Held sideways
   * (OPTIONS > LANDSCAPE) the HUD is one band along the top, ending with MENU's label at 60, and
   * TOP 86 would put the lines on Zampano's head: LANDSCAPE_TOP instead. Sideways they (and the
   * other popups kept in view: POLLUTION SURGE!, the fetch) also keep off each other and out of the
   * bottom corners, the thumbs' (either hand; ui/touch/touchLayout.ts): LANDSCAPE_CORNER_W px in
   * (PEE's droplets reach 114) and LANDSCAPE_CORNER_H px up (the resting joystick's ring 91, BARK
   * 75), LANDSCAPE_CORNER_RUN_H with the RUN button (CONTROLS > RUN: HOLD or TOGGLE; its top 121).
   */
  VOICE_INSET: { SIDE: 6, TOP: 86, LANDSCAPE_TOP: 60, LANDSCAPE_CORNER_W: 116, LANDSCAPE_CORNER_H: 92, LANDSCAPE_CORNER_RUN_H: 125 },
  /**
   * At NOW! the band rushes in from outside the view, from the sides: each member's screen
   * direction from Zampanò (x right, y down), the leader first.
   */
  ENTRY_DIRS: [[-1, 0.15], [1, -0.1], [1, 0.45]] as readonly (readonly [number, number])[],
  /** How far past the view's edge they start (px), and farther tries when that spot is blocked. */
  ENTRY_MARGIN: 18,
  ENTRY_STEPS: [0, 14, 28, 44] as readonly number[],
  /** Angles (degrees) tried around a member's direction when its line in is blocked. */
  ENTRY_ANGLES: [0, 12, -12, 24, -24, 36, -36, 50, -50] as readonly number[],
  /** Failing every spot outside the view: the farthest clear one inside, but not closer than this (px). */
  ENTRY_MIN_PX: 48,
  /** Body radius checked along a member's straight run in (tiles). */
  RUN_BODY: 0.25,
  /** Running speed of the band rushing in (tiles/s) and the longest the rush may last (s). */
  JUMP_SPEED: 9,
  JUMP_MAX: 1.6,
  /**
   * The big NOW! (ui/effects/shout.ts): seconds to punch in, to hold, to blow away; its start and peak
   * scale over the resting size; the resting width as a share of the view's width (at most). Just
   * the word: no balloon, no flash (the owner's call), so it is drawn wider than before.
   */
  SHOUT_IN: 0.12,
  SHOUT_HOLD: 0.8,
  SHOUT_OUT: 0.28,
  SHOUT_FROM: 2.6,
  SHOUT_WIDTH: 0.88,
  /** The word's shake while it holds (px). */
  SHOUT_JITTER: 2,
  /** How far around Zampanò they land (tiles), and how wide their circle grows while they scare
   * him: they poop where they run, so the piles spread out of one pee's reach. */
  RING: 2,
  RING_WIDEN_TO: 3.4,
  /** Seconds Zampanò stays frozen with fright while they bark around him (if he never barks back). */
  SCARE_TIME: 2.4,
  /**
   * He barks back (the owner: bullied, he can still try): a bark in the rush or the fright reaches
   * the band members within BARK_BACK_RANGE tiles and BARK_BACK_HALF_ANGLE radians of where he
   * barks (wider than at the pug, as at the cats: the circle widens to RING_WIDEN_TO). Each one
   * reached is pushed off (BARK_BACK_KNOCK tiles/s, decaying), flinches for BARK_BACK_FLINCH s (no
   * bark from it meanwhile) and its next pile waits BARK_BACK_HOLD s more. Each bark that reaches
   * one cuts BARK_BACK_CUT s off the fright (one taken in the rush counts in it), never below
   * SCARE_MIN s: they leave sooner, with fewer piles. A bark also ends his own freeze at once
   * (systems/greenZone/threatLogic.ts, barkAllowed).
   */
  BARK_BACK_RANGE: 3.6,
  BARK_BACK_HALF_ANGLE: 0.975,
  BARK_BACK_KNOCK: 3.2,
  BARK_BACK_FLINCH: 0.3,
  BARK_BACK_HOLD: 0.5,
  BARK_BACK_CUT: 0.6,
  SCARE_MIN: 0.6,
  /** Push away from the leader when the fright starts (tiles/s). */
  SCARE_KNOCK: 3,
  /** Circling speed around him (tiles/s) and seconds between two barks of each one. */
  CIRCLE_SPEED: 2.2,
  BARK_EVERY: 0.55,
  /** Poop piles each band member leaves where it stands while circling him. */
  POOPS_EACH: 2,
  /** Seconds to run off and vanish, and their speed (tiles/s). */
  LEAVE_TIME: 2.2,
  LEAVE_SPEED: 6,
  /** Bagnaskiz's usual attack waits while the band lies in wait, and this long after it leaves (s). */
  ATTACK_GRACE: 8,
  /** Seconds a band member squats to poop (its whole clip, sped up to fit). */
  POOP_SQUAT: 0.6,
  /** Camera shake at the jump and at the fright. */
  SHAKE: 5,
} as const;

export const BAGNASKIZ = {
  /** A little slower than Zampanò walking. */
  SPEED: 2.65,
  FLEE_SPEED: 5.6,
  RADIUS: 0.3,
  HITS_TO_FLEE: 3,
  /** Pollution trail stamp. */
  TRAIL_RADIUS: 0.95,
  TRAIL_STRENGTH: 0.8,
  TRAIL_INTERVAL: 0.25,
  KNOCKBACK_SPEED: 7,
  KNOCKBACK_DECAY: 9,
  STUN_TIME: 0.7,
  /** Bump into Zampanò: hunger loss and knockback. */
  BUMP_HUNGER: 6,
  BUMP_COOLDOWN: 1.2,
  SPAWN_DISTANCE: 9,
  /** Re-target interval (s). */
  RETARGET: 2.5,
  FLEE_SCORE: 400,
} as const;

export const BARK = {
  COOLDOWN: 0.45,
  RANGE: 2.8,
  /** Half-angle of the bark cone (radians). */
  HALF_ANGLE: 0.75,
  WAVE_SPEED: 9,
  ANIM_TIME: 0.3,
} as const;
