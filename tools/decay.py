"""Cut through finish skins, retaining the deck, studs and window apertures.
Local axes U and V are right and up on walls. Their cross product points into the room.
"""
from kit import *
import kit
from collections import Counter

rng=random.Random(48721)
counts=Counter()
failures=[]
UP=np.array([0.,1.,0.]);X=np.array([1.,0.,0.]);Z=np.array([0.,0.,1.])

def unit(v):return v/max(1.e-9,np.linalg.norm(v))

def band(points,width,normal,m,c,offset=0):
    """A tapered strip on a surface, following an irregular centreline."""
    a=np.asarray(points);along=np.gradient(a,axis=0);across=np.cross(normal,along)
    across/=np.maximum(1.e-7,np.linalg.norm(across,axis=1,keepdims=True))
    q=a+offset*normal;edge=.5*np.asarray(width).reshape(-1,1)*across
    p=np.stack((q-edge,q+edge),1).reshape(-1,3);s,t,f=grid(1,len(a)-1)
    emit(p,np.broadcast_to(normal,p.shape),np.hstack((s*.024,t*.36)),f[:,::-1],m,c)

def crack(start,direction,length,surface,width=.009,branch=True):
    p=np.asarray(start);along=unit(direction);side=np.cross(surface,along)
    path=[p];sizes=[width];dist=0
    while dist<length:
        advance=rng.uniform(.014,.068);dist+=advance
        p=p+along*advance+side*rng.uniform(-.025,.025);path.append(p)
        sizes.append(max(.00045,width*(1-dist/length)*rng.uniform(.34,1.25)))
        if branch and rng.random()<.14:
            crack(p,along+side*rng.choice([-1.45,1.45]),length*rng.uniform(.12,.37),surface,width*.41,False)
    # End hairlines at the front casing instead of continuing over open air.
    if abs(start[2]+.2105)<.001:
        end=next((j for j,p in enumerate(path) if p[0]>-3.18 or p[0]<-3.776),len(path))
        path=path[:end];sizes=sizes[:end]
    if len(path)>1:band(path,sizes,surface,'chalk','30251e',.0025)

def cut_skin(key,m,C,U,V,rx,ry,depth):
    # Retriangulate only the cut face. Interpolate the position, UV and tint at the edge.
    normal=np.cross(U,V);src=chunks[(key,m)];border=[];phase=rng.uniform(-3,3)
    def distance(p):
        d=p-C;u=d@U;v=d@V;a=np.arctan2(v/ry,u/rx)+phase
        return (abs(u/rx)**2.6+abs(v/ry)**2.6)**(1/2.6)-.95 + .14*np.sin(3*a)+.104*np.sin(7*a+1)+.081*np.sin(19*a)+.061*np.sin(u*76+v*24)*np.cos(v*69-u*9)+.035*np.sin(a*51.)
    for j,(p,n,uv,f,c) in enumerate(src):
        if len(f)<6 or n[0]@normal<.999 or abs((p[0]-C)@normal)>.00041:continue
        if np.min(abs((p-C)@U))>1.35*rx or np.min(abs((p-C)@V))>1.35*ry:continue
        d=distance(p);keep=d[f]>0;on_edge=keep.any(1)&~keep.all(1)
        if not on_edge.any():continue
        # Split long edges of wall planes before clipping, without modifying the adjoining surface.
        A=p[0];B=p[-1];w=abs((B-A)@U);h=abs((B-A)@V)
        if min(w,h)>.11 and np.max(np.linalg.norm(p[f[:,0]]-p[f[:,1]],axis=1))>.063:
            ex=(B-A)@U;ey=(B-A)@V;s,t,f=grid(math.ceil(w/.042),math.ceil(h/.042));e=uv[-1]-uv[0]
            p=A+U*(s*ex)+V*(t*ey);uv=uv[0]+np.hstack((s,t))*e
            if ex*ey<0:f=f[:,::-1]
            n=np.broadcast_to(normal,p.shape);c=np.broadcast_to(c[0],p.shape);d=distance(p);keep=d[f]>0;on_edge=keep.any(1)&~keep.all(1)
        new=[];tri=[];extra={}
        for face in f[on_edge]:
            clipped=[];rim=[]
            for a,b in zip(face,np.roll(face,-1)):
                if d[a]>0:clipped.append(a)
                if (d[a]>0)!=(d[b]>0):
                    pair=tuple(sorted((a,b)))
                    if pair not in extra:
                        extra[pair]=len(p)+len(new);q=d[a]/(d[a]-d[b])
                        new.append([t[a]+q*(t[b]-t[a]) for t in [p,n,uv,c]])
                    ix=extra[pair];clipped.append(ix);rim.append(new[ix-len(p)][0])
            border.append(rim)
            for k in range(1,len(clipped)-1):tri.append([clipped[0],clipped[k],clipped[k+1]])
        f=np.vstack((f[keep.all(1)],tri));used,index=np.unique(f.ravel(),return_inverse=True)
        p,n,uv,c=(np.vstack((a,list(ext)))[used].astype('f') for a,ext in zip((p,n,uv,c),zip(*new)))
        src[j]=(p,n,uv,np.int32(index.reshape(-1,3)),c)
    if not border:raise ValueError('Unmatched finish at '+str(C)+' in '+m)
    # Broken cross section, a projecting raw lip and recessed shadowed backing.
    edge=np.array(border);N=len(edge);a,b=edge[:,0],edge[:,1];norm=np.cross(b-a,normal);norm*=np.sign(((C-a)*norm).sum(1,keepdims=True));norm/=np.maximum(1.e-7,np.linalg.norm(norm,axis=1,keepdims=True))
    fa=np.arange(N)[:,None]*4+np.array([0,1,2,0,2,3]);fa=fa.reshape(-1,3)
    for d1,d2,color in [(0.,.008,'dbc7a4'),(.008,depth,'856445')]:
        def inset(x,d):return x-normal*d+(.005*norm if d==.008 else 0.)
        points=np.stack((inset(a,d1),inset(b,d1),inset(b,d2),inset(a,d2)),1).reshape(-1,3)
        emit(points,np.repeat(norm,4,0),np.stack((points@(U+V),points@normal),1)*2.4,fa,'chalk',color)
    plane(C-rx*1.32*U-ry*1.32*V-normal*depth,2.64*rx*U,2.64*ry*V,'blackwood','221914',step=.15,repeat=.78)
    return edge

def splint(a,b,w,n,m='blackwood',c='937155',bow=0.,split=0.,th=.011):
    """A lath or broken batten with a longitudinal split, a ragged end and a real cross section."""
    a=np.array(a);b=np.array(b);L=np.linalg.norm(b-a);direction=(b-a)/L
    across=unit(np.cross(n,direction));n=unit(np.cross(direction,across));k=7
    s,t,f=grid(k,6);rag=np.array([rng.uniform(-.72,.42) for j in range(k+1)])[:,None];end=1+np.tile(rag,(7,1))*min(.6,split/L)
    p=a+(b-a)*t*end+across*(s-.5)*w+n*(bow*t**2+.0017*np.sin(8*t+3*s))
    uv=np.hstack((t*L,s*w))*.88+rng.uniform(.0,.83)
    norm=n-2*bow*t*direction/L;norm/=np.linalg.norm(norm,axis=1)[:,None]
    emit(p,norm,uv,f[:,::-1],m,c);emit(p-n*th,-norm,uv,f,m,'785c43')
    idx=np.arange(len(p)).reshape(7,k+1)
    for row,side in [(idx[:,0],-across),(idx[:,-1],across),(idx[0],-direction),(idx[-1],direction)]:
        r=p[row];q=np.stack((r,r-th*n),1).reshape(-1,3);sf,tf,ff=grid(1,len(r)-1)
        emit(q,np.broadcast_to(side,q.shape),np.hstack((sf*th,tf*L)),ff,m,'977256')
    counts['splints']+=1

def breach(label,m,center,u,v,rx,ry,depth=.041,loose=.14,vertical=False):
    C=np.array(center);U=np.array(u);V=np.array(v);normal=np.cross(U,V)
    rim=cut_skin('level'+str(kit.lvl),m,C,U,V,rx,ry,depth)
    failures.append(dict(site=label,center=C.tolist(),diameter=[rx*2,ry*2],rim_segments=len(rim)))
    if vertical:U,V,rx,ry=V,-U,ry,rx
    for x in np.arange(-rx*.85,rx,.395):
        pos=C+x*U-(depth-.008)*normal
        splint(pos-1.23*ry*V,pos+1.24*ry*V,.051,normal,c='876745',th=.007)
    # Embed the ends in intact plaster. A few snapped ends peel toward the viewer.
    for i,y in enumerate(np.arange(-ry*1.18,ry*1.18,.061)):
        a=C+y*V-1.27*rx*U-.016*normal;b=a+2.54*rx*U+rng.uniform(-.009,.009)*V
        tone=rng.choice(['967551','b8966b','745033','bc946a','856149','96785f']);width=rng.uniform(.036,.052)
        if abs(y)<ry*.84 and rng.random()<(.72 if loose>.2 else .45):
            t=rng.uniform(.27,.54);fall=loose*rng.uniform(.14,1.12)
            splint(a,a+(b-a)*t,width,normal,c=tone,bow=fall,split=.127)
            splint(b,a+(b-a)*(t+rng.uniform(.167,.351)),width,normal,c=tone,bow=.021,split=.08)
        else:splint(a,b,width,normal,c=tone)
    for seg in rng.sample(list(rim),min(10,len(rim))):
        start=seg[0];direction=unit(start-C)+rng.uniform(-.39,.39)*U;crack(start,direction,rng.uniform(.11,.48),normal,rng.uniform(.004,.013))
    counts['breaches']+=1

def peel(P,across,normal,w,h,drop=.123,matl='skin'):
    # Top bonded to substrate, torn sides, a dog-eared curl at the free end.
    cols,rows=18,23;s,t,f=grid(cols,rows);r=rng.uniform(0,6);down=np.cross(across,normal)
    torn=np.array([rng.uniform(-.07,.026) for i in range(cols+1)])[:,None]
    end=.85+.071*np.sin(s*11+r)+.086*np.cos(21*s)+np.tile(torn,(rows+1,1))-.14*np.exp(-((s-.62)/.041)**2)
    a=t*end;lift=drop*(.8*a**2+.33*a**4+(.2+.18*np.cos(s*7+r))*t**3)+.007*np.sin(13*s+2*t)*t
    dx=(s-.5)*w*(1.-.187*a+.053*np.sin(27*t+r))+.029*a*np.sin(5*t)
    # Unsupported paper rolls toward gravity even where the attached edge follows pitched boards.
    if normal[1]<-.41:
        drape=.85*t**.59
        p=np.array(P)+across*dx+down*h*a*(1.-drape)+normal*(.002+lift*.21)-UP*h*a*drape
        p+=normal*.029*t*np.sin(s*14+4*t+r)+across*.047*t**2*np.sin(t*5+r)
    else:
        p=np.array(P)+across*dx+down*(h*a-.52*lift*t)+normal*(.0016+lift)
    dr,dc=np.gradient(p.reshape(rows+1,cols+1,3),axis=(0,1));no=np.cross(dr,dc).reshape(-1,3);no/=np.maximum(.0001,np.linalg.norm(no,axis=1)[:,None])
    mask=~(((s[:,0]<.13)&(np.sin(t[:,0]*71)>.41))|((s[:,0]>.89)&(np.cos(t[:,0]*31+r)>.37)))
    emit(p,no,np.hstack((s*w,a*h))*.92+r,f[mask[f].any(1),::-1],matl,rng.choice(['c5ab86','aaa18a','e0caa0','ad9170']))
    counts['curled_sheets']+=1

def shard(x,y,z,r,timber=False):
    # Settled lower rim, irregular broken facets and a shadow-casting edge, all above the support.
    a=rng.uniform(-3.14,3.14);u=X*math.cos(a)+Z*math.sin(a);v=np.cross(UP,u);k=rng.randrange(5,10)
    ht=min(.026,r*rng.uniform(.11,.28));p=np.array([x,y+.0007,z]);thin=rng.uniform(.14,.34) if timber else rng.uniform(.33,.91)
    ring=[];top=[]
    for i in range(k):
        s=math.tau*i/k;d=r*rng.uniform(.68,1.21);q=(math.cos(s)*u+math.sin(s)*v*thin)*d
        ring.append(p+q);top.append(p+q*rng.uniform(.82,1.03)+UP*ht*(.82+.35*math.cos(s)+.16*rng.random()))
    verts=np.array([p+UP*ht*1.25]+top+ring);norms=[UP]*(k+1)+[unit(t-p) for t in ring];faces=[]
    for i in range(k):
        l=1+i;j=1+(i+1)%k;faces.extend(((0,l,j),(l,l+k,j+k),(l,j+k,j)))
    c=rng.choice(['8b623e','745032','594433','8c7554']) if timber else rng.choice(['d6c8ac','d8ccba','bca488','756550','857968','bcb6a7','7b705f','97846f','b6aa8c'])
    emit(verts,norms,verts[:,[0,2]]*1.63+rng.random(),faces,'blackwood' if timber else 'chalk',c)
    counts['fragments']+=1

def fall(x,y,z,rx,rz,amount,largest=.174,clip=None):
    for i in range(amount):
        a=rng.uniform(0,math.tau);t=rng.random()**.66;r=.008+(largest-.008)*rng.random()**5.14*(1.-.48*t)
        u=x+math.cos(a)*rx*t;v=z+math.sin(a)*rz*t
        if clip and not clip(u,v,r):continue
        timber=rng.random()<.28
        if 0.79<y<.8 and math.hypot(u+4.59,v+.822)<.079+r:continue
        if .85<y<.88 and math.hypot(u+4.603,v+5.51)<.145+r:continue
        if .9<y<.91 and math.hypot(u+3.04,v+5.49)<.123+r:continue
        if 2.84<y<2.87 and math.hypot(u+7.621,v-.021)<.318+r:continue
        shard(u,y,v,r,timber)

def dining():
    level(0)
    breach('dining eaves',ceiling,(-4.39,2.714,-1.062),X,Z,.907,.582,loose=.315)
    # A second tear is in the narrow wall beside the jamb. The boards are still visible behind it.
    breach('entry pier',paper,(-3.51,1.705,-.2105),-X,UP,.216,.587,loose=.046)
    for start,w,l in [((-3.395,2.214,-.211),.153,.953),((-3.648,2.336,-.211),.166,.384),((-3.699,1.585,-.211),.102,.612)]:peel(start,-X,-Z,w,l)
    for p,w,l in [((-4.09,2.713,-.336),.352,.732),((-4.804,2.713,-.407),.151,.514),((-3.51,2.713,-1.22),.149,.317)]:
        peel(p,X,-UP,w,l,.46,'chalk')
    # The scraps are constrained separately to the table, the passage and the foot of the pier.
    fall(-4.49,.795,-.77,.37,.36,87,.083,lambda x,z,r:-4.96<x<-4.29-r and -.96<z<-.527-r and math.hypot(x+4.52,z+.66)>.066)
    fall(-5.448,.795,-.865,.301,.286,51,.064,lambda x,z,r:-5.79<x<-5.21 and -.966<z<-.639)
    fall(-3.968,0,-1.043,.728,.787,160,.166,lambda x,z,r:-4.39+r<x<-3.29 and z<-.238-r)
    fall(-4.76,0,-1.873,1.14,.36,113,.172,lambda x,z,r:x+r< -5.006 or x-r> -4.345)
    fall(-3.664,0,-.441,.441,.192,54,.096)
    splint((-3.422,.015,-1.191),(-4.152,.023,-1.621),.061,UP,split=.11)
    splint((-4.271,.013,-1.851),(-4.949,.014,-2.208),.052,UP,split=.19)
    rod(-5.259,.86,-.66,.036,.002,'plain','402916',29)



def web(anchor,first,second,n,scale=1.):
    """An irregular tangle between two fixed surfaces. Strands sag under gravity."""
    A=np.array(anchor);U=np.array(first);V=np.array(second);N=unit(np.cross(U,V))
    def thread(p,q,width,sag):
        t=np.linspace(0,1,10)[:,None];path=p+(q-p)*t-sag*(t-t*t)*UP
        band(path,width*(.78+.22*np.sin(t*12)),N,'fibre',rng.choice(['948f7e','a49d88','b1a791','77746a']))
        counts['web_strands']+=1
    for j in range(n):
        u=rng.uniform(.07,1.);v=(1-u*.57)*rng.uniform(.23,1.12)
        p=A+U*u;q=A+V*v;th=rng.uniform(.0007,.0027)*scale
        thread(p,q,th,rng.uniform(.02,.21)*scale)
        if j%4==0:thread(A,A+U*(u*.6)+V*(v*.4)-.023*UP,th*.72,.043)


def scraps(x,y,z,width,depth,n):
    for j in range(n):
        a=rng.uniform(-2.6,2.6);u=math.cos(a)*X+math.sin(a)*Z;v=np.cross(UP,u)
        w=rng.uniform(.088,.185);h=w*rng.uniform(.87,1.64);lift=rng.uniform(.011,.049)
        centre=np.array([x+rng.uniform(-.5,.5)*width,y+.001+j*.00054,z+rng.uniform(-.5,.5)*depth]);s,t,f=grid(7,10)
        p=centre+(s-.5)*w*u+(t-.5)*h*v+UP*(t**5*lift*(.38+.66*s)+.004*np.sin(t*8)**2)
        normal=UP-t**4*lift*5./h*v;normal/=np.linalg.norm(normal,axis=1,keepdims=True)
        keep=~((s[f].mean((1,2))<.18)&(t[f].mean((1,2))>.78)) if j%3==0 else np.ones(len(f),bool)
        emit(p,normal,np.hstack((s,1-t)),f[keep],rng.choice(['letter','skin','ticket']),rng.choice(['a89672','ddc790','99714c','978974']))
        counts['loose_papers']+=1


def ground_rooms():
    level(0)
    # Torn-off trim under the dining sill and a fallen skirting strip farther along the hall.
    splint((-4.37,.684,-.238),(-3.931,.161,-.453),.064,-Z,split=.088)
    splint((-6.066,.012,-1.996),(-5.416,.018,-2.285),.071,UP,split=.094)
    web((-3.168,2.129,-.282),(-.544,0,.0),(0,-.416,.0),23)
    web((-5.694,2.551,-.285),(-.648,0,0),(0,-.536,0),26)
    web((-6.419,2.277,-.636),(.0,0,-.582),(0,-.468,0),20)
    # A lost patch on the stair partition has dropped lime and wood onto the tread margins.
    breach('stair partition',paper,(-2.489,1.89,-3.567),X,UP,.706,.442,.076,.132)
    peel((-2.862,2.201,-3.566),X,Z,.24,1.037,.147)
    peel((-1.935,2.32,-3.566),X,Z,.373,.755,.064)
    for j in [0,1,2,3,4,5,6,9,10,14]:
        x=-1.45-(j+.5)*.27;t=(j+1)*2.85/16
        fall(x,t,-3.428,.094,.086,14,.071)
        if j in (2,3,6,14):fall(x,t,-2.586,.124,.082,8,.068)
    for j,dx in [(3,-.065),(6,.064),(7,-.067),(12,-.067)]:
        x=-1.45-(j+.5)*.27+dx;t=(j+1)*2.85/16
        splint((x,t+.115,-2.47),(x+rng.uniform(-.015,.022),t+rng.uniform(.187,.312),-2.47),.026,Z,split=.053,th=.024)
    web((-1.492,1.012,-2.507),(-.53,.345,0),(0,-.419,0),18)
    web((-3.603,2.395,-2.486),(-.47,.307,.0),(0,-.523,0),17)
    # Bay on the ground floor, under the damaged dormer. Keep the chair's runners above the rug.
    breach('west bay lining',paper,(-9.6865,1.592,-.077),-Z,UP,.487,.62,.042,.077)
    breach('ceiling beneath west sash',ceiling,(-8.66,2.714,1.962),X,Z,.761,.474,.042,.197,True)
    peel((-9.685,2.23,.359),-Z,X,.245,1.054,.194)
    peel((-9.685,2.397,-.659),-Z,X,.389,.91,.186)
    peel((-9.685,1.755,-.68),-Z,X,.239,.755,.14)
    peel((-8.63,2.713,2.537),X,-UP,.418,.868,.48,'chalk')
    web((-9.046,2.109,2.629),(.63,0,0),(0,-.52,0),26)
    web((-9.636,1.987,.724),(0,0,-.57),(0,-.461,0),27)
    fall(-8.52,.009,1.969,.68,.72,132,.146,lambda x,z,r:z<2.14)
    fall(-8.579,0,2.423,1.016,.202,49,.128)
    fall(-8.725,.009,.416,.25,.944,89,.146)
    splint((-8.624,.026,.196),(-8.477,.033,1.166),.071,UP,split=.187)
    scraps(-7.809,.009,1.655,.598,.527,8)
    # Loose papers flung onto the study carpet. The space at the drawer is still usable.
    scraps(-8.233,.009,-4.338,.29,.317,9)
    scraps(-7.259,.009,-4.711,.195,.134,5)
    scraps(-8.696,.823,-5.285,.229,.04,4)
    fall(-8.887,0,-5.478,.147,.338,47,.067)
    fall(-8.907,.824,-5.612,.051,.18,24,.037)
    fall(-7.611,.824,-5.707,.052,.082,13,.047)
    web((-8.983,2.047,-5.879),(-.469,0,0),(0,-.623,0),32)
    web((-8.958,.828,-5.833),(.357,0,.0),(.0,.44,0),17,.86)
    web((-9.187,1.59,-5.358),(0,0,.585),(0,-.472,0),16,.84)
    crack((-8.954,2.143,-5.9365),unit(-X+UP*.44),.55,Z)
    # Broken soffit above the scullery. Follow the leak across cupboard tops and the sink.
    breach('kitchen soffit',ceiling,(-2.874,2.714,-5.344),X,Z,.748,.403,.043,.233)
    peel((-3.12,2.713,-5.729),-X,-UP,.174,.636,.343,'chalk')
    peel((-1.199,2.393,-5.935),X,Z,.193,1.052,.105)
    peel((-.833,2.474,-5.935),X,Z,.292,.712,.146)
    peel((-4.593,2.298,-5.935),X,Z,.196,.524,.099)
    fall(-2.71,.901,-5.532,.321,.161,58,.082)
    fall(-1.543,.901,-5.447,.197,.102,35,.041)
    fall(-3.082,0,-5.002,.841,.297,104,.156)
    fall(-1.15,0,-5.132,.37,.174,84,.106)
    fall(-5.342,0,-5.057,.425,.314,45,.104)
    fall(-4.756,.863,-5.413,.194,.143,23,.054)
    web((-2.733,2.301,-5.558),(-.832,.0,0),(0,-.614,.0),27)
    web((-5.825,2.531,-5.907),(.55,0,0),(0,-.67,0),24)
    web((-4.266,1.704,-5.701),(-.298,0,0),(0,-.37,0),20)
    # Fallen cupboard stile, broken plates, flaked lids.
    splint((-3.323,.017,-4.785),(-2.749,.021,-4.991),.069,UP,split=.071)
    for x,z in [(-1.184,-4.858),(-1.731,-5.092),(-3.201,-4.839)]:
        for j in range(3):
            s,t,f=grid(6,3);a=(j*2.087+s*rng.uniform(.69,1.861));r=.022+t*.091
            p=np.hstack((x+(r+.014)*np.cos(a),.003+.018*t**4,z+(r+.014)*np.sin(a)))
            emit(p,np.broadcast_to(UP,p.shape),p[:,[0,2]],f,'glaze','ccbea6');counts['ceramic_shards']+=1


def upper_rooms():
    level(1);b=2.85
    breach('landing knee wall',paper,(-4.961,3.965,-1.3825),-X,UP,.454,.332,.068,.061)
    peel((-4.741,4.441,-1.384),-X,-Z,.186,.961,.119)
    peel((-5.776,4.24,-1.384),-X,-Z,.114,.668,.063)
    fall(-4.062,b,-1.798,.644,.322,82,.132)
    fall(-5.588,b,-2.032,.623,.298,59,.118)
    splint((-4.282,2.868,-1.731),(-3.885,2.879,-2.269),.045,UP,split=.063)
    web((-5.985,4.462,-1.422),(.675,0,0),(0,-.511,0),26)
    web((-6.881,4.983,-2.504),(0,0,.553),(0,-.565,0),18)
    # The rear knee wall takes water from the eaves. Successive flaps curl away at the basin.
    breach('washroom skirting above basin',paper,(-5.996,3.937,-5.0975),X,UP,.239,.385,.063,.046)
    peel((-5.838,4.435,-5.096),X,Z,.127,.731,.063)
    peel((-4.929,4.417,-5.096),X,Z,.143,.498,.12)
    peel((-4.695,4.213,-5.096),X,Z,.165,.781,.146)
    web((-5.721,4.531,-5.036),(-.384,0,0),(0,-.271,0),22,.88)
    web((-4.19,4.384,-5.039),(-.511,0,0),(0,-.59,0),24)
    fall(-5.963,b+.01,-4.919,.453,.164,71,.083)
    fall(-4.821,b+.01,-4.827,.356,.18,56,.11)
    fall(-3.403,b,-4.394,.512,.235,47,.099)
    # The old daybed lies under the rear edge of a torn pitch.
    breach('east room return',paper,(-1.37,4.018,-5.0975),X,UP,.483,.303,.064,.098)
    peel((-1.364,4.371,-5.095),X,Z,.332,.645,.16)
    peel((-.216,4.769,-4.09),Z,-X,.24,.811,.057)
    fall(-.837,b,-4.771,.453,.193,78,.093,lambda x,z,r:x>-.99)
    fall(-1.296,b+.009,-4.314,.085,.61,47,.086)
    web((-.286,4.676,-3.71),(0,0,-.61),(0,-.562,0),23)
    web((-1.928,4.257,-5.061),(.56,0,0),(0,-.632,0),23)
    # West gable. A pocket under the sloping boarding has given way beside the bed.
    pitch=np.array([1.76,-1.991,0.]);root=np.array([-8.15,5.541,-3.18]);C=root+pitch*.324+Z*3.79
    breach('west sloping lining',wood,C,unit(pitch),Z,.659,.715,.058,.295,True)
    N=np.cross(unit(pitch),Z)
    for s,t,w,h in [(.43,4.12,.346,.685),(.276,4.068,.108,.392),(.575,4.157,.176,.405)]:
        peel(root+pitch*s+Z*t,unit(pitch),N,w,h,.584,'skin')
    breach('west sash jamb',paper,(-8.919,4.096,2.6965),-X,UP,.298,.426,.042,.109)
    peel((-8.807,4.648,2.696),-X,-Z,.181,.854,.141)
    peel((-8.978,4.409,2.696),-X,-Z,.178,.873,.11)
    web((-8.56,4.702,2.607),(-.554,-.52,0),(0,-.675,0),25)
    web((-7.066,4.164,1.466),(0,.515,0),(0,0,-.625),25)
    web((-8.541,3.823,-.346),(-.373,0,0),(0,-.362,0),14,.78)
    # Debris remains beside the bed and rocker. Leave the footprints across the runner uncovered.
    fall(-7.412,b,.47,.364,.922,142,.142)
    fall(-8.769,b,1.912,.497,.526,94,.103)
    fall(-8.661,b,-.834,.315,.462,74,.124)
    fall(-7.583,b,-1.347,.276,.647,66,.112)
    fall(-8.759,b+.009,-1.761,.118,.443,54,.091)
    splint((-7.85,2.87,.938),(-7.372,2.877,1.653),.074,UP,split=.145)
    scraps(-7.502,b,.534,.245,.612,4)
    # Fragments from the damp west valley are caught on the old sheet.
    for j in range(42):
        s=rng.uniform(.138,.84);t=rng.uniform(.176,.953)
        y=b+.573+.012*math.sin(s*45+t*17)+.008*math.sin(s*18+t*43)+.009*math.cos(t*57)
        shard(-8.957+(s-.5)*.891,y-.001,.584+(t-.5)*1.378,rng.uniform(.007,.055))
    scraps(-8.974,b,-3.664,.574,.287,8)

def decay():
    materials['blackwood']=[str(A/'weathered_peeling_timber'/f) for f in ('Diffuse.jpg','nor_gl.jpg','arm.jpg')]
    materials['chalk']=[str(A/'rough_plaster_broken'/f) for f in ('Diffuse.jpg','nor_gl.jpg','arm.jpg')]
    materials['skin']=[str(A/'worn_plaster_wall'/f) for f in ('Diffuse.jpg','nor_gl.jpg','arm.jpg')]
    dining();ground_rooms();upper_rooms()
    level(0)
    Path('qa/decay.json').write_text(json.dumps(dict(counts=counts,sites=failures),indent=2))