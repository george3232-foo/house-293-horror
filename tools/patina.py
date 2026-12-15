"""Surface weathering, edge profiles, torn paper and small accumulated debris."""
from kit import *
from scipy.ndimage import gaussian_filter

def layers():
    def source(k):return Image.open(A/k/'Diffuse.jpg').convert('RGB')
    def field(n,unit=1024):
        return np.asarray(Image.fromarray(R.random((n,n),dtype='f')).resize((unit,unit),Image.Resampling.BICUBIC))
    def write(key,data,normal=None,arm=None):
        path='work/'+key+'.jpg';Image.fromarray(np.uint8(np.clip(data,0,255))).save(path,quality=95);materials[key]=[path,str(A/normal/'nor_gl.jpg') if normal else None,str(A/(arm or normal)/'arm.jpg') if normal else None]
    def rgb(k):return np.asarray(source(k).resize((1024,1024)),dtype=np.float32)
    def mono(k):return np.mean(rgb(k),axis=-1)
    def blend(a,b,f):return a+(b-a)*np.clip(f,0,1)[:,:,None]
    def soft(k,sat=0.7):return blend(rgb(k),mono(k)[:,:,None],np.full((1024,1024),1-sat))
    chaos=field(9)*.43+field(34)*.31+field(128)*.16+field(347)*.10
    flake=(mono('worn_plaster_wall')/255-.49)*3.6+(chaos-.5)*1.2
    wallcolor=soft('decrepit_wallpaper',.44)*[1.,1.031,1.008]
    damper=soft('worn_mossy_plasterwall',.65)*[.79,.88,.79]
    raw=soft('worn_plaster_wall',.61)*[.8,.84,.85]
    layered=blend(damper,wallcolor,flake)*(.49+chaos[:,:,None]*.83)
    write('ruin',blend(layered,raw,(.64-mono('worn_plaster_wall')/255)*7.3),'worn_plaster_wall')
    write('undercoat',blend(soft('blue_plaster_weathered',.57),raw,(.66-mono('worn_plaster_wall')/255)*6.3)*(.6+.61*chaos[:,:,None]),'worn_mossy_plasterwall')
    write('plaster',soft('worn_cracked_plaster',.41)*(.68+.52*chaos[:,:,None]),'worn_cracked_plaster')
    planks=soft('wood_cabinet_worn_long',.48)*1.53
    chip=soft('weathered_peeling_timber',.47)
    write('mill',blend(planks,chip*1.09,(chaos-.47)*2.8),'wood_cabinet_worn_long')
    write('faded',blend(soft('distressed_painted_planks',.65),chip,(field(6)-.5)*1.76)*1.02,'weathered_peeling_timber')
    write('floorboards',soft('old_wooden_floor_02',.45)*[1.45,1.41,1.42],'old_wooden_floor_02')
    write('oxidized',soft('rusty_painted_metal',.1)*[1.24,1.28,1.19],'rusty_painted_metal')
    write('grime',np.stack([chaos,mono('worn_mossy_plasterwall')/255,mono('rough_plaster_broken')/255],axis=2)*255)
    for key,f,bounds in [('orient','DP229989',(39,38,440,584)),('runner','DP331125',(49,46,428,576))]:
        img=Image.open('art/museum/'+f+'.jpg').crop(bounds).convert('RGB').resize((1024,1024));a=np.asarray(img,dtype=np.float32);arr=blend(a,a.mean(2)[:,:,None],.32+.27*chaos)*(.7+mono('dirty_carpet')[:,:,None]*.0035);write(key,arr,'dirty_carpet')
    for key in ('ruin','undercoat','mill','faded','floorboards','oxidized','plaster','runner','orient'):
        materials[key]=[a if a and Path(a).is_file() else None for a in materials[key]]
    for k in ['decrepit_wallpaper','blue_plaster_weathered','oak_wood_planks','red_oak_veneer','herringbone_parquet','grey_plaster_02','metal','glaze','rug']:
        target={'decrepit_wallpaper':'ruin','blue_plaster_weathered':'undercoat','oak_wood_planks':'faded','red_oak_veneer':'mill','herringbone_parquet':'floorboards','grey_plaster_02':'plaster','metal':'oxidized','glaze':'oxidized','rug':'orient'}[k];materials[k]=materials[target]

def drain(x,y,z):
    # Rolled sink rim, iron stain, goose neck and independent tap stems.
    lathe(x,y,z,[(.001,.01),(.226,.012),(.312,.068),(.332,.101),(.354,.113),(.375,.098),(.371,.004)],'glaze','d8dbc8',48,.64)
    rod(x,y+.018,z,.048,.006,'metal','343532',32)
    for j in [-1,1]:
        x0=x+.168*j;rod(x0,y+.089,z-.185,.029,.047,'metal',brass);rod(x0,y+.133,z-.185,.012,.043,'metal',ivory);ball(x0,y+.182,z-.185,.023,m='glaze',c='ddd9c2');box(x0,y+.182,z-.185,.087,.018,.021,'metal',brass)
    rod(x,y+.093,z-.195,.034,.042,'metal',brass);rod(x,y+.127,z-.195,.016,.132,'metal','beb195')
    s,t,f=grid(18,27);a=s*math.tau;b=t*math.pi;r=.105+.015*np.cos(a);p=np.hstack([x+.015*np.sin(a),y+.257+np.sin(b)*r,z-.091-np.cos(b)*r]);n=np.hstack([np.sin(a),np.sin(b)*np.cos(a),-np.cos(b)*np.cos(a)]);emit(p,n,np.hstack([s,t]),f,'metal','d6c4a5');rod(x,y+.232,z+.014,.021,.032,'metal','958059')

def fragment(x,y,z,r,matl=ceiling):
    a=R.uniform(0,6.28);u=np.array([math.cos(a),0,math.sin(a)]);v=np.array([-math.sin(a),0,math.cos(a)]);P=np.array([x,y,z]);n=random.randrange(4,9);t=R.uniform();p=[P+[0,.004,0]]
    for j in range(n):
        theta=math.tau*j/n;p.append(P+(u*math.cos(theta)+.68*v*math.sin(theta))*r*R.uniform(.51,1.19)+[0,R.uniform(0,.006),0])
    p=np.array(p);c=random.choice(['b39879','b4ab88','7f6851','514333','927963','69432c']);emit(p,[[0,1,0]]*len(p),p[:,[0,2]]+t,[(0,(j+1)%n+1,j+1) for j in range(n)],matl,c)

def ageing():
    level(0)
    for x,z,r,n in [(-3.78,-.425,.415,165),(-.43,-1.87,.37,139),(-5.491,-2.226,.31,165),(-6.874,-.425,.353,108),(-8.117,2.417,.62,256),(-8.872,-1.332,.26,38),(-5.325,-4.944,.544,71),(-1.743,-5.083,.29,90),(-6.876,-4.052,.322,158),(-7.52,-2.883,.471,125),(-2.72,-.287,.241,122)]:
        for j in range(n):
            a=R.uniform(0,math.tau);d=r*(R.random()**.72);u=x+math.cos(a)*d;v=z+math.sin(a)*d
            if v<-.226 or (u< -6.74 and v<2.654):fragment(u,.0031,v,R.uniform(.008,.038),random.choice([paper,ceiling,wood,'dry_decay_leaves']))
    prop('rubber_boots',-3.598,0,-.527,202,.715);prop('wooden_broom',-.384,.001,-1.507,-79,.981)
    prop('cardboard_box_01',-6.87,0,-.632,70,.853);prop('wooden_bowl_01',-4.59,.795,-.822,0,.488)
    prop('vintage_electric_kettle',-.795,.901,-5.602,-26,.98)
    prop('can_rusted',-2.739,.901,-5.697,-21,.88);prop('can_rusted',-3.945,.901,-5.42,9,.78)
    prop('dry_branches_medium_01',-8.166,.001,2.365,59,.445)
    prop('cardboard_box_01',-7.69,0,2.416,-12,.713);prop('painted_wooden_chair_02',-6.857,0,-4.091,159,.87) if (A/'painted_wooden_chair_02/model.gltf').exists() else None
    # Additional stepped profiles around the entry and raised timber returns.
    for x in [-3.172,-2.149]:
        for j in range(4):box(x+.012*j,.992,-.266+.001*j,.015,2.12,.027+.007*j,grain,'a38362')
    for j in range(5):box(-2.657,2.086+j*.013,-.253,1.043+j*.019,.011,.046+.011*j,grain,'a88362')
    # Flakes of plaster and strips of wall fabric lifting from the substrate.
    for x,z,a,w,b in [(-3.88,-.224,180,.37,2.29),(-5.987,-.219,180,.321,2.421),(-8.995,-3.542,0,.443,2.26),(-9.674,.289,90,.47,2.375),(-4.34,-3.70,180,.302,2.093),(-1.113,-5.93,0,.313,2.441),(-.23,-1.371,-90,.49,2.397),(-7.037,-3.549,0,.192,2.129)]:
        flaps(x,z,a,w,b)
    level(1)
    for x,z,r in [(-8.009,2.331,.331),(-7.52,-1.073,.296),(-8.88,-2.836,.48),(-6.514,-1.643,.242),(-4.091,-1.729,.311),(-5.61,-4.686,.23),(-1.154,-4.733,.311)]:
        for j in range(89):
            a=R.uniform(0,math.tau);d=r*R.random();fragment(x+math.cos(a)*d,2.851+(.010 if z< -4.5 and x< -4.1 else 0.),z+math.sin(a)*d,R.uniform(.01,.033),random.choice([paper,ceiling,wood]))
    prop('cardboard_box_01',-7.524,2.85,-1.046,15,.894)
    prop('can_rusted',-2.582,2.85,-4.832,-18,.781)
    for x,z,a,w,b in [(-7.021,-.98,-90,.514,4.772),(-9.653,.234,90,.571,4.718),(-8.814,2.664,180,.334,4.641),(-3.862,-1.387,180,.331,4.298)]:flaps(x,z,a,w,b)
    level(0)

def flaps(x,z,a,w,y):
    X,Y,Z=rot(a).T
    for i in range(7):
        p=np.array([x,y,z])+X*R.uniform(-w*.4,w*.4)-Y*R.uniform(0,.48)
        s,t,f=grid(6,15);h=R.uniform(.111,.56);r=R.uniform(.031,.135);curl=(R.uniform(.018,.111)*t**3.9)*(1-.45*np.cos(s*3.44));q=p+s*r*X-t*h*(.91+.09*np.cos(s*11.32))*Y+curl*Z
        no=Z+t**3*Y*.44;no/=np.linalg.norm(no,axis=1)[:,None];emit(q,no,np.hstack([s*r,t*h]),f[:,::-1],paper,random.choice(['978b72','b9aa82','aba38b']))