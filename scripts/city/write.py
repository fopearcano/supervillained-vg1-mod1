"""Writes city.json (scripts/city/plan.py) into the game's sources: the city's rows in storyMaps.ts
(the `city` entry) and src/content/maps/cityPlan.ts (its buildings and the places its scenes use).
Development only (docs/CITY.md):  python3 -I scripts/city/write.py OUT_DIR/city.json"""
import json
import os
import sys

d = json.load(open(sys.argv[1]))
repo = os.path.normpath(os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..'))
p = repo + '/src/content/maps/storyMaps.ts'
s = open(p).read()
start = s.index('  city: {\n')
end = s.index('\n  },\n', start) + len('\n  },\n')
rows = ''.join(f"      '{r}',\n" for r in d['rows'])
block = (
    "  city: {\n"
    "    theme: 'constantinople',\n"
    "    base: ':',\n"
    "    // The big Constantinople (DECISIONS.md, \"The big Constantinople\"): the Great Palace and the\n"
    "    // Boukoleon by the Marmara (the top of the screen), the Hippodrome, the Augustaion before the\n"
    "    // Great Church, the Mese west through the fora of Constantine and Theodosius, the Sphorakion\n"
    "    // (Niketas's courtyard, '9'), the Embolos down to Perama, the Italians' quarters and the Golden\n"
    "    // Horn's wall and quay (the bottom-left). Its buildings bigger than a tile stand on '%' tiles\n"
    "    // (cityPlan.ts, systems/world/buildings.ts).\n"
    "    rows: [\n" + rows + "    ],\n"
    "    buildings: CITY_BUILDINGS,\n"
    "  },\n"
)
s = s[:start] + block + s[end:]
if "from './cityPlan'" not in s:
    s = s.replace("import { ERRAND_MAPS } from './errands';", "import { CITY_BUILDINGS } from './cityPlan';\nimport { ERRAND_MAPS } from './errands';")
open(p, 'w').write(s)

lines = []
for b in d['buildings']:
    lines.append(f"  {{ kind: '{b['kind']}', i: {b['i']}, j: {b['j']} }},")
spots = []
def pt(v):
    return '{ x: %s, y: %s }' % (v[0], v[1])
for k, v in d['spots'].items():
    if isinstance(v, dict):
        spots.append(f"  {k}: {{")
        for kk, vv in v.items():
            spots.append(f"    {kk}: {pt(vv)},")
        spots.append("  },")
    elif isinstance(v[0], list):
        spots.append(f"  {k}: [{', '.join(pt(x) for x in v)}],")
    else:
        spots.append(f"  {k}: {pt(v)},")
ts = (
    "/**\n"
    " * The big Constantinople's buildings bigger than a tile (systems/world/buildings.ts: each on '%'\n"
    " * tiles of the city's rows in storyMaps.ts, (i, j) its back corner) and the places its scenes name\n"
    " * that are not markers (content/campaign/chapters/ch7.ts). Laid out with the city's rows (DECISIONS.md,\n"
    " * \"The big Constantinople\"); a building moved in the rows must move here too (tests/cityPlan.test.ts).\n"
    " */\n"
    "import type { BuildingPlacement } from '../../systems/world/buildings';\n\n"
    "export const CITY_BUILDINGS: readonly BuildingPlacement[] = [\n" + '\n'.join(lines) + "\n];\n\n"
    "/** Places in the city (grid points) its scenes use besides its markers. */\n"
    "export const CITY_SPOTS = {\n" + '\n'.join(spots) + "\n} as const;\n"
)
open(repo + '/src/content/maps/cityPlan.ts', 'w').write(ts)
print('written', len(d['rows']), 'rows,', len(d['buildings']), 'buildings')
