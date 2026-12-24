#!/usr/bin/env python3
"""7.3 of the page recorded again: python3 -I scene73.py <recording dir (--bare=7.3)> <site dir>. Puts 7.3 into game.json as the runner now plays it: the ride
round the two waters (Ch7.RIDE_WATER, laid over the plain by the scene, on the board's map too) and where Zampano is at each of Pierre's calls; keeps every other scene."""
import json, math, re, sys
from PIL import Image, ImageDraw
REC, OUT = sys.argv[1:]
R = '/home/user/supervillained-vg1-mod1'
g = json.load(open(OUT + '/game.json')); s = next(e for e in json.load(open(REC + '/scenes.json')) if e['id'] == '7.3')
old = next(e for e in g['scenes'] if e['id'] == '7.3'); assert len(old['legs']) == len(s['legs']) == 2
def thin(path):
    out = []
    for t, x, y in path:
        if not out or math.hypot(x - out[-1][1], y - out[-1][2]) > 0.35: out.append([round(t, 1), round(x, 1), round(y, 1)])
    return out
r1 = lambda q: [round(v, 1) for v in q]
src = open(R + '/godot/src/content/campaign/chapters/ch7.gd').read()
const = lambda k: json.loads(re.sub(r',\s*\]', ']', re.search(r'const ' + k + r': Array = (\[.*?\])\n(?=\n|#|const|static)', src, re.S)[1]))
rows = [list(r) for r in json.load(open(R + '/godot/data/maps/plain.json'))['rows']]
for j, a, b in const('RIDE_WATER'):
    for i in range(a, b + 1): rows[j][i] = '~'
for i, j in const('RIDE_CLEARED'): rows[j][i] = '-'
LEG = json.load(open(R + '/godot/data/tools.json'))['LEGEND']; WALK = {1, 2, 3, 4, 6, 7, 8, 9, 12, 13}
ground = [(i, j) for j, row in enumerate(rows) for i, q in enumerate(row) if (lambda v: v == 'base' or v in WALK)(LEG[q]['ground'] if q in LEG else 'base')]
pk = open(re.sub(r'[^/]*$', '', __file__) + 'pack.py').read()                                    # its cut(): the map alone, what lies beyond its edges made clear
exec(pk[pk.index('def cut('):pk.index('maps = {}')])
def picture(m, size):
    im = cut(Image.open(f"{REC}/{m['file']}"), m, *map(int, size)); box = im.getbbox(); return im.crop(box), m['x0'] + box[0], m['y0'] + box[1]
for o, l in zip(old['legs'], s['legs']):
    p = l['path']; assert o['say'] == l['objective'] and o['stage'] == l['stage'] == 'plain'
    o |= {'s': round(l['walk1'] - l['walk0'], 1), 'd': round(sum(math.hypot(b[1] - a[1], b[2] - a[2]) for a, b in zip(p, p[1:]) if math.hypot(b[1] - a[1], b[2] - a[2]) < 2)), 'path': thin(p),
          'start': r1(l['start']), 'goal': l.get('goal'), 'treats': [r1(t) for t in l['treats']],
          'actors': [{'who': a['who'], 'name': a['name'], 'at': r1(a['at']), 'foe': a['foe']} for a in l['actors']]}
c = s['legs'][0]['calls']; print([(q[2], r1(q[:2]), r1(q[4:6]), q[3]) for q in c])
assert [q[2] for q in c] == ['HOLD', 'AT A WALK', 'AT FULL SPEED', 'AT A WALK', 'AT FULL SPEED', 'HALT']
old['legs'][0]['calls'] = [r1(c[0][4:6]) + ['Hold, then at a walk']] + [r1(q[4:6]) + [q[2].capitalize()] for q in c[2:]]
o, l = old['legs'][0], s['legs'][0]
im, x0, y0 = picture(l['image'], l['size']); im.save(f"{OUT}/plans/{o['image']['file']}", quality=86, method=4); o['image'] |= {'w': im.width, 'h': im.height, 'x0': x0, 'y0': y0}
m = g['maps']['plain']; assert m['scenes'] == ['7.3']; print('plain', m)
im, x0, y0 = picture(l['bare'], l['size']); im = im.resize((im.width // 2, im.height // 2), Image.LANCZOS); im.save(OUT + '/maps/plain.webp', quality=82, method=6)
pts = {(int(x), int(y)) for q in s['legs'] for _, x, y in q['path']}
m |= {'w': im.width * 2, 'h': im.height * 2, 'x0': x0, 'y0': y0, 'ground': len(ground), 'seen': round(100 * sum(any((i - x) ** 2 + (j - y) ** 2 <= 36 for x, y in pts) for i, j in ground) / len(ground)),
      'secs': math.floor(round(sum(q['s'] for q in old['legs']), 1) + .5)}
old['seen']['plain'] = m['seen']; old |= {'time': round(s['time'], 1), 'walk': round(s['walk'], 1), 'mini': round(s['mini'], 1)}
print('->', m, old['time'], old['walk'], o['image'], [(q['s'], q['d']) for q in old['legs']])
print('maps at 90% or more:', sum(q['seen'] >= 90 for k, q in g['maps'].items() if k != 'greenzone'), 'most ground left:', [(k, q['scenes'], round(q['ground'] * (100 - q['seen']) / 100)) for k, q in sorted(((k, q) for k, q in g['maps'].items() if k != 'greenzone'), key=lambda e: -e[1]['ground'] * (100 - e[1]['seen']))[:8]])
json.dump(g, open(OUT + '/game.json', 'w'), separators=(',', ':'))
