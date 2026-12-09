import trimesh, numpy as np
L='/workspace/ant-defence-layout/dummies/'
P='/workspace/ant-defence-game/project/assets/'
for n in ['tree','cannon','ant']:
    sc=trimesh.load(L+'dummy_%s.glb'%n)
    parts=[]
    for node in sc.graph.nodes_geometry:
        T,gname=sc.graph[node]
        g=sc.geometry[gname].copy()
        col=None
        v=g.visual
        try:
            m=v.material
            c=getattr(m,'baseColorFactor',None)
            if c is None: c=getattr(m,'main_color',None)
            col=np.array(c,dtype=float)
            if col.max()<=1.0: col=col*255
        except Exception as e:
            pass
        if col is None:
            try: col=np.array(v.vertex_colors[0],dtype=float)
            except Exception: col=np.array([200,200,200,255.])
        g.apply_transform(T)
        g.visual=trimesh.visual.ColorVisuals(g, vertex_colors=np.tile(col.astype(np.uint8),(len(g.vertices),1)))
        parts.append(g)
        print(n,gname,col[:3].astype(int))
    m=trimesh.util.concatenate(parts)
    m.export(P+n+'.glb')
    print(n,len(m.faces),m.bounds.round(4).tolist())
