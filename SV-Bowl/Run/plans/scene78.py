#!/usr/bin/env python3
"""7.8 of the page recorded again: python3 -I scene78.py <first way's recording> <recording with --last=7.8> <site dir>. Puts 7.8 into game.json as the runner now
plays it, both ways: straight to the two sights, and stopping at the four places (Ch7.LOST, plan.gd's `lost`); keeps every other scene."""
import json, math, re, sys
from PIL import Image, ImageDraw
A, B, OUT = sys.argv[1:]
R = '/home/user/supervillained-vg1-mod1'
g = json.load(open(OUT + '/game.json')); s, b = (next(e for e in json.load(open(d + '/scenes.json')) if e['id'] == '7.8') for d in (A, B))
old = next(e for e in g['scenes'] if e['id'] == '7.8'); assert len(old['legs']) == len(s['legs']) == len(b['legs']) == 2
def thin(path):
    out = []
    for t, x, y in path:
        if not out or math.hypot(x - out[-1][1], y - out[-1][2]) > 0.35: out.append([round(t, 1), round(x, 1), round(y, 1)])
    return out
r1 = lambda q: [round(v, 1) for v in q]
secs = lambda l: round(l['walk1'] - l['walk0'], 1)
dist = lambda p: round(sum(math.hypot(q[1] - a[1], q[2] - a[2]) for a, q in zip(p, p[1:]) if math.hypot(q[1] - a[1], q[2] - a[2]) < 2))
o, l, a = old['legs'][0], s['legs'][0], b['legs'][0]; assert all(old['legs'][k]['say'] == s['legs'][k]['objective'] == b['legs'][k]['objective'] for k in (0, 1))
NAME = {'sack': 'A sack', 'rope': 'A rope', 'biscuitSack': 'Ships’ biscuit', 'waterskin': 'A waterskin', 'K': 'A bookshelf'}
def words(t):
    return re.sub(r'(^|[.:?!] )(\w)', lambda m: m[1] + (m[2].upper() if m[1] != ': ' else m[2]), t.replace('\n', ' ').lower()).replace('watson', 'Watson')
spots = l['lost']['places']; near = lambda p: [round(min(math.hypot(x - q[0], y - q[1]) for _, x, y in p), 1) for q in spots]
print('nearest to the four places: straight', near(l['path']), 'stopping', near(a['path'])); assert max(near(a['path'])) < 2.2 and near(l['path'])[2] > 10
rest = lambda n, k: {'s': secs(n), 'd': dist(n['path']), 'path': thin(n['path']), 'treats': [r1(t) for t in n['treats']], 'things': [[*r1(t[:2]), t[2]] for t in n['things']], 'got': n.get('collected'),
    'actors': [{'who': q['who'], 'name': q['name'], 'at': r1(q['at']), 'foe': q['foe']} for q in n['actors']]}
o |= rest(l, 0) | {'lost': {'places': [[*r1(q[:2]), words(q[2])] for q in spots], 'others': [[*r1(q[:2]), NAME[q[2]]] for q in l['lost']['others'] if q[2] in NAME]},
      'way': 'Straight to the two sights', 'alt': {'way': 'Stopping at the four places', 's': secs(a), 'd': dist(a['path']), 'path': thin(a['path']), 'mark': [67.5, 30.5]}}
old['legs'][1] |= rest(s['legs'][1], 1)
pk = open(re.sub(r'[^/]*$', '', __file__) + 'pack.py').read()                                    # its cut(): the map alone, what lies beyond its edges made clear
exec(pk[pk.index('def cut('):pk.index('maps = {}')])
m = l['image']; im = cut(Image.open(f"{A}/{m['file']}"), m, *map(int, l['size'])); box = im.getbbox(); im = im.crop(box); d = o['image']
assert (im.width, im.height, m['x0'] + box[0], m['y0'] + box[1]) == (d['w'], d['h'], d['x0'], d['y0'])
im.save(f"{OUT}/plans/{d['file']}", quality=86, method=4)
old |= {'time': round(s['time'], 1), 'walk': round(s['walk'], 1), 'mini': round(s['mini'], 1)}
LEG = json.load(open(R + '/godot/data/tools.json'))['LEGEND']; WALK = {1, 2, 3, 4, 6, 7, 8, 9, 12, 13}
rows = json.load(open(R + '/godot/data/maps/city.json'))['rows']
ground = [(i, j) for j, row in enumerate(rows) for i, c in enumerate(row) if (lambda v: v == 'base' or v in WALK)(LEG[c]['ground'] if c in LEG else 'base')]
def share(paths):
    pts = {(int(x), int(y)) for p in paths for _, x, y in p}
    return round(100 * sum(any((i - x) ** 2 + (j - y) ** 2 <= 36 for x, y in pts) for i, j in ground) / len(ground))
ways = lambda e: [p for q in e['legs'] if q['stage'] == 'city' for p in [q['path']] + ([q['alt']['path']] if q.get('alt') else [])]
m = g['maps']['city']; assert m['ground'] == len(ground); print('city', m['seen'], m['secs'], old['seen'], 'straight alone', share([o['path']]))
old['seen']['city'] = share(ways(old)); m['seen'] = share([p for e in g['scenes'] if e['id'] != '1.0' for p in ways(e)])
m['secs'] = round(sum(q['s'] for e in g['scenes'] for q in e['legs'] if q['stage'] == 'city'))
print('->', m['seen'], m['secs'], old['seen'], old['time'], old['walk'], (o['s'], o['d']), (o['alt']['s'], o['alt']['d']))
print('maps at 90% or more:', sum(q['seen'] >= 90 for k, q in g['maps'].items() if k != 'greenzone'), 'most ground left:', [(k, q['scenes'], round(q['ground'] * (100 - q['seen']) / 100)) for k, q in sorted(((k, q) for k, q in g['maps'].items() if k != 'greenzone'), key=lambda e: -e[1]['ground'] * (100 - e[1]['seen']))[:6]])
json.dump(g, open(OUT + '/game.json', 'w'), separators=(',', ':'))
