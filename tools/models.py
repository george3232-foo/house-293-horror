from pathlib import Path
import json, numpy as np
from scipy.spatial.transform import Rotation
from functools import lru_cache
A=Path('art')
@lru_cache(None)
def read(key):
    base=A/key
    scene=json.loads((base/'model.gltf').read_text()); raw=[(base/b['uri']).read_bytes()for b in scene['buffers']]
    def access(i):
        a=scene['accessors'][i]; v=scene['bufferViews'][a['bufferView']]; dt={5126:'<f',5125:'<I',5123:'<H',5121:'B'}[a['componentType']];n={'SCALAR':1,'VEC2':2,'VEC3':3,'VEC4':4}[a['type']]; size=np.dtype(dt).itemsize
        return np.ndarray((a['count'],n),dt,raw[v['buffer']],v.get('byteOffset',0)+a.get('byteOffset',0),strides=(v.get('byteStride',size*n),size))
    def tex(o):
        if not o:return None
        return str(base/scene['images'][scene['textures'][o['index']]['source']]['uri'])
    out=[]
    def node(i,parent):
        d=scene['nodes'][i]; T=np.eye(4); T[:3,3]=d.get('translation',[0.]*3);T[:3,:3]=Rotation.from_quat(d.get('rotation',[0,0,0,1])).as_matrix()@np.diag(d.get('scale',[1.]*3)); T=parent@(np.reshape(d['matrix'],(4,4)).T if 'matrix'in d else T)
        if 'mesh' in d:
            for prim in scene['meshes'][d['mesh']]['primitives']:
                a=prim['attributes'];pos=access(a['POSITION'])@T[:3,:3].T+T[:3,3]; nor=access(a['NORMAL'])@np.linalg.inv(T[:3,:3]);nor/=np.maximum(1e-7,np.linalg.norm(nor,axis=1,keepdims=True)); uv=access(a['TEXCOORD_0']);f=access(prim['indices']).reshape(-1,3).astype(np.int32)
                mat=scene['materials'][prim['material']];pbr=mat.get('pbrMetallicRoughness',{});maps=[tex(pbr.get('baseColorTexture')),tex(mat.get('normalTexture')),tex(pbr.get('metallicRoughnessTexture'))]
                out.append((pos,nor,uv,f,maps))
        for j in d.get('children',[]):node(j,T)
    for i in scene['scenes'][0]['nodes']:node(i,np.eye(4))
    lo,hi=np.min([t[0].min(0) for t in out],axis=0),np.max([t[0].max(0) for t in out],axis=0)
    return out,lo,hi
if __name__=='__main__':
    from PIL import Image,ImageDraw
    import math
    keys=sorted(p.parent.name for p in A.glob('*/model.gltf'))
    im=Image.new('RGB',(1200,math.ceil(len(keys)/6)*170),'#272727');dr=ImageDraw.Draw(im)
    for i,k in enumerate(keys):
        try:pr,l,h=read(k)
        except Exception as e:print('ERR',k,e);continue
        print(k,'%.2f %.2f %.2f'%tuple(h-l),sum(len(p[3]) for p in pr),len(pr),sum(int(p[-1][0] is None) for p in pr))
        x=i%6*200;y=i//6*170;dr.text((x+5,y+144),k);zbuf=[]
        for p,n,u,f,maps in pr:
            r=(p-(l+h)*.5)*125/(h-l).max(); v=r@Rotation.from_euler('yx',[-.32,.23]).as_matrix().T
            a=v[f];norm=n[f].mean(1);color=(np.clip(105+norm@[-45,35,60],10,237)).astype(int);tri=(a[:,:,:2]*[1,-1]+[x+98,y+76]).reshape(-1,6).tolist();zbuf+=list(zip(a[:,:,2].mean(1),color,tri))
        for _,c,t in sorted(zbuf,key=lambda x:x[0]):dr.polygon(t,fill=(c,c,c))
    im.save('qa/shapes.jpg',quality=94)