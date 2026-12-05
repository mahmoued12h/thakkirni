from PIL import Image, ImageDraw, ImageFont, ImageFilter, ImageChops
import math, os
S=1024; SS=2; N=S*SS; c=N//2
IV=(250,246,236); GOLD=(201,162,39); SG=(217,182,74); DARK=(27,22,17)
def new(col=(0,0,0,0)): return Image.new("RGBA",(N,N),col)
def lerp(a,b,t): return tuple(int(a[i]+(b[i]-a[i])*t) for i in range(3))
def stops(cols,t):
    n=len(cols)-1; t=max(0,min(.9999,t)); i=int(t*n); return lerp(cols[i],cols[i+1],t*n-i)
def vgrad(cols,y0=0,y1=N):
    im=new(); d=ImageDraw.Draw(im)
    for y in range(N): d.line([(0,y),(N,y)],fill=stops(cols,(y-y0)/(y1-y0))+(255,))
    return im
def rgrad(c1,c2,cx=.5,cy=.4,rad=.8):
    small=Image.new("RGB",(256,256)); px=small.load()
    for y in range(256):
        for x in range(256):
            px[x,y]=lerp(c1,c2,min(1,math.hypot(x/256-cx,y/256-cy)/rad))
    return small.resize((N,N),Image.BICUBIC).convert("RGBA")
def text_mask(font,text,width,var=None,size=700):
    f=ImageFont.truetype(font,size)
    if var: f.set_variation_by_axes(var)
    m=Image.new("L",(size*4,size*2),0); d=ImageDraw.Draw(m)
    d.text((size//2,size//3),text,font=f,fill=255,language="ar",direction="rtl")
    m=m.crop(m.getbbox())
    h=int(m.height*width/m.width); return m.resize((width,h),Image.LANCZOS)
def place(mask,cx,cy):
    full=Image.new("L",(N,N),0); full.paste(mask,(cx-mask.width//2,cy-mask.height//2)); return full
def shift(m,dx,dy): return ImageChops.offset(m,dx,dy)
def blur(m,r): return m.filter(ImageFilter.GaussianBlur(r*SS/2))
def tint(col,mask,alpha=1.0):
    im=Image.new("RGBA",(N,N),col+(255,)); a=mask.point(lambda v:int(v*alpha)); im.putalpha(a); return im
def shadow(layer,mask,dy=16,r=30,alpha=.55,col=(20,10,4)):
    layer.alpha_composite(tint(col,shift(blur(mask,r),0,dy*SS),alpha))
def glow(layer,mask,col,r=60,alpha=.5):
    layer.alpha_composite(tint(col,blur(mask,r),alpha))
def metal(layer,mask,cols,y0,y1,rim=True):
    g=vgrad(cols,y0,y1); layer.paste(g,(0,0),mask)
    if rim:
        # light top-edge highlight, dark bottom edge
        hi=ImageChops.subtract(mask,shift(mask,0,5*SS)); hi=blur(hi,3)
        layer.alpha_composite(tint((255,240,190),hi,.8))
        lo=ImageChops.subtract(mask,shift(mask,0,-5*SS)); lo=blur(lo,3)
        layer.alpha_composite(tint((110,70,15),lo,.55))
def octagram(d,cx,cy,R,rot=0,**kw):
    for a0 in (0,math.pi/4):
        pts=[(cx+R*math.cos(a0+rot+math.pi/2*i+math.pi/4),cy+R*math.sin(a0+rot+math.pi/2*i+math.pi/4)) for i in range(4)]
        d.polygon(pts,**kw)
def star_pts(cx,cy,R,n=8,ratio=.55,rot=0):
    p=[]
    for i in range(2*n):
        r=R if i%2==0 else R*ratio; a=rot+math.pi*i/n
        p.append((cx+r*math.sin(a),cy-r*math.cos(a)))
    return p
def lattice(col,alpha,cell=300,lw=3):
    # khatem-style tiling: octagrams outline on grid + offset grid
    m=Image.new("L",(N,N),0); d=ImageDraw.Draw(m)
    for gy in range(-1,N//cell+2):
        for gx in range(-1,N//cell+2):
            for ox,oy in ((0,0),(cell//2,cell//2)):
                cx=gx*cell+ox; cy=gy*cell+oy
                R=cell*.42
                for a0 in (0,math.pi/4):
                    pts=[(cx+R*math.cos(a0+math.pi/2*i+math.pi/4),cy+R*math.sin(a0+math.pi/2*i+math.pi/4)) for i in range(4)]
                    d.line(pts+[pts[0]],fill=255,width=lw*SS)
    return tint(col,m,alpha)
def vignette(im,amt=.35):
    v=rgrad((255,255,255),(int(255*(1-amt)),)*3,.5,.5,.75).convert("RGB")
    base=im.convert("RGB"); base=ImageChops.multiply(base,v); base.putalpha(255); return base
def crescent_mask(cx,cy,R,cut=.8,dx=.4,dy=-.1,rot=25):
    m=Image.new("L",(N,N),0); d=ImageDraw.Draw(m)
    d.ellipse([cx-R,cy-R,cx+R,cy+R],fill=255)
    r2=R*cut; d.ellipse([cx-r2+R*dx,cy-r2+R*dy,cx+r2+R*dx,cy+r2+R*dy],fill=0)
    return m.rotate(rot,center=(cx,cy),resample=Image.BICUBIC)
def fin(im): return im.resize((S,S),Image.LANCZOS)
GOLDS=[(255,236,170),(226,190,84),(201,162,39),(150,106,22)]

def cand1():
    bg=rgrad((120,82,55),(30,21,15),.5,.38,.85)
    bg.alpha_composite(lattice((217,182,74),.10,300))
    bg=vignette(bg,.25)
    fg=new()
    # tonal big crescent behind
    cm=crescent_mask(c+int(N*.0),c-int(N*.02),int(N*.32),.82,.42,-.05,30)
    fg.alpha_composite(tint((255,220,140),blur(cm,70),.35))
    shadow(fg,cm,18,34,.5)
    g=rgrad((190,138,80),(110,70,40),.4,.3,.7); fg.paste(g,(0,0),cm)
    rim=ImageChops.subtract(cm,shift(cm,0,-8*SS)); fg.alpha_composite(tint((255,226,150),blur(rim,3),.9))
    # stars
    d=ImageDraw.Draw(fg)
    sm=Image.new("L",(N,N),0); sd=ImageDraw.Draw(sm)
    sd.polygon(star_pts(c+int(N*.2),c-int(N*.27),int(N*.04),8,.5),fill=255)
    glow(fg,sm,SG,40,.8); metal(fg,sm,GOLDS,c-int(N*.31),c-int(N*.23),False)
    # word
    tm=place(text_mask("fonts/Amiri-Bold.ttf","ذكرني",int(N*.57)),c-int(N*.005),c+int(N*.03))
    shadow(fg,tm,14,22,.7); glow(fg,tm,SG,70,.45)
    metal(fg,tm,GOLDS,c-int(N*.2),c+int(N*.25))
    return bg,fg,tm

def cand2():
    bg=vgrad([(252,248,238),(240,228,200),(226,205,165)])
    bg.alpha_composite(lattice((160,115,60),.10,300))
    bg=vignette(bg,.12)
    fg=new()
    W=int(N*.46); top=c-int(N*.285); bot=c+int(N*.285)
    def arch(W,top,bot):
        m=Image.new("L",(N,N),0); d=ImageDraw.Draw(m)
        # pointed-round mihrab: circle top
        d.pieslice([c-W//2,top,c+W//2,top+W],180,360,fill=255); d.rectangle([c-W//2,top+W//2,c+W//2,bot],fill=255); return m
    outer=arch(W,top,bot)
    shadow(fg,outer,20,34,.5,(70,40,20))
    fg.paste(vgrad(GOLDS,top,bot),(0,0),outer)
    hi=ImageChops.subtract(outer,shift(outer,0,-6*SS)); fg.alpha_composite(tint((255,244,200),blur(hi,3),.9))
    pad=int(N*.022); inner=arch(W-2*pad,top+pad,bot-pad)
    fg.paste(rgrad((115,78,52),(36,25,18),.5,.35,.8),(0,0),inner)
    # inner thin gold line
    p2=int(N*.052); inn2=arch(W-2*p2,top+p2,bot-p2)
    ring=ImageChops.subtract(inn2,shift(blur(inn2,0),0,0)) if False else None
    ln=Image.new("L",(N,N),0); ImageDraw.Draw(ln).bitmap((0,0),inn2,fill=255)
    edge=ImageChops.subtract(inn2,inn2.filter(ImageFilter.MinFilter(3*SS+1)))
    fg.alpha_composite(tint(SG,edge,.8))
    # dal + star
    tm=place(text_mask("fonts/Amiri-Bold.ttf","د",int(N*.235)),c,c+int(N*.03))
    shadow(fg,tm,12,18,.7); glow(fg,tm,SG,60,.5); metal(fg,tm,GOLDS,c-int(N*.07),c+int(N*.15))
    sm=Image.new("L",(N,N),0); ImageDraw.Draw(sm).polygon(star_pts(c,c-int(N*.125),int(N*.045),8,.52),fill=255)
    glow(fg,sm,(255,225,140),50,.9); metal(fg,sm,[(255,246,205),(240,205,100),(210,165,45)],c-int(N*.19),c-int(N*.08))
    # crescent at top of arch
    cm=crescent_mask(c,top+int(N*.07),int(N*.03),.8,.4,-.05,25)
    pass
    # base line of beads
    for i in range(11):
        t=(i-5)/5; bx=c+int(t*W*.3); by=bot-int(N*.075)-int((1-t*t)*N*.015)+int(N*.005)
        r=int(N*.0115); b=Image.new("L",(N,N),0); ImageDraw.Draw(b).ellipse([bx-r,by-r,bx+r,by+r],fill=255)
        metal(fg,b,[(255,236,170),(201,162,39)],by-r,by+r,False)
    return bg,fg,tm

def cand3():
    bg=rgrad((92,60,40),(24,17,12),.5,.45,.8)
    bg.alpha_composite(lattice((217,182,74),.09,260,2))
    bg=vignette(bg,.3)
    fg=new()
    # large octagram medallion
    mm=Image.new("L",(N,N),0); md=ImageDraw.Draw(mm)
    R=int(N*.37); octagram(md,c,c,R,0,fill=255)
    inner=Image.new("L",(N,N),0); octagram(ImageDraw.Draw(inner),c,c,int(R*.9),0,fill=255)
    ringm=ImageChops.subtract(mm,inner)
    shadow(fg,mm,16,30,.5)
    fg.paste(rgrad((70,47,32),(32,22,16),.5,.4,.7),(0,0),mm)
    glow(fg,ringm,SG,30,.7); metal(fg,ringm,GOLDS,c-R,c+R)
    # second thin ring
    i2=Image.new("L",(N,N),0); octagram(ImageDraw.Draw(i2),c,c,int(R*.82),0,fill=255)
    i3=Image.new("L",(N,N),0); octagram(ImageDraw.Draw(i3),c,c,int(R*.8),0,fill=255)
    fg.alpha_composite(tint(SG,ImageChops.subtract(i2,i3),.6))
    # Kufic word
    tm=place(text_mask("fonts/ReemKufi.ttf","ذكرني",int(N*.455),[650]),c,c+int(N*.03))
    shadow(fg,tm,12,18,.8); glow(fg,tm,(255,215,120),60,.55)
    metal(fg,tm,[(255,248,225),(250,230,170),(226,190,84),(190,140,40)],c-int(N*.12),c+int(N*.14))
    # small crescent under word
    cm=crescent_mask(c,c+int(N*.215),int(N*.04),.8,.4,-.05,-65)
    cm=crescent_mask(c,c-int(N*.185),int(N*.04),.8,.4,-.05,25)
    metal(fg,cm,GOLDS,c-int(N*.23),c-int(N*.14),False)
    return bg,fg,tm

def compose(bg,fg,shape):
    im=bg.copy(); im.alpha_composite(fg); im=fin(im)
    m=Image.new("L",(S*SS,S*SS),0); d=ImageDraw.Draw(m)
    if shape=="circle": d.ellipse([0,0,S*SS-1,S*SS-1],fill=255)
    else: d.rounded_rectangle([0,0,S*SS-1,S*SS-1],radius=int(S*SS*.22),fill=255)
    m=m.resize((S,S),Image.LANCZOS); out=Image.new("RGBA",(S,S),(0,0,0,0)); out.paste(im,(0,0),m); return out
os.makedirs("out2",exist_ok=True)
for n,f in (("1",cand1),("2",cand2),("3",cand3)):
    bg,fg,tm=f()
    fin(bg).convert("RGB").save(f"out2/{n}_background.png"); fin(fg).save(f"out2/{n}_foreground.png")
    mono=Image.new("RGBA",(S,S),(0,0,0,255)); mono.putalpha(fin(fg).split()[3]); mono.save(f"out2/{n}_monochrome.png")
    compose(bg,fg,"squircle").save(f"out2/{n}_icon.png"); compose(bg,fg,"circle").save(f"out2/{n}_circle.png")
sheet=Image.new("RGB",(3*540,540+200),(245,240,230))
for i,n in enumerate("123"):
    im=Image.open(f"out2/{n}_icon.png").resize((500,500),Image.LANCZOS); sheet.paste(im,(i*540+20,20),im)
    for j,sz in enumerate((96,72,48)):
        s=Image.open(f"out2/{n}_icon.png").resize((sz,sz),Image.LANCZOS); sheet.paste(s,(i*540+60+j*150,560+(96-sz)//2),s)
sheet.save("out2/sheet.png")
