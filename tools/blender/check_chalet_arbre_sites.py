# check_chalet_arbre_sites.py : denivele du terrain sous la cabane dans les arbres (anciens emplacements Treehouse_A/B/C)
# et sous les emplacements proposes pour le chalet dans l'arbre (lot du 2026-12-11).
# Proprietaire : art-blender-artist. Python pur (aucune dependance) : py -I tools/blender/check_chalet_arbre_sites.py
# Recopie le relief NATUREL de src/shared/Config/ValleyTemplate.luau (profil adouci + cretes laterales + masque du
# bruit) ; le bruit lui-meme (math.noise de Roblox, +-9 m au plus) n'est PAS recopie : on affiche son amplitude maximale
# possible (NoiseAmplitude x masque). Positions en metres de carte ; 2,5 studs par metre (World.StudsPerMeter).
import math

S = 2.5
B_MIN, B_MAX = (-200.0, -120.0), (200.0, 440.0)
PROFILE = [(-120, 0), (40, 0), (160, 16), (300, 52), (400, 68), (440, 68)]
FILLET = 20.0
ZONES = [((-150, -112), (150, -3)), ((-150, 0), (20, 432)), ((40, 0), (100, 432)), ((-150, 0), (-100, 432))]
FLAT_MARGIN, NOISE_RAMP, NOISE_AMP = 8.0, 30.0, 9.0
CREST_L, CREST_RF, CREST_RS, BLEND0, BLEND1 = -165.0, 160.0, 120.0, 0.0, 40.0
CREST_HF, CREST_HT = 30.0, 72.0


def smooth(t):
    t = min(max(t, 0.0), 1.0)
    return t * t * (3 - 2 * t)


def prim(z):
    f = PROFILE[0]
    if z <= f[0]:
        return f[1] * (z - f[0])
    tot = 0.0
    for (z0, h0), (z1, h1) in zip(PROFILE[:-1], PROFILE[1:]):
        if z <= z1:
            t = z - z0
            return tot + h0 * t + (h1 - h0) * t * t / (2 * (z1 - z0))
        tot += (h0 + h1) * (z1 - z0) / 2
    return tot + PROFILE[-1][1] * (z - PROFILE[-1][0])


def floor(z):
    return (prim(z + FILLET) - prim(z - FILLET)) / (2 * FILLET)


def crest(x, z):
    h = CREST_HF + (CREST_HT - CREST_HF) * min(max((z - B_MIN[1]) / (B_MAX[1] - B_MIN[1]), 0), 1)
    blend = smooth((z - BLEND0) / (BLEND1 - BLEND0))
    right = CREST_RF + (CREST_RS - CREST_RF) * blend
    if x < CREST_L:
        return h * smooth((CREST_L - x) / (CREST_L - B_MIN[0]))
    if x > right:
        return h * smooth((x - right) / (B_MAX[0] - right))
    return 0.0


def rect_dist(x, z, mn, mx):
    dx = max(mn[0] - x, 0, x - mx[0])
    dz = max(mn[1] - z, 0, z - mx[1])
    return math.hypot(dx, dz)


def protected(x, z):
    best = min(rect_dist(x, z, a, b) - FLAT_MARGIN for a, b in ZONES)
    gap = rect_dist(x, z, (20, 0), (40, 432)) - FLAT_MARGIN
    return max(0.0, min(best, gap))


def height(x, z):
    return floor(z) + crest(x, z)


def report(name, x, z, half_studs):
    """Denivele (studs) sur un carre de cote 2 x half_studs centre en (x, z) ; amplitude possible du bruit."""
    hm = half_studs / S
    pts = [(x + i * hm / 4, z + j * hm / 4) for i in range(-4, 5) for j in range(-4, 5)]
    hs = [height(px, pz) for px, pz in pts]
    c = height(x, z)
    noise = max(NOISE_AMP * smooth(protected(px, pz) / NOISE_RAMP) for px, pz in pts)
    print(f"{name:<26} ({x:7.1f} ; {z:6.1f}) m  centre {c * S:7.1f} studs  "
          f"au-dessus du centre {max(hs) * S - c * S:6.1f}  au-dessous {c * S - min(hs) * S:6.1f} studs "
          f"(carre {2 * half_studs:.0f} studs)  bruit possible +-{noise * S:4.1f} studs")


if __name__ == "__main__":
    print("== Anciens emplacements (emprise 24 x 24 studs, une seule mesure au centre par VillageService.GroundY) ==")
    for nm, x, z in (("Treehouse_A", -182, 90), ("Treehouse_B", -182, 150), ("Treehouse_C", 150, 120)):
        report(nm, x, z, 12)
    print("== A (planches 217/218), emprise reelle ~34 x 38 studs : carre de 38 studs ==")
    for nm, x, z in (("A gauche (Treehouse_A)", -160, 112), ("A gauche bis (Treehouse_B)", -160, 140)):
        report(nm, x, z, 19)
    print("== B (planche 219), emprise reelle ~45 x 29 studs : carre de 46 studs ==")
    for nm, x, z in (("B droite (Treehouse_C)", 112, 120), ("B droite basse", 112, 60),
                     ("B cote Lac (bord droit)", 152, -60), ("B cote Lac (sous le front)", 152, -100)):
        report(nm, x, z, 23)
    print("NB : au sud de z = -120 m (village, lac gele en (125 ; -218)), le relief est sculpte (Sculpt.VillageProfile) :"
          " non recopie ici, a mesurer dans Studio.")
