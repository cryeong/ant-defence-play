import json, numpy as np, trimesh
from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import dijkstra
from scipy.spatial import cKDTree
S=20.0
gd=json.load(open('/workspace/ant-defence-game/project/data/game_data.json'))
R1=np.array(gd['routes'][0]['points']); N1=np.array(gd['routes'][0]['normals'])
for k in ['C9','C10','C6','C5']:
    p=np.array([s['pos'] for s in gd['slots'] if s['id']==k][0])
    d=np.linalg.norm(R1-p,axis=1); i=d.argmin(); print(k,'nearest R1 idx',i,'/',len(R1),'dist %.2f'%d[i],'R1 y %.2f'%R1[i,1],'slot y %.2f'%p[1])
print('R1 first/last',R1[0],R1[-1],'len',gd['routes'][0]['length'])
print('R1 y profile',[round(float(y),1) for y in R1[::12,1]])
print('R1 normal y',[round(float(y),2) for y in N1[::12,1]])
