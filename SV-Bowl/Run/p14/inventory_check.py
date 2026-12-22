# Every script-decision row of SV-Bowl/Scenes/*.md against HEAD's live chapter scripts (per scene function + shared helpers).
import re,glob,sys,collections
R='/home/user/supervillained-vg1-mod1/'
def norm(s):
    s=s.replace('’',"'").replace('‘',"'").replace('“','"').replace('”','"').replace('\\"','"').replace('\\n',' ').replace('`','').replace('ò','O').replace('Ò','O')
    return re.sub(r'\s+',' ',s).strip().upper()
src={}
for n in range(1,9):
    t=open(R+f'godot/src/content/campaign/chapters/ch{n}.gd').read()
    parts=re.split(r'\nstatic func _sub_(\d)_(\d+)\(\)',t)
    src[f'{n}.head']=parts[0]
    for i in range(1,len(parts),3): src[f'{parts[i]}.{parts[i+1]}']=parts[i+2]
def strings(t):
    t=re.sub(r'(?m)^\s*#.*$','',t)
    return [norm(x) for x in re.findall(r'"((?:[^"\\]|\\.)*)"',t)]
S={k:strings(v) for k,v in src.items()}
other=open(R+'godot/src/content/campaign/chapters/errand.gd').read()+open(R+'godot/src/content/campaign/chapters/helpers.gd').read()+open(R+'godot/src/story/walk/walk_step.gd').read()
O=strings(other)
# base for full texts
tally=collections.Counter(); bad=[]
for f in sorted(glob.glob(R+'SV-Bowl/Scenes/0*.md')):
    for line in open(f):
        m=re.match(r'\|\s*(\d\.\d+)·(\d+)\s*\|(.*)\|\s*\*\*([A-Z]+)∗?\*?\*?\*\*\s*\|(.*)\|\s*$',line) or re.match(r'\|\s*(\d\.\d+)·(\d+)\s*\|(.*)\|\s*\*\*([A-Z]+)∗\*\*\s*\|(.*)\|\s*$',line)
        if not m:
            if re.match(r'\|\s*\d\.\d+·',line): bad.append(('UNPARSED',line[:120]))
            continue
        sc,k,mid,act,new=m.groups(); cols=mid.split('|'); who=cols[0].strip(); anchor=norm('|'.join(cols[1:])); new=norm(new)
        here=S.get(sc,[])+S.get(sc.split('.')[0]+'.head',[])
        tally[act]+=1
        def has(txt,pre):
            if pre: return any(x.startswith(txt) for x in here+O)
            return txt in here or txt in O
        def parts_of(t):
            return [p.strip() for p in t.split(' / ')] if 'card' in who else [t]
        if act in('KEEP','BOOK','CUT'):
            pre=anchor.endswith('…'); a=anchor.rstrip('…').strip()
            ps=[p for p in (parts_of(a) if 'card' in who else [a]) if p.strip(' /')]
            if a.startswith('/'): ps=[a.strip('/ ')]
            ok=all(has(p.strip(' /'),pre) for p in ps)
            if act=='CUT':
                if ps and has(ps[-1].strip(' /'),pre) : bad.append((sc,k,act,who,anchor))
            elif not ok: bad.append((sc,k,act,who,anchor))
        else:
            ps=[p.strip(' /') for p in (new.split(' / ') if 'card' in who else [new]) if p.strip(' /')]
            if 'card' in who and new.endswith('/'): ps=[new.strip('/ ')]
            if not all(has(p,False) for p in ps): bad.append((sc,k,act,who,anchor[:50]+' => '+new))
print(dict(tally),sum(tally.values()))
print(len(bad),'to explain')
for b in bad: print(' | '.join(b))
