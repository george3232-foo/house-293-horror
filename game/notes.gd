extends Control
## Normalized layout, built-in keyboard and pointer navigation. Text remains live at every resolution.
const IVORY=Color('ebe4d3')
const GOLD=Color('d6a067')
const GREY=Color('a4b0aa')
const INK=Color('091011')
const RED=Color('ac4936')
var title=preload('res://ui/LiberationSerif-Regular.ttf')
var text=preload('res://ui/Lato-Regular.ttf')
var mode='loading'
var selected=0
var actions=[]
var buttons=[]
var host
var letter=''
var caption=''
var caption_life=0.
var status=''
var status_life=0.
var pulse=0.
var scale_ui=1.
var origin=Vector2.ZERO
var mouse=Vector2(-300,-300)
var metrics=''
var hover=''
var index=0
var hint=false
var inspect_tex
var inventory=[]
var badge=''
var splash=0.
var gradient=GradientTexture2D.new()
var error=''
var end=''
var number=''
var details=false
var button_h=46
signal choose(action)

func _ready():
    mouse_filter=MOUSE_FILTER_IGNORE
    set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
    var g=Gradient.new()
    g.offsets=PackedFloat32Array([0.,.295,.59,1.])
    g.colors=PackedColorArray([Color(.008,.021,.024,.988),Color(.013,.027,.028,.83),Color(.009,.015,.019,.08),Color(.013,.027,.028,.07)])
    gradient.gradient=g
    gradient.fill_from=Vector2.ZERO;gradient.fill_to=Vector2.RIGHT

func screen(which):
    mode=which;selected=0;error='';number='';actions=[];buttons=[];splash=0.;hint=false;details=false
    queue_redraw()

func note(s,sec=3.1):
    status=s;status_life=sec;queue_redraw()
func hear(s,sec=3.):
    caption=s;caption_life=sec;queue_redraw()
func _process(dt):
    pulse+=dt;splash+=dt
    if mode=='play':
        status_life=maxf(0,status_life-dt);caption_life=maxf(0,caption_life-dt)
    queue_redraw()

func ink(s,x,y,fs=22,c=IVORY,serif=false,align=0):
    var font=title if serif else text
    var width=font.get_string_size(s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x
    var p=Vector2(round(x-width*.5*align),y)
    draw_string(font,p+Vector2(1,2),s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,Color(0,0,0,.45*c.a))
    draw_string(font,p,s,HORIZONTAL_ALIGNMENT_LEFT,-1,fs,c)
    return width

func paragraph(s,x,y,w,fs=24,c=IVORY,serif=true,lh=1.36):
    var font=title if serif else text
    for part in s.split('\n'):
        var line=''
        for word in part.split(' '):
            var next=word if line=='' else line+' '+word
            if font.get_string_size(next,HORIZONTAL_ALIGNMENT_LEFT,-1,fs).x>w and line!='':
                ink(line,x,y,fs,c,serif);line=word;y+=fs*lh
            else:line=next
        ink(line,x,y,fs,c,serif);y+=fs*lh if line!='' else fs*.63
    return y

func rule(x,y,w,alpha=.23):draw_line(Vector2(x,y),Vector2(x+w,y),Color(IVORY,alpha),1.3)
func rect(x,y,w,h,c):draw_rect(Rect2(x,y,w,h),c)
func choice(k,label,x,y,w=356,h=49,center=false):
    var b=Rect2(x,y,w,h)
    var hi=selected==actions.size()
    if hi:
        draw_rect(b,Color(.84,.71,.49,.121));rect(x,y+5,2.4,h-10,GOLD)
    ink(label,x+w*.5 if center else x+22,y+h*.68,21,GOLD if hi else IVORY,false,int(center))
    if hi and not center:ink('›',x+w-18,y+h*.69,27,GOLD,true,2)
    actions.append(k);buttons.append(b)

func lines(s,x,y):
    rect(x,y-5,34,1.2,GOLD);ink(s.to_upper(),x+51,y,14,GOLD)
func marks(x,y):
    for i in range(7):
        var h=32.+5*cos(2.3*i)
        draw_line(Vector2(x+10*i,y-h),Vector2(x+10*i+3,y),Color(IVORY,.7),1.6,true)
    draw_line(Vector2(x-8,y+3),Vector2(x+73,y-37),RED,3.,true)

func _draw():
    actions=[];buttons=[]
    scale_ui=minf(size.x/1440.,size.y/810.)
    if scale_ui<=0:return
    origin=(size-Vector2(1440,810)*scale_ui)*.5
    var s=host.story if host else null
    if mode in ['loading','end']:draw_rect(Rect2(Vector2.ZERO,size),INK)
    if mode in ['title','pause','restart']:
        draw_texture_rect(gradient,Rect2(Vector2.ZERO,size),false)
        if mode!='title':draw_rect(Rect2(Vector2.ZERO,size),Color(.01,.02,.025,.53))
    if mode in ['read','journal','tune','code','choice','help']:
        draw_rect(Rect2(Vector2.ZERO,size),Color(.006,.016,.02,.83))
    draw_set_transform(origin,0,Vector2.ONE*scale_ui)
    match mode:
        'loading':
            marks(688,390);ink('H  O  U  S  E      2  9  3',720,457,16,IVORY,false,1);ink('Preparing the house…',720,701,17,GREY,false,1)
        'title':
            marks(99,115);lines('H O U S E     2 9 3',97,224)
            ink('The Eighth',90,331,100,IVORY,true);ink('Step',90,422,100,IVORY,true)
            var y=490
            if host.has_save():
                choice('continue','Continue',94,y);y+=55
            for pair in [['new','New game'],['help','How to play']]:
                choice(pair[0],pair[1],94,y);y+=55
            ink('HEADPHONES RECOMMENDED',99,758,14,GREY)
            if s.completed.size():ink('%s  /  3     ENDINGS'%s.completed.size(),1327,758,16,GREY,false,2)
        'pause':
            lines('H O U S E     2 9 3',96,108);ink('Paused',90,213,83,IVORY,true)
            ink(s.goal(),97,264,21,GREY)
            var y=308
            for pair in [['resume','Resume'],['journal','Field journal'],['help','How to play'],['steady','Camera     /     '+('Steady' if host.player.steady else 'Natural')],['mute','Sound     /     '+('Off' if host.audio.muted else 'On')],['checkpoint','Load checkpoint'],['title','Save and return to title']]:
                choice(pair[0],pair[1],94,y,410,47);y+=51
        'restart':
            lines('H O U S E     2 9 3',94,202);ink('Begin again?',90,301,74,IVORY,true)
            paragraph('Starting a new game replaces your current checkpoint. Your endings are kept.',96,363,495,22,GREY,false)
            choice('cancel','Go back',94,467);choice('replace','Begin a new game',94,523)
        'help':
            lines('CONTROLS',240,107);ink('How to play',235,192,68,IVORY,true)
            var rows=[['W A S D','Walk'],['Mouse  /  arrows','Look around'],['E  /  left click','Use, open or read'],['Hold E on a door','Ease it open or closed'],['Right click  /  Z','Look closely'],['F','Flashlight'],['C  /  Ctrl','Crouch'],['Shift','Walk faster'],['Tab  /  J','Journal and clues'],['H','Show objective and hint'],['B  /  M','Steady view  /  mute'],['F3','Performance'],['P','Pause'],['Esc','Pause or go back']]
            for i in rows.size():
                var x=239+(i/7)*499;var y=264+(i%7)*49
                rule(x,y-30,458);ink(rows[i][0],x,y,18,GOLD);ink(rows[i][1],x+183,y,18)
            paragraph('Progress saves after discoveries. All important sounds have written clues. Use the journal to review earlier finds.',240,626,915,19,GREY,false)
            choice('back','Back',235,701,227)
        'play':
            if host.hidden:return
            var bright=hover!=''
            draw_circle(Vector2(720,405),3.7 if bright else 2.4,Color(0,0,0,.72))
            draw_circle(Vector2(720,405),2.8 if bright else 1.6,Color(GOLD if bright else IVORY,.91 if bright else .6))
            if bright:
                var width=text.get_string_size(hover,HORIZONTAL_ALIGNMENT_LEFT,-1,19).x
                rect(720-(width+86)/2,439,width+86,43,Color(.018,.029,.03,.81))
                ink('E',720-width*.5-26,467,18,GOLD);ink(hover,720-width*.5+16,467,19)
            if status_life>0:
                var a=minf(1.,status_life*2.)
                ink(status,720,717,26,Color(IVORY,a),true,1)
            if caption_life>0:
                var span=text.get_string_size(caption,HORIZONTAL_ALIGNMENT_LEFT,-1,18).x
                rect(720-span*.5-20,745,span+40,36,Color(.014,.023,.026,.8));ink(caption,720,770,18,Color('c6d1d0'),false,1)
            if (s.seconds<13. or details) and not host.touch_mode:
                lines(s.chapter(),62,75);ink(s.goal(),61,119,34,IVORY,true)
                ink('E   Interact         F   Flashlight         Tab   Journal         Esc   Pause',64,161,17,GREY)
            if metrics!='':rect(913,21,508,36,Color(0,0,0,.76));ink(metrics,1408,45,16,IVORY,false,2)
            if host.shock>0:rect(-5,-5,1450,820,Color(.04,.013,.008,clampf(host.shock,0,.82)))
        'read','journal':
            var book=mode=='journal'
            var key=s.entries[index] if book else letter
            var page=s.JOURNAL[key]
            var x=610 if book else (714 if inspect_tex else 330)
            var width=638 if book else (594 if inspect_tex else 780)
            if book:
                lines('FIELD JOURNAL     /     %02d    OF    %02d'%[index+1,s.entries.size()],117,93)
                ink('Inventory',111,165,56,IVORY,true)
                var row=215
                var bag=s.bag()
                if not bag.size():ink('Empty',116,row,19,GREY)
                for k in bag:ink('•     '+k,116,row,20,IVORY);row+=34
                rule(117,507,371);ink('CURRENT OBJECTIVE',117,550,15,GOLD);paragraph(s.goal(),116,589,401,28,IVORY)
                choice('hint','Hide hint' if hint else 'Show hint',112,665,211)
            elif inspect_tex:
                draw_texture_rect(inspect_tex,Rect2(62,105,630,550),false)
                ink('DRAG TO TURN   /   SCROLL TO ZOOM',373,688,14,GREY,false,1)
            lines(s.chapter() if not book else 'EVIDENCE',x,159)
            ink(page[0],x-3,240,45 if page[0].length()>22 else 53,IVORY,true)
            rule(x,277,width)
            if book and hint:paragraph(s.hint(),x,334,width,27,GOLD)
            else:paragraph(page[1],x,334,width,26,IVORY,true,1.43)
            if book:
                choice('prev','‹   Previous',x,665,174);choice('next','Next   ›',x+193,665,157);choice('back','Close',x+width-159,665,159)
            else:choice('back','Continue',x,654,221)
        'tune','code':
            var tune=mode=='tune'
            lines('EAST BEDROOM' if tune else 'PANTRY',432,117)
            ink('The music box' if tune else 'The flour tin',427,203,64,IVORY,true)
            paragraph('Play four notes. Use 1, 2 and 3 or select a bell.' if tune else 'Four brass wheels. Enter the day, then the month.',432,253,615,21,GREY,false)
            for i in 4:
                var x=470+i*154
                var value=number[i] if i<number.length() else '·'
                if tune:value={'1':'Low','2':'Mid','3':'High'}.get(value,'·')
                ink(value,x+25,355,39,IVORY,true,1);rule(x-25,381,110,.52)
            if tune:
                for i in 3:choice(str(i+1),['1    Low','2    Middle','3    High'][i],423+203*i,431,181,60,true)
                ink('Step                       Bath                         Star',717,534,21,GREY,true,1)
            else:
                for i in 10:choice(str((i+1)%10),str((i+1)%10),422+i%5*121,416+(i/5)*60,108,50,true)
            ink(error,718,591,21,GOLD,false,1)
            choice('erase','Clear',422,630,150);choice('submit','Play' if tune else 'Unlock',603,630,196);choice('back','Back',838,630,159)
        'choice':
            lines('WEST BEDROOM   /   8.17 PM',343,148);ink('At the west window',338,248,72,IVORY,true)
            paragraph('My face is missing from the photograph. I hear my shoes on the wet concrete below. I can still choose where to aim the beam.',342,313,723,28)
            choice('dark','Hide the beam',340,432,665,58);choice('wait','Signal to the figure below',340,497,665,58)
            if s.secret():choice('together','Hold the negative against the flashlight',340,562,665,58)
            else:ink('One memory is incomplete. I can still look around.',360,599,19,GREY)
            choice('back','Step away',340,666,256)
        'end':
            var entry=s.ENDINGS[end]
            marks(335,137);lines('THE EIGHTH STEP      /      ENDING',333,215)
            ink(entry[0],327,301,65,IVORY,true);paragraph(entry[1],333,379,777,27)
            choice('continue','Return to the window',328,641,303);choice('title','Title screen',663,641,227)
            ink('House 293     /     %d of 3 endings found'%s.completed.size(),337,742,17,GREY)

func handle(e):
    if e is InputEventMouseMotion:
        mouse=(e.position-origin)/scale_ui
        for i in buttons.size():
            if buttons[i].has_point(mouse):selected=i
    if e is InputEventMouseButton and e.pressed and e.button_index==MOUSE_BUTTON_LEFT:
        mouse=(e.position-origin)/scale_ui
        for i in buttons.size():
            if buttons[i].has_point(mouse):choose.emit(actions[i]);return
    if e is InputEventKey and e.pressed and not e.echo:
        var code=e.keycode
        if code in [KEY_ESCAPE,KEY_TAB]:choose.emit('back');return
        if mode in ['code','tune']:
            if code>=KEY_0 and code<=KEY_9:choose.emit(str(code-KEY_0));return
            if code>=KEY_KP_0 and code<=KEY_KP_9:choose.emit(str(code-KEY_KP_0));return
            if code==KEY_BACKSPACE:number=number.left(-1);return
            if code in [KEY_ENTER,KEY_KP_ENTER] and number.length()==4:choose.emit('submit');return
        if mode=='journal':
            if code==KEY_H:choose.emit('hint');return
            if code in [KEY_LEFT,KEY_RIGHT]:choose.emit('prev' if code==KEY_LEFT else 'next');return
            if code==KEY_J:choose.emit('back');return
        if mode=='read' and code==KEY_E:choose.emit('back');return
        if actions.is_empty():return
        if code in [KEY_UP,KEY_DOWN,KEY_LEFT,KEY_RIGHT,KEY_W,KEY_S]:
            selected=posmod(selected+(-1 if code in [KEY_UP,KEY_LEFT,KEY_W] else 1),actions.size());return
        if code in [KEY_SPACE,KEY_ENTER,KEY_KP_ENTER,KEY_E]:choose.emit(actions[selected])
