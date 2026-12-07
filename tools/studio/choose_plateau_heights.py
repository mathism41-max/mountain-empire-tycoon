"""Choix de la hauteur du replat du grand chalet PAR VALLÉE (relief-3) : dans la fenêtre d'équité (même rampe, même
longueur, pente à ±1 point de celle de relief-2), la hauteur qui réduit le plus le volume de déblai + remblai du sommet
de chaque vallée (z local > 300 m), avec les talus de TEMPLATE.Sculpt. Propriétaire : lead-luau-developer.
Calcul : miroir Python tools/blender/massif_relief.py (MET_RELIEF_MIRROR = autre chemin), grille de 8 studs.
Usage : py -I tools/studio/choose_plateau_heights.py   (affiche le tableau et la ligne PlateauHeights à recopier)"""
import math
import os
import pathlib
import sys
import types

sys.dont_write_bytecode = True
ROOT = pathlib.Path(__file__).resolve().parents[2]
import numpy as np  # noqa: E402

MIRROR = pathlib.Path(os.environ.get("MET_RELIEF_MIRROR") or ROOT / "tools/blender/massif_relief.py")
M = types.ModuleType("massif_relief")
exec(compile(MIRROR.read_text(encoding="utf-8"), str(MIRROR), "exec"), M.__dict__)
if "PlateauHeights" not in M.SC:
    raise SystemExit("miroir pas en relief-3")

RELIEF2_PLATEAU = 96.0
EQUITY_GRADE = 0.01
STEP = 0.1  # m
S, R = M.SCALE, 2 * M.RES
xs = np.arange(-M.TERRAIN_HALF_X + R / 2, M.TERRAIN_HALF_X, R)
zs = np.arange(-330 * S + R / 2, 330 * S, R)
XX, ZZ = np.meshgrid(xs, zs)
WX, WZ = XX / S, ZZ / S
H0 = M.world_height_np(WX, WZ)
LX, LZ = M._nearest_local_np(WX, WZ)
cols = np.array(M.COLUMN_X, dtype=np.float64)
VALLEY = np.argmin(np.abs(XX[..., None] - cols), axis=-1) + 1 + np.where(WZ >= 0, 3, 0)
cell = (R / S) ** 2  # m² par colonne

path = M.RAMP_PATH
run = sum(math.dist(a, b) for a, b in zip(path[:-2], path[1:-1]))  # jusqu'au bord du replat
h0 = M.RAMP_HEIGHTS_BY_VALLEY[0][0]
reference = (RELIEF2_PLATEAU - h0) / run
low = h0 + (reference - EQUITY_GRADE) * run
high = h0 + (reference + EQUITY_GRADE) * run
candidates = [round(h, 1) for h in np.arange(math.ceil(low * 10) / 10, high + 1e-9, STEP)]
print(f"Rampe : départ {h0:.2f} m, {run:.2f} m jusqu'au replat ; pente de référence {100 * reference:.2f} % ; fenêtre "
      f"{low:.2f} à {high:.2f} m ({len(candidates)} hauteurs, pas {STEP} m)")
saved = list(M.SC["PlateauHeights"])
costs = {k: [] for k in range(1, 7)}
for h in candidates:
    M.SC["PlateauHeights"] = [h] * 6
    M.RAMP_HEIGHTS_BY_VALLEY = [M.relief_ramp_path(v)[1] for v in M.SC["PlateauHeights"]]
    H1 = M.world_height_sculpted_np(WX, WZ)
    D = H1 - H0
    for k in range(1, 7):
        sel = (VALLEY == k) & (LZ > 300)
        cut = float(-D[sel][D[sel] < 0].sum() * cell)
        fill = float(D[sel][D[sel] > 0].sum() * cell)
        costs[k].append((cut + fill, cut, fill, h))
M.SC["PlateauHeights"] = saved
chosen = []
print("Vallée | hauteur choisie | pente | déblai (m³) | remblai (m³) | à la hauteur la plus basse de la fenêtre")
for k in range(1, 7):
    best = min(costs[k])
    first = costs[k][0]
    chosen.append(best[3])
    print(f"V{k}     | {best[3]:6.1f} m        | {100 * (best[3] - h0) / run:5.2f} % | {best[1]:11.0f} | {best[2]:12.0f} | "
          f"{first[0]:.0f} m³ à {first[3]:.1f} m")
print("PlateauHeights = { " + ", ".join(f"{h:g}" for h in chosen) + " },")
current = [float(h) for h in saved]
print(f"Valeurs actuelles du miroir : {current} ({'identiques' if current == chosen else 'DIFFÉRENTES'})")
sys.exit(0 if current == chosen else 1)
