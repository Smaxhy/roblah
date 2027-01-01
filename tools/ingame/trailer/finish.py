# finish.py OUT.mp4 (or: OUT at 12.5 30: single pictures): color, light and title on the drawn pictures, then the video with its sound
import sys,os,json,subprocess,time
import numpy as np
from multiprocessing import Pool
from PIL import Image,ImageDraw,ImageFont,ImageFilter
S=os.environ["WORK"]; O=json.load(open(S+"/full/order.json")); ORD=O["order"]; SH={s["id"]:s for s in O["shots"]}
OW,OH=1920,1080; W,H=1920,804; FPS=24; N=len(ORD); TAIL=round(2.95*FPS); E=O["total"]
LOOK={ # lift of the darks, gain, color strength
 **{k:(1.34,1.16,1.12) for k in("f1","f1b","f2","f3","f4","f5","f6","f7","f8")}, **{k:(1.14,1.0,1.12) for k in("g11","g12","g13","g14","g16","g17","e2","e3","e4","e5")}}
at={k:s["start"] for k,s in SH.items()}
FLASH=[(at["f6"]+.73,.35),(at["f7"]+.13,.25),(at["f8"]+.2,.35),(at["e1"]+.56,.9),(at["g9"]+.02,.3),(at["g10"]+.0,.25),(at["f1b"],.45)]
yy,xx=np.mgrid[0:H,0:W].astype(np.float32); r=np.sqrt(((xx-W/2)/(W/2))**2+((yy-H/2)/(H/2)*.62)**2); VIG=(1-.34*np.clip((r-.45)/.75,0,1)**1.8)[...,None].astype(np.float32)
def font(px,w=700): return ImageFont.truetype(f"{S}/font/package/files/titillium-web-latin-{w}-normal.woff",px)
def spaced(text,f,gap,size,y):
    im=Image.new("L",size,0); D=ImageDraw.Draw(im); ws=[f.getlength(c) for c in text]; x=(size[0]-sum(ws)-gap*(len(text)-1))/2
    for c,w in zip(text,ws): D.text((x,y),c,font=f,fill=255,anchor="ls"); x+=w+gap
    return im
def title(t): # seconds since it came
    k=1-np.exp(-t*1.1); a=np.asarray(spaced("BITLEVELING",font(150),14+30*k,(OW,OH),OH//2+38),np.float32)/255
    b=np.asarray(spaced("THE DUNGEON BENEATH",font(34),13+9*k,(OW,OH),OH//2+112),np.float32)/255
    im=Image.fromarray((a*255).astype(np.uint8)); g1=np.asarray(im.filter(ImageFilter.GaussianBlur(10)),np.float32)/255; g2=np.asarray(im.resize((OW//4,OH//4)).filter(ImageFilter.GaussianBlur(14)).resize((OW,OH),Image.BILINEAR),np.float32)/255
    y=np.arange(OH,dtype=np.float32)[:,None]; shade=np.clip(1.08-.38*(y-(OH/2-72))/112,0.6,1.1)
    hot=np.exp(-t*2.6); x=np.arange(OW,dtype=np.float32)[None]; line=np.exp(-np.abs(y-(OH/2-14))/2.2)*np.exp(-((x-OW/2)/(260+900*(1-np.exp(-t*5))))**2)*np.exp(-t*3.2)
    c=a[...,None]*shade[...,None]*np.array([.93,.96,1.],np.float32)+(g1*(.35+1.6*hot)+g2*(.5+1.7*hot))[...,None]*np.array([.42,.42,1.],np.float32)+line[...,None]*np.array([.75,.8,1.],np.float32)*1.6
    c+=b[...,None]*np.array([.62,.66,.86],np.float32)*np.clip((t-.45)/.6,0,1)
    return c*np.clip(t/.05,0,1)*np.clip((2.76-t)/.6,0,1)
def one(n):
    t=n/FPS; rng=np.random.default_rng(n); out=np.zeros((OH,OW,3),np.float32)
    if n<N:
        sid,i=ORD[n]
        for _ in range(600): # (the last ones may still be being drawn)
            if os.path.exists(f"{S}/full/{sid}.sig"): break
            time.sleep(.5)
        x=np.asarray(Image.open(f"{S}/full/{sid}/{i:04d}.jpg").convert("RGB"),np.float32)/255
        g,gain,sat=LOOK.get(sid,(1.08,1.03,1.12)); x=np.clip(x,0,1)**(1/g)*gain
        # light that spills: what is bright glows softly
        s=Image.fromarray((np.clip((x-.72)/.28,0,1)*255).astype(np.uint8)).resize((W//8,H//8),Image.BOX).filter(ImageFilter.GaussianBlur(7)).resize((W,H),Image.BICUBIC); x=x+np.asarray(s,np.float32)/255*.13
        y=(x@np.array([.299,.587,.114],np.float32))[...,None]; x=y+(x-y)*sat
        # cold darks, warm lights
        q=np.clip(y,0,1); x=x+(1-q)**3*np.array([-.012,.004,.030],np.float32)+(q**2)*np.array([.035,.012,-.030],np.float32)
        x=np.clip(x,0,1.3); x=x/(1+np.maximum(x-.72,0)*.75); c=np.clip(x,0,1); x=c*.45+.55*(c*c*(3-2*c)) # (an S curve)
        x=x*VIG
        for a,v in FLASH:
            if 0<=t-a<.3: x=x+(1-x)*v*np.exp(-(t-a)*14)
        x+=rng.normal(0,.0105,(H,W,1)).astype(np.float32)*(1.15-np.clip(y,0,1))
        x*=np.clip((t+.02)/.7,0,1)*np.clip((E-t)/.55,0,1)
        out[(OH-H)//2:(OH-H)//2+H]=x
    if t>=E+.17: out=out+title(t-E-.17)
    return (np.clip(out,0,1)*255+rng.random((OH,OW,1))-.5).clip(0,255).astype(np.uint8).tobytes()
if __name__=="__main__":
    out=sys.argv[1]; pick=[int(float(a)*FPS) for a in sys.argv[3:]] if len(sys.argv)>2 and sys.argv[2]=="at" else None
    if pick:
        for n in (n for n in pick if n>=N or os.path.exists(f"{S}/full/{ORD[n][0]}/{ORD[n][1]:04d}.jpg")): Image.frombytes("RGB",(OW,OH),one(n)).save(f"{out}_{n:04d}.png")
        sys.exit()
    p=subprocess.Popen(["ffmpeg","-v","error","-y","-f","rawvideo","-pix_fmt","rgb24","-s",f"{OW}x{OH}","-r",str(FPS),"-i","-","-i",S+"/track.wav","-map","0:v","-map","1:a","-c:v","libx264","-preset","medium","-crf","17","-maxrate","22M","-bufsize","40M","-pix_fmt","yuv420p","-colorspace","bt709","-color_primaries","bt709","-color_trc","bt709","-vf","scale=out_color_matrix=bt709","-c:a","aac","-b:a","256k","-movflags","+faststart","-shortest",out],stdin=subprocess.PIPE)
    with Pool(4) as pool:
        for b in pool.imap(one,range(N+TAIL),chunksize=4): p.stdin.write(b)
    p.stdin.close(); p.wait(); print("made",out,N+TAIL)
