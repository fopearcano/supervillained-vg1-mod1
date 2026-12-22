# compare.py OUT.md [NEWPREFIX]: base (wt-base) against the revised build (wt, or NEWPREFIX), route by route, scene by scene and level
# by level, from measure.gd's JSON. AUTOMATED only (seed 1, skill 0.7). Compulsory words = say + ask + card + the scene's entry frames
# (level intro, happens, Professor's aside). Other words = popup + notice + objective. A modal = a say, ask or card. The longest run =
# modals in a row with no walk or mini-game between them. Active = walk + mini seconds.
import json,sys,os
new=sys.argv[2] if len(sys.argv)>2 else 'wt'
out=[]
W=lambda t: len(str(t).replace('/',' ').split())
def rows(name):
    d=json.load(open(name)); cards={c['id']:c for c in d['cards']}; r={}
    for s in d['scenes']:
        c=cards.get(s['id'],{}); frame=sum(W(c.get(k,'')) for k in ('intro','happens','professor'))
        w=o=m=run=best=0; exp=ebest=0
        for e in s['events']:
            if e[0] in('say','card','ask'):
                w+=W(e[1]); m+=1; run+=1; best=max(best,run)
            elif e[0] in('popup','notice','objective'): o+=W(e[1])
            elif e[0]=='step' and e[1] in('WalkStep','MiniGameStep'): run=0
        r[s['id']]=dict(words=w,frame=frame,other=o,modals=m,run=best,first=s['first_control'],walk=s['walk'],mini=s['mini'],time=s['time'],treats=s['treats'])
    return r,d['draws'],d['scenes'][-1]
tot={}
for route in ('knight','alpha','random','last'):
    a,b='wt-base-%s.json'%route,'%s-%s.json'%(new,route)
    if not(os.path.exists(a) and os.path.exists(b)): out.append('## %s: not measured\n'%route); continue
    A,da,la=rows(a); B,db,lb=rows(b)
    out.append('## Route %s (draws %d -> %d)\n'%(route,da,db))
    out.append('| Scene | compulsory words | entry frame | other words | modals | longest run | first control s | walk s | mini s | time s | Treats |\n|'+'---|'*11)
    f=lambda x:('%.1f'%x if isinstance(x,float) else str(x))
    def line(n,x,y):
        out.append('| %s | '%n+' | '.join('%s -> %s'%(f(x[k]),f(y[k])) for k in('words','frame','other','modals','run','first','walk','mini','time','treats'))+' |')
    lv={}
    for i in A:
        if i not in B: out.append('| %s | MISSING |'%i); continue
        line(i,A[i],B[i])
        for side,R in((0,A),(1,B)):
            t=lv.setdefault(i[0],({},{}))[side]; g=lv.setdefault('all',({},{}))[side]
            for q in(t,g):
                for k,v in R[i].items():
                    v=v if v is not None else 0.0
                    q[k]=max(q.get(k,0),v) if k=='run' else q.get(k,0)+v
    out.append('\nPer level (sums; the run is the longest)\n\n| Level | compulsory words | entry frame | other words | modals | longest run | first control s | walk s | mini s | time s | Treats |\n|'+'---|'*11)
    for l in sorted(k for k in lv if k!='all')+['all']: line(l,*lv[l])
    x,y=lv['all']; act=lambda q:q['walk']+q['mini']
    s='%s: compulsory+frame %d -> %d words (%+.0f%%), other %d -> %d, modals %d -> %d, active %.0f -> %.0f s, time %.0f -> %.0f s, active share %.0f%% -> %.0f%%'%(route,x['words']+x['frame'],y['words']+y['frame'],100.0*(y['words']+y['frame'])/(x['words']+x['frame'])-100,x['other'],y['other'],x['modals'],y['modals'],act(x),act(y),x['time'],y['time'],100*act(x)/x['time'],100*act(y)/y['time'])
    out.append('\n'+s+'\n'); print(s)
    print('   runs>2:',{i:(A[i]['run'],B[i]['run']) for i in B if B[i]['run']>2})
    print('   level active:',{l:(round(act(lv[l][0])),round(act(lv[l][1])),'time',round(lv[l][0]['time']),round(lv[l][1]['time'])) for l in lv})
open(sys.argv[1],'w').write('\n'.join(out)+'\n')
