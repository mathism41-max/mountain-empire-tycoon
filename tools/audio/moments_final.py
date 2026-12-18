# Sons des moments : composes avec le pop, la note et le choc valides le 18/12, plus quelques bruits de moments-elevenlabs.
# Melodies faites avec UNE seule note a hauteurs justes (do re mi sol la do), donc jamais fausses entre elles.
# Ecoute : candidats/moments-final et SONS_MOMENTS.mp4. Rien sur Roblox, rien de branche. Usage : py -3 tools/audio/moments_final.py
import os, subprocess, numpy as np, interface_final as u
m, SR = u.m, u.SR
def C(p, a=0, b=None):
    x = u.ld(p + '.mp3'); x = x[int(a * SR):int(b * SR) if b else None]; return m.norm(m.attack(x))
low = lambda x, hi: m.band(m.band(x, None, hi), None, hi)
def gen(n, hi, a=0, b=None, r=1.0):  # bruit genere, adouci en haut comme le reste de la famille
    return m.norm(low(m.speed(C('moments-elevenlabs/' + n, a, b), r), hi))
def build():
    pop, g = u.pop, u.glide
    note = low(C('construction-elevenlabs/ready_v3', 0, .42), 5000); thud = low(C('construction-elevenlabs/place_v3'), 3000)
    P = lambda r: low(g(pop, r, r * 1.22), 4500); D = lambda r: low(g(pop, r * 1.25, r * .8), 3500); N = lambda r: g(note, r, r)
    DO, RE, MI, SOL, LA, DO2, MI2, SOL2 = 1, 9 / 8, 5 / 4, 3 / 2, 5 / 3, 2, 5 / 2, 3
    run = lambda seq, step, t0=0, gn=0: [q for i, r in enumerate(seq) for q in ((N(r), t0 + i * step, gn - 3), (P(1.5 * r), t0 + i * step, gn - 5))]
    chord = lambda t, gn=0: [(N(DO), t, gn - 2), (N(MI), t + .012, gn - 4), (N(SOL), t + .024, gn - 4), (N(DO2), t + .036, gn - 3)]
    L, M = u.level, u.mix
    return {
        'etoile_A': L(M(.85, *run((DO, MI, SOL), .10), *chord(.32, 1)), -17),
        'etoile_B': L(M(1.1, (gen('star_v3', 3500), 0, 0)), -17),
        'niveau_A': L(M(1.1, *run((DO, RE, MI, SOL, LA), .085), *chord(.45, 2), (thud, .45, -6)), -16),
        'niveau_B': L(M(1.2, (gen('level_v3', 5000), 0, 0)), -16),
        'gros_moment_A': L(M(1.5, *run((DO, MI, SOL), .10), *chord(.34, 1), (thud, .34, -5), *run((LA, SOL), .12, .62, -2), *chord(.88, 3), (N(MI2), .92, -5), (thud, .88, -4)), -15),
        'gros_moment_B': L(M(1.5, (gen('fanfare_v2', 5000), 0, 0), (P(2.0), 0, -8)), -15),
        'cadeau': L(M(.75, (gen('gift_v3', 4500, 0, .32), 0, 0), (N(MI), .16, -7), (N(SOL), .24, -7), (N(DO2), .32, -6)), -17),
        'prime': L(M(.6, (P(1.8), 0, -3), (P(2.4), .09, -1), (N(SOL), .09, -6), (N(DO2), .19, -5)), -17),
        'competence': L(M(.65, (P(1.5), 0, -3), (N(DO), .0, -7), (N(SOL), .10, -5), (N(DO2), .20, -4), (P(2.6), .20, -7)), -17),
        'station_ouverte': L(M(1.5, (gen('bell_v1', 3200, r=.42), 0, 0), (N(DO), 0, -4), (gen('bell_v1', 3200, r=.42), .48, -2), (N(SOL), .48, -5)), -17),
        'embauche': L(M(.6, (gen('hire_v1', 3500), 0, 0), (P(2.1), .34, -2)), -17),
        'boost_oui': L(M(.55, (gen('whoosh_v2', 2500), 0, -4), (P(1.6), .02, -3), (P(2.0), .11, -2), (P(2.6), .20, 0)), -17),
        'boost_fin': L(M(.42, (D(2.0), 0, -2), (D(1.5), .11, -1)), -20),
        'conseil': L(M(.40, (N(SOL), 0, 0)), -24),
        'annonce': L(M(.65, (N(SOL), 0, -1), (N(DO2), .15, 0)), -21),
        'demolir': L(M(.5, (D(1.9), 0, -2), (D(1.4), .10, -1), (gen('hop_v2', 2500), .20, 0), (thud, .20, -5)), -17),
        'piste_damee': L(M(.7, (gen('whoosh_v3', 2500), 0, -6), (N(DO), .16, -4), (N(SOL), .26, -4), (P(2.2), .26, -4)), -18),
        'couleurs': L(M(.34, (P(1.9), 0, -2), (P(2.3), .06, -3), (P(1.7), .12, -2)), -19),
        'piece': L(M(.20, (P(3.0), 0, 0), (N(MI2), .02, -8)), -22),
        'petit_geste': L(M(.09, (u.tap2, 0, 0), (P(2.6), 0, -5)), -23),
        'sac': L(M(.18, (P(1.4), 0, 0), (u.tap, 0, -10)), -20),
        'maintien': L(M(.56, *[(P(1.2 + .16 * i), .52 * (1 - (1 - i / 9) ** 1.4), -9 + i) for i in range(9)]), -22),
        'saut_neige': L(M(.28, (gen('hop_v2', 2500), 0, 0)), -21),
        'telesiege': L(M(1.4, (gen('lift_v1', 2200), 0, 0)), -24),
    }
TITLES = [('etoile_A', 'Nouvelle étoile : A'), ('etoile_B', 'Nouvelle étoile : B'), ('niveau_A', 'Niveau supérieur : A'), ('niveau_B', 'Niveau supérieur : B'),
    ('gros_moment_A', 'Très gros moment : A'), ('gros_moment_B', 'Très gros moment : B'), ('cadeau', 'Cadeau'), ('prime', 'Prime reçue'), ('competence', 'Nouvelle compétence'),
    ('station_ouverte', 'La station ouvre (cloche)'), ('embauche', 'Employé embauché'), ('boost_oui', 'Boost activé'), ('boost_fin', 'Boost terminé'), ('demolir', 'Démolir'),
    ('piste_damee', 'Piste damée'), ('couleurs', 'Changer les couleurs'), ('piece', 'Pièce'), ('maintien', 'Rester sur un bouton au sol'), ('sac', 'Objet du sac'),
    ('annonce', 'Annonce sur le serveur'), ('conseil', 'Petit conseil'), ('petit_geste', 'Petit geste (poser un point)'), ('saut_neige', 'Pas dans la neige (chamois, enfant)'), ('telesiege', 'Télésiège qui grince')]
if __name__ == '__main__':
    D = os.path.join(u.R, 'moments-final'); os.makedirs(D, exist_ok=True); S = build(); Y = {}
    for n, x in S.items():
        subprocess.run([m.FF, '-y', '-loglevel', 'error', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', '-', '-c:a', 'libvorbis', '-q:a', '6', os.path.join(D, n + '.ogg')], input=x.astype(np.float32).tobytes(), check=True)
        y = Y[n] = u.ld('moments-final/' + n + '.ogg'); s = y.mean(1); F = abs(np.fft.rfft(s)) ** 2; f = np.fft.rfftfreq(len(s), 1 / SR); e = abs(y).max(1)
        print(f"{n:16} {len(y)/SR*1000:4.0f} ms pic {e.max():.2f} rms30 {20*np.log10(u.rms(y)):.0f} dB centre {(F*f).sum()/F.sum():5.0f} >4k {100*F[f>4000].sum()/F.sum():.1f} % fin {20*np.log10(e[-441:].max()+1e-6):.0f} dB")
    # Video : un titre, puis le son deux fois (la 2e fois plus loin) ; meme niveau qu'en jeu.
    t, cards, o = .6, [], []
    for n, title in TITLES:
        k = len(Y[n]) / SR; cards.append((t, t + 2 * k + 1.15, title)); o += [(t + .3, n), (t + .3 + k + .45, n)]; t += 2 * k + 1.15
    m.L = int((t + .5) * SR); a = np.zeros((m.L, 2))
    for at, n in o: m.put(a, Y[n], at, 1)
    a = np.clip(a, -.98, .98); raw = os.path.join(D, 'x.f32'); a.astype(np.float32).tofile(raw); txt = []; vf = []
    for i, (b, c, title) in enumerate(cards):
        q = os.path.join(D, f't{i}.txt'); open(q, 'w', encoding='utf-8', newline='').write(f'{title}'); txt.append(q)
        vf.append(f"drawtext=fontfile='C\\:/Windows/Fonts/segoeuib.ttf':textfile=t{i}.txt:expansion=none:fontsize=58:fontcolor=0x3A2A1C:x=(w-tw)/2:y=(h-th)/2:enable='between(t,{b:.2f},{c:.2f})'")
        vf.append(f"drawtext=fontfile='C\\:/Windows/Fonts/segoeui.ttf':text='{i+1} / {len(cards)}':fontsize=30:fontcolor=0x8A6A48:x=(w-tw)/2:y=h*0.7:enable='between(t,{b:.2f},{c:.2f})'")
    out = os.path.join(D, 'SONS_MOMENTS.mp4')
    subprocess.run([m.FF, '-y', '-loglevel', 'error', '-f', 'lavfi', '-i', f'color=c=0xF6ECD8:s=1280x720:r=30:d={t+.5:.2f}', '-f', 'f32le', '-ar', str(SR), '-ac', '2', '-i', raw, '-vf', ','.join(vf), '-c:v', 'libx264', '-preset', 'veryfast', '-crf', '20', '-pix_fmt', 'yuv420p', '-c:a', 'aac', '-b:a', '224k', '-shortest', '-movflags', '+faststart', out], check=True, cwd=D)
    for q in txt + [raw]: os.remove(q)
    print(out, round(t, 1), 's, pic', round(abs(a).max(), 2))
