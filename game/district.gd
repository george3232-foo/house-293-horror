extends Node3D
## All geometry comes from the evaluated scene. The player has independent collision.
const SURFACE = preload("res://stone.gdshader")
const CROWN = preload("res://crown.gdshader")
const SKY = preload("res://dusk.gdshader")
const PAGES := {
    "road":[11,17,20,25],"loam":[7,9,21,20],"gable":[4,14,20,23],"cart":[3,6,5,21],
    "seat":[2,1,18,10],"toy":[8,11,17,9],"stairs":[6,22,21,1],"east":[5,3,12,6],
    "porch":[1,22,2,18],"door":[18,1,2,19],"bike":[15,3,6,7],"debris":[11,7,6,17],
    "wood":[16,20,21,25],"tangle":[20,21,22,23],"roof":[14,5,4,12],"gate":[9,16,11,7],
    "west":[13,9,16,12],"garden":[12,24,5,14]
}
const TYPES := {"road":1,"loam":2,"wood":3,"stairs":4,"tangle":5,"west":6,"garden":6}
const FLORA := {"Grass":1,"LeafSpray":2,"Hillside":3,"Hedera":4,"Meadow":5,"Dandelion":6}
var ROOT := "/estate/" if OS.has_feature("web") else "res://data/"
const SIZE := Vector2i(1920,1152)
var surface_materials := {}
var branch_materials := {}
var templates := {}
var pages:=Texture2DArray.new()
var depths:=Texture2DArray.new()
var street:Texture2D
var street_depth:Texture2D
var detail:Dictionary={}
var uniforms:Dictionary={}
var crowns:Array=[]
var count:int=0
var sequence:int=0
var last:=Vector3(300,0,300)
var last_lens:=0.0
var area:Node3D
var world:WorldEnvironment
var materials_only:=false
var light_debug:=false
var quality:=1.0
var changes:=0
var field_points=[]
var last_field=Vector2i(-1,-1)

func read_json(file:String):
    return JSON.parse_string(FileAccess.get_file_as_string(ROOT+file+".json"))

func image(name:String,mips:bool=true)->Image:
    var im:=Image.new()
    var err:=im.load_png_from_buffer(FileAccess.get_file_as_bytes(ROOT+name+".dat"))
    assert(err==OK,name)
    if OS.has_feature('web'):DirAccess.remove_absolute(ROOT+name+'.dat')
    if name!="horizon":
        im.convert(Image.FORMAT_RGBA8)
    if mips:im.generate_mipmaps()
    return im

func as_vec(a:Array)->Vector4:
    return Vector4(a[0],a[1],a[2],a[3])

func field():
    var rig:Array=read_json("rig")
    var light:Array[Image]=[]
    var depth:Array[Image]=[]
    var cu:=PackedVector4Array()
    var cv:=PackedVector4Array()
    var cd:=PackedVector4Array()
    var center:=PackedVector4Array()
    for cam in rig:
        var i:=int(cam.id)
        assert(i==light.size())
        if i>=20:field_points.append(Vector3(cam.center[0],cam.center[1],cam.center[2]))
        var page:=image("light%02d"%i)
        light.append(page)
        var samples:=FileAccess.get_file_as_bytes(ROOT+"depth%02d.bin"%i)
        var ds:=Image.create_from_data(SIZE.x,SIZE.y,false,Image.FORMAT_RH,samples)
        depth.append(ds)
        if OS.has_feature('web'):DirAccess.remove_absolute(ROOT+'depth%02d.bin'%i)
        cu.append(as_vec(cam.uv[0]))
        cv.append(as_vec(cam.uv[1]))
        cd.append(as_vec(cam.uv[2]))
        center.append(Vector4(cam.center[0],cam.center[1],cam.center[2],cam.focal))
    street=ImageTexture.create_from_image(light[0])
    street_depth=ImageTexture.create_from_image(depth[0])
    var r=pages.create_from_images(light)
    assert(r==OK)
    light.clear()
    r=depths.create_from_images(depth)
    assert(r==OK)
    depth.clear()
    for i in range(rig.size(),26):
        cu.append(Vector4.ZERO)
        cv.append(Vector4.ZERO)
        cd.append(Vector4.ZERO)
        center.append(Vector4.ZERO)
    uniforms={"cu":cu,"cv":cv,"cd":cd,"center":center}
    for key in ["grain","paint","carton","weather","bark","horizon","floor","scree","ambient"]:
        detail[key]=ImageTexture.create_from_image(image(key))
    for key in PAGES:
        var mat :=ShaderMaterial.new()
        mat.shader=SURFACE
        for k in uniforms:mat.set_shader_parameter(k,uniforms[k])
        for k in detail:
            if k!="horizon":mat.set_shader_parameter(("duff" if k=="floor" else k),detail[k])
        mat.set_shader_parameter("type",TYPES.get(key,0))
        var ids:Vector4i
        for j in 4:
            var id:int=PAGES[key][j]
            ids[j]=id if id<rig.size() else 0
        mat.set_shader_parameter("maps",ids)
        mat.set_shader_parameter("radiance",pages)
        mat.set_shader_parameter("distance_atlas",depths)
        surface_materials[key]=mat
    for key in ["Grass","LeafSpray","Hillside","Hedera","Meadow","Dandelion","Fallen","LeafLitter"]:
        var shader:=ShaderMaterial.new()
        shader.shader=CROWN
        shader.set_shader_parameter("type",FLORA.get(key,0))
        shader.set_shader_parameter("light",street)
        shader.set_shader_parameter("depth_map",street_depth)
        for k in ["cu","cv","cd"]:shader.set_shader_parameter(k,uniforms[k][0])
        var pos:Vector4=center[0]
        shader.set_shader_parameter("origin",Vector3(pos.x,pos.y,pos.z))
        shader.set_shader_parameter('eu',cu)
        shader.set_shader_parameter('ev',cv)
        shader.set_shader_parameter('ed',cd)
        shader.set_shader_parameter('ec',center)
        shader.set_shader_parameter('near_light',pages)
        shader.set_shader_parameter('near_depth',depths)
        branch_materials[key]=shader

func setup_sky():
    var sh:=ShaderMaterial.new()
    sh.shader=SKY
    sh.set_shader_parameter("air",detail.grain)
    sh.set_shader_parameter("horizon",detail.horizon)
    var sky:=Sky.new()
    sky.sky_material=sh
    sky.radiance_size=Sky.RADIANCE_SIZE_64
    sky.process_mode=Sky.PROCESS_MODE_QUALITY
    var env:=Environment.new()
    env.background_mode=Environment.BG_SKY
    env.sky=sky
    env.ambient_light_source=Environment.AMBIENT_SOURCE_DISABLED
    env.reflected_light_source=Environment.REFLECTION_SOURCE_DISABLED
    env.tonemap_mode=Environment.TONE_MAPPER_LINEAR
    world.environment=env

func stream(name_of_file:String):
    var f:=FileAccess.open(ROOT+name_of_file+".bin",FileAccess.READ)
    for obj in read_json(name_of_file):
        var m:=ArrayMesh.new()
        var a:=[]
        a.resize(Mesh.ARRAY_MAX)
        var n:=int(obj.v)
        assert(f.get_position()==int(obj.off))
        a[Mesh.ARRAY_VERTEX]=f.get_buffer(n*12).to_vector3_array()
        a[Mesh.ARRAY_NORMAL]=f.get_buffer(n*12).to_vector3_array()
        a[Mesh.ARRAY_TEX_UV]=f.get_buffer(n*8).to_vector2_array()
        a[Mesh.ARRAY_COLOR]=f.get_buffer(n*16).to_color_array()
        a[Mesh.ARRAY_INDEX]=f.get_buffer(int(obj.t)*12).to_int32_array()
        m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,a)
        m.resource_name=obj.name
        if name_of_file!="foliage":
            m.surface_set_material(0,surface_materials[obj.group])
            var inst:=MeshInstance3D.new()
            inst.mesh=m
            inst.name=obj.name.capitalize()
            inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED if obj.group in ['gable','door','porch','stairs','seat','cart','roof','east','garden','west','bike'] else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
            area.add_child(inst)
        else:
            m.surface_set_material(0,branch_materials[obj.group])
            templates[obj.name]=m
    assert(f.get_position()==f.get_length())
    f.close()
    if OS.has_feature('web'):DirAccess.remove_absolute(ROOT+name_of_file+'.bin')

func plant(pool:String="placement"):
    var extra:=pool=="under"
    var f:=FileAccess.open(ROOT+pool+".bin",FileAccess.READ)
    for cell in read_json(pool):
        var j:=int(cell[1])
        var base:String=cell[0]
        var mm:=MultiMesh.new()
        mm.transform_format=MultiMesh.TRANSFORM_3D
        # WebGL puts instance colour and custom data in one packed attribute.
        # Populate both halves so custom floats cannot alias uninitialised colour.
        mm.use_colors=true
        mm.use_custom_data=true
        mm.mesh=templates[base+"-0"]
        mm.instance_count=j
        assert(f.get_position()==int(cell[2]))
        var records=f.get_buffer(j*64).to_float32_array()
        var packed=PackedFloat32Array()
        packed.resize(j*20)
        for index in j:
            for lane in 12:packed[index*20+lane]=records[index*16+lane]
            for lane in 4:
                packed[index*20+12+lane]=1.
                packed[index*20+16+lane]=records[index*16+12+lane]
        mm.buffer=packed
        var mi:=MultiMeshInstance3D.new()
        mi.multimesh=mm
        mi.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
        mi.name=base+"_"+str(sequence)
        sequence+=1
        mi.extra_cull_margin=.042
        area.add_child(mi)
        if not extra:count+=j
        var close:=1.85
        var far:=4.5
        if base.contains("LeafSpray") or base.contains("Hillside"):
            close=2.58
            far=6.4
        if base.contains("Hedera"):
            close=1.5
            far=3.85
        var variants=[mm.mesh,templates.get(base+"-1",mm.mesh),templates.get(base+"-2",mm.mesh)]
        if extra:
            mm.mesh=variants[2]
        elif variants[2]!=variants[0]:
            crowns.append([mm,Vector3(cell[3],cell[4],cell[5]),float(cell[6]),close,far,variants,-1])
    assert(f.get_position()==f.get_length() and count==66838)
    f.close()

func update_view(at:Vector3,fov:float,reset:bool=false):
    if not reset and last.distance_squared_to(at)<.016 and absf(last_lens-fov)<.9:return
    if field_points.size()>=2:
        var order=range(field_points.size())
        order.sort_custom(func(a,b):return at.distance_squared_to(field_points[a])<at.distance_squared_to(field_points[b]))
        var choice=Vector2i(order[0]+20,order[1]+20)
        if choice!=last_field:
            for mat in branch_materials.values():mat.set_shader_parameter('selected',choice)
            last_field=choice
    last=at
    last_lens=fov
    var zoom:=clampf(.64/tan(deg_to_rad(fov)*.5),.9,2.5)*quality
    for zone in crowns:
        var d:float=zone[1].distance_to(at)-minf(zone[2]*.68,2.8)
        var prev:int=zone[6]
        var lod:=2
        if d<zone[3]*zoom+(.33 if prev==0 and not reset else 0.):lod=0
        elif d<zone[4]*zoom+(.5 if prev==1 and not reset else 0.):lod=1
        if prev!=lod:
            zone[0].mesh=zone[5][lod]
            zone[6]=lod
            changes+=1

func splash(xz:Vector2,age:float):
    surface_materials.road.set_shader_parameter("ring",Vector4(xz.x,xz.y,age,1.))

func initialize(ground:Node3D,background:WorldEnvironment):
    area=ground
    world=background
    field()
    setup_sky()
    if not OS.has_feature("web"):occluders()
    stream("surfaces")
    stream("edge")
    stream("foliage")
    plant()
    plant("under")
    print("DISTRICT ",count," plants, ",area.get_child_count()," renderers on ",RenderingServer.get_video_adapter_name())

# These volumes sit inside the two enclosed parts of the house. They stop the renderer
# drawing distant grass through the walls and leave the entire porch outside the occluders.
func occluders():
    get_viewport().use_occlusion_culling=true
    for box in [AABB(Vector3(-9.74,-1.14,-6.),Vector3(9.57,4.44,5.81)),AABB(Vector3(-9.74,-.73,-.20),Vector3(3.16,3.91,2.94)),AABB(Vector3(-6.29,-1.3,.02),Vector3(4.12,1.19,2.81))]:
        var blocker:=OccluderInstance3D.new()
        var shape:=BoxOccluder3D.new()
        shape.size=box.size
        blocker.occluder=shape
        blocker.position=box.get_center()
        area.add_child(blocker)
