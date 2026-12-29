#!/usr/bin/env python3
"""EVERY ROBLOX NAME IN THE SOURCE, HELD AGAINST ROBLOX'S OWN LIST OF WHAT THERE IS. The offline rig takes
things the real game refuses. This lists: enums and enum items that don't exist, classes that can't be
made, services that aren't there, properties scripts may not write, methods scripts may not call, and
client things on the server (and the other way round).
    curl -sS -o API-Dump.json https://raw.githubusercontent.com/MaximumADHD/Roblox-Client-Tracker/roblox/API-Dump.json
    python3 -I tools/api_scan.py API-Dump.json src 20        (20: how many lines of each kind)
Read by eye: a table's own key named like a property is listed too. Dec 26: nothing real found.
"""
import json,re,os,sys
from collections import defaultdict
D=json.load(open(sys.argv[1])); root=sys.argv[2]
classes={c['Name']:c for c in D['Classes']}; enums={e['Name']:{i['Name'] for i in e['Items']} for e in D['Enums']}
def tags(x): return {t for t in x.get('Tags',[]) if isinstance(t,str)}
def sec(m):
    s=m.get('Security','None'); return (s,s) if isinstance(s,str) else (s.get('Read','None'),s.get('Write','None'))
props=defaultdict(list); meth=defaultdict(list)
for c in D['Classes']:
    for m in c['Members']:
        if m['MemberType']=='Property': props[m['Name']].append((c['Name'],sec(m),tags(m)))
        elif m['MemberType'] in('Function','YieldFunction'): meth[m['Name']].append((c['Name'],sec(m)))
def nowrite(e): return e[1][1]!='None' or 'ReadOnly' in e[2] or 'NotScriptable' in e[2]
bad={n:v for n,v in props.items() if all(nowrite(e) for e in v)}
SKIP={'DebuggerVariable','Logger','Path2D','EditableImage','File','StudioCallout','PluginDragEvent','StudioScreenshotCapture'}
part={n:[e for e in v if nowrite(e) and e[0] not in SKIP] for n,v in props.items() if any(nowrite(e) and e[0] not in SKIP for e in v) and n not in bad}
noread={n for n,v in props.items() if all(e[1][0]!='None' or 'NotScriptable' in e[2] for e in v)}
mbad={n for n,v in meth.items() if all(e[1][0]!='None' for e in v)}
note=re.compile(r'--\[(=*)\[.*?\]\1\]|--[^\n]*',re.S)
out=defaultdict(list); own={'Lerp','Inverse','ToWorldSpace','ToObjectSpace','PointToWorldSpace','PointToObjectSpace','VectorToWorldSpace','VectorToObjectSpace','ToAxisAngle','ToOrientation','ToEulerAnglesXYZ','ToEulerAnglesYXZ','GetComponents','Dot','Cross','FuzzyEq','ToHSV','ToHex','Connect','Once','Wait','Disconnect','NextInteger','NextNumber','NextUnitVector','Shuffle','Clone','Angle','Orthonormalize','Max','Min','Abs','Floor','Ceil','Sign','ToEulerAngles','GetPlatform'}; files=[]
for d,ds,fs in os.walk(root):
    if 'MonsterPack' in d or 'plugin' in d: continue
    for f in fs:
        if f.endswith('.luau'):
            p=os.path.join(d,f); s=open(p,errors='replace').read()
            s=note.sub(lambda m:re.sub(r'[^\n]',' ',m.group(0)),s); files.append((os.path.relpath(p,root),s))
            own.update(re.findall(r'function\s+[\w.]*[.:](\w+)',s)); own.update(re.findall(r'\b(\w+)\s*=\s*function',s))
ln=lambda s,i:s.count('\n',0,i)+1
for p,s in files:
    for m in re.finditer(r'\bEnum\.(\w+)(?:\.(\w+))?',s):
        a,b=m.groups()
        if a not in enums: out['enum'].append((p,ln(s,m.start()),m.group(0)))
        elif b and b not in enums[a] and b not in('GetEnumItems','FromName','FromValue'): out['enum item'].append((p,ln(s,m.start()),m.group(0)))
    for m in re.finditer(r'Instance\.new\(\s*"(\w+)"',s):
        c=classes.get(m.group(1))
        if not c or 'NotCreatable' in tags(c): out['class'].append((p,ln(s,m.start()),m.group(1)))
    for m in re.finditer(r'GetService\(\s*"(\w+)"',s):
        if m.group(1) not in classes: out['service'].append((p,ln(s,m.start()),m.group(1)))
    for m in re.finditer(r'[\w\])]\.([A-Z]\w+)\s*(?:[-+*/]|\.\.)?=(?!=)',s):
        n=m.group(1)
        if n in bad: out['write never allowed'].append((p,ln(s,m.start()),s[s.rfind('\n',0,m.start())+1:s.find('\n',m.end())].strip()[:120]))
        elif n in part: out['write not allowed on some'].append((p,ln(s,m.start()),n+' on '+','.join(e[0] for e in part[n])[:60]+' :: '+s[s.rfind('\n',0,m.start())+1:s.find('\n',m.end())].strip()[:90]))
    for m in re.finditer(r'[{,\n]\s*([A-Z]\w+)\s*=(?!=)',s):
        n=m.group(1)
        if n in bad: out['key never allowed'].append((p,ln(s,m.start(1)),s[s.rfind('\n',0,m.start(1))+1:s.find('\n',m.end())].strip()[:120]))
    for m in re.finditer(r':([A-Z]\w+)\(',s):
        n=m.group(1)
        if n in mbad and n not in own: out['method not for scripts'].append((p,ln(s,m.start()),n))
        elif n not in meth and n not in own: out['no such method'].append((p,ln(s,m.start()),n))
    srv=p.startswith('server'); cli=p.startswith('client') or p.startswith('first')
    if srv:
        for m in re.finditer(r'\.LocalPlayer\b|OnClientEvent\b|:FireServer\(|:InvokeServer\(|\.RenderStepped\b|BindToRenderStep|UserInputService|ContextActionService',s): out['client only, on the server'].append((p,ln(s,m.start()),m.group(0)))
    if cli:
        for m in re.finditer(r'OnServerEvent\b|OnServerInvoke\b|:FireClient\(|:FireAllClients\(|:InvokeClient\(|DataStoreService|MemoryStoreService|MessagingService|ServerStorage\b|ServerScriptService\b|:SetNetworkOwner\(|:FilterStringAsync\(',s): out['server only, on the client'].append((p,ln(s,m.start()),m.group(0)))
for k,v in out.items():
    print(f'== {k}: {len(v)}')
    for x in v[:int(sys.argv[3])]: print('  ',x[0]+':'+str(x[1]),x[2])
print(len(files),'files')
