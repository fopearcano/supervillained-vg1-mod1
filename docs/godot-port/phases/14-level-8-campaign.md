# Phase 14: Level 8 and the whole campaign

**Goal.** The return to the Greenzone (8.1 to 8.4), the band's finale, both endings (THE KNIGHT, THE WITNESS), and the
proof that the whole campaign plays in Godot as in the TypeScript: both whole-campaign playtests compared with the
baselines, the saves compared, every sub-level traced, every difficulty played. After this phase the Godot game is the
whole game.

**Needs:** 13. **Size:** about 450 TS lines, then the whole-campaign verification (long runs: start them in the
background and keep working).

## Inputs

- `ch8.ts` with `docs/STORY.md` (level 8, "Endings"); `content/campaign/endings.ts`; `docs/baselines/playtest-first.md`,
  `playtest-random.md`, `save-first.json`, `save-random.json`, `story-8.1.png`; `scripts/playtest.mjs`;
  `DECISIONS.md` entries "Level 1 rewritten..." (the dream's exit at 90), "OPTIONS > DIFFICULTY"; `STATUS.md`, "Parity"
  (the sub-levels not yet at parity).

## The TS files of this phase (1 files, 437 lines)

Each row of `FILES.md` with phase 14: read the TS file whole, write its target, set the row to `done`.

| TS file | Lines | Godot target | Approach | Note |
|---|---|---|---|---|
| `src/content/campaign/chapters/ch8.ts` | 437 | `godot/src/content/campaign/chapters/ch8.gd` | PORT |  |

## Steps

**A. Level 8.** `ch8.gd` (the finale's `bandWalk` steps built inside closures, `ctx.insert`); skeleton, text and literals equal;
the endings path of `StoryFlow` completed (`showEnding`); the registry now lists all eight levels and the "NOT PORTED YET"
card of phase 09 is removed (deviation closed in `STATUS.md`). `tests/campaign.test.ts` and `summary.test.ts` now whole.

**B. Whole campaign.** `npm run godot:playtest -- --out=build/PLAYTEST-first.md` (skill 0.7, ending knight, choices first,
seed 1) and `-- --choice=random --out=build/PLAYTEST-random.md`, in parallel, and meanwhile `npm run lock -- check
playtest save` once more (if the TS no longer reproduces the baselines, compare with the live TS's reports and saves
instead: README, section 6, tier 3); compare each with its baseline
(`godot:compare-playtest`, with `--noise=` naming the sub-levels `STATUS.md` holds to tier 3); the saves at
their ends with `save-first.json` / `save-random.json` (parsed, key order free, integers and strings exactly, other
numbers within `check_near`'s tolerance). Then `--ending=alpha` and the three
difficulties (`--difficulty=squire`, `crusader`), and `--skill=0.4`: every sub-level won, every level's action time at least
150 s. Time the runs and write the times in `STATUS.md`.

**C. Close the gaps.** For each sub-level not at parity (`STATUS.md`, "Parity") and each difference in the reports: trace it,
find the first difference, fix the port. A first discrete difference that float noise caused at a boundary (README,
section 6, tier 2) is not chased: it is recorded, and that sub-level is compared as tier 3 says. Any other difference is
a port bug and is fixed; only what the platform itself forces (a deviation, not a bug of the port) may stay, listed in
`STATUS.md`, "Deviations", with its cause and its effect on the report, and in `DECISIONS.md` (the owner is told).

**D. Screens and end.** `story-8.1`, both ending cards, sideways; APK (version code 140, `port-14`); `COMMON.md`, "End".

## Tests of this phase

Each TS test below gets its Godot twin covering every `it()` (or a fixture covering the same inputs); rows of
`FILES.md`, tests table. Tests of later phases that also touch these files grow when their phase comes.

| TS test | Lines | Godot test | Note |
|---|---|---|---|
| `tests/campaign.test.ts` | 696 | `godot/tests/unit/test_campaign.gd` | rules and migrations in 07; grows with every chapter phase (ids, skeleton, text); whole in 14 |

## Acceptance checks

| Command | Must give |
|---|---|
| `npm run godot:test` | all pass, `test_campaign` and `test_summary` whole (all 36 skeletons, texts and literals equal) |
| `npm run godot:smoke -- 8.1 8.2 8.3 8.4` and then the whole list (`npm run godot:smoke`) | exit 0 |
| `npm run godot:compare-playtest -- build/PLAYTEST-first.md docs/baselines/playtest-first.md` and the random one (with `--noise=` naming the sub-levels `STATUS.md` holds to tier 3, if any) | equal, or every difference explained in `STATUS.md` |
| the saves against `docs/baselines/save-*.json` | equal parsed (numbers within the tolerance), or explained |
| the other policies and difficulties | every sub-level won; every level from 2 to 8 at 150 s of action or more; no flags; no errors |
| `npm run godot:trace -- --story=<id>` for every sub-level | the parity table of `STATUS.md` filled for all 36 |
| `npm run godot:apk` | exit 0, verifies |

## Send the owner

- The APK (attach), the two Godot playtest reports and the comparison tables (attach), the ending sheets (render).
- What to try: the whole game from NEW GAME to an ending, at the difficulty you like; then the other ending (choose
  differently at 7.8). Note anything that differs from the current game.
- The next prompt: phase 15.
