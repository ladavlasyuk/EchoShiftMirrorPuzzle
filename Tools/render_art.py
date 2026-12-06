from PIL import Image, ImageDraw, ImageFilter, ImageChops
from pathlib import Path
import math
import random
import json

root = Path(__file__).resolve().parents[1] / 'Echo Shift Drift' / 'Assets.xcassets'
W, H = 1120, 980

def mix(a, b, t):
    t = min(1, max(0, t))
    return tuple(int(k + (l-k)*t) for k,l in zip(a,b))

def render(i):
    rng = random.Random(2317 + i*791)
    palettes = [((81,204,204),(255,143,90)), ((128,158,239),(249,154,103)), ((103,216,169),(221,182,98)), ((148,131,232),(252,151,154)), ((255,145,112),(174,158,235)), ((132,209,221),(234,118,101)), ((98,209,204),(184,242,195)), ((173,149,247),(128,167,245))]
    aqua, ember = palettes[i]
    im = Image.new('RGB',(W,H))
    d = ImageDraw.Draw(im)
    horizon = 580
    for y in range(H):
        f = max(0, min(1,y/horizon))
        d.line((0,y,W,y),fill=mix((8,17,28),mix(aqua, (18,44,55),0.72),f**1.25))
    ambient=Image.new('RGB',(W,H))
    ad=ImageDraw.Draw(ambient)
    for k in range(170,0,-1):
        a=k/170
        col=mix((0,0,0),mix(ember,(42,18,14),0.53),(1-a)**1.1)
        ad.ellipse((875-730*a,550-385*a,875+730*a,550+385*a),fill=col)
    im=ImageChops.add(im,ambient.filter(ImageFilter.GaussianBlur(12)))
    d=ImageDraw.Draw(im)
    for _ in range(1150):
        x,y=rng.randint(0,W),rng.randint(0,horizon)
        v=rng.uniform(.09,.62)
        d.point((x,y),fill=mix((20,38,47),(217,237,221),v))
        if v>.60: d.line((x-2,y,x+2,y),fill=(115,153,155))
    sx,sy=807,318
    if i == 7: sx,sy=763,339
    planet=145+12*(i%3)
    for k in range(planet,0,-1):
        col=mix(mix(ember,(252,213,168),0.24),mix(aqua,(173,181,173),.62),(1-k/planet)*.78)
        d.ellipse((sx-k,sy-k,sx+k,sy+k),fill=col)
    for y in range(sy-planet,sy+planet):
        half=math.sqrt(max(0,planet**2-(sy-y)**2))
        if (y%7==0 and y>sy-35) or (y%3==0 and y>sy+36):
            d.line((sx-half,y,sx+half,y),fill=mix(ember,(32,57,65),.56 if y<sy+60 else .76),width=1)
    for k in [planet+12,planet+34,planet+38,planet+88,planet+179]:
        d.arc((sx-k,sy-k,sx+k,sy+k),182,349,fill=mix(aqua,(23,48,59),.74),width=1)
    for row in range(4):
        base=horizon-35+row*18
        pts=[]
        for x in range(-20,W+30,9):
            y=base-(math.sin(x*.006+row*4+i)+math.sin(x*.023+row))*(16+5*row)-rng.random()*9
            pts.append((x,y))
        d.polygon([(0,H)]+pts+[(W,H)],fill=mix((79,103,105),(17,40,52),row/3))
        d.line(pts,fill=mix(ember,(51,72,78),.75),width=1)
    def height(x,z):
        valley=.22+math.sin(z*.09+i)*.15
        edge=min(1.7,abs(x/z-valley)*2.65)
        wave=(math.sin(x*.98+z*.66)+math.cos(x*1.94-z*.46)*.51+math.sin(z*1.51+x*.21)*.35)
        peak=2.3+wave*.74+math.sin(x*.33+z*.39+i)*.80
        return -1.6+edge**1.32*max(.35,peak)*.75+.10*math.sin(z*.5)
    def proj(x,y,z):
        return (W*.5+x*840/z,horizon+(3.1-y)*840/z)
    zs=[3.5*(1.053**n) for n in range(54)]
    xs=[-47+n*.58 for n in range(163)]
    def ground(near,far):
        for j in reversed(range(len(zs)-1)):
            z=zs[j]
            if not near<=z<far: continue
            z2=zs[j+1]
            for k,x in enumerate(xs[:-1]):
                if abs(x/z)>.85: continue
                x2=xs[k+1]
                a,b,c,e=height(x,z),height(x2,z),height(x2,z2),height(x,z2)
                pts=[proj(x,a,z),proj(x2,b,z),proj(x2,c,z2),proj(x,e,z2)]
                side=x/z-.15-math.sin(z*.09+i)*.15
                ink=aqua if side<0 else ember
                for pi,heights in [([pts[0],pts[1],pts[2]],(a,b,c)),([pts[0],pts[2],pts[3]],(a,c,e))]:
                    light=(heights[0]-heights[1])*.64+(heights[2]-heights[1])*.43
                    shade=max(.03,min(.86,.12+light+(.03 if side>0 else 0)))
                    fog=min(.76,max(0,(z-9)/68))
                    col=mix(mix((8,21,30),ink,shade),mix(ink,(46,67,72),.76),fog)
                    d.polygon(pi,fill=col)
                if side<-.04 or side>.08:
                    d.line([pts[0],pts[1]],fill=mix((11,28,37),ink,max(.15,min(.77,.37+(a-b)*.42))),width=1 if z>11 else 2)
                    if k%4==0: d.line([pts[0],pts[3]],fill=mix((11,28,37),ink,.24),width=1)
                elif abs(side)<.021:
                    d.line([pts[0],pts[3]],fill=mix(ember,(249,217,180),.18),width=max(1,int(18/z)))
    ground(13,100)
    center=814 if i!=7 else 760
    foot=638
    if i in (0,1,3,5,6):
        outer=200 if i in (0,3) else 174
        for n in reversed(range(5)):
            fac=1-.115*n
            cx=center+30*n
            cy=foot-160-2*n
            R=outer*fac
            rot=(i%3)*.10+n*.045
            count=[4,6,4,5,4,6,4,4][i]
            tilt=math.pi/4 if count==4 else math.pi/2
            def ring(rad,off):
                return [(cx+math.cos(tilt+rot+k*2*math.pi/count)*rad*.79+off,cy+math.sin(tilt+rot+k*2*math.pi/count)*rad*1.08+math.cos(tilt+rot+k*2*math.pi/count)*rad*.19-off*.25) for k in range(count)]
            a,b,c,e=ring(R,0),ring(R*.834,0),ring(R,18*fac),ring(R*.834,18*fac)
            for k in range(count):
                p=(k+1)%count
                d.polygon([a[k],a[p],c[p],c[k]],fill=mix((15,34,41),ember,(k%3)*.24+.12))
                d.polygon([b[k],b[p],e[p],e[k]],fill=mix((20,41,46),aqua,.22+(k%2)*.34))
            for k in range(count):
                p=(k+1)%count
                d.polygon([a[k],a[p],b[p],b[k]],fill=mix((26,48,56),ember,.35+.13*((k+1)%4)))
                d.line([a[k],a[p]],fill=mix(ember,(253,231,185),.36),width=3)
                d.line([b[k],b[p]],fill=mix(ember,(250,225,172),.22),width=2)
                for q in range(1,19):
                    t=q/19
                    u=lambda v,w:tuple(v[h]*(1-t)+w[h]*t for h in (0,1))
                    d.line([u(a[k],a[p]),u(b[k],b[p])],fill=mix((29,46,52),ember,.31),width=1)
    else:
        for j in range(9):
            cx=center+(j-4)*43
            base=foot+(j%3)*6
            p=math.sin(j*.7+i)*49
            top=base-120-p-(5-j)*8
            d.polygon([(cx-19,base),(cx-19,top),(cx,top-12),(cx,base-8)], fill=mix((35,53,67),aqua,.55))
            d.polygon([(cx,base-8),(cx,top-12),(cx+18,top-4),(cx+18,base)], fill=mix((25,34,49),ember,.49))
            d.line((cx,base-8,cx,top-12,cx+18,top-4), fill=ember,width=2)
    ground(0,13)
    for _ in range(320):
        x=rng.randint(0,W-1); y=rng.randint(470,H-1)
        if rng.random()<.30: d.line((x,y,x+rng.randint(1,4),y),fill=mix((32,54,60),ember,rng.random()*.50))
    noise=Image.effect_noise((W,H),22).convert('RGB')
    im=Image.blend(im,noise,.045)
    path=root/f'Field{i+1}.imageset'
    path.mkdir(exist_ok=True)
    im.save(path/'plate.jpg',quality=92,optimize=True)
    (path/'Contents.json').write_text(json.dumps({'images':[{'filename':'plate.jpg','idiom':'universal'}],'info':{'author':'xcode','version':1}}))
    return im

for i in range(6):
    render(i)
def diagram(index):
    rng=random.Random(index*718)
    w,h=900,640
    hue=(112,223,203) if index==7 else (189,157,243)
    im=Image.new('RGB',(w,h),(12,27,34))
    d=ImageDraw.Draw(im)
    for y in range(h):
        d.line((0,y,w,y),fill=mix(mix((8,13,22),hue,.16),(12,18,29),y/h))
    for x in range(0,w,25):
        for y in range(0,h,25):
            d.point((x,y),fill=mix((28,37,48),hue,.45))
    cx,cy=503,287
    if index==7:
        def knot(t,u):
            a=2*t;b=3*t
            R=1.64+.65*math.cos(b)
            x=R*math.cos(a);y=R*math.sin(a);z=.70*math.sin(b)
            dx=-1.95*math.sin(b)*math.cos(a)-2*R*math.sin(a)
            dy=-1.95*math.sin(b)*math.sin(a)+2*R*math.cos(a)
            dz=2.1*math.cos(b)
            l=math.hypot(dx,dy);n=(-dy/l,dx/l,0);ll=math.sqrt(l*l+dz*dz)
            v=(-dz*dx/(ll*l),-dz*dy/(ll*l),l/ll)
            xx=x+.22*(n[0]*math.cos(u)+v[0]*math.sin(u))
            yy=y+.22*(n[1]*math.cos(u)+v[1]*math.sin(u))
            zz=z+.22*(n[2]*math.cos(u)+v[2]*math.sin(u))
            return (cx+xx*150,cy+(yy*.61-zz*.70+xx*.1)*145,yy*.70+zz*.61)
        polys=[]
        for j in range(165):
            for k in range(12):
                pts=[knot(2*math.pi*t/165,2*math.pi*u/12) for t,u in [(j,k),(j+1,k),(j+1,k+1),(j,k+1)]]
                polys.append((sum(p[2] for p in pts),pts,k))
        for dist,pts,k in sorted(polys,key=lambda z:z[0]):
            xy=[p[:2] for p in pts]
            c=.21+.44*(1+math.cos(k*math.pi/6))/2
            d.polygon(xy,fill=mix((13,32,40),hue,c*.75))
            d.line([xy[0],xy[3]],fill=mix((20,40,52),hue,min(1,c+.32)),width=2)
            d.line(xy[:2],fill=mix((21,41,52),hue,c),width=1)
    else:
        def p(x,y,z):
            return (cx+(x-y)*39,cy+(x+y)*17-z*28)
        for z in [0,2.1,4.2]:
            for y in range(5):
                for x in range(5):
                    if z>0 and (x in [0,4] and y in [0,4] or (x==2 and y==2)): continue
                    xx=x-2.5;yy=y-2.5
                    top=[p(xx,yy,z),p(xx+1,yy,z),p(xx+1,yy+1,z),p(xx,yy+1,z)]
                    for a,b,col in [(1,2,.22),(2,3,.32)]:
                        face=[top[a],top[b],(top[b][0],top[b][1]+10),(top[a][0],top[a][1]+10)]
                        d.polygon(face,fill=mix((20,24,44),hue,col))
                    d.polygon(top,fill=mix((28,25,48),hue,.24+z*.065))
                    d.line(top+[top[0]],fill=mix((27,32,49),hue,.85),width=2)
        for x,y in [(-2.5,-2.5),(2.5,-2.5),(-2.5,2.5),(2.5,2.5)]:
            p1,p2=p(x,y,-1.7),p(x,y,6)
            for yy in range(int(p2[1]),int(p1[1]),12): d.line((p1[0],yy,p1[0],yy+4),fill=hue,width=2)
    im=Image.blend(im,Image.effect_noise((w,h),17).convert('RGB'),.045)
    path=root/f'Field{index}.imageset'
    path.mkdir(exist_ok=True)
    im.save(path/'plate.jpg',quality=92,optimize=True)
    (path/'Contents.json').write_text(json.dumps({'images':[{'filename':'plate.jpg','idiom':'universal'}],'info':{'author':'xcode','version':1}}))
diagram(7)
diagram(8)
