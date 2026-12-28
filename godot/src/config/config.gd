## Every tuning number of the game, one inner class per domain (`Config.STORY.MINI.OUTRO`, `Config.C.<name>`). Written
## by the port's generator from the TypeScript config (src/config/, tag web-ts-final) and edited by hand since the
## switch-over (port phase 18). A literal Godot's float parser would read to other bits is written as an exact quotient
## (`LOOP.STEP`, `PLAYER.FACING_HYSTERESIS.EXACT_CLEAR`, `ENERGY.IDLE_RECOVERY_RATIO`; CLAUDE.md, float literals).
## tests/unit/test_config_lock.gd holds every leaf bit for bit against the golden tests/fixtures/config/config.json: a
## deliberate change is recorded again with `npm run record-config` (godot/tools/record_config.gd), named in the commit
## and in DECISIONS.md.
class_name Config
extends RefCounted

# src/config/display.ts
class DISPLAY:
	const TARGET_WIDTH: float = 216.0
	const MIN_WIDTH: float = 192.0
	const SIDEWAYS_MIN_HEIGHT: float = 198.0
	const MAX_WIDTH: float = 270.0
	const MAX_ASPECT: float = 0.62
	const MIN_ASPECT: float = 0.42
class LOOP:
	const STEP: float = 4803839602528529 / 1073741824.0 / 268435456.0
	const MAX_FRAME: float = 0.25
	const MAX_STEPS: float = 6.0
class ISO:
	const TILE_W: float = 32.0
	const TILE_H: float = 16.0
class CAMERA:
	const FOLLOW_RATE: float = 5.0
	const LOOK_AHEAD_X: float = 40.0
	const LOOK_AHEAD_Y: float = 16.5
	const LANDSCAPE_LOOK_AHEAD_X: float = 64.0
	const LANDSCAPE_LOOK_AHEAD_Y: float = 24.0
	const LOOK_AHEAD_RATE: float = 2.5
	const BIAS_Y: float = -18.0
	const SWAY_AMPLITUDE: float = 1.2
	const SWAY_SPEED: float = 0.7
	const BOUNDS_MARGIN: float = 8.0
	const STORY_TOP_REACH: float = 78.0
	const LANDSCAPE_STORY_TOP_REACH: float = 62.0
class WORLD_CURVE:
	const TILT: float = 0.866
	class CURVED:
		const RADIUS_X: float = 520.0
		const RADIUS_Y: float = 2600.0
	class GLOBE:
		const RADIUS_X: float = 220.0
		const RADIUS_Y: float = 1500.0
	const HORIZON_LIMIT: float = 0.8
class OCCLUSION:
	const FADED_ALPHA: float = 0.42
	const FADE_RATE: float = 10.0
	const BUILDING_MIN_COVER: float = 8.0

# src/config/colors.ts
class C:
	const yellow: String = "#ffe23a"
	const orange: String = "#ff9a1f"
	const red: String = "#ff2a3a"
	const pink: String = "#ff4fa8"
	const magenta: String = "#e040ff"
	const cyan: String = "#3ff0ff"
	const green: String = "#4dff5a"
	const white: String = "#ffffff"
	const paleRose: String = "#ffd6f0"
	const hotPink: String = "#ff5ad6"
	const black: String = "#000000"
	const violet: String = "#a77bff"

# src/config/input.ts
class INPUT:
	const JOYSTICK_RADIUS: float = 22.0
	const JOYSTICK_DEADZONE: float = 0.18
	const STICK_RUN_AT: float = 0.8
	const JOYSTICK_ZONE: float = 0.62
	class GHOST_JOYSTICK:
		const ALPHA: float = 0.3
		const INSET_X: float = 58.0
		const INSET_Y: float = 96.0
	class LANDSCAPE_ZONES:
		const JOY: float = 0.42
		const GESTURE: float = 0.42
	class LANDSCAPE_GHOST:
		const INSET_X: float = 64.0
		const INSET_Y: float = 68.0
	const ACTION_TTL: float = 0.25
	const TAP_SLOP: float = 10.0
	class TAP_MARGIN:
		const X: float = 4.0
		const Y: float = 3.0
	const KEYBOARD_WALK_MAG: float = 0.8
	const SWIPE_MIN: float = 16.0
	const SWIPE_MAX_TIME: float = 0.45
	const SWIPE_RATIO: float = 1.2
	const DOUBLE_TAP_TIME: float = 0.32
	const DOUBLE_TAP_DIST: float = 18.0
	const TAP_MAX_TIME: float = 0.3
	const GESTURE_FLASH: float = 0.5

# src/config/ui.ts
class TITLE:
	const DOG_WIDTH: float = 0.46
	const DOG_ASPECT: float = 1.35
	const DOG_CROP_MARGIN: Array[float] = [0.05, 0.03]
	const TOP: float = 0.07
	const DOG_MENU_GAP: float = 6.0
	const INSERT_BRAIN_GAP: float = 12.0
	const BLOCK_MIN_MARGIN: float = 8.0
	const SHINE_EVERY: Array[float] = [1.4, 3.6]
	const SHINE_TIME: float = 1.6
	const SHINE_WIDTH: float = 14.0
	const SHINE_SLANT: float = 7.0
	const SHINE_ALPHA: float = 0.45
	const INSERT_BRAIN_BLINK: float = 1.0
	const TEXT_GLITCH_EVERY: Array[float] = [1.8, 4.5]
	const TEXT_GLITCH_TIME: Array[float] = [0.06, 0.2]
	const TEXT_GLITCH_BURST: Array[float] = [0.45, 1.0]
	const TEXT_GLITCH_IDLE: float = 0.35
	const FOOTER_GLOW_ALPHA: Array[float] = [0.05, 0.75]
	const FOOTER_GLOW_SPEED: float = 1.2
	const FOOTER_GLOW_BLUR: float = 3.0
	const FOOTER_GLOW_COLOR: String = "#c8ffb8"
	class DISCO:
		const BPM: float = 123.36
		const FIRST_BEAT: float = 0.13
		const SNAP_BEATS: float = 0.35
		const EASE: float = 0.12
		const BEAM_X: Array[float] = [0.5]
		const BEAM_ORIGIN: float = 0.45
		const BEAM_SPREAD: float = 0.08
		const BEAM_SWEEP: float = 0.55
		const BEAM_SWEEP_BEATS: float = 8.0
		const DARKEN: float = 0.38
		const BEAM_ALPHA: float = 0.16
		const BEAM_PULSE: float = 0.22
		const PULSE_DECAY: float = 6.0
		const WASH_ALPHA: float = 0.09
		const STROBE_ALPHA: float = 0.2
		const STROBE_DECAY: float = 16.0
		const SPECKS: float = 22.0
		const SPECK_DRIFT: float = 7.0
		const FADE_IN: float = 0.8
		const COLORS: Array[String] = ["#ff5ad6", "#3ff0ff", "#ffe23a", "#a77bff", "#4dff5a", "#ff9a1f"]
	const PUBLISHER_URL: String = "https://supervoideditions.com/"
	const GLITCH_BURST: Array[float] = [0.25, 0.6]
	const GLITCH_IDLE: float = 0.12
	const GLITCH_EVERY: Array[float] = [3.5, 8.0]
	const GLITCH_TIME: Array[float] = [0.08, 0.22]
	class FILM:
		const GRAIN: float = 0.085
		const FPS: float = 18.0
		const FLICKER: float = 0.035
		const SEPIA: float = 0.22
		const VIGNETTE: float = 0.5
		const SCRATCHES: float = 0.55
		const DUST: float = 0.045
		const WEAVE: float = 1.0
class COUCH:
	const CARD_WIDTH: float = 204.0
	const DIM: float = 0.72
	const BAR_WIDTH: float = 50.0
class GLOSSARY:
	const CARD_WIDTH: float = 200.0
	const DIM: float = 0.72
	const RING_PAD_X: float = 10.0
	const RING_PAD_Y: float = 7.0
	const RING_OVERSHOOT: float = 9.0
	const RING_DELAY: float = 0.35
	const RING_TIME: float = 0.55
class SUPERVILLAINED:
	const WIDTH: float = 0.84
	const MAX_HEIGHT: float = 0.5
	const Y: float = 0.44
	const LANDSCAPE_MAX_HEIGHT: float = 0.42
	const LANDSCAPE_BOTTOM: float = 4.0
	const DIM: float = 0.72
	const SNAP_FROM: float = 2.2
	const SNAP_TIME: float = 0.12
	const BOUNCE: float = 0.12
	const BOUNCE_FREQ: float = 34.0
	const BOUNCE_DECAY: float = 9.0
	const FLASH_TIME: float = 0.3
	const SHAKE: float = 5.0
	const SHAKE_TIME: float = 0.4
	const GLOW_ALPHA: Array[float] = [0.55, 1.0]
	const GLOW_SPEED: float = 4.0
	const GLOW_SCALE: float = 1.08
	const GLOW_BLUR: float = 6.0
	const SPARKS: float = 34.0
	const SPARK_SPEED: Array[float] = [70.0, 190.0]
	const SPARK_LIFE: Array[float] = [0.55, 1.2]
	const SPARK_GRAVITY: float = 120.0
	const HOLD: float = 2.4
	const SKIP_AFTER: float = 0.45

# src/config/fx.ts
class FX:
	const SHAKE_DECAY: float = 9.0
	const SHAKE_POOP: float = 2.0
	const SHAKE_HURT: float = 4.0
	const SHAKE_BARK: float = 1.2
	const SHAKE_HIT: float = 3.0
	const POPUP_TIME: float = 1.1
	const SCORE_POPUP_TIME: float = 0.9
	const TRANSITION_TIME: float = 0.45
	const TIP_TIME: float = 3.0
	const TIP_GAP: float = 0.25
	const STAR_FLASH: float = 0.9

# src/config/audio.ts
class AUDIO:
	const DEFAULT_VOLUME: float = 0.7
	const LEVEL_CLICK_DELAY: float = 0.06
	const MUSIC_VOLUME: float = 0.32
	const MUSIC_FILE_VOLUME: float = 0.55
	const MUSIC_FILE_GAIN: Dictionary = {"level2": 0.58, "level3": 0.84, "level4": 0.5, "level5": 0.85, "level6": 0.83, "level7": 0.98}
	const SFX_VOLUME: float = 0.9
	const FILE_GAIN: Dictionary = {"coin": 2.4, "laser": 1.3, "poop": 1.2, "meow": 1.1, "siren": 0.6}
	const TRIM_LEVEL: float = 0.01
	const CASH_DELAY: float = 0.35
	const SIREN_DELAY: float = 3.9
	const SIREN_VOLUME: float = 0.45

# src/config/motion.ts
class PLAYER:
	const WALK_SPEED: float = 4.4
	const RUN_SPEED: float = 7.5
	const ACCEL: float = 16.0
	const DECEL: float = 20.0
	const RADIUS: float = 0.26
	const BOB_AMOUNT: float = 0.06
	const IDLE_PHASE_TIME: float = 3.0
	const HURT_INVULN: float = 2.0
	const MARK_DISTANCE: float = 1.05
	const DRINK_DISTANCE: float = 1.0
	const BOUNCE: float = 1.5
	const COLLISION_PASSES: float = 4.0
	const MOVING_SPEED: float = 0.25
	const RUN_ANIM_RATIO: float = 1.15
	const WALK_ANIM_MIN_RATE: float = 0.6
	const ACTION_LEGS_SPEED: float = 0.4
	const ACTION_LEGS_AFTER: float = 0.2
	const FACE_MIN_SPEED: float = 0.3
	const FACE_SLIDE_MAX_KNOCK: float = 0.5
	class FACING_HYSTERESIS:
		const BAND: float = 0.10471975511965977
		const EXACT_CLEAR: float = 5030569068109113 / 1073741824.0 / 268435456.0
class ENERGY:
	const MAX: float = 100.0
	const SPRINT_TIME: float = 7.0
	const RECHARGE_TIME: float = 3.0
	const IDLE_RECOVERY_RATIO: float = 4157168886803535 / 1073741824.0 / 2097152.0
	const DRAIN_RUN: float = 14.285714285714286
	const RECOVER_IDLE: float = 61.53846153846155
	const RECOVER_WALK: float = 33.333333333333336
	const MIN_TO_RUN: float = 35.0
	const HUNGRY_RECOVERY: float = 0.5

# src/config/greenZone.ts
class HUNGER:
	const MAX: float = 100.0
	const SATED_TIME: float = 20.0
	const HUNGRY_TIME: float = 20.0
	const IDLE_DRAIN_RATIO: float = 0.4444444444444445
	const RUN_DRAIN_RATIO: float = 1.0
	const START: float = 100.0
	const DRAIN_IDLE: float = 1.1111111111111112
	const DRAIN_WALK: float = 2.5
	const DRAIN_RUN: float = 2.5
	const REFILL_ON_LIFE_LOST: float = 50.0
	const LOW_WARNING: float = 50.0
class TREAT:
	const HUNGER: float = 6.0
	const DIGESTION: float = 3.5
	const SCORE: float = 50.0
	const PICKUP_RADIUS: float = 0.55
	const EAT_TIME: float = 0.3
	const EAT_BUMP: float = 0.22
	const ROUTE_END_GAP: float = 2.5
	const GROUPS: Array = [
		{"shape": "row", "weight": 5.0, "sizes": [3.0, 4.0, 5.0]},
		{"shape": "arc", "weight": 3.0, "sizes": [4.0, 5.0, 6.0]},
		{"shape": "circle", "weight": 2.0, "sizes": [6.0, 7.0, 8.0]},
		{"shape": "diamond", "weight": 2.0, "sizes": [5.0, 8.0]},
		{"shape": "s", "weight": 1.75, "sizes": [9.0, 11.0]},
	]
	const S_SLOPE: float = 45.0
	const LONE: float = 6.0
	const GROUP_SPACING: float = 0.9
	const S_SPACING: float = 1.2
	const BOB: float = 3.0
	const MIN_SCREEN_GAP: float = 11.0
	const ARC_RADIUS: float = 2.2
	const GROUP_GAP: float = 4.0
	const CENTRE_SLACK: float = 0.85
	const EDGE_WEIGHT: float = 1.5
	const EDGE_SCAN: float = 8.0
	const FIT_SHIFTS: Array[float] = [0.5, 1.0, 1.5]
	const CLEARANCE: float = 0.3
class DIGESTION:
	const MAX: float = 100.0
	const WARNING_TIME: float = 3.0
	const SQUAT_TIME: float = 0.8
	const BEHIND: float = 0.15
	const SQUAT_BUMP: float = -0.25
	const HIDE_SEARCH: float = 10.0
	const HIDE_PULSE: float = 0.45
	const HIDE_RADIUS: float = 1.1
	const HIDE_RING_TIME: float = 0.6
	const HIDE_RING_WIDTH: float = 2.0
class POOP:
	const LOW: Dictionary = {"radius": 0.9, "strength": 0.75}
	const MEDIUM: Dictionary = {"radius": 1.7, "strength": 1.0}
	const HEAVY: Dictionary = {"radius": 2.6, "strength": 1.0}
	const GROW_FACTOR: float = 1.45
	const GROW_TIME: float = 35.0
	const GROW_TICK: float = 0.5
	const CLEAN_SCORE: float = 100.0
class BLADDER:
	const MAX_CHARGES: float = 5.0
	const START_CHARGES: float = 5.0
	const REGEN_TIME: float = 18.0
	const PEE_TIME: float = 0.7
	const MARK_TIME: float = 0.9
	const RADIUS: float = 2.2
	const MARK_RADIUS: float = 3.2
	const SCORE: float = 20.0
	const MARK_SCORE: float = 150.0
	const DRINK_COOLDOWN: float = 1.5
	const DRINK_TIME: float = 0.6
class POLLUTION:
	const CLEAN_THRESHOLD: float = 0.3
	const VISIBLE: float = 0.04
	const OVERLAY_MIN_ALPHA: float = 0.3
	const OVERLAY_MAX_ALPHA: float = 0.95
	const FRESH_TIME: float = 1.2
class ZONE:
	const HEALTH_ZERO_STARS: float = 0.8
	const HEALTH_FULL_STARS: float = 0.995
	const PEE_DEFICIT_PENALTY: float = 0.012
class LIVES:
	const START: float = 2.0
	const MAX: float = 9.0
	const SPEED_COST: float = 0.05
class SCORE:
	const TIME_BONUS_PER_SECOND: float = 10.0
	const STAR_BONUS: float = 500.0
class CAT:
	const SPEED: float = 3.9
	const RADIUS: float = 0.22
	const TOUCH_RADIUS: float = 0.55
	const ALERT_DISTANCE: float = 5.0
	const LIFETIME: float = 16.0
	const COINS: float = 5.0
	const SCORE: float = 250.0
	const THINK_INTERVAL: float = 0.18
	const SPAWN_MIN_DISTANCE: float = 5.0
	const SPAWN_MAX_DISTANCE: float = 8.0
class BALL:
	const MAGNET_RADIUS: float = 3.6
	const MAGNET_STRENGTH: float = 5.0
	const GRAB_RADIUS: float = 0.45
	const LIFETIME: float = 22.0
	const FETCH_TIME: float = 2.0
	const FETCH_HUNGER: float = 8.0
	const TIME_PENALTY: float = 5.0
	const SPAWN_MIN_DISTANCE: float = 4.0
	const SPAWN_MAX_DISTANCE: float = 7.0
class ATTACK:
	const HEALTH_THRESHOLD: float = 0.95
	const HYSTERESIS: float = 0.004
	const COOLDOWN: float = 25.0
	const TITLE_TIME: float = 2.6
	const FULL_INTENSITY_DEFICIT: float = 0.08
	const BASE_INTENSITY: float = 0.35
class AMBUSH:
	const VOICE_EVERY: Array[float] = [3.4, 0.55]
	const VOICE_JITTER: float = 0.2
	class VOICE_INSET:
		const SIDE: float = 6.0
		const TOP: float = 86.0
		const LANDSCAPE_TOP: float = 60.0
		const LANDSCAPE_CORNER_W: float = 116.0
		const LANDSCAPE_CORNER_H: float = 92.0
		const LANDSCAPE_CORNER_RUN_H: float = 125.0
	const ENTRY_DIRS: Array = [[-1.0, 0.15], [1.0, -0.1], [1.0, 0.45]]
	const ENTRY_MARGIN: float = 18.0
	const ENTRY_STEPS: Array[float] = [0.0, 14.0, 28.0, 44.0]
	const ENTRY_ANGLES: Array[float] = [0.0, 12.0, -12.0, 24.0, -24.0, 36.0, -36.0, 50.0, -50.0]
	const ENTRY_MIN_PX: float = 48.0
	const RUN_BODY: float = 0.25
	const JUMP_SPEED: float = 9.0
	const JUMP_MAX: float = 1.6
	const SHOUT_IN: float = 0.12
	const SHOUT_HOLD: float = 0.8
	const SHOUT_OUT: float = 0.28
	const SHOUT_FROM: float = 2.6
	const SHOUT_WIDTH: float = 0.88
	const SHOUT_JITTER: float = 2.0
	const RING: float = 2.0
	const RING_WIDEN_TO: float = 3.4
	const SCARE_TIME: float = 2.4
	const BARK_BACK_RANGE: float = 3.6
	const BARK_BACK_HALF_ANGLE: float = 0.975
	const BARK_BACK_KNOCK: float = 3.2
	const BARK_BACK_FLINCH: float = 0.3
	const BARK_BACK_HOLD: float = 0.5
	const BARK_BACK_CUT: float = 0.6
	const SCARE_MIN: float = 0.6
	const SCARE_KNOCK: float = 3.0
	const CIRCLE_SPEED: float = 2.2
	const BARK_EVERY: float = 0.55
	const POOPS_EACH: float = 2.0
	const LEAVE_TIME: float = 2.2
	const LEAVE_SPEED: float = 6.0
	const ATTACK_GRACE: float = 8.0
	const POOP_SQUAT: float = 0.6
	const SHAKE: float = 5.0
class BAGNASKIZ:
	const SPEED: float = 2.65
	const FLEE_SPEED: float = 5.6
	const RADIUS: float = 0.3
	const HITS_TO_FLEE: float = 3.0
	const TRAIL_RADIUS: float = 0.95
	const TRAIL_STRENGTH: float = 0.8
	const TRAIL_INTERVAL: float = 0.25
	const KNOCKBACK_SPEED: float = 7.0
	const KNOCKBACK_DECAY: float = 9.0
	const STUN_TIME: float = 0.7
	const BUMP_HUNGER: float = 6.0
	const BUMP_COOLDOWN: float = 1.2
	const SPAWN_DISTANCE: float = 9.0
	const RETARGET: float = 2.5
	const FLEE_SCORE: float = 400.0
class BARK:
	const COOLDOWN: float = 0.45
	const RANGE: float = 2.8
	const HALF_ANGLE: float = 0.75
	const WAVE_SPEED: float = 9.0
	const ANIM_TIME: float = 0.3

# src/config/story.ts
class STORY:
	const TEXT_CPS: Dictionary = {"slow": 24.0, "normal": 45.0, "fast": 90.0, "instant": 10000.0}
	class CARD_READ:
		const MIN_CHARS: float = 60.0
		const BASE: float = 0.8
		const CPS: float = 17.0
		const TAP_ABOVE: float = 6.0
	const PICKUP_RADIUS: float = 0.7
	class ERRAND:
		const CANDIDATES: float = 24.0
		const START_CLEAR: float = 5.0
	const CHOICE_GUARD: float = 0.25
	const GOAL_RADIUS: float = 0.8
	class GOAL_POINTER:
		const VISIBLE_TOP: float = 70.0
		const VISIBLE_BOTTOM: float = 20.0
		const EDGE: float = 14.0
		const TOP: float = 80.0
		const BOTTOM_CLEAR: float = 150.0
		const SIZE: float = 8.0
		const CAPTION_NEAR: float = 2.5
		const CAPTION_LIFT: float = 18.0
		const CAPTION_MAX_W: float = 112.0
		const LANDSCAPE_VISIBLE_TOP: float = 54.0
		const LANDSCAPE_TOP: float = 60.0
		const LANDSCAPE_BOTTOM_CLEAR: float = 40.0
		const LANDSCAPE_CORNER_W: float = 110.0
		const LANDSCAPE_CORNER_H: float = 125.0
	const ALERT_GAIN: float = 2.2
	const ALERT_DECAY: float = 1.2
	const HOSTILE_TOUCH: float = 0.6
	const BUSH_HIDE: float = 1.2
	class PACE:
		const GAIN: float = 0.06
		const CHARGE: float = -0.35
		const TURN_BACK: float = -0.6
		const STILL: float = -0.12
		const CHARGE_MAG: float = 0.95
		const STILL_SPEED: float = 0.25
		const BACK_DOT: float = -0.3
		const UNSHAKEABLE: float = 0.4
		const COMPANION_RELIEF: float = 0.012
		const COMPANION_RANGE: float = 3.0
		const WARN_EVERY: float = 1.4
	class THIRST:
		const MIN_SPEED: float = 0.55
		const MIRAGE_NEAR: float = 3.5
		const MIRAGE_JUMP: float = 3.5
	class SCRAMBLE:
		const EVERY: float = 2.6
		const SETTLE_AT: float = 0.3
	class FIRE:
		const PER_TICK: float = 3.0
		const KNOCKBACK: float = 6.0
		const HURT_TIME: float = 0.4
	class MINI:
		const OUTRO: float = 1.5
		const HUSH_HOLD: float = 0.4
		const RETRY_DELAY: float = 1.7
	class RHYTHM:
		const WINDOW: float = 0.18
		const CUE_SPEED: float = 70.0
		const TRACK: float = 168.0
		const START_DELAY: float = 2.6
		const COUNT_IN: float = 2.0
		const END_HOLD: float = 0.8
		const BOUNCE: float = 0.1
		const FEEDBACK: float = 0.6
		const FEEDBACK_SHORT: float = 0.4
		class BANNER:
			const LIFE: float = 1.0
			const FALL: float = 20.0
		class CLICK:
			const COUNT_IN: float = 0.5
			const BEAT: float = 0.3
	class PARADE:
		const BEATS: float = 12.0
		const BPM: float = 72.0
		const NEED: float = 8.0
	class ROWING:
		const BEATS: float = 12.0
		const BPM: float = 64.0
		const NEED: float = 8.0
	class LADDERS:
		const FIRST_SPAWN: float = 1.0
		const SPAWN: float = 1.2
		const SPAWN_TOP: float = 0.6
		const SPAWN_LO: float = 0.7
		const SPAWN_SPAN: float = 0.6
		const CLIMB_GAP: float = 0.19
		const WARN: float = 0.6
		const FALL_FROM: float = 10.0
		const CLEAR: float = 1.0
		const STONE_SPEED: float = 8.6
		const HIT_ABOVE: float = 0.64
		const HIT_REACH: float = 0.55
		const HIT_TIME: float = 0.8
		const SLIDE_TIME: float = 0.35
		const SLIDE_RUNGS: float = 4.0
		const CLEAN: float = 1.0
	class BRIDGE:
		const OPENINGS: Array[float] = [-0.6, 0.0, 0.6]
		const SWING_RATE: float = 1.6
		const SWING: float = 0.85
		const SWELL_RATE: float = 1.15
		const CREST: float = 0.7
		const BITE_X: float = 0.17
		const RECOIL: float = 0.7
		const AXE_RECOIL: float = 1.3
		const MASH_STEP: float = 0.6
		const MASH_MAX: float = 2.4
		const MASH_GAP: float = 0.5
		const CLEAN: float = 1.0
		const AXE_EVERY: float = 2.2
		const AXE_FIRST: float = 1.5
		const ROLL: float = 0.5
		const ROLL_RATE: float = 1.4
		const GUST_EVERY: float = 3.2
		const GUST_TIME: float = 1.1
		const GUST_KICK: float = 0.55
		const FIRST_GUST: float = 0.6
		const GUST_JITTER: float = 0.4
		const NUDGE: float = 0.11
		const NEEDLE_MAX: float = 1.2
		const BAND: float = 0.38
		const TEAR: float = 0.9
		const TEAR_TIME: float = 0.8
		const CROSS_EACH: float = 1.7
		const CROSSERS: float = 6.0
		const SHOUT_TIME: float = 1.1
		const HAUL_LEAN: float = 0.25
	class SACKS:
		const RUNS: float = 8.0
		const FIRST: float = 5.0
		const EVERY: float = 6.5
		const AT_ONCE: float = 2.0
		const MIN_START: float = 7.0
		const SPEED: float = 3.6
		const SPRINT: float = 6.2
		const SPRINT_TIME: float = 1.0
		const SPRINT_NEAR: float = 3.0
		const TOUCH: float = 0.8
		const BARK_RANGE: float = 2.8
		const SWORD_RANGE: float = 1.6
		const PICKUP: float = 0.8
		const CARRY_SPEED: float = 0.75
		const DELIVER: float = 1.3
		const REPICK: float = 1.0
		const GOOD: float = 5.0
		const PILOT_CHASE: float = 14.0
		const PILOT_LEAD: float = 0.8
	class TUG:
		const BASE: float = 0.08
		const GROW: float = 0.05
		const PULL: float = 0.035
		const MIN: float = -0.3
	class VISOR:
		const STILL_AFTER: float = 0.7
		const DOWN_RATE: float = 2.4
		const UP_RATE: float = 1.5
		const MAX: float = 0.86
	class VISOR_SLIT:
		const COVER: float = 0.91
		const FOCUS: float = 22.0
		const ABOVE: float = 50.0
		const BELOW: float = 12.0
	class COLUMNS:
		const AHEAD: float = 3.2
		const AWAY: float = 5.0
		const SLIDE: float = 0.45
		const ROOM: float = 0.9
		const SPEED: float = 2.0
		const TOUCH: float = 0.02
		const CLEAR: float = 0.3
		const KNOCK: float = 0.4
	class HEAD_GEAR:
		const DROP: float = 7.0
		const TILT_UP: float = 0.12
		const TILT_DOWN: float = 0.2
		const TILT_STEP: float = 0.07
		const JIGGLE: float = 0.07
		const JIGGLE_RATE: float = 16.0
		class TUMBLE:
			const DIST: float = 2.2
			const FLIGHT: float = 0.55
			const HEIGHT: float = 22.0
			const TURNS: float = 1.0
			const SPIN_STEP: float = 0.39269908169872414
			const ROLL: float = 0.7
			const ROLL_TIME: float = 0.6
			const ROCK: float = 0.3
			const ROCK_RATE: float = 22.0
			const RADIUS: float = 0.2
		class LIFT:
			const HEIGHT: float = 18.0
			const TIME: float = 0.45
	class LEAD:
		const WAIT_DISTANCE: float = 3.2
		const SPEED: float = 2.2
		const ARRIVE: float = 1.8
		const CHECKPOINT_EVERY: float = 6.0
		const BEHIND: float = 2.6
		const SIGHT_MARGIN: float = 0.5
		const STEP: float = 0.25
		const CLOSE: float = 2.0
		const FRESH: float = 0.5
		const MAX_WAIT: float = 12.0
		const CROSS_PACE: float = 1.4
		const NAMED_AFTER: float = 1.3
		const NAMED_FOR: float = 1.2
		const IN_SIGHT: float = 0.35
	const BELL_EVERY: float = 3.2
	class BUMP:
		const EVERY: float = 0.5
	const SPOT_ROOM: float = 0.06
	const SPOT_HIDDEN: float = 0.25
	class WANDER:
		const TRIES: float = 8.0
		const STUCK: float = 0.6
		const SLOW: float = 0.5
	class TRAIL:
		const STEP: float = 0.5
		const KEEP: float = 96.0
		const LOOK: float = 0.15
		const CATCH_UP: float = 1.6
	class LEAD_HOME:
		const WITH: float = 2.2
		const BEHIND: float = 6.0
		const WAIT: float = 6.0
	class AXE_MEN:
		const SPEED: float = 2.1
		const BAR_SPEED: float = 6.0
		const NOTICE: float = 3.4
		const EASE: float = 0.85
		const LATE: float = 10.0
	class STRAGGLERS:
		const CALL: float = 2.6
		const GAP: float = 1.0
		const SPEED: float = 2.8
		const ASTRAY: float = 1.25
		const TURN: float = 0.6
		const SNORE: float = 2.4
		const HEARD: float = 9.0
		const TELL: float = 1.2
		const GATHER: float = 4.0
		const PILOT_NEAR: float = 0.7
	class BREAD:
		const SMELL: float = 6.0
		const ASK: float = 4.6
		const SHOWN: float = 9.0
		const RING: float = 1.8
		const SIT: float = 1.4
		const BEFORE: float = 0.55
		const EAT: float = 0.4
		const AFTER: float = 1.6
	class LOOKERS:
		const NEAR: float = 3.2
		const TURN: float = 0.3
		const SPEAK: float = 0.9
		const AFTER: float = 0.2
		const READ: float = 1.6
		const RISE: float = -4.0
		const GIVE: float = 1.2
		const BESIDE: float = 20.0
		const UNDER: float = 4.0
		const PILOT_NEAR: float = 0.7
		const CLEAR: float = 0.9
		const SPREAD: float = 0.06
		const COME: float = 0.3
		const TURN_BACK: float = 0.7
		const SEA: String = "SW"
		const OVER: float = 0.05
	class LOST:
		const SHOWN: float = 7.0
		const RING: float = 2.2
		const NOSE: float = 1.6
		const SNIFF: float = 0.5
		const READ: float = 2.8
		const RISE: float = -4.0
		const CLEAR: float = 2.0
	class VOLLEY:
		const WARN: float = 1.1
		const FIRST: float = 1.5
		const RADIUS: float = 0.85
		const COVER: float = 2.0
		const COUNT: float = 7.0
		const GAP: float = 2.1
		const SPREAD: float = 4.0
		const TRIES: float = 24.0
		const HEARTS: float = 3.0
		const FALL: float = 0.25
		const BOLTS: float = 2.0
		const KEEP: float = 36.0
		const PILOT_GUARD: float = 0.4
	class LULL:
		const TALK: Array[float] = [2.4, 3.4]
		const QUIET: Array[float] = [1.4, 2.1]
		const RANGE: float = 3.4
		const PHRASE_EVERY: float = 0.85
	class BOAT:
		const STROKE: float = 0.11
		const MIN_GAP: float = 0.42
		const SPLASH: float = 0.3
		const DRAIN: float = 0.12
		const SWAMP_LOSS: float = 0.5
		const SWAMP_TIME: float = 1.2
		const CLEAN: float = 0.0
	class CHARGE:
		const MOUNT: float = 0.5
		const WALK: float = 1.7
		const GALLOP: float = 3.4
		const DRAW: float = 3.0
		const FLOOR: float = 0.3
		const BAND: float = 1.4
		const SIDE: float = 3.0
		const PLACE: float = 1.6
		const PLACE_SIDE: float = 2.0
		const LEAD: float = 0.9
		const REACT: float = 1.2
		const GAIN: float = 0.15
		const LOSE: float = 0.22
		const HERD: float = 1.1
		const HOLD: float = 6.0
		const HALT: float = 2.5
		const FLANDERS: float = 4.4
		const SPUR: float = 5.6
		const WINDOW: float = 2.2
		const TAUNT_PULL: float = 1.4
		const TAUNT_TIME: float = 1.2
	class RIDE:
		const STRIDE: float = 0.45
		const STILL: float = 0.15
		const STAND: float = 0.2
		const TURN: float = 2.0
		const SHADOW_SCALE: float = 1.5
		const ACCEL: float = 2.6
		const DECEL: float = 3.2
		const MAN_STEED: float = 3.0
		const MAN_HIP: float = 42.0
		const MAN_THIGH: float = 4.0
	class SHOWCASE:
		const SECONDS: float = 2.6
		const FADE: float = 0.25
		const PAD: float = 4.0
		const TOP: float = 66.0
		const MARGIN: float = 6.0
		const MIDDLE: float = 24.0
		const MIN_SIDE: float = 48.0
		const HEAD: float = 20.0
	const SMOKE: float = 0.82
	class DIALOGUE_BOX:
		const BOTTOM: float = 18.0
		const MIN_H: float = 74.0
		const PAD: float = 32.0
	class SAY_INSET:
		const SIDE: float = 4.0
		const TOP: float = 76.0
		const LANDSCAPE_NOTICE_GAP: float = 2.0
		const LANDSCAPE_CLEAR_RETURN: float = 30.0
	const HEAR_EVERY: float = 1.6
	class RUMOUR:
		const ARRIVE_EVERY: float = 1.2
		const MISTAKE: float = 1.2
		const CLEAN: float = 1.0
	const SENTIMENT_FADE: float = 2.0
	class SUPERVILLAINED:
		const DREAM_CAP: float = 99.0
		const EXIT: float = 90.0
		const TRIAL_GAIN: float = 10.0
	class LESSONS:
		const GAIN: float = 3.0
		const FEAR: float = 0.03
		const CREAK_EVERY: float = 2.2
		const RACE_SPEED: float = 1.5
	class BULLIES:
		const GOMONA_BARKS: float = 3.0
		const MENOMALE_BARKS: float = 1.0
		const RANGE: float = 2.6
		const WANDER_SPEED: float = 1.1
		const FLEE_SPEED: float = 4.2
		const COURAGE: float = 5.0
	class FORAGE:
		const DENSITY: float = 0.047
		const MAX: float = 160.0
		const PICKUP_CLEAR: float = 1.2
	class RAIDER:
		const AFTER: float = 10.0
		const AGAIN: float = 25.0
		const SPAWN: Array[float] = [9.0, 13.0]
		const SPEED: float = 1.9
		const REACH: float = 0.45
		const EAT_TIME: float = 0.6
		const STUCK: float = 1.5
		const JEER_EVERY: float = 3.0
		const BARKS: float = 2.0
		const BARK_RADIUS: float = 3.0
		const FLEE_SPEED: float = 4.0
		const FLEE_TIME: float = 2.5
		const FADE: float = 0.5
		const MIN_TREATS: float = 6.0
	class KIT:
		const FAR_SHARE: float = 0.15
		const CLEAR: float = 2.0
		const SCENT: float = 7.0
		const SHOW: float = 2.6
		const RADIUS: float = 0.7
		const WISP_EVERY: float = 0.35
		const FADE: float = 0.4
		const GLINT: float = 1.6
	class COST:
		const SPEAK_UP: float = 10.0
		const SHARE: float = 8.0
		const OATH_BARK: float = 5.0
	class STANDING:
		const FOND: float = 60.0
		const FAIR: float = 35.0
	class GRACE:
		const HIGH: float = 70.0
		const LOW: float = 40.0
	class BAND:
		const HUSH: float = 0.3
		const HUSH_SECONDS: float = 1.1
		const PAD_ANIM: float = 0.45
		const BPM: float = 96.0
		const STEPS: float = 32.0
		const LOOKAHEAD: float = 0.12
		const LEAD: float = 0.06
		const INSPECT_RADIUS: float = 1.6
		const PERSON_RADIUS: float = 1.5
		const HINT_RADIUS: float = 2.8
		const THING_ANIM: float = 0.5
		const LOWER_RADIUS: float = 2.6
		const ANSWER_DELAY: float = 0.3
		const SHOW_DELAY: float = 0.7
		const KNOCK_GAPS: Array[float] = [0.21, 0.29]
		const KNOCK_RATES: Array[float] = [1.0, 0.94, 1.06]
	class PILOT:
		const WALK_MAG: float = 0.7
		const RUN_MAG: float = 1.0
		const CONFIRM_EVERY: float = 0.22
		const STUCK_TIME: float = 2.5
		const STUCK_DIST: float = 0.3
		const JITTER_TIME: float = 0.6
		const REPATH: float = 0.25
		const LADDER_TAPS: float = 6.0
		const LADDER_PACE: float = 0.6
		const LADDER_PACE_SKILL: float = 0.4
		const LADDER_LOOKAHEAD: float = 150.0
		const LADDER_MOVE: float = 0.12
		const LADDER_MOVE_SLOW: float = 0.25
		const TUG_TAPS: float = 8.0
		const RHYTHM_SIGMA: float = 0.025
		const RHYTHM_SIGMA_UNSKILLED: float = 0.12
		const MINI_RETRIES: float = 1.0
		const RETRY_READ: float = 0.5
		const BOAT_PACE: float = 1.05
		const BOAT_PACE_SKILL: float = 0.4
		const BOAT_EAGER: float = 0.08
		const BOAT_EAGER_GAP: float = 0.6
		const BRIDGE_LOOK: float = 0.03333333333333333
		const BRIDGE_AIM: float = 0.45
		const BRIDGE_AIM_UNSKILLED: float = 0.4
		const BRIDGE_RASH: float = 0.015
		const BRIDGE_HOLD: float = 0.35
		const BRIDGE_HOLD_UNSKILLED: float = 0.25
		const BRIDGE_HAUL: float = 0.16
		const BRIDGE_HAUL_UNSKILLED: float = 1.0
		const LETTER_EVERY: float = 0.8
		const RUMOUR_READ: float = 0.9
		const RUMOUR_READ_SKILL: float = 0.4
		const RUMOUR_RIGHT: float = 0.75
		const RUMOUR_RIGHT_SKILL: float = 0.25
		class DANGER:
			const HOSTILE_RADIUS: float = 2.2
			const HOSTILE_COST: float = 25.0
			const SEEN: float = 40.0
			const NEAR_FIRE: float = 6.0
		class FORAGE:
			const TREAT_REACH: float = 2.2
			const KIT_FOLLOW: float = 0.75
			const GIVE_UP: float = 12.0
			const BARK_REACH: float = 2.6
			const BARK_EVERY: float = 0.5

# src/config/combat.ts
class COMBAT:
	const HEALTH: float = 5.0
	class SWORD:
		const RANGE: float = 1.45
		const HALF_ARC: float = 1.15
		const DAMAGE: float = 1.0
		const STUN: float = 0.3
		const KNOCK: float = 2.6
		const COOLDOWN: float = 0.42
		const PARRY_KNOCK: float = 1.6
		const ACTION_TIME: float = 0.22
	class BARK:
		const RADIUS: float = 2.3
		const DAMAGE: float = 0.5
		const STUN: float = 0.3
		const KNOCK: float = 3.2
		const COOLDOWN: float = 1.1
	class SHIELD:
		const HALF_ARC: float = 1.35
		const SPEED: float = 0.55
		const PULSE: float = 0.8
		const BASH_RANGE: float = 1.2
		const BASH_KNOCK: float = 4.0
		const BLOCK_STUN: float = 0.6
		const BLOCK_KNOCK: float = 3.0
	class FOE:
		const HP: float = 2.0
		const CHASE_SPEED: float = 1.6
		const CHASE_RADIUS: float = 5.0
		const STOP_AT: float = 0.75
		const ATTACK_RANGE: float = 0.95
		const REACH: float = 1.25
		const WINDUP: float = 0.5
		const COOLDOWN: float = 1.5
		const RECOVER: float = 0.6
		const KNOCK_DECAY: float = 9.0
	class HURT:
		const KNOCK: float = 4.5
		const INVULN: float = 0.9
		const TIME: float = 0.3
	class CUT_OFF:
		const MIN: float = 2.4
		const MAX: float = 4.5
		const FIRST: float = 0.8
		const COOLDOWN: float = 2.8
		const RETRY: float = 0.4
		const WINDUP: float = 0.9
		const SPEED: float = 8.5
		const LEAD: float = 4.5
		const HEAD_ON: float = 1.25
		const OVERSHOOT: float = 2.5
		const CONTACT: float = 0.6
		const BODY: float = 0.3
		const LANE_STEP: float = 0.25
		const STALL: float = 0.35
		const STALL_GRACE: float = 0.05
		const RUN_SLACK: float = 0.25
		const WINDED: float = 1.6
		const BLOCK_STUN: float = 1.1
		const BLOCK_KNOCK: float = 4.0
		const SHOVE: float = 5.5
		const GUARD_MARGIN: float = 0.3
		const PILOT_MARGIN: float = 0.6
		const PILOT_DODGE: float = 1.8
	class TRICK:
		const MIN: float = 2.4
		const REACH: float = 5.0
		const TARGET_MIN: float = 2.5
		const BESIDE: float = 1.3
		const TURNS: Array[float] = [0.0, 0.6, -0.6, 1.2, -1.2]
		const ROOM: float = 1.1
		const PILE_GAP: float = 2.5
		const CLEAR: float = 1.5
		const SEEN: float = 4.6
		const SPEED: float = 3.2
		const SLACK: float = 0.5
		const SQUAT: float = 1.5
		const SPOT_SLACK: float = 0.35
		const FIRST: float = 2.0
		const COOLDOWN: float = 6.0
		const RETRY: float = 0.5
		const PILES: float = 2.0
		const CONTACT: float = 0.45
		const YUCK_KNOCK: float = 6.0
		const YUCK_TIME: float = 0.3
		const TAUNT: float = 8.0
		const LINE_GAP: float = 1.2
		const PILOT_RANGE: float = 8.0
		const PILOT_CLEAR: float = 1.0
		const PILOT_COST: float = 30.0
	class TOLL:
		const MIN: float = 2.4
		const RANGE: float = 6.0
		const REACH: float = 5.0
		const TARGET_MIN: float = 2.5
		const SEEN: float = 4.6
		const VIEW_INSET: float = 18.0
		const STAND: float = 0.6
		const TURNS: Array[float] = [0.0, 0.79, -0.79]
		const SPEED: float = 3.2
		const SLACK: float = 0.5
		const TAKE: float = 1.5
		const BITES: float = 2.0
		const SPOT_SLACK: float = 0.35
		const FIRST: float = 3.0
		const COOLDOWN: float = 8.0
		const AGAIN: float = 4.0
		const RETRY: float = 0.25
		const TAKES: float = 2.0
		const KEEP: float = 1.0
		const PILOT_RANGE: float = 8.0
	class PILOT:
		const STRIKE_EVERY: float = 0.42
		const CLOSE: float = 0.95
		const GUARD_REACT: float = 0.9

# src/config/difficulty.ts
const DIFFICULTIES: Array[String] = ["squire", "knight", "crusader"]
class DIFFICULTY:
	const MIN_HEARTS: float = 3.0
	const LEVELS: Dictionary = {
		"squire": {
			"HEARTS": 2.0,
			"FOE_WINDUP": 1.45,
			"FOE_SPEED": 0.85,
			"FORGIVE_KNOCKDOWN": true,
			"RHYTHM_WINDOW": 1.25,
			"RHYTHM_TEMPO": 0.85,
			"LADDERS_SPAWN": 1.3,
			"BRIDGE_WINDOW": 1.35,
			"BOAT_SPLASH": 0.6,
			"ALERT_GAIN": 0.6,
		},
		"knight": {
			"HEARTS": 0.0,
			"FOE_WINDUP": 1.0,
			"FOE_SPEED": 1.0,
			"FORGIVE_KNOCKDOWN": false,
			"RHYTHM_WINDOW": 1.0,
			"RHYTHM_TEMPO": 1.0,
			"LADDERS_SPAWN": 1.0,
			"BRIDGE_WINDOW": 1.0,
			"BOAT_SPLASH": 1.0,
			"ALERT_GAIN": 1.0,
		},
		"crusader": {
			"HEARTS": -1.0,
			"FOE_WINDUP": 0.75,
			"FOE_SPEED": 1.15,
			"FORGIVE_KNOCKDOWN": false,
			"RHYTHM_WINDOW": 0.7,
			"RHYTHM_TEMPO": 1.0,
			"LADDERS_SPAWN": 0.8,
			"BRIDGE_WINDOW": 0.75,
			"BOAT_SPLASH": 1.5,
			"ALERT_GAIN": 1.5,
		},
	}

# src/config/dev.ts
class DEV:
	const SKIP_SCENE: bool = true
