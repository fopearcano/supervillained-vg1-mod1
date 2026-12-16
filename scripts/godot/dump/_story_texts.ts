/**
 * The story's texts as the scripts hold them (for the dumps of areas story_text and story_ui: scripts/godot/dump/
 * story_text.dump.ts, story_ui.dump.ts). Runs in the harness's page: every sub-level's `script()` of
 * src/content/campaign/chapters is called (Math.random seeded with the harness's generator, `seeded`, so the page's own
 * stream does not move) and the steps it returns are walked depth-first in script order:
 * - a SayStep gives `{ sub, kind: 'say', speaker, text }`;
 * - an AskStep `{ sub, kind: 'ask', speaker, text: prompt }`, then for each option `{ sub, kind: 'option', speaker:
 *   'zampano', text: label, locked?, cost?, saysInstead? }` (the line Zampanò says when it is picked is
 *   `saysInstead ?? label`) and the option's `then` walked;
 * - a CardStep `{ sub, kind: 'card', big, small, seconds?, above? }`;
 * - any other step (or plain object, array) is walked through its own properties (a mini-game's `won`/`lost`, a
 *   resumed step's inner one). Steps built inside closures (`branch`'s arms, `call`'s bodies) are out of reach: the
 *   skeleton and text dumps of the phase's step F (campaign.dump.ts) cover them.
 * Then the chapters' own texts: `{ sub: '<level>', kind: 'intro' | 'professor' | 'after', text }` and each sub-level's
 * `{ sub, kind: 'happens', text }`, in chapter order. Nothing here touches src/.
 */
import { CHAPTERS } from '../../../src/content/campaign/chapters';
import { seeded } from './_lib';

export interface StoryText {
  /** The sub-level ('3.2'), or the level's number for its own texts. */
  sub: string;
  kind: 'say' | 'ask' | 'option' | 'card' | 'intro' | 'professor' | 'after' | 'happens';
  /** say, ask: the speaker's key; option: 'zampano'. */
  speaker?: string;
  /** say, ask, option and the chapters' texts: the text; card: its big text. */
  text: string;
  /** card: its small text, the seconds its script asked for (undefined: it waits for a tap), the line above it. */
  small?: string;
  seconds?: number;
  above?: string;
  /** option: its lock, its cost, what Zampanò says instead. */
  locked?: string;
  cost?: number;
  saysInstead?: string;
}

type Bag = Record<string, unknown>;

function isPlain(v: unknown): v is Bag {
  return !!v && typeof v === 'object' && Object.getPrototypeOf(v) === Object.prototype;
}

function walk(sub: string, v: unknown, out: StoryText[], seen: Set<object>): void {
  if (!v || typeof v !== 'object' || seen.has(v)) return;
  seen.add(v);
  if (Array.isArray(v)) {
    for (const x of v) walk(sub, x, out, seen);
    return;
  }
  const s = v as Bag;
  const name = (v as { constructor?: { name?: string } }).constructor?.name;
  if (name === 'SayStep') {
    out.push({ sub, kind: 'say', speaker: s.speaker as string, text: s.text as string });
    return;
  }
  if (name === 'AskStep') {
    out.push({ sub, kind: 'ask', speaker: s.speaker as string, text: s.prompt as string });
    for (const o of s.options as Bag[]) {
      const e: StoryText = { sub, kind: 'option', speaker: 'zampano', text: o.label as string };
      if (o.locked !== undefined) e.locked = o.locked as string;
      if (o.cost !== undefined) e.cost = o.cost as number;
      if (o.saysInstead !== undefined) e.saysInstead = o.saysInstead as string;
      out.push(e);
      if (o.then) walk(sub, o.then, out, seen);
    }
    return;
  }
  if (name === 'CardStep') {
    const opts = (s.opts ?? {}) as Bag;
    const e: StoryText = { sub, kind: 'card', text: s.big as string, small: s.small as string };
    if (opts.seconds !== undefined) e.seconds = opts.seconds as number;
    if (opts.above !== undefined) e.above = opts.above as string;
    out.push(e);
    return;
  }
  for (const x of Object.values(s)) if (Array.isArray(x) || isPlain(x) || (x && typeof x === 'object' && typeof (x as Bag).update === 'function')) walk(sub, x, out, seen);
}

/** Every text the chapters' scripts and data hold, in order (see the header). */
export function storyTexts(): StoryText[] {
  return seeded(1, () => {
    const out: StoryText[] = [];
    for (const ch of CHAPTERS) {
      const level = String(ch.number);
      out.push({ sub: level, kind: 'intro', text: ch.intro });
      for (const s of ch.subLevels) out.push({ sub: s.id, kind: 'happens', text: s.happens });
      out.push({ sub: level, kind: 'professor', text: ch.professor.text });
      if (ch.professor.after !== undefined) out.push({ sub: level, kind: 'after', text: ch.professor.after });
      for (const s of ch.subLevels) walk(s.id, s.script(), out, new Set());
    }
    return out;
  });
}
