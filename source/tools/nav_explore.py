import json, numpy as np, trimesh, heapq, sys
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
S=20.0
m=trimesh.load('/workspace/ant-defence-layout/tower_low_mobile_s50.glb',force='mesh')
V0=np.array(m.vertices)*S; F0=np.array(m.faces); FN=np.array(m.face_normals)
key=np.round(V0/0.004).astype(np.int64)
_,inv_first,inv=np.unique(key,axis=0,return_index=True,return_inverse=True)
V=V0[inv_first]; F=inv.reshape(-1)[F0]
print('merged verts',len(V))
gd=json.load(open('/workspace/ant-defence-game/project/data/game_data.json'))
print('faces',len(F),'verts',len(V))
slots={s['id']:np.array(s['pos']) for s in gd['slots']}
start=np.array(gd['alien']['pos'])
nodes={'START':start, **slots}
from scipy.spatial import cKDTree
for thr in [0.85,0.7,0.57,0.45,0.3,0.15]:
    wf=FN[:,1]>=thr
    used=np.unique(F[wf].ravel())
    idx={v:i for i,v in enumerate(used)}
    rows=[];cols=[];w=[]
    for f in F[wf]:
        for a,b in ((f[0],f[1]),(f[1],f[2]),(f[2],f[0])):
            d=np.linalg.norm(V[a]-V[b]); rows+= [idx[a],idx[b]]; cols+=[idx[b],idx[a]]; w+=[d,d]
    G=coo_matrix((w,(rows,cols)),shape=(len(used),len(used))).tocsr()
    kd=cKDTree(V[used])
    def attach(p):
        d,i=kd.query(p); return i,d
    si,sd=attach(start)
    dist=dijkstra(G,indices=si)
    out=[]
    for k,p in slots.items():
        i,d=attach(p); out.append('%s:%s/%.2f'%(k,('%.1f'%(dist[i])) if np.isfinite(dist[i]) else 'INF',d))
    print('thr',thr,'walkable faces',wf.sum(),'start attach %.2f'%sd); print('  ',' '.join(out))
    print('   straight:',' '.join('%s:%.1f'%(k,np.linalg.norm(p-start)) for k,p in slots.items()))
