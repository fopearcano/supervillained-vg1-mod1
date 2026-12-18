"""Writes the city's plan (scripts/city/plan.py OUT) into the game's data: the `city` stage
(godot/data/maps/city.json: its theme, base, rows and buildings) and its plan
(godot/data/plans/city.json: CITY_BUILDINGS, the buildings bigger than a tile, and CITY_SPOTS, the
places its scenes use besides its markers). Development only (docs/CITY.md):

    python3 -I scripts/city/write.py OUT [--check] [--root DIR]

OUT is the folder plan.py wrote (OUT/city.json, the old form, is read the same). With --check nothing
is written: it says which files would change (exit 1 if any). `--root DIR` reads and writes DIR
instead of the repository (a copy). Since phase 16 of the Godot port the data files are the source
(docs/godot-port/reference/phase16-design-note.md): the TS game's stages (src/) stay as they were.
The city's floor design (floorDesigns["7:city"] in both art manifests) is scripts/city/floor.mjs's.
"""
import json
import os
import sys

argv = sys.argv[1:]
REPO = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
sys.path.insert(0, os.path.join(REPO, 'scripts', 'shared'))   # python3 -I ignores PYTHONPATH
import godot_data  # noqa: E402

ROOT = REPO
if '--root' in argv:
    k = argv.index('--root')
    if k + 1 >= len(argv):
        sys.exit('usage: python3 -I scripts/city/write.py OUT [--check] [--root DIR]')
    ROOT = os.path.abspath(argv[k + 1])
    del argv[k:k + 2]
args = [a for a in argv if not a.startswith('--')]
if len(args) != 1:
    sys.exit('usage: python3 -I scripts/city/write.py OUT [--check] [--root DIR]')
CHECK = '--check' in argv
OUT = os.path.abspath(args[0])
PLAN = OUT if os.path.isfile(OUT) else os.path.join(OUT, 'city.json')
d = json.load(open(PLAN, encoding='utf-8'))
SOURCE = 'scripts/city/write.py'
changed = []


def put(name, value):
    """A data file (godot/data/<name>.json) written with `value` unless --check; noted if its text changes."""
    if godot_data.write(name, SOURCE, value, ROOT, CHECK):
        changed.append(f'{godot_data.DATA_DIR.as_posix()}/{name}.json')


def pt(v):
    """A grid point [x, y] of the plan as the scenes read it: { x, y }."""
    return {'x': v[0], 'y': v[1]}


buildings = [{'kind': b['kind'], 'i': b['i'], 'j': b['j']} for b in d['buildings']]
spots = {}
for k, v in d['spots'].items():
    if isinstance(v, dict):
        spots[k] = {kk: pt(vv) for kk, vv in v.items()}
    elif isinstance(v[0], list):
        spots[k] = [pt(x) for x in v]
    else:
        spots[k] = pt(v)

put('maps/city', godot_data.map_value({'theme': 'constantinople', 'base': ':', 'rows': list(d['rows']), 'buildings': buildings}))
put('plans/city', {'CITY_BUILDINGS': buildings, 'CITY_SPOTS': spots})
print('city:', len(d['rows']), 'rows,', len(d['buildings']), 'buildings')
print(('would change: ' if CHECK else 'written: ') + (', '.join(changed) or 'nothing'))
sys.exit(1 if CHECK and changed else 0)
