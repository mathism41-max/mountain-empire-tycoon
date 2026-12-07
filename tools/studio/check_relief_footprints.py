"""Contrôle des emprises du relief modelé (relief-2, DEC-062) : hauteur d'origine (relief-1, carte mountain-1) contre
nouvelle hauteur, aux CENTRES DES COLONNES DE VOXELS écrites par tools/studio/BuildMountain.luau, dans les 6 vallées.
Propriétaire : lead-luau-developer. Calcul : miroir Python tools/blender/massif_relief.py (bruit de Perlin vérifié
dans Studio par l'Art ; aligné sur le bloc RELIEF par tools/studio/check_relief_sync.py). numpy requis.
Usage : py -I tools/studio/check_relief_footprints.py   (code 0 = toutes les emprises protégées tiennent)

Emprises protégées (écart <= 0,5 stud exigé) : zones Building / Slope / Lift du gabarit, emplacements du front de neige
et d'altitude (pas ceux du sommet), places fixes (Spots), Spawn, entrée et sortie des visiteurs, ligne du télésiège
d'Émile, vestiges d'Émile, sentier avant la rampe et portillon.
Formes modelées vérifiées : replat plat à 96 m, rampe (pente <= Summit.Relief.MaxGrade), village au profil des
terrasses, Grand-Rue <= 13 %, voie ferrée à -22 m. Statistiques : déblai / remblai, pentes, crête du massif, blocs de
terrain à réécrire (mode RELIEF_ONLY)."""
import math
import pathlib
import re
import sys
import time

sys.dont_write_bytecode = True
ROOT = pathlib.Path(__file__).resolve().parents[2]
sys.path.insert(0, str(ROOT / "tools/blender"))
try:
    import numpy as np
except ImportError:
    raise SystemExit("numpy requis (py -m pip install numpy)")
import massif_relief as M  # noqa: E402

TOLERANCE_STUDS = 0.5
S = M.SCALE
SC = M.SC
T = M.T
MAX_STREET_GRADE = 0.13
MAX_RAMP_GRADE = 0.2  # Config/Summit.Relief.MaxGrade

started = time.time()
failures = []


def fail(message):
    failures.append(message)
    print("ÉCHEC : " + message)


# ---- Emprises protégées (repère local de la vallée, mètres) ----
template = (ROOT / "src/shared/Config/ValleyTemplate.luau").read_text(encoding="utf-8")
heritage = (ROOT / "src/shared/Config/Heritage.luau").read_text(encoding="utf-8")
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
for m in re.finditer(r"\n\t\t\tx = (-?[\d.]+),\n\t\t\tz = (-?[\d.]+),", heritage):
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
H1 = M.world_height_sculpted_np(WX, WZ)  # mètres, relief-2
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
err = float(np.abs(H1[plateau] - SC["PlateauHeight"]).max())
print(f"2. Replat : {int(plateau.sum())} colonnes, écart à {SC['PlateauHeight']:.0f} m : {err:.4f} m")
if err > 0.01:
    fail(f"replat non plat ({err:.3f} m)")
vmin, vmax = SC["VillageMin"], SC["VillageMax"]
core = (LX >= vmin[0]) & (LX <= vmax[0]) & (LZ >= vmin[1]) & (LZ <= vmax[1])
floor = np.vectorize(M.relief_village_floor)(LZ[core])
err = float(np.abs(H1[core] - floor).max())
print(f"   Village : {int(core.sum())} colonnes, écart au profil des terrasses : {err:.4f} m")
if err > 0.01:
    fail(f"village hors profil ({err:.3f} m)")
rail, _ = M._segment_np(LX, LZ, SC["RailFrom"], SC["RailTo"])
on_rail = rail <= SC["RailHalfWidth"]
err = float(np.abs(H1[on_rail] - SC["RailHeight"]).max())
print(f"   Voie ferrée : {int(on_rail.sum())} colonnes, écart à {SC['RailHeight']:.0f} m : {err:.4f} m")
if err > 0.01:
    fail(f"voie ferrée hors niveau ({err:.3f} m)")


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


street_max = ramp_max = 0.0
for k in range(1, 7):
    h, d = along(k, [(0.0, -122.0), (0.0, -336.0)])
    street_max = max(street_max, float(np.abs(np.diff(h) / np.diff(d)).max()))
    h, d = along(k, SC["Ramp"])
    ramp_max = max(ramp_max, float(np.abs(np.diff(h) / np.diff(d)).max()))
print(f"   Grand-Rue (x = 0, z de -122 à -336 m) : pente max {100 * street_max:.2f} % (<= {100 * MAX_STREET_GRADE:.0f} %)")
print(f"   Rampe du sentier (axe) : pente max {100 * ramp_max:.2f} % (<= {100 * MAX_RAMP_GRADE:.0f} %) ; "
      f"hauteurs {', '.join(f'{h:.2f}' for h in M.RAMP_HEIGHTS)} m")
if street_max > MAX_STREET_GRADE + 1e-6:
    fail(f"Grand-Rue trop raide ({100 * street_max:.2f} %)")
if ramp_max > MAX_RAMP_GRADE + 1e-6:
    fail(f"rampe trop raide ({100 * ramp_max:.2f} %)")

# ---- 3. Statistiques ----
gx = np.zeros_like(H1); gz = np.zeros_like(H1)
gx[:, 1:-1] = (H1[:, 2:] - H1[:, :-2]) / (2 * R / S)
gz[1:-1, :] = (H1[2:, :] - H1[:-2, :]) / (2 * R / S)
slope = np.degrees(np.arctan(np.hypot(gx, gz)))
print("3. Par vallée (colonnes modifiées ; déblai / remblai en m ; pente du terrain modifié en degrés) :")
for k in range(1, 7):
    for label, part in (("sommet", LZ > 300), ("village", LZ < -100)):
        sel = changed & (VALLEY == k) & part
        if sel.any():
            cut = float(-D[sel].min() / S)
            fill = float(D[sel].max() / S)
            print(f"   V{k} {label:7s} : {int(sel.sum()):6d} col., déblai max {max(cut, 0):5.1f}, remblai max "
                  f"{max(fill, 0):4.1f}, pente max {slope[sel].max():4.1f}, p95 {np.percentile(slope[sel], 95):4.1f}, "
                  f"p50 {np.percentile(slope[sel], 50):4.1f} ; x [{LX[sel].min():.0f} ; {LX[sel].max():.0f}] z "
                  f"[{LZ[sel].min():.0f} ; {LZ[sel].max():.0f}] m")
band = (WZ > -250) & (WZ < 250)
ridge0 = np.where(band, H0, -np.inf).max(axis=0)
ridge1 = np.where(band, H1, -np.inf).max(axis=0)
drop = ridge0 - ridge1
i = int(np.argmax(drop))
print(f"   Crête du massif (max de |z| < 250 m par colonne x) : abaissée de {drop.max():.1f} m au plus (x = {xs[i] / S:.0f} m), "
      f"{drop.mean():.1f} m en moyenne ; sommet {ridge0.max():.1f} -> {ridge1.max():.1f} m")
near = M.world_sculpt_env_np(WX, WZ)[2]
late = changed & (near > SC["Reach"])
print(f"   Colonnes modifiées au-delà de Reach ({SC['Reach']:.0f} m) : {int(late.sum())} (0 attendu : aucune falaise de portée)")
if late.any():
    fail("le relief modelé agit au-delà de Reach")
CH = 32
nz, nx = H1.shape[0] // CH, H1.shape[1] // CH
blocks = 0
for bz in range(nz):
    for bx in range(nx):
        if changed[max(0, bz * CH - 1):(bz + 1) * CH + 1, max(0, bx * CH - 1):(bx + 1) * CH + 1].any():
            blocks += 1
print(f"   Blocs de terrain (128 x 128 studs) à réécrire en RELIEF_ONLY : {blocks} sur {nz * nx}")
print(f"Durée {time.time() - started:.0f} s ; {'ÉCHEC' if failures else 'OK'} ({len(failures)} problème(s))")
sys.exit(1 if failures else 0)
