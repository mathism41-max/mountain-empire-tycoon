# model_kit_slope.py : KIT DES PISTES (lot D de l'agent Art permanent, DEC-078, DEC-084, DEC-088).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_kit_slope.py -- <racine> [--no-render]
# Produit : assets/blender/kit_slope/kit_slope.blend, assets/models/kit_slope/<piece>.fbx (+ _parts.json), planches
#   kit_slope_sheet.png (objets etiquetes, avatar de 5 studs) et kit_slope_depart.png (depart de piste compose : portique,
#   bornes, file d'attente a poteaux rouges et cordons, arche, eclairage), tools/blender/finish_kit_slope_studio.luau,
#   docs/reports/import-kit-slope-<date>.md, assets/models/kit_slope/kit_summary.json
#
# Commande : lot D de docs/reports/art-inventaire-planches-2026-12-09.md, etape U3 (pistes) :
#  - planche 115 : portique de depart des pistes des 3 paliers, borne de forfait (tourniquet tripode) des 3 paliers ;
#    DEC-078 : file d'attente a POTEAUX ROUGES relies par des CORDONS ;
#  - planche 133 : arche de depart a banderole VIERGE, banniere sur mat, porte de slalom (couleur posee par le code) ;
#  - planche 134 : torche, projecteur de piste sur pylone, lampadaire a banniere vierge.
# Aucun texte, logo ni marque (DEC-050) : panneaux et bannieres VIERGES (SurfaceGui pose par le jeu, reperes `Sign`).
# Palier 1 « blocs » en couleurs bois (DEC-077) : cles Block*, jamais de couleur vive.
#
# GRILLE (Art Bible §35.1) : pivot au centre, au sol ; l'avant = +Y Blender = -Z Roblox (cote file d'attente).
# Portique : les skieurs le traversent selon Y ; les 3 couloirs sont aux reperes `Gate_1` a `Gate_3` (bornes).
import bpy, sys, os, math, json
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = V.U
CAT = "kit_slope"
PFX = "MET_KitSlope_"

KEYS = {
    "BannerNavy": ("1E3A78", "Fabric", 0.90, 0.0, False, "toile bleu nuit des bannieres et de l'arche (planches 133, 134)"),
    "Cord": ("9E1F27", "Fabric", 0.90, 0.0, False, "cordon rouge de la file d'attente (DEC-078)"),
    "Screen": ("4FA3D9", "Neon", 0.30, 0.0, False, "ecran de borne de forfait (lueur bleue)"),
    "Brass": ("B08D57", "Metal", 0.40, 1.0, False, "laiton : pommeaux, mousquetons"),
    "Fire": ("FF8A3A", "Neon", 0.30, 0.0, False, "flammes des torches (Neon, aucune PointLight)"),
    "Void": ("FF00FF", "SmoothPlastic", 1.0, 0.0, False, "piece de travail supprimee avant export (jamais exportee)"),
}
S.register_keys(S.BLOCK_KEYS)
S.register_keys(KEYS)


def cols(*boxes):
    c = V.Cols()
    for i, (mn, mx) in enumerate(boxes):
        c.add(f"Body_{i + 1}" if len(boxes) > 1 else "Body", mn, mx)
    return c


def open_roof(a, width, length, wall_top, pitch, ov_side=1.2, thick=0.5, snow=0.9, roof_key="WoodDark"):
    """Toit a deux pans OUVERT (faitage selon Y, longueur totale `length`, pignons vides : ferme apparente)."""
    top = a.gable_roof(width, length - 2 * ov_side, wall_top, pitch, overhang=ov_side, thick=thick, snow=snow,
                       ridge_axis="Y", roof_key=roof_key, snow_key="Snow", gable_key="Void")
    k = "Void" if not a.group else f"{a.group}_Void"
    a.bms.pop(k).free()
    return top


def ridge_z(width, wall_top, pitch):
    return wall_top + math.tan(R(pitch)) * width / 2


# =========================================================================================================
# 1-3. PORTIQUE DE DEPART (planche 115)
GX, GY, GT = 8.3, 1.8, 11.5        # poteaux en x = ±GX, y = ±GY ; dessus des entraits
LANES = (-4.6, 0.0, 4.6)


def gate_markers(sign_z, sign_b_z=None, lights=()):
    m = {f"Gate_{i + 1}": ((x, 0.0, 0.0), (0, 1, 0)) for i, x in enumerate(LANES)}
    m["Sign"] = ((0, GY + 0.9, sign_z), (0, 1, 0))
    if sign_b_z is not None:
        m["Sign_B"] = ((0, GY + 0.55, sign_b_z), (0, 1, 0))
    for i, p in enumerate(lights):
        m[f"Lights_{i + 1}"] = (p, None)
    return m


def b_gate_3(a):
    # socles de pierre, chapeaux, poteaux, entraits, sablieres, aisseliers
    for sx in (-1, 1):
        x = sx * GX
        a.bx("Stone", (x - 1.4, -GY - 1.0, 0), (x + 1.4, GY + 1.0, 3.4))
        a.bx("Concrete", (x - 1.6, -GY - 1.2, 3.4), (x + 1.6, GY + 1.2, 3.8), bevel=0.06)
        for y in (-GY, GY):
            a.bx("Timber", (x - 0.6, y - 0.6, 3.8), (x + 0.6, y + 0.6, GT), grain=(0, 0, 1))
            a.beam("Timber", (x - sx * 0.55, y, GT - 3.0), (x - sx * 2.6, y, GT - 0.4), 0.5, 0.5)
            a.bx("WoodDark", (x - 0.7, y + (0.6 if y > 0 else -0.68), 5.0), (x + 0.7, y + (0.68 if y > 0 else -0.6), 9.5))
        a.bx("Timber", (x - 0.5, -GY - 0.6, GT - 0.9), (x + 0.5, GY + 0.6, GT), grain=(0, 1, 0))
        for x0, x1 in ((x - 1.55, x - 0.65), (x + 0.65, x + 1.55)):
            a.bx("Snow", (x0, -GY - 1.15, 3.8), (x1, GY + 1.15, 4.05), bevel=0.08, smooth=True)
        V.drift(a, (x, GY + 1.3, 0), (2.0, 0.9, 0.8), sub=1)
    for y in (-GY, GY):
        a.bx("Timber", (-GX - 1.0, y - 0.45, GT - 1.1), (GX + 1.0, y + 0.45, GT), grain=(1, 0, 0))
    # ferme apparente du pignon avant et arriere
    W = 2 * GX + 2.0
    PITCH = 32.0
    rz = ridge_z(W, GT, PITCH)
    for y in (-GY, GY):
        a.bx("Timber", (-0.35, y - 0.35, GT), (0.35, y + 0.35, rz - 0.2), grain=(0, 0, 1))
        for sx in (-1, 1):
            a.beam("Timber", (0, y, GT + 1.4), (sx * 4.2, y, GT + 0.2 + math.tan(R(PITCH)) * (W / 2 - 4.2) - 0.3), 0.4, 0.4)
    open_roof(a, W, 2 * (GY + 2.4), GT, PITCH, ov_side=1.3, thick=0.55, snow=1.0)
    # rives decoupees (dents) et glacons
    span = W / 2 + 1.3
    for y in (-GY - 2.25, GY + 2.25):
        for sx in (-1, 1):
            p0 = (sx * span, y, GT - math.tan(R(PITCH)) * 1.3 + 0.1)
            p1 = (0, y, rz + 0.1)
            a.beam("WoodDark", p0, p1, 0.3, 0.9)
            for k in range(1, 9):
                t = k / 9
                q = Vector(p0).lerp(Vector(p1), t)
                a.cone("WoodDark", 0.22, 0.45, (q.x, q.y, q.z - 0.6), rot=(R(180), 0, 0), seg=4, smooth=False)
    for sx in (-1, 1):
        V.icicles_y(a, -GY - 2.2, GY + 2.2, sx * (span - 0.2), GT - math.tan(R(PITCH)) * 1.3 - 0.2, 8, hmax=1.6, seed=sx)
    # enseignes vierges : principale sous le faitage, secondaire pendue sous l'entrait
    V.sign_board(a, (0, GY + 0.55, GT + 1.6), 9.0, 1.7, t=0.3, snow=False)
    g = a.group
    a.group = "SignB"
    a.bx("WoodLight", (-3.6, GY + 0.35, 8.9), (3.6, GY + 0.65, 10.0), grain=(1, 0, 0))
    a.group = g
    for x in (-3.0, 3.0):
        a.beam("Iron", (x, GY + 0.5, 10.0), (x, GY + 0.5, GT - 1.1), 0.08, 0.08)
    # lanternes sur potence, cote interieur des poteaux avant
    lights = []
    for sx in (-1, 1):
        x = sx * (GX - 0.6)
        a.beam("Iron", (x, GY + 0.3, 8.6), (x - sx * 1.4, GY + 0.3, 8.6), 0.12, 0.12)
        a.beam("Iron", (x, GY + 0.3, 7.6), (x - sx * 1.0, GY + 0.3, 8.6), 0.08, 0.08)
        a.beam("Iron", (x - sx * 1.3, GY + 0.3, 8.6), (x - sx * 1.3, GY + 0.3, 8.1), 0.06, 0.06)
        lights.append(V.lantern(a, (x - sx * 1.3, GY + 0.3, 6.5), s=1.0))
    a.group = None
    return dict(cols=cols(((-GX - 1.4, -GY - 1.0, 0), (-GX + 1.4, GY + 1.0, 3.8)), ((GX - 1.4, -GY - 1.0, 0), (GX + 1.4, GY + 1.0, 3.8)),
                          ((-GX - 0.6, -GY - 0.6, 3.8), (-GX + 0.6, GY + 0.6, GT)), ((GX - 0.6, -GY - 0.6, 3.8), (GX + 0.6, GY + 0.6, GT))),
                markers=gate_markers(GT + 1.6, 9.45, lights),
                groups_doc=["Portique de départ des pistes, palier 3 (planche 115) : socles de pierre texturée, 4 poteaux "
                            "de bois sombre, aisseliers, ferme apparente, toit de planches enneigé (neige épaisse, rives "
                            "dentelées, glaçons), 2 lanternes sur potence (`Lights_1`, `Lights_2`).",
                            "Enseignes VIERGES : `_Sign_WoodLight` sous le faîtage (repère `Sign`) et `_SignB_WoodLight` "
                            "pendue sous l'entrait (repère `Sign_B`) : textes posés par le jeu (DEC-050).",
                            "3 couloirs de 4,6 studs : bornes `Turnstile_A*` aux repères `Gate_1` à `Gate_3` ; la file "
                            "d'attente (`QueuePost_Red`, `QueueRope_*`) se pose devant (+Y Blender = −Z Roblox)."])


def b_gate_2(a):
    for sx in (-1, 1):
        x = sx * GX
        for y in (-GY, GY):
            a.bx("WoodLight", (x - 0.5, y - 0.5, 0), (x + 0.5, y + 0.5, GT), grain=(0, 0, 1))
            a.beam("WoodLight", (x - sx * 0.45, y, GT - 2.6), (x - sx * 2.2, y, GT - 0.4), 0.4, 0.4)
        a.beam("WoodLight", (x, -GY + 0.4, 1.0), (x, GY - 0.4, 4.4), 0.35, 0.3)
        a.beam("WoodLight", (x, GY - 0.4, 1.0), (x, -GY + 0.4, 4.4), 0.35, 0.3)
        a.bx("WoodLight", (x - 0.4, -GY - 0.5, GT - 0.8), (x + 0.4, GY + 0.5, GT), grain=(0, 1, 0))
        for z in (1.2, 2.6):
            a.bx("WoodLight", (x - 3.6 if sx < 0 else x + 0.5, GY - 0.15, z), (x - 0.5 if sx < 0 else x + 3.6, GY + 0.15, z + 0.4),
                 grain=(1, 0, 0))
        a.bx("WoodLight", (x + (-3.6 if sx < 0 else 3.2), GY - 0.2, 0), (x + (-3.2 if sx < 0 else 3.6), GY + 0.2, 3.3))
    for y in (-GY, GY):
        a.bx("WoodLight", (-GX - 0.8, y - 0.4, GT - 0.9), (GX + 0.8, y + 0.4, GT), grain=(1, 0, 0))
    W = 2 * GX + 1.6
    PITCH = 32.0
    rz = ridge_z(W, GT, PITCH)
    for y in (-GY, GY):
        a.bx("WoodLight", (-0.3, y - 0.3, GT), (0.3, y + 0.3, rz - 0.2), grain=(0, 0, 1))
        for sx in (-1, 1):
            a.beam("WoodLight", (0, y, GT + 1.2), (sx * 4.0, y, GT + 0.2 + math.tan(R(PITCH)) * (W / 2 - 4.0) - 0.3), 0.35, 0.35)
    open_roof(a, W, 2 * GY + 3.6, GT, PITCH, ov_side=1.0, thick=0.45, snow=0.45, roof_key="WoodLight")
    V.sign_board(a, (0, GY + 0.5, GT - 2.0), 8.0, 1.5, t=0.3, snow=False)
    return dict(cols=cols(((-GX - 0.5, -GY - 0.5, 0), (-GX + 0.5, GY + 0.5, GT)), ((GX - 0.5, -GY - 0.5, 0), (GX + 0.5, GY + 0.5, GT))),
                markers=gate_markers(GT - 2.0),
                groups_doc=["Portique palier 2 (planche 115) : charpente de bois clair (poteaux, aisseliers, croix de "
                            "Saint-André basses, ferme simple), toit de planches peu enneigé, barrières à 2 lisses vers "
                            "l'extérieur, enseigne vierge (`Sign`) sous l'entrait. Mêmes couloirs `Gate_1` à `Gate_3`."])


def b_gate_1(a):
    for sx in (-1, 1):
        x = sx * GX
        a.bx("BlockStone", (x - 1.5, -1.5, 0), (x + 1.5, 1.5, 3.0))
        a.bx("BlockLight", (x - 1.1, -1.1, 3.0), (x + 1.1, 1.1, 10.5))
    a.bx("BlockDark", (-GX - 1.3, -1.3, 10.5), (GX + 1.3, 1.3, 12.3))
    a.bx("BlockLight", (-5.0, 1.3, 10.0), (5.0, 1.8, 12.8))
    a.bx("White", (-5.0, -0.6, 12.8), (5.0, 1.8, 13.3))
    return dict(cols=cols(((-GX - 1.5, -1.5, 0), (-GX + 1.5, 1.5, 12.3)), ((GX - 1.5, -1.5, 0), (GX + 1.5, 1.5, 12.3))),
                markers=gate_markers(11.4),
                groups_doc=["Portique palier 1 « blocs » (DEC-077, planche 115) : 2 piliers bruns sur socles gris, linteau "
                            "sombre, panneau clair vierge (`Sign`) coiffé de blanc. Mêmes couloirs."])


# =========================================================================================================
# 4-6. BORNE DE FORFAIT, TOURNIQUET TRIPODE (planche 115, zone details)
def tripod(a, hub, key="Steel", L=1.9, r=0.07):
    """3 bras sur un cone d'axe incline (vers +X et le bas) : le bras du haut barre le couloir a l'horizontale."""
    ax = Vector((0.707, 0, -0.707))
    u = Vector((0.707, 0, 0.707))
    v = Vector((0, 1, 0))
    hub = Vector(hub)
    g = a.group
    a.group = "Arms"
    q = ax.to_track_quat("Z", "Y").to_euler()
    a.cyl("Iron", 0.28, 0.4, tuple(hub - ax * 0.1), rot=tuple(q), seg=8)
    for th in (0.0, 120.0, 240.0):
        t = R(th)
        d = ax * math.cos(R(45)) + (u * math.cos(t) + v * math.sin(t)) * math.sin(R(45))
        S.rod(a, key, tuple(hub + ax * 0.2), tuple(hub + ax * 0.2 + d * L), r, seg=6)
    a.group = g


def b_turnstile_3(a):
    a.bx("Stone", (-0.75, -1.6, 0), (0.75, 1.6, 0.5))
    a.bx("Steel", (-0.55, -1.4, 0.5), (0.55, 1.4, 3.0), bevel=0.06)
    a.bx("Iron", (-0.6, -1.45, 2.95), (0.6, 1.45, 3.15), bevel=0.04)
    a.box("Iron", (0.9, 0.7, 0.1), (0, 1.0, 3.3), rot=(R(25), 0, 0))
    a.box("Screen", (0.7, 0.5, 0.04), (0, 1.02, 3.37), rot=(R(25), 0, 0))
    a.bx("Iron", (-0.6, 1.4, 0.6), (0.6, 1.45, 2.9))
    for k, key in enumerate(("PisteGreen", "PisteRed")):
        a.cyl(key, 0.1, 0.06, (0.35 - 0.7 * k, 1.45, 2.4), rot=(R(-90), 0, 0), seg=8)
    # scanner sur mat a l'avant
    a.cyl("Steel", 0.1, 1.6, (0, 1.2, 3.15), seg=8)
    a.bx("Steel", (-0.35, 0.95, 4.7), (0.35, 1.45, 5.6), bevel=0.05)
    a.bx("Screen", (-0.25, 1.45, 4.9), (0.25, 1.48, 5.4))
    a.bx("PisteGreen", (-0.12, 1.45, 5.45), (0.12, 1.5, 5.52))
    tripod(a, (0.6, 0.3, 2.55))
    return dict(cols=cols(((-0.75, -1.6, 0), (0.75, 1.6, 3.15))),
                markers={"Pass": ((2.3, 0, 0), (0, -1, 0)), "Scan": ((0, 1.5, 5.15), (0, 1, 0))},
                groups_doc=["Borne de forfait palier 3 : coffre d'acier sur socle de pierre, écran incliné (`_Screen`, "
                            "Neon bleu), voyants vert et rouge, scanner sur mât (repère `Scan`), tourniquet tripode "
                            "(groupe `Arms` : moyeu + 3 bras, axe incliné ; le code le fait tourner de 120° au passage). "
                            "Repère `Pass` = milieu du couloir à droite de la borne (+X)."])


def b_turnstile_2(a):
    a.bx("WoodLight", (-0.55, -1.4, 0), (0.55, 1.4, 3.0), grain=(0, 0, 1))
    for y in (-1.4, 1.4):
        a.bx("Timber", (-0.6, y - 0.15, 0), (0.6, y + 0.15, 3.0), grain=(0, 0, 1))
    a.bx("Timber", (-0.65, -1.6, 3.0), (0.65, 1.6, 3.25), grain=(0, 1, 0))
    a.box("Iron", (0.8, 0.6, 0.1), (0, 1.0, 3.38), rot=(R(25), 0, 0))
    a.box("Screen", (0.6, 0.42, 0.04), (0, 1.02, 3.45), rot=(R(25), 0, 0))
    tripod(a, (0.6, 0.3, 2.55))
    return dict(cols=cols(((-0.65, -1.6, 0), (0.65, 1.6, 3.25))),
                markers={"Pass": ((2.3, 0, 0), (0, -1, 0)), "Scan": ((0, 1.0, 3.45), (0, 1, 0))},
                groups_doc=["Borne palier 2 : coffre de planches à montants sombres, petit écran, tourniquet d'acier "
                            "(groupe `Arms`)."])


def b_turnstile_1(a):
    a.bx("BlockStone", (-0.6, -1.4, 0), (0.6, 1.4, 3.0))
    a.bx("BlockLight", (-0.7, -1.5, 3.0), (0.7, 1.5, 3.4))
    g = a.group
    a.group = "Arms"
    a.bx("BlockStone", (0.6, 0.1, 2.3), (0.9, 0.5, 2.7))
    a.bx("BlockStone", (0.9, 0.2, 2.4), (2.5, 0.4, 2.6))
    a.beam("BlockStone", (0.9, 0.3, 2.4), (1.6, 0.9, 1.2), 0.2, 0.2)
    a.beam("BlockStone", (0.9, 0.3, 2.4), (1.6, -0.3, 1.2), 0.2, 0.2)
    a.group = g
    return dict(cols=cols(((-0.7, -1.5, 0), (0.7, 1.5, 3.4))),
                markers={"Pass": ((2.3, 0, 0), (0, -1, 0)), "Scan": ((0, 0, 3.4), (0, 1, 0))},
                groups_doc=["Borne palier 1 « blocs » : coffre gris, dessus brun clair, bras en blocs gris (groupe `Arms`)."])


# =========================================================================================================
# 7-9. FILE D'ATTENTE : POTEAUX ROUGES ET CORDONS (DEC-078)
POST_H = 3.4
HOOK_Z = 3.0


def b_queue_post(a):
    a.cyl("Iron", 0.6, 0.12, (0, 0, 0), seg=12)
    a.cyl("Iron", 0.45, 0.18, (0, 0, 0.12), r2=0.15, seg=12)
    a.cyl("Red", 0.13, POST_H - 0.5, (0, 0, 0.3), seg=10)
    a.cyl("Brass", 0.18, 0.12, (0, 0, POST_H - 0.2), seg=10)
    a.uvsphere("Brass", 0.2, (0, 0, POST_H), seg=8, rings=5)
    for d in ((1, 0), (-1, 0), (0, 1), (0, -1)):
        a.bx("Brass", (d[0] * 0.17 - 0.06, d[1] * 0.17 - 0.06, HOOK_Z - 0.1), (d[0] * 0.17 + 0.06, d[1] * 0.17 + 0.06, HOOK_Z + 0.1))
    return dict(cols=cols(((-0.3, -0.3, 0), (0.3, 0.3, POST_H))),
                markers={f"Hook_{n}": ((d[0] * 0.2, d[1] * 0.2, HOOK_Z), (d[0], d[1], 0))
                         for n, d in (("E", (1, 0)), ("W", (-1, 0)), ("N", (0, -1)), ("S", (0, 1)))},
                groups_doc=["Poteau de file d'attente rouge (DEC-078) : socle de fonte, fût rouge, pommeau de laiton, "
                            "4 crochets (repères `Hook_E`, `Hook_W`, `Hook_N`, `Hook_S` à 3 studs du sol)."])


def rope(a, L, sag=0.55):
    n = 12
    half = L / 2 - 0.2
    pts = [Vector((-half + 2 * half * i / n, 0, HOOK_Z - sag * (1 - ((2 * i / n) - 1) ** 2))) for i in range(n + 1)]
    for i in range(n):
        S.rod(a, "Cord", tuple(pts[i]), tuple(pts[i + 1]), 0.09, seg=6)
    for s in (-1, 1):
        a.bx("Brass", (s * half - 0.12, -0.08, HOOK_Z - 0.12), (s * half + 0.12, 0.08, HOOK_Z + 0.12))
    return dict(cols=None, groups_doc=[f"Cordon rouge de {L:g} studs entre deux poteaux (entraxe {L:g}), flèche de "
                                       f"{sag:g} stud, mousquetons de laiton. Pivot au sol au milieu ; sans collision (le "
                                       "code pose une barrière invisible si les PNJ doivent la respecter)."])


def b_rope_8(a):
    return rope(a, 8.0)


def b_rope_4(a):
    return rope(a, 4.0, sag=0.3)


# =========================================================================================================
# 10-12. ARCHE, BANNIERE, PORTE DE SLALOM (planche 133)
def b_banner_arch(a):
    X = 10.0
    for sx in (-1, 1):
        x = sx * X
        a.bx("Iron", (x - 1.3, -1.3, 0), (x + 1.3, 1.3, 0.3))
        a.bx("BannerNavy", (x - 0.85, -0.85, 0.3), (x + 0.85, 0.85, 10.0), bevel=0.15)
        for sy in (-1, 1):
            a.bx("White", (x - 0.86, sy * 0.86 - 0.03, 0.6), (x + 0.86, sy * 0.86 + 0.03, 0.8))
        V.drift(a, (x, 0.9, 0), (1.6, 0.8, 0.6), sub=1)
    g = a.group
    a.group = "Sign"
    a.bx("BannerNavy", (-X - 0.85, -0.5, 10.0), (X + 0.85, 0.5, 12.8), bevel=0.12)
    a.group = g
    for z in (10.05, 12.6):
        for sy in (-1, 1):
            a.bx("White", (-X - 0.7, sy * 0.52 - 0.02, z), (X + 0.7, sy * 0.52 + 0.02, z + 0.15))
    a.bx("Snow", (-X - 0.8, -0.45, 12.8), (X + 0.8, 0.45, 13.05), bevel=0.08, smooth=True)
    return dict(cols=cols(((-X - 0.9, -0.9, 0), (-X + 0.9, 0.9, 12.8)), ((X - 0.9, -0.9, 0), (X + 0.9, 0.9, 12.8))),
                markers={"Sign": ((0, 0.55, 11.4), (0, 1, 0)), "Sign_Back": ((0, -0.55, 11.4), (0, -1, 0)),
                         "Finish": ((0, 0, 0), (0, 1, 0))},
                groups_doc=["Arche de départ ou d'arrivée (planche 133) : 2 colonnes de toile bleu nuit à liserés blancs "
                            "sur platines, banderole VIERGE `_Sign_BannerNavy` de 21,7 × 2,8 studs (repères `Sign` devant, "
                            "`Sign_Back` derrière : texte ou emblème de la station posé par le jeu), neige dessus. "
                            "Passage libre de 18,3 studs."])


def b_banner_pole(a):
    a.bx("Concrete", (-0.8, -0.8, 0), (0.8, 0.8, 0.6), bevel=0.05)
    a.bx("Snow", (-0.75, -0.75, 0.6), (0.75, 0.75, 0.75), bevel=0.06, smooth=True)
    a.cyl("Iron", 0.14, 12.0, (0, 0, 0.6), seg=8)
    a.uvsphere("Brass", 0.22, (0, 0, 12.7), seg=8, rings=5)
    a.beam("Iron", (0, 0, 12.0), (2.7, 0, 12.0), 0.12, 0.12)
    a.beam("Iron", (0, 0, 6.2), (2.7, 0, 6.2), 0.1, 0.1)
    g = a.group
    a.group = "Sign"
    a.bx("BannerNavy", (0.35, -0.04, 6.3), (2.6, 0.04, 11.9))
    a.group = g
    for z in (6.4, 11.65):
        a.bx("White", (0.35, -0.06, z), (2.6, 0.06, z + 0.15))
    return dict(cols=cols(((-0.8, -0.8, 0), (0.8, 0.8, 0.75)), ((-0.2, -0.2, 0.75), (0.2, 0.2, 12.0))),
                markers={"Sign": ((1.47, 0.05, 9.1), (0, 1, 0)), "Sign_Back": ((1.47, -0.05, 9.1), (0, -1, 0))},
                groups_doc=["Bannière sur mât (planche 133) : socle lesté, mât de fer, oriflamme VIERGE bleu nuit "
                            "2,25 × 5,6 studs tendue entre 2 bras (`_Sign_BannerNavy`, repères `Sign` et `Sign_Back`)."])


def b_slalom_gate(a):
    for sx in (-1, 1):
        a.cyl("Accent", 0.1, 6.4, (sx * 1.5, 0, 0), seg=8)
        a.uvsphere("White", 0.13, (sx * 1.5, 0, 6.45), seg=6, rings=4)
        for z in (3.9, 5.9):
            a.cyl("White", 0.14, 0.15, (sx * 1.5, 0, z), seg=8)
    g = a.group
    a.group = "Sign"
    a.bx("Accent", (-1.4, -0.03, 3.95), (1.4, 0.03, 6.0))
    a.group = g
    return dict(cols=None, markers={"Sign": ((0, 0.05, 4.95), (0, 1, 0)), "Pass": ((0, 0, 0), (0, 1, 0))},
                groups_doc=["Porte de slalom (planche 133) : 2 piquets et toile VIERGE en couleur `Accent` (rouge ou bleu "
                            "posé par le code, comme les panneaux de piste) ; colliers blancs. Sans collision."])


# =========================================================================================================
# 13-15. ECLAIRAGE (planche 134)
def b_floodlight(a):
    H = 11.0
    base, top = 2.0, 0.9
    for sx in (-1, 1):
        a.bx("Timber", (sx * base - 0.4, -base - 0.8, 0), (sx * base + 0.4, base + 0.8, 0.5), grain=(0, 1, 0))
        for sy in (-1, 1):
            a.beam("Iron", (sx * base, sy * base, 0.5), (sx * top, sy * top, H), 0.3, 0.3)
    levels = (0.5, 3.5, 6.3, 8.8, H)
    def half(z):
        return base + (top - base) * (z - 0.5) / (H - 0.5)
    for i in range(len(levels) - 1):
        z0, z1 = levels[i], levels[i + 1]
        h0, h1 = half(z0), half(z1)
        for f in range(4):
            M = Matrix.Rotation(R(90 * f), 3, "Z")
            p = [M @ Vector(c) for c in ((-h0, h0, z0), (h1, h1, z1), (h0, h0, z0), (-h1, h1, z1))]
            a.beam("Iron", tuple(p[0]), tuple(p[1]), 0.14, 0.14)
            a.beam("Iron", tuple(p[2]), tuple(p[3]), 0.14, 0.14)
            q = [M @ Vector(c) for c in ((-h1, h1, z1), (h1, h1, z1))]
            a.beam("Iron", tuple(q[0]), tuple(q[1]), 0.16, 0.16)
    a.bx("Iron", (-1.4, -1.4, H), (1.4, 1.4, H + 0.25))
    a.bx("Snow", (-1.35, -1.35, H + 0.25), (1.35, 1.35, H + 0.4), bevel=0.06, smooth=True)
    a.cyl("Iron", 0.16, 1.6, (0, 0, H + 0.25), seg=8)
    a.bx("Iron", (-1.6, -0.12, H + 1.7), (1.6, 0.12, H + 1.9))
    a.bx("Iron", (-1.6, -0.12, H + 3.2), (1.6, 0.12, H + 3.4))
    lights = {}
    tilt = R(-20)
    k = 0
    for zc in (H + 2.3, H + 3.95):
        for xc in (-0.85, 0.85):
            k += 1
            M = S.about((xc, 0.3, zc), rx=tilt)
            vs = a.box("Iron", (1.4, 0.7, 1.3), (xc, 0.2, zc), bevel=0.06)
            vs += a.box("Iron", (1.5, 0.12, 1.4), (xc, 0.6, zc))
            S.xform(vs, M)
            vs = a.box("Light", (1.2, 0.06, 1.1), (xc, 0.69, zc))
            S.xform(vs, M)
            lights[f"Light_{k}"] = ((xc, 0.9, zc), (0, math.cos(tilt), math.sin(tilt)))
    return dict(cols=cols(((-2.3, -2.3, 0), (2.3, 2.3, H))), markers=lights,
                groups_doc=["Projecteur de piste de nuit (planche 134) : pylône en treillis de fer de 11 studs sur "
                            "patins de bois, plate-forme enneigée, 4 projecteurs inclinés de 20° vers l'avant (`_Light` "
                            "Neon : le code les éteint le jour, `Material` SmoothPlastic). Repères `Light_1` à `Light_4` "
                            "(SpotLight éventuelle, regard vers la piste). Ski de nuit (DEC-080)."])


def b_torch(a):
    a.bx("Stone", (-0.75, -0.75, 0), (0.75, 0.75, 1.1))
    a.bx("Snow", (-0.7, -0.7, 1.1), (0.7, 0.7, 1.28), bevel=0.06, smooth=True)
    a.bx("Timber", (-0.3, -0.3, 1.1), (0.3, 0.3, 5.4), grain=(0, 0, 1))
    for z in (2.0, 4.6):
        a.bx("Iron", (-0.34, -0.34, z), (0.34, 0.34, z + 0.15))
    a.cyl("Iron", 0.5, 0.3, (0, 0, 5.3), r2=0.62, seg=8)
    n = 8
    for i in range(n):
        t = 2 * math.pi * i / n
        a.beam("WoodDark", (0.5 * math.cos(t), 0.5 * math.sin(t), 5.4), (0.85 * math.cos(t), 0.85 * math.sin(t), 6.9), 0.14, 0.14)
    for z, r in ((6.0, 0.68), (6.8, 0.84)):
        a.cyl("Iron", r, 0.12, (0, 0, z), seg=n, caps=False)
    g = a.group
    a.group = "Flame"
    a.cyl("Fire", 0.5, 0.15, (0, 0, 5.6), seg=8)
    for dx, dy, h, r in ((0, 0, 1.6, 0.45), (0.25, 0.12, 1.15, 0.32), (-0.24, -0.1, 1.25, 0.32), (0.05, -0.26, 1.0, 0.28)):
        a.cone("Fire", r, h, (dx, dy, 5.7), seg=6)
    a.group = g
    return dict(cols=cols(((-0.75, -0.75, 0), (0.75, 0.75, 1.28)), ((-0.3, -0.3, 1.28), (0.3, 0.3, 5.4))),
                markers={"Fire": ((0, 0, 6.4), (0, 0, 1))},
                groups_doc=["Torche (planche 134) : socle de pierre enneigé, poteau cerclé de fer, panier de 8 lattes et "
                            "2 cercles de fer ; flammes `_Flame_Fire` (Neon) : groupe à cacher le jour (planche : jour sans "
                            "feu, nuit allumée). Repère `Fire` (particules ou PointLight posées par le code)."])


def b_lamp_banner(a):
    a.bx("Stone", (-0.8, -0.8, 0), (0.8, 0.8, 1.7))
    a.bx("Concrete", (-0.9, -0.9, 1.7), (0.9, 0.9, 1.95), bevel=0.04)
    a.bx("Timber", (-0.35, -0.35, 1.95), (0.35, 0.35, 10.0), grain=(0, 0, 1))
    a.bx("Timber", (-0.45, -0.45, 10.0), (0.45, 0.45, 10.3))
    a.bx("Snow", (-0.42, -0.42, 10.3), (0.42, 0.42, 10.55), bevel=0.06, smooth=True)
    a.bx("Snow", (-0.85, -0.85, 1.95), (0.85, 0.85, 2.1), bevel=0.05, smooth=True)
    a.beam("Timber", (0.3, 0, 9.4), (2.8, 0, 9.4), 0.35, 0.4)
    a.beam("Timber", (0.3, 0, 7.6), (1.7, 0, 9.3), 0.25, 0.25)
    a.bx("Snow", (0.4, -0.18, 9.6), (2.8, 0.18, 9.72), bevel=0.04, smooth=True)
    a.beam("Iron", (2.4, 0, 9.2), (2.4, 0, 8.5), 0.06, 0.06)
    bulb = V.lantern(a, (2.4, 0, 6.95), s=1.0)
    a.cone("Snow", 0.4, 0.18, (2.4, 0, 8.37), seg=4, twist=R(45), smooth=False)
    for z in (8.5, 4.9):
        a.beam("Iron", (-0.3, 0, z), (-2.1, 0, z), 0.08, 0.08)
    g = a.group
    a.group = "Sign"
    a.bx("BannerNavy", (-2.0, -0.04, 5.0), (-0.45, 0.04, 8.4))
    a.group = g
    return dict(cols=cols(((-0.8, -0.8, 0), (0.8, 0.8, 1.95)), ((-0.35, -0.35, 1.95), (0.35, 0.35, 10.0))),
                markers={"Light": (bulb, None), "Sign": ((-1.22, 0.05, 6.7), (0, 1, 0)), "Sign_Back": ((-1.22, -0.05, 6.7), (0, -1, 0))},
                groups_doc=["Lampadaire à bannière (planche 134) : socle de pierre, poteau de bois sombre, potence à "
                            "aisselier, lanterne de fer pendue (`Light`), oriflamme VIERGE bleu nuit 1,55 × 3,4 studs "
                            "(`_Sign_BannerNavy`) de l'autre côté. Neige sur le chapeau et la potence."])


# =========================================================================================================
SPECS = []
ROLE = {}


def add(short, fn, budget, role):
    def builder(a, fn=fn):
        info = fn(a) or {}
        if info.get("cols") is None:
            info["cols"] = V.Cols()
        S.center_box(a)
        return info
    SPECS.append(dict(name=PFX + short, builder=builder, folder="KitSlope", budget=budget, file=short.lower(), short=short))
    ROLE[short] = role


add("StartGate_A", b_gate_3, 6000, "portique de départ des pistes, palier 3 (planche 115)")
add("StartGate_A_Look2", b_gate_2, 3000, "portique de départ, palier 2")
add("StartGate_A_Look1", b_gate_1, 400, "portique de départ, palier 1 blocs (DEC-077)")
add("Turnstile_A", b_turnstile_3, 1400, "borne de forfait à tourniquet, palier 3 (planche 115)")
add("Turnstile_A_Look2", b_turnstile_2, 800, "borne de forfait, palier 2")
add("Turnstile_A_Look1", b_turnstile_1, 300, "borne de forfait, palier 1 blocs")
add("QueuePost_Red", b_queue_post, 400, "poteau rouge de file d'attente (DEC-078)")
add("QueueRope_8", b_rope_8, 400, "cordon rouge, entraxe 8 studs (DEC-078)")
add("QueueRope_4", b_rope_4, 400, "cordon rouge, entraxe 4 studs (DEC-078)")
add("BannerArch_A", b_banner_arch, 800, "arche à banderole vierge (planche 133)")
add("BannerPole_A", b_banner_pole, 400, "bannière sur mât (planche 133)")
add("SlalomGate_A", b_slalom_gate, 300, "porte de slalom, couleur posée par le code (planche 133)")
add("Floodlight_A", b_floodlight, 1800, "projecteur de piste sur pylône (planches 133, 134)")
add("Torch_A", b_torch, 700, "torche à panier (planche 134)")
add("LampBanner_A", b_lamp_banner, 1000, "lampadaire à lanterne et bannière vierge (planche 134)")


# =========================================================================================================
def compose(sc, built, out):
    by = {b["spec"]["short"]: b["objs"] for b in built}
    for b in built:
        for o in b["objs"]:
            o.hide_render = True
    coll = bpy.data.collections.new("Compose")
    sc.collection.children.link(coll)
    copies = []

    def put(src, x, y, z=0.0, rz=0.0):
        copies.extend(S.place_copy(by[src], coll, (x, y, z), rz))

    put("StartGate_A", 0, 0)
    for x in LANES:
        put("Turnstile_A", x - 1.5, 0)
    # file d'attente en lacets devant le portique (+Y), poteaux tous les 8 studs
    rows = (6.0, 10.0, 14.0)
    for i, y in enumerate(rows):
        for x in (-8.0, 0.0, 8.0):
            put("QueuePost_Red", x, y)
        for xm in (-4.0, 4.0):
            put("QueueRope_8", xm, y)
    put("QueueRope_4", 8.0, 8.0, rz=90)
    put("QueueRope_4", -8.0, 12.0, rz=90)
    put("LampBanner_A", -13.5, 4.0)
    put("LampBanner_A", 13.5, 4.0, rz=180)
    put("Torch_A", -10.5, 15.0)
    put("Torch_A", 10.5, 15.0)
    put("BannerPole_A", -15.0, -6.0)
    put("BannerArch_A", 0, -22.0)
    put("SlalomGate_A", -5.0, -34.0)
    put("SlalomGate_A", 6.0, -44.0)
    put("Floodlight_A", 16.0, -12.0, rz=200)
    for p in (-4.0, 4.0):
        copies += V.person(coll, p, 17.0)
    copies += V.person(coll, 0.0, 8.0)
    S.render_view(sc, (-20, -30, 0), (20, 20, 12), out, res=(1800, 1100), samples=48, direction=(0.5, 1.3, 0.55), lens=35,
                  zoom=1.9)
    for c in copies:
        bpy.data.objects.remove(c)


def render(sc, built, mdir):
    for b in built:
        S.preview_materials(root, b["objs"])
        for o in b["objs"]:
            if o.name.endswith("_Screen"):
                o.data.materials[0] = V.simple_mat("M_Screen_glow", "4FA3D9", 0.3, emit=1.5)
    prev = bpy.data.collections.new("Preview")
    sc.collection.children.link(prev)
    ref = V.person(prev, 0.0, 0.0)
    t = S.render_tiles(sc, built, mdir, "kd_tmp", ref, res=(560, 430), samples=24)
    W_, H_ = S.save_grid(t, 5, os.path.join(mdir, "kit_slope_sheet.png"))
    print(f"SHEET kit_slope_sheet.png {W_}x{H_} ({len(t)} objets)", flush=True)
    for o in ref:
        o.hide_render = True
    compose(sc, built, os.path.join(mdir, "kit_slope_depart.png"))
    print("SHEET kit_slope_depart.png 1800x1100", flush=True)
    for b in built:
        for o in b["objs"]:
            o.hide_render = o.name.endswith("_Anchor")
    return [f"assets/models/{CAT}/kit_slope_sheet.png", f"assets/models/{CAT}/kit_slope_depart.png"]


models = V.run_pipeline(root, "model_kit_slope.py", CAT, "Kit des pistes (lot D)", SPECS, render_fn=render, do_render=DO_RENDER,
                        fiche=dict(intro=[], sections=[], limits=[]), finish_title="kit des pistes (lot D)", category=CAT,
                        fiche_prefix="import", finish_prefix="finish")
json.dump({m["name"]: dict(tris=m["rr"]["triangles"], parts=len(m["rr"]["parts"]), size=m["rr"]["size_studio"],
                           kb=m["fbx_kb"], role=ROLE[m["name"].replace(PFX, "")]) for m in models},
          open(os.path.join(root, "assets", "models", CAT, "kit_summary.json"), "w", encoding="utf-8"), indent=1, ensure_ascii=False)
print(f"KIT_DONE models={len(models)} tris={sum(m['rr']['triangles'] for m in models)}", flush=True)


def sections(models):
    rows = ["| Modèle | Rôle | Size Studio X × Y × Z (studs) | Triangles / budget | MeshParts | Fichier |", "|---|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        short = m["name"].replace(PFX, "")
        rows.append(f"| `{m['name']}` | {ROLE[short]} | {V.fr(x)} × {V.fr(y)} × {V.fr(z)} | {m['rr']['triangles']} / {m['budget']} | "
                    f"{len(m['rr']['parts'])} | `{m['fbx']}` |")
    tp = [m["rr"]["triangles"] for m in models]
    rows += ["", f"**{len(models)} objets** : {sum(tp)} triangles en tout, de {min(tp)} à {max(tp)} par objet. La taille Studio "
             "inclut les 2 micro-tétraèdres `_Anchor` (boîte symétrique autour du pivot)."]
    pose = ["- Pivot au centre, au sol ; l'avant (côté file d'attente, face des bannières) regarde −Z Roblox.",
            "- **Portique** (3 paliers, même emprise : poteaux à ±8,3 studs) : les skieurs le traversent selon Z Roblox. "
            "Bornes aux repères `Gate_1` à `Gate_3` décalées de −1,5 stud en X (la borne est à gauche de son couloir, le "
            "tourniquet barre le couloir vers +X ; repère `Pass` de la borne = milieu du couloir).",
            "- **File d'attente** (DEC-078) : `QueuePost_Red` tous les 8 studs (ou 4 dans les virages), `QueueRope_8` / "
            "`QueueRope_4` au milieu de deux poteaux, tourné comme la ligne des poteaux ; les crochets sont à 3 studs du sol "
            "(repères `Hook_*`). Les cordons n'ont pas de collision.",
            "- **Tourniquet** : groupe `Arms` (moyeu + 3 bras) à faire tourner de 120° autour de l'axe incliné (repère "
            "Roblox : axe (0,707 ; −0,707 ; 0) depuis le moyeu, moyeu en (0,6 ; 2,55 ; −0,3) pour les paliers 2 et 3).",
            "- **Éclairage** : `_Light` (projecteurs, lanternes) et `_Flame_Fire` (torche) en Neon ; aucune PointLight dans les "
            "modèles : repères `Light*`, `Fire` pour le code (quota de lumières, DEC-082).",
            "- **Bannières et enseignes VIERGES** (`_Sign_*`, repères `Sign`, `Sign_B`, `Sign_Back`) : SurfaceGui posé par le jeu, "
            "jamais de texte modélisé (DEC-050). Porte de slalom : couleur `Accent` posée par le code (rouge ou bleu)."]
    combos = ["- **Départ des pistes rouges et noires (U3)** : portique palier 3 + 3 bornes palier 3 + file en lacets (9 poteaux, "
              "6 cordons de 8, 2 de 4) + 2 lampadaires à bannière + 2 torches (voir `kit_slope_depart.png`).",
              "- **Paliers** : remplacer portique et bornes par `_Look2` (bois simple) ou `_Look1` (blocs) au même CFrame.",
              "- **Arrivée, course, compétition** : `BannerArch_A` au-dessus de l'aire d'arrivée, `SlalomGate_A` en tracé, "
              "`BannerPole_A` le long de la piste ; projecteurs `Floodlight_A` pour le ski de nuit (DEC-080).",
              "- Réemplois : poteaux et cordons pour toutes les files (guichet, télésiège, école) ; torches et lampadaires au "
              "village (fête aux lanternes)."]
    ps5 = ["- Une MeshPart par matière ; bois et pierre texturés par les SurfaceAppearance déjà envoyées : aucune nouvelle image.",
           "- Poteaux et cordons sont les pièces les plus répétées (≈ 15 par file) : 66 et 112 à 170 triangles seulement ; "
           "projecteurs et portique sont rares (1 à 4 par piste)."]
    return [("Synthèse (mesurée sur les FBX relus)", rows), ("Pose et points d'accroche", pose),
            ("Combinaisons proposées", combos), ("Économie PS5", ps5)]


INTRO = ["Commande : agent Art permanent (DEC-088), lot D de `docs/reports/art-inventaire-planches-2026-12-09.md` ; étape "
         "U3 (pistes rouges et noires) ; DEC-078 (portique au bout d'une file d'attente à poteaux rouges et cordons).",
         "", "Planches suivies (`assets/references/objets/`) : **115** (portique des 3 paliers, borne de forfait des 3 paliers), "
         "**133** (arche à banderole, bannières, portes de slalom, projecteurs), **134** (torche, projecteur, lampadaire à "
         "bannière). Aucun texte, logo ni marque (DEC-050) : le nom de la station des planches est remplacé par des panneaux "
         "et bannières vierges. Palier 1 en bruns, gris et blanc (DEC-077).",
         "", "Planches de contrôle : `assets/models/kit_slope/kit_slope_sheet.png` (objets étiquetés, avatar de 5 studs) et "
         "`kit_slope_depart.png` (départ de piste composé, rendu seulement)."]
LIMITS = ["Rien n'est importé ; pas de capture Studio en qualité haute et basse (à faire à l'import, DEC-025).",
          "Ressources gratuites (DEC-083) : aucune ne couvre ces objets dans les packs déjà téléchargés ; tout est modélisé.",
          "Panneaux directionnels et filets de la planche 115 : déjà dans le dépôt (`MET_Sign_Directions_A`, "
          "`MET_Decor_SafetyNet_A`), non refaits.",
          "Rives du portique : dents simples (pas de sculpture fine) ; aisseliers droits (courbes sur la planche).",
          "Tourniquet : la rotation et le passage des skieurs sont du code (Lead, DEC-078) ; le modèle fournit le groupe `Arms` "
          "et l'axe."]
d = dict(title="Kit des pistes (lot D)", script="model_kit_slope.py", blend=f"assets/blender/{CAT}/{CAT}.blend",
         models=models, renders=([f"assets/models/{CAT}/kit_slope_sheet.png", f"assets/models/{CAT}/kit_slope_depart.png"]
                                 if DO_RENDER else []),
         finish=f"finish_{CAT}_studio.luau", intro=INTRO, sections=sections(models), limits=LIMITS)
V.write_fiche(os.path.join(root, "docs", "reports", f"import-kit-slope-{V.TODAY}.md"), d)
print("FICHE_DONE", flush=True)
