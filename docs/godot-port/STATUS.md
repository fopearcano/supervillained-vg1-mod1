# Godot port: status

The ledger of the port. **Every port session reads this file first and updates it last**, in the same commit as
its work. Plain words: the owner reads it too.

## Now

| | |
|---|---|
| Current phase | **01 Foundations: in progress (step B done)** (00 Bootstrap done on 2026-12-15) |
| Next prompt to run | Phase 01 (`docs/godot-port/PROMPTS.md`) |
| Integration branch | `godot-port`, created by phase 00 from `origin/claude/gifted-lovelace-ftvgq0` at `4caf442` |
| TS reference | `claude/gifted-lovelace-ftvgq0` at `4caf44299027962df7942fdcc708367497424c28` (2026-12-15, the commit that added this plan); its `src/` is identical to `42b8657`'s (checked: no difference) |
| TS fixtures | computed in the harness's Playwright Chromium by default (where the game boots; a pure dump may run in Node); no version pin: the comparisons allow an ulp or two of difference (README, D8) |
| TS baselines | not checked yet: phase 01 checks that the TS in today's harness Chromium still reproduces `docs/baselines/playtest-*.md` and `save-*.json` (`npm run lock -- check playtest save`), phases 09 and 14 again; if not, tier 3 compares with the live TS's reports (README, section 6) |
| Config literals | none yet: how many config leaves `config.gd` writes as exact quotients (phase 01) |
| Godot | 4.8-stable, standard build: `4.8.stable.official.6b1d9928d`, pinned in `scripts/godot/setup.sh` (`GODOT_VER=4.8`); export templates `4.8.stable` (web, Android, Linux); Android SDK platform 36, build-tools 36.1.0; JDK 17 |
| Port signing key | `godot/keystores/port-debug.keystore` (alias `androiddebugkey`, password `android`), made in phase 00: `CN=SUPERVILLAINED port debug, O=SUPERVILLAINED, C=IT`, SHA-256 `3809f9af991201dd87b4c3b525fe921ca17695efe542462ef82f80e87deaeea3`. Every APK must show this digest (`npm run godot:apk` prints it) |
| Cloud environment | `supervillained-vg1-mod1`, created on 2026-12-15 with the owner's approval: personal, for this repository, its setup script the text of `scripts/godot/setup.sh` as committed in phase 00, network limited to SETUP.md's hosts plus package registries and MCP servers. Not run by a session yet: the first session in it confirms the toolchain was there (`npm run godot:setup` then says "present" for every step) |
| Fixtures size | none yet (keep `godot/tests/fixtures/` under about 30 MB) |
| Last green `npm run godot:verify` | 2026-12-15, phase 00, at `5666b9b` (prepare: 4 scripts parsed; 9 tests, 0 failures) |

## Phases

State: `not started`, `in progress (step X of the phase file)`, `done`, `done with open items`. "Owner test": what the
owner was sent and what he answered. Phases 02, 03, 05, 07, 08 and 11 are expected to take two sessions (a checkpoint
half way, named in each phase file).

| # | Phase | State | Sessions | Last commit | Owner test |
|---|---|---|---|---|---|
| 00 | Bootstrap | done | 1 | `5666b9b` | sent: the hello APK (`SUPERVILLAINED-godot-debug.apk`, "SV GODOT", 103 MB) and `phase00-hello.png` (2026-12-15); asked: the phone's model and Android version |
| 01 | Foundations | in progress (step B done) | 1 | | |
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

Files ported: 0 of 305 (`FILES.md`; `src/main.ts` in progress: the hello screen stands at its path). Tests ported: 0 of
111 (the project's own `test_project_settings.gd`: 9 tests). Stubs standing: 0 of 6 written (`FILES.md`, "Stubs").

## Where the last session stopped

Phase 01, session 1, still running: steps A (dump framework, config.gd, config lock) and B (`JsMath`, `JsNumber`)
committed and pushed, `npm run godot:verify` green. If this session ends before it says otherwise, the next action is
step C of `phases/01-foundations.md` (`Rng`, `SvRandom`, `StableSort`, `Emitter`).

## Parity

| Check | State |
|---|---|
| Fixtures (tier 1) | none yet |
| Traces at parity (tier 2), by sub-level; those held to tier 3 by float noise at a boundary or a TS load at a batch's end, with the step | none yet |
| Playtest report vs `docs/baselines/playtest-*.md` (tier 3) | not run |
| Screens side by side (tier 4) | none yet |

## Open issues

One line each: what, where, since which phase, who must act (a session or the owner).

- The title's animated WebP (`assets/starting-page-images/app/Zampano-Samemala-4.webp`) cannot be decoded by Godot 4.8
  ("Failed decoding WebP image"): `scripts/godot/sync_art.py` copies it with Godot's "Skip" import beside it (neither
  imported nor exported), so the import is clean. Phase 03 adds its frames, decoded with Pillow, as planned. Since 00;
  phase 03.
- The owner's phone (model, Android version) is not known yet: asked in phase 00's report. Since 00; the owner.
- The debug APK is 103 MB (arm64 only): it packs all the shipped art `sync_art.py` copies (98 MB, 40 MB of it music)
  although the hello screen shows one sheet. Expected (every later phase uses the art); phase 17 looks at the release
  builds' size. Since 00; phase 17.

## Deviations from the TypeScript game

None yet (phase 00 ports no game code). Each: what differs, why, the phase, whether the owner agreed, the `DECISIONS.md` entry.

## TS changes since the port began

None yet. Each: a commit that changed the TS game or its art on `godot-port` (an art delivery, a merge from another
branch), the TS files it changed whose ports were brought in line (`phases/COMMON.md`, "Start", step 6), and whether
`npm run godot:dump`, `godot:bake` and `godot:prepare` were run after it.

## The owner's answers

The open questions of `README.md`, section 11, and anything a session asked: the question, the answer, the date.
Until answered, the defaults of section 11 hold.

- The cloud environment `supervillained-vg1-mod1` (SETUP.md, section 3): approved on 2026-12-15 (phase 00).
- Section 11, questions 1 to 8: not answered yet; the defaults hold.

## Session log

| Date | Phase | Result | Commits |
|---|---|---|---|
| 2026-12-15 | 00 | done in one session: `godot-port` created from `4caf442`; Godot 4.8 toolchain (`scripts/godot/setup.sh`, 1 min 42 s on a fresh container); `godot/` project, runner and settings test (9 tests); art sync (236 files, 98 MB, the animated WebP marked Skip); the port key; presets "Web" and "Android"; `godot:setup/prepare/test/web/apk/release/verify`; the hello screen (upright and sideways shots, byte-identical on repeat); web export loaded in Chromium with no errors; debug APK signed by the port key; the kit's `BRANCH` = `godot-port`; the environment `supervillained-vg1-mod1` approved. An independent review (three reviewers, three verifiers) found 8 points: the gate's names for the edition and tools-data checks, the parse list (deleted and accented files, an empty list), the sync's order (a file turned folder) and its Skip rule's anchoring, an APK signed by another key passing, the hello clock, the adaptive icon; all fixed. `npm test` (1801) and `npm run build` pass; `src/` unchanged | `8679d58`, `4300328`, `5666b9b`, and this ledger |
