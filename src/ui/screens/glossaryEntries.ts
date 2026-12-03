import { GLOSSARY as G } from '../../config';

/**
 * The GLOSSARY's pages (ui/screens/glossaryScene.ts) as data, and their layout as a pure function so
 * the card's size can be measured before anything is drawn (tested).
 *
 * Sources (docs/STORY-SOURCES.md, "The glossary"):
 * - THE CRUSADE: Alessandro Barbero's lecture on the Fourth Crusade (the Italian transcript in the
 *   repository root), paraphrased in English, not quoted.
 * - BULLYING: the owner's glossary drawn from Alberto Pellai and Barbara Tamborini, "Io dico no al
 *   bullismo" (Mondadori, 2021): its 37 entries, in English, shortened to fit the card.
 *
 * Text is upper case ASCII (the pixel font has no other glyphs, but for the pronunciation marks of
 * core/render/text/pixelFont.ts).
 */

/** One sense of a headword: a label (A) NOUN, VALUES, ...) and its text. */
export interface GlossarySense {
  label: string;
  text: string;
  /** Circled by hand in red: the sense the game is about. */
  ring?: boolean;
  /** Greyed out: a sense the game is not about. */
  faded?: boolean;
}

export interface GlossaryEntry {
  id: string;
  /** The headword (may hold '\n'). */
  head: string;
  /** Under the rule: the pronunciation, or where the word comes from. */
  sub?: string;
  senses: GlossarySense[];
  /** A last faded line (the book's story, the order of the moves). */
  note?: string;
}

export interface GlossarySection {
  title: string;
  /** Shown at the foot of each of its pages. */
  source?: string;
  entries: GlossaryEntry[];
}

const BARBERO = 'AFTER A. BARBERO';
const PELLAI = 'AFTER PELLAI AND TAMBORINI (2021)';

/** A bullying entry: its meaning and the key idea, circled. */
function word(id: string, head: string, pos: 'NOUN,' | 'PHRASE,', meaning: string, idea: string, note?: string): GlossaryEntry {
  return { id, head, senses: [{ label: pos, text: meaning }, { label: 'KEY IDEA,', text: idea, ring: true }], ...(note ? { note } : {}) };
}

/** A key word of the book: one per chapter, each with the chapter's story. */
function key(id: string, head: string, pos: 'NOUN,' | 'PHRASE,', meaning: string, idea: string, story: string): GlossaryEntry {
  return word(id, head, pos, meaning, idea, `IN THE BOOK: ${story}`);
}

export const GLOSSARY_SECTIONS: readonly GlossarySection[] = [
  {
    title: 'THE GAME',
    entries: [
      {
        id: 'supervillain',
        head: 'SUPERVILLAIN,\nSUPERVILLAINED',
        sub: '/ˈsuːpərvilən/',
        senses: [
          { label: 'A) NOUN,', text: 'A FICTIONAL VILLAIN HAVING EXTRAORDINARY OR SUPERHUMAN POWERS', faded: true },
          { label: 'B) VERB,', text: 'TO GROW UP STRONG;\nTO GET CHARACTER', ring: true },
        ],
      },
    ],
  },
  {
    title: 'THE CRUSADE',
    source: BARBERO,
    entries: [
      {
        id: 'crusader',
        head: 'CRUSADER',
        sub: 'LATIN: CRUCESIGNATUS',
        senses: [
          { label: 'NOUN,', text: 'SIGNED WITH THE CROSS: ONE WHO VOWED TO GO, A CLOTH CROSS SEWN ON HIS CLOTHES.' },
          { label: 'VALUES,', text: 'A PROMISE ALL CAN SEE; FAITH; THE PARDON OF HIS SINS, WORTH RISKING HIS SKIN.', ring: true },
        ],
        note: "'CRUSADE' IS A MODERN WORD. TO THEM, JERUSALEM WAS WORTH DYING FOR.",
      },
      {
        id: 'knight',
        head: 'KNIGHT',
        sub: "CLARI'S OLD FRENCH:\nLI POVRE CHEVALIER",
        senses: [
          { label: 'NOUN,', text: 'A LORD TO THE PEASANTS, BUT A POOR KNIGHT NEXT TO LI RIKE HOMME, THE RICH MEN.' },
          { label: 'VALUES,', text: 'HONOUR AND SHAME; LOYALTY TO HIS LORD; THE VANGUARD; NEVER TURNING BACK.', ring: true },
        ],
        note: 'THE RICH MEN TOOK THE BEST HOUSES AND THE FINEST LOOT; THE POOR KNIGHTS, ONLY SILVER.',
      },
      {
        id: 'journey',
        head: 'JOURNEY,\nPILGRIMAGE',
        senses: [
          { label: 'NOUN,', text: 'THE HOLY VOYAGE TO JERUSALEM: THE CRUSADERS CALLED THEMSELVES PILGRIMS.' },
          { label: 'VALUES,', text: 'LEAVING HOME FOR GOD; ADVENTURE; WONDER AT THE WORLD; COMING HOME TO GIVE.', ring: true },
        ],
        note: 'ROBERT CAME HOME TO PICARDY WITH RELICS, AND GAVE THEM TO HIS PARISH.',
      },
    ],
  },
  {
    title: 'BULLYING: KEY WORDS',
    source: PELLAI,
    entries: [
      key('courage', 'COURAGE', 'NOUN,', 'CHOOSING TO HELP SOMEONE IN TROUBLE INSTEAD OF LOOKING AWAY.', 'IT WORKS WHEN MANY SHARE IT: IF THE GROUP STEPS IN, THE BULLY ENDS UP ALONE.', 'WILLY MONTEIRO DUARTE'),
      key('resilience', 'RESILIENCE', 'NOUN,', 'TURNING A PAINFUL EXPERIENCE INTO A CHANCE TO BRING OUT YOUR BEST.', "DON'T STAY UNDER THE WAVE: LEARN TO RIDE IT.", 'MIKA'),
      key('awareness', 'AWARENESS', 'NOUN,', "UNDERSTANDING THE WEIGHT YOUR ACTIONS HAVE ON OTHER PEOPLE'S LIVES.", 'EVEN A BULLY CAN CHANGE, BY THINKING OVER HIS MISTAKES.', 'DANIEL ZACCARO'),
      key('power', 'POWER', 'NOUN,', 'THE ABILITY TO LEAVE A MARK AND TO INFLUENCE OTHERS.', 'NOT GOOD OR BAD IN ITSELF: WHAT COUNTS IS HOW YOU CHOOSE TO USE IT.', 'GANDHI AND HITLER'),
      key('victim', 'VICTIM', 'NOUN,', 'SOMEONE SINGLED OUT AS THE TARGET OF REPEATED ATTACKS.', 'NOTHING IS WRONG WITH YOU: BREAK THE SILENCE AND ASK FOR HELP.', 'SUSAN BOYLE'),
      key('team-or-pack', 'TEAM OR PACK?', 'PHRASE,', 'A TEAM WORKS TOGETHER AND PROTECTS EVERYONE; A PACK COMPETES AND CRUSHES THE WEAKEST.', 'BULLYING IS PREVENTED BY TURNING THE GROUP INTO A TEAM.', 'THE VOLLEYBALL MATCH'),
      key('cyberbullying', 'CYBERBULLYING', 'NOUN,', 'BULLYING ONLINE: INSULTS, PHOTOS OR VIDEOS SPREAD TO HUMILIATE.', "WHAT HAPPENS ONLINE HURTS IN REAL LIFE, AND A CLICK CAN'T STOP IT.", 'CAROLINA PICCHIO'),
      key('diversity', 'DIVERSITY', 'NOUN,', 'WHAT SETS YOU APART FROM OTHERS AND FROM IMPOSED STANDARDS.', "IT BECOMES A STRENGTH WHEN YOU STOP SEEING YOURSELF THROUGH OTHERS' EYES.", 'WINNIE HARLOW'),
      key('self-esteem', 'SELF-ESTEEM', 'NOUN,', 'THE VALUE YOU GIVE YOURSELF, LIMITS AND STRENGTHS INCLUDED.', 'BELIEVING IN YOURSELF MAKES YOU A HARD TARGET, AND MAKES OTHERS STRONGER TOO.', 'DANIELE CASSIOLI'),
      key('i-say-no', 'I SAY NO', 'PHRASE,', 'SPEAKING OUT AGAINST AN INJUSTICE INSTEAD OF PUTTING UP WITH IT OR IGNORING IT.', 'EVEN THE YOUNGEST CAN CHANGE THINGS, ABOVE ALL TOGETHER.', 'GRETA THUNBERG, CLAUDETTE COLVIN, ERIN BROCKOVICH, #METOO'),
    ],
  },
  {
    title: 'BULLYING: ROLES',
    source: PELLAI,
    entries: [
      word('bully', 'BULLY', 'NOUN,', 'SOMEONE WHO USES FORCE, WORDS OR EXCLUSION TO DOMINATE OTHERS.', 'BULLYING HIDES WEAKNESS: ANGER AND PAIN WITH NO WORDS BECOME FISTS. NOT A LABEL FOR LIFE.'),
      word('bystander', 'BYSTANDER', 'NOUN,', 'SOMEONE WHO WATCHES AND KEEPS QUIET, OFTEN AFRAID OF BEING THE NEXT TARGET.', "SILENCE LEAVES THE FIELD TO THE BULLY; THE BYSTANDER'S CHOICE CAN TURN THE SCENE AROUND."),
      word('trusted-adult', 'TRUSTED ADULT', 'NOUN,', 'A PARENT, A TEACHER, THE HEAD TEACHER OR THE SCHOOL COUNSELLOR.', 'THEY MUST KNOW WHAT IS HAPPENING: THEY ARE ON YOUR SIDE, EVEN IF YOU GOT INTO TROUBLE.'),
      word('keyboard-warrior', 'KEYBOARD WARRIOR', 'NOUN,', 'SOMEONE WHO FEELS FREE TO INSULT FROM BEHIND A SCREEN OR A FAKE PROFILE.', "'I DIDN'T THINK ABOUT IT' DOES NOT UNDO THE HARM."),
    ],
  },
  {
    title: 'BULLYING: DYNAMICS',
    source: PELLAI,
    entries: [
      word('bullying', 'BULLYING', 'NOUN,', 'MAKING SOMEONE SUFFER ON PURPOSE, AGAIN AND AGAIN, TO FEEL STRONGER.', 'IT AIMS TO FRIGHTEN: IF EVERYONE RUNS AWAY, THE BULLY WINS.'),
      word('target', 'TARGET', 'NOUN,', 'THE ONE PICKED ON FOR A WEAK SPOT OR A DIFFERENCE.', 'ACCEPTING YOUR WEAK SPOTS TAKES POWER FROM THOSE WHO USE THEM AGAINST YOU.'),
      word('exclusion', 'EXCLUSION', 'NOUN,', "BULLYING MADE OF THINGS THAT DON'T HAPPEN: NO INVITATION, SILENCES, ROLLED EYES.", 'YOU CAN HURT SOMEONE WITHOUT TOUCHING OR INSULTING THEM.'),
      word('silence', 'SILENCE', 'NOUN,', 'THE MOST COMMON REACTION OF VICTIMS AND BYSTANDERS, OUT OF SHAME OR FEAR.', 'IT LETS BULLYING GO ON: BREAK IT BY TALKING TO SOMEONE.'),
      word('joke', 'JOKE', 'NOUN,', 'SOMETHING THAT MAKES THE ONE ON THE RECEIVING END SMILE TOO.', "IF IT HUMILIATES OR SHAMES, IT'S NOT A JOKE."),
      word('stereotype', 'STEREOTYPE', 'NOUN,', 'ONE MODEL OF BEAUTY OR STRENGTH THAT EVERYONE IS SUPPOSED TO MATCH.', 'PERFECT PICTURES ARE RETOUCHED; CHASING THEM ERASES WHAT MAKES YOU UNIQUE.'),
    ],
  },
  {
    title: 'BULLYING: POWER',
    source: PELLAI,
    entries: [
      word('power-to-act', 'POWER TO ACT', 'NOUN,', 'YOUR OWN ABILITY TO LEAVE A MARK: AT SCHOOL, IN SPORT, IN ART, WITH OTHERS.', 'WE ALL NEED IT; WHAT COUNTS IS HOW YOU EARN IT.'),
      word('power-of-service', 'POWER OF SERVICE', 'NOUN,', 'POWER AT THE SERVICE OF OTHERS: WITH ALLIES, FOR THOSE IN NEED, THROUGH YOUR SKILLS, OVER THOSE YOU LEAD.', 'USED WELL IT BECOMES COMPETENCE; USED BADLY IT STAYS A FORCE THAT OPPRESSES.'),
      word('domination', 'DOMINATION', 'NOUN,', 'FEELING STRONG BY CRUSHING OTHERS.', "IT'S THE SHORTCUT: IT MAKES YOU FEARED, NOT CAPABLE."),
      word('competence', 'COMPETENCE', 'NOUN,', 'FEELING STRONG THROUGH WHAT YOU CAN DO AND SHARE.', 'IT MAKES YOUR LIFE BETTER, AND THE LIVES OF THOSE AROUND YOU.'),
      word('responsibility', 'RESPONSIBILITY', 'NOUN,', 'THE DUTY THAT COMES WITH ALL POWER.', 'THE MORE POWER YOU HAVE, THE HARDER YOU MUST WORK SO THAT EVERYONE TAKES PART.'),
    ],
  },
  {
    title: 'BULLYING: WHAT TO DO',
    source: PELLAI,
    entries: [
      word('say-stop', 'SAY STOP', 'PHRASE,', "A FIRM, CLEAR MESSAGE THAT BLOCKS THE BULLY'S ACTION.", "THE FIRST MOVE. IF YOU CAN'T DO IT ALONE, GO TO THE SECOND.", 'MOVE 1 OF 3'),
      word('tell-someone', 'TELL SOMEONE', 'PHRASE,', 'TELLING A TRUSTED ADULT EVERYTHING.', 'ONCE AN ADULT KNOWS, HELP GETS MOVING.', 'MOVE 2 OF 3'),
      word('get-support', 'GET SUPPORT', 'PHRASE,', 'GETTING HELP TO LEAVE THE ROLE OF VICTIM AND TO HEAL THE WOUNDS INSIDE.', 'ASKING FOR HELP IS THE MOST IMPORTANT THING TO DO.', 'MOVE 3 OF 3'),
      word('empathy', 'EMPATHY', 'NOUN,', 'IMAGINING AND FEELING WHAT THE OTHER PERSON FEELS.', 'IT STOPS THE HAND BEFORE IT STRIKES.'),
      word('two-chairs', 'THE TWO CHAIRS GAME', 'NOUN,', 'AN ACTIVITY IN WHICH THE BULLY AND THE VICTIM SWAP PLACES.', "IN SOMEONE ELSE'S SHOES YOU FEEL THE WEIGHT OF YOUR ACTIONS."),
      word('three-rs', 'THE THREE RS', 'NOUN,', 'RESPONSIBILITY, RESPECT, RECIPROCITY: THE RULES FOR EVERY CLICK.', 'THINK BEFORE YOU POST; YOUR WORDS SAY A LOT ABOUT YOU; HOW WOULD YOU FEEL IN THEIR PLACE?'),
      word('virtual-is-real', 'VIRTUAL IS REAL', 'PHRASE,', 'THE FIRST POINT OF THE MANIFESTO OF NON-HOSTILE COMMUNICATION.', 'ONLINE, DO ONLY WHAT YOU WOULD HAVE THE COURAGE TO DO IN PERSON.'),
      word('postal-police', 'POSTAL POLICE', 'NOUN,', 'IN ITALY, THE POLICE WHO DEAL WITH WHAT HAPPENS ONLINE.', 'AGAINST CYBERBULLYING THERE IS REAL HELP.'),
      word('all-for-one', 'ALL FOR ONE,\nONE FOR ALL', 'PHRASE,', 'THE MOTTO OF A GROUP THAT WORKS AS A TEAM.', 'A UNITED GROUP IS WORTH MORE THAN THE SUM OF ITS MEMBERS.'),
      word('cooperation', 'COOPERATION', 'NOUN,', 'PUTTING YOUR SKILLS AT THE SERVICE OF THE GROUP.', 'THE OPPOSITE OF THE PACK, AND THE REAL PREVENTION.'),
      word('inclusion', 'INCLUSION', 'NOUN,', 'WELCOMING EVERYONE, WHATEVER THEIR ORIGIN, RELIGION, GENDER, ORIENTATION, HEALTH OR MEANS.', 'THERE ARE NO SECOND-CLASS PEOPLE.'),
      word('seeing-with-the-heart', 'SEEING WITH\nTHE HEART', 'PHRASE,', 'SEEING PEOPLE BEYOND THEIR LOOKS.', 'LOOK AT WHAT IS ESSENTIAL, NOT AT THE FLAW.'),
    ],
  },
];

/** Every page in order, with its section. */
export const GLOSSARY_PAGES: ReadonlyArray<{ entry: GlossaryEntry; section: GlossarySection; sectionIndex: number }> =
  GLOSSARY_SECTIONS.flatMap((section, sectionIndex) => section.entries.map((entry) => ({ entry, section, sectionIndex })));

/** The page that `step` sections away from `page` starts on (wrapping around). */
export function sectionStart(page: number, step: number): number {
  const n = GLOSSARY_SECTIONS.length;
  const current = GLOSSARY_PAGES[page]?.sectionIndex ?? 0;
  const target = (((current + step) % n) + n) % n;
  return GLOSSARY_PAGES.findIndex((p) => p.sectionIndex === target);
}

/** Press Start 2P at 8 px (core/render/text/pixelFont.ts): advance and line height of a glyph at scale 1. */
export const GLYPH = 8;
/** Gap between lines of the card's text (px). */
export const LINE_GAP = 3;

/** Greedy word wrap at `maxChars` (as PixelText does), keeping '\n'; long words are cut. */
export function wrapText(text: string, maxChars: number): string[] {
  const out: string[] = [];
  const max = Math.max(1, maxChars);
  for (const para of text.split('\n')) {
    let line = '';
    for (const w of para.split(' ').filter((s) => s.length > 0)) {
      if (!line) line = w;
      else if (line.length + 1 + w.length <= max) line += ` ${w}`;
      else {
        out.push(line);
        line = w;
      }
      while (line.length > max) {
        out.push(line.slice(0, max));
        line = line.slice(max);
      }
    }
    out.push(line);
  }
  return out;
}

export type GlossaryTextStyle = 'heading' | 'section' | 'head' | 'sub' | 'label' | 'labelFaded' | 'body' | 'faded' | 'ringed' | 'small';

/** A placed piece of a page, in px from the card's inner top-left corner (`gap`: between lines). */
export type GlossaryItem =
  | { kind: 'text'; style: GlossaryTextStyle; lines: string[]; x: number; y: number; w: number; h: number; gap: number }
  | { kind: 'rule'; x: number; y: number; w: number }
  | { kind: 'ring'; cx: number; cy: number; rx: number; ry: number; n: number };

export interface GlossaryLayout {
  items: GlossaryItem[];
  /** Height of the page's text (the counter and buttons go under it). */
  height: number;
  /** Sideways: where the two columns start (under the GLOSSARY heading when there is one). */
  columnsTop?: number;
}

/** Greedy word wrap at `maxChars`, as wrapText, but as narrow as it can be in as many lines (no word left alone on the last). */
export function balancedWrap(text: string, maxChars: number): string[] {
  const lines = wrapText(text, maxChars);
  if (lines.length < 2 || text.includes('\n')) return lines;
  const longest = Math.max(...text.split(' ').map((w) => w.length));
  for (let c = Math.max(longest, Math.ceil(text.length / lines.length)); c < maxChars; c++) {
    const narrower = wrapText(text, c);
    if (narrower.length === lines.length) return narrower;
  }
  return lines;
}

/** Steps of the hand-drawn ring's one loop (glossaryScene.ts HandRing), its end overshooting its start by G.RING_OVERSHOOT more. */
const RING_STEPS = 64;

/**
 * The points of the hand-drawn ring around a circled sense, in drawing order: a superellipse
 * (exponent `n`) that wobbles a little and whose end overshoots its start, a little higher. Pure:
 * the scene strokes them (glossaryScene.ts HandRing), the sideways layout checks they clear the text.
 */
export function ringPoints(item: { cx: number; cy: number; rx: number; ry: number; n: number }): Array<[number, number]> {
  const pts: Array<[number, number]> = [];
  const steps = RING_STEPS;
  const e = 2 / item.n;
  for (let k = 0; k <= steps + G.RING_OVERSHOOT; k++) {
    const a = -Math.PI * 0.9 + (k / steps) * Math.PI * 2;
    const wob = 1 + 0.035 * Math.sin(a * 3 + 0.6) + (k / steps) * 0.05;
    const c = Math.cos(a);
    const s = Math.sin(a);
    pts.push([item.cx + Math.sign(c) * Math.abs(c) ** e * item.rx * wob, item.cy + Math.sign(s) * Math.abs(s) ** e * item.ry * wob - (k / steps) * 2]);
  }
  return pts;
}

/** Whether (x, y) is inside the ring's first loop (ray casting over its points). */
function insideLoop(pts: ReadonlyArray<readonly [number, number]>, x: number, y: number): boolean {
  let inside = false;
  const n = RING_STEPS + 1;
  for (let i = 0, j = n - 1; i < n; j = i++) {
    const [xi, yi] = pts[i]!;
    const [xj, yj] = pts[j]!;
    if (yi > y !== yj > y && x < ((xj - xi) * (y - yi)) / (yj - yi) + xi) inside = !inside;
  }
  return inside;
}

/** The ink of `lines` centred in a block whose top-left is (x, y) and `w` wide, 8-px cells `gap` apart: [x0, y0, x1, y1] each. */
function lineBoxes(lines: readonly string[], x: number, y: number, w: number, gap: number): Array<[number, number, number, number]> {
  return lines.map((l, k) => {
    const lw = l.length * GLYPH;
    const x0 = x + Math.round((w - lw) / 2);
    const y0 = y + k * (GLYPH + gap);
    return [x0, y0, x0 + lw - 1, y0 + GLYPH - 1];
  });
}

/** Clear space kept between the ring's line (its 1.5-px stroke and soft shadow) and a glyph's ink, sideways (px). */
export const RING_CLEAR = 2;
/** How far the ring's drawn line reaches past its points: half its 1.5-px stroke and its shadow, 0.6 px across and 0.5 down (px). */
export const RING_STROKE = 1.5;

/**
 * How far (px, whole) a ring drawn as `item` must go down for its line, the start's tail and the
 * end's overshoot included (ringPoints), to keep RING_CLEAR under a box from `x0` to `x1` whose
 * lower edge is `bottom` (the sense's label above it, sideways). Pure (tested).
 */
export function ringBelow(item: { cx: number; cy: number; rx: number; ry: number; n: number }, x0: number, x1: number, bottom: number): number {
  const pts = ringPoints(item);
  let top = Infinity;
  for (let k = 1; k < pts.length; k++) {
    const [ax, ay] = pts[k - 1]!;
    const [bx, by] = pts[k]!;
    // A stretch of the line that reaches over the box (with RING_CLEAR either side).
    if (Math.max(ax, bx) >= x0 - RING_CLEAR && Math.min(ax, bx) <= x1 + RING_CLEAR) top = Math.min(top, ay, by);
  }
  return top === Infinity ? 0 : Math.max(0, Math.ceil(bottom + RING_CLEAR - top));
}

/**
 * The ring around a circled sense held sideways: `lines` centred in a block `w` x `h` whose
 * top-left is (x, y). As upright (the text's size plus RING_PAD_X, RING_PAD_Y, a rounder ring
 * first), but checked against the ring as it is drawn (its wobble and drift) so it clears every
 * glyph by RING_CLEAR, kept left of `maxRight` (the card's inner frame), and taller (`grow` px each
 * way) when it cannot clear them otherwise. Pure (tested).
 */
export function sidewaysRing(lines: readonly string[], x: number, y: number, w: number, h: number, gap: number, maxRight: number): { rx: number; ry: number; n: number; grow: number } {
  const cx = x + w / 2;
  const boxes = lineBoxes(lines, x, y, w, gap);
  const ry0 = h / 2 + G.RING_PAD_Y;
  let rx = w / 2 + G.RING_PAD_X;
  // Narrower while its right side (wobble, stroke and shadow) would reach the frame.
  const right = (r: number) => Math.max(...[2, 8].flatMap((n) => ringPoints({ cx, cy: y + h / 2, rx: r, ry: ry0, n }).map(([px]) => px))) + RING_STROKE;
  while (rx > w / 2 + RING_CLEAR && right(rx) > maxRight) rx -= 0.5;
  for (let grow = 0; grow <= 16; grow++) {
    for (const n of [2, 4, 6, 8]) {
      const pts = ringPoints({ cx, cy: y + h / 2, rx, ry: ry0 + grow, n });
      const clear = boxes.every(([x0, y0, x1, y1]) =>
        [
          [x0 - RING_CLEAR, y0 - RING_CLEAR],
          [x1 + RING_CLEAR, y0 - RING_CLEAR],
          [x0 - RING_CLEAR, y1 + RING_CLEAR],
          [x1 + RING_CLEAR, y1 + RING_CLEAR],
        ].every(([px, py]) => insideLoop(pts, px!, py!)),
      );
      if (clear) return { rx, ry: ry0 + grow, n, grow };
    }
  }
  return { rx, ry: ry0 + 16, n: 8, grow: 16 };
}

/**
 * Spacing of a page (px). COMPACT is for short views (a desktop window, at most 0.62 as wide as
 * it is tall, can be only about 300 px high): no GLOSSARY heading, tighter gaps and lines.
 */
const NORMAL = { heading: true, section: 9, head: 3, rule: 5, sub: 10, label: 4, labelRing: 10, body: 11, ring: 14, note: 8, source: 8, line: LINE_GAP };
const COMPACT = { heading: false, section: 6, head: 2, rule: 4, sub: 5, label: 2, labelRing: 8, body: 6, ring: 10, note: 4, source: 4, line: 2 };

/**
 * The exponent of the hand-drawn ring (a superellipse |x/rx|^n + |y/ry|^n = 1) around centred
 * lines: the roundest of 2 (an ellipse), 4, 6, 8 that keeps every line's ends inside it. A glyph
 * does not fill its cell, so a corner may graze the ring by a few px.
 */
export function ringExponent(lines: string[], rx: number, ry: number, gap: number = LINE_GAP): number {
  const h = lines.length * GLYPH + (lines.length - 1) * gap;
  const fits = (n: number) =>
    lines.every((l, k) => {
      const hx = Math.max(0, (l.length * GLYPH) / 2 - 4);
      const top = k * (GLYPH + gap);
      return [top + 1, top + GLYPH - 1].every((y) => Math.abs(hx / rx) ** n + Math.abs((y - h / 2) / ry) ** n <= 1);
    });
  return [2, 4, 6].find(fits) ?? 8;
}

/** Lays a page out in a card whose inner width is `inner` px (compact: for short views). Pure. */
export function layoutPage(page: number, inner: number, compact = false): GlossaryLayout {
  const { entry, section } = GLOSSARY_PAGES[page]!;
  const S = compact ? COMPACT : NORMAL;
  const items: GlossaryItem[] = [];
  const chars = (w: number) => Math.floor(w / GLYPH);
  let y = 0;
  const text = (style: GlossaryTextStyle, lines: string[], x: number | 'center', scale = 1, bold = false): { x: number; w: number; h: number } => {
    const w = Math.max(0, ...lines.map((l) => l.length)) * GLYPH * scale + (bold ? 1 : 0);
    const h = lines.length * GLYPH * scale + Math.max(0, lines.length - 1) * S.line;
    const px = x === 'center' ? Math.round((inner - w) / 2) : x;
    items.push({ kind: 'text', style, lines, x: px, y, w, h, gap: S.line });
    return { x: px, w, h };
  };
  if (S.heading) y += text('heading', ['GLOSSARY'], 'center', 2, true).h + 4;
  y += text('section', wrapText(section.title, chars(inner)), 'center').h + S.section;
  y += text('head', wrapText(entry.head, chars(inner - 1)), 0, 1, true).h + S.head;
  items.push({ kind: 'rule', x: 0, y, w: inner });
  y += S.rule;
  if (entry.sub) y += text('sub', wrapText(entry.sub, chars(inner)), 0).h + S.sub;
  for (const sense of entry.senses) {
    y += text(sense.faded ? 'labelFaded' : 'label', [sense.label], 0, 1, true).h + (sense.ring ? S.labelRing : S.label);
    if (sense.ring) {
      const lines = wrapText(sense.text, chars(inner - G.RING_PAD_X * 2));
      const t = text('ringed', lines, 'center');
      const rx = t.w / 2 + G.RING_PAD_X;
      const ry = t.h / 2 + G.RING_PAD_Y;
      items.push({ kind: 'ring', cx: t.x + t.w / 2, cy: y + t.h / 2, rx, ry, n: ringExponent(lines, rx, ry, S.line) });
      y += t.h + S.ring;
    } else {
      y += text(sense.faded ? 'faded' : 'body', wrapText(sense.text, chars(inner - 8)), 8).h + S.body;
    }
  }
  if (entry.note) y += text('small', wrapText(entry.note, chars(inner)), 0).h + S.note;
  if (section.source) y += text('small', wrapText(section.source, chars(inner)), 0).h + S.source;
  return { items, height: y };
}

/** Height of the tallest page at this inner width: the card keeps one size as the pages turn. */
export function tallestPage(inner: number, compact = false): number {
  return Math.max(...GLOSSARY_PAGES.map((_, k) => layoutPage(k, inner, compact).height));
}

/** The card's padding (less when compact), its page counter (not when compact), its button row (px). */
export const CARD_PAD = 10;
export const COMPACT_PAD = 6;
export const COUNTER_H = 8;
export const COUNTER_GAP = 6;
export const BUTTON_H = 15;
export const COMPACT_BUTTON_GAP = 5;

/** The card's height around `textH` px of text. */
export function cardHeight(textH: number, compact: boolean): number {
  return (compact ? COMPACT_PAD : CARD_PAD) * 2 + textH + (compact ? COMPACT_BUTTON_GAP : COUNTER_H + COUNTER_GAP) + BUTTON_H;
}

export interface CardFit {
  compact: boolean;
  /** Card width, padding, and the text's width inside. */
  cw: number;
  pad: number;
  inner: number;
  /** Height of the text area (every page fits, unless clipped). */
  textH: number;
  /** Even compact, the tallest page is cut at the bottom (only in views under about 300 px). */
  clipped: boolean;
  cardH: number;
  /** Sideways: the GLOSSARY heading over the two columns (layoutPageSideways); upright it goes with `compact`. */
  heading?: boolean;
}

/**
 * How the card fits a `viewW` x `viewH` view: the normal layout (8 px margins) if it fits, else
 * the compact one (no heading, no counter, tighter gaps, 4 px margins, less padding), else the
 * compact one cut to the view, so the buttons always stay on the screen. Pure (tested).
 */
export function fitCard(viewW: number, viewH: number, cardWidth: number = G.CARD_WIDTH): CardFit {
  const cw = Math.min(viewW - 16, cardWidth);
  const inner = cw - CARD_PAD * 2;
  const normal = tallestPage(inner, false);
  if (cardHeight(normal, false) <= viewH - 16) {
    return { compact: false, cw, pad: CARD_PAD, inner, textH: normal, clipped: false, cardH: cardHeight(normal, false) };
  }
  const ccw = Math.min(viewW - 8, cardWidth);
  const cinner = ccw - COMPACT_PAD * 2;
  const tall = tallestPage(cinner, true);
  const textH = Math.min(tall, Math.max(40, viewH - 8 - cardHeight(0, true)));
  return { compact: true, cw: ccw, pad: COMPACT_PAD, inner: cinner, textH, clipped: textH < tall, cardH: cardHeight(textH, true) };
}

/**
 * Held sideways (a view wider than tall): the card about twice as wide and two columns, the word
 * on the left (its section, the headword, the rule, the pronunciation or origin, the senses the
 * game is not about), the circled sense, the note and the source on the right; the page counter at
 * the right column's top right corner, < CLOSE > under both columns.
 */
export const SIDEWAYS_CARD_WIDTH = 440;
/** Between the two columns (px). */
export const SIDEWAYS_GUTTER = 16;

/** The two columns of a sideways card whose inner width is `inner` px. */
export function sidewaysColumns(inner: number): { leftW: number; rightX: number; rightW: number } {
  const leftW = Math.floor((inner - SIDEWAYS_GUTTER) / 2);
  const rightX = leftW + SIDEWAYS_GUTTER;
  return { leftW, rightX, rightW: inner - rightX };
}

/** Sideways, the space under the GLOSSARY heading (double size, across the card's top) (px). */
export const SIDEWAYS_HEADING_GAP = 3;
/**
 * Sideways spacing of the right column (px). The ring goes down to clear its label (ringBelow);
 * the note follows it as close as it reads well: `ringAfter` under the ring's line at its lowest
 * (compact, as close as the ring keeps to the glyphs inside it, RING_CLEAR); `note`, between the
 * note and the source (compact, a pixel less than upright: the ring's way under its label takes it,
 * and the smallest tablet, 320 x 198, has no pixel more to give).
 */
export const SIDEWAYS_GAPS = { normal: { ringAfter: 5, note: 8 }, compact: { ringAfter: RING_CLEAR, note: 3 } } as const;

/**
 * Lays a page out sideways, in two columns (see SIDEWAYS_CARD_WIDTH), under the GLOSSARY heading
 * when `heading` (where the view has room for it: fitCardSideways). Pure.
 */
export function layoutPageSideways(page: number, inner: number, compact = false, heading = false): GlossaryLayout {
  const { entry, section } = GLOSSARY_PAGES[page]!;
  const S = compact ? COMPACT : NORMAL;
  const gaps = compact ? SIDEWAYS_GAPS.compact : SIDEWAYS_GAPS.normal;
  const { leftW, rightX, rightW } = sidewaysColumns(inner);
  const items: GlossaryItem[] = [];
  const chars = (w: number) => Math.floor(w / GLYPH);
  /** The card's padding: the ring keeps inside its inner frame (3 px in from its edge). */
  const pad = compact ? COMPACT_PAD : CARD_PAD;
  let y = 0;
  /** The lowest edge of the column so far (its text, or its ring with the ring's wobble). */
  let bottom = 0;
  const text = (style: GlossaryTextStyle, lines: string[], x0: number, colW: number, x: number | 'center', scale = 1, bold = false): { x: number; w: number; h: number } => {
    const w = Math.max(0, ...lines.map((l) => l.length)) * GLYPH * scale + (bold ? 1 : 0);
    const h = lines.length * GLYPH * scale + Math.max(0, lines.length - 1) * S.line;
    const px = x0 + (x === 'center' ? Math.round((colW - w) / 2) : x);
    items.push({ kind: 'text', style, lines, x: px, y, w, h, gap: S.line });
    bottom = Math.max(bottom, y + h);
    return { x: px, w, h };
  };
  // The heading across the top, where there is room.
  const top = heading ? text('heading', ['GLOSSARY'], 0, inner, 'center', 2, true).h + SIDEWAYS_HEADING_GAP : 0;
  y = top;
  // The word, on the left (its section's title in balanced lines: no word alone on the second).
  y += text('section', balancedWrap(section.title, chars(leftW)), 0, leftW, 'center').h + S.section;
  y += text('head', wrapText(entry.head, chars(leftW - 1)), 0, leftW, 0, 1, true).h + S.head;
  items.push({ kind: 'rule', x: 0, y, w: leftW });
  y += S.rule;
  if (entry.sub) y += text('sub', wrapText(entry.sub, chars(leftW)), 0, leftW, 0).h + S.sub;
  const plain = entry.senses.filter((sense) => !sense.ring);
  const circled = entry.senses.filter((sense) => sense.ring);
  for (const sense of plain) {
    y += text(sense.faded ? 'labelFaded' : 'label', [sense.label], 0, leftW, 0, 1, true).h + S.label;
    y += text(sense.faded ? 'faded' : 'body', wrapText(sense.text, chars(leftW - 8)), 0, leftW, 8).h + S.body;
  }
  const leftH = bottom;
  // The circled sense, the note and the source, on the right (the counter beside the first label).
  y = top;
  bottom = 0;
  for (const sense of circled) {
    const labelY = y;
    const label = text(sense.faded ? 'labelFaded' : 'label', [sense.label], rightX, rightW, 0, 1, true);
    y += label.h + S.labelRing;
    const lines = wrapText(sense.text, chars(rightW - G.RING_PAD_X * 2));
    // The ring clears the text as drawn (sidewaysRing); taller, the text goes down as much.
    const tw = Math.max(0, ...lines.map((l) => l.length)) * GLYPH;
    const th = lines.length * GLYPH + Math.max(0, lines.length - 1) * S.line;
    const tx = rightX + Math.round((rightW - tw) / 2);
    const ring = sidewaysRing(lines, tx, y, tw, th, S.line, inner + pad - 4);
    y += ring.grow;
    // Its top and its tails keep under the label (KEY IDEA,): lower, the text goes down with it.
    y += ringBelow({ cx: tx + tw / 2, cy: y + th / 2, rx: ring.rx, ry: ring.ry, n: ring.n }, label.x, label.x + label.w, labelY + label.h);
    const t = text('ringed', lines, rightX, rightW, 'center');
    const item = { kind: 'ring', cx: t.x + t.w / 2, cy: y + t.h / 2, rx: ring.rx, ry: ring.ry, n: ring.n } as const;
    items.push(item);
    // Its lowest point as drawn (glossaryScene.ts HandRing: the wobble, the 1.5-px stroke and its
    // shadow); what follows (the note) starts SIDEWAYS_GAPS.ringAfter under its line.
    const low = Math.max(...ringPoints(item).map(([, py]) => py));
    bottom = Math.max(bottom, Math.ceil(low + RING_STROKE));
    y = Math.ceil(low + gaps.ringAfter);
  }
  if (entry.note) y += text('small', wrapText(entry.note, chars(rightW)), rightX, rightW, 0).h + gaps.note;
  if (section.source) y += text('small', wrapText(section.source, chars(rightW)), rightX, rightW, 0).h + S.source;
  return { items, height: Math.max(leftH, bottom), columnsTop: top };
}

/** Height of the tallest sideways page at this inner width. */
export function tallestPageSideways(inner: number, compact = false, heading = false): number {
  return Math.max(...GLOSSARY_PAGES.map((_, k) => layoutPageSideways(k, inner, compact, heading).height));
}

/** The sideways card's height around `textH` px of text (no counter row: it sits in the right column). */
export function cardHeightSideways(textH: number, compact: boolean): number {
  return (compact ? COMPACT_PAD : CARD_PAD) * 2 + textH + (compact ? COMPACT_BUTTON_GAP : COUNTER_GAP) + BUTTON_H;
}

/**
 * How the sideways card fits a `viewW` x `viewH` view: as fitCard, normal spacing if it fits, else
 * compact, else compact and cut (the buttons always on the screen); with the GLOSSARY heading over
 * the columns when the card still fits with it (`heading`). Pure (tested).
 */
export function fitCardSideways(viewW: number, viewH: number, cardWidth: number = SIDEWAYS_CARD_WIDTH): CardFit {
  const cw = Math.min(viewW - 16, cardWidth);
  const inner = cw - CARD_PAD * 2;
  for (const heading of [true, false]) {
    const normal = tallestPageSideways(inner, false, heading);
    if (cardHeightSideways(normal, false) <= viewH - 16) {
      return { compact: false, heading, cw, pad: CARD_PAD, inner, textH: normal, clipped: false, cardH: cardHeightSideways(normal, false) };
    }
  }
  const ccw = Math.min(viewW - 8, cardWidth);
  const cinner = ccw - COMPACT_PAD * 2;
  const withHeading = tallestPageSideways(cinner, true, true);
  if (cardHeightSideways(withHeading, true) <= viewH - 8) {
    return { compact: true, heading: true, cw: ccw, pad: COMPACT_PAD, inner: cinner, textH: withHeading, clipped: false, cardH: cardHeightSideways(withHeading, true) };
  }
  const tall = tallestPageSideways(cinner, true);
  const textH = Math.min(tall, Math.max(40, viewH - 8 - cardHeightSideways(0, true)));
  return { compact: true, heading: false, cw: ccw, pad: COMPACT_PAD, inner: cinner, textH, clipped: textH < tall, cardH: cardHeightSideways(textH, true) };
}
