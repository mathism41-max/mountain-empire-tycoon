# assets_p7.py : lot P7 (cinematiques v2, CINEMATIQUE_OUVERTURE_V2 §8, ecarts E2 et E4).
# Proprietaire : art-blender-artist.
#  - MET_Char_Emile_A  : Emile de dos (plan 1, nuit de la fermeture) : grand, manteau anthracite, bonnet bleu marine,
#    echarpe rouge dont les deux pans tombent dans le dos (la touche rouge qui se lit de dos), jamais de visage
#    (bonnet bas + echarpe remontee sur le nez).
#  - MET_Char_Marcel_A : Marcel (plan 3 et carnet K1) : 70 ans, trapu, gros manteau de laine brun ceinture, bonnet a
#    pompon anthracite, moustache blanche, vieille lanterne dans la main gauche, grand carnet a dessin sous le bras gauche,
#    ficele d'un cordon rouge (piece separee : le code la fait tomber en K1).
#  - MET_Lift_ChairSeat_A : vieux siege 2 places du telesiege d'Emile (1962) pendu a sa pince, lattes peintes vert
#    sapin (PaintFir, Art Bible §29), une latte de dossier cassee (« bois fendu », planche 52).
# Statiques (pas de rig) MAIS decoupes pour Props.PoseArm : chaque bras est une piece a part (groupe LeftArm / RightArm),
# manche verticale dont le HAUT de la boite englobante est l'articulation de l'epaule (Props recalcule l'epaule ainsi).
# Une sphere d'epaule dans le corps cache la coupe de la manche quel que soit l'angle.
# Cotes en STUDS (1 stud = 0,28 m), converties en metres a la creation des sommets. Avant : +Y Blender = -Z Roblox.
import math
from mathutils import Vector
from met_kit import asset, R, STUD
from assets_p5 import triangulate

U = STUD


def V(x, y, z):
    return Vector((x * U, y * U, z * U))


# --- primitives en studs ----------------------------------------------------------------------------------
def ring_pts(cx, cy, z, rx, ry, seg, p=2.0, opts=None):
    """Anneau horizontal (super-ellipse d'exposant p). opts : wob/freq/ph (plis), tilt (z abaisse a l'avant)."""
    o = opts or {}
    wob, freq, ph, tilt = o.get("wob", 0.0), o.get("freq", 0), o.get("ph", 0.0), o.get("tilt", 0.0)
    e = 2.0 / p
    out = []
    for i in range(seg):
        t = 2 * math.pi * i / seg
        c, s = math.cos(t), math.sin(t)
        k = 1.0 + wob * math.sin(freq * t + ph)
        x = rx * math.copysign(abs(c) ** e, c) * k
        y = ry * math.copysign(abs(s) ** e, s) * k
        zz = z + tilt * max(0.0, s) ** 1.5 - o.get("tiltb", 0.0) * max(0.0, -s) ** 1.5  # tiltb : plus bas a l'arriere
        out.append((cx + x, cy + y, zz))
    return out


def loft(a, key, rings, seg=12, p=2.0, caps=True, loop=False, smooth=True):
    """rings : (z, cx, cy, rx, ry[, opts]) de bas en haut. loop=True : le dernier anneau rejoint le premier (col)."""
    bm = a.bm(key)
    loops = []
    for r in rings:
        z, cx, cy, rx, ry = r[:5]
        opts = r[5] if len(r) > 5 else None
        loops.append([bm.verts.new(V(*q)) for q in ring_pts(cx, cy, z, rx, ry, seg, p, opts)])
    faces = []
    pairs = list(zip(loops, loops[1:])) + ([(loops[-1], loops[0])] if loop else [])
    for A, B in pairs:
        for i in range(seg):
            j = (i + 1) % seg
            faces.append(bm.faces.new((A[i], A[j], B[j], B[i])))
    if caps and not loop:
        faces.append(bm.faces.new(list(reversed(loops[0]))))
        faces.append(bm.faces.new(loops[-1]))
    for f in faces:
        f.smooth = smooth
    return loops


def sweep(a, key, pts, radii, seg=8, side=(1, 0, 0), caps=True, smooth=True):
    """Tube le long d'une polyligne (studs), section elliptique (rx selon 'side' transporte, ry perpendiculaire)."""
    bm = a.bm(key)
    P = [Vector(p) for p in pts]
    n = len(P)
    T = [(P[min(i + 1, n - 1)] - P[max(i - 1, 0)]).normalized() for i in range(n)]
    s = Vector(side)
    N = (s - T[0] * s.dot(T[0])).normalized()
    loops = []
    for i in range(n):
        if i:
            N = (N - T[i] * N.dot(T[i])).normalized()
        B = T[i].cross(N)
        rr = radii[i]
        rx, ry = rr if isinstance(rr, tuple) else (rr, rr)
        loops.append([bm.verts.new((P[i] + N * (rx * math.cos(2 * math.pi * k / seg))
                                    + B * (ry * math.sin(2 * math.pi * k / seg))) * U) for k in range(seg)])
    faces = []
    for A, Bl in zip(loops, loops[1:]):
        for k in range(seg):
            j = (k + 1) % seg
            faces.append(bm.faces.new((A[k], A[j], Bl[j], Bl[k])))
    if caps:
        faces.append(bm.faces.new(list(reversed(loops[0]))))
        faces.append(bm.faces.new(loops[-1]))
    for f in faces:
        f.smooth = smooth


def ell(a, key, c, r3, seg=10, rings=6, rot=(0, 0, 0)):
    a.uvsphere(key, 1.0, V(*c), scale=(r3[0] * U, r3[1] * U, r3[2] * U), rot=rot, seg=seg, rings=rings)


def box(a, key, size, loc, rot=(0, 0, 0), bevel=0.0, smooth=False):
    a.box(key, (size[0] * U, size[1] * U, size[2] * U), V(*loc), rot=rot, bevel=bevel * U, smooth=smooth)


def interp(rings, z):
    """Parametres (cx, cy, rx, ry) d'un loft a la hauteur z (interpolation lineaire)."""
    for r0, r1 in zip(rings, rings[1:]):
        if r0[0] <= z <= r1[0]:
            t = (z - r0[0]) / max(r1[0] - r0[0], 1e-6)
            return tuple(r0[i] + (r1[i] - r0[i]) * t for i in range(1, 5))
    r = rings[0] if z < rings[0][0] else rings[-1]
    return r[1:5]


def surf_y(rings, x, z, p, front=True):
    cx, cy, rx, ry = interp(rings, z)
    u = min(abs(x - cx) / rx, 0.999)
    y = ry * (1 - u ** p) ** (1 / p)
    return cy + y if front else cy - y


def bbox_studs(a):
    mn = Vector((1e9,) * 3)
    mx = Vector((-1e9,) * 3)
    for bm in a.bms.values():
        for v in bm.verts:
            for i in range(3):
                mn[i] = min(mn[i], v.co[i] / U)
                mx[i] = max(mx[i], v.co[i] / U)
    return mn, mx


def rb(v):
    """Vecteur Blender (studs) -> texte Roblox (x ; y ; z), virgule decimale."""
    f = lambda x: f"{x:+.2f}".replace(".", ",")
    return f"({f(v[0])} ; {f(v[2])} ; {f(-v[1])})"


# =========================================================================================================
# PERSONNAGES
COAT_P = 2.3  # super-ellipse du torse (un peu plus carre qu'une ellipse : epaules, dos)


def boots_and_legs(a, fx, pants, leg_top, wide=0.0):
    for sx in (-1, 1):
        x = sx * fx
        loft(a, "Leather", [(0.00, x, 0.12, 0.25 + wide, 0.55), (0.11, x, 0.12, 0.27 + wide, 0.57),
                            (0.30, x, 0.02, 0.26 + wide, 0.44), (0.52, x, -0.04, 0.25 + wide, 0.31)], seg=12)
        loft(a, pants, [(0.44, x, -0.04, 0.21 + wide, 0.23), (0.85, x, -0.03, 0.24 + wide, 0.26),
                        (1.30, x, -0.02, 0.26 + wide, 0.27), (1.62, x, 0.0, 0.26 + wide, 0.27),
                        (2.10, x * 0.95, 0.0, 0.31 + wide, 0.32), (leg_top, x * 0.9, 0.0, 0.33 + wide, 0.33)], seg=10)


def arm(a, side, J, coat, r0, thumb_in):
    """Manche verticale (haut de la boite = epaule J) + gant. side = 'Left' / 'Right'."""
    jx, jy, jz = J
    a.group = side + "Arm"
    loft(a, coat, [(jz - 1.74, jx, jy, r0 - 0.01, r0), (jz - 1.62, jx, jy, r0 - 0.005, r0 + 0.005),
                   (jz - 1.50, jx, jy, r0 - 0.05, r0 - 0.04), (jz - 0.95, jx, jy, r0 - 0.03, r0 - 0.02),
                   (jz - 0.40, jx, jy, r0 + 0.005, r0 + 0.01), (jz - 0.12, jx, jy, r0 - 0.03, r0 - 0.02),
                   (jz, jx, jy, r0 - 0.10, r0 - 0.09)], seg=12)
    # gant (moufle de cuir), main a plat contre le corps, pouce vers l'avant
    loft(a, "Leather", [(jz - 2.24, jx, jy + 0.02, 0.07, 0.10), (jz - 2.17, jx, jy + 0.02, 0.11, 0.18),
                        (jz - 2.02, jx, jy + 0.03, 0.125, 0.22), (jz - 1.86, jx, jy + 0.02, 0.14, 0.20),
                        (jz - 1.66, jx, jy, 0.15, 0.17)], seg=10)
    ell(a, "Leather", (jx + thumb_in * 0.07, jy + 0.19, jz - 1.92), (0.065, 0.07, 0.12), seg=6, rings=4,
        rot=(R(-20), 0, 0))
    a.group = "Body"


def head_common(a, hc, hr, ear_y):
    ell(a, "Skin", hc, hr, seg=14, rings=9)
    for sx in (-1, 1):
        ell(a, "Skin", (sx * (hr[0] - 0.01), ear_y, hc[2] - 0.03), (0.06, 0.12, 0.15), seg=8, rings=5)


CHAR_NOTES = [
    "Personnage de cinématique (CINEMATIQUE_OUVERTURE_V2 §8, écart E4) : remplace le mannequin de `Props.Mannequin`. "
    "Statique (pas d'os), mais **découpé pour `Props.PoseArm`** : chaque bras est une pièce à part, manche verticale dont le "
    "**haut de la boîte englobante est l'articulation de l'épaule** (Props tourne le bras autour de ce point, axe X). "
    "Une sphère d'épaule du corps cache la coupe de la manche à tous les angles (0° à 165°).",
    "**Noms des MeshParts** : `<Modèle>_<Pièce>_<Clé>` (pièces `Body`, `LeftArm`, `RightArm`…). La palette s'applique comme "
    "d'habitude (FinishImport → ApplyPalette, la clé est le dernier mot) ; **ensuite** "
    "`tools/blender/finish_cinematic_p7_studio.luau` renomme les pièces comme Props les attend (`LeftArm`, `RightArm`, "
    "`LeftHand`/`RightHand` avec l'attribut `HeldBy`), pose le pivot **au sol entre les pieds** (FinishImport le met au centre "
    "de l'emprise) et coupe toutes les collisions.",
    "**Chemin attendu par le code** : `Props.ASSETS` (src/client/Cinematic/Props.luau) cherche aujourd'hui "
    "`Characters/MET_NPC_Emile_Back` et `Characters/MET_NPC_Marcel`. Le nom demandé pour ce lot est `MET_Char_…_A` : "
    "le Lead met la table à jour (`Characters/MET_Char_Emile_A`, `Characters/MET_Char_Marcel_A`), ou bien le Studio "
    "Director range le modèle sous l'ancien nom. À trancher avant l'import.",
    "Collisions : aucune (accessoire local de cinématique ; Props rend de toute façon les pièces inertes).",
    "Matières : laine `Fabric`, cuir `Leather`, peau et cheveux `SmoothPlastic` ; pas de texture (Art Bible §21). "
    "Aucun logo, aucun texte, aucune marque.",
]


def coat_details(a, rings, coat, buttons, pockets_z, back_tab=None):
    for (x, z) in buttons:
        y = surf_y(rings, x, z, COAT_P) + 0.005
        ell(a, "Leather", (x, y, z), (0.055, 0.03, 0.055), seg=6, rings=3)
    for sx in (-1, 1):
        x = sx * 0.48
        y = surf_y(rings, x, pockets_z, COAT_P)
        ang = math.atan2(sx * 0.35, 1.0)
        box(a, coat, (0.40, 0.06, 0.13), (x, y + 0.005, pockets_z), rot=(R(-8), 0, -ang), bevel=0.02)
    if back_tab:
        z = back_tab
        y = surf_y(rings, 0.0, z, COAT_P, front=False)
        box(a, coat, (0.64, 0.06, 0.13), (0, y - 0.015, z), bevel=0.02)
        for sx in (-1, 1):
            ell(a, "Leather", (sx * 0.25, y - 0.05, z), (0.045, 0.025, 0.045), seg=6, rings=4)


def char_meta(a, joints, extra=None):
    mn, mx = bbox_studs(a)
    c = (mn + mx) / 2
    # FinishImport pose le pivot au centre de l'emprise au sol ; decalage vers l'origine Blender (entre les pieds)
    off = (-c.x, 0.0, c.y)  # axes Roblox
    a.p7 = {"pivot_offset": off, "joints": {k: tuple(v) for k, v in joints.items()}}
    f = lambda x: f"{x:+.2f}".replace(".", ",")
    a.meta["pivot"] = (f"origine Blender = au sol **entre les pieds**. Depuis le pivot posé par FinishImport (sol, centre "
                       f"de l'emprise), décaler de ({f(off[0])} ; 0 ; {f(off[2])}) studs, axes Roblox "
                       f"(fait par `finish_cinematic_p7_studio.luau`)")
    for k, v in joints.items():
        a.meta[f"épaule {k} (studs, axes Roblox, depuis le pivot entre les pieds)"] = rb(v)
    a.meta["hauteur"] = f"{mx.z:.2f} studs (sommet du bonnet)".replace(".", ",")
    if extra:
        a.meta.update(extra)


# --- Emile -----------------------------------------------------------------------------------------------
EMILE_COAT = [
    (1.80, 0, -0.02, 0.86, 0.64, {"wob": 0.025, "freq": 7, "ph": 0.3}),
    (1.98, 0, -0.02, 0.84, 0.62, {"wob": 0.02, "freq": 7, "ph": 0.3}),
    (2.55, 0, -0.01, 0.78, 0.55, {"wob": 0.01, "freq": 5, "ph": 0.0}),
    (2.95, 0, 0.00, 0.72, 0.50),
    (3.45, 0, 0.01, 0.73, 0.53),
    (3.85, 0, 0.00, 0.80, 0.52),
    (4.10, 0, -0.02, 0.80, 0.46),
    (4.30, 0, -0.03, 0.58, 0.38),
    (4.44, 0, -0.02, 0.34, 0.30),
]
E_J = {"gauche": (-1.00, -0.02, 4.08), "droite": (1.00, -0.02, 4.08)}


@asset("npc_emile", "P7", "characters", "MET_Char_Emile_A", "Émile de dos (cinématique d'ouverture, plan 1)", budget=4000,
       collide_all=False, origin="au sol, entre les pieds (pivot du personnage), face avant = −Z Roblox",
       notes=CHAR_NOTES + [
           "**Émile** (NARRATIVE_BIBLE §4.2, §8 E4) : grand (5,6 studs), manteau de laine anthracite aux genoux, pantalon et "
           "bonnet à revers bleu marine, bottes et gants de cuir. **Touche rouge de dos** : écharpe `Fabric` #C8282E enroulée "
           "haut, dont les deux pans (franges au bout) tombent dans le dos. **Jamais de visage** : bonnet bas sur le front, "
           "écharpe remontée sur le nez ; de dos on voit la nuque, les oreilles et les cheveux gris.",
           "Dos travaillé (c'est l'angle de la caméra) : martingale boutonnée à la taille, fente du manteau, plis de l'ourlet.",
           "Pièces Props : `LeftArm`, `RightArm` (manches) ; `LeftHand`, `RightHand` (gants, `HeldBy` = le bras). "
           "Pose du plan 1 : `PoseArm(…, 165)` puis 20 (les deux bras), testé seulement par le calcul (sphère d'épaule).",
       ])
def npc_emile(a):
    a.sharp = 60
    a.group = "Body"
    boots_and_legs(a, 0.36, "WoolNavy", 2.45)
    loft(a, "WoolCharcoal", EMILE_COAT, seg=20, p=COAT_P)
    for J in E_J.values():
        ell(a, "WoolCharcoal", J, (0.31, 0.31, 0.27), seg=12, rings=6)
    coat_details(a, EMILE_COAT, "WoolCharcoal", [(0, 2.65), (0, 3.15), (0, 3.65)], 2.45, back_tab=2.95)
    # fente du manteau (dos)
    yb = surf_y(EMILE_COAT, 0, 2.15, COAT_P, front=False)
    box(a, "WoolCharcoal", (0.05, 0.05, 0.72), (0, yb + 0.005, 2.18), bevel=0.012)
    # tete (sans visage), oreilles, cheveux gris visibles de dos
    hc, hr = (0.0, 0.02, 4.98), (0.40, 0.44, 0.49)
    head_common(a, hc, hr, -0.02)
    ell(a, "HairGrey", (0.0, -0.06, 5.03), (0.42, 0.45, 0.38), seg=12, rings=7)
    # bonnet a revers (bas sur le front)
    loft(a, "WoolNavy", [(5.08, 0, 0.0, 0.43, 0.48, {"tiltb": 0.12}), (5.30, 0, 0.0, 0.445, 0.49, {"tiltb": 0.10}),
                         (5.31, 0, 0.0, 0.41, 0.455, {"tiltb": 0.10}),
                         (5.45, 0, -0.01, 0.38, 0.42), (5.56, 0, -0.02, 0.28, 0.31), (5.62, 0, -0.02, 0.12, 0.13)], seg=16)
    # echarpe rouge enroulee haut (cache le bas du visage), deux pans dans le dos avec franges
    loft(a, "Fabric", [(4.36, 0, -0.02, 0.44, 0.40), (4.55, 0, 0.00, 0.50, 0.49, {"wob": 0.03, "freq": 5, "ph": 1.0}),
                       (4.75, 0, 0.02, 0.49, 0.50, {"wob": 0.03, "freq": 5, "ph": 2.0}), (4.92, 0, 0.05, 0.44, 0.50)],
         seg=16)
    for sx, end in ((-1, 3.62), (1, 3.80)):
        pts = [(sx * 0.10, -0.42, 4.62), (sx * 0.13, -0.56, 4.40), (sx * 0.16, -0.585, 4.05), (sx * 0.19, -0.59, end)]
        sweep(a, "Fabric", pts, [(0.16, 0.045), (0.17, 0.045), (0.17, 0.045), (0.17, 0.04)], seg=8, side=(1, 0, 0))
        for k in range(5):
            fxx = sx * 0.19 + (k - 2) * 0.065
            box(a, "Fabric", (0.035, 0.03, 0.13), (fxx, -0.59, end - 0.06), rot=(0, R((k - 2) * 4), 0))
    for name, J in E_J.items():
        arm(a, "Left" if name == "gauche" else "Right", J, "WoolCharcoal", 0.29, 1 if name == "gauche" else -1)
    a.group = None
    triangulate(a)
    char_meta(a, E_J)


# --- Marcel ----------------------------------------------------------------------------------------------
MARCEL_COAT = [
    (1.12, 0, 0.00, 0.92, 0.72, {"wob": 0.03, "freq": 7, "ph": 0.0}),
    (1.30, 0, 0.00, 0.90, 0.70, {"wob": 0.025, "freq": 7, "ph": 0.0}),
    (2.00, 0, 0.02, 0.84, 0.66, {"wob": 0.01, "freq": 5, "ph": 0.0}),
    (2.55, 0, 0.05, 0.82, 0.68),
    (2.85, 0, 0.07, 0.82, 0.71),
    (3.25, 0, 0.06, 0.80, 0.66),
    (3.60, 0, 0.03, 0.80, 0.58),
    (3.88, 0, 0.00, 0.84, 0.52),
    (4.00, 0, -0.02, 0.78, 0.46),
    (4.18, 0, -0.03, 0.54, 0.38),
    (4.30, 0, -0.02, 0.32, 0.30),
]
M_J = {"gauche": (-1.18, -0.02, 3.98), "droite": (1.04, -0.02, 3.96)}
LANTERN_X, LANTERN_Y = -1.21, 0.02
BOOK_C = (-0.87, 0.08, 3.42)
BOOK = (0.16, 1.50, 1.05)   # epaisseur (x), largeur (y), hauteur (z)


def lantern(a):
    a.group = "Lantern"
    x, y = LANTERN_X, LANTERN_Y
    zb = 1.67
    # anse (dans le gant), chapeau, cheminee
    pts = [(x, y + 0.19 * math.cos(R(t)), zb + 0.19 * math.sin(R(t))) for t in range(0, 181, 30)]
    sweep(a, "Cage", pts, [0.018] * len(pts), seg=4, side=(1, 0, 0), smooth=False)
    a.cone("Cage", 0.20 * U, 0.14 * U, V(x, y, 1.53), seg=12, rtop=0.07 * U, smooth=False)
    a.cyl("Cage", 0.075 * U, 0.07 * U, V(x, y, 1.66), seg=8, smooth=False)
    # globe de verre allume
    loft(a, "Light", [(1.17, x, y, 0.12, 0.12), (1.27, x, y, 0.165, 0.165), (1.40, x, y, 0.17, 0.17),
                      (1.50, x, y, 0.13, 0.13), (1.54, x, y, 0.10, 0.10)], seg=12)
    # montants de protection, reservoir et pied
    for k in range(4):
        t = R(45 + 90 * k)
        box(a, "Cage", (0.03, 0.03, 0.38), (x + 0.185 * math.cos(t), y + 0.185 * math.sin(t), 1.35), rot=(0, 0, t))
    a.cyl("Cage", 0.20 * U, 0.15 * U, V(x, y, 1.02), seg=12, smooth=False)
    a.cyl("Cage", 0.22 * U, 0.03 * U, V(x, y, 1.00), seg=12, smooth=False)
    a.group = "Body"


def notebook(a):
    cx, cy, cz = BOOK_C
    t, w, h = BOOK
    a.group = "Notebook"
    for sx in (-1, 1):  # plats de couverture
        box(a, "Leather", (0.03, w, h), (cx + sx * (t / 2 - 0.015), cy, cz), bevel=0.01)
    box(a, "Leather", (t, 0.05, h), (cx, cy - w / 2 + 0.02, cz), bevel=0.01)  # dos
    box(a, "Paper", (t - 0.05, w - 0.07, h - 0.07), (cx, cy + 0.015, cz))     # pages
    a.group = "Cord"
    # un seul tour de cordon autour du carnet (tranche avant, dos, deux plats), un peu au-dessus du milieu
    cz = cz + 0.12
    box(a, "Fabric", (t + 0.03, 0.03, 0.05), (cx, cy + w / 2 + 0.012, cz))
    box(a, "Fabric", (t + 0.03, 0.03, 0.05), (cx, cy - w / 2 - 0.012, cz))
    for sx in (-1, 1):
        box(a, "Fabric", (0.02, w + 0.05, 0.05), (cx + sx * (t / 2 + 0.008), cy, cz))
    # noeud sur la tranche avant : boucles et deux brins qui pendent
    kx, ky = cx, cy + w / 2 + 0.05
    ell(a, "Fabric", (kx, ky, cz), (0.06, 0.05, 0.06), seg=8, rings=4)
    for sz in (-1, 1):
        ell(a, "Fabric", (kx, ky + 0.02, cz + sz * 0.09), (0.04, 0.035, 0.08), seg=6, rings=4, rot=(R(sz * 20), 0, 0))
    for sx in (-1, 1):
        sweep(a, "Fabric", [(kx + sx * 0.02, ky + 0.01, cz - 0.03), (kx + sx * 0.05, ky + 0.03, cz - 0.17),
                            (kx + sx * 0.07, ky + 0.02, cz - 0.30)], [0.018, 0.018, 0.016], seg=5)
    a.group = "Body"


@asset("npc_marcel", "P7", "characters", "MET_Char_Marcel_A", "Marcel, le gardien (lanterne, carnet au cordon rouge)",
       budget=4000, collide_all=False, origin="au sol, entre les pieds (pivot du personnage), face avant = −Z Roblox",
       notes=CHAR_NOTES + [
           "**Marcel** (NARRATIVE_BIBLE §4.2) : 70 ans, trapu, un peu voûté (tête en avant), 5,5 studs. Gros manteau de laine "
           "brun `WoolBrown` #6B4528 à mi-mollet, col relevé, ceinture et boutons de cuir, pantalon et bonnet à pompon "
           "anthracite `WoolCharcoal`, **moustache blanche** et sourcils broussailleux `Hair`, yeux en cuir sombre. "
           "Distinct d'Émile : silhouette plus large et plus basse, manteau brun long, pompon, lanterne, carnet.",
           "**Lanterne** (pièce `Lantern`) dans la main gauche : globe `_Light` (Neon chaud #FFB65C) + armature `_Cage` "
           "(fer, sans collision). Le script de finition ajoute la PointLight du mannequin (Range 10, Brightness 1,5) et "
           "`HeldBy = LeftArm`. Dans la scène du carnet (mannequin sans lanterne), le code peut cacher `Lantern` et `LanternFrame`.",
           "**Carnet** (pièces `Notebook` = couverture et dos en cuir, `NotebookPages` = tranche papier) sous le bras gauche, "
           "**ficelé du cordon rouge** `Cord` (une seule MeshPart : un tour autour du carnet, nœud et deux brins sur la tranche "
           "avant) que `NotebookScene` fait tomber en K1. Tous : `HeldBy = LeftArm` (ils suivent `PoseArm(rig, \"Left\", 75)`).",
           "L'épaule gauche est plus écartée (1,18 contre 1,04 stud) : le carnet est coincé entre le bras et le torse.",
       ])
def npc_marcel(a):
    a.sharp = 60
    a.group = "Body"
    boots_and_legs(a, 0.38, "WoolCharcoal", 2.30, wide=0.02)
    loft(a, "WoolBrown", MARCEL_COAT, seg=18, p=COAT_P)
    ell(a, "WoolBrown", M_J["gauche"], (0.34, 0.31, 0.27), seg=12, rings=6)
    ell(a, "WoolBrown", M_J["droite"], (0.31, 0.31, 0.27), seg=12, rings=6)
    # col releve, plus bas devant (laisse voir le menton)
    loft(a, "WoolBrown", [(4.08, 0, -0.02, 0.56, 0.45), (4.50, 0, -0.04, 0.53, 0.45, {"tilt": -0.22}),
                          (4.50, 0, -0.04, 0.45, 0.38, {"tilt": -0.22}), (4.14, 0, -0.02, 0.45, 0.36)],
         seg=18, p=COAT_P, loop=True)
    # ceinture et boucle, boutons croises, poches
    loft(a, "Leather", [(2.78, 0, 0.07, 0.835, 0.725), (2.92, 0, 0.07, 0.835, 0.725)], seg=18, p=COAT_P)
    box(a, "Leather", (0.24, 0.05, 0.19), (0, 0.07 + 0.725 + 0.02, 2.85), bevel=0.015)
    coat_details(a, MARCEL_COAT, "WoolBrown", [(sx * 0.22, z) for sx in (-1, 1) for z in (2.35, 3.15, 3.50)], 2.30)
    # tete un peu en avant, nez, yeux, sourcils, moustache de morse, cheveux blancs
    hz = 4.70
    hc, hr = (0.0, 0.10, hz), (0.42, 0.45, 0.48)
    head_common(a, hc, hr, 0.06)
    ell(a, "Skin", (0.0, 0.55, hz - 0.03), (0.085, 0.10, 0.13), seg=8, rings=5, rot=(R(10), 0, 0))
    for sx in (-1, 1):
        ell(a, "Leather", (sx * 0.15, 0.50, hz + 0.10), (0.04, 0.035, 0.045), seg=6, rings=4)
        ell(a, "Hair", (sx * 0.16, 0.485, hz + 0.21), (0.12, 0.05, 0.045), seg=8, rings=4, rot=(0, R(sx * -12), 0))
        sweep(a, "Hair", [(sx * 0.01, 0.585, hz - 0.10), (sx * 0.12, 0.575, hz - 0.11), (sx * 0.23, 0.50, hz - 0.16),
                          (sx * 0.27, 0.38, hz - 0.25)],
              [(0.065, 0.05), (0.075, 0.055), (0.055, 0.045), (0.02, 0.02)], seg=8, side=(0, 0, 1))
    ell(a, "HairGrey", (0.0, 0.0, hz + 0.03), (0.44, 0.45, 0.34), seg=12, rings=7)
    # bonnet a revers et pompon
    loft(a, "WoolCharcoal", [(hz + 0.18, 0, 0.08, 0.44, 0.47, {"tiltb": 0.20}), (hz + 0.36, 0, 0.08, 0.45, 0.48, {"tiltb": 0.16}),
                             (hz + 0.37, 0, 0.08, 0.42, 0.45, {"tiltb": 0.12}), (hz + 0.50, 0, 0.07, 0.38, 0.40),
                             (hz + 0.60, 0, 0.07, 0.26, 0.28), (hz + 0.65, 0, 0.07, 0.10, 0.11)], seg=16)
    ell(a, "WoolCharcoal", (0.0, 0.07, hz + 0.74), (0.14, 0.14, 0.13), seg=8, rings=6)
    for name, J in M_J.items():
        arm(a, "Left" if name == "gauche" else "Right", J, "WoolBrown", 0.31, 1 if name == "gauche" else -1)
    lantern(a)
    notebook(a)
    a.group = None
    triangulate(a)
    char_meta(a, M_J, {"lanterne": f"pied de l'axe à {rb((LANTERN_X, LANTERN_Y, 1.0))} ; globe de 1,17 à 1,54 stud de haut, "
                                    "PointLight au centre du globe",
                       "carnet": f"centre {rb(BOOK_C)}, 0,16 × 1,05 × 1,50 studs (épaisseur × hauteur × largeur, axes Roblox)"})


# =========================================================================================================
# VIEUX SIEGE DU TELESIEGE D'EMILE (1962)
SEAT_W = 4.10           # longueur des lattes (2 places)
FX = 2.09               # axe des cadres lateraux
GRIP = (0.0, -0.15, 6.52)  # centre du cable dans la pince (studs, Blender)


@asset("chair_seat_emile", "P7", "lift", "MET_Lift_ChairSeat_A", "Vieux siège 2 places du télésiège d'Émile, pendu à sa pince",
       budget=1500, collide_all=False, origin="axe du siège au sol (le cadre commence 0,35 stud au-dessus) ; pivot voulu = la pince (voir repères)",
       notes=[
           "Vestige du télésiège d'Émile (1962) à x ≈ −125 (DEC-051), et siège qui se balance au plan 3 de l'ouverture "
           "(écart E2 : le siège montré doit être celui du vestige). Référence : planche 52 (siège double, lattes vertes, "
           "cadre de tube, « bois fendu »), sans aucun texte ni plaque.",
           "Pièces : `_PaintFir` (lattes de bois peint vert sapin #3C6B4E, Art Bible §29 : première utilisation, clé ajoutée), "
           "`_Iron` (cadre en tube : côtés, accoudoirs, traverses), `_Rust` (suspente et pince rouillées, CorrodedMetal), "
           "`_Snow` (neige tassée sur l'assise et sur la pince). Une latte du dossier est cassée (deux morceaux, un trou).",
           "Le câble passe dans la pince **le long de l'axe avant/arrière** (Y Blender = Z Roblox) : les passagers regardent "
           "dans le sens du câble. Le câble n'est pas modélisé (le code pose le sien).",
           "**Pivot à la pince** : FinishImport pose le pivot au sol au centre ; `finish_cinematic_p7_studio.luau` le remonte "
           "sur le centre du câble dans la pince (repère ci-dessous). Pour balancer le siège, le code fait "
           "`siege:PivotTo(pointDuCable * CFrame.Angles(angle, 0, 0))` : tout le modèle tourne autour du câble.",
           "**Code actuel** (`Props.HangingSeat`) : il cherche `Props/MET_Prop_OldChairSeat`, ne déplace pas le modèle de l'Art "
           "et balance seulement des pièces nommées `Seat` et `Hanger` enfants directs : à adapter par le Lead (PivotTo "
           "ci-dessus). Le script de finition renomme quand même `_PaintFir` → `Seat`, `_Rust` → `Hanger`.",
           "Collisions : aucune (le siège pend au-dessus de la neige ; accessoire local en cinématique).",
       ])
def chair_seat_emile(a):
    a.sharp = 50
    hw = SEAT_W / 2
    # assise : 4 lattes inclinees de 7 deg (avant releve), une un peu de travers
    for k, y in enumerate((0.62, 0.28, -0.06, -0.40)):
        z = 0.62 + y * math.tan(R(7))
        twist = R(1.5) if k == 2 else 0.0
        box(a, "PaintFir", (SEAT_W, 0.30, 0.08), (0, y, z), rot=(R(7), 0, twist), bevel=0.015)
    # dossier : 4 lattes sur un plan incline de 15 deg vers l'arriere ; la 2e est cassee
    for k, s in enumerate((0.40, 0.78, 1.16, 1.54)):
        y = -0.66 - s * math.sin(R(15))
        z = 0.82 + s * math.cos(R(15))
        if k == 2:
            box(a, "PaintFir", (2.20, 0.07, 0.24), (-hw + 1.10, y, z), rot=(R(15), 0, 0), bevel=0.012)
            box(a, "PaintFir", (1.05, 0.07, 0.24), (hw - 0.55, y - 0.03, z - 0.10), rot=(R(15), R(-9), 0), bevel=0.012)
        else:
            box(a, "PaintFir", (SEAT_W, 0.07, 0.26), (0, y, z), rot=(R(15), 0, 0), bevel=0.012)
    # cadre en tube (fer) : cotes, accoudoirs, traverses, barre haute du dossier
    for sx in (-1, 1):
        x = sx * FX
        sweep(a, "Iron", [(x, 0.80, 0.52), (x, 0.30, 0.47), (x, -0.42, 0.40), (x, -0.64, 0.56), (x, -0.76, 1.20),
                          (x, -0.94, 2.00), (x, -1.03, 2.46)], [0.055] * 7, seg=6)
        sweep(a, "Iron", [(x, -0.80, 1.48), (x, 0.50, 1.40), (x, 0.70, 1.28), (x, 0.80, 1.00), (x, 0.80, 0.52)],
              [0.05] * 5, seg=6)
    for (y, z) in ((0.70, 0.50), (-0.45, 0.42), (-0.86, 1.62)):
        sweep(a, "Iron", [(-FX, y, z), (FX, y, z)], [0.045, 0.045], seg=6)
    sweep(a, "Iron", [(-FX, -1.03, 2.46), (-FX + 0.25, -1.06, 2.56), (FX - 0.25, -1.06, 2.56), (FX, -1.03, 2.46)],
          [0.055] * 4, seg=6)
    # suspente rouillee : part du haut du dossier, passe derriere les tetes, revient au-dessus du centre de gravite
    gx, gy, gz = GRIP
    sweep(a, "Rust", [(0, -1.06, 2.50), (0, -1.14, 3.20), (0, -1.16, 4.30), (0, -1.06, 5.10), (0, -0.82, 5.66),
                      (0, -0.50, 5.96), (0, -0.25, 6.08), (0, gy, 6.14)], [0.085] * 8, seg=8)
    sweep(a, "Rust", [(-0.6, -1.06, 2.56), (0, -1.06, 2.66), (0.6, -1.06, 2.56)], [0.06] * 3, seg=6)  # gousset
    # pince : bloc, machoire au-dessus du cable, deux boulons
    box(a, "Rust", (0.36, 1.00, 0.36), (gx, gy, 6.27), bevel=0.03)
    box(a, "Rust", (0.42, 0.80, 0.10), (gx, gy, gz + 0.11), bevel=0.02)
    for sy in (-1, 1):
        a.cyl("Rust", 0.06 * U, 0.52 * U, V(gx - 0.26, gy + sy * 0.30, 6.27), rot=(0, R(90), 0), seg=6, smooth=False)
        a.cyl("Rust", 0.05 * U, 0.36 * U, V(gx, gy + sy * 0.30, 6.30), seg=6, smooth=False)
    # neige tassee
    box(a, "Snow", (3.50, 0.85, 0.10), (0.15, 0.20, 0.62 + 0.20 * math.tan(R(7)) + 0.085), rot=(R(7), 0, 0), bevel=0.04,
        smooth=True)
    box(a, "Snow", (0.38, 0.70, 0.06), (gx, gy, gz + 0.19), bevel=0.025, smooth=True)
    triangulate(a)
    mn, mx = bbox_studs(a)
    c = (mn + mx) / 2
    # depuis le pivot FinishImport (sol, centre de l'emprise) jusqu'au centre du cable, axes Roblox
    off = (gx - c.x, gz - mn.z, -(gy - c.y))
    a.p7 = {"pivot_offset": off, "joints": {}}
    f = lambda x: f"{x:+.2f}".replace(".", ",")
    a.meta["pivot"] = (f"depuis le pivot posé par FinishImport (sol, centre de l'emprise), décaler de "
                       f"({f(off[0])} ; {f(off[1])} ; {f(off[2])}) studs, axes Roblox, pour le poser sur le câble "
                       f"(fait par `finish_cinematic_p7_studio.luau`)")
    a.meta["pince (centre du câble)"] = (f"{rb((gx, gy, gz))} studs depuis l'origine Blender ; le câble passe le long "
                                         f"de l'axe Z Roblox (avant/arrière)")
    a.meta["places"] = "2 places de 2,05 studs (lattes de 4,10 studs) ; assise à 0,62 stud au-dessus de l'origine (0,27 au-dessus du bas du cadre), 5,9 studs sous le câble"
