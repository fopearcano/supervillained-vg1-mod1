#!/usr/bin/env python3
"""Every scene of the page from one whole recording: python3 -I refresh.py <full recording> <site dir>. The plain scenes only (their legs, times and pictures);
the scenes with layers of their own keep their packers (sceneNN.py), run after this. Ends nothing it does not know: legs, stages and objectives must match."""
import json, math, re, sys
from PIL import Image, ImageDraw
REC, OUT = sys.argv[1:]
OWN = {'2.1', '2.2', '6.3', '7.1', '7.2', '7.3', '7.4', '7.5', '7.6', '7.8'}
g = json.load(open(OUT + '/game.json')); new = {e['id']: e for e in json.load(open(REC + '/scenes.json'))}
def thin(path):
    out = []
    for t, x, y in path:
        if not out or math.hypot(x - out[-1][1], y - out[-1][2]) > 0.35: out.append([round(t, 1), round(x, 1), round(y, 1)])
    return out
r1 = lambda q: [round(v, 1) for v in q]
pk = open(re.sub(r'[^/]*$', '', __file__) + 'pack.py').read(); exec(pk[pk.index('def cut('):pk.index('maps = {}')])
for old in g['scenes']:
    i = old['id']
    if i == '1.0' or i in OWN: continue
    s = new[i]; assert len(old['legs']) == len(s['legs']), (i, len(old['legs']), len(s['legs']))
    was = (old['time'], [(l['s'], l['d']) for l in old['legs']])
    for o, l in zip(old['legs'], s['legs']):
        p = l['path']; assert o['say'] == l['objective'] and o['stage'] == l['stage'], (i, o['say'], l['objective'])
        d = sum(math.hypot(b[1] - a[1], b[2] - a[2]) for a, b in zip(p, p[1:]) if math.hypot(b[1] - a[1], b[2] - a[2]) < 2)
        o |= {'s': round(l['walk1'] - l['walk0'], 1), 'd': round(d), 'start': r1(l['start']), 'path': thin(p), 'goal': l.get('goal'), 'need': l['need'], 'got': l.get('collected'),
              'things': [[*r1(t[:2]), t[2]] for t in l['things']], 'treats': [r1(t) for t in l['treats']], 'kit': l.get('kit'),
              'actors': [{'who': a['who'], 'name': a['name'], 'at': r1(a['at']), 'foe': a['foe']} for a in l['actors']]}
        assert ('image' in o) == ('image' in l), (i, o['say'])
        if 'image' in l:
            m, q = l['image'], o['image']; im = cut(Image.open(f"{REC}/{m['file']}"), m, *map(int, l['size'])); box = im.getbbox(); im = im.crop(box)
            q |= {'w': im.width, 'h': im.height, 'x0': m['x0'] + box[0], 'y0': m['y0'] + box[1]}; im.save(f"{OUT}/plans/{q['file']}", quality=86, method=4)
    old |= {k: round(s[k], 1) for k in ('time', 'walk', 'mini')}
    now = (old['time'], [(l['s'], l['d']) for l in old['legs']])
    print(i, 'same' if now == was else f'{was} -> {now}')
json.dump(g, open(OUT + '/game.json', 'w'), separators=(',', ':'))
