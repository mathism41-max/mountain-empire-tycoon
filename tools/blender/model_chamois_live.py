# model_chamois_live.py : CHAMOIS « MONDE VIVANT » (lot Art 2, DEC-103, 2026-12-10) : chamois a rig rigide (Motor6D) et
# 3 mouvements exportes en KeyframeSequence (.rbxm), plus une crete pour un groupe de 3 a 4 chamois.
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main, rien telecharge, rien copie.
# Usage : blender --background --factory-startup --python tools/blender/model_chamois_live.py -- <racine> [--render]
#
# Pourquoi un rig RIGIDE (6 MeshParts + Motor6D) et pas un maillage skinne (comme MET_Animal_Chamois du 2026-12-09) :
#  - meme chaine que les personnages R15 du projet (Motor6D, AnimationController + Animator, KeyframeSequence ecrit par nos
#    scripts puis `rojo build`) : aucun os importe, donc aucun des pieges constates a l'import des modeles skinnes (sens de la
#    tete variable, RootPart de 7 studs qui fausse FinishImport, Animator absent) ;
#  - le script de finition construit les Motor6D a partir de positions MESUREES dans Studio (pieces reelles) : il marche
#    quel que soit le sens d'arrivee, et sait le corriger ;
#  - pas de skinning a calculer par le moteur (PS5 et mobile), 6 MeshParts au plus, une seule image partagee ;
#  - repli sans animation publiee : le code peut ecrire Motor6D.Transform lui-meme (doc Roblox : « ecrire Transform
#    plutot que C0/C1 »), avec les memes angles que ce script (fiche, section repli par CFrame).
#
# Pieces (une MeshPart chacune, une image de couleur 512 x 512 commune, TextureID) :
#   Body (tronc + queue), Neck (cou), Head (tete, oreilles, cornes, yeux), LegsFront (2 pattes avant), LegsHind (2 cuisses
#   et jarrets arriere), FeetHind (2 canons et sabots arriere). Pattes par paires : allure de BONDS (les deux pattes avant
#   ensemble, puis les deux arriere), qui est la fuite du chamois en terrain raide.
# Articulations (Motor6D, C0/C1 SANS rotation, axes du modele : X droite, Y haut, -Z avant) :
#   RootPart -> Body -> Neck -> Head ; Body -> LegsFront ; Body -> LegsHind -> FeetHind.
# Les Poses portent le NOM COURT des pieces (Body, Neck, ...) : le script de finition renomme les MeshParts importees
# (MET_Animal_ChamoisLive_<Piece> -> <Piece>) ; un autre modele aux memes noms (chamois jeune) reutilise les animations.
#
# Sorties : assets/blender/animals/chamois_live.blend ; assets/models/animals/chamois_live.fbx ; chamois_crest.fbx ;
#   assets/textures/animals/MET_Animal_ChamoisLive_Color.png ; assets/animations/monde_vivant/MET_Anim_ChamoisLive_*.model.json
#   et .rbxm ; tools/blender/finish_monde_vivant_chamois_studio.luau ; assets/models/animals/chamois_live_summary.json ;
#   avec --render : chamois_live_sheet.png (planche de controle, avatar de 5 studs), chamois_live_herd.png (groupe sur
#   la crete), chamois_live_<clip>_frames.png (6 images par mouvement).
import bpy, bmesh, sys, os, math, json, shutil, subprocess, tempfile, random
import numpy as np
from mathutils import Vector, Matrix, Euler, Quaternion

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
import tex_tools as T
import model_animals as MA      # lofts, atlas, peinture, maillage (module ; son main() n'est pas lance a l'import)
import r15_rig as RIG           # avatar R15 de 5 studs pour la planche

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--render" in argv
U = 0.28
FPS = 30
R = math.radians
NAME = "MET_Animal_ChamoisLive"
CREST = "MET_Animal_ChamoisCrest"
MDIR = os.path.join(root, "assets", "models", "animals")
TDIR = os.path.join(root, "assets", "textures", "animals")
BDIR = os.path.join(root, "assets", "blender", "animals")
ADIR = os.path.join(root, "assets", "animations", "monde_vivant")
for d in (MDIR, TDIR, BDIR, ADIR):
    os.makedirs(d, exist_ok=True)
MA.TEX = 512

PARTS = ["Body", "Neck", "Head", "LegsFront", "LegsHind", "FeetHind"]
PARENT = {"Body": "RootPart", "Neck": "Body", "Head": "Neck", "LegsFront": "Body", "LegsHind": "Body", "FeetHind": "LegsHind"}
MOTOR = {"Body": "RootJoint", "Neck": "NeckJoint", "Head": "HeadJoint", "LegsFront": "FrontJoint", "LegsHind": "HipJoint",
         "FeetHind": "HockJoint"}
# articulations au repos (metres, Blender : x droite, y avant, z haut ; avant le recentrage)
JOINT0 = {"RootPart": (0, 0, 0), "Body": (0, -0.05, 0.64), "Neck": (0, 0.23, 0.66), "Head": (0, 0.39, 1.0),
          "LegsFront": (0, 0.21, 0.60), "LegsHind": (0, -0.32, 0.62), "FeetHind": (0, -0.38, 0.28)}
MUZZLE0 = (0, 0.595, 0.905)
HOOF_F0 = (0, 0.245, 0.0)
HOOF_B0 = (0, -0.325, 0.0)


# =========================================================================================================
# Geometrie (memes lofts que MET_Animal_Chamois, moins de segments : 1 000 triangles environ)
def eye(name, c, axis, r):
    ax = Vector(axis).normalized()
    c = Vector(c)
    pts = [c - ax * r * 0.8, c + ax * r * 0.1, c + ax * r * 0.65, c + ax * r * 0.95]
    rr = [r * 0.45, r * 0.98, r * 0.75, r * 0.3]
    return MA.Part(name, MA.loft_rings(pts, rr), n=6, ref=(0, 0, 1), kind="eye")


def build_parts():
    g = 1.08
    torso = [(-0.485, 0.645, 0.022, 0.022, 0.022), (-0.465, 0.645, 0.065, 0.06, 0.065), (-0.42, 0.65, 0.115, 0.105, 0.115), (-0.31, 0.65, 0.15, 0.13, 0.16),
             (-0.12, 0.64, 0.158, 0.133, 0.19), (0.06, 0.645, 0.16, 0.14, 0.195), (0.2, 0.665, 0.148, 0.145, 0.185),
             (0.3, 0.69, 0.115, 0.12, 0.15), (0.355, 0.715, 0.075, 0.085, 0.1), (0.385, 0.735, 0.025, 0.03, 0.035)]
    body = [MA.Part("torso", [((0, y, z), ra * g, rt * g, rb * g) for (y, z, ra, rt, rb) in torso], n=10, kind="torso"),
            MA.tube("tail", [(0, -0.45, 0.70), (0, -0.5, 0.66), (0, -0.53, 0.60)], [0.032, 0.026, 0.012], n=5, count=3,
                    cap0=False, kind="tail")]
    neck = [MA.tube("neck", [(0, 0.17, 0.63), (0, 0.26, 0.74), (0, 0.33, 0.86), (0, 0.38, 0.96), (0, 0.395, 1.01)],
                    [0.1 * g, 0.094 * g, 0.08 * g, 0.068 * g, 0.062 * g], n=8, count=5, kind="neck")]
    head = [MA.Part("head", [((0, 0.345, 1.04), 0.035, 0.035, 0.035), ((0, 0.375, 1.04), 0.058, 0.06, 0.06),
                             ((0, 0.425, 1.015), 0.062, 0.062, 0.068), ((0, 0.48, 0.978), 0.05, 0.048, 0.055),
                             ((0, 0.535, 0.943), 0.038, 0.036, 0.042), ((0, 0.575, 0.918), 0.029, 0.027, 0.031),
                             ((0, 0.595, 0.905), 0.016, 0.016, 0.018)], n=10, kind="head")]
    for sx, side in ((-1, "L"), (1, "R")):
        e = MA.tube(f"ear{side}", [(sx * 0.04, 0.385, 1.07), (sx * 0.072, 0.38, 1.12), (sx * 0.097, 0.372, 1.165),
                                   (sx * 0.112, 0.368, 1.19)], [0.016, 0.024, 0.016, 0.003], n=5, count=4, ref=(0, 1, 0),
                    kind="ear")
        e.rings = [(c, ra * 0.35, rt, rb) for c, ra, rt, rb in e.rings]
        e.frames()
        head.append(e)
        head.append(MA.tube(f"horn{side}", [(sx * 0.032, 0.405, 1.065), (sx * 0.036, 0.405, 1.16), (sx * 0.04, 0.39, 1.235),
                                            (sx * 0.044, 0.35, 1.27), (sx * 0.046, 0.31, 1.255), (sx * 0.047, 0.29, 1.215)],
                            [0.018, 0.015, 0.012, 0.009, 0.006, 0.0025], n=5, count=6, cap0=False, kind="horn"))
        head.append(eye(f"eye{side}", (sx * 0.052, 0.455, 1.005), (sx * 0.85, 0.45, 0.25), 0.012))
    front, hind, feet = [], [], []
    for sx, side in ((-1, "L"), (1, "R")):
        x = sx * 0.075
        lf = MA.tube(f"legF{side}", [(x, 0.21, 0.66), (x, 0.2, 0.42), (x, 0.22, 0.24), (x, 0.23, 0.08), (x, 0.245, 0.0)],
                     [0.072, 0.058, 0.032, 0.024, 0.027], n=6, count=6, cap0=False, kind="legF")
        lf.rings[-1] = (Vector((x, 0.245, 0.0)),) + lf.rings[-1][1:]
        lf.frames()
        front.append(lf)
        xb = sx * 0.085
        hind.append(MA.tube(f"legB{side}", [(xb, -0.32, 0.68), (xb, -0.25, 0.44), (xb, -0.36, 0.31), (xb, -0.385, 0.255)],
                            [0.1, 0.07, 0.04, 0.032], n=6, count=4, cap0=False, kind="legB"))
        fb = MA.tube(f"footB{side}", [(xb, -0.385, 0.31), (xb, -0.36, 0.2), (xb, -0.34, 0.08), (xb, -0.325, 0.0)],
                     [0.036, 0.026, 0.024, 0.027], n=6, count=4, kind="legB")
        fb.rings[-1] = (Vector((xb, -0.325, 0.0)),) + fb.rings[-1][1:]
        fb.frames()
        feet.append(fb)
    return {"Body": body, "Neck": neck, "Head": head, "LegsFront": front, "LegsHind": hind, "FeetHind": feet}


def hexf(h):
    return T.hexf(h)


def painter(p, P, Nn, s, t):
    """Robe brun-roux (ete), raie dorsale sombre, ventre et miroir clairs, pattes sombres, masque facial creme a bandes noires."""
    k = p.kind
    z = P[..., 2]
    y = P[..., 1]
    if k in ("torso", "neck", "tail"):
        c = MA.fur(P, "8E5B34", 0.08, 3)
        c = MA.mix(c, MA.smooth(0.45, 0.85, Nn[..., 2]) * 0.6, "5C3A22")                      # dos plus sombre
        c = MA.mix(c, MA.smooth(0.82, 0.97, Nn[..., 2]) * 0.9, "2E1E14")                      # raie dorsale
        c = MA.mix(c, MA.smooth(-0.35, -0.8, Nn[..., 2]), "C9A57C")                           # ventre clair
        if k == "torso":
            band = MA.smooth(-0.12, -0.3, Nn[..., 2]) * (1 - MA.smooth(-0.45, -0.6, Nn[..., 2]))
            c = MA.mix(c, band * 0.55, "4A2F1C")                                               # bande du flanc
            c = MA.mix(c, MA.smooth(-0.36, -0.44, y) * MA.smooth(-0.1, -0.5, Nn[..., 1]) * 0.85, "E2CFA8")  # miroir
        if k == "neck":
            c = MA.mix(c, MA.smooth(-0.3, -0.75, Nn[..., 2]), "E0CFAA")                       # gorge creme
        if k == "tail":
            c = MA.mix(c, np.ones_like(z), "2A1C12")
        return c
    if k.startswith("leg"):
        c = MA.fur(P, "7E5030", 0.08, 4)
        c = MA.mix(c, MA.smooth(0.46, 0.3, z), "2B1F17")                                      # bas des pattes sombre
        c = MA.mix(c, MA.smooth(0.04, 0.022, z), "141110")                                    # sabots
        return c
    if k == "head":
        c = MA.fur(P, "EADCBC", 0.05, 6, 90)
        e, sa = MA.side_elev(s)
        ac = 52 - 85 * t
        stripe = (1 - MA.smooth(9, 19, np.abs(e - ac))) * MA.smooth(0.12, 0.25, t) * (1 - MA.smooth(0.9, 0.98, t))
        c = MA.mix(c, stripe, "1C1410")                                                      # bande noire oeil-museau
        c = MA.mix(c, MA.smooth(0.16, 0.0, t) * 0.85, "8E5B34")                              # nuque brun-roux
        c = MA.mix(c, MA.smooth(0.9, 0.97, t), "1A1512")                                     # truffe
        return c
    if k == "ear":
        c = MA.fur(P, "8E5B34", 0.06, 8)
        c = MA.mix(c, (np.abs(np.cos(2 * math.pi * s)) < 0.5) * 0.7, "EADCBC")
        return MA.mix(c, MA.smooth(0.8, 0.95, t), "1F1611")
    if k == "horn":
        c = np.broadcast_to(hexf("1B1714"), P.shape).copy()
        return c * (1 + 0.14 * np.sin(t * 55)[..., None])
    if k == "eye":
        return MA.mix(np.broadcast_to(hexf("2B1A0E"), P.shape).copy(), MA.smooth(0.6, 0.85, t), "070605")
    return np.broadcast_to(hexf("8E5B34"), P.shape).copy()


# =========================================================================================================
# Petits outils d'animation
def catmull(keys, t, period=None):
    """Courbe lisse (Hermite, tangentes de Catmull-Rom non uniformes) passant par les cles (t, v) ; periodique si period ;
    sinon tangente nulle aux extremites et sur une tenue (cle egale a sa voisine)."""
    ks = sorted(keys)
    if period:
        t = t % period
        ext = [(k - period, v) for k, v in ks[-2:]] + ks + [(k + period, v) for k, v in ks[:2]]
    else:
        if t <= ks[0][0]:
            return ks[0][1]
        if t >= ks[-1][0]:
            return ks[-1][1]
        ext = [ks[0]] + ks + [ks[-1]]
    i = 1
    for i in range(1, len(ext) - 2):
        if ext[i][0] <= t <= ext[i + 1][0]:
            break
    (t0, v0), (t1, v1), (t2, v2), (t3, v3) = ext[i - 1:i + 3]
    h = t2 - t1
    u = (t - t1) / h if h > 0 else 0.0
    m1 = (v2 - v0) / (t2 - t0) * h if t2 > t0 and t1 > t0 else 0.0
    m2 = (v3 - v1) / (t3 - t1) * h if t3 > t1 and t3 > t2 else 0.0
    if t1 > t0 and abs(v1 - v0) < 1e-9:
        m1 = 0.0
    if t3 > t2 and abs(v3 - v2) < 1e-9:
        m2 = 0.0
    h00, h10, h01, h11 = 2 * u ** 3 - 3 * u ** 2 + 1, u ** 3 - 2 * u ** 2 + u, -2 * u ** 3 + 3 * u ** 2, u ** 3 - u ** 2
    return h00 * v1 + h10 * m1 + h01 * v2 + h11 * m2


def bump(t, t0, t1):
    if t <= t0 or t >= t1:
        return 0.0
    return math.sin(math.pi * (t - t0) / (t1 - t0)) ** 2


def Rm(rx=0.0, ry=0.0, rz=0.0):
    """Rotation en axes du modele (x droite, y avant, z haut) : tangage rx (>0 : le nez / le sabot monte vers l'avant),
    roulis ry, lacet rz (>0 : vers la gauche). Ordre : Rz @ Ry @ Rx."""
    return (Matrix.Rotation(R(rz), 4, "Z") @ Matrix.Rotation(R(ry), 4, "Y") @ Matrix.Rotation(R(rx), 4, "X"))


class Rig:
    def __init__(self, joints):
        self.J = {k: Vector(v) for k, v in joints.items()}

    def M(self, b, rx=0.0, ry=0.0, rz=0.0, t=(0, 0, 0)):
        j = self.J[b]
        return Matrix.Translation(Vector(t)) @ Matrix.Translation(j) @ Rm(rx, ry, rz) @ Matrix.Translation(-j)

    def fk(self, pose):
        """pose : {piece: (rx, ry, rz, (tx, ty, tz))} -> deplacement monde D de chaque piece (repere du modele)."""
        D = {"RootPart": Matrix.Identity(4)}
        for b in PARTS:
            rx, ry, rz, t = pose.get(b, (0, 0, 0, (0, 0, 0)))
            D[b] = D[PARENT[b]] @ self.M(b, rx, ry, rz, t)
        return D


def ang2(a, b):
    """Angle signe (degres) de a vers b dans le plan (y, z) ; > 0 : rotation +X (vers l'avant pour un vecteur vers le bas)."""
    return math.degrees(math.atan2(a[0] * b[1] - a[1] * b[0], a[0] * b[0] + a[1] * b[1]))


# =========================================================================================================
# Les 3 mouvements. Chaque fonction : t (s) -> pose. Pattes posees au sol par calcul (IK a 2 os pour l'arriere, os unique
# pour l'avant avec recalage de la hauteur du corps), pas de glissement des sabots en appui.
class Motion:
    def __init__(self, rig):
        self.rig = rig
        J = rig.J
        self.hip, self.hock = J["LegsHind"], J["FeetHind"]
        self.sh = J["LegsFront"]
        self.hoofB = Vector(HOOF_B0) + SHIFT
        self.hoofF = Vector(HOOF_F0) + SHIFT
        self.l1 = (self.hock - self.hip).yz.length
        self.l2 = (self.hoofB - self.hock).yz.length
        self.lf = (self.hoofF - self.sh).yz.length

    def body_M(self, dz, pitch):
        return self.rig.M("Body", pitch, 0, 0, (0, 0, dz))

    def front_angle(self, Db, target):
        """Angle de la paire avant (rel. au corps) qui vise la cible (monde) ; renvoie (angle, hauteur du sabot)."""
        S = Db @ self.sh
        tl = Db.inverted() @ Vector(target)              # cible dans le repere du corps au repos
        a = ang2((self.hoofF - self.sh).yz, (tl - self.sh).yz)
        Dl = Db @ self.rig.M("LegsFront", a)
        return a, (Dl @ self.hoofF).z

    def hind_ik(self, Db, target):
        """IK a 2 os (cuisse -> jarret -> sabot) dans le plan (y, z) du corps ; jarret en arriere. -> (a1, a2, ecart)."""
        tl = (Db.inverted() @ Vector(target)).yz
        H, Kk, F = self.hip.yz, self.hock.yz, self.hoofB.yz
        v = tl - H
        d = min(max(v.length, 1e-4), (self.l1 + self.l2) * 0.9999)
        miss = max(0.0, v.length - d)
        u = v.normalized()
        a = (self.l1 ** 2 - self.l2 ** 2 + d * d) / (2 * d)
        h = math.sqrt(max(self.l1 ** 2 - a * a, 0.0))
        n1 = Vector((-u.y, u.x))
        c1, c2 = H + u * a + n1 * h, H + u * a - n1 * h
        knee = c1 if c1.x < c2.x else c2                     # le jarret pointe vers l'arriere (y plus petit)
        a1 = ang2(Kk - H, knee - H)
        rot = Matrix.Rotation(R(a1), 2)
        a2 = ang2(rot @ (F - Kk), (H + u * d) - knee)
        return a1, a2, miss

    # ---------------------------------------------------------------------------------------------- broute
    def graze(self, t):
        """Broute : cou baisse (le museau a ~18 cm du sol : touffes de la crete), 3 coups de dents (tete qui tire un
        peu de cote), machonne, releve a demi la tete en machant puis redescend. Corps immobile qui respire. 4 s."""
        P = 4.0
        breath = math.sin(2 * math.pi * t / 2.0)
        lift = catmull([(0, 0), (2.5, 0), (2.85, 1), (3.35, 1), (3.75, 0), (4.0, 0)], t)
        tug = sum(bump(t, a, a + 0.28) for a in (0.35, 1.05, 1.75))
        chew = math.sin(2 * math.pi * t * 3.0) * (0.4 + 0.6 * lift)
        sway = math.sin(2 * math.pi * t / P)
        pose = {"Body": (0.4 * breath, 0, 0.6 * sway, (0, 0, 0.004 * breath)),
                "Neck": (GRAZE_NECK + 3.0 * sway + 26 * lift + 4 * tug, 0, 3.0 * sway, (0, 0, 0)),
                "Head": (GRAZE_HEAD - 5 * tug + 1.6 * chew + 14 * lift, 4 * tug * (1 if int(t / 0.7) % 2 else -1), -6 * tug, (0, 0, 0))}
        return pose

    # ---------------------------------------------------------------------------------------------- alerte
    def alert(self, t):
        """Alerte : cou tendu presque a la verticale, tete haute, regard qui pivote vers un cote puis l'autre, petit coup de
        nez (il flaire), poids sur l'arriere pret a partir, respiration plus rapide. Boucle 3 s (debut = fin)."""
        breath = math.sin(2 * math.pi * t / 0.75)
        yaw = catmull([(0, 0), (0.25, 32), (0.35, 30), (1.25, 30), (1.5, -18), (1.6, -16), (2.5, -16), (2.85, 0), (3.0, 0)], t)
        sniff = bump(t, 1.05, 1.25) + bump(t, 2.25, 2.45)
        pitch = 2.5 + 0.5 * breath
        dz = -0.012
        for _ in range(6):                                  # sabots avant au sol (pattes avant d'une piece)
            Db = self.body_M(dz, pitch)
            af, hz = self.front_angle(Db, self.hoofF)
            dz -= hz
        Db = self.body_M(dz, pitch)
        af, _ = self.front_angle(Db, self.hoofF)
        a1, a2, _ = self.hind_ik(Db, self.hoofB)
        pose = {"Body": (pitch, 0, 0, (0, 0, dz)),
                "Neck": (ALERT_NECK + 1.0 * breath, 0, 0.35 * yaw, (0, 0, 0)),
                "Head": (ALERT_HEAD + 7 * sniff, -0.12 * yaw, 0.55 * yaw, (0, 0, 0)),
                "LegsFront": (af, 0, 0, (0, 0, 0)), "LegsHind": (a1, 0, 0, (0, 0, 0)), "FeetHind": (a2, 0, 0, (0, 0, 0))}
        return pose

    # ---------------------------------------------------------------------------------------------- fuite
    def flee_setup(self):
        """Prepare la fuite au galop (bonds) : periode, phases d'appui, vitesse au sol, hauteurs du corps en appui."""
        g = self.G = dict(P=0.8, h0=0.0, h1=0.12, f0=0.44, f1=0.58, v=5.0)
        P, v = g["P"], g["v"]
        dt_f = (g["f1"] - g["f0"]) * P
        dt_h = (g["h1"] - g["h0"]) * P
        g["front_land_y"] = self.sh.y + v * dt_f / 2 - 0.02
        g["hind_land_y"] = self.hip.y + 0.2
        g["dt_f"], g["dt_h"] = dt_f, dt_h
        # cles du corps (phase -> hauteur dz, tangage) hors appui avant ; l'appui avant est resolu (sabot au sol)
        self.body_keys = {"dz": [(0.0, -0.09), (0.06, -0.085), (0.12, -0.05), (0.28, 0.13), (0.66, -0.03), (0.74, -0.06)],
                          "pitch": [(0.0, 10.0), (0.06, 11.0), (0.12, 12.0), (0.28, 1.0), (0.44, -11.0), (0.51, -6.0),
                                    (0.58, 0.0), (0.66, 14.0), (0.74, 12.0)]}
        # hauteur du corps en appui avant : le sabot avant touche le sol (corps qui passe au-dessus de la patte)
        for ph in (g["f0"], (g["f0"] + g["f1"]) / 2, g["f1"]):
            pitch = catmull(self.body_keys["pitch"] + [(1.0, 10.0)], ph, None)
            dz = 0.0
            for _ in range(8):
                Db = self.body_M(dz, pitch)
                _, hz = self.front_angle(Db, self.front_target(ph))
                dz -= hz
            self.body_keys["dz"].append((ph, dz))
        self.body_keys["dz"].append((1.0, -0.09))
        self.body_keys["pitch"].append((1.0, 10.0))
        self.body_keys["dz"].sort()

    def front_target(self, ph):
        g = self.G
        return Vector((0, g["front_land_y"] - g["v"] * (ph - g["f0"]) * g["P"], 0))

    def hind_target(self, ph):
        g = self.G
        return Vector((0, g["hind_land_y"] - g["v"] * (ph - g["h0"]) * g["P"], 0))

    def body_at(self, ph):
        bk = self.body_keys
        dz = catmull(bk["dz"][:-1], ph, 1.0)
        pitch = catmull(bk["pitch"][:-1], ph, 1.0)
        return dz, pitch

    def flee_legs_keys(self):
        """Angles des pattes aux limites des appuis (resolus), puis cles de vol (pattes qui se replient et se tendent)."""
        g = self.G
        st = {}
        for ph in (g["h0"], g["h1"], g["f0"], g["f1"]):
            dz, pitch = self.body_at(ph)
            Db = self.body_M(dz, pitch)
            st[ph] = dict(front=self.front_angle(Db, self.front_target(ph))[0], hind=self.hind_ik(Db, self.hind_target(ph))[:2])
        af1, af0 = st[g["f1"]]["front"], st[g["f0"]]["front"]
        (h1a, h1b), (h0a, h0b) = st[g["h1"]]["hind"], st[g["h0"]]["hind"]
        # pattes avant (une piece) : apres l'appui, elles passent sous le corps quand il se cabre (0,66 : epaules assez
        # hautes), puis restent tendues vers l'avant (bond « cheval a bascule ») jusqu'a la reception
        self.front_keys = [(g["f1"], af1), (0.62, af1 + 8), (0.66, 2.0), (0.74, 36.0), (0.8, 44.0), (0.92, 47.0), (1.12, 46.0),
                           (1.28, 42.0), (1.0 + g["f0"], af0)]
        self.hind_a_keys = [(g["h1"], h1a), (0.2, h1a - 10), (0.44, -15.0), (0.58, 10.0), (0.66, 30.0), (0.74, 35.0), (1.0, h0a)]
        self.hind_b_keys = [(g["h1"], h1b), (0.2, h1b - 10), (0.44, 30.0), (0.58, 50.0), (0.66, 55.0), (0.74, 30.0), (1.0, h0b)]

    def flee(self, t):
        g = self.G
        ph = (t / g["P"]) % 1.0
        dz, pitch = self.body_at(ph)
        Db = self.body_M(dz, pitch)
        # pattes avant
        if g["f0"] <= ph <= g["f1"]:
            af, _ = self.front_angle(Db, self.front_target(ph))
        else:
            q = ph if ph >= g["f1"] else ph + 1.0
            af = catmull(self.front_keys, q)
        # pattes arriere
        if g["h0"] <= ph <= g["h1"]:
            a1, a2, _ = self.hind_ik(Db, self.hind_target(ph))
        else:
            a1 = catmull(self.hind_a_keys, ph)
            a2 = catmull(self.hind_b_keys, ph)
        neck = -16 - 0.7 * pitch + 4 * math.sin(2 * math.pi * ph + 0.8)
        head = 10 + 0.3 * pitch - 3 * math.sin(2 * math.pi * ph + 0.8)
        return {"Body": (pitch, 0, 0, (0, 0, dz)), "Neck": (neck, 0, 0, (0, 0, 0)), "Head": (head, 0, 0, (0, 0, 0)),
                "LegsFront": (af, 0, 0, (0, 0, 0)), "LegsHind": (a1, 0, 0, (0, 0, 0)), "FeetHind": (a2, 0, 0, (0, 0, 0))}


# =========================================================================================================
# Export KeyframeSequence (meme methode que export_r15_animation.py) : Pose d'une piece = Motor6D.Transform =
# translation t et rotation R de son articulation (C0/C1 sans rotation, axes du modele), repere Roblox.
C3 = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))
PRIORITY = {"Idle": 0, "Movement": 1, "Action": 2}


def r5(v, d=5):
    x = round(v, d)
    return 0.0 if x == 0 else x


def pose_cf(rig, b, p):
    rx, ry, rz, t = p
    Rr = C3 @ Rm(rx, ry, rz).to_3x3() @ C3.transposed()
    tr = C3 @ Vector(t) / U
    return tr, Rr


def write_kfs(rig, name, fn, length, loop, priority, markers=None):
    n = int(round(length * FPS))
    frames = []
    for k in range(n + 1):
        t = k / FPS
        frames.append((t, fn(t)))

    def node(part, pose):
        if part == "RootPart":
            pos, rows, w = [0, 0, 0], [[1, 0, 0], [0, 1, 0], [0, 0, 1]], 0
        else:
            tr, Rr = pose_cf(rig, part, pose.get(part, (0, 0, 0, (0, 0, 0))))
            pos, rows, w = [r5(tr.x), r5(tr.y), r5(tr.z)], [[r5(Rr[i][j], 6) for j in range(3)] for i in range(3)], 1
        nd = {"name": part, "className": "Pose",
              "properties": {"CFrame": {"CFrame": {"position": pos, "orientation": rows}}, "Weight": w,
                             "EasingStyle": {"Enum": 0}, "EasingDirection": {"Enum": 0}}}
        kids = [node(c, pose) for c in PARTS if PARENT[c] == part]
        if kids:
            nd["children"] = kids
        return nd

    # marqueurs d'evenement (KeyframeMarker, lus par AnimationTrack:GetMarkerReachedSignal) : sons et poudre de neige
    marks = {}
    for tm, mname, val in markers or []:
        marks.setdefault(int(round(tm * FPS)), []).append({"name": mname, "className": "KeyframeMarker",
                                                          "properties": {"Value": val}})

    def kf(k, t, p):
        return {"name": "Keyframe", "className": "Keyframe", "properties": {"Time": r5(t, 4)},
                "children": [node("RootPart", p)] + marks.get(k, [])}

    model = {"className": "KeyframeSequence", "properties": {"Loop": loop, "Priority": {"Enum": PRIORITY[priority]}},
             "children": [kf(k, t, p) for k, (t, p) in enumerate(frames)]}
    mj = os.path.join(ADIR, f"{name}.model.json")
    with open(mj, "w", encoding="utf-8", newline="\n") as fh:
        json.dump(model, fh, separators=(",", ":"))
    # relecture : cinematique Roblox (Part1 = Part0 * C0 * Transform * C1^-1) contre la cinematique Blender
    data = json.load(open(mj, encoding="utf-8"))
    cen = {b: Vector(CENTER[b]) for b in PARTS}
    cen["RootPart"] = Vector((0, 0, 0))
    toR = lambda v: C3 @ v / U
    err = 0.0
    for (t, p), kf in zip(frames, data["children"]):
        poses = {}

        def walk(nd):
            poses[nd["name"]] = nd["properties"]["CFrame"]["CFrame"]
            for c in nd.get("children", []):
                walk(c)
        walk(kf["children"][0])
        W = {"RootPart": Matrix.Translation(toR(cen["RootPart"]))}
        D = rig.fk(p)
        for b in PARTS:
            pa = PARENT[b]
            jr = toR(rig.J[b])
            C0 = Matrix.Translation(jr - toR(cen[pa]))
            C1 = Matrix.Translation(jr - toR(cen[b]))
            cf = poses[b]
            M = Matrix([list(cf["orientation"][0]) + [cf["position"][0]], list(cf["orientation"][1]) + [cf["position"][1]],
                        list(cf["orientation"][2]) + [cf["position"][2]], [0, 0, 0, 1]])
            W[b] = W[pa] @ C0 @ M @ C1.inverted()
            expect = toR(D[b] @ cen[b])
            err = max(err, (W[b].translation - expect).length)
    rojo = shutil.which("rojo") or os.path.join(os.environ.get("LOCALAPPDATA", ""), "RobloxTools", "bin", "rojo.exe")
    rbxm = os.path.join(ADIR, f"{name}.rbxm")
    tmp = tempfile.mkdtemp(prefix="met_kfs_")
    try:
        shutil.copy(mj, os.path.join(tmp, "Anim.model.json"))
        json.dump({"name": name, "tree": {"$path": "Anim.model.json"}}, open(os.path.join(tmp, "default.project.json"), "w"))
        res = subprocess.run([rojo, "build", os.path.join(tmp, "default.project.json"), "-o", rbxm], capture_output=True, text=True)
        print("ROJO", res.returncode, (res.stdout + res.stderr).strip().replace("\n", " | ")[:200], flush=True)
    finally:
        shutil.rmtree(tmp, ignore_errors=True)
    first, last = frames[0][1], frames[-1][1]
    gap = 0.0
    for b in PARTS:
        a0, b0 = pose_cf(rig, b, first.get(b, (0, 0, 0, (0, 0, 0)))), pose_cf(rig, b, last.get(b, (0, 0, 0, (0, 0, 0))))
        gap = max(gap, (a0[0] - b0[0]).length, max(abs(a0[1][i][j] - b0[1][i][j]) for i in range(3) for j in range(3)))
    info = dict(name=name, keyframes=len(frames), length=round(n / FPS, 4), loop=loop, priority=priority,
                model_json=os.path.getsize(mj), rbxm=os.path.getsize(rbxm) if os.path.exists(rbxm) else 0,
                fk_err=round(err, 5), loop_gap=round(gap, 5))
    print(f"EXPORT_KFS {info}", flush=True)
    return info


# =========================================================================================================
# Crete du groupe (3 a 4 chamois) : arete rocheuse a facettes, neige en calottes, 4 corniches planes (une par chamois),
# touffes d'herbe seche devant les brouteurs. Repere de chaque chamois : position au sol + cap (Attachment `Chamois<i>`).
CREST_KEYS = {"DryGrass": ("A68A55", "Grass", 0.95, 0.0, False, "touffes d'herbe seche qui percent la neige (crete des chamois)")}
for _k, _v in CREST_KEYS.items():
    K.PALETTE.setdefault(_k, _v)
# (x, y, haut du replat, cap en degres : 0 = vers +Y Blender = -Z Roblox, > 0 vers la gauche ; mouvement, echelle)
SPOTS = [(-3.3, 0.15, 2.05, 25.0, "Graze", 1.0), (-1.05, -0.2, 2.42, -160.0, "Alert", 1.0),
         (1.35, 0.3, 2.22, 75.0, "Graze", 1.0), (3.35, -0.25, 1.9, -35.0, "Graze", 0.8)]


def hull_obj(name, pts, key, flat=True):
    bm = bmesh.new()
    vs = [bm.verts.new(p) for p in pts]
    bmesh.ops.convex_hull(bm, input=vs)
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    for poly in me.polygons:
        poly.use_smooth = not flat
    me.materials.append(K.material(key))
    ob = bpy.data.objects.new(name, me)
    bpy.context.scene.collection.objects.link(ob)
    return ob


def join(objs, name):
    for o in objs:
        o.select_set(False)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    ob.name = name
    ob.data.name = name
    return ob


def build_crest():
    rng = random.Random(1603)
    rocks, snows, grass = [], [], []
    # arete : chapelet de blocs le long de X, plus hauts au milieu, flancs raides (vue de profil : crete)
    # hauteur de l'arete : passe juste sous chaque replat, creux entre deux replats, bouts plus bas
    prof = [(-5.6, 0.9), (-4.6, 1.45)] + [(x, z - 0.1) for x, y, z, *_ in SPOTS] + [(4.6, 1.35), (5.6, 0.8)]
    mids = [((a[0] + b[0]) / 2, min(a[1], b[1]) - 0.3) for a, b in zip(prof[1:-1], prof[2:-1])]
    prof = sorted(prof + mids)
    for i, x in enumerate([-4.9, -4.0, -3.2, -2.3, -1.3, -0.4, 0.5, 1.4, 2.4, 3.3, 4.2, 5.0]):
        h = float(np.interp(x, [p[0] for p in prof], [p[1] for p in prof])) + rng.uniform(-0.06, 0.06)
        yc = float(np.interp(x, [s[0] for s in SPOTS], [s[1] for s in SPOTS]))
        rx, ry = 1.15 + rng.uniform(-0.1, 0.15), 1.75 + rng.uniform(-0.2, 0.25)
        pts = []
        for k in range(14):
            a = 2 * math.pi * k / 14 + rng.uniform(-0.12, 0.12)
            rr = 1 + rng.uniform(-0.15, 0.1)
            pts.append((x + rx * rr * math.cos(a), yc + ry * rr * math.sin(a), 0.0))
            pts.append((x + 0.7 * rx * rr * math.cos(a), yc + 0.55 * ry * rr * math.sin(a), h * rng.uniform(0.5, 0.62)))
        for k in range(6):
            a = rng.uniform(0, 2 * math.pi)
            pts.append((x + 0.45 * rx * math.cos(a), yc + 0.28 * ry * math.sin(a), h * rng.uniform(0.9, 1.0)))
        rocks.append(hull_obj(f"crest_r{i}", pts, "Rock"))
        top = [Vector(p) for p in pts if p[2] > h * 0.62]
        c = Vector((x, 0, h * 0.5))
        cap = []
        for p in top:
            d = p - c
            d.z = max(d.z, 0) + 0.25 * d.length
            cap.append(p + d.normalized() * 0.07)
            q = c + (p - c) * 0.85
            q.z = h * 0.6
            cap.append(q)
        snows.append(hull_obj(f"crest_s{i}", cap, "Snow"))
    # corniches planes : un replat par chamois, allonge dans son cap, juste au-dessus de la roche voisine
    for j, (x, y, ztop, yaw, anim, sc) in enumerate(SPOTS):
        fwd = Vector((-math.sin(R(yaw)), math.cos(R(yaw)), 0))
        side = Vector((fwd.y, -fwd.x, 0))
        L, W = 0.78 * sc + 0.12, 0.42
        pts = []
        for k in range(10):
            a = 2 * math.pi * k / 10 + rng.uniform(-0.1, 0.1)
            p = Vector((x, y, 0)) + fwd * (L * math.cos(a)) + side * (W * math.sin(a))
            pts.append((p.x, p.y, ztop))
            p2 = Vector((x, y, 0)) + fwd * (L * 1.2 * math.cos(a)) + side * (W * 1.4 * math.sin(a))
            pts.append((p2.x, p2.y, ztop - 0.12 - 0.08 * rng.random()))
            p3 = Vector((x, y, 0)) + fwd * (L * 1.55 * math.cos(a)) + side * (W * 2.2 * math.sin(a))
            pts.append((p3.x, p3.y, ztop - 1.0 - 0.2 * rng.random()))
        rocks.append(hull_obj(f"crest_l{j}", pts, "Rock"))
        if anim == "Graze":
            # touffes devant le museau (a ~0,55 m * echelle devant le repere)
            for m in range(3):
                c = Vector((x, y, ztop)) + fwd * (0.55 * sc + 0.06 * m) + side * (0.08 * (m - 1))
                blades = []
                for b in range(5):
                    a = 2 * math.pi * b / 5 + rng.uniform(-0.3, 0.3)
                    base = c + Vector((math.cos(a), math.sin(a), 0)) * 0.025
                    tip = c + Vector((math.cos(a), math.sin(a), 0)) * rng.uniform(0.06, 0.1) + Vector((0, 0, rng.uniform(0.14, 0.22)))
                    perp = Vector((-math.sin(a), math.cos(a), 0)) * 0.012
                    blades.append((base - perp, base + perp, tip))
                bm = bmesh.new()
                for tri in blades:
                    vv = [bm.verts.new(p) for p in tri]
                    bm.faces.new(vv)
                    vv2 = [bm.verts.new(p) for p in reversed(tri)]
                    bm.faces.new(vv2)
                me = bpy.data.meshes.new(f"g{j}{m}")
                bm.to_mesh(me)
                bm.free()
                me.materials.append(K.material("DryGrass"))
                ob = bpy.data.objects.new(f"g{j}{m}", me)
                bpy.context.scene.collection.objects.link(ob)
                grass.append(ob)
    rock = join(rocks, f"{CREST}_Rock")
    snow = join(snows, f"{CREST}_Snow")
    gr = join(grass, f"{CREST}_DryGrass")
    for o in (rock, snow, gr):
        for v in o.data.vertices:
            v.co.z = max(v.co.z, 0.0)
    # recentrage : origine au sol, au centre de l'emprise (pivot de FinishImport)
    mn, mx = K.world_bbox([rock, snow, gr])
    c = Vector(((mn.x + mx.x) / 2, (mn.y + mx.y) / 2, 0))
    for o in (rock, snow, gr):
        o.data.transform(Matrix.Translation(-c))
    spots = [(x - c.x, y - c.y, z, yaw, anim, sc) for x, y, z, yaw, anim, sc in SPOTS]
    return [rock, snow, gr], spots


def surface_z(objs, x, y):
    from mathutils.bvhtree import BVHTree
    best = None
    for o in objs:
        bm = bmesh.new()
        bm.from_mesh(o.data)
        bvh = BVHTree.FromBMesh(bm)
        hit = bvh.ray_cast(Vector((x, y, 10)), Vector((0, 0, -1)))
        bm.free()
        if hit[0] is not None and (best is None or hit[0].z > best):
            best = hit[0].z
    return best


# =========================================================================================================
def export_fbx(path, objs):
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", object_types={"MESH"}, mesh_smooth_type="FACE",
                             use_mesh_modifiers=False, add_leaf_bones=False, bake_anim=False, path_mode="AUTO")


def reread(path):
    keep = set(bpy.data.objects)
    bpy.ops.import_scene.fbx(filepath=path, axis_forward="-Z", axis_up="Y")
    new = [o for o in bpy.data.objects if o not in keep and o.type == "MESH"]
    mn, mx = K.world_bbox(new)
    d = (mx - mn) / U
    out = dict(parts={o.name: K.tri_count(o) for o in new}, triangles=sum(K.tri_count(o) for o in new),
               size_studio=[round(d.x, 2), round(d.z, 2), round(d.y, 2)], min_z=round(mn.z, 4),
               bbox_center_xy=[round((mn.x + mx.x) / 2, 4), round((mn.y + mx.y) / 2, 4)])
    for o in new:
        bpy.data.objects.remove(o, do_unlink=True)
    return out


# =========================================================================================================
def main():
    global SHIFT, CENTER, GRAZE_NECK, GRAZE_HEAD, ALERT_NECK, ALERT_HEAD
    sc = K.reset_scene()
    sc.render.fps = FPS
    groups = build_parts()
    allp = [p for g in PARTS for p in groups[g]]
    # recentrage : origine au sol au centre de l'emprise (pivot de FinishImport)
    pts = []
    for p in allp:
        for i in range(len(p.rings)):
            for j in range(p.n):
                pts.append(p.point(i, 2 * math.pi * j / p.n))
    mnx, mxx = min(v.x for v in pts), max(v.x for v in pts)
    mny, mxy = min(v.y for v in pts), max(v.y for v in pts)
    mnz = min(v.z for v in pts)
    SHIFT = Vector((-(mnx + mxx) / 2, -(mny + mxy) / 2, -mnz))
    rects, dens = MA.pack(allp, size=MA.TEX)
    png = MA.paint(allp, rects, painter, os.path.join(TDIR, f"{NAME}_Color.png"))
    objs = {}
    for g in PARTS:
        me, _ = MA.build_mesh(f"{NAME}_{g}", groups[g], rects, SHIFT)
        ob = bpy.data.objects.new(f"{NAME}_{g}", me)
        sc.collection.objects.link(ob)
        objs[g] = ob
    J = {k: Vector(v) + SHIFT for k, v in JOINT0.items()}
    J["RootPart"] = Vector((0, 0, 0))
    CENTER = {}
    for g in PARTS:
        mn, mx = K.world_bbox([objs[g]])
        CENTER[g] = tuple((mn + mx) / 2)
    tris = {g: K.tri_count(objs[g]) for g in PARTS}
    print(f"BUILT {NAME} tris={sum(tris.values())} {tris} shift={tuple(round(c, 4) for c in SHIFT)}", flush=True)
    # export du modele au repos (pieces fixes, aucun os : le rig est construit dans Studio)
    fbx = os.path.join(MDIR, "chamois_live.fbx")
    export_fbx(fbx, [objs[g] for g in PARTS])
    rr = reread(fbx)
    print(f"FBX_REREAD chamois_live {rr}", flush=True)

    rig = Rig(J)
    # angles de broute et d'alerte : cherches par le calcul (museau a 0,18 m du sol ; tete haute en alerte)
    muzzle = Vector(MUZZLE0) + SHIFT

    def muzzle_z(neck, head):
        D = rig.fk({"Neck": (neck, 0, 0, (0, 0, 0)), "Head": (head, 0, 0, (0, 0, 0))})
        return (D["Head"] @ muzzle)

    # la tete garde un chanfrein qui plonge a ~70 degres sous l'horizontale (au repos : 25 degres) : tete rel. = -45 - cou
    lo, hi = -150.0, 0.0
    for _ in range(40):
        mid = (lo + hi) / 2
        if muzzle_z(mid, -45.0 - mid).z > 0.18:
            hi = mid
        else:
            lo = mid
    GRAZE_NECK = round((lo + hi) / 2, 2)
    GRAZE_HEAD = round(-45.0 - GRAZE_NECK, 2)
    ALERT_NECK, ALERT_HEAD = 21.0, 12.0
    m = muzzle_z(GRAZE_NECK, GRAZE_HEAD)
    print(f"GRAZE neck={GRAZE_NECK} head={GRAZE_HEAD} muzzle=({m.y:.3f}, {m.z:.3f}) m ; front hoof y={HOOF_F0[1] + SHIFT.y:.3f}",
          flush=True)

    mo = Motion(rig)
    mo.flee_setup()
    mo.flee_legs_keys()
    # controle des contacts : sabots en appui (sol, glissement), sabots hors appui (jamais sous le sol), museau
    cen = {b: Vector(CENTER[b]) for b in PARTS}
    checks = {}
    for clip, fn, length in (("Graze", mo.graze, 4.0), ("Alert", mo.alert, 3.0), ("Flee", mo.flee, 0.8)):
        worst_pen, front_slide, hind_slide, mz = 0.0, 0.0, 0.0, 9.0
        prevF = prevB = None
        n = int(round(length * FPS))
        for k in range(n + 1):
            t = k / FPS
            D = rig.fk(fn(t))
            hf = D["LegsFront"] @ mo.hoofF
            hb = D["FeetHind"] @ mo.hoofB
            mz = min(mz, (D["Head"] @ muzzle).z)
            worst_pen = min(worst_pen, hf.z, hb.z)
            if clip == "Flee":
                ph = (t / mo.G["P"]) % 1.0
                inF = mo.G["f0"] <= ph <= mo.G["f1"]
                inB = mo.G["h0"] <= ph <= mo.G["h1"]
                if inF and prevF is not None:
                    front_slide = max(front_slide, abs((hf.y - prevF.y) + mo.G["v"] / FPS), abs(hf.z))
                if inB and prevB is not None:
                    hind_slide = max(hind_slide, abs((hb.y - prevB.y) + mo.G["v"] / FPS), abs(hb.z))
                prevF = hf if inF else None
                prevB = hb if inB else None
            else:
                front_slide = max(front_slide, (hf - mo.hoofF).length)
                hind_slide = max(hind_slide, (hb - mo.hoofB).length)
        checks[clip] = dict(min_hoof_z=round(worst_pen, 4), front_contact_err=round(front_slide, 4),
                            hind_contact_err=round(hind_slide, 4), min_muzzle_z=round(mz, 3))
        print(f"CHECK {clip} {checks[clip]}", flush=True)

    anims = []
    G = mo.G
    MARKS = {"Graze": [(a + 0.14, "Bite", "") for a in (0.35, 1.05, 1.75)],
             "Alert": [(0.2, "Whistle", "")],
             "Flee": [(G["h0"] * G["P"], "HoofHind", "Hind"), (G["f0"] * G["P"], "HoofFront", "Front")]}
    for clip, fn, length, loop, prio in (("Graze", mo.graze, 4.0, True, "Idle"), ("Alert", mo.alert, 3.0, True, "Movement"),
                                         ("Flee", mo.flee, 0.8, True, "Action")):
        info = write_kfs(rig, f"MET_Anim_ChamoisLive_{clip}", fn, length, loop, prio, MARKS[clip])
        info["clip"] = clip
        info["markers"] = [(round(int(round(t * FPS)) / FPS, 4), m) for t, m, _ in MARKS[clip]]
        anims.append(info)

    # --- crete
    crest_objs, spots = build_crest()
    for o in crest_objs:
        for v in o.data.vertices:
            pass
    spot_z = [surface_z(crest_objs[:1], x, y) for x, y, *_ in spots]
    crest_fbx = os.path.join(MDIR, "chamois_crest.fbx")
    export_fbx(crest_fbx, crest_objs)
    rc = reread(crest_fbx)
    print(f"FBX_REREAD chamois_crest {rc}", flush=True)
    print(f"SPOTS {[(round(x, 3), round(y, 3), round(z, 3), round(sz or -1, 3), yaw, a, s) for (x, y, z, yaw, a, s), sz in zip(spots, spot_z)]}",
          flush=True)

    # --- armature d'apercu (pieces rattachees aux os) et sauvegarde
    ad = bpy.data.armatures.new(NAME + "_Rig")
    arm = bpy.data.objects.new(NAME + "_Rig", ad)
    sc.collection.objects.link(arm)
    bpy.context.view_layer.objects.active = arm
    bpy.ops.object.mode_set(mode="EDIT")
    eb = {}
    for b in ["RootPart"] + PARTS:
        e = ad.edit_bones.new(b)
        e.head = J[b]
        e.tail = J[b] + Vector((0, 0.1, 0))
        e.use_deform = False
        if b != "RootPart":
            e.parent = eb[PARENT[b]]
        eb[b] = e
    bpy.ops.object.mode_set(mode="OBJECT")
    mat = T.image_mat("M_" + NAME, png, rough=0.85)
    for g in PARTS:
        o = objs[g]
        o.data.materials.clear()
        o.data.materials.append(mat)
        o.parent = arm
        o.parent_type = "BONE"
        o.parent_bone = g
        bpy.context.view_layer.update()
        o.matrix_world = Matrix.Identity(4)
    for pb in arm.pose.bones:
        pb.rotation_mode = "QUATERNION"
    blend = os.path.join(BDIR, "chamois_live.blend")
    bpy.ops.wm.save_as_mainfile(filepath=blend, compress=True)
    print("BLEND", os.path.relpath(blend, root), flush=True)

    summary = dict(model=NAME, crest=CREST, shift=list(SHIFT), joints={k: list(v) for k, v in J.items()},
                   centers={k: list(v) for k, v in CENTER.items()}, tris=tris, fbx=rr, crest_fbx=rc, anims=anims, checks=checks,
                   spots=[dict(x=x, y=y, z=z, surface=sz, yaw=yaw, anim=a, scale=s) for (x, y, z, yaw, a, s), sz in zip(spots, spot_z)],
                   graze=dict(neck=GRAZE_NECK, head=GRAZE_HEAD), alert=dict(neck=ALERT_NECK, head=ALERT_HEAD),
                   flee=dict(period=mo.G["P"], speed_ms=mo.G["v"], speed_studs=round(mo.G["v"] / U, 2),
                             phases={k: mo.G[k] for k in ("h0", "h1", "f0", "f1")}),
                   texture=os.path.relpath(png, root).replace(os.sep, "/"))
    json.dump(summary, open(os.path.join(MDIR, "chamois_live_summary.json"), "w", encoding="utf-8"), indent=1)
    write_finish(summary)
    if DO_RENDER:
        render_all(sc, arm, objs, rig, mo, crest_objs, spots)


# =========================================================================================================
def rb(v):
    """Blender (m) -> Roblox (studs), axes du modele."""
    return (v[0] / U, v[2] / U, -v[1] / U)


def v3(v):
    return f"Vector3.new({v[0]:.3f}, {v[1]:.3f}, {v[2]:.3f})"


def write_finish(s):
    J = s["joints"]
    C = s["centers"]
    H = s["fbx"]["size_studio"]
    lines = [
        "--!strict",
        "-- finish_monde_vivant_chamois_studio.luau : finition du chamois « monde vivant » et de sa crete (lot Art 2, DEC-103).",
        "-- Genere par tools/blender/model_chamois_live.py (ne pas modifier a la main). Proprietaire : art-blender-artist.",
        "-- A lancer par le Studio Director APRES l'envoi Open Cloud et FinishImport (accord du createur, DEC-025), sur la",
        "-- SELECTION : le modele MET_Animal_ChamoisLive et/ou MET_Animal_ChamoisCrest ranges par FinishImport.",
        "-- Chamois : renomme les 6 MeshParts (noms courts = noms des Poses), verifie le sens (tete vers -Z du pivot, demi-tour",
        "-- sinon), cree RootPart (ancree, invisible, au pivot), 6 Motor6D (C0/C1 sans rotation, axes du pivot) MESURES sur les",
        "-- pieces reelles, AnimationController + Animator, image commune (TextureID), aucune collision.",
        "-- Crete : couleurs, aucune collision de MeshPart, Part `Markers` avec les Attachments Chamois1..4 (cap, attributs",
        "-- Anim et Scale), controle par rayon de chaque repere sur la roche.",
        "local TEXTURE_ID = \"\" -- rbxassetid:// de assets/textures/animals/MET_Animal_ChamoisLive_Color.png (a remplir apres l'envoi)",
        f"local NAME, CREST = \"{NAME}\", \"{CREST}\"",
        f"local EXPECTED_HEIGHT = {H[1]:.3f} -- studs (hauteur des 6 MeshParts au repos)",
        "local PARTS = { \"Body\", \"Neck\", \"Head\", \"LegsFront\", \"LegsHind\", \"FeetHind\" }",
        "local PARENT: { [string]: string } = { Body = \"RootPart\", Neck = \"Body\", Head = \"Neck\", LegsFront = \"Body\",",
        "\tLegsHind = \"Body\", FeetHind = \"LegsHind\" }",
        "local MOTOR: { [string]: string } = { Body = \"RootJoint\", Neck = \"NeckJoint\", Head = \"HeadJoint\",",
        "\tLegsFront = \"FrontJoint\", LegsHind = \"HipJoint\", FeetHind = \"HockJoint\" }",
        "-- Positions au repos dans le repere du pivot (studs ; X droite, Y haut, -Z avant ; pivot = sol, centre de l'emprise)",
        "local JOINT: { [string]: Vector3 } = {",
    ]
    for b in PARTS:
        lines.append(f"\t{b} = {v3(rb(J[b]))},")
    lines += ["}", "local CENTER: { [string]: Vector3 } = {"]
    for b in PARTS:
        lines.append(f"\t{b} = {v3(rb(C[b]))},")
    lines += ["}", "-- Reperes de la crete (studs, repere du pivot de la crete) : position au sol du chamois, cap (degres, 0 = -Z),",
              "-- mouvement de depart et echelle conseillee (0,8 : jeune).", "local SPOTS = {"]
    for i, sp in enumerate(s["spots"]):
        p = rb((sp["x"], sp["y"], sp["z"]))
        lines.append(f"\t{{ name = \"Chamois{i + 1}\", pos = {v3(p)}, yaw = {sp['yaw']:.1f}, anim = \"{sp['anim']}\", scale = {sp['scale']} }},")
    lines += ["}", "local CREST_COLORS: { [string]: { Color3 | Enum.Material } } = {",
              f"\tRock = {{ Color3.fromHex(\"{K.PALETTE['Rock'][0]}\"), Enum.Material.{K.PALETTE['Rock'][1]} }},",
              f"\tSnow = {{ Color3.fromHex(\"{K.PALETTE['Snow'][0]}\"), Enum.Material.{K.PALETTE['Snow'][1]} }},",
              f"\tDryGrass = {{ Color3.fromHex(\"{K.PALETTE['DryGrass'][0]}\"), Enum.Material.{K.PALETTE['DryGrass'][1]} }},",
              "}", ""]
    lines += r'''
local function noCollide(p: BasePart)
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
end

local function finishChamois(model: Model): string
	if model:FindFirstChild("RootPart") then
		return NAME .. " : deja fini (RootPart presente), rien change"
	end
	local parts: { [string]: MeshPart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			local short = string.match(d.Name, "^" .. NAME .. "_(%a+)$") or d.Name
			if table.find(PARTS, short) then
				d:SetAttribute("MET_SourceName", d.Name)
				d.Name = short
				parts[short] = d
			end
		end
	end
	for _, n in PARTS do
		if not parts[n] then
			return NAME .. " : piece " .. n .. " introuvable, rien fait"
		end
	end
	-- echelle : hauteur des MeshParts contre la hauteur attendue (FinishImport l'a deja faite : facteur ~1)
	local lo, hi = math.huge, -math.huge
	for _, p in parts do
		local h = p.Size / 2
		for sx = -1, 1, 2 do
			for sy = -1, 1, 2 do
				for sz = -1, 1, 2 do
					local w = p.CFrame:PointToWorldSpace(Vector3.new(h.X * sx, h.Y * sy, h.Z * sz))
					lo = math.min(lo, w.Y)
					hi = math.max(hi, w.Y)
				end
			end
		end
	end
	local s = (hi - lo) / EXPECTED_HEIGHT
	-- sens : la tete doit etre vers -Z du pivot ; demi-tour autour du pivot sinon
	local pivot = model:GetPivot()
	local msg = ""
	local dz = pivot:PointToObjectSpace(parts.Head.Position).Z - pivot:PointToObjectSpace(parts.Body.Position).Z
	if dz > 0 then
		model:PivotTo(pivot * CFrame.Angles(0, math.pi, 0))
		model:SetAttribute("MET_FacadeFix", "180")
		msg = "demi-tour fait (tete a +Z)"
		pivot = model:GetPivot()
	else
		msg = "sens juste (tete a -Z)"
	end
	-- origine du rig : reperee sur le centre mesure du corps (independant du pivot pose a l'import)
	local frame = pivot.Rotation
	local origin = parts.Body.Position - frame:VectorToWorldSpace(CENTER.Body * s)
	local maxErr = 0
	for _, n in PARTS do
		local expect = origin + frame:VectorToWorldSpace(CENTER[n] * s)
		maxErr = math.max(maxErr, (parts[n].Position - expect).Magnitude)
	end
	local rootPart = Instance.new("Part")
	rootPart.Name = "RootPart"
	rootPart.Size = Vector3.new(1, 1, 1) * s
	rootPart.Transparency = 1
	rootPart.Anchored = true
	rootPart.CastShadow = false
	noCollide(rootPart)
	rootPart.CFrame = CFrame.new(origin) * frame
	rootPart.Parent = model
	model.PrimaryPart = rootPart
	local all: { [string]: BasePart } = { RootPart = rootPart }
	for n, p in parts do
		all[n] = p
	end
	for _, n in PARTS do
		local p = parts[n]
		p.Anchored = false
		p.Massless = true
		noCollide(p)
		p.Material = Enum.Material.SmoothPlastic
		p.Color = Color3.new(1, 1, 1)
		p.CastShadow = (n == "Body" or n == "Neck" or n == "Head")
		if TEXTURE_ID ~= "" then
			p.TextureID = TEXTURE_ID
		end
		local jointCF = CFrame.new(origin + frame:VectorToWorldSpace(JOINT[n] * s)) * frame
		local m = Instance.new("Motor6D")
		m.Name = MOTOR[n]
		m.Part0 = all[PARENT[n]]
		m.Part1 = p
		m.C0 = all[PARENT[n]].CFrame:ToObjectSpace(jointCF)
		m.C1 = p.CFrame:ToObjectSpace(jointCF)
		m.Parent = p
	end
	local ac = model:FindFirstChildOfClass("AnimationController")
	if not ac then
		ac = Instance.new("AnimationController")
		ac.Parent = model
	end
	if not (ac :: AnimationController):FindFirstChildOfClass("Animator") then
		Instance.new("Animator").Parent = ac
	end
	local markers = Instance.new("Part")
	markers.Name = "Markers"
	markers.Size = Vector3.new(0.2, 0.2, 0.2)
	markers.Transparency = 1
	markers.Anchored = false
	markers.Massless = true
	noCollide(markers)
	markers.CFrame = rootPart.CFrame
	markers.Parent = model
	local w = Instance.new("WeldConstraint")
	w.Part0, w.Part1 = rootPart, markers
	w.Parent = markers
	local a = Instance.new("Attachment")
	a.Name = "HeadPoint" -- pour un son (cri d'alarme, sifflement) ou un regard ; suit le corps au repos seulement
	a.Position = JOINT.Head * s
	a.Parent = markers
	model:SetAttribute("MET_RigScale", s)
	return string.format("%s : %s ; echelle %.3f ; ecart des pieces %.3f stud ; 6 Motor6D, RootPart, Animator", NAME, msg, s, maxErr)
end

local function finishCrest(model: Model): string
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			local key = string.match(d.Name, "_(%a+)$")
			local c = key and CREST_COLORS[key]
			if c then
				d.Color = c[1] :: Color3
				d.Material = c[2] :: Enum.Material
			end
			d.Anchored = true
			d.CastShadow = key ~= "DryGrass"
		end
	end
	if model:FindFirstChild("Markers") then
		return CREST .. " : reperes deja poses, rien change"
	end
	local pivot = model:GetPivot()
	local markers = Instance.new("Part")
	markers.Name = "Markers"
	markers.Size = Vector3.new(0.2, 0.2, 0.2)
	markers.Transparency = 1
	markers.Anchored = true
	noCollide(markers)
	markers.CFrame = pivot
	markers.Parent = model
	-- controle par rayon (avant de couper CanQuery) : le repere doit etre sur la roche, a 0,3 stud pres
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { model }
	local worst = 0
	for _, sp in SPOTS do
		local a = Instance.new("Attachment")
		a.Name = sp.name
		a.CFrame = CFrame.new(sp.pos) * CFrame.Angles(0, math.rad(sp.yaw), 0)
		a:SetAttribute("Anim", sp.anim)
		a:SetAttribute("Scale", sp.scale)
		a.Parent = markers
		local from = pivot:PointToWorldSpace(sp.pos + Vector3.new(0, 4, 0))
		local hit = workspace:Raycast(from, pivot:VectorToWorldSpace(Vector3.new(0, -8, 0)), params)
		local err = if hit then math.abs(pivot:PointToObjectSpace(hit.Position).Y - sp.pos.Y) else math.huge
		worst = math.max(worst, err)
	end
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") then
			noCollide(d)
		end
	end
	local verdict = if worst <= 0.3 then "reperes sur la roche" else "REPERES DECALES : controle visuel (miroir ou quart de tour ?)"
	return string.format("%s : 4 reperes, ecart au rayon max %.2f stud : %s", CREST, worst, verdict)
end

local n = 0
for _, m in game:GetService("Selection"):Get() do
	if m:IsA("Model") and m.Name == NAME then
		print("[MET] " .. finishChamois(m))
		n += 1
	elseif m:IsA("Model") and m.Name == CREST then
		print("[MET] " .. finishCrest(m))
		n += 1
	end
end
print("[MET] monde vivant, chamois : modeles finis :", n)
'''.strip("\n").split("\n")
    out = os.path.join(root, "tools", "blender", "finish_monde_vivant_chamois_studio.luau")
    with open(out, "w", encoding="utf-8", newline="\n") as fh:
        fh.write("\n".join(lines) + "\n")
    print("FINISH", os.path.relpath(out, root), flush=True)


# =========================================================================================================
# Rendus (petits : EEVEE, 16 a 24 echantillons)
def apply_pose(arm, rig, pose):
    for b in PARTS:
        rx, ry, rz, t = pose.get(b, (0, 0, 0, (0, 0, 0)))
        M = rig.M(b, rx, ry, rz, t)
        pb = arm.pose.bones[b]
        ML = pb.bone.matrix_local
        pb.matrix_basis = ML.inverted() @ M @ ML


def instance(arm, objs, name, loc, yaw, scale):
    a2 = arm.copy()
    a2.name = name
    a2.animation_data_clear()
    bpy.context.scene.collection.objects.link(a2)
    for g in PARTS:
        o2 = objs[g].copy()
        o2.parent = a2
        o2.parent_type = "BONE"
        o2.parent_bone = g
        bpy.context.scene.collection.objects.link(o2)
    a2.location = loc
    a2.rotation_euler = (0, 0, R(yaw))
    a2.scale = (scale, scale, scale)
    for pb in a2.pose.bones:
        pb.rotation_mode = "QUATERNION"
    return a2


def render_all(sc, arm, objs, rig, mo, crest_objs, spots):
    K.setup_render(sc, res=(1200, 560), samples=24)
    ground = K.add_ground(sc, 60)
    for o in crest_objs:
        o.hide_render = True
    # planche de controle : avatar de 5 studs, chamois au repos (profil), broute, alerte, fuite (2 images)
    av, _ = RIG.build("Avatar")
    av.location = (-1.25, 0, 0)
    av.rotation_euler = (0, 0, R(90))
    arm.location = (0, 0, 0)
    arm.rotation_euler = (0, 0, R(-90))
    apply_pose(arm, rig, {})
    lay = [("Graze", mo.graze(0.5), 1.35), ("Alert", mo.alert(0.6), 2.7), ("Flee", mo.flee(0.28 * 0.8), 4.05),
           ("Flee", mo.flee(0.5 * 0.8), 5.4)]
    inst = []
    for k, (clip, pose, x) in enumerate(lay):
        a2 = instance(arm, objs, f"I{k}", (x, 0, 0), -90, 1.0)
        apply_pose(a2, rig, pose)
        inst.append(a2)
    bpy.context.view_layer.update()
    cd = bpy.data.cameras.new("Cam")
    cd.type = "ORTHO"
    cd.ortho_scale = 8.4
    cam = bpy.data.objects.new("Cam", cd)
    sc.collection.objects.link(cam)
    cam.location = (2.35, -12, 0.95)
    cam.rotation_euler = (R(90), 0, 0)
    sc.camera = cam
    out = os.path.join(MDIR, "chamois_live_sheet.png")
    K.render_to(sc, out)
    print("RENDER", os.path.relpath(out, root), flush=True)
    # 3/4 avant, gros plan tete (masque, cornes)
    for a2 in inst:
        for c in list(a2.children):
            bpy.data.objects.remove(c, do_unlink=True)
        bpy.data.objects.remove(a2, do_unlink=True)
    av_objs = [av] + list(av.children)
    for o in av_objs:
        o.hide_render = True
    arm.rotation_euler = (0, 0, R(-35))
    apply_pose(arm, rig, mo.alert(0.6))
    sc.render.resolution_x, sc.render.resolution_y = 640, 520
    cd.type = "PERSP"
    cd.lens = 50
    cam.location = (1.6, 1.25, 1.35)
    d = Vector((0.0, 0.05, 0.8)) - cam.location
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    out = os.path.join(MDIR, "chamois_live_closeup.png")
    K.render_to(sc, out)
    print("RENDER", os.path.relpath(out, root), flush=True)
    # 6 images par mouvement (profil), montees en une planche par mouvement
    arm.rotation_euler = (0, 0, R(-90))
    sc.render.resolution_x, sc.render.resolution_y = 360, 280
    cd.type = "ORTHO"
    cd.ortho_scale = 2.3
    cam.location = (0.05, -8, 0.62)
    cam.rotation_euler = (R(90), 0, 0)
    tmp = os.path.join(os.environ.get("TEMP", root), "met_chamois_frames")
    os.makedirs(tmp, exist_ok=True)
    for clip, fn, length in (("graze", mo.graze, 4.0), ("alert", mo.alert, 3.0), ("flee", mo.flee, 0.8)):
        tiles = []
        for k in range(6):
            t = length * k / 6
            apply_pose(arm, rig, fn(t))
            bpy.context.view_layer.update()
            p = os.path.join(tmp, f"{clip}_{k}.png")
            K.render_to(sc, p)
            tiles.append(p)
        import kit_sheet as S
        out = os.path.join(MDIR, f"chamois_live_{clip}_frames.png")
        S.save_grid(tiles, 3, out)
        print("RENDER", os.path.relpath(out, root), flush=True)
    # groupe sur la crete
    for o in crest_objs:
        o.hide_render = False
    S_mats = {}
    apply_pose(arm, rig, {})
    arm.hide_render = True
    for g in PARTS:
        objs[g].hide_render = True
    for k, (x, y, z, yaw, anim, scl) in enumerate(spots):
        a2 = instance(arm, objs, f"H{k}", (x, y, z), yaw, scl)
        fn = {"Graze": mo.graze, "Alert": mo.alert}[anim]
        apply_pose(a2, rig, fn(0.4 + 0.9 * k))
        for c in a2.children:
            c.hide_render = False
    av_objs[0].location = (spots[0][0] - 1.4, spots[0][1] + 2.6, 0)
    for o in av_objs:
        o.hide_render = False
    sc.render.resolution_x, sc.render.resolution_y = 1280, 640
    cd.type = "PERSP"
    cd.lens = 40
    cam.location = (3.5, 13.5, 4.2)
    d = Vector((0, 0, 1.6)) - cam.location
    cam.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    out = os.path.join(MDIR, "chamois_live_herd.png")
    K.render_to(sc, out)
    print("RENDER", os.path.relpath(out, root), flush=True)


if __name__ == "__main__":
    SHIFT = Vector((0, 0, 0))
    CENTER = {}
    GRAZE_NECK = GRAZE_HEAD = ALERT_NECK = ALERT_HEAD = 0.0
    main()
