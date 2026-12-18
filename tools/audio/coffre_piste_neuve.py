# Essai de mixage de l'ouverture des coffres en UNE piste continue (2026-12-18, retour du createur : sons "pas relies").
# Entrees : couches lay_* et sons choisis de assets/audio/candidats/coffres-elevenlabs, videos commun.mp4 et
# legendaire.mp4 filmees en Play dans le dossier de travail O. Sorties : COFFRE_PISTE_*.mp4 (ecoute). Rien sur Roblox.
import subprocess,os,numpy as np
from concurrent.futures import ThreadPoolExecutor
SR=44100
FF=os.path.join(os.environ['LOCALAPPDATA'],'Microsoft/WinGet/Links/ffmpeg.exe')
A=r'C:\Users\Mathis\Documents\MountainEmpireTycoon\assets\audio\candidats\coffres-elevenlabs'
O=r'C:\Users\Mathis\AppData\Local\Temp\claude\s\526653866160\scratchpad\ouverture'
L=0
db=lambda d:10**(d/20)
C={}
def load(n):
    if n not in C:
        r=subprocess.run([FF,'-v','error','-i',f'{A}\\{n}.mp3','-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout
        C[n]=np.frombuffer(r,np.float32).reshape(-1,2).astype(float)
    return C[n].copy()
def speed(x,p):
    i=np.arange(0,len(x)-1,p); return np.stack([np.interp(i,np.arange(len(x)),x[:,c]) for c in (0,1)],1)
def band(x,lo=None,hi=None):
    n=len(x)+SR//10; F=np.fft.rfft(x,n,axis=0); f=np.fft.rfftfreq(n,1/SR)[:,None]; H=np.ones_like(f)
    if lo: H=H*(1/np.sqrt(1+(lo/np.maximum(f,1))**4))
    if hi: H=H*(1/np.sqrt(1+(f/hi)**4))
    return np.fft.irfft(F*H,n,axis=0)[:len(x)]
def attack(x,mode='on'):                       # coupe avant l'attaque : depart immediat
    m=abs(x).max(1); e=np.convolve(m,np.ones(220)/220,'same')
    i=int(np.argmax(e)) if mode=='peak' else int(np.argmax(e>e.max()*.25))
    i=max(0,i-int(.008*SR)); y=x[i:].copy(); k=min(len(y),int(.004*SR)); y[:k]*=np.linspace(0,1,k)[:,None]; return y
def norm(x): return x/abs(x).max()
def fade(x,s):
    k=min(len(x),int(s*SR)); x[-k:]*=(np.linspace(1,0,k)**2)[:,None]; return x
def width(x,w): m=x.mean(1,keepdims=True); return m+(x-m)*w
rng=np.random.default_rng(7)
def verb(x,sec,hi,wet):                         # grande grotte : queue diffuse calculee ici
    n=int(sec*SR); ir=rng.standard_normal((n,2))*np.exp(-6.9*np.arange(n)/n)[:,None]; ir=band(ir,250,hi); ir[:int(.018*SR)]=0; ir/=np.sqrt((ir**2).sum(0))
    N=len(x)+n; return wet*np.fft.irfft(np.fft.rfft(x,N,axis=0)*np.fft.rfft(ir,N,axis=0),N,axis=0)
def put(b,x,t,g=0):
    i=int(t*SR); n=min(len(x),L-i); b[i:i+n]+=x[:n]*db(g)
def endat_old(b,x,t,g):                             # monte et s'arrete net a t
    e=np.abs(x).max(1); k=int(np.argmax(np.convolve(e,np.ones(2000)/2000,'same')))+int(.05*SR); x=x[:k]; put(b,x[-int(t*SR):],t-len(x)/SR,g)

def endat(b,x,t,g,ln=None):
    e=np.abs(x).max(1); k=int(np.argmax(np.convolve(e,np.ones(2000)/2000,'same')))+int(.05*SR); x=x[:k]
    if ln: n=min(len(x),int(ln*SR)); x=x[-n:].copy(); x*=(np.linspace(0,1,n)**2)[:,None]
    m=min(int(.03*SR),len(x)); x[-m:]*=np.linspace(1,0,m)[:,None]; put(b,x,t-len(x)/SR,g)
def harm(x,g=-9): return band(np.tanh(norm(x)*3),120,1400)*db(g)   # la basse reste audible sur une tele
def tension(): return norm(norm(band(load('new_tension_v1'),110,6000))+.5*norm(load('new_tension_v1')))
def shift(i):                                    # changement de rarete : une vague de glace traverse la grotte
    o=np.zeros((int(3*SR),2))
    def a(x,g,at=0): k=int(at*SR); n=min(len(x),len(o)-k); o[k:k+n]+=x[:n]*db(g)
    b=norm(attack(load('new_shift_v3'))); a(b,-7+i); a(harm(b),-7+i)
    a(speed(norm(attack(load('new_shift_big_v1'))),1.08-.08*i),-6+.7*i)
    if i>1: a(norm(attack(load('new_shift_big_v2'))),-9+i)
    a(band(speed(norm(attack(load('lay_crystal_v3'),'peak')),.72-.05*i),300,9000),-13+i,.03)
    n=int((1.1+.2*i)*SR); w=band(speed(norm(load('lay_sparkle_v2')),.55),700,7500)[int(.5*SR):][:n]; n=len(w)
    p=np.linspace(.15,.85,n)*np.pi/2; m=w.mean(1)*np.sin(np.linspace(0,np.pi,n))**.7*1.4; a(np.stack([m*np.cos(p),m*np.sin(p)],1),-9+i,.05)
    return o
CF={
 'commun':dict(dur=10.2,drop=.975,hit=1.436,sh=((1.937,-15),(2.812,-12),(3.311,-9)),pal=((3.479,0),),op=5.187,sil=.42,rl=1.25,dark=None,
   boom=('lay_boom_v3',1.25,-8),cry=[('lay_crystal_v1',1.1,-6)],air=-15,hitg=-14,spk=[('lay_sparkle_v1',.75,-11,.1)],rev=(1.8,8000,.35),spl=2.6,master=.72),
 'legendaire':dict(dur=20.3,drop=.918,hit=1.377,sh=((1.880,-15),(2.795,-12),(3.296,-9)),pal=((3.422,0),(4.924,2),(6.549,4)),dark=(8.549,9.927),op=13.718,sil=.5,rl=2.7,
   boom=('lay_boom_v3',.78,-1.5),cry=[('lay_crystal_v3',.85,-5),('lay_crystal_v1',.66,-7),('lay_crystal_v2',1,-10)],air=-6,hitg=-7,spk=[('lay_sparkle_v3',.6,-12,.08),('lay_sparkle_v1',.5,-12,.6),('lay_sparkle_v2',.8,-17,1.6)],rev=(4.2,8000,.5),spl=6,master=.92)}
def mk(name):
    global L
    v=CF[name]; L=int(v['dur']*SR); t=np.arange(L)/SR; op=v['op']; cut=op-v['sil']
    bed=np.zeros((L,2)); dry=np.zeros((L,2))
    for n,g,on in (('new_bed_v2',-11,.8),('new_bed_v3',-15,v['hit'])):
        x=load(n); x=np.tile(x,(L//len(x)+1,1))[:L]; bed+=x*db(g)*np.clip((t-on)/.6,0,1)[:,None]
    # la grotte gronde de plus en plus du choc jusqu'a la coupure : c'est ce qui relie tout
    bed*=np.interp(t,[v['hit'],v['hit']+.5,cut],[.5,.7,1.7])[:,None]
    if v['dark']:                                # lumiere coupee : tout retombe, presque rien, puis ca repart
        a,b=v['dark']; bed*=np.interp(t,[a-.1,a+.7,b-.5,b],[1,.16,.16,1])[:,None]
        d=norm(attack(load('new_dark_v1'))); put(dry,d,a,-5); put(dry,harm(d),a,-7); put(dry,band(speed(norm(attack(load('lay_shake_v2'))),.75),90,2500),a,-13)
        x=tension()[:int(1.1*SR)]; put(dry,fade(x*np.linspace(.2,1,len(x))[:,None],.3),a+.35,-24)
        put(dry,norm(attack(load('new_light_v1'))),b,-5); put(dry,norm(attack(load('new_light_v2'))),b,-9); put(dry,shift(3),b,-3)
    x=norm(load('new_fall_v2'))[:int((v['hit']-v['drop']+.12)*SR)].copy(); x*=(np.linspace(.1,1,len(x))**1.3)[:,None]; put(dry,fade(x,.1),v['drop']-.08,-9)
    x=norm(attack(load('lay_land_v2'))); put(dry,x,v['hit'],-6); put(dry,norm(attack(load('lay_land_v1'))),v['hit'],-9)
    put(dry,fade(norm(attack(load('lay_crystal_v2'),'peak'))[:int(.8*SR)],.6),v['hit']+.02,-20)
    for i,(tt,g) in enumerate(v['sh']): put(dry,speed(norm(attack(load(('lay_shake_v1','lay_shake_v2','lay_shake_v1')[i]))),1+.05*i),tt,g)
    for i,(tt,p) in enumerate(v['pal']):
        if i:
            n=int(.9*SR); x=tension()[int(.1*SR):int(.1*SR)+n]*(np.linspace(0,1,n)**2)[:,None]; put(dry,fade(x,.05),tt-.9,-19+i)
        put(dry,shift(i),tt,-5+.8*i)
    endat(dry,speed(norm(load('lay_riser_energy_v3')),1),cut,-9,v['rl']); endat(dry,speed(norm(load('lay_riser_ice_v2')),1),cut,-9,v['rl'])
    n=int(min(v['rl'],1.5)*SR); x=tension()[:n]*(np.linspace(0,1,n)**2)[:,None]; put(dry,x,cut-len(x)/SR,-12)
    y=bed+dry+verb(dry,2.2,5000,.22)[:L]
    # silence : coupure nette de l'image du coffre, il ne reste qu'un fond d'air a peine audible
    gate=np.interp(t,[cut-.015,cut+.05,op-.001,op],[1,.012,.004,0]); y*=gate[:,None]*db(3.5 if v['dark'] else 0)
    hit=np.zeros((int(6*SR),2))
    def h(x,g,at=0): i=int(at*SR); n=min(len(x),len(hit)-i); hit[i:i+n]+=x[:n]*db(g)
    k,p,g=v['boom']; boom=norm(speed(norm(attack(load(k))),p)); h(boom,g); h(band(np.tanh(boom*3),110,900),g-9)
    h(band(norm(attack(load('lay_shake_v2'))),90,3500),v['hitg'])
    for i,(n,p,g) in enumerate(v['cry']): h(width(speed(norm(attack(load(n),'peak')),p),1.3),g,.012*i)
    h(fade(norm(attack(load('lay_air_v3'),'peak')),.5),v['air'],.004)
    o=np.zeros((L,2)); put(o,hit,op); put(o,verb(band(hit,180),*v['rev']),op)
    for n,p,g,at in v['spk']:
        x=band(width(speed(norm(load(n)),p),1.5),900,8500)[:int(v['spl']*SR)]; x=fade(x,v['spl']*.6); put(o,x,op+at,g); put(o,verb(x,v['rev'][0],7000,.35),op+at,g)
    c=load('new_bed_v2'); c=np.tile(c,(L//len(c)+1,1))[:L]; o+=c*db(-15)*np.clip((t-op-.8)/2,0,1)[:,None]
    y=(y+o)*np.interp(t,[v['dur']-.9,v['dur']],[1,0])[:,None]
    pk=abs(y).max(); y=np.tanh(y/pk*1.5)/np.tanh(1.5)*v['master']
    raw=f'{O}\\{name}.f32'; y.astype(np.float32).tofile(raw); out=f'{O}\\COFFRE_NEUF_{name.upper()}.mp4'
    subprocess.run([FF,'-y','-loglevel','error','-ss','0.55','-i',f'{O}\\{name}.mp4','-f','f32le','-ar',str(SR),'-ac','2','-ss','0.55','-i',raw,'-map','0:v','-map','1:a','-vf','scale=1280:-2,fps=30','-t',str(v['dur']-.55),'-c:v','libx264','-preset','veryfast','-crf','22','-pix_fmt','yuv420p','-c:a','aac','-b:a','224k','-movflags','+faststart',out],check=True)
    subprocess.run([FF,'-y','-loglevel','error','-f','f32le','-ar',str(SR),'-ac','2','-i',raw,'-lavfi','aformat=channel_layouts=mono,asplit[a][b];[a]showspectrumpic=s=1400x220:legend=0:scale=log:fscale=log:start=30:stop=16000[x];[b]showwavespic=s=1400x110[w];[x]format=rgb24[x2];[w]format=rgb24[w2];[x2][w2]vstack','-frames:v','1',f'{O}\\p_{name}.png'],check=True)
    q=lambda a,c:round(20*np.log10(np.sqrt((y[int(a*SR):int(c*SR)]**2).mean())+1e-6),1)
    print(name,'choc',q(v['hit'],v['hit']+.3),'palier',[float(q(a,a+.4)) for a,_ in v['pal']],'montee',q(cut-.4,cut),'silence',q(cut+.08,op-.01),'impact',q(op,op+.4),'traine',q(op+1,op+2),q(op+3,op+4),'noir',q(v['dark'][0]+.8,v['dark'][1]-.4) if v['dark'] else '-')
for n in CF: mk(n)
subprocess.run([FF,'-y','-loglevel','error','-i',O+r'\p_commun.png','-i',O+r'\p_legendaire.png','-filter_complex','vstack=inputs=2',O+r'\p.png'],check=True)
