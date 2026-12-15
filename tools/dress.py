from floor import *
from patina import *
import decay, moisture

def curtain(x,y,z,w,a=0,h=1.51):
    X,Y,Z=rot(a).T;P=np.array([x,y,z]);box(*(P+Y*(h*.5+.048)),w+.29,.032,.038,grain,trim,a)
    local=random.Random(round(183*x+71*y+15*z))
    for side in [-1,1]:
        cols=62;rows=37;s,t,f=grid(cols,rows);bad=side==(-1 if z>2. and y>3 else 1)
        # The outermost rings hold. Across a gap, the header drops under its own weight.
        phase=local.random()*5;end=local.uniform(.64,.84) if bad else local.uniform(.84,.98)
        missing=(.159 if bad else .043)*np.sin(s*math.pi)**2
        if bad:missing+=s**4*local.uniform(.12,.27)
        wave=np.sin(s*31+phase)*.037+.016*np.cos(s*43-1.)
        fray=np.tile(np.array([local.uniform(-.064,.043) for j in range(cols+1)]),(rows+1,1)).reshape(-1,1)
        ripped=np.zeros_like(s)
        for j in range(8 if bad else 4):
            cut=local.random();ripped+=local.uniform(.045,.28)*np.exp(-((s-cut)/local.uniform(.008,.042))**2)
        hem=np.maximum(.32,(end+wave+fray-ripped))*h
        v=h*.5+.018-missing-t*hem
        u=side*(w*.5+.105-w*(.284+.054*np.sin(6*t+side))*(s-.17*missing*t))+.048*t*np.sin(7*s+phase+1.5*t)
        q=.044*np.cos(s*32+t*1.3+phase)+.019*np.sin(t*9+s*5)+.077*t**3-.024*missing
        p=P+u*X+v*Y+q*Z
        dr,dc=np.gradient(p.reshape(rows+1,cols+1,3),axis=(0,1));nor=np.cross(dc,dr).reshape(-1,3)*side;nor/=np.maximum(.0000001,np.linalg.norm(nor,axis=1,keepdims=True))
        sx=s[f,0].mean(1);ty=t[f,0].mean(1);keep=np.ones(len(f),bool)
        for j in range(16 if bad else 7):
            u0,v0=local.uniform(.06,.98),local.uniform(.28,1.12)
            keep&=((sx-u0+.007*np.sin(ty*29))/local.uniform(.006,.04))**2+((ty-v0)/local.uniform(.047,.208))**2>1.
        emit(p,nor,np.hstack([s*.58,(h*.5-v)*.83]),(f if side==1 else f[:,::-1])[keep],'drape','b4a383' if bad else 'bcaf93')
def plate(x,y,z,r=.115):lathe(x,y,z,[(.001,0),(.068,.001),(r,.023),(r,.03),(.072,.014),(.001,.013)],'glaze','d6d2ba',24)
def teacup(x,y,z):lathe(x,y,z,[(.024,.0),(.047,.076),(.042,.079),(.036,.066),(.001,.061)],'glaze','ece2cc')
def drawer(x,y,z,name):
    # Writing desk with individually sliding oak drawer
    box(x,y+.79,z,1.48,.065,.66,wood,'865636');block(x,z,1.43,.64)
    for dx in [-.65,.65]:
        for dz in [-.245,.245]:
            lathe(x+dx,y,z+dz,[(.045,0),(.035,.05),(.04,.10),(.027,.21),(.06,.48),(.045,.52),(.057,.6),(.061,.76)],grain,trim)
        box(x+dx,y+.652,z,.05,.19,.56,grain,pine)
    box(x,y+.735,z,1.37,.046,.58,grain,pine)
    begin(name,(x,y+.635,z));box(x,y+.63,z+.291,1.158,.157,.056,wood,pine);box(x,y+.565,z,1.135,.026,.57,grain,trim)
    for side in [-1,1]:
        box(x+side*.558,y+.636,z,.024,.144,.559,grain,trim);ball(x+.46*side,y+.625,z+.34,.026,m='metal')
    box(x,y+.631,z-.263,1.115,.14,.022,grain,trim);sheet(x-.31,y+.575,z+.096,.202,.235,3);end();target(name,(x,y+.635,z+.32),.32,1.84)

def tape(x,y,z,name):
    begin(name,(x,y,z));box(x,y+.008,z,.163,.017,.105,'plain','272423');box(x,y+.018,z,.137,.004,.061,'plain','f2d2a5');box(x,y+.021,z-.018,.135,.002,.014,'plain','9d2416')
    for j in [-1,1]:rod(x+j*.034,y+.021,z+.007,.012,.003,'metal',black)
    end();target(name,(x,y+.03,z),.125,1.6)

def keepsake_box(x,y,z,k):
    begin(k,(x,y,z));box(x,y+.084,z,.339,.165,.244,wood,'603323');box(x,y+.17,z,.356,.03,.25,grain,trim)
    for j in [-1,1]:
        box(x+j*.119,y+.099,z,.018,.19,.256,'metal',brass);box(x,y+.086+j*.062,z+.123,.34,.009,.007,'metal',brass)
    box(x,y+.114,z+.132,.066,.057,.013,'metal','c89660');ball(x,y+.117,z+.142,.011,c=black);end();target(k,(x,y+.114,z+.08),.198)

def mess(x,z,r,count,y=0):
    for i in range(count):
        a=random.random()*math.tau;q=r*random.random();p=x+q*math.cos(a);t=z+q*math.sin(a);w=random.uniform(.014,.094);box(p,y+.0017+(i%3)*.0003,t,w,.003,w*.64,random.choice([grain,paper,ceiling]),random.choice([pine,ivory,trim]),random.randrange(179))

def kitchen():
    # Cabinets and old inset sink under the real kitchen window.
    # A warped cupboard front has come away. Keep its shelf, hinges and a dim recess visible.
    for x in [-3.71,-3.019,-2.328,-1.637,-.946]:
        open_unit=x==-3.019
        if open_unit:
            box(x,.424,-5.861,.682,.845,.068,wood,'302821')
            for dx in [-.321,.321]:box(x+dx,.422,-5.615,.045,.844,.572,wood,'5c5141')
            for y in [.082,.383,.806]:box(x,y,-5.611,.658,.041,.565,wood,'766a50')
            prop('can_rusted',x-.129,.404,-5.525,11,.693)
            prop('can_rusted',x-.251,.404,-5.611,-16,.572)
            for y in [.159,.698]:box(x-.307,y,-5.289,.056,.078,.022,'metal','724424')
            for j in range(3):plate(x-.149,.104+j*.024,-5.607,.116)
        else:box(x,.422,-5.617,.69,.844,.587,wood,'938976')
        box(x,.877,-5.618,.688,.046,.63,ceiling,'c3bba8');block(x,-5.616,.69,.606)
        for j in [-1,1]:
            if open_unit and j<0:continue
            u=x+.166*j;tilt=3.8 if open_unit else 0.
            box(u,.458,-5.299,.322,.72,.046,wood,'929b86',slope=tilt);box(u,.44,-5.271,.25,.51,.012,wood,'746d5c',slope=tilt);ball(u-j*.113,.74,-5.246,.019,m='metal')
    drain(-2.075,.902,-5.59)
    for i in range(3):plate(-1.363-.014*i,.90+i*.026,-5.58+.017*i)
    teacup(-1.07,.9,-5.45);prop('pot_enamel_01',-3.04,.901,-5.49,20);prop('wine_bottles_01',-3.55,.901,-5.79,5,.84)
    box(-3.38,1.91,-5.765,1.342,.737,.322,wood,'a79d81');
    for x in [-3.7,-3.06]:
        tilt=-4.65 if x<-3.6 else 0.
        box(x,1.91,-5.579,.62,.689,.031,wood,'939880',slope=tilt);ball(x,1.66,-5.545,.022)
    box(-2.392,.865,-3.995,.746,1.71,.58,'glaze','b5b19a');block(-2.392,-4,.76,.603)
    for y,h in [(.61,1.108),(1.446,.506)]:
        box(-2.39,y,-4.313,.74,h,.061,'glaze','b7c0ad');box(-2.183,y+.117,-4.376,.028,.243,.074,'metal','85776a')
    framed(-2.445,1.424,-4.3625,.282,.337,180,'calendar',.011);target('calendar',(-2.44,1.42,-4.41),.294,2.02)
    curtain(-2.11,1.705,-5.84,1.53,0,1.464)
    prop('wooden_bucket_01',-.556,0,-4.87,12,obstacle=True);mess(-3.1,-4.88,.46,32)
    # Narrow pantry with a tin at the window, jars and canned fruit
    top=prop('painted_wooden_table',-5.05,0,-5.529,0,[.53,.9,.46],obstacle=True);keepsake_box(-5.04,top,-5.469,'tin')
    for j in [0,2,4]:
        x=-5.528+(j//3)*.144;z=-5.688+(j%3)*.13;rod(x,top,z,.052,.128,'metal','83643c');rod(x,top+.03,z,.053,.073,'plain',ivory)
    for x in [-5.54,-4.52]:
        box(x,1.742,-5.813,.45,.029,.251,wood,pine)
        for j in ([0,2] if x< -5 else [1]):
            u=x-.137+j*.134;rod(u,1.756,-5.788,.049,.182,'glaze','8e653b');rod(u,1.938,-5.788,.052,.018,'metal',trim)
    prop('brass_pot_02',-4.603,top,-5.51,0,.781)

def study():
    drawer(-8.246,0,-5.527,'drawer');sheet(-8.212,.824,-5.439,.224,.291,12);target('letter',(-8.212,.839,-5.439),.167)
    script_top=books_on_floor(-7.788,.824,-5.482,2);sheet(-7.781,script_top,-5.481,.179,.255,-8,'letter');target('transcript',(-7.79,.956,-5.438),.184)
    books_on_floor(-8.72,.824,-5.516,3)
    tape(-8.153,.578,-5.43,'cassette')
    # A loose chair clear of the bookcase, the book piles and the extended brass pulls.
    prop('painted_wooden_chair_01',-8.801,0,-4.399,163,.953,'c5bcb0',obstacle=True)
    prop('wooden_bookshelf_worn',-9.392,0,-4.873,90,[.99,.99,.77],obstacle=True)
    rows=horizontal_boards('wooden_bookshelf_worn')
    for y,gap in rows:
        if y>.1 and gap is not None:
            books(-9.307,y*.99,-4.881,1.106,90,max_height=gap*.99-.012)
    books_on_floor(-9.346,0,-3.934,5);books_on_floor(-9.012,0,-3.939,3);mess(-7.12,-4.93,.43,19)
    for i in range(8):sheet(-6.931+random.uniform(-.233,.123),.0002+i*.0003,-5.115+random.uniform(-.069,.289),.21,.282,random.randrange(-35,30))
    prop('vintage_grandfather_clock_01',-6.489,0,-5.532,-15,.91,obstacle=True);target('tallclock',(-6.554,1.39,-5.306),.43)
    framed(-5.969,1.57,-5.391,.425,.562,-90,'empty');rug(-7.805,0,-4.56,1.02,1.412,89);curtain(-8.133,1.65,-5.837,1.72,0,1.78)

def common():
    level(0)
    # The receiver rests against the diagonal stair cheek.
    framed(-4.411,1.194,-2.356,.315,.427,0,'notice',.036);target('notice',(-4.411,1.197,-2.289),.306,1.9)
    box(-4.409,1.205,-2.398,.495,.695,.046,wood,pine)
    for x,y in [(-5.236,1.833),(-3.667,1.007)]:framed(x,y,-2.388,.367,.46,0,'photo')
    prop('vintage_grandfather_clock_01',-.638,0,-.645,-141,.945,obstacle=True);target('clock',(-.799,1.49,-.835),.335)
    stand=prop('painted_wooden_nightstand',-1.398,0,-.54,180,1.02,obstacle=True)
    prop('antique_ceramic_vase_01',-1.396,stand+.0002,-.521,0,.78,'c9bfa9')
    framed(-1.405,1.59,-.23,.59,.704,180,'drawing');target('portrait',(-1.40,1.59,-.304),.39)
    rug(-2.61,0,-1.263,1.03,1.86,-3);mess(-.631,-1.326,.361,29)
    
    # Dining table and four different place settings.
    top=prop('painted_wooden_table',-5.067,0,-.842,0,[.656,.829,.617],obstacle=True)
    for i,(x,z,a) in enumerate([(-4.697,-1.355,-4),(-5.433,-1.36,27),(-4.806,-.55,178),(-5.332,-.55,182)]):
        k='chair'+str(i);begin(k,(x,0,z));prop('dining_chair_02',x,0,z,a,.887);end()
        if i>0:block(x,z,.36,.386)
        px=[-4.697,-5.433,-4.698,-5.431][i]
        pz=-.842+(.182 if i>=2 else -.182);plate(px,top,pz);teacup(px+.174,top,pz);box(px-.145,top+.0027,pz,.012,.005,.17,'metal',brass)
    prop('wooden_bowl_01',-5.041,top,-.869,0,.848);sheet(-5.749,top,-.807,.147,.196,72,'ticket');target('setting',(-5.08,top+.09,-.9),.41,1.88)
    curtain(-4.736,1.54,-.325,1.92,180,1.792)
    # Living room and board-covered bay.
    prop('sofa_02',-9.159,0,.405,90,1.028,obstacle=True);prop('throw_pillows_01',-9.022,.419,.216,89,.686)
    prop('vintage_cabinet_01',-9.264,0,-2.055,90,[.719,.914,.778],obstacle=True)
    rug(-7.997,0,.664,1.873,2.964,-4)
    prop('vintage_wooden_drawer_01',-7.008,0,1.301,-90,[.883,.72,.607],obstacle=True)
    # The raised edge trim is 5.7 mm above the broad shelf under the television.
    top=horizontal_boards('vintage_wooden_drawer_01')[-2][0]*.72+.0003
    prop('television_02',-6.963,top,1.305,-90,1.544);target('tv',(-7.272,1.112,1.28),.422)
    books_on_floor(-7.012,top+.0027,.795,3);prop('standing_picture_frame_01',-6.982,top,1.922,13)
    prop('Rockingchair_01',-8.575,0,2.077,142,.901,obstacle=True);target('rocker',(-8.596,.695,2.071),.38)
    
    stand=prop('painted_wooden_nightstand',-9.133,0,-.906,90,.945,obstacle=True);books_on_floor(-9.128,stand+.002,-.913,4)
    table=prop('wooden_table_02',-8.635,0,-3.191,0,[.91,1,.734],obstacle=True);prop('mantel_clock_01',-8.575,table,-3.192,0,1.37);target('mantel',(-8.575,.927,-3.108),.231)
    prop('book_encyclopedia_set_01',-8.966,table,-3.158,90,.59)
    begin('portraitA');framed(-8.616,1.79,-3.548,.553,.692);end();begin('portraitB');framed(-8.616,1.79,-3.548,.553,.692,0,'ghost');end();target('family',(-8.616,1.769,-3.502),.352)
    framed(-6.783,1.589,-3.548,.298,.384,0,'empty');mess(-6.979,-2.636,.392,28);curtain(-8.169,1.467,2.59,1.838,180,2.107)
    for i in range(6):sheet(-7.211+random.uniform(-.35,.28),.001+i*.0005,-.526+random.uniform(-.3,.3),.234,.286,random.randrange(-45,55))
    target('porchbear',(-1.434,.549,.839),.292);target('roadbear',(-2.04,-1.813,12.88),.307,2.51);target('bike',(.657,-.515,3.821),.556,2.22)
    kitchen();study()

def upper():
    level(1);b=2.85
    # A former washroom converted into a passage when the west wing was sealed off.
    framed(-5.365,4.089,-5.0785,.662,.856,0,'empty',.056)
    begin('mirror');plane([-5.686,3.673,-5.047],[.642,0,0],[0,.83,0],'silver',full=True);end();target('mirror',(-5.366,4.07,-5.01),.456,1.8)
    lathe(-5.364,b+.01,-4.862,[(.224,0),(.235,.055),(.151,.151),(.101,.644),(.209,.667),(.351,.748),(.36,.836),(.332,.846),(.22,.719),(.001,.694)],'glaze','e3dcc1',30,.591);block(-5.362,-4.883,.704,.413)
    rod(-5.36,3.68,-5.017,.016,.127,'metal',brass);box(-5.36,3.804,-4.967,.033,.038,.144,'metal',brass)
    prop('rubber_duck_toy',-5.229,3.574,-4.87,36,.376);target('duck',(-5.212,3.714,-4.844),.108)
    prop('wooden_bucket_01',-4.48,b+.01,-4.901,0,.77,obstacle=True)
    # Storage by the east room.
    crate(-3.582,b,-4.837,-5);crate(-3.587,b+.337,-4.864,-5,.668);crate(-2.872,b,-4.893,0,.538)
    books_on_floor(-3.121,b,-4.482,3);mess(-3.801,-4.428,.214,11,b)
    prop('vintage_day_bed',-.66,b,-3.702,-90,[1,1,.825],obstacle=True)
    stand=prop('painted_wooden_nightstand',-1.218,b,-2.742,180,[.637,.871,.784],obstacle=True)
    prop('alarm_clock_01',-1.237,stand,-2.816,198,.796);target('alarm',(-1.237,stand+.089,-2.816),.167)
    keepsake_box(-1.219,b,-4.793,'music');block(-1.219,-4.793,.345,.253);rug(-1.681,b,-4.147,.821,.921,0)
    framed(-1.32,4.11,-2.404,.464,.563,180,'empty');curtain(-.307,4.548,-3.316,.776,-90,.917)
    # Records left behind in the dormer.
    prop('wooden_crate_01',-2.557,b,-.774,0,.875,obstacle=True);sheet(-2.54,b+.292,-.804,.175,.211,-14,'drawing');target('map',(-2.562,b+.389,-.744),.22,1.95)
    books_on_floor(-3.208,b,-.839,6);prop('carved_wooden_elephant',-3.124,b,-1.119,122,1.98)
    # The crest is only a decorative backboard. The vase belongs on the upper shelf.
    rack='painted_wooden_shelves'
    prop(rack,-5.257,b,-1.627,180,[1.68,.97,.96],obstacle=True)
    base,middle,top=[b+.97*h for h,_ in horizontal_boards(rack)]
    books(-5.26,base+.001,-1.582,.666,180,max_height=.319,depth=.145)
    books(-5.26,middle+.001,-1.563,.682,180,max_height=.217,depth=.124)
    prop('antique_ceramic_vase_01',-5.33,top+.0004,-1.562,0,.672,'bcb2a0')
    framed(-4.095,3.975,-1.4015,.483,.589,180,'drawing');framed(-6.12,3.965,-1.4015,.415,.51,180,'empty')
    # A weather-stained family portrait at the cold west window.
    prop('old_bed_frame',-8.957,b,.455,0,[.95,.957,.94],obstacle=True)
    box(-8.957,b+.52,.45,.759,.091,1.644,'drape','b5a486',step=.072)
    s,t,f=grid(29,41);px=-8.957+(s-.5)*.891;pz=.584+(t-.5)*1.378;py=b+.573+.012*np.sin(s*45+t*17)+.008*np.sin(s*18+t*43)+.009*np.cos(t*57)-np.maximum(abs(s-.5)-.389,0)**2*16
    p=np.hstack((px,py,pz));dr,dc=np.gradient(p.reshape(42,30,3),axis=(0,1));no=np.cross(dr,dc).reshape(-1,3);no/=np.linalg.norm(no,axis=1,keepdims=True);emit(p,no,np.hstack((s,t)),f[:,::-1],'drape','89998a');ball(-8.974,b+.61,-.16,.349,.097,'c5b897','drape',.586,30)
    prop('Rockingchair_01',-7.621,b,.021,-57,.745,obstacle=True);prop('carved_wooden_elephant',-7.627,b+.32,.064,13,1.45)
    rug(-8.141,b,-1.769,1.35,2.184,-4)
    top=prop('painted_wooden_nightstand',-8.477,b,2.325,180,1.097,obstacle=True);prop('standing_picture_frame_01',-8.503,top,2.322,97,1.3);target('keepsake',(-8.491,top+.151,2.276),.196,1.95)
    target('sash',(-8.014,4.192,2.639),.397,2.16);curtain(-8.147,4.173,2.56,.762,180,1.552)
    prop('wooden_stool_02',-7.615,b,1.934,13,1.469,obstacle=True);sheet(-7.614,b+.263,1.933,.129,.183,103,'drawing');target('last',(-7.625,b+.322,1.914),.198)
    prop('painted_wooden_sofa',-8.682,b,-4.629,0,.711,obstacle=True);prop('throw_pillows_01',-8.726,b+.439,-4.546,-4,.582)
    framed(-8.415,4.056,-5.0785,.418,.485,0,'photo');prop('wooden_crate_01',-7.417,b,-4.477,7,.642,obstacle=True)
    framed(-7.03,4.208,-1.42,.432,.564,-90,'drawing');books_on_floor(-7.568,b,-1.665,3)
    for j in range(8):
        x=-8.34+.182*(j%4);z=1.486+.181*(j//4);a=random.randint(-38,38);box(x,b+.046,z,.092,.092,.092,wood,random.choice([pine,'a44237','528179',ivory]),a)
    # A human-sized silhouette with shoulders, folded coat panels and separate shoes.
    begin('visitor',(0,0,0));c='14191d'
    for i in [-1,1]:
        ball(.088*i,.054,.025,.062,.06,c,'plain',2.2);rod(.088*i,.08,0,.061,.713,'plain',c);ball(.209*i,1.133,0,.074,.36,c,'plain',1.2)
    lathe(0,0,0,[(.26,.472),(.233,.724),(.177,1.063),(.219,1.426),(.13,1.49),(.087,1.5)],'plain',c,26,.707);ball(0,1.583,.006,.127,.192,c,'plain',1.17);end()
    level(0)

def build():
    surface_maps();shell();common();upper();ageing();layers();decay.decay();moisture.field_maps()
    im=Image.open(A/'decrepit_wallpaper/Diffuse.jpg').convert('L').resize((1024,1024));im=ImageOps.colorize(im,'#625e5c','#f2e4d8');d=ImageDraw.Draw(im,'RGBA')
    for x in range(0,1024,64):
        for y in range(0,1024,64):
            d.polygon([(x+32,y),(x+64,y+32),(x+32,y+64),(x,y+32)],outline=(57,43,23,87),width=2);d.ellipse([x+26,y+26,x+38,y+38],(56,52,44,111))
    im.save('work/drape.jpg',quality=96);materials['drape']=['work/drape.jpg',str(A/'decrepit_wallpaper/nor_gl.jpg'),None]