# go.py SHOTS.py OUT W H [every n-th] [only ids]: draws the shots, four at a time (N=4). What is drawn already is kept
import sys,os,json,subprocess,importlib.util,shutil,time
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); import edit
S=os.environ["WORK"]; ROOT=os.environ.get("DRAW_ROOT",os.path.join(os.path.dirname(os.path.abspath(__file__)),"..","..",".."))
m=importlib.util.spec_from_file_location("sh",sys.argv[1]); M=importlib.util.module_from_spec(m); m.loader.exec_module(M)
W=sys.argv[2]; w,h=sys.argv[3:5]; every=int(sys.argv[5]) if len(sys.argv)>5 else 1; only=sys.argv[6].split(",") if len(sys.argv)>6 else None
jobs,order,total=edit.plan(M.SHOTS); os.makedirs(W,exist_ok=True)
json.dump(dict(order=order,total=total,shots=[dict(id=s["id"],start=s["start"],long=s["long"],src=s["src"],t=s["t"]) for s in M.SHOTS]),open(W+"/order.json","w"))
print("total %.2f s, %d pictures"%(total,len(order)))
todo=[j for j in jobs if not only or j["id"] in only]; run=[]; t0=time.time()
todo.sort(key=lambda j:-len(j["list"]))
while todo or run:
    while todo and len(run)<int(os.environ.get("N","4")):
        j=todo.pop(0); d=f"{W}/{j['id']}"; os.makedirs(d,exist_ok=True)
        L=j["list"][::every]; L=L if every==1 else sorted(set(L+[j["list"][-1]]))
        json.dump({str(i):c for i,c in j["cams"].items()},open(d+".json","w")); sig=json.dumps([L,j["cams"],w,h]+(["lens2"] if any(c[14] for c in j["cams"].values()) else []))
        if os.path.exists(d+".sig") and open(d+".sig").read()==sig and all(os.path.exists(f"{d}/{i:04d}.jpg") for i in L): continue
        if os.path.exists(d+".sig"): os.remove(d+".sig")
        if os.path.exists(d+'.was') and open(d+'.was').read()==sig: L=[i for i in L if not (os.path.exists(f'{d}/{i:04d}.jpg') and os.path.getsize(f'{d}/{i:04d}.jpg')>9000)] or L[:1] # (gone on with)
        else:
            for f in os.listdir(d): os.remove(d+"/"+f)
        open(d+'.was','w').write(sig)
        p=subprocess.Popen(["node","tools/ingame/draw.js",f"{S}/{j['src']}","--w",w,"--h",h,"--only",",".join(map(str,L)),"--cams",d+".json","--out",d],cwd=ROOT,stdout=open(d+".log","w"),stderr=subprocess.STDOUT); run.append((p,d,sig))
    for r in list(run):
        if r[0].poll() is not None:
            run.remove(r); ok=r[0].returncode==0
            if ok: open(r[1]+".sig","w").write(r[2])
            else: print("FAILED",r[1],open(r[1]+".log").read()[-300:])
    time.sleep(.2)
print("DRAWN %.0f s"%(time.time()-t0))
