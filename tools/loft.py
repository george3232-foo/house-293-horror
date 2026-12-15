"""Interior roof and lining. Distances are in metres, measured from the upper deck."""
import math
import numpy as np
from kit import box, plane, beam, grid, emit, chunks, ceiling, wood, grain, pine, trim, paper

RIDGE=-3.13
RIDGE_Y=5.76
WEST=-8.15
DIVIDER=-6.96
KNEE=-1.34
DORMER=-2.56
NORTH=2.17/2.92
SOUTH=1.21/1.74
RETURN=1.991/1.76

def back(z):return RIDGE_Y+NORTH*(z-RIDGE)
def front(z):return RIDGE_Y-SOUTH*(z-RIDGE)
def west(x):return 5.541-RETURN*abs(x-WEST)
def valley(x):return RIDGE+(RIDGE_Y-west(x))/SOUTH

def roof_height(x,z):
    h=np.where(z<RIDGE,back(z),front(z))
    h=np.where((x<DIVIDER+.055)&(z>RIDGE),np.maximum(h,west(x)),h)
    dormer=(x>=-3.676)&(x<=-1.444)&(z>=-1.053)
    return np.where(dormer,5.578-1.026*abs(x-DORMER),h)


def trim_walls():
    """Cut wall panels, joinery and architraves a few mm into the pitched lining.

    Only faces straddling the cut require new vertices. Carry their original UVs,
    normals and tint through the edge intersections before the radiance bake.
    """
    for (key,mat),parts in chunks.items():
        if key!='level1':continue
        result=[]
        for part in parts:
            p,n,uv,t,c=part
            if p[:,1].max()<3.49:
                result.append(part);continue
            distance=roof_height(p[:,0],p[:,2])+.018-p[:,1]
            if distance.min()>=0:
                result.append(part);continue
            if distance.max()<0:continue
            inside=distance[t]>=0
            keep=inside.all(1)
            faces=t[keep].tolist();extra=[];paired={}
            for f in t[inside.any(1)&~keep]:
                poly=[]
                for i,j in zip(f,np.roll(f,-1)):
                    if distance[i]>=0:poly.append(i)
                    if (distance[i]>=0)==(distance[j]>=0):continue
                    edge=tuple(sorted((i,j)))
                    if edge not in paired:
                        alpha=distance[i]/(distance[i]-distance[j]);paired[edge]=len(p)+len(extra)
                        extra.append([a[i]+(a[j]-a[i])*alpha for a in (p,n,uv,c)])
                    poly.append(paired[edge])
                for i in range(1,len(poly)-1):faces.append([poly[0],poly[i],poly[i+1]])
            if not faces:continue
            used,indices=np.unique(np.int32(faces).ravel(),return_inverse=True)
            if extra:p,n,uv,c=(np.vstack((a,ext)).astype('f') for a,ext in zip((p,n,uv,c),zip(*extra)))
            result.append((p[used],n[used],uv[used],indices.reshape(-1,3).astype('i'),c[used]))
        parts[:]=result


def panel(x0,x1,z0,z1,height,material):
    """A ruled panel between two roof lines. Z can vary across either end."""
    u,v,faces=grid(math.ceil(abs(x1-x0)/.097),math.ceil(max(abs(z1(x)-z0(x)) for x in (x0,x1))/.108))
    x=x0+u*(x1-x0);z=z0(x)*(1.-v)+z1(x)*v
    p=np.hstack((x,height(x,z),z))
    normal=np.cross(p[1]-p[0],p[-1]-p[0]);normal/=np.linalg.norm(normal)
    if normal[1]>0:normal=-normal;faces=faces[:,::-1]
    uv=np.hstack(((x-WEST)*math.hypot(1,RETURN),-z)) if material==wood else np.hstack((x,-z*math.hypot(1,SOUTH)))
    emit(p,np.broadcast_to(normal,p.shape),uv*.5,faces,material,'947459' if material==wood else 'c5b499')


def loft():
    # The north slope is continuous. Rafter spacing leaves room for the washroom
    # mirror, both door arcs and the casing at the rear of the east bedroom.
    trim_walls()
    plane([-9.77,back(-6.05),-6.05],[9.635,0,0],[0,2.17,2.92],ceiling,'c5b499',repeat=2.,step=.126)
    north_x=(-9.62,-8.733,-7.846,-6.965,-6.028,-4.79,-4.085,-3.25,-2.528,-1.233,-.367)
    for x in north_x:
        beam((x,back(-5.123)-.038,-5.123),(x,RIDGE_Y-.038,RIDGE),.076,.094)
    # Match the hips analytically. The gable only starts where its underside
    # rises above the main pitch. The first rafter is cut into the valley timber.
    for side,end in [(-1,-9.751),(1,DIVIDER-.003)]:
        a,b=sorted((WEST,end));join=valley(end)+.021
        panel(a,b,lambda x:RIDGE,valley,lambda x,z:front(z),ceiling)
        panel(a,b,valley,lambda x:join,lambda x,z:west(x),wood)
        plane([WEST,west(WEST),join],[end-WEST,west(end)-west(WEST),0],[0,0,2.745-join],wood,'947459',repeat=2,flip=side<0)
        beam((WEST,west(WEST)-.04,valley(WEST)),(end,west(end)-.04,valley(end)),.105,.097)
        for z in np.arange(-2.315,2.728,.75):
            tip=WEST+side*min(abs(end-WEST),(west(WEST)-front(z))/RETURN)
            beam((WEST,west(WEST)-.034,z),(tip,west(tip)-.034,z),.077,.095)
    for x in [-9.62,-8.733,-7.846]:
        beam((x,RIDGE_Y-.038,RIDGE),(x,front(valley(x))-.038,valley(x)),.076,.094)
    # Continuous landing slope, with a boxed reveal into the dormer. Stop the
    # valley linings behind the header rather than extruding them over the stair.
    plane([DIVIDER,RIDGE_Y,RIDGE],[-.133-DIVIDER,0,0],[0,front(KNEE)-RIDGE_Y,KNEE-RIDGE],ceiling,'c5b499',repeat=2.,step=.123)
    for x in (-6.478,-5.59,-4.703,-3.816,-2.928,-2.041,-1.154,-.322):
        beam((x,RIDGE_Y-.038,RIDGE),(x,front(KNEE)-.038,KNEE),.076,.094)
    # Seal the unused eaves beyond the knee walls, including the narrow west return.
    for l,r in [(DIVIDER,-3.625),(-1.51,-.133)]:
        plane([l,front(KNEE),KNEE],[r-l,0,0],[0,front(-.14)-front(KNEE),-.14-KNEE],ceiling,'c5b499',repeat=2.)
    for x in [-3.604,-1.548]:
        box(x,3.713,-.834,.073,1.743,1.128,wood,pine)
        box(x,3.675,-1.38,.093,1.659,.106,grain,trim)
    box(DORMER,4.476,-1.223,2.171,.118,.414,grain,trim)
    box(DORMER,4.407,-1.385,2.214,.033,.109,grain,pine)
    # Tongue and groove, a recessed triangular end and real trimmers at the cheeks.
    for side in [-1,1]:
        edge=side*1.044;dy=-1.026*abs(edge)
        plane([DORMER,5.578,-1.037],[edge,dy,0],[0,0,.759],wood,'947459',repeat=2,flip=side<0)
        for z in (-.997,-.401):beam((DORMER,5.545,z),(DORMER+edge,5.545+dy,z),.075,.083)
    plane([-3.623,4.46,-1.027],[2.124,0,0],[0,1.123,0],paper,'b4a892',step=.096,repeat=2.)
    beam((-9.726,5.703,RIDGE),(-.187,5.703,RIDGE),.137,.121)
    beam((WEST,5.498,valley(WEST)),(WEST,5.498,2.716),.091,.10)
