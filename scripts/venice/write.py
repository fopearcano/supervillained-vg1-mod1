"""Writes level 3's plan (scripts/venice/plan.py OUT) into the game's sources. Development only
(docs/VENICE.md):

    python3 -I scripts/venice/write.py OUT [--check] [--floors-only] [--root DIR]

- the `venice` and `stMarks` entries of src/content/maps/storyMaps.ts (their rows; the buildings
  from venicePlan.ts),
- the `lido` entry of src/content/maps/errands/level3.ts (level 3's errand stage, which 3.2 and
  3.4 also stage their scenes on),
- src/content/maps/venicePlan.ts: the three stages' buildings, the places the scenes use besides
  their markers, and the spots, lines and lines spoken that tests/venicePlan.test.ts checks,
- the floor designs `3:venice`, `3:stMarks` and `3:lido` in both art manifests (the same in each;
  public/environment-ink*/manifest.json), every other design and zone left as it is.

With --check nothing is written: it says which files would change (exit 1 if any). --floors-only
writes the floor designs alone, and `--root DIR` reads and writes DIR instead of the repository (a
copy): the art importer (scripts/art/import_brief.py) runs plan.py and this after new floor frames.
"""
import json
import os
import re
import sys

argv = sys.argv[1:]
REPO = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
if '--root' in argv:
    k = argv.index('--root')
    REPO = os.path.abspath(argv[k + 1])
    del argv[k:k + 2]
args = [a for a in argv if not a.startswith('--')]
if len(args) != 1:
    sys.exit('usage: python3 -I scripts/venice/write.py OUT [--check] [--floors-only] [--root DIR]')
OUT = os.path.abspath(args[0])
CHECK = '--check' in argv
FLOORS_ONLY = '--floors-only' in argv
STAGES = {k: json.load(open(os.path.join(OUT, f'{k}.json'))) for k in ('venice', 'stMarks', 'lido')}
FLOORS = {k: json.load(open(os.path.join(OUT, f'floor_{k}.json'))) for k in STAGES}
CONST = {'venice': 'VENICE', 'stMarks': 'ST_MARKS', 'lido': 'LIDO'}
changed = []


def put(path, text):
    """Write `text` (lines ending in \\n) to `path`, in the line endings the file has today."""
    full = os.path.join(REPO, path)
    old = open(full, encoding='utf8', newline='').read() if os.path.exists(full) else None
    if old is not None and '\r\n' in old:
        text = text.replace('\r\n', '\n').replace('\n', '\r\n')
    if old == text:
        return
    changed.append(path)
    if not CHECK:
        with open(full, 'w', encoding='utf8', newline='') as f:
            f.write(text)


def num(v):
    return str(int(v)) if float(v).is_integer() else repr(round(float(v), 3))


def pt(v):
    return '{ x: %s, y: %s }' % (num(v[0]), num(v[1]))


def entry_block(key, comment, rows_indent='      '):
    d = STAGES[key]
    rows = ''.join(f"{rows_indent}'{r}',\n" for r in d['rows'])
    out = ''.join(f'  {c}\n' for c in comment)
    out += f'  {key}: {{\n'
    out += f"    theme: '{d['theme']}',\n    base: '{d['base']}',\n"
    if d.get('apron'):
        out += f"    apron: '{d['apron']}',\n"
    out += '    rows: [\n' + rows + '    ],\n'
    out += f"    buildings: {CONST[key]}_BUILDINGS,\n  }},\n"
    return out


def replace_entry(text, key, block, after=None):
    """Replaces the `  key: {` ... `\n  },\n` entry of an object literal (or adds it after `after`)."""
    head = f'\n  {key}: {{\n'
    # the entry's doc comment, if any, goes with it
    if head in text:
        start = text.index(head) + 1
        doc = text.rfind('\n  /**', 0, start)
        if doc >= 0 and text[doc:start].count('*/') == 1 and text[text.index('*/', doc) + 2:start].strip() == '':
            start = doc + 1
        end = text.index('\n  },\n', start) + len('\n  },\n')
        return text[:start] + block + text[end:]
    if after is None:
        return text
    a = text.index(f'\n  {after}: {{\n')
    a = text.index('\n  },\n', a) + len('\n  },\n')
    return text[:a] + block + text[a:]


def remove_entry(text, key):
    return replace_entry(text, key, '') if f'\n  {key}: {{\n' in text else text


# --------------------------------------------------------------------------- the floor designs
def write_floors():
    """The three designs into both manifests (every other design kept, in its place)."""
    for bank in ('environment-ink', 'environment-ink-vibrant'):
        p = f'public/{bank}/manifest.json'
        text = open(os.path.join(REPO, p), encoding='utf8').read()
        m = json.loads(text)
        frames = set(m['zones']['ch03_venice']['frames'])
        fd = {}
        for key, design in m['floorDesigns'].items():
            if key in ('3:venice', '3:lido', '3:stMarks'):
                if key == '3:venice':
                    for k in STAGES:
                        fd[f'3:{k}'] = FLOORS[k]
                continue
            fd[key] = design
        for k in STAGES:
            fd.setdefault(f'3:{k}', FLOORS[k])
            missing = sorted({f for f in FLOORS[k]['tiles'].values() if f not in frames})
            if missing:
                sys.exit(f'{p}: the {k} design names frames the zone does not have: {missing[:8]}')
        m['floorDesigns'] = fd
        put(p, json.dumps(m, indent=2, ensure_ascii=False) + '\n')


def done():
    print(('would change: ' if CHECK else 'written: ') + (', '.join(changed) or 'nothing'))
    sys.exit(1 if CHECK and changed else 0)


if FLOORS_ONLY:
    write_floors()
    done()

# ------------------------------------------------------------------ storyMaps.ts: venice, stMarks
VENICE_DOC = [
    '/**',
    ' * 3.1: San Marco and the Castello shore in 1202, 40 x 78 (docs/VENICE.md): north up-left (-i), east',
    " * up-right (-j). The riva and the Molo along the Bacino (i 19-23) over five rii, the Arsenale's",
    ' * gate, the squero, Campo Bragora, the calle to Campo San Zaccaria and Campo San Provolo, the',
    " * canons' yard behind the Basilica, the Piazza and the Piazzetta; the fleet moored at the Molo's",
    ' * piers (1 the horse transports, 2 the galleys, 3 the great ships, 8 the pulley) and the empty',
    ' * berths at the Castello shore (4, 5, 6); S the riva at the squero, 7 the Molo below the',
    " * Piazzetta. Its buildings stand on '%' tiles, its ships on '~' (venicePlan.ts).",
    ' */',
]
STMARKS_DOC = [
    '/**',
    " * 3.3 and the end of 3.4: inside Saint Mark's, 22 x 26 (docs/VENICE.md), seen as a doll's house:",
    ' * the north and east walls whole (gold mosaic), the south and west walls cut down. S the crossing',
    ' * among the envoys, 2 THE FRONT before the presbytery, 7 the marshal, 4 the cantor by the ambo,',
    ' * 0 the Doge at its foot; the Venetians and the envoys at places of venicePlan.ts (ST_MARKS_PLACES).',
    ' */',
]
LIDO_DOC = [
    '/**',
    ' * 3.2 and 3.4: the north end of the Lido in 1202 (the island of Saint Nicholas), 72 x 44',
    ' * (docs/VENICE.md), turned 28 degrees: -i the island\'s axis to the NNE (San Nicolo and the port',
    ' * up-left), -j the Adriatic (up-right), +j the lagoon (down-left). The beach and the dunes, San',
    " * Nicolo's precinct, the camp's road and lanes, the lords' quarter and its council awning, two",
    " * battalions' tents (1-6) and empty pitches, the poorest pilgrims' tents, the landing (S, 0 Pierre,",
    " * 7 the gangplank to the Doge's galley), the Venetian market (9 the bread seller) and its jetty; 8",
    " * before the council awning. Also 3.2's and 3.4's errands' stage (content/campaign/chapters/ch3.ts).",
    ' */',
]

p = 'src/content/maps/storyMaps.ts'
s = open(os.path.join(REPO, p), encoding='utf8').read()
s = replace_entry(s, 'venice', entry_block('venice', VENICE_DOC))
s = replace_entry(s, 'stMarks', entry_block('stMarks', STMARKS_DOC), after='venice')
s = remove_entry(s, 'lido')
imp = "import { ST_MARKS_BUILDINGS, VENICE_BUILDINGS } from './venicePlan';\n"
if imp not in s:
    s = s.replace("import { ERRAND_MAPS } from './errands';\n", "import { ERRAND_MAPS } from './errands';\n" + imp)
put(p, s)

# --------------------------------------------------------------- errands/level3.ts: the lido
p = 'src/content/maps/errands/level3.ts'
put(p, (
    "import type { StoryMap } from '../mapRows';\n"
    "import { LIDO_BUILDINGS } from '../venicePlan';\n\n"
    "/**\n"
    " * Level 3's errand stage: the Lido (3.2's fares, 3.4's food), the big stage of its errands, the\n"
    " * long walks to gather things and see off foes (content/campaign/chapters/errand.ts), where 3.2\n"
    " * and 3.4 also stage their scenes. Written by scripts/venice/write.py from scripts/venice/plan.py\n"
    " * (docs/VENICE.md). ASCII rows, the same legend as every story map (systems/world/tiles.ts); digits\n"
    " * are markers for the scripts.\n"
    " */\n"
    "export const LEVEL3_ERRAND_MAPS = {\n"
    + entry_block('lido', LIDO_DOC) +
    "} satisfies Record<string, StoryMap>;\n"
))

# ------------------------------------------------------------------------------ venicePlan.ts
def places_block(places):
    """Places named NAME0, NAME1... become an array NAME; the others stay points."""
    groups, order = {}, []
    for k, v in places.items():
        m = re.fullmatch(r'([A-Z_]*[A-Z])(\d+)', k)
        g = m.group(1) if m else k
        if g not in groups:
            groups[g] = []
            order.append(g)
        groups[g].append((int(m.group(2)) if m else None, v))
    out = []
    for g in order:
        vs = groups[g]
        if vs[0][0] is None:
            out.append(f'  {g}: {pt(vs[0][1])},')
        elif [n for n, _ in vs] == list(range(len(vs))):
            out.append(f'  {g}: [{", ".join(pt(v) for _, v in vs)}],')
        else:
            out += [f'  {g}{n}: {pt(v)},' for n, v in vs]
    return '\n'.join(out)


def ref(v):
    return pt(v) if isinstance(v, list) else f"'{v}'"


PLACES_DOC = {
    'venice': "/** 3.1's places on `venice` besides its markers: Pierre at the start and his way through the city (LEAD). */",
    'stMarks': "/** 3.3's places in `stMarks` besides its markers: the two envoys behind the marshal. */",
    'lido': ("/**\n"
             " * 3.2's and 3.4's places on `lido` besides its markers: the marshal (and the Doge) by the landing,\n"
             " * also where the bowl is handed over; the five lords' pavilions (LORD); where each errand starts\n"
             " * (NICOLO, MARKET) with Pierre beside him; the bread seller's way to the council awning (SEL) and\n"
             " * where he goes after it; the two at the awning; the guard's beat (GUARD_A, GUARD_B).\n"
             " */"),
}
ts = [
    "/**",
    " * Level 3's stages (Venice and the Lido, 1201-1202; docs/VENICE.md): their buildings bigger than a",
    " * tile (systems/world/buildings.ts: each on '%' tiles of the stage's rows, a ship's on '~', (i, j) its",
    " * back corner), the places their scenes name besides the markers (content/campaign/chapters/ch3.ts),",
    " * and what tests/venicePlan.test.ts checks: who stands at each spot (the room he needs), the straight",
    " * lines scripted characters walk, and every line said by somebody standing on a stage with Zampano",
    " * where the script has him (the tableau rule: the speaker on the screen). Written by",
    " * scripts/venice/write.py from scripts/venice/plan.py with the stages' rows: change the plan, not",
    " * this file. Map data (the real places the plan follows) (c) OpenStreetMap contributors (ODbL).",
    " */",
    "import type { BuildingPlacement } from '../../systems/world/buildings';",
    "",
]
for k, d in STAGES.items():
    ts.append(f'export const {CONST[k]}_BUILDINGS: readonly BuildingPlacement[] = [')
    ts += [f"  {{ kind: '{b['kind']}', i: {b['i']}, j: {b['j']} }}," for b in d['buildings']]
    ts.append('];')
    ts.append('')
for k, d in STAGES.items():
    ts.append(PLACES_DOC[k])
    ts.append(f'export const {CONST[k]}_PLACES = {{')
    ts.append(places_block(d['places']))
    ts.append('} as const;')
    ts.append('')
ts += [
    "/** Who stands at a spot: a dog (the cast's dogs, the Doge: CAST_BOX), a man (a 120 px man), a thing picked up or a threshold. */",
    "export type SpotWho = 'dog' | 'man' | 'pickup' | 'threshold';",
    "",
    "/** A stage's marker or place (LEAD3: the fourth of LEAD), or a grid point. */",
    "export type PlaceRef = string | { readonly x: number; readonly y: number };",
    "",
    "/** A spot of a stage, who stands there and the free ground (tiles) he needs round it. */",
    "export interface Level3Spot {",
    "  readonly name: string;",
    "  readonly who: SpotWho;",
    "  readonly clear: number;",
    "  /** A man: the scenes he stands there in (none: a point he only passes on a line). */",
    "  readonly scenes?: readonly string[];",
    "}",
    "",
    "/** A straight line (point to point) a scripted character walks, and his body (a man 0.45, a dog 0.25). */",
    "export interface Level3Line {",
    "  readonly name: string;",
    "  readonly who: 'dog' | 'man';",
    "  readonly points: readonly PlaceRef[];",
    "}",
    "",
    "/** A line said by somebody standing on the stage (`at`), with Zampano where the script has him (`player`). */",
    "export interface Level3Say {",
    "  readonly scene: string;",
    "  readonly speaker: string;",
    "  readonly at: PlaceRef;",
    "  readonly player: PlaceRef;",
    "  readonly text: string;",
    "}",
    "",
]
for name, field, typ in (('SPOTS', 'spots', 'Level3Spot'), ('LINES', 'lines', 'Level3Line'), ('SAYS', 'says', 'Level3Say')):
    ts.append(f'export const LEVEL3_{name}: Readonly<Record<\'venice\' | \'stMarks\' | \'lido\', readonly {typ}[]>> = {{')
    for k, d in STAGES.items():
        ts.append(f'  {k}: [')
        for x in d[field]:
            if field == 'spots':
                scenes = f", scenes: [{', '.join(repr(c) for c in x['scenes'])}]" if x.get('scenes') else ''
                ts.append(f"    {{ name: '{x['name']}', who: '{x['who']}', clear: {num(x['clear'])}{scenes} }},")
            elif field == 'lines':
                ts.append(f"    {{ name: {json.dumps(x['name'])}, who: '{x['who']}', points: [{', '.join(ref(p) for p in x['points'])}] }},")
            else:
                ts.append(f"    {{ scene: '{x['scene']}', speaker: {json.dumps(x['speaker'])}, at: {ref(x['at'])}, player: {ref(x['player'])}, text: {json.dumps(x['text'])} }},")
        ts.append('  ],')
    ts.append('};')
    ts.append('')
put('src/content/maps/venicePlan.ts', '\n'.join(ts))

write_floors()
done()
