extends RefCounted
## The west-window cabinet. The lossless room bake coalesces the original glTF
## primitives by material, preserving the vertex order within each primitive.
const ORIGIN = Vector3(-9.264,0,-2.055)
const AXES = Basis(Vector3.FORWARD,Vector3.UP,Vector3.RIGHT)
const ROOM = Transform3D(AXES,ORIGIN)
const UPPER_PIN = Vector3(.645946,1.386464,.041785)
const LOWER_PIN = Vector3(-.63637,.66967,.222914)
const GLASS = preload('res://shards.gdshader')

static func hinge(pin:Vector3, turn:Basis) -> Transform3D:
    return Transform3D(turn,pin-turn*pin)

static func upper() -> Transform3D:
    return hinge(UPPER_PIN,Basis(Vector3.UP,deg_to_rad(58.)))

static func lower() -> Transform3D:
    # The bottom knuckle has pulled away. The upper screw still carries the load.
    var turn=Basis(Vector3.UP,deg_to_rad(-60.))
    turn=Basis(Vector3.BACK,deg_to_rad(-21.))*turn
    return hinge(LOWER_PIN,Basis(Vector3.RIGHT,deg_to_rad(-2.7))*turn)

static func move_leaf(arrays:Array,blocks:Array,start:int,count:int,pose:Transform3D):
    var motion=ROOM*pose*ROOM.affine_inverse()
    var points:PackedVector3Array=arrays[Mesh.ARRAY_VERTEX]
    var normals:PackedVector3Array=arrays[Mesh.ARRAY_NORMAL]
    var tangents:PackedFloat32Array=arrays[Mesh.ARRAY_TANGENT]
    var box=Rect2()
    for i in range(start,start+count):
        var p=motion*points[i]
        points[i]=p
        normals[i]=motion.basis*normals[i]
        var j=i*4
        var t=motion.basis*Vector3(tangents[j],tangents[j+1],tangents[j+2])
        tangents[j]=t.x
        tangents[j+1]=t.y
        tangents[j+2]=t.z
        var at=Vector2(p.x,p.z)
        box=Rect2(at,Vector2.ZERO) if i==start else box.expand(at)
    arrays[Mesh.ARRAY_VERTEX]=points
    arrays[Mesh.ARRAY_NORMAL]=normals
    arrays[Mesh.ARRAY_TANGENT]=tangents
    blocks.append([0,box.position.x,box.position.y,box.end.x,box.end.y])

static func fit(arrays:Array,mat:ShaderMaterial,blocks:Array):
    var count=arrays[Mesh.ARRAY_VERTEX].size()
    if count==34:
        var dirt=mat.get_shader_parameter('erosion')
        mat.shader=GLASS
        # The lens resolves the opaque scene at priority 120. Draw transparent
        # fragments immediately afterwards, with the scene depth test intact.
        mat.render_priority=121
        mat.set_shader_parameter('erosion',dirt)
        return fragments()
    mat.set_shader_parameter('almirah',true)
    if count==35426:
        # door_04 follows the body and doors 02, 01, 03. door_05 follows 04.
        move_leaf(arrays,blocks,24476,3486,upper())
        move_leaf(arrays,blocks,27962,2488,lower())
    return arrays

# Profiles are in millimetres in the plane of the beading. A cut starts at
# the first vertex. The remaining perimeter is held under the wooden rebate.
const PANE = Color(0,0,0)
const EDGE = Color(.56,0,0)
const FISSURE = Color(.33,0,0)
const TIMBER = Color(1,0,0)
const FLAT = Basis(Vector3.RIGHT,Vector3.FORWARD,Vector3.UP)

static func corner(st:SurfaceTool,frame:Transform3D,p:Vector2,d:float):
    st.set_uv(p*.001)
    st.add_vertex(frame*(Vector3(p.x,p.y,d)*.001))

static func strip(st:SurfaceTool,frame:Transform3D,a:Vector2,b:Vector2,width:float,z:float):
    var side=(b-a).orthogonal().normalized()*width*.5
    for p in [a+side,b+side,b-side,a+side,b-side,a-side]:
        corner(st,frame,p,z)

static func profile(coords:Array) -> PackedVector2Array:
    var pts=PackedVector2Array()
    for i in range(0,coords.size(),2):pts.append(Vector2(coords[i],coords[i+1]))
    return pts

static func piece(st:SurfaceTool,frame:Transform3D,coords:Array,cuts:int,depth=2.2,wood=false):
    var p=profile(coords)
    var tris=Geometry2D.triangulate_polygon(p)
    assert(tris.size()==(p.size()-2)*3)
    st.set_normal(frame.basis.z)
    st.set_color(TIMBER if wood else PANE)
    for i in tris:corner(st,frame,p[i],depth)
    var sign_dir=-1. if Geometry2D.is_polygon_clockwise(p) else 1.
    for i in p.size():
        var a=p[i]
        var b=p[(i+1)%p.size()]
        var side=(b-a).orthogonal().normalized()*sign_dir
        st.set_normal(frame.basis*Vector3(side.x,side.y,0))
        st.set_color(Color(1,.72,0) if wood else EDGE)
        for q in [a,b]:corner(st,frame,q,0.)
        for q in [b,b,a]:corner(st,frame,q,depth)
        corner(st,frame,a,0.)
        if i<cuts and not wood:
            st.set_normal(frame.basis.z)
            strip(st,frame,a,b,1.45,depth+.25)

static func crack(st:SurfaceTool,frame:Transform3D,coords:Array,width=1.15):
    var p=profile(coords)
    st.set_normal(frame.basis.z)
    st.set_color(FISSURE)
    for i in p.size()-1:
        strip(st,frame,p[i],p[i+1],width,2.64)
        width*=.91

static func fallen(st:SurfaceTool,at:Vector3,angle:float,span:float,width:float,wood=false):
    var frame=ROOM*Transform3D(Basis(Vector3.UP,deg_to_rad(angle))*FLAT,at)
    if wood:
        piece(st,frame,[0,0,span*.84,1,span,0,span*.83,width*.45,span*.94,width*.61,span*.74,width*.69,span*.89,width,span*.09,width,span*.21,width*.57],0,minf(width*.6,12.),true)
    elif angle>18:
        piece(st,frame,[0,width*.3,span*.57,0,span*.61,width*.09,span,width*.04,span*.88,width,span*.76,width*.91],6)
    elif angle<0:
        piece(st,frame,[0,width*.13,span*.36,0,span,width*.31,span*.74,width*.32,span*.71,width*.49,span*.4,width,span*.32,width*.72],7)
    else:
        piece(st,frame,[0,0,span*.51,width*.13,span,0,span*.71,width*.47,span*.76,width*.52,span*.37,width],6)

# Loose strands under the scalloped apron. Endpoints tuck into the measured
# rail and post at 34 mm depth. Cross strands hang between the long ones.
static func strand(st:SurfaceTool,frame:Transform3D,a:Vector2,b:Vector2,drop:float,width:float) -> PackedVector2Array:
    var path=PackedVector2Array([a])
    for i in range(1,9):
        var t=i/8.
        var p=a.lerp(b,t)-Vector2(0,drop*4.*t*(1.-t))
        strip(st,frame,path[-1],p,width,0.)
        path.append(p)
    return path

static func web(st:SurfaceTool,side:float,scale:float):
    var frame=ROOM*Transform3D(Basis(Vector3.RIGHT*side,Vector3.UP,Vector3.BACK),Vector3(0,0,.034))
    st.set_normal(frame.basis.z)
    st.set_color(Color(0,0,1))
    var a=strand(st,frame,Vector2(644,1140-203*scale),Vector2(640-269*scale,1164),39.*scale,1.15)
    var b=strand(st,frame,Vector2(644,1140-132*scale),Vector2(640-155*scale,1168),19.*scale,.98)
    var c=strand(st,frame,Vector2(644,1088),Vector2(548,1166),13.5,.8)
    for i in [1,2,4,5,7]:
        strand(st,frame,a[i],b[i],6.,.74)
    for i in [1,3,4,7]:
        strand(st,frame,b[i],c[i],4.,.83)
    strand(st,frame,a[2],b[4],9.,.54)
    strand(st,frame,a[6],b[4],6.,.58)
    strand(st,frame,b[6],c[3],7.,.65)
    strand(st,frame,a[3],a[3]+Vector2(14.,-66.)*scale,6.,.8)

static func fragments() -> Array:
    var st=SurfaceTool.new()
    st.begin(Mesh.PRIMITIVE_TRIANGLES)
    var fixed=ROOM*Transform3D(Basis.IDENTITY,Vector3(0,0,.04268))
    var loose=ROOM*upper()*Transform3D(Basis.IDENTITY,Vector3(0,0,.04268))
    # Cracked left light with a long missing wedge on the meeting edge.
    piece(st,fixed,[-286,1332,-348,1360,-329,1358,-389,1392,-411,1398,-470,1471,-446,1464,-431,1471,-385,1455,-340,1507,-344,1522,-286,1655,-286,1739,-365,1690,-508,1536,-588,1487,-588,1258,-286,1258],11)
    crack(st,fixed,[-470,1471,-486,1445,-492,1442,-518,1389,-559,1354,-586,1299])
    crack(st,fixed,[-470,1471,-489,1479,-501,1475,-535,1489,-580,1484])
    crack(st,fixed,[-470,1471,-444,1509,-433,1556,-411,1590,-409,1639])
    crack(st,fixed,[-444,1509,-448,1533,-473,1563],.78)
    crack(st,fixed,[-411,1398,-411,1366,-393,1310,-399,1263])
    crack(st,fixed,[-486,1445,-484,1406,-475,1392,-469,1361],.75)
    # Two disconnected pieces in the centre, with a view through to the shelves.
    piece(st,fixed,[-159,1533,-139,1560,-132,1596,-78,1663,-41,1679,-47,1690,10,1666,28,1604,35,1624,81,1657,95,1643,119,1574,117,1550,159,1509,159,1764,49,1832,-49,1832,-159,1764],13)
    piece(st,fixed,[-159,1456,-116,1418,-126,1414,-103,1373,-91,1298,-42,1338,-28,1330,3,1346,53,1458,41,1378,94,1322,133,1345,159,1408,159,1263,-159,1263],12)
    crack(st,fixed,[10,1666,-9,1693,-17,1746,-31,1758,-40,1829])
    crack(st,fixed,[-17,1746,11,1761,43,1798],.74)
    crack(st,fixed,[81,1657,128,1709,159,1721])
    crack(st,fixed,[-78,1663,-98,1690,-104,1693,-147,1757])
    crack(st,fixed,[-42,1338,-27,1302,11,1263])
    crack(st,fixed,[41,1378,35,1327,61,1284,67,1263])
    # Little remains in the frame exposed to rain.
    piece(st,loose,[286,1540,319,1663,362,1630,371,1643,453,1595,365,1690,286,1739],5)
    piece(st,loose,[286,1391,348,1276,406,1336,398,1298,438,1294,464,1326,481,1304,540,1354,588,1471,588,1258,286,1258],8)
    crack(st,loose,[540,1354,548,1310,537,1262])
    # The ledge, two internal shelves, and the parquet below. Fractured
    # glazing strips and splinters land with their flat sides on the boards.
    const LEDGE=.83346
    fallen(st,Vector3(-.56,LEDGE,.115),-14,132,43)
    fallen(st,Vector3(-.295,LEDGE,.17),23,223,17,true)
    fallen(st,Vector3(-.185,LEDGE,.192),-9,79,11,true)
    fallen(st,Vector3(-.09,LEDGE,.056),27,104,47)
    fallen(st,Vector3(.067,LEDGE,.192),17,152,81)
    fallen(st,Vector3(.268,LEDGE,.136),-21,78,37)
    fallen(st,Vector3(.335,LEDGE,.065),-8,236,21,true)
    fallen(st,Vector3(.493,LEDGE,.19),12,101,52)
    fallen(st,Vector3(-.108,1.24933,-.116),-27,134,57)
    fallen(st,Vector3(.055,1.45906,-.049),30,95,67)
    fallen(st,Vector3(.342,1.24933,-.034),42,161,43,true)
    fallen(st,Vector3(.424,1.45906,-.11),-24,144,36)
    fallen(st,Vector3(-.585,.33669,.164),24,169,32,true)
    fallen(st,Vector3(.057,0,.464),-13,297,27,true)
    fallen(st,Vector3(.32,0,.416),26,155,52)
    fallen(st,Vector3(.426,0,.554),-39,143,18,true)
    fallen(st,Vector3(.499,0,.46),31,74,31)
    fallen(st,Vector3(-.224,0,.405),-24,148,81)
    fallen(st,Vector3(-.31,0,.6),24,102,16,true)
    # Chips gather below the breaks in irregular clusters.
    var rng=RandomNumberGenerator.new()
    rng.seed=293
    for cluster in [Vector3(-.398,LEDGE,.044),Vector3(.01,LEDGE,.171),Vector3(.38,LEDGE,.185),Vector3(.564,0,.316),Vector3(.23,0,.672),Vector3(-.133,0,.31)]:
        for i in 7:
            var spot=cluster+Vector3(rng.randf_range(-.045,.045),0,rng.randf_range(-.022,.022))
            fallen(st,spot,rng.randf_range(-180,180),rng.randf_range(9,28),rng.randf_range(4,12),i%4==0)
    web(st,-1.,1.)
    web(st,1.,.63)
    return st.commit_to_arrays()
