# Sons de l'interface : 7 sons d'une meme famille (le rond du "bop", le bois, le papier du carnet), mixes a partir de
# interface-elevenlabs. Ecoute : candidats/interface-final (wav -> ogg). Avec <video> <debut epoch s> <journal json>
# <sortie mp4> : pose chaque son sur l'instant note en jeu. Rien sur Roblox.
import sys, os, json, subprocess, numpy as np
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import coffre_piste_neuve as m
SR = m.SR; R = os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', '..', 'assets', 'audio', 'candidats')
def ld(p): return np.frombuffer(subprocess.run([m.FF, '-v', 'error', '-i', os.path.join(R, p), '-ac', '2', '-ar', str(SR), '-f', 'f32le', '-'], capture_output=True).stdout, np.float32).reshape(-1, 2).astype(float)
def A(n, a=0, b=None):  # morceau du fichier, coupe a l'attaque
    x = ld('interface-elevenlabs/' + n + '.mp3'); x = x[int(a * SR):int(b * SR) if b else None]; return m.norm(m.attack(x))
def glide(x, p0, p1):   # hauteur qui glisse de p0 a p1 pendant le son
    n = len(x); pos = np.cumsum(np.linspace(p0, p1, int(n / min(p0, p1)))); pos = pos[pos < n - 1]
    return np.stack([np.interp(pos, np.arange(n), x[:, c]) for c in (0, 1)], 1)
def mix(sec, *parts):
    o = np.zeros((int(sec * SR), 2))
    for x, t, g in parts: i = int(t * SR); k = min(len(x), len(o) - i); o[i:i + k] += x[:k] * m.db(g)
    return m.fade(o, min(.04, sec / 4))
rms = lambda x: np.sqrt(np.convolve((x ** 2).mean(1), np.ones(1323) / 1323, 'same').max())  # 30 ms les plus forts
def level(x, db): x = x * m.db(db) / rms(x); p = abs(x).max(); return x * min(1, .9 / p)
bop = m.norm(ld('coffres-final/bop_1.ogg')); pop = A('confirm_v3'); tap = m.band(A('move_v2', .15), 250)
tap2 = m.band(A('move_v1', .15), 250)
def build():
    page, page2 = m.band(A('tab_v3', .11, .30), 350, 9000), m.band(A('tab_v2', .0, .32), 500, 7000)
    book = m.band(A('open_v2', .06, .40), 180, 9000); thump = m.speed(A('close_v2', .08, .25), 1.9)
    k1, k2 = A('refuse_v3', .02, .20), A('refuse_v3', .22, .42)
    return {
        'ui_valider': level(mix(.16, (glide(pop, 2.3, 2.9), 0, 0), (bop, 0, -7), (tap, 0, -12)), -17),
        'ui_retour': level(mix(.16, (glide(pop, 2.3, 1.6), 0, 0), (tap2, 0, -10)), -19),
        'ui_bouger': level(mix(.06, (tap2, 0, 0), (glide(pop, 3.2, 3.2), 0, -10)), -25),
        'ui_onglet': level(mix(.20, (page, 0, 0), (tap, .002, -8), (glide(pop, 2.6, 2.6), .002, -12)), -20),
        'ui_ouvrir': level(mix(.34, (glide(pop, 1.8, 2.6), 0, -3), (book, 0, -2), (page, .07, -9)), -19),
        'ui_fermer': level(mix(.22, (page2, 0, -5), (thump, .045, 0), (glide(pop, 2.2, 1.5), .045, -5)), -19),
        'ui_refus': level(mix(.30, (m.band(m.speed(k1, 1.25), 110, 5000), 0, 0), (m.band(m.speed(k2, 1.05), 110, 5000), .11, -1)), -18),
    }
if __name__ == '__main__':
    S = build(); D = os.path.join(R, 'interface-final'); os.makedirs(D, exist_ok=True)
    for n, x in S.items():
        subprocess.run([m.FF, '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '6', os.path.join(D, n + '.ogg')], input=x.astype(np.float32).tobytes(), check=True)
        y = ld('interface-final/' + n + '.ogg'); e = abs(y).max(1); F = (abs(np.fft.rfft(y.mean(1), 44100)) ** 2); f = np.arange(len(F))
        print(f"{n:11} {len(y)/SR*1000:4.0f} ms pic {e.max():.2f} rms30 {20*np.log10(rms(y)):.0f} dB depart {np.argmax(e>e.max()*.2)/44.1:3.0f} ms centre {(F*f).sum()/F.sum():5.0f} <200Hz {100*F[:200].sum()/F.sum():3.0f} %")
    if len(sys.argv) > 1:
        vid, t0, log, out = sys.argv[1], float(sys.argv[2]), json.load(open(sys.argv[3])), sys.argv[4]
        dur = float(subprocess.run([m.FF.replace('ffmpeg.exe', 'ffprobe.exe'), '-v', 'error', '-show_entries', 'format=duration', '-of', 'csv=p=0', vid], capture_output=True, text=True).stdout)
        m.L = int(dur * SR); o = np.zeros((m.L, 2))
        for t, n in log:
            if 0 <= t - t0 < dur: m.put(o, S[n], t - t0)
        o = np.tanh(o * 1.6) * .9; raw = out + '.f32'; o.astype(np.float32).tofile(raw)
        subprocess.run([m.FF, '-y', '-loglevel', 'error', '-i', vid, '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', raw, '-map', '0:v', '-map', '1:a', '-vf', 'scale=1280:-2,fps=30', '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '22', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '224k', '-shortest', '-movflags', '+faststart', out], check=True); os.remove(raw); print(out, round(dur, 1), 's, pic', round(abs(o).max(), 2))
