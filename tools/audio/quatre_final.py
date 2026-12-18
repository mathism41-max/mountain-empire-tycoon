# 4 grands moments, un instrument chacun et aucun pop : piano, cors, orchestre et cloche, papier puis harpe.
# Ecoute : candidats/quatre-final/SONS_QUATRE.mp4. Rien sur Roblox, rien de branche. Usage : py -3 tools/audio/quatre_final.py
import os, subprocess, numpy as np, interface_final as u
m, SR = u.m, u.SR
def C(n, hi, b, fade):  # debut au premier son, aigus adoucis, fin fondue
    x = m.norm(m.attack(u.ld('quatre-elevenlabs/' + n + '.mp3'))); x = m.band(x, None, hi)[:int(b * SR)].copy()
    k = min(int(fade * SR), len(x)); x[-k:] *= np.linspace(1, 0, k)[:, None] ** 2; return x
def build():
    L, M = u.level, u.mix; cor = C('niveau_v1', 4000, 1.5, .7); appel = m.speed(cor, .75)[:int(.30 * SR)].copy()
    appel[-int(.12 * SR):] *= np.linspace(1, 0, int(.12 * SR))[:, None]  # note basse breve, puis la quarte au-dessus, tenue
    return {'etoile': L(C('etoile_v3', 6000, 1.9, .9), -17), 'niveau': L(M(1.75, (appel, 0, -3), (cor, .22, 0)), -18),
            'gros_moment': L(C('gros_v2', 5000, 2.8, 1.2), -15), 'cadeau_A': L(M(2.0, (C('papier_v1', 5000, .62, .12), 0, -9), (C('harpe_v2', 6000, 1.5, .8), .42, 0)), -18),
            'cadeau_B': L(C('cordes_v3', 6000, 1.2, .6), -18)}
TITLES = [('etoile', 'Nouvelle étoile', 'piano'), ('niveau', 'Niveau supérieur', 'cors de montagne'), ('gros_moment', 'Très gros moment', 'orchestre et cloche'), ('cadeau_A', 'Cadeau : A', 'papier qu’on ouvre, puis harpe'), ('cadeau_B', 'Cadeau : B', 'cordes pincées et grelots')]
SEUL = 'cadeau'  # 2e essai (créateur, 18/12) : les 3 autres sont validés et envoyés
if __name__ == '__main__':
    D = os.path.join(u.R, 'quatre-final'); os.makedirs(D, exist_ok=True); S = {k: v for k, v in build().items() if k.startswith(SEUL)}; Y = {}
    for n, x in S.items():
        subprocess.run([m.FF, '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '6', os.path.join(D, n + '.ogg')], input=x.astype(np.float32).tobytes(), check=True)
        y = Y[n] = u.ld('quatre-final/' + n + '.ogg'); e = abs(y).max(1); print(f"{n:12} {len(y)/SR:.2f} s pic {e.max():.2f} rms30 {20*np.log10(u.rms(y)):.0f} dB fin {20*np.log10(e[-441:].max()+1e-6):.0f} dB")
    t, cards, o = .6, [], []
    for n, a, b in [x for x in TITLES if x[0].startswith(SEUL)]:
        k = len(Y[n]) / SR; cards.append((t, t + 2 * k + 1.6, a, b)); o += [(t + .3, n), (t + .9 + k, n)]; t += 2 * k + 1.6
    m.L = int((t + .5) * SR); a = np.zeros((m.L, 2))
    for at, n in o: m.put(a, Y[n], at, 1)
    a = np.clip(a, -.98, .98); raw = os.path.join(D, 'x.f32'); a.astype(np.float32).tofile(raw); txt = []; vf = []
    for i, (b, c, *lines) in enumerate(cards):
        for j, s in enumerate((*lines, f'{i+1} / {len(cards)}')):
            q = os.path.join(D, f't{i}{j}.txt'); open(q, 'w', encoding='utf-8', newline='').write(s); txt.append(q)
            vf.append(f"drawtext=fontfile='C\\:/Windows/Fonts/segoeui{'b' if j == 0 else ''}.ttf':textfile=t{i}{j}.txt:expansion=none:fontsize={(62, 36, 28)[j]}:fontcolor={('0x3A2A1C', '0x8A6A48', '0x8A6A48')[j]}:x=(w-tw)/2:y=h*{(.40, .54, .72)[j]}:enable='between(t,{b:.2f},{c:.2f})'")
    out = os.path.join(D, 'SON_CADEAU_2.mp4')
    subprocess.run([m.FF, '-y', '-loglevel', 'error', '-f', 'lavfi', '-i', f'color=c=0xF6ECD8:s=1280x720:r=30:d={t+.5:.2f}', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', raw, '-vf', ','.join(vf), '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '20', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '224k', '-shortest', '-movflags', '+faststart', out], check=True, cwd=D)
    for q in txt + [raw]: os.remove(q)
    print(out, round(t, 1), 's, pic', round(abs(a).max(), 2))
