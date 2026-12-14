/** The campaign: walks, mini-games, Sentiment, text speeds, the autopilot. */

/** Story mode (the VG1 campaign): dream walks, mini-games, meters, dialogue. */
export const STORY = {
  /** Dialogue typewriter, characters per second, per text-speed setting. */
  TEXT_CPS: { slow: 24, normal: 45, fast: 90, instant: 10000 },
  /**
   * Timed cards (story/steps/cardTiming.ts) stay up long enough to read: a card of MIN_CHARS or
   * more (big + small text) needs BASE + chars / CPS seconds (CPS: reading speed of the uppercase
   * pixel font, characters per second). A card shorter than that is lengthened to it and shows
   * the blinking TAP; one that would need more than TAP_ABOVE seconds waits for a tap.
   */
  CARD_READ: { MIN_CHARS: 60, BASE: 0.8, CPS: 17, TAP_ABOVE: 6 },
  PICKUP_RADIUS: 0.7,
  /**
   * The errands (content/campaign/chapters/errand.ts), each level's long walk to gather things and
   * see off foes. A scattered thing is the best of CANDIDATES random free tiles (the farthest from
   * those already placed: spread evenly), never within START_CLEAR tiles of where he starts.
   */
  ERRAND: { CANDIDATES: 24, START_CLEAR: 5 },
  /**
   * Seconds after a choice wheel appears during which a press does not pick: it was meant for the
   * line before (fast text, a key held down to skip dialogue), not for an option not yet read.
   */
  CHOICE_GUARD: 0.25,
  /** Reach goals count as reached within this radius (tiles) unless a walk sets its own. */
  GOAL_RADIUS: 0.8,
  /**
   * The walk's goal pointer (ui/hud/offscreenArrow.ts), in view px. A target counts as seen
   * inside [0, w] x [VISIBLE_TOP, h - VISIBLE_BOTTOM] (and inside the visor's slit). The arrow
   * (SIZE px, steady) keeps EDGE px from the sides and its centre between TOP (under the HUD) and
   * h - BOTTOM_CLEAR (above RUN and the gesture hints). The goal's name (CAPTION_MAX_W px wide at
   * most) sits beside the arrow, or CAPTION_LIFT px above a target in view, unless he is within
   * CAPTION_NEAR tiles of it.
   */
  GOAL_POINTER: {
    VISIBLE_TOP: 70,
    VISIBLE_BOTTOM: 20,
    EDGE: 14,
    TOP: 80,
    BOTTOM_CLEAR: 150,
    SIZE: 8,
    CAPTION_NEAR: 2.5,
    CAPTION_LIFT: 18,
    CAPTION_MAX_W: 112,
    // Held sideways (a view wider than tall, OPTIONS > LANDSCAPE): the HUD's band ends about 50 px
    // down (lower under a long objective and a mode bar: the HUD's own bottom wins then) and the
    // thumb buttons sit in the bottom corners, clear of the edges where the arrow runs. The goal's
    // name keeps out of the corners (CORNER_W x CORNER_H: the buttons, RUN's top included, and the
    // resting joystick, either hand).
    LANDSCAPE_VISIBLE_TOP: 54,
    LANDSCAPE_TOP: 60,
    LANDSCAPE_BOTTOM_CLEAR: 40,
    LANDSCAPE_CORNER_W: 110,
    LANDSCAPE_CORNER_H: 125,
  },
  /** Sight cones: alert gained per second while seen, lost per second while hidden. */
  ALERT_GAIN: 2.2,
  ALERT_DECAY: 1.2,
  /** A hostile actor this close catches Zampanò. */
  HOSTILE_TOUCH: 0.6,
  /** Bushes hide him from guards farther than this. */
  BUSH_HIDE: 1.2,
  PACE: {
    GAIN: 0.06,
    CHARGE: -0.35,
    TURN_BACK: -0.6,
    STILL: -0.12,
    /** Stick magnitude that counts as charging. */
    CHARGE_MAG: 0.95,
    STILL_SPEED: 0.25,
    BACK_DOT: -0.3,
    /** Drain multiplier when he is unshakeable (Supervillained 90+). */
    UNSHAKEABLE: 0.4,
    /** Pressure removed per companion walking beside him (within COMPANION_RANGE tiles). */
    COMPANION_RELIEF: 0.012,
    COMPANION_RANGE: 3,
    WARN_EVERY: 1.4,
  },
  THIRST: { MIN_SPEED: 0.55, MIRAGE_NEAR: 3.5, MIRAGE_JUMP: 3.5 },
  SCRAMBLE: { EVERY: 2.6, SETTLE_AT: 0.3 },
  FIRE: { PER_TICK: 3, KNOCKBACK: 6, HURT_TIME: 0.4 },
  /**
   * Every mini-game (story/minigames/miniGame.ts, MiniGameStep): its end is held on the board
   * OUTRO s with its line (input ignored, the autopilot idle) before the scene goes on; what the
   * result earns is applied as the hold ends, so its notices never print over the board. A beat game
   * holds the level's music down while it runs, re-armed every step for HUSH_HOLD s (so the music
   * comes back that long after the game).
   *  - RETRY_DELAY: a lost game that offers TRY AGAIN / GO ON (the beat games) holds its banner
   *    alone this long, dropping every press, tap and key, before the two buttons show and take
   *    one. With RHYTHM.END_HOLD 0.8 they go live 2.5 s after the last beat: a player still tapping
   *    on the beat reaches them at the earliest with the third tap after it (at KNIGHT the
   *    parade's 2.50 s, the rowing's 2.81 s; at SQUIRE's slower tempo 2.94 and 3.31 s). Every second
   *    tap is dropped, the latest SQUIRE's rowing's at 2.21 s, more than its window (0.225 s) before
   *    they show. A finger put down before they show picks nothing when it lifts
   *    (story/minigames/retryChoice.ts).
   */
  MINI: { OUTRO: 1.5, HUSH_HOLD: 0.4, RETRY_DELAY: 1.7 },
  /**
   * The beat games (4.1 the parade, 4.3 the rowing: story/minigames/rhythm.ts, their rules in
   * systems/story/rhythm.ts). A press within WINDOW s of a beat (times OPTIONS > DIFFICULTY's
   * RHYTHM_WINDOW) strikes it. One press a beat: a beat's first press decides it (struck, or lost
   * before its window); any other press for it loses the next beat, save a bounce (within BOUNCE s
   * of the first press: a finger or a key that comes down twice) and a correction (in the window of
   * a beat lost to an early press); a press after a beat gone by unpressed costs nothing more. So
   * mashing loses beats at any rate (DECISIONS.md, the beat games: the rates measured).
   *  - SQUIRE's window, 0.18 x 1.25 = 0.225 s, at 0.85 of the tempo (DIFFICULTY RHYTHM_TEMPO),
   *    keeps every difficulty's window under a quarter beat of either game, so a steady or an
   *    uneven tapper at a rhythm of his own wins nothing (DECISIONS.md, the beat games' SQUIRE).
   *  - The cues come CUE_SPEED px/s down a track at most TRACK px long (shorter where the screen
   *    is: ui/minigames/sideways.ts, rhythmUpright and rhythmSideways), 168 / 70 = 2.4 s of lead.
   *  - START_DELAY, from the start to beat 0, is 2.6 s, whichever way the phone is held: more than
   *    that 2.4 s (the first cue enters at the far end of the longest track 0.2 s in) and than
   *    COUNT_IN beats of the slowest game (SQUIRE's rowing, 2 x 60 / (64 x 0.85) = 2.21 s: both
   *    count-in clicks sound).
   *  - CLICK: the metronome's volume on the count-in, and on the beats, softer under the game's
   *    own music (4.1 the chant, 4.3 the drum: systems/story/beatScore.ts), which carries them.
   *  - END_HOLD: the game ends that long after the last beat (longer than any window: the last
   *    beat is judged first). FEEDBACK: seconds a beat's line shows (struck, missed, lost to an
   *    early press or to one press too many); FEEDBACK_SHORT: TOO LATE (it costs nothing).
   *  - BANNER: each beat struck raises a banner beside the track, falling FALL px/s, stopped above
   *    the box (the track sideways) and faded out over LIFE s.
   */
  RHYTHM: {
    WINDOW: 0.18,
    CUE_SPEED: 70,
    TRACK: 168,
    START_DELAY: 2.6,
    COUNT_IN: 2,
    END_HOLD: 0.8,
    BOUNCE: 0.1,
    FEEDBACK: 0.6,
    FEEDBACK_SHORT: 0.4,
    BANNER: { LIFE: 1, FALL: 20 },
    CLICK: { COUNT_IN: 0.5, BEAT: 0.3 },
  },
  /** 4.1 Veni Creator: raise the banners on BEATS beats at BPM, NEED of them struck to win. */
  PARADE: { BEATS: 12, BPM: 72, NEED: 8 },
  /** 4.3 into the harbour of Zara: row on BEATS beats at BPM, NEED of them struck to win. */
  ROWING: { BEATS: 12, BPM: 64, NEED: 8 },
  /**
   * 5.2, the siege ladders (story/minigames/action.ts LaddersGame, the rules in
   * systems/story/ladders.ts). He climbs one rung per press, at most one every CLIMB_GAP s; a press
   * made sooner is kept and climbs when the gap ends (one at most, none during a hit). The first
   * stone comes after FIRST_SPAWN s, then one every SPAWN s at the ladder's foot down to SPAWN_TOP s
   * at the top (in step with the rungs climbed), times (SPAWN_LO + a random share of SPAWN_SPAN), all
   * times OPTIONS > DIFFICULTY (LADDERS_SPAWN). What falls lives in rungs, not screen px: it blinks
   * over its ladder WARN s, then falls from FALL_FROM rungs over him at STONE_SPEED rungs/s on every
   * screen and rung (no board shows more than FALL_FROM - CLEAR rungs over him:
   * ui/minigames/sideways.ts LADDER_ROOM); it hits him when it is within HIT_REACH of HIT_ABOVE
   * rungs over his own rung. Hit, he slides SLIDE_RUNGS whole rungs down in SLIDE_TIME s and cannot
   * be hit again for HIT_TIME s. A climb that took at most CLEAN stones is clean (the rewards'
   * measure: MiniGame.tally).
   */
  LADDERS: {
    FIRST_SPAWN: 1,
    SPAWN: 1.2,
    SPAWN_TOP: 0.6,
    SPAWN_LO: 0.7,
    SPAWN_SPAN: 0.6,
    /**
     * Fastest climbing: one rung per this many seconds, however fast he taps (0.19: 12 steps at
     * 60 Hz, five rungs a second; 0.2 could take 13, as twelve 1/60 s subtracted can leave a crumb).
     */
    CLIMB_GAP: 0.19,
    WARN: 0.6,
    FALL_FROM: 10,
    CLEAR: 1,
    STONE_SPEED: 8.6,
    HIT_ABOVE: 0.64,
    HIT_REACH: 0.55,
    HIT_TIME: 0.8,
    SLIDE_TIME: 0.35,
    SLIDE_RUNGS: 4,
    CLEAN: 1,
  },
  /**
   * 7.7, the flying bridge of the Bishop of Soissons' ship (story/minigames/bridge.ts, the rules in
   * systems/story/flyingBridge.ts). Across the tower's face x runs -1..1, the openings at OPENINGS.
   * The sea swings the bridge's end across it (SWING_RATE rad/s, SWING of the half face) and lifts
   * it with the swell (SWELL_RATE): it is against the tower while its lift is CREST or more. A drop
   * within BITE_X of an opening the axe-man does not hold bites; short of the tower or on the stone,
   * RECOIL s before the next drop; on the axe-man, AXE_RECOIL. A miss made less than MASH_GAP s
   * after the last wait ran out is one more in a row: it waits MASH_STEP s longer than the one
   * before, MASH_MAX s more at most (air and stone 0.7, 1.3, 1.9, 2.5, then 3.1 s; the axe-man
   * 1.3 up to 3.7 s); a bite, or a drop at MASH_GAP or later, starts the count again. The same at
   * every difficulty. A bridge with at most CLEAN mistakes (misses and tears) is clean (the
   * rewards' measure: MiniGame.tally). Every AXE_EVERY s (the first after
   * AXE_FIRST) the axe-man is sent to the opening the end is nearest. Held, the needle (the bridge's
   * lean on its ropes, -NEEDLE_MAX..NEEDLE_MAX) runs with the roll (ROLL a second at ROLL_RATE
   * rad/s) and the gusts (GUST_KICK a second for GUST_TIME; the first FIRST_GUST of GUST_EVERY after
   * the bite, then about every GUST_EVERY: from 1 - GUST_JITTER / 2 to 1 + GUST_JITTER / 2 of it);
   * a haul moves it NUDGE. Inside BAND the men go over, CROSS_EACH s each, CROSSERS of them;
   * past TEAR for TEAR_TIME it tears loose (back to the drop; who is over stays over).
   */
  BRIDGE: {
    OPENINGS: [-0.6, 0, 0.6],
    SWING_RATE: 1.6,
    SWING: 0.85,
    SWELL_RATE: 1.15,
    CREST: 0.7,
    BITE_X: 0.17,
    RECOIL: 0.7,
    AXE_RECOIL: 1.3,
    MASH_STEP: 0.6,
    MASH_MAX: 2.4,
    MASH_GAP: 0.5,
    CLEAN: 1,
    AXE_EVERY: 2.2,
    AXE_FIRST: 1.5,
    ROLL: 0.5,
    ROLL_RATE: 1.4,
    GUST_EVERY: 3.2,
    GUST_TIME: 1.1,
    GUST_KICK: 0.55,
    FIRST_GUST: 0.6,
    GUST_JITTER: 0.4,
    NUDGE: 0.11,
    NEEDLE_MAX: 1.2,
    BAND: 0.38,
    TEAR: 0.9,
    TEAR_TIME: 0.8,
    CROSS_EACH: 1.7,
    CROSSERS: 6,
    /** How long Mourtzouphlos's shout shows by his tents. */
    SHOUT_TIME: 1.1,
    /** How long Zampano turns toward the rope he hauled (the screen only). */
    HAUL_LEAN: 0.25,
  },
  /**
   * 7.9, the sacks (systems/story/sackRace.ts, story/walk/sackRace.ts): RUNS looters run for the
   * ships with a sack, the first FIRST s into the burned quarter, then one every EVERY s, never
   * more than AT_ONCE at a time, each from the door nearest him but at least MIN_START tiles away.
   * They run at SPEED tiles/s, and once each SPRINT for SPRINT_TIME s when he comes within
   * SPRINT_NEAR. A touch (TOUCH), a bark within BARK_RANGE or a swing within SWORD_RANGE makes
   * one drop the sack. He picks it up within PICKUP and carries it at CARRY_SPEED of his walk (no
   * run, no bark) to the pile or a post (within DELIVER); knocked down, it lies where he fell, not
   * to be picked up for REPICK s. GOOD sacks declared or more: the oath kept. The autopilot goes
   * for a runner within PILOT_CHASE tiles (less below full skill), PILOT_LEAD s ahead of him.
   */
  SACKS: {
    RUNS: 8,
    FIRST: 5,
    EVERY: 6.5,
    AT_ONCE: 2,
    MIN_START: 7,
    SPEED: 3.6,
    SPRINT: 6.2,
    SPRINT_TIME: 1,
    SPRINT_NEAR: 3,
    TOUCH: 0.8,
    BARK_RANGE: 2.8,
    SWORD_RANGE: 1.6,
    PICKUP: 0.8,
    CARRY_SPEED: 0.75,
    DELIVER: 1.3,
    REPICK: 1,
    GOOD: 5,
    PILOT_CHASE: 14,
    PILOT_LEAD: 0.8,
  },
  /**
   * 7.1 rowing the prince, 7.7 Aleaume's foot (story/minigames/action.ts TugGame, the rules in
   * systems/story/tug.ts): the pull against him grows, BASE + GROW a second, and each press pulls
   * back PULL; he is held no further back than MIN. Meant to be lost.
   */
  TUG: { BASE: 0.08, GROW: 0.05, PULL: 0.035, MIN: -0.3 },
  /** 1.1's bucket, 2.1's great helm: it slips over his eyes when he lowers his head (stands still, barks). */
  VISOR: { STILL_AFTER: 0.7, DOWN_RATE: 2.4, UP_RATE: 1.5, MAX: 0.86 },
  /**
   * The visor's two bands (systems/story/visorSlit.ts): together they cover COVER x visor of the view
   * (the old bands' share), closing toward FOCUS px above his feet; ABOVE px over his feet and
   * BELOW px under them always stay in view (the dog, the bucket or helm on his head, a margin).
   */
  VISOR_SLIT: { COVER: 0.91, FOCUS: 22, ABOVE: 50, BELOW: 12 },
  /**
   * What he wears on his head in 1.1 and 2.1 (entities/headGear.ts). DROP: px it slides down over
   * his eyes at the visor's MAX. TILT_UP / TILT_DOWN: radians it leans back when pushed up, tips
   * forward (the way he faces) when down; TILT_STEP: angles snap to this (no shimmering pixels).
   * JIGGLE: radians it rattles while he walks, JIGGLE_RATE rad/s at walking speed.
   * TUMBLE (the slap of 1.1): it flies DIST tiles in FLIGHT s, HEIGHT px up, spinning TURNS turns
   * (and a quarter, to land on its side; angles snap to SPIN_STEP), then rolls ROLL tiles in
   * ROLL_TIME s rocking ROCK radians at ROCK_RATE rad/s, and lies there; RADIUS: its size against
   * hedges (tiles). LIFT (2.1): it rises HEIGHT px and fades in TIME s.
   */
  HEAD_GEAR: {
    DROP: 7,
    TILT_UP: 0.12,
    TILT_DOWN: 0.2,
    TILT_STEP: 0.07,
    JIGGLE: 0.07,
    JIGGLE_RATE: 16,
    TUMBLE: { DIST: 2.2, FLIGHT: 0.55, HEIGHT: 22, TURNS: 1, SPIN_STEP: Math.PI / 8, ROLL: 0.7, ROLL_TIME: 0.6, ROCK: 0.3, ROCK_RATE: 22, RADIUS: 0.2 },
    LIFT: { HEIGHT: 18, TIME: 0.45 },
  },
  /**
   * Characters he follows (1.2, 2.3, 3.1, 3.4, 5.2, 6.3, 7.2): they wait while he lags
   * WAIT_DISTANCE tiles behind. 3.4's follow past the guard (followLeader's `checkpoints` and
   * `waitForGuards`, systems/story/follow.ts): a checkpoint every CHECKPOINT_EVERY tiles of the
   * leader's path, the dog put back BEHIND tiles behind the leader along it; a guard overlooks the
   * path within his sight range plus SIGHT_MARGIN of his beat; the path is tried every STEP tiles.
   * After a put-back, and before he crosses a stretch a guard overlooks, the leader waits for the
   * dog to come within CLOSE; he crosses only if the guard turned his back at most FRESH s before,
   * or once the dog has stood within CLOSE MAX_WAIT s, whatever the guard does (a dog hanging back
   * further starts that wait again), and crosses at CROSS_PACE times his pace (the dog walks 4.4
   * tiles/s: he keeps up).
   */
  LEAD: { WAIT_DISTANCE: 3.2, SPEED: 2.2, ARRIVE: 1.8, CHECKPOINT_EVERY: 6, BEHIND: 2.6, SIGHT_MARGIN: 0.5, STEP: 0.25, CLOSE: 2, FRESH: 0.5, MAX_WAIT: 12, CROSS_PACE: 1.4 },
  /**
   * 3.1: a bell heard while he walks through Venice behind Pierre (CLONG. over him): seconds between
   * strokes, a stroke now and then over the half-minute walk (about ten), not a din.
   */
  BELL_EVERY: 3.2,
  /**
   * Someone blocking a gap (Jack in a garden gate, 1.2 and 1.3): pushing into him counts as one
   * bump at most every EVERY seconds, however long the player keeps pushing.
   */
  BUMP: { EVERY: 0.5 },
  /**
   * The free ground (tiles) around a spot where a script places a character or sends one
   * (StoryStage.checkSpot reports one with less; clearNear moves one): little more than the point
   * itself, so a character set against a wall on purpose is not reported.
   */
  SPOT_ROOM: 0.06,
  /**
   * A figure counts as hidden (World.hidesSpot) when something tall drawn in front of it covers at
   * least this share of its screen box: less is the transparent corner of a house's or a gate's box.
   */
  SPOT_HIDDEN: 0.25,
  /**
   * Wandering and flailing characters (1.4's bullies, 5.3's brawlers, 7.8's pilgrims): the spot
   * they head for next is drawn again, up to TRIES times, while their body would not fit there (a
   * house, a wall), and another is drawn once they have been held back for STUCK seconds (moving at
   * less than SLOW of their speed: pressed against something on the way).
   */
  WANDER: { TRIES: 8, STUCK: 0.6, SLOW: 0.5 },
  /**
   * A follower that walks his trail (`follow` with `trail`: the big city's Watson in 7.4, the woman
   * in 7.5): his last positions, one every STEP tiles, KEEP of them; where the way straight to him
   * is not clear it heads for the newest of them it can reach straight, chosen again every LOOK
   * seconds, at CATCH_UP times its speed.
   */
  TRAIL: { STEP: 0.5, KEEP: 96, LOOK: 0.15, CATCH_UP: 1.6 },
  /**
   * 7.5: leading the woman home through the smoke. The walk ends only with her WITH tiles of him at
   * the gate; farther than BEHIND, the goal pointer shows her instead and he is told, once, to slow
   * down (he runs faster than she can follow). Should she not come while he waits WAIT seconds at
   * the gate (something holds her in the smoke), she comes out of it beside him: the walk always ends.
   */
  LEAD_HOME: { WITH: 2.2, BEHIND: 6, WAIT: 6 },
  /**
   * Acting in a lull (2.3 the preacher, 3.3 the square, 7.8 the oath): a voice talks, then
   * pauses. Seconds of talk and of quiet (random in [min, max]); range of the action in tiles.
   */
  LULL: { TALK: [2.4, 3.4], QUIET: [1.4, 2.1], RANGE: 3.4, PHRASE_EVERY: 0.85 },
  /**
   * 4.2: easing the skiff alongside (story/minigames/action.ts BoatGame, the rules in
   * systems/story/boat.ts). A stroke brings it STROKE of the way; strokes closer together than
   * MIN_GAP slosh SPLASH of a boatful in instead (x OPTIONS > DIFFICULTY, BOAT_SPLASH), and the water
   * drains DRAIN a second. A full boat swamps: SWAMP_LOSS of the way lost, and SWAMP_TIME s of
   * bailing before a stroke counts again. CLEAN: the most times it may swamp and still earn the
   * scene's whole reward (mini()'s `won`); more is a rough crossing (`rough`: SWAMPED ONCE, A
   * SMALLER REWARD). The same at every difficulty: OPTIONS > DIFFICULTY already scales the water a
   * stroke too soon brings (BOAT_SPLASH).
   */
  BOAT: { STROKE: 0.11, MIN_GAP: 0.42, SPLASH: 0.3, DRAIN: 0.12, SWAMP_LOSS: 0.5, SWAMP_TIME: 1.2, CLEAN: 0 },
  /**
   * 7.3, the charge (systems/story/charge.ts). Ridden, Zampanò goes MOUNT x his own speeds (a walk
   * of 2.2 tiles/s, a run of 3.75). Pierre rides at WALK or GALLOP tiles/s as he calls it, and
   * draws rein over the last DRAW tiles before the hillock (down to FLOOR of his gallop). Level
   * with him: within BAND tiles along the way and SIDE across it; for REACT s after a call nothing
   * is lost. Nerve: + GAIN a second level, - LOSE out of step. While Flanders's battalion streams
   * back past them his horse is pulled toward the camp at HERD tiles/s (half that while they hold). They
   * hold at least HOLD s, and stand on the hillock HALT s. Flanders rides out and back at FLANDERS
   * tiles/s and comes round at SPUR. The window speaks every WINDOW s. Jack, the second envoy,
   * taunts him: for TAUNT_TIME s the pull is TAUNT_PULL x HERD.
   */
  CHARGE: {
    MOUNT: 0.5,
    WALK: 1.7,
    GALLOP: 3.4,
    DRAW: 3,
    FLOOR: 0.3,
    BAND: 1.4,
    SIDE: 3,
    REACT: 1.2,
    GAIN: 0.15,
    LOSE: 0.22,
    HERD: 1.1,
    HOLD: 6,
    HALT: 2.5,
    FLANDERS: 4.4,
    SPUR: 5.6,
    WINDOW: 2.2,
    TAUNT_PULL: 1.4,
    TAUNT_TIME: 1.2,
  },
  /**
   * The war horses (entities/steed.ts): one canter frame every STRIDE tiles; slower than STILL
   * tiles/s for STAND s it stands (a rider stopping for a step to keep his place in a line keeps
   * his canter); TURN px/s across the screen turns it to that side; its shadow is the big
   * shadow stretched SHADOW_SCALE times. Ridden, Zampanò gathers speed at ACCEL and sheds it at
   * DECEL (a horse, not a dog: PLAYER.ACCEL 16, DECEL 20), and running spends no energy.
   * A man (the 120 px cast) rides a horse drawn MAN_STEED times as big; he sits MAN_HIP px above
   * his feet on the saddle, and only MAN_THIGH px of him below the saddle line show.
   */
  RIDE: { STRIDE: 0.45, STILL: 0.15, STAND: 0.2, TURN: 2, SHADOW_SCALE: 1.5, ACCEL: 2.6, DECEL: 3.2, MAN_STEED: 3, MAN_HIP: 42, MAN_THIGH: 4 },
  /**
   * A thing seen close up over a walk (ui/story/showcase.ts: the plunder of 7.9): shown SECONDS
   * after a pickup (or held through a line), fading in and out over FADE s, PAD px inside its
   * frame and above the dialogue box; upright its top is TOP px down (under the HUD's title), or
   * PAD px under the HUD's lowest line, or the notices showing when it comes, when that is lower
   * (an errand's objective and its bar), as far as its frame ends HEAD px above the view's middle
   * (Zampanò's head); sideways it keeps MARGIN px from the edge it stands at: the one away from
   * Zampanò, or, when he is within MIDDLE px of the middle, the one away from the action button.
   * A small drawing (a piece of the knight's kit) is drawn at a whole multiple of its size,
   * MIN_SIDE px long at least.
   */
  SHOWCASE: { SECONDS: 2.6, FADE: 0.25, PAD: 4, TOP: 66, MARGIN: 6, MIDDLE: 24, MIN_SIDE: 48, HEAD: 20 },
  /** 7.4: how thick the smoke gets on the sightseeing route (0..1). */
  SMOKE: 0.82,
  /**
   * The dialogue box: its bottom edge sits BOTTOM px above the screen's bottom; it is MIN_H tall
   * (four lines) and grows upwards for longer lines (text height + PAD for the name and margins).
   */
  DIALOGUE_BOX: { BOTTOM: 18, MIN_H: 74, PAD: 32 },
  /**
   * Speech above a character (ctx.say) is kept this far inside the view: from the sides, and
   * from the top (below the story HUD), so a speaker at the edge of the screen is read in full.
   * Held sideways it also keeps LANDSCAPE_NOTICE_GAP px under the notices while they show, and
   * that line comes back up at LANDSCAPE_CLEAR_RETURN px/s once they are gone, rather than jumping.
   */
  SAY_INSET: { SIDE: 4, TOP: 76, LANDSCAPE_NOTICE_GAP: 2, LANDSCAPE_CLEAR_RETURN: 30 },
  /** Hidden goals heard rather than seen (7.5 the previous room, 7.7 the rattle of mail): seconds between sounds. */
  HEAR_EVERY: 1.6,
  /**
   * The rumour (6.2, story/minigames/words.ts RumourGame): a piece arrives every ARRIVE_EVERY s; one
   * picked out of turn blinks red for MISTAKE s, a red line in the heading's place, and is a slip,
   * counted once while the same piece is the next to place. CLEAN: the most slips of a clean win
   * (THE WHOLE OFFER, mini()'s `won`); more is a rough one (IN ORDER, AT LAST, mini()'s `rough`).
   * The same at every difficulty: the word games have no clock to scale.
   */
  RUMOUR: { ARRIVE_EVERY: 1.2, MISTAKE: 1.2, CLEAN: 1 },
  /** The feeling fades: Sentiment lost at the start of every dream sub-level (levels 2-7). */
  SENTIMENT_FADE: 2,
  /**
   * Supervillained (character): it stops at DREAM_CAP until the dream is over (7.9 done) and is full
   * (100) only after it; he cannot leave the dream below EXIT. Short of it at the end of 7.9, the
   * dream holds him: each trial he wins there gives TRIAL_GAIN, until he reaches EXIT.
   */
  SUPERVILLAINED: { DREAM_CAP: 99, EXIT: 90, TRIAL_GAIN: 10 },
  /**
   * 1.2, what a knight is made of: Supervillained per lesson taken to heart, the fear pressing on
   * his nerve on the way to the dark corner (a pace walk) and how often it creaks, Confusione's
   * speed in the race to the desk.
   */
  LESSONS: { GAIN: 3, FEAR: 0.03, CREAK_EVERY: 2.2, RACE_SPEED: 1.5 },
  /**
   * 1.4, Santina's ball: barks to send each bully running (Gomona stands her ground, Menomale
   * panics at the first), how near a bark reaches, their keep-away and flight speeds, and the
   * Supervillained for his courage. Gomona's line before the last bark counts on 3: "TWICE? YOU
   * WOULD NOT DARE A THIRD!" (content/campaign/chapters/ch1.ts).
   */
  BULLIES: { GOMONA_BARKS: 3, MENOMALE_BARKS: 1, RANGE: 2.6, WANDER_SPEED: 1.1, FLEE_SPEED: 4.2, COURAGE: 5 },
  /**
   * Treats on the story's stages (story/walk/forage.ts), as in the Green Zone: the same bones laid
   * in the same groups (systems/greenZone/placement.ts, TREAT), the same digestion (DIGESTION) and
   * the same piles (POOP). A stage gets DENSITY treats per tile he can reach from where its first
   * walk starts (the Green Zone's 160 over its 3379 tiles), at most MAX (fewer where the ground is
   * narrow: the groups need room), none within PICKUP_CLEAR tiles of a thing a walk has him pick
   * up, nor within TREAT.ROUTE_END_GAP of a walk's goal or of where the first walk starts.
   */
  FORAGE: { DENSITY: 0.047, MAX: 160, PICKUP_CLEAR: 1.2 },
  /**
   * In the dream the cast's bullies in costume go for the treats, as the lawn's bully did
   * (story/walk/forage.ts): AFTER s into a walk one comes in SPAWN tiles away (between the two) and
   * eats them, those nearest Zampano he can walk to straight, else his own nearest (REACH: near
   * enough to eat, EAT_TIME s each; STUCK s without getting nearer and he picks another), a jeer
   * every JEER_EVERY. BARKS barks within BARK_RADIUS tiles send him running (FLEE_SPEED,
   * FLEE_TIME s, fading out over the last FADE s) and he is back AGAIN s later. None while fewer
   * than MIN_TREATS are left on the stage.
   */
  RAIDER: {
    AFTER: 10,
    AGAIN: 25,
    SPAWN: [9, 13],
    SPEED: 1.9,
    REACH: 0.45,
    EAT_TIME: 0.6,
    STUCK: 1.5,
    JEER_EVERY: 3,
    BARKS: 2,
    BARK_RADIUS: 3,
    FLEE_SPEED: 4,
    FLEE_TIME: 2.5,
    FADE: 0.5,
    MIN_TREATS: 6,
  },
  /**
   * The knight's kit (systems/campaign/kit.ts): one piece hidden on each dream errand's stage
   * (story/walk/forage.ts, systems/story/forage.ts), far from where he starts (among the farthest
   * FAR_SHARE of the ground he can reach, by steps), beside cover where it can be, at least CLEAR
   * tiles from the errand's things and its goal. Its scent rises within SCENT tiles (a wisp every
   * WISP_EVERY s), it shows within SHOW tiles (fading in over FADE s, a glint every GLINT s) and
   * is his within RADIUS.
   */
  KIT: { FAR_SHARE: 0.15, CLEAR: 2, SCENT: 7, SHOW: 2.6, RADIUS: 0.7, WISP_EVERY: 0.35, FADE: 0.4, GLINT: 1.6 },
  /**
   * Sentiment spent by the big actions ("an unmoved Zampanò cannot act"): 5.1 speaking up at
   * Zara, 6.1 sharing the last ration, 7.8 calling the pilgrims to their oath.
   */
  COST: { SPEAK_UP: 10, SHARE: 8, OATH_BARK: 5 },
  /** Standing thresholds for how the camp remembers him (ending notes). */
  STANDING: { FOND: 60, FAIR: 35 },
  /** Grace tiers (8.2 what he can tell, ending). */
  GRACE: { HIGH: 70, LOW: 40 },
  /**
   * The One-Dog Band (systems/campaign/band.ts, ui/story/band/): the music lowered (HUSH, for
   * HUSH_SECONDS) so the first BWOOF is heard cleanly; how long a pad's drawing moves after a hit;
   * the funk loop: BPM, its sixteenth-note STEPS (two bars), how far ahead notes are scheduled
   * (LOOKAHEAD, s) and the first note's lead after PLAY (LEAD, s); how near a thing to look at
   * must be in a walk (INSPECT_RADIUS, tiles; a person, PERSON_RADIUS), how near it is named once
   * (HINT_RADIUS), how long it moves when played on the stage (THING_ANIM, s); the trumpeter
   * lowers his bell within LOWER_RADIUS and answers a bark ANSWER_DELAY s after it; the close-up
   * of a thing played comes SHOW_DELAY s after it (its words first); the
   * radiator's knock: a strike per KNOCK_RATES entry (its rate), KNOCK_GAPS s apart in turn (a
   * little uneven).
   */
  BAND: {
    HUSH: 0.3,
    HUSH_SECONDS: 1.1,
    PAD_ANIM: 0.45,
    BPM: 96,
    STEPS: 32,
    LOOKAHEAD: 0.12,
    LEAD: 0.06,
    INSPECT_RADIUS: 1.6,
    PERSON_RADIUS: 1.5,
    HINT_RADIUS: 2.8,
    THING_ANIM: 0.5,
    LOWER_RADIUS: 2.6,
    ANSWER_DELAY: 0.3,
    SHOW_DELAY: 0.7,
    KNOCK_GAPS: [0.21, 0.29],
    KNOCK_RATES: [1, 0.94, 1.06],
  },
  /** Autopilot (automated playtests). */
  PILOT: {
    WALK_MAG: 0.7,
    RUN_MAG: 1,
    CONFIRM_EVERY: 0.22,
    STUCK_TIME: 2.5,
    STUCK_DIST: 0.3,
    JITTER_TIME: 0.6,
    REPATH: 0.25,
    /** The ladders: climbing presses a second, at full skill (LADDER_PACE of it at none, LADDER_PACE_SKILL more with skill). */
    LADDER_TAPS: 6,
    LADDER_PACE: 0.6,
    LADDER_PACE_SKILL: 0.4,
    /** Falling things within this many px above him (upright, 22 px a rung) count as a threat. */
    LADDER_LOOKAHEAD: 150,
    /** At most one change of ladder every LADDER_MOVE s at full skill (LADDER_MOVE_SLOW more at none). */
    LADDER_MOVE: 0.12,
    LADDER_MOVE_SLOW: 0.25,
    TUG_TAPS: 8,
    /** The beat games: one press per beat, off by Gaussian noise of RHYTHM_SIGMA s at full skill, RHYTHM_SIGMA_UNSKILLED more at none. */
    RHYTHM_SIGMA: 0.025,
    RHYTHM_SIGMA_UNSKILLED: 0.12,
    /**
     * A game it lost that offers TRY AGAIN / GO ON (the beat games): it tries again MINI_RETRIES
     * times, then goes on (so it never loops), tapping the button RETRY_READ s after it shows.
     */
    MINI_RETRIES: 1,
    RETRY_READ: 0.5,
    /**
     * The boat: a stroke every MIN_GAP x (BOAT_PACE + BOAT_PACE_SKILL x skill) s; below full skill,
     * now and then (BOAT_EAGER x the skill missing) one too soon, BOAT_EAGER_GAP of that.
     */
    BOAT_PACE: 1.05,
    BOAT_PACE_SKILL: 0.4,
    BOAT_EAGER: 0.08,
    BOAT_EAGER_GAP: 0.6,
    /** The bridge: he looks at the sea every this many seconds while the drop is free. */
    BRIDGE_LOOK: 1 / 30,
    /**
     * The bridge: he drops it this close to an opening's middle (a share of BITE_X, at full skill;
     * BRIDGE_AIM_UNSKILLED of it wider at none), and a look ends in a rash drop with the chance
     * BRIDGE_RASH at no skill (never at full).
     */
    BRIDGE_AIM: 0.45,
    BRIDGE_AIM_UNSKILLED: 0.4,
    BRIDGE_RASH: 0.015,
    /**
     * The bridge held: he hauls once the needle is past this share of BAND (BRIDGE_HOLD_UNSKILLED
     * more at no skill), at most one haul every BRIDGE_HAUL s (BRIDGE_HAUL_UNSKILLED of it more at no skill).
     */
    BRIDGE_HOLD: 0.35,
    BRIDGE_HOLD_UNSKILLED: 0.25,
    BRIDGE_HAUL: 0.16,
    BRIDGE_HAUL_UNSKILLED: 1,
    /** The letter (5.4): a button every LETTER_EVERY s (a word changed, the letter sent, the answer heard out). */
    LETTER_EVERY: 0.8,
    /**
     * The rumour (6.2): a piece picked every RUMOUR_READ s, RUMOUR_READ_SKILL s less at full skill;
     * the right one, unless a draw beats RUMOUR_RIGHT + RUMOUR_RIGHT_SKILL x skill (then another).
     */
    RUMOUR_READ: 0.9,
    RUMOUR_READ_SKILL: 0.4,
    RUMOUR_RIGHT: 0.75,
    RUMOUR_RIGHT_SKILL: 0.25,
    /** Path costs: near a hostile, seen by a guard, next to fire. */
    DANGER: { HOSTILE_RADIUS: 2.2, HOSTILE_COST: 25, SEEN: 40, NEAR_FIRE: 6 },
    /**
     * The treats and the kit (story/walk/forage.ts), when the walk asks nothing more pressing: a
     * treat within TREAT_REACH tiles is eaten on the way; a knight's scent is followed (decided once
     * per piece) with the chance KIT_FOLLOW at full skill (half of it at none), for GIVE_UP s at
     * most; a bully at the treats within BARK_REACH tiles is barked at, every BARK_EVERY s.
     */
    FORAGE: { TREAT_REACH: 2.2, KIT_FOLLOW: 0.75, GIVE_UP: 12, BARK_REACH: 2.6, BARK_EVERY: 0.5 },
  },
} as const;
