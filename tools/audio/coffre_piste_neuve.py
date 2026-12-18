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
GAMME=(0,2,4,7,9,12)                            # demi-tons : un cran plus haut a chaque rarete (commun .. divin)
def shift(i):                                    # changement de rarete (18/12) : choc grave, puis une note de verre ronde
    o=np.zeros((int(3*SR),2))
    def a(x,g,at=0): k=int(at*SR); n=min(len(x),len(o)-k); o[k:k+n]+=x[:n]*db(g)
    b=norm(attack(load('new_shift_v3'))); a(b,-7+i); a(harm(b),-9+i)
    a(band(speed(norm(attack(load('new_shift_big_v1'))),1.0),None,1800),-9+.7*i)
    if i>1: a(band(norm(attack(load('new_shift_big_v2'))),None,1800),-10+i)
    p=.74*2**(GAMME[min(i,5)]/12)                # 400 Hz au commun, 800 Hz au divin : plus d'eclats de cristal aigus
    a(band(speed(norm(attack(load('tier_glass_v2'))),p),None,2500),-4+.4*i,.01)
    a(width(band(speed(norm(attack(load('tier_glass_v3'))),p*.4981),None,2500),1.4),-11+.4*i,.02)
    return o
CF={
 'commun':dict(dur=10.2,drop=.975,hit=1.436,sh=((1.937,-15),(2.812,-12),(3.311,-9)),pal=((3.479,0),),op=5.187,sil=.42,rl=1.25,dark=None,
   boom=('lay_boom_v3',1.25,-8),cry=[('lay_crystal_v1',1.1,-6)],air=-15,hitg=-14,spk=[('lay_sparkle_v1',.75,-11,.1)],rev=(1.8,8000,.35),spl=2.6,master=.72),
 'legendaire':dict(dur=20.3,drop=.918,hit=1.377,sh=((1.880,-15),(2.795,-12),(3.296,-9)),pal=((3.422,0),(4.924,2),(6.549,4)),dark=(8.549,9.927),op=13.718,sil=.5,rl=2.7,
   boom=('lay_boom_v3',.78,-1.5),cry=[('lay_crystal_v3',.85,-5),('lay_crystal_v1',.66,-7),('lay_crystal_v2',1,-10)],air=-6,hitg=-7,spk=[('lay_sparkle_v3',.6,-12,.08),('lay_sparkle_v1',.5,-12,.6),('lay_sparkle_v2',.8,-17,1.6)],rev=(4.2,8000,.5),spl=6,master=.92),
 'rare':dict(dur=12.0,drop=.948,hit=1.408,sh=((1.908,-15),(2.782,-12),(3.282,-9)),pal=((3.450,0),(4.952,2)),op=6.538,sil=.42,rl=1.4,dark=None,
   boom=('lay_boom_v3',1.1,-6),cry=[('lay_crystal_v1',1,-6),('lay_crystal_v3',1.1,-10)],air=-12,hitg=-12,spk=[('lay_sparkle_v1',.7,-11,.1),('lay_sparkle_v3',.8,-16,.5)],rev=(2.4,8000,.4),spl=3.4,master=.78),
 'epic':dict(dur=14.6,drop=.897,hit=1.355,sh=((1.854,-15),(2.730,-12),(3.230,-9)),pal=((3.397,0),(4.898,2),(6.690,4)),op=9.107,sil=.46,rl=1.8,dark=None,
   boom=('lay_boom_v3',.95,-4),cry=[('lay_crystal_v3',.95,-5),('lay_crystal_v1',.85,-7)],air=-9,hitg=-10,spk=[('lay_sparkle_v3',.7,-12,.08),('lay_sparkle_v1',.6,-12,.5)],rev=(3.2,8000,.45),spl=4.6,master=.85),
 'mythique':dict(dur=28.2,drop=.919,hit=1.376,sh=((1.877,-15),(2.794,-12),(3.294,-9)),pal=((3.419,0),(5.337,1.5),(7.545,3),(10.129,4.5)),dark=(13.129,14.550),op=21.318,sil=.6,rl=2.9,
   boom=('lay_boom_v3',.68,0),cry=[('lay_crystal_v3',.75,-4),('lay_crystal_v1',.58,-6),('lay_crystal_v2',.9,-9)],air=-4,hitg=-5,spk=[('lay_sparkle_v3',.5,-11,.08),('lay_sparkle_v1',.45,-11,.7),('lay_sparkle_v2',.7,-15,1.8)],rev=(5.2,8000,.55),spl=6.5,master=.94),
}
# Divin et Limite : la grotte explose (op), sommet dans les nuages, portes, puis l'objet sort de la porte (op2).
for _n,_p,_d,_op,_do,_pk,_o2 in (('divin',(3.423,4.924,6.515,8.518,10.942),(12.317,13.734),15.942,24.941,30.925,31.430),('limite',(3.423,4.923,6.548,8.548,10.924),(12.339,13.715),15.921,24.922,30.921,31.422)):
    CF[_n]=dict(CF['mythique'],dur=44.2,drop=.922,hit=1.380,sh=((1.880,-15),(2.797,-12),(3.297,-9)),pal=tuple((p,1.1*i) for i,p in enumerate(_p)),dark=_d,op=_op,sil=.22,rl=1.6,spk=[],doors=_do,pick=_pk,op2=_o2,reveal=_o2+9.5,master=.95)
# Compteur "1 sur X" : un clic a CHAQUE changement du chiffre vu a l'image (40 ms au moins entre deux). En jeu, c'est le
# code qui declenche ce clic a chaque changement ; ici on rejoue les memes instants pour la video d'ecoute.
def ticks(name):
    v=CF[name]; out=[]
    def climb(a,b,t0,t1,ease,first):
        last=None if first else round(a); prev=-1
        for k in range(int((t1-t0)*24)+2):
            t=t0+k/24; x=min(1,max(0,(t-t0)/(t1-t0))); x=1-(1-x)**3 if ease=='out' else .5-.5*np.cos(np.pi*x)
            n=int(a*(b/a)**x+.5)
            if n!=last and t-prev>=.04:
                if last is not None: out.append((t,x,rang))
                prev=t
            last=n
    V=[10,40,129,375,1200,5000]; a=1; rang=-1
    P=[p for p,_ in v['pal']]+([v['dark'][1]] if v['dark'] else [])
    W=V[:5]+[25000 if name=='limite' else 5000]
    for i,p in enumerate(P):
        rang=i; nx=P[i+1] if i+1<len(P) else v['op']
        climb(a,W[i],p,p+min(.6,(nx-p)*.8),'out',False); a=W[i]
    fin=dict(commun=10,rare=40,epic=129,legendaire=375,mythique=1200,divin=5000,limite=25000)[name]
    st=v.get('op2'); st=st+4.5 if st else v['op']; en=dict(commun=1.8,rare=2.4,epic=2.8,legendaire=3.2,mythique=3.6).get(name)
    rang=-1; climb(1,fin,st,v['reveal'] if en is None else st+en,'io',True); return out
def clicks(name):
    o=np.zeros((L,2)); c=norm(band(attack(load('new_click_v2'),'peak'),900,9000))[:int(.07*SR)]; c=norm(fade(c.copy(),.05))
    # montee : clics plus graves, qui montent avec la rarete (18/12) ; compteur final inchange
    for t,x,r in ticks(name): put(o,speed(c,2**((-3+8*x if r<0 else -12+GAMME[r]*.75+2*x)/12)),t,CLICK+(5 if r<0 else -3))
    return o
CLICK=-12
def blast(o,v,op):                              # l'impact : choc, grave, glace, air, puis la trainee
    hit=np.zeros((int(6*SR),2))
    def h(x,g,at=0): i=int(at*SR); n=min(len(x),len(hit)-i); hit[i:i+n]+=x[:n]*db(g)
    k,p,g=v['boom']; boom=norm(speed(norm(attack(load(k))),p)); h(boom,g); h(band(np.tanh(boom*3),110,900),g-9)
    h(band(norm(attack(load('lay_shake_v2'))),90,3500),v['hitg'])
    for i,(n,p,g) in enumerate(v['cry']): h(width(speed(norm(attack(load(n),'peak')),p),1.3),g,.012*i)
    h(fade(norm(attack(load('lay_air_v3'),'peak')),.5),v['air'],.004)
    if 'op2' in v and op==v['op']: h(norm(attack(load('new_shatter_v1'))),-2); h(harm(norm(attack(load('new_shatter_v3')))),-3)
    put(o,hit,op); put(o,verb(band(hit,180),*v['rev']),op)
    for n,p,g,at in v['spk']:
        x=band(width(speed(norm(load(n)),p),1.5),900,8500)[:int(v['spl']*SR)]; x=fade(x,v['spl']*.6); put(o,x,op+at,g); put(o,verb(x,v['rev'][0],7000,.35),op+at,g)
def summit(o,v,t):
    # Sommet : le vent large remplace la grotte, les portes sortent de la neige, puis courte retenue et la porte s'ouvre.
    op,do,pk,o2,rv=v['op'],v['doors'],v['pick'],v['op2'],v['reveal']
    s=load('new_sky_v2'); k=SR; w=np.linspace(0,1,k)[:,None]; m=s[:-k].copy(); m[:k]=m[:k]*np.sqrt(w)+s[-k:]*np.sqrt(1-w); s=np.tile(m,(L//len(m)+1,1))[:L]
    o+=norm(s)*db(-17)*np.interp(t,[op+.9,op+3,pk-.5,pk+.1,o2-.1,o2+.6,v['dur']],[0,1,1.1,.25,.12,1,.8])[:,None]
    d=norm(attack(load('new_doors_v2'))); put(o,d,do,-9); put(o,harm(d),do,-10)
    put(o,norm(attack(load('lay_shake_v1'))),pk,-10); put(o,harm(norm(attack(load('lay_shake_v2')))),pk,-12)
    n=int(2.2*SR); x=tension()[:n]; n=len(x); put(o,fade(x*(np.linspace(0,1,n)**2)[:,None],.05),pk-n/SR,-21)
    w2=dict(v,spk=CF['mythique']['spk'],op2=None); w2.pop('op2'); blast(o,w2,o2); put(o,norm(attack(load('new_gate_v1'))),o2,-7)
    # l'objet avance, le chiffre grimpe : une nappe de glace monte avec lui et se pose quand il s'arrete
    n=int((rv-o2-4)*SR); x=band(speed(norm(load('new_bed_v3')),.8),200,6000); x=np.tile(x,(n//len(x)+1,1))[:n]; x=norm(x)*(np.linspace(0,1,n)**1.6)[:,None]; put(o,fade(x,.35),rv-n/SR,-15)
    x=width(speed(norm(attack(load('lay_crystal_v1'),'peak')),.7),1.4); put(o,x,rv,-11); put(o,verb(x,4.5,8000,.5),rv,-11); put(o,harm(norm(attack(load('lay_land_v2')))),rv,-9)
    x=band(width(speed(norm(load('lay_sparkle_v3')),.55),1.5),900,8500); put(o,fade(x,2),rv+.1,-14)
def mix(name):                                   # la piste seule, sans les clics du compteur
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
        put(dry,band(norm(attack(load('new_light_v1'))),None,2200),b,-6); put(dry,band(norm(attack(load('new_light_v2'))),None,2200),b,-10); put(dry,shift(len(v['pal'])),b,-3)
    x=norm(load('new_fall_v2'))[:int((v['hit']-v['drop']+.12)*SR)].copy(); x*=(np.linspace(.1,1,len(x))**1.3)[:,None]; put(dry,fade(x,.1),v['drop']-.08,-9)
    x=norm(attack(load('lay_land_v2'))); put(dry,x,v['hit'],-6); put(dry,norm(attack(load('lay_land_v1'))),v['hit'],-9)
    put(dry,fade(norm(attack(load('lay_crystal_v2'),'peak'))[:int(.8*SR)],.6),v['hit']+.02,-20)
    for i,(tt,g) in enumerate(v['sh']): put(dry,speed(norm(attack(load(('lay_shake_v1','lay_shake_v2','lay_shake_v1')[i]))),1+.05*i),tt,g)
    for i,(tt,p) in enumerate(v['pal']):
        if i:
            n=int(.9*SR); x=tension()[int(.1*SR):int(.1*SR)+n]*(np.linspace(0,1,n)**2)[:,None]; put(dry,fade(x,.05),tt-.9,-19+i)
        put(dry,shift(i),tt,-5+.8*i)
    endat(dry,speed(norm(load('lay_riser_energy_v3')),1),cut,-9,v['rl']); endat(dry,speed(norm(load('lay_riser_ice_v2')),1),cut,-9,v['rl'])
    if 'op2' in v: put(dry,fade(norm(load('new_cracks_v1')),.1),v['dark'][1]+.05,-8); put(dry,harm(norm(load('new_cracks_v2'))),v['dark'][1]+.05,-6)
    n=int(min(v['rl'],1.5)*SR); x=tension()[:n]*(np.linspace(0,1,n)**2)[:,None]; put(dry,x,cut-len(x)/SR,-12)
    y=bed+dry+verb(dry,2.2,5000,.22)[:L]
    # silence : coupure nette de l'image du coffre, il ne reste qu'un fond d'air a peine audible
    gate=np.interp(t,[cut-.015,cut+.05,op-.001,op],[1,.012,.004,0]); y*=gate[:,None]*db(3.5 if v['dark'] else 0)
    o=np.zeros((L,2)); blast(o,v,op)
    if 'op2' in v: summit(o,v,t)
    c=load('new_bed_v2'); c=np.tile(c,(L//len(c)+1,1))[:L]; o+=c*db(-15)*np.clip((t-op-.8)/2,0,1)[:,None]
    y=(y+o)*np.interp(t,[v['dur']-.9,v['dur']],[1,0])[:,None]
    pk=abs(y).max(); y=np.tanh(y/pk*1.5)/np.tanh(1.5)*v['master']
    return y
def mk(name):
    y=mix(name); v=CF[name]; op=v['op']; cut=op-v['sil']
    ref=f'{O}\\{name}.f32'
    if name in ('commun','legendaire') and os.path.exists(ref+'.ok'): print('ecart avec la piste validee',abs(y-np.fromfile(ref+'.ok',np.float32).reshape(-1,2)).max())
    ck=clicks(name); hf=lambda x:np.sqrt((band(x,4000)**2).mean()); tk=ticks(name); y+=ck
    print(name,len(tk),'clics, pic total',abs(y).max().round(3))
    raw=f'{O}\\{name}.f32'; y.astype(np.float32).tofile(raw); out=f'{O}\\COFFRE_CLICS_{name.upper()}.mp4'
    src=f'{O}\\{name}_full.mp4'; src=src if os.path.exists(src) else f'{O}\\{name}.mp4'
    subprocess.run([FF,'-y','-loglevel','error','-ss','0.55','-i',src,'-f','f32le','-ar',str(SR),'-ac','2','-ss','0.55','-i',raw,'-map','0:v','-map','1:a','-vf','scale=1280:-2,fps=30','-t',str(v['dur']-.55),'-c:v','libx264','-preset','veryfast','-crf','22','-pix_fmt','yuv420p','-c:a','aac','-b:a','224k','-movflags','+faststart',out],check=True)
    subprocess.run([FF,'-y','-loglevel','error','-f','f32le','-ar',str(SR),'-ac','2','-i',raw,'-lavfi','aformat=channel_layouts=mono,asplit[a][b];[a]showspectrumpic=s=1400x220:legend=0:scale=log:fscale=log:start=30:stop=16000[x];[b]showwavespic=s=1400x110[w];[x]format=rgb24[x2];[w]format=rgb24[w2];[x2][w2]vstack','-frames:v','1',f'{O}\\p_{name}.png'],check=True)
    q=lambda a,c:round(20*np.log10(np.sqrt((y[int(a*SR):int(c*SR)]**2).mean())+1e-6),1)
    print(name,'choc',q(v['hit'],v['hit']+.3),'palier',[float(q(a,a+.4)) for a,_ in v['pal']],'montee',q(cut-.4,cut),'silence',q(cut+.08,op-.01),'impact',q(op,op+.4),'traine',q(op+1,op+2),q(op+3,op+4),'noir',q(v['dark'][0]+.8,v['dark'][1]-.4) if v['dark'] else '-')
# Pistes pour le jeu : sans clic, calees sur les instants du jeu (Timeline : secondes depuis l'appui), coupees la ou le
# joueur peut changer le deroule (Passer, choix de la porte). Divin et Limite partagent les memes pour l'instant.
JEU=r'C:\Users\Mathis\Documents\MountainEmpireTycoon\assets\audio\candidats\coffres-final'
OP=dict(commun=4.70,rare=6.10,epic=8.70,legendaire=13.30,mythique=20.90,divin=15.50)
def enc(y,n):
    y=np.clip(y,-1,1).astype(np.float32); out=f'{JEU}\\{n}.ogg'
    subprocess.run([FF,'-y','-loglevel','error','-f','f32le','-ar',str(SR),'-ac','2','-i','-','-c:a','libvorbis','-q:a','6',out],input=y.tobytes(),check=True)
    r=subprocess.run([FF,'-v','error','-i',out,'-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout; z=np.frombuffer(r,np.float32).reshape(-1,2)
    m=abs(z).max(1); print(f'{n:20s} {len(z)/SR:6.2f} s  pic {m.max():.2f}  depart {int(np.argmax(m>m.max()*.1))/SR*1000:5.0f} ms  {os.path.getsize(out)//1024} Ko')
def piece(y,a,b,fin,debut=.002):
    x=y[int(a*SR):int(b*SR)].copy(); k=int(debut*SR); x[:k]*=np.linspace(0,1,k)[:,None]; return fade(x,fin)
def export():
    os.makedirs(JEU,exist_ok=True)
    for name,op in OP.items():
        src=CF[name]; d=src['op']-op; v=dict(src)
        for k in ('dur','drop','hit','op','doors','pick','op2','reveal'):
            if k in v: v[k]-=d
        for k in ('sh','pal'): v[k]=tuple((t-d,g) for t,g in v[k])
        if v['dark']: v['dark']=tuple(t-d for t in v['dark'])
        CF[name]=v; y=mix(name); CF[name]=src
        enc(piece(y,0,op,.004),f'{name}_montee')
        if name=='divin':
            enc(piece(y,op,v['pick'],.12),'divin_sommet'); enc(piece(y,v['pick'],v['dur'],.3,.012),'divin_porte')
        else: enc(piece(y,op,v['dur'],.3),f'{name}_ouverture')
    c=norm(band(attack(load('new_click_v2'),'peak'),900,9000))[:int(.07*SR)]; enc(norm(fade(c.copy(),.05))*.5,'clic')
    B=os.path.join(os.path.dirname(JEU),'bop-paiement')
    for n in ('bop_1','bop_2','bop_3','bop_4','bop_5','caisse_maison'):
        r=subprocess.run([FF,'-v','error','-i',f'{B}\\{n}.mp3','-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout; enc(np.frombuffer(r,np.float32).reshape(-1,2),n)
if __name__=='__main__':
    import sys
    if sys.argv[1:]==['export']: export(); sys.exit()
    for n in (sys.argv[1:] or CF): mk(n)
