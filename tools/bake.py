"""Bake indirect colour, sampled window visibility and contact shadows into the interior vertex stream."""
from dress import *
from embreex.rtcore_scene import EmbreeScene
from embreex.mesh_construction import TriangleMesh
import time,sys,hashlib,zlib
from scipy.ndimage import gaussian_filter
start=time.time()
build();print('Built geometry',round(time.time()-start,2),flush=True)
scene=EmbreeScene();shapes=[];merged=[];allpos=[];allfaces=[];count=0
for (key,material),arr in chunks.items():
    inds=[];ct=0
    for a in arr:inds.append(a[3]+ct);ct+=len(a[0])
    p,n,uv,c=(np.concatenate([a[j]for a in arr])for j in (0,1,2,4));f=np.concatenate(inds);merged.append((key,material,p,n,uv,c,f))
    if key.startswith('level'):
        allpos.append(p);allfaces.append(f+count);count+=len(p)
chunks.clear();read.cache_clear();geo=np.concatenate(allpos);ids=np.concatenate(allfaces);shapes.append(TriangleMesh(scene,geo,ids));print('Static scene',len(geo),len(ids),flush=True)
fast='--fast' in sys.argv
# One field per vertex. Cast cosine-weighted short probes, integrate area sources and gather one diffuse bounce.
def lighting(p,n):
    org=np.ascontiguousarray(p+n*.012,dtype='f');L=len(p);irr=np.zeros_like(p);occ=np.zeros((L,1),'f');w2=np.array([.303,.586,.957],'f');ao_rays=4 if fast else 34
    def dist(d):return scene.run(org,np.ascontiguousarray(d,'f'),query='DISTANCE')[:,None]
    for j in range(ao_rays):
        d=R.standard_normal((L,3),dtype=np.float32);d/=np.linalg.norm(d,axis=1,keepdims=True);d+=n;d/=np.maximum(1e-5,np.linalg.norm(d,axis=1,keepdims=True));hit=dist(d);occ+=np.minimum(1,hit*1.7)/ao_rays
    for pos,side,normal,w,h in windows:
        P=np.float32(pos);normal=np.float32(normal);side=np.float32(side);v=P-p;r2=(v*v).sum(1,keepdims=True);cos=((-v)*normal).sum(1,keepdims=True);valid=(cos[:,0]>-.04)&(r2[:,0]<28)&((v*n).sum(1)>-.2)
        if not valid.any():continue
        ix=np.flatnonzero(valid);q=org[ix];no=n[ix];win=0;ns=3 if fast else 28
        for j in range(ns):
            step=R.random((len(ix),2),dtype='f')-.5;ray=P+normal*.068+side*step[:,0:1]*w+np.array([0,h,0],'f')*step[:,1:2]-q;rr=np.linalg.norm(ray,axis=1,keepdims=True);ray/=np.maximum(.00001,rr)
            h0=scene.run(q,np.ascontiguousarray(ray),query='DISTANCE')[:,None];win+=(h0>rr-.064)*np.clip((ray*no).sum(1,keepdims=True),0,1)*np.maximum(.03,-(ray*normal).sum(1,keepdims=True))*w*h/(.38+rr*rr)
        k=.006 if pos[2]>2.65 and pos[1]<2 else (.115 if pos[2]>-.4 else .077)
        irr[ix]+=w2*win*k/ns
    return irr*(.16+.84*occ**1.53)+(.00012+.00074*occ**2.4)*np.array([.48,.669,.86],'f'),occ
allp=np.concatenate([a[2] for a in merged]);alln=np.concatenate([a[3] for a in merged]);rad=[];ao=[]
for i in range(0,len(allp),65536):
    c,o=lighting(allp[i:i+65536],alln[i:i+65536]);rad.append(c);ao.append(o)
rad=np.concatenate(rad);ao=np.concatenate(ao);print('Direct',rad.mean(0),round(time.time()-start,2),flush=True)
# Interpolate incident radiance from hit triangles with an average diffuse reflectance of 34 percent.
source=np.concatenate([r for a,r in zip(merged,np.split(rad,np.cumsum([len(a[2]) for a in merged])[:-1])) if a[0].startswith('level')]);incoming=source[ids].mean(1);bounce=np.zeros_like(rad)
ns=2 if fast else 12
for i in range(0,len(allp),65536):
    p=allp[i:i+65536];n=alln[i:i+65536];o=p+n*.013
    for j in range(ns):
        d=R.standard_normal(p.shape,dtype='f');d/=np.linalg.norm(d,axis=1,keepdims=True);d+=n
        hits=scene.run(o,d);bounce[i:i+len(p)]+=incoming[hits]*(hits[:,None]>=0)*(.408/ns)
rad+=bounce*ao
print('Diffuse',rad.mean(0),round(time.time()-start,2),flush=True)
# Shared, hashed bitmaps. Keep albedo in sRGB, pack tangent normal XY, occlusion and roughness separately.
textures={};made={}
def encode(path):
    if not path:return ''
    sig=hashlib.sha1(Path(path).read_bytes()).hexdigest()[:12];dest=D/('m'+sig+'.dat');
    if not dest.exists():dest.write_bytes(Path(path).read_bytes())
    return dest.stem
for k,v in materials.items():textures[k]=[encode(p)for p in v]
records=[];i=0
with (D/'inside.bin').open('wb') as out:
    for key,m,p,n,uv,c,f in merged:
        r=rad[i:i+len(p)];i+=len(p);base=np.float32(instances.get(key,[0]*3))
        # Smooth Monte Carlo noise on connected faces with an edge-length dependent filter.
        from scipy.sparse import coo_matrix,diags
        a=f.ravel();b=np.roll(f,-1,axis=1).ravel();w=np.exp(-((p[a]-p[b])**2).sum(1)*32)*(np.maximum(0,(n[a]*n[b]).sum(1))**3)
        L=coo_matrix((w,(a,b)),shape=(len(p),len(p))).tocsr();L=L+L.T;L=diags(1./np.maximum(.0001,np.array(L.sum(1)).ravel()))@L
        for _ in range(2):r=.54*r+.46*(L@r)
        # Encode sqrt of irradiance for shadow precision, build the tangent frame from the UV derivatives.
        e1=p[f[:,1]]-p[f[:,0]];e2=p[f[:,2]]-p[f[:,0]];s1=uv[f[:,1]]-uv[f[:,0]];s2=uv[f[:,2]]-uv[f[:,0]];sign=np.sign(s1[:,0]*s2[:,1]-s2[:,0]*s1[:,1])[:,None]
        tg=(e1*s2[:,1:2]-e2*s1[:,1:2])*sign;bt=(e2*s1[:,0:1]-e1*s2[:,0:1])*sign
        def gather(tx):
            v=np.zeros_like(p)
            for j in range(3):np.add.at(v,f[:,j],tx)
            return v
        tg=gather(tg);tg-=n*(tg*n).sum(1,keepdims=True);tg/=np.maximum(.000001,np.linalg.norm(tg,axis=1,keepdims=True));fallback=np.linalg.norm(tg,axis=1)<.65;tg[fallback]=[1,0,0]
        tang=np.hstack([tg,np.where((np.cross(n,tg)*gather(bt)).sum(1,keepdims=True)>0,1,-1)])
        # Variable material tints multiply the static energy on output. Flashlight uses physical albedo separately.
        light=np.hstack((np.sqrt(np.clip(r*.5,0,1)),ao[i-len(p):i]))
        tint=np.hstack((c,np.ones((len(p),1))))
        records.append([key,m,len(p),len(f),out.tell()]);assert np.isfinite(r).all()
        for arr,dtype in [(p-base,'f'),(n,'f'),(uv,'f'),(tang,'f'),(light,'f'),(tint,'f'),(f[:,::-1],'i')]:np.ascontiguousarray(arr,dtype=dtype).tofile(out)
(D/'inside.json').write_text(json.dumps(dict(geo=records,mat=textures,objects=instances,targets=targets,doors=doors,walls=walls,blocks=blocks,windows=windows),indent=1))
print(len(records),'batches',len(targets),'interactions',len(allp),'vertices',round(time.time()-start,2),'s')