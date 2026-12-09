# Precompute alien walking paths between all build slots (+ the alien start) over the hill surface.
import json, numpy as np, trimesh, itertools
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
from scipy.spatial import cKDTree
S=20.0; THR=0.45; R1_FROM=60; STEP=0.12
m=trimesh.load('/workspace/ant-defence-layout/tower_low_mobile_s50.glb',force='mesh')
V0=np.array(m.vertices)*S; F0=np.array(m.faces); FN=np.array(m.face_normals)
key=np.round(V0/0.004).astype(np.int64)
_,first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True)
V=V0[first]; F=inv.reshape(-1)[F0]
P='/workspace/ant-defence-game/project/'
gd=json.load(open(P+'data/game_data.json'))
sm=trimesh.Trimesh(vertices=V0,faces=F0,process=False)
pq=trimesh.proximity.ProximityQuery(sm)
wf=FN[:,1]>=THR
used=np.unique(F[wf].ravel())
pts=[V[used]]
R1=np.array(gd['routes'][0]['points']); N1=np.array(gd['routes'][0]['normals'])
r1idx=list(range(R1_FROM,len(R1)))
R1s=R1[r1idx]-N1[r1idx]*0.07
pts.append(R1s)
P_all=np.vstack(pts); nM=len(used); nR=len(R1s)
vid={v:i for i,v in enumerate(used)}
rows=[];cols=[];w=[]
def edge(a,b,wt):
    rows.extend([a,b]);cols.extend([b,a]);w.extend([wt,wt])
for f in F[wf]:
    for a,b in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0])):
        edge(vid[a],vid[b],float(np.linalg.norm(V[a]-V[b])))
for i in range(nR-1):
    edge(nM+i,nM+i+1,float(np.linalg.norm(R1s[i]-R1s[i+1]))*0.8)
kdM=cKDTree(V[used])
for i in range(nR):
    d,j=kdM.query(R1s[i])
    if d<0.7: edge(nM+i,j,float(d)*1.5)
G=coo_matrix((w,(rows,cols)),shape=(len(P_all),len(P_all))).tocsr()
kd=cKDTree(P_all)
slots={s['id']:np.array(s['pos']) for s in gd['slots']}
names=['START']+list(slots.keys())
posn={'START':np.array(gd['alien']['pos']),**slots}
att={}
for n in names:
    d,i=kd.query(posn[n]); att[n]=(i,d)
print('attach dist',{n:round(float(att[n][1]),2) for n in names})
D,PRED=dijkstra(G,indices=[att[n][0] for n in names],return_predecessors=True)
def vpath(ai,bi):
    # path from node a (index into names) to node attach b
    pred=PRED[ai]; cur=att[names[bi]][0]; out=[cur]
    while cur!=att[names[ai]][0]:
        cur=pred[cur]
        if cur<0: return None
        out.append(cur)
    return out[::-1]
def smooth(poly):
    poly=np.array(poly)
    # resample
    seg=np.linalg.norm(np.diff(poly,axis=0),axis=1); cum=np.concatenate([[0],np.cumsum(seg)])
    if cum[-1]<1e-6: return poly
    n=max(2,int(cum[-1]/0.06)+1); ss=np.linspace(0,cum[-1],n)
    r=np.array([np.interp(ss,cum,poly[:,k]) for k in range(3)]).T
    sg=r.copy(); win=int(0.5/0.06)
    for i in range(1,n-1):
        a=max(0,i-win); b=min(n,i+win+1); k=min(i-a,b-1-i)
        sg[i]=r[i-k:i+k+1].mean(0)
    # snap to the surface where close
    cp,dist,tid=pq.on_surface(sg)
    nrm=sm.face_normals[tid]
    for i in range(1,n-1):
        if dist[i]<0.25 and nrm[i,1]>0.3: sg[i]=cp[i]+nrm[i]*0.03
    return sg
def resample(poly,step=STEP):
    seg=np.linalg.norm(np.diff(poly,axis=0),axis=1); cum=np.concatenate([[0],np.cumsum(seg)])
    n=max(2,int(cum[-1]/step)+1); ss=np.linspace(0,cum[-1],n)
    return np.array([np.interp(ss,cum,poly[:,k]) for k in range(3)]).T
paths={}
report=[]
for ai,a in enumerate(names):
    for bi,b in enumerate(names):
        if bi<=ai: continue
        vp=vpath(ai,bi)
        hop=-1
        if vp is None:
            # find nearest reachable node from a to b's position
            reach=np.where(np.isfinite(D[ai]))[0]
            dd=np.linalg.norm(P_all[reach]-posn[b],axis=1); j=reach[dd.argmin()]
            pred=PRED[ai]; cur=j; vp=[cur]
            while cur!=att[a][0]:
                cur=pred[cur]; vp.append(cur)
            vp=vp[::-1]; hop=1
        poly=[posn[a]]+[P_all[i] for i in vp]
        if hop==1: sp=smooth(poly+[]); sp=resample(sp); path=np.vstack([sp,posn[b]]); hop=len(sp)-1
        else:
            poly.append(posn[b]); sp=resample(smooth(poly)); sp[0]=posn[a]; sp[-1]=posn[b]; path=sp
        L=float(np.linalg.norm(np.diff(path,axis=0),axis=1).sum())
        st=float(np.linalg.norm(posn[a]-posn[b]))
        paths[a+'|'+b]={'pts':path.round(3).tolist(),'hop':int(hop)}
        report.append((a,b,L,st,hop))
json.dump({'names':names,'step':STEP,'paths':paths},open(P+'data/nav.json','w'))
print('pairs',len(paths))
bad=[r for r in report if r[4]>=0 or r[2]>3.0*r[3]+3]
for r in sorted(report,key=lambda r:-r[2]/ max(r[3],1))[:12]: print('%s-%s len %.1f straight %.1f hop=%d'%r)
print('hops:',[(r[0],r[1],r[4]) for r in report if r[4]>=0])
print('max len %.1f'%max(r[2] for r in report))
import os; print('nav.json KB',os.path.getsize(P+'data/nav.json')//1024)
