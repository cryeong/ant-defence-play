# v3 data: climb paths from many directions, plateau nav graph, split cannon (base + barrel)
import json, numpy as np, trimesh
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra, connected_components
from scipy.spatial import cKDTree
S=20.0
P='/workspace/ant-defence-game/project/'
gd=json.load(open(P+'data/game_data.json'))
m=trimesh.load('/workspace/ant-defence-layout/tower_low_mobile_s50.glb',force='mesh')
V0=np.array(m.vertices)*S; F0=np.array(m.faces)
sm=trimesh.Trimesh(vertices=V0,faces=F0,process=False)
FN=np.array(sm.face_normals)
pq=trimesh.proximity.ProximityQuery(sm)
key=np.round(V0/0.004).astype(np.int64)
_,first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True)
V=V0[first]; F=inv.reshape(-1)[F0]
door=np.array(gd['door'])
def graph(face_mask, vert_ok):
    rows=[];cols=[];w=[]
    for f in F[face_mask]:
        for a,b in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0])):
            if vert_ok[a] and vert_ok[b]:
                d=float(np.linalg.norm(V[a]-V[b])); rows+=[a,b]; cols+=[b,a]; w+=[d,d]
    return coo_matrix((w,(rows,cols)),shape=(len(V),len(V))).tocsr()
# ---------- climbs
vert_ok=V[:,1]<7.3
G=graph(np.ones(len(F),bool),vert_ok)
kd=cKDTree(V)
_,dv=kd.query(door)
D,PRED=dijkstra(G,indices=dv,return_predecessors=True)
r=np.linalg.norm(V[:,[0,2]],axis=1)
low=np.where((V[:,1]<0.35)&np.isfinite(D))[0]
ang=np.arctan2(V[low,0],V[low,2])
climbs=[]
NDIR=16
for k in range(NDIR):
    th=-np.pi+2*np.pi*k/NDIR
    da=np.abs((ang-th+np.pi)%(2*np.pi)-np.pi)
    cand=low[da<np.radians(10)]
    if len(cand)==0: continue
    s=cand[np.argmax(r[cand])]
    path=[s]
    while path[-1]!=dv:
        path.append(PRED[path[-1]])
    poly=V[path]
    seg=np.linalg.norm(np.diff(poly,axis=0),axis=1); cum=np.concatenate([[0],np.cumsum(seg)])
    n=int(cum[-1]/0.06)+1; ss=np.linspace(0,cum[-1],n)
    pts=np.array([np.interp(ss,cum,poly[:,j]) for j in range(3)]).T
    sg=pts.copy(); win=4
    for i in range(1,n-1):
        a=max(0,i-win); b=min(n,i+win+1); kk=min(i-a,b-1-i); sg[i]=pts[i-kk:i+kk+1].mean(0)
    cp,dist,tid=pq.on_surface(sg)
    nrm=FN[tid].copy()
    out=cp+nrm*0.08
    sm_n=nrm.copy()
    for i in range(n):
        a=max(0,i-3); b=min(n,i+4); mm=nrm[a:b].mean(0); sm_n[i]=mm/(np.linalg.norm(mm)+1e-9)
    out[-1]=np.array(gd['routes'][0]['points'][-1])
    L=float(np.linalg.norm(np.diff(out,axis=0),axis=1).sum())
    climbs.append({'id':'D%02d'%k,'key':'climb','name':'%s climb'%['S','SSW','SW','WSW','W','WNW','NW','NNW','N','NNE','NE','ENE','E','ESE','SE','SSE'][k],
        'azimuth_deg':float(np.degrees(th)),'points':out.round(4).tolist(),'normals':sm_n.round(3).tolist(),'length':L})
    print('D%02d az %6.1f len %.1f pts %d start r %.2f  upsideDown %d  maxdist %.2f'%(k,np.degrees(th),L,n,r[s],(sm_n[:,1]<-0.5).sum(),dist.max()))
gd['climbs']=climbs
# ---------- plateau nav graph (walkable, top)
wf=FN[:,1]>=0.5
pv=np.zeros(len(V),bool); pv[np.unique(F[wf].ravel())]=True
pv&=V[:,1]>=5.45
Gp=graph(wf,pv)
nc,lab=connected_components(Gp,directed=False)
_,sv=kd.query(np.array(gd['alien']['pos']))
keep=np.where(lab==lab[sv])[0]
idx={v:i for i,v in enumerate(keep)}
coo=Gp.tocoo()
edges=sorted(set((idx[a],idx[b]) for a,b in zip(coo.row,coo.col) if a in idx and b in idx and a<b))
gd['plateau_nav']={'nodes':V[keep].round(3).tolist(),'edges':edges}
print('plateau nav nodes',len(keep),'edges',len(edges))
# old cannon spots kept only for the QA bot
gd['bot_cannon_spots']={s['id']:s['pos'] for s in gd['slots'] if s['type']=='cannon' and s['zone']!='ledge'}
gd['slots']=[s for s in gd['slots'] if s['type']=='tree']
# ---------- split cannon
sc=trimesh.load('/workspace/ant-defence-layout/dummies/dummy_cannon.glb')
parts={}
for node in sc.graph.nodes_geometry:
    T,gname=sc.graph[node]; g=sc.geometry[gname].copy(); g.apply_transform(T)
    c=np.array(g.visual.material.baseColorFactor,dtype=float)
    if c.max()<=1: c=c*255
    g.visual=trimesh.visual.ColorVisuals(g,vertex_colors=np.tile(c.astype(np.uint8),(len(g.vertices),1)))
    parts[gname]=g
piv=parts['pivot'].bounds.mean(0)
print('pivot centre',piv.round(4),'barrel bounds',parts['barrel'].bounds.round(4).tolist())
trimesh.util.concatenate([parts['base'],parts['pivot']]).export(P+'assets/cannon_base.glb')
b=parts['barrel'].copy(); b.apply_translation(-piv); b.export(P+'assets/cannon_barrel.glb')
gd['cannon_pivot']=piv.tolist()
json.dump(gd,open(P+'data/game_data.json','w'))
print('ok')
