# zoom.py OUT COLS SCALE x0,y0,x1,y1 FILES...
import sys
from PIL import Image,ImageDraw
out,cols,sc,box,files=sys.argv[1],int(sys.argv[2]),int(sys.argv[3]),tuple(map(int,sys.argv[4].split(','))),sys.argv[5:]
ims=[Image.open(f).crop(box) for f in files]; ims=[i.resize((i.width*sc,i.height*sc),0) for i in ims]
w,h=ims[0].width+5,ims[0].height+5; s=Image.new('RGB',(cols*w,((len(ims)+cols-1)//cols)*h)); d=ImageDraw.Draw(s)
for k,i in enumerate(ims): s.paste(i,((k%cols)*w,(k//cols)*h)); d.text(((k%cols)*w+4,(k//cols)*h+4),files[k].split('/')[-1],fill=(255,255,0))
s.save(out)
