extends RefCounted
## One copy of each clue for the 3D prompt, inspection view and journal.
const LABEL={
    'front':'Front door','study':'Study door','bath':'Washroom door','pantry':'Pantry door','nursery':'West bedroom','bedroom':'East bedroom',
    'notice':'Read the notice','clock':'Grandfather clock','portrait':'Crayon drawing','setting':'The fourth place',
    'tv':'Dusty television','rocker':'Rocking chair','mantel':'Mantel clock','family':'Family photograph','porchbear':'Porch bear','roadbear':'Rain-soaked bear','bike':'Bent bicycle',
    'calendar':'October calendar','tin':'Pantry lockbox','drawer':'Desk drawer','letter':'Letter to Robin','transcript':'Handwritten transcript','cassette':'Side A',
    'tallclock':'The other clock','mirror':'Clouded mirror','duck':'Rubber duck','alarm':'Bedside alarm','music':'Music box','map':'Pencil rubbing','keepsake':'Portrait under the window','sash':'Look down at the road','last':'Folded drawing'}
const JOURNAL={
    'begin':['The day before demolition','The demolition crew will be here at first light. I have one night to bring back the last recording of my sister Nell.\n\nThey pulled the meter in 1986. I brought a flashlight. In the pale light behind the glass, someone just drew the curtain back.'],
    'eight':['Seven steps','I counted each of the seven concrete treads. As I stopped at the top, a shoe came down hard on the other side of the door.'],
    'roadbear':['One of a pair','The seam behind its ear has split. Under the stuffing I find a strip of red gingham with a name embroidered in green.\n\nNELL.  I put it in my pocket.'],
    'bike':['One wheel still turns','Half a playing card is clipped to the spokes. We used to race the long way home, just to hear the noise it made.'],
    'porchbear':['A patch of gingham','A red ribbon is still tied around its wrist. A paper label reads ROBIN. Nell and I were given identical bears. Mine was always the dry one.'],
    'notice':['The last notice','The date of demolition has been moved forward. A familiar hand has written on the back.\n\n“Robin, I left the study key in the pantry tin. Use the day we marked on the kitchen calendar. Day first, then month. Two digits each.”'],
    'portrait':['Two houses','A child has drawn the same house on both sides of a sheet. On the back all the windows face inward. Eight heavy pencil marks lead to the door.'],
    'clock':['The hall clock','The pendulum is missing. Somewhere deep inside, a spring releases every time I blink. The hands read 8:17.'],
    'setting':['An extra setting','Four cups, laid out exactly as they were on my last morning here. One of them is full of muddy water. I remember there were three of us at breakfast.'],
    'calendar':['October 1986','Tuesday is crossed out. Monday the SIXTH is circled in red pencil. Someone has cut every page after October out of the calendar.\n\nIn the margin, in my own handwriting, “Day first. Month second.”'],
    'tin':['A brass key','Inside the flour tin is a long brass key. Its ivory tag reads STUDY. Beneath it lies a stained receipt for a tape recorder and a dozen blank cassettes.'],
    'tv':['In the glass','The power cord has been cut off at the case. I run my thumb across the dust on the glass. A smaller handprint appears in the smear, palm against palm, on the other side.'],
    'rocker':['A worn runner','The floor under the chair is worn right through to pale wood. There is a strip of tape wound around the left runner. It has my name written on it backwards.'],
    'mantel':['The first place','There are three tiny brass bells under the face of the clock. The lowest is engraved with a porch step. The middle one has a picture of a bath. The highest has a little star.'],
    'family':['First summer, 1978','Nell and I took turns operating the shutter. I remember Dad lifting her to reach the button.\n\nI peel back the photograph. A fourth face is pressed into the paper beneath it. I keep the negative.'],
    'letter':['If you come back','Robin,\n\nI have listened to the tape every night since you left. The visitor learns by copying us. First our shoes, then our voices. I heard you reciting the alphabet behind the stairs while you were asleep upstairs.\n\nFind the tape. Match it to the transcript on my desk. And if it knows the tune, change the last note.\n\nDad'],
    'cassette':['Side A   /   October 6','Two tiny initials on the cassette. R and N. The reels still turn. There is a matching number on the transcript beside the books.'],
    'transcript':['The counting game','Dad wrote down every sound. Seven steps. Silence. A stranger makes the eighth step. Dad whispers, “The music box in the east bedroom opens the west room.”\n\nNell sings HIGH, LOW, MIDDLE, HIGH. Then Dad says, “For the real key, finish LOW instead.”\n\nThe catch on the washroom door releases upstairs.'],
    'tallclock':['Eight seventeen','This clock has no hands. On the inside of its door someone has pinned a note. “The house can hold a minute for years. The only way out is to let someone else arrive.”'],
    'mirror':['The silver backing','A word has been scratched into the silver. I have to look past my own shoulder to read it.\n\nSTAY.\n\nFor an instant my reflection has company.'],
    'duck':['A name underneath','There is a small iron winding key rattling about inside the duck. The handle is shaped like the star on Nell’s music box.'],
    'alarm':['The bedside alarm','It starts ticking from 8:17 as soon as I touch it. Under the clock, a tiny piece of paper. “The house always copies the last note.”'],
    'music':['A key with no teeth','The last note rings through the floor. A little bone key slides out of the music box. In the hall, wood shifts against wood. The west bedroom is waiting.'],
    'map':['A rubbing of the lock','Nell traced the carving on the music box. A star, a step, a bath, and another star. Someone has rubbed the last star out and drawn a step in its place.'],
    'last':['An unfinished portrait','Two bears, a strip of film and a torch. “Bring both of us back, Robin. Hold the picture over your torch. You can leave together if you can still tell us apart.”'],
    'sash':['The other arrival','Down on the road, someone wearing my coat walks towards the porch. We raise our hands at the same time.\n\nI watch myself stop in front of the house. Now I understand who made the eighth step.']}
const ENDINGS={
    'dark':['I    /    The one who left','I switch off my flashlight. The stranger on the road turns and runs. The porch steps grow quiet.\n\nAt sunrise the crew finds an empty house and a cassette still warm to the touch. On the last inch of tape a girl is asking me to come back.'],
    'wait':['II    /    The keeper','I aim the beam at the road. My other self climbs to the porch. I put my foot down on the bedroom floor. Eight.\n\nYears pass between that sound and the turn of the handle. I have time to learn every name scratched into this window.'],
    'together':['III    /    The last recording','I line up the two names behind the negative. The beam passes through a fourth figure and burns it out of the picture.\n\nOutside, Nell is sitting on the kerb. We carry the bears home before the rain begins. This time there are only seven steps.']}
const REQUIRED=['notice','calendar','tin','cassette','transcript','duck','music','sash']
const EXTRA=['roadbear','porchbear','family','last']
var flags={}
var entries=[]
var seconds=0.
var completed=[]
var elapsed=0.
var region='road'
var flash=false
var heard=false
var haunt=0.
var next_echo=0
var sound_at=0.
var queue=[]
var visitor=0.
var reveal=false
var delay=0.
var player_trail=[]
var answer=''
var incorrect=0
var note_idx=0
var last_seen=''

func reset():
    flags.clear();entries.clear();seconds=0.;elapsed=0.;region='road';queue.clear();visitor=0.;reveal=false;next_echo=0;delay=0.;answer='';incorrect=0;player_trail.clear();last_seen='';remember('begin')

func remember(k):
    if flags.has(k):return false
    flags[k]=true
    if JOURNAL.has(k):entries.append(k)
    return true

func next():
    if not flags.has('inside'):return 'front'
    for k in REQUIRED:
        if k in ['notice','calendar'] and flags.has('tin'):continue
        if not flags.has(k):return k
    return 'keepsake'

func goal():
    return {'front':'Enter House 293','notice':'Read the notice beneath the stairs','calendar':'Find the marked day','tin':'Open the pantry tin','cassette':'Search the study desk','transcript':'Match the tape to the transcript','duck':'Find the winding key','music':'Play Nell’s tune','sash':'Look out of the west bedroom','keepsake':'Examine the portrait by the window'}[next()]

func hint():
    return {'front':'Pass the bike on its right. Turn left at the bin. Press E at the door, then walk inside.',
    'notice':'Find the notice pinned against the wooden side of the stairs, opposite the dining table.',
    'calendar':'Walk around the foot of the stairs into the kitchen. Look at the calendar on the refrigerator door.',
    'tin':'Open the pantry beside the refrigerator. The tin is on the narrow table. Enter the day and month as four digits.',
    'cassette':'The study opens off the living room, beyond the dining table. Stand back as you open the desk drawer and look inside.',
    'transcript':'Read the paper on the stack of books on the right side of the desk.',
    'duck':'Climb the stairs. Open the washroom off the landing and look in the basin below the mirror.',
    'music':'Pass the basin and boxes to the bedroom at the far end. Look on the floor beside the daybed. The transcript gives the tune and its changed last note.',
    'sash':'Return past the sink to the top of the stairs. Use the west bedroom key. Look through the small window above the nightstand.',
    'keepsake':'Examine the photograph on the nightstand. The drawing on the little stool explains how to unlock the third choice.'}[next()]

func bag():
    var items=[]
    for pair in [['tin','Study key'],['cassette','Cassette'],['duck','Winding key'],['music','Bone key'],['roadbear','Nell’s ribbon'],['porchbear','Robin’s label'],['family','Negative'],['last','Drawing']]:
        if flags.has(pair[0]):items.append(pair[1])
    return items
func secret():
    for k in EXTRA:
        if not flags.has(k):return false
    return true
func locked(k):
    var prereq={'study':'tin','bath':'transcript','bedroom':'transcript','nursery':'music'}
    return prereq.has(k) and not flags.has(prereq[k])
func progress():
    var n=0
    for k in REQUIRED:
        if flags.has(k):n+=1
    return n
func chapter():
    if flags.has('music'):return 'IV    /    The visitor'
    if flags.has('transcript'):return 'III    /    The wrong note'
    if flags.has('tin'):return 'II    /    Side A'
    return 'I    /    The empty house'