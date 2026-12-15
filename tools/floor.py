from kit import *
from loft import loft
# The interior lining abuts the original 165 mm timber envelope. Angles rotate the wall's +Z face into the room.
def lining(x,z,a,l,r,base,h,apertures=(),m=paper,c='fdf0d7',th=.047,collide=True):
    X,Y,Z=rot(a).T;O=np.array([x,base,z]);
    def part(u,v,b,t,full=False):
        if v-u<.001 or t-b<.001:return
        center=O+X*((u+v)*.5)+Y*((b+t)*.5)
        box(*center,v-u,t-b,th,m,c,a,step=.109,repeat=2.25)
        # Continuous woodwork below each window, including a raised chair rail.
        for start,end,depth,cc in [(0,.145,.031,trim),(.145,.167,.039,pine),(.72,.766,.033,trim),(.759,.788,.043,pine),(h-.098,h-.012,.042,trim),(h-.128,h-.098,.024,pine)]:
            if base>2.8 and start>2.:continue
            if b<=start and t>=end:box(*(O+X*((u+v)*.5)+Y*((start+end)*.5)),v-u,end-start,th+2*depth,grain,cc,a,step=.23)
        if b==0 and t>=.8:
            for s in [-1,1]:
                box(*(O+X*((u+v)*.5)+Y*.425+Z*(th*.5+.007)*s),v-u,.60,.013,wood,'7d6551',a,step=.14)
                for k in np.arange(u+.07,v-.03,.36):box(*(O+X*k+Y*.43+Z*(th*.5+.021)*s),.031,.59,.021,grain,trim,a,step=.25)
        if full and collide:
            dx,_,dz=abs(X)*(v-u)+abs(Z)*th;block(center[0],center[2],dx,dz,True)
    cursor=l
    for pos,w,b,t in apertures:
        u=pos-w/2;v=pos+w/2;part(cursor,u,0,h,True);part(u,v,0,b);part(u,v,t,h);cursor=v
        for j in [u-.038,v+.038]:
            box(*(O+X*j+Y*((b+t)*.5)),.072,t-b+.084,th+.068,grain,trim,a)
            box(*(O+X*j+Y*((b+t)*.5)),.03,t-b+.12,th+.086,grain,pine,a)
        box(*(O+X*pos+Y*(t+.035)),w+.205,.087,th+.105,grain,trim,a)
        if b>.04:
            center=O+X*pos+Y*((b+t)*.5)
            box(*(O+X*pos+Y*(b-.017)+Z*.043),w+.18,.05,.218,grain,trim,a)
            windows.append([center.tolist(),X.tolist(),Z.tolist(),w,t-b]);dx,_,dz=abs(X)*w+abs(Z)*th
            if collide:block(center[0],center[2],dx,dz,True)
    part(cursor,r,0,h,True)
def swing(key,x,z,width,a,openangle,base=0,head=2.07):
    # The hinge is inset by 27 mm, so the back corner clears the architrave
    # throughout the swing. Store the same axis and true reach for collision.
    X,Y,Z=rot(a).T;O=np.array([x,base,z]);w=width-.054;hinge=O-X*w/2
    doors[key]=[list(hinge),a,w,openangle]
    stop=Z*.041*np.sign(openangle)
    for side in (-1,1):
        box(*(O+X*side*(width/2-.019)+Y*head*.5+stop),.04,head,.021,grain,trim,a)
    box(*(O+Y*(head-.012)+stop),width,.028,.021,grain,trim,a)
    begin(key,hinge)
    top=head-.019;bottom=.016
    box(*(O+Y*((top+bottom)*.5)),w,top-bottom,.047,wood,'80684a',a)
    for side in [-1,1]:
        for b,t in [(.15,.84),(1.025,top-.16)]:
            for u in [-.21,.21]:
                pos=O+Y*((b+t)/2)+X*w*u+side*Z*.026
                for sign in [-1,1]:
                    box(*(pos+sign*X*w*.157),.037,t-b,.024,grain,trim,a);box(*(pos+sign*Y*(t-b)*.5),w*.33,.035,.026,grain,trim,a)
        knob=O+Y*.94+X*(w*.38)+Z*.04*side;box(*knob,.065,.185,.032,'metal',brass,a);ball(*(knob+Z*.052*side),.039,c=brass,m='metal')
    end()

def shell():
    level(0)
    # Floor, seven centimetres of plaster and a stair opening in the upper deck.
    def slab(l,r,s,t,y,m,c):box((l+r)/2,y-.043,(s+t)/2,r-l,.086,t-s,m,c,step=.05,repeat=2.16)
    slab(-9.82,-.10,-3.63,-.11,0,parquet,'b0927a');slab(-9.82,-6.44,-.11,2.82,0,parquet,'b0927a');slab(-9.82,-5.9,-6.08,-3.63,0,wood,pine);slab(-5.9,-.10,-6.08,-3.63,0,tile,'f5dfc2')
    for l,r,s,t in [(-9.81,-.12,-6.02,-3.56),(-9.81,-.12,-2.42,-.1),(-9.81,-6.43,-.1,2.83),(-9.81,-5.77,-3.56,-2.42),(-1.45,-.12,-3.56,-2.42)]:
        slab(l,r,s,t,2.8,ceiling,'cccdc1');slab(l,r,s,t,2.85,wood,'957155')
    lining(0,-.187,180,.16,6.46,0,2.72,[(2.66,.862,0,2.055),(4.74,1.85,.956,2.02)])
    lining(0,2.728,180,6.52,9.735,0,2.72,[(8.15,1.86,.951,2)])
    lining(-6.587,0,-90,-.18,2.72,0,2.72)
    lining(-9.71,0,90,-2.73,5.964,0,2.72,[(-1.1,.68,.975,1.975),(3.2,1.62,.96,2.01)])
    lining(-.192,0,-90,-5.955,-.18,0,2.72,[(-2.55,.78,.96,2.01)])
    lining(0,-5.96,0,-9.74,-.17,0,2.72,[(-8.13,1.68,.965,2.02),(-5.1,.70,1.06,2.01),(-2.12,1.5,.96,2.01)],wall)
    lining(0,-3.62,0,-9.71,-.18,0,2.72,[(-7.54,.96,0,2.07),(-1.013,1.20,0,2.15)],paper,th=.106)
    lining(-6.46,0,90,.18,3.57,0,2.72,[(1.45,1.56,0,2.32)],paper,th=.11)
    lining(-5.9,0,90,3.67,5.96,0,2.72,[(4.45,.93,0,2.12)],damaged,th=.10)
    lining(-4.18,0,90,3.67,5.96,0,2.72,[(4.48,.82,0,2.065)],wall,th=.1)
    swing('study',-7.54,-3.62,.96,0,91);swing('pantry',-4.18,-4.48,.82,90,81,head=2.065)
    doors['front']=[[-2.239,.0,-.103],180,.842,-87]
    # Furnished reverse of the preserved six-panel leaf.
    begin('front',doors['front'][0]);box(-2.66,1.032,-.082,.835,2.01,.019,wood,'777e68')
    for h,t in [(.49,.61),(1.17,.49),(1.73,.32)]:
        for x in [-2.84,-2.48]:
            for j in [-1,1]:
                box(x+j*.135,h,-.099,.024,t,.022,grain,trim);box(x,h+j*t/2,-.099,.29,.024,.022,grain,trim)
    box(-3.017,.955,-.108,.068,.185,.028,'metal',brass);ball(-3.017,.934,-.15,.043,m='metal');end()
    # Stair flights. Wider solid skirt under each tread and an open balustrade.
    block(-3.61,-2.41,4.38,.1,True);block(-5.775,-3,.08,1.16,True)
    for i in range(16):
        x=-1.45-(i+.5)*.27;t=2.85*(i+1)/16
        box(x,t-.024,-2.99,.287,.048,1.12,wood,'866348');box(x,t-.10,-2.99,.268,.149,1.09,grain,'624431')
        box(x+.142,t-.027,-2.99,.024,.038,1.135,grain,pine)
        for j in range(2):
            dx=x+.064-.131*j
            if i*2+j in [7,12,13,14,15,25]:
                rod(dx,t,-2.47,.023,.118,grain,trim)
                if i*2+j in [7,12,25]:rod(dx,t+.81+.078*j,-2.47,.019,.12,grain,pine)
                continue
            lathe(dx,t,-2.47,[(.023,0),(.023,.16),(.019,.164),(.025,.177),(.016,.188),(.014,.366),(.025,.473),(.021,.51),(.016,.536),(.031,.584),(.027,.623),(.018,.657),(.021,.676),(.016,.688),(.019,.908+.078*j)],grain,'96795d',12)
    for x,t in [(-1.465,0),(-5.78,2.85)]:
        box(x,t+.59,-2.465,.108,1.18,.108,grain,trim);ball(x,t+1.21,-2.465,.082,m=grain,c=pine)
    beam((-1.46,1.052,-2.47),(-5.78,3.902,-2.47),.085,.073)
    # Long cheek faces entry. Panels and a horizontal picture rail underneath.
    for z in [-2.455,-3.51]:beam((-1.43,.019,z),(-5.78,2.88,z),.09,.205)
    for i in range(16):
        x=-1.45-(i+.5)*.27;h=(i+.33)*2.85/16;box(x,h*.5,-2.98,.27,h,1.05,wood,'644933');box(x-.11,h*.5,-2.432,.042,h,.055,grain,trim)
    level(1)
    block(-3.61,-2.403,4.365,.097,True);block(-3.61,-3.56,4.365,.092,True);block(-1.45,-3,.065,1.18,True)
    for x in np.arange(-5.755,-1.4,.132):rod(x,2.85,-3.55,.022,.95)
    for z in np.arange(-3.54,-2.4,.127):rod(-1.46,2.85,z,.022,.95)
    for i,x in enumerate(np.arange(-5.76,-1.42,.13)):
        rod(x,2.85,-2.42,.021,{6:.183,7:.231,18:.097,19:.133}.get(i,.97))
    for z in [-2.423,-3.551]:box(-3.61,3.82,z,4.41,.068,.087,grain,trim)
    box(-1.46,3.819,-2.98,.085,.071,1.155,grain,trim)
    # Interior partitions are trimmed to the pitches once all the openings exist.
    lining(0,2.72,180,6.58,9.735,2.85,2.81,[(8.15,.72,.868,1.828)],paper)
    lining(-9.71,0,90,-2.72,5.95,2.85,2.95,[(3.12,.75,.86,1.798)],paper)
    lining(-.19,0,-90,-5.95,-.18,2.85,2.93,[(-3.30,.74,.878,1.826)],wall)
    lining(0,-.34,180,1.49,3.65,2.85,2.72,[(2.56,.66,1.33,2.12)],wall)
    lining(-6.585,0,-90,-.35,2.72,2.85,2.42,[],paper)
    lining(-6.96,0,90,-2.72,5.98,2.85,2.94,[(3.0,.93,0,2.065)],paper,th=.102)
    swing('nursery',-6.96,-3,.93,90,91,2.85,2.065)
    # Knee walls close the low eaves. Desk, bath and boxes project under the roof.
    for l,r,z in [(-6.91,-3.65,-1.34),(-1.45,-.17,-1.34),(-9.75,-.12,-5.14)]:
        box((l+r)/2,3.69,z,r-l,1.73,.085,paper,'d2bd9b');block((l+r)/2,z,r-l,.085,True)
    block(-8.19,2.77,2.8,.12,True);block(-9.24,.58,.10,4.35);block(-7.29,.91,.1,3.79)
    lining(0,-3.726,0,-6.94,-4.14,2.85,2.61,[(-6.337,.85,0,1.87)],wall,th=.093)
    lining(-4.14,0,90,3.753,5.17,2.85,2.53,[(4.395,.834,0,1.697)],wall,th=.1)
    swing('bath',-6.337,-3.726,.85,0,83,2.85,1.87)
    lining(-2.24,0,90,3.54,5.16,2.85,2.65,[(4.1,.892,0,1.84)],paper,th=.08)
    lining(0,-2.35,0,-2.2,-.19,2.85,2.39,[],paper,th=.07)
    box(-5.53,2.855,-4.439,2.68,.01,1.299,tile2,'b4baa8');swing('bedroom',-2.24,-4.1,.892,-90,89,2.85,1.84)
    block(-3.61,-2.43,4.32,.088,True)
    for x in [-3.67,-1.45]:block(x,-.86,.094,1.05,True)
    block(-6.765,1.0,.42,3.66,True)
    block(-4.62,-.75,2.6,1.19,True)
    box(-6.775,3.64,-1.34,.341,1.69,.081,wood,pine);block(-6.775,-1.34,.341,.081,True)
    loft()
    # Moonlight reaches the room through the west sash.
    level(0)