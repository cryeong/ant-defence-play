import json, numpy as np, trimesh
S=20.0
m=trimesh.load('/workspace/ant-defence-layout/tower_low_mobile_s50.glb',force='mesh')
sm=trimesh.Trimesh(vertices=np.array(m.vertices)*S,faces=m.faces,process=False)
pq=trimesh.proximity.ProximityQuery(sm)
nav=json.load(open('/workspace/ant-defence-game/project/data/nav.json'))
worst=[]
for k,p in nav['paths'].items():
    pts=np.array(p['pts']); cp,d,tid=pq.on_surface(pts); ny=sm.face_normals[tid][:,1]
    steps=np.linalg.norm(np.diff(pts,axis=0),axis=1)
    worst.append((k,d.max(),(d>0.12).sum(),len(pts),steps.max(),(ny<0.2).sum()))
worst.sort(key=lambda r:-r[1])
for r in worst[:8]: print('%s maxdist-from-surface %.2f  pts>0.12: %d/%d  maxstep %.2f  steep(ny<.2) %d'%r)
for k in ['START|C10','START|C9','T1|C10','C9|C10']:
    pts=np.array(nav['paths'][k]['pts']); print(k,'y:',[round(float(y),1) for y in pts[::10,1]])
