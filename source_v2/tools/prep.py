import json, struct, io, shutil, numpy as np, trimesh
from PIL import Image
L='/workspace/ant-defence-layout/'
P='/workspace/ant-defence-game/project/'
S=20.0
for f in ['tower_low_mobile_s50.glb']: shutil.copy(L+f, P+'assets/hill.glb')
for n in ['tree','cannon','ant']: shutil.copy(L+'dummies/dummy_%s.glb'%n, P+'assets/%s.glb'%n)
# --- slim alien
b=open(L+'alien/alien.glb','rb').read()
jl=struct.unpack('<I',b[12:16])[0]; j=json.loads(b[20:20+jl])
o=20+jl; bl=struct.unpack('<I',b[o:o+4])[0]; binc=b[o+8:o+8+bl]
imgbv={im['bufferView']:k for k,im in enumerate(j['images'])}
newimgs={}
for k,im in enumerate(j['images']):
    bv=j['bufferViews'][im['bufferView']]
    data=binc[bv.get('byteOffset',0):bv.get('byteOffset',0)+bv['byteLength']]
    if k==1: continue
    I=Image.open(io.BytesIO(data)).convert('RGB'); print(k,I.size)
    I=I.resize((1024,1024),Image.LANCZOS); out=io.BytesIO(); I.save(out,'JPEG',quality=85); newimgs[k]=out.getvalue()
# rebuild: drop image 1 / texture 1
mat=j['materials'][0]; pb=mat['pbrMetallicRoughness']; pb.pop('metallicRoughnessTexture',None); pb['metallicFactor']=0.0; pb['roughnessFactor']=0.85
mat.pop('extensions',None); j['extensionsUsed']=[e for e in j.get('extensionsUsed',[]) if e!='KHR_materials_specular']
if not j['extensionsUsed']: j.pop('extensionsUsed')
# textures: 0->img0, 1 removed, 2->img2 ; remap
j['textures']=[{'source':0,'sampler':j['textures'][0].get('sampler',0)},{'source':1,'sampler':j['textures'][2].get('sampler',0)}]
mat['normalTexture']['index']=1
oldimgs=j['images']; image_bvs=set(im['bufferView'] for im in oldimgs)
# new bin: copy all non-image bufferViews, then append images
newbin=bytearray(); remap={}; nbvs=[]
for i,bv in enumerate(j['bufferViews']):
    if i in image_bvs: continue
    while len(newbin)%4: newbin.append(0)
    s=bv.get('byteOffset',0); d=binc[s:s+bv['byteLength']]
    nb=dict(bv); nb['byteOffset']=len(newbin); newbin+=d; remap[i]=len(nbvs); nbvs.append(nb)
for a in j['accessors']:
    if 'bufferView' in a: a['bufferView']=remap[a['bufferView']]
    if 'sparse' in a: raise SystemExit('sparse')
imgs=[]
for k in (0,2):
    while len(newbin)%4: newbin.append(0)
    d=newimgs[k]; nbvs.append({'buffer':0,'byteOffset':len(newbin),'byteLength':len(d)}); newbin+=d
    imgs.append({'name':oldimgs[k]['name'],'mimeType':'image/jpeg','bufferView':len(nbvs)-1})
j['images']=imgs; j['bufferViews']=nbvs
while len(newbin)%4: newbin.append(0)
j['buffers']=[{'byteLength':len(newbin)}]
js=json.dumps(j,separators=(',',':')).encode()
while len(js)%4: js+=b' '
tot=12+8+len(js)+8+len(newbin)
out=struct.pack('<III',0x46546C67,2,tot)+struct.pack('<II',len(js),0x4E4F534A)+js+struct.pack('<II',len(newbin),0x004E4942)+bytes(newbin)
open(P+'assets/alien.glb','wb').write(out); print('alien bytes',len(out))
# --- routes
d=json.load(open(L+'layout_s50.json'))
mesh=trimesh.load(L+'tower_low_mobile_s50.glb',force='mesh')
pq=trimesh.proximity.ProximityQuery(mesh)
def bez(p0,o0,i1,p1,t):
    a=p0; b_=p0+o0; c=p1+i1; e=p1; u=1-t
    return u**3*a+3*u*u*t*b_+3*u*t*t*c+t**3*e
routes=[]
for r in d['routes']:
    P_=np.array(r['points']); I_=np.array(r['bezier_in']); O_=np.array(r['bezier_out'])
    dense=[]
    for i in range(len(P_)-1):
        for t in np.linspace(0,1,12,endpoint=False): dense.append(bez(P_[i],O_[i],I_[i+1],P_[i+1],t))
    dense.append(P_[-1]); dense=np.array(dense)
    # resample by arc length every 0.003
    seg=np.linalg.norm(np.diff(dense,axis=0),axis=1); cum=np.concatenate([[0],np.cumsum(seg)])
    n=int(cum[-1]/0.003)+1; ss=np.linspace(0,cum[-1],n)
    pts=np.array([np.interp(ss,cum,dense[:,k]) for k in range(3)]).T
    cp,dist,tid=pq.on_surface(pts)
    nrm=mesh.face_normals[tid]
    # orient: normal should point from closest-point toward the route point (route is offset outward)
    v=pts-cp; vn=np.linalg.norm(v,axis=1)
    for k in range(len(nrm)):
        if vn[k]>1e-5 and np.dot(nrm[k],v[k])<0: nrm[k]=-nrm[k]
    # smooth
    sm=nrm.copy()
    for k in range(len(nrm)):
        a=max(0,k-3); b2=min(len(nrm),k+4); m=nrm[a:b2].mean(0); sm[k]=m/ (np.linalg.norm(m)+1e-9)
    # on the plateau (last part) force up-ish
    routes.append({'id':r['id'],'key':r['key'],'name':r['name'],'points':(pts*S).round(4).tolist(),'normals':sm.round(3).tolist(),'length':float(cum[-1]*S)})
    print(r['id'],n,'maxdist',dist.max().round(4),'meanup',sm[:,1].mean().round(2),'min up',sm[:,1].min().round(2))
slots=[{'id':s['id'],'type':s['type'],'zone':s['zone'],'pos':(np.array(s['position'])*S).round(4).tolist(),'normal':s['normal'],'pad':s['needs_flat_pad'],'covers':s['covers_routes']} for s in d['slots']]
m=d['meta']
gd={'scale':S,'slots':slots,'routes':routes,'alien':{'pos':(np.array(d['alien']['position'])*S).tolist(),'height':d['alien']['height']*S},
 'door':(np.array(m['tower']['door_step'])*S).tolist(),'tower_axis':[m['tower']['axis_xz'][0]*S,m['tower']['axis_xz'][1]*S],'hill_height':0.5*S,
 'burrow':(np.array(m['burrow']['mouth'])*S).tolist()}
json.dump(gd,open(P+'data/game_data.json','w'))
print('ok')
