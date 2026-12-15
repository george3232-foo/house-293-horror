extends SubViewport
## The same physical meshes as in the rooms, lit by a copy of the handheld beam in a separate viewport.
var pivot=Node3D.new()
var model
var eye=Camera3D.new()
var angle=0.
var tilt=0.
var distance=1.
var active=false
func _ready():
    own_world_3d=true
    transparent_bg=true
    size=Vector2i(820,716)
    render_target_update_mode=SubViewport.UPDATE_DISABLED
    msaa_3d=Viewport.MSAA_2X
    add_child(pivot);add_child(eye);eye.current=true;eye.fov=31.;eye.position.z=2.
    eye.cull_mask=3
    var beam=SpotLight3D.new()
    add_child(beam)
    beam.position=Vector3(-.29,.39,1.34)
    beam.look_at(Vector3.ZERO)
    beam.light_color=Color('f6f2e9');beam.light_energy=7.9;beam.spot_angle=43.
    beam.spot_attenuation=1.14;beam.light_specular=.33

func present(node,key):
    clear()
    if not node:return null
    model=node.duplicate()
    pivot.add_child(model);model.transform=Transform3D.IDENTITY;model.show()
    var bounds=AABB();var first=true
    for m in model.get_children():
        if m is MeshInstance3D:
            var box=m.transform*m.get_aabb()
            bounds=box if first else bounds.merge(box)
            first=false
    if first:clear();return null
    var factor=.86/maxf(.01,bounds.size.length())
    model.scale=Vector3.ONE*factor;model.position=-bounds.get_center()*factor
    angle=.38;tilt=.47 if key!='cassette' else 1.19
    distance=2.0;active=true;update_view();render_target_update_mode=SubViewport.UPDATE_ALWAYS
    return get_texture()
func update_view():
    pivot.rotation=Vector3(tilt,angle,0.)
    eye.position.z=distance
func drag(event):
    if not active:return
    if event is InputEventMouseMotion and event.button_mask&MOUSE_BUTTON_MASK_LEFT:
        angle+=event.relative.x*.013;tilt=clampf(tilt+event.relative.y*.012,-1.5,1.5)
    if event is InputEventMouseButton and event.pressed:
        if event.button_index==MOUSE_BUTTON_WHEEL_UP:distance=maxf(.83,distance-.18)
        if event.button_index==MOUSE_BUTTON_WHEEL_DOWN:distance=minf(3.2,distance+.18)
    update_view()
func clear():
    if model:model.queue_free();model=null
    active=false;render_target_update_mode=SubViewport.UPDATE_DISABLED