#!/usr/bin/env python3
"""One scene of the page recorded again: python3 -I scene75.py <recording dir> <site dir>. Puts 7.5 as the runner now plays it into game.json
(its route, its times, its picture, the shares of the city passed near) with the last chest, set down only when the other two are in, and the tiles its fire closes (ch7.gd), keeping every other scene."""
import json, math, re, struct, sys
from PIL import Image, ImageDraw
REC, OUT = sys.argv[1:]
R = '/home/user/supervillained-vg1-mod1'
g = json.load(open(OUT + '/game.json')); s = json.load(open(REC + '/scenes.json'))[0]; assert s['id'] == '7.5'
old = next(e for e in g['scenes'] if e['id'] == '7.5'); assert len(old['legs']) == len(s['legs']) == 2
def thin(path):
    out = []
    for t, x, y in path:
        if not out or math.hypot(x - out[-1][1], y - out[-1][2]) > 0.35: out.append([round(t, 1), round(x, 1), round(y, 1)])
    return out
for o, l in zip(old['legs'], s['legs']):
    p = l['path']; assert o['say'] == l['objective']
    o |= {'s': round(l['walk1'] - l['walk0'], 1), 'd': round(sum(d for a, b in zip(p, p[1:]) if (d := math.hypot(b[1] - a[1], b[2] - a[2])) < 2)), 'path': thin(p),
          'things': [[round(t[0], 1), round(t[1], 1), t[2]] for t in l['things']], 'treats': [[round(v, 1) for v in t] for t in l['treats']], 'got': l.get('collected')}
last = json.load(open(R + '/godot/data/plans/city.json'))['CITY_SPOTS']['chests'][2]     # not on the ground when the walk starts, so not in the recording
num = lambda v: struct.unpack('>d', bytes.fromhex(v[2:]))[0] if isinstance(v, str) else float(v)
if not any(t[2] == 'THE LAST CHEST' for t in old['legs'][0]['things']): old['legs'][0]['things'].append([num(last['x']), num(last['y']), 'THE LAST CHEST'])
pk = open(re.sub(r'[^/]*$', '', __file__) + 'pack.py').read()                                    # its cut(): the map alone, what lies beyond its edges made clear
exec(pk[pk.index('def cut('):pk.index('maps = {}')])
m = s['legs'][0]['image']; im = cut(Image.open(f"{REC}/{m['file']}"), m, *map(int, s['legs'][0]['size'])); box = im.getbbox(); im = im.crop(box); d = old['legs'][0]['image']
assert (im.width, im.height, m['x0'] + box[0], m['y0'] + box[1]) == (d['w'], d['h'], d['x0'], d['y0'])
im.save(f"{OUT}/plans/{d['file']}", quality=86, method=4)
src = open(R + '/godot/src/content/campaign/chapters/ch7.gd').read()
tiles = lambda name: [list(map(int, q)) for q in re.findall(r'\[(\d+), (\d+)\]', re.search(r'(?=' + re.escape(name) + r')(.*?\]\])', src, re.S)[1])]
old['legs'][1]['fires'] = [{'say': 'His street burns', 'at': tiles('"corner": [[')}, {'say': 'So does this one', 'at': tiles('"middle": [[')},
    {'say': 'The fire starts here', 'at': tiles('const FIRE_START: Array = ')}, {'say': '', 'at': tiles('const ROUND_FIRE: Array = ')}]
old |= {'time': round(s['time'], 1), 'walk': round(s['walk'], 1), 'mini': round(s['mini'], 1)}
LEG = json.load(open(R + '/godot/data/tools.json'))['LEGEND']; WALK = {1, 2, 3, 4, 6, 7, 8, 9, 12, 13}
rows = json.load(open(R + '/godot/data/maps/city.json'))['rows']
ground = [(i, j) for j, row in enumerate(rows) for i, c in enumerate(row) if (lambda v: v == 'base' or v in WALK)(LEG[c]['ground'] if c in LEG else 'base')]
def share(es):
    pts = {(int(x), int(y)) for e in es for l in e['legs'] if l['stage'] == 'city' for _, x, y in l['path']}
    return round(100 * sum(any((i - x) ** 2 + (j - y) ** 2 <= 36 for x, y in pts) for i, j in ground) / len(ground))
m = g['maps']['city']; assert m['ground'] == len(ground)
print('city', m['seen'], m['secs'], old['seen'])
old['seen']['city'] = share([old]); m['seen'] = share([e for e in g['scenes'] if e['id'] != '1.0'])
m['secs'] = round(sum(l['s'] for e in g['scenes'] for l in e['legs'] if l['stage'] == 'city'))
print('->', m['seen'], m['secs'], old['seen'], old['time'], old['walk'], [(l['s'], l['d']) for l in old['legs']], [len(f['at']) for f in old['legs'][1]['fires']])
json.dump(g, open(OUT + '/game.json', 'w'), separators=(',', ':'))
