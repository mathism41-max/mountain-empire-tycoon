# assets_v1.py : lot V1 des paliers visuels (DEC-056, docs/design/PALIERS_VISUELS.md §5 point 2).
# Proprietaire : art-blender-artist.
# Regle des versions (Art Bible §32) : version 1 = blocs, version 2 = bois et details (`_Look2`), version 3 = realiste
# (nom sans suffixe). Les 3 versions d'un objet ont la MEME emprise et le MEME pivot (boite englobante centree).
#  - Versions 2 des 4 petits endroits (derivees de P8, assets_p8.py) : MET_Bld_PhotoSpot_A_Look2, MET_Bld_SkiLockers_A_Look2,
#    MET_Bld_SledRun_A_Look2, MET_Bld_MulledWine_A_Look2. Meme silhouette, memes cles solides (`solidParts`), panneau vierge
#    `<Nom>_Sign_WoodLight`, environ la moitie des triangles : pas de guirlandes, pas d'ampoules, pas de biseaux, accessoires
#    reduits (une lanterne simple garde la touche chaude).
#  - Panneau d'accueil, version 2 : MET_Sign_Welcome_A_Look2 (deux poteaux, planche vierge, petit toit enneige, lanterne).
#  - Garage de la dameuse : MET_Building_GroomerGarage_A (version 3, attendu par BuildingModels) et
#    MET_Building_GroomerGarage_A_Look2. Hangar ouvert devant et sur les cotes, dalle de 0,6 stud (la dameuse garee est
#    posee par le code en (0 ; 0,6 ; -0,5) Roblox), toit au-dessus de la cabine (dessous >= 12,5 studs).
#  - Fanions (genre Bunting) : MET_Decor_Bunting_A_Look1 (blocs), MET_Decor_Bunting_A_Look2, MET_Decor_Bunting_A.
# Cotes en STUDS (1 stud = 0,28 m), mises a l'echelle par finish() (assets_p8). Avant : +Y Blender = -Z Roblox.
import math
from mathutils import Vector
from met_kit import asset, R
from assets_p8 import Place, finish, rb, beam, tube, octa, dome, lathe, lantern, sign_board, sled_mound, sl_lane, sl_surface, SL_C, DECK

# Images PBR deja envoyees (location v2) : taille reelle d'une image en metres -> facteur des UV (1 UV = 2 m par defaut)
TEX_TILE = {"WoodDark": 1.553, "Stone": 1.50}


# --- outils simplifies de la version 2 ------------------------------------------------------------------
def lantern2(a, base, s=1.0):
    """Lanterne simple (version 2) : socle, verre chaud, chapeau pyramidal. Hauteur ~1,3 * s studs."""
    x, y, z = base
    a.box("Iron", (0.62 * s, 0.62 * s, 0.12 * s), (x, y, z + 0.06 * s))
    a.box("Light", (0.46 * s, 0.46 * s, 0.75 * s), (x, y, z + 0.5 * s))
    a.cone("Iron", 0.5 * s, 0.4 * s, (x, y, z + 0.88 * s), seg=4, twist=R(45), smooth=False)


def sled2(a):
    """Luge simplifiee (version 2) : 2 patins, 2 montants, plateau. 1,5 x 3,4 x 0,8 studs, avant vers +Y."""
    for sx in (-0.62, 0.62):
        a.box("WoodLight", (0.13, 3.0, 0.15), (sx, 0.0, 0.075))
        a.box("WoodLight", (0.13, 0.5, 0.15), (sx, 1.6, 0.3), rot=(R(40), 0, 0))
        a.box("WoodDark", (0.12, 0.12, 0.62), (sx, 0.0, 0.42))
    a.box("WoodLight", (1.5, 2.2, 0.1), (0, -0.1, 0.78))


SPOT2_NOTES = [
    "**Version 2 « bois et détails »** (DEC-056, Art Bible §32) de `{v3}` : même emprise, même pivot, même silhouette ; "
    "matières Roblox et couleurs de la palette, détails modélisés simples, sans guirlande ni ampoule, environ la moitié "
    "des triangles de la version 3.",
    "Branchement (Lead) : `lookAssets[2] = {{ \"Buildings/{name}\" }}` ; la version 3 reste `Buildings/{v3}`.",
    "**Aucun texte en géométrie** : panneau vierge `{name}_Sign_WoodLight`, face avant vers −Z Roblox ; le mot vient d'un "
    "SurfaceGui (ajouter une entrée `signs` avec ce nom de pièce).",
    "Mêmes clés solides que la version 3 (`solidParts` inchangé : le suffixe `_WoodDark`, `_Stone`, `_SnowPack`, `_WoodLight` "
    "est reconnu par `BuildingModels.IsSolidPart`).",
    "Modèle **recentré** : boîte englobante centrée sur le pivot, comme la version 3.",
]


def spot2_notes(name, v3):
    return [n.format(name=name, v3=v3) for n in SPOT2_NOTES]


# =========================================================================================================
@asset("photo_spot_look2", "V1", "buildings", "MET_Bld_PhotoSpot_A_Look2", "Point photo, version 2 (bois et détails)",
       budget=1500, footprint_studs=(12, 10), notes=spot2_notes("MET_Bld_PhotoSpot_A_Look2", "MET_Bld_PhotoSpot_A") + [
           "Gardé de la version 3 : terrasse, grand cadre et ses jambes de force, cimier avec l'emblème de montagne, "
           "deux petits sapins en bac, panneau sur poteau, lanterne. Retiré : moulure intérieure, bouquets de sapin, "
           "noeuds rouges et ampoules, appareil photo sur trépied, souche."])
def photo_spot_look2(a):
    a.box("WoodDark", (11.2, 7.8, 0.45), (0, -0.7, 0.375))
    for x in (-5.0, 5.0):
        a.box("Timber", (0.5, 7.8, 0.3), (x, -0.7, 0.15))
    FY = -0.6
    a.box("WoodLight", (0.7, 0.55, 6.15), (-3.65, FY, 4.675))
    a.box("WoodLight", (0.7, 0.55, 6.15), (3.65, FY, 4.675))
    a.box("WoodLight", (8.0, 0.55, 0.7), (0, FY, 8.05))
    a.box("WoodLight", (6.7, 0.55, 0.7), (0, FY, 1.95))
    for x in (-3.65, 3.65):
        a.box("Timber", (0.8, 0.75, 1.05), (x, FY, 1.12))
        beam(a, "Timber", (x, FY - 0.3, 6.6), (x, -3.9, 0.6), 0.35, 0.35)
    shield = [(-1.3, 0.0), (1.3, 0.0), (1.3, 1.0), (0.0, 1.55), (-1.3, 1.0)]
    a.prism("WoodLight", shield, 0.3, (0, FY, 8.3))
    a.prism("White", [(-0.85, 0.0), (-0.15, 0.95), (0.15, 0.6), (0.4, 0.8), (0.85, 0.0)], 0.06, (0, FY + 0.18, 8.55))
    a.box("Snow", (7.7, 0.7, 0.28), (0, FY, 8.5))
    for x in (-5.0, 5.0):   # petits sapins en bac, un seul cone
        a.box("WoodDark", (1.1, 1.1, 0.8), (x, -2.6, 1.0))
        a.cone("Fir", 0.75, 2.6, (x, -2.6, 1.4), seg=8, star=0.25, smooth=False)
    a.box("Timber", (0.4, 0.4, 3.2), (-4.6, 2.5, 0.6 + 1.6))
    sign_board(a, (-4.15, 2.75, 4.2), 2.9, 1.4, yaw=R(-12), snow=False)
    a.box("Timber", (0.4, 0.4, 5.6), (4.9, -0.2, 0.6 + 2.8))
    a.box("Timber", (0.25, 1.1, 0.25), (4.9, 0.35, 5.9))
    lantern2(a, (4.9, 0.75, 4.3), 0.9)
    a.box("Iron", (0.06, 0.06, 0.55), (4.9, 0.75, 5.45))
    dome(a, "Snow", (-5.0, -4.2, 0.0), 1.0, 0.8, 0.8, seg=8, rings=2)
    dome(a, "Snow", (5.1, -4.1, 0.0), 0.9, 0.9, 0.7, seg=8, rings=2)
    dome(a, "SnowShade", (-5.3, 4.3, 0.0), 0.7, 0.7, 0.5, seg=8, rings=2)
    dome(a, "Snow", (5.2, 4.3, 0.0), 0.8, 0.7, 0.55, seg=8, rings=2)
    s = finish(a)
    a.meta["Sign (Roblox, studs)"] = (f"panneau `MET_Bld_PhotoSpot_A_Look2_Sign_WoodLight`, centre {rb((-4.15 + s.x, 2.75 + s.y, 4.2))}, "
                                      "2,9 × 1,4 studs, face avant vers −Z (12° vers le centre), comme la version 3")


@asset("ski_lockers_look2", "V1", "buildings", "MET_Bld_SkiLockers_A_Look2", "Casiers à skis, version 2 (bois et détails)",
       budget=1200, footprint_studs=(12, 6), notes=spot2_notes("MET_Bld_SkiLockers_A_Look2", "MET_Bld_SkiLockers_A") + [
           "Gardé : socle de pierre, caisson, 10 portes, auvent en appentis enneigé, banc, skis rouges et bleus au pignon "
           "(signe distinctif), panneau, lanterne. Retiré : fentes d'aération, plaques de fer, montants entre les portes, "
           "bâtons, la moitié des chevrons."])
def ski_lockers_look2(a):
    a.box("WoodDark", (12.0, 3.3, 0.3), (0, 1.35, 0.15))
    a.box("Stone", (11.2, 2.6, 0.5), (0, -1.6, 0.25))
    a.box("WoodDark", (10.8, 2.35, 5.8), (0, -1.625, 3.4))
    cw = (10.5 - 4 * 0.12) / 5
    for i in range(5):
        x = -5.25 + cw / 2 + i * (cw + 0.12)
        for z0, z1 in ((0.72, 4.58), (4.74, 6.12)):
            a.box("WoodLight", (cw, 0.12, z1 - z0), (x, -0.39, (z0 + z1) / 2))
            a.box("Iron", (0.12, 0.12, 0.4), (x + cw / 2 - 0.3, -0.29, (z0 + z1) / 2 if z1 - z0 < 2 else z0 + 2.4))
    for x in (-5.32, 5.32):
        a.box("Timber", (0.16, 0.18, 5.72), (x, -0.4, 3.4))
    for z in (0.64, 6.2):
        a.box("Timber", (10.8, 0.18, 0.16), (0, -0.4, z))
    for x in (-5.7, 5.7):
        a.box("Timber", (0.4, 0.4, 7.3), (x, 2.55, 0.3 + 3.65))
    a.box("Timber", (12.0, 0.4, 0.45), (0, 2.55, 7.45))
    a.box("Timber", (11.2, 0.35, 0.35), (0, -2.6, 6.48))
    zb, zf = 6.75, 7.75
    for x in (-5.7, 5.7):
        beam(a, "Timber", (x, -2.95, zb - 0.2), (x, 2.95, zf - 0.2), 0.25, 0.35)
    beam(a, "WoodDark", (0, -2.95, zb + 0.1), (0, 2.95, zf + 0.1), 11.9, 0.22)
    beam(a, "Snow", (0, -2.85, zb + 0.45), (0, 2.8, zf + 0.45), 11.7, 0.5)
    for x in (-4.2, 4.2):
        a.box("Timber", (0.28, 1.28, 1.3), (x, 1.4, 0.3 + 0.65))
    a.box("WoodLight", (9.6, 1.35, 0.26), (0, 1.4, 1.73))
    for key, y in (("Red", -2.15), ("PisteBlue", -1.0)):
        beam(a, key, (-5.92, y, 0.06), (-5.52, y, 5.6), 0.7, 0.1)
    sign_board(a, (0, 2.62, 6.68), 3.4, 0.75, t=0.2, snow=False)
    a.box("Iron", (0.08, 0.08, 0.45), (-4.6, 2.55, 7.0))
    lantern2(a, (-4.6, 2.55, 5.6), 0.8)
    dome(a, "Snow", (5.4, -2.4, 0.0), 0.6, 0.6, 0.6, seg=8, rings=2)
    dome(a, "SnowShade", (-5.5, -2.5, 0.0), 0.5, 0.5, 0.4, seg=8, rings=2)
    s = finish(a)
    a.meta["Sign (Roblox, studs)"] = f"panneau `MET_Bld_SkiLockers_A_Look2_Sign_WoodLight`, centre {rb((0 + s.x, 2.62 + s.y, 6.68))}, 3,4 × 0,75 studs, face vers −Z"


@asset("sled_run_look2", "V1", "buildings", "MET_Bld_SledRun_A_Look2", "Piste de luge des enfants, version 2 (bois et détails)",
       budget=1700, footprint_studs=(16, 56), notes=spot2_notes("MET_Bld_SledRun_A_Look2", "MET_Bld_SledRun_A") + [
           "**Butte identique à la version 3** (`_SnowPack`, même couloir, même collision) : la glissade et les repères "
           "`SledStart`, `SledEnd`, `SledLane`, `StairsFoot` de la fiche P8 restent valables.",
           "Gardé : plate-forme et ses poteaux, mur de soutènement, garde-corps (une lisse), escalier de 11 marches, portique "
           "et panneau, lèvre de départ, barrières (une lisse, poteaux deux fois plus espacés), matelas, une luge simple, lanterne. "
           "Retiré : croix de Saint-André, fanions, luge de la plate-forme, rampe de l'escalier, biseaux."])
def sled_run_look2(a):
    c = SL_C
    sled_mound(a)
    a.box("WoodDark", (16.0, 7.0, 0.5), (0, -24.5, DECK - 0.25))
    for x in (-7.7, -1.6, 4.6, 7.7):
        for y in (-27.7, -21.6):
            a.box("Timber", (0.5, 0.5, DECK - 0.5), (x, y, (DECK - 0.5) / 2))
    a.box("WoodDark", (12.6, 0.25, DECK - 0.5), (c, -21.45, (DECK - 0.5) / 2))
    rails = [((-7.8, -27.8), (7.8, -27.8)), ((-7.8, -27.8), (-7.8, -21.2)), ((7.8, -27.8), (7.8, -21.2)),
             ((-7.8, -21.2), (c - 3.3, -21.2)), ((c + 3.3, -21.2), (4.9, -21.2))]
    for (x0, y0), (x1, y1) in rails:
        beam(a, "WoodLight", (x0, y0, DECK + 2.2), (x1, y1, DECK + 2.2), 0.2, 0.3)
    for x, y in ((-7.8, -27.8), (7.8, -27.8), (7.8, -21.2), (4.9, -21.2)):
        a.box("Timber", (0.32, 0.32, 2.5), (x, y, DECK + 1.25))
    a.box("Timber", (0.36, 0.36, 3.6), (-7.7, -21.2, DECK + 1.8))
    lantern2(a, (-7.7, -21.2, DECK + 3.6), 0.8)
    rise, run = DECK / 12, 1.4
    for i in range(11):
        zt = DECK - (i + 1) * rise
        a.box("WoodLight", (2.8, run + 0.05, 0.22), (6.4, -21.0 + (i + 0.5) * run, zt - 0.11))
    for x in (5.1, 7.7):
        beam(a, "Timber", (x, -21.2, DECK - 0.35), (x, -21.0 + (DECK - 0.65) / rise * run, 0.3), 0.22, 0.6)
    for x in (c - 3.3, c + 3.3):
        a.box("Timber", (0.6, 0.6, 4.8), (x, -21.4, DECK + 2.4))
    a.box("Timber", (8.6, 0.6, 0.6), (c, -21.4, DECK + 4.7))
    a.box("Snow", (8.4, 0.75, 0.3), (c, -21.4, DECK + 5.12))
    sign_board(a, (c, -21.35, DECK + 3.35), 4.2, 1.1, t=0.22, snow=False)
    beam(a, "WoodLight", (c, -21.05, DECK - 0.12), (c, -18.4, sl_lane(-18.4) + 0.1), 5.0, 0.24)
    ys = [-19.0, -9.0, 1.0, 11.0, 21.0]
    for side in (-1, 1):
        xo = side * 3.5
        tops = []
        for y in ys:
            h = sl_surface(xo, y)
            a.box("Timber", (0.32, 0.32, 2.5), (c + xo, y, h - 0.4 + 1.25))
            tops.append((y, h))
        for (y0, h0), (y1, h1) in zip(tops, tops[1:]):
            beam(a, "WoodLight", (c + xo, y0, h0 + 1.6), (c + xo, y1, h1 + 1.6), 0.16, 0.28)
    for dx, dy, yaw in ((-3.5, 25.9, R(18)), (0.0, 26.6, 0.0), (3.5, 25.9, R(-18))):
        a.box("Red", (3.3, 1.1, 2.2), (c + dx, dy, 1.1), rot=(0, 0, yaw))
    with Place(a, (c + 1.6, 21.0, sl_lane(21.0) - 0.05), (0, 0, R(-25))):
        sled2(a)
    s = finish(a)
    a.meta["Sign (Roblox, studs)"] = f"panneau `MET_Bld_SledRun_A_Look2_Sign_WoodLight`, centre {rb((c + s.x, -21.35 + s.y, DECK + 3.35))}, 4,2 × 1,1 studs, face vers −Z (bas de la piste)"
    a.meta["SledStart (Roblox, studs)"] = f"départ (plate-forme, bord de la lèvre) : {rb((c + s.x, -21.5 + s.y, DECK))} (identique à la version 3)"
    a.meta["SledEnd (Roblox, studs)"] = f"fin de glissade : {rb((c + s.x, 23.0 + s.y, sl_lane(23.0)))} (identique à la version 3)"


@asset("mulled_wine_look2", "V1", "buildings", "MET_Bld_MulledWine_A_Look2", "Stand de vin chaud, version 2 (bois et détails)",
       budget=2000, footprint_studs=(14, 12), notes=spot2_notes("MET_Bld_MulledWine_A_Look2", "MET_Bld_MulledWine_A") + [
           "Gardé : chalet-comptoir à pignon vers l'allée, volet relevé en auvent avec neige et lambrequin rouge, fenêtres "
           "chaudes sur les côtés, chaudron sur trépied et braises, une étagère, tonneau, panneau au pignon, lanterne. "
           "Retiré : guirlandes et ampoules, tasses, bouteilles, ardoise, bûches, louche, biseaux."])
def mulled_wine_look2(a):
    W, YB, YF, WT = 6.0, -5.0, 1.8, 6.0
    cy, dpt = (YB + YF) / 2, YF - YB
    a.box("WoodDark", (2 * W + 0.4, dpt + 0.4, 0.5), (0, cy, 0.25))
    a.box("WoodDark", (2 * W - 0.7, 0.4, WT - 0.5), (0, YB + 0.2, 0.5 + (WT - 0.5) / 2))
    for sx in (-1, 1):
        a.box("WoodDark", (0.4, dpt, WT - 0.5), (sx * (W - 0.2), cy, 0.5 + (WT - 0.5) / 2))
        for y in (YB + 0.2, YF - 0.2):
            a.box("Timber", (0.55, 0.55, WT - 0.5), (sx * (W - 0.15), y, 0.5 + (WT - 0.5) / 2))
        a.box("Glass", (0.12, 1.6, 1.4), (sx * (W + 0.02), cy - 0.6, 4.2))
        a.box("WoodLight", (0.2, 1.9, 0.16), (sx * (W + 0.06), cy - 0.6, 3.42))
    a.box("Timber", (2 * W, 0.5, 0.5), (0, YF - 0.2, WT - 0.25))
    a.gable_roof(2 * W, dpt, WT, 28, overhang=0.55, thick=0.45, snow=0.5, ridge_axis="Y", cx=0, cy=cy,
                 roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    a.box("WoodLight", (2 * W - 0.6, 1.0, 3.1), (0, YF - 0.3, 0.5 + 1.55))
    a.box("Timber", (2 * W - 0.2, 1.6, 0.25), (0, YF - 0.1, 3.72))
    hinge = Vector((0, YF + 0.1, WT - 0.1))
    tip = hinge + Vector((0, 3.0 * math.cos(R(5)), -3.0 * math.sin(R(5))))
    a.box("WoodLight", (10.0, 3.0, 0.25), ((hinge + tip) / 2) + Vector((0, 0, 0.12)), rot=(R(-5), 0, 0))
    a.box("Snow", (9.8, 2.8, 0.3), ((hinge + tip) / 2) + Vector((0, 0, 0.38)), rot=(R(-5), 0, 0))
    a.box("Fabric", (10.0, 0.1, 0.55), (0, tip.y + 0.02, tip.z - 0.22))
    for x in (-4.4, 4.4):
        beam(a, "Timber", (x, YF + 0.35, 3.6), (x, YF + 2.1, hinge.z - 2.0 * math.tan(R(5)) - 0.05), 0.2, 0.2)
    sign_board(a, (0, YF + 0.32, 7.25), 4.6, 1.2, t=0.22, snow=False)
    kx, ky, kz = 4.3, 4.75, 1.35
    for k in range(3):
        ang = R(90 + 120 * k)
        beam(a, "Iron", (kx + 1.15 * math.cos(ang), ky + 1.0 * math.sin(ang), 0.08),
             (kx + 0.15 * math.cos(ang), ky + 0.15 * math.sin(ang), 3.9), 0.15, 0.15)
    a.box("Iron", (0.12, 0.12, 0.9), (kx, ky, kz + 1.55 + 0.9))
    a.cyl("Light", 0.45, 0.3, (kx, ky, 0.35), seg=6, smooth=False)
    lathe(a, "Iron", (kx, ky, kz), [(0.35, 0.0), (1.05, 0.6), (1.05, 1.5), (0.95, 1.5), (0.92, 0.65), (0.3, 0.12)], seg=8)
    a.cyl("Wine", 0.94, 0.06, (kx, ky, kz + 1.28), seg=8, smooth=False)
    a.box("Timber", (7.0, 0.8, 0.18), (-2.0, YB + 0.8, 4.2))
    lantern2(a, (-5.0, YB + 0.8, 4.29), 0.8)
    bx, byy = -5.9, 4.4
    a.cyl("WoodLight", 0.85, 2.2, (bx, byy, 0.0), seg=8)
    a.cyl("Iron", 0.9, 0.14, (bx, byy, 1.85), seg=8)
    dome(a, "Snow", (-6.3, -5.2, 0.0), 0.7, 0.8, 0.6, seg=8, rings=2)
    dome(a, "SnowShade", (6.2, -5.1, 0.0), 0.8, 0.9, 0.5, seg=8, rings=2)
    dome(a, "Snow", (1.2, 5.4, 0.0), 0.9, 0.6, 0.35, seg=8, rings=2)
    s = finish(a)
    a.meta["Sign (Roblox, studs)"] = f"panneau `MET_Bld_MulledWine_A_Look2_Sign_WoodLight`, centre {rb((0 + s.x, YF + 0.32 + s.y, 7.25))}, 4,6 × 1,2 studs, face vers −Z (pignon)"
    a.meta["Cauldron (Roblox, studs)"] = f"centre de la surface du vin : {rb((kx + s.x, ky + s.y, kz + 1.34))} (comme la version 3)"


# =========================================================================================================
WELCOME_NOTES = [
    "Objet fixe `WelcomeSign` (panneau d'accueil « Faire venir du monde », `CounterService`, emplacement "
    "`ValleyTemplate.Spots.WelcomeSign`). Le greybox actuel : poteau 1,5 × 7,5 studs et planche 7,5 × 3,5 studs à 5 studs.",
    "Branchement (Lead) : modèle `Signage/MET_Sign_Welcome_A_Look2` pour la version 2 (pivot au sol au centre, face vers −Z, "
    "comme `rot = 0` de l'emplacement). Version 3 (`MET_Sign_Welcome_A`) : lot V3.",
    "**Aucun texte en géométrie** : planche vierge `MET_Sign_Welcome_A_Look2_Sign_WoodLight` (6,8 × 3,0 studs, épaisse : "
    "les deux faces sont nues ; le texte peut être posé devant (−Z) et derrière (+Z) par SurfaceGui).",
    "Collision : poteaux, socles et planche solides (Default) ; toit, neige, lanterne traversables.",
]


@asset("welcome_sign_look2", "V1", "signage", "MET_Sign_Welcome_A_Look2", "Panneau d'accueil, version 2 (bois et détails)",
       budget=800, footprint_studs=(9, 2.5), notes=WELCOME_NOTES)
def welcome_sign_look2(a):
    for sx in (-1, 1):
        a.box("Stone", (1.2, 1.2, 0.6), (sx * 3.75, 0, 0.3))
        a.box("Timber", (0.7, 0.7, 8.0), (sx * 3.75, 0, 0.6 + 4.0))
        dome(a, "SnowShade", (sx * 3.75, 0.0, 0.6), 0.75, 0.75, 0.3, seg=8, rings=2)
    sign_board(a, (0, 0, 5.4), 6.8, 3.0, t=0.35, snow=False)
    a.box("Timber", (8.2, 0.5, 0.4), (0, 0, 8.4))            # traverse haute
    a.gable_roof(8.2, 1.0, 8.6, 32, overhang=0.35, thick=0.22, snow=0.3, ridge_axis="X",
                 roof_key="Roof", snow_key="Snow", gable_key="Timber")
    a.box("Iron", (0.08, 0.6, 0.08), (-3.75, 0.62, 7.6))      # potence de la lanterne
    a.box("Iron", (0.06, 0.06, 0.4), (-3.75, 0.9, 7.38))
    lantern2(a, (-3.75, 0.9, 6.1), 0.8)
    s = finish(a)
    a.meta["Sign (Roblox, studs)"] = f"planche `MET_Sign_Welcome_A_Look2_Sign_WoodLight`, centre {rb((0 + s.x, 0 + s.y, 5.4))}, 6,8 × 3,0 studs, face avant vers −Z"


# =========================================================================================================
# Garage de la dameuse (Config/Buildings.Groomer : emprise 20 x 28 studs). Repere Blender en studs, avant +Y.
GX, GY = 10.0, 14.0         # demi-emprise
SLAB = 0.6                  # dalle : la dameuse garee est posee dessus (GARAGE_PARK y = 0,6)
PX, PY = 8.55, 13.35        # axes des poteaux d'angle (0,9 x 0,9)
GWT = 13.2                  # dessus des sablieres = dessous du toit au droit des poteaux (cabine de la dameuse : 11,71)
GPITCH = 32

GARAGE_NOTES = [
    "Référence : planche 65 (garage d'Émile en 3 paliers). Écart assumé : la planche ferme les côtés ; ici ils restent **ouverts** "
    "comme le demande le code (`BuildingModels`, aucun avatar coincé) ; à rouvrir si le Lead et le Studio Director l'acceptent.",
    "Garage de la dameuse (`Config/Buildings.Groomer`, emprise 20 × 28 studs) : hangar **ouvert devant (−Z) et sur les deux "
    "côtés**, seulement 4 poteaux d'angle (aucun poteau intermédiaire : le passage de 3,2 studs de chaque côté de la dameuse reste "
    "libre). Mur du fond plein.",
    "**La dameuse n'est pas dans ce modèle** : le code la pose dans le garage (`BuildingModels.Create`, sous-Model « Groomer » "
    "en `GARAGE_PARK` = (0 ; 0,6 ; −0,5) Roblox). Dalle de 0,6 stud = hauteur de `GARAGE_PARK`. Dégagements mesurés avec "
    "`MET_Vehicle_Groomer_A` (13,60 × 11,11 × 25,54) : voir `tools/blender/check_v1.py` (aucun sommet du garage dans la boîte de "
    "la dameuse garée, au-dessus de la dalle).",
    "Dessous du toit à 13,2 studs au droit des poteaux, 12,9 au bord du débord, entraits à 12,5, linteau à 12,35 : au-dessus de la cabine (11,71).",
    "**Aucun texte en géométrie** : panneau vierge `<Nom>_Sign_WoodLight` sur le pignon avant, face vers −Z (le mot « Garage » "
    "ou le nom de la dameuse viennent d'un SurfaceGui).",
    "Pas de pièce recolorable (`_Primary`…) : la personnalisation du genre `Groomer` (Config/Customization) agit sur la dameuse ; "
    "le bandeau rouge du garage reste rouge (pièce `_Red`). À demander à l'Art si le Lead veut des emplacements sur le garage.",
    "Collision : dalle (`_Concrete`), mur et pignons (`_WoodDark`, `_Stone`), poteaux et poutres (`_Timber`), bandeau (`_Red`) "
    "solides ; neige, lanternes, vitres traversables. Proposition `solidParts = { \"Concrete\", \"WoodDark\", \"Stone\", \"Timber\" }`.",
]


def garage(a, v3):
    a.box("Concrete", (2 * GX, 2 * GY, SLAB), (0, 0, SLAB / 2), bevel=0.06 if v3 else 0.0)
    # poteaux d'angle
    for sx in (-1, 1):
        for sy in (-1, 1):
            ph = GWT - SLAB - 0.92   # sous la sabliere (aucun sommet commun : ilots fermes)
            if v3 and sy > 0:
                # version 3 (planche 64) : piliers de pierre massifs en facade, chapeau de bois sous la sabliere
                a.box("Stone", (1.3, 1.3, ph - 0.5), (sx * PX, sy * PY, SLAB + (ph - 0.5) / 2), bevel=0.06)
                a.box("Timber", (1.1, 1.1, 0.5), (sx * PX, sy * PY, SLAB + ph - 0.25), bevel=0.04)
            else:
                a.box("Timber", (0.9, 0.9, ph), (sx * PX, sy * PY, SLAB + ph / 2), bevel=0.04 if v3 else 0.0)
                a.box("Stone", (1.3, 1.3, 0.5), (sx * PX, sy * PY, SLAB + 0.25))   # sabot de pierre (v2 et v3)
    # mur du fond (-Y Blender = +Z Roblox) : y de -13,8 a -13,2 (la dameuse s'arrete a -12,27)
    wy, wt = -13.5, 0.6
    if v3:
        a.box("Stone", (2 * PX, 0.8, 2.4), (0, -13.4, SLAB + 1.2))
        a.box("WoodDark", (2 * PX, wt, GWT - SLAB - 2.4), (0, wy, SLAB + 2.4 + (GWT - SLAB - 2.4) / 2))
        a.box("WoodLight", (2 * PX, 1.0, 0.25), (0, -13.4, SLAB + 2.5))          # ceinture sur la pierre
    else:
        a.box("WoodDark", (2 * PX, wt, GWT - SLAB), (0, wy, SLAB + (GWT - SLAB) / 2))
    # fenetres chaudes du mur du fond (vitre traversante : visible dedans et dehors)
    wins = (-4.6, 4.6) if v3 else (4.6,)
    for x in wins:
        a.box("Glass", (2.6, wt + 0.06, 1.8), (x, wy, 7.4))
        for sy in ((-1, 1) if v3 else (-1,)):
            yy = wy + sy * (wt / 2 + 0.06)
            a.box("WoodLight", (3.0, 0.14, 0.2), (x, yy, 8.4))
            a.box("WoodLight", (3.0, 0.14, 0.2), (x, yy, 6.4))
            for dx in (-1.4, 1.4):
                a.box("WoodLight", (0.2, 0.14, 1.76), (x + dx, yy, 7.4))
            if v3:
                a.box("WoodLight", (0.12, 0.14, 1.76), (x, yy, 7.4))
        if v3:
            a.box("Snow", (2.9, 0.16, 0.12), (x, wy - wt / 2 - 0.1, 6.56))
    # sablieres, poutre avant (linteau), entraits
    for sx in (-1, 1):
        a.box("Timber", (0.9, 2 * PY + 0.9, 0.9), (sx * PX, 0, GWT - 0.45))
    a.box("Timber", (2 * PX - 0.9, 0.8, 0.8), (0, PY, GWT - 0.45))   # linteau entre les sablieres
    for y in ((-6.7, 0.0, 6.7) if v3 else (0.0,)):
        a.box("Timber", (2 * PX, 0.6, 0.7), (0, y, GWT - 0.35))
    # jambes de force : facade (au-dessus de la lame) et cotes
    for sx in (-1, 1):
        beam(a, "Timber", (sx * PX, PY, 9.6), (sx * (PX - 2.6), PY, GWT - 0.85), 0.4, 0.4)
        if v3:
            for sy in (-1, 1):
                beam(a, "Timber", (sx * PX, sy * PY, 9.6), (sx * PX, sy * (PY - 2.8), GWT - 0.85), 0.4, 0.4)
    # bandeau rouge sur le linteau (repere du garage, comme la greybox)
    a.box("Red", (2 * PX + 0.9, 0.12, 0.6), (0, PY + 0.51, GWT - 0.45))
    # toit a deux pans, faitage selon la profondeur (pignon vers l'allee) ; pignons en planches
    a.gable_roof(2 * (PX + 0.45), 2 * PY + 0.4, GWT, GPITCH, overhang=0.42, thick=0.45, snow=0.5, ridge_axis="Y",
                 roof_key="Roof", snow_key="Snow", gable_key="WoodDark")
    # panneau vierge sur le pignon avant
    sign_board(a, (0, PY + 0.33, GWT + 2.0), 5.2, 1.3, t=0.2, snow=False)
    # lanternes aux poteaux avant (cote exterieur de la facade)
    for sx in (-1, 1):
        a.box("Iron", (0.6, 0.08, 0.08), (sx * (PX + 0.8), PY - 0.2, 9.0))   # potence sur la face exterieure du poteau
        a.box("Iron", (0.06, 0.06, 0.35), (sx * (PX + 1.05), PY - 0.2, 8.82))
        if v3:
            lantern(a, (sx * (PX + 1.05), PY - 0.2, 7.3), 0.85)
        else:
            lantern2(a, (sx * (PX + 1.05), PY - 0.2, 7.5), 0.85)
    if v3:
        # charpente apparente sur le pignon avant (planche 64) : jambes en A, entrait retrousse, poincon au-dessus du panneau
        gy = PY + 0.19 + 0.1    # devant la face du pignon (y = PY + 0.19)
        for sx in (-1, 1):
            beam(a, "Timber", (sx * 7.8, gy, GWT + 0.15), (sx * 3.2, gy, GWT + 3.0), 0.3, 0.2)
        a.box("Timber", (6.8, 0.2, 0.3), (0, gy, GWT + 3.15))
        # abouts de chevrons sous les debords lateraux et stalactites de glace
        p = R(GPITCH)
        for sx in (-1, 1):
            for k in range(8):
                y = -12.25 + k * 3.5
                beam(a, "Timber", (sx * 8.7, y, GWT - 0.13 + math.tan(p) * 0.3),
                     (sx * 9.5, y, GWT - 0.13 - math.tan(p) * 0.5), 0.25, 0.25)
            for k in range(11):
                y = -12.5 + k * 2.5 + 0.4 * math.sin(k * 2.1)
                ln = 0.45 + 0.35 * (0.5 + 0.5 * math.sin(k * 1.3 + sx))
                a.cone("SnowShade", 0.12, ln, (sx * 9.72, y, GWT - 0.32), rot=(R(180), 0, 0), seg=4, smooth=False)
    # --- planche 65 (garage d'Emile) : equipement d'atelier, v2 et v3 ------------------------------------------
    # pictogramme de cle plate blanc sur le bandeau rouge (aucun texte)
    wy2 = PY + 0.51 + 0.08
    a.box("White", (1.2, 0.04, 0.16), (-0.15, wy2, GWT - 0.45))
    a.prism("White", [(0.45, -0.24), (0.78, -0.24), (0.9, -0.08), (0.64, -0.07), (0.64, 0.07), (0.9, 0.08), (0.78, 0.24),
                      (0.45, 0.24)], 0.04, (0, wy2, GWT - 0.45))
    a.cyl("White", 0.17, 0.04, (-0.8, wy2 - 0.02, GWT - 0.45), rot=(R(-90), 0, 0), seg=8, smooth=False)
    # coffre a outils rouge (coin arriere gauche, hors de la dameuse : |x| > 6,8)
    cx0 = -7.35   # entre le sabot du poteau arriere (x <= -7,9) et la dameuse (|x| <= 6,8)
    a.box("Red", (1.1, 0.9, 1.7), (cx0, -12.7, SLAB + 0.15 + 0.85), bevel=0.04 if v3 else 0.0)
    for k in range(4):
        a.box("Iron", (0.9, 0.05, 0.06), (cx0, -12.24, SLAB + 0.5 + k * 0.38))
    for dx in (-0.4, 0.4):
        a.cyl("Rubber", 0.12, 0.12, (cx0 + dx, -12.7, SLAB), seg=6, smooth=False)
    # etageres d'atelier (coin arriere droit) : montants, tablettes, bidons et pots
    sx0, nsh = 7.2, (3 if v3 else 2)
    for dx in (-0.7, 0.7):
        for dy in (-0.15, 0.55):
            a.box("Iron" if v3 else "Timber", (0.08, 0.08, 1.0 + 1.3 * nsh), (sx0 + dx, -13.15 + dy, SLAB + (1.0 + 1.3 * nsh) / 2))
    for k in range(nsh):
        z = SLAB + 0.9 + k * 1.3
        a.box("WoodLight", (1.5, 0.8, 0.1), (sx0, -12.8, z))
        for j, (dx, key) in enumerate(((-0.45, "Red"), (0.0, "Orange"), (0.45, "Red"))):
            if v3 or j != 1:
                a.box(key, (0.36, 0.3, 0.5), (sx0 + dx, -12.8, z + 0.3))
    # panneau a outils au mur du fond (ne depasse pas de 0,2 stud : la dameuse s'arrete 0,93 stud devant le mur)
    tx = 0.0 if v3 else -4.0
    a.box("WoodLight", (3.0, 0.08, 2.0), (tx, -13.16, 4.6))
    for k, dx in enumerate((-1.1, -0.55, 0.0, 0.55, 1.1)):
        ln = (0.9, 0.6, 1.1, 0.7, 0.8)[k]
        a.box("Iron", (0.1, 0.06, ln), (tx + dx, -13.08, 4.9 - ln / 2 + 0.3))
        a.box("Iron", (0.3, 0.06, 0.14), (tx + dx, -13.08, 4.9 + 0.3))
    if v3:
        # pelles a neige, pneus debout, jerricans (coin arriere gauche, au-dessus du coffre)
        for k, dx in enumerate((-0.5, 0.0, 0.5)):
            x = -5.4 + dx
            a.box("WoodLight", (0.1, 0.1, 3.4), (x, -13.08, 4.3), rot=(0, R(4 * (k - 1)), 0))
            a.box("Iron", (0.4, 0.06, 0.55), (x, -13.08, 2.4))
        for x in (-3.4, 3.4):
            a.cyl("Rubber", 1.0, 0.8, (x, -13.15, SLAB + 1.0), rot=(R(-90), 0, 0), seg=12)
            a.cyl("Iron", 0.5, 0.82, (x, -13.16, SLAB + 1.0), rot=(R(-90), 0, 0), seg=8, smooth=False)
        a.box("WoodLight", (1.4, 0.55, 0.12), (-7.2, -12.9, 6.0))
        for dx in (-0.35, 0.35):
            a.box("Red", (0.5, 0.35, 0.75), (-7.2 + dx, -12.9, 6.44), bevel=0.04)
        # fenetre chaude dans le pignon avant (au-dessus de l'entrait retrousse)
        gy = PY + 0.19
        a.box("Glass", (1.5, 0.12, 1.3), (0, gy + 0.06, GWT + 4.15))
        for dz in (-0.72, 0.72):
            a.box("WoodLight", (1.8, 0.16, 0.14), (0, gy + 0.1, GWT + 4.15 + dz))
        for dx in (-0.82, 0.0, 0.82):
            a.box("WoodLight", (0.14 if dx else 0.08, 0.16, 1.3), (dx, gy + 0.1, GWT + 4.15))
        # cheminee de pierre du poele (pan droit, vers l'arriere), chapeau de neige
        a.box("Stone", (1.4, 1.4, 5.2), (5.2, -9.0, 15.9), bevel=0.05)   # de 13,3 (au-dessus du plafond) a 18,5
        a.box("Concrete", (1.7, 1.7, 0.25), (5.2, -9.0, 18.62))
        a.box("Snow", (1.6, 1.6, 0.25), (5.2, -9.0, 18.87), bevel=0.08, smooth=True)
        # neige : petites congeres le long des cotes
        for sx in (-1, 1):
            dome(a, "SnowShade", (sx * 9.4, -10.5, 0.6), 0.55, 2.4, 0.4, seg=8, rings=2)
            dome(a, "Snow", (sx * 9.5, 11.0, 0.6), 0.45, 1.6, 0.3, seg=8, rings=2)


@asset("groomer_garage", "V1", "buildings", "MET_Building_GroomerGarage_A", "Garage de la dameuse, version 3 (réaliste)",
       budget=6000, footprint_studs=(20, 28), notes=GARAGE_NOTES + [
           "**Version 3** (nom attendu par `BuildingModels` : `MET_Assets.Buildings.MET_Building_GroomerGarage_A` ; référence des "
           "paliers : planches 64 et 65) : piliers de pierre massifs en façade, cheminée de pierre, fenêtre chaude dans le pignon, soubassement de pierre au fond, charpente apparente sur le "
           "pignon (jambes en A, entrait, poinçon), abouts de chevrons et stalactites sous les débords, deux fenêtres chaudes "
           "à meneau, trois entraits, jambes de force sur la façade et les côtés, deux lanternes ouvragées, atelier complet "
           "(coffre à outils rouge, étagères métalliques à 3 tablettes, panneau à outils, pelles à neige, deux pneus, "
           "jerricans), congères, arêtes biseautées.",
           "**Prêt pour les textures PBR** (Art Bible §21, sans nouvel envoi) : UV de `_WoodDark` à l'échelle de `wood_plank_wall` "
           "(1 image = 1,553 m, planches horizontales) et de `_Stone` à l'échelle de `rustic_stone_wall_02` (1,50 m). "
           "Finition facultative : `tools/blender/finish_garage_v3_studio.luau` (SurfaceAppearance avec les images déjà envoyées "
           "pour la location). Sans finition : matières Roblox WoodPlanks et Cobblestone, comme les petits endroits P8."])
def groomer_garage(a):
    a.uv_scale = {k: 2.0 / v for k, v in TEX_TILE.items()}   # UV en metres reels : finish() a deja tout mis en metres
    garage(a, True)
    s = finish(a)
    a.meta["Sign (Roblox, studs)"] = f"panneau `MET_Building_GroomerGarage_A_Sign_WoodLight`, centre {rb((0 + s.x, PY + 0.33 + s.y, GWT + 2.0))}, 5,2 × 1,3 studs, face vers −Z"
    a.meta["GaragePark (Roblox, studs)"] = "dameuse garée : (0 ; 0,6 ; −0,5), comme `GARAGE_PARK` (inchangé)"


@asset("groomer_garage_look2", "V1", "buildings", "MET_Building_GroomerGarage_A_Look2", "Garage de la dameuse, version 2 (bois et détails)",
       budget=3000, footprint_studs=(20, 28), notes=GARAGE_NOTES + [
           "**Version 2** (planches 64 et 65, palier 2 « garage fonctionnel ») : même structure que la version 3, poteaux de bois "
           "sur sabots de pierre, mur du fond tout en planches, une fenêtre, un seul entrait, jambes de force sur la façade, "
           "deux lanternes simples, coffre à outils rouge, étagère à 2 tablettes, panneau à outils, clé plate blanche sur le "
           "bandeau ; ni piliers de pierre, ni charpente apparente, ni cheminée, ni congères, ni biseaux.",
           "Branchement (Lead) : `lookAssets[2] = { \"Buildings/MET_Building_GroomerGarage_A_Look2\" }`, version 3 = "
           "`Buildings/MET_Building_GroomerGarage_A`."])
def groomer_garage_look2(a):
    garage(a, False)
    s = finish(a)
    a.meta["Sign (Roblox, studs)"] = f"panneau `MET_Building_GroomerGarage_A_Look2_Sign_WoodLight`, centre {rb((0 + s.x, PY + 0.33 + s.y, GWT + 2.0))}, 5,2 × 1,3 studs, face vers −Z"


# =========================================================================================================
# Fanions (genre Bunting, decor du Reveil `DecorBunting` -> spot Bunting1). Emprise proposee 12 x 2 studs.
BL = 5.5       # demi-ecart des poteaux (axes)
BUNT_NOTES = [
    "Genre de décor `Bunting` (fanions, bouton `DecorBunting` du Réveil, emplacement `Bunting1`). **Emprise proposée : "
    "12 × 2 studs** (à déclarer dans `Config/Buildings` par le Lead). Pivot au sol au centre, la guirlande court selon X.",
    "Couleurs : celles des pistes (vert, bleu, rouge), jamais de jaune (Art Bible §20, planche 42). Aucun texte.",
    "Décor fin : seuls les poteaux sont solides (`_WoodLight`, `_Bark`, `_Timber`) ; fanions, corde, neige et ampoules "
    "traversables.",
]


@asset("bunting_look1", "V1", "decor", "MET_Decor_Bunting_A_Look1", "Fanions, version 1 (blocs)",
       budget=200, footprint_studs=(12, 2), notes=BUNT_NOTES + [
           "**Version 1 « blocs »** : poteaux carrés, corde droite, 9 fanions carrés. Fourni pour que le Lead n'ait pas à "
           "dessiner ce genre neuf en Parts ; un greybox en code reste possible (mêmes cotes : poteaux 0,5 × 6,5 studs à "
           "x = ±5,5, corde à 6 studs)."])
def bunting_look1(a):
    for sx in (-1, 1):
        a.box("WoodLight", (0.5, 0.5, 6.5), (sx * BL, 0, 3.25))
    a.box("Timber", (2 * BL, 0.1, 0.1), (0, 0, 6.0))
    keys = ("PisteRed", "PisteBlue", "PisteGreen")
    for k in range(9):
        x = -BL + 0.9 + k * (2 * BL - 1.8) / 8
        a.box(keys[k % 3], (0.8, 0.06, 0.9), (x, 0, 5.5))
    # pieds en croix (stabilite visuelle, emprise de 12 x 2)
    for sx in (-1, 1):
        a.box("WoodLight", (1.0, 2.0, 0.25), (sx * BL, 0, 0.125))
    s = finish(a)


def bunting_curve(t, z0, sag):
    """Point de la corde (t de 0 a 1 entre les poteaux)."""
    return Vector((-BL + 2 * BL * t, 0.0, z0 - sag * 4 * t * (1 - t)))


@asset("bunting_look2", "V1", "decor", "MET_Decor_Bunting_A_Look2", "Fanions, version 2 (bois et détails)",
       budget=400, footprint_studs=(12, 2), notes=BUNT_NOTES + [
           "**Version 2** : poteaux ronds en bois clair sur pied en croix, chapeaux de neige, corde qui pend, 11 fanions "
           "triangulaires peints (rouge, bleu, vert)."])
def bunting_look2(a):
    for sx in (-1, 1):
        a.cyl("WoodLight", 0.25, 6.6, (sx * BL, 0, 0), seg=6, smooth=False)
        a.box("Snow", (0.6, 0.6, 0.2), (sx * BL, 0, 6.7))
        a.box("WoodLight", (1.0, 0.25, 0.25), (sx * BL, 0, 0.125))
        a.box("WoodLight", (0.25, 2.0, 0.25), (sx * BL, 0, 0.125))
    z0, sag = 6.2, 0.9
    pts = [bunting_curve(i / 6, z0, sag) for i in range(7)]
    for p0, p1 in zip(pts, pts[1:]):
        beam(a, "Timber", p0, p1, 0.08, 0.08)
    keys = ("PisteRed", "PisteBlue", "PisteGreen")
    for k in range(11):
        t = (k + 1) / 12
        p = bunting_curve(t, z0, sag)
        a.prism(keys[k % 3], [(-0.4, 0.0), (0.4, 0.0), (0.0, -1.0)], 0.05, (p.x, 0, p.z - 0.04))
    finish(a)


@asset("bunting", "V1", "decor", "MET_Decor_Bunting_A", "Fanions, version 3 (réaliste)",
       budget=600, footprint_studs=(12, 2), notes=BUNT_NOTES + [
           "**Version 3** : poteaux en rondins (`_Bark`) à bout taillé, pied en croix, chapeaux de neige arrondis, corde de "
           "chanvre continue, 11 fanions de toile (`_Fabric`, `_FabricBlue`, `_FabricGreen`, nouvelles clés de palette) "
           "légèrement pliés par le vent, petites ampoules chaudes entre les fanions (contraste chaud/froid la nuit).",
           "Nouvelles clés de palette `FabricBlue` #2F6FD6 et `FabricGreen` #2FA84F (matière Fabric) : "
           "`tools/blender/apply_palette_studio.luau` est régénéré ; recopier dans `tools/studio/ApplyPalette.luau` avant l'import."])
def bunting(a):
    for sx in (-1, 1):
        a.cyl("Bark", 0.28, 6.5, (sx * BL, 0, 0), seg=8)
        a.cone("Bark", 0.26, 0.37, (sx * BL, 0, 6.46), seg=8, smooth=False)
        dome(a, "Snow", (sx * BL, 0, 6.62), 0.34, 0.34, 0.2, seg=8, rings=2)
        a.box("Timber", (1.0, 0.28, 0.28), (sx * BL, 0, 0.14))
        a.box("Timber", (0.28, 2.0, 0.28), (sx * BL, 0, 0.14))
        for d in (-1, 1):   # contrefiches
            beam(a, "Timber", (sx * BL, d * 0.95, 0.2), (sx * BL, d * 0.2, 1.4), 0.14, 0.14)
        dome(a, "SnowShade", (sx * BL, 0, 0.0), 0.5, 0.9, 0.25, seg=8, rings=2)
    z0, sag = 6.2, 0.9
    pts = [bunting_curve(i / 10, z0, sag) for i in range(11)]
    tube(a, "Timber", [p + Vector((0, 0, 0)) for p in pts], 0.05, seg=4, smooth=True)
    keys = ("Fabric", "FabricBlue", "FabricGreen")
    for k in range(11):
        t = (k + 0.5) / 11
        p = bunting_curve(t, z0, sag)
        yaw = R(9 * math.sin(k * 1.7))
        pitch = R(7 + 4 * math.cos(k * 2.3))
        with Place(a, (p.x, 0, p.z - 0.05), (pitch, 0, yaw)):
            a.prism(keys[k % 3], [(-0.36, 0.0), (0.0, 0.0), (0.0, -0.95)], 0.04, (0, 0, 0), rot=(0, 0, R(-6)))
            a.prism(keys[k % 3], [(0.0, 0.0), (0.36, 0.0), (0.0, -0.95)], 0.04, (0, 0, 0), rot=(0, 0, R(6)))
        if k % 2 == 0 and 0 < k < 10:
            q = bunting_curve((k + 1) / 11, z0, sag)
            octa(a, "Light", (q.x, 0, q.z - 0.2), 0.11)
    finish(a)
