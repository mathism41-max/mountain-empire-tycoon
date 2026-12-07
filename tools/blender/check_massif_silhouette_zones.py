# check_massif_silhouette_zones.py : sonde HORS STUDIO de la silhouette du massif dans les zones modelees du relief.
# Proprietaire : art-blender-artist. Blender 5.3 headless :
#   blender --background --factory-startup --python tools/blender/check_massif_silhouette_zones.py -- <racine> <fbx> [--sink=12]
# Utilise aussi comme module par model_massif_silhouette.py (fonction zone_check, sur les pieces relues du FBX).
#
# Pour chacune des 6 vallees, echantillonne en grille fine (repere local de la vallee, metres de jeu) :
#   replat du grand chalet (+ talus), rampe du sentier (couloir), village (terrasses, Grand-Rue), voie ferree hors village
#   et portails (parvis + crete au-dessus du tunnel) ;
# lance un rayon vertical sur le maillage (neige et roche) et compare le dessus du maillage, ABAISSE de STUDIO_SINK comme
# dans la place, a la surface calculee par le miroir du relief (tools/blender/massif_relief.py) :
#   - ecart colonnes = dessus - surface interpolee entre les 4 centres de colonnes de voxels voisins (valeurs ecrites
#     par BuildMountain ; meme reference que la garantie du maillage) : exige <= -(SINK + STUDIO_SINK) pour la neige,
#     <= -(MARGIN + STUDIO_SINK) pour la roche ;
#   - ecart formule = dessus - formule continue du relief au point (information : entre deux centres de colonnes, la
#     formule peut passer un peu sous l'interpolation, que le moteur ne voit pas) ;
#   - ecart prudent = dessus - surface la plus basse a 4 studs autour (lissage des voxels ; exige < 0, c.-a-d. jamais
#     au-dessus de la surface rendue meme si le moteur l'arrondit vers le bas d'une colonne).
import bpy, sys, os, math, json
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import massif_relief as M

STUD = 0.28
NEIGH = 4.0   # studs : rayon du voisinage pour l'ecart prudent (une colonne de voxels)


def _zones():
    """Zones locales (metres) : liste de (nom, (xmin, zmin, xmax, zmax), pas_m, filtre(x, z) -> masque ou None)."""
    SC = M.SC
    pmin, pmax = SC["PlateauMin"], SC["PlateauMax"]
    Z = [("replat", (pmin[0] - 20, pmin[1] - 20, pmax[0] + 20, pmax[1] + 20), 0.8, None)]
    half = SC["RampHalfWidth"] + SC["BermWidth"] + 12
    path = M.RAMP_PATH
    xs = [p[0] for p in path]; zs = [p[1] for p in path]

    def ramp_mask(x, z):
        best = np.full(np.shape(x), np.inf)
        for a, b in zip(path[:-1], path[1:]):
            d, _ = M._segment_np(x, z, a, b)
            best = np.minimum(best, d)
        return best <= half
    Z.append(("rampe", (min(xs) - half, min(zs) - half, max(xs) + half, max(zs) + half), 0.8, ramp_mask))
    vmin, vmax = SC["VillageMin"], SC["VillageMax"]
    Z.append(("village", (vmin[0] - 20, vmin[1] - 20, vmax[0] + 20, vmax[1] + 20), 1.6, None))
    rz = SC["RailFrom"][1]
    rx = abs(SC["RailTo"][0])
    lim = rx + SC["PortalBackLimit"]
    Z.append(("portail ouest", (-lim, rz - 25, -(rx - SC["PortalApronDepth"] - 30), rz + 25), 0.8, None))
    Z.append(("portail est", (rx - SC["PortalApronDepth"] - 30, rz - 25, lim, rz + 25), 0.8, None))
    return Z


def _bvh(objs, suffix):
    verts, polys = [], []
    for o in objs:
        if not o.name.endswith(suffix) or o.type != "MESH":
            continue
        mw = o.matrix_world
        base = len(verts)
        verts += [mw @ v.co for v in o.data.vertices]
        polys += [[base + i for i in p.vertices] for p in o.data.polygons]
    return BVHTree.FromPolygons(verts, polys) if polys else None


def _column_surface(wx, wz):
    """Surface (studs) interpolee bilineairement entre les centres de colonnes de voxels (pas RES) voisins."""
    R = M.RES
    x0, z0 = -M.TERRAIN_HALF_X + R / 2, -M.TERRAIN_HALF_Z + R / 2
    fx, fz = (wx - x0) / R, (wz - z0) / R
    ix, iz = np.floor(fx), np.floor(fz)
    tx, tz = fx - ix, fz - iz
    cx0, cz0 = x0 + ix * R, z0 + iz * R
    h00 = M.surface_studs_np(cx0, cz0); h10 = M.surface_studs_np(cx0 + R, cz0)
    h01 = M.surface_studs_np(cx0, cz0 + R); h11 = M.surface_studs_np(cx0 + R, cz0 + R)
    return (h00 * (1 - tx) + h10 * tx) * (1 - tz) + (h01 * (1 - tx) + h11 * tx) * tz


def _tops(bvh, X, Zs):
    """Dessus du maillage (studs) aux points monde (X, Z) en studs ; nan si aucun impact."""
    out = np.full(X.shape, np.nan)
    if bvh is None:
        return out
    down = Vector((0, 0, -1))
    for k in range(X.size):
        loc, nrm, idx, dist = bvh.ray_cast(Vector((X.flat[k] * STUD, -Zs.flat[k] * STUD, 3000 * STUD)), down)
        if loc is not None:
            out.flat[k] = loc.z / STUD
    return out


def zone_check(objs, studio_sink, sink_snow, sink_rock, log=print):
    """Renvoie {zone: {...}} et un resume ; objs = pieces du FBX relu (repere Blender, metres)."""
    snow, rock = _bvh(objs, "_SnowFar"), _bvh(objs, "_RockFar")
    res = {}
    for name, (x0, z0, x1, z1), step, mask in _zones():
        lx, lz = np.meshgrid(np.arange(x0, x1 + 1e-9, step), np.arange(z0, z1 + 1e-9, step))
        lx, lz = lx.ravel(), lz.ravel()
        if mask is not None:
            keep = mask(lx, lz)
            lx, lz = lx[keep], lz[keep]
        agg = dict(points=0, miss=0, snow_cols=-1e9, rock_cols=-1e9, snow_exact=-1e9, rock_exact=-1e9, prudent=-1e9,
                   worst_at=None, by_valley={})
        for valley, (ox, oz, north) in enumerate(M.VALLEY_ORIGINS, 1):
            wx = (ox - lx if north else ox + lx) * M.SCALE      # studs monde
            wz = (oz - lz if north else oz + lz) * M.SCALE
            surf = M.surface_studs_np(wx, wz)
            cols = _column_surface(wx, wz)
            low = surf.copy()
            for dx in (-NEIGH, 0.0, NEIGH):
                for dz in (-NEIGH, 0.0, NEIGH):
                    if dx or dz:
                        low = np.minimum(low, M.surface_studs_np(wx + dx, wz + dz))
            ts = _tops(snow, wx, wz) - studio_sink
            tr = _tops(rock, wx, wz) - studio_sink
            top = np.fmax(ts, tr)
            miss = int(np.isnan(ts).sum())
            es = np.nanmax(ts - surf) if np.isfinite(ts).any() else -1e9
            er = np.nanmax(tr - surf) if np.isfinite(tr).any() else -1e9
            cs = np.nanmax(ts - cols) if np.isfinite(ts).any() else -1e9
            cr = np.nanmax(tr - cols) if np.isfinite(tr).any() else -1e9
            ep_all = top - low
            ep = np.nanmax(ep_all) if np.isfinite(ep_all).any() else -1e9
            if ep > agg["prudent"]:
                k = int(np.nanargmax(ep_all))
                agg["worst_at"] = dict(valley=valley, local_m=[round(float(lx[k]), 1), round(float(lz[k]), 1)],
                                       world_studs=[round(float(wx[k]), 1), round(float(wz[k]), 1)],
                                       surface=round(float(surf[k]), 2), lowest_near=round(float(low[k]), 2),
                                       top_in_studio=round(float(top[k]), 2))
            agg["points"] += int(lx.size); agg["miss"] += miss
            agg["snow_cols"] = max(agg["snow_cols"], float(cs))
            agg["rock_cols"] = max(agg["rock_cols"], float(cr))
            agg["snow_exact"] = max(agg["snow_exact"], float(es))
            agg["rock_exact"] = max(agg["rock_exact"], float(er))
            agg["prudent"] = max(agg["prudent"], float(ep))
            agg["by_valley"][valley] = round(float(ep), 2)
        for key in ("snow_cols", "rock_cols", "snow_exact", "rock_exact", "prudent"):
            agg[key] = round(agg[key], 2)
        agg["ok"] = (agg["miss"] == 0 and agg["snow_cols"] <= -(sink_snow + studio_sink) + 0.05
                     and agg["rock_cols"] <= -(sink_rock + studio_sink) + 0.05 and agg["prudent"] < 0)
        res[name] = agg
        rock_txt = (f"{agg['rock_cols']:7.2f} / {agg['rock_exact']:7.2f}" if agg["rock_cols"] > -1e8
                    else "      (aucune)    ")
        log(f"[zones] {name:14s} : {agg['points']:6d} points (6 vallees) ; dessus - surface dans Studio (colonnes / formule) : "
            f"neige {agg['snow_cols']:7.2f} / {agg['snow_exact']:7.2f}, roche {rock_txt} ; prudent {agg['prudent']:7.2f} ; "
            f"sans maillage {agg['miss']} ; par vallee {agg['by_valley']} -> {'OK' if agg['ok'] else 'DEPASSE'}")
    return res


if __name__ == "__main__":
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    root, fbx = os.path.abspath(argv[0]), os.path.abspath(argv[1])
    sink = float(next((a.split("=")[1] for a in argv if a.startswith("--sink=")), "12"))
    bpy.ops.wm.read_factory_settings(use_empty=True)
    bpy.ops.import_scene.fbx(filepath=fbx, axis_forward="-Z", axis_up="Y")
    objs = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    print(f"[zones] {fbx} : {len(objs)} pieces, STUDIO_SINK {sink} ; relief du miroir {M.T['ReliefVersion']}", flush=True)
    r = zone_check(objs, sink, 6.0, 4.0)
    print("ZONES_REPORT " + json.dumps({k: {kk: vv for kk, vv in v.items() if kk != 'by_valley'} for k, v in r.items()}),
          flush=True)
    print(f"ZONES_DONE ok={all(v['ok'] for v in r.values())}", flush=True)
