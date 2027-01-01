# a camera at a place, looking at another: [x y z, 9 of the turn, lens]
import json,sys,math
def look(at,to,fov,lean=0.):
    b=[at[i]-to[i] for i in range(3)]; n=math.sqrt(sum(x*x for x in b)); b=[x/n for x in b]
    r=[b[2],0,-b[0]]; n=math.hypot(r[0],r[2]); r=[x/n for x in r]
    u=[b[1]*r[2]-b[2]*r[1],b[2]*r[0]-b[0]*r[2],b[0]*r[1]-b[1]*r[0]]
    c,s=math.cos(lean),math.sin(lean); R=[r[i]*c+u[i]*s for i in range(3)]; U=[-r[i]*s+u[i]*c for i in range(3)]
    return [*at,R[0],U[0],b[0],R[1],U[1],b[1],R[2],U[2],b[2],fov]
def add(a,b): return [a[i]+b[i] for i in range(3)]
