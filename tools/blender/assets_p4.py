# assets_p4.py : lot P4 (phase 3, DEC-022), idees de l'Art Bible §26, lot A (le plus utile au rendu de la station
# et a l'horizon), et complements de piste de l'Art Bible §28. Proprietaire : art-blender-artist.
# Lot A : #1 file d'attente (barriere, portillon, tapis), #4 arche d'accueil, #5 chapelle, #8 matelas de pylone,
#         #9 panneau de risque d'avalanche, #10 station meteo et webcam, #13 tour d'observation et cairn.
# Pistes : portique de depart, barriere d'aire d'arrivee (le jalon, le fanion, le portique d'arrivee et le filet
#          rouge existent deja dans P1/P2).
# Echelle : celle de l'avatar Roblox (5 studs = 1,40 m ; 1 stud = 0,28 m), comme tout le kit.
import math, random
from mathutils import Vector
from met_kit import asset, R, STUD
from assets_p1 import snow_drift, CABLE_Z

def beam(a, key, p, q, t, t2=None, bevel=0.0):
    """Poutre de section t x t2 entre deux points (repere Blender, metres)."""
    p, q = Vector(p), Vector(q)
    d = q - p
    rot = d.to_track_quat("Z", "Y").to_euler()
    a.box(key, (t, t2 or t, d.length), (p + q) / 2, rot=(rot.x, rot.y, rot.z), bevel=bevel)

def stone(a, key, c, sx, sy, sz, seed, n=12):
    """Pierre a facettes (enveloppe convexe d'un nuage aplati)."""
    rnd = random.Random(seed)
    pts = []
    for _ in range(n):
        u = rnd.uniform(-1, 1)
        th = rnd.uniform(0, 2 * math.pi)
        rr = math.sqrt(1 - u * u) * rnd.uniform(0.85, 1.0)
        pts.append((c[0] + rr * math.cos(th) * sx / 2, c[1] + rr * math.sin(th) * sy / 2, c[2] + u * sz / 2))
    a.hull(key, pts, smooth=True)

# =========================================================================================================
# #1 FILE D'ATTENTE
QUEUE_NOTE = ("Kit de file d'attente du téléski (Art Bible §26 n° 1) : barrières à sangle bout à bout pour tracer des "
              "chicanes, portillon de contrôle à l'entrée, tapis au départ. Couloir d'un avatar : 0,8 m (≈ 2,9 studs).")

@asset("queue_barrier", "P4", "lift", "MET_Lift_QueueBarrier_A", "File d'attente : barrière à sangle, module 2 m", budget=600,
       origin="au sol, au centre du module", notes=[QUEUE_NOTE,
       "Module de 2 m (≈ 7,1 studs) entre axes de poteaux : poser les modules bout à bout (poteaux confondus) ou en U pour une chicane."])
def queue_barrier(a):
    L, H = 2.0, 0.85
    for s in (-1, 1):
        x = s * L / 2
        a.cyl("Iron", 0.16, 0.035, (x, 0, 0), seg=12, r2=0.14)
        a.cyl("Steel", 0.028, H - 0.035, (x, 0, 0.035), seg=10)
        a.cyl("Iron", 0.042, 0.06, (x, 0, H - 0.03), seg=10)
    # sangle legerement creusee (deux pans)
    sag = 0.05
    ang = math.atan2(sag, L / 2)
    for s in (-1, 1):
        x = s * L / 4
        a.box("Red", (L / 2 + 0.01, 0.012, 0.05), (x, 0, H - 0.08 - sag / 2), rot=(0, -s * ang, 0))
        a.box("White", (L / 2 - 0.06, 0.016, 0.012), (x, 0, H - 0.08 - sag / 2), rot=(0, -s * ang, 0))

@asset("queue_gate", "P4", "lift", "MET_Lift_QueueGate_A", "File d'attente : portillon de contrôle des forfaits", budget=1200,
       origin="au sol, au centre du couloir", notes=[QUEUE_NOTE,
       "Couloir selon Y : le visiteur entre par l'avant (+Y Blender = −Z Roblox) et sort vers l'arrière, vers le départ du téléski. "
       "Lecteur à écran sombre et voyant vert tournés vers l'avant, bras rouge et blanc en travers du couloir.",
       "Le voyant `_PisteGreen` est une pièce à part : le code peut le passer au rouge (refus) ou le faire clignoter."])
def queue_gate(a):
    xb = 0.62
    a.box("Iron", (0.5, 1.0, 0.06), (xb, 0, 0.03))
    a.box("Steel", (0.34, 0.86, 0.95), (xb, 0, 0.06 + 0.475), bevel=0.03)
    a.box("Iron", (0.36, 0.5, 0.05), (xb, 0.12, 1.06), rot=(R(-12), 0, 0), bevel=0.01)
    a.box("Snow", (0.33, 0.3, 0.04), (xb, -0.25, 1.04), bevel=0.015, smooth=True)
    a.box("GlassDark", (0.22, 0.03, 0.16), (xb - 0.02, 0.445, 0.86), rot=(R(-15), 0, 0))
    a.box("PisteGreen", (0.07, 0.03, 0.07), (xb + 0.11, 0.45, 0.86))
    # moyeu et bras en travers du couloir
    a.cyl("Iron", 0.07, 0.08, (xb - 0.17, 0.1, 0.82), rot=(0, R(-90), 0), seg=10)
    a.cyl("Steel", 0.025, 0.95, (xb - 0.24, 0.1, 0.82), rot=(0, R(-90), 0), seg=8)
    for k in range(3):
        a.cyl("Red", 0.028, 0.14, (xb - 0.33 - k * 0.3, 0.1, 0.82), rot=(0, R(-90), 0), seg=8)
    # rambarde de guidage cote oppose
    xg = -0.6
    for y in (-0.45, 0.45):
        a.cyl("Steel", 0.03, 0.95, (xg, y, 0), seg=8)
    a.cyl("Steel", 0.03, 0.96, (xg, -0.48, 0.95), rot=(R(-90), 0, 0), seg=8)
    a.cyl("Steel", 0.02, 0.9, (xg, -0.45, 0.5), rot=(R(-90), 0, 0), seg=8)
    a.box("Snow", (0.07, 0.95, 0.03), (xg, 0, 0.99), bevel=0.012, smooth=True)

@asset("queue_mat", "P4", "lift", "MET_Lift_QueueMat_A", "File d'attente : tapis d'embarquement", budget=400,
       origin="au sol, au centre du tapis", notes=[QUEUE_NOTE,
       "Tapis caoutchouc de 1,2 × 3 m (≈ 4,3 × 10,7 studs), 4 cm d'épaisseur : marche franchissable par l'avatar. "
       "Ligne jaune d'attente côté arrière (−Y Blender = +Z Roblox), à poser sous la gare aval, ligne vers la perche."])
def queue_mat(a):
    a.box("Rubber", (1.2, 3.0, 0.03), (0, 0, 0.015), bevel=0.008)
    for k in range(9):
        a.box("Rubber", (1.12, 0.05, 0.012), (0, -1.2 + k * 0.3, 0.033))
    a.box("Yellow", (1.16, 0.12, 0.012), (0, -1.38, 0.033))

# =========================================================================================================
# #8 MATELAS DE PROTECTION DE PYLONE
@asset("pylon_pad", "P4", "lift", "MET_Lift_PylonPad_A", "Matelas de protection de pylône", budget=600,
       origin="au sol, au centre du fût (même origine que MET_Lift_Pylon_A)",
       notes=["Se pose au même CFrame que `MET_Lift_Pylon_A` : il entoure le fût au-dessus du socle béton (0,30 à 2,30 m).",
              "À mettre sur les pylônes situés à moins de 8 studs d'un ruban de piste (Art Bible §28).",
              "Collision Box : le matelas ne gêne que l'approche directe du fût, comme le socle."])
def pylon_pad(a):
    z0, h, r = 0.3, 2.0, 0.42
    a.cyl("Red", r, h, (0, 0, z0), seg=12, r2=r * 0.96)
    for z in (z0 + 0.32, z0 + h - 0.48):
        a.cyl("White", r + 0.01, 0.16, (0, 0, z), seg=12, r2=r * 0.97 + 0.01)
    for z in (z0 + 0.08, z0 + h - 0.12):
        a.cyl("Iron", r + 0.016, 0.035, (0, 0, z), seg=12, r2=r * 0.97 + 0.016)
    a.cyl("Snow", r * 0.93, 0.07, (0, 0, z0 + h - 0.01), seg=12, r2=r * 0.55)
    a.meta["position"] = f"matelas de {z0} à {z0 + h} m sur le fût du pylône (câble à {CABLE_Z} m)"

# =========================================================================================================
# #9 PANNEAU DE RISQUE D'AVALANCHE
@asset("avalanche_sign", "P4", "signage", "MET_Sign_Avalanche_A", "Panneau de risque d'avalanche et drapeau à damier", budget=1000,
       origin="au sol, au centre du panneau",
       notes=["Échelle de 1 à 5 en cinq carrés de couleur (vert, jaune, orange, rouge, noir), pictogramme de montagne, "
              "drapeau à damier jaune et noir sur son mât. Aucun texte en géométrie : niveau du jour et légende en SurfaceGui "
              "(zone blanche libre sous le pictogramme, face +Y Blender = −Z Roblox).",
              "À placer au départ des remontées d'altitude et près de la station météo."])
def avalanche_sign(a):
    for s in (-1, 1):
        a.box("WoodDark", (0.09, 0.09, 2.15), (s * 0.62, 0, 1.075))
    a.box("WoodDark", (1.36, 0.05, 0.95), (0, 0, 1.6), bevel=0.01)
    a.box("White", (1.2, 0.012, 0.8), (0, 0.03, 1.6))
    cols = ("PisteGreen", "Yellow", "Orange", "Red", "PisteBlack")
    for i, c in enumerate(cols):
        # vu de face (+Y Blender), +X est a GAUCHE du spectateur : niveau 1 (vert) a gauche, 5 (noir) a droite
        a.box(c, (0.17, 0.014, 0.17), (0.44 - i * 0.22, 0.038, 1.86))
    a.prism("PisteBlack", [(-0.3, 0), (0.0, 0.32), (0.3, 0)], 0.014, (-0.15, 0.04, 1.32))
    a.prism("White", [(-0.12, 0.17), (0.0, 0.3), (0.1, 0.2)], 0.016, (-0.15, 0.047, 1.32))
    for s in (-1, 1):
        a.box("WoodDark", (1.6, 0.26, 0.04), (0, s * 0.1, 2.16), rot=(-s * R(28), 0, 0))
        a.box("Snow", (1.56, 0.24, 0.06), (0, s * 0.11, 2.2), rot=(-s * R(28), 0, 0), bevel=0.02, smooth=True)
    # mat et drapeau a damier
    xf = 1.05
    a.cyl("WoodDark", 0.045, 3.22, (xf, 0, 0), seg=8, r2=0.035)
    a.cone("Snow", 0.16, 0.1, (xf, 0, 0), seg=8, rtop=0.06)
    cw, ch = 0.22, 0.2
    for i in range(3):
        for j in range(2):
            key = "Yellow" if (i + j) % 2 == 0 else "PisteBlack"
            a.box(key, (cw, 0.012, ch), (xf + 0.04 + cw * (i + 0.5), 0, 2.98 - ch * (j + 0.5)))

# =========================================================================================================
# #10 STATION METEO ET WEBCAM
@asset("weather_station", "P4", "equipment", "MET_Equip_WeatherStation_A", "Station météo et webcam du sommet", budget=1500,
       origin="au sol, au pied du mât",
       notes=["Mât de 4,4 m (≈ 15,7 studs) : anémomètre à coupelles, girouette, webcam, abri à instruments blanc, panneau solaire "
              "tourné vers l'avant (+Y Blender = −Z Roblox, à orienter au sud du décor), balise rouge au sommet.",
              "Repère visuel du sommet (Art Bible §26 n° 10) ; annonce la météo du jeu. Les coupelles ne tournent pas (une "
              "rotation côté client est possible plus tard en séparant la pièce)."])
def weather_station(a):
    a.box("Concrete", (0.8, 0.8, 0.2), (0, 0, 0.1), bevel=0.03)
    a.cyl("Steel", 0.05, 4.2, (0, 0, 0.2), seg=10, r2=0.04)
    # coffret electrique
    a.box("Steel", (0.34, 0.2, 0.5), (0, -0.16, 0.75), bevel=0.02)
    a.box("Snow", (0.34, 0.2, 0.04), (0, -0.16, 1.02), bevel=0.012, smooth=True)
    # abri a instruments (persiennes)
    xa = 0.42
    beam(a, "Steel", (0.04, 0, 1.55), (xa - 0.2, 0, 1.55), 0.04)
    a.box("White", (0.42, 0.38, 0.46), (xa, 0, 1.55), bevel=0.015)
    for k in range(4):
        a.box("White", (0.44, 0.02, 0.05), (xa, 0.2, 1.38 + k * 0.1), rot=(R(30), 0, 0))
    a.box("White", (0.52, 0.48, 0.04), (xa, 0, 1.8), bevel=0.01)
    a.box("Snow", (0.48, 0.44, 0.05), (xa, 0, 1.84), bevel=0.02, smooth=True)
    # panneau solaire
    beam(a, "Steel", (0.0, 0.03, 2.55), (0.0, 0.3, 2.55), 0.04)
    tilt = R(55)
    nrm = Vector((0, math.cos(tilt), math.sin(tilt)))
    upv = Vector((0, -math.sin(tilt), math.cos(tilt)))
    c = Vector((0, 0.33, 2.6))
    a.box("Steel", (0.74, 0.04, 0.54), c, rot=(tilt, 0, 0))
    a.box("GlassDark", (0.7, 0.02, 0.5), c + nrm * 0.022, rot=(tilt, 0, 0))
    a.box("Snow", (0.72, 0.05, 0.06), c + upv * 0.26 + nrm * 0.04, rot=(tilt, 0, 0), bevel=0.015, smooth=True)
    # traverse : girouette (+X) et webcam (-X)
    a.box("Steel", (0.9, 0.04, 0.04), (0, 0, 3.95))
    a.cyl("Iron", 0.02, 0.22, (0.42, 0, 3.95), seg=6)
    a.box("Iron", (0.02, 0.3, 0.14), (0.42, -0.14, 4.2))
    a.cone("Iron", 0.05, 0.12, (0.42, 0.04, 4.2), rot=(R(-90), 0, 0), seg=4)
    a.box("Iron", (0.14, 0.24, 0.12), (-0.42, 0.04, 4.02), bevel=0.015)
    a.cyl("GlassDark", 0.04, 0.04, (-0.42, 0.16, 4.02), rot=(R(-90), 0, 0), seg=10)
    a.box("Snow", (0.14, 0.24, 0.03), (-0.42, 0.04, 4.095), bevel=0.01, smooth=True)
    # anemometre a coupelles
    a.cyl("Iron", 0.04, 0.16, (0, 0, 4.4), seg=8)
    for k in range(3):
        th = 2 * math.pi * k / 3
        c = Vector((math.cos(th) * 0.2, math.sin(th) * 0.2, 4.52))
        beam(a, "Steel", (0, 0, 4.52), c, 0.015)
        a.uvsphere("Iron", 0.05, c, scale=(1, 1, 0.8), seg=8, rings=4)
    a.uvsphere("Red", 0.05, (0, 0, 4.6), seg=8, rings=4)

# =========================================================================================================
# #13 CAIRN ET TOUR D'OBSERVATION (+ #4 ARCHE, #5 CHAPELLE) : famille landmarks (reperes de secteur)
@asset("cairn", "P4", "landmarks", "MET_Landmark_Cairn_A", "Cairn de pierres", budget=800, origin="au sol, au centre",
       notes=["Empilement de sept pierres à facettes (1,15 m ≈ 4,1 studs), neige sur les pierres hautes : indice discret des "
              "découvertes cachées (Art Bible §14), à poser sur les crêtes et les cols."])
def cairn(a):
    a.sharp = 28
    stack = [(0.0, 0.0, 0.11, 0.72, 0.6, 0.26), (0.03, -0.02, 0.33, 0.58, 0.5, 0.22), (-0.02, 0.02, 0.52, 0.5, 0.42, 0.2),
             (0.02, 0.0, 0.69, 0.4, 0.36, 0.17), (0.0, 0.03, 0.84, 0.32, 0.3, 0.15), (0.02, 0.0, 0.97, 0.24, 0.2, 0.13),
             (0.0, 0.0, 1.07, 0.15, 0.13, 0.11)]
    for k, (x, y, z, sx, sy, sz) in enumerate(stack):
        stone(a, "Rock", (x, y, z), sx, sy, sz, 900 + k)
    for k, (x, y, z, sx, sy, sz) in enumerate(stack[3:]):
        a.cyl("Snow", sx * 0.36, 0.03, (x, y, z + sz * 0.38), seg=8, r2=sx * 0.24)
    for k in range(3):
        th = 2 * math.pi * k / 3 + 0.4
        stone(a, "Rock", (math.cos(th) * 0.55, math.sin(th) * 0.5, 0.06), 0.24, 0.2, 0.14, 950 + k, n=10)
    snow_drift(a, -0.3, 0.32, 0.45, 0.3, h=0.07)

@asset("watchtower", "P4", "landmarks", "MET_Landmark_Watchtower_A", "Tour d'observation en bois", budget=4000,
       origin="au sol, au centre de l'emprise",
       notes=["Plateforme à 4,6 m (≈ 16,4 studs), toit pyramidal enneigé à 7,9 m (≈ 28 studs) : repère visible de loin.",
              "Escalier raide côté avant (+Y Blender = −Z Roblox). Monter réellement n'est pas garanti avec la collision d'un "
              "MeshPart : si le jeu veut faire monter l'avatar, le Lead ajoute des Parts invisibles en marches (non vérifié)."])
def watchtower(a):
    b, t, P = 1.3, 1.0, 4.6
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("Concrete", (0.4, 0.4, 0.25), (sx * b, sy * b, 0.125), bevel=0.02)
            beam(a, "Timber", (sx * b, sy * b, 0.25), (sx * t, sy * t, P), 0.18)
            a.box("Timber", (0.12, 0.12, 2.0), (sx * (t - 0.06), sy * (t - 0.06), P + 1.0))
    # croix de Saint-Andre sur les quatre faces, deux etages
    for z0, z1 in ((0.4, 2.4), (2.4, 4.4)):
        f0 = b + (t - b) * (z0 - 0.25) / (P - 0.25)
        f1 = b + (t - b) * (z1 - 0.25) / (P - 0.25)
        for s in (-1, 1):
            beam(a, "WoodLight", (-f0, s * f0, z0), (f1, s * f1, z1), 0.09)
            beam(a, "WoodLight", (f0, s * f0, z0), (-f1, s * f1, z1), 0.09)
            beam(a, "WoodLight", (s * f0, -f0, z0), (s * f1, f1, z1), 0.09)
            beam(a, "WoodLight", (s * f0, f0, z0), (s * f1, -f1, z1), 0.09)
        for s in (-1, 1):
            a.box("Timber", (2 * f1 + 0.1, 0.12, 0.12), (0, s * f1, z1))
            a.box("Timber", (0.12, 2 * f1 + 0.1, 0.12), (s * f1, 0, z1))
    # plateforme et garde-corps (ouverture en haut de l'escalier, cote +Y)
    a.box("WoodLight", (2.5, 2.5, 0.12), (0, 0, P + 0.06), bevel=0.015)
    a.box("Snow", (2.3, 2.3, 0.07), (0, -0.05, P + 0.15), bevel=0.03, smooth=True)
    for z in (P + 0.55, P + 0.95):
        a.box("WoodLight", (2.4, 0.07, 0.1), (0, -1.2, z))
        for s in (-1, 1):
            a.box("WoodLight", (0.07, 2.4, 0.1), (s * 1.2, 0, z))
            a.box("WoodLight", (0.75, 0.07, 0.1), (s * 0.83, 1.2, z))   # ouverture au centre pour l'escalier
    # toit pyramidal (dessous sombre, neige dessus)
    a.cone("Roof", 1.95, 1.25, (0, 0, P + 2.0), seg=4, twist=R(45), smooth=False)
    a.cone("Snow", 1.9, 1.3, (0, 0, P + 2.06), seg=4, twist=R(45), smooth=False)
    a.cyl("Snow", 0.1, 0.12, (0, 0, P + 3.3), seg=8)
    a.box("Iron", (0.03, 0.03, 0.3), (0.5, 0.5, P + 1.85))
    a.box("Light", (0.14, 0.14, 0.2), (0.5, 0.5, P + 1.6))
    # escalier raide cote +Y
    y0, y1, w = b + 1.75, 1.25, 0.75
    n = 14
    for s in (-1, 1):
        beam(a, "Timber", (s * w / 2, y0, 0.0), (s * w / 2, y1 + 0.05, P), 0.07, 0.2)
        beam(a, "Timber", (s * w / 2, y0 - 0.05, 0.9), (s * w / 2, y1 + 0.05, P + 0.9), 0.05)
    for k in range(1, n):
        u = k / n
        a.box("WoodLight", (w - 0.04, 0.24, 0.05), (0, y0 + (y1 - y0) * u, P * u))
    snow_drift(a, 0.6, -0.4, 1.4, 1.0, h=0.2)

@asset("chapel", "P4", "landmarks", "MET_Landmark_Chapel_A", "Chapelle d'alpage à clocher", budget=6000,
       origin="au sol, au centre de la nef",
       notes=["Murs crépis blanc cassé (`Plaster`), soubassement de pierre, toit à deux pans de 42° enneigé, clocher carré à flèche "
              "d'ardoise (9,3 m ≈ 33 studs) : repère de secteur visible de loin (Art Bible §26 n° 5).",
              "Porte en arc et oculus côté avant (+Y Blender = −Z Roblox), fenêtres chaudes sur les côtés, lanterne à la porte. "
              "Intérieur non modélisé (porte pleine)."])
def chapel(a):
    W, D, H = 3.4, 4.6, 2.9
    a.box("Stone", (W + 0.1, D + 0.1, 0.55), (0, 0, 0.275), bevel=0.03)
    a.box("Plaster", (W, D, H), (0, 0, H / 2))
    a.gable_roof(W, D, H, 42, overhang=0.3, thick=0.14, snow=0.16, ridge_axis="Y", gable_key="Plaster")
    yf = D / 2
    # porte en arc, encadrement de pierre
    a.box("Stone", (1.2, 0.06, 1.9), (0, yf + 0.03, 0.95))
    a.cyl("Stone", 0.6, 0.06, (0, yf, 1.9), rot=(R(-90), 0, 0), seg=12)
    a.box("Timber", (0.9, 0.1, 1.7), (0, yf + 0.04, 0.85))
    a.cyl("Timber", 0.45, 0.1, (0, yf - 0.01, 1.7), rot=(R(-90), 0, 0), seg=12)
    a.box("Snow", (1.3, 0.3, 0.06), (0, yf + 0.16, 2.52), bevel=0.02, smooth=True)
    a.box("Timber", (1.4, 0.36, 0.06), (0, yf + 0.16, 2.47))
    a.cyl("Stone", 0.34, 0.05, (0, yf, 3.25), rot=(R(-90), 0, 0), seg=12)
    a.cyl("Glass", 0.25, 0.05, (0, yf + 0.02, 3.25), rot=(R(-90), 0, 0), seg=12)
    a.box("Iron", (0.03, 0.25, 0.03), (0.75, yf + 0.12, 2.05))
    a.box("Light", (0.13, 0.13, 0.2), (0.75, yf + 0.22, 1.9))
    # fenetres hautes et etroites (lumiere chaude) sur les deux cotes
    for s in (-1, 1):
        for y in (-1.0, 0.9):
            x = s * W / 2
            a.box("Glass", (0.06, 0.42, 0.95), (x + s * 0.02, y, 1.65))
            a.cyl("Glass", 0.21, 0.06, (x - s * 0.01, y, 2.12), rot=(0, R(90) * s, 0), seg=10)
            a.box("Stone", (0.12, 0.6, 0.08), (x + s * 0.05, y, 1.15))
            a.box("Snow", (0.12, 0.55, 0.05), (x + s * 0.06, y, 1.2), bevel=0.015, smooth=True)
    # clocher a l'arriere
    T, TH = 1.45, 6.3
    ty = -D / 2 - T / 2 + 0.05
    a.box("Stone", (T + 0.1, T + 0.1, 0.55), (0, ty, 0.275), bevel=0.03)
    a.box("Plaster", (T, T, TH), (0, ty, TH / 2))
    for s in (-1, 1):
        a.box("Stone", (0.14, 0.14, TH - 0.55), (s * (T / 2 - 0.05), ty + T / 2 - 0.05, 0.55 + (TH - 0.55) / 2))
    a.box("Stone", (T + 0.12, T + 0.12, 0.12), (0, ty, TH - 1.45))
    for f in ("+Y", "-Y", "+X", "-X"):
        if f in ("+Y", "-Y"):
            sy = 1 if f == "+Y" else -1
            a.box("GlassDark", (0.5, 0.06, 0.7), (0, ty + sy * (T / 2 + 0.01), TH - 0.85))
            a.cyl("GlassDark", 0.25, 0.06, (0, ty + sy * (T / 2 + 0.04), TH - 0.5), rot=(R(-90) * sy, 0, 0), seg=10)
        else:
            sx = 1 if f == "+X" else -1
            a.box("GlassDark", (0.06, 0.5, 0.7), (sx * (T / 2 + 0.01), ty, TH - 0.85))
            a.cyl("GlassDark", 0.25, 0.06, (sx * (T / 2 + 0.04), ty, TH - 0.5), rot=(0, R(90) * sx, 0), seg=10)
    a.cone("Iron", 0.22, 0.3, (0, ty, TH - 1.2), seg=10, rtop=0.08)
    a.box("Roof", (T + 0.3, T + 0.3, 0.1), (0, ty, TH + 0.05), bevel=0.02)
    a.cone("Roof", (T + 0.2) * 0.72, 2.5, (0, ty, TH + 0.1), seg=4, twist=R(45), smooth=False)
    a.cone("Snow", (T + 0.3) * 0.74, 0.55, (0, ty, TH + 0.12), seg=4, twist=R(45), smooth=False, rtop=(T + 0.3) * 0.5)
    a.box("Iron", (0.04, 0.04, 0.5), (0, ty, TH + 2.75))
    a.box("Iron", (0.28, 0.04, 0.04), (0, ty, TH + 2.88))
    for x, y in ((-1.3, 1.6), (1.6, -0.6), (-1.0, -3.4)):
        snow_drift(a, x, y, 1.0, 0.8, h=0.22)

@asset("welcome_arch", "P4", "landmarks", "MET_Landmark_WelcomeArch_A", "Arche d'accueil de la station", budget=4000,
       origin="au sol, au centre du passage",
       notes=["Passage libre de 6 m × 3,3 m sous les lanternes (≈ 21,4 × 11,8 studs) : visiteurs et futur chemin d'accès. Piliers de pierre, poteaux "
              "et poutre en bois sombre, petit toit enneigé, deux lanternes chaudes.",
              "Panneau central en bois avec un emblème blanc provisoire (deux sommets et un soleil, dessin original) sur les deux "
              "faces. Le logo officiel (version blanche, DEC-006) et le nom de la station viendront plus tard en Decal / "
              "SurfaceGui sur ce panneau (import d'image par le propriétaire). Aucun texte en géométrie."])
def welcome_arch(a):
    W = 6.0
    xp = W / 2 + 0.45
    for s in (-1, 1):
        x = s * xp
        a.box("Stone", (0.9, 0.9, 2.2), (x, 0, 1.1), bevel=0.05)
        a.box("Snow", (0.96, 0.96, 0.1), (x, 0, 2.24), bevel=0.04, smooth=True)
        a.box("Timber", (0.34, 0.34, 3.4), (x, 0, 2.2 + 1.7))
        beam(a, "Timber", (x, 0, 3.1), (x - s * 0.9, 0, 3.93), 0.16)
        a.box("Iron", (0.03, 0.03, 0.35), (s * 2.3, 0.0, 3.72))
        a.box("Light", (0.18, 0.18, 0.26), (s * 2.3, 0.0, 3.43))
        a.cone("Iron", 0.15, 0.1, (s * 2.3, 0.0, 3.56), seg=4, twist=R(45), smooth=False)
        snow_drift(a, x + s * 0.3, 0.55, 1.2, 0.6, h=0.25)
    a.box("Timber", (2 * xp + 0.7, 0.42, 0.42), (0, 0, 4.1), bevel=0.02)
    # panneau et embleme
    a.box("Timber", (3.6, 0.2, 1.3), (0, 0, 4.95), bevel=0.02)
    a.box("WoodDark", (3.4, 0.24, 1.1), (0, 0, 4.95))
    for sy in (-1, 1):
        y = sy * 0.125
        # meme composition vue de devant et de derriere : sommets a gauche, soleil a droite
        rz = 0 if sy > 0 else R(180)
        a.prism("White", [(-0.75, 0), (-0.22, 0.62), (0.28, 0)], 0.02, (-0.35 * sy, y, 4.55), rot=(0, 0, rz))
        a.prism("White", [(-0.1, 0), (0.33, 0.78), (0.8, 0)], 0.02, (-0.35 * sy, y, 4.55), rot=(0, 0, rz))
        a.cyl("White", 0.13, 0.02, (0.85 * sy, y - sy * 0.01, 5.15), rot=(R(-90) * sy, 0, 0), seg=12)
        a.box("White", (1.8, 0.02, 0.05), (0.15 * sy, y, 4.48))
    a.gable_roof(2 * xp + 1.0, 0.9, 5.6, 32, overhang=0.25, thick=0.12, snow=0.16, ridge_axis="X", gable_key="WoodDark")

# =========================================================================================================
# COMPLEMENTS DE PISTE (Art Bible §28)
@asset("start_gate", "P4", "signage", "MET_Sign_StartGate_A", "Portique de départ de piste", budget=1500,
       origin="au sol, au centre du passage",
       notes=["Passage libre de 5 m × 2,9 m (≈ 17,9 × 10,4 studs), comme le portique d'arrivée. Bandeau et guirlande de fanions "
              "`_Accent` : couleur de la piste **posée par le code** (un seul mesh pour les 4 couleurs), bandes blanches fixes.",
              "Face avant (+Y Blender = −Z Roblox, LookVector) tournée vers l'AMONT (les skieurs arrivent de la gare amont). "
              "Panneau de piste (symbole) à droite du portique dans le sens de la descente (Art Bible §28)."])
def start_gate(a):
    W = 5.0
    for s in (-1, 1):
        x = s * (W / 2 + 0.12)
        a.box("Concrete", (0.5, 0.5, 0.2), (x, 0, 0.1), bevel=0.02)
        a.box("Timber", (0.24, 0.24, 3.1), (x, 0, 0.2 + 1.55), bevel=0.02)
        beam(a, "Timber", (x, 0, 2.25), (x - s * 0.55, 0, 2.95), 0.12)
        a.box("White", (0.25, 0.25, 0.1), (x, 0, 1.0))
    a.box("Timber", (W + 0.9, 0.26, 0.22), (0, 0, 3.32), bevel=0.02)
    a.box("Snow", (W + 0.86, 0.24, 0.08), (0, 0, 3.46), bevel=0.03, smooth=True)
    a.box("Accent", (W + 0.4, 0.06, 0.48), (0, 0, 2.97))
    for sy in (-1, 1):
        for z in (2.78, 3.16):
            a.box("White", (W + 0.42, 0.012, 0.05), (0, sy * 0.034, z))
    # guirlande de fanions sous le bandeau
    n = 9
    for k in range(n):
        x = -W / 2 + 0.25 + k * (W - 0.5) / (n - 1)
        key = "Accent" if k % 2 == 0 else "White"
        a.prism(key, [(-0.13, 0), (0.13, 0), (0.0, -0.26)], 0.012, (x, 0, 2.72))

@asset("finish_fence", "P4", "signage", "MET_Sign_FinishFence_A", "Barrière d'aire d'arrivée, module 4 m", budget=800,
       origin="au sol, au centre du module",
       notes=["Bâche `_Accent` (couleur de la piste, posée par le code) à bande blanche, sur trois poteaux : modules bout à bout "
              "pour former l'entonnoir de l'aire d'arrivée, de part et d'autre du portique d'arrivée (Art Bible §28).",
              "Hauteur 1,1 m (≈ 3,9 studs) : se lit depuis la caméra de construction sans masquer les skieurs."])
def finish_fence(a):
    L = 4.0
    for k in range(3):
        x = -L / 2 + k * L / 2
        a.box("Iron", (0.3, 0.3, 0.04), (x, 0, 0.02))
        a.cyl("Steel", 0.03, 1.1, (x, 0, 0.04), seg=8)
        a.cone("Snow", 0.14, 0.08, (x, 0, 0.04), seg=8, rtop=0.05)
    a.box("Accent", (L, 0.02, 0.7), (0, 0.035, 0.7))
    for sy in (-1, 1):
        a.box("White", (L, 0.012, 0.08), (0, 0.035 + sy * 0.012, 0.98))
    snow_drift(a, 0.6, 0.15, 1.6, 0.3, h=0.12)
