"""Contrôle des emprises du relief modelé (relief-3 ; DEC-062) : hauteur d'origine (relief-1, carte mountain-1) contre
nouvelle hauteur, aux CENTRES DES COLONNES DE VOXELS écrites par tools/studio/BuildMountain.luau, dans les 6 vallées.
Propriétaire : lead-luau-developer. Calcul : miroir Python tools/blender/massif_relief.py (bruit de Perlin vérifié
dans Studio par l'Art ; aligné sur le bloc RELIEF par tools/studio/check_relief_sync.py). numpy requis.
Usage : py -I tools/studio/check_relief_footprints.py   (code 0 = tout tient)
Miroir proposé (avant que l'Art ne l'applique) : variable d'environnement MET_RELIEF_MIRROR = chemin du fichier.

Emprises protégées (écart <= 0,5 stud exigé) : zones Building / Slope / Lift du gabarit, emplacements du front de neige
et d'altitude (pas ceux du sommet), places fixes (Spots), Spawn, entrée et sortie des visiteurs, ligne du télésiège
d'Émile, vestiges d'Émile, sentier avant la rampe et portillon.
Formes modelées vérifiées : replat plat à la hauteur de SA vallée, rampe (pente <= Summit.Relief.MaxGrade), équité
entre vallées (même rampe, pentes à ±1 point de la référence relief-2), village au profil des terrasses, Grand-Rue
<= 13 %, voie ferrée à -22 m, parvis plats devant les portails, crête >= 13 m au-dessus du rail sur 10 m derrière chaque
façade (tunnel_portal_FICHE.md), aucune tranchée au-delà des façades.
Tableau par vallée : hauteur, rampe, pente max des parois de déblai (limite WALL_LIMIT_DEG, objectif affiché) (colonnes en déblai entourées de déblai), déblai et
remblai max, crête du massif abaissée (encoche, par colonne de vallées), blocs RELIEF_ONLY (relief-1 et relief-2)."""
import math
import os
import pathlib
import subprocess
import sys
import time
import types

sys.dont_write_bytecode = True
ROOT = pathlib.Path(__file__).resolve().parents[2]
try:
    import numpy as np
except ImportError:
    raise SystemExit("numpy requis (py -m pip install numpy)")


def load_mirror(source: str, name: str) -> types.ModuleType:
    module = types.ModuleType(name)
    exec(compile(source, name, "exec"), module.__dict__)
    return module


MIRROR = pathlib.Path(os.environ.get("MET_RELIEF_MIRROR") or ROOT / "tools/blender/massif_relief.py")
M = load_mirror(MIRROR.read_text(encoding="utf-8"), str(MIRROR))
print(f"Miroir : {MIRROR} ({M.T['ReliefVersion']})")
if M.T["ReliefVersion"] != "relief-3" or "PlateauHeights" not in M.SC:
    raise SystemExit("miroir pas en relief-3 : appliquer la proposition du Lead (ou MET_RELIEF_MIRROR=<copie>)")

TOLERANCE_STUDS = 0.5
S = M.SCALE
SC = M.SC
T = M.T
MAX_STREET_GRADE = 0.13
MAX_RAMP_GRADE = 0.2  # Config/Summit.Relief.MaxGrade
RELIEF2_PLATEAU = 96.0  # m : replat commun de relief-2 (référence de la pente des rampes)
EQUITY_GRADE = 0.01  # ±1 point
WALL_OBJECTIVE_DEG = 50.0  # objectif du Studio Director (2026-12-08) : parois de déblai <= 50° au sommet
WALL_LIMIT_DEG = 75.0  # limite du relief-3 livré (roche naturelle du massif : 72 à 78°) ; relief-2 : 81°
PORTAL_COVER_MIN = 13.0  # m au-dessus du rail derrière la façade (portail : 12,4 m)

started = time.time()
failures = []


def fail(message):
    failures.append(message)
    print("ÉCHEC : " + message)


# ---- Emprises protégées (repère local de la vallée, mètres) ----
template = (ROOT / "src/shared/Config/ValleyTemplate.luau").read_text(encoding="utf-8")
heritage = (ROOT / "src/shared/Config/Heritage.luau").read_text(encoding="utf-8")
import re  # noqa: E402

rects = []  # (nom, xmin, zmin, xmax, zmax)
for (mn, mx), kind in zip(T["Zones"], ["Building", "Slope", "Lift_1", "Lift_2"]):
    rects.append((f"zone {kind}", mn[0], mn[1], mx[0], mx[1]))
for m in re.finditer(r'spot\("(\w+)", "\w+", (-?[\d.]+), (-?[\d.]+), (\d+), (\d+), (\d+), "(\w+)"\)', template):
    name, x, z, rot, sx, sz, place = m.group(1), float(m.group(2)), float(m.group(3)), int(m.group(4)), \
        float(m.group(5)), float(m.group(6)), m.group(7)
    if place == "Outside":
        continue  # sommet : sur le replat modelé (contrôlé plus bas)
    hx, hz = sx / S / 2, sz / S / 2
    if rot % 12 == 6:
        hx, hz = hz, hx
    rects.append((f"emplacement {name}", x - hx, z - hz, x + hx, z + hz))
disks = []  # (nom, x, z, rayon)
for m in re.finditer(r"(\w+) = table\.freeze\(\{ x = (-?[\d.]+), z = (-?[\d.]+), rot", template):
    disks.append((f"place {m.group(1)}", float(m.group(2)), float(m.group(3)), 3.0))
disks.append(("Spawn", T["Spawn"][0], T["Spawn"][1], 12.0))
for m in re.finditer(r"(VisitorEntrance|VisitorExit) = Vector2\.new\((-?[\d.]+), (-?[\d.]+)\)", template):
    disks.append((m.group(1), float(m.group(2)), float(m.group(3)), 5.0))
for m in re.finditer(r"\n\t\t\tx = (-?[\d.]+),\n\t\t\tz = (-?[\d.]+),", heritage.replace("\r\n", "\n")):
    disks.append((f"vestige ({m.group(1)} ; {m.group(2)})", float(m.group(1)), float(m.group(2)), 10.0))
segments = [  # (nom, a, b, demi-largeur)
    ("ligne du télésiège d'Émile", (-125.0, 10.0), (-125.0, 330.0), 6.0),
    ("sentier (portillon -> pied de la rampe)", (-132.0, 338.0), (-156.0, 346.0), 5.0),
    ("sentier (bord du couloir)", (-156.0, 346.0), (-156.0, 430.0), 5.0),
]
disks.append(("portillon", -132.0, 338.0, 5.0))
if len([r for r in rects if r[0].startswith("emplacement")]) < 20:
    fail("emplacements non lus dans ValleyTemplate.luau (format de spot(...) changé ?)")

# ---- Grille des colonnes (comme BuildMountain.writeChunk) ----
R = M.RES
xs = np.arange(-M.TERRAIN_HALF_X + R / 2, M.TERRAIN_HALF_X, R)
zs = np.arange(-M.TERRAIN_HALF_Z + R / 2, M.TERRAIN_HALF_Z, R)
XX, ZZ = np.meshgrid(xs, zs)  # [iz, ix], studs monde
WX, WZ = XX / S, ZZ / S
H0 = M.world_height_np(WX, WZ)  # mètres, relief-1
H1 = M.world_height_sculpted_np(WX, WZ)  # mètres, relief-3
D = (H1 - H0) * S  # studs
changed = np.abs(D) > 1e-3
print(f"Grille : {XX.shape[1]} x {XX.shape[0]} colonnes ({time.time() - started:.0f} s) ; colonnes modifiées : "
      f"{int(changed.sum())} ({100 * changed.mean():.1f} %)")

# repère local de la vallée la plus proche (comme nearestValleyLocal)
north = WZ >= 0
cols = np.array(M.COLUMN_X, dtype=np.float64)
best = np.argmin(np.abs(XX[..., None] - cols), axis=-1)
LX = WX - cols[best] / S
LZ = WZ - np.where(north, M.ROW_Z, -M.ROW_Z) / S
LX, LZ = np.where(north, -LX, LX), np.where(north, -LZ, LZ)
VALLEY = best + 1 + np.where(north, 3, 0)

# ---- 1. Emprises protégées ----
worst = 0.0
for name, x0, z0, x1, z1 in rects:
    sel = (LX >= x0) & (LX <= x1) & (LZ >= z0) & (LZ <= z1)
    if sel.any():
        err = float(np.abs(D[sel]).max())
        worst = max(worst, err)
        if err > TOLERANCE_STUDS:
            fail(f"{name} : écart {err:.2f} studs")
for name, x, z, radius in disks:
    sel = np.hypot(LX - x, LZ - z) <= radius
    if sel.any():
        err = float(np.abs(D[sel]).max())
        worst = max(worst, err)
        if err > TOLERANCE_STUDS:
            fail(f"{name} : écart {err:.2f} studs")
for name, a, b, half in segments:
    dist, _ = M._segment_np(LX, LZ, a, b)
    sel = dist <= half
    err = float(np.abs(D[sel]).max())
    worst = max(worst, err)
    if err > TOLERANCE_STUDS:
        fail(f"{name} : écart {err:.2f} studs")
print(f"1. Emprises protégées : {len(rects)} rectangles, {len(disks)} disques, {len(segments)} couloirs x 6 vallées ; "
      f"écart max {worst:.4f} studs (tolérance {TOLERANCE_STUDS})")
inside = changed & (LX >= T["BoundsMin"][0]) & (LX <= T["BoundsMax"][0]) & (LZ >= T["BoundsMin"][1]) & (LZ <= T["BoundsMax"][1])
if inside.any():
    print(f"   colonnes modifiées DANS le gabarit (crêtes près du village et du pied de la rampe, hors zones) : "
          f"{int(inside.sum())}, écart max {float(np.abs(D[inside]).max()):.2f} studs, z local "
          f"[{LZ[inside].min():.0f} ; {LZ[inside].max():.0f}] m")

# ---- 2. Formes modelées ----
plateau = (LX >= SC["PlateauMin"][0]) & (LX <= SC["PlateauMax"][0]) & (LZ >= SC["PlateauMin"][1]) & (LZ <= SC["PlateauMax"][1])
heights = np.array(SC["PlateauHeights"])
err = float(np.abs(H1[plateau] - heights[VALLEY[plateau] - 1]).max())
print(f"2. Replats : {int(plateau.sum())} colonnes, écart à la hauteur de leur vallée : {err:.4f} m")
if err > 0.01:
    fail(f"replat non plat ({err:.3f} m)")
vmin, vmax = SC["VillageMin"], SC["VillageMax"]
core = (LX >= vmin[0]) & (LX <= vmax[0]) & (LZ >= vmin[1]) & (LZ <= vmax[1])
floor = np.vectorize(M.relief_village_floor)(LZ[core])
err = float(np.abs(H1[core] - floor).max())
print(f"   Village : {int(core.sum())} colonnes, écart au profil des terrasses : {err:.4f} m")
if err > 0.01:
    fail(f"village hors profil ({err:.3f} m)")

# Voie ferrée et portails (repère du rail : u le long de RailFrom -> RailTo, lateral = distance à l'axe).
rf, rt = SC["RailFrom"], SC["RailTo"]
_, U = M._segment_np(LX, LZ, rf, rt)
rail_length = math.dist(rf, rt)
ax_, az_ = (rt[0] - rf[0]) / rail_length, (rt[1] - rf[1]) / rail_length
LAT = np.abs((LX - rf[0]) * az_ - (LZ - rf[1]) * ax_)
between = (U >= 0) & (U <= 1)
INWARD = np.minimum(U, 1 - U) * rail_length  # distance au plan de façade le plus proche, vers l'intérieur
BEHIND = np.where(U < 0, -U, U - 1) * rail_length  # derrière une façade (> 0)
RAIL_H = SC["RailHeight"]
on_rail = between & (LAT <= SC["RailHalfWidth"])
err = float(np.abs(H1[on_rail] - RAIL_H).max())
print(f"   Voie ferrée : {int(on_rail.sum())} colonnes, écart à {RAIL_H:.0f} m : {err:.4f} m")
if err > 0.01:
    fail(f"voie ferrée hors niveau ({err:.3f} m)")
depth, near_half, far_half = SC["PortalApronDepth"], SC["PortalApronHalf"], SC["PortalApronHalfFront"]
apron = between & (INWARD <= depth) & (LAT <= near_half + (far_half - near_half) * INWARD / depth)
err = float(np.abs(H1[apron] - RAIL_H).max())
print(f"   Parvis des portails (trapèze {near_half} -> {far_half} m sur {depth} m) : {int(apron.sum())} colonnes, "
      f"écart au rail {err:.4f} m")
if err > 0.01:
    fail(f"parvis non plat ({err:.3f} m)")
cover = (U < 0) | (U > 1)
cover &= (BEHIND > 0) & (BEHIND <= 10.0) & (LAT <= SC["PortalBackHalf"])
cover &= np.abs(LZ - rf[1]) < 50
low = float((H1[cover] - RAIL_H).min())
print(f"   Derrière les façades (0 à 10 m, ±{SC['PortalBackHalf']} m) : {int(cover.sum())} colonnes, terrain au moins "
      f"{low:.1f} m au-dessus du rail (>= {PORTAL_COVER_MIN} m)")
if low < PORTAL_COVER_MIN:
    fail(f"crête derrière un portail trop basse ({low:.1f} m au-dessus du rail)")
# Aucune tranchée au-delà des façades : la voie seule n'y pose aucun déblai (points de 0,1 à 40 m derrière chaque
# façade, jusqu'à 60 m de l'axe ; le talus du village, lui, est inchangé depuis relief-2).
trench_beyond = 0
for end, outward in ((rf, -1.0), (rt, 1.0)):
    for behind in np.arange(0.1, 40.0, 0.7):
        for lateral in np.arange(-60.0, 60.0, 0.9):
            env = [math.inf, -math.inf, math.inf, False, -math.inf, 0]
            M.relief_rail_into(env, end[0] + outward * behind, end[1] + lateral, 1.0)
            trench_beyond += env[0] != math.inf
print(f"   Au-delà des façades (0,1 à 40 m derrière, ±60 m) : points où la voie creuse : {trench_beyond} (0 attendu)")
if trench_beyond:
    fail("la tranchée de la voie dépasse le plan d'une façade")
# Marche au plan de la façade hors de la façade (à |lateral| de PortalBackHalf à 40 m) : info.
edge_in = between & (INWARD <= R / S) & (LAT > SC["PortalBackHalf"]) & (LAT <= 40)
edge_out = ((U < 0) | (U > 1)) & (BEHIND <= R / S) & (LAT > SC["PortalBackHalf"]) & (LAT <= 40)
step = 0.0
if edge_in.any() and edge_out.any():
    step = float(H1[edge_out].max() - H1[edge_in].min())
print(f"   Marche au plan de la façade hors de sa largeur (±{SC['PortalBackHalf']} à ±40 m) : {step:.1f} m au plus "
      f"(info : murs en aile et pose des portails avec le village)")


def along(k, points, step=0.5):
    """Hauteurs (m) du relief modelé le long d'une polyligne (mètres, repère de la vallée k), et longueurs à plat."""
    ox, oz, is_north = M.VALLEY_ORIGINS[k - 1]
    px, pz, dist = [], [], []
    walked = 0.0
    for (ax, az), (bx, bz) in zip(points[:-1], points[1:]):
        length = math.dist((ax, az), (bx, bz))
        n = max(1, int(length / step))
        for i in range(n):
            t = i / n
            px.append(ax + (bx - ax) * t)
            pz.append(az + (bz - az) * t)
            dist.append(walked + length * t)
        walked += length
    px.append(points[-1][0]); pz.append(points[-1][1]); dist.append(walked)
    px, pz = np.array(px), np.array(pz)
    wx, wz = (ox - px, oz - pz) if is_north else (ox + px, oz + pz)
    return M.world_height_sculpted_np(wx, wz), np.array(dist)


street_max = 0.0
ramp_rows = []
for k in range(1, 7):
    h, d = along(k, [(0.0, -122.0), (0.0, -336.0)])
    street_max = max(street_max, float(np.abs(np.diff(h) / np.diff(d)).max()))
    path, ramp_heights = M.RAMP_PATH, M.RAMP_HEIGHTS_BY_VALLEY[k - 1]
    h, d = along(k, SC["Ramp"])
    steepest = float(np.abs(np.diff(h) / np.diff(d)).max())
    run = sum(math.dist(a, b) for a, b in zip(path[:-2], path[1:-1]))  # jusqu'au bord du replat
    grade = (ramp_heights[-1] - ramp_heights[0]) / run
    ramp_rows.append((k, run, grade, steepest))
print(f"   Grand-Rue (x = 0, z de -122 à -336 m) : pente max {100 * street_max:.2f} % (<= {100 * MAX_STREET_GRADE:.0f} %)")
if street_max > MAX_STREET_GRADE + 1e-6:
    fail(f"Grand-Rue trop raide ({100 * street_max:.2f} %)")
runs = [row[1] for row in ramp_rows]
grades = [row[2] for row in ramp_rows]
REFERENCE_GRADE = (RELIEF2_PLATEAU - M.RAMP_HEIGHTS_BY_VALLEY[0][0]) / runs[0]
print(f"   Équité des rampes : longueur {min(runs):.2f} à {max(runs):.2f} m, pente {100 * min(grades):.2f} à "
      f"{100 * max(grades):.2f} % (référence relief-2 {100 * REFERENCE_GRADE:.2f} % ± {100 * EQUITY_GRADE:.0f} point)")
if max(runs) - min(runs) > 1e-6:
    fail("rampes de longueurs différentes")
if any(abs(g - REFERENCE_GRADE) > EQUITY_GRADE + 1e-9 for g in grades):
    fail("pente d'une rampe hors de la fenêtre d'équité")
for k, run, grade, steepest in ramp_rows:
    if steepest > MAX_RAMP_GRADE + 1e-6:
        fail(f"V{k} : rampe trop raide ({100 * steepest:.2f} %)")

# ---- 3. Tableau par vallée ----
gx = np.zeros_like(H1); gz = np.zeros_like(H1)
gx[:, 1:-1] = (H1[:, 2:] - H1[:, :-2]) / (2 * R / S)
gz[1:-1, :] = (H1[2:, :] - H1[:-2, :]) / (2 * R / S)
slope = np.degrees(np.arctan(np.hypot(gx, gz)))
cutm = -D / S  # déblai (m), > 0
# Paroi de déblai : colonne en déblai (> 1 m) dont les 8 voisines sont aussi en déblai (> 0,1 m) : exclut la lèvre où
# le talus rejoint le terrain naturel (la pente y est celle du massif, pas du déblai).
deep = cutm > 1.0
ring = cutm > 0.1
wall = deep.copy()
for dz in (-1, 0, 1):
    for dx in (-1, 0, 1):
        wall &= np.roll(np.roll(ring, dz, axis=0), dx, axis=1)
band = (WZ > -250) & (WZ < 250)
ridge0 = np.where(band, H0, -np.inf).max(axis=0)
ridge1 = np.where(band, H1, -np.inf).max(axis=0)
drop = ridge0 - ridge1
print("3. Par vallée (sommet = z local > 300 m) :")
print("   Vallée | replat (m) | rampe (m) | pente rampe | pente max axe | parois de déblai max / p99 | déblai max | "
      "remblai max | encoche d'arête (colonne)")
worst_wall = 0.0
for k, run, grade, steepest in ramp_rows:
    sel = changed & (VALLEY == k) & (LZ > 300)
    walls = sel & wall
    wall_max = float(slope[walls].max()) if walls.any() else 0.0
    wall_p99 = float(np.percentile(slope[walls], 99)) if walls.any() else 0.0
    worst_wall = max(worst_wall, wall_max)
    ox = M.VALLEY_ORIGINS[k - 1][0]
    notch = float(drop[np.abs(xs / S - ox) <= 200].max())
    print(f"   V{k}     | {SC['PlateauHeights'][k - 1]:10.1f} | {run:9.2f} | {100 * grade:10.2f} % | "
          f"{100 * steepest:11.2f} % | {wall_max:15.1f}° / {wall_p99:4.1f}° | {max(float(cutm[sel].max()), 0):8.1f} m | "
          f"{max(float(-cutm[sel].min()), 0):9.1f} m | {notch:6.1f} m")
plane = (between & (INWARD <= 2 * R / S)) | (~between & (BEHIND <= 2 * R / S))
for k in range(1, 7):
    sel = changed & (VALLEY == k) & (LZ < -100)
    if sel.any():
        walls = sel & wall & ~plane
        print(f"   V{k} village : déblai max {max(float(cutm[sel].max()), 0):5.1f} m, remblai max "
              f"{max(float(-cutm[sel].min()), 0):4.1f} m, parois de déblai max "
              f"{float(slope[walls].max()) if walls.any() else 0:4.1f}° (hors plan des façades des portails)")
reached = "atteint" if worst_wall <= WALL_OBJECTIVE_DEG + 1 else "NON atteint, voir le rapport"
print(f"   Parois de déblai du sommet : {worst_wall:.1f}° au plus (limite du relief-3 {WALL_LIMIT_DEG:.0f}° ; objectif "
      f"{WALL_OBJECTIVE_DEG:.0f}° : {reached})")
if worst_wall > WALL_LIMIT_DEG:
    fail(f"paroi de déblai à {worst_wall:.1f}° au sommet")
i = int(np.argmax(drop))
print(f"   Crête du massif (max de |z| < 250 m par colonne x) : abaissée de {drop.max():.1f} m au plus (x = {xs[i] / S:.0f} m), "
      f"{drop.mean():.1f} m en moyenne ; sommet {ridge0.max():.1f} -> {ridge1.max():.1f} m")
near = M.world_sculpt_env_np(WX, WZ)[2]
late = changed & (near > SC["Reach"])
print(f"   Colonnes modifiées au-delà de Reach ({SC['Reach']:.0f} m) : {int(late.sum())} (0 attendu : aucune falaise de portée)")
if late.any():
    fail("le relief modelé agit au-delà de Reach")


# ---- 4. Blocs RELIEF_ONLY ----
def block_count(mask):
    CH = 32
    nz, nx = mask.shape[0] // CH, mask.shape[1] // CH
    count = 0
    for bz in range(nz):
        for bx in range(nx):
            if mask[max(0, bz * CH - 1):(bz + 1) * CH + 1, max(0, bx * CH - 1):(bx + 1) * CH + 1].any():
                count += 1
    return count, nz * nx


blocks, total = block_count(changed)
print(f"4. Blocs de terrain (128 x 128 studs) à réécrire en RELIEF_ONLY : depuis relief-1 {blocks} sur {total}", end="")
try:
    old = subprocess.run(["git", "show", "dd46f14:tools/blender/massif_relief.py"], cwd=ROOT, capture_output=True,
                         check=True).stdout.decode("utf-8")
    M2 = load_mirror(old, "massif_relief_relief2")
    H2 = M2.world_height_sculpted_np(WX, WZ)
    blocks2, _ = block_count(np.abs(H1 - H2) * S > 1e-3)
    print(f" ; depuis relief-2 {blocks2}")
    # BuildMountain.PREVIOUS_SCULPTS["relief-2"] (valeurs qui diffèrent de TEMPLATE.Sculpt) appliqué au miroir relief-3
    # doit redonner exactement relief-2 (sinon RELIEF_ONLY oublierait des blocs).
    tool = (ROOT / "tools/studio/BuildMountain.luau").read_text(encoding="utf-8").replace("\r\n", "\n")
    previous = tool[tool.index("-- >>> PREVIOUS relief-2"):tool.index("-- <<< PREVIOUS relief-2")]
    M3 = load_mirror(MIRROR.read_text(encoding="utf-8"), "massif_relief_previous")
    for key, value in re.findall(r"^\t\t(\w+) = (.+?),?$", previous, re.MULTILINE):
        text = re.search(r'"([^"]*)"', value)
        if text:
            M3.SC[key] = text.group(1)
            continue
        numbers = [float(n) for n in re.findall(r"-?\d+(?:\.\d+)?", value)]
        current = M3.SC[key]
        if isinstance(current, list) and current and isinstance(current[0], tuple):
            M3.SC[key] = [tuple(numbers[i:i + 2]) for i in range(0, len(numbers), 2)]
        elif isinstance(current, list):
            M3.SC[key] = numbers
        else:
            M3.SC[key] = numbers[0]
    M3.RAMP_HEIGHTS_BY_VALLEY = [M3.relief_ramp_path(h)[1] for h in M3.SC["PlateauHeights"]]
    err = float(np.abs(M3.world_height_sculpted_np(WX, WZ) - H2).max())
    print(f"   PREVIOUS_SCULPTS relief-2 de BuildMountain contre le miroir relief-2 (dd46f14) : écart max {err:.2e} m")
    if err > 1e-6:
        fail(f"BuildMountain.PREVIOUS_SCULPTS relief-2 ne redonne pas relief-2 ({err:.3f} m)")
except (OSError, subprocess.CalledProcessError) as error:
    print(f" ; depuis relief-2 : non calculé ({error})")
print(f"Durée {time.time() - started:.0f} s ; {'ÉCHEC' if failures else 'OK'} ({len(failures)} problème(s))")
sys.exit(1 if failures else 0)
