# model_tunnel_portal.py : portail de tunnel en pierre de la voie ferree du village (docs/design/VILLAGE.md §2.2, §9,
# ligne MET_Village_TrackTunnel). Proprietaire : art-blender-artist.
# Usage (headless) :
#   blender --background --factory-startup --python tools/blender/model_tunnel_portal.py -- <racine> [--no-render]
# Produit :
#   assets/blender/village/tunnel_portal.blend
#   assets/models/village/tunnel_portal.fbx              MET_Village_TunnelPortal_A (une MeshPart par matiere)
#   assets/models/village/tunnel_portal_preview.png      3/4 face, texture PBR, personnage (5 studs) et gabarit du train
#   assets/models/village/tunnel_portal_front.png        face, meme echelle
#   assets/models/village/tunnel_portal_FICHE.md         fiche d'import
#   tools/blender/finish_tunnel_portal_studio.luau       finition Studio (SurfaceAppearance pierre, Parts de collision,
#                                                        attributs de la zone de terrain a creuser)
# Un seul modele sert aux DEUX portails (x = +185 m et x = -185 m du repere de la vallee) : le code le tourne.
#
# Repere (Blender, en STUDS pendant la construction, METRES a l'export, 1 stud = 0,28 m) :
#   origine = milieu du bas de l'ouverture, dans le plan de la facade (niveau du rail, -22 m de la carte) ;
#   +X Blender = +X Roblox ; facade cote +Y Blender = -Z Roblox (LookVector du Model = cote village) ;
#   le tunnel s'enfonce vers -Y Blender (+Z Roblox), les murs en aile s'ouvrent vers +Y Blender (-Z Roblox).
#   L'emprise est symetrique (Y de -24,1 a +24,1) : le pivot pose par FinishImport (centre de l'emprise, au sol)
#   tombe exactement sur l'origine ci-dessus.
import bpy, bmesh, sys, os, math, json, datetime
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
from assets_p5 import triangulate

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
DO_RENDER = "--no-render" not in argv
U = K.STUD
TODAY = datetime.date.today().isoformat()
NAME = "MET_Village_TunnelPortal_A"
BUDGET = 1200          # triangles : 2 portails + voie + murets = 3 000 (VILLAGE.md §9, MET_Village_TrackTunnel)

# --- Cotes (studs) -------------------------------------------------------------------------------------------------
HW = 9.0               # demi-largeur de l'ouverture (18 studs = 7,2 m de la carte ; train 12 studs de large)
SPRING = 13.0          # naissance de l'arc (piedroits)
CROWN = SPRING + HW    # cle de l'intrados : 22 studs
FW = 24.0              # demi-largeur de la facade
FT = 4.0               # epaisseur de la facade
TOP = 29.5             # haut du parapet (sous la couvertine)
CORN = (25.5, 26.7)    # corniche
LINE = 1.5             # epaisseur du revetement du tunnel
DEPTH = 23.0           # fond visible du tunnel (depuis la facade)
YMAX = 24.1            # emprise symetrique en Y (bout des murs en aile = fond du tunnel)
SPLAY = R(22)          # ouverture des murs en aile
WING_L = 22.0          # longueur des murs en aile (selon Y)
WING_X0 = 22.5         # axe du mur en aile contre la facade
WING_H = (25.5, 5.0)   # hauteur du mur en aile : contre la facade, au bout
WING_T = 3.0
ARC_SEG = 12
TEX = ("rustic_stone_wall_02", 1.5, ("130650596302026", "133584089845373", "82038028687924"))  # Poly Haven CC0, deja envoyees


def arc(r, a0=180.0, a1=0.0, n=ARC_SEG, cz=SPRING):
    return [(r * math.cos(R(a0 + (a1 - a0) * i / n)), cz + r * math.sin(R(a0 + (a1 - a0) * i / n))) for i in range(n + 1)]


def prism_y(a, key, profile, y0, y1):
    """Profil (x, z) extrude de y0 a y1 (Blender, studs)."""
    a.prism(key, profile, y1 - y0, (0, (y0 + y1) / 2, 0))


def wing_frame(s):
    """Axe du mur en aile du cote s (+1 droite, -1 gauche) : debut, direction, normale (vers l'exterieur)."""
    d = Vector((s * math.sin(SPLAY), math.cos(SPLAY), 0))
    p0 = Vector((s * WING_X0, 0, 0))
    n = Vector((d.y, -d.x, 0)) * s       # perpendiculaire, vers l'exterieur du cote s
    if n.x * s < 0:
        n = -n
    return p0, d, n


def build(a):
    # --- facade : mur perce de l'arc (polygone concave) ---
    prof = [(-FW, 0), (-HW, 0)] + arc(HW) + [(HW, 0), (FW, 0), (FW, TOP), (-FW, TOP)]
    prism_y(a, "Stone", prof, -FT, 0.0)
    # voussoirs (13, cle au centre, en saillie) : pierre taillee claire
    nv, gap = 13, 0.7
    for i in range(nv):
        a0 = 180.0 - i * 180.0 / nv - (gap / 2 if i else 0)
        a1 = 180.0 - (i + 1) * 180.0 / nv + (gap / 2 if i < nv - 1 else 0)
        key = i == nv // 2
        ro = HW + (3.2 if key else 2.1)
        pts = [(HW * math.cos(R(t)), SPRING + HW * math.sin(R(t))) for t in (a0, a1)]
        pts += [(ro * math.cos(R(t)), SPRING + ro * math.sin(R(t))) for t in (a1, a0)]
        if key:   # cle : faces laterales verticales (pierre trapezoidale lisible)
            pts[2] = (pts[1][0], SPRING + ro)
            pts[3] = (pts[0][0], SPRING + ro)
        prism_y(a, "Concrete", pts, -0.3, 0.75 if key else 0.45)
    # chaines d'angle des piedroits (harpage long / court)
    n_q, hq = 5, SPRING / 5
    for s in (-1, 1):
        for k in range(n_q):
            w = 3.6 if k % 2 == 0 else 2.4
            x0, x1 = s * HW, s * (HW + w)
            a.box("Concrete", (abs(x1 - x0), 0.75, hq - 0.14), ((x0 + x1) / 2, 0.075, k * hq + hq / 2))
    # soubassement entre chaines et pilastres
    for s in (-1, 1):
        a.box("Concrete", (7.2, 0.7, 1.8), (s * 16.4, 0.35, 0.9))
    # pilastres (fruit : 1,2 en bas, 0,7 en haut)
    for s in (-1, 1):
        x0, x1 = s * (FW - 4.0), s * FW
        pts = []
        for x in (x0, x1):
            pts += [(x, -0.5, 0), (x, 1.2, 0), (x, -0.5, CORN[0]), (x, 0.7, CORN[0])]
        a.hull("Stone", pts)
    # corniche (talon chanfreine) et couvertine
    pts = []
    for x in (-FW - 0.8, FW + 0.8):
        pts += [(x, -0.5, CORN[0]), (x, 0.45, CORN[0]), (x, 1.05, CORN[0] + 0.55), (x, 1.05, CORN[1]), (x, -0.5, CORN[1])]
    a.hull("Concrete", pts)
    a.box("Concrete", (2 * FW + 1.2, FT + 1.0, 0.8), (0, -FT / 2 + 0.05, TOP + 0.4))
    # neige : sur la couvertine, sur la corniche, congeres au pied
    a.box("Snow", (2 * FW + 0.4, FT + 0.6, 0.7), (0, -FT / 2 + 0.05, TOP + 0.8 + 0.3), bevel=0.3, smooth=True)
    for s in (-1, 1):
        a.box("Snow", (2 * (FW - 4.0) - 2 * (HW + 3.6) - 0.6, 0.85, 0.35), (s * ((FW - 4.0 + HW + 3.6) / 2), 0.6, CORN[1] + 0.12))
    for s in (-1, 1):
        a.ico("SnowShade", 1.0, (s * 19.5, 2.2, 0.2), scale=(4.2, 2.6, 1.7), sub=1)
    # glacons sous la corniche
    for x, h in ((-17.5, 2.2), (-14.0, 1.4), (-6.5, 1.8), (7.0, 1.2), (15.0, 2.0), (18.5, 1.5)):
        a.cone("SnowShade", 0.22, h, (x, 0.75, CORN[0] + 0.02), rot=(R(180), 0, 0), seg=5, smooth=True)
    # lanterne sur le pilier gauche (fer forge, ampoule chaude : Art Bible, village chaud la nuit)
    lx, lz = -14.2, 17.0
    a.box("Iron", (0.25, 1.6, 0.25), (lx, 0.8, lz + 1.3))
    a.box("Iron", (0.6, 0.15, 1.2), (lx, 0.1, lz + 1.0))
    a.cyl("Iron", 0.55, 0.3, (lx, 1.5, lz + 1.4), seg=6, smooth=False)
    a.cyl("Light", 0.35, 1.1, (lx, 1.5, lz + 0.25), seg=6, smooth=False)
    a.cyl("Iron", 0.45, 0.2, (lx, 1.5, lz + 0.05), seg=6, smooth=False)

    # --- revetement du tunnel (coque fermee ; seul l'interieur se voit) : pierre puis ardoise sombre vers le fond ---
    ring = [(-HW - LINE, 0)] + arc(HW + LINE) + [(HW + LINE, 0), (HW, 0)] + list(reversed(arc(HW))) + [(-HW, 0)]
    prism_y(a, "Stone", ring, -10.0, -FT + 0.01)
    prism_y(a, "Roof", ring, -DEPTH, -10.0)
    a.box("Rubber", (2 * (HW + LINE), YMAX - DEPTH, CROWN + LINE + 0.2), (0, -(DEPTH + YMAX) / 2, (CROWN + LINE + 0.2) / 2))
    a.box("Rock", (2 * HW, DEPTH - FT, 0.15), (0, -(DEPTH + FT) / 2, 0.075))

    # --- murs en aile (soutenement des talus de la tranchee), couvertine, pile d'about ---
    for s in (-1, 1):
        p0, d, n = wing_frame(s)
        L = WING_L / math.cos(SPLAY)
        p1 = p0 + d * L
        pts = []
        for p, h in ((p0, WING_H[0]), (p1, WING_H[1])):
            for o in (-WING_T / 2, WING_T / 2):
                q = p + n * o
                pts += [(q.x, q.y, 0), (q.x, q.y, h)]
        a.hull("Stone", pts)
        pts = []
        for p, h in ((p0 - d * 0.3, WING_H[0] + 0.3 * math.tan(math.atan2(WING_H[0] - WING_H[1], L))), (p1, WING_H[1])):
            for o in (-WING_T / 2 - 0.3, WING_T / 2 + 0.3):
                q = p + n * o
                pts += [(q.x, q.y, h - 0.05), (q.x, q.y, h + 0.6)]
        a.hull("Concrete", pts)
        pts = []
        for p, h in ((p0, WING_H[0] + 0.6), (p1, WING_H[1] + 0.6)):
            for o in (-WING_T / 2 - 0.1, WING_T / 2 + 0.1):
                q = p + n * o
                pts += [(q.x, q.y, h - 0.05), (q.x, q.y, h + 0.45)]
        a.hull("Snow", pts, smooth=True)
        # pile d'about (alignee sur les axes : emprise exacte en Y)
        cx, cy = p1.x, WING_L
        a.box("Stone", (3.6, 3.6, 6.5), (cx, cy, 3.25))
        a.box("Concrete", (4.2, 4.2, 0.7), (cx, cy, 6.85))
        a.box("Snow", (3.8, 3.8, 0.55), (cx, cy, 7.45), bevel=0.22, smooth=True)
    return dict(wing_end_x=[wing_frame(s)[0].x + wing_frame(s)[1].x * WING_L / math.cos(SPLAY) for s in (-1, 1)])


def to_metres(a):
    for b in a.bms.values():
        for v in b.verts:
            v.co = v.co * U
    triangulate(a)


def build_objects(a, coll):
    """Une MeshPart par matiere ; UV projection boite a l'echelle reelle (1 image = TEX[1] m) pour la pierre."""
    objs = []
    for key in sorted(a.bms):
        b = a.bms[key]
        if any(v.co.z < -1e-4 for v in b.verts):
            geom = list(b.verts) + list(b.edges) + list(b.faces)
            bmesh.ops.bisect_plane(b, geom=geom, dist=1e-5, plane_co=(0, 0, 0), plane_no=(0, 0, 1), clear_inner=True)
        bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-5)
        bmesh.ops.recalc_face_normals(b, faces=b.faces)
        b.normal_update()
        for e in b.edges:
            lf = e.link_faces
            e.smooth = len(lf) == 2 and lf[0].smooth and lf[1].smooth and lf[0].normal.angle(lf[1].normal, 0.0) < R(40)
        uv = b.loops.layers.uv.verify()
        tile = TEX[1] if key == "Stone" else 2.0
        for f in b.faces:
            ax = max(range(3), key=lambda i: abs(f.normal[i]))
            for loop in f.loops:
                c = loop.vert.co
                p = (c.y, c.z) if ax == 0 else (c.x, c.z) if ax == 1 else (c.x, c.y)
                loop[uv].uv = (p[0] / tile, p[1] / tile)
        oname = f"{a.name}_{key}"
        me = bpy.data.meshes.new(oname)
        b.to_mesh(me)
        me.materials.append(K.material(key))
        ob = bpy.data.objects.new(oname, me)
        coll.objects.link(ob)
        objs.append(ob)
    return objs


# --- Collisions (Parts invisibles posees par le script de finition), repere Roblox du pivot -------------------------
C_RB = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))   # Blender -> Roblox


def cf(c, axes=None):
    """Centre (studs Blender) -> CFrame Roblox. axes : colonnes = axes locaux X, Y, Z de la Part, en coordonnees Blender."""
    p = C_RB @ Vector(c)
    m = Matrix.Identity(3) if axes is None else C_RB @ axes
    vals = [p.x, p.y, p.z] + [m[i][j] for i in range(3) for j in range(3)]
    return ", ".join(f"{v:.4f}".rstrip("0").rstrip(".") if abs(v) > 1e-9 else "0" for v in vals)


def colliders():
    out = []
    def box(name, mn, mx):
        c = [(mn[i] + mx[i]) / 2 for i in range(3)]
        size = (mx[0] - mn[0], mx[2] - mn[2], mx[1] - mn[1])    # Roblox X, Y, Z
        out.append((name, cf(c), size))
    box("PierL", (-FW, -FT, 0), (-HW, 1.2, TOP + 0.8))
    box("PierR", (HW, -FT, 0), (FW, 1.2, TOP + 0.8))
    box("Lintel", (-HW, -FT, CROWN), (HW, 0.5, TOP + 0.8))
    box("TunnelWallL", (-HW - LINE, -DEPTH, 0), (-HW, -FT, CROWN))
    box("TunnelWallR", (HW, -DEPTH, 0), (HW + LINE, -FT, CROWN))
    box("TunnelRoof", (-HW - LINE, -DEPTH, CROWN), (HW + LINE, -FT, CROWN + LINE))
    box("TunnelEnd", (-HW - LINE, -YMAX, 0), (HW + LINE, -DEPTH, CROWN + LINE + 0.2))
    for s, tag in ((-1, "L"), (1, "R")):
        p0, d, n = wing_frame(s)
        L = WING_L / math.cos(SPLAY)
        drop = WING_H[0] - WING_H[1]
        slope = math.hypot(L, drop)
        up = Vector((0, 0, 1))
        t = (d * L - up * drop).normalized()            # le long du dessus du mur, vers le bout
        nz = t.cross(n).normalized()                    # normale du dessus
        if nz.z < 0:
            nz = -nz
        n2 = nz.cross(t).normalized()
        H = 20.0
        top_mid = (p0 + d * L / 2) + up * (WING_H[0] + WING_H[1]) / 2
        centre = top_mid - nz * (H / 2)
        rot = Matrix((n2, nz, t)).transposed()           # colonnes : X = travers, Y = normale du dessus, Z = long
        out.append((f"Wing{tag}", cf(centre, rot), (WING_T, H, slope)))
        cx = p0.x + d.x * L
        box(f"WingPier{tag}", (cx - 1.8, WING_L - 1.8, 0), (cx + 1.8, WING_L + 1.8, 7.2))
    return out


CARVE = dict(  # zone de terrain a creuser (repere Roblox du pivot, studs) : tout le volume du tunnel derriere la facade
    center=(0.0, (CROWN + LINE + 0.2) / 2, (FT + YMAX) / 2), size=(2 * (HW + LINE), CROWN + LINE + 0.2, YMAX - FT))


def write_finish(path, cols, ids):
    L = ["--!strict",
         "-- finish_tunnel_portal_studio.luau : GÉNÉRÉ par tools/blender/model_tunnel_portal.py (ne pas éditer à la main).",
         "-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.",
         "-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et",
         f"--   FinishImport {{ name = \"{NAME}\", folder = \"Village\", x = {ids['x']}, y = {ids['y']}, z = {ids['z']}, parts = {ids['parts']} }}",
         "--   (le pivot du Model est alors le milieu du bas de l'ouverture, dans le plan de la facade, LookVector = côté village),",
         "--   sélectionner le Model rangé dans ReplicatedStorage.MET_Assets.Village et coller ce fichier dans la barre de commande.",
         "-- 1. aucune MeshPart ne collisionne (l'arc concave boucherait l'ouverture), ancrage ; 2. SurfaceAppearance pierre",
         "--    (images DÉJÀ envoyées pour la location, aucun nouvel envoi) sur `_Stone` ; 3. dossier `Colliders` de Parts",
         "--    invisibles ; 4. attributs CarveCenter / CarveSize (repère du pivot, studs) : volume de terrain à creuser par le",
         "--    code avant de poser le portail (Terrain:FillBlock Air), sinon la neige du relief remplit le tunnel.",
         "-- Ne refait rien de ce qui existe déjà. Annulable (Ctrl+Z). Statut : généré, NON exécuté dans Studio à ce jour.",
         "local Selection = game:GetService(\"Selection\")",
         "local ChangeHistoryService = game:GetService(\"ChangeHistoryService\")",
         "",
         f"-- Couleur, normale (OpenGL), rugosité : {TEX[0]} (Poly Haven CC0, copies _met), 1 image = {TEX[1]} m",
         "local STONE = { " + ", ".join(f'"rbxassetid://{i}"' for i in TEX[2]) + " }",
         "type Box = { name: string, cf: CFrame, size: Vector3 }",
         "local COLLIDERS: { Box } = {"]
    for name, c, s in cols:
        L.append(f"\t{{ name = \"{name}\", cf = CFrame.new({c}), size = Vector3.new({s[0]:.3f}, {s[1]:.3f}, {s[2]:.3f}) }},")
    cc, cs = CARVE["center"], CARVE["size"]
    L += ["}",
          f"local CARVE_CENTER = Vector3.new({cc[0]:.3f}, {cc[1]:.3f}, {cc[2]:.3f})",
          f"local CARVE_SIZE = Vector3.new({cs[0]:.3f}, {cs[1]:.3f}, {cs[2]:.3f})",
          "",
          "local recording = ChangeHistoryService:TryBeginRecording(\"MET : finition du portail de tunnel\")",
          "local done = 0",
          "for _, model in Selection:Get() do",
          "\tif not model:IsA(\"Model\") then",
          "\t\tcontinue",
          "\tend",
          "\tlocal pivot = model:GetPivot()",
          "\tlocal maps = 0",
          "\tfor _, part in model:GetDescendants() do",
          "\t\tif part:IsA(\"MeshPart\") then",
          "\t\t\tpart.Anchored = true",
          "\t\t\tpart.CanCollide = false",
          "\t\t\tpart.CanTouch = false",
          "\t\t\tif string.sub(part.Name, -6) == \"_Stone\" and not part:FindFirstChildOfClass(\"SurfaceAppearance\") then",
          "\t\t\t\tlocal ok, err = pcall(function()",
          "\t\t\t\t\tlocal sa = Instance.new(\"SurfaceAppearance\")",
          "\t\t\t\t\tsa.ColorMap, sa.NormalMap, sa.RoughnessMap = STONE[1], STONE[2], STONE[3]",
          "\t\t\t\t\tsa.Parent = part",
          "\t\t\t\tend)",
          "\t\t\t\tif ok then",
          "\t\t\t\t\tmaps += 1",
          "\t\t\t\telse",
          "\t\t\t\t\twarn(`[MET] SurfaceAppearance refusée sur {part:GetFullName()} : {err}`)",
          "\t\t\t\tend",
          "\t\t\tend",
          "\t\tend",
          "\tend",
          "\tlocal folder = model:FindFirstChild(\"Colliders\")",
          "\tif not folder then",
          "\t\tfolder = Instance.new(\"Folder\")",
          "\t\tfolder.Name = \"Colliders\"",
          "\t\tfor _, b in COLLIDERS do",
          "\t\t\tlocal p = Instance.new(\"Part\")",
          "\t\t\tp.Name = b.name",
          "\t\t\tp.Anchored = true",
          "\t\t\tp.CanTouch = false",
          "\t\t\tp.Transparency = 1",
          "\t\t\tp.CastShadow = false",
          "\t\t\tp.Size = b.size",
          "\t\t\tp.CFrame = pivot * b.cf",
          "\t\t\tp.Parent = folder",
          "\t\tend",
          "\t\tfolder.Parent = model",
          "\tend",
          "\tmodel:SetAttribute(\"CarveCenter\", CARVE_CENTER)",
          "\tmodel:SetAttribute(\"CarveSize\", CARVE_SIZE)",
          "\tdone += 1",
          f"\tprint(`[MET] {{model.Name}} : {{maps}} SurfaceAppearance, {{#(folder :: Folder):GetChildren()}} Parts de collision (attendu {len(cols)})`)",
          "end",
          "if recording then",
          "\tChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)",
          "end",
          "if done == 0 then",
          "\twarn(\"[MET] Sélectionner le Model MET_Village_TunnelPortal_A (après FinishImport)\")",
          "end"]
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")


def make_pbr():
    d = os.path.join(root, "assets", "textures", "polyhaven", TEX[0])
    m = bpy.data.materials.new("M_Stone_PBR")
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")
    def img(name, color):
        im = bpy.data.images.load(os.path.join(d, f"{TEX[0]}_{name}_1k_met.png"), check_existing=True)
        if not color:
            im.colorspace_settings.name = "Non-Color"
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = im
        return node
    nt.links.new(img("diff", True).outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(img("rough", False).outputs["Color"], bsdf.inputs["Roughness"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(img("nor_gl", False).outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def ghost(name, mn, mx, hexc, coll):
    mn, mx = Vector(mn) * U, Vector(mx) * U
    v = [(x, y, z) for x in (mn.x, mx.x) for y in (mn.y, mx.y) for z in (mn.z, mx.z)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    me = bpy.data.meshes.new(name)
    me.from_pydata(v, [], f)
    m = bpy.data.materials.new("M_" + name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*K.hex_rgb(hexc), 1)
    me.materials.append(m)
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    return ob


def terrain_mock(coll):
    """Talus de neige autour du portail (rendu seulement) : colline derriere, pentes de la tranchee contre les ailes."""
    me = bpy.data.meshes.new("MockHill")
    bm = bmesh.new()
    n = 160
    span = 120.0
    grid = {}
    for i in range(n + 1):
        for j in range(n + 1):
            x = -span / 2 + span * i / n
            y = -60 + 100.0 * j / n
            # derriere la facade : colline ; devant : sol plat entre les ailes, replat au niveau du haut des ailes au-dela
            if y <= -FT:
                z = TOP + 4.0
            elif y <= 0.5:
                z = TOP + 4.0 if abs(x) > FW + 0.5 else 0.0
            else:
                wx = WING_X0 + y * math.tan(SPLAY) + WING_T / 2 + 0.3
                hw = WING_H[0] + (WING_H[1] - WING_H[0]) * min(y / WING_L, 1.0)
                z = 0.0 if abs(x) <= wx else hw - 0.4
            grid[i, j] = bm.verts.new((x * U, y * U, z * U))
    for i in range(n):
        for j in range(n):
            bm.faces.new((grid[i, j], grid[i + 1, j], grid[i + 1, j + 1], grid[i, j + 1]))
    bm.to_mesh(me)
    bm.free()
    m = bpy.data.materials.new("M_MockSnow")
    try:
        m.use_nodes = True
    except Exception:
        pass
    b = next(x for x in m.node_tree.nodes if x.type == "BSDF_PRINCIPLED")
    b.inputs["Base Color"].default_value = (*K.hex_rgb("E6EDF6"), 1)
    b.inputs["Roughness"].default_value = 0.9
    me.materials.append(m)
    ob = bpy.data.objects.new("MockHill", me)
    coll.objects.link(ob)
    return ob


def main():
    sc = K.reset_scene()
    coll = bpy.data.collections.new(NAME)
    sc.collection.children.link(coll)
    a = K.Asset(NAME)
    info = build(a)
    to_metres(a)
    objs = build_objects(a, coll)
    mn, mx = K.world_bbox(objs)
    dims = (mx - mn) / U
    tris = {o.name: K.tri_count(o) for o in objs}
    total = sum(tris.values())
    print(f"PORTAL_BUILT tris={total} dims_studs=({dims.x:.2f}, {dims.y:.2f}, {dims.z:.2f}) "
          f"min={tuple(round(c / U, 2) for c in mn)} max={tuple(round(c / U, 2) for c in mx)}", flush=True)
    ok_sym = abs(mn.y + mx.y) / U < 0.01 and abs(mn.x + mx.x) / U < 0.01 and abs(mn.z) < 1e-4
    clear_w = 2 * HW
    clear_h = CROWN
    print(f"PORTAL_CHECK emprise_symetrique={ok_sym} ouverture={clear_w:.1f}x{clear_h:.1f} studs "
          f"gabarit_train(12 x 16)={'OK' if clear_w >= 12 + 4 and SPRING + math.sqrt(HW * HW - 36) >= 16 else 'ECHEC'} "
          f"budget={'OK' if total <= BUDGET else 'DEPASSE'}", flush=True)

    blend = os.path.join(root, "assets", "blender", "village", "tunnel_portal.blend")
    mdir = os.path.join(root, "assets", "models", "village")
    os.makedirs(os.path.dirname(blend), exist_ok=True)
    os.makedirs(mdir, exist_ok=True)
    fbx = os.path.join(mdir, "tunnel_portal.fbx")
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.fbx(filepath=fbx, use_selection=True, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", object_types={"MESH"}, mesh_smooth_type="FACE",
                             use_mesh_modifiers=True, add_leaf_bones=False, bake_anim=False, path_mode="AUTO")
    cols = colliders()

    # rendus (materiau PBR de la pierre, colline factice, personnage 5 studs, gabarit du train 12 x 16)
    renders = []
    if DO_RENDER:
        pbr = make_pbr()
        for o in objs:
            if o.name.endswith("_Stone"):
                o.data.materials[0] = pbr
        extra = bpy.data.collections.new("Preview")
        sc.collection.children.link(extra)
        terrain_mock(extra)
        ghost("RefPerson_5studs", (-4.6, 3.0, 0), (-3.4, 4.0, 5.0), "C8282E", extra)
        ghost("TrainGauge_12x16", (-6, -14.0, 0.2), (6, 7.0, 16.0), "2F6FD6", extra)
        K.setup_render(sc, res=(1100, 760), samples=32)
        for tag, direction, lens in (("preview", (0.55, 1.0, 0.32), 35), ("front", (0.0, 1.0, 0.12), 40)):
            for ob in [o for o in sc.objects if o.type == "CAMERA"]:
                bpy.data.objects.remove(ob)
            cmn = Vector((-36, -6, 0)) * U
            cmx = Vector((36, 26, 32)) * U
            K.frame_camera(sc, cmn, cmx, direction=direction, lens=lens, margin=1.0, aspect=1100 / 760)
            p = os.path.join(mdir, f"tunnel_portal_{tag}.png")
            K.render_to(sc, p)
            renders.append(p)
        for o in objs:
            if o.name.endswith("_Stone"):
                o.data.materials[0] = K.material("Stone")
        bpy.data.collections.remove(extra)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=blend)

    # relecture du FBX dans une scene vide
    K.reset_scene()
    bpy.ops.import_scene.fbx(filepath=fbx, axis_forward="-Z", axis_up="Y")
    back = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    bmn, bmx = K.world_bbox(back)
    bdims = (bmx - bmn) / U
    btris = sum(K.tri_count(o) for o in back)
    names = sorted(o.name for o in back)
    print(f"FBX_REREAD parts={len(back)} tris={btris} dims_studs=({bdims.x:.2f}, {bdims.y:.2f}, {bdims.z:.2f}) names={names}",
          flush=True)
    # Size dans Studio : X, Y (hauteur), Z = Blender x, z, y
    sx, sy, sz = round(bdims.x, 2), round(bdims.z, 2), round(bdims.y, 2)
    ids = dict(x=sx, y=sy, z=sz, parts=len(back))
    write_finish(os.path.join(root, "tools", "blender", "finish_tunnel_portal_studio.luau"), cols, ids)
    with open(os.path.join(mdir, "tunnel_portal_parts.json"), "w", encoding="utf-8") as f:
        json.dump(dict(name=NAME, triangles=btris, parts={o.name: K.tri_count(o) for o in back}, size_studio=[sx, sy, sz],
                       carve=CARVE, colliders=[c[0] for c in cols], date=TODAY), f, indent=1, ensure_ascii=False)
    print(f"PORTAL_DONE ok={btris == total and btris <= BUDGET and ok_sym} size_studio=({sx}, {sy}, {sz}) "
          f"fbx_kb={os.path.getsize(fbx) // 1024} renders={len(renders)}", flush=True)


main()
