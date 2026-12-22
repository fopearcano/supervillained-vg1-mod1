#!/usr/bin/env python3
"""The plans' data and pictures for the page: python3 -I pack.py <build/plans> <out dir>. Reads full/scenes.json, m1, m2, try, full/*.png."""
import json, math, os, re, sys
from PIL import Image, ImageDraw
P, OUT = sys.argv[1], sys.argv[2]
R = '/home/user/supervillained-vg1-mod1'
os.makedirs(OUT + '/maps', exist_ok=True); os.makedirs(OUT + '/plans', exist_ok=True)
LEG = json.load(open(R + '/godot/data/tools.json'))['LEGEND']
WALK = {1, 2, 3, 4, 6, 7, 8, 9, 12, 13}

def rows(key):
    return json.load(open(f'{R}/godot/data/maps/{key}.json'))['rows']

def cut(im, m, mw, mh):
    """The map alone: what lies beyond its edges made clear (walls and roofs at the top edges kept)."""
    x0, y0 = m['x0'], m['y0']
    up = 170 if y0 < -100 else 58
    q = [(-mh * 16 - 6, mh * 8), (0, (0)), (mw * 16 + 6, mw * 8), ((mw - mh) * 16, (mw + mh) * 8 + 8)]
    l, t, r, b = [(x - x0, y - y0) for x, y in q]
    mask = Image.new('L', im.size, 0)
    ImageDraw.Draw(mask).polygon([l, (l[0], l[1] - up), (t[0], max(0, t[1] - up)), (r[0], r[1] - up), r, b], fill=255)
    im = im.convert('RGBA'); im.putalpha(mask)
    return im

maps = {}
for d in ('try', 'm1', 'm2'):
    for f in os.listdir(f'{P}/{d}'):
        if f.startswith('maps-'):
            for m in json.load(open(f'{P}/{d}/{f}')):
                done = f"{OUT}/maps/{m['key']}.webp"
                im = cut(Image.open(f"{P}/{d}/{m['file']}"), m, *map(int, m['size']))
                box = im.getbbox(); im = im.crop(box)
                if os.path.exists(done):
                    maps[m['key']] = {'w': im.width // 2 * 2, 'h': im.height // 2 * 2, 'x0': m['x0'] + box[0], 'y0': m['y0'] + box[1], 'size': [int(v) for v in m['size']]}
                    continue
                im = im.resize((im.width // 2, im.height // 2), Image.LANCZOS)
                im.save(f"{OUT}/maps/{m['key']}.webp", quality=82, method=6)
                maps[m['key']] = {'w': im.width * 2, 'h': im.height * 2, 'x0': m['x0'] + box[0], 'y0': m['y0'] + box[1], 'size': [int(v) for v in m['size']]}

def thin(path):
    out = []
    for t, x, y in path:
        if not out or math.hypot(x - out[-1][1], y - out[-1][2]) > 0.35:
            out.append([round(t, 1), round(x, 1), round(y, 1)])
    return out

scenes = []
for s in json.load(open(P + '/full/scenes.json')):
    legs = []
    for l in s['legs']:
        p = l['path']
        d = sum(math.hypot(b[1] - a[1], b[2] - a[2]) for a, b in zip(p, p[1:]) if math.hypot(b[1] - a[1], b[2] - a[2]) < 2)
        g = {'stage': l['stage'], 'say': l['objective'], 's': round(l['walk1'] - l['walk0'], 1), 'd': round(d), 'start': [round(v, 1) for v in l['start']],
             'path': thin(p), 'goal': l.get('goal'), 'need': l['need'], 'got': l.get('collected')}
        if True:
            g |= {'things': [[round(t[0], 1), round(t[1], 1), t[2]] for t in l['things']], 'treats': [[round(v, 1) for v in t] for t in l['treats']], 'kit': l.get('kit'),
                  'actors': [{'who': a['who'], 'name': a['name'], 'at': [round(v, 1) for v in a['at']], 'foe': a['foe']} for a in l['actors']]}
            if 'image' in l:
                m = l['image']; mw, mh = map(int, l['size'])
                im = cut(Image.open(f"{P}/full/{m['file']}"), m, mw, mh); box = im.getbbox(); im = im.crop(box)
                n = m['file'].replace('.png', '.webp').replace('.', '_', 1)
                if n == '7_1-city.webp':                # recorded before the city's ground was drawn: the empty stage's picture
                    m = next(q for q in json.load(open(P + '/m2/' + next(f for f in os.listdir(P + '/m2') if f.startswith('maps-')))) if q['key'] == 'city')
                    im = cut(Image.open(P + '/m2/' + m['file']), m, mw, mh); box = im.getbbox(); im = im.crop(box)
                if not os.path.exists(f'{OUT}/plans/{n}'): im.save(f'{OUT}/plans/{n}', quality=86, method=4)
                g['image'] = {'file': n, 'w': im.width, 'h': im.height, 'x0': m['x0'] + box[0], 'y0': m['y0'] + box[1]}
        legs.append(g)
    e = {'id': s['id'], 'time': round(s['time'], 1), 'walk': round(s['walk'], 1), 'mini': round(s['mini'], 1), 'legs': legs}
    seen = {}
    for l in legs:                                      # the share of a stage's ground that comes within 6 tiles of the route
        seen.setdefault(l['stage'], []).extend(l['path'])
    e['seen'] = {}
    for k, path in seen.items():
        rr = rows(k); tot = hit = 0
        pts = {(int(x), int(y)) for _, x, y in path}
        for j, row in enumerate(rr):
            for i, c in enumerate(row):
                gr = LEG[c]['ground'] if c in LEG else 'base'
                if (gr if gr != 'base' else 1) not in WALK: continue
                tot += 1; hit += any((i - x) ** 2 + (j - y) ** 2 <= 36 for x, y in pts)
        e['seen'][k] = round(100 * hit / tot)
    scenes.append(e)
# 1.0: the bot does not play it; its road and its events come from the level's own data (progress: the share of the way to the exit)
pk = json.load(open(P + '/park/park.json')); m = pk['image']
import struct
fl = lambda v: struct.unpack('>d', bytes.fromhex(v[2:]))[0] if isinstance(v, str) else float(v)
lv = json.load(open(R + '/godot/data/levels/level1.json'))
im = cut(Image.open(f"{P}/park/{m['file']}"), m, 96, 96).crop((900, 60, 2320, 1674)); box = im.getbbox(); im = im.crop(box)
im.save(OUT + '/plans/1_0-greenzone.webp', quality=86, method=4)
at = lambda v: next([i + .5, i + .5] for i, _, q in reversed(pk['progress']) if q >= v)
ev = lv['LEVEL_1']['events']
marks = [[*at(fl(w['progress'])), t] for w, t in zip(ev['pollutionWaves'], ('Foul patches', 'Foul patches', 'Foul patches, the worst'))]
marks += [[*at(fl(ev['ambush']['warnFrom'])), 'Voices from hiding'], [*at(fl(ev['ambush']['at'])), 'The ambush'], [*at(fl(ev['underAttack']['scriptedProgress'])), 'Bagnaskiz attacks']]
road = [[0, p['x'] + .5, p['y'] + .5] for p in lv['GREEN_ZONE_ROAD']]
scenes.insert(0, {'id': '1.0', 'legs': [{'stage': 'greenzone', 'say': '', 's': 0, 'd': 0, 'start': pk['start'], 'path': road, 'goal': [4.5, 4.5, 'THE WAY OUT'], 'need': None, 'got': None,
    'things': marks, 'treats': [[round(v, 1) for v in t] for t in pk['treats']], 'kit': None, 'actors': [],
    'image': {'file': '1_0-greenzone.webp', 'w': im.width, 'h': im.height, 'x0': m['x0'] + 900 + box[0], 'y0': m['y0'] + 60 + box[1]}}], 'seen': {}})
for k in maps:                                          # the same share over every scene played on the stage
    pts = {(int(x), int(y)) for e in scenes if e['id'] != '1.0' for l in e['legs'] if l['stage'] == k for _, x, y in l['path']}
    g = [(i, j) for j, row in enumerate(rows(k)) for i, c in enumerate(row) if (lambda v: v == 'base' or v in WALK)(LEG[c]['ground'] if c in LEG else 'base')]
    maps[k]['seen'] = round(100 * sum(any((i - x) ** 2 + (j - y) ** 2 <= 36 for x, y in pts) for i, j in g) / len(g))
    maps[k]['ground'] = len(g)
    maps[k]['scenes'] = [e['id'] for e in scenes if any(l['stage'] == k for l in e['legs'])]
    maps[k]['secs'] = round(sum(l['s'] for e in scenes for l in e['legs'] if l['stage'] == k))
json.dump({'maps': maps, 'scenes': scenes}, open(OUT + '/game.json', 'w'), separators=(',', ':'))
