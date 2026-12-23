#!/usr/bin/env python3
"""7.6 of the page recorded again: python3 -I scene76.py <recording dir> <site dir>. Puts 7.6 as the runner now plays it into game.json (its routes, its
times, its picture, the share of the palace passed near) and says which of its guards step closer and which shut the way (Ch7.WAY_OUT), keeping every other scene."""
import json, math, re, sys
from PIL import Image, ImageDraw
REC, OUT = sys.argv[1:]
R = '/home/user/supervillained-vg1-mod1'
g = json.load(open(OUT + '/game.json')); s = json.load(open(REC + '/scenes.json'))[0]; assert s['id'] == '7.6'
old = next(e for e in g['scenes'] if e['id'] == '7.6'); assert len(old['legs']) == len(s['legs']) == 2
def thin(path):
    out = []
    for t, x, y in path:
        if not out or math.hypot(x - out[-1][1], y - out[-1][2]) > 0.35: out.append([round(t, 1), round(x, 1), round(y, 1)])
    return out
src = open(R + '/godot/src/content/campaign/chapters/ch7.gd').read(); way = src[src.index('const WAY_OUT'):]; way = way[:way.index('"ways"')]
posts = re.findall(r'"name": "(a\d)"', way[way.index('"posts"'):]); assert len(posts) == 5
does = {n: 'step' for n in posts} | {'g2': 'bar', 'b1': 'bar'}     # one label for the pair on the carpet, one for the three in the hall's openings (more push each other off their men)
for o, l in zip(old['legs'], s['legs']):
    p = l['path']; assert o['say'] == l['objective'] and o['stage'] == l['stage'] == 'palace'
    o |= {'s': round(l['walk1'] - l['walk0'], 1), 'd': round(sum(math.hypot(b[1] - a[1], b[2] - a[2]) for a, b in zip(p, p[1:]))), 'path': thin(p), 'start': [round(v, 1) for v in l['start']],
          'actors': [{'who': a['who'], 'name': a['name'], 'at': [round(v, 1) for v in a['at']], 'foe': does.get(a['name'], a['foe'])} for a in l['actors']]}
pk = open(re.sub(r'[^/]*$', '', __file__) + 'pack.py').read()                                    # its cut(): the map alone, what lies beyond its edges made clear
exec(pk[pk.index('def cut('):pk.index('maps = {}')])
m = s['legs'][0]['image']; im = cut(Image.open(f"{REC}/{m['file']}"), m, *map(int, s['legs'][0]['size'])); box = im.getbbox(); im = im.crop(box); d = old['legs'][0]['image']
assert (im.width, im.height, m['x0'] + box[0], m['y0'] + box[1]) == (d['w'], d['h'], d['x0'], d['y0'])
im.save(f"{OUT}/plans/{d['file']}", quality=86, method=4)
old |= {'time': round(s['time'], 1), 'walk': round(s['walk'], 1), 'mini': round(s['mini'], 1)}
LEG = json.load(open(R + '/godot/data/tools.json'))['LEGEND']; WALK = {1, 2, 3, 4, 6, 7, 8, 9, 12, 13}; mp = json.load(open(R + '/godot/data/maps/palace.json'))
ground = [(i, j) for j, row in enumerate(mp['rows']) for i, c in enumerate(row) if (lambda v: v == 'base' or v in WALK)(LEG[c]['ground'] if c in LEG else 'base')]
m = g['maps']['palace']; assert m['ground'] == len(ground) and m['scenes'] == ['7.6']; print('palace', m['seen'], m['secs'])
pts = {(int(x), int(y)) for l in old['legs'] for _, x, y in l['path']}
m['seen'] = old['seen']['palace'] = round(100 * sum(any((i - x) ** 2 + (j - y) ** 2 <= 36 for x, y in pts) for i, j in ground) / len(ground))
m['secs'] = math.floor(sum(l['s'] for l in old['legs']) + 0.5)
print('->', m['seen'], m['secs'], old['time'], old['walk'], [(l['s'], l['d']) for l in old['legs']], 'maps at 90% or more:', sum(q['seen'] >= 90 for k, q in g['maps'].items() if k != 'greenzone'))
json.dump(g, open(OUT + '/game.json', 'w'), separators=(',', ':'))
