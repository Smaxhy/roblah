# The edit: shots from the recordings, each with its own camera and speed -> jobs for draw.js, and the order of the pictures.
import json,sys,os,math,bisect,re
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
from cams import look
S=os.environ["WORK"]; FPS=48; OUT=24
SRC={}
def load(name):
    if name in SRC: return SRC[name]
    T=[]
    for l in open(f"{S}/{name}.log"):
        if l.startswith("@ "):
            a,_,b=l[2:].partition("|"); v=[float(x) for x in a.split()]; w=[float(x) for x in b.split()] if b.strip() else None
            T.append((v[0],v[1],v[2:14],w[:12] if w else None))
    T=[x for x in T if x[0]>=-1e-6]
    n=len(json.load(open(f"{S}/{name}/head.json"))["frames"])
    SRC[name]=dict(T=T,t=[x[0] for x in T],n=n); return SRC[name]
def at(name,i):
    s=load(name); k=min(len(s["T"])-1,max(0,bisect.bisect_left(s["t"],i/FPS-1e-4))); return s["T"][k]
def frame_of(name,clock,film):
    s=load(name)
    if not film: return round(clock*FPS)
    # the picture at which the film stood at that second
    best=min(range(len(s["T"])),key=lambda k:abs(s["T"][k][1]-clock) if s["T"][k][1]>=0 else 9e9); return round(s["T"][best][0]*FPS)
def smooth(keys,t):
    if not isinstance(keys,(list,tuple)): return keys
    if len(keys)==1 or t<=keys[0][0]: return keys[0][1]
    if t>=keys[-1][0]: return keys[-1][1]
    v=lambda x: x if isinstance(x,(list,tuple)) else [x]
    for m in range(len(keys)-1):
        a,b=keys[m],keys[m+1]
        if t<=b[0]:
            h=b[0]-a[0]; k=(t-a[0])/h; A,B=v(a[1]),v(b[1])
            p0=keys[m-1] if m>0 else None; p3=keys[m+2] if m+2<len(keys) else None
            out=[]
            for i in range(len(A)):
                d=(B[i]-A[i])/h
                ma=((B[i]-v(p0[1])[i])/(b[0]-p0[0]) if p0 else d); mb=((v(p3[1])[i]-A[i])/(p3[0]-a[0]) if p3 else d)
                out.append((2*k**3-3*k*k+1)*A[i]+(k**3-2*k*k+k)*h*ma+(-2*k**3+3*k*k)*B[i]+(k**3-k*k)*h*mb)
            return out if isinstance(a[1],(list,tuple)) else out[0]
OWN={}
def own(name,i): # the camera it was played with
    if name not in OWN:
        OWN[name]=[]
        for l in open(f"{S}/{name}/fx.jsonl"):
            m=re.search(r'"cam":\[([^\]]*)\]',l); f=re.search(r'"fov":([\d.]+)',l); OWN[name].append([float(x) for x in m.group(1).split(",")][:12]+[float(f.group(1))])
    return list(OWN[name][i])
def space(kind,name,sh,i,f0,a): # what a place is counted from
    if kind=="world": return [*sh.get("origin",[0,3000,0]),1,0,0,0,1,0,0,0,1]
    if kind=="boss": return at(name,i)[3]
    T=at(name,i); T0=at(name,f0+round((sh.get("when",a)-a)*FPS)); base=T0[2] if kind=="still" else T[2]
    yaw=sh.get("yaw"); q=T0[2] if yaw is None else None
    if yaw is None: yaw=math.atan2(q[5],q[11])
    c,s_=math.cos(yaw),math.sin(yaw); return [*base[:3],c,0,s_,0,1,0,-s_,0,c]
def turn(cf,v): # a place in somebody's own space
    return [cf[0+i]+cf[3+3*i]*v[0]+cf[4+3*i]*v[1]+cf[5+3*i]*v[2] for i in range(3)]
def plan(shots):
    jobs=[]; order=[]; k=0; t0=0
    for sh in shots:
        name=sh["src"]; film=sh.get("film",name in("film","end")); a,b=sh["t"]; sp=sh.get("speed",1.)
        n=round((b-a)/(sp if not isinstance(sp,list) else 1)*OUT) if not isinstance(sp,list) else None
        times=[]
        if n is not None: times=[a+(j+.0)*sp/OUT for j in range(n)]
        else: # speed as a curve over the source's time: [[t, speed], ...]
            t=a
            while t<b-1e-6: times.append(t); t+=smooth(sp,(t-a)/(b-a))/OUT
        sh["start"],sh["long"]=t0,len(times)/OUT; t0+=len(times)/OUT
        f0=frame_of(name,a,film); last=None; C={}; L=[]
        for j,t in enumerate(times):
            i=min(load(name)["n"]-1,max(0,f0+round((t-a)*FPS)))
            if last is not None and i<last: i=last
            order.append([sh["id"],i]); last=i
            if i in C or (L and L[-1]==i): continue
            L.append(i); T=at(name,i)
            u=(t-a)/(b-a)
            soft=smooth(sh.get("soft",0.),u)
            if "at" in sh:
                on=sh.get("on","body"); A=space(on,name,sh,i,f0,a); B=space(sh.get("aim",on),name,sh,i,f0,a)
                p=turn(A,smooth(sh["at"],u)); q=turn(B,smooth(sh["to"],u))
                if "low" in sh: p[1]=max(p[1],sh["low"])
                sk=smooth(sh.get("shake",0.),u)
                if sk: p=[p[m]+sk*math.sin(t*(31+7*m)+m*2)*math.sin(t*(17+5*m)) for m in range(3)]; q=[q[m]+.6*sk*math.sin(t*(27+5*m)+m)*math.sin(t*(13+6*m)) for m in range(3)]
                c=look(p,q,smooth(sh["fov"],u),smooth(sh.get("lean",0.),u))
            elif soft: c=own(name,i); p=c[:3]
            else: continue
            fo=turn(space("body",name,sh,i,f0,a),smooth(sh["focus"],u)) if "focus" in sh else at(name,i)[2][:3]
            fw=[-c[5],-c[8],-c[11]]
            C[i]=[round(x,5) for x in c+[max(.5,sum((fo[m]-p[m])*fw[m] for m in range(3))),soft]]
        jobs.append(dict(id=sh["id"],src=name,list=L,cams=C))
    return jobs,order,t0
