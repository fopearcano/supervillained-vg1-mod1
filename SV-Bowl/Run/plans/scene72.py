#!/usr/bin/env python3
"""7.2 of the page recorded again: python3 -I scene72.py <recording dir> <site dir>. Puts 7.2 as the runner now plays it into game.json (its routes, its
times, its picture, the share of the landing passed near), with the road that burns (Ch7.ROAD_FIRE) and each volley's rings and the banner's cover, keeping every other scene."""
import json, math, re, sys
from PIL import Image, ImageDraw
REC, OUT = sys.argv[1:]
R = '/home/user/supervillained-vg1-mod1'
g = json.load(open(OUT + '/game.json')); s = next(e for e in json.load(open(REC + '/scenes.json')) if e['id'] == '7.2')
old = next(e for e in g['scenes'] if e['id'] == '7.2'); assert len(old['legs']) == len(s['legs']) == 3
def thin(path):
    out = []
    for t, x, y in path:
        if not out or math.hypot(x - out[-1][1], y - out[-1][2]) > 0.35: out.append([round(t, 1), round(x, 1), round(y, 1)])
    return out
r1 = lambda q: [round(v, 1) for v in q]
src = open(R + '/godot/src/content/campaign/chapters/ch7.gd').read(); cfg = open(R + '/godot/src/config/config.gd').read(); vol = cfg[cfg.index('class VOLLEY'):]
num = lambda k: float(re.search(r'const ' + k + r'\b[^=]*= ([\d.]+)', vol)[1])
x0, y0, x1, y1 = map(int, re.search(r'const ROAD_FIRE[^=]*= \[(\d+), (\d+), (\d+), (\d+)\]', src).groups())
LEG = json.load(open(R + '/godot/data/tools.json'))['LEGEND']; WALK = {1, 2, 3, 4, 6, 7, 8, 9, 12, 13}; mp = json.load(open(R + '/godot/data/maps/field.json'))
ground = [(i, j) for j, row in enumerate(mp['rows']) for i, c in enumerate(row) if (lambda v: v == 'base' or v in WALK)(LEG[c]['ground'] if c in LEG else 'base')]
for o, l in zip(old['legs'], s['legs']):
    p = l['path']; assert o['say'] == l['objective'] and o['stage'] == l['stage'] == 'field'
    o |= {'s': round(l['walk1'] - l['walk0'], 1), 'd': round(sum(math.hypot(b[1] - a[1], b[2] - a[2]) for a, b in zip(p, p[1:]) if math.hypot(b[1] - a[1], b[2] - a[2]) < 2)), 'path': thin(p),
          'start': r1(l['start']), 'goal': l.get('goal'), 'got': l.get('collected'), 'treats': [r1(t) for t in l['treats']],
          'actors': [{'who': a['who'], 'name': a['name'], 'at': r1(a['at']), 'foe': a['foe']} for a in l['actors']]}
    if l['bolts']: o['bolts'] = {'r': num('RADIUS'), 'cover': num('COVER'), 'falls': [{'banner': r1(b['banner']), 'at': [r1(q) for q in b['at']]} for b in l['bolts']]}
    else: o.pop('bolts', None)
old['legs'][2]['fires'] = [{'say': 'The road burns', 'at': [[i, j] for i, j in ground if x0 <= i <= x1 and y0 <= j <= y1]}]
pk = open(re.sub(r'[^/]*$', '', __file__) + 'pack.py').read()                                    # its cut(): the map alone, what lies beyond its edges made clear
exec(pk[pk.index('def cut('):pk.index('maps = {}')])
m = s['legs'][0]['image']; im = cut(Image.open(f"{REC}/{m['file']}"), m, *map(int, s['legs'][0]['size'])); box = im.getbbox(); im = im.crop(box); d = old['legs'][0]['image']
assert (im.width, im.height, m['x0'] + box[0], m['y0'] + box[1]) == (d['w'], d['h'], d['x0'], d['y0'])
im.save(f"{OUT}/plans/{d['file']}", quality=86, method=4)
old |= {'time': round(s['time'], 1), 'walk': round(s['walk'], 1), 'mini': round(s['mini'], 1)}
m = g['maps']['field']; assert m['ground'] == len(ground) and m['scenes'] == ['7.2']; print('field', m['seen'], m['secs'])
pts = {(int(x), int(y)) for l in old['legs'] for _, x, y in l['path']}
m['seen'] = old['seen']['field'] = round(100 * sum(any((i - x) ** 2 + (j - y) ** 2 <= 36 for x, y in pts) for i, j in ground) / len(ground))
m['secs'] = math.floor(sum(l['s'] for l in old['legs']) + 0.5)
print('->', m['seen'], m['secs'], old['time'], old['walk'], [(l['s'], l['d'], len(l.get('bolts', {}).get('falls', []))) for l in old['legs']], len(old['legs'][2]['fires'][0]['at']), 'fires')
print('maps at 90% or more:', sum(q['seen'] >= 90 for k, q in g['maps'].items() if k != 'greenzone'), 'most ground left:', [(k, q['scenes'], round(q['ground'] * (100 - q['seen']) / 100)) for k, q in sorted(((k, q) for k, q in g['maps'].items() if k != 'greenzone'), key=lambda e: -e[1]['ground'] * (100 - e[1]['seen']))[:8]])
json.dump(g, open(OUT + '/game.json', 'w'), separators=(',', ':'))
