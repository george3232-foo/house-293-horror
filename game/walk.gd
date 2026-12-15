extends RefCounted
## Planar swept motion on the surveyed surfaces. Coordinates are Godot metres.
const SPAWN := Vector2(4.715, 18.486)
const CAPTURE := Vector3(4.715, -1.190, 18.486)
const SPAWN_BASIS := Basis(Vector3(0.83017224, -0.00077758, -0.55750668),Vector3(0.10199223,0.98333395,0.15050310),Vector3(0.54809856,-0.18180496,0.81641632))
const LENS := 2.0 * atan(36.0*9.0/32.0/35.59) * 180.0/PI
const RADIUS := 0.215
var position := SPAWN
var velocity := Vector2.ZERO
var yaw := 0.0
var pitch := 0.0
var footing := 0.0
var stride := 0.0
var elapsed := 0.0
var activity := 0.0
var crouch := 0.0
var focus := 0.0
var eye := CAPTURE
var basis := SPAWN_BASIS
var fov := LENS
var introduction := 0.0
var free_look := false
var fix_lens := false
var steady := false
var impacts := 0
var foot_kind := ""
var grade: PackedFloat32Array
var shapes: Array[Rect2] = []
var circles: Array[Vector3] = []

func _init():
    var data='/estate/' if OS.has_feature('web') else 'res://data/'
    grade = FileAccess.get_file_as_bytes(data+"grade.bin").to_float32_array()
    assert(grade.size() == 551*801)
    # West projection and main building. Keep the veranda separate from the facade.
    block(-9.95,-6.2,-9.795,3.02)
    block(-9.95,-6.2,.05,-6.003)
    block(-.133,-6.2,.07,.10)
    block(-9.95,2.804,-6.37,3.02)
    block(-6.495,-.075,-6.37,3.02)
    block(-6.421,-.131,-3.096,.083)
    block(-2.225,-.131,.002,.083)
    block(0.41,-2.86,5.68,-2.55)
    block(-2.07,0.03,-0.115,1.04)
    for x in [-5.35,-2.65,-0.03]:
        block(x-0.092,1.511,x+0.092,1.696)
    # Deck rims and the two edges of the stair opening. The short unrailed side drops 1.1 m.
    block(-6.4,2.82,0.235,2.976)
    block(-2.13,1.694,0.165,1.748)
    block(0.129,0.0,0.176,1.762)
    block(0.594,1.84,1.235,2.548)
    block(1.278,1.884,1.745,2.25)
    block(1.20,2.54,1.71,2.86)
    block(-13.52,7.11,-5.585,7.61)
    block(-13.91,5.16,-10.11,8.13)
    circles.append(Vector3(-6.046,4.43,0.171))
    circles.append(Vector3(-2.08,12.86,0.135))
    # The bicycle leans across the verge.
    circles.append(Vector3(0.095,3.66,0.324))
    circles.append(Vector3(1.26,4.05,0.335))
    circles.append(Vector3(0.66,3.84,0.243))
    if FileAccess.file_exists(data+"trunks.json"):
        var stems = JSON.parse_string(FileAccess.get_file_as_string(data+"trunks.json"))
        for p in stems:
            circles.append(Vector3(p[0],p[1],p[2]))
    reset()

func block(x:float,z:float,x1:float,z1:float):
    shapes.append(Rect2(x,z,x1-x,z1-z))

func reset():
    upper=false
    on_steps=false
    position=SPAWN
    velocity=Vector2.ZERO
    yaw=atan2(SPAWN_BASIS.z.x,SPAWN_BASIS.z.z)
    pitch=asin(-SPAWN_BASIS.z.y)
    footing=height(position)
    eye=CAPTURE
    basis=SPAWN_BASIS
    fov=LENS
    stride=0.0
    elapsed=0.0
    crouch=0.0
    activity=0.0
    introduction=0.0
    focus=0.0
    free_look=false
    impacts=0
    foot_kind=""

func height(point:Vector2)->float:
    if flight(point) and (on_steps or point.x< -1.62 or not upper):
        return clampf(ceil((-point.x-1.45)/.27),0,16)*2.85/16.
    if interior(point):return 2.85 if upper else 0.
    if point.x>=-6.394 and point.x<=0.166 and point.y>-.011 and point.y<2.956:
        if point.x<=-2.11 or point.y<1.744:
            return .002
    if point.x>=-2.11 and point.x<0.222 and point.y>=1.735 and point.y<=2.949:
        return 0.002-(1.0+clampf(floor((point.x+2.11)/(.32857143)),0,6))*1.09/7.0
    var grid := (point+Vector2(15,12))*25.0
    var x := clampi(floori(grid.x),0,549)
    var z := clampi(floori(grid.y),0,799)
    var t := grid-Vector2(x,z)
    var i := z*551+x
    return lerpf(lerpf(grade[i],grade[i+1],t.x),lerpf(grade[i+551],grade[i+552],t.x),t.y)

func surface(point:Vector2)->String:
    if interior(point):
        if point.y< -3.72 and ((upper and point.x< -4.1 and point.x> -6.9) or (not upper and point.x> -5.9)):return 'tile'
        return 'wood'
    if point.x>=-6.394 and point.x<=.225 and point.y>=0 and point.y<2.96:
        return "step"
    var road := 7.28+.106*point.x-.065*cos(point.x*2.0)
    if point.y>road+1.2:
        return "water" if sin(2.76*point.x+point.y*1.48)+sin(3.1*point.y-.85*point.x)>0.05 else "paving"
    return "paving" if point.y>road else "grass"

var house
var upper=false
var indoor_shapes=[[],[]]
var on_steps=false
var doors=[]

func furnish(h):
    house=h
    for row in h.spec.blocks:
        var rect=Rect2(row[1],row[2],row[3]-row[1],row[4]-row[2])
        # The flight occupies this footprint on both floors. Its sides guard it throughout.
        if row[0]==0 and absf(rect.position.x+5.815)<.001:continue
        indoor_shapes[int(row[0])].append(rect)
    indoor_shapes[0].append(Rect2(-5.77,-3.595,4.32,.075))
    update_doors()

func update_doors():
    doors.clear()
    for k in house.spec.doors:
        var ends=house.ends(k)
        doors.append([ends[0],ends[1],house.spec.doors[k][0][1]])

func flight(at:Vector2)->bool:
    return at.x<=-1.45 and at.x>=-5.77 and at.y< -2.42 and at.y> -3.56

func interior(at:Vector2)->bool:
    return at.x>=-9.82 and at.x<=-.11 and at.y> -6.016 and (at.y<-.003 or (at.x< -6.48 and at.y<2.809))

func separate(p:Vector2,b:Rect2,r:float)->Vector2:
    var delta=p-p.clamp(b.position,b.end)
    var d2=delta.length_squared()
    if d2<r*r and d2>.00000001:p+=delta*(r/sqrt(d2)-1.)
    return p

func constrain(at:Vector2)->Vector2:
    var p=at.clamp(Vector2(-13.85,-8.8),Vector2(5.08,18.61))
    var narrow=(1.-smoothstep(.18,.64,absf(p.x-.406)))*(1.-smoothstep(.36,.79,absf(p.y-2.655)))
    var r=lerpf(RADIUS,.146,narrow)
    if not upper:
        for b in shapes:p=separate(p,b,r)
        for c in circles:
            var delta=p-Vector2(c.x,c.y)
            var radius=RADIUS+c.z
            if delta.length_squared()<radius*radius:p=Vector2(c.x,c.y)+delta.normalized()*radius
    var y=height(position)
    if p.y<3.3 and p.x<.25:
        for b in indoor_shapes[int(upper)]:
            if upper and (on_steps or flight(position)) and absf(b.position.x+1.4825)<.001:continue
            p=separate(p,b,.197)
        for door in doors:
            if absf(door[2]-y)>1.18:continue
            var rel=p-Geometry2D.get_closest_point_to_segment(p,door[0],door[1])
            if rel.length()<.226 and rel.length_squared()>.00000001:p+=rel.normalized()*(.226-rel.length())
        # The dining chair must leave the aisle beside the stair usable after it moves.
        if not upper:
            var chair=house.spec.objects.chair0
            p=separate(p,Rect2(chair[0]-.203,chair[2]+house.chair_offset()-.195,.406,.43),.197)
        # A sliding drawer also displaces the collision front.
        if not upper and house and house.phase.drawer>.02:
            p=separate(p,Rect2(-8.825,-5.34,1.158,.137+house.drawer_offset()),.189)
    p.y=minf(p.y,18.92+.106*p.x-.065*cos(2*p.x)-.06)
    return p
func look(change:Vector2):
    if change.length_squared()<0.000001:
        return
    free_look=true
    yaw-=change.x
    pitch=clampf(pitch-change.y,-1.5,1.48)

func advance(dt:float,axis:Vector2,brisk:bool,low:bool,zoom:bool):
    foot_kind=""
    var left := minf(dt,.12)
    var forward := Vector2(-sin(yaw),-cos(yaw))
    var right := Vector2(-forward.y,forward.x)
    var dir := (right*axis.x+forward*axis.y).limit_length()
    var desired := dir*(.86 if low else (2.15 if brisk else 1.48))
    if low or zoom or dir.length_squared()>.001:
        free_look=true
    if not free_look:
        return
    while left>0.0000001:
        var h := minf(left,1.0/120.0)
        left-=h
        elapsed+=h
        introduction=minf(introduction+h*.95,1.0)
        crouch=move_toward(crouch,float(low),h*2.45)
        focus=lerpf(focus,float(zoom),1-exp(-12*h))
        velocity=velocity.move_toward(desired,9.5*h)
        var dest := constrain(position+velocity*h)
        var foot := height(dest)
        if absf(foot-height(position))>.249:
            dest=position
            foot=height(position)
        var travelled := dest.distance_to(position)
        position=dest
        on_steps=flight(position)
        if on_steps:upper=foot>1.4
        footing=lerpf(footing,foot,1-exp(-16*h))
        var previous := floori(stride)
        stride+=travelled/lerpf(.718,.526,crouch)
        if floori(stride)>previous:
            foot_kind=surface(position)
            impacts+=1
        activity=lerpf(activity,minf(travelled/h/1.42,1.15),1-exp(-9*h))
    var blend := smoothstep(0,1,introduction)
    var gait := 0.0 if steady else activity*(1-focus*.92)
    var side := .019*sin(stride*PI)*gait
    var bob := -.017*cos(stride*TAU)*gait+.003*sin(elapsed*1.46)*(1.0-gait)*float(not steady)
    var at := position+right*side
    eye=Vector3(at.x,footing+1.60-.683*smoothstep(0,1,crouch)+bob,at.y)
    eye.y=lerpf(CAPTURE.y,eye.y,blend)
    basis=Basis.from_euler(Vector3(pitch-.0018*sin(stride*TAU)*gait,yaw,-.0035*sin(stride*PI)*gait))
    fov=lerpf(lerpf(LENS,61.0,blend if not fix_lens else 0.0),24.,focus)
