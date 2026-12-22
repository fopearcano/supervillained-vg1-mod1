# sheet.py OUT.png COLS FILES...: a contact sheet, each frame named under it.
import sys
from PIL import Image, ImageDraw
out,cols,files=sys.argv[1],int(sys.argv[2]),sys.argv[3:]
ims=[Image.open(f) for f in files]
w=max(i.width for i in ims); h=max(i.height for i in ims)+12
rows=(len(ims)+cols-1)//cols
s=Image.new('RGB',(cols*(w+4),rows*h),(40,40,40)); d=ImageDraw.Draw(s)
for k,(f,i) in enumerate(zip(files,ims)):
    x,y=(k%cols)*(w+4),(k//cols)*h
    s.paste(i,(x,y)); d.text((x+2,y+h-12),f.split('/')[-2]+' '+f.split('/')[-1][:-4],fill=(255,255,0))
s.save(out)
