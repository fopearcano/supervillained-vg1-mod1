/** The title, the COUCH and GLOSSARY cards, and the "You've been supervillained" snap. */

/** The title page (title art in assets/starting-page-images). */
export const TITLE = {
  /** Zampanò's portrait over the buttons, as a fraction of the screen width. */
  DOG_WIDTH: 0.46,
  /** The animated portrait's height / width (space kept for it until its first frame). */
  DOG_ASPECT: 1.35,
  /** Crop around the dog of the GIF's first frame: margin as a share of its width, height. */
  DOG_CROP_MARGIN: [0.05, 0.03],
  /** The title (SUPERVILLAINED CRUSADER): its top at this fraction of the screen height. */
  TOP: 0.07,
  /**
   * The block under the title (portrait, buttons, INSERT BRAIN, LIFE FOR SPEED) is centered between
   * CRUSADER and the publisher line. Its inner gaps (px): portrait to buttons, buttons to INSERT
   * BRAIN; and the least space kept above and below it on short screens (the portrait shrinks).
   */
  DOG_MENU_GAP: 6,
  INSERT_BRAIN_GAP: 12,
  BLOCK_MIN_MARGIN: 8,
  /** A slow glint across one of the buttons, here and there: every [min, max] s, crossing in SHINE_TIME s. */
  SHINE_EVERY: [1.4, 3.6],
  SHINE_TIME: 1.6,
  /** The glint: a slanted light band, its width and slant (px), and its strength. */
  SHINE_WIDTH: 14,
  SHINE_SLANT: 7,
  SHINE_ALPHA: 0.45,
  /** INSERT BRAIN (with the lives counter) and LIFE FOR SPEED under it: blink cycle, seconds (shown 60%). */
  INSERT_BRAIN_BLINK: 1,
  /** Glitch on the title's lettering: a burst every [min, max] s, lasting [min, max] s. */
  TEXT_GLITCH_EVERY: [1.8, 4.5],
  TEXT_GLITCH_TIME: [0.06, 0.2],
  /** ...its strength [min, max] (flickering while it lasts) and the faint shiver in between. */
  TEXT_GLITCH_BURST: [0.45, 1],
  TEXT_GLITCH_IDLE: 0.35,
  /** Slow glow behind SUPERVOID EDITIONS: alpha (min, max), speed (rad/s), blur, color. */
  FOOTER_GLOW_ALPHA: [0.05, 0.75],
  FOOTER_GLOW_SPEED: 1.2,
  FOOTER_GLOW_BLUR: 3,
  FOOTER_GLOW_COLOR: '#c8ffb8',
  /**
   * Disco lights on the title (ui/effects/discoLights.ts), on the beat of the title music
   * (assets/music/intro-music.mp3: 123.36 BPM, first beat 0.130 s in, measured on its kick drum;
   * the grid holds within 5 ms over the whole track). Before the music starts they keep the same
   * tempo by themselves.
   */
  DISCO: {
    BPM: 123.36,
    FIRST_BEAT: 0.13,
    /** Following the music's clock: a gap above this many beats snaps, smaller ones ease in. */
    SNAP_BEATS: 0.35,
    EASE: 0.12,
    /**
     * The light beam through the top edge (where it crosses it, as a fraction of the width), its
     * half-spread (rad), sweep (rad) and beats per sweep. One beam only (the owner's call: "only
     * 1"). Its lamp hangs BEAM_ORIGIN view heights above the screen, so the beam comes in from
     * outside already wide, never from a visible point.
     */
    BEAM_X: [0.5],
    BEAM_ORIGIN: 0.45,
    BEAM_SPREAD: 0.08,
    BEAM_SWEEP: 0.55,
    BEAM_SWEEP_BEATS: 8,
    /** The room goes darker under the lights (a black veil over the backdrop only), so they show. */
    DARKEN: 0.38,
    /** Beam alpha between beats and added on the beat (decaying at PULSE_DECAY per second). */
    BEAM_ALPHA: 0.16,
    BEAM_PULSE: 0.22,
    PULSE_DECAY: 6,
    /**
     * On each beat a coloured wash of the whole screen; on the first beat of every bar a white
     * strobe instead, shorter. At 123 BPM that is about 2 flashes a second, under the 3 a second
     * that photosensitive guidelines allow (tests/discoLights.test.ts), and never full white.
     */
    WASH_ALPHA: 0.09,
    STROBE_ALPHA: 0.2,
    STROBE_DECAY: 16,
    /** Mirror-ball specks drifting across the screen: how many, and their speed (px per beat). */
    SPECKS: 22,
    SPECK_DRIFT: 7,
    /** The lights fade in over this many seconds as the title appears. */
    FADE_IN: 0.8,
    COLORS: ['#ff5ad6', '#3ff0ff', '#ffe23a', '#a77bff', '#4dff5a', '#ff9a1f'],
  },
  /** SUPERVOID EDITIONS at the bottom links to the publisher. */
  PUBLISHER_URL: 'https://supervoideditions.com/',
  /** Background glitch (mostly vertical): flickering burst strength [min, max], faint level in between. */
  GLITCH_BURST: [0.25, 0.6],
  GLITCH_IDLE: 0.12,
  /** Background glitch: a burst every [min, max] seconds, lasting [min, max] seconds (rare, short). */
  GLITCH_EVERY: [3.5, 8],
  GLITCH_TIME: [0.08, 0.22],
  /** Old dirty film over the background (all strengths 0..1; 0 turns that part off). */
  FILM: {
    /** Grain: per-pixel noise, renewed every film frame. */
    GRAIN: 0.085,
    /** Film frames per second (grain, dust, flicker and weave change at this rate). */
    FPS: 18,
    /** Brightness flicker between film frames. */
    FLICKER: 0.035,
    /** Warm, faded colors (0 = untouched, 1 = full sepia). */
    SEPIA: 0.22,
    /** Darkened edges. */
    VIGNETTE: 0.5,
    /** Vertical scratches: chance each of the two shows in a film frame. */
    SCRATCHES: 0.55,
    /** Dust specks: chance per 22-px cell per film frame. */
    DUST: 0.045,
    /** Gate weave: the picture jumps up to this many pixels between film frames. */
    WEAVE: 1,
  },
} as const;

/** The COUCH card on the title page (ui/screens/couchScene.ts): the saved story at a glance. */
export const COUCH = {
  /** Card width (px, at most the screen minus 12), the dim behind it, the meter bars' width. */
  CARD_WIDTH: 204,
  DIM: 0.72,
  BAR_WIDTH: 50,
} as const;

/** The GLOSSARY card on the title page (ui/screens/glossaryScene.ts). */
export const GLOSSARY = {
  /** Card width (px, at most the screen minus 16) and the dim behind it. */
  CARD_WIDTH: 200,
  DIM: 0.72,
  /** The red ring around the b) verb: margin around the text (px), overshoot (of 64 steps). */
  RING_PAD_X: 10,
  RING_PAD_Y: 7,
  RING_OVERSHOOT: 9,
  /** It draws itself: after RING_DELAY seconds, in RING_TIME seconds. */
  RING_DELAY: 0.35,
  RING_TIME: 0.55,
} as const;

/**
 * "You've been supervillained" (assets/starting-page-images): at the end of every level, before
 * its final info (the Green Zone's score, a story level's Professor), the logo snaps in at once.
 */
export const SUPERVILLAINED = {
  /** Logo width as a fraction of the screen width (and at most MAX_HEIGHT of its height). */
  WIDTH: 0.84,
  MAX_HEIGHT: 0.5,
  /** Vertical centre, as a fraction of the screen height. */
  Y: 0.44,
  /**
   * Held sideways (a view wider than tall) the middle of the short view is where he stands (at the
   * walk's exit, with its flag): the logo goes low, as upright under him, at most LANDSCAPE_MAX_HEIGHT
   * of the height, its bottom LANDSCAPE_BOTTOM px above the view's.
   */
  LANDSCAPE_MAX_HEIGHT: 0.42,
  LANDSCAPE_BOTTOM: 4,
  /** Dim over the frozen level behind. */
  DIM: 0.72,
  /** The snap: it appears SNAP_FROM times its size and shrinks to it in SNAP_TIME seconds... */
  SNAP_FROM: 2.2,
  SNAP_TIME: 0.12,
  /** ...then thumps (scale wobble amplitude, frequency in rad/s, decay per second). */
  BOUNCE: 0.12,
  BOUNCE_FREQ: 34,
  BOUNCE_DECAY: 9,
  /** White flash and shake (px) at the snap. */
  FLASH_TIME: 0.3,
  SHAKE: 5,
  SHAKE_TIME: 0.4,
  /** Pulsing pale halo behind the logo: alpha (min, max), speed, size, blur. */
  GLOW_ALPHA: [0.55, 1],
  GLOW_SPEED: 4,
  GLOW_SCALE: 1.08,
  GLOW_BLUR: 6,
  /** Burst of sparkle and star sprites out of the logo: count, speed px/s, life s, gravity px/s². */
  SPARKS: 34,
  SPARK_SPEED: [70, 190],
  SPARK_LIFE: [0.55, 1.2],
  SPARK_GRAVITY: 120,
  /** Seconds it stays before the final info; a tap skips it after SKIP_AFTER. */
  HOLD: 2.4,
  SKIP_AFTER: 0.45,
} as const;
