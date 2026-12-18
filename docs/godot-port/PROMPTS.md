# The prompts: one per session

> **The port is done** (phase 18, the switch-over): Godot is the game. The prompts below are kept as the record of the
> port; the only one used now is "Art delivery (after the switch-over)", at the end of this file.

Paste-ready prompts for the Claude Code cloud sessions that port SUPERVILLAINED to Godot, in order. The plan is
`README.md`; where the port stands is `STATUS.md`.

## How to use them

0. **Before the first prompt**, this folder (`docs/godot-port/`) must be on GitHub on the branch
   `claude/gifted-lovelace-ftvgq0`; the session that wrote the plan pushes it. Phase 00 stops if it is missing.
1. **One new session per prompt, in order, one at a time.** Start a new Claude Code session on this repository, paste
   the prompt of the next phase as it is, and let it run. Never run two port sessions at once, nor an art import while a
   port session runs: both push to `godot-port`. `STATUS.md` (on GitHub, branch `godot-port`) always names the next prompt.
2. **The environment.** Phase 00 proposes a cloud environment named `supervillained-vg1-mod1` that installs Godot and
   the Android tools when a session starts; approve its card once (phase 17 may ask you to approve a newer script). From
   then on, when the app asks which environment a new session should use, pick that one. If you declined it, nothing
   breaks: each session installs the tools itself (2 to 3 minutes).
3. **Two sessions for some phases.** Phases 02, 03, 05, 07, 08 and 11 usually take two sessions: the first stops at a
   checkpoint and asks you to paste the same prompt again. That is expected.
4. **When a session ends** it sends you an APK and a short report. Install the APK on your phone: during the port the
   Godot apps are separate ("SV GODOT", and "SV GZ GODOT" for the Green Zone edition), next to the current game, and every
   one is signed with the same key, so each installs over the last. If Android still refuses an update, uninstall the
   Godot test app first (only its test progress is lost) and tell the next session. Try what the report lists. To pass on
   what you noticed, add a line at the end of the next prompt: `Owner's remarks: ...`; the session writes it into
   `STATUS.md` and deals with it.
5. **If a session says "paste this same prompt again"**, do so in a new session: it continues where `STATUS.md` says the
   last one stopped.
6. **If a session stops without a report, or something looks broken**, paste the same prompt again in a new session; if
   that session says the branch is broken, use the **Repair** prompt below, then the phase prompt again.
7. **Art deliveries go on during the port.** The kit now names the branch `godot-port` for the zips. To import one, use
   the **Art delivery** prompt below (with `NN` changed to the zip's number), between port sessions. If you uploaded the
   zip to another branch, the session finds it there.
8. **Phase 18 only when you are happy** with the Godot game on your phone (the APKs of phase 17). It makes Godot the
   game, gives the apps their real names and retires the TypeScript version (kept under the tag `web-ts-final`). From
   then on use the "Art delivery (after the switch-over)" prompt.
9. **Optional, once:** on GitHub, Settings > General > Default branch, choose `godot-port`. New sessions then start on it
   directly, and the Pages and iOS workflows can run from it. Not needed for the port itself: every prompt fetches
   `godot-port`.

## What each APK is for

| After phase | What you get | What to look at |
|---|---|---|
| 00 | a hello screen | it installs, full screen, Back closes it |
| 02 | a DEBUG menu with OPTIONS and CONTROLS | taps, keys, sideways, Back |
| 03 | the sprite viewer and every sound | characters, directions, art banks, sounds |
| 04 | every stage to walk on | the joystick, running, the camera, curved world |
| 05 | the Green Zone walk | the whole walk: eat, pee, poop, bark, the attack, the ambush |
| 06 | the Green Zone test edition (its own app) and the full game's title | everything the current test edition does |
| 07 | the story's dialogue, choices and cards (a test scene) | reading, tapping, choosing |
| 08 | level 1's scenes (DEBUG > PLAY SCENE) | 1.1 to 1.5 |
| 09 | NEW GAME through level 1, COUCH, GLOSSARY | the game's flow and saving |
| 10 | levels 1 to 3 | fights, errands, Venice, the band's page |
| 11 | levels 1 to 4 | the parade, the skiff, the rowing |
| 12 | levels 1 to 6 | the ladders, the letter, the rumour |
| 13 | levels 1 to 7 | Constantinople: smoothness in the busy streets |
| 14 | the whole game | both endings, the difficulties |
| 17 | release builds of both apps | the phone checklist; the iOS build, run by hand on GitHub from `godot-port` |
| 18 | the final apps with their real names | uninstall the old apps first (they were signed with another key; their saves are lost either way), then install these |

The DEBUG menu (test builds only): before phase 06 the app opens on it; from phase 06 on, hold a finger on the title's
logo for two seconds.

## The prompts

### Phase 00: Bootstrap

```text
Phase 00 of the SUPERVILLAINED port to Godot: bootstrap.

You have my explicit permission to create the branch `godot-port` and push to it, as well as to the working branch you
were given.

1. Run `git fetch origin claude/gifted-lovelace-ftvgq0`, then
   `git ls-remote --exit-code --heads origin godot-port && git fetch origin godot-port` (godot-port may not exist
   yet). If `origin/godot-port` exists, start your working branch from it (this phase is being retried); otherwise
   start it from `origin/claude/gifted-lovelace-ftvgq0`
   (`git checkout -B <your working branch> origin/claude/gifted-lovelace-ftvgq0`). Do not start from the default
   branch: it is behind.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` of that branch (it replaces the copy loaded
   when this session started); then `README.md`, `SETUP.md`, `phases/COMMON.md` and `phases/00-bootstrap.md` in
   `docs/godot-port/`. Then do phase 00 as they say: the Godot toolchain, the `godot/` project, the test runner, the
   art copy, the signing key, the export presets and commands, the hello screen, the first APK.
3. Propose the cloud environment as SETUP.md, section 3, says; I will approve or decline the card.
4. Do not change the TypeScript game in `src/`.
5. Run every acceptance check of the phase file. Update STATUS.md and FILES.md, commit, and push to godot-port first,
   then to your branch (`git push origin HEAD:refs/heads/godot-port`, then `git push origin HEAD`; never force).
6. If you run out of room: commit and push what passes, write in STATUS.md where you stopped, and tell me to paste
   this prompt again.
7. Send me the APK and the screenshot with SendUserFile, and a short report: what to try on my phone, what to choose
   when the next session asks for an environment, and the next prompt.
```

### Phase 01: Foundations

```text
Phase 01 of the SUPERVILLAINED port to Godot: Foundations.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`), not from the default branch.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port: it replaces the copy
   loaded when this session started); `docs/godot-port/README.md`; `godot/CLAUDE.md`;
   `docs/godot-port/phases/COMMON.md`; `docs/godot-port/phases/01-foundations.md`. Then do phase 01 as they say,
   starting with the tools (`npm install`, `npm run godot:setup`, `npm run godot:prepare`) and the health check
   (`npm run godot:verify`).
3. If STATUS.md says this phase stopped part way, continue from the step it names. If the previous phase is not done,
   finish that one first.
4. Port the TypeScript exactly: behaviour first. Do not change gameplay, story, tuning, maps or art, and do not edit
   `src/`; anything worth improving goes into docs/BACKLOG.md.
5. Run every acceptance check of the phase file. Commit after each step that passes; never push a failing check.
6. At the end update STATUS.md, FILES.md and the other documents the phase file names, commit, and push the same
   commits to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`).
   If godot-port refuses, merge `origin/godot-port` as COMMON.md says; never rebase pushed commits, never force.
7. If you run out of room before the end: commit and push what passes, write in STATUS.md exactly where you stopped,
   and tell me to paste this same prompt into a new session.
8. Send me what the phase file lists with SendUserFile (the APK, the screenshots) and a short report in plain words:
   what was done, what to try on my phone, what is open, and the next prompt.

This phase has no APK: it builds the fixtures from the TypeScript, the generated config, the JavaScript number rules
(JS's exact ones ported; sin, exp and the like from Godot's own maths, compared within a tolerance, never ported) and
the trace tools that every later phase relies on. One session should do it. If you run short, stop after step B
(commit, push, STATUS.md) and tell me to paste this same prompt again.
```

### Phase 02: Runtime core

```text
Phase 02 of the SUPERVILLAINED port to Godot: Runtime core.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`), not from the default branch.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port: it replaces the copy
   loaded when this session started); `docs/godot-port/README.md`; `godot/CLAUDE.md`;
   `docs/godot-port/phases/COMMON.md`; `docs/godot-port/phases/02-runtime-core.md`. Then do phase 02 as they say,
   starting with the tools (`npm install`, `npm run godot:setup`, `npm run godot:prepare`) and the health check
   (`npm run godot:verify`).
3. If STATUS.md says this phase stopped part way, continue from the step it names. If the previous phase is not done,
   finish that one first.
4. Port the TypeScript exactly: behaviour first. Do not change gameplay, story, tuning, maps or art, and do not edit
   `src/`; anything worth improving goes into docs/BACKLOG.md.
5. Run every acceptance check of the phase file. Commit after each step that passes; never push a failing check.
6. At the end update STATUS.md, FILES.md and the other documents the phase file names, commit, and push the same
   commits to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`).
   If godot-port refuses, merge `origin/godot-port` as COMMON.md says; never rebase pushed commits, never force.
7. If you run out of room before the end: commit and push what passes, write in STATUS.md exactly where you stopped,
   and tell me to paste this same prompt into a new session.
8. Send me what the phase file lists with SendUserFile (the APK, the screenshots) and a short report in plain words:
   what was done, what to try on my phone, what is open, and the next prompt.

The APK of this phase opens on a DEBUG menu with OPTIONS and CONTROLS working. This phase usually takes two sessions.
If you run short, stop at the checkpoint the phase file names (commit, push, STATUS.md) and tell me to paste this same
prompt again.
```

### Phase 03: Assets and audio

```text
Phase 03 of the SUPERVILLAINED port to Godot: Assets and audio.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`), not from the default branch.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port: it replaces the copy
   loaded when this session started); `docs/godot-port/README.md`; `godot/CLAUDE.md`;
   `docs/godot-port/phases/COMMON.md`; `docs/godot-port/phases/03-assets-audio.md`. Then do phase 03 as they say,
   starting with the tools (`npm install`, `npm run godot:setup`, `npm run godot:prepare`) and the health check
   (`npm run godot:verify`).
3. If STATUS.md says this phase stopped part way, continue from the step it names. If the previous phase is not done,
   finish that one first.
4. Port the TypeScript exactly: behaviour first. Do not change gameplay, story, tuning, maps or art, and do not edit
   `src/`; anything worth improving goes into docs/BACKLOG.md.
5. Run every acceptance check of the phase file. Commit after each step that passes; never push a failing check.
6. At the end update STATUS.md, FILES.md and the other documents the phase file names, commit, and push the same
   commits to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`).
   If godot-port refuses, merge `origin/godot-port` as COMMON.md says; never rebase pushed commits, never force.
7. If you run out of room before the end: commit and push what passes, write in STATUS.md exactly where you stopped,
   and tell me to paste this same prompt into a new session.
8. Send me what the phase file lists with SendUserFile (the APK, the screenshots) and a short report in plain words:
   what was done, what to try on my phone, what is open, and the next prompt.

The APK of this phase shows every character in the sprite viewer and plays every sound. This phase usually takes two
sessions. If you run short, stop at the checkpoint the phase file names (commit, push, STATUS.md) and tell me to paste
this same prompt again.
```

### Phase 04: World

```text
Phase 04 of the SUPERVILLAINED port to Godot: World.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`), not from the default branch.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port: it replaces the copy
   loaded when this session started); `docs/godot-port/README.md`; `godot/CLAUDE.md`;
   `docs/godot-port/phases/COMMON.md`; `docs/godot-port/phases/04-world.md`. Then do phase 04 as they say, starting
   with the tools (`npm install`, `npm run godot:setup`, `npm run godot:prepare`) and the health check
   (`npm run godot:verify`).
3. If STATUS.md says this phase stopped part way, continue from the step it names. If the previous phase is not done,
   finish that one first.
4. Port the TypeScript exactly: behaviour first. Do not change gameplay, story, tuning, maps or art, and do not edit
   `src/`; anything worth improving goes into docs/BACKLOG.md.
5. Run every acceptance check of the phase file. Commit after each step that passes; never push a failing check.
6. At the end update STATUS.md, FILES.md and the other documents the phase file names, commit, and push the same
   commits to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`).
   If godot-port refuses, merge `origin/godot-port` as COMMON.md says; never rebase pushed commits, never force.
7. If you run out of room before the end: commit and push what passes, write in STATUS.md exactly where you stopped,
   and tell me to paste this same prompt into a new session.
8. Send me what the phase file lists with SendUserFile (the APK, the screenshots) and a short report in plain words:
   what was done, what to try on my phone, what is open, and the next prompt.

The APK of this phase lets me walk Zampanò on every stage. Measure the speed on the big city as the phase file says.
```

### Phase 05: Green Zone play

```text
Phase 05 of the SUPERVILLAINED port to Godot: Green Zone play.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`), not from the default branch.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port: it replaces the copy
   loaded when this session started); `docs/godot-port/README.md`; `godot/CLAUDE.md`;
   `docs/godot-port/phases/COMMON.md`; `docs/godot-port/phases/05-green-zone-play.md`. Then do phase 05 as they say,
   starting with the tools (`npm install`, `npm run godot:setup`, `npm run godot:prepare`) and the health check
   (`npm run godot:verify`).
3. If STATUS.md says this phase stopped part way, continue from the step it names. If the previous phase is not done,
   finish that one first.
4. Port the TypeScript exactly: behaviour first. Do not change gameplay, story, tuning, maps or art, and do not edit
   `src/`; anything worth improving goes into docs/BACKLOG.md.
5. Run every acceptance check of the phase file. Commit after each step that passes; never push a failing check.
6. At the end update STATUS.md, FILES.md and the other documents the phase file names, commit, and push the same
   commits to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`).
   If godot-port refuses, merge `origin/godot-port` as COMMON.md says; never rebase pushed commits, never force.
7. If you run out of room before the end: commit and push what passes, write in STATUS.md exactly where you stopped,
   and tell me to paste this same prompt into a new session.
8. Send me what the phase file lists with SendUserFile (the APK, the screenshots) and a short report in plain words:
   what was done, what to try on my phone, what is open, and the next prompt.

The APK of this phase plays the Green Zone walk. This phase usually takes two sessions. If you run short, stop at the
checkpoint the phase file names (commit, push, STATUS.md) and tell me to paste this same prompt again.
```

### Phase 06: Green Zone edition

```text
Phase 06 of the SUPERVILLAINED port to Godot: Green Zone edition.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`), not from the default branch.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port: it replaces the copy
   loaded when this session started); `docs/godot-port/README.md`; `godot/CLAUDE.md`;
   `docs/godot-port/phases/COMMON.md`; `docs/godot-port/phases/06-green-zone-edition.md`. Then do phase 06 as they
   say, starting with the tools (`npm install`, `npm run godot:setup`, `npm run godot:prepare`) and the health check
   (`npm run godot:verify`).
3. If STATUS.md says this phase stopped part way, continue from the step it names. If the previous phase is not done,
   finish that one first.
4. Port the TypeScript exactly: behaviour first. Do not change gameplay, story, tuning, maps or art, and do not edit
   `src/`; anything worth improving goes into docs/BACKLOG.md.
5. Run every acceptance check of the phase file. Commit after each step that passes; never push a failing check.
6. At the end update STATUS.md, FILES.md and the other documents the phase file names, commit, and push the same
   commits to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`).
   If godot-port refuses, merge `origin/godot-port` as COMMON.md says; never rebase pushed commits, never force.
7. If you run out of room before the end: commit and push what passes, write in STATUS.md exactly where you stopped,
   and tell me to paste this same prompt into a new session.
8. Send me what the phase file lists with SendUserFile (the APK, the screenshots) and a short report in plain words:
   what was done, what to try on my phone, what is open, and the next prompt.

This phase gives me the whole Green Zone test edition as its own app: send both APKs.
```

### Phase 07: Story engine

```text
Phase 07 of the SUPERVILLAINED port to Godot: Story engine.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`), not from the default branch.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port: it replaces the copy
   loaded when this session started); `docs/godot-port/README.md`; `godot/CLAUDE.md`;
   `docs/godot-port/phases/COMMON.md`; `docs/godot-port/phases/07-story-engine.md`. Then do phase 07 as they say,
   starting with the tools (`npm install`, `npm run godot:setup`, `npm run godot:prepare`) and the health check
   (`npm run godot:verify`).
3. If STATUS.md says this phase stopped part way, continue from the step it names. If the previous phase is not done,
   finish that one first.
4. Port the TypeScript exactly: behaviour first. Do not change gameplay, story, tuning, maps or art, and do not edit
   `src/`; anything worth improving goes into docs/BACKLOG.md.
5. Run every acceptance check of the phase file. Commit after each step that passes; never push a failing check.
6. At the end update STATUS.md, FILES.md and the other documents the phase file names, commit, and push the same
   commits to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`).
   If godot-port refuses, merge `origin/godot-port` as COMMON.md says; never rebase pushed commits, never force.
7. If you run out of room before the end: commit and push what passes, write in STATUS.md exactly where you stopped,
   and tell me to paste this same prompt into a new session.
8. Send me what the phase file lists with SendUserFile (the APK, the screenshots) and a short report in plain words:
   what was done, what to try on my phone, what is open, and the next prompt.

The APK of this phase shows the story's dialogue, choices and cards. This phase usually takes two sessions. If you run
short, stop at the checkpoint the phase file names (commit, push, STATUS.md) and tell me to paste this same prompt
again.
```

### Phase 08: Walks and level 1

```text
Phase 08 of the SUPERVILLAINED port to Godot: Walks and level 1.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`), not from the default branch.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port: it replaces the copy
   loaded when this session started); `docs/godot-port/README.md`; `godot/CLAUDE.md`;
   `docs/godot-port/phases/COMMON.md`; `docs/godot-port/phases/08-walks-level-1.md`. Then do phase 08 as they say,
   starting with the tools (`npm install`, `npm run godot:setup`, `npm run godot:prepare`) and the health check
   (`npm run godot:verify`).
3. If STATUS.md says this phase stopped part way, continue from the step it names. If the previous phase is not done,
   finish that one first.
4. Port the TypeScript exactly: behaviour first. Do not change gameplay, story, tuning, maps or art, and do not edit
   `src/`; anything worth improving goes into docs/BACKLOG.md.
5. Run every acceptance check of the phase file. Commit after each step that passes; never push a failing check.
6. At the end update STATUS.md, FILES.md and the other documents the phase file names, commit, and push the same
   commits to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`).
   If godot-port refuses, merge `origin/godot-port` as COMMON.md says; never rebase pushed commits, never force.
7. If you run out of room before the end: commit and push what passes, write in STATUS.md exactly where you stopped,
   and tell me to paste this same prompt into a new session.
8. Send me what the phase file lists with SendUserFile (the APK, the screenshots) and a short report in plain words:
   what was done, what to try on my phone, what is open, and the next prompt.

Level 1 must match the TypeScript step by step, within the tolerance of README section 6 (npm run godot:trace). Record
only a sub-level held back by float noise at a boundary (README section 6 says how); any other difference is a bug of
the port, to fix in this phase. This phase usually takes two sessions. If you run short, stop at the checkpoint the phase
file names (commit, push, STATUS.md) and tell me to paste this same prompt again.
```

### Phase 09: Story flow and screens

```text
Phase 09 of the SUPERVILLAINED port to Godot: Story flow and screens.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`), not from the default branch.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port: it replaces the copy
   loaded when this session started); `docs/godot-port/README.md`; `godot/CLAUDE.md`;
   `docs/godot-port/phases/COMMON.md`; `docs/godot-port/phases/09-story-flow.md`. Then do phase 09 as they say,
   starting with the tools (`npm install`, `npm run godot:setup`, `npm run godot:prepare`) and the health check
   (`npm run godot:verify`).
3. If STATUS.md says this phase stopped part way, continue from the step it names. If the previous phase is not done,
   finish that one first.
4. Port the TypeScript exactly: behaviour first. Do not change gameplay, story, tuning, maps or art, and do not edit
   `src/`; anything worth improving goes into docs/BACKLOG.md.
5. Run every acceptance check of the phase file. Commit after each step that passes; never push a failing check.
6. At the end update STATUS.md, FILES.md and the other documents the phase file names, commit, and push the same
   commits to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`).
   If godot-port refuses, merge `origin/godot-port` as COMMON.md says; never rebase pushed commits, never force.
7. If you run out of room before the end: commit and push what passes, write in STATUS.md exactly where you stopped,
   and tell me to paste this same prompt into a new session.
8. Send me what the phase file lists with SendUserFile (the APK, the screenshots) and a short report in plain words:
   what was done, what to try on my phone, what is open, and the next prompt.

After this phase I can play from NEW GAME through level 1; the Godot playtest starts here.
```

### Phase 10: Fights, the band, levels 2 and 3 (Venice)

```text
Phase 10 of the SUPERVILLAINED port to Godot: Fights, the band, levels 2 and 3 (Venice).

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`), not from the default branch.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port: it replaces the copy
   loaded when this session started); `docs/godot-port/README.md`; `godot/CLAUDE.md`;
   `docs/godot-port/phases/COMMON.md`; `docs/godot-port/phases/10-fights-band-levels-2-3.md`. Then do phase 10 as they
   say, starting with the tools (`npm install`, `npm run godot:setup`, `npm run godot:prepare`) and the health check
   (`npm run godot:verify`).
3. If STATUS.md says this phase stopped part way, continue from the step it names. If the previous phase is not done,
   finish that one first.
4. Port the TypeScript exactly: behaviour first. Do not change gameplay, story, tuning, maps or art, and do not edit
   `src/`; anything worth improving goes into docs/BACKLOG.md.
5. Run every acceptance check of the phase file. Commit after each step that passes; never push a failing check.
6. At the end update STATUS.md, FILES.md and the other documents the phase file names, commit, and push the same
   commits to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`).
   If godot-port refuses, merge `origin/godot-port` as COMMON.md says; never rebase pushed commits, never force.
7. If you run out of room before the end: commit and push what passes, write in STATUS.md exactly where you stopped,
   and tell me to paste this same prompt into a new session.
8. Send me what the phase file lists with SendUserFile (the APK, the screenshots) and a short report in plain words:
   what was done, what to try on my phone, what is open, and the next prompt.

Level 3 is Venice with its delivered drawings: send me its screens next to the TypeScript ones.
```

### Phase 11: Mini-games I and level 4

```text
Phase 11 of the SUPERVILLAINED port to Godot: Mini-games I and level 4.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`), not from the default branch.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port: it replaces the copy
   loaded when this session started); `docs/godot-port/README.md`; `godot/CLAUDE.md`;
   `docs/godot-port/phases/COMMON.md`; `docs/godot-port/phases/11-minigames-level-4.md`. Then do phase 11 as they say,
   starting with the tools (`npm install`, `npm run godot:setup`, `npm run godot:prepare`) and the health check
   (`npm run godot:verify`).
3. If STATUS.md says this phase stopped part way, continue from the step it names. If the previous phase is not done,
   finish that one first.
4. Port the TypeScript exactly: behaviour first. Do not change gameplay, story, tuning, maps or art, and do not edit
   `src/`; anything worth improving goes into docs/BACKLOG.md.
5. Run every acceptance check of the phase file. Commit after each step that passes; never push a failing check.
6. At the end update STATUS.md, FILES.md and the other documents the phase file names, commit, and push the same
   commits to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`).
   If godot-port refuses, merge `origin/godot-port` as COMMON.md says; never rebase pushed commits, never force.
7. If you run out of room before the end: commit and push what passes, write in STATUS.md exactly where you stopped,
   and tell me to paste this same prompt into a new session.
8. Send me what the phase file lists with SendUserFile (the APK, the screenshots) and a short report in plain words:
   what was done, what to try on my phone, what is open, and the next prompt.

Measure the beat games' timing as the phase file says and tell me what to listen for. This phase usually takes two
sessions. If you run short, stop at the checkpoint the phase file names (commit, push, STATUS.md) and tell me to paste
this same prompt again.
```

### Phase 12: Word games, the bridge, levels 5 and 6

```text
Phase 12 of the SUPERVILLAINED port to Godot: Word games, the bridge, levels 5 and 6.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`), not from the default branch.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port: it replaces the copy
   loaded when this session started); `docs/godot-port/README.md`; `godot/CLAUDE.md`;
   `docs/godot-port/phases/COMMON.md`; `docs/godot-port/phases/12-word-games-bridge-levels-5-6.md`. Then do phase 12
   as they say, starting with the tools (`npm install`, `npm run godot:setup`, `npm run godot:prepare`) and the health
   check (`npm run godot:verify`).
3. If STATUS.md says this phase stopped part way, continue from the step it names. If the previous phase is not done,
   finish that one first.
4. Port the TypeScript exactly: behaviour first. Do not change gameplay, story, tuning, maps or art, and do not edit
   `src/`; anything worth improving goes into docs/BACKLOG.md.
5. Run every acceptance check of the phase file. Commit after each step that passes; never push a failing check.
6. At the end update STATUS.md, FILES.md and the other documents the phase file names, commit, and push the same
   commits to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`).
   If godot-port refuses, merge `origin/godot-port` as COMMON.md says; never rebase pushed commits, never force.
7. If you run out of room before the end: commit and push what passes, write in STATUS.md exactly where you stopped,
   and tell me to paste this same prompt into a new session.
8. Send me what the phase file lists with SendUserFile (the APK, the screenshots) and a short report in plain words:
   what was done, what to try on my phone, what is open, and the next prompt.
```

### Phase 13: Level 7, Constantinople

```text
Phase 13 of the SUPERVILLAINED port to Godot: Level 7, Constantinople.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`), not from the default branch.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port: it replaces the copy
   loaded when this session started); `docs/godot-port/README.md`; `godot/CLAUDE.md`;
   `docs/godot-port/phases/COMMON.md`; `docs/godot-port/phases/13-level-7.md`. Then do phase 13 as they say, starting
   with the tools (`npm install`, `npm run godot:setup`, `npm run godot:prepare`) and the health check
   (`npm run godot:verify`).
3. If STATUS.md says this phase stopped part way, continue from the step it names. If the previous phase is not done,
   finish that one first.
4. Port the TypeScript exactly: behaviour first. Do not change gameplay, story, tuning, maps or art, and do not edit
   `src/`; anything worth improving goes into docs/BACKLOG.md.
5. Run every acceptance check of the phase file. Commit after each step that passes; never push a failing check.
6. At the end update STATUS.md, FILES.md and the other documents the phase file names, commit, and push the same
   commits to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`).
   If godot-port refuses, merge `origin/godot-port` as COMMON.md says; never rebase pushed commits, never force.
7. If you run out of room before the end: commit and push what passes, write in STATUS.md exactly where you stopped,
   and tell me to paste this same prompt into a new session.
8. Send me what the phase file lists with SendUserFile (the APK, the screenshots) and a short report in plain words:
   what was done, what to try on my phone, what is open, and the next prompt.

The big city must run smoothly on my phone: measure before and after, and send me an APK early if it was slow.
```

### Phase 14: Level 8 and the whole campaign

```text
Phase 14 of the SUPERVILLAINED port to Godot: Level 8 and the whole campaign.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`), not from the default branch.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port: it replaces the copy
   loaded when this session started); `docs/godot-port/README.md`; `godot/CLAUDE.md`;
   `docs/godot-port/phases/COMMON.md`; `docs/godot-port/phases/14-level-8-campaign.md`. Then do phase 14 as they say,
   starting with the tools (`npm install`, `npm run godot:setup`, `npm run godot:prepare`) and the health check
   (`npm run godot:verify`).
3. If STATUS.md says this phase stopped part way, continue from the step it names. If the previous phase is not done,
   finish that one first.
4. Port the TypeScript exactly: behaviour first. Do not change gameplay, story, tuning, maps or art, and do not edit
   `src/`; anything worth improving goes into docs/BACKLOG.md.
5. Run every acceptance check of the phase file. Commit after each step that passes; never push a failing check.
6. At the end update STATUS.md, FILES.md and the other documents the phase file names, commit, and push the same
   commits to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`).
   If godot-port refuses, merge `origin/godot-port` as COMMON.md says; never rebase pushed commits, never force.
7. If you run out of room before the end: commit and push what passes, write in STATUS.md exactly where you stopped,
   and tell me to paste this same prompt into a new session.
8. Send me what the phase file lists with SendUserFile (the APK, the screenshots) and a short report in plain words:
   what was done, what to try on my phone, what is open, and the next prompt.

The whole-campaign playtests take a long time: run them in the background and keep working while they run.
```

### Phase 15: Locks and screens

```text
Phase 15 of the SUPERVILLAINED port to Godot: Locks and screens.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`), not from the default branch.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port: it replaces the copy
   loaded when this session started); `docs/godot-port/README.md`; `godot/CLAUDE.md`;
   `docs/godot-port/phases/COMMON.md`; `docs/godot-port/phases/15-locks-screens.md`. Then do phase 15 as they say,
   starting with the tools (`npm install`, `npm run godot:setup`, `npm run godot:prepare`) and the health check
   (`npm run godot:verify`).
3. If STATUS.md says this phase stopped part way, continue from the step it names. If the previous phase is not done,
   finish that one first.
4. Port the TypeScript exactly: behaviour first. Do not change gameplay, story, tuning, maps or art, and do not edit
   `src/`; anything worth improving goes into docs/BACKLOG.md.
5. Run every acceptance check of the phase file. Commit after each step that passes; never push a failing check.
6. At the end update STATUS.md, FILES.md and the other documents the phase file names, commit, and push the same
   commits to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`).
   If godot-port refuses, merge `origin/godot-port` as COMMON.md says; never rebase pushed commits, never force.
7. If you run out of room before the end: commit and push what passes, write in STATUS.md exactly where you stopped,
   and tell me to paste this same prompt into a new session.
8. Send me what the phase file lists with SendUserFile (the APK, the screenshots) and a short report in plain words:
   what was done, what to try on my phone, what is open, and the next prompt.

Send me the side-by-side sheets of every screen; I will tell a later session which ones look wrong.
```

### Phase 16: Tools on Godot data

```text
Phase 16 of the SUPERVILLAINED port to Godot: Tools on Godot data.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`), not from the default branch.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port: it replaces the copy
   loaded when this session started); `docs/godot-port/README.md`; `godot/CLAUDE.md`;
   `docs/godot-port/phases/COMMON.md`; `docs/godot-port/phases/16-tools.md`. Then do phase 16 as they say, starting
   with the tools (`npm install`, `npm run godot:setup`, `npm run godot:prepare`) and the health check
   (`npm run godot:verify`).
3. If STATUS.md says this phase stopped part way, continue from the step it names. If the previous phase is not done,
   finish that one first.
4. Port the TypeScript exactly: behaviour first. Do not change gameplay, story, tuning, maps or art, and do not edit
   `src/`; anything worth improving goes into docs/BACKLOG.md.
5. Run every acceptance check of the phase file. Commit after each step that passes; never push a failing check.
6. At the end update STATUS.md, FILES.md and the other documents the phase file names, commit, and push the same
   commits to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`).
   If godot-port refuses, merge `origin/godot-port` as COMMON.md says; never rebase pushed commits, never force.
7. If you run out of room before the end: commit and push what passes, write in STATUS.md exactly where you stopped,
   and tell me to paste this same prompt into a new session.
8. Send me what the phase file lists with SendUserFile (the APK, the screenshots) and a short report in plain words:
   what was done, what to try on my phone, what is open, and the next prompt.

My ChatGPT art workflow must stay the same for me. From the end of this phase no tool imports the TypeScript game, and
the old game receives no map or code change (new art still reaches it until the switch-over).
```

### Phase 17: Platforms and release

```text
Phase 17 of the SUPERVILLAINED port to Godot: Platforms and release.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`), not from the default branch.
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port: it replaces the copy
   loaded when this session started); `docs/godot-port/README.md`; `godot/CLAUDE.md`;
   `docs/godot-port/phases/COMMON.md`; `docs/godot-port/phases/17-platforms-release.md`. Then do phase 17 as they say,
   starting with the tools (`npm install`, `npm run godot:setup`, `npm run godot:prepare`) and the health check
   (`npm run godot:verify`).
3. If STATUS.md says this phase stopped part way, continue from the step it names. If the previous phase is not done,
   finish that one first.
4. Port the TypeScript exactly: behaviour first. Do not change gameplay, story, tuning, maps or art, and do not edit
   `src/`; anything worth improving goes into docs/BACKLOG.md.
5. Run every acceptance check of the phase file. Commit after each step that passes; never push a failing check.
6. At the end update STATUS.md, FILES.md and the other documents the phase file names, commit, and push the same
   commits to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`).
   If godot-port refuses, merge `origin/godot-port` as COMMON.md says; never rebase pushed commits, never force.
7. If you run out of room before the end: commit and push what passes, write in STATUS.md exactly where you stopped,
   and tell me to paste this same prompt into a new session.
8. Send me what the phase file lists with SendUserFile (the APK, the screenshots) and a short report in plain words:
   what was done, what to try on my phone, what is open, and the next prompt.

You cannot read GitHub Actions results from the session: ask me to run the iOS build by hand from godot-port and tell
you how it went.
```

### Phase 18: Switch-over

```text
Phase 18 of the SUPERVILLAINED port to Godot: the switch-over. This is my go: Godot becomes the game.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given,
and to create and push the tag `web-ts-final`.

1. Run `git fetch origin godot-port` and start your working branch from it
   (`git checkout -B <your working branch> origin/godot-port`).
2. Read, in this order: `docs/godot-port/STATUS.md`; the root `CLAUDE.md` (the one on godot-port);
   `docs/godot-port/README.md`; `godot/CLAUDE.md`; `docs/godot-port/phases/COMMON.md`;
   `docs/godot-port/phases/18-switch-over.md`. Then do the phase as they say: check the ground first and stop if
   anything is blocking; tag the TypeScript game; move the art into `godot/art/`; remove the TypeScript game; give the
   apps their real names and ids; rename the commands; rewrite CLAUDE.md and the documents; switch the web page's
   workflow.
3. Run every acceptance check of the phase file and all the checks again at the end.
4. Commit in steps, and push the same commits to godot-port first, then to your branch
   (`git push origin HEAD:godot-port`, then `git push origin HEAD`; never force, never rebase pushed commits).
5. If you run out of room: commit and push what passes, write in STATUS.md where you stopped, and tell me to paste
   this prompt again.
6. Send me the release APKs with SendUserFile and tell me plainly what happens to the old apps and their saves, and
   the optional GitHub steps (default branch, the Pages run).
```

## Other prompts

### Repair (something is broken)

```text
Repair the SUPERVILLAINED port to Godot.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

Run `git fetch origin godot-port` and start your working branch from it
(`git checkout -B <your working branch> origin/godot-port`). Read `docs/godot-port/STATUS.md`, the root `CLAUDE.md`
(the one on godot-port), `docs/godot-port/README.md`, `godot/CLAUDE.md` and `docs/godot-port/phases/COMMON.md`. Run
`npm install`, `npm run godot:setup`, `npm run godot:prepare` and `npm run godot:verify`. If something fails, find the
commit that broke it (`git log`, `git bisect` with the failing check) and fix it, or undo that commit with
`git revert` (never reset, rebase or force-push godot-port). Make sure STATUS.md tells the truth: the current phase,
the last step that passed, where the last session stopped. Write what broke and what you did in STATUS.md, commit,
push to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then `git push origin HEAD`), and
tell me which prompt to paste next.
```

### Art delivery (during the port; change NN)

```text
Import the art delivery zips/Venice_Art_NN.zip during the Godot port.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.
No port session is running now.

1. Run `git fetch origin` and start your working branch from `origin/godot-port`. If the zip is not there, find it on
   any branch (`git log --all --oneline -- zips/Venice_Art_NN.zip`) and bring that commit over (`git cherry-pick` or a
   merge).
2. Read `docs/godot-port/STATUS.md`, the root `CLAUDE.md` (the one on godot-port) and
   `docs/godot-port/phases/COMMON.md`. Run `npm install` and `npm run godot:setup`.
3. Import the delivery as `docs/art-brief/level3/README.md` and the root CLAUDE.md say (dry run, read IMPORT.md, then
   the real import and its checks).
4. Then, from phase 16 on (STATUS.md says which phases are done): `npm run godot:tools-data` (the Green Zone edition's
   cut manifests follow the banks' manifests the import changed), `python3 -I scripts/godot/edition_filter.py` (its
   export filter follows the files) and `npm run godot:prepare`; before phase 16, `npm run godot:dump`,
   `npm run godot:bake` and `npm run godot:prepare` (each once its phase has made it). Always `npm run godot:verify`,
   which must pass.
5. Write the delivery under "TS changes" in STATUS.md, commit, push to godot-port first, then to your branch
   (`git push origin HEAD:godot-port`, then `git push origin HEAD`; never force). Send me the import report and the
   screens the README asks for.
```

### Art delivery (after the switch-over; change NN)

```text
Import the art delivery zips/Venice_Art_NN.zip.

You have my explicit permission to push to the branch `godot-port` as well as to the working branch you were given.

1. Run `git fetch origin` and start your working branch from `origin/godot-port`
   (`git checkout -B <your working branch> origin/godot-port`). If the zip is not there, find it on any branch
   (`git log --all --oneline -- zips/Venice_Art_NN.zip`) and bring that commit over (`git cherry-pick` or a merge).
2. Read the root `CLAUDE.md` (the one on godot-port) and `docs/art-brief/level3/README.md`. Run `npm install` and
   `npm run setup`.
3. Import the delivery as that README and CLAUDE.md say: the dry run first
   (`python3 -I scripts/art/import_brief.py zips/Venice_Art_NN.zip --dry-run`), read
   `docs/art-brief/level3/IMPORT.md`, then the real import (the same command without `--dry-run`) and its checks.
4. Then `npm run tools-data` (the Green Zone edition's cut manifests follow the banks' manifests the import changed),
   `python3 -I scripts/godot/edition_filter.py` (its export filter follows the files) and `npm run prepare` (Godot
   imports the new art and writes its `.import` files). Commit the art with its new `.import` files. `npm run verify`
   must pass.
5. `npm run screens -- environments --art=new`, and look at the PNGs in `docs/screens/environments/`.
6. Commit, push to godot-port first, then to your branch (`git push origin HEAD:godot-port`, then
   `git push origin HEAD`; never force). Send me the import report and the screens the README asks for.
```
