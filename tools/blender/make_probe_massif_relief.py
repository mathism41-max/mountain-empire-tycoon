"""make_probe_massif_relief.py : ecrit tools/blender/probe_massif_relief_studio.luau (sonde EN LECTURE SEULE, Studio)
a partir du miroir du relief tools/blender/massif_relief.py. Proprietaire : art-blender-artist.
Usage : py -I tools/blender/make_probe_massif_relief.py   (Python pur, numpy inutile)

Points sondes (studs monde) :
- 12 points de controle historiques (massif_relief.HEIGHT_PROBES) + 36 points repartis sur la carte (sonde relief-1) ;
- dans CHACUNE des 6 vallees, les zones modelees : replat du grand chalet, rampe du sentier, terrasses et Grand-Rue du
  village, tranchee de la voie ferree, parvis et crete au-dessus des deux portails.
Tolerance par point : 3 studs sur terrain doux ; sur pente, 3 studs + la moitie de la plus grande difference de hauteur a
4 studs autour (le moteur lisse les voxels entre deux colonnes)."""
import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
import massif_relief as M  # noqa: E402

GENERAL = list(M.HEIGHT_PROBES) + [
    (-200, 341), (1782, -196), (33, 498), (-1324, 68), (546, 1670), (-1705, -1121), (-1719, 1765), (812, -2611),
    (2025, 2649), (646, 659), (-1439, -2764), (119, -2511), (-1301, -1471), (-1974, -206), (-250, 1952), (80, 800),
    (-1, 926), (-179, -1264), (2090, 2825), (1429, 1185), (-776, -1541), (-886, -2450), (1118, -568), (1456, -647),
    (1924, 1980), (-2098, -1655), (1723, -171), (2018, -585), (-1793, 738), (1170, -1312), (-1734, -954), (1949, 1471),
    (-1604, -1446), (-1676, -2509), (1247, -1837), (249, -300),
]
SC = M.SC
RZ = SC["RailFrom"][1]
RX = abs(SC["RailTo"][0])
# Points des zones modelees, repere LOCAL de la vallee (metres de jeu) : (nom, x, z)
LOCAL = [
    ("replat centre", 0.0, 518.0),
    ("replat ouest", -70.0, 505.0),
    ("replat est", 70.0, 530.0),
    ("rampe bas", -93.0, 456.0),
    ("rampe haut", -20.0, 485.0),
    ("village terrasse -22", -60.0, -345.0),
    ("village Grand-Rue", 0.0, -280.0),
    ("village terrasse -10", 0.0, -215.0),
    ("village haut", 0.0, -140.0),
    ("tranchee ouest", -(RX - 20.0), RZ),
    ("tranchee est", RX - 20.0, RZ),
    ("parvis portail ouest", -(RX - SC["PortalApronDepth"] / 2), RZ),
    ("parvis portail est", RX - SC["PortalApronDepth"] / 2, RZ),
    ("crete portail ouest", -(RX + SC["PortalBackDepth"] / 2), RZ),
    ("crete portail est", RX + SC["PortalBackDepth"] / 2, RZ),
]
BASE_TOL = 3.0
NEAR = 4.0


def tolerance(x, z):
    h = M.surface_studs(x, z)
    spread = max(abs(M.surface_studs(x + dx, z + dz) - h) for dx in (-NEAR, 0, NEAR) for dz in (-NEAR, 0, NEAR))
    return BASE_TOL if spread <= NEAR else BASE_TOL + spread / 2


def main():
    rows = []
    for x, z in GENERAL:
        rows.append((f"carte ({x}, {z})", float(x), float(z)))
    for valley, origin in enumerate(M.VALLEY_ORIGINS, 1):
        ox, oz, north = origin
        for name, lx, lz in LOCAL:
            wx = (ox - lx if north else ox + lx) * M.SCALE
            wz = (oz - lz if north else oz + lz) * M.SCALE
            rows.append((f"V{valley} {name}", round(wx, 2), round(wz, 2)))
    data = [(n, x, z, M.surface_studs(x, z), tolerance(x, z)) for n, x, z in rows]
    noise = [(*p, M.noise(*p)) for p in M.NOISE_PROBES]
    relief = M.T["ReliefVersion"]
    L = [
        "--!strict",
        "-- probe_massif_relief_studio.luau : contrôle EN LECTURE SEULE du miroir Python du relief (tools/blender/massif_relief.py).",
        "-- GÉNÉRÉ par tools/blender/make_probe_massif_relief.py (py -I) ; ne pas éditer à la main. Propriétaire : art-blender-artist.",
        f"-- Relief attendu : {relief}. Ne modifie RIEN dans la place.",
        "-- Usage (Studio Director, MET_Sandbox, mode Édition, carte BuildMountain présente) : coller dans la barre de commande.",
        f"-- 1. vérifie l'attribut MET_Map.ReliefVersion (attendu « {relief} ») ;",
        "-- 2. compare math.noise du moteur au bruit porté en Python (écart attendu < 1e-6) ;",
        f"-- 3. lance un rayon vertical sur le Terrain en {len(data)} points (studs monde) : {len(GENERAL)} répartis sur la carte et,",
        f"--    dans chacune des 6 vallées, {len(LOCAL)} points des zones modelées (replat, rampe, village, tranchée, parvis et",
        "--    crête des portails) ; compare à la surface calculée en Python. Tolérance par point : 3 studs sur terrain doux,",
        "--    plus sur pente (lissage des voxels). Un seul écart hors tolérance : NE PAS importer massif_silhouette.fbx.",
        f"local RELIEF_VERSION = \"{relief}\"",
        "local NOISE: { { number } } = {",
    ]
    for x, y, z, v in noise:
        L.append(f"\t{{ {x}, {y}, {z}, {v:.9f} }},")
    L += ["}", "-- { nom, X, Z, Y attendu, tolérance } (studs monde)",
          "type Probe = { name: string, x: number, z: number, y: number, tolerance: number }",
          "local SURFACE: { Probe } = {"]
    for n, x, z, y, tol in data:
        xs = f"{x:g}"
        zs = f"{z:g}"
        L.append(f"\t{{ name = \"{n}\", x = {xs}, z = {zs}, y = {y:.3f}, tolerance = {tol:.1f} }},")
    L += [
        "}",
        "",
        "local map = workspace:FindFirstChild(\"MET_Map\")",
        "local mapRelief = if map then map:GetAttribute(\"ReliefVersion\") else nil",
        "print(`[MET] MET_Map.ReliefVersion = {tostring(mapRelief)} (attendu {RELIEF_VERSION})`)",
        "local worstNoise = 0",
        "for _, p in NOISE do",
        "\tworstNoise = math.max(worstNoise, math.abs(math.noise(p[1], p[2], p[3]) - p[4]))",
        "end",
        "local params = RaycastParams.new()",
        "params.FilterType = Enum.RaycastFilterType.Include",
        "params.FilterDescendantsInstances = { workspace.Terrain }",
        "local worst, worstAt, misses, outside = 0, \"\", 0, 0",
        "local zoneWorst = 0",
        "for _, p in SURFACE do",
        "\tlocal hit = workspace:Raycast(Vector3.new(p.x, 3000, p.z), Vector3.new(0, -3400, 0), params)",
        "\tif hit then",
        "\t\tlocal d = hit.Position.Y - p.y",
        "\t\tif math.abs(d) > math.abs(worst) then",
        "\t\t\tworst, worstAt = d, `{p.name} ({p.x}, {p.z})`",
        "\t\tend",
        "\t\tif string.sub(p.name, 1, 1) == \"V\" then",
        "\t\t\tzoneWorst = math.max(zoneWorst, math.abs(d))",
        "\t\tend",
        "\t\tif math.abs(d) > p.tolerance then",
        "\t\t\toutside += 1",
        "\t\t\twarn(`[MET] Écart {string.format(\"%.2f\", d)} studs (tolérance {p.tolerance}) : {p.name} ({p.x}, {p.z}), attendu {p.y}`)",
        "\t\tend",
        "\telse",
        "\t\tmisses += 1",
        "\t\twarn(`[MET] Pas de terrain sous {p.name} ({p.x}, {p.z})`)",
        "\tend",
        "end",
        "print(`[MET] Bruit : écart max {worstNoise} (attendu < 1e-6) ; surface : écart max {string.format(\"%.2f\", worst)} studs en {worstAt} ; zones modelées : écart max {string.format(\"%.2f\", zoneWorst)} studs ; hors tolérance {outside}/{#SURFACE}, rayons sans terrain {misses}`)",
        "print(if mapRelief == RELIEF_VERSION and worstNoise < 1e-6 and outside == 0 and misses == 0",
        f"\tthen \"[MET] Relief conforme ({relief}) : massif_silhouette.fbx peut être importé\"",
        "\telse \"[MET] ÉCART : ne pas importer, renvoyer cette sortie à l'Art\")",
        "",
    ]
    out = os.path.join(HERE, "probe_massif_relief_studio.luau")
    with open(out, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L))
    steep = sum(1 for d in data if d[4] > BASE_TOL)
    print(f"PROBE ok relief={relief} points={len(data)} (carte {len(GENERAL)}, zones {len(data) - len(GENERAL)}), "
          f"tolerance relevee sur pente : {steep}, max {max(d[4] for d in data):.1f} studs -> {out}")
    for d in data[len(GENERAL):len(GENERAL) + len(LOCAL)]:
        print(f"  {d[0]:28s} ({d[1]:8.1f}, {d[2]:8.1f}) y {d[3]:8.2f} tol {d[4]:.1f}")


if __name__ == "__main__":
    main()
