"""Two deck plans share a packed texture. R is moisture, G is deposits, B is disturbed dust."""
from kit import *

def field_maps():
    from PIL import ImageDraw, ImageFilter
    # Extent x=-10..0 and z=-6.5..3.5, continuous through trims on the same storey.
    sources=[
      [(-4.3,-.44,1.29,.65),(-3.84,-1.14,.69,.84),(-.22,-.22,.44,.89),(-5.89,-2.47,.54,.89),
       (-8.72,2.48,1.39,1.13),(-9.55,.26,.83,1.47),(-9.58,-3.915,.53,1.4),(-8.84,-5.94,.86,1.19),
       (-6.77,-5.79,.4,.53),(-5.77,-5.64,.5,.74),(-2.19,-5.76,.91,1.01),(-1.02,-5.87,.54,.67),
       (-3.28,-5.41,.79,.7),(-2.28,-3.87,.72,.69),(-.27,-2.16,.43,1.27),(-3.59,-3.59,1.22,.57)],
      [(-8.9,2.47,1.14,.93),(-7.04,2.35,.75,.94),(-9.41,.324,.84,1.44),(-9.04,-1.04,1.03,.97),
       (-7.06,-.435,.67,1.19),(-9.136,-4.69,1.12,.95),(-4.133,-1.48,1.14,.76),(-5.585,-5.01,1.35,.76),
       (-3.73,-4.87,.32,1.03),(-.393,-3.62,.95,1.084),(-1.28,-5.018,1.07,.61),(-1.792,-.51,.46,.91)]]
    n=1536;art=[];rng=np.random.default_rng(1141)
    for i,sites in enumerate(sources):
        z,x=np.mgrid[0:n,0:n].astype('f')*10/n;x-=10;z-=6.5
        def noise(grid):return np.asarray(Image.fromarray(rng.random((grid,grid),dtype='f')).resize((n,n),Image.Resampling.BICUBIC))-.5
        wet=np.zeros_like(x);dust=wet.copy();xx=x+.092*noise(23)+.05*noise(62);zz=z+.099*noise(29)+.047*noise(61)
        for a,b,w,d in sites:
            dist=((xx-a)/w)**2+((zz-b)/d)**2;wet=np.maximum(wet,1.152-.801*dist)
            dust=np.maximum(dust,np.exp(-dist*.69))
        grit=noise(67)*.23+noise(153)*.161+noise(422)*.125+noise(1536)*.102
        wet=np.clip(wet+.2*noise(21)+grit,.0,1.);dust=np.clip(.077+.66*dust+.437*noise(14)+1.39*grit,.0,1.)
        trace=Image.new('L',(n,n));pen=ImageDraw.Draw(trace)
        def print_at(x,z,angle,foot):
            c=math.cos(angle);s=math.sin(angle)
            def mark(u,v,w,d,k):
                def point(t):
                    r=u+math.cos(t)*w;q=v+math.sin(t)*d
                    return ((x+10+c*r-s*q)*n*.1,(z+6.5+c*q+s*r)*n*.1)
                pen.polygon([point(t) for t in np.arange(0,math.tau,.5)],fill=k)
            mark(0,-.059,.023,.034,210);mark(-.019*foot,-.009,.011,.05,167);mark(.001,.028,.035,.033,232)
            for j in range(5):mark((.024-j*.013)*foot,.073-.003*j,.008-j*.00078,.012-j*.001,245)
        if i:
            for j in range(6):
                sign=1 if j%2 else -1;print_at(-8.19-.021*j+.059*sign,-1.826+j*.274,sign*.107+.05,sign)
            dust=np.maximum(dust,.765*np.exp(-((x+8.25)/.405)**2-((z+1.07)/1.283)**2)+grit)
        else:
            for side in [-1,1]:
                u=-8.575+.193*side
                pen.line([((u+10)*n*.1,(z+6.5)*n*.1) for z in [1.65,2.32]],fill=163,width=6)
        wiped=np.asarray(trace.filter(ImageFilter.GaussianBlur(.72)),dtype='f')/255.
        art.append(np.uint8(np.clip(np.stack([wet,dust,wiped],2)*255,0,255)))
    Image.fromarray(np.vstack(art)).save('work/ingress.jpg',quality=97,subsampling=0)
    materials['ingress']=['work/ingress.jpg',None,None]
    # Measured mineral flakes, macro mould islands and high-frequency pitting sampled at different scales.
    def mono(k):return np.asarray(Image.open(A/k/'Diffuse.jpg').convert('L').resize((1024,1024)),dtype='f')/255
    def speckle(size):return np.asarray(Image.fromarray(rng.random((size,size),dtype='f')).resize((1024,1024),Image.Resampling.BICUBIC))-.5
    a=mono('worn_mossy_plasterwall');b=mono('rough_plaster_broken');c=mono('weathered_peeling_timber')
    dark=np.clip((a.mean()-a)*2.71+.438+.105*speckle(137),0,1)
    dots=.46+.37*speckle(130)+.41*speckle(414)+.46*speckle(1024)+.17*speckle(28)
    flake=.51+1.69*(b-b.mean())+.84*(c-c.mean())+.31*speckle(13)+.16*speckle(45)
    arr=np.uint8(np.clip(np.stack([dark,dots,flake],axis=2)*255,0,255))
    Image.fromarray(arr).save('work/erosion.jpg',quality=98,subsampling=0)
    materials['erosion']=['work/erosion.jpg',None,None]
    glass_marks()

def glass_marks():
    """Distance-independent, persistent marks on the two glass surfaces, in object coordinates."""
    N=1024
    scuff=Image.new('L',(N,N));d=ImageDraw.Draw(scuff)
    def ellipse(c,r,angle,strength):
        a=np.radians(angle);U=np.array([np.cos(a),np.sin(a)]);V=np.array([-U[1],U[0]])
        pts=[tuple(c+r[0]*np.cos(t)*U+r[1]*np.sin(t)*V) for t in np.arange(0,math.tau,.086)]
        d.polygon(pts,fill=strength)
    # The palm contacts the dust mainly at its edge and beneath the knuckles.
    ellipse([567,582],[79,92],-28,167);ellipse([603,628],[62,49],-15,205)
    ellipse([561,582],[40,50],18,103)
    for x,y,a,l in [(500,407,-18,128),(542,385,-9,149),(585,402,3,139),(625,439,12,107),(455,544,-48,97)]:
        u=np.array([-math.sin(math.radians(a)),math.cos(math.radians(a))]);p=np.array([x,y])
        ellipse(p,[15,24],a,228);ellipse(p+u*l*.345,[13,l*.19],a,179);ellipse(p+u*l*.754,[16,l*.24],a,212)
    smear=Image.new('L',(N,N));s=ImageDraw.Draw(smear);r=random.Random(387)
    for i in range(82):
        y=509+r.gauss(0,52);s.line([(232+r.gauss(0,17),y+83),(383,y+33),(486+r.gauss(0,14),y+6)],fill=r.randrange(25,132),width=r.randint(2,9))
    scratch=Image.new('L',(N,N));d=ImageDraw.Draw(scratch)
    # Individual hand-scratched letters, near the lower edge of the mirror.
    letters=[[(381,675),(342,680),(331,707),(385,735),(378,756),(321,770)],[(402,680),(473,668)],[(441,679),(432,764)],[(485,765),(521,651),(556,759)],[(504,725),(547,721)],[(562,658),(602,697),(644,649)],[(603,693),(598,746)]]
    for stroke in letters:
        for j in range(4):
            pts=[(x+r.randint(-3,3),y+r.randint(-3,3))for x,y in stroke]
            d.line(pts,fill=r.randrange(120,246),width=r.randrange(1,4))
    for i in range(8):
        x,y=r.choice([(54,167),(943,101),(13,947),(988,835)])
        for j in range(r.randint(6,22)):
            x1,y1=x+(1 if x<500 else -1)*r.randrange(7,20),y+r.randrange(-21,26)
            d.line((x,y,x1,y1),fill=143,width=2);x,y=x1,y1
    arr=np.stack([np.asarray(scuff.filter(ImageFilter.GaussianBlur(4.1))),np.asarray(smear.filter(ImageFilter.GaussianBlur(3))),np.asarray(scratch.filter(ImageFilter.GaussianBlur(.85)))],2)
    Image.fromarray(arr).save('work/marks.jpg',quality=97,subsampling=0);materials['marks']=['work/marks.jpg',None,None]