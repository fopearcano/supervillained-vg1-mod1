"""Last: the ground each stage's scenes pass near and their seconds, from every route on the page: python3 -I shares.py <site dir>."""
import json, math, re, sys
OUT = sys.argv[1]; R = '/home/user/supervillained-vg1-mod1'
g = json.load(open(OUT + '/game.json')); LEG = json.load(open(R + '/godot/data/tools.json'))['LEGEND']; WALK = {1, 2, 3, 4, 6, 7, 8, 9, 12, 13}
ways = lambda e, k: [p for q in e['legs'] if q['stage'] == k for p in [q['path']] + ([q['alt']['path']] if q.get('alt') else [])]
for k, m in g['maps'].items():
    if k in ('greenzone', 'jerusalem', 'plain'): continue          # 2.1 and 7.3 lay tiles of their own: their packers did it
    rows = json.load(open(f'{R}/godot/data/maps/{k}.json'))['rows']
    ground = [(i, j) for j, row in enumerate(rows) for i, c in enumerate(row) if (lambda v: v == 'base' or v in WALK)(LEG[c]['ground'] if c in LEG else 'base')]
    assert m['ground'] == len(ground), k
    share = lambda ps: round(100 * sum(any((i - x) ** 2 + (j - y) ** 2 <= 36 for x, y in pts) for i, j in ground) / len(ground)) if (pts := {(int(x), int(y)) for p in ps for _, x, y in p}) else 0
    on = [e for e in g['scenes'] if e['id'] != '1.0' and any(q['stage'] == k for q in e['legs'])]; assert [e['id'] for e in on] == m['scenes'], k
    was = (m['seen'], m['secs'])
    for e in on: e['seen'][k] = share(ways(e, k))
    m['seen'] = share([p for e in on for p in ways(e, k)]); m['secs'] = math.floor(round(sum(q['s'] for e in on for q in e['legs'] if q['stage'] == k), 1) + .5)
    if was != (m['seen'], m['secs']): print(k, was, '->', (m['seen'], m['secs']))
rest = [(k, q) for k, q in g['maps'].items() if k != 'greenzone']
print('maps at 90% or more:', sum(q['seen'] >= 90 for _, q in rest), 'most ground left:', [(k, round(q['ground'] * (100 - q['seen']) / 100)) for k, q in sorted(rest, key=lambda e: -e[1]['ground'] * (100 - e[1]['seen']))[:6]])
json.dump(g, open(OUT + '/game.json', 'w'), separators=(',', ':'))
