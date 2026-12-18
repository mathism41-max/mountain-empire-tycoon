# "Bop" du paiement (demande du createur, 18/12) : 5 variantes tres proches du pop valide, caisse refaite maison avec le
# meme caractere que l'ancienne, hauteur qui monte quand les paiements s'enchainent. Video d'ecoute ; rien sur Roblox.
# Usage : py -3 tools/audio/bop_paiement.py <video brute> <debut epoch ms> <dossier de sortie>
import sys,os,subprocess,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__)))
import coffre_piste_neuve as m
VID,T0,O=sys.argv[1],int(sys.argv[2])/1000,sys.argv[3]
SR=m.SR; R=os.path.join(os.path.dirname(os.path.abspath(__file__)),'..','..','assets','audio'); DST=os.path.join(R,'candidats','bop-paiement'); os.makedirs(DST,exist_ok=True)
def ld(p): return np.frombuffer(subprocess.run([m.FF,'-v','error','-i',os.path.join(R,p),'-ac','2','-ar',str(SR),'-f','f32le','-'],capture_output=True).stdout,np.float32).reshape(-1,2).astype(float)
def save(n,x): subprocess.run([m.FF,'-y','-loglevel','error','-f','f32le','-ar',str(SR),'-ac','2','-i','-','-c:a','libmp3lame','-b:a','192k',os.path.join(DST,n+'.mp3')],input=x.astype(np.float32).tobytes(),check=True)
pop=m.norm(ld('candidats/gestes-elevenlabs/pop_v2.mp3'))
# cinq freres du meme pop : hauteur, rondeur et longueur a peine differentes
POPS=[]
for p,lo,hi,g in ((1,0,0,0),(1.018,0,2600,.12),(.984,0,1500,.12),(1.03,220,0,.15),(.97,0,900,.15)):
    x=m.speed(pop,p); y=m.band(x,lo or None,hi or None) if (lo or hi) else x; POPS.append(.8*m.norm(x*(1-g)+y*g))
# caisse : le "clac" mecanique (cash2 v2) + les pieces (cash v3), puis la couleur (bandes larges) de l'ancienne
old=m.norm(ld('choisis/encaissement_cash_register.ogg')); n=int(1.3*SR)
def at(x,s): y=np.zeros((n,2)); i=int(s*SR); k=min(len(x),n-i); y[i:i+k]=x[:k]; return y
A=lambda f:m.norm(m.attack(ld('candidats/coffres-elevenlabs/'+f+'.mp3')))
c=at(A('new_cash2_v2'),0)+.55*at(m.speed(A('new_cash_v3'),.86),.05)+.3*at(m.speed(A('new_cash_v1'),.8),.02)
Fr=np.fft.rfftfreq(n,1/SR); edges=[80,250,500,1000,2000,4000,7000,11000,16000]; ctr=np.sqrt(np.array(edges[:-1])*edges[1:])
def lev(x): P=(abs(np.fft.rfft(x[:n],n,axis=0))**2).sum(1); return np.array([P[(Fr>=a)&(Fr<b)].sum()+1e-9 for a,b in zip(edges,edges[1:])])
d=lev(old)/lev(old).sum()/(lev(c)/lev(c).sum()); g=np.clip(10*np.log10(d),-14,14)
H=10**(np.interp(np.log(np.maximum(Fr,1)),np.log(ctr),g)/20); cash=np.fft.irfft(np.fft.rfft(c,n,axis=0)*H[:,None],n,axis=0); cash=.8*m.norm(m.fade(cash,.25))
for i,x in enumerate(POPS): save(f'bop_{i+1}',x)
save('caisse_maison',cash)
pr=lambda x:[int(round(v)) for v in 100*lev(x)/lev(x).sum()]; ev=lambda x:[round(float(20*np.log10(np.sqrt((x[i:i+4410]**2).mean())+1e-5))) for i in range(0,min(len(x),n)-4400,4410)]
print('bandes ancienne',pr(old),'\n       maison  ',pr(cash)); print('forme ancienne',ev(old),'\n      maison  ',ev(cash))
S=ld('candidats/gestes-elevenlabs/stamp_v1.mp3') if os.path.exists(os.path.join(R,'candidats/gestes-elevenlabs/stamp_v1.mp3')) else None
# instants vus a l'image (journal du Play) : coups de tampon, puis paiements
B=1797613600
stamps=[(8.506,1),(9.223,1.08),(10.363,1.16)]; pays=[(8.673,0),(9.392,0),(10.492,1)]+[(t,1) for t in (14.921,16.853,18.786,21.115,21.540,21.960,22.382,22.804,23.265,23.725,24.145,24.607,25.068)]
dur=float(subprocess.run([m.FF.replace('ffmpeg.exe','ffprobe.exe'),'-v','error','-show_entries','format=duration','-of','csv=p=0',VID],capture_output=True,text=True).stdout); m.L=int(dur*SR); o=np.zeros((m.L,2)); off=B-T0
for t,p in stamps:
    if S is not None: m.put(o,m.speed(m.norm(S),p),t+off,-5)
rng=np.random.default_rng(3); last=-9; combo=0; prev=-1
for t,reg in pays:
    combo=combo+1 if t-last<1.2 else 0; last=t
    k=rng.choice([i for i in range(5) if i!=prev]); prev=k
    m.put(o,m.speed(POPS[k],2**(min(combo,9)*.8/12)*(1+rng.uniform(-.012,.012))),t+off,0)          # +0,8 demi-ton par paiement enchaine
    if reg: m.put(o,m.speed(cash,1+rng.uniform(-.015,.015)),t+off,-7-min(combo,4)*1.5)              # la caisse s'efface un peu dans un combo
o=np.tanh(o*1.1)*.85; raw=os.path.join(O,'bop.f32'); o.astype(np.float32).tofile(raw)
a=stamps[0][0]+off-1; out=os.path.join(O,'BOP_PAIEMENT.mp4')
subprocess.run([m.FF,'-y','-loglevel','error','-ss',str(a),'-i',VID,'-f','f32le','-ar',str(SR),'-ac','2','-ss',str(a),'-i',raw,'-map','0:v','-map','1:a','-vf','scale=1280:-2,fps=30','-c:v','libx264','-preset','veryfast','-crf','22','-pix_fmt','yuv420p','-c:a','aac','-b:a','224k','-shortest','-movflags','+faststart',out],check=True); print('pic',abs(o).max(),out,a)
