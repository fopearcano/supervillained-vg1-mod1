# Phase 15: Locks and screens

**Goal.** The checks the TS project relies on, complete in Godot: every screenshot scenario, every lock capture, the
environment and exit-threshold shots, every smoke group, the deterministic lock harness with its three locks (playtest,
save, pixels) recorded for Godot, and the contract of what the automation reaches. The owner approves the screens; from
then on a Godot change that must not change behaviour is checked as the restructure was.

**Needs:** 14. **Size:** tooling (the TS drivers are 6,500 lines of Playwright; their recipes are translated, their
step counts kept).

## Inputs

- `scripts/screenshot.mjs` (29 scenarios), `scripts/lockCaptures.mjs` (the lock list and recipes),
  `scripts/capture_environment_screens.mjs`, `scripts/captureExitLandmarks.mjs`, `scripts/story-smoke.mjs` (every group),
  `scripts/lock.mjs`, `scripts/harness.mjs`; `docs/baselines/README.md` (the rules of the locks); `docs/SCRIPT-CONTRACT.md`
  (all); `docs/screens/` (the TS screenshots); `STATUS.md` (screens and smoke groups done so far).

## Outputs

| Path | What |
|---|---|
| `godot/src/automation/screens.gd` | every scenario of `scripts/screenshot.mjs`, with `SV_ART=new`, `SV_LANDSCAPE=1` and `SV_VIEWPORT=WxH` equivalents (`--art`, `--landscape`, `--size`), into `docs/screens-godot/` (and `art-new/`, `landscape/<size>/`) |
| `godot/src/automation/captures.gd` | the lock list of `scripts/lockCaptures.mjs`, recipe for recipe (same step counts, inputs and batch sizes: the render clocks move once per batch) |
| `godot/src/automation/screens.gd` scenarios `environments`, `exits` | every chapter's stage in both banks; the Green Zone and every exit threshold |
| `godot/src/automation/smoke.gd` | every group of `scripts/story-smoke.mjs` not yet ported (`walk`, `controls`, `trick`, `toll`, `band`, `kit`, `progress`, `menus`, `keys`: all of them present and green) and the default run (every sub-level, then the flow groups) |
| `scripts/godot/lock.mjs` + `package.json` `godot:lock` | `prove` (everything twice, byte-identical), `record`, `check [playtest\|save\|pixels] [--only ids]` against `docs/baselines-godot/` (Godot under Xvfb with OpenGL 3; the PNGs hashed) |
| `docs/baselines-godot/README.md` + baselines | the Godot locks and their rules (same machine kind, run alone, a recipe is part of its baseline, what the harness fixes: the seed, the clock, stepped time, audio locked, a 400 x 860 window) |
| `docs/godot-port/AUTOMATION.md` | the Godot automation contract (what `docs/SCRIPT-CONTRACT.md` is for the TS): `Sv` members, arguments, scene and step kinds, the members runners read |
| `docs/screens-godot/compare/` | a side-by-side sheet for every lock capture and scenario |

## Steps

**A. Scenarios and captures.** Translate what is left (`STATUS.md` says which exist). Run them all.

**B. Side by side.** `npm run godot:compare` for every capture against `docs/baselines/*.png` and every scenario against
`docs/screens/`; read every sheet; fix what is the port's fault (layout, order, colour, missing piece); list what differs
because the renderer differs (blur, glitch, curved ground, antialiasing of rings) with the share of identical pixels.

**C. Smoke.** Every group; the whole default run.

**D. Locks.** `npm run godot:lock -- prove` (two runs identical), then `npm run godot:lock -- record` and `check`. Write
`docs/baselines-godot/README.md` with the commit. The owner sees the sheets after this session; screens he finds wrong
are fixed by a later session, which records those captures again (`record pixels --only <ids>`) and says why.

**E. The contract.** `docs/godot-port/AUTOMATION.md`; a test that every member it lists exists (`has_method`, `in`).

**F. End.** `COMMON.md`, "End"; no APK unless something visible was fixed (then version code 150, `port-15`).

## Acceptance checks

| Command | Must give |
|---|---|
| `npm run godot:screens` (all) | every scenario, no errors |
| `npm run godot:lock -- prove` | the two runs byte-identical (playtest, save, pixels) |
| `npm run godot:lock -- check` (after `record`) | passes |
| `npm run godot:smoke` | every sub-level and every group, exit 0 |
| `npm run godot:test` | all pass, the contract test included |

## Send the owner

- The side-by-side sheets (render; a contact sheet of all of them, and the ones with renderer differences one by one).
- Ask him to say "the screens are approved" or to name the screens that look wrong; record the answer in `STATUS.md`.
- The next prompt: phase 16.
