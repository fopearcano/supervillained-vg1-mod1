# Godot port: status

The ledger of the port. **Every port session reads this file first and updates it last**, in the same commit as
its work. Plain words: the owner reads it too.

## Now

| | |
|---|---|
| Current phase | **00 Bootstrap: not started** |
| Next prompt to run | Phase 00 (`docs/godot-port/PROMPTS.md`) |
| Integration branch | `godot-port` (not created yet: phase 00 creates it from `origin/claude/gifted-lovelace-ftvgq0`) |
| TS reference | `claude/gifted-lovelace-ftvgq0` at the commit that added this plan (`src/` as at `42b8657`, 2026-12-15); phase 00 writes the exact commit here |
| TS fixtures | computed in the harness's Playwright Chromium by default (where the game boots; a pure dump may run in Node); no version pin: the comparisons allow an ulp or two of difference (README, D8) |
| TS baselines | not checked yet: phase 01 checks that the TS in today's harness Chromium still reproduces `docs/baselines/playtest-*.md` and `save-*.json` (`npm run lock -- check playtest save`), phases 09 and 14 again; if not, tier 3 compares with the live TS's reports (README, section 6) |
| Config literals | none yet: how many config leaves `config.gd` writes as exact quotients (phase 01) |
| Godot | 4.8-stable, standard build (pinned in `scripts/godot/setup.sh` from phase 00) |
| Port signing key | not made yet (phase 00: `godot/keystores/port-debug.keystore`, its SHA-256 digest here) |
| Cloud environment | not proposed yet (phase 00) |
| Fixtures size | none yet (keep `godot/tests/fixtures/` under about 30 MB) |
| Last green `npm run godot:verify` | none yet |

## Phases

State: `not started`, `in progress (step X of the phase file)`, `done`, `done with open items`. "Owner test": what the
owner was sent and what he answered. Phases 02, 03, 05, 07, 08 and 11 are expected to take two sessions (a checkpoint
half way, named in each phase file).

| # | Phase | State | Sessions | Last commit | Owner test |
|---|---|---|---|---|---|
| 00 | Bootstrap | not started | | | |
| 01 | Foundations | not started | | | |
| 02 | Runtime core | not started | | | |
| 03 | Assets and audio | not started | | | |
| 04 | World | not started | | | |
| 05 | Green Zone play | not started | | | |
| 06 | Green Zone edition | not started | | | |
| 07 | Story engine | not started | | | |
| 08 | Walks and level 1 | not started | | | |
| 09 | Story flow and screens | not started | | | |
| 10 | Fights, the band, levels 2 and 3 | not started | | | |
| 11 | Mini-games I, level 4 | not started | | | |
| 12 | Word games, the bridge, levels 5 and 6 | not started | | | |
| 13 | Level 7 | not started | | | |
| 14 | Level 8, the whole campaign | not started | | | |
| 15 | Locks and screens | not started | | | |
| 16 | Tools on Godot data | not started | | | |
| 17 | Platforms and release | not started | | | |
| 18 | Switch-over | not started | | | |

Files ported: 0 of 305 (`FILES.md`). Tests ported: 0 of 111. Stubs standing: 0 of 6 written (`FILES.md`, "Stubs").

## Where the last session stopped

None yet. A session that stops part way writes here: the phase, the last step of its phase file that passed, what is
half done (files, failing checks), and the exact next action.

## Parity

| Check | State |
|---|---|
| Fixtures (tier 1) | none yet |
| Traces at parity (tier 2), by sub-level; those held to tier 3 by float noise at a boundary or a TS load at a batch's end, with the step | none yet |
| Playtest report vs `docs/baselines/playtest-*.md` (tier 3) | not run |
| Screens side by side (tier 4) | none yet |

## Open issues

None yet. One line each: what, where, since which phase, who must act (a session or the owner).

## Deviations from the TypeScript game

None yet. Each: what differs, why, the phase, whether the owner agreed, the `DECISIONS.md` entry.

## TS changes since the port began

None yet. Each: a commit that changed the TS game or its art on `godot-port` (an art delivery, a merge from another
branch), the TS files it changed whose ports were brought in line (`phases/COMMON.md`, "Start", step 6), and whether
`npm run godot:dump`, `godot:bake` and `godot:prepare` were run after it.

## The owner's answers

The open questions of `README.md`, section 11, and anything a session asked: the question, the answer, the date.
Until answered, the defaults of section 11 hold.

## Session log

| Date | Phase | Result | Commits |
|---|---|---|---|
