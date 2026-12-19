# Human timing comparisons (prepared; QA.md "Success" and "What to measure")

**No human run exists. Every duration and comprehension status is PENDING.** Nothing here is a timing claim.

## Reference build to play and time
- Reference = this exact commit `63faa6f` (the accepted port + the kit; the kit changes no game file). Keep it playable:
  a web build of the untouched tree is made by the last step of the baseline queue into `build/web/` (ignored) and copied to
  `SV-Bowl/Run/reference-web-63faa6f/` (untracked). Serve it with `npm run web:serve -- SV-Bowl/Run/reference-web-63faa6f --port 5201`,
  or run `npm run play` in a worktree of the commit (`git worktree add --detach <dir> 63faa6f`). The revised build is compared against this one,
  same device, same orientation, same `?difficulty=knight`, same entry (NEW GAME -> 1.0 -> 8.4 -> ending).
  Debug arguments for a scene-only comparison: `?story=1.3`, `?story=8.3` (debug entry skips the entry cards: not a like-for-like entry).

## Runs to give (QA.md "What counts as success")
| Run | Instruction to the player | Compare | Count |
|---|---|---|---|
| Ordinary | follow objectives, pick up what is on the way, skip side trips and the optional paw talk, start at NEW GAME incl. 1.0 and the park, same ending | revised vs reference, whole campaign | elapsed (no load/idle/pause/credits), live control, forced reading, taps |
| Direct | ignore optional sweeps, no speedrun exploit; required 1.0 and 8.4 collection still apply | same | same |
| Explore | richer arcs, gear, defend Treats | report only | extra play time reported separately; cannot offset a shorter ordinary/direct run |
| Park (1.0) | New Game, pause while moving, freeze with and without bark, complete, replay | park alone | hunger, cleaning, coins, ambush, warning, exit timings as before; no duplicate purse credit |
| Ending pair | both endings (7.8 call heard / no call) | each | same measures + the title shown |

Counterbalance order (A=reference, B=revised): player 1 A then B, player 2 B then A; record practice effect both ways. Fresh players for the
comprehension questions (STORY.md "How to test the meaning", BOWL.md final image); never explain the title first.

## Forms
- `measurements/human-BASE-63faa6f-{ordinary,direct,explore}.csv`: the kit's blank form, 37 rows (SV-1.0 .. SV-8.4), `build_sha=63faa6f`,
  `duration_status=pending`, `comprehension_status=untested`. Copy per build (`...-REV-<sha>-...`) and route; remove the `SV-` prefix to match game ids.
- `measurements/automated-REF-archived-playtest-first.csv`: the archived `docs/baselines/playtest-first.md` rows (autopilot, skill 0.7, choice first,
  ending knight, seed 1, 400 x 860 upright) mapped onto the same header, **automated only**. Fresh automated CSVs of this session's runs are written next to it
  by `baseline/make_automated.py` (see STATUS.md). Human and automated rows are never mixed.

## What the automated baseline already gives (not human time)
Per level game seconds / walk / mini / action (`docs/baselines/playtest-first.md`): L1 77/36/0/36 (1.0 not autoplayed), L2 282/257/0/257, L3 259/239/0/239,
L4 251/201/36/237, L5 313/264/27/291, L6 282/252/10/263, L7 463/371/39/410, L8 250/219/0/219 (total 36.3 min game time; 150 s action floor per level 2-8
holds; level 1 is exempt because it holds the park). Scene 1.3 = 22 s (16 walk), 8.3 = 8 s (3 walk), 1.5 = 6 s, 1.2 = 29 s. These exclude reading, tapping and loading.
Fresh figures from this session are in `baseline/` (STATUS.md lists them).
