extends Node
var host
var out
var errors=[]
var results=[]
var sites=[]
var p
var h
var s
var ui
var frames=0
var bent=false
var contacts={}
func verify(condition,what):
    if not condition:
        print('FAIL ',what,' at ',p.position,' mode ',ui.mode,' looking at ',host.aim)
        errors.append(str(what))
    else:results.append(what)
    return condition
func step(axis=Vector2.ZERO):
    host.tick(1./30.,axis,false,false,false);frames+=1
    if p.foot_kind!='':contacts[p.foot_kind]=contacts.get(p.foot_kind,0)+1
func wait_game(t):
    for i in ceili(t*30):step()
func route(points):
    for v in points:
        var q=Vector2(v[0],v[1]);var reach=.05 if v.size()<3 else v[2]
        for j in 310:
            var d=q-p.position
            if d.length()<.016:break
            p.yaw=atan2(-d.x,-d.y);p.pitch=-.062
            step(Vector2(0,min(1.,d.length()*5.)))
        p.velocity=Vector2.ZERO
        sites.append([q.x,q.y,p.position.x,p.position.y,p.footing])
        if not verify(q.distance_to(p.position)<reach,'walk '+str(q)):return false
    return true
func face(k):
    var d=host.place(k)-p.eye;p.yaw=atan2(-d.x,-d.z);p.pitch=atan2(d.y,Vector2(d.x,d.z).length());step();step()
    return verify(host.aim==k,'target '+k+' actual '+host.aim)
func use(k):
    var aimed=face(k)
    if not aimed:print('focus failure: ',k,' distance ',p.eye.distance_to(host.place(k)),' visible ',host.visible_to(k,host.place(k)))
    host.interact(host.aim);host.release()
func walkdoor(k):
    use(k);wait_game(1.34);verify(h.phase[k]>.94,'open '+k+' '+str(h.phase[k]))
func read(k):
    use(k);verify(ui.mode=='read' and s.flags.has(k),'read '+k);host.action('back')
func snap(k):
    for i in 3:await RenderingServer.frame_post_draw
    var im=get_viewport().get_texture().get_image()
    if OS.has_feature('web'):
        print('SHOT ',k,' ',Marshalls.raw_to_base64(im.save_jpg_to_buffer(.916)))
    else:im.save_jpg(out+'/'+k+'.jpg',.966)
func run(core,path):
    host=core;out=path;p=core.player;h=core.house;s=core.story;ui=core.ui
    verify(h.find_children('*','Light3D',true,false).size()==1 and not h.flashlight.visible,'one carried light, initially off')
    await snap('title');host.action('help');await snap('controls');host.action('back')
    host.action('replace');verify(ui.mode=='read','new game');await snap('opening');host.action('back');wait_game(.12);verify(h.torch and h.flashlight.visible,'flashlight on at start')
    host.action('steady');verify(p.steady,'steady camera');host.action('steady');host.action('mute');verify(host.audio.muted,'sound muted');host.action('mute')
    h.torch=false;step();verify(not h.flashlight.visible,'flashlight switches off');h.torch=true;step();verify(h.flashlight.visible,'flashlight switches on')
    if not route([[2.82,12.52],[-1.55,13.53]]):
        finish();return
    await snap('road');read('roadbear');route([[2.37,11.33],[2.27,7.12],[2.19,3.24],[1.054,3.14],[.411,2.91],[.40,2.39],[-.94,2.39],[-2.47,2.39],[-3.17,2.19],[-3.2,1.11],[-2.47,1.01]])
    read('porchbear');verify(s.flags.has('eight'),'eighth step');route([[-2.663,.667]])
    p.yaw=0.;p.pitch=0.
    for i in 35:step(Vector2.UP*-1)
    verify(p.position.y>.1,'front door solid');var impacts=p.impacts
    for i in 60:step(Vector2(0,1))
    verify(impacts==p.impacts,'no footfalls at door')
    route([[-2.66,.672]]);use('front');wait_game(.491);verify(h.phase.front>.2 and h.phase.front<.77,'door in motion');wait_game(.95);await snap('open')
    if not route([[-2.66,-1.346],[-3.794,-1.816]]):
        finish();return
    await snap('hall');read('notice');verify(house_knock(),'knock audible')
    route([[-5.937,-1.949],[-6.988,-1.46],[-7.79,-.949],[-7.946,1.044]])
    face('tv');await snap('glass_before');read('tv');wait_game(.64)
    verify(h.television.get_shader_parameter('touched'),'handprint in dust');face('tv');await snap('glass_after')
    route([[-7.79,-.949],[-7.51,-2.706]])
    use('study');verify(h.target.study==0.,'locked study');read('family');route([[-7.186,-1.603],[-6.102,-1.834],[-3.671,-1.872],[-1.043,-1.691],[-.984,-3.193],[-1.09,-4.622],[-2.43,-4.876]])
    read('calendar');route([[-3.504,-4.833]])
    walkdoor('pantry');route([[-4.742,-4.554],[-5.063,-4.56]])
    use('tin');verify(ui.mode=='code','lockbox input');host.action('1');host.action('2');host.action('0');host.action('0');host.action('submit');verify(ui.mode=='code' and ui.error!='','incorrect combination rejected');await snap('code')
    for k in ['0','6','1','0','submit']:host.action(k)
    verify(ui.mode=='read' and s.flags.has('tin'),'study key');await snap('inspect');host.action('back');host.action('journal');await snap('journal');host.action('back')
    host.set_mode('pause');await snap('pause');var savepoint=p.position;host.action('title');verify(host.has_save(),'save on exit');host.data_cache=host.load_json(host.slot);host.action('continue');verify(h.television.get_shader_parameter('touched'),'handprint survives reload');verify(s.flags.has('tin') and p.position.distance_to(savepoint)<.02 and h.phase.pantry>.96,'reload from disk')
    if not route([[-4.811,-4.592],[-3.286,-4.742],[-1.14,-4.71],[-.96,-3.473],[-1.066,-1.551],[-3.721,-1.698],[-5.917,-1.926],[-6.887,-1.6],[-7.497,-2.717]]):
        finish();return
    walkdoor('study');route([[-7.502,-4.609],[-7.78,-4.872],[-8.295,-4.888]])
    await snap('desk');read('letter');route([[-7.382,-4.785]]);use('study');wait_game(1.28);verify(h.phase.study<.01,'close study from inside');route([[-8.237,-4.354]]);walkdoor('drawer');wait_game(.57);face('cassette');await snap('tape');read('cassette');read('transcript');wait_game(.85)
    verify(h.nodes.portraitB.visible and not h.nodes.cassette.visible,'world changes after tape')
    route([[-7.362,-4.79]]);walkdoor('study')
    if not route([[-7.472,-4.446],[-7.513,-2.748],[-7.128,-1.683],[-6.082,-1.763],[-5.28,-1.914],[-3.866,-1.934],[-1.049,-1.755],[-1.007,-2.922],[-6.269,-2.992]]):
        finish();return
    verify(p.upper,'staircase');use('nursery');verify(h.target.nursery==0.,'nursery locked');walkdoor('bath')
    if not route([[-6.229,-4.268],[-5.523,-4.298]]):
        finish();return
    read('mirror');face('mirror');wait_game(.46);verify(h.fake.visible and h.flashlight.visible,'lit mirror apparition');await snap('reflection');read('duck')
    if not route([[-4.37,-4.304],[-3.563,-4.248],[-2.81,-4.078]]):
        finish();return
    walkdoor('bedroom');await snap('door');route([[-1.703,-4.031],[-1.45,-4.105]]);use('music');verify(ui.mode=='tune','tune screen');await snap('music')
    for k in ['3','1','2','3','submit']:host.action(k)
    verify(ui.mode=='tune' and ui.error!='','incorrect notes rejected')
    for k in ['3','1','2','1','submit']:host.action(k)
    verify(ui.mode=='read' and s.flags.has('music'),'bone key');host.action('back')
    if not route([[-1.782,-4.048],[-2.736,-4.046],[-3.555,-4.256],[-4.435,-4.289],[-5.793,-4.34],[-6.271,-4.306],[-6.279,-3.015]]):
        finish();return
    walkdoor('nursery')
    if not route([[-7.682,-3.064],[-8.304,-2.05],[-8.318,.719],[-8.051,1.474]]):
        finish();return
    await snap('attic');read('last');use('sash');verify(s.reveal,'arrival begins');wait_game(1.11);await snap('outside1');wait_game(.9);await snap('arrival');wait_game(1.91);await snap('outside2');wait_game(1.62);verify(ui.mode=='read','arrival ends');host.action('back');wait_game(.29)
    verify(s.secret(),'optional evidence');verify(s.progress()==8,'eight main discoveries')
    use('keepsake');verify(ui.mode=='choice','choice');await snap('choice')
    for k in ['dark','wait','together']:
        if ui.mode=='end':host.action('continue');wait_game(.16);use('keepsake')
        host.action(k);verify(ui.mode=='end' and s.completed.has(k),k+' ending');await snap('ending_'+k)
    host.action('continue');verify(ui.mode=='play','continue after ending')
    if not route([[-8.32,.76],[-8.329,-2.11],[-7.921,-3.041],[-6.27,-2.99],[-.832,-2.955],[-.897,-1.445],[-2.658,-1.372]]):
        finish();return
    verify(not p.upper,'descend');walkdoor('front');route([[-2.648,.722]])
    finish()
func house_knock():return 'latch' in host.audio.recorded
func finish():
    var report={'pass':errors.size()==0 and s.completed.size()==3,'failures':errors,'checks':results,'path':sites,'frames':frames,'contacts':contacts,'progress':s.progress(),'endings':s.completed,'seconds':s.seconds,'sounds':host.audio.recorded}
    var file=FileAccess.open(out+'/story.json',FileAccess.WRITE);file.store_string(JSON.stringify(report,'  '));file.close()
    print('PLAYTEST ',report['pass'],' checks ',results.size(),' poses ',sites.size(),' endings ',s.completed,' failures ',errors)
    host.shutdown()
