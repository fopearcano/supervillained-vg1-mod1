"""Writes level 3's plan (scripts/venice/plan.py OUT) into the game's data. Development only
(docs/VENICE.md):

    python3 -I scripts/venice/write.py OUT [--check] [--floors-only] [--root DIR]

- the three stages, godot/data/maps/venice.json (3.1), stMarks.json (3.3 and the end of 3.4) and
  lido.json (level 3's errand stage, which 3.2 and 3.4 also stage their scenes on): each its theme,
  base, apron (when it has one), rows and buildings, then its width, height and checksum,
- godot/data/plans/venice.json: the three stages' buildings, the places the scenes use besides
  their markers, and the spots, lines and lines spoken that the Venice plan's tests check
  (VENICE_BUILDINGS, ST_MARKS_BUILDINGS, LIDO_BUILDINGS, VENICE_PLACES, ST_MARKS_PLACES,
  LIDO_PLACES, LEVEL3_SPOTS, LEVEL3_LINES, LEVEL3_SAYS), every number as it was printed into the
  TS game's venicePlan.ts until phase 16 of the Godot port (a place rounded to 3 decimals),
- the floor designs `3:venice`, `3:stMarks` and `3:lido` in both art manifests (the same in each;
  godot/art/environment-ink*/manifest.json), every other design and zone left as it is.

With --check nothing is written: it says which files would change (exit 1 if any). --floors-only
writes the floor designs alone, and `--root DIR` reads and writes DIR instead of the repository (a
copy): the art importer (scripts/art/import_brief.py) runs plan.py and this after new floor frames.
Since phase 16 the data files are the source (docs/godot-port/reference/phase16-design-note.md):
the TS game's stages (src/) stay as they were.
"""
import json
import os
import re
import sys

argv = sys.argv[1:]
REPO = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
sys.path.insert(0, os.path.join(REPO, 'scripts', 'shared'))   # python3 -I ignores PYTHONPATH
import godot_data  # noqa: E402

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
SOURCE = 'scripts/venice/write.py'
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


def put_data(name, value):
    """A data file (godot/data/<name>.json, scripts/shared/godot_data.py) written with `value` unless --check."""
    if godot_data.write(name, SOURCE, value, REPO, CHECK):
        changed.append(f'{godot_data.DATA_DIR.as_posix()}/{name}.json')


def num(v):
    """A number as the plan's TS literal had it (venicePlan.ts): an integer plain, else rounded to 3 decimals."""
    return int(v) if float(v).is_integer() else round(float(v), 3)


def pt(v):
    return {'x': num(v[0]), 'y': num(v[1])}


def ref(v):
    """A PlaceRef: a grid point { x, y }, or the name of a marker or a place."""
    return pt(v) if isinstance(v, list) else v


def buildings_of(d):
    return [{'kind': b['kind'], 'i': b['i'], 'j': b['j']} for b in d['buildings']]


def stage_value(d):
    """A stage's map file (the StoryMap's fields in its order; godot_data.map_value adds width, height, checksum)."""
    out = {'theme': d['theme'], 'base': d['base']}
    if d.get('apron'):
        out['apron'] = d['apron']
    out['rows'] = list(d['rows'])
    out['buildings'] = buildings_of(d)
    return godot_data.map_value(out)


# --------------------------------------------------------------------------- the floor designs
def write_floors():
    """The three designs into both manifests (every other design kept, in its place)."""
    for bank in ('environment-ink', 'environment-ink-vibrant'):
        p = f'godot/art/{bank}/manifest.json'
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

# ------------------------------------------------------------- the stages: maps/<key>.json
for k, d in STAGES.items():
    put_data(f'maps/{k}', stage_value(d))


# ------------------------------------------------------------------------ plans/venice.json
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
    out = {}
    for g in order:
        vs = groups[g]
        if vs[0][0] is None:
            out[g] = pt(vs[0][1])
        elif [n for n, _ in vs] == list(range(len(vs))):
            out[g] = [pt(v) for _, v in vs]
        else:
            for n, v in vs:
                out[f'{g}{n}'] = pt(v)
    return out


def spot(x):
    out = {'name': x['name'], 'who': x['who'], 'clear': num(x['clear'])}
    if x.get('scenes'):
        out['scenes'] = list(x['scenes'])
    return out


def line(x):
    return {'name': x['name'], 'who': x['who'], 'points': [ref(p) for p in x['points']]}


def say(x):
    return {'scene': x['scene'], 'speaker': x['speaker'], 'at': ref(x['at']), 'player': ref(x['player']), 'text': x['text']}


plan = {}
for k, d in STAGES.items():
    plan[f'{CONST[k]}_BUILDINGS'] = buildings_of(d)
for k, d in STAGES.items():
    plan[f'{CONST[k]}_PLACES'] = places_block(d['places'])
for name, field, of in (('SPOTS', 'spots', spot), ('LINES', 'lines', line), ('SAYS', 'says', say)):
    plan[f'LEVEL3_{name}'] = {k: [of(x) for x in d[field]] for k, d in STAGES.items()}
put_data('plans/venice', plan)

write_floors()
done()
