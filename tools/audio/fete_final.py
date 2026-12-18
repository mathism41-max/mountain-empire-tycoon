# Musique de la Fete x2 (2026-12-18) : F3_piano_vif (piano 6 plus joyeux, elevenlabs_fete.py) accelere de 104 a 120 BPM,
# sans changer la hauteur, demarre juste avant la melodie. A : piano seul. B : le meme piano avec des mains qui tapent et
# des grelots poses sur ses temps. Cale sur l'impact de FETE_X2. Rien sur Roblox. Proprietaire : lead-luau-developer.
import os,subprocess,sys,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import coffre_piste_neuve as m
SR=m.SR; D=os.path.join(os.path.dirname(m.A),'fete-elevenlabs')
def dec(p,*af): return np.frombuffer(subprocess.run([m.FF,'-v','error','-i',p,*af,'-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,np.float32).reshape(-1,2).astype(float)
def flux(x,hop=256):
    y=x.mean(1); n=(len(y)-1024)//hop; w=np.hanning(1024); S=np.log1p(10*np.array([abs(np.fft.rfft(y[i*hop:i*hop+1024]*w)) for i in range(n)]))
    d=np.maximum(np.diff(S,axis=0),0); return d.sum(1),d[:,:6].sum(1),SR/hop
def beats(x):                                    # temps reperes un par un : suit un leger flottement du piano
    f,low,r=flux(x); P=.5*r; G=np.arange(0,P,1)
    best=max(((sum(f[int(g+k*p)] for k in range(int((len(f)-g)/p)-1)),g,p) for p in np.linspace(P*.97,P*1.03,61) for g in G))
    _,g,p=best; t=g; out=[]
    while t<len(f)-4:
        a=max(0,int(round(t))-4); j=a+int(np.argmax(f[a:a+9])); 
        if f[j]>np.median(f)*1.5: t+=.35*(j-t)
        out.append(t); t+=p
    b=np.array(out); L=[low[max(0,int(v)-2):int(v)+3].max() for v in b]; par=0 if np.mean(L[0::2])>np.mean(L[1::2]) else 1
    print('tempo',round(60*r/p,1),'temps',len(b),'basse pair/impair',round(np.mean(L[0::2]),1),round(np.mean(L[1::2]),1))
    return (b+2)/r,par                           # +2 trames : l'attaque est au milieu de la fenetre
def build():
    x=dec(os.path.join(D,'F3_piano_vif.mp3'),'-af','rubberband=tempo=1.154:transients=crisp'); b,par=beats(x)
    first=next(i for i,t in enumerate(b) if t>6 and i%2==par); t0=b[first]; s=int((t0-.012)*SR); y=x[s:].copy()
    y=m.fade(y[:int(46*SR)],1.5); y[:200]*=np.linspace(0,1,200)[:,None]; y/=abs(y).max()
    q=np.zeros((len(y),2)); rng=np.random.default_rng(3)
    cl=[m.norm(m.attack(m.load('fete_clap_v'+c))) for c in '23']; be=[m.norm(m.attack(m.load('fete_bells_v'+c))) for c in '23']
    for i,t in enumerate(b[first:]):
        at=t-t0+.012; k=i%2
        if at>44.5: break
        if i<4 and i>0: continue                 # la melodie entre d'abord, le groupe la rejoint
        def put(z,g): n=int(at*SR); e=min(len(z),len(q)-n); q[n:n+e]+=z[:e]*m.db(g+rng.uniform(-1.2,1.2))
        if k==1: put(cl[(i//2)%2],-8)
        put(m.band(be[i%2],None,8000),-17 if k else -14)
    B=y+m.band(q,180,9000)+m.verb(q,.9,5000,.18)[:len(q)]; B=np.tanh(B/abs(B).max()*1.25)/np.tanh(1.25)
    return m.norm(y)*.89,m.norm(B)*.89
def boucle():                                    # version A choisie (18/12, 23 h 48) : 16 mesures, fin et debut identiques
    x=dec(os.path.join(D,'F3_piano_vif.mp3'),'-af','rubberband=tempo=1.154:transients=crisp'); b,_=beats(x)
    a=int((b[16]-.012)*SR); e=int((b[80]-.012)*SR); w=int(.25*SR); r=x[a:a+w].mean(1)
    lag=max(range(-900,901),key=lambda d:float(np.dot(r,x[e+d:e+d+w].mean(1)))); e+=lag
    y=x[a:e].copy(); k=int(.05*SR); f=np.linspace(0,1,k)[:,None]; y[-k:]=y[-k:]*np.cos(f*np.pi/2)+x[a-k:a]*np.sin(f*np.pi/2)
    y*=.12/np.sqrt((y**2).mean()); y*=min(1,.95/abs(y).max())
    j=np.concatenate([y[-64:],y[:64]]); print('boucle',round(len(y)/SR,3),'s, calage',lag,'saut au raccord',round(abs(np.diff(j,axis=0)).max(),4),'saut courant',round(np.percentile(abs(np.diff(y,axis=0)),99),4))
    out=os.path.join(D,'fete_boucle.ogg'); subprocess.run([m.FF,'-y','-loglevel','error','-f','f32le','-ar',str(SR),'-ac','2','-i','-','-c:a','libvorbis','-q:a','6',out],input=y.astype(np.float32).tobytes(),check=True)
    z=dec(out); print('relu',round(len(z)/SR,3),'s'); return y
if __name__=='__main__':
    if sys.argv[1:]==['boucle']: boucle(); sys.exit()
    for n,y in zip(('FETE_A_piano','FETE_B_piano_et_mains'),build()):
        y=y*.12/np.sqrt((y**2).mean()) ; y*=min(1,.95/abs(y).max())
        subprocess.run([m.FF,'-y','-loglevel','error','-f','f32le','-ar',str(SR),'-ac','2','-i','-','-c:a','libmp3lame','-b:a','192k',os.path.join(D,n+'.mp3')],input=y.astype(np.float32).tobytes(),check=True)
        h=m.band(y,3000); print(n,round(len(y)/SR,1),'s pic',round(abs(y).max(),2),'aigus',round(20*np.log10(np.sqrt((h**2).mean())),1))
