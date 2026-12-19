#!/usr/bin/env python3
"""Turn a playtest report's per-scene table into an AUTOMATED measurement CSV (QA.md: human and automated stay apart).
usage: make_automated.py <report.md> <out.csv> <route-label> <seed> <policy>"""
import csv, re, sys
rep, out, route, seed, policy = sys.argv[1:6]
hdr = next(csv.reader(open('/home/user/supervillained-vg1-mod1/SV-Bowl/MEASUREMENTS.csv')))
rows = []
for line in open(rep):
    m = re.match(r'\|\s*(\d\.\d)\s*\|\s*(\d+)\s*\|\s*(\d+)\s*\|\s*(\d+)\s*\|', line)
    if not m: continue
    cells = [c.strip() for c in line.strip().strip('|').split('|')]
    d = dict.fromkeys(hdr, '')
    d.update(scene='SV-' + m.group(1), build_sha='63faa6f', route=route, entry='playtest runner (autopilot, scene by scene)',
             input='autopilot', orientation='upright 400x860', run_kind='automated', seed=seed, policy=policy,
             walk_s=cells[2], mini_s=cells[3], elapsed_s=cells[1], treats_eaten=cells[9].split('/')[0],
             state_check=cells[10] if len(cells) > 10 else '', evidence=rep,
             exceptions='autopilot time: reading/advance not modelled; not a human time',
             duration_status='automated only', comprehension_status='untested')
    rows.append([d[h] for h in hdr])
rows.insert(0, ['SV-1.0'] + [''] * (len(hdr) - 1))
rows[0][hdr.index('build_sha')] = '63faa6f'; rows[0][hdr.index('route')] = route
rows[0][hdr.index('exceptions')] = 'park not autoplayed (zero time, null metrics); smoke group walk only'
rows[0][hdr.index('comprehension_status')] = 'untested'
w = csv.writer(open(out, 'w', newline='')); w.writerow(hdr); w.writerows(rows)
print(out, len(rows), 'rows')
