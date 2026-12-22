import re,sys,shutil
w,here=sys.argv[1],sys.argv[2]
shutil.copy(here+'/measure.gd', w+'/godot/src/automation/measure.gd')
p=w+'/godot/src/automation/runner.gd'; t=open(p).read()
if '"measure"' not in t:
    t=t.replace('\t"latency": ','\t"measure": "res://src/automation/measure.gd",\n\t"latency": ',1); open(p,'w').write(t)
p=w+'/godot/src/story/engine/story_scene.gd'; t=open(p).read()
if 'm_log' not in t:
    t=t.replace('\nvar stage_layer: Node2D','\nstatic var m_log: Array = []\n## (readonly)\nvar stage_layer: Node2D',1)
    n=0
    for f,k in (('notice','notice'),('say','popup'),('say_over','popup')):
        m=re.search(r'\nfunc %s\(([^\n]*)\) -> void:\n'%f,t); assert m,f
        t=t[:m.end()]+'\tm_log.append(["%s", text, time])\n'%k+t[m.end():]
    open(p,'w').write(t)
