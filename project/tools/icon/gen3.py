exec(open('gen2.py').read().split('os.makedirs')[0])
HONEY=[(255,232,160),(236,184,74),(208,143,38),(158,98,24)]
COFFEE=[(128,86,52),(84,56,36),(52,35,24)]
def scale_layer(im,k):
    s=int(N*k); t=im.resize((s,s),Image.LANCZOS); o=new(); o.paste(t,((N-s)//2,(N-s)//2)); return o
def build(variant):
    dark=variant=="dark"
    if dark:
        bg=rgrad((146,97,58),(34,22,14),.5,.36,.85); bg.alpha_composite(lattice((236,184,74),.07,300))
        bg=vignette(bg,.22)
    else:
        bg=vgrad([(253,248,236),(241,226,194),(224,200,160)]); bg.alpha_composite(lattice((150,100,50),.09,300))
        bg=vignette(bg,.10)
    fg=new()
    cm=crescent_mask(c,c-int(N*.02),int(N*.32),.82,.42,-.05,30)
    if dark:
        fg.alpha_composite(tint((255,205,120),blur(cm,70),.30)); shadow(fg,cm,18,34,.55)
        fg.paste(rgrad((158,108,62),(84,52,30),.4,.3,.7),(0,0),cm)
        rim=ImageChops.subtract(cm,shift(cm,0,-8*SS)); fg.alpha_composite(tint((255,226,150),blur(rim,3),.9))
    else:
        shadow(fg,cm,14,30,.30,(110,70,30))
        fg.paste(rgrad((240,206,140),(206,160,90),.4,.3,.7),(0,0),cm)
        rim=ImageChops.subtract(cm,shift(cm,0,-8*SS)); fg.alpha_composite(tint((255,250,225),blur(rim,3),.95))
    sm=Image.new("L",(N,N),0); ImageDraw.Draw(sm).polygon(star_pts(c+int(N*.21),c-int(N*.27),int(N*.042),8,.5),fill=255)
    glow(fg,sm,(255,205,100),40,.8 if dark else .5); metal(fg,sm,HONEY,c-int(N*.31),c-int(N*.23),False)
    tm=place(text_mask("fonts/Amiri-Bold.ttf","ذكرني",int(N*.62)),c-int(N*.005),c+int(N*.03))
    if dark:
        shadow(fg,tm,16,20,.8); glow(fg,tm,(255,200,100),70,.40); metal(fg,tm,HONEY,c-int(N*.2),c+int(N*.25))
    else:
        shadow(fg,tm,10,14,.35,(90,55,20)); metal(fg,tm,COFFEE,c-int(N*.2),c+int(N*.25))
    ring=ImageChops.subtract(cm,cm.filter(ImageFilter.MinFilter(2*14*SS+1)))
    # gap around word so mono word stays separate from crescent
    wordgap=tm.filter(ImageFilter.MaxFilter(2*12*SS+1))
    ring=ImageChops.subtract(ring,wordgap)
    mono=ImageChops.lighter(ImageChops.lighter(tm,sm),ring)
    return bg,fg,mono
def comp(bg,fg,k,shape):
    f=scale_layer(fg,k) if k!=1 else fg
    im=bg.copy(); im.alpha_composite(f); im=fin(im)
    m=Image.new("L",(S*SS,S*SS),0); d=ImageDraw.Draw(m)
    if shape=="circle": d.ellipse([0,0,S*SS-1,S*SS-1],fill=255)
    else: d.rounded_rectangle([0,0,S*SS-1,S*SS-1],radius=int(S*SS*.22),fill=255)
    m=m.resize((S,S),Image.LANCZOS); o=Image.new("RGBA",(S,S),(0,0,0,0)); o.paste(im,(0,0),m); return o
os.makedirs("final",exist_ok=True)
for v in ("dark","light"):
    bg,fg,tm=build(v)
    fin(bg).convert("RGB").save(f"final/{v}_bg.png")
    fgs=fin(scale_layer(fg,.80)); fgs.save(f"final/{v}_fg.png")
    # monochrome: word + crescent + star silhouette, from fg alpha (scaled)
    ma=fin(scale_layer(Image.merge("RGBA",(tm,tm,tm,tm)),.80)).split()[3]
    mono=Image.new("RGBA",(S,S),(0,0,0,255)); mono.putalpha(ma); mono.save(f"final/{v}_mono.png")
    comp(bg,fg,1.0,"squircle").save(f"final/{v}_icon.png"); comp(bg,fg,.8,"circle").save(f"final/{v}_circle.png")
    comp(bg,fg,1.0,"squircle").convert("RGBA").save(f"final/{v}_legacy.png")
sheet=Image.new("RGB",(2*560,560+130+60),(120,120,120))
for i,v in enumerate(("dark","light")):
    im=Image.open(f"final/{v}_icon.png").resize((520,520),Image.LANCZOS); sheet.paste(im,(i*560+20,20),im)
    for j,sz in enumerate((96,72,48)):
        s=Image.open(f"final/{v}_icon.png").resize((sz,sz),Image.LANCZOS); sheet.paste(s,(i*560+60+j*150,570+(96-sz)//2),s)
sheet.save("final/sheet.png")
