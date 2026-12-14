/**
 * Story smoke test: plays every sub-level script from start to finish, skipping each step after a
 * few frames (`StoryScene.debugSkip`), and fails on any page error (missing marker, unknown actor,
 * bad sprite key...). Then nine groups of checks through the real menus and keys: `progress`
 * (what a scene saves on restart / quit / skip, the Green Zone's SKIP SCENE into 1.1, a version-2
 * save's CONTINUE through the rewritten Level 1 scenes and on), `menus`
 * (double presses during a transition, Escape and the Android Back button on each kind of
 * screen, the MENU button after a resize, the continue / confirm keys, OPTIONS' MUSIC and SOUNDS
 * levels and ART), `keys` (the parade's TRY AGAIN / GO ON, the letter, the rumour and the flying bridge
 * played from the keyboard), `walk`
 * (the Green Zone: Bagnaskiz's band rushing in from off-screen half way, at a big NOW!),
 * `controls` (the joystick and buttons come back after the pause menu, two cut-ins in one walk,
 * the Green Zone's briefing, pause and its CONTROLS) and `trick` (Watson's dirty trick in the 4.3
 * and 6.3 errands: stopped by a bark, a pile left alone, stepped in, cleared by a knockdown and
 * by the walk's end), `toll` (Bagnaskiz's toll in the 6.1 errand) and `band` (the One-Dog Band:
 * each instrument played only beside it, the 4.1 bark where the bell is lowered, the close-up
 * after a walk left at once, the 8.2 radiator, the Book's band page and its funk loop: parts in and
 * out, STOP, Escape, < BACK, a resize, the background, sound off, the save) and `kit` (level 3's
 * pieces of the knight's kit, 3.2's surcoat and 3.4's lance: hidden by their walks and found there).
 *
 *   npm run smoke                 all sub-levels, then the nine groups of checks
 *   npm run smoke -- 7.3 8.1      selected sub-levels
 *   npm run smoke -- progress menus keys walk controls trick toll band kit   only those checks (any of them)
 *   SMOKE_SHOTS=dir npm run smoke one screenshot per sub-level (first walk / mini-game / choice)
 */
import { spawn } from 'node:child_process';
import { mkdirSync } from 'node:fs';
import { chromium } from 'playwright';

const PORT = Number(process.env.SV_PORT ?? 5198); // SV_PORT: run two checks side by side
const SHOTS = process.env.SMOKE_SHOTS ?? '';
const wait = (ms) => new Promise((r) => setTimeout(r, ms));

async function startServer() {
  const proc = spawn(process.execPath, ['node_modules/vite/bin/vite.js', '--port', String(PORT), '--strictPort', '--host', '127.0.0.1'], {
    stdio: ['ignore', 'pipe', 'pipe'],
    detached: true,
  });
  await new Promise((resolve, reject) => {
    const timer = setTimeout(() => reject(new Error('vite did not start')), 30000);
    proc.stdout.on('data', (d) => {
      if (String(d).includes('Local')) {
        clearTimeout(timer);
        resolve();
      }
    });
    proc.on('exit', (code) => reject(new Error(`vite exited ${code}`)));
  });
  return proc;
}

const INTERESTING = new Set(['WalkStep', 'MiniGameStep', 'AskStep']);

/**
 * What a story scene changes is saved only when it ends: RESTART SCENE and QUIT TO TITLE drop
 * the attempt (keeping its play time), SKIP SCENE keeps it; RESTART SCENE and SKIP SCENE ask
 * first, and NO changes nothing. The Green Zone walk's SKIP SCENE completes 1.0 and goes on into
 * 1.1. Played through the pause menus with the keyboard, checked against the real save in
 * localStorage. Returns the number of failures.
 */
async function progressChecks(page) {
  let fails = 0;
  const check = (ok, what) => {
    if (!ok) fails++;
    console.log(`${ok ? 'ok  ' : 'FAIL'} progress: ${what}`);
  };
  const saved = () => page.evaluate(() => JSON.parse(localStorage.getItem('supervillained:story') ?? 'null'));
  const scene = () =>
    page.evaluate(() => {
      const top = window.__sv.top();
      return { name: top.constructor.name, sub: top.sub?.id ?? null, meters: top.state ? { ...top.state.meters } : null, flags: top.state ? { ...top.state.flags } : null };
    });
  /** A choice in the scene (the same call a story choice makes). */
  const choose = () => page.evaluate(() => window.__sv.top().apply({ supervillained: 8, flags: { smokeChoice: true } }));
  /**
   * Opens the pause (Escape), goes down to a row and picks it (Enter). RESTART SCENE, SKIP SCENE
   * and QUIT TO TITLE ask first: `answer` 'yes' goes up to YES (NO is selected first) and picks it,
   * 'no' picks NO. Returns the scene on top once the row was picked (the question, when one is asked).
   */
  const pauseAndPick = async (index, answer = null) => {
    await page.keyboard.press('Escape');
    await wait(300);
    for (let k = 0; k < index; k++) {
      await page.keyboard.press('ArrowDown');
      await wait(60);
    }
    await page.keyboard.press('Enter');
    if (!answer) {
      await wait(1200);
      return null;
    }
    await wait(400);
    const asked = (await scene()).name;
    if (answer === 'yes') {
      await page.keyboard.press('ArrowUp');
      await wait(60);
    }
    await page.keyboard.press('Enter');
    await wait(answer === 'yes' ? 1200 : 300);
    return asked;
  };
  /** The labels of the menu on top (a pause menu), a setting's row without its value ('MUSIC:'). */
  const pauseRows = () => page.evaluate(() => window.__sv.top().menu?.rows.map((r) => r.text.content.map((t) => t.text).join('').replace(/:.*/, ':')) ?? []);
  // The story pause: RESUME, RESTART SCENE, SKIP SCENE, WONDERS BOOK, SOUND, TEXT, CONTROLS, QUIT TO TITLE.
  const PAUSE = { RESTART: 1, SKIP: 2, QUIT: 7 };
  const PAUSE_ROWS = ['RESUME', 'RESTART SCENE', 'SKIP SCENE', 'WONDERS BOOK', 'SOUND:', 'TEXT:', 'CONTROLS', 'QUIT TO TITLE'];
  // The Green Zone's pause while the walk is the story's 1.0.
  const GZ_PAUSE_ROWS = ['RESUME', 'RESTART', 'SKIP SCENE', 'SOUND:', 'MUSIC:', 'SOUNDS:', 'CONTROLS', 'QUIT TO TITLE'];
  const GZ_PAUSE = { SKIP: 2 };

  // A saved campaign with Sentiment to spend; 6.1 fades it on entry.
  await page.evaluate(() => {
    localStorage.clear();
    const story = window.__sv.flow.story;
    story.debugReset();
    story.state.meters.sentiment = 40;
    story.state.completed.push('1.0');
    localStorage.setItem('supervillained:story', JSON.stringify(story.state));
    story.debugPlay('6.1');
  });
  await wait(600);
  const first = await scene();
  await choose();
  await wait(700);
  let s = await saved();
  check(first.name === 'StoryScene' && first.meters.sentiment < 40, `6.1 fades Sentiment on entry (${first.meters?.sentiment})`);
  check(s.meters.supervillained === 10 && !s.flags.smokeChoice, 'nothing the scene changes is saved half way through');
  await page.keyboard.press('Escape');
  await wait(300);
  const rows = await pauseRows();
  await page.keyboard.press('Escape');
  await wait(300);
  check(rows.join(', ') === PAUSE_ROWS.join(', '), `the story pause's rows (${rows.join(', ')})`);

  // RESTART SCENE asks first: NO (selected first) goes back to the pause, the attempt untouched.
  const askedNo = await pauseAndPick(PAUSE.RESTART, 'no');
  const kept = await page.evaluate(() => {
    const top = window.__sv.top();
    return { name: top.constructor.name, shown: top.root.visible, choice: window.__sv.game.scenes.all[0].state?.flags.smokeChoice === true };
  });
  await page.keyboard.press('Escape');
  await wait(300);
  check(
    askedNo === 'ConfirmScene' && kept.name === 'StoryPauseScene' && kept.shown && kept.choice,
    `RESTART SCENE asks first; NO goes back to the pause with the attempt untouched (${askedNo} -> ${kept.name}, choice kept: ${kept.choice})`,
  );

  const askedRestart = await pauseAndPick(PAUSE.RESTART, 'yes');
  const again = await scene();
  check(askedRestart === 'ConfirmScene' && again.name === 'StoryScene' && again.sub === '6.1', `RESTART SCENE, YES: starts 6.1 again (${askedRestart} -> ${again.name})`);
  check(again.meters?.supervillained === 10 && !again.flags?.smokeChoice, `RESTART SCENE drops the attempt's choices (supervillained ${again.meters?.supervillained})`);
  check(again.meters?.sentiment === first.meters.sentiment, `the feeling fades once, not once per attempt (${again.meters?.sentiment})`);

  await choose();
  const askedQuitNo = await pauseAndPick(PAUSE.QUIT, 'no');
  const stillHere = await scene();
  check(askedQuitNo === 'ConfirmScene' && stillHere.name === 'StoryPauseScene', `QUIT TO TITLE asks first; NO shows the pause again (${askedQuitNo} -> ${stillHere.name})`);
  await page.keyboard.press('Escape'); // resume
  await wait(300);
  const askedQuit = await pauseAndPick(PAUSE.QUIT, 'yes');
  s = await saved();
  check(askedQuit === 'ConfirmScene' && (await scene()).name === 'TitleScene', `QUIT TO TITLE, YES: goes to the title (${askedQuit})`);
  check(s.meters.supervillained === 10 && s.meters.sentiment === 40 && !s.flags.smokeChoice && !s.completed.includes('6.1'), 'QUIT TO TITLE saves none of the abandoned scene');
  check(s.playTime > 1, `the time played in abandoned attempts is kept (${s.playTime?.toFixed?.(1)} s)`);

  await page.evaluate(() => window.__sv.flow.story.debugPlay('6.1'));
  await wait(600);
  await choose();
  const askedSkip = await pauseAndPick(PAUSE.SKIP, 'yes');
  s = await saved();
  check(askedSkip === 'ConfirmScene' && s.completed.includes('6.1'), `SKIP SCENE asks first; YES marks 6.1 complete (${askedSkip})`);
  check(s.meters.supervillained === 18 && s.flags.smokeChoice === true && s.meters.sentiment === first.meters.sentiment, `SKIP SCENE keeps what was done, once (supervillained ${s.meters.supervillained}, sentiment ${s.meters.sentiment})`);

  // The Green Zone walk as the story's 1.0 (NEW GAME): its pause has SKIP SCENE too (a
  // development aid, DEV.SKIP_SCENE), which ends 1.0 the way reaching the exit does (the walk's
  // coins and time go to the story) without the level end's score or a record, on into 1.1.
  await page.evaluate(() => {
    localStorage.clear();
    window.__sv.flow.story.newGame();
  });
  await wait(900);
  await page.keyboard.press('Enter'); // the Level 1 card
  await wait(1400);
  const briefing = (await scene()).name;
  await page.keyboard.press('Enter'); // the briefing
  await wait(700);
  const walking = (await scene()).name;
  await page.evaluate(() => (window.__sv.scene().rules.stats.coins = 7));
  await page.keyboard.press('Escape');
  await wait(300);
  const gzRows = await pauseRows();
  await page.keyboard.press('Escape');
  await wait(300);
  check(
    briefing === 'BriefingScene' && walking === 'GameScene' && gzRows.join(', ') === GZ_PAUSE_ROWS.join(', '),
    `the Green Zone's pause as the story's 1.0 offers SKIP SCENE (${gzRows.join(', ')})`,
  );
  const askedGz = await pauseAndPick(GZ_PAUSE.SKIP, 'yes');
  const card = (await scene()).name;
  s = await saved();
  check(askedGz === 'ConfirmScene' && card === 'StoryCardScene', `SKIP SCENE in the walk asks first; YES goes to 1.1's card, with no score in between (${askedGz} -> ${card})`);
  check(
    s.completed.includes('1.0') && !s.completed.includes('1.1') && s.coins === 7 && s.playTime > 0.5,
    `SKIP SCENE in the walk completes 1.0 with the walk's coins and time (completed ${s.completed.join(' ')}, coins ${s.coins}, time ${s.playTime?.toFixed?.(1)} s)`,
  );
  check(!(await page.evaluate(() => localStorage.getItem('supervillained:records'))), 'SKIP SCENE in the walk saves no Green Zone record');
  await page.keyboard.press('Enter');
  await wait(1400);
  const next = await scene();
  check(next.name === 'StoryScene' && next.sub === '1.1', `the story goes on into 1.1 (${next.name} ${next.sub ?? ''})`);

  // A save from before Level 1 was rewritten (version 2, in level 4): CONTINUE shows the notice,
  // plays the three rewritten scenes and goes on to 4.2, never playing a finished scene as new
  // (it would count its effects twice).
  await page.evaluate(() => {
    localStorage.clear();
    localStorage.setItem(
      'supervillained:story',
      JSON.stringify({
        version: 2,
        completed: ['1.0', '1.1', '1.2', '1.3', '1.4', '1.5', '2.1', '2.2', '2.3', '2.4', '3.1', '3.2', '3.3', '3.4', '4.1'],
        meters: { commozione: 33, supervillain: 41, grace: 64, standing: 47 },
        flags: { pawOffered: true, longWay: true, santinaBall: 'performed' },
        book: { marvels: ['THE GALLEYS'], items: ['MERAVIGLIA, THE BOOK OF MARVELS'], values: [], remembered: [], shards: ['A FLEET BOUGHT ON CREDIT'] },
        abilities: ['cross', 'knight'],
        coins: 21,
        playTime: 5400,
        savedAt: 1_750_000_000_000,
        notice: null,
      }),
    );
    window.__sv.flow.story.continueGame();
  });
  await wait(600);
  const notice = await scene();
  const played = [];
  for (let k = 0; k < 400 && !played.includes('4.2'); k++) {
    const top = await scene();
    if (top.name === 'StoryScene' && top.sub) {
      if (played.at(-1) !== top.sub) played.push(top.sub);
      await page.evaluate(() => window.__sv.top().debugSkip?.());
      await wait(60);
    } else {
      await page.keyboard.press('Enter');
      await wait(450);
    }
  }
  s = await saved();
  check(notice.name === 'StoryCardScene', `a version-2 save: CONTINUE shows LEVEL 1 HAS BEEN REWRITTEN first (${notice.name})`);
  check(played.join(' ') === '1.2 1.4 1.5 4.2', `a version-2 save plays 1.2, 1.4, 1.5, then goes on to 4.2, skipping what was done (${played.join(' ')})`);
  check(
    s.version === 3 && ['1.2', '1.4', '1.5'].every((id) => s.completed.includes(id)) && !s.abilities.includes('cross') && s.book.items.includes('THE WONDERS BOOK'),
    `and saves version 3 with the three scenes done (completed ${s.completed.join(' ')})`,
  );
  await page.evaluate(() => localStorage.clear());
  return fails;
}

/**
 * Menus and the Back button: a second press while the glitch transition is changing the scene
 * does nothing (a double QUIT used to recurse without end and crash the page; a double YES to the
 * pause menus' RESTART question restarts once), Escape and the Android Back button (`svback`, as
 * MainActivity sends it) do what each screen says (NO to the pause menus' questions), and a resize
 * under a pause menu does not turn the MENU corner back on. Returns the number of failures.
 */
async function menuChecks(page) {
  let fails = 0;
  const check = (ok, what) => {
    if (!ok) fails++;
    console.log(`${ok ? 'ok  ' : 'FAIL'} menus: ${what}`);
  };
  const errors = [];
  const onError = (e) => errors.push(e.message);
  page.on('pageerror', onError);
  const top = () => page.evaluate(() => window.__sv.top().constructor.name);
  const androidBack = async () => {
    await page.evaluate(() => window.dispatchEvent(new Event('svback')));
    await wait(700);
  };
  const press = async (key, n = 1) => {
    for (let k = 0; k < n; k++) {
      await page.keyboard.press(key);
      await wait(90);
    }
  };
  /** OPTIONS: how many rows down the row whose label starts with `start` is (found by label, not by count). */
  const optionRow = async (start, p = page) => {
    const k = await p.evaluate((s) => window.__sv.top().menu.rows.findIndex((r) => r.text.content.map((t) => t.text).join('').startsWith(s)), start);
    if (k < 0) throw new Error(`OPTIONS has no ${start} row`);
    return k;
  };
  /** OPTIONS: the label of the row that starts with `start` (null if none). */
  const optionLabel = (start, p = page) =>
    p.evaluate((s) => window.__sv.top().menu?.rows.map((r) => r.text.content.map((t) => t.text).join('')).find((l) => l.startsWith(s)) ?? null, start);
  const loopRunning = async () => {
    const t0 = await page.evaluate(() => window.__sv.game.time);
    await wait(300);
    return (await page.evaluate(() => window.__sv.game.time)) > t0;
  };
  const countGlitches = () =>
    page.evaluate(() => {
      const audio = window.__sv.game.audio;
      window.__glitches = 0;
      if (!audio.__counted) {
        const play = audio.play.bind(audio);
        audio.play = (name, o) => {
          if (name === 'glitch') window.__glitches++;
          return play(name, o);
        };
        audio.__counted = true;
      }
    });

  // The walk: Android Back pauses and resumes; QUIT TO TITLE pressed twice in a row.
  await page.evaluate(() => {
    localStorage.clear();
    window.__sv.flow.play(1);
  });
  await wait(900);
  await androidBack();
  const walkRows = await page.evaluate(() => window.__sv.top().menu?.rows.map((r) => r.text.content.map((t) => t.text).join('')) ?? []);
  check((await top()) === 'PauseScene', 'Back pauses the walk');
  check(walkRows.length > 0 && !walkRows.includes('SKIP SCENE'), `the walk outside the story (?skip=game) has no SKIP SCENE (${walkRows.join(', ')})`);
  await androidBack();
  check((await top()) === 'GameScene', 'Back resumes the walk');

  // RESTART asks first (the title's yes / no question): NO is selected, and Enter on it, Escape
  // and Back all say no and show the pause again; YES pressed twice restarts the walk once.
  await androidBack();
  await press('ArrowDown'); // RESTART
  await page.evaluate(() => {
    window.__walk = window.__sv.flow.current;
  });
  for (const how of ['Enter', 'Escape', 'Back']) {
    await page.keyboard.press('Enter');
    await wait(400);
    const asked = await top();
    if (how === 'Back') await androidBack();
    else {
      await page.keyboard.press(how);
      await wait(300);
    }
    const after = await page.evaluate(() => ({ top: window.__sv.top().constructor.name, shown: window.__sv.top().root.visible, same: window.__sv.flow.current === window.__walk }));
    check(
      asked === 'ConfirmScene' && after.top === 'PauseScene' && after.shown && after.same,
      `the walk's RESTART asks first; ${how === 'Enter' ? 'Enter on NO' : how} says no and shows the pause again (${asked} -> ${after.top})`,
    );
  }
  await countGlitches();
  await page.keyboard.press('Enter');
  await wait(400);
  await page.keyboard.press('ArrowUp'); // YES
  await page.keyboard.press('Enter');
  await wait(30);
  await page.keyboard.press('Enter');
  await wait(1400);
  const walkRestarted = await page.evaluate(() => ({ top: window.__sv.top().constructor.name, fresh: window.__sv.flow.current !== window.__walk, glitches: window.__glitches }));
  check(walkRestarted.top === 'GameScene' && walkRestarted.fresh && walkRestarted.glitches === 1 && errors.length === 0, `the walk's RESTART, YES pressed twice: restarted once (${JSON.stringify(walkRestarted)})`);

  // Game Over: RETRY and QUIT TO TITLE ask first; Escape says no and shows Game Over again;
  // YES to RETRY starts the walk again.
  await page.evaluate(() => {
    window.__walk = window.__sv.flow.current;
    const r = window.__sv.flow.current.rules;
    while (r.state === 'playing') r.loseLife();
  });
  await wait(2200);
  const overTop = await top();
  for (const [row, label] of [[0, 'RETRY'], [1, 'QUIT TO TITLE']]) {
    await press('ArrowDown', row);
    await page.keyboard.press('Enter');
    await wait(400);
    const asked = await top();
    await page.keyboard.press('Escape');
    await wait(300);
    const back = await page.evaluate(() => ({ top: window.__sv.top().constructor.name, shown: window.__sv.top().root.visible }));
    check(
      overTop === 'GameOverScene' && asked === 'ConfirmScene' && back.top === 'GameOverScene' && back.shown,
      `Game Over's ${label} asks first; Escape says no and shows Game Over again (${overTop}: ${asked} -> ${back.top})`,
    );
    if (row) await press('ArrowUp', row);
  }
  await page.keyboard.press('Enter'); // RETRY
  await wait(400);
  await page.keyboard.press('ArrowUp'); // YES
  await page.keyboard.press('Enter');
  await wait(1400);
  const retried = await page.evaluate(() => ({ top: window.__sv.top().constructor.name, fresh: window.__sv.flow.current !== window.__walk }));
  check(retried.top === 'GameScene' && retried.fresh, `Game Over's RETRY, YES: the walk starts again (${JSON.stringify(retried)})`);

  // QUIT TO TITLE asks first: NO shows the pause again; YES pressed twice gives one title.
  await androidBack();
  await press('ArrowDown', 6); // RESUME, RESTART, SOUND, MUSIC, SOUNDS, CONTROLS, QUIT TO TITLE
  await page.keyboard.press('Enter');
  await wait(400);
  const askedQuit = await top();
  await page.keyboard.press('Enter'); // NO
  await wait(300);
  check(askedQuit === 'ConfirmScene' && (await top()) === 'PauseScene', `the walk's QUIT TO TITLE asks first; NO shows the pause again (${askedQuit})`);
  await page.keyboard.press('Enter');
  await wait(400);
  await page.keyboard.press('ArrowUp'); // YES
  await page.keyboard.press('Enter');
  await wait(30);
  await page.keyboard.press('Enter');
  await wait(1600);
  check((await top()) === 'TitleScene' && (await loopRunning()) && errors.length === 0, `QUIT TO TITLE, YES pressed twice: one title, the game goes on (${errors[0] ?? 'no errors'})`);

  // Over the title: OPTIONS, CONTROLS, CONFIRM close with Back.
  await page.evaluate(() => window.__sv.top().actions.options());
  await wait(500);
  await press('ArrowDown', await optionRow('CONTROLS'));
  await page.keyboard.press('Enter');
  await wait(400);
  check((await top()) === 'ControlsScene', 'OPTIONS > CONTROLS opens');
  await androidBack();
  check((await top()) === 'OptionsScene', 'Back closes CONTROLS');
  await androidBack();
  check((await top()) === 'TitleScene' && (await page.evaluate(() => window.__sv.top().root.visible)), 'Back closes OPTIONS and shows the title again');

  // OPTIONS: MUSIC and SOUNDS are two levels, saved apart and given to the audio apart. From 70%
  // each: MUSIC once (100%), SOUNDS twice (100%, then OFF).
  await page.evaluate(() => window.__sv.game.updateSettings((st) => ((st.music = 0.7), (st.sounds = 0.7))));
  await page.evaluate(() => window.__sv.top().actions.options());
  await wait(500);
  await press('ArrowDown'); // MUSIC
  await press('Enter');
  await press('ArrowDown'); // SOUNDS
  await press('Enter', 2);
  await wait(200);
  const levels = await page.evaluate(() => {
    const saved = JSON.parse(localStorage.getItem('supervillained:settings') ?? 'null');
    const rows = window.__sv.top().menu.rows.map((r) => r.text.content.map((s) => s.text).join(''));
    return { saved, rows: rows.slice(0, 3) };
  });
  check(
    levels.saved?.music === 1 && levels.saved?.sounds === 0 && !('volume' in (levels.saved ?? {})),
    `OPTIONS saves MUSIC and SOUNDS apart (${JSON.stringify(levels.saved && { music: levels.saved.music, sounds: levels.saved.sounds, volume: levels.saved.volume })})`,
  );
  // What is actually heard: the engine's music and effects buses (WebAudio gain nodes). A bus's
  // gain only moves while sound flows through it (Chromium does not process an idle node, so its
  // reading stays where the last sound left it): a near-silent siren loop keeps the effects bus
  // running while it is read. SOUNDS: OFF silences the effects; MUSIC: 100% is the title track's
  // full level (AUDIO.MUSIC_FILE_VOLUME 0.55; it was 0.385 at 70 %).
  await page.evaluate(() => window.__sv.game.audio.loop('siren', { volume: 0.01 }));
  await wait(700);
  const gains = await page.evaluate(() => {
    const a = window.__sv.game.audio;
    const g = { music: a.music?.gain.value ?? null, sfx: a.sfx?.gain.value ?? null, master: a.master?.gain.value ?? null };
    a.stopLoop('siren');
    return g;
  });
  check(
    gains.sfx !== null && gains.sfx < 0.01 && gains.music > 0.5 && gains.master > 0.99,
    `the audio buses follow both levels (${JSON.stringify(gains, (_k, v) => (typeof v === 'number' ? +v.toFixed(3) : v))})`,
  );
  check(levels.rows[1] === 'MUSIC: 100%' && levels.rows[2] === 'SOUNDS: OFF', `the rows show the new levels (${levels.rows.join(' | ')})`);
  await press('Escape');
  await wait(300);
  await page.evaluate(() => window.__sv.game.updateSettings((st) => ((st.music = 0.7), (st.sounds = 0.7))));

  // OPTIONS > DIFFICULTY (the story's row, read as SQUIRE (EASY), KNIGHT (MEDIUM), CRUSADER (HARD)):
  // from KNIGHT, CRUSADER, SQUIRE and KNIGHT again in turn, each saved and the game's level with it.
  const difficultyNow = () =>
    page.evaluate(() => ({
      row: window.__sv.top().menu?.rows.map((r) => r.text.content.map((s) => s.text).join('')).find((l) => /^(SQUIRE|KNIGHT|CRUSADER) \(/.test(l)) ?? null,
      saved: JSON.parse(localStorage.getItem('supervillained:settings') ?? 'null')?.difficulty ?? null,
      game: window.__sv.game.difficulty,
    }));
  await page.evaluate(() => window.__sv.top().actions.options());
  await wait(500);
  const difficultyBefore = await difficultyNow();
  await press('ArrowDown', await optionRow(difficultyBefore.row ?? 'DIFFICULTY'));
  const difficulties = [];
  for (let k = 0; k < 3; k++) {
    await press('Enter');
    await wait(200);
    difficulties.push(await difficultyNow());
  }
  check(
    difficultyBefore.row === 'KNIGHT (MEDIUM)' &&
      difficultyBefore.game === 'knight' &&
      difficulties.map((d) => `${d.row}|${d.saved}|${d.game}`).join(' ') ===
        'CRUSADER (HARD)|crusader|crusader SQUIRE (EASY)|squire|squire KNIGHT (MEDIUM)|knight|knight',
    `OPTIONS > DIFFICULTY cycles CRUSADER, SQUIRE, KNIGHT and saves each (${JSON.stringify([difficultyBefore, ...difficulties])})`,
  );
  await press('Escape');
  await wait(300);

  // OPTIONS > ART (a temporary test option): NEW (TEST) decodes the vibrant environment bank and
  // saves the choice; leaving OPTIONS rebuilds the title, whose Green Zone backdrop is drawn in
  // the bank; a fresh start uses the saved choice, and ?art= starts a visit with another bank
  // (shown on the row); CURRENT goes back.
  const artNow = () =>
    page.evaluate(() => ({
      row: window.__sv.top().menu?.rows.map((r) => r.text.content.map((s) => s.text).join('')).find((l) => l.startsWith('ART:')) ?? null,
      saved: JSON.parse(localStorage.getItem('supervillained:settings') ?? 'null')?.newArt,
      bank: window.__sv.art().bank,
      zones: window.__sv.art().loadedZones.length,
    }));
  const bankIs = (bank) => page.waitForFunction((b) => window.__sv?.art().bank === b, bank, { timeout: 15000 }).catch(() => {});
  /** ART from the title's OPTIONS, then out with Escape: the title built again, in that art. */
  const toggleArtAndLeave = async (bank) => {
    await page.evaluate(() => window.__sv.top().actions.options());
    await wait(500);
    await press('ArrowDown', await optionRow('ART:'));
    await press('Enter');
    await bankIs(bank);
    const state = await artNow();
    await page.evaluate(() => {
      window.__backdrop = window.__sv.flow.current;
    });
    await press('Escape');
    await page
      .waitForFunction(() => window.__sv.flow.current !== window.__backdrop && window.__sv.top().constructor.name === 'TitleScene', null, { timeout: 10000 })
      .catch(() => {});
    await wait(900);
    const after = await page.evaluate(() => ({
      top: window.__sv.top().constructor.name,
      rebuilt: window.__sv.flow.current !== window.__backdrop,
      shown: window.__sv.top().root.visible,
    }));
    return { ...state, ...after };
  };
  check(await page.evaluate(() => window.__sv.art().bank === 'new'), 'Vibrant Color Ink is the default');
  await toggleArtAndLeave('current');
  const artNew = await toggleArtAndLeave('new');
  check(
    artNew.row === 'ART: NEW (TEST)' && artNew.saved === true && artNew.bank === 'new' && artNew.zones === 15,
    `OPTIONS > ART: NEW (TEST) loads and saves the vibrant art (${JSON.stringify(artNew)})`,
  );
  check(artNew.top === 'TitleScene' && artNew.rebuilt && artNew.shown, `leaving OPTIONS after ART rebuilds the title's backdrop in that art (${JSON.stringify(artNew)})`);
  // Other starts of the game (same storage, fresh pages).
  const second = await page.context().browser().newContext({ storageState: await page.context().storageState() });
  const startWith = async (query) => {
    const p = await second.newPage();
    await p.goto(`http://127.0.0.1:${PORT}/${query}`);
    await p.waitForFunction(() => window.__sv?.top()?.constructor.name === 'TitleScene', null, { timeout: 30000 });
    await p.evaluate(() => window.__sv.top().actions.options());
    await wait(500);
    const seen = { bank: await p.evaluate(() => window.__sv.art().bank), row: await optionLabel('ART:', p) };
    await p.close();
    return seen;
  };
  const restarted = await startWith('');
  const overridden = await startWith('?art=current');
  // ?difficulty= plays one visit at another level, shown on the row, and saves nothing.
  const hard = await second.newPage();
  await hard.goto(`http://127.0.0.1:${PORT}/?difficulty=crusader`);
  await hard.waitForFunction(() => window.__sv?.top()?.constructor.name === 'TitleScene', null, { timeout: 30000 });
  await hard.evaluate(() => window.__sv.top().actions.options());
  await wait(500);
  const hardVisit = {
    game: await hard.evaluate(() => window.__sv.game.difficulty),
    row: await optionLabel('CRUSADER', hard),
    saved: await hard.evaluate(() => JSON.parse(localStorage.getItem('supervillained:settings') ?? 'null')?.difficulty ?? null),
  };
  await hard.close();
  check(
    hardVisit.game === 'crusader' && hardVisit.row === 'CRUSADER (HARD)' && hardVisit.saved === 'knight',
    `?difficulty=crusader plays one visit at CRUSADER, shown on the row, without saving it (${JSON.stringify(hardVisit)})`,
  );
  await second.close();
  check(restarted.bank === 'new' && restarted.row === 'ART: NEW (TEST)', `the saved ART choice is used at the next start (${JSON.stringify(restarted)})`);
  check(overridden.bank === 'current' && overridden.row === 'ART: CURRENT', `?art=current starts a visit in the current art, and the row says so (${JSON.stringify(overridden)})`);
  const artBack = await toggleArtAndLeave('current');
  check(
    artBack.row === 'ART: CURRENT' && artBack.saved === false && artBack.bank === 'current' && artBack.zones === 15 && artBack.rebuilt,
    `OPTIONS > ART: CURRENT goes back to the current art, title included (${JSON.stringify(artBack)})`,
  );

  // OPTIONS > WORLD (a trial): FLAT, CURVED, GLOBE in turn, saved; the stage on screen (the
  // title's park) is bent at once, nothing is built again; ?world= picks a look for one visit.
  const worldNow = () =>
    page.evaluate(() => ({
      row: window.__sv.top().menu?.rows.map((r) => r.text.content.map((s) => s.text).join('')).find((l) => l.startsWith('WORLD:')) ?? null,
      saved: JSON.parse(localStorage.getItem('supervillained:settings') ?? 'null')?.world,
      ...window.__sv.world(),
    }));
  await page.evaluate(() => window.__sv.top().actions.options());
  await wait(500);
  await page.evaluate(() => {
    window.__backdrop = window.__sv.flow.current;
  });
  await press('ArrowDown', await optionRow('WORLD:'));
  const worlds = [];
  for (let k = 0; k < 3; k++) {
    await press('Enter');
    await wait(300);
    worlds.push(await worldNow());
  }
  check(
    worlds.map((w) => `${w.row}|${w.saved}|${w.look}|${w.curved}`).join(' ') ===
      'WORLD: CURVED|curved|curved|true WORLD: GLOBE|globe|globe|true WORLD: FLAT|flat|flat|false',
    `OPTIONS > WORLD cycles FLAT, CURVED, GLOBE, saves each and bends the stage on screen (${JSON.stringify(worlds)})`,
  );
  await press('Escape');
  await wait(900);
  check(
    (await page.evaluate(() => window.__sv.top().constructor.name === 'TitleScene' && window.__sv.flow.current === window.__backdrop)),
    'leaving OPTIONS after WORLD does not build the title again',
  );
  const worldContext = await page.context().browser().newContext({ storageState: await page.context().storageState() });
  const visit = async (query, ready) => {
    const p = await worldContext.newPage();
    const errors = [];
    p.on('pageerror', (e) => errors.push(e.message));
    await p.goto(`http://127.0.0.1:${PORT}/${query}`);
    await p.waitForFunction(ready, null, { timeout: 30000 });
    await wait(1200);
    const seen = await p.evaluate(() => ({ ...window.__sv.world(), saved: JSON.parse(localStorage.getItem('supervillained:settings') ?? 'null')?.world }));
    await p.close();
    return { ...seen, errors };
  };
  const walkGlobe = await visit('?skip=game&world=globe', () => window.__sv?.scene()?.world);
  const storyCurved = await visit('?story=3.4&world=curved', () => window.__sv?.scene()?.world);
  const titleFlat = await visit('', () => window.__sv?.top()?.constructor.name === 'TitleScene');
  await worldContext.close();
  check(walkGlobe.look === 'globe' && walkGlobe.curved && walkGlobe.saved === 'flat' && !walkGlobe.errors.length, `?world=globe bends the Green Zone walk for that visit only (${JSON.stringify(walkGlobe)})`);
  check(storyCurved.look === 'curved' && storyCurved.curved && !storyCurved.errors.length, `?world=curved bends a story stage (${JSON.stringify(storyCurved)})`);
  check(titleFlat.look === 'flat' && !titleFlat.curved, `without ?world= the saved FLAT is back (${JSON.stringify(titleFlat)})`);

  // The story menu's level list: Escape and Back return to the story menu, once.
  await page.evaluate(() => window.__sv.flow.story.openMenu());
  await wait(600);
  // A new story: the list starts at LEVEL 1 (no BEGIN row).
  await page.keyboard.press('Enter');
  await wait(1200);
  check((await top()) === 'StoryChapterScene', 'the story menu opens a level');
  await countGlitches();
  await page.keyboard.press('Escape');
  await wait(1200);
  const glitches = await page.evaluate(() => window.__glitches);
  check((await top()) === 'StoryMenuScene' && glitches === 1, `Escape on the level list goes back once (${glitches} transition(s))`);
  await wait(400);
  // A new story menu: LEVEL 1 again.
  await page.keyboard.press('Enter');
  await wait(1200);
  const reopened = await top();
  await androidBack();
  await wait(500);
  const after = await top();
  check(reopened === 'StoryChapterScene' && after === 'StoryMenuScene', `Back on the level list goes back to the story menu (${reopened} -> ${after})`);
  await wait(400);
  await androidBack();
  await wait(1000);
  check((await top()) === 'TitleScene', `Back on the story menu goes to the title (${await top()})`);
  await page.evaluate(() => window.__sv.flow.story.openMenu());
  await wait(800);
  await press('Escape');
  await wait(1200);
  check((await top()) === 'TitleScene', `Escape on the story menu goes to the title (${await top()})`);

  // A story scene: Back opens and closes the pause menu; a resize under it keeps MENU off.
  await page.evaluate(() => window.__sv.flow.story.debugPlay('1.1'));
  await wait(900);
  await androidBack();
  check((await top()) === 'StoryPauseScene', 'Back pauses a story scene');
  const vp = page.viewportSize();
  await page.setViewportSize({ width: vp.width - 20, height: vp.height });
  await wait(300);
  await page.setViewportSize(vp);
  await wait(300);
  const corner = await page.evaluate(() => {
    const r = window.__sv.game.canvas.getBoundingClientRect();
    return { x: r.right - (14 * r.width) / window.__sv.game.width, y: r.top + (12 * r.height) / window.__sv.game.height };
  });
  await page.mouse.click(corner.x, corner.y);
  await wait(400);
  check((await top()) === 'StoryPauseScene', 'after a resize, a tap on the hidden MENU corner leaves the pause menu open');
  await androidBack();
  check((await top()) === 'StoryScene', 'Back resumes the story scene');
  // The story pause asks too: SKIP SCENE, and Back says no; RESTART SCENE, and YES pressed twice
  // restarts the scene once.
  await androidBack();
  await press('ArrowDown', 2); // SKIP SCENE
  await page.keyboard.press('Enter');
  await wait(400);
  const askedSkip = await top();
  await androidBack();
  const skipNo = await page.evaluate(() => ({ top: window.__sv.top().constructor.name, shown: window.__sv.top().root.visible }));
  check(askedSkip === 'ConfirmScene' && skipNo.top === 'StoryPauseScene' && skipNo.shown, `SKIP SCENE asks first; Back says no and shows the pause again (${askedSkip} -> ${skipNo.top})`);
  await press('ArrowUp'); // RESTART SCENE
  await page.evaluate(() => {
    window.__storyScene = window.__sv.game.scenes.all[0];
  });
  await page.keyboard.press('Enter');
  await wait(400);
  const askedRestart = await top();
  await countGlitches();
  await page.keyboard.press('ArrowUp'); // YES
  await page.keyboard.press('Enter');
  await wait(30);
  await page.keyboard.press('Enter');
  await wait(1400);
  const restartedScene = await page.evaluate(() => ({ top: window.__sv.top().constructor.name, fresh: window.__sv.top() !== window.__storyScene, glitches: window.__glitches }));
  check(
    askedRestart === 'ConfirmScene' && restartedScene.top === 'StoryScene' && restartedScene.fresh && restartedScene.glitches === 1,
    `RESTART SCENE asks first; YES pressed twice restarts the scene once (${askedRestart}; ${JSON.stringify(restartedScene)})`,
  );

  // J (and X) continue, confirm and pick wherever Space / Enter do (Input.consumeContinue).
  await page.evaluate(() => window.__sv.flow.story.newGame());
  await wait(900);
  const card = await top();
  await press('KeyJ');
  await wait(1400);
  const afterCard = await top();
  check(card === 'StoryCardScene' && afterCard === 'BriefingScene', `J advances a story card (${card} -> ${afterCard})`);
  const briefing = await page.evaluate(() => ({
    touch: window.__sv.game.input.usingTouch,
    prompt: window.__sv.top().prompt.content.map((s) => s.text).join(''),
  }));
  check(
    briefing.prompt === (briefing.touch ? 'TAP TO START' : 'PRESS SPACE'),
    `the Briefing's hint follows the input in use, like every other hint (${briefing.prompt}, touch seen: ${briefing.touch})`,
  );
  await press('KeyJ');
  await wait(500);
  check((await top()) === 'GameScene', 'J starts the walk from the Briefing');
  await page.evaluate(() => window.__sv.flow.story.debugPlay('1.1'));
  await wait(900);
  await press('Escape');
  await wait(300);
  const paused = await top();
  await press('KeyJ');
  await wait(400);
  const resumed = await top();
  check(paused === 'StoryPauseScene' && resumed === 'StoryScene', `J picks the selected menu item (RESUME: ${paused} -> ${resumed})`);
  // Each of the next checks starts from a fresh title, so one failure does not hide the others.
  const freshTitle = async () => {
    await page.evaluate(() => window.__sv.flow.toTitle());
    await wait(1500);
  };
  await freshTitle();
  await page.evaluate(() => window.__sv.top().actions.glossary());
  await wait(500);
  const glossary = await top();
  // The arrows turn the GLOSSARY's pages (right, right, left: page 2 of 41), down jumps a section.
  const pageNow = () => page.evaluate(() => window.__sv.top().pageIndex);
  await press('ArrowRight');
  await wait(150);
  await press('ArrowRight');
  await wait(150);
  await press('ArrowLeft');
  await wait(150);
  const turned = await pageNow();
  await press('ArrowDown');
  await wait(150);
  const jumped = await pageNow();
  check(turned === 1 && jumped === 4, `the arrows turn the GLOSSARY's pages (right, right, left -> ${turned}; down -> ${jumped})`);
  await press('KeyJ');
  await wait(300);
  const afterGlossary = await top();
  check(glossary === 'GlossaryScene' && afterGlossary === 'TitleScene', `J closes the GLOSSARY card (${glossary} -> ${afterGlossary})`);

  // Escape does what Back does on OPTIONS and on the NEW GAME? question; on the title, nothing.
  const titleShown = () => page.evaluate(() => window.__sv.top().constructor.name === 'TitleScene' && window.__sv.top().root.visible);
  await freshTitle();
  await page.evaluate(() => window.__sv.top().actions.options());
  await wait(500);
  const options = await top();
  await page.evaluate(() => {
    window.__backdrop = window.__sv.flow.current;
  });
  await press('Escape');
  await wait(300);
  const sameBackdrop = await page.evaluate(() => window.__sv.flow.current === window.__backdrop);
  check(options === 'OptionsScene' && (await titleShown()), `Escape closes OPTIONS and shows the title again (${options} -> ${await top()})`);
  check(sameBackdrop, 'without an ART change, the title is not built again on the way out');
  // A saved story, so NEW GAME asks first.
  await page.evaluate(() => {
    const story = window.__sv.flow.story;
    story.debugReset();
    story.state.completed.push('1.0');
    localStorage.setItem('supervillained:story', JSON.stringify(story.state));
  });
  await freshTitle();
  await page.evaluate(() => window.__sv.top().actions.newGame());
  await wait(500);
  const confirm = await top();
  await press('Escape');
  await wait(300);
  check(confirm === 'ConfirmScene' && (await titleShown()), `Escape closes the NEW GAME? question and shows the title again (${confirm} -> ${await top()})`);
  await freshTitle();
  await press('Escape');
  await wait(400);
  check(await titleShown(), `Escape on the title does nothing (Back quits there; ${await top()})`);
  // Fast text and J held down to skip dialogue: the presses never pick an answer not yet shown.
  await page.evaluate(() => window.__sv.game.updateSettings((st) => (st.textSpeed = 'instant')));
  // The presses are timed by the question's own clock (game time), not the wall clock, so a busy
  // machine cannot push them past the prompt and the guard (0.3 s + STORY.CHOICE_GUARD).
  const askTime = () => page.evaluate(() => window.__sv.top().current?.t ?? -1);
  let mashed = 0;
  for (let attempt = 0; attempt < 3 && mashed < 3; attempt++) {
    mashed = 0;
    await page.evaluate(() => window.__sv.flow.story.debugPlay('1.3'));
    await wait(600);
    for (let k = 0; k < 30; k++) {
      const st = await page.evaluate(() => window.__sv.top().debugState?.().step ?? null);
      if (st === 'AskStep') break;
      await page.evaluate(() => window.__sv.top().debugSkip?.());
      await wait(100);
    }
    for (let k = 0; k < 12; k++) {
      const t = await askTime();
      if (t < 0 || t > 0.48) break;
      await page.keyboard.press('KeyJ');
      mashed++;
      await wait(40);
    }
  }
  await wait(600);
  const asked = await page.evaluate(() => window.__sv.top().debugState());
  await press('KeyJ');
  await wait(300);
  const answered = await page.evaluate(() => window.__sv.top().debugState());
  check(mashed >= 3 && asked.step === 'AskStep' && asked.metrics.choices.length === 0, `J mashed through a question's prompt picks nothing (${mashed} presses; ${asked.step}, picked: ${asked.metrics.choices.join(', ') || 'none'})`);
  check(answered.metrics.choices.length === 1, `a J once the answers are shown picks one (${answered.metrics.choices.join(', ') || 'none'})`);
  await page.evaluate(() => window.__sv.game.updateSettings((st) => (st.textSpeed = 'normal')));

  // The same Briefing reached with a finger on a phone: the touch wording (the page emulates one).
  await page.evaluate(() => window.__sv.flow.story.newGame());
  await wait(900);
  await page.touchscreen.tap(200, 500);
  await wait(1400);
  const touched = await page.evaluate(() => ({
    top: window.__sv.top().constructor.name,
    touch: window.__sv.game.input.usingTouch,
    prompt: window.__sv.top().prompt?.content.map((s) => s.text).join('') ?? '',
  }));
  check(touched.top === 'BriefingScene' && touched.touch && touched.prompt === 'TAP TO START', `a tap on the card: the Briefing says TAP TO START (${touched.prompt}, touch seen: ${touched.touch})`);
  check(errors.length === 0, `no page errors (${errors.join(' | ') || 'none'})`);
  page.off('pageerror', onError);
  await page.evaluate(() => localStorage.clear());
  return fails;
}

/**
 * The Green Zone walk (story 1.0): Bagnaskiz's band waits half way. Their voices from a quarter
 * of the way, NOW! at the middle, Zampano frozen with fright, the band's poop piles (not his),
 * the band gone, Bagnaskiz's usual attack held meanwhile; and no ambush when he jumps past it.
 * Returns the number of failures.
 */
async function walkChecks(page) {
  let fails = 0;
  const check = (ok, what) => {
    if (!ok) fails++;
    console.log(`${ok ? 'ok  ' : 'FAIL'} walk: ${what}`);
  };
  const errors = [];
  const onError = (e) => errors.push(e.message);
  page.on('pageerror', onError);
  const state = () =>
    page.evaluate(() => {
      const s = window.__sv.scene();
      return {
        phase: s.ambush?.director.phase ?? null,
        player: s.player.state,
        band: s.ambush?.band.length ?? 0,
        piles: s.rules.poops.length,
        own: s.rules.stats.poops,
        pug: !!s.threats.pug,
        attack: s.threats.director.state,
        held: s.ambush?.holdsAttack ?? false,
        voices: window.__voices ?? [],
      };
    });
  await page.evaluate(() => {
    localStorage.clear();
    window.__sv.flow.play(1);
  });
  await wait(1200);
  await page.evaluate(() => {
    window.__voices = [];
    window.__heard = { now: [], barks: 0 };
    const ev = window.__sv.scene().events;
    ev.on('ambushVoice', (e) => window.__voices.push(e.text));
    ev.on('ambushNow', (e) => window.__heard.now.push(e.text));
    ev.on('ambushBark', () => window.__heard.barks++);
  });
  let st = await state();
  check(st.phase === 'waiting' && st.band === 0, `no band in sight before the middle: they lie in wait off-screen (${st.phase}, ${st.band} on the field)`);
  // Just short of a quarter of the way: still silent.
  await page.evaluate(() => window.__sv.scene().teleport(71.5, 71.5)); // on the road, about 22 %
  await wait(2500);
  st = await state();
  check(st.phase === 'waiting' && st.voices.length === 0, `silent before a quarter of the way (${st.phase}, ${st.voices.length} voices)`);
  // A third of the way up the road: their voices.
  await page.evaluate(() => window.__sv.scene().teleport(58.9, 57.5));
  for (let k = 0; k < 40 && !(await state()).voices.length; k++) await wait(150);
  st = await state();
  check(st.phase === 'voices' && st.voices.length > 0, `their voices from a quarter of the way (${st.voices.join(' / ') || 'none'})`);
  // Dirty the zone well below the attack threshold: without the hold, Bagnaskiz would come now.
  const dirty = await page.evaluate(() => {
    const s = window.__sv.scene();
    for (let a = -3; a <= 3; a++) for (let b = -3; b <= 3; b++) s.map.stampDirt(s.player.gx + a * 4, s.player.gy + b * 4, 3, 1);
    window.__sv.step(90);
    return +s.map.health().toFixed(3);
  });
  st = await state();
  check(dirty < 0.95 && !st.pug && st.attack === 'calm' && st.held, `Bagnaskiz's usual attack waits while his band lies in wait, even with the zone dirty (health ${dirty})`);
  // Up the road to the middle.
  await page.evaluate(() => window.__sv.scene().teleport(51.1, 48.6));
  await wait(300);
  await page.keyboard.down('KeyW');
  for (let k = 0; k < 60 && (await state()).phase === 'voices'; k++) await wait(40);
  await page.keyboard.up('KeyW');
  st = await state();
  // NOW! and, in the same moment, the band running in from outside the view.
  const rush = await page.evaluate(() => {
    const s = window.__sv.scene();
    return {
      shout: s.shout.active,
      scale: s.shout.wordScale,
      band: s.ambush.band.length,
      outside: s.ambush.band.filter((m) => m.entry.offscreen).length,
      running: s.ambush.band.filter((m) => m.actor.behavior.kind === 'goto').length,
    };
  });
  check(st.phase === 'jump', `NOW! at the middle of the walk, and they rush in at once (${st.phase})`);
  check(rush.shout && rush.scale >= 4, `the NOW! is big: a sound word over the screen (scale ${rush.scale})`);
  check(rush.band === 3 && rush.outside === 3 && rush.running === 3, `all three come from outside the view, running (${rush.outside} of ${rush.band} off-screen)`);
  for (let k = 0; k < 60 && (await state()).phase !== 'scare'; k++) await wait(50);
  st = await state();
  check(st.phase === 'scare' && st.player === 'scared', `they jump in and he is frozen with fright (${st.phase}, ${st.player})`);
  for (let k = 0; k < 160 && (await state()).phase !== 'done'; k++) await wait(50);
  st = await state();
  check(st.phase === 'done' && st.band === 0 && st.player === 'free', `then they run off and he can move again (${st.phase}, ${st.band} left, ${st.player})`);
  check(st.piles >= 6 && st.own === 0, `they pooped all around him; none counted as his (${st.piles} piles, his POOPS ${st.own})`);
  const spread = await page.evaluate(() => {
    const s = window.__sv.scene();
    const d = s.rules.poops.map((p) => Math.hypot(p.gx - s.player.gx, p.gy - s.player.gy));
    return { min: +Math.min(...d).toFixed(1), max: +Math.max(...d).toFixed(1), heard: window.__heard };
  });
  check(spread.max > 2.5, `the piles are spread, not in one pee's reach (${spread.min} to ${spread.max} tiles)`);
  check(spread.heard.now.join() === 'NOW!' && spread.heard.barks >= 4, `Bagnaskiz shouted NOW! and they barked around him (${spread.heard.now.join()} / ${spread.heard.barks} barks)`);
  check(st.held && !st.pug, 'a grace period before Bagnaskiz comes back on his own');
  // Bagnaskiz comes back alone later (the scripted attack, 70 %), once the grace is over.
  await page.evaluate(() => {
    const s = window.__sv.scene();
    s.teleport(27.5, 29.5); // on the road at 72 %
    window.__sv.step(60 * 9);
  });
  await wait(300);
  st = await state();
  check(st.attack === 'attack' && st.pug && !st.held, `Bagnaskiz comes back alone after the grace, at 70 % (${st.attack}, pug: ${st.pug})`);

  // He walks away at the shout: they still run him down (they chase where he is now).
  await page.evaluate(() => window.__sv.flow.play(1));
  await wait(900);
  await page.evaluate(() => window.__sv.scene().teleport(51.1, 48.6));
  await wait(300);
  await page.keyboard.down('KeyW');
  for (let k = 0; k < 60 && (await state()).phase === 'voices'; k++) await wait(40);
  await page.keyboard.up('KeyW');
  await page.keyboard.down('KeyS');
  for (let k = 0; k < 60 && (await state()).phase !== 'scare'; k++) await wait(40);
  await page.keyboard.up('KeyS');
  const near = await page.evaluate(() => {
    const s = window.__sv.scene();
    return s.ambush.band.map((m) => +Math.hypot(m.actor.gx - s.player.gx, m.actor.gy - s.player.gy).toFixed(1));
  });
  check((await state()).phase === 'scare' && near.every((d) => d < 3.6), `walking away at NOW!, he is still caught (band at ${near.join(', ')} tiles)`);

  // Running up the road through NOW!: the one coming from behind still catches him before the fright.
  await page.evaluate(() => window.__sv.flow.play(1));
  await wait(900);
  await page.evaluate(() => window.__sv.scene().teleport(53.5, 51.5));
  await wait(300);
  await page.keyboard.down('ShiftLeft');
  await page.keyboard.down('KeyW');
  for (let k = 0; k < 80 && (await state()).phase !== 'scare'; k++) await wait(40);
  const ran = await page.evaluate(() => {
    const s = window.__sv.scene();
    return { phase: s.ambush.director.phase, far: s.ambush.band.map((m) => +Math.hypot(m.actor.gx - s.player.gx, m.actor.gy - s.player.gy).toFixed(1)) };
  });
  await page.keyboard.up('KeyW');
  await page.keyboard.up('ShiftLeft');
  check(ran.phase === 'scare' && ran.far.length === 3 && ran.far.every((d) => d < 3.6), `running up the road at NOW!, all three still reach him (band at ${ran.far.join(', ')} tiles)`);

  // On the west trail: they still come in from outside the view, clear of hedges, and reach him.
  await page.evaluate(() => window.__sv.flow.play(1));
  await wait(900);
  await page.evaluate(() => window.__sv.scene().teleport(38.5, 58.5));
  await wait(300);
  await page.keyboard.down('KeyW');
  for (let k = 0; k < 60 && (await state()).phase === 'voices'; k++) await wait(40);
  await page.keyboard.up('KeyW');
  for (let k = 0; k < 60 && (await state()).phase !== 'scare'; k++) await wait(50);
  const west = await page.evaluate(() => {
    const s = window.__sv.scene();
    return {
      phase: s.ambush.director.phase,
      stuck: s.ambush.band.filter((m) => s.map.circleBlocked(m.actor.gx, m.actor.gy, 0.25)).length,
      far: s.ambush.band.map((m) => +Math.hypot(m.actor.gx - s.player.gx, m.actor.gy - s.player.gy).toFixed(1)),
    };
  });
  check(west.phase === 'scare' && west.stuck === 0 && west.far.every((d) => d < 3.6), `on the west trail too they run in and reach him (${west.phase}, band at ${west.far.join(', ')}, stuck ${west.stuck})`);

  // He barks back (the owner): frightened, a bark goes out at once and frees him; the one it reaches
  // flinches; barking on, the fright runs shorter and fewer piles are dropped. Played by steps.
  await page.evaluate(() => window.__sv.flow.play(1));
  await wait(900);
  const back = await page.evaluate(() => {
    const sv = window.__sv;
    const s = sv.scene();
    const input = sv.game.input;
    const log = { scare: -1, leave: -1, flinch: 0, barks: 0 };
    s.events.on('ambushScare', () => (log.scare = s.rules.stats.time));
    s.events.on('ambushLeave', () => (log.leave = s.rules.stats.time));
    s.events.on('bandFlinch', () => log.flinch++);
    s.events.on('bark', () => log.barks++);
    s.teleport(51.1, 48.6);
    input.override = { x: 0, y: -0.7 };
    for (let k = 0; k < 600 && s.ambush.director.phase !== 'jump'; k++) sv.step(1);
    input.override = null;
    for (let k = 0; k < 300 && s.ambush.director.phase !== 'scare'; k++) sv.step(1);
    const frozen = s.player.state;
    sv.step(6);
    input.trigger('bark');
    sv.step(1);
    const after = s.player.state;
    const firstFlinch = log.flinch;
    // Two more, each as the cooldown runs down (27 steps).
    for (let k = 0; k < 2; k++) {
      sv.step(28);
      input.trigger('bark');
      sv.step(1);
    }
    for (let k = 0; k < 600 && s.ambush.director.phase === 'scare'; k++) sv.step(1);
    return { frozen, after, firstFlinch, ...log, fright: +(log.leave - log.scare).toFixed(2), piles: s.rules.poops.length, cut: +s.ambush.director.cutBy.toFixed(2) };
  });
  check(back.frozen === 'scared' && back.after === 'bark', `frightened, his bark goes out at once and frees him (${back.frozen} -> ${back.after})`);
  check(back.firstFlinch >= 1, `his bark-back reaches the band: ${back.firstFlinch} flinch at the first bark, ${back.flinch} in all`);
  check(back.barks === 3 && back.cut > 0 && back.fright > 0 && back.fright < 2.4 - 0.6, `barking back the fright runs shorter (${back.fright} s instead of 2.4, ${back.cut} s cut by ${back.barks} barks)`);
  check(back.piles < 6, `they drop fewer piles (${back.piles} instead of 6)`);

  // Bagnaskiz bumps him from behind: the bark still goes out in the flinch, turned to him, and hits.
  await page.evaluate(() => window.__sv.flow.play(1));
  await wait(900);
  const bumped = await page.evaluate(() => {
    const sv = window.__sv;
    const s = sv.scene();
    const input = sv.game.input;
    const log = { bump: 0, barks: 0, hits: 0 };
    s.events.on('bump', () => log.bump++);
    s.events.on('bark', () => log.barks++);
    s.events.on('barkHit', () => log.hits++);
    s.ambush?.skip();
    s.teleport(27.5, 29.5); // on the road at 72 %: the scripted attack
    for (let k = 0; k < 240 && !s.threats.pug?.active; k++) sv.step(1);
    const pug = s.threats.pug;
    if (!pug) return { error: 'no pug came' };
    let flinch = null;
    for (let tries = 0; tries < 8 && log.bump === 0; tries++) {
      // Right beside the pug, his back to it.
      for (const [dx, dy] of [[0.4, 0.2], [-0.4, -0.2], [0.2, -0.4], [-0.2, 0.4]]) {
        if (s.map.isWalkable(Math.floor(pug.gx + dx), Math.floor(pug.gy + dy)) && !s.map.circleBlocked(pug.gx + dx, pug.gy + dy, 0.22)) {
          s.teleport(pug.gx + dx, pug.gy + dy);
          sv.faceToward(s.player.gx + dx, s.player.gy + dy);
          break;
        }
      }
      for (let k = 0; k < 90 && log.bump === 0; k++) sv.step(1);
    }
    flinch = s.player.state;
    const facedBefore = s.player.facing;
    input.trigger('bark');
    sv.step(1);
    const after = s.player.state;
    const facedAfter = s.player.facing;
    sv.step(30);
    return { ...log, flinch, after, facedBefore, facedAfter, pugHits: pug.hits };
  });
  check(!bumped.error && bumped.bump >= 1 && bumped.flinch === 'hurt' && bumped.after === 'bark' && bumped.barks === 1, `bumped by Bagnaskiz, his bark goes out in the flinch (${bumped.error ?? `${bumped.bump} bump, ${bumped.flinch} -> ${bumped.after}, ${bumped.barks} bark`})`);
  check(bumped.hits >= 1, `turned to the pug behind him (${bumped.facedBefore} -> ${bumped.facedAfter}), the bark hits him (${bumped.hits} hit)`);

  // Jumping past the middle (a teleport): no ambush, nothing held.
  await page.evaluate(() => window.__sv.flow.play(1));
  await wait(900);
  await page.evaluate(() => window.__sv.scene().teleport(20.5, 22.5));
  await wait(300);
  st = await state();
  check(st.phase === 'done' && st.band === 0 && !st.held, `no ambush when he gets past it some other way (${st.phase}, held: ${st.held})`);
  check(errors.length === 0, `no page errors (${errors.join(' | ') || 'none'})`);
  page.off('pageerror', onError);
  await page.evaluate(() => localStorage.clear());
  return fails;
}

/**
 * The word mini-games with the keyboard only: 5.4 (the letter) is played to the 'named' outcome
 * through every kind of button (change a word, send, write it again, accept), 6.2 (the rumour)
 * to the end. Returns the number of failures.
 */
/**
 * The joystick and buttons come back after everything that hides them: in a story walk after the
 * pause menu (closed with Back and with RESUME), after two cut-ins in a row (2.3, the second
 * pickup), and in the Green Zone after the briefing, after the pause and after the pause's
 * CONTROLS (left hand: mirrored); a thumb held on the
 * joystick through a card (2.3, the sword) drives him again without being lifted. Played by steps
 * with the loop stopped (the game's Input, no wall-clock waits). Returns the number of failures.
 */
async function controlsChecks(page) {
  let fails = 0;
  const check = (ok, what) => {
    if (!ok) fails++;
    console.log(`${ok ? 'ok  ' : 'FAIL'} controls: ${what}`);
  };
  const ev = (fn, arg) => page.evaluate(fn, arg);
  const steps = (n) => ev((n) => window.__sv.step(n), n);
  const press = async (action, after) => {
    await ev((a) => window.__sv.game.input.trigger(a), action);
    await steps(after);
  };
  const top = () => ev(() => window.__sv.top().constructor.name);
  /** What the player can touch now: the controls drawn, the joystick and the round button live. */
  const live = () =>
    ev(() => {
      const s = window.__sv.top();
      const input = window.__sv.game.input;
      return { visible: !!s.controls?.root.visible, joystick: input.joystickEnabled, button: !!input.buttons.get('bark')?.enabled };
    });
  const isLive = (c) => c.visible && c.joystick && c.button;
  const show = (c) => `visible ${c.visible}, joystick ${c.joystick}, button ${c.button}`;
  /** Story: debugSkip (and a few steps) until the current step, unwrapped, is a walk. */
  const toWalk = async (nth = 1) => {
    let seen = 0;
    for (let k = 0; k < 80; k++) {
      const st = await ev(() => window.__sv.top().debugState?.().step ?? null);
      if (st === 'WalkStep' && ++seen >= nth) return true;
      await ev(() => window.__sv.top().debugSkip?.());
      await steps(6);
    }
    return false;
  };
  const walkStep = () =>
    ev(() => {
      let c = window.__sv.top().current;
      while (c && c.constructor.name === 'ResumeStep') c = c.inner;
      return c?.constructor.name ?? null;
    });

  await ev(() => {
    localStorage.clear();
    window.__sv.game.loop.stop();
    window.__sv.flow.story.debugReset();
    window.__sv.flow.story.debugPlay('1.2');
  });
  await steps(30);
  check(await toWalk(), 'a walk starts in 1.2');
  await steps(30);
  let c = await live();
  check(isLive(c), `the walk has its controls (${show(c)})`);
  for (const [how, close] of [['Back', 'back'], ['RESUME', 'confirm']]) {
    await press('menu', 24);
    const paused = await top();
    await press(close, 40);
    c = await live();
    check(paused !== 'StoryScene' && (await top()) === 'StoryScene' && (await walkStep()) === 'WalkStep' && isLive(c), `the pause menu (${paused}) closed with ${how}: the walk has its controls again (${show(c)})`);
  }
  // Two cut-ins in one walk: the sword and the belt in 2.3.
  await ev(() => window.__sv.flow.story.debugPlay('2.3'));
  await steps(30);
  check(await toWalk(2), 'the pickups walk starts in 2.3');
  for (const m of ['2', '3']) {
    await ev((m) => {
      const s = window.__sv.top();
      const p = s.marker(m);
      s.player.setPosition(p.x, p.y);
    }, m);
    await steps(30);
    for (let k = 0; k < 30 && (await walkStep()) !== 'WalkStep'; k++) await press('confirm', 20);
  }
  await steps(30);
  c = await live();
  check((await walkStep()) === 'WalkStep' && isLive(c), `after the second pickup's card the walk has its controls (${show(c)})`);

  // A thumb held on the joystick through a cut-in (the sword's card in 2.3) drives him again
  // once the walk is back, without lifting it. Pointer events go to the game's own PointerDevice
  // (the handlers the canvas calls), at logical positions.
  await ev(() => window.__sv.flow.story.debugPlay('2.3'));
  await steps(30);
  check(await toWalk(2), 'the pickups walk starts in 2.3 again');
  await ev(() => {
    const g = window.__sv.game;
    const canvas = document.querySelector('#game canvas') || document.querySelector('canvas');
    const rect = canvas.getBoundingClientRect();
    let t = 1000;
    window.__svThumb = (type, lx, ly) => {
      t += 16;
      const e = {
        pointerId: 7,
        pointerType: 'touch',
        clientX: rect.left + (lx / g.width) * rect.width,
        clientY: rect.top + (ly / g.height) * rect.height,
        timeStamp: t,
        target: canvas,
        preventDefault() {},
      };
      const p = g.input.pointer;
      if (type === 'down') p.onPointerDown(e);
      else if (type === 'move') p.onPointerMove(e);
      else p.onPointerUp(e, false);
    };
    // Two tiles before the sword, the thumb pushing up-right on screen (toward it).
    const s = window.__sv.top();
    const m = s.marker('2');
    s.player.setPosition(m.x, m.y + 2.2);
  });
  await steps(2);
  const zone = await ev(() => window.__sv.game.input.joystickZone);
  const tx = Math.round(zone.x + zone.w / 3);
  const ty = Math.round(zone.y + zone.h * 0.7);
  await ev(([x, y]) => {
    window.__svThumb('down', x, y);
    window.__svThumb('move', x + 12, y - 12);
  }, [tx, ty]);
  let cut = null;
  for (let k = 0; k < 40 && !cut; k++) {
    await steps(3);
    const st = await ev(() => window.__sv.top().debugState().step);
    if (st !== 'WalkStep' && st !== 'ResumeStep') cut = st;
  }
  await steps(30);
  await press('confirm', 10);
  for (let k = 0; k < 20 && (await walkStep()) !== 'WalkStep'; k++) await press('confirm', 10);
  const at = () => ev(() => ({ x: window.__sv.top().player.gx, y: window.__sv.top().player.gy }));
  const q0 = await at();
  for (let k = 0; k < 6; k++) {
    await ev(([x, y, k]) => window.__svThumb('move', x + 12 + (k % 2), y - 12 - (k % 2)), [tx, ty, k]);
    await steps(10);
  }
  const q1 = await at();
  const moved = Math.hypot(q1.x - q0.x, q1.y - q0.y);
  await ev(([x, y]) => {
    window.__svThumb('up', x + 12, y - 12);
    delete window.__svThumb;
    // The other checks play with the keyboard's hints.
    window.__sv.game.input.usingTouch = false;
  }, [tx, ty]);
  check(cut === 'CardStep' && moved > 2, `a thumb held through the sword's card (${cut}) drives him again: ${moved.toFixed(2)} tiles in 60 steps`);

  // CONTROLS > RUN: PUSH STICK (the default): no RUN button; a light push of the joystick walks,
  // a full push runs. HOLD (CONTROLS, also from the pause menu) brings the button back at once,
  // and then a full push walks. A walking-pace walk (1.1) never runs. A thumb at a logical
  // distance from where it went down, up-right on screen (pointer id 8).
  const runBefore = await ev(() => window.__sv.game.settings.controls.run);
  const setRun = (run) => ev((run) => window.__sv.game.updateSettings((s) => (s.controls.run = run)), run);
  const stick = await ev(async () => {
    const { INPUT } = await import('/src/config/index.ts');
    const g = window.__sv.game;
    const canvas = document.querySelector('#game canvas') || document.querySelector('canvas');
    const rect = canvas.getBoundingClientRect();
    let t = 5000;
    window.__svStick = (type, lx, ly) => {
      t += 16;
      const e = {
        pointerId: 8,
        pointerType: 'touch',
        clientX: rect.left + (lx / g.width) * rect.width,
        clientY: rect.top + (ly / g.height) * rect.height,
        timeStamp: t,
        target: canvas,
        preventDefault() {},
      };
      const p = g.input.pointer;
      if (type === 'down') p.onPointerDown(e);
      else if (type === 'move') p.onPointerMove(e);
      else p.onPointerUp(e, false);
    };
    return { R: INPUT.JOYSTICK_RADIUS, at: INPUT.STICK_RUN_AT };
  });
  /** The thumb down in the joystick zone, pushed `d` px up-right for `n` steps; what he did; lifted. */
  const thumbPush = async (d, n) => {
    const z = await ev(() => window.__sv.game.input.joystickZone);
    const x = Math.round(z.x + z.w / 3);
    const y = Math.round(z.y + z.h * 0.7);
    const k = d / Math.SQRT2;
    await ev(([x, y, k]) => {
      window.__svStick('down', x, y);
      window.__svStick('move', x + k, y - k);
    }, [x, y, k]);
    await steps(n);
    const r = await ev(() => {
      const s = window.__sv.top();
      const input = window.__sv.game.input;
      return { running: s.player.running, moving: s.player.moving, held: input.runHeld, energy: s.player.energy.value, tired: s.player.energy.exhausted };
    });
    await ev(([x, y, k]) => window.__svStick('up', x + k, y - k), [x, y, k]);
    await steps(4);
    return r;
  };
  /** The RUN button: drawn, and live under a finger. */
  const runButton = () => ev(() => ({ shown: !!window.__sv.top().controls.runBtn.visible, live: !!window.__sv.game.input.buttons.get('run')?.enabled }));
  const showRun = (b) => `button shown ${b.shown}, live ${b.live}`;
  await setRun('stick');
  await ev(() => window.__sv.flow.story.debugPlay('1.2'));
  await steps(30);
  check(await toWalk(), 'a walk where he may run starts (1.2), RUN: PUSH STICK');
  await steps(10);
  let rb = await runButton();
  check(!rb.shown && !rb.live, `PUSH STICK: no RUN button (${showRun(rb)})`);
  const light = await thumbPush(stick.R * 0.45, 20);
  const full = await thumbPush(stick.R * 1.5, 20);
  check(light.moving && !light.running && full.moving && full.running, `PUSH STICK: a light push walks (running ${light.running}), a full push runs (running ${full.running}); threshold ${stick.at} of ${stick.R} px`);
  await setRun('hold');
  await steps(2);
  rb = await runButton();
  const holdFull = await thumbPush(stick.R * 1.5, 20);
  check(rb.shown && rb.live && holdFull.moving && !holdFull.running, `RUN: HOLD mid-walk: the RUN button is back (${showRun(rb)}) and a full push walks (running ${holdFull.running})`);
  await setRun('stick');
  await steps(2);
  rb = await runButton();
  check(!rb.shown && !rb.live, `back to PUSH STICK mid-walk: the RUN button goes (${showRun(rb)})`);
  await ev(() => window.__sv.flow.story.debugPlay('1.1'));
  await steps(30);
  check(await toWalk(), 'the walking-pace walk starts (1.1)');
  await steps(10);
  rb = await runButton();
  const paced = await thumbPush(stick.R * 1.5, 20);
  check(!rb.shown && !rb.live && paced.moving && paced.held && !paced.running, `1.1 (no running): a full push walks (asked ${paced.held}, running ${paced.running}; ${showRun(rb)})`);
  await ev(() => (window.__sv.game.input.usingTouch = false));

  // The Green Zone (the story's 1.0): the briefing (its touch hint as RUN works now), then the pause.
  await ev(() => (window.__sv.game.input.usingTouch = true));
  await ev(() => window.__sv.flow.playGreenZone(1, () => {}));
  await steps(30);
  const briefing = await top();
  const touchHint = await ev(() => window.__sv.top().hint?.content?.map((s) => s.text).join('') ?? '');
  await ev(() => (window.__sv.game.input.usingTouch = false));
  c = await live();
  check(briefing === 'BriefingScene', `the briefing comes first (${briefing})`);
  check(touchHint.includes('DRAG FAR TO RUN') && !touchHint.includes('RUN TO RUN') && !touchHint.includes('BARK, RUN'), `PUSH STICK: the briefing's touch hint has no RUN button (${touchHint.replace(/\n/g, ' / ')})`);
  await press('confirm', 40);
  const gz = () =>
    ev(() => {
      const s = window.__sv.scene();
      const input = window.__sv.game.input;
      return {
        visible: s.controls.root.visible && s.hud.root.visible,
        joystick: input.joystickEnabled,
        button: !!input.buttons.get('bark')?.enabled && !!input.buttons.get('menu')?.enabled,
      };
    });
  c = await gz();
  check((await top()) === 'GameScene' && isLive(c), `after the briefing the walk has its controls and HUD (${show(c)})`);
  for (const [how, close] of [['Back', 'back'], ['RESUME', 'confirm']]) {
    await press('menu', 24);
    const paused = await top();
    await press(close, 40);
    c = await gz();
    check(paused === 'PauseScene' && (await top()) === 'GameScene' && isLive(c), `the pause (${paused}) closed with ${how}: the controls and HUD are back (${show(c)})`);
  }
  // CONTROLS from the Green Zone's pause: the CONTROLS screen of OPTIONS. BUTTONS: LEFT HAND there
  // mirrors the walk's buttons; Back comes back to the pause, Back again resumes the walk.
  // The radar moves off the mirrored buttons with no resize (the HUD lays out again on the hand).
  const radar = () =>
    ev(() => {
      const c = window.__sv.scene().hud.radar.center;
      const b = window.__sv.game.input.buttons.get('bark');
      return { x: c.x, y: c.y, barkX: b.x, barkY: b.y, barkR: b.r, w: window.__sv.game.width };
    });
  const radarBefore = await radar();
  await press('menu', 24);
  const gzRows = await ev(() => window.__sv.top().menu.rows.map((r) => (typeof r.item.label === 'function' ? r.item.label() : r.item.label)));
  for (let k = 0; k < gzRows.indexOf('CONTROLS'); k++) await press('down', 2);
  await press('confirm', 24);
  const controlsTop = await top();
  for (let k = 0; k < 5; k++) await press('down', 2); // SWIPE UP, SWIPE DOWN, DOUBLE TAP, RUN, SWITCHER, BUTTONS
  await press('confirm', 6);
  const hand = await ev(() => window.__sv.game.settings.controls.hand);
  await press('back', 12);
  const backTo = await top();
  await press('back', 40);
  c = await gz();
  const gzZone = await ev(() => window.__sv.game.input.joystickZone);
  check(
    gzRows.includes('CONTROLS') && controlsTop === 'ControlsScene' && hand === 'left' && backTo === 'PauseScene',
    `CONTROLS from the Green Zone's pause opens the CONTROLS screen (${controlsTop}; BUTTONS: ${hand} hand) and Back comes back to the pause (${backTo})`,
  );
  check(
    (await top()) === 'GameScene' && isLive(c) && gzZone.x > 0,
    `after CONTROLS the walk has its controls, mirrored for the left hand (joystick zone from x ${gzZone.x}; ${show(c)})`,
  );
  const radarAfter = await radar();
  check(
    radarBefore.x < radarBefore.w / 2 && radarAfter.x > radarAfter.w / 2 && Math.hypot(radarAfter.x - radarAfter.barkX, radarAfter.y - radarAfter.barkY) > 17 + radarAfter.barkR,
    `the radar went to the other side, off the mirrored BARK (radar x ${radarBefore.x} -> ${radarAfter.x}; BARK at x ${radarAfter.barkX})`,
  );
  await ev(() => window.__sv.game.updateSettings((st) => (st.controls.hand = 'right')));
  // PUSH STICK in the Green Zone: no RUN button; a full push runs and spends energy; emptied, he
  // walks on (until ENERGY.MIN_TO_RUN is back).
  rb = await runButton();
  await ev(() => window.__sv.top().player.energy.refill());
  const fresh = await thumbPush(stick.R * 1.5, 30);
  await ev(() => (window.__sv.top().player.energy.value = 8));
  const spent = await thumbPush(stick.R * 1.5, 60);
  check(
    !rb.shown && !rb.live && fresh.running && fresh.energy < 100 && spent.tired && !spent.running && spent.moving,
    `Green Zone, PUSH STICK: no RUN button (${showRun(rb)}); a full push runs (energy 100 -> ${fresh.energy.toFixed(0)}), and out of energy he walks (tired ${spent.tired}, running ${spent.running})`,
  );
  await ev(() => {
    delete window.__svStick;
    window.__sv.game.input.usingTouch = false;
  });
  await setRun(runBefore);
  await ev(() => {
    window.__sv.flow.toTitle();
    window.__sv.game.loop.start();
  });
  return fails;
}

/**
 * Watson's dirty trick (systems/combat/dirtyTrick.ts) in the 4.3 and 6.3 errands, every way it can
 * go: he sets off, a bark in the squat stops him (no pile), left alone he leaves one pile (no
 * store, no heart), Zampanò walking into it recoils (once per entry, never while knocked about),
 * a knockdown and the walk's end clear the piles. Played by steps with the loop stopped (no
 * wall-clock waits). Returns the number of failures.
 */
async function trickChecks(page) {
  let fails = 0;
  const check = (ok, what) => {
    if (!ok) fails++;
    console.log(`${ok ? 'ok  ' : 'FAIL'} trick: ${what}`);
  };
  const ev = (fn, arg) => page.evaluate(fn, arg);
  const steps = (n) => ev((n) => window.__sv.step(n), n);
  /** The walk under way (unwrapped), its fight and the tricking foe, read in the page. */
  const S = `(() => {
    const s = window.__sv.top();
    let c = s.current;
    while (c && c.constructor.name === 'ResumeStep') c = c.inner;
    const cb = c && c.combat;
    const w = cb && cb.foes.find((a) => a.foe && a.foe.trick);
    return { s, c, cb, w, p: s.player };
  })()`;
  const state = () =>
    ev((S) => {
      const { s, c, cb, w, p } = eval(S);
      if (!w) return null;
      const k = w.foe.trick;
      return {
        name: w.label,
        key: w.animator && w.animator.key,
        foes: cb.foes.length,
        phase: k.phase,
        t: k.t,
        left: k.left,
        spot: k.spot,
        hp: w.foe.hp,
        routed: w.foe.routed,
        piles: cb.pileSpots,
        anim: w.animator && w.animator.anim,
        rate: w.animator && w.animator.speed,
        stores: cb.pickupSpots ? cb.pickupSpots() : [],
        health: cb.health,
        collected: c.w.collected,
        poops: s.world.entities.filter((e) => e.kind === 'poop').length,
        pstate: p.state,
        p: { x: p.gx, y: p.gy },
        yucks: window.__svYucks || 0,
      };
    }, S);
  const until = async (ok, n = 200) => {
    for (let k = 0; k < n; k++) {
      const st = await state();
      if (st && ok(st)) return st;
      await steps(1);
    }
    return null;
  };
  /** Zampanò `r` tiles from Watson on open ground, at the first of 16 bearings that sets him off. */
  const setOff = async (r = 3.6) => {
    for (let k = 0; k < 16; k++) {
      const placed = await ev(
        ([S, k, r]) => {
          const { s, w, p } = eval(S);
          const map = s.world.map;
          const ang = (k / 16) * Math.PI * 2;
          const x = w.gx + Math.cos(ang) * r;
          const y = w.gy + Math.sin(ang) * r;
          if (!map.isWalkable(Math.floor(x), Math.floor(y)) || map.circleBlocked(x, y, 0.4)) return false;
          p.setPosition(x, y);
          s.world.snapCamera();
          return true;
        },
        [S, k, r],
      );
      if (!placed) continue;
      const go = await until((st) => st.phase === 'go', 36);
      if (go) return go;
    }
    return null;
  };
  /** Zampanò far off (Watson goes home), the trick's timer run down. */
  const away = async () => {
    await ev((S) => {
      const { s, w, p } = eval(S);
      const st = s.marker('S');
      p.setPosition(st.x, st.y);
      s.world.snapCamera();
      w.foe.trick.t = 0;
    }, S);
    await steps(4);
  };
  /** Counts the yucks (the walk's own method, wrapped). */
  const countYucks = () =>
    ev((S) => {
      const { cb } = eval(S);
      window.__svYucks = 0;
      const own = cb.yuck;
      cb.yuck = function (...a) {
        window.__svYucks++;
        return own.apply(this, a);
      };
    }, S);
  /** Story: skip until the current walk has a tricking foe. */
  const toTrick = async (id) => {
    await ev((id) => window.__sv.flow.story.debugPlay(id), id);
    await steps(30);
    for (let k = 0; k < 120; k++) {
      if (await state()) return true;
      await ev(() => window.__sv.top().debugSkip?.());
      await steps(6);
    }
    return false;
  };

  await ev(() => {
    localStorage.clear();
    window.__sv.game.loop.stop();
    window.__sv.flow.story.debugReset();
  });
  check(await toTrick('4.3'), '4.3: the errand has a tricking foe');
  let st = await state();
  check(st && st.name === 'errand43-4' && st.key === 'watsonKnight' && st.foes === 6, `4.3: he is Watson in arms, one of six (${st && `${st.name} ${st.key} ${st.foes}`})`);
  await countYucks();

  // (a) He sets off for a spot beside a store, on screen, clear of every store.
  st = await setOff();
  check(!!st, '4.3: Zampanò a few tiles off: he sets off (go)');
  if (st) {
    const near = Math.min(...st.stores.map((q) => Math.hypot(q.x - st.spot.x, q.y - st.spot.y)));
    const seen = Math.hypot(st.p.x - st.spot.x, st.p.y - st.spot.y);
    check(near >= 1.3 - 1e-6 && seen <= 4.6 + 1e-6, `4.3: the spot is clear of the stores (${near.toFixed(2)}) and on screen (${seen.toFixed(2)})`);
    // (b) A bark in the squat: no pile.
    const sq = await until((x) => x.phase === 'squat', 200);
    check(!!sq, '4.3: he squats on the spot');
    if (sq) {
      await ev((S) => {
        const { s, w, p } = eval(S);
        const k = w.foe.trick;
        const dx = w.gx - k.target.x;
        const dy = w.gy - k.target.y;
        const l = Math.hypot(dx, dy) || 1;
        p.setPosition(w.gx + (dx / l) * 1.2, w.gy + (dy / l) * 1.2);
        window.__sv.game.input.trigger('bark');
        void s;
      }, S);
      await steps(2);
      st = await state();
      check(st && st.phase === 'ready' && st.piles.length === 0 && st.poops === 0 && Math.abs(st.hp - 0.5) < 1e-6 && !st.routed, `4.3: a bark in the squat stops him: no pile, hp ${st && st.hp} (${st && st.phase})`);
    }
  }

  // (c) Left alone: one pile, no store taken, no heart lost.
  await away();
  st = await setOff();
  const before = st && { collected: st.collected, health: st.health };
  const dropped = st && (await until((x) => x.piles.length === 1, 300));
  check(
    !!dropped && dropped.left === 1 && dropped.collected === before.collected && dropped.health === before.health && dropped.poops === 1,
    `4.3: left alone, one pile (${dropped && dropped.piles.length}, left ${dropped && dropped.left}, poops ${dropped && dropped.poops}), no store, no heart`,
  );
  if (dropped) {
    // No more swings: only the pile hurts here.
    await ev((S) => {
      const { w } = eval(S);
      w.foe.cooldown = 1e9;
    }, S);
    const pile = dropped.piles[0];
    const put = (dx, dy) =>
      ev(
        ([S, x, y]) => {
          const { p } = eval(S);
          p.setPosition(x, y);
        },
        [S, pile.x + dx, pile.y + dy],
      );
    // (d) Walking into it: a yuck, a flinch, no heart; once per entry.
    await put(1, 0);
    await steps(30);
    const h0 = (await state()).health;
    await put(0.1, 0);
    await steps(2);
    st = await state();
    check(st.yucks === 1 && st.pstate === 'hurt' && st.health === h0 && st.piles.length === 1, `4.3: stepped in: a yuck (${st.yucks}), a flinch (${st.pstate}), hearts kept (${st.health}/${h0})`);
    await steps(40);
    await put(0.1, 0);
    await steps(3);
    st = await state();
    check(st.yucks === 2, `4.3: out and back in: another (${st.yucks})`);
    // Held in it, through the flinch and after: no more.
    await steps(40);
    await put(0.1, 0);
    await steps(1);
    for (let k = 0; k < 40; k++) {
      await put(0.1, 0);
      await steps(1);
    }
    st = await state();
    check(st.yucks === 3, `4.3: standing in it: one, then no more (${st.yucks})`);
    // (e) Knocked about (a flinch of his own) as he lands in it: no yuck, not even once he is free.
    await put(1, 0);
    await steps(30);
    await ev((S) => eval(S).p.startAction('hurt', 0.5), S);
    for (let k = 0; k < 50; k++) {
      await put(0.1, 0);
      await steps(1);
    }
    st = await state();
    check(st.yucks === 3 && st.pstate !== 'hurt', `4.3: landed in it while not free: none, even once free (${st.yucks}, ${st.pstate})`);
    // (f) A knockdown in his next squat clears the piles, gives him his tricks back and ends the
    // squat (not played on at his start).
    await away();
    const sq2 = (await setOff()) && (await until((x) => x.phase === 'squat' && x.anim === 'poop', 200));
    check(!!sq2 && sq2.rate !== 1, `4.3: a second trick: he squats (${sq2 && `${sq2.anim} x${sq2.rate.toFixed(2)}`})`);
    await ev((S) => eval(S).cb.onKnockedDown(), S);
    await steps(2);
    st = await state();
    check(st.piles.length === 0 && st.poops === 0 && st.phase === 'ready' && st.left === 2, `4.3: knocked down: no pile (${st.piles.length}, ${st.poops}), tricks back (${st.left})`);
    check(st.anim !== 'poop' && st.rate === 1, `4.3: knocked down in the squat: the squat ends (${st.anim} x${st.rate})`);
  }
  // (g) The walk's end mid-squat, with a pile down: no pile left behind.
  await away();
  st = await setOff();
  const one = st && (await until((x) => x.piles.length === 1, 300));
  let mid = null;
  if (one) {
    await away();
    mid = (await setOff()) && (await until((x) => x.phase === 'squat', 200));
  }
  await ev(() => window.__sv.top().debugSkip());
  await steps(4);
  const poopsLeft = await ev(() => window.__sv.top().world.entities.filter((e) => e.kind === 'poop').length);
  check(!!one && !!mid && poopsLeft === 0, `4.3: the walk skipped mid-squat (${mid ? mid.phase : 'no squat'}) with a pile down: none left (${poopsLeft})`);

  // (h) 6.3: Watson by the road under the town.
  check(await toTrick('6.3'), '6.3: the errand has a tricking foe');
  st = await state();
  check(st && st.name === 'errand63-1' && st.key === 'watsonKnight' && st.foes === 4, `6.3: Watson, one of four (${st && `${st.name} ${st.key} ${st.foes}`})`);
  st = await setOff();
  const six = st && (await until((x) => x.piles.length === 1, 300));
  check(!!six && six.poops === 1, '6.3: he sets off and, left alone, leaves one pile');
  await ev(() => window.__sv.game.loop.start());
  return fails;
}

async function tollChecks(page) {
  let fails = 0;
  const check = (ok, what) => {
    if (!ok) fails++;
    console.log(`${ok ? 'ok  ' : 'FAIL'} toll: ${what}`);
  };
  const errors = [];
  const onError = (e) => errors.push(e.message);
  page.on('pageerror', onError);
  const ev = (fn, arg) => page.evaluate(fn, arg);
  const steps = (n) => ev((n) => window.__sv.step(n), n);
  // The numbers the checks read (config/combat.ts COMBAT.TOLL; the eat clip lasts 0.88 s).
  const TOLL = { MIN: 2.4, RANGE: 6, REACH: 5, STAND: 0.6, TARGET_MIN: 2.5, SEEN: 4.6, COOLDOWN: 8, FIRST: 3, RATE: (2 * 0.88) / 1.5 };
  /** The walk under way (unwrapped), its fight and the toll-taking foe, read in the page. */
  const S = `(() => {
    const s = window.__sv.top();
    let c = s.current;
    while (c && c.constructor.name === 'ResumeStep') c = c.inner;
    const cb = c && c.combat;
    const w = cb && cb.foes.find((a) => a.foe && a.foe.toll);
    return { s, c, cb, w, p: s.player };
  })()`;
  const state = () =>
    ev((S) => {
      const { s, c, cb, w, p } = eval(S);
      if (!w) return null;
      const k = w.foe.toll;
      const st = s.state;
      return {
        name: w.label,
        key: w.animator && w.animator.key,
        foes: cb.foes.length,
        phase: k.phase,
        t: k.t,
        target: { ...k.target },
        stand: { ...k.stand },
        hp: w.foe.hp,
        routed: w.foe.routed,
        anim: w.animator && w.animator.anim,
        rate: w.animator && w.animator.speed,
        spare: cb.tollStores ? cb.tollStores.spare() : [],
        taken: cb.tollsTaken,
        collected: c.w.collected,
        need: c.need,
        remaining: c.pickups.length,
        saved: JSON.stringify({ c: st.completed, m: st.meters, f: st.flags, b: st.book, a: st.abilities, coins: st.coins }),
        notices: [...(window.__svNotices || [])],
        said: [...(window.__svSaid || [])],
        health: cb.health,
        foe: { x: w.gx, y: w.gy },
        p: { x: p.gx, y: p.gy },
      };
    }, S);
  const until = async (ok, n = 200) => {
    for (let k = 0; k < n; k++) {
      const st = await state();
      if (st && ok(st)) return st;
      await steps(1);
    }
    return null;
  };
  /** As `until`, with a trace of each change of phase (and his feet every 30 steps), for a failure's message. */
  const traced = async (ok, n = 200) => {
    const log = [];
    let last = '';
    for (let k = 0; k < n; k++) {
      const st = await state();
      if (!st) break;
      const f = (q) => `${q.x.toFixed(1)},${q.y.toFixed(1)}`;
      if (st.phase !== last || k % 30 === 0) log.push(`${k}:${st.phase} t${st.t.toFixed(2)} at ${f(st.foe)} stand ${f(st.stand)} store ${f(st.target)} p ${f(st.p)} ${st.anim}`);
      last = st.phase;
      if (ok(st)) return { st, log: log.join(' | ') };
      await steps(1);
    }
    return { st: null, log: log.join(' | ') };
  };
  /**
   * Zampanò placed so that Bagnaskiz sets off (his clock run down): round a spare store (the
   * nearest his home first), inside the fight's leash, the store on screen; Bagnaskiz at his home,
   * where he stood when this was called, or two tiles from the store, at a toll's distance from
   * Zampanò (he is put back there each time: he chases Zampanò meanwhile).
   */
  let lastWhy = '';
  const setOff = async () => {
    // A toll already under way: that one (its take over first, if he is taking).
    const now = await state();
    if (now && now.phase === 'go') return now;
    if (now && now.phase === 'take') await until((st) => st.phase === 'ready', 200);
    const spots = await ev(
      ([S, T]) => {
        const { s, cb, w } = eval(S);
        const map = s.world.map;
        const h = cb.snapshots.find((x) => x.actor === w).at;
        const leash = cb.def.leash ?? Infinity;
        const open = (x, y) => map.isWalkable(Math.floor(x), Math.floor(y)) && !map.circleBlocked(x, y, 0.4);
        const out = [];
        const stores = cb.tollStores
          .spare()
          .filter((q) => Math.hypot(q.x - h.x, q.y - h.y) < leash + T.SEEN)
          .sort((a, b) => Math.hypot(a.x - h.x, a.y - h.y) - Math.hypot(b.x - h.x, b.y - h.y));
        for (const q of stores) {
          // Where Bagnaskiz may stand: his home, where he is, or two tiles from the store.
          const ats = [{ x: h.x, y: h.y }, { x: w.gx, y: w.gy }];
          for (let b = 0; b < 8; b++) ats.push({ x: q.x + Math.cos((b / 8) * Math.PI * 2) * 2, y: q.y + Math.sin((b / 8) * Math.PI * 2) * 2 });
          for (const r of [3, 3.6, 2.8, 4.2]) {
            for (let k = 0; k < 16; k++) {
              const ang = (k / 16) * Math.PI * 2;
              const x = q.x + Math.cos(ang) * r;
              const y = q.y + Math.sin(ang) * r;
              if (Math.hypot(x - h.x, y - h.y) >= leash - 0.3 || !open(x, y)) continue;
              const at = ats.find((a) => {
                const d = Math.hypot(x - a.x, y - a.y);
                return Math.hypot(q.x - a.x, q.y - a.y) <= T.REACH - 0.1 && d >= T.MIN + 0.2 && d <= T.RANGE - 0.3 && open(a.x, a.y);
              });
              if (at) out.push({ at, q: { x: q.x, y: q.y }, x, y });
            }
          }
        }
        return out;
      },
      [S, TOLL],
    );
    for (const spot of spots) {
      const placed = await ev(
        ([S, spot]) => {
          const { s, w, p } = eval(S);
          if (w.foe.toll.phase !== 'ready') return false;
          const was = { x: p.gx, y: p.gy };
          p.setPosition(spot.x, spot.y);
          s.world.snapCamera();
          // Only a store on screen sets him off (storesInView): the view is narrow upright.
          const v = s.world.camera.viewRect();
          const sx = (spot.q.x - spot.q.y) * 16;
          const sy = (spot.q.x + spot.q.y) * 8;
          if (sx < v.x + 24 || sx > v.x + v.w - 24 || sy < v.y + 24 || sy > v.y + v.h - 24) {
            p.setPosition(was.x, was.y);
            s.world.snapCamera();
            return false;
          }
          w.foe.toll.t = 0;
          w.setPosition(spot.at.x, spot.at.y);
          return true;
        },
        [S, spot],
      );
      if (!placed) continue;
      const go = await until((st) => st.phase === 'go', 36);
      if (go) return go;
    }
    // Why not (for the failure's message): the first spot again, one step, the gate's inputs.
    if (spots.length) {
      const spot = spots[0];
      lastWhy = await ev(
        ([S, spot]) => {
          const { s, cb, w, p } = eval(S);
          w.foe.toll.t = 0;
          w.setPosition(spot.at.x, spot.at.y);
          p.setPosition(spot.x, spot.y);
          s.world.snapCamera();
          const v = s.world.camera.viewRect();
          const spare = cb.tollStores.spare();
          const inView = spare.filter((q) => {
            const sx = (q.x - q.y) * 16;
            const sy = (q.x + q.y) * 8;
            return sx >= v.x + 18 && sx <= v.x + v.w - 18 && sy >= v.y + 18 && sy <= v.y + v.h - 18;
          });
          const h = cb.snapshots.find((x) => x.actor === w).at;
          const f = w.foe;
          const others = cb.foes.filter((a) => a !== w).map((a) => `${a.label}:${a.foe.routed ? 'R' : ''}${a.foe.rush ? a.foe.rush.phase : ''}${a.foe.trick ? a.foe.trick.phase : ''}`);
          return JSON.stringify({ phase: f.toll.phase, t: f.toll.t, stun: f.stun, windup: f.windup, routed: f.routed, d: Math.hypot(p.gx - w.gx, p.gy - w.gy).toFixed(2), leash: cb.def.leash, pHome: Math.hypot(p.gx - h.x, p.gy - h.y).toFixed(2), spare: spare.length, inView: inView.length, view: v, taken: cb.tollsTaken, ctrl: p.controllable, health: cb.health, others, active: !!s.state });
        },
        [S, spot],
      );
      await steps(1);
      lastWhy += ' -> ' + (await ev((S) => { const { w } = eval(S); return `${w.foe.toll.phase} t${w.foe.toll.t.toFixed(2)} stun${w.foe.stun.toFixed(2)}`; }, S));
    } else lastWhy = 'no spot';
    return null;
  };
  /** Zampanò far off (Bagnaskiz goes home), his swing held off, the toll's clock run down. */
  const away = async () => {
    await ev((S) => {
      const { s, w, p } = eval(S);
      const st = s.marker('S');
      p.setPosition(st.x, st.y);
      s.world.snapCamera();
      if (w.foe.toll.phase === 'ready') w.foe.toll.t = 0;
    }, S);
    await steps(4);
  };
  /** Zampanò 1.2 tiles from him, on the far side from the store, and a bark. */
  const barkAt = () =>
    ev((S) => {
      const { w, p } = eval(S);
      const k = w.foe.toll;
      const dx = w.gx - k.target.x;
      const dy = w.gy - k.target.y;
      const l = Math.hypot(dx, dy) || 1;
      p.setPosition(w.gx + (dx / l) * 1.2, w.gy + (dy / l) * 1.2);
      window.__sv.game.input.trigger('bark');
    }, S);
  /** The scene's notices and popups, recorded (its own methods, wrapped). */
  const listen = () =>
    ev(() => {
      const s = window.__sv.top();
      window.__svNotices = [];
      window.__svSaid = [];
      if (s.__tollWrapped) return;
      s.__tollWrapped = true;
      const notice = s.notice;
      s.notice = function (text, ...a) {
        window.__svNotices.push(text);
        return notice.call(this, text, ...a);
      };
      const say = s.say;
      s.say = function (text, at, color, ...a) {
        window.__svSaid.push({ text, color });
        return say.call(this, text, at, color, ...a);
      };
    });
  /** Story: skip until the current walk has a toll-taking foe. */
  const toToll = async (id) => {
    await ev((id) => window.__sv.flow.story.debugPlay(id), id);
    await steps(30);
    for (let k = 0; k < 120; k++) {
      if (await state()) {
        await listen();
        return true;
      }
      await ev(() => window.__sv.top().debugSkip?.());
      await steps(6);
    }
    return false;
  };
  /** The walk skipped mid-take (or, `take` false, whatever he is doing): no page error, his errand's foes gone. */
  const skipMidTake = async (id, seed, take = true) => {
    await away();
    const mid = take ? (await setOff()) && (await until((x) => x.phase === 'take', 200)) : await state();
    await ev(() => window.__sv.top().debugSkip());
    await steps(6);
    const left = await ev((seed) => [...window.__sv.top().actors.keys()].filter((n) => n.startsWith(`errand${seed}-`)).length, seed);
    check(!!mid && left === 0 && errors.length === 0, `${id}: the walk skipped mid-take (${mid ? mid.phase : 'no take'}): his errand's foes gone (${left}), no error (${errors.join(' | ')})`);
  };

  await ev(() => {
    localStorage.clear();
    window.__sv.game.loop.stop();
    window.__sv.flow.story.debugReset();
  });

  // 6.1: Bagnaskiz among the strays of Zara.
  check(await toToll('6.1'), '6.1: the errand has a toll-taking foe');
  let st = await state();
  check(st && st.name === 'errand61-0' && st.key === 'bagnaskiz' && st.foes === 6, `6.1: he is Bagnaskiz, one of six (${st && `${st.name} ${st.key} ${st.foes}`})`);

  // (a) He sets off for a spare store on screen, and stands over it; left alone, he takes it.
  st = await setOff();
  check(!!st, '6.1: Zampanò a few tiles off: he sets off (go)');
  if (st) {
    const inSpare = st.spare.some((q) => Math.abs(q.x - st.target.x) < 1e-6 && Math.abs(q.y - st.target.y) < 1e-6);
    const stand = Math.hypot(st.stand.x - st.target.x, st.stand.y - st.target.y);
    const dp = Math.hypot(st.p.x - st.target.x, st.p.y - st.target.y);
    check(inSpare && Math.abs(stand - TOLL.STAND) < 1e-6 && dp >= TOLL.TARGET_MIN - 1e-6 && dp <= TOLL.SEEN + 1e-6, `6.1: a spare store (${inSpare}), his stand over it (${stand.toFixed(2)}), on screen (${dp.toFixed(2)})`);
    // Played alone (debugPlay) he has no sword yet: the bark-only notice; in the campaign, the other.
    check(st.notices.filter((n) => n.startsWith("BAGNASKIZ'S TOLL")).length === 1, `6.1: the toll told once (${st.notices.join(' / ')})`);
    const before = st;
    const take = await until((x) => x.phase === 'take' && x.anim === 'eat', 200);
    check(!!take && Math.abs(take.rate - TOLL.RATE) < 0.02, `6.1: on the stand, his paw over it (${take && `${take.anim} x${take.rate.toFixed(3)}`})`);
    const done = take && (await until((x) => x.phase === 'ready', 200));
    if (done) await steps(80);
    st = await state();
    const gone = st && !st.spare.some((q) => Math.abs(q.x - before.target.x) < 1e-6 && Math.abs(q.y - before.target.y) < 1e-6);
    check(
      !!done && st.taken === 1 && st.remaining === before.remaining - 1 && st.collected === before.collected && st.saved === before.saved && gone,
      `6.1: taken: one toll (${st && st.taken}), a store gone (${st && st.remaining}/${before.remaining}), none counted (${st && st.collected}), nothing saved changed (${st && st.saved === before.saved})`,
    );
    check(st && st.notices.filter((n) => n.startsWith('HE TOOK HIS TOLL')).length === 1 && st.said.some((x) => x.text === 'THE USUAL APOLOGY.' && x.color === '#a77bff'), `6.1: told once, his line said in violet`);
  }

  // (b) A bark in the take stops it: the store stays.
  await away();
  st = await setOff();
  let tr = st ? await traced((x) => x.phase === 'take', 200) : { st: null, log: `no set-off: ${lastWhy}` };
  let take = tr.st;
  if (take) {
    await barkAt();
    await steps(2);
    st = await state();
    check(
      st.phase === 'ready' && Math.abs(st.t - TOLL.COOLDOWN) < 0.1 && st.taken === take.taken && st.remaining === take.remaining && st.anim !== 'eat',
      `6.1: a bark in the take stops him (${st.phase}, wait ${st.t.toFixed(2)}): no store taken (${st.taken}, ${st.remaining}/${take.remaining}), the paw off (${st.anim})`,
    );
  } else check(false, `6.1: a second toll reaches the take (${tr.log})`);

  // (c) Zampanò on the store first: foiled, and the store is his.
  await away();
  await steps(70);
  st = await setOff();
  if (st) {
    await ev((S) => {
      const { w, p } = eval(S);
      p.setPosition(w.foe.toll.target.x, w.foe.toll.target.y);
    }, S);
    await steps(1);
    const after = await state();
    check(after.phase === 'ready' && after.collected === st.collected + 1 && after.taken === st.taken, `6.1: Zampanò on the store first: foiled (${after.phase}), his to count (${after.collected}/${st.collected}), no toll (${after.taken})`);
  } else check(false, '6.1: a third toll sets off');

  // (d) Knocked down in the take: the paw off, the store kept, the toll's count kept, his clock back to FIRST.
  await away();
  st = await setOff();
  tr = st ? await traced((x) => x.phase === 'take' && x.anim === 'eat', 200) : { st: null, log: `no set-off: ${lastWhy}` };
  take = tr.st;
  if (take) {
    await ev((S) => eval(S).c.combat.onKnockedDown(), S);
    await steps(2);
    st = await state();
    check(
      st.anim !== 'eat' && st.rate === 1 && st.remaining === take.remaining && st.taken === take.taken && st.phase === 'ready' && st.t > TOLL.FIRST - 0.1,
      `6.1: knocked down in the take: the paw off (${st.anim} x${st.rate}), the store kept (${st.remaining}/${take.remaining}), tolls kept (${st.taken}), clock ${st.t.toFixed(2)}`,
    );
  } else check(false, `6.1: a fourth toll reaches the take (${tr.log})`);

  // (e) Routed in the take: he runs, the store stays, his own line.
  await away();
  st = await setOff();
  tr = st ? await traced((x) => x.phase === 'take', 200) : { st: null, log: `no set-off: ${lastWhy}` };
  take = tr.st;
  if (take) {
    await ev((S) => {
      eval(S).w.foe.hp = 0.5;
    }, S);
    await barkAt();
    await steps(2);
    st = await state();
    check(
      st.routed && st.anim !== 'eat' && st.remaining === take.remaining && st.said.some((x) => x.text === 'SEE YOU AT THE BOWL.' && x.color === '#a77bff'),
      `6.1: routed in the take: he runs (${st.routed}, ${st.anim}), the store stays (${st.remaining}/${take.remaining}), "SEE YOU AT THE BOWL."`,
    );
  } else check(false, `6.1: a fifth toll reaches the take (${tr.log})`);
  await steps(120);

  // (f) 2.2: two spare alms, one toll; then none, however long he stays near.
  check(await toToll('2.2'), '2.2: the errand has a toll-taking foe');
  st = await state();
  check(st && st.name === 'errand22-1' && st.key === 'bagnaskiz' && st.foes === 4, `2.2: he is Bagnaskiz among the cutpurses, one of four (${st && `${st.name} ${st.key} ${st.foes}`})`);
  st = await setOff();
  check(!!st && st.notices.some((n) => n === "BAGNASKIZ'S TOLL: BARK, OR TAKE IT FIRST"), `2.2: no sword yet: the bark-only notice (${st && st.notices.join(' / ')})`);
  const two = st && (await until((x) => x.taken === 1, 400));
  check(!!two && two.spare.length === 0 && two.remaining - (two.need - two.collected) === 1, `2.2: one toll taken (${two && two.taken}), none spare after it (${two && two.spare.length}), one over the quota (${two && two.remaining - (two.need - two.collected)})`);
  if (two) {
    let went = false;
    for (let k = 0; k < 60 && !went; k++) {
      await ev(
        ([S, k]) => {
          const { s, w, p } = eval(S);
          const map = s.world.map;
          for (let b = 0; b < 16; b++) {
            const ang = ((k + b) / 16) * Math.PI * 2;
            const x = w.gx + Math.cos(ang) * 3.6;
            const y = w.gy + Math.sin(ang) * 3.6;
            if (!map.isWalkable(Math.floor(x), Math.floor(y)) || map.circleBlocked(x, y, 0.4)) continue;
            p.setPosition(x, y);
            return;
          }
        },
        [S, k],
      );
      await steps(10);
      went = (await state()).phase !== 'ready';
    }
    check(!went, '2.2: 600 steps near him with one store over the quota: no other toll');
  }
  // No toll left to take here: the walk skipped as it stands.
  await skipMidTake('2.2', 22, false);

  // (g) 7.9: crowned; two tolls at most; one bully move at a time with Jack.
  check(await toToll('7.9'), '7.9: the errand has a toll-taking foe');
  st = await state();
  check(st && st.name === 'errand79-5' && st.key === 'bagnaskizEmperor' && st.foes === 7, `7.9: he is Bagnaskiz crowned, one of seven (${st && `${st.name} ${st.key} ${st.foes}`})`);
  // Jack's run-up held while the toll is under way.
  st = await setOff();
  let held = !!st;
  if (st) {
    for (let k = 0; k < 120; k++) {
      const jack = await ev(
        ([S, k]) => {
          const { s, cb, w, p } = eval(S);
          const j = cb.foes.find((a) => a.label === 'errand79-0');
          if (w.foe.toll.phase === 'ready') return null;
          if (j.foe.rush.phase === 'ready') j.foe.rush.t = 0;
          const map = s.world.map;
          for (let b = 0; b < 16; b++) {
            const ang = ((k + b) / 16) * Math.PI * 2;
            const x = j.gx + Math.cos(ang) * 3;
            const y = j.gy + Math.sin(ang) * 3;
            if (!map.isWalkable(Math.floor(x), Math.floor(y)) || map.circleBlocked(x, y, 0.4)) continue;
            // Never on his store (that would end the toll, not test the gate).
            if (Math.hypot(x - w.foe.toll.target.x, y - w.foe.toll.target.y) < 1) continue;
            p.setPosition(x, y);
            break;
          }
          return j.foe.rush.phase;
        },
        [S, k],
      );
      if (jack === null) break;
      if (jack !== 'ready') held = false;
      await steps(1);
    }
  }
  check(held, `7.9: Jack's run-up waits while the toll is under way${st ? '' : ` (no set-off: ${lastWhy})`}`);
  /** The `n`-th way to set him by a spare store (he 1.5 off it, Zampanò 3.2 off it, within the leash): false when there is none. */
  const byStore = (n) =>
    ev(
      ([S, n]) => {
        const { s, cb, w, p } = eval(S);
        const map = s.world.map;
        const home = cb.snapshots.find((x) => x.actor === w).at;
        const free = (x, y) => map.isWalkable(Math.floor(x), Math.floor(y)) && !map.circleBlocked(x, y, 0.4);
        let k = 0;
        for (const q of cb.tollStores.spare()) {
          if (Math.hypot(q.x - home.x, q.y - home.y) > 9) continue;
          for (let a = 0; a < 8; a++)
            for (let b = 0; b < 8; b++) {
              const fx = q.x + Math.cos((a / 8) * Math.PI * 2) * 1.5;
              const fy = q.y + Math.sin((a / 8) * Math.PI * 2) * 1.5;
              const px = q.x + Math.cos((b / 8) * Math.PI * 2) * 3.2;
              const py = q.y + Math.sin((b / 8) * Math.PI * 2) * 3.2;
              const d = Math.hypot(fx - px, fy - py);
              if (!free(fx, fy) || !free(px, py) || d < 2.6 || d > 5.5 || Math.hypot(px - home.x, py - home.y) > 6.5) continue;
              if (k++ < n) continue;
              w.setPosition(fx, fy);
              p.setPosition(px, py);
              s.world.snapCamera();
              if (w.foe.toll.phase === 'ready') w.foe.toll.t = 0;
              return true;
            }
        }
        return false;
      },
      [S, n],
    );
  // ...and the toll waits while Jack's run-up or run is. Jack's real run-up, held (its clock
  // stopped); Bagnaskiz set by a spare store with Zampanò in reach, his clock run down, every step
  // for 30: no toll. Then the control, the same placing with the run-up over: the toll must set
  // off, or the wait would prove nothing (the review). The first placing that passes the control.
  await away();
  let wound = false;
  for (let k = 0; k < 300 && !wound; k++) {
    wound = await ev(
      ([S, k]) => {
        const { s, cb, p } = eval(S);
        const j = cb.foes.find((a) => a.label === 'errand79-0');
        if (j.foe.rush.phase === 'windup') {
          j.foe.rush.t = 1e9;
          return true;
        }
        if (j.foe.rush.phase === 'ready') j.foe.rush.t = 0;
        const map = s.world.map;
        const ang = (k / 16) * Math.PI * 2;
        const x = j.gx + Math.cos(ang) * 3;
        const y = j.gy + Math.sin(ang) * 3;
        if (map.isWalkable(Math.floor(x), Math.floor(y)) && !map.circleBlocked(x, y, 0.4)) p.setPosition(x, y);
        return false;
      },
      [S, k],
    );
    if (!wound) await steps(1);
  }
  check(wound, "7.9: Jack's run-up seen (and held)");
  /** Jack's run-up held ('windup', its clock stopped) or over ('ready', none to come). */
  const jackRush = (phase) =>
    ev(
      ([S, phase]) => {
        const { cb } = eval(S);
        const r = cb.foes.find((a) => a.label === 'errand79-0').foe.rush;
        r.phase = phase;
        r.t = 1e9;
      },
      [S, phase],
    );
  let gate = null;
  for (let n = 0; wound && n < 60 && !gate; n++) {
    let waited = true;
    let placed = true;
    for (let k = 0; k < 30 && placed; k++) {
      placed = await byStore(n);
      await steps(1);
      const st = await state();
      if (st.phase !== 'ready') waited = false;
    }
    if (!placed) break;
    // The control: the run-up over, the same placing.
    await jackRush('ready');
    let went = false;
    for (let k = 0; k < 3 && !went; k++) {
      await byStore(n);
      await steps(1);
      went = (await state()).phase === 'go';
    }
    if (went) gate = { n, waited };
    else await jackRush('windup');
  }
  check(!!gate && gate.waited, `7.9: the toll waits while Jack's run-up is under way, 30 steps by a spare store, and sets off once it is over (placing ${gate && gate.n})`);
  // Jack held off for the rest ('ready', his clock stopped), even if the check above failed with
  // him held in his run-up: only the tolls here (the review). The control's toll ends first.
  await jackRush('ready');
  await until((x) => x.phase === 'ready', 400);
  // Two tolls, then none although stores are still spare. His home has one store in reach; the
  // second toll comes once he has chased Zampanò elsewhere: here he is put by another spare store.
  await away();
  for (let n = 0; n < 60 && (await state()).taken < 2; n++) {
    if (!(await byStore(n))) break;
    const go = await until((x) => x.phase === 'go', 36);
    if (go) await until((x) => x.phase === 'ready', 400);
  }
  await steps(80);
  st = await state();
  const over = st.remaining - (st.need - st.collected);
  check(st.taken === 2 && st.spare.length === 0 && over >= 2 && st.said.some((x) => x.text === 'AND THE OTHER ONE.'), `7.9: two tolls (${st.taken}), then none (${st.spare.length}) with ${over} still over the quota; "AND THE OTHER ONE."`);
  // Two tolls taken: none left; the walk skipped as it stands.
  await skipMidTake('7.9', 79, false);

  // (h) 3.2 and 5.2: the foe and one toll set off.
  for (const [id, name, foes] of [
    ['3.2', 'errand32-1', 6],
    ['5.2', 'errand52-2', 6],
  ]) {
    check(await toToll(id), `${id}: the errand has a toll-taking foe`);
    st = await state();
    check(st && st.name === name && st.key === 'bagnaskiz' && st.foes === foes, `${id}: he is Bagnaskiz, one of ${foes} (${st && `${st.name} ${st.key} ${st.foes}`})`);
    st = await setOff();
    check(!!st, `${id}: he sets off for a store`);
    await skipMidTake(id, id === '3.2' ? 32 : 52);
  }
  check(errors.length === 0, `no page error (${errors.join(' | ')})`);
  page.off('pageerror', onError);
  await ev(() => window.__sv.game.loop.start());
  return fails;
}

async function keyChecks(page) {
  let fails = 0;
  const check = (ok, what) => {
    if (!ok) fails++;
    console.log(`${ok ? 'ok  ' : 'FAIL'} keys: ${what}`);
  };
  const errors = [];
  const onError = (e) => errors.push(e.message);
  page.on('pageerror', onError);
  /**
   * The scene, and the mini-game it is running: its buttons, the highlighted one, the letter's
   * words, the rumour's pieces placed, and whether its guard is over (`ready`: the word games drop
   * taps and confirm keys for STORY.CHOICE_GUARD after they start and after a change of phase); a
   * lost beat game's TRY AGAIN / GO ON (`choice`: whether they take a pick yet, their ids, the
   * highlighted one), the game's clock (`gameTime`: under 0 in the count-in) and the meters.
   */
  const state = () =>
    page.evaluate(() => {
      const top = window.__sv.top();
      if (!top.debugState) return { scene: top.constructor.name };
      const d = top.debugState();
      const g = top.current?.game;
      const ids = g?.buttons?.map((b) => b.id) ?? [];
      const k = g?.picker ? g.picker.cursor.current(ids.length) : -1;
      const c = top.current?.choice;
      const cids = c ? c.buttons.map((b) => b.id) : [];
      const ck = c ? c.picker.cursor.current(cids.length) : -1;
      return {
        scene: top.constructor.name,
        sub: d.sub,
        step: d.step,
        minis: [...d.metrics.minis],
        flags: { ...top.state.flags },
        meters: { ...top.state.meters },
        gameTime: g ? g.time : null,
        choice: c ? { live: c.live, ids: cids, lit: ck >= 0 ? cids[ck] : null } : null,
        game: g
          ? {
              name: g.constructor.name,
              ids,
              lit: k >= 0 ? ids[k] : null,
              picks: g.picks ? [...g.picks] : null,
              placed: g.placed?.length ?? null,
              ready: !(g.guardT > 0),
            }
          : null,
      };
    });
  /** Polls the state until `done` holds or `ms` have passed (a mini-game's end is held on the board STORY.MINI.OUTRO s). */
  const waitFor = async (done, ms = 4000) => {
    const until = Date.now() + ms;
    let s = await state();
    while (!done(s) && Date.now() < until) {
      await wait(50);
      s = await state();
    }
    return s;
  };
  /** Starts a sub-level and skips its steps until a mini-game runs. */
  const toMini = async (id) => {
    await page.evaluate((s) => window.__sv.flow.story.debugPlay(s), id);
    await wait(600);
    for (let k = 0; k < 40; k++) {
      const s = await state();
      if (s.step === 'MiniGameStep' && s.game) return s;
      await page.evaluate(() => window.__sv.top().debugSkip?.());
      await wait(150);
    }
    return state();
  };
  /** Presses a key, then waits (a little) for what it should do. */
  const press = async (key, done) => {
    await page.keyboard.press(key);
    await wait(50);
    return waitFor(done, 1450);
  };
  /** Waits out a word game's guard (after it starts, after a change of phase): the next confirm key counts. */
  const settle = () => waitFor((q) => !q.game || q.game.ready !== false, 2000);
  /** Won (cleanly or roughly: `<Class>:won(rough)`), and the scene has moved on. */
  const ended = (name) => (s) => s.minis.some((m) => m.startsWith(`${name}:won`)) && s.step !== 'MiniGameStep';

  // 4.1: the parade lost (nothing pressed): TRY AGAIN and GO ON under its banner, from the keys
  // only. Nothing is applied before GO ON; TRY AGAIN plays it again from the count-in; GO ON lets
  // the scene go on with the loss, its reward (Sentiment +2) applied once.
  let s = await toMini('4.1');
  check(s.game?.name === 'RhythmGame', `4.1 reaches the parade (${s.step})`);
  if (s.game?.name === 'RhythmGame') {
    const before = s.meters.sentiment;
    s = await waitFor((q) => q.choice?.live, 20000);
    check(s.choice?.ids.join() === 'retry,on' && s.minis.join() === 'RhythmGame:lost', `lost, TRY AGAIN and GO ON show under its banner (${s.choice?.ids}; ${s.minis})`);
    check(s.meters.sentiment === before, `nothing applied before GO ON (Sentiment ${before}, now ${s.meters.sentiment})`);
    check(s.choice?.lit === null, `no highlight before a key (${s.choice?.lit})`);
    s = await press('Enter', (q) => q.choice?.lit === 'retry');
    check(s.choice?.lit === 'retry' && s.step === 'MiniGameStep', `with no highlight, Enter only lights TRY AGAIN (${s.choice?.lit}; ${s.step})`);
    s = await press('Space', (q) => !q.choice);
    check(!s.choice && s.game?.name === 'RhythmGame' && s.gameTime < 0, `Space on TRY AGAIN plays it again from the count-in (${s.game?.name}, time ${s.gameTime})`);
    s = await waitFor((q) => q.choice?.live, 20000);
    check(!!s.choice?.live && s.minis.join() === 'RhythmGame:lost,RhythmGame:lost', `lost again: both buttons again (${s.choice?.ids}; ${s.minis})`);
    s = await press('ArrowRight', (q) => q.choice?.lit === 'retry');
    check(s.choice?.lit === 'retry', `an arrow shows the highlight where it is, on TRY AGAIN (${s.choice?.lit})`);
    s = await press('ArrowRight', (q) => q.choice?.lit === 'on');
    check(s.choice?.lit === 'on', `the next arrow moves it to GO ON (${s.choice?.lit})`);
    s = await press('KeyX', (q) => q.step !== 'MiniGameStep');
    check(s.step !== 'MiniGameStep' && s.minis.join() === 'RhythmGame:lost,RhythmGame:lost', `X on GO ON: the scene goes on with the loss (${s.step}; ${s.minis})`);
    check(s.meters.sentiment === Math.min(100, before + 2), `the loss's reward, once: Sentiment +2 (${before}, now ${s.meters.sentiment})`);
  }

  // 5.4: write, send, write it again with the debt named, send, hear the answer out.
  s = await toMini('5.4');
  check(s.game?.name === 'LetterGame', `5.4 reaches the letter (${s.step})`);
  if (s.game?.name === 'LetterGame') {
    s = await settle();
    check(s.game.lit === null, 'no highlight before a key (touch players see nothing new)');
    s = await press('Enter', (q) => q.game?.lit === 'send');
    check(s.game?.lit === 'send' && s.game.ids.includes('slot0'), `with no highlight, Enter only lights READ IT ALOUD AND SEND IT (${s.game?.lit}; ${s.game?.ids})`);
    s = await press('ArrowDown', (q) => q.game?.lit === 'slot0');
    check(s.game?.lit === 'slot0', `down from the last button wraps to the first word (${s.game?.lit})`);
    s = await press('ArrowUp', (q) => q.game?.lit === 'send');
    check(s.game?.lit === 'send', `up from the first button wraps to READ IT ALOUD AND SEND IT (${s.game?.lit})`);
    s = await press('Enter', (q) => q.game?.ids.includes('again'));
    check(s.game?.ids.join() === 'again,accept', `Enter sends the letter (${s.game?.ids})`);
    s = await settle();
    s = await press('ArrowUp', (q) => q.game?.lit === 'again');
    s = await press('KeyJ', (q) => q.game?.ids.includes('send'));
    check(s.game?.ids.includes('slot1'), 'J on WRITE IT AGAIN goes back to the writing table');
    s = await settle();
    s = await press('ArrowDown', (q) => q.game?.lit === 'slot1');
    s = await press('ArrowRight', (q) => q.game?.picks?.[1] === 1);
    check(s.game?.picks?.[1] === 1 && s.game.lit === 'slot1', `right on the second word steps it on to the debt (${s.game?.picks}; ${s.game?.lit})`);
    s = await press('ArrowLeft', (q) => q.game?.picks?.[1] === 0);
    check(s.game?.picks?.[1] === 0, `left steps it back (${s.game?.picks})`);
    s = await press('Space', (q) => q.game?.picks?.[1] === 1);
    check(s.game?.picks?.[1] === 1, `Space on the second word changes it to the debt (${s.game?.picks})`);
    s = await press('ArrowDown', (q) => q.game?.lit === 'slot2');
    s = await press('ArrowDown', (q) => q.game?.lit === 'send');
    s = await press('KeyX', (q) => q.game?.ids.includes('accept'));
    s = await settle();
    s = await press('Enter', ended('LetterGame'));
    check(s.flags.letter === 'named', `the debt is named (letter: ${s.flags.letter})`);
    // WERE COMPELLED, OUR DEBT TO VENICE, PENITENT: half-honest; ch5 passes LetterGame its rewards.
    check(s.flags.letterTone === 'mixed', `the letter reads half-honest (letterTone: ${s.flags.letterTone})`);
    check(ended('LetterGame')(s), `the scene moves on past the mini-game at once (${s.step}; ${s.minis})`);
  }

  // 6.2: put the pieces in order as they arrive, with the arrows and the confirm keys.
  s = await toMini('6.2');
  check(s.game?.name === 'RumourGame', `6.2 reaches the rumour (${s.step})`);
  if (s.game?.name === 'RumourGame') {
    check(s.game.lit === null, 'no highlight before a direction key');
    s = await settle();
    const confirms = ['Enter', 'Space', 'KeyJ', 'KeyX'];
    for (let k = 0; k < 120 && s.game?.name === 'RumourGame' && s.game.placed < 6; k++) {
      const { ids, lit, placed, ready } = s.game;
      const target = ids.indexOf(String(placed));
      // A placement holds the confirm keys for CHOICE_GUARD while the list reflows.
      if (!ready) s = await waitFor((q) => q.game?.ready !== false, 1000);
      else if (target < 0) {
        await wait(200);
        s = await state();
      } else if (lit === null) s = await press('ArrowDown', (q) => q.game?.lit != null);
      else if (ids.indexOf(lit) !== target) {
        const key = ids.indexOf(lit) < target ? 'ArrowDown' : 'ArrowUp';
        s = await press(key, (q) => q.game?.lit !== lit || q.game?.ids.join() !== ids.join());
      } else s = await press(confirms[placed % confirms.length], (q) => !q.game || q.game.placed !== placed);
    }
    check(s.step === 'MiniGameStep' && s.game?.placed === 6, `the whole offer held on the board before the scene goes on (${s.step}; ${s.game?.placed})`);
    // No piece was picked out of turn: a clean win, THE WHOLE OFFER on a green plate over the heading's place.
    const plate = await page.evaluate(() => {
      const b = window.__sv.top().current?.banner;
      return b ? { tone: b.tone, sub: b.subText, y: b.rect.y, h: b.rect.h } : null;
    });
    check(plate?.tone === 'won' && plate.sub === '' && plate.h === 20, `the clean end's one-line plate (${JSON.stringify(plate)})`);
    s = await waitFor(ended('RumourGame'));
    check(ended('RumourGame')(s) && s.minis.includes('RumourGame:won'), `the pieces in order with the keyboard only, cleanly, and the scene moves on (${s.step}; ${s.minis})`);
  }
  // 7.7: the flying bridge, from the keyboard only: drop it on a free opening (Space, Enter, J, X,
  // Up in turn), then hold her with the arrows until everyone is over. Won, its end is held on the
  // board (STORY.MINI.OUTRO) with the game still there: the loop stops at the result.
  s = await toMini('7.7');
  check(s.game?.name === 'BridgeGame', `7.7 reaches the flying bridge (${s.step})`);
  if (s.game?.name === 'BridgeGame') {
    const bridge = () =>
      page.evaluate(() => {
        const top = window.__sv.top();
        const g = top.current?.game;
        const d = top.debugState();
        if (!g || g.constructor.name !== 'BridgeGame') return { done: true, minis: [...d.metrics.minis] };
        const { s: b, cfg } = g;
        const x = Math.sin(cfg.SWING_RATE * b.t) * cfg.SWING;
        const lift = (1 + Math.sin(cfg.SWELL_RATE * b.t - Math.PI / 2)) / 2;
        const near = cfg.OPENINGS.map((o, k) => ({ o, k })).sort((p, q) => Math.abs(p.o - x) - Math.abs(q.o - x))[0];
        // Drop a little early: the key lands a frame or two later.
        const good = lift >= cfg.CREST + 0.02 && near.k !== b.axe && Math.abs(x - near.o) < cfg.BITE_X * 0.5;
        return { done: false, phase: b.phase, lock: b.lock, needle: b.needle, crossed: b.crossed, good, minis: [...d.metrics.minis] };
      });
    const drops = ['Space', 'Enter', 'KeyJ', 'KeyX', 'ArrowUp'];
    let dropped = 0;
    let bit = false;
    let hauled = 0;
    let b = await bridge();
    for (let k = 0; k < 1500 && !b.done && !b.minis.some((m) => m.startsWith('BridgeGame:won')); k++) {
      if (b.phase === 'drop' && b.good && b.lock <= 0) {
        await page.keyboard.press(drops[dropped++ % drops.length]);
      } else if (b.phase === 'hold') {
        bit = true;
        if (Math.abs(b.needle) > 0.12) {
          await page.keyboard.press(b.needle > 0 ? 'ArrowLeft' : 'ArrowRight');
          hauled++;
        }
      }
      await wait(25);
      b = await bridge();
    }
    check(bit, `a drop key lays the bridge on the tower (${dropped} drops)`);
    check(hauled > 0, `the arrows haul her ropes (${hauled} hauls)`);
    s = await state();
    check(s.minis.some((m) => m.startsWith('BridgeGame:won')), `everyone over with the keyboard only (${s.minis})`);
  }
  check(errors.length === 0, `no page errors (${errors.join(' | ') || 'none'})`);
  page.off('pageerror', onError);
  await page.evaluate(() => localStorage.clear());
  return fails;
}

/**
 * The One-Dog Band (docs/STORY.md, "Zampano's One-Dog Band"): an instrument is found only by a
 * press beside it in its own calm walk (far from it, or walking past, nothing; the walk's goal goes
 * on either way); the trumpet answers a bark (4.1); Aleaume's rings by both routes (7.7); the 8.2
 * radiator knocks unevenly and is the drummer; the Wonders Book's band page from the pause menu,
 * with the funk loop: PLAY, a part out and back in on the beat, STOP, leaving the Book or going to
 * the background stops it, never two at once, muted the pads still move; finishing 8.2 saves it.
 */
/**
 * The knight's kit: each errand's piece is hidden where the walk can reach it and is his when he
 * comes to it. For level 3's two (3.2's surcoat in the fares errand, 3.4's lance in the alleys):
 * the scene skipped until its walk has hidden the piece, Zampano set down beside it (the
 * autopilot leaves many pieces where they lie, by design: STORY.PILOT.FORAGE.KIT_FOLLOW), and the
 * piece found and saved in the attempt. Returns the number of failures.
 */
async function kitChecks(page) {
  let fails = 0;
  const check = (ok, what) => {
    if (!ok) fails++;
    console.log(`${ok ? 'ok  ' : 'FAIL'} kit: ${what}`);
  };
  const errors = [];
  const onError = (e) => errors.push(e.message);
  page.on('pageerror', onError);
  const ev = (fn, arg) => page.evaluate(fn, arg);
  const steps = (n) => ev((n) => window.__sv.step(n), n);
  const PIECES = [
    ['3.2', 'surcoat'],
    ['3.4', 'lance'],
  ];
  await ev(() => localStorage.clear());
  for (const [id, piece] of PIECES) {
    await ev((id) => window.__sv.flow.story.debugPlay(id), id);
    await steps(30);
    let kit = null;
    for (let k = 0; k < 160 && !kit; k++) {
      kit = await ev((id) => {
        const d = window.__sv.top().debugState?.();
        return d && d.sub === id ? (d.forage?.kit ?? null) : null;
      }, id);
      if (kit) break;
      await ev(() => window.__sv.top().debugSkip?.());
      await steps(6);
    }
    check(kit?.id === piece, `${id}: its walk hides the ${piece} (${kit ? `${kit.id} at ${kit.at.x.toFixed(1)}, ${kit.at.y.toFixed(1)}` : 'none'})`);
    if (!kit) continue;
    // Beside it, a tile short (on walkable ground), then a few steps: within reach, it is his.
    const at = await ev((k) => {
      const w = window.__sv.top().world;
      for (const [dx, dy] of [[0.6, 0], [-0.6, 0], [0, 0.6], [0, -0.6], [0.4, 0.4], [-0.4, -0.4], [0, 0]]) {
        const x = k.at.x + dx;
        const y = k.at.y + dy;
        if (!w.map.circleBlocked(x, y, 0.3)) {
          w.teleport(x, y);
          return { x, y };
        }
      }
      return null;
    }, kit);
    check(at !== null, `${id}: walkable ground beside the ${piece}`);
    await steps(20);
    const st = await ev(() => {
      const d = window.__sv.top().debugState?.();
      return d ? { kit: d.kit, left: d.forage?.kit ?? null } : null;
    });
    check(!!st && st.kit.includes(piece) && st.left === null, `${id}: the ${piece} found (${JSON.stringify(st)})`);
  }
  check(errors.length === 0, `no page errors (${errors.join(' | ') || 'none'})`);
  page.off('pageerror', onError);
  await ev(() => localStorage.clear());
  return fails;
}

async function bandChecks(page) {
  let fails = 0;
  const check = (ok, what) => {
    if (!ok) fails++;
    console.log(`${ok ? 'ok  ' : 'FAIL'} band: ${what}`);
  };
  const errors = [];
  const onError = (e) => errors.push(e.message);
  page.on('pageerror', onError);
  const ALL = ['echo-bucket', 'squeak-pulley', 'silver-trumpet', 'last-chalk', 'campaign-pot', 'mail-rings'];
  // Every sound asked for, and how many really started (none when muted).
  await page.evaluate(() => {
    const a = window.__sv.game.audio;
    window.__bandPlay = a.play;
    window.__played = [];
    window.__voices = 0;
    a.play = (n, o) => {
      window.__played.push(n);
      const v = window.__bandPlay.call(a, n, o);
      if (v) window.__voices++;
      return v;
    };
  });
  const played = () => page.evaluate(() => window.__played.splice(0));
  const top = () => page.evaluate(() => window.__sv.top().constructor.name);
  const band = () => page.evaluate(() => window.__sv.top().debugState().band);
  /** A fresh campaign with this band (and flags), then the sub-level. */
  const start = async (sub, b, flags = {}) => {
    await page.evaluate(
      ([sub, b, flags]) => {
        localStorage.clear();
        const story = window.__sv.flow.story;
        story.debugReset();
        story.state.band = b;
        Object.assign(story.state.flags, flags);
        localStorage.setItem('supervillained:story', JSON.stringify(story.state));
        story.debugPlay(sub);
      },
      [sub, b, flags],
    );
    for (let k = 0; k < 80 && !(await page.evaluate((sub) => window.__sv.top().debugState?.()?.sub === sub, sub)); k++) await wait(100);
  };
  /** Skips to the walk with this objective; a walk skipped on the way ends where its goal is, as in play. */
  const toWalk = async (re) => {
    for (let k = 0; k < 300; k++) {
      // Looked at and skipped in one go: the scene cannot move on to the wanted walk in between.
      const o = await page.evaluate((src) => {
        const t = window.__sv.top();
        const st = t.debugState?.();
        if (!st || st.finished) return { done: true };
        let c = t.current;
        while (c && c.constructor.name === 'ResumeStep') c = c.inner;
        const objective = c?.constructor.name === 'WalkStep' ? (c.def?.objective ?? '') : '';
        if (new RegExp(src).test(objective)) return { objective };
        if (c?.goal && t.world) t.world.player.setPosition(c.goal.x, c.goal.y);
        t.debugSkip();
        return {};
      }, re.source);
      if (o.done) return null;
      if (o.objective) return o.objective;
      await wait(60);
    }
    return null;
  };
  const objective = () =>
    page.evaluate(() => {
      const t = window.__sv.top();
      let c = t.current;
      while (c && c.constructor.name === 'ResumeStep') c = c.inner;
      return c?.def?.objective ?? t.debugState?.()?.step ?? t.constructor.name;
    });
  /** The thing on the stage (not Zara's board), or an actor. */
  const spot = (actor) =>
    page.evaluate((actor) => {
      const t = window.__sv.top();
      const e = actor ? t.actor(actor) : t.world.entities.find((x) => x.constructor.name === 'BandThing' && x.kind !== 'board');
      return e ? { x: e.gx, y: e.gy, cue: e.cue } : null;
    }, actor);
  const place = (x, y) => page.evaluate(([x, y]) => window.__sv.top().world.player.setPosition(x, y), [x, y]);
  const toGoal = () =>
    page.evaluate(() => {
      const t = window.__sv.top();
      const c = t.current?.inner ?? t.current;
      t.world.player.setPosition(c.goal.x, c.goal.y);
    });
  const tap = async (x, y) => {
    const p = await page.evaluate(
      ([x, y]) => {
        const r = document.querySelector('canvas').getBoundingClientRect();
        const t = window.__sv.top();
        const w = window.__sv.game.width ?? t.w;
        const h = window.__sv.game.height ?? t.h;
        return { x: r.left + (x / w) * r.width, y: r.top + (y / h) * r.height };
      },
      [x, y],
    );
    await page.touchscreen.tap(p.x, p.y);
  };
  const tapBand = async (what) => {
    const r = await page.evaluate((what) => {
      const b = window.__sv.top().band;
      const f = what === 'play' ? b.play : b.pads[what];
      return { x: f.x + f.w / 2, y: f.y + f.h / 2 };
    }, what);
    await tap(r.x, r.y);
  };
  /** Pause, WONDERS BOOK (the fourth row, by the keys), then BAND > (a tap): on the band's page. */
  const bandPage = async () => {
    await page.keyboard.press('Escape');
    await wait(400);
    for (let k = 0; k < 3; k++) {
      await page.keyboard.press('ArrowDown');
      await wait(80);
    }
    await page.keyboard.press('Enter');
    for (let k = 0; k < 30 && (await top()) !== 'BookScene'; k++) await wait(100);
    await wait(300);
    const t = await page.evaluate(() => {
      const b = window.__sv.top().bandTab;
      return b ? { x: b.x + b.w / 2, y: b.y + b.h / 2 } : null;
    });
    if (t) await tap(t.x, t.y);
    await wait(400);
    return page.evaluate(() => window.__sv.top().onBand === true);
  };
  const loop = () =>
    page.evaluate(() => {
      const p = window.__sv.top().band.player;
      return { playing: p.playing, bucketOn: p.isOn('echo-bucket'), current: p.constructor.current === p };
    });

  // Each instrument: a press far from it finds nothing, beside it plays and finds it, the goal goes on.
  const cases = [
    { sub: '5.5', walk: /CHALK STUB/, id: 'last-chalk', sound: 'bandChalk' },
    { sub: '7.3', walk: /COOK'S POT/, id: 'campaign-pot', sound: 'bandPot' },
    { sub: '4.1', walk: /THE STERN/, id: 'silver-trumpet', sound: 'bandTrumpet', actor: 'trumpeter', also: 'bark' },
    { sub: '7.7', walk: /ALEAUME'S SLEEVE/, id: 'mail-rings', sound: 'bandRings', actor: 'conf', flags: { comradeship: true }, route: 'his voice kept' },
    { sub: '7.7', walk: /ALEAUME'S SLEEVE/, id: 'mail-rings', sound: 'bandRings', actor: 'conf', flags: { comradeship: false }, route: 'the mail rattled' },
  ];
  for (const c of cases) {
    const name = `${c.sub}${c.route ? ` (${c.route})` : ''}`;
    await start(c.sub, { found: [], radiator: false }, c.flags);
    const o = await toWalk(c.walk);
    check(!!o, `${name}: the walk "${o}"`);
    if (!o) continue;
    if (c.actor) for (let k = 0; k < 40 && !(await page.evaluate((n) => window.__sv.top().actor(n).arrived, c.actor)); k++) await wait(150);
    await wait(300);
    const at = await spot(c.actor);
    if (!c.actor) check(at && at.cue === true, `${name}: it stands on the stage with its note`);
    await place(at.x + 4, at.y);
    await page.keyboard.press(c.sound === 'bandTrumpet' ? 'KeyB' : 'KeyJ');
    await wait(500);
    check(!(await band()).found.includes(c.id), `${name}: a press far from it finds nothing`);
    await place(at.x + 0.9, at.y + 0.5);
    await wait(200);
    await played();
    await page.keyboard.press(c.sound === 'bandTrumpet' ? 'KeyB' : 'KeyJ');
    await wait(900);
    const p = await played();
    check((await band()).found.includes(c.id) && p.includes(c.sound) && (!c.also || p.includes(c.also)), `${name}: beside it, ${c.id} played and found (${p.join(',')})`);
    if (!c.actor) check((await spot()).cue === false, `${name}: its note is gone`);
    await toGoal();
    await wait(700);
    const after = await objective();
    check(!c.walk.test(String(after)), `${name}: the goal goes on (${after})`);
  }
  // 4.1: the bark is heard as far as the bell is lowered (the hint asks for it there), not only up close.
  await start('4.1', { found: [], radiator: false });
  if (await toWalk(/THE STERN/)) {
    for (let k = 0; k < 40 && !(await page.evaluate(() => window.__sv.top().actor('trumpeter').arrived)); k++) await wait(150);
    const tr = await spot('trumpeter');
    await place(tr.x + 1.6, tr.y + 1);
    await wait(300);
    const lowered = await page.evaluate(() => window.__sv.top().world.entities.find((x) => x.kind === 'trumpet')?.lowered);
    await played();
    await page.keyboard.press('KeyB');
    await wait(900);
    const q = await played();
    check(lowered === true && q.includes('bandTrumpet') && (await band()).found.includes('silver-trumpet'), `4.1: a bark 1.9 tiles away, with the bell lowered, gets the BAH (${q.join(',')})`);
  } else check(false, '4.1: the walk to the stern');
  // 5.5: played, then the walk left at once: the close-up still shows (it waits on the scene's clock).
  await start('5.5', { found: [], radiator: false });
  if (await toWalk(/CHALK STUB/)) {
    const stub = await spot();
    await place(stub.x + 0.9, stub.y + 0.5);
    await wait(200);
    await page.keyboard.press('KeyJ');
    await wait(100);
    await toGoal();
    let shown = false;
    for (let k = 0; k < 30 && !shown; k++) {
      await wait(100);
      shown = await page.evaluate(() => window.__sv.top().showcase?.visible === true);
    }
    const left = await objective();
    check(shown && !/CHALK STUB/.test(String(left)), `5.5: played and the walk left at once, the close-up still shows (${left})`);
  } else check(false, '5.5: the walk to the chalk stub');

  // Walking past without a press finds nothing.
  await start('7.3', { found: [], radiator: false });
  await toWalk(/COOK'S POT/);
  const pot = await spot();
  await place(pot.x + 0.9, pot.y + 0.5);
  await wait(900);
  await toGoal();
  await wait(700);
  check(!(await band()).found.includes('campaign-pot'), '7.3: walked past without a press, nothing found');

  // 8.2: every instrument found, the radiator knocked: the drummer, and the finale.
  await start('8.2', { found: ALL, radiator: false });
  check(!!(await toWalk(/LOOK AROUND THE STUDY/)), '8.2: the walk around the study');
  await wait(300);
  const rad = await spot();
  check(rad && rad.cue === true, `8.2: the radiator stands with its note (${JSON.stringify(rad)})`);
  await place(rad.x + 0.5, rad.y + 0.9);
  await wait(200);
  await played();
  await page.keyboard.press('KeyJ');
  await wait(900);
  let p = await played();
  check(p.filter((n) => n === 'bandRadiator').length === 3 && (await band()).radiator === true, `8.2: knocked, it knocks back three times and is the drummer (${p.join(',')})`);
  await wait(3300);
  check(await bandPage(), "8.2: the band's page from the pause menu");
  check(await page.evaluate(() => window.__sv.top().band.play.visible), 'the finale: PLAY shows');
  await played();
  await tapBand('play');
  await wait(2400);
  let l = await loop();
  p = (await played()).filter((n) => /^band/.test(n));
  check(l.playing && l.current && p.includes('bandRadiator') && new Set(p).size >= 4, `PLAY: the band plays, the radiator keeping time (${[...new Set(p)].join(',')})`);
  await tapBand(0);
  await wait(900);
  const out = !(await loop()).bucketOn;
  await tapBand(0);
  await wait(900);
  check(out && (await loop()).bucketOn && (await page.evaluate(() => window.__sv.top().onBand)), 'a part tapped drops out on the beat and comes back; the page does not turn');
  await page.keyboard.press('Enter'); // the bucket has the focus: back out (keys work as taps)
  await wait(900);
  check(!(await loop()).bucketOn, 'Enter on the focused part does the same');
  await tapBand('play');
  await wait(150);
  await played();
  await wait(800);
  check(!(await loop()).playing && (await played()).filter((n) => /^band/.test(n)).length === 0, 'STOP: nothing more is heard');
  await tapBand('play');
  await wait(600);
  await page.evaluate(() => {
    window.__bandPage = window.__sv.top().band;
  });
  await page.keyboard.press('Escape');
  await wait(400);
  await played();
  await wait(1000);
  const closed = await page.evaluate(() => window.__bandPage.player.playing);
  check((await top()) === 'StoryPauseScene' && !closed && (await played()).filter((n) => /^band/.test(n)).length === 0, 'Escape closes the Book and stops the loop');
  await page.keyboard.press('Escape');
  await wait(400);
  await bandPage();
  await tapBand('play');
  await wait(400);
  l = await loop();
  check(l.playing && l.current && !(await page.evaluate(() => window.__bandPage.player.playing)), 'reopened: one loop at a time');
  await page.evaluate(() => {
    Object.defineProperty(document, 'hidden', { configurable: true, get: () => true });
    document.dispatchEvent(new Event('visibilitychange'));
  });
  await wait(300);
  const bg = (await loop()).playing;
  await page.evaluate(() => {
    Object.defineProperty(document, 'hidden', { configurable: true, get: () => false });
    document.dispatchEvent(new Event('visibilitychange'));
  });
  await wait(400);
  check(!bg && !(await loop()).playing, 'to the background: it stops, and stays stopped');
  await page.evaluate(() => {
    window.__sv.game.updateSettings((s) => (s.muted = true));
    window.__voices = 0;
  });
  await tapBand('play');
  let moved = false;
  for (let k = 0; k < 25 && !moved; k++) {
    await wait(100);
    moved = await page.evaluate(() => [...window.__sv.top().band.pads, window.__sv.top().band.drummer].some((x) => x.anim > 0));
  }
  check(moved && (await page.evaluate(() => window.__voices)) === 0, 'SOUND OFF: the pads move, nothing sounds');
  await tapBand('play');
  await page.evaluate(() => window.__sv.game.updateSettings((s) => (s.muted = false)));
  // < BACK while it plays: it stops; coming back a while later plays no burst of missed notes.
  await tapBand('play');
  await wait(500);
  const prev = await page.evaluate(() => {
    const b = window.__sv.top().band.prevButton;
    return { x: b.x + b.w / 2, y: b.y + b.h / 2 };
  });
  await tap(prev.x, prev.y);
  await wait(300);
  const away = await page.evaluate(() => ({ onBand: window.__sv.top().onBand, playing: window.__sv.top().band.player.playing }));
  await wait(1500);
  await played();
  const tab = await page.evaluate(() => {
    const b = window.__sv.top().bandTab;
    return { x: b.x + b.w / 2, y: b.y + b.h / 2 };
  });
  await tap(tab.x, tab.y);
  await wait(500);
  const back = (await played()).filter((n) => /^band/.test(n));
  check(!away.onBand && !away.playing && (await page.evaluate(() => window.__sv.top().onBand)) && !(await loop()).playing && back.length === 0, `< BACK stops the loop; back on the page, no burst (${back.length} notes)`);
  // A resize (the phone turned) on the band's page keeps it there.
  const vp = page.viewportSize();
  await page.setViewportSize({ width: vp.height, height: vp.width });
  await wait(700);
  const turned = await page.evaluate(() => window.__sv.top().onBand);
  await page.setViewportSize(vp);
  await wait(700);
  check(turned && (await page.evaluate(() => window.__sv.top().onBand)), "a resize on the band's page keeps it there, both ways");
  await page.keyboard.press('Escape');
  await wait(300);
  await page.keyboard.press('Escape');
  await wait(300);
  for (let k = 0; k < 300; k++) {
    const st = await page.evaluate(() => window.__sv.top().debugState?.());
    if (!st || st.finished || st.sub !== '8.2') break;
    await page.evaluate(() => window.__sv.top().debugSkip());
    await wait(50);
  }
  await wait(1500);
  const saved = await page.evaluate(() => JSON.parse(localStorage.getItem('supervillained:story') ?? 'null'));
  check(saved?.band?.radiator === true && saved.band.found.length === 6, `8.2 finished: saved with the drummer (${JSON.stringify(saved?.band)})`);

  check(errors.length === 0, `no page errors (${errors.join(' | ') || 'none'})`);
  page.off('pageerror', onError);
  await page.evaluate(() => {
    window.__sv.game.audio.play = window.__bandPlay;
    localStorage.clear();
  });
  return fails;
}

const server = await startServer();
const browser = await chromium.launch();
let failures = 0;
try {
  const page = await browser.newPage({ viewport: { width: 400, height: 860 }, deviceScaleFactor: 1, hasTouch: true, isMobile: true });
  const errors = [];
  page.on('pageerror', (e) => errors.push(e.message));
  page.on('console', (m) => {
    const text = m.text();
    if (m.type() === 'error' || /missing texture|GL_INVALID/.test(text)) errors.push(text);
  });
  await page.goto(`http://127.0.0.1:${PORT}/?story=1.1`);
  await page.waitForFunction(() => window.__sv && window.__sv.top(), null, { timeout: 30000 });
  await page.evaluate(() => localStorage.clear());
  const all = await page.evaluate(() => window.__sv.storyIds());
  const GROUPS = ['progress', 'menus', 'keys', 'walk', 'controls', 'trick', 'toll', 'band', 'kit'];
  const named = process.argv.slice(2).filter((a) => !GROUPS.includes(a));
  const groups = process.argv.slice(2).length ? GROUPS.filter((g) => process.argv.includes(g)) : GROUPS;
  const ids = named.length ? named : groups.length && process.argv.slice(2).length ? [] : all;
  if (SHOTS) mkdirSync(SHOTS, { recursive: true });
  for (const id of ids) {
    errors.length = 0;
    await page.evaluate((s) => window.__sv.flow.story.debugPlay(s), id);
    await wait(250);
    let steps = 0;
    let shot = false;
    const seen = [];
    for (let guard = 0; guard < 400; guard++) {
      const st = await page.evaluate(
        (s) => {
          const top = window.__sv.top();
          if (!top.debugSkip) return null;
          const d = top.debugState();
          return d.sub === s ? d : null;
        },
        id,
      );
      if (!st) break;
      if (st.step) seen.push(st.step);
      if (SHOTS && !shot && INTERESTING.has(st.step)) {
        await wait(st.step === 'WalkStep' ? 900 : 500);
        await page.screenshot({ path: `${SHOTS}/${id}.png` });
        shot = true;
      }
      await wait(90);
      await page.evaluate((s) => {
        const top = window.__sv.top();
        if (top.debugSkip && top.debugState().sub === s) top.debugSkip();
      }, id);
      steps++;
      if (errors.length) break;
    }
    if (SHOTS && !shot) await page.screenshot({ path: `${SHOTS}/${id}.png` });
    const kinds = [...new Set(seen)].join(',');
    if (errors.length) {
      failures++;
      console.log(`FAIL ${id} after ${steps} steps: ${errors.join(' | ')}`);
    } else console.log(`ok   ${id}  ${steps} steps  [${kinds}]`);
  }
  // With no sub-levels named (or `npm run smoke -- progress`): the saving rules, through the
  // real pause menu and the real save.
  if (groups.includes('progress')) failures += await progressChecks(page);
  if (groups.includes('menus')) failures += await menuChecks(page);
  if (groups.includes('keys')) failures += await keyChecks(page);
  if (groups.includes('walk')) failures += await walkChecks(page);
  if (groups.includes('controls')) failures += await controlsChecks(page);
  if (groups.includes('trick')) failures += await trickChecks(page);
  if (groups.includes('toll')) failures += await tollChecks(page);
  if (groups.includes('band')) failures += await bandChecks(page);
  if (groups.includes('kit')) failures += await kitChecks(page);
  await page.close();
} catch (err) {
  console.error(err);
  failures++;
} finally {
  await browser.close();
  try {
    process.kill(-server.pid, 'SIGTERM');
  } catch {
    server.kill();
  }
}
console.log(failures ? `${failures} failure(s)` : 'all ok');
process.exit(failures ? 1 : 0);
