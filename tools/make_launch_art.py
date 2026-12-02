from PIL import Image, ImageDraw, ImageFont, ImageFilter
import glob, math, sys
def font(sz):
    for p in glob.glob('/usr/share/fonts/**/*nter*Bold*.*',recursive=True)+glob.glob('/usr/share/fonts/**/DMSans*.ttf',recursive=True)+glob.glob('/usr/share/fonts/**/*Bold*.ttf',recursive=True):
        try:
            f=ImageFont.truetype(p,sz)
            try: f.set_variation_by_axes([700]) if 'wght' in p or 'opsz' in p else None
            except Exception: pass
            return f
        except Exception: pass
    return ImageFont.load_default()
def scene(W,H,title=True,small=False):
    S=2; w,h=W*S,H*S
    im=Image.new('RGB',(w,h)); d=ImageDraw.Draw(im)
    top=(255,170,70); bot=(120,50,70)
    for y in range(h):
        t=y/h; c=tuple(int(top[i]*(1-t)+bot[i]*t) for i in range(3)); d.line([(0,y),(w,y)],fill=c)
    # sun
    cx,cy=int(w*0.72),int(h*0.52); r=int(h*0.20)
    for k in range(6,0,-1):
        rr=r+k*int(h*0.02); a=Image.new('RGBA',(w,h),(0,0,0,0)); ImageDraw.Draw(a).ellipse([cx-rr,cy-rr,cx+rr,cy+rr],fill=(255,210,120,18)); im.paste(a,(0,0),a)
    d=ImageDraw.Draw(im); d.ellipse([cx-r,cy-r,cx+r,cy+r],fill=(255,226,150))
    # hills
    def hill(base,amp,col,ph):
        pts=[(0,h)]
        for x in range(0,w+8,8): pts.append((x,base+amp*math.sin(x/w*5+ph)+amp*0.4*math.sin(x/w*13+ph*2)))
        pts.append((w,h)); d.polygon(pts,fill=col)
    hill(h*0.62,h*0.04,(140,70,70),0.5); hill(h*0.72,h*0.035,(90,45,60),2.0)
    # ground
    gy=int(h*0.80); d.rectangle([0,gy,w,h],fill=(40,28,38))
    d.rectangle([0,gy,w,gy+int(h*0.012)],fill=(70,48,52))
    for x in range(0,w,int(w*0.09)): d.rectangle([x,int(h*0.93),x+int(w*0.05),int(h*0.945)],fill=(110,85,70))
    bg=im
    im=Image.new('RGBA',(w,h),(0,0,0,0)); d=ImageDraw.Draw(im)
    u=h/100.0
    def poly(pts,col): d.polygon([(x*u,y*u) for x,y in pts],fill=col)
    def rect(x0,y0,x1,y1,col): d.rectangle([x0*u,y0*u,x1*u,y1*u],fill=col)
    def circ(x,y,r,col): d.ellipse([(x-r)*u,(y-r)*u,(x+r)*u,(y+r)*u],fill=col)
    ox=(0.30*w)/u if not small else 38
    k=1.0 if not small else 1.0
    base=79.5
    dark=(25,20,30); mid=(205,70,40); light=(240,200,90)
    # junk pile behind
    for (x,y,wd,hh,col) in [(-70,base-9,10,9,(60,50,55)),(-64,base-6,9,6,(75,60,60)),(-76,base-5,8,5,(55,45,50))]:
        rect(ox+x,y,ox+x+wd,y+hh,col)
    # crushed car being towed (right), tilted
    cx0=ox-33
    poly([(cx0,base-6),(cx0+9,base-12),(cx0+21,base-13),(cx0+30,base-6),(cx0+30,base-3),(cx0,base-3)],(70,95,130))
    poly([(cx0+7,base-7),(cx0+11,base-11),(cx0+20,base-11.5),(cx0+24,base-7)],(150,190,215))
    circ(cx0+7,base-2,3.2,dark); circ(cx0+7,base-2,1.4,(130,130,140))
    circ(cx0+24,base-2,3.2,dark); circ(cx0+24,base-2,1.4,(130,130,140))
    # tow truck: bed + boom + cab
    tx=ox+4
    rect(tx,base-9,tx+36,base-4,mid)          # chassis/bed
    rect(tx,base-4.5,tx+36,base-3,dark)
    poly([(tx+22,base-9),(tx+22,base-21),(tx+36,base-21),(tx+40,base-13),(tx+40,base-9)],mid) # cab (front=right? mirror)
    poly([(tx+25,base-11),(tx+25,base-19),(tx+34,base-19),(tx+37,base-13),(tx+37,base-11)],(170,215,235)) # window
    # boom
    poly([(tx+3,base-9),(tx+6,base-9),(tx+20,base-28),(tx+17,base-28)],light)
    # cable to car
    d.line([(( tx+18.5)*u,(base-28)*u),((cx0+14)*u,(base-12)*u)],fill=(30,25,30),width=int(0.6*u))
    circ(cx0+14,base-12,1.1,light)
    # light bar
    rect(tx+27,base-23,tx+33,base-21,(255,230,120))
    # wheels
    for wx in (tx+7,tx+17,tx+33):
        circ(wx,base-2.5,4.2,dark); circ(wx,base-2.5,1.8,(150,150,160))
    # stripe
    rect(tx,base-7,tx+36,base-6,light)
    bg=bg.convert('RGBA'); bg.alpha_composite(im); im=bg.convert('RGB')
    im=im.resize((W,H),Image.LANCZOS)
    if title:
        d=ImageDraw.Draw(im); s=int(H*(0.17 if not small else 0.15))
        f=font(s); txt1="MOTOR"; txt2="TYCOON"
        if small:
            ty=int(H*0.04)
        else:
            ty=int(H*0.06)
        for i,t in enumerate((txt1,txt2)):
            tb=d.textbbox((0,0),t,font=f); tw=tb[2]-tb[0]
            x=int(W*0.05) if not small else (W-tw)//2
            y=ty+i*int(s*1.0)
            d.text((x+int(H*0.01),y+int(H*0.01)),t,font=f,fill=(25,15,25))
            d.text((x,y),t,font=f,fill=(255,236,170))
    return im
scene(1920,1080).save('thumb_main.png')
scene(512,512,small=True).save('icon_512.png')
