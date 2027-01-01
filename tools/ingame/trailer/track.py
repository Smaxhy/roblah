# The trailer's sound: each film's own sounds, moved to where the edit shows them, the fight's own, and a cinema's blows on top
import sys,os,json,bisect
S=os.environ["WORK"]
sys.path.insert(0,os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","..","films")); import sound as F
synth=F.synth; O=json.load(open(S+"/full/order.json")); sh=O["shots"]; idx={}
k=0
for s in sh: # each picture's own second in the edit
    n=round(s["long"]*24); s["f"]=[i for _,i in O["order"][k:k+n]]; k+=n
grab={}
real_main=synth.main
def spy(d,out,players): grab["h"]=json.load(open(d+"/head.json")); grab["p"]=players
def film(name):
    synth.main=spy; h=F.hold; F.hold=lambda *a:None
    F.main(name,"/dev/null"); synth.main=real_main; F.hold=h; return grab["h"]["sounds"]
def place(src,t): # where the edit shows that second of a recording
    L=[s for s in sh if s["src"]==src]
    for i,s in enumerate(L):
        a,b=s["t"]
        if a-.12<=t<b and not any(q["t"][0]<=t<q["t"][1] for q in L[:i]):
            g=max(0,(t-a))*48+s["f"][0]; j=bisect.bisect_left(s["f"],g); return s["start"]+j/24,(b-a)/s["long"]
    return None
out=[]
for name,src in (("System","film"),("SystemEnd","end2")):
    for s in film(name):
        if s["looped"]: continue
        if s.get("stop") and s.get("from"): # (a build-up: it has to end where its blow falls)
            q=place(src,s["stop"]); 
            if not q: continue
            n=dict(s); n["t"]=q[0]-(s["stop"]-s["t"]); n["stop"]=q[0]; n["vol"]=[[n["t"]+a-s["t"],v] for a,v in s["vol"]]; out.append(n); continue
        q=place(src,s["t"])
        if not q: continue
        n=dict(s); d=q[0]-s["t"]; n["t"]=q[0]; n["vol"]=[[a+d,v] for a,v in s["vol"]]; n["speed"]=s["speed"]*(.86 if q[1]<.8 else 1)
        if n.get("stop"): n["stop"]+=d
        out.append(n)
made=len(out)
_,vol=F.casting()
def cue(name,t,v=1.,p=1.,stop=None):
    n={"name":name,"t":t,"vol":[[t,v*vol.get(name,.6)]],"speed":p,"looped":False}
    if stop: n["stop"]=stop
    out.append(n)
def rise(name,end,long,v=.8): out.append({"name":name,"t":end-long,"stop":end,"vol":[[end-long,v*vol.get(name,.6)]],"speed":1,"looped":False,"from":max(.02,synth.LONG-long)})
def bed(name,a,b,v,p=1.): out.append({"name":name,"t":a,"stop":b,"vol":[[a,0],[a+.5,v],[b-.5,v],[b,0]],"speed":p,"looped":True})
at={s["id"]:s["start"] for s in sh}; E=O["total"]
# the fight: what the game itself played, and a cinema's blow on each stroke
h=json.load(open(S+"/fight/head.json")); kept=0
for s in h["sounds"]:
    if s["looped"] or s["name"] in("heart",) or s["t"]<1.4 or s.get("group")=="LifeSimMusic": continue
    q=place("fight",s["t"])
    if q: cue(s["name"],q[0],0,s["speed"]); out[-1]["vol"]=[[q[0],max(v for _,v in s["vol"])*.5]]; kept+=1
rise("film.suck",at["f1b"]-.03,.7,.5); cue("film.slam",at["f1b"],1); cue("film.hit.metal",at["f1b"]+.03,.8); cue("film.rock.chips",at["f1b"]+.1,.6); cue("heavy.whoosh",at["f1b"]+.25,.6)
cue("film.slam",at["f2"]+.3,.9); cue("film.hit.metal",at["f2"]+.33,.7,.9); cue("film.rock.shower",at["f2"]+.4,.6)
cue("heavy.whoosh",at["f3"]+.05,1,.9); cue("film.sonic",at["f3"]+.12,.55)
for i in range(4): t=at["f4"]+.33+i*.4; cue("heavy.whoosh",t-.1,.8,1.1+.05*i); cue("film.hit.metal" if i%2 else "film.hit",t,.75+.08*i,1+.04*i); cue("blade.hit",t,.7)
rise("film.riser",at["f6"]+.73,.7,.5); cue("film.slam",at["f6"]+.73,1.2,.85); cue("film.boom.deep",at["f6"]+.73,1.1); cue("film.rock.crash",at["f6"]+.78,.9); cue("film.quake",at["f6"]+.8,.6)
cue("film.tear",at["f7"]+.12,.8); cue("fire.explode",at["f7"]+.14,1); cue("film.slam",at["f7"]+.14,1,1.1); cue("film.rock.break",at["f7"]+.3,.7)
cue("film.sonic",at["f5"]+.26,.9); cue("ab.nova",at["f5"]+.26,.9); cue("film.boom",at["f5"]+.27,.9)
cue("film.boom",at["f8"]+.2,1.1,.9); cue("ab.slam",at["f8"]+.2,1); cue("fire.explode",at["f8"]+.22,.9,.85)
# close to him: a heart, the sword, a breath held
cue("film.braam.dark",.12,.55,.8); cue("film.boom.far",.1,.7)
for i in range(4): cue("armor.rattle",at["g3"]+.12+i*.34,.35,.95+.03*(i%2))
for t in (.12,.42,.95,1.25): cue("heart",at["g5b"]+t,.9,.8)
cue("blade.draw",at["g8"]+.16,1.1,.8); cue("film.hit.ring",at["g8"]+.5,.5,1.1)
cue("film.slam",at["g10"]+.02,1.1,.85); cue("film.boom.deep",at["g10"]+.03,1); cue("film.rock.shower",at["g10"]+.25,.8); cue("armor.rattle",at["g10"]+.1,.5,.7)
for t in (.15,.5,.95): cue("heart",at["g15"]+t,1,.75)
cue("metal.clang",at["g15"]+.05,.4,.55)
cue("armor.rattle",at["g18"]+.9,.5,.8); rise("film.riser",at["f1"],1.6,.7); cue("film.drum.big",at["f1"]-.02,1)
# the last blow
hit=place("end2",.34)[0]; rise("film.riser",hit,1.3,.7)
cue("film.sonic",hit,1.1); cue("film.boom.deep",hit+.02,1.3); cue("film.braam",hit+.02,.8,.85); cue("ab.bassdrop",at["e1b"]+.1,.9)
cue("film.holy.choir",at["e5"]-.1,.5)
T=E+.18; rise("film.riser",T,1.2,.5); cue("film.braam.horn",T,1); cue("film.boom.deep",T,1.2); cue("film.hits.end",T,.9); cue("film.drum.big",T,1)
W=E+2.95
bed("wind.night",0,17,.3,.7); bed("earth.rumble",8,17.3,.35,.6); bed("wind.big",at["g9"]+1.3,at["g10"]+.3,.9,.9); bed("wind.night",17,at["f1"],.4,.75); bed("earth.rumble",at["g17"],at["e1"],.45,.7); bed("film.bed.quake",at["f1"],at["e1"],.25); bed("wind.night",at["e1"],W-.5,.35,.7); bed("earth.rumble",at["e2"],at["e4"],.6,.7)
hit3=at["g17"]+.3; bar=(at["f1"]-hit3)/3
song={"bpm":240/bar,"hit":at["f1"],"end":at["e5"]+.1,"parts":[{"t":0,"level":0},{"t":at["g5b"]-.2,"level":1},{"t":at["g9"]+.02,"level":2},{"t":at["g10"]-.9,"level":1},{"t":at["g10"]+.05,"level":0},{"t":at["g11"],"level":1},{"t":at["g12"]-.4,"level":2},{"t":at["g14"]+.6,"level":0},{"t":hit3,"level":3},{"t":at["g18"]+.1,"level":1},{"t":at["f1"],"level":3},{"t":hit+.05,"level":0},{"t":at["e3"],"level":1},{"t":at["e4"],"level":2},{"t":at["e5"],"level":0}]}
out.sort(key=lambda s:s["t"]); print(made,"from the films,",kept,"from the fight,",len(out),"in all; bpm %.1f"%song["bpm"])
d=S+"/mix"; os.makedirs(d,exist_ok=True); json.dump({"fps":24,"seconds":W,"sounds":out,"music":song,"hall":2.4,"voice":.25},open(d+"/head.json","w"))
open(d+"/fx.jsonl","w").write((json.dumps({"cam":[0,0,0,1,0,0,0,1,0,0,0,1]})+"\n")*int(W*24+2))
synth.main(d,S+"/track.wav",grab["p"])
F.hold(S+"/track.wav",[(hit-.16,hit-.015),(T-.2,T-.02),(place("film",22.78)[0]+.22,at["g15"]+.02)])
