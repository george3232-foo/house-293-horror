"""Metre-scale interior construction and material batching. Coordinate convention is Godot XYZ."""
from pathlib import Path
import json, math, numpy as np, random
from collections import defaultdict
from models import read,A
from PIL import Image, ImageDraw,ImageFont, ImageOps, ImageFilter
from scipy.spatial.transform import Rotation
D=Path('game/data');random.seed(831);R=np.random.default_rng(293)
chunks=defaultdict(list); materials={}; instances={};walls=[];blocks=[];targets={};doors={};windows=[];notes=[]
active='';lvl=0
wood='oak_wood_planks'; paper='decrepit_wallpaper'; wall='blue_plaster_weathered'; ceiling='grey_plaster_02'; parquet='herringbone_parquet';tile='dirty_tiles';tile2='blue_floor_tiles_01'; grain='red_oak_veneer';cloth='quatrefoil_jacquard_fabric';damaged='damaged_plaster';leather='brown_leather'
trim='594236';ivory='d6cbb2';pine='84624b';black='211b1c';brass='b98545';rust='563027';cold='76918a'
def mat(k,maps=None):
    if k not in materials:
        paths=maps or [str(A/k/(u+'.jpg'))for u in ('Diffuse','nor_gl','arm')];materials[k]=[p if p and Path(p).exists() else None for p in paths]
    return k

def begin(name,origin=(0,0,0)):
    global active
    active=name;instances[name]=list(origin)
def end():
    global active
    active=''
def level(i):
    global lvl
    lvl=i

def emit(p,n,uv,tri,m,c='ffffff'):
    tint=np.array(list(bytes.fromhex(c)),dtype=np.float32)/255 if isinstance(c,str) else np.array(c)
    chunks[(active or 'level'+str(lvl),mat(m))].append(tuple(np.asarray(a,dtype=dt) for a,dt in zip((p,n,uv,tri,np.broadcast_to(tint,(len(p),3))),('f','f','f','i','f'))))

def rot(angle):return Rotation.from_euler('y',angle,degrees=True).as_matrix()

def prop(key,x,y,z,a=0,s=1,c='ffffff',obstacle=False):
    parts,l,h=read(key);center=(h+l)*.5;center[1]=l[1];scale=np.broadcast_to(s,(3,));M=rot(a)
    for p,n,u,t,mp in parts:
        m=mat('ph_'+key+'_'+str(abs(crc('|'.join(str(i) for i in mp)))),mp); normal=(n/scale)@M.T
        normal/=np.maximum(1e-6,np.linalg.norm(normal,axis=1,keepdims=True));emit(((p-center)*scale)@M.T+[x,y,z],normal,u,t,m,c)
    size=(h-l)*scale;dx,dy,dz=abs(M)@size
    if obstacle:block(x,z,dx*.93,dz*.93)
    return float(y+size[1])
def crc(s):
    from zlib import crc32
    return crc32(s.encode())

def grid(u,v):
    s,t=np.meshgrid(np.linspace(0,1,u+1),np.linspace(0,1,v+1));a=(np.arange(u)[None,:]+np.arange(v)[:,None]*(u+1)).ravel();f=np.stack([a,a+1,a+1+u+1,a,a+1+u+1,a+u+1],1).reshape(-1,3)
    return s.ravel()[:,None],t.ravel()[:,None],f

def plane(origin,U,V,m,c='ffffff',repeat=1.,step=.11,uv=(0,0),flip=False,full=False):
    U,V=np.array(U),np.array(V);w,h=np.linalg.norm(U),np.linalg.norm(V)
    if min(w,h)<1e-5:return
    s,t,f=grid(math.ceil(w/step),math.ceil(h/step));p=origin+U*s+V*t;normal=np.cross(U,V);normal=normal/np.linalg.norm(normal);n=np.broadcast_to(normal,p.shape)
    coord=np.hstack((s,1-t)) if full else np.hstack((w*s,-h*t))/repeat+uv
    emit(p,-n if flip else n,coord,f[:,::-1] if flip else f,m,c)

def box(x,y,z,w,h,d,m=grain,c='ffffff',a=0,step=.15,repeat=1.,slope=0.,axis=None):
    M=rot(a) if axis is None else axis
    if slope:M=M@Rotation.from_euler('z',slope,degrees=True).as_matrix()
    X,Y,Z=M.T*np.array([w,h,d])[:,None];P=np.array([x,y,z]);off=(random.random(),random.random())
    # Cut narrow bevel strips along exposed edges, sized for the actual part.
    bevel=min(.006,min(w,h,d)*.122) if min(w,h,d)>.012 and max(w,h,d)<2.89 and (m in (wood,grain,'metal','glaze') or max(w,h,d)<.12) else 0.
    if bevel>0:
        axes=[X,Y,Z];unit=[e/np.linalg.norm(e) for e in axes];inset=[u*bevel for u in unit]
        for i in range(3):
            U=axes[i];j=(i+1)%3;k=(i+2)%3
            for sa in [-1,1]:
                for sb in [-1,1]:
                    start=P-.5*U+sa*.5*axes[j]+sb*.5*axes[k]-sb*inset[k]
                    plane(start,U,sb*inset[k]-sa*inset[j],m,c,repeat,.41,off,sa*sb>0)
        X,Y,Z=[v-2*u for v,u in zip(axes,inset)]
    for A,B,C in ((X,Y,Z),(-Z,Y,X),(X,-Z,Y)):
        if bevel:C=C*(1+2*bevel/np.linalg.norm(C))
        plane(P+(.5*C-.5*A-.5*B),A,B,m,c,repeat,step,off);plane(P-(.5*C+.5*A+.5*B),A,B,m,c,repeat,step,off,True)

def beam(a,b,w,h,m=grain,c=trim):
    P,Q=np.array(a),np.array(b);X=Q-P;l=np.linalg.norm(X);X=X/l;Z=np.cross(X,[0,1,0]);Z=Z/np.linalg.norm(Z);Y=np.cross(Z,X)
    box(*((P+Q)/2),l,h,w,m,c,axis=np.array([X,Y,Z]).T)

def lathe(x,y,z,profile,m='plain',c='ffffff',n=20,aspect=1.):
    q=np.array(profile);a=np.linspace(0,math.tau,n+1);r,h=q[:,0:1],q[:,1:2];co=np.cos(a);si=np.sin(a);p=np.stack([x+r*co,y+h+co*0,z+r*si*aspect],-1).reshape(-1,3)
    dr,dh=np.gradient(q,axis=0).T;no=np.stack([dh[:,None]*co,-dr[:,None]+co*0,dh[:,None]*si/aspect],-1).reshape(-1,3);no/=np.maximum(1.e-7,np.linalg.norm(no,axis=1,keepdims=True))
    u,v,t=grid(n,len(q)-1);emit(p,no,np.hstack([u,1-v]),t[:,::-1],m,c)

def ball(x,y,z,r,h=None,c=brass,m='plain',aspect=1.,n=18):
    lathe(x,y,z,[(r*math.cos(a),(h or r)*math.sin(a))for a in np.linspace(-1.57,1.57,11)],m,c,n,aspect)
def rod(x,y,z,r,h,m=grain,c=trim,n=12):lathe(x,y,z,[(.0001,0),(r,0),(r,h),(.0001,h)],m,c,n)

def block(x,z,w,d,solid=False):
    row=[lvl,round(x-w/2,4),round(z-d/2,4),round(x+w/2,4),round(z+d/2,4)];blocks.append(row)
    if solid:walls.append(row)

def target(k,p,r=.23,reach=1.8,layer=None):
    targets[k]=[list(p),r,reach,lvl if layer is None else layer]



def framed(x,y,z,w,h,a=0,pic='photo',border=.046):
    M=rot(a);X,Y,Z=M.T
    for j in [-1,1]:
        for s,t in [(w/2,0),(0,h/2)]:
            q=np.array([x,y,z])+j*(X*s+Y*t);box(*q,border if s else w+border,border if t else h,.038,grain,trim,a);q=q-j*(X*min(s,border*.52)+Y*min(t,border*.52))+Z*.018;box(*q,.008 if s else w,.008 if t else h,.009,'metal',brass,a)
    # Recessed back closes the frame from oblique and reverse inspection views.
    box(*(np.array([x,y,z])-Z*.008),w,h,.019,grain,'503c2c',a)
    plane(np.array([x,y,z])-X*w/2-Y*h/2+Z*.006,X*w,Y*h,pic,full=True)

def rug(x,y,z,w,d,a=0):
    X,Y,Z=rot(a).T;plane(np.array([x,y+.009,z])-X*w/2+Z*d/2,X*w,-Z*d,'runner' if w<1.45 else 'rug',full=True,step=.047)

def sheet(x,y,z,w=.2,h=.27,a=0,m='letter'):
    X,Y,Z=rot(a).T;plane(np.array([x,y+.004,z])-X*w/2+Z*h/2,X*w,-Z*h,m,full=True,step=.07)

def crate(x,y,z,a=0,s=1.):return prop('wooden_crate_01',x,y,z,a,s,obstacle=True)

def horizontal_boards(key):
    """Shelf pairs in the imported object's floor-relative coordinates, before scale."""
    surfaces=[]
    parts,low,high=read(key)
    for p,n,u,idx,m in parts:
        triangles=p[idx]-low
        area=np.cross(triangles[:,1]-triangles[:,0],triangles[:,2]-triangles[:,0])*.5
        flat=(np.abs(area[:,1])>.00001)&(np.linalg.norm(area[:,[0,2]],axis=1)<abs(area[:,1])*.035)
        for up in (True,False):
            ids=flat & ((area[:,1]>0)==up)
            heights=triangles[ids,:,1].mean(1);weights=abs(area[ids,1]);order=np.argsort(heights)
            for group in np.split(order,np.flatnonzero(np.diff(heights[order])>.002)+1):
                if weights[group].sum()>.042:
                    surfaces.append((float(np.average(heights[group],weights=weights[group])),up))
    return [(h,next((y-h for y,up in sorted(surfaces) if not up and y>h+.09),None))
            for h,top in sorted(surfaces) if top]

def books(x,y,z,w=.8,a=0,max_height=.29,depth=.16):
    X,Y,Z=rot(a).T;pos=0;local=random.Random(round(999*y+147*x));count=0
    while pos<w-.055:
        width=local.uniform(.029,.061);h=local.uniform(.69,1.)*min(max_height,.285)
        angle=local.choice([0,0,0,-3,-5,-17,-27]) if pos<w-.2 else 0
        if count==2 and local.random()<.62:pos+=.124
        dx=abs(math.sin(math.radians(angle)))*h
        if pos+dx+width>w:break
        p=np.array([x,y,z])+X*(-w/2+pos+(width+dx)/2)+Z*local.uniform(-.013,.012)
        axis=rot(a)@Rotation.from_euler('z',angle,degrees=True).as_matrix();u,v,_=axis.T
        p=p+Y*((h*v[1]+abs(u[1])*width)*.5+.0004)
        c=local.choice(['633633','656647','456059','594037','945839','433848','b69d76']);box(*p,width,h,depth,leather,c,step=.29,axis=axis)
        for f in [.16,.8]:box(*(p+Z*(depth*.5+.001)+v*(f-.5)*h),width*.91,.004,.004,'metal','99764c',axis=axis)
        pos+=width+dx+.004;count+=1

def books_on_floor(x,y,z,n):
    for i in range(n):
        a=random.uniform(-19,19);t=random.uniform(.025,.052);box(x,y+t/2,z,.195,t,.278,'plain','b3a685',a);c=random.choice(['513735','473e2a','333f44','813f33'])
        for side in [0,t]:box(x,y+side,z,.201,.004,.287,leather,c,a)
        box(*(np.array([x,y+t/2,z])-rot(a)[:,0]*.097),.014,t+.005,.285,leather,c,a);y+=t+.004
    return y

def surface_maps():
    # All in-world printed ephemera are drawn here, including cut-paper family portraits.
    font=lambda size:ImageFont.truetype('game/ui/LiberationSerif-Regular.ttf',size)
    def save(k,im,noise=10):
        arr=np.float32(im);arr+=R.normal(0,noise,arr.shape[:2])[:,:,None];f=Path('work')/(k+'.jpg');Image.fromarray(np.uint8(arr.clip(0,255))).save(f,quality=96);materials[k]=[str(f),None,None]
    for k in ['photo','empty','letter','notice','drawing','calendar','ghost','ticket','label']:
        im=Image.new('RGB',(512,640),'#d3c19a');d=ImageDraw.Draw(im)
        if k in ['photo','empty','ghost']:
            scene=Image.open(A/'museum/portrait_source.png');scene=ImageOps.colorize(ImageOps.grayscale(scene.crop((635,205,1555,1075))),'#2e231f','#dfd3ad').resize((460,558));im.paste(scene,(26,24));d=ImageDraw.Draw(im)
            for i,(x,b) in enumerate([(150,263),(352,262),(246,365)]):
                if k=='empty' and i==2:continue
                c=['#392a25','#746450','#413731'][i];d.ellipse((x-36,b,x+36,b+95),fill=c);d.ellipse((x-26,b+16,x+26,b+82),fill='#a49379');d.polygon([(x-24,b+76),(x-64,b+107),(x-88,581),(x+88,581),(x+65,b+105),(x+23,b+76)],c);d.polygon([(x-23,b+78),(x,b+116),(x+24,b+78)],'#cdbd94');d.line((x-33,b+40,x+34,b+44),fill='#221918',width=13)
            if k=='ghost':d.ellipse((174,187,305,355),'#161311');d.polygon([(238,250),(125,385),(89,580),(390,580),(353,363)],'#191515')
            d.text((98,588),'our   first   summer     /     1978',font=font(27),fill='#675148')
        elif k=='drawing':
            d.polygon([(90,295),(245,108),(420,294),(420,510),(90,510)],outline='#734c33',width=6);d.rectangle((184,376,279,508),outline='#67432a',width=5);d.rectangle((198,208,274,290),fill='#516274',outline='#73433a',width=5)
            for i in range(8):d.line((110+i*19,531+i*9,351-i*9,529+i*9),fill='#473841',width=4)
            d.text((70,23),'OUR  SECOND  HOUSE',fill='#723932',font=font(33));d.ellipse((228,216,250,248),'#272523')
        elif k=='calendar':
            d.rectangle((0,0,512,120),'#8d3527');d.text((44,26),'OCTOBER   1986',font=font(52),fill='white')
            for i in range(31):
                x,y=44+(i%7)*66,175+i//7*81;d.text((x,y),str(i+1),font=font(28),fill='#362e27')
                if i==5:d.ellipse((x-12,y-12,x+36,y+45),outline='#a1351a',width=6)
        else:
            title={'notice':'DEMOLITION','letter':'Dear   Robin,','label':'NO. 293','ticket':'THE   MOTH'}[k];d.text((35,38),title,font=font(54),fill='#442c20');d.line((36,112,465,112),fill='#594633',width=3)
            for j in range(16):
                x=40
                while x<407:
                    b=random.randint(23,80);y=153+j*24;d.rectangle((x,y,min(460,x+b),y+random.randrange(3,9)),fill='#675543');x+=b+11
            d.text((54,555),'   1 7     •     X     •     8 6',font=font(27),fill='#812f27')
        save(k,im)
    im=Image.new('RGB',(768,1280),'#632823');d=ImageDraw.Draw(im)
    for i in [8,24,36,71,96,108,123]:d.rectangle((i,i,767-i,1279-i),outline='#ad885c' if i%3 else '#283236',width=6)
    for x in range(0,769,48):
        for z in range(0,1281,48):
            if 123<x<645 and 123<z<1157:continue
            d.polygon([(x,z-17),(x+16,z),(x,z+17),(x-16,z)],outline='#aa855b',width=4)
    for x in range(174,622,105):
        for z in range(170,1140,105):
            for r,c in [(41,'#362f29'),(34,'#956c45'),(26,'#293a39'),(14,'#a48857'),(7,'#693a26')]:d.polygon([(x,z-r),(x+r,z),(x,z+r),(x-r,z)],c)
    for r,c in [(274,'#b58d63'),(266,'#243b39'),(236,'#71372f'),(135,'#b28a62'),(99,'#352b25'),(50,'#9f7041')]:
        d.polygon([(384+math.cos(i*math.pi/12)*r*(.8 if i%2 else 1),640+math.sin(i*math.pi/12)*r*(1.25 if i%2 else 1.6)) for i in range(24)],c)
    save('rug',im,23)