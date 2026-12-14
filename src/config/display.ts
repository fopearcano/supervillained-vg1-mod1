/** The logical screen, the fixed-step loop, the isometric grid, the camera and the occlusion fade. */

export const DISPLAY = {
  /** Preferred logical width; the integer upscale factor is picked to land near it. */
  TARGET_WIDTH: 216,
  /** The view is never narrower where the usable area is at least this wide in device px (core/app/display.ts). */
  MIN_WIDTH: 192,
  /**
   * Held sideways (OPTIONS > LANDSCAPE): the view is never shorter where the screen's short side has
   * the room; the shortest the sideways layouts are built and tested for (a 16:10 tablet, 320 x 198).
   */
  SIDEWAYS_MIN_HEIGHT: 198,
  MAX_WIDTH: 270,
  /** Widest allowed aspect (w/h). Wider windows (desktop) get pillarboxed. */
  MAX_ASPECT: 0.62,
  /** Narrowest allowed aspect (w/h). Taller windows get letterboxed. */
  MIN_ASPECT: 0.42,
} as const;

export const LOOP = {
  /** Fixed logic step. */
  STEP: 1 / 60,
  /** Clamp of a single frame's elapsed time (avoids the spiral of death after a stall). */
  MAX_FRAME: 0.25,
  /** Max logic steps per rendered frame. */
  MAX_STEPS: 6,
} as const;

export const ISO = {
  TILE_W: 32,
  TILE_H: 16,
} as const;

export const CAMERA = {
  /** Exponential follow rate (1/s). Lower = lazier "handheld" camera. */
  FOLLOW_RATE: 5,
  /**
   * Look-ahead in screen px along the movement direction, sideways (X) and up/down (Y). Held
   * upright the view is portrait (DISPLAY.MAX_ASPECT): it shows 20+ tiles up or down but only 4-5 to
   * a side, where cats, balls and the band come in, so the sideways look-ahead is the longer one.
   */
  LOOK_AHEAD_X: 40,
  LOOK_AHEAD_Y: 16.5,
  /**
   * The same on a view held sideways (OPTIONS > LANDSCAPE: wider than tall, about 430 x 200). A
   * step up or down the screen covers half the pixels of a step sideways, so that view sees about
   * as far ahead every way: a longer lead sideways, to use the width, and a little more up and down,
   * where the short view ends soonest (he stays clear of the thumbs at the bottom).
   */
  LANDSCAPE_LOOK_AHEAD_X: 64,
  LANDSCAPE_LOOK_AHEAD_Y: 24,
  LOOK_AHEAD_RATE: 2.5,
  /** Constant vertical bias (px): negative shows more of what's above (ahead on the path). */
  BIAS_Y: -18,
  /** Handheld sway amplitude (px) and speed. */
  SWAY_AMPLITUDE: 1.2,
  SWAY_SPEED: 0.7,
  /** Margin (px) beyond the map's screen bounds the camera may show. */
  BOUNDS_MARGIN: 8,
  /**
   * How far (px) a story stage's view may go past the top of its bounds (World.walkableBounds grown
   * by BOUNDS_MARGIN), upright and held sideways (a view wider than tall): the band the story HUD
   * covers along the top of the view (the title, the objective, the meters and the mode meter:
   * STORY.GOAL_POINTER.VISIBLE_TOP 70 upright, LANDSCAPE_VISIBLE_TOP 54 sideways; the mode meter's
   * lower edge is at 72 upright under up to three lines of objective) and BOUNDS_MARGIN more. So the
   * view's top stop shows below the band what it stopped at before and a margin above it: what
   * stands at a stage's top edge (the Arsenale's gate at the top of venice) comes down below the
   * HUD. The band alone left the Arsenale's shed's SHED and one of Saint Mark's walls' WALL a few px
   * under it. The room shown up there is the apron's ground and its decoration (MapRenderer.cover),
   * the zone's backdrop behind. A stage that fits in the view with it is centred with it: below the
   * band, not behind it. The bottom and the sides keep BOUNDS_MARGIN alone; the Green Zone walk keeps
   * none (Camera.topReach).
   */
  STORY_TOP_REACH: 78,
  LANDSCAPE_STORY_TOP_REACH: 62,
} as const;

/**
 * The curved world (OPTIONS > WORLD, src/core/math/curve.ts): the ground drawn as a dome
 * centred on the middle of the screen, flat there and sinking towards the edges.
 */
export const WORLD_CURVE = {
  /** How much a sinking ground point drops on screen: cos 30°, the 2:1 camera's elevation. */
  TILT: 0.866,
  /**
   * Dome radii in ground px, across the screen (X) and into the distance (Y, up and down the
   * screen). Smaller is rounder. CURVED is the gentle look, GLOBE the strong one.
   */
  CURVED: { RADIUS_X: 520, RADIUS_Y: 2600 },
  GLOBE: { RADIUS_X: 220, RADIUS_Y: 1500 },
  /**
   * Share of the way to the dome's horizon the view's top corners may reach (0..1): on a very
   * tall screen the dome is made flatter along the screen instead of showing a strip of no ground.
   */
  HORIZON_LIMIT: 0.8,
} as const;

export const OCCLUSION = {
  /** Alpha of a tall object hiding Zampanò. */
  FADED_ALPHA: 0.42,
  FADE_RATE: 10,
  /**
   * A building bigger than a tile fades (whole) only when one of its columns drawn after him covers
   * at least this many px of his box's width: a sliver of a column at his edge, as he walks along a
   * face, would make the whole building pulse.
   */
  BUILDING_MIN_COVER: 8,
} as const;
