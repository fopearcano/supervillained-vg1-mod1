#!/usr/bin/env python3
"""7.4's second way as published: python3 -I keepalt.py <the published page's files> <site dir>. It was recorded in a whole run; pack_all.sh's own starts at 7.4 and is
0.1 s off. Kept only while the first way still takes the same time and tiles; drop this step once 7.4 itself changes."""
import json, sys
A, O = sys.argv[1:]; a, g = (json.load(open(d + '/game.json')) for d in (A, O))
leg = lambda q: next(e for e in q['scenes'] if e['id'] == '7.4')['legs'][0]
if leg(a)['s'] == leg(g)['s'] and abs(leg(a)['d'] - leg(g)['d']) <= 1:
    print('7.4 with the bread:', leg(g)['alt']['s'], '->', leg(a)['alt']['s'], '(as published)')
    leg(g)['alt'] = leg(a)['alt']; json.dump(g, open(O + '/game.json', 'w'), separators=(',', ':'))
else: print('7.4 took another time: its second way is the new recording')
