import math, sys
from PIL import Image, ImageDraw
SS=4
GOLD=(245,183,0,255); RED=(229,57,53,255); PINK=(236,64,122,255); ORANGE=(255,143,0,255); BLUE=(66,133,244,255)
def burst(d,cx,cy,r,color,n=12,dot=None):
    cx*=SS;cy*=SS;r*=SS
    for i in range(n):
        a=2*math.pi*i/n
        x0=cx+math.cos(a)*r*0.32; y0=cy+math.sin(a)*r*0.32
        x1=cx+math.cos(a)*r*0.82; y1=cy+math.sin(a)*r*0.82
        d.line([(x0,y0),(x1,y1)],fill=color,width=int(r*0.075))
        x2=cx+math.cos(a)*r; y2=cy+math.sin(a)*r; q=r*0.07
        d.ellipse([x2-q,y2-q,x2+q,y2+q],fill=dot or color)
    q=r*0.1; d.ellipse([cx-q,cy-q,cx+q,cy+q],fill=dot or color)
def sparkle(d,cx,cy,r,color):
    cx*=SS;cy*=SS;r*=SS;k=r*0.28
    d.polygon([(cx,cy-r),(cx+k,cy-k),(cx+r,cy),(cx+k,cy+k),(cx,cy+r),(cx-k,cy+k),(cx-r,cy),(cx-k,cy-k)],fill=color)
def make(src,dst,scale_in=1.0):
    base=Image.open(src).convert('RGBA'); W,H=base.size
    lay=Image.new('RGBA',(W*SS,H*SS),(0,0,0,0)); d=ImageDraw.Draw(lay)
    # (cx,cy,r) in 1024 space, pulled toward the centre for the adaptive foreground
    def P(x,y): return (512+(x-512)*scale_in, 512+(y-512)*scale_in)
    for (x,y,r,c,dot) in [(185,150,95,RED,GOLD),(838,140,80,GOLD,ORANGE),(905,330,42,PINK,GOLD),(118,350,40,GOLD,RED)]:
        px,py=P(x,y); burst(d,px,py,r*scale_in,c,dot=dot)
    for (x,y,r,c) in [(330,95,22,GOLD),(700,80,18,PINK),(960,520,16,GOLD),(70,560,16,RED),(150,880,20,GOLD),(880,900,22,PINK),(512,950,16,GOLD)]:
        px,py=P(x,y); sparkle(d,px,py,r*scale_in,c)
    lay=lay.resize((W,H),Image.LANCZOS)
    out=Image.alpha_composite(base,lay).convert('RGB'); out.save(dst)
    # overlap check: overlay alpha on non-white base pixels
    b=base.convert('RGB').load(); a=lay.split()[3].load(); hit=0
    for y in range(0,H,2):
        for x in range(0,W,2):
            if a[x,y]>40 and sum(b[x,y])<700: hit+=1
    print(dst,'overlap px',hit)
src,dst,scale=sys.argv[1],sys.argv[2],float(sys.argv[3])
make(src,dst,scale)
