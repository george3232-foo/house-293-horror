extends Node3D
const shader=preload('res://bounce.gdshader')
const Almirah=preload('res://almirah.gd')
var data='/estate/' if OS.has_feature('web') else 'res://data/'
var spec:Dictionary
var nodes={}
var materials={}
var television:ShaderMaterial
var textures={}
var leaf
var bear
var panes=[]
var mirror:SubViewport
var reflected:Camera3D
var flashlight=SpotLight3D.new()
var av:Camera3D
var torch=false
var flicker=0.
var clock=0.
var phase={}
var target={}
var dust=GPUParticles3D.new()
var chair_move=0.
var guest_time=0.
var indoor=false
var fake
var door_mesh
var door_mat
var entry_mat
var blockers=[]

func v3(a):return Vector3(a[0],a[1],a[2])
func texture_for(file):
    if textures.has(file):return textures[file]
    var im=Image.new()
    var err=im.load_jpg_from_buffer(FileAccess.get_file_as_bytes(data+file+'.dat'))
    if err!=OK:push_error('Texture '+file)
    if OS.has_feature('web'):DirAccess.remove_absolute(data+file+'.dat')
    im.generate_mipmaps()
    var tex=ImageTexture.create_from_image(im)
    textures[file]=tex
    return tex

func material(key):
    if materials.has(key):return materials[key]
    var mat=ShaderMaterial.new()
    mat.shader=shader
    var maps=spec.mat[key]
    mat.set_shader_parameter('patina',texture_for(spec.mat.grime[0]))
    mat.set_shader_parameter('marks',texture_for(spec.mat.marks[0]))
    mat.set_shader_parameter('furnishing',key.begins_with('ph_vintage_wooden') or key.begins_with('ph_painted_wooden') or key.begins_with('ph_vintage_cabinet') or key.begins_with('ph_dining_chair') or key.begins_with('ph_old_bed'))
    mat.set_shader_parameter('ingress',texture_for(spec.mat.ingress[0]))
    mat.set_shader_parameter('erosion',texture_for(spec.mat.erosion[0]))
    mat.set_shader_parameter('textiles',key=='drape' or key.begins_with('ph_vintage_day') or key.begins_with('ph_throw_pillows') or key.begins_with('ph_sofa_'))
    mat.set_shader_parameter('evidence',key in ['calendar','notice','letter','drawing','photo','empty','ghost','ticket','label'] or key.begins_with('ph_rubber_duck'))
    mat.set_shader_parameter('relic',key.begins_with('ph_television') or key.begins_with('ph_rubber_boots'))
    mat.set_shader_parameter('joinery',key in ['oak_wood_planks','red_oak_veneer'])
    mat.set_shader_parameter('plaster',key in ['grey_plaster_02','blue_plaster_weathered','decrepit_wallpaper','damaged_plaster'])
    mat.set_shader_parameter('flooring',key in ['herringbone_parquet','dirty_tiles','rug','runner'])
    mat.set_shader_parameter('enamel',key=='glaze')
    for j in 3:
        if maps[j]!='':mat.set_shader_parameter(['paint','slope','arm'][j],texture_for(maps[j]))
    mat.set_shader_parameter('mapped',maps[2]!='')
    mat.set_shader_parameter('polished',key in ['metal','glaze'])
    mat.set_shader_parameter('kind',{'silver':3}.get(key,0))
    if key.begins_with('ph_television'):
        mat.set_shader_parameter('kind',6)
        television=mat
    materials[key]=mat
    return mat

func initialize(grounds,camera):
    av=camera
    spec=JSON.parse_string(FileAccess.get_file_as_string(data+'inside.json'))
    for k in spec.objects.keys()+['level0','level1']:
        var obj=Node3D.new()
        add_child(obj)
        obj.name=k
        obj.position=v3(spec.objects.get(k,[0,0,0]))
        nodes[k]=obj
    var f=FileAccess.open(data+'inside.bin',FileAccess.READ)
    for row in spec.geo:
        var key=row[0]
        var mat=material(row[1])
        var n=int(row[2])
        var tri=int(row[3])
        var arrays=[]
        arrays.resize(Mesh.ARRAY_MAX)
        assert(f.get_position()==int(row[4]))
        arrays[Mesh.ARRAY_VERTEX]=f.get_buffer(n*12).to_vector3_array()
        arrays[Mesh.ARRAY_NORMAL]=f.get_buffer(n*12).to_vector3_array()
        arrays[Mesh.ARRAY_TEX_UV]=f.get_buffer(n*8).to_vector2_array()
        arrays[Mesh.ARRAY_TANGENT]=f.get_buffer(n*16).to_float32_array()
        arrays[Mesh.ARRAY_COLOR]=f.get_buffer(n*16).to_color_array()
        arrays[Mesh.ARRAY_CUSTOM0]=f.get_buffer(n*16).to_float32_array()
        arrays[Mesh.ARRAY_INDEX]=f.get_buffer(tri*12).to_int32_array()
        if row[1].begins_with('ph_vintage_cabinet_01_'):
            arrays=Almirah.fit(arrays,mat,spec.blocks)
        var m=ArrayMesh.new()
        m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES,arrays,[],{},Mesh.ARRAY_CUSTOM_RGBA_FLOAT << Mesh.ARRAY_FORMAT_CUSTOM0_SHIFT)
        if spec.objects.has(key) and nodes[key].position!=Vector3.ZERO:
            # Shared room materials must keep their own rest frame. The duplicate
            # is retained by both this mesh and its inspectable counterpart.
            mat=mat.duplicate()
            mat.set_shader_parameter('rest_origin',nodes[key].position)
        if key=='front':
            mat.set_shader_parameter('inner_door',true)
        if key=='visitor':
            mat=mat.duplicate()
            mat.set_shader_parameter('kind',4)
        m.surface_set_material(0,mat)
        var inst=MeshInstance3D.new()
        inst.mesh=m
        nodes[key].add_child(inst)
        inst.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED
        if key=='mirror':inst.layers=2
    f.close()
    if OS.has_feature('web'):DirAccess.remove_absolute(data+'inside.bin')
    for k in spec.doors:
        phase[k]=0.
        target[k]=0.
    phase.drawer=0.
    target.drawer=0.
    nodes.portraitB.hide()
    nodes.visitor.hide()
    fake=nodes.visitor.duplicate()
    add_child(fake)
    for mesh in fake.get_children():mesh.layers=4
    av.set_cull_mask_value(3,false)
    for obj in grounds.area.get_children():
        if obj is OccluderInstance3D:blockers.append(obj)
        if obj.name.to_lower().begins_with('pane'):panes.append(obj)
        if obj.name=='Frontleaf':
            leaf=obj
            leaf.reparent(nodes.front)
            door_mesh=leaf.mesh
            door_mat=door_mesh.surface_get_material(0)
            entry_mat=material('oak_wood_planks').duplicate()
            entry_mat.set_shader_parameter('kind',5)
        if obj.name=='Teddy':bear=obj
    assert(leaf and bear and panes.size()==6)
    flashlight.light_color=Color('fff9ef')
    flashlight.spot_range=16.
    flashlight.spot_angle_attenuation=.75
    flashlight.light_energy=9.4
    flashlight.spot_attenuation=1.06
    flashlight.shadow_enabled=true
    flashlight.shadow_bias=.036
    flashlight.shadow_normal_bias=.38
    flashlight.shadow_blur=1.48
    flashlight.light_specular=.32
    add_child(flashlight)
    flashlight.hide()
    mirror=SubViewport.new()
    mirror.size=Vector2i(448,576)
    mirror.positional_shadow_atlas_16_bits=get_viewport().positional_shadow_atlas_16_bits
    mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
    add_child(mirror)
    mirror.world_3d=get_viewport().world_3d
    reflected=Camera3D.new()
    mirror.add_child(reflected)
    reflected.current=true
    reflected.cull_mask=5
    reflected.keep_aspect=Camera3D.KEEP_HEIGHT
    materials.silver.set_shader_parameter('reflection',mirror.get_texture())
    if not OS.has_feature("web"):wall_occlusion()
    make_dust()
    make_optics(grounds)
    sync()

func make_dust():
    var quad=QuadMesh.new()
    quad.size=Vector2(.0022,.0022)
    var m=StandardMaterial3D.new()
    m.shading_mode=BaseMaterial3D.SHADING_MODE_UNSHADED
    m.billboard_mode=BaseMaterial3D.BILLBOARD_ENABLED
    m.transparency=BaseMaterial3D.TRANSPARENCY_ALPHA
    m.albedo_color=Color(.71,.71,.66,.135)
    quad.material=m
    dust.draw_pass_1=quad
    dust.amount=77
    dust.lifetime=8.
    dust.preprocess=6.
    dust.visibility_aabb=AABB(Vector3(-3,-3,-3),Vector3(6,6,6))
    dust.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    var part=ParticleProcessMaterial.new()
    part.emission_shape=ParticleProcessMaterial.EMISSION_SHAPE_BOX
    part.emission_box_extents=Vector3(2,1.45,2)
    part.gravity=Vector3(.002,-.012,.004)
    part.initial_velocity_min=.012
    part.initial_velocity_max=.048
    part.scale_min=.35
    part.scale_max=1.38
    dust.process_material=part
    add_child(dust)

func sync():
    for k in spec.doors:
        var d=spec.doors[k]
        nodes[k].rotation.y=deg_to_rad(d[3])*smoothstep(0.,1.,phase[k])
    var translation=drawer_offset()
    nodes.drawer.position.z=spec.objects.drawer[2]+translation
    nodes.cassette.position.z=spec.objects.cassette[2]+translation
    leaf.material_override=entry_mat if phase.front>.01 else null
    leaf.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_DOUBLE_SIDED

func chair_offset():
    return -.209*chair_move

func drawer_offset():
    return .429*smoothstep(0.,1.,phase.drawer)

func ends(k,value=-1.):
    var d=spec.doors[k]
    var p=Vector2(d[0][0],d[0][2])
    var angle=deg_to_rad(d[1]+d[3]*smoothstep(0.,1.,phase[k] if value<0 else value))
    return [p,p+Vector2(cos(angle),-sin(angle))*float(d[2])]

func on_floor(p):
    return p.x>-9.85 and p.x<-.11 and p.z>-6.06 and (p.z<-.103 or (p.x< -6.475 and p.z<2.811))

func animate(dt,player):
    clock+=dt
    var changed=false
    for k in phase:
        if phase[k]==target[k]:continue
        var next=move_toward(phase[k],target[k],dt*(1.64 if k!='front' else .94))
        if k!='drawer' and absf(float(spec.doors[k][0][1])-player.footing)<1.45:
            var line=ends(k,next)
            if Geometry2D.get_closest_point_to_segment(player.position,line[0],line[1]).distance_to(player.position)<.214:continue
        phase[k]=next
        changed=true
    if changed:sync()
    flicker=maxf(0,flicker-dt)
    chair_move=move_toward(chair_move,1. if nodes.portraitB.visible else 0.,dt)
    nodes.chair0.position.z=spec.objects.chair0[2]+chair_offset()
    nodes.chair0.rotation.y=.44*chair_move

# Size the reflector at the normal walking lens. Focus magnifies the lit scene.
const WALK_HALF_FOV=30.5
const PORTRAIT_SPILL=1.0
const LANDSCAPE_SPILL=1.19
var beam_slope=0.

func aim_flashlight():
    var size=av.get_viewport().get_visible_rect().size
    var aspect=clampf(size.x/maxf(size.y,1.),.20,1.)
    var coverage=lerpf(PORTRAIT_SPILL,LANDSCAPE_SPILL,smoothstep(.55,1.,aspect))
    var slope=tan(deg_to_rad(WALK_HALF_FOV))*aspect*coverage
    if not is_equal_approx(slope,beam_slope):
        beam_slope=slope
        flashlight.spot_angle=rad_to_deg(atan(slope))
    var offset=Vector3(.071,-.076,.015)
    flashlight.global_transform=av.global_transform.translated_local(offset)
    # Converge on the sightline at 2.4 m, keeping natural parallax up close.
    flashlight.rotate_object_local(Vector3.RIGHT,atan(-offset.y/2.4)+.009*sin(clock*1.7))
    flashlight.rotate_object_local(Vector3.UP,atan(offset.x/2.4)+.009*cos(clock*1.22))
    var source=flashlight.global_position
    var axis=-flashlight.global_basis.z
    RenderingServer.global_shader_parameter_set('torch_source',Vector4(source.x,source.y,source.z,flashlight.light_energy if flashlight.visible else 0.))
    RenderingServer.global_shader_parameter_set('torch_axis',Vector4(axis.x,axis.y,axis.z,1./(slope*slope)))

func view(force=false):
    var p=av.global_position
    var inside=on_floor(p)
    var interior_near=inside or phase.front>0. or (p.z<3.3 and p.z>-.05 and p.x>-6.5 and p.x<.2)
    if force or inside!=indoor or blockers.size()>0 and blockers[0].visible==interior_near:
        for o in blockers:o.visible=not interior_near
    indoor=inside
    for o in panes:o.visible=not inside
    nodes.level0.visible=interior_near
    nodes.level1.visible=interior_near
    dust.visible=inside and torch and flicker<=0
    dust.position=p-av.basis.z*1.36
    flashlight.visible=torch and (flicker<=0 or sin(clock*51.)>-.53)
    aim_flashlight()
    update_optics(p)
    var plane=Vector3(-5.365,4.088,-5.047)
    var dz=p.z-plane.z
    var draw=p.distance_to(plane)<2.25 and dz>.016 and p.y>3.1 and (plane-p).dot(-av.basis.z)>.001
    mirror.render_target_update_mode=SubViewport.UPDATE_ALWAYS if draw else SubViewport.UPDATE_DISABLED
    if draw:
        reflected.global_position=Vector3(p.x,p.y,plane.z-dz)
        reflected.rotation.y=PI
        reflected.set_frustum(.83,Vector2(p.x-plane.x,plane.y-p.y),dz+.02,22.)
        fake.position=Vector3(-5.315,2.85,-4.041)

var optics=ShaderMaterial.new()
var glass_effect=preload('res://optics.gdshader')
var torch_outside=[]
func make_optics(grounds):
    var film=MeshInstance3D.new()
    var sheet=QuadMesh.new();sheet.size=Vector2(2.,2.)
    film.layers=8
    film.mesh=sheet
    film.extra_cull_margin=16384
    film.ignore_occlusion_culling=true
    film.cast_shadow=GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
    optics.shader=glass_effect
    optics.render_priority=120
    film.material_override=optics
    av.add_child(film)
    for k in grounds.branch_materials:torch_outside.append(grounds.branch_materials[k])

func update_optics(p):
    var amount=clampf((p.distance_to(Vector3(4.715,-1.190,18.486))-.35)/5.5,0.,1.)
    var lighting=smoothstep(.025,.68,-p.z) if p.x> -6.55 else 1.
    if not indoor:lighting=0.
    optics.set_shader_parameter('travel',amount)
    optics.set_shader_parameter('interior',lighting)
    if torch or torch_previous:
        for item in torch_outside:
            item.set_shader_parameter('beam',1. if flashlight.visible and not indoor else 0.)
    torch_previous=torch
var torch_previous=false
# Opaque cores are inset so a grazing view cannot clip a sash or the moving door.
func wall_occlusion():
    for row in spec.walls:
        var p=Vector2(row[1],row[2]);var q=Vector2(row[3],row[4])
        var span=q-p
        var blocked=false
        for frame in spec.windows:
            var center=v3(frame[0])
            if (center.y>2.8)!=(row[0]>0):continue
            if Vector2(center.x,center.z).distance_to((p+q)*.5)<.042:blocked=true;break
        # A collision rail can bridge multiple apertures. It never belongs in the visibility mesh.
        if row[0]>0 and p.y>2.7:continue
        if blocked or maxf(span.x,span.y)<.16:continue
        if p.y>=-3.64 and p.y< -2.24 and p.x>=-5.94:continue
        var height=2.58 if row[0]==0 else 1.37
        var center_y=height*.5+.02+row[0]*2.85
        var obstacle=OccluderInstance3D.new()
        var shape=BoxOccluder3D.new()
        shape.size=Vector3(maxf(.014,span.x-.07),height,maxf(.014,span.y-.07))
        obstacle.occluder=shape;obstacle.position=Vector3((p.x+q.x)*.5,center_y,(p.y+q.y)*.5)
        add_child(obstacle)
