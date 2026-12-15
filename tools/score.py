from pathlib import Path
from scipy.signal import butter,sosfilt
import numpy as np,wave
rng=np.random.default_rng(2937);rate=48000;D=Path('game/sfx')
def save(k,y,amp=.68):
    y[-1200:]*=np.linspace(1,0,1200)
    with wave.open(str(D/(k+'.wav')),'wb') as wav:
        wav.setparams((1,2,rate,0,'NONE',''));wav.writeframes((y*(32760*amp/abs(y).max())).astype('<i2').tobytes())
def new(s):
    global t;t=np.arange(round(s*rate))/rate;return np.zeros_like(t)
def env(a,l,r=.006):
    x=np.maximum(0,t-a);return (1-np.exp(-x/r))*np.exp(-x/l)
def osc(f):return np.sin(2*np.pi*f*t)
def hiss(lo,hi):
    y=sosfilt(butter(2,[lo,hi],fs=rate,btype='band',output='sos'),rng.normal(0,1,len(t)));return y/y.std()
for mode in ['wood','tile']:
    for j in range(5):
        y=new(.79);hard=mode=='tile';at=rng.uniform(.062,.104);f=rng.uniform(84,127)
        y+=(env(.003,.042)+env(at,.069)*.55)*(hiss(45,230)+.6*osc(f));y+=hiss(700,3106)*(env(.002,.016)+env(at,.03))*(.52 if hard else .239)
        if not hard:
            y+=env(.003,.133)*(.49*osc(f)+.22*osc(f*2.047)+.14*osc(471))
            if j%2==1:y+=env(.067,.117,.04)*osc(605+50*np.cos(t*17))*(.32+.19*osc(20))
        else:y+=np.roll(y,5310)*.19+np.roll(y,8468)*.08
        save(mode+str(j),y,.62)
y=new(2.83);y+=env(.03,.29)*hiss(50,128)+env(.091,.147)*hiss(80,400)*.43+env(.02,.402)*osc(71)*.7+env(.08,.82)*osc(41)*.73+env(.142,.72,.18)*osc(244+17*np.sin(t*3))*.139;save('eight',y,.89)
y=new(1.97);y+=env(0,.036)*hiss(150,800)+env(.086,.02)*hiss(88,1333)+env(.114,.15)*osc(72)
for f in [167,333,639,1050]:y+=osc(f+np.sin(t*6)*5)*env(.117,.409,.136)*(.68+.27*osc(29)+.21*osc(17))*.18
y+=env(.61,.24)*hiss(64,266)*.21;save('hinge',y)
y=new(.76);y+=env(.02,.052)*hiss(45,313)+env(.074,.133)*osc(101)+env(.26,.03)*hiss(220,940)*.45;save('latch',y)
y=new(2.81)
for a in [.02,.311,.527,1.39,1.673,1.933]:
    for f,v in [(951,.69),(1420,.27),(1864,.33),(2398,.15),(2573,.13)]:y+=osc(f+rng.uniform(-14,14))*v*env(a,.112,.0015)
    y+=env(a,.044)*hiss(644,3197)*.21
save('phone',y)
y=new(.55);y+=hiss(624,2964)*(env(.004,.019)+env(.104,.015)*.6)+env(.017,.061)*hiss(121,302);save('click',y,.53)
y=new(2.91);y+=hiss(623,5344)*.33+hiss(53,205)*.45+.25*osc(59.96);y*=np.sin(t*np.pi/2.91)**.5;save('static',y,.51)
y=new(4.7);y+=hiss(40,127)*env(.2,1.1,.36)+osc(43)*env(.15,1.474,.336);y+=hiss(301,1184)*(.38*env(.1,.541,.49)+.28*env(2.1,.63,.32))*osc(4.7);save('breath',y,.52)
y=new(7.6);y+=env(.1,2.63,.54)*hiss(32,120)+.507*env(1.22,1.47)*hiss(55,133)+.42*env(2.4,2.04,.068)*hiss(52,166);save('thunder',y)
y=new(1.632)
for a in [.044,.44,.94]:y+=env(a,.14)*np.sin(6.28*np.maximum(0,t-a)*(954+1277*np.maximum(0,t-a)))*.44+env(a,.058)*hiss(1547,2852)*.24
save('drip',y,.44)
for j,f in enumerate([329.63,493.88,659.26]):
    y=new(2.8)
    for r,g in [(1,1),(2.007,.29),(4.19,.107),(5.436,.07)]:y+=g*osc(f*r)*env(.006,.42/r**.32,.001)
    y+=.22*env(.002,.024)*hiss(906,3805);save('bell'+str(j),y,.59)
for name,sec in [('home',23),('undertow',19),('rewind',5.8),('echo',4.35)]:
    y=new(sec)
    if name=='home':
        y+=hiss(66,130)*.18+hiss(320,531)*.042+hiss(1213,4116)*.011
        for a in [2.,3.3,9.61,15.3,21.1]:y+=env(a,.148,.006)*hiss(131,424)*.14+env(a,.359)*osc(135.19)*.091
    if name=='undertow':
        for f in [38.6,41.2,55.,61.735,110,110.74,164.83,245.6,247.19,331.1]:y+=osc(f)*(.56+.44*osc(rng.uniform(.05,.19)))*(39/f)**.81
        y+=.08*hiss(99,308)*(.6+.4*osc(.46))
    if name=='rewind':
        y+=.27*hiss(600,4212)+.18*hiss(72,219)+osc(175+40*t+8*osc(.4))*.4; y*=env(.04,4.2,.13)
    if name=='echo':
        for i in range(7):y+=(env(.17+.422*i,.1)*hiss(45,144)+env(.22+.422*i,.067)*osc(113))*.55
        y+=.036*hiss(644,2754)+.14*osc(58)*env(2.95,1.264,.23)
    y[:4800]*=np.linspace(0,1,4800);y[-7200:]*=np.linspace(1,0,7200);save(name,y,.65)