extends Node3D
const Walk=preload('res://walk.gd')
const Story=preload('res://story.gd')
@onready var cam:Camera3D=$StreetCamera
var player=Walk.new()
var story=Story.new()
var house=preload('res://house.gd').new()
var grounds=preload('res://district.gd').new()
var audio=preload('res://sound.gd').new()
var ui=preload('res://notes.gd').new()
var inspection=preload('res://inspect.gd').new()
var live=false
var closing=false
var proof=''
var bench=false
var testing=false
var hidden=false
var stats=false
var slot='user://checkpoint.json'
var prefs='user://settings.json'
var data_cache={}
var shock=0.
var cooldown=0.
var aim=''
var before_menu='title'
var held=''
var holding=0.
var before_hold=0.
var unlock=false
var sound_queue=[]
var rings=0.
var mimic=0.
var steps=0
var auto=0.
var seen_outside=0.
var lasttick=0
var splash_age=4.
var splash_pos=Vector2.ZERO
var story_hold=0.
var peek=false
var was_inside=false

# The page supplies a touch stick and accessible buttons on coarse pointers.
var browser
var pad
var action_callback
var touch_mode=false

func connect_browser():
    if not OS.has_feature('web'):return
    browser=JavaScriptBridge.get_interface('window')
    pad=browser.estateControls
    touch_mode=pad!=null and pad.touch
    action_callback=JavaScriptBridge.create_callback(web_action)
    browser.houseAction=action_callback

func web_action(args):
    if not live or ui.mode!='play' or args.is_empty() or story.reveal:return
    match str(args[0]):
        'pause':set_mode('pause');save()
        'journal':action('journal')
        'hint':action('journal');ui.hint=true
        'light':toggle_light()
        'use':interact(aim)
        'release':release()

func toggle_light():
    house.torch=not house.torch;house.sync();audio.play('click',player.eye,-11.)

func _ready():
    connect_browser()
    var start=Time.get_ticks_msec()
    for arg in OS.get_cmdline_user_args():
        if arg.begins_with('--qa='):proof=arg.substr(5)
        if arg=='--bench':bench=true
        if arg=='--playtest':testing=true
    if proof!='':
        DirAccess.make_dir_recursive_absolute(proof)
        slot=proof+'/test-save.json';prefs=proof+'/test-settings.json'
        DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
    ui.host=self
    $FieldNotes.add_child(ui);ui.choose.connect(action)
    await get_tree().process_frame
    await RenderingServer.frame_post_draw
    add_child(grounds);grounds.initialize($District,$Dusk)
    add_child(house);house.initialize(grounds,cam)
    player.furnish(house)
    add_child(inspection);add_child(audio)
    audio.testing=testing
    var config=load_json(prefs)
    story.completed=config.get('endings',[])
    player.steady=config.get('steady',false);audio.hush(config.get('mute',false))
    data_cache=load_json(slot)
    get_tree().auto_accept_quit=false
    restore_scene();set_mode('title');live=true
    print('READY ',Time.get_ticks_msec()-start,' ms, ',get_viewport().size,' on ',RenderingServer.get_video_adapter_name())
    if proof!='':
        if testing:
            var test=load('res://playtest.gd').new()
            add_child(test);test.run(self,proof)
        else:
            ui.hide()
            var views=preload('res://views.gd').new()
            add_child(views);views.run(self,proof)

func load_json(path):
    if not FileAccess.file_exists(path):return {}
    var data=JSON.parse_string(FileAccess.get_file_as_string(path))
    return data if data is Dictionary else {}

func store(path,value):
    var f=FileAccess.open(path+'.tmp',FileAccess.WRITE)
    if not f:return false
    f.store_string(JSON.stringify(value));f.close()
    return DirAccess.rename_absolute(ProjectSettings.globalize_path(path+'.tmp'),ProjectSettings.globalize_path(path))==OK

func settings():store(prefs,{'mute':audio.muted,'steady':player.steady,'endings':story.completed})
func has_save():return data_cache.get('version',0)==1 and data_cache.has('position')

func save():
    if not live or ui.mode in ['title','loading','restart','end'] or closing or (ui.mode=='help' and before_menu=='title'):return
    data_cache={'version':1,'flags':story.flags.duplicate(),'entries':story.entries.duplicate(),'seconds':story.seconds,'upper':player.upper,'steps':player.on_steps,'position':[player.position.x,player.position.y],'yaw':player.yaw,'pitch':player.pitch,'doors':house.phase.duplicate(),'goal':house.target.duplicate(),'torch':house.torch,'intro':player.free_look}
    if not store(slot,data_cache):ui.note('Could not write the checkpoint.')
    auto=0.

func set_mode(m):
    ui.screen(m);held='';holding=0.;cooldown=.085
    if m!='read':inspection.clear();ui.inspect_tex=null
    if browser!=null:browser.gameMode(m)
    if proof=='':Input.mouse_mode=Input.MOUSE_MODE_CAPTURED if (m=='play' and not touch_mode) else Input.MOUSE_MODE_VISIBLE
    if m!='play':player.velocity=Vector2.ZERO

func restore_scene(data={}):
    story.reset();player.reset();splash_age=4.;shock=0.;sound_queue.clear();auto=0.;mimic=0.;steps=0;story_hold=0.;aim='';rings=0.;peek=false;was_inside=false
    ui.status_life=0.;ui.caption_life=0.;ui.hover='';hidden=false;ui.metrics=''
    house.nodes.visitor.hide();house.fake.hide();house.guest_time=0.;house.flicker=0.;house.chair_move=0.
    for a in audio.sources:a.stop()
    for k in house.phase:
        house.phase[k]=float(data.get('doors',{}).get(k,0.));house.target[k]=float(data.get('goal',{}).get(k,0.))
    if data.has('position'):
        story.flags=data.flags.duplicate();story.entries=data.entries.duplicate();story.seconds=data.seconds
        player.upper=data.upper;player.on_steps=data.steps;player.position=Vector2(data.position[0],data.position[1]);player.pitch=data.pitch;player.yaw=data.yaw
        player.footing=player.height(player.position)
        if data.intro:
            player.free_look=true;player.introduction=1.;player.advance(.001,Vector2.ZERO,false,false,false)
    house.torch=data.get('torch',false)
    house.sync();player.update_doors();world_state();apply_view(true)
    audio.mix_rooms(1.,house.indoor,0.,false)
    grounds.splash(Vector2.ZERO,2.)

func world_state():
    var changed=story.flags.has('transcript')
    house.television.set_shader_parameter('touched',story.flags.has('tv'))
    house.nodes.cassette.visible=not story.flags.has('cassette')
    house.nodes.portraitA.visible=not changed;house.nodes.portraitB.visible=changed
    house.bear.position=Vector3(-.263,.008,.026) if changed else Vector3.ZERO

    if story.reveal:house.nodes.visitor.rotation.y=PI

func apply_view(force=false):
    cam.transform=Transform3D(player.basis,player.eye);cam.fov=player.fov
    grounds.update_view(player.eye,player.fov,force);house.view(force)

func action(k):
    var mode=ui.mode
    if mode in ['code','tune']:
        if k.is_valid_int():
            if mode=='tune' and k not in ['1','2','3']:return
            if ui.number.length()==4:ui.number=''
            ui.number+=k;ui.error=''
            if mode=='tune':audio.play('bell'+str(int(k)-1),player.eye,-5.)
            else:audio.play('click',player.eye,-9.)
            return
        if k=='erase':ui.number='';ui.error='';return
        if k=='submit':
            if ui.number.length()!=4:ui.error='Choose four '+('notes.' if mode=='tune' else 'digits.');return
            if ui.number!=('3121' if mode=='tune' else '0610'):
                story.incorrect+=1;ui.error='It echoes back. Try a different last note.' if mode=='tune' else 'The wheels catch. The lid stays shut.'
                house.flicker=.25;audio.play('latch',player.eye,-9.,.67);ui.number='';return
            audio.play('latch',player.eye,-4.);read_item('music' if mode=='tune' else 'tin');return
    match k:
        'new':
            if has_save():set_mode('restart')
            else:action('replace')
        'replace':
            restore_scene();house.torch=true;house.sync();apply_view();set_mode('play');save();read_item('begin')
        'cancel':set_mode('title')
        'continue','checkpoint':
            if has_save():restore_scene(data_cache);set_mode('play');ui.note(story.goal())
        'help':before_menu=mode;set_mode('help')
        'resume':set_mode('play')
        'back':
            match mode:
                'end','restart':action('title')
                'help','journal':set_mode(before_menu)
                'title':pass
                _:set_mode('play')
        'mute':audio.hush(not audio.muted);settings();ui.note('Sound off' if audio.muted else 'Sound on',1.6)
        'steady':player.steady=not player.steady;settings();ui.note('Steady camera' if player.steady else 'Natural camera',1.6)
        'journal':before_menu=mode;ui.index=maxi(0,story.entries.size()-1);set_mode('journal')
        'prev','next':ui.index=posmod(ui.index+(-1 if k=='prev' else 1),story.entries.size());ui.hint=false
        'hint':ui.hint=not ui.hint
        'title':
            if mode=='pause':save()
            restore_scene();set_mode('title')
        'dark','wait','together':
            if mode!='choice' or (k=='together' and not story.secret()):return
            save();house.torch=k!='dark';house.sync();house.view();ui.end=k
            if k not in story.completed:story.completed.append(k)
            settings();set_mode('end');audio.play('thunder' if k=='dark' else 'bell2',player.eye,-6.,.61)
        'quit':shutdown()

func read_item(key):
    var first=story.remember(key)
    if first:
        if key in ['tin','duck','cassette','music','family','roadbear']:audio.play('click',player.eye,-11.)
        if key=='transcript':
            audio.play('echo',Vector3(-7.77,.96,-5.43),-3.);house.flicker=.71;schedule(2.9,'hinge',Vector3(-6.37,3.82,-3.77),'[ A latch releases upstairs ]',-4.)
        if key=='mirror':house.flicker=.37;house.fake.show();story_hold=2.6;audio.play('breath',player.eye+cam.basis.z,-5.)
        if key=='tv':audio.play('breath',Vector3(-7.18,1.22,1.26),-6.);house.flicker=.54
        if key=='music':audio.play('bell0',player.eye,-5.,.75);schedule(.91,'eight',Vector3(-7.18,3.85,-2.94),'[ A footfall in the west room ]',-5.)
    world_state()
    if key=='sash' and first:
        reveal_visitor();save();return
    if key=='begin' or story.JOURNAL.has(key):
        set_mode('read');ui.letter=key
        if key in ['tin','music','cassette','family']:
            ui.inspect_tex=inspection.present(house.nodes['portraitA' if key=='family' else key],key)
    save()

func reveal_visitor():
    story.reveal=true;house.nodes.visitor.show();story.visitor=0.;shock=.6;ui.status_life=0.;ui.hover=''
    audio.play('thunder',Vector3(-7.75,4.2,3.1),-5.)
    ui.hear('[ Seven footsteps on the road ]',4.8)
    audio.play('echo',Vector3(-8.12,4.2,2.96),-1.)

func place(k):
    if house.spec.doors.has(k):
        var line=house.ends(k);var at=line[0].lerp(line[1],.63)
        return Vector3(at.x,house.spec.doors[k][0][1]+1.225,at.y)
    var pos=house.v3(house.spec.targets[k][0])
    if k in ['drawer','cassette']:pos.z+=house.drawer_offset()
    if k=='porchbear':pos+=house.bear.position
    return pos

func visible_to(k,where):
    var eye=player.eye;var a=Vector2(eye.x,eye.z);var end=Vector2(where.x,where.z)
    if absf(eye.y-where.y)>2.23:return false
    var layer=1 if eye.y>3.052 else 0
    if (where.y>2.88)!=(layer==1):return false
    for row in house.spec.walls:
        if int(row[0])!=layer:continue
        var small=Rect2(row[1],row[2],row[3]-row[1],row[4]-row[2])
        if small.has_point(a):continue
        var d=end-a;var low=0.;var high=1.
        for i in 2:
            if absf(d[i])<.00001:
                if a[i]<small.position[i] or a[i]>small.end[i]:high=-1.
            else:
                var r=(small.position[i]-a[i])/d[i];var t=(small.end[i]-a[i])/d[i]
                low=maxf(low,minf(r,t));high=minf(high,maxf(r,t))
        if low<high and low<.957:return false
    for door in house.spec.doors:
        if door==k or absf(house.spec.doors[door][0][1]+1.42-eye.y)>1.64:continue
        var line=house.ends(door)
        if Geometry2D.segment_intersects_segment(a,end,line[0],line[1])!=null:return false
    return true

func focus():
    var best=10.;var id='';var eye=player.eye;var forward=-player.basis.z
    for k in house.spec.targets.keys()+house.spec.doors.keys():
        if k=='cassette' and (story.flags.has(k) or house.phase.drawer<.7):continue
        var door=house.spec.doors.has(k)
        var info=house.spec.targets.get(k,[[],.404,1.87])
        var pt=place(k);var d=pt-eye;var z=d.dot(forward)
        if z<.04 or d.length()>info[2]:continue
        var miss=(d-forward*z).length()
        if door:
            var ray=eye+forward*z
            miss=Vector2(Vector2(ray.x-pt.x,ray.z-pt.z).length(),maxf(0,absf(ray.y-pt.y)-.589)).length()
        var score=miss/(info[1]+.036*z)+z*.085
        if score>1.05 or score>=best or not visible_to(k,pt):continue
        best=score;id=k
    return id

func prompt(k):
    if k=='':return ''
    var s=Story.LABEL[k]
    if house.target.has(k):
        if story.locked(k):return s+'   /   locked'
        return ('Close  ' if house.target[k]>.5 else 'Open  ')+s.to_lower()
    if k=='cassette':return 'Take cassette'
    return s

func interact(k):
    if k=='' or ui.mode!='play':return
    if house.target.has(k):
        if story.locked(k):
            ui.note({'study':'The key tag is missing. A floury thumbprint marks the lock.','bath':'The latch is stuck. A tape symbol is carved into the frame.','bedroom':'I hear something turning behind the door.','nursery':'A tiny keyhole, shaped like a musical note.'}[k],3.9)
            audio.play('latch',place(k),-10.,1.32);return
        before_hold=house.phase[k]
        held=k;holding=0.
        house.target[k]=1. if house.target[k]<.5 else 0.
        audio.play('hinge' if house.target[k]==1. else 'latch',place(k),-6.,.81 if k=='front' else 1.)
        if k=='drawer' and not story.flags.has('cassette'):ui.note('Something is caught in the back of the drawer.')
        save();return
    match k:
        'tin':
            if story.flags.has(k):read_item(k)
            else:set_mode('code')
        'transcript':
            if story.flags.has('cassette'):read_item(k)
            else:ui.note('Side A. The drawer beneath the transcript has a matching label.')
        'music':
            if not story.flags.has('duck'):ui.note('The spring is loose. The winding key is missing.')
            elif story.flags.has('music'):read_item(k)
            else:set_mode('tune')
        'sash':read_item(k)
        'keepsake':
            if not story.flags.has('sash'):ui.note('A shape moves on the road. Look through the window.')
            else:set_mode('choice')
        _:read_item(k)

func release():
    if held!='' and holding>.20 and house.phase[held]>.035 and house.phase[held]<.955:
        house.target[held]=house.phase[held];save()
    held='';holding=0.

func schedule(delay,key,p,caption='',db=-9.):sound_queue.append([story.seconds+delay,key,p,caption,db])
func haunt(dt):
    var p=player.position;var e=player.eye;var inside=house.indoor
    var s=story
    s.seconds+=dt;shock=maxf(0,shock-dt*1.44);story_hold=maxf(0.,story_hold-dt);auto+=dt
    if auto>=35.:save()
    if story_hold<=0.:house.fake.hide()
    for item in sound_queue.duplicate():
        if s.seconds>=item[0]:
            audio.play(item[1],item[2],item[4]);sound_queue.erase(item)
            if item[3]!='':ui.hear(item[3])
    if not s.flags.has('eight') and p.x< -2.12 and p.y>1.7 and p.y<2.96 and p.x> -6.38:
        s.remember('eight');schedule(.36,'eight',Vector3(-2.72,.12,-.7),'[ An eighth footstep, inside ]',-.5);schedule(1.6,'wood2',Vector3(-4.38,1.2,-2.11),'[ A floorboard bends under the stairs ]',-2.)
    if inside and not was_inside:
        if s.remember('inside'):
            ui.note('The air smells of wet wool.');schedule(1.,'hinge',Vector3(-2.67,1.,.1),'[ A hinge behind you ]');save()
    was_inside=inside
    if inside and p.y< -1.18 and not player.upper and s.remember('shut'):
        house.target.front=0.;audio.play('latch',Vector3(-2.63,1,0),-4.)
    if inside and not s.flags.has('notice') and not s.flags.has('tin'):
        rings-=dt
        if rings<=0.:rings=18.;audio.play('latch',Vector3(-4.41,1.26,-2.16),-6.,.67);ui.hear('[ A knock behind the notice under the stairs ]')
    if inside and p.y< -3.69 and p.x> -4.1 and s.remember('tap'):
        audio.play('drip',Vector3(-2.073,1.,-5.51),-7.);ui.hear('[ Water drips into a dry sink ]')
    if inside and p.x< -6.6 and p.y> -2.6 and p.y<1.9 and not player.upper and s.remember('snow'):
        audio.play('wood1',Vector3(-7.2,.95,1.32),-6.,.73);ui.hear('[ The rocking chair creaks ]');house.flicker=.59
    if s.flags.has('transcript') and p.x> -6.411 and p.x< -3.2 and p.y<-.5 and p.y> -2.4 and not player.upper and s.remember('changed'):
        ui.hear('[ A chair scrapes across the floor ]');audio.play('hinge',Vector3(-4.68,.4,-1.6),-6.,.54);house.flicker=.39
    if s.flags.has('transcript') and player.upper and s.remember('cross'):
        audio.play('breath',Vector3(-6.487,4.4,-3.),-5.);house.flicker=.74;ui.hear('[ Someone breathes behind the west door ]')
    if s.flags.has('music') and player.upper and p.x< -4.54 and s.remember('shadow'):
        house.nodes.visitor.position=Vector3(-6.397,2.85,-2.86);house.nodes.visitor.show();house.guest_time=2.35
    if house.guest_time>0:
        house.guest_time-=dt
        if house.guest_time<.04 or p.distance_to(Vector2(-6.397,-2.86))<1.66:
            house.nodes.visitor.hide();house.guest_time=0.;shock=.55;audio.play('eight',e+player.basis.z,-4.,.77)
    if s.reveal:
        s.visitor+=dt
        var t=smoothstep(0.,5.,s.visitor);var v=Vector2(-6.08-t*1.36,13.61-t*4.63)
        house.nodes.visitor.position=Vector3(v.x,player.height(v)+.023*abs(sin(8.6*s.visitor)),v.y)
        var eye=Vector3(-8.167,4.065,2.529)
        cam.position=player.eye.lerp(eye,smoothstep(0.,.9,s.visitor))
        cam.look_at(house.nodes.visitor.position+Vector3.UP*.97);house.view();cam.fov=lerpf(61,28,smoothstep(0,1.53,s.visitor))
        if s.visitor>5.4:
            s.reveal=false;set_mode('read');ui.letter='sash';house.nodes.visitor.hide()
    if player.foot_kind!='':
        audio.step(player.foot_kind,player.activity)
        if player.foot_kind=='water':splash_age=0.;splash_pos=p+Vector2(-sin(player.yaw),-cos(player.yaw))*.21
        if inside:
            steps+=1
            if steps%8==7 or (s.flags.has('transcript') and steps%4==0):
                var at=e+player.basis.z*2.19+Vector3.UP*(1.31 if not player.upper else -1.3)
                schedule(.574,'wood'+str(steps%5),at,'[ Another step, just behind you ]' if steps%8==7 else '',-5.)
    if splash_age<1.1:splash_age+=dt;grounds.splash(splash_pos,splash_age)
    audio.mix_rooms(dt,inside,float(s.progress())/8.,s.reveal or house.flicker>.6)

func tick(dt,axis,brisk,low,focus_key):
    cooldown=maxf(0.,cooldown-dt)
    if held!='':holding+=dt
    house.animate(dt,player);player.update_doors()
    if not story.reveal:player.advance(dt,axis,brisk,low,focus_key)
    else:player.foot_kind=''
    apply_view();haunt(dt)
    if ui.mode!='play':return
    aim='' if story.reveal else focus();ui.hover=prompt(aim)
    if stats and Time.get_ticks_msec()>lasttick+250:
        lasttick=Time.get_ticks_msec();ui.metrics='%d FPS     /     %.2f M tris     /     %d draws     /     %.0f MiB'%[Engine.get_frames_per_second(),Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)/1e6,Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME),Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED)/1048576.]

func _process(dt):
    if not live or proof!='' or ui.mode!='play':return
    var axis=Vector2(float(Input.is_physical_key_pressed(KEY_D))-float(Input.is_physical_key_pressed(KEY_A)),float(Input.is_physical_key_pressed(KEY_W))-float(Input.is_physical_key_pressed(KEY_S)))
    if touch_mode and not story.reveal:
        axis+=Vector2(pad.x,pad.y)
        if pad.dx!=0 or pad.dy!=0:player.look(Vector2(pad.dx,pad.dy)*.00225*cam.fov/61.)
        pad.dx=0;pad.dy=0
    if not story.reveal:player.look(Vector2(float(Input.is_key_pressed(KEY_RIGHT))-float(Input.is_key_pressed(KEY_LEFT)),float(Input.is_key_pressed(KEY_DOWN))-float(Input.is_key_pressed(KEY_UP)))*dt*1.42)
    tick(minf(dt,.12),axis,Input.is_key_pressed(KEY_SHIFT),Input.is_physical_key_pressed(KEY_C) or Input.is_key_pressed(KEY_CTRL) or (touch_mode and pad.crouch),Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_physical_key_pressed(KEY_Z))

func _input(e):
    if not live or proof!='':return
    if e is InputEventKey and e.pressed and not e.echo:
        match e.keycode:
            KEY_F11:
                DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if DisplayServer.window_get_mode()==DisplayServer.WINDOW_MODE_FULLSCREEN else DisplayServer.WINDOW_MODE_FULLSCREEN);return
            KEY_M:action('mute');return
            KEY_B:action('steady');return
    if ui.mode!='play':
        inspection.drag(e);ui.handle(e);return
    if e is InputEventKey and e.pressed and not e.echo and e.keycode in [KEY_ESCAPE,KEY_P]:
        set_mode('pause');save();return
    if story.reveal:return
    if touch_mode and (e is InputEventMouseButton or e is InputEventMouseMotion):return
    if e is InputEventMouseMotion and cooldown<=0.:
        player.look(e.screen_relative*.00225*cam.fov/61.)
    if (e is InputEventKey and e.keycode==KEY_E and not e.echo) or (e is InputEventMouseButton and e.button_index==MOUSE_BUTTON_LEFT):
        if e.pressed and cooldown<=0.:interact(aim)
        elif not e.pressed:release()
    if e is InputEventKey and e.pressed and not e.echo:
        match e.keycode:
            KEY_F:toggle_light()
            KEY_H:action('journal');ui.hint=true
            KEY_TAB,KEY_J:action('journal')
            KEY_F3:stats=not stats;ui.metrics=''
            KEY_F12:take_photo()

func take_photo():
    ui.hide();await RenderingServer.frame_post_draw
    var path='user://293-'+Time.get_datetime_string_from_system().replace(':','-')+'.png'
    var err=get_viewport().get_texture().get_image().save_png(path)
    ui.show()
    if err==OK:ui.note('Saved in '+ProjectSettings.globalize_path('user://'),3.5)

func _notification(what):
    if what==NOTIFICATION_WM_CLOSE_REQUEST and live:shutdown()
    if what==NOTIFICATION_WM_WINDOW_FOCUS_OUT and live and proof=='' and ui.mode=='play':set_mode('pause');save()
func shutdown():
    if closing:return
    if proof=='':save();settings()
    closing=true;live=false;Input.mouse_mode=Input.MOUSE_MODE_VISIBLE
    audio.finish();house.materials.silver.set_shader_parameter('reflection',null);house.mirror.render_target_update_mode=SubViewport.UPDATE_DISABLED
    await get_tree().create_timer(.36).timeout
    get_tree().quit()
