#!/usr/bin/env python3
"""2.1 of the page recorded again: python3 -I scene21.py <recording by the road> <recording through the columns> <site dir>. Puts 2.1 into game.json as the
runner now plays it: the road as its leg, the way through the columns as the leg's `alt`, the columns' steps (Ch2.COLUMN_TILES), its picture and the board's
map with the scene's own tiles, the ground either way passes near; keeps every other scene."""
import json, math, re, sys
from PIL import Image, ImageDraw
ROAD, COLS, OUT = sys.argv[1:]
R = '/home/user/supervillained-vg1-mod1'
g = json.load(open(OUT + '/game.json'))
s, c = (next(e for e in json.load(open(d + '/scenes.json')) if e['id'] == '2.1') for d in (ROAD, COLS))
old = next(e for e in g['scenes'] if e['id'] == '2.1'); assert len(old['legs']) == len(s['legs']) == len(c['legs']) == 1
o, l, a = old['legs'][0], s['legs'][0], c['legs'][0]
assert o['say'] == l['objective'] == a['objective'] and o['stage'] == l['stage'] == 'jerusalem' and l['treats'] == a['treats'] and not l['actors']
def thin(path):
    out = []
    for t, x, y in path:
        if not out or math.hypot(x - out[-1][1], y - out[-1][2]) > 0.35: out.append([round(t, 1), round(x, 1), round(y, 1)])
    return out
r1 = lambda q: [round(v, 1) for v in q]
secs = lambda l: round(l['walk1'] - l['walk0'], 1)
dist = lambda p: round(sum(math.hypot(b[1] - a[1], b[2] - a[2]) for a, b in zip(p, p[1:]) if math.hypot(b[1] - a[1], b[2] - a[2]) < 2))
src = open(R + '/godot/src/content/campaign/chapters/ch2.gd').read()
const = lambda k: json.loads(re.sub(r',\s*\]', ']', re.search(r'const ' + k + r': Array = (\[.*?\])\n(?=\n|#|const|static)', src, re.S)[1]))
dc = open(R + '/godot/src/content/campaign/chapters/dream_columns.gd').read(); sx, sy = (int(re.search(r'const STEP_' + k + r': int = (-?\d+)', dc)[1]) for k in 'XY')
rows = [list(r) for r in json.load(open(R + '/godot/data/maps/jerusalem.json'))['rows']]
for k, sym in (('GAP_TILES', ':'), ('GAP_STONES', ':'), ('CLEARED_TILES', '-'), ('COLUMN_TILES', 'C')):
    for i, j in const(k): rows[j][i] = sym
i, j = const('COURT_HOUSE'); rows[j][i] = 'H'
LEG = json.load(open(R + '/godot/data/tools.json'))['LEGEND']; WALK = {1, 2, 3, 4, 6, 7, 8, 9, 12, 13}
ground = [(i, j) for j, row in enumerate(rows) for i, q in enumerate(row) if (lambda v: v == 'base' or v in WALK)(LEG[q]['ground'] if q in LEG else 'base')]
near = lambda paths: round(100 * sum(any((i - x) ** 2 + (j - y) ** 2 <= 36 for x, y in {(int(x), int(y)) for p in paths for _, x, y in p}) for i, j in ground) / len(ground))
o |= {'s': secs(l), 'd': dist(l['path']), 'path': thin(l['path']), 'start': r1(l['start']), 'goal': l.get('goal'), 'treats': [r1(t) for t in l['treats']],
      'way': 'By the road', 'alt': {'way': 'Through the columns', 's': secs(a), 'd': dist(a['path']), 'path': thin(a['path'])},
      'steps': [[[i + .5, j + .5], [i + sx + .5, j + sy + .5]] for i, j in const('COLUMN_TILES')]}
pk = open(re.sub(r'[^/]*$', '', __file__) + 'pack.py').read()                                    # its cut(): the map alone, what lies beyond its edges made clear
exec(pk[pk.index('def cut('):pk.index('maps = {}')])
def picture(d, m):
    im = cut(Image.open(f"{d}/{m['file']}"), m, *map(int, l['size'])); box = im.getbbox(); return im.crop(box), m['x0'] + box[0], m['y0'] + box[1]
im, x0, y0 = picture(ROAD, l['image']); im.save(f"{OUT}/plans/{o['image']['file']}", quality=86, method=4)
o['image'] |= {'w': im.width, 'h': im.height, 'x0': x0, 'y0': y0}
m = g['maps']['jerusalem']; assert m['scenes'] == ['2.1']; print('jerusalem', m)
im, x0, y0 = picture(ROAD, l['bare']); im = im.resize((im.width // 2, im.height // 2), Image.LANCZOS); im.save(OUT + '/maps/jerusalem.webp', quality=82, method=6)
m |= {'w': im.width * 2, 'h': im.height * 2, 'x0': x0, 'y0': y0, 'ground': len(ground), 'seen': near([l['path'], a['path']]), 'secs': math.floor(secs(l) + .5)}
old['seen']['jerusalem'] = m['seen']
old |= {'time': round(s['time'], 1), 'walk': round(s['walk'], 1), 'mini': round(s['mini'], 1)}
print('->', m, old['time'], old['walk'], o['image'], (o['s'], o['d']), (o['alt']['s'], o['alt']['d']), 'near: road', near([l['path']]), 'columns', near([a['path']]), len(o['steps']), 'columns')
print('maps at 90% or more:', sum(q['seen'] >= 90 for k, q in g['maps'].items() if k != 'greenzone'), 'most ground left:', [(k, q['scenes'], round(q['ground'] * (100 - q['seen']) / 100)) for k, q in sorted(((k, q) for k, q in g['maps'].items() if k != 'greenzone'), key=lambda e: -e[1]['ground'] * (100 - e[1]['seen']))[:8]])
json.dump(g, open(OUT + '/game.json', 'w'), separators=(',', ':'))
