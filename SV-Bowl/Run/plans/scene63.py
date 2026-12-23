#!/usr/bin/env python3
"""6.3 of the page recorded again: python3 -I scene63.py <recording dir> <site dir>. Puts 6.3 into game.json as the runner now plays it: the long way behind
Pierre with his two stops, his six men, and the ways on which they turn back (Ch6.PIERRES_MEN) from where they turned in this run; keeps every other scene."""
import json, math, re, sys
from PIL import Image, ImageDraw
REC, OUT = sys.argv[1:]
R = '/home/user/supervillained-vg1-mod1'
g = json.load(open(OUT + '/game.json')); s = next(e for e in json.load(open(REC + '/scenes.json')) if e['id'] == '6.3')
old = next(e for e in g['scenes'] if e['id'] == '6.3'); assert len(old['legs']) == len(s['legs']) == 2
def thin(path):
    out = []
    for t, x, y in path:
        if not out or math.hypot(x - out[-1][1], y - out[-1][2]) > 0.35: out.append([round(t, 1), round(x, 1), round(y, 1)])
    return out
r1 = lambda q: [round(v, 1) for v in q]
src = open(R + '/godot/src/content/campaign/chapters/ch6.gd').read()
ways = [json.loads(w) for w in re.findall(r'\{"way": (\[\[.*?\]\]), "says"', src)]; assert len(ways) == 4
TO = ['After the prince', 'For his hat', 'For a cup', 'After the sheep']
LEG = json.load(open(R + '/godot/data/tools.json'))['LEGEND']; WALK = {1, 2, 3, 4, 6, 7, 8, 9, 12, 13}
def ground(k):
    return [(i, j) for j, row in enumerate(json.load(open(f'{R}/godot/data/maps/{k}.json'))['rows']) for i, c in enumerate(row) if (lambda v: v == 'base' or v in WALK)(LEG[c]['ground'] if c in LEG else 'base')]
pk = open(re.sub(r'[^/]*$', '', __file__) + 'pack.py').read()                                    # its cut(): the map alone, what lies beyond its edges made clear
exec(pk[pk.index('def cut('):pk.index('maps = {}')])
for o, l in zip(old['legs'], s['legs']):
    p = l['path']; assert o['say'] == l['objective'] and o['stage'] == l['stage']
    o |= {'s': round(l['walk1'] - l['walk0'], 1), 'd': round(sum(math.hypot(b[1] - a[1], b[2] - a[2]) for a, b in zip(p, p[1:]) if math.hypot(b[1] - a[1], b[2] - a[2]) < 2)), 'path': thin(p),
          'start': r1(l['start']), 'goal': l.get('goal'), 'got': l.get('collected'), 'treats': [r1(t) for t in l['treats']],
          'actors': [{'who': a['who'], 'name': a['name'], 'at': r1(a['at']), 'foe': a['foe']} for a in l['actors']]}
    if l.get('men'):
        assert len(l['strays']) == 4 and {m[0] for m in l['men']} <= {a['name'] for a in o['actors']}
        o['stops'] = [r1(q) for q in l['stops']]
        o['strays'] = [{'say': TO[k], 'path': [r1(l['strays'][n]['path'][0])] + w} for k, w in enumerate(ways) for n in [next(n for n, q in enumerate(l['strays']) if q['to'] == w[-1])]]
        print([(q['name'], q.get('end')) for q in l['strays']], o['stops'])
    m, d = l['image'], o['image']; im = cut(Image.open(f"{REC}/{m['file']}"), m, *map(int, l['size'])); box = im.getbbox(); im = im.crop(box)
    d |= {'w': im.width, 'h': im.height, 'x0': m['x0'] + box[0], 'y0': m['y0'] + box[1]}; im.save(f"{OUT}/plans/{d['file']}", quality=86, method=4)
    q = g['maps'][l['stage']]; grd = ground(l['stage']); assert q['ground'] == len(grd) and q['scenes'] == ['6.3']; was = (q['seen'], q['secs'])
    pts = {(int(x), int(y)) for _, x, y in p}
    q['seen'] = old['seen'][l['stage']] = round(100 * sum(any((i - x) ** 2 + (j - y) ** 2 <= 36 for x, y in pts) for i, j in grd) / len(grd)); q['secs'] = math.floor(o['s'] + .5)
    print(l['stage'], was, '->', (q['seen'], q['secs']), (o['s'], o['d']), d)
old |= {'time': round(s['time'], 1), 'walk': round(s['walk'], 1), 'mini': round(s['mini'], 1)}; print(old['time'], old['walk'])
print('maps at 90% or more:', sum(q['seen'] >= 90 for k, q in g['maps'].items() if k != 'greenzone'), 'most ground left:', [(k, q['scenes'], round(q['ground'] * (100 - q['seen']) / 100)) for k, q in sorted(((k, q) for k, q in g['maps'].items() if k != 'greenzone'), key=lambda e: -e[1]['ground'] * (100 - e[1]['seen']))[:8]])
json.dump(g, open(OUT + '/game.json', 'w'), separators=(',', ':'))
