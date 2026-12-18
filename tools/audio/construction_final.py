# Sons acheter / construire / ameliorer : meme famille de pops ronds que l'interface validee le 18/12.
# Ecoute : candidats/construction-final. Rien sur Roblox. Usage : py -3 tools/audio/construction_final.py
import os, subprocess, numpy as np, interface_final as u
m, SR = u.m, u.SR
def C(n, a=0, b=None):
    x = u.ld('construction-elevenlabs/' + n + '.mp3'); x = x[int(a * SR):int(b * SR) if b else None]; return m.norm(m.attack(x))
low = lambda x, hi: m.band(m.band(x, None, hi), None, hi)
def build():
    pop, bop, g = u.pop, u.bop, u.glide
    note = low(C('ready_v3', 0, .42), 5000); thud = low(C('place_v3'), 3000)
    P = lambda r: low(g(pop, r, r * 1.22), 4500); N = lambda r: g(note, r, r)
    return {
        'acheter': u.level(u.mix(.42, (P(1.7), 0, -2), (P(2.4), .085, 0), (N(1.5), .085, -9)), -16),
        'poser': u.level(u.mix(.34, (thud, 0, 0), (low(g(pop, 1.5, 1.2), 3500), .012, -4)), -16),
        # En jeu, le batiment apparait en UNE image (vu le 18/12) : choc des le depart, aucune montee avant.
        'batiment': u.level(u.mix(.62, (thud, 0, 0), (P(1.4), .0, -3), (P(2.1), .10, -3), (N(1.5), .10, -10)), -15),
        # Ameliorer : le nouveau batiment arrive environ 0,4 s apres l'appui ; la 3e note et le choc tombent dessus.
        'ameliorer': u.level(u.mix(.85, (P(1.6), 0, -5), (P(2.016), .20, -3), (P(2.4), .40, 0), (thud, .40, -2), (N(1.5), .40, -8), (N(2.0), .46, -13)), -15),
        'plaque_prete': u.level(u.mix(.40, (N(1.0), 0, 0), (P(2.0), 0, -7)), -21),
        'plaque_nouvelle': u.level(u.mix(.46, (P(1.5), 0, -3), (N(1.0), .09, -3), (P(2.0), .09, -3)), -19),
    }
if __name__ == '__main__':
    D = os.path.join(u.R, 'construction-final'); os.makedirs(D, exist_ok=True)
    for n, x in build().items():
        subprocess.run([m.FF, '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '6', os.path.join(D, n + '.ogg')], input=x.astype(np.float32).tobytes(), check=True)
        y = u.ld('construction-final/' + n + '.ogg'); s = y.mean(1); F = abs(np.fft.rfft(s)) ** 2; f = np.fft.rfftfreq(len(s), 1 / SR); e = abs(y).max(1)
        d = np.diff(s); print(f"{n:16} {len(y)/SR*1000:4.0f} ms pic {e.max():.2f} rms30 {20*np.log10(u.rms(y)):.0f} dB centre {(F*f).sum()/F.sum():5.0f} <150Hz {100*F[f<150].sum()/F.sum():3.0f} % >4k {100*F[f>4000].sum()/F.sum():.2f} % fin {20*np.log10(e[-441:].max()+1e-6):.0f} dB")
