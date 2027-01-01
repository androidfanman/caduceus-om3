"""v0.42's screens: wheel42.py RAW  ->  pages/showcase/img/screens/
RAW holds the raw om-emu shots (s1/, s2/, s4/, s5/, one folder a run) and mix.rgba + filt.rgba from wheels42.ts. om-emu draws
neither the colour wheels nor the coloured H / S / L and Split Tone bars: they are drawn in here from LookLab's wheels
(webapp/src/mixwheel.ts, filterwheel.ts) and the card's bar colours (card/mkhbar.py, mkstwheel.py)."""
import sys,math,os
HERE=os.path.dirname(os.path.abspath(__file__));REPO=os.path.dirname(os.path.dirname(HERE));RAW=sys.argv[1].rstrip('/')+'/'
sys.path[:0]=[HERE,REPO+'/card']
from PIL import Image,ImageDraw
import wheel as W
S=RAW+'s2/';D=REPO+'/pages/showcase/img/screens/'
CX,CY=694,300
W.CX,W.CY,W.S=CX,CY,148.5/122
s=W.S;W.R0,W.R1,W.RZ,W.RB=138,148.5,87,51
def bars(im,cols,boxes):
    """11 colours a slider, blended, in the black windows"""
    d=ImageDraw.Draw(im)
    for f,(x0,x1,y0,y1) in enumerate(boxes):
        w=x1-x0+1;c=[((v>>24)&255,(v>>16)&255,(v>>8)&255) for v in cols[1+11*f:12+11*f]]
        for x in range(w):
            t=max(0,min(10,(x+.5)/w*11-.5));i=min(9,int(t));k=t-i
            d.line([(x0+x,y0),(x0+x,y1)],fill=tuple(round(a+(b-a)*k) for a,b in zip(c[i],c[i+1])))
def windows(im):
    """the black slider windows in the bottom band, found at the swatch's middle row"""
    px=im.convert('RGB').load();y=555;out=[];x=195
    while x<600:
        if max(px[x,y])<16:
            x0=x
            while max(px[x,y])<16:x+=1
            if x-x0>40:
                ym=(x0+x)//2;y0=y1=y
                xs=x0+2
                while max(px[xs,y0-1])<16 and y0>520:y0-=1
                while max(px[xs,y1+1])<16 and y1<590:y1+=1
                out.append((x0,x-1,y0,y1))
        x+=1
    return out
import mkhbar,mkstwheel
def hsl(src,dst,sel,vals,hv,sv,lv):
    im=Image.open(src).convert('RGBA');b=windows(im);print(dst,b)
    bars(im,mkhbar.hsl_colours(sel,hv,sv,lv),b)
    orig=ImageDraw.ImageDraw.text
    ImageDraw.ImageDraw.text=lambda *a,**k:None
    W.draw_wheel(im,'x',sel,vals)
    ImageDraw.ImageDraw.text=orig
    im.convert('RGB').save(D+dst)
z=[0]*12
a=z[:];a[0]=5;hsl(S+'w_hue/a.png','hsl-hue.png',0,a,5,0,0)
a=z[:];a[6]=a[7]=-5;hsl(S+'w_sat/a.png','hsl-color.png',6,a,0,-5,0)
a=z[:];a[6]=a[7]=a[8]=-5;hsl(S+'w_lum/a.png','hsl-luminance.png',6,a,0,0,-5)
im=Image.open(S+'split/a.png').convert('RGBA');b=windows(im);print(b)
bars(im,mkstwheel.split_colours(0,0,1,10,0,1),b);im.convert('RGB').save(D+'row-split.png')
SS=3
def over(im,draw):
    o=Image.new('RGBA',(900*SS,600*SS),(0,0,0,0));draw(ImageDraw.Draw(o));im.alpha_composite(o.resize((900,600),Image.LANCZOS))
def P(p,n):return ((CX-n/2+p[0])*SS,(CY-n/2+p[1])*SS)
def circ(d,c,r,**k):
    x,y=c;r*=SS;d.ellipse([x-r,y-r,x+r,y+r],**k)
def mix(src,dst,dots,sel):
    im=Image.open(src).convert('RGBA')
    ImageDraw.Draw(im).ellipse([CX-152,CY-152,CX+152,CY+152],fill=(11,11,11,255))   # om-emu's own wheel, which ours replaces
    m=Image.frombytes('RGBA',(320,320),open(RAW+'mix.rgba','rb').read());im.alpha_composite(m,(CX-160,CY-160))
    base=[(235.34,116.5),(84.66,116.5),(160,247)]
    B=['#ff6a2a','#22e83a','#4d7dff'];M=['#b3470f','#1f8f2a','#2e4f9f'];C=P((160,160),320);G=(100,100,100,219)
    def dr(d):
        for p in base:circ(d,P(p,320),4.75,outline=G,width=int(1.5*SS))
        for t in (90,210,330):
            t=math.radians(t);d.line([C,(C[0]+148.5*SS*math.cos(t),C[1]-148.5*SS*math.sin(t))],fill=G,width=2*SS)
        for p in dots:d.line([C,P(p,320)],fill=(0,0,0,204),width=2*SS)
        for i in [i for i in range(3) if i!=sel]+[sel]:
            p=P(dots[i],320)
            if i==sel:circ(d,p,14,fill='#fff',outline='#000',width=int(1.5*SS))
            circ(d,p,10 if i==sel else 8,fill=B[i] if i==sel else M[i],outline='#000',width=int(1.5*SS))
    over(im,dr);im.convert('RGB').save(D+dst)
def dots(v):
    """the dots on the 320 px wheel for a mix (hue, sat of R, G, B): 5 degrees a hue step, 327 / 64 px a sat step (rgbpics.py MX_*)"""
    out=[]
    for j,t in enumerate((30,150,270)):
        t=math.radians(t+5*v[2*j]);r=87+v[2*j+1]*327/64;out.append((160+r*math.cos(t),160-r*math.sin(t)))
    return out
mix(S+'mix/a.png','row-mix.png',dots([4,3,0,0,0,0]),0)
# FILM 1 with Red Sat +2 over its built-in mix (values on the screen: Sat +1, Hue +1)
mix(RAW+'s2/kept/star.png','kept-star.png',dots([1,1,2,3,-3,-4]),0)
def filt(src,dst,spoke,level):
    im=Image.open(src).convert('RGBA');n=312
    m=Image.frombytes('RGBA',(n,n),open(RAW+'filt.rgba','rb').read());im.alpha_composite(m,(CX-156,CY-156))
    a=math.radians(40*spoke);u=(math.sin(a),-math.cos(a));L=[0,48,94,140];C=(CX*SS,CY*SS)
    at=lambda r:(C[0]+u[0]*r*SS,C[1]+u[1]*r*SS)
    def dr(d):
        for k in range(9):
            t=math.radians(40*k);d.line([(C[0]+math.sin(t)*132*SS,C[1]-math.cos(t)*132*SS),(C[0]+math.sin(t)*146*SS,C[1]-math.cos(t)*146*SS)],fill='#646464',width=4)
        circ(d,C,94,outline=(100,100,100,153),width=3)
        d.line([C,(C[0],C[1]-140*SS)],fill=(100,100,100,190),width=8*SS)
        d.line([C,at(143)],fill='#333',width=7*SS)
        for r in L:circ(d,at(r),2.6,fill='#a0a0a0')
        if level in(1,2):circ(d,C,L[level],outline='#fff' if level==2 else '#808080',width=4)
        x,y=at(L[level]);k=17*SS
        for w,c in((6.5,(0,0,0,140)),(5,'#cfcfcf')):
            w=int(w*SS);d.line([(x-k,y),(x+k,y)],fill=c,width=w);d.line([(x,y-k),(x,y+k)],fill=c,width=w)
        circ(d,(x,y),8,fill='#e4e4e4',outline='#505050',width=SS)
    over(im,dr);im.convert('RGB').save(D+dst)
filt(S+'bw/red3.png','v042-filter-red.png',3,3)
def q(src,dst):
    Image.open(src).convert('RGB').quantize(colors=256,method=Image.MEDIANCUT,dither=Image.NONE).save(D+dst)
R=RAW+'s1/'
for i in range(1,21):q(f'{R}films/f{i:02d}.png',f'film-{i:02d}.png')
for s_,d_ in {RAW+'s2/tone/a.png':'row-curve.png',RAW+'s2/rgb/a.png':'row-rgb.png',RAW+'s2/rg/a.png':'row-swap.png',
 R+'wb/wb1.png':'row-wb.png',R+'rows2/con.png':'row-contrast.png',R+'rows2/sharp.png':'row-sharpness.png',R+'rows2/cor0.png':'row-corrections.png',RAW+'s4/sh0/a.png':'row-shading.png',
 RAW+'s5/fx1/clarity.png':'row-clarity.png',RAW+'s5/fx1/glow.png':'row-glow.png',RAW+'s5/fx2/halation.png':'row-halation.png',RAW+'s5/fx3/grain.png':'row-grain.png',RAW+'s5/fx4/border.png':'row-border.png',
 R+'kept/scp.png':'scp.png',R+'kept/lv.png':'liveview.png',R+'fwver/fv.png':'fwver.png',R+'crop/c6.png':'scp-xpan.png',RAW+'s2/btn/up.png':'btn-up.png',RAW+'s2/btn/uppick.png':'btn-up-options.png',RAW+'s2/btn/dial.png':'btn-dial.png',RAW+'s2/btn/dialpick.png':'btn-dial-options.png',
 RAW+'s2/pmb/set.png':'btn-delete.png',RAW+'s2/pmb/pick.png':'btn-delete-options.png',RAW+'s2/lvl/l0.png':'v042-level-green.png',RAW+'s2/lvl/t3.png':'v042-level-tilted.png'}.items():q(s_,d_)
