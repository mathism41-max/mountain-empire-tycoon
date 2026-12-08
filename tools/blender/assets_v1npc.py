# assets_v1npc.py : lot V10 (contenu V1, DEC-066) : deux PNJ de plus, construits comme les visiteurs du lot P9
# (figurants SANS Humanoid, memes pieces, meme finition `finish_p9_studio.luau`, generee par make_finish_p9.py).
# Proprietaire : art-blender-artist.
#  - MET_NPC_Instructor_A : moniteur de l'ecole de ski (Art Bible §29 : veste `PisteBlue` #2F6FD6, planches 44 et 61) :
#    veste de ski a col et poignets sombres, emblème blanc de la montagne dans le dos et sur la poitrine (aucun texte,
#    DEC-050), casque + masque, gants, skis, batons.
#  - MET_NPC_Inspector_A : inspecteur du Guide des Neiges, VERSION PROVISOIRE (CONTENU_V1 §3.10 : « une version provisoire
#    suffit pour tester ») d'apres la planche 63 : long manteau croise, chapeau a bord, echarpe, lunettes rondes,
#    moustache blanche, CARNET ROUGE (CONTENU_V1 §3.10) dans la main gauche, stylo dans la droite. Il garde les pieces
#    d'un visiteur (skis et batons compris) : « un des 15 PNJ visibles prend l'allure de l'inspecteur ».
# Cotes en STUDS (1 stud = 0,28 m). Avant : +Y Blender = -Z Roblox.
import math
from mathutils import Vector
from met_kit import asset, R, STUD
import assets_p9 as P9
from assets_p7 import loft, ell, box, sweep, surf_y, V
from assets_p5 import triangulate

U = STUD

# Long manteau croise (inspecteur) : jupe jusqu'aux genoux (1,25 stud), epaules larges.
P9.JACKETS["coat"] = [(1.25, 0, 0.02, 0.98, 0.70), (1.55, 0, 0.02, 0.93, 0.66), (2.10, 0, 0.01, 0.86, 0.60),
                      (2.70, 0, 0.00, 0.80, 0.56), (3.30, 0, 0.01, 0.83, 0.57), (3.70, 0, 0.02, 0.87, 0.57),
                      (3.95, 0, 0.00, 0.88, 0.54), (4.10, 0, -0.01, 0.78, 0.47), (4.22, 0, -0.02, 0.52, 0.39),
                      (4.30, 0, -0.02, 0.36, 0.33)]

_head_visitor = P9.head_visitor


def head_v10(a, cfg):
    """Tete des visiteurs (P9) + variante « hat » : chapeau a bord, cheveux gris, lunettes rondes, moustache (inspecteur)."""
    if cfg["head"] != "hat":
        return _head_visitor(a, cfg)
    hc = (0.0, 0.04, 4.80)
    ell(a, "Skin", hc, (0.37, 0.40, 0.45), seg=12, rings=7)
    ell(a, "Skin", (0.0, 0.44, 4.70), (0.08, 0.09, 0.11), seg=6, rings=4, rot=(R(10), 0, 0))     # nez
    for sx in (-1, 1):                                                                            # oreilles
        ell(a, "Skin", (sx * 0.37, 0.02, 4.80), (0.05, 0.09, 0.12), seg=6, rings=4)
    # cheveux gris sur les tempes et la nuque, moustache blanche
    ell(a, "Hair", (0.0, -0.12, 4.78), (0.38, 0.33, 0.30), seg=8, rings=5)
    for sx in (-1, 1):
        ell(a, "Hair", (sx * 0.34, 0.06, 4.86), (0.07, 0.16, 0.16), seg=6, rings=4)
        sweep(a, "Hair", [(sx * 0.02, 0.43, 4.58), (sx * 0.14, 0.42, 4.56), (sx * 0.24, 0.38, 4.50)], [0.06, 0.055, 0.03],
              seg=5, side=(0, 0, 1))
    # lunettes rondes (monture et branches sombres, verres sans piece a part)
    for sx in (-1, 1):
        a.cyl("Gear", 0.135 * U, 0.02 * U, V(sx * 0.15, 0.415, 4.86), rot=(R(-90), 0, 0), seg=8)
        box(a, "Gear", (0.03, 0.38, 0.03), (sx * 0.30, 0.22, 4.88))
    box(a, "Gear", (0.08, 0.02, 0.025), (0.0, 0.43, 4.88))
    # chapeau a bord (pièce `Helmet` : recoloree par le code en bleu nuit) et ruban sombre
    a.cyl("Helmet", 0.66 * U, 0.06 * U, V(0.0, 0.02, 5.04), seg=12, rot=(R(-4), 0, 0), scale=(1.0, 1.08, 1.0))
    loft(a, "Helmet", [(5.06, 0, 0.0, 0.40, 0.44), (5.30, 0, 0.0, 0.39, 0.43), (5.48, 0, -0.02, 0.36, 0.40, {"tilt": 0.04}),
                       (5.56, 0, -0.02, 0.26, 0.30)], seg=12)
    box(a, "Helmet", (0.10, 0.50, 0.08), (0.0, -0.02, 5.52))                                     # pli du dessus
    loft(a, "Gear", [(5.08, 0, 0.0, 0.415, 0.455), (5.20, 0, 0.0, 0.41, 0.45)], seg=12)          # ruban


P9.head_visitor = head_v10


def flat_emblem(a, key, c, s, facing):
    """Embleme de montagne en relief (prisme de 0,04 stud) colle a la veste."""
    x, y, z = c
    prof = [(-1.0, 0.0), (1.0, 0.0), (0.3, 1.0), (-0.1, 0.48), (-0.35, 0.75)]
    d = 0.04 * facing
    bm = a.bm(key)
    A = [bm.verts.new(Vector((x + px * s, y, z + pz * s)) * U) for px, pz in prof]
    B = [bm.verts.new(Vector((x + px * s, y + d, z + pz * s)) * U) for px, pz in prof]
    bm.faces.new(A if facing < 0 else list(reversed(A)))
    bm.faces.new(list(reversed(B)) if facing < 0 else B)
    n = len(prof)
    for i in range(n):
        j = (i + 1) % n
        bm.faces.new((A[i], A[j], B[j], B[i]) if facing > 0 else (A[i], B[i], B[j], A[j]))


V10_NOTES = P9.VIS_NOTES


@asset("npc_instructor", "V10", "characters", "MET_NPC_Instructor_A", "PNJ : moniteur de l'école de ski (veste bleue, emblème)",
       budget=2500, collide_all=False, origin="au sol sous les skis, entre les pieds (pivot du personnage), face avant = −Z Roblox",
       notes=V10_NOTES + [
           "**Moniteur de ski** (Art Bible §29, planches 44 et 61) : même construction que `MET_NPC_Skier_A` ; veste de ski "
           "**`PisteBlue` #2F6FD6** (couleur par défaut de la pièce `Jacket` : **ne pas la recolorer**), col montant et bas de "
           "veste sombres, **emblème blanc de la montagne** dans le dos et sur la poitrine (pièce `Body_White`, sans texte, "
           "DEC-050), casque et masque, moufles, skis et bâtons.",
           "Couleurs conseillées : casque bleu #2F6FD6 (planche 44) ou blanc ; skis #1B2A4E. CONTENU_V1 §3.2 parle de "
           "moniteurs « en rouge » : écart signalé (le rouge est réservé au secours, Art Bible §20 et §29).",
           "Repères où le poser : `Instructor_1`, `Instructor_2` de `MET_School_Building_3`.",
       ])
def npc_instructor(a):
    P9.visitor(a, {"coat": "ski", "head": "helmet", "yoke": False, "hem_band": True, "ski_len": 5.6})
    # emblemes (apres la triangulation du visiteur : quelques triangles de plus, deja plats)
    rings = P9.JACKETS["ski"]
    yb = -surf_y(rings, 0.0, 3.15, P9.COAT_P) - 0.005
    a.group = "Body"
    flat_emblem(a, "White", (0.0, yb, 3.15), 0.42, -1)
    yf = surf_y(rings, -0.42, 3.72, P9.COAT_P) + 0.005
    flat_emblem(a, "White", (-0.40, yf, 3.66), 0.13, 1)
    a.group = None
    triangulate(a)
    P9.visitor_meta(a, {"scale": 1.0})


@asset("npc_inspector", "V10", "characters", "MET_NPC_Inspector_A",
       "PNJ : inspecteur du Guide des Neiges, version provisoire (manteau, chapeau, carnet rouge)",
       budget=2500, collide_all=False, origin="au sol sous les skis, entre les pieds (pivot du personnage), face avant = −Z Roblox",
       notes=V10_NOTES + [
           "**Inspecteur du Guide des Neiges, VERSION PROVISOIRE** (CONTENU_V1 §3.10 ; planche 63) : construit comme un "
           "visiteur (mêmes pièces, skis et bâtons compris, masqués à pied) pour que le code puisse « donner l'allure de "
           "l'inspecteur » à l'un des 15 figurants. Long **manteau** jusqu'aux genoux (pièce `Jacket`, à recolorer en bleu "
           "nuit #2B3A55), **chapeau à bord** et ruban (pièce `Helmet`, à recolorer #1B2A4E), écharpe (pièce `Beanie`, "
           "conseillé #7A4A2E, le tartan viendra plus tard), lunettes rondes (monture dans `Gear`, pas de pièce `Lens`), cheveux gris et **moustache blanche** "
           "(`Hair`), **carnet rouge** dans la main gauche (`Red`, signe distinctif de loin, CONTENU_V1 §3.10), stylo dans "
           "la main droite. **11 MeshParts** (2 de plus que le budget des visiteurs : `Hair` pour la moustache et `Red` pour le carnet) : "
           "un seul inspecteur visible à la fois.",
           "Limites de la version provisoire : pas d'insigne au flocon, pas de boutons dorés ni de rangée de boutons, visage sans expression "
           "(planche 63 : version finale à faire après validation du Guide des Neiges) ; la jupe du manteau ne suit pas les "
           "jambes quand le code les balance (légère traversée).",
       ])
def npc_inspector(a):
    P9.visitor(a, {"coat": "coat", "head": "hat", "scarf": True, "ski_len": 5.3})
    a.group = "Body"
    # carnet rouge tenu dans la main gauche (devant la moufle), stylo dans la droite
    J = (0.98, -0.02, 3.92)
    hx = -(J[0] + 0.07)
    box(a, "Red", (0.10, 0.62, 0.82), (hx + 0.16, 0.86, 2.80), rot=(R(-12), 0, R(8)), bevel=0.02)
    sweep(a, "Gear", [(J[0] + 0.05, 0.80, 2.52), (J[0] + 0.12, 0.90, 2.95)], [0.03, 0.025], seg=4)
    a.group = None
    triangulate(a)
    P9.visitor_meta(a, {"scale": 1.0})
