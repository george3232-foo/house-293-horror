extends Node
var air=AudioStreamPlayer.new()
var house=AudioStreamPlayer.new()
var drone=AudioStreamPlayer.new()
var streams={}
var sources=[]
var foot=[]
var muted=false
var slot=0
var last=-1
var room=0.
var rng=RandomNumberGenerator.new()
var recorded=[]
var testing=false

func _ready():
    rng.seed=19293
    var bus=AudioServer.bus_count
    AudioServer.add_bus()
    AudioServer.set_bus_name(bus,"Interior")
    var echo=AudioEffectReverb.new()
    echo.room_size=.58
    echo.damping=.69
    echo.wet=.2
    AudioServer.add_bus_effect(bus,echo)
    for i in 11:
        var a=AudioStreamPlayer3D.new()
        add_child(a)
        a.bus="Interior"
        a.max_distance=17.
        a.unit_size=1.7
        a.max_db=-2.
        sources.append(a)
    for i in 5:
        var a=AudioStreamPlayer.new()
        add_child(a)
        foot.append(a)
    for pair in [[air,"orchard"],[house,"home"],[drone,"undertow"]]:
        var a=pair[0]
        add_child(a)
        var s=sample(pair[1])
        s.loop_mode=AudioStreamWAV.LOOP_FORWARD
        s.loop_end=roundi(s.get_length()*s.mix_rate)
        a.stream=s
        a.volume_db=-49
        a.play()
    air.volume_db=-20

func sample(key):
    if not streams.has(key):streams[key]=load("res://sfx/"+key+".wav")
    return streams[key]

func hush(value):
    muted=value
    AudioServer.set_bus_mute(0,muted)

func play(key,p,db=-6.,speed=1.):
    if testing:recorded.append(key)
    var a=sources[slot%11]
    slot+=1
    a.position=p
    a.stream=sample(key)
    a.pitch_scale=speed
    a.volume_db=db
    a.play()

func step(surface,amount):
    var i=rng.randi_range(0,4)
    if i==last:i=(i+1)%5
    last=i
    var a=foot[slot%5]
    slot+=1
    a.bus="Interior" if surface in ["wood","tile"] else "Master"
    a.stream=sample(surface+str(i))
    a.volume_db=-12.4+amount*1.7
    a.pitch_scale=rng.randf_range(.93,1.06)
    a.play()

func mix_rooms(dt,inside,tension,silence):
    room=move_toward(room,float(inside),dt*1.6)
    var down=38. if silence else 0.
    air.volume_db=lerpf(air.volume_db,-19.-room*21.-down,1-exp(-5*dt))
    house.volume_db=lerpf(house.volume_db,-49.+room*27.-down,1-exp(-5*dt))
    drone.volume_db=lerpf(drone.volume_db,-37.+room*11.+tension*5.-down,1-exp(-3*dt))

func finish():
    for a in [air,house,drone]+sources+foot:
        a.stop()
        a.stream=null
    streams.clear()