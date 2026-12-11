# village_kit.py : outils communs des modeles du village (docs/design/VILLAGE.md §9, DEC-062), Blender 5.3 headless.
# Proprietaire : art-blender-artist. Utilise par tools/blender/model_village_*.py.
#
# Conventions (Art Bible §20-§23, reprises du grand chalet et du portail de tunnel) :
#  - construction en STUDS, export en METRES (1 stud = 0,28 m), origine au sol au centre de l'emprise ;
#  - +X Blender = +X Roblox ; facade cote +Y Blender = -Z Roblox (LookVector) ; +Z Blender = +Y Roblox ;
#  - une MeshPart par matiere (cle de met_kit.PALETTE) ; pieces nommees par groupe : <Modele>_<Groupe>_<Cle> ;
#  - textures PBR deja envoyees (Poly Haven CC0) sur _WoodDark, _WoodLight, _Stone : UV a l'echelle reelle, dans le fil ;
#  - aucune MeshPart ne collisionne : collisions = Parts simples posees par le script de finition genere ;
#  - reperes pour le code (Smoke_*, Sign, Lights_*, ...) = Attachments poses par le script de finition, sur une Part
#    invisible `Markers` au pivot du Model (repere Roblox du pivot, studs) ;
#  - aucun texte modelise : l'enseigne est un panneau vierge <Modele>_Sign_WoodLight (SurfaceGui pose par le jeu).
import bpy, bmesh, os, math, json, datetime
from mathutils import Vector, Matrix, Euler

import met_kit as K
from met_kit import R
from assets_p5 import triangulate

U = K.STUD
TODAY = datetime.date.today().isoformat()

# Cle ajoutee pour le village (aussi dans met_kit.PALETTE) : peinture creme des voitures du petit train.
# Cles du village absentes de la copie Studio d'ApplyPalette : couleur et matiere posees par le script de finition (EXTRA).
# Cream est aussi dans met_kit.PALETTE (lot VL1) ; les autres sont ajoutees ici a l'execution seulement.
VILLAGE_KEYS = {
    "Cream": ("E6DCC3", "SmoothPlastic", 0.45, 0.0, True, "peinture creme des voitures du petit train"),
    "Ice": ("B4D7EC", "Ice", 0.12, 0.0, True, "glace : fontaine gelee, patinoire, bar de glace"),
    "Rope": ("9C8560", "Fabric", 0.95, 0.0, False, "corde de chanvre : echelle de corde, palan (cabane dans les arbres, V1-0)"),
    "PaintBlue": ("2F6FD6", "Wood", 0.75, 0.0, True, "bois peint bleu des moniteurs : club des moniteurs (ecole niv. 2, V1-6)"),
    "Water": ("3E8DAE", "Glass", 0.05, 0.0, False, "eau chaude : bassin du spa et bains nordiques (hotel niv. 2, V1-6)"),
}
for _k, _v in VILLAGE_KEYS.items():
    K.PALETTE.setdefault(_k, _v)

# Textures PBR deja envoyees (copies _met Poly Haven CC0, IDs de rental_l1_v2_FICHE.md) : taille reelle d'une image (m)
TEX = {
    "WoodDark": ("wood_plank_wall", 2.33, ("117065670730789", "112264497717864", "74853260293236")),
    "WoodLight": ("rough_wood", 1.0, ("74725062607424", "137362725913208", "76947827820908")),
    "Stone": ("rustic_stone_wall_02", 1.5, ("130650596302026", "133584089845373", "82038028687924")),
}
# 2026-12-09 : images DEJA envoyees posees en `TextureID` par la finition (cle -> (asset id, commentaire)), couleur blanche
# pour ne pas teinter l'image. Vide par defaut (les autres lots ne changent pas) ; un lot l'enregistre avant run_pipeline.
TEXTURE_IDS = {}
GRAIN_U = {"WoodDark"}   # planches de wood_plank_wall le long de U ; fil de rough_wood le long de V
WARM = "FFB65C"
SLEEP_GLASS = ("2B3A4F", "Glass")   # vitres eteintes (etat endormi), = cle GlassDark


# =========================================================================================================
class VAsset(K.Asset):
    """Asset du kit + fil du bois par face (calques gx, gy, gz) pour orienter les UV des textures PBR."""

    def bm(self, key):
        k = key if not self.group else f"{self.group}_{key}"
        new = k not in self.bms
        b = super().bm(key)
        if new:
            for n in ("gx", "gy", "gz"):
                b.faces.layers.float.new(n)
        return b

    def tag(self, key, verts, g):
        b = self.bm(key)
        lx, ly, lz = (b.faces.layers.float[n] for n in ("gx", "gy", "gz"))
        for f in {f for v in verts if v.is_valid for f in v.link_faces}:
            if f[lx] == 0.0 and f[ly] == 0.0 and f[lz] == 0.0:
                f[lx], f[ly], f[lz] = g.x, g.y, g.z

    def box(self, key, size, loc, rot=(0, 0, 0), bevel=0.0, smooth=False, grain=None):
        verts = super().box(key, size, loc, rot, bevel, smooth)
        if grain is None:
            i = max(range(3), key=lambda k: size[k])
            ax = [0.0, 0.0, 0.0]
            ax[i] = 1.0
            grain = Euler(rot, "XYZ").to_matrix() @ Vector(ax)
        self.tag(key, verts, Vector(grain))
        return verts

    def bx(self, key, mn, mx, **kw):
        """Boite par coins (studs)."""
        mn, mx = Vector(mn), Vector(mx)
        return self.box(key, tuple(mx - mn), tuple((mn + mx) / 2), **kw)

    def beam(self, key, p0, p1, w, h, bevel=0.0, smooth=False):
        """Poutre de section w (lateral) x h de p0 a p1, fil le long de la poutre."""
        p0, p1 = Vector(p0), Vector(p1)
        d = p1 - p0
        L = d.length
        d.normalize()
        ref = Vector((0, 0, 1)) if abs(d.z) < 0.95 else Vector((1, 0, 0))
        side = d.cross(ref).normalized()
        up = side.cross(d)
        rot = Matrix((side, d, up)).transposed().to_euler("XYZ")
        return self.box(key, (w, L, h), tuple((p0 + p1) / 2), rot=tuple(rot), bevel=bevel, smooth=smooth, grain=d)

    def prism_x(self, key, profile, x0, x1):
        """Profil (y, z) extrude de x0 a x1."""
        b = self.bm(key)
        a0 = [b.verts.new(Vector((x0, y, z))) for y, z in profile]
        a1 = [b.verts.new(Vector((x1, y, z))) for y, z in profile]
        n = len(profile)
        b.faces.new(a0)
        b.faces.new(list(reversed(a1)))
        for i in range(n):
            j = (i + 1) % n
            b.faces.new((a0[i], a1[i], a1[j], a0[j]))
        return a0 + a1

    def prism_y(self, key, profile, y0, y1):
        """Profil (x, z) extrude de y0 a y1."""
        b = self.bm(key)
        a0 = [b.verts.new(Vector((x, y0, z))) for x, z in profile]
        a1 = [b.verts.new(Vector((x, y1, z))) for x, z in profile]
        n = len(profile)
        b.faces.new(a0)
        b.faces.new(list(reversed(a1)))
        for i in range(n):
            j = (i + 1) % n
            b.faces.new((a0[i], a1[i], a1[j], a0[j]))
        return a0 + a1


def lantern(a, base, s=1.0, light_group=None, light_key="Light"):
    """Lanterne de fer forge, base = centre du dessous ; hauteur 1,55 * s studs. Renvoie le centre de l'ampoule."""
    x, y, z = base
    a.box("Iron", (0.72 * s, 0.72 * s, 0.12 * s), (x, y, z + 0.06 * s))
    g = a.group
    if light_group:
        a.group = light_group
    a.box(light_key, (0.46 * s, 0.46 * s, 0.72 * s), (x, y, z + 0.5 * s))
    a.group = g
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("Iron", (0.08 * s, 0.08 * s, 0.84 * s), (x + sx * 0.28 * s, y + sy * 0.28 * s, z + 0.5 * s))
    a.cone("Iron", 0.54 * s, 0.42 * s, (x, y, z + 0.92 * s), seg=4, twist=R(45), smooth=False)
    a.box("Iron", (0.1 * s, 0.1 * s, 0.24 * s), (x, y, z + 1.42 * s))
    return (x, y, z + 0.5 * s)


def sign_board(a, c, w, h, t=0.25, snow=True, face="+Y"):
    """Panneau de bois VIERGE (aucun texte) : piece <Modele>_Sign_WoodLight, face avant vers +Y Blender (-Z Roblox).
    Cadre Timber, chapeau de neige. Renvoie le centre de la face avant (studs Blender)."""
    x, y, z = c
    g = a.group
    a.group = "Sign"
    a.box("WoodLight", (w, t, h), (x, y, z), bevel=0.04, grain=(1, 0, 0))
    a.group = g
    for sx in (-1, 1):
        a.box("Timber", (0.16, t + 0.1, h + 0.16), (x + sx * (w / 2 + 0.08), y, z))
    for sz in (-1, 1):
        a.box("Timber", (w + 0.32, t + 0.1, 0.16), (x, y, z + sz * (h / 2 + 0.08)))
    if snow:
        a.box("Snow", (w + 0.24, t + 0.24, 0.16), (x, y, z + h / 2 + 0.24), bevel=0.06, smooth=True)
    return (x, y + t / 2, z)


def icicles(a, x0, x1, y, z, n, hmax=1.2, seed=0):
    """Glacons sous un debord, de x0 a x1 (le long de X)."""
    for i in range(n):
        t = (i + 0.5) / n
        h = hmax * (0.45 + 0.55 * abs(math.sin(7.3 * i + seed)))
        a.cone("SnowShade", 0.13, h, (x0 + (x1 - x0) * t, y, z), rot=(R(180), 0, 0), seg=5, smooth=True)


def icicles_y(a, y0, y1, x, z, n, hmax=1.2, seed=0):
    for i in range(n):
        t = (i + 0.5) / n
        h = hmax * (0.45 + 0.55 * abs(math.sin(5.1 * i + seed)))
        a.cone("SnowShade", 0.13, h, (x, y0 + (y1 - y0) * t, z), rot=(R(180), 0, 0), seg=5, smooth=True)


def drift(a, c, size, key="SnowShade", sub=2):
    """Congere arrondie (demi-ellipsoide pose au sol)."""
    a.ico(key, 1.0, c, scale=size, sub=sub)


def anchor(a, box_min, box_max):
    """Repere `_Anchor` : 2 micro-tetraedres aux coins de la boite commune (studs Blender)."""
    s = 0.08
    for (x, y, z), d in ((tuple(box_min), 1.0), (tuple(box_max), -1.0)):
        v = [(x, y, z), (x + d * s, y, z), (x, y + d * s, z), (x, y, z + d * s)]
        a.faces("Anchor", v, [(0, 2, 1), (0, 1, 3), (0, 3, 2), (1, 2, 3)])


# =========================================================================================================
def to_metres(a):
    for b in a.bms.values():
        for v in b.verts:
            v.co = v.co * U
    triangulate(a)


def build_objects(a, coll):
    """Une MeshPart par (groupe, cle) ; UV a l'echelle reelle dans le fil du bois pour les cles texturees."""
    objs = []
    # 2026-12-11 (chalet dans l'arbre) : a.clip_z (studs, <= 0) = niveau de coupe ; defaut 0 (rien sous le sol). Les
    # racines du chalet dans l'arbre descendent volontairement a -2 studs (pose sur une pente).
    cz = getattr(a, "clip_z", 0.0) * U
    for key in sorted(a.bms):
        b = a.bms[key]
        if any(v.co.z < cz - 1e-4 for v in b.verts):
            geom = list(b.verts) + list(b.edges) + list(b.faces)
            bmesh.ops.bisect_plane(b, geom=geom, dist=1e-5, plane_co=(0, 0, cz), plane_no=(0, 0, 1), clear_inner=True)
        bmesh.ops.remove_doubles(b, verts=b.verts, dist=1e-5)
        if key not in a.keep_normals:
            bmesh.ops.recalc_face_normals(b, faces=b.faces)
        b.normal_update()
        for e in b.edges:
            lf = e.link_faces
            e.smooth = len(lf) == 2 and lf[0].smooth and lf[1].smooth and lf[0].normal.angle(lf[1].normal, 0.0) < R(40)
        uv = b.loops.layers.uv.verify()
        base = key.rsplit("_", 1)[-1]
        tile = TEX[base][1] if base in TEX else 2.0
        lx, ly, lz = (b.faces.layers.float[n] for n in ("gx", "gy", "gz"))
        for f in b.faces:
            n = f.normal
            t = None
            g = Vector((f[lx], f[ly], f[lz]))
            if base in ("WoodDark", "WoodLight") and g.length > 0.5:
                t = g - n * n.dot(g)
                t = t.normalized() if t.length > 0.35 else None
            if t is None:
                ax = max(range(3), key=lambda i: abs(n[i]))
                for loop in f.loops:
                    c = loop.vert.co
                    p = (c.y, c.z) if ax == 0 else (c.x, c.z) if ax == 1 else (c.x, c.y)
                    loop[uv].uv = (p[0] / tile, p[1] / tile)
            else:
                bt = n.cross(t)
                for loop in f.loops:
                    c = loop.vert.co
                    s, r = c.dot(t) / tile, c.dot(bt) / tile
                    loop[uv].uv = (s, r) if base in GRAIN_U else (r, s)
        oname = f"{a.name}_{key}"
        me = bpy.data.meshes.new(oname)
        b.to_mesh(me)
        me.materials.append(K.material(base))
        ob = bpy.data.objects.new(oname, me)
        coll.objects.link(ob)
        objs.append(ob)
    return objs


def make(name, builder, coll_parent, *args):
    """Construit un modele (builder(a, *args) -> infos) dans sa collection. Renvoie (objs, info, tris)."""
    coll = bpy.data.collections.new(name)
    coll_parent.children.link(coll)
    a = VAsset(name)
    info = builder(a, *args) or {}
    to_metres(a)
    objs = build_objects(a, coll)
    return dict(name=name, objs=objs, info=info, coll=coll,
                tris=sum(K.tri_count(o) for o in objs), parts={o.name: K.tri_count(o) for o in objs})


def bbox_studs(objs, skip_anchor=False):
    use = [o for o in objs if not (skip_anchor and o.name.endswith("_Anchor"))]
    mn, mx = K.world_bbox(use)
    return mn / U, mx / U


def export_fbx(objs, path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.ops.object.select_all(action="DESELECT")
    for o in objs:
        o.select_set(True)
    bpy.context.view_layer.objects.active = objs[0]
    bpy.ops.export_scene.fbx(filepath=path, use_selection=True, apply_unit_scale=True, apply_scale_options="FBX_SCALE_UNITS",
                             axis_forward="-Z", axis_up="Y", object_types={"MESH"}, mesh_smooth_type="FACE",
                             use_mesh_modifiers=True, add_leaf_bones=False, bake_anim=False, path_mode="AUTO")


def reread(path, clip_z=0.0):
    """Relit un FBX dans une scene vide : triangles, pieces, taille Studio (X, Y, Z en studs).
    clip_z (studs, <= 0) : profondeur voulue sous le sol (racines du chalet dans l'arbre) ; « sous le sol » = plus bas."""
    K.reset_scene()
    bpy.ops.import_scene.fbx(filepath=path, axis_forward="-Z", axis_up="Y")
    back = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    mn, mx = K.world_bbox(back)
    d = (mx - mn) / U
    return dict(parts={o.name: K.tri_count(o) for o in back}, triangles=sum(K.tri_count(o) for o in back),
                size_studio=[round(d.x, 2), round(d.z, 2), round(d.y, 2)],
                min_studs=[round(c / U, 3) for c in mn], max_studs=[round(c / U, 3) for c in mx],
                below_ground=mn.z < clip_z * U - 1e-4, clip_z=clip_z)


# --- repere Roblox -------------------------------------------------------------------------------------------------
C_RB = Matrix(((1, 0, 0), (0, 0, 1), (0, -1, 0)))   # Blender -> Roblox


def rb(p):
    """Point Blender (studs) -> Vector3 Roblox (repere du pivot)."""
    q = C_RB @ Vector(p)
    return (q.x, q.y, q.z)


def rb_cf(c, rot3=None):
    p = C_RB @ Vector(c)
    m = Matrix.Identity(3) if rot3 is None else C_RB @ rot3 @ C_RB.transposed()
    vals = [p.x, p.y, p.z] + [m[i][j] for i in range(3) for j in range(3)]
    return ", ".join(num(v) for v in vals)


def num(v, n=4):
    return f"{v:.{n}f}".rstrip("0").rstrip(".") if abs(v) > 1e-9 else "0"


def fr(x, n=2):
    return f"{x:.{n}f}".replace(".", ",")


def frv(p, n=2):
    return "(" + " ; ".join(fr(c, n) for c in p) + ")"


class Cols(list):
    """Parts de collision (studs Blender). rotz : rotation autour de Z Blender (= Y Roblox) ; rotx : autour de X ;
    roty : autour de Y Blender (= -Z Roblox), ajoute pour les talus lateraux (lot V1-0).
    truss=True : TrussPart (grimpable par l'avatar ; tailles multiples de 2 studs), echelle de la cabane (lot V1-0)."""
    def add(self, name, mn, mx, rotz=0.0, rotx=0.0, roty=0.0, truss=False):
        # coins remis dans l'ordre (2026-12-09) : un coin « min » plus grand que le « max » donnait une taille negative
        # (Jetty, Rail_JL, Rail_JR du chalet du lac, -1,15 stud)
        mn, mx = Vector(mn), Vector(mx)
        mn, mx = Vector([min(p, q) for p, q in zip(mn, mx)]), Vector([max(p, q) for p, q in zip(mn, mx)])
        self.append(dict(name=name, c=(mn + mx) / 2, size=mx - mn, rotz=rotz, rotx=rotx, roty=roty, truss=truss))

    def add_c(self, name, c, size, rotz=0.0, rotx=0.0, roty=0.0, truss=False):
        self.append(dict(name=name, c=Vector(c), size=Vector(size), rotz=rotz, rotx=rotx, roty=roty, truss=truss))

    def luau(self):
        out = []
        for b in self:
            rot = (Matrix.Rotation(b["rotz"], 3, "Z") @ Matrix.Rotation(b["rotx"], 3, "X")
                   @ Matrix.Rotation(b.get("roty", 0.0), 3, "Y"))
            s = b["size"]
            out.append((b["name"], rb_cf(b["c"], rot), (s.x, s.z, s.y), b.get("truss", False)))
        return out


# =========================================================================================================
# Script de finition Studio (genere)
def write_finish(path, title, models, script_name):
    """models : liste de dict(name, folder, size(x,y,z), parts, cols(Cols), markers{nom: (pos Blender, regard Blender|None)},
    attrs{nom: valeur luau}, hidden_groups[...], sleep_glass(bool), extra_colors{cle: (hex, matiere)}, notes[str])."""
    L = ["--!strict",
         f"-- {os.path.basename(path)} : GÉNÉRÉ par tools/blender/{script_name} (ne pas éditer à la main).",
         "-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.",
         f"-- {title}",
         "-- Usage (Studio Director, MET_Sandbox, mode Édition) : après l'envoi Open Cloud, insert_asset et FinishImport :"]
    for m in models:
        x, y, z = m["size"]
        go = f", groundOffset = {num(m['ground_offset'], 2)}" if m.get("ground_offset") is not None else ""
        L.append(f"--   FinishImport {{ name = \"{m['name']}\", folder = \"{m['folder']}\", x = {num(x, 2)}, y = {num(y, 2)}, "
                 f"z = {num(z, 2)}, parts = {m['parts']}{go} }}")
    L += ["-- puis sélectionner le ou les Models rangés dans ReplicatedStorage.MET_Assets et coller ce fichier dans la barre",
          "-- de commande. Pour chaque Model : 1. aucune MeshPart ne collisionne (collisions = Parts simples), ancrage ;",
          "-- 2. repère `_Anchor` invisible ; 3. SurfaceAppearance (images DÉJÀ envoyées, aucun nouvel envoi) sur `_WoodDark`,",
          "-- `_WoodLight`, `_Stone` ; 4. couleurs hors palette (table EXTRA) ; 5. dossier `Colliders` ; 6. Part invisible `Markers`",
          "-- au pivot avec les Attachments nommés pour le code ; 7. état par défaut (groupes cachés, vitres éteintes), attributs.",
          "-- Ne refait rien de ce qui existe déjà. Annulable (Ctrl+Z). Statut : généré, NON exécuté dans Studio à ce jour.",
          "local Selection = game:GetService(\"Selection\")",
          "local ChangeHistoryService = game:GetService(\"ChangeHistoryService\")",
          "",
          "-- Couleur, normale (OpenGL), rugosité : copies _met Poly Haven CC0 (IDs de rental_l1_v2_FICHE.md)",
          "local MAPS: { [string]: { string } } = {"]
    for k, (tex, tile, ids) in TEX.items():
        L.append(f"\t{k} = {{ \"rbxassetid://{ids[0]}\", \"rbxassetid://{ids[1]}\", \"rbxassetid://{ids[2]}\" }}, -- {tex}, 1 image = {tile} m")
    L += ["}",
          "-- Clés absentes de la copie Studio d'ApplyPalette (ajoutées à met_kit.PALETTE pour le village)",
          "local EXTRA: { [string]: { color: string, material: Enum.Material } } = {",
          ] + [f"\t{k} = {{ color = \"{v[0]}\", material = Enum.Material.{v[1]} }}," for k, v in VILLAGE_KEYS.items()] + [
          "}"]
    if TEXTURE_IDS:
        L += ["-- Images DÉJÀ envoyées, posées en TextureID (couleur blanche pour ne pas teinter l'image)",
              "local TEXIDS: { [string]: string } = {"]
        L += [f"\t{k} = \"rbxassetid://{v[0]}\", -- {v[1]}" for k, v in TEXTURE_IDS.items()]
        L += ["}"]
    L += ["",
          "type Box = { name: string, cf: CFrame, size: Vector3, truss: boolean? }",
          "type Spec = { colliders: { Box }, markers: { [string]: CFrame }, hosts: { [string]: { [string]: CFrame } },",
          "\thidden: { string }, sleepGlass: boolean,",
          "\tattrs: { [string]: any }, transp: { [string]: number } }",
          "local SPECS: { [string]: Spec } = {"]
    for m in models:
        L.append(f"\t{m['name']} = {{")
        L.append("\t\tcolliders = {")
        for name, c, s, truss in m["cols"].luau():
            tr = ", truss = true" if truss else ""
            L.append(f"\t\t\t{{ name = \"{name}\", cf = CFrame.new({c}), size = Vector3.new({s[0]:.3f}, {s[1]:.3f}, {s[2]:.3f}){tr} }},")
        L.append("\t\t},")
        sep = m.get("sep_hosts", {})

        def host_of(nm):
            return next((h for pre, h in sep.items() if nm.startswith(pre)), None)

        def cf_line(nm, p, look, ind):
            q = rb(p)
            if look is None:
                return f"{ind}{nm} = CFrame.new({num(q[0])}, {num(q[1])}, {num(q[2])}),"
            d = rb(look)
            return (f"{ind}{nm} = CFrame.lookAt(Vector3.new({num(q[0])}, {num(q[1])}, {num(q[2])}), "
                    f"Vector3.new({num(q[0] + d[0])}, {num(q[1] + d[1])}, {num(q[2] + d[2])})),")
        L.append("\t\tmarkers = {")
        for nm, (p, look) in m["markers"].items():
            if host_of(nm) is None:
                L.append(cf_line(nm, p, look, "\t\t\t"))
        L.append("\t\t},")
        # 2026-12-09 : reperes d'un groupe separe et desactivable (Glint, braises) : Part invisible a part, que le code
        # peut ignorer ou detruire sans toucher aux reperes de `Markers`
        L.append("\t\thosts = {")
        for h in dict.fromkeys(sep.values()):
            L.append(f"\t\t\t{h} = {{")
            for nm, (p, look) in m["markers"].items():
                if host_of(nm) == h:
                    L.append(cf_line(nm, p, look, "\t\t\t\t"))
            L.append("\t\t\t},")
        L.append("\t\t},")
        L.append("\t\thidden = { " + ", ".join(f"\"{g}\"" for g in m.get("hidden_groups", [])) + " },")
        L.append(f"\t\tsleepGlass = {'true' if m.get('sleep_glass') else 'false'},")
        L.append("\t\ttransp = { " + ", ".join(f"{k} = {v}" for k, v in m.get("transp", {}).items()) + " },")
        L.append("\t\tattrs = {")
        for k, v in m.get("attrs", {}).items():
            L.append(f"\t\t\t{k} = {v},")
        L.append("\t\t},")
        L.append("\t},")
    L += ["}",
          "",
          f"local recording = ChangeHistoryService:TryBeginRecording(\"MET : finition {title}\")",
          "local done = 0",
          "for _, root in Selection:Get() do",
          "\tlocal spec = SPECS[root.Name]",
          "\tif not (root:IsA(\"Model\") and spec) then",
          "\t\twarn(`[MET] Ignoré (modèle non concerné) : {root:GetFullName()}`)",
          "\t\tcontinue",
          "\tend",
          "\tlocal model = root :: Model",
          "\tlocal pivot = model:GetPivot()",
          "\tlocal maps, hiddenCount, glassCount = 0, 0, 0",
          "\tfor _, part in model:GetDescendants() do",
          "\t\tif part:IsA(\"MeshPart\") then",
          "\t\t\tlocal key = string.match(part.Name, \"_(%a+)$\") or \"\"",
          "\t\t\tpart.Anchored = true",
          "\t\t\tpart.CanCollide = false",
          "\t\t\tpart.CanTouch = false",
          "\t\t\tpart.CanQuery = false",
          "\t\t\tif key == \"Anchor\" then",
          "\t\t\t\tpart.Transparency = 1",
          "\t\t\t\tpart.CastShadow = false",
          "\t\t\telseif key == \"Glass\" or key == \"Light\" then",
          "\t\t\t\tpart.CastShadow = false",
          "\t\t\tend",
          "\t\t\tlocal extra = EXTRA[key]",
          "\t\t\tif extra then",
          "\t\t\t\tpart.Color = Color3.fromHex(extra.color)",
          "\t\t\t\tpart.Material = extra.material",
          "\t\t\tend",
          "\t\t\tlocal tr = spec.transp[key]",
          "\t\t\tif tr then",
          "\t\t\t\tpart.Transparency = tr",
          "\t\t\t\tpart.CastShadow = false",
          "\t\t\tend",
          ] + ([
          "\t\t\tlocal tex = TEXIDS[key]",
          "\t\t\tif tex then",
          "\t\t\t\tpart.TextureID = tex",
          "\t\t\t\tpart.Color = Color3.new(1, 1, 1)",
          "\t\t\tend",
          ] if TEXTURE_IDS else []) + [
          "\t\t\tlocal ids = MAPS[key]",
          "\t\t\tif ids and not part:FindFirstChildOfClass(\"SurfaceAppearance\") then",
          "\t\t\t\tlocal ok, err = pcall(function()",
          "\t\t\t\t\tlocal sa = Instance.new(\"SurfaceAppearance\")",
          "\t\t\t\t\tsa.ColorMap = ids[1]",
          "\t\t\t\t\tsa.NormalMap = ids[2]",
          "\t\t\t\t\tsa.RoughnessMap = ids[3]",
          "\t\t\t\t\tsa.Parent = part",
          "\t\t\t\tend)",
          "\t\t\t\tif ok then",
          "\t\t\t\t\tmaps += 1",
          "\t\t\t\telse",
          "\t\t\t\t\twarn(`[MET] SurfaceAppearance refusée sur {part:GetFullName()} : {err}`)",
          "\t\t\t\tend",
          "\t\t\tend",
          "\t\t\t-- état par défaut : groupes cachés (volets ouverts, etc.), vitres éteintes (lueur #FFB65C rangée en attribut)",
          "\t\t\tfor _, g in spec.hidden do",
          "\t\t\t\tif string.find(part.Name, \"_\" .. g .. \"_\", 1, true) then",
          "\t\t\t\t\tpart.Transparency = 1",
          "\t\t\t\t\tpart.CastShadow = false",
          "\t\t\t\t\thiddenCount += 1",
          "\t\t\t\tend",
          "\t\t\tend",
          "\t\t\tif spec.sleepGlass and key == \"Glass\" then",
          "\t\t\t\tpart:SetAttribute(\"GlowColor\", Color3.fromHex(\"" + WARM + "\"))",
          "\t\t\t\tpart.Color = Color3.fromHex(\"" + SLEEP_GLASS[0] + "\")",
          "\t\t\t\tpart.Material = Enum.Material." + SLEEP_GLASS[1],
          "\t\t\t\tglassCount += 1",
          "\t\t\tend",
          "\t\tend",
          "\tend",
          "\tif not model:FindFirstChild(\"Colliders\") then",
          "\t\tlocal folder = Instance.new(\"Folder\")",
          "\t\tfolder.Name = \"Colliders\"",
          "\t\tfor _, b in spec.colliders do",
          "\t\t\tlocal p: BasePart = if b.truss then Instance.new(\"TrussPart\") else Instance.new(\"Part\")",
          "\t\t\tp.Name = b.name",
          "\t\t\tp.Anchored = true",
          "\t\t\tp.CanCollide = true",
          "\t\t\tp.CanQuery = true",
          "\t\t\tp.CanTouch = false",
          "\t\t\tp.CastShadow = false",
          "\t\t\tp.Transparency = 1",
          "\t\t\tp.Size = b.size",
          "\t\t\tp.CFrame = pivot * b.cf",
          "\t\t\tp.Parent = folder",
          "\t\tend",
          "\t\tfolder.Parent = model",
          "\tend",
          "\tif not model:FindFirstChild(\"Markers\") then",
          "\t\tlocal host = Instance.new(\"Part\")",
          "\t\thost.Name = \"Markers\"",
          "\t\thost.Anchored = true",
          "\t\thost.CanCollide = false",
          "\t\thost.CanQuery = false",
          "\t\thost.CanTouch = false",
          "\t\thost.CastShadow = false",
          "\t\thost.Transparency = 1",
          "\t\thost.Size = Vector3.new(0.2, 0.2, 0.2)",
          "\t\thost.CFrame = pivot",
          "\t\tfor nm, cf in spec.markers do",
          "\t\t\tlocal att = Instance.new(\"Attachment\")",
          "\t\t\tatt.Name = nm",
          "\t\t\tatt.CFrame = cf",
          "\t\t\tatt.Parent = host",
          "\t\tend",
          "\t\thost.Parent = model",
          "\tend",
          "\tfor hostName, marks in spec.hosts do",
          "\t\tif model:FindFirstChild(hostName) then",
          "\t\t\tcontinue",
          "\t\tend",
          "\t\tlocal host = Instance.new(\"Part\")",
          "\t\thost.Name = hostName",
          "\t\thost.Anchored = true",
          "\t\thost.CanCollide = false",
          "\t\thost.CanQuery = false",
          "\t\thost.CanTouch = false",
          "\t\thost.CastShadow = false",
          "\t\thost.Transparency = 1",
          "\t\thost.Size = Vector3.new(0.2, 0.2, 0.2)",
          "\t\thost.CFrame = pivot",
          "\t\tfor nm, cf in marks do",
          "\t\t\tlocal att = Instance.new(\"Attachment\")",
          "\t\t\tatt.Name = nm",
          "\t\t\tatt.CFrame = cf",
          "\t\t\tatt.Parent = host",
          "\t\tend",
          "\t\thost.Parent = model",
          "\tend",
          "\tfor k, v in spec.attrs do",
          "\t\tmodel:SetAttribute(k, v)",
          "\tend",
          "\tdone += 1",
          "\tlocal nMarkers = 0",
          "\tfor _ in spec.markers do",
          "\t\tnMarkers += 1",
          "\tend",
          "\tprint(`[MET] {model.Name} : {maps} SurfaceAppearance, {#spec.colliders} Parts de collision, {nMarkers} repères, "
          "{hiddenCount} pièces cachées, {glassCount} vitres éteintes`)",
          "end",
          "if recording then",
          "\tChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)",
          "end",
          f"print(`[MET] {title} : {{done}} modèle(s) finis`)"]
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")


# =========================================================================================================
# Rendus de controle
def make_pbr(root, key):
    tex, tile, _ = TEX[key]
    d = os.path.join(root, "assets", "textures", "polyhaven", tex)
    m = bpy.data.materials.new(f"M_{key}_PBR")
    try:
        m.use_nodes = True
    except Exception:
        pass
    nt = m.node_tree
    bsdf = next(n for n in nt.nodes if n.type == "BSDF_PRINCIPLED")

    def img(name, color):
        im = bpy.data.images.load(os.path.join(d, f"{tex}_{name}_1k_met.png"), check_existing=True)
        if not color:
            try:
                im.colorspace_settings.name = "Non-Color"
            except Exception:
                pass
        node = nt.nodes.new("ShaderNodeTexImage")
        node.image = im
        return node
    nt.links.new(img("diff", True).outputs["Color"], bsdf.inputs["Base Color"])
    nt.links.new(img("rough", False).outputs["Color"], bsdf.inputs["Roughness"])
    nm = nt.nodes.new("ShaderNodeNormalMap")
    nt.links.new(img("nor_gl", False).outputs["Color"], nm.inputs["Color"])
    nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
    return m


def simple_mat(name, hexc, rough=0.9, emit=0.0, alpha=1.0):
    m = bpy.data.materials.new(name)
    try:
        m.use_nodes = True
    except Exception:
        pass
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    col = (*K.hex_rgb(hexc), 1.0)
    b.inputs["Base Color"].default_value = col
    b.inputs["Roughness"].default_value = rough
    if emit:
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = emit
    if alpha < 1.0:
        b.inputs["Alpha"].default_value = alpha
        try:
            m.surface_render_method = "BLENDED"
        except Exception:
            pass
    return m


def apply_preview_materials(root, objs):
    """Materiaux de rendu : PBR sur les cles texturees, Cream, vitres eteintes pour les pieces marquees."""
    pbr = {k: make_pbr(root, k) for k in TEX}
    cream = simple_mat("M_Cream_preview", "E6DCC3", 0.45)
    for o in objs:
        k = o.name.rsplit("_", 1)[-1]
        if k in pbr:
            o.data.materials[0] = pbr[k]
        elif k == "Cream":
            o.data.materials[0] = cream


def ghost_box(coll, name, mn, mx, mat):
    mn, mx = Vector(mn) * U, Vector(mx) * U
    v = [(x, y, z) for x in (mn.x, mx.x) for y in (mn.y, mx.y) for z in (mn.z, mx.z)]
    f = [(0, 1, 3, 2), (4, 6, 7, 5), (0, 4, 5, 1), (2, 3, 7, 6), (0, 2, 6, 4), (1, 5, 7, 3)]
    me = bpy.data.meshes.new(name)
    me.from_pydata(v, [], f)
    me.materials.append(mat)
    ob = bpy.data.objects.new(name, me)
    coll.objects.link(ob)
    return ob


def person(coll, x, y, mat=None):
    """Silhouette de reference 5 studs (avatar Roblox), rendu seulement."""
    mat = mat or simple_mat("M_RefPerson", "C8282E", 0.6)
    parts = [ghost_box(coll, "RefPerson_legs", (x - 0.5, y - 0.25, 0), (x + 0.5, y + 0.25, 2.0), mat),
             ghost_box(coll, "RefPerson_body", (x - 1.0, y - 0.25, 2.0), (x + 1.0, y + 0.25, 4.0), mat),
             ghost_box(coll, "RefPerson_head", (x - 0.5, y - 0.5, 4.0), (x + 0.5, y + 0.5, 5.0), mat)]
    return parts


def render_views(root, sc, frame_mn, frame_mx, views, out_prefix, res=(1100, 760), samples=32, ground=200.0, ground_z=0.0,
                 zoom=1.0):
    """views : liste (tag, direction, lens). Renvoie les chemins. Sol de neige, ciel froid, soleil chaud (met_kit)."""
    if not any(o.name == "Ground" for o in sc.objects):
        K.add_ground(sc, ground * U, z=ground_z * U)
    if not any(o.type == "LIGHT" for o in sc.objects):
        K.setup_render(sc, res=res, samples=samples)
    out = []
    for tag, direction, lens in views:
        for ob in [o for o in sc.objects if o.type == "CAMERA"]:
            bpy.data.objects.remove(ob)
        cam = K.frame_camera(sc, Vector(frame_mn) * U, Vector(frame_mx) * U, direction=direction, lens=lens, margin=1.0,
                             aspect=res[0] / res[1])
        c = (Vector(frame_mn) + Vector(frame_mx)) * U / 2
        cam.location = c + (cam.location - c) / zoom
        p = f"{out_prefix}_{tag}.png"
        K.render_to(sc, p)
        out.append(p)
    return out


def composite_row(paths, out, gap=8):
    """Assemble des rendus de meme hauteur cote a cote (planche de controle)."""
    import numpy as np
    parts = []
    for p in paths:
        im = bpy.data.images.load(p)
        im.colorspace_settings.name = "Non-Color"
        w, h = im.size
        parts.append(np.array(im.pixels[:], dtype=np.float32).reshape(h, w, 4))
        bpy.data.images.remove(im)
    h = parts[0].shape[0]
    row = []
    for i, px in enumerate(parts):
        if i:
            row.append(np.ones((h, gap, 4), dtype=np.float32))
        row.append(px)
    canvas = np.concatenate(row, axis=1)
    canvas[..., 3] = 1.0
    img = bpy.data.images.new("cmp", canvas.shape[1], h, alpha=False)
    img.colorspace_settings.name = "Non-Color"
    img.pixels[:] = canvas.ravel()
    img.filepath_raw = out
    img.file_format = "PNG"
    img.save()
    bpy.data.images.remove(img)
    for p in paths:
        try:
            os.remove(p)
        except OSError:
            pass


def write_fiche(path, d):
    """Fiche d'import (docs/reports/import-village-<nom>-<date>.md), ecrite a partir de la RELECTURE des FBX.
    d : title, script, intro[], models[ dict(name, folder, fbx, budget, rr, cols, markers, hidden_groups, attrs, groups_doc[]) ],
        renders[], sections[(titre, [lignes])], limits[]."""
    L = [f"# Import — {d['title']} — {TODAY}", "",
         "Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, "
         "pas vérifié en jeu.", ""]
    L += d.get("intro", [])
    L += ["", "## Fichiers", "",
          f"- Script : `tools/blender/{d['script']}` (régénérable, rien à la main) : "
          f"`blender --background --factory-startup --python tools/blender/{d['script']} -- . [--no-render]`",
          f"- Source : `{d['blend']}`"]
    for m in d["models"]:
        L.append(f"- Export : `{m['fbx']}` ({m['fbx_kb']} Ko) → `{m['name']}`")
    for r in d.get("renders", []):
        L.append(f"- Image de contrôle : `{r}`")
    L.append(f"- Finition Studio : `tools/blender/{d['finish']}` (généré, non exécuté)")
    for m in d["models"]:
        rr = m["rr"]
        L += ["", f"## `{m['name']}`", "",
              "| Mesure (FBX relu) | Valeur |", "|---|---|",
              f"| Triangles | **{rr['triangles']}** (budget {m['budget']}) |",
              f"| MeshParts | {len(rr['parts'])} |",
              f"| Size dans Studio (X × Y × Z) | **{fr(rr['size_studio'][0])} × {fr(rr['size_studio'][1])} × {fr(rr['size_studio'][2])} studs** "
              f"({fr(rr['size_studio'][0] * U)} × {fr(rr['size_studio'][1] * U)} × {fr(rr['size_studio'][2] * U)} m à 0,28 m/stud) |",
              (f"| Sous le sol | {'OUI (à corriger)' if rr['below_ground'] else 'non'} |" if not rr.get("clip_z") else
               f"| Sous le sol | racines et pied jusqu'à **{fr(-rr['clip_z'], 1)} studs** sous l'origine (voulu, pente) ; "
               f"{'plus bas : OUI (à corriger)' if rr['below_ground'] else 'rien plus bas'} |"),
              "", "| MeshPart | Triangles | Matière Roblox | Couleur | Texture |", "|---|---|---|---|---|"]
        for pn in sorted(rr["parts"]):
            key = pn.rsplit("_", 1)[-1]
            hx, mat, *_ = K.PALETTE.get(key, ("?", "?"))
            tex = f"SurfaceAppearance `{TEX[key][0]}` ({fr(TEX[key][1])} m)" if key in TEX else "—"
            L.append(f"| `{pn}` | {rr['parts'][pn]} | {mat} | #{hx} | {tex} |")
        if m.get("groups_doc"):
            L += ["", "Pièces nommées pour le code :"] + [f"- {g}" for g in m["groups_doc"]]
        if m["markers"]:
            L += ["", "Repères (Attachments sous la Part invisible `Markers`, repère Roblox du pivot, studs) :", "",
                  "| Repère | Position (x ; y ; z) | Orientation |", "|---|---|---|"]
            for nm, (p, look) in m["markers"].items():
                o = "—" if look is None else "LookVector " + frv(rb(look), 0)
                L.append(f"| `{nm}` | {frv(rb(p))} | {o} |")
            for pre, h in m.get("sep_hosts", {}).items():
                names = [nm for nm in m["markers"] if nm.startswith(pre)]
                if names:
                    L.append(f"\nRepères " + ", ".join(f"`{x}`" for x in names) + f" : sous une Part invisible **séparée** `{h}` "
                             "(pas dans `Markers`) : groupe désactivable, le code peut l'ignorer ou la détruire sans rien "
                             "changer d'autre ; le palier de prestige n'en dépend pas.")
        L += ["", f"Collisions : dossier `Colliders`, {len(m['cols'])} Parts invisibles ("
              + ", ".join(c["name"] for c in m["cols"]) + ") ; aucune MeshPart ne collisionne."]
        if m.get("attrs"):
            L.append("Attributs posés sur le Model : " + ", ".join(f"`{k}` = {v}" for k, v in m["attrs"].items()) + ".")
    for title, lines in d.get("sections", []):
        L += ["", f"## {title}", ""] + lines
    L += ["", "## Checklist d'import (Studio Director, DEC-025, après accord)", "",
          "1. Open Cloud `POST /assets/v1/assets` : un seul envoi par FBX (type Model), puis `insert_asset` dans `MET_ImportStaging`.",
          "2. `FinishImport` avec les valeurs ci-dessous (contrôle ± 2 %, rangement `ReplicatedStorage.MET_Assets."
          + d["models"][0]["folder"] + "`) :"]
    for m in d["models"]:
        x, y, z = m["rr"]["size_studio"]
        go = f", groundOffset = {num(m['ground_offset'], 2)}" if m.get("ground_offset") is not None else ""
        L.append(f"   - `FinishImport {{ name = \"{m['name']}\", folder = \"{m['folder']}\", x = {num(x, 2)}, y = {num(y, 2)}, "
                 f"z = {num(z, 2)}, parts = {len(m['rr']['parts'])}{go} }}`")
    L += [f"3. Sélectionner le ou les Models, coller `tools/blender/{d['finish']}` ; sortie attendue : une ligne `[MET] <nom> : "
          "n SurfaceAppearance, n Parts de collision, n repères…` par modèle.",
          "4. Palette : les clés du village " + ", ".join(f"`{k}`" for k in VILLAGE_KEYS) + " ne sont pas dans la copie Studio "
          "`tools/studio/ApplyPalette.luau` (non modifiée) : le script de finition pose leur couleur et leur matière (table "
          "`EXTRA`) ; ApplyPalette peut afficher un avertissement « clé inconnue » pour elles, sans conséquence.",
          "5. Contrôle visuel sur une copie (supprimée après) : façade vers −Z, rien à l'envers, textures visibles ; captures en "
          "qualité **haute et basse**, éclairage Realistic (adaptations-roblox-realisme §5).", ""]
    L += ["## Limites", ""] + [f"- {x}" for x in d.get("limits", [])]
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")


def save_blend(path):
    os.makedirs(os.path.dirname(path), exist_ok=True)
    bpy.context.preferences.filepaths.save_version = 0
    bpy.ops.wm.save_as_mainfile(filepath=path)


def run_pipeline(root, script, slug, title, specs, render_fn=None, do_render=True, fiche=None, finish_title=None,
                 category="village", fiche_prefix="import-village", finish_prefix="finish_village"):
    """specs : liste de dict(name, builder, folder, budget, args=()) ; builder(a, *args) -> dict(cols, markers, attrs,
    hidden_groups, groups_doc, expect=(x, y, z) studs Studio facultatif).
    render_fn(sc, built, out_dir) -> liste de chemins d'images (relatifs a root).
    category / fiche_prefix / finish_prefix : dossiers et noms de sortie (defaut = village ; lot V1-0 : « v1 »)."""
    sc = K.reset_scene()
    top = bpy.data.collections.new("MET_" + category + "_" + slug)
    sc.collection.children.link(top)
    built = []
    for s in specs:
        b = make(s["name"], s["builder"], top, *s.get("args", ()))
        b.update(spec=s)
        mn, mx = bbox_studs(b["objs"])
        b["bbox"] = (mn, mx)
        print(f"BUILT {s['name']} tris={b['tris']} parts={len(b['objs'])} size_studio=({mx.x - mn.x:.2f}, {mx.z - mn.z:.2f}, "
              f"{mx.y - mn.y:.2f}) min=({mn.x:.2f}, {mn.y:.2f}, {mn.z:.2f}) max=({mx.x:.2f}, {mx.y:.2f}, {mx.z:.2f})", flush=True)
        built.append(b)
    mdir = os.path.join(root, "assets", "models", category)
    for b in built:
        b["fbx_rel"] = f"assets/models/{category}/{b['spec'].get('file', slug)}.fbx"
        export_fbx(b["objs"], os.path.join(root, b["fbx_rel"]))
    renders = []
    if do_render and render_fn:
        renders = render_fn(sc, built, mdir) or []
    blend_rel = f"assets/blender/{category}/{slug}.blend"
    save_blend(os.path.join(root, blend_rel))
    report = []
    models = []
    for b in built:
        s = b["spec"]
        rr = reread(os.path.join(root, b["fbx_rel"]), s.get("clip_z", 0.0))
        info = b["info"]
        ok = rr["triangles"] == b["tris"] and rr["triangles"] <= s["budget"] and not rr["below_ground"]
        exp = info.get("expect")
        if exp:
            ok = ok and all(exp[i] is None or abs(rr["size_studio"][i] - exp[i]) <= 0.02 * exp[i] for i in range(3))
        print(f"FBX_REREAD {s['name']} tris={rr['triangles']} parts={len(rr['parts'])} size_studio={rr['size_studio']} "
              f"budget={s['budget']} expect={exp} ok={ok}", flush=True)
        report.append(ok)
        models.append(dict(name=s["name"], folder=s.get("folder", "Village"), fbx=b["fbx_rel"],
                           fbx_kb=os.path.getsize(os.path.join(root, b["fbx_rel"])) // 1024, budget=s["budget"], rr=rr,
                           cols=info.get("cols", Cols()), markers=info.get("markers", {}),
                           hidden_groups=info.get("hidden_groups", []), attrs=info.get("attrs", {}),
                           groups_doc=info.get("groups_doc", []), size=rr["size_studio"], parts=len(rr["parts"]),
                           sleep_glass=info.get("sleep_glass", False), transp=info.get("transp", {}),
                           sep_hosts=info.get("sep_hosts", {}), ground_offset=s.get("ground_offset")))
        with open(os.path.join(mdir, f"{s.get('file', slug)}_parts.json"), "w", encoding="utf-8") as f:
            json.dump(dict(name=s["name"], triangles=rr["triangles"], parts=rr["parts"], size_studio=rr["size_studio"],
                           markers={k: [round(c, 3) for c in rb(p)] for k, (p, _) in info.get("markers", {}).items()},
                           colliders=[c["name"] for c in info.get("cols", [])], date=TODAY), f, indent=1, ensure_ascii=False)
    finish = f"{finish_prefix}_{slug}_studio.luau"
    write_finish(os.path.join(root, "tools", "blender", finish), finish_title or title, models, script)
    d = dict(title=title, script=script, blend=blend_rel, models=models, renders=renders, finish=finish)
    d.update(fiche or {})
    write_fiche(os.path.join(root, "docs", "reports", f"{fiche_prefix}-{slug.replace('_', '-')}-{TODAY}.md"), d)
    print(f"PIPELINE_DONE {slug} ok={all(report)} renders={len(renders)}", flush=True)
    return models


# =========================================================================================================
# Facades : boites dans le repere d'un mur. face : "F" (+Y), "B" (-Y), "R" (+X), "L" (-X) ; plane = coordonnee de la face
# exterieure du mur ; s = position le long du mur (X pour F/B, Y pour L/R) ; p = saillie vers l'exterieur ; z = hauteur.
def wp(face, plane, s, p, z):
    if face == "F":
        return Vector((s, plane + p, z))
    if face == "B":
        return Vector((s, plane - p, z))
    if face == "R":
        return Vector((plane + p, s, z))
    return Vector((plane - p, s, z))


def fbox(a, key, face, plane, s0, s1, p0, p1, z0, z1, grain="s", **kw):
    c0, c1 = wp(face, plane, s0, p0, z0), wp(face, plane, s1, p1, z1)
    mn = Vector([min(c0[i], c1[i]) for i in range(3)])
    mx = Vector([max(c0[i], c1[i]) for i in range(3)])
    g = (0, 0, 1) if grain == "z" else ((1, 0, 0) if face in ("F", "B") else (0, 1, 0))
    return a.box(key, tuple(mx - mn), tuple((mn + mx) / 2), grain=g, **kw)


def window(a, face, plane, s, z0, w, h, frame="WoodLight", glass="Glass", sill="Concrete", shutters=None,
           shutter_key="WoodDark", cross=True):
    """Fenetre posee sur la face d'un mur plein : encadrement, vitre, croisillon, appui enneige, volets facultatifs.
    shutters = (groupe_ferme, groupe_ouvert) : deux etats de volets dans deux groupes nommes (le code en cache un)."""
    fbox(a, frame, face, plane, s - w / 2 - 0.28, s + w / 2 + 0.28, 0.0, 0.16, z0 - 0.05, z0 + h + 0.3)
    fbox(a, glass, face, plane, s - w / 2, s + w / 2, 0.16, 0.2, z0, z0 + h)
    if cross:
        fbox(a, frame, face, plane, s - 0.08, s + 0.08, 0.2, 0.28, z0, z0 + h, grain="z")
        fbox(a, frame, face, plane, s - w / 2, s + w / 2, 0.2, 0.28, z0 + h * 0.55 - 0.07, z0 + h * 0.55 + 0.07)
    fbox(a, sill, face, plane, s - w / 2 - 0.4, s + w / 2 + 0.4, 0.0, 0.5, z0 - 0.35, z0 - 0.05)
    fbox(a, "Snow", face, plane, s - w / 2 - 0.3, s + w / 2 + 0.3, 0.02, 0.48, z0 - 0.05, z0 + 0.14)
    if shutters:
        # groupe None = pas de volets dans cet etat ; True = volets dans le groupe courant (decor fixe)
        closed, opened = shutters
        g = a.group
        if closed:
            a.group = g if closed is True else closed
            for s0, s1 in ((s - w / 2 - 0.05, s - 0.02), (s + 0.02, s + w / 2 + 0.05)):
                fbox(a, shutter_key, face, plane, s0, s1, 0.3, 0.5, z0 - 0.02, z0 + h + 0.02, grain="z")
        if opened:
            a.group = g if opened is True else opened
            for s0, s1 in ((s - w - 0.35, s - w / 2 - 0.3), (s + w / 2 + 0.3, s + w + 0.35)):
                fbox(a, shutter_key, face, plane, s0, s1, 0.02, 0.22, z0 - 0.02, z0 + h + 0.02, grain="z")
        a.group = g


def door(a, face, plane, s, w, h, z0=0.0, leaf="Timber", frame="WoodLight", glass="Glass", step=True):
    """Porte en planches sur la face d'un mur plein : encadrement, vantail, imposte vitree, poignee, marche."""
    fbox(a, frame, face, plane, s - w / 2 - 0.3, s + w / 2 + 0.3, 0.0, 0.16, z0, z0 + h + 0.32)
    fbox(a, leaf, face, plane, s - w / 2, s + w / 2, 0.16, 0.26, z0, z0 + h, grain="z")
    fbox(a, glass, face, plane, s - w / 2 + 0.35, s + w / 2 - 0.35, 0.26, 0.29, z0 + h * 0.68, z0 + h - 0.35)
    fbox(a, "Iron", face, plane, s + w / 2 - 0.5, s + w / 2 - 0.3, 0.26, 0.42, z0 + h * 0.45, z0 + h * 0.45 + 0.5)
    for zz in (z0 + 0.8, z0 + h - 1.3):
        fbox(a, "Iron", face, plane, s - w / 2 + 0.05, s, 0.26, 0.31, zz, zz + 0.16)
    if step and z0 > 0.05:
        fbox(a, "Concrete", face, plane, s - w / 2 - 0.5, s + w / 2 + 0.5, 0.0, 1.4, 0.0, z0, bevel=0.04)
        fbox(a, "Snow", face, plane, s - w / 2 - 0.45, s - w / 2 + 0.3, 0.05, 1.35, z0, z0 + 0.2, bevel=0.06, smooth=True)


def wall_lantern(a, face, plane, s, z, key="Light", s_=0.9):
    """Lanterne murale sur potence ; renvoie le centre de l'ampoule (studs Blender)."""
    fbox(a, "Iron", face, plane, s - 0.25, s + 0.25, 0.0, 0.12, z + 0.4, z + 1.6)
    a0 = wp(face, plane, s, 0.1, z + 1.45)
    a1 = wp(face, plane, s, 1.05, z + 1.45)
    a.beam("Iron", tuple(a0), tuple(a1), 0.1, 0.1)
    c = wp(face, plane, s, 1.05, z - 0.25)
    return lantern(a, tuple(c), s=s_, light_key=key)


def snow_ridge_icicles(a, x0, x1, y_edges, z, n, hmax=1.2):
    for i, y in enumerate(y_edges):
        icicles(a, x0, x1, y, z, n, hmax=hmax, seed=i * 1.7)


def chimney(a, x, y, z0, z1, w=2.0):
    """Souche de cheminee en pierre, chapeau de pierre taillee et neige. Renvoie le point de sortie de la fumee."""
    a.bx("Stone", (x - w / 2, y - w / 2, z0), (x + w / 2, y + w / 2, z1))
    a.bx("Concrete", (x - w / 2 - 0.2, y - w / 2 - 0.2, z1), (x + w / 2 + 0.2, y + w / 2 + 0.2, z1 + 0.35), bevel=0.05)
    for sx in (-1, 1):
        a.bx("Concrete", (x + sx * (w / 2 - 0.15) - 0.15, y - 0.3, z1 + 0.35), (x + sx * (w / 2 - 0.15) + 0.15, y + 0.3, z1 + 1.0))
    a.bx("Concrete", (x - w / 2, y - w / 2 + 0.1, z1 + 1.0), (x + w / 2, y + w / 2 - 0.1, z1 + 1.25))
    a.bx("Snow", (x - w / 2 + 0.05, y - w / 2 + 0.15, z1 + 1.25), (x + w / 2 - 0.05, y + w / 2 - 0.15, z1 + 1.55), bevel=0.1, smooth=True)
    return (x, y, z1 + 0.8)


def firewood(a, x, y, z, length=4.0, rows=3, axis="X"):
    """Pile de buches enneigee (contre un mur)."""
    for r in range(rows):
        n = 4 - r
        for i in range(n):
            o = (i - (n - 1) / 2) * 0.62
            if axis == "X":
                a.cyl("Bark", 0.3, length, (x - length / 2, y + o, z + 0.3 + r * 0.54), rot=(0, R(90), 0), seg=6)
            else:
                a.cyl("Bark", 0.3, length, (x + o, y - length / 2, z + 0.3 + r * 0.54), rot=(R(-90), 0, 0), seg=6)
    top = z + 0.3 + (rows - 1) * 0.54 + 0.3
    if axis == "X":
        a.bx("Snow", (x - length / 2 + 0.1, y - 0.7, top - 0.05), (x + length / 2 - 0.1, y + 0.7, top + 0.25), bevel=0.12, smooth=True)
    else:
        a.bx("Snow", (x - 0.7, y - length / 2 + 0.1, top - 0.05), (x + 0.7, y + length / 2 - 0.1, top + 0.25), bevel=0.12, smooth=True)


# =========================================================================================================
# Lot VL2 : accessoires partages (cafe, restaurant, patinoire, sapin, auberge)
def garland(a, p0, p1, n, sag=0.8, group="Garland", wire=True, bulb=0.26):
    """Guirlande d'ampoules (cle Light, groupe nomme) en chainette de p0 a p1 ; fil de fer facultatif (groupe courant).
    Renvoie la liste des centres d'ampoules (studs Blender)."""
    p0, p1 = Vector(p0), Vector(p1)
    pts = []
    for i in range(n + 2):
        t = i / (n + 1)
        p = p0.lerp(p1, t)
        p.z -= sag * 4 * t * (1 - t)
        pts.append(p)
    if wire:
        for i in range(len(pts) - 1):
            a.beam("Iron", tuple(pts[i]), tuple(pts[i + 1]), 0.05, 0.05)
    g = a.group
    a.group = group
    out = []
    for p in pts[1:-1]:
        c = (p.x, p.y, p.z - bulb * 0.8)
        a.box("Light", (bulb, bulb, bulb * 1.3), c, rot=(0, 0, R(45)))
        out.append(c)
    a.group = g
    return out


def parasol(a, x, y, z, r=3.2, h=7.6, n=8, keys=("Fabric", "FabricCream"), snow=False):
    """Parasol de terrasse : mat de bois, toile a pans alternes (deux cles), lambrequin. z = sol du mat."""
    a.cyl("Timber", 0.13, h + 0.5, (x, y, z), seg=6)
    a.cyl("Iron", 0.5, 0.6, (x, y, z), seg=6)                                               # pied leste
    apex = Vector((x, y, z + h + 0.75))
    rim = [Vector((x + r * math.cos(2 * math.pi * (i + 0.5) / n), y + r * math.sin(2 * math.pi * (i + 0.5) / n), z + h - 0.4))
           for i in range(n)]
    for i in range(n):
        j = (i + 1) % n
        k = keys[i % len(keys)]
        lo_i, lo_j = rim[i] - Vector((0, 0, 0.45)), rim[j] - Vector((0, 0, 0.45))
        vs = [tuple(apex), tuple(rim[i]), tuple(rim[j]), tuple(lo_j), tuple(lo_i)]
        a.faces(k, vs, [(0, 1, 2), (1, 4, 3, 2)])
        a.faces(k, vs, [(0, 2, 1), (1, 2, 3, 4)])                                               # double face (vu dessous)
    if snow:
        a.cone("Snow", r * 0.45, 0.35, (x, y, z + h + 0.15), seg=n)


def bistro_table(a, x, y, z, r=1.15, chairs=4, cr=1.95, start=0.0, seat_key="WoodLight"):
    """Table ronde de bistrot et chaises de fer a assise de bois. Renvoie [(assise, regard)] pour les reperes Seat_*."""
    a.cyl("WoodLight", r, 0.16, (x, y, z + 2.5), seg=10)
    a.cyl("Iron", 0.1, 2.5, (x, y, z), seg=6, caps=False)
    a.cyl("Iron", 0.55, 0.1, (x, y, z), seg=6)
    seats = []
    for i in range(chairs):
        ang = start + 2 * math.pi * i / chairs
        d = Vector((math.cos(ang), math.sin(ang), 0))
        c = Vector((x, y, z)) + d * cr
        rot = (0, 0, ang + math.pi / 2)
        a.box(seat_key, (1.15, 1.1, 0.16), tuple(c + Vector((0, 0, 1.65))), rot=rot)
        a.box(seat_key, (1.15, 0.12, 1.2), tuple(c + d * 0.55 + Vector((0, 0, 2.55))), rot=rot)
        side = Vector((-d.y, d.x, 0))
        for sgn in (-1, 1):
            a.box("Iron", (0.08, 1.0, 1.65), tuple(c + side * (sgn * 0.5) + Vector((0, 0, 0.82))), rot=rot)
        seats.append((tuple(c + Vector((0, 0, 1.75))), (-d.x, -d.y, 0.0)))
    return seats


def planter_fir(a, x, y, z=0.0, s=1.0):
    """Bac de bois enneige et petit sapin (comme la porte du village)."""
    a.bx("WoodDark", (x - 0.8 * s, y - 0.8 * s, z), (x + 0.8 * s, y + 0.8 * s, z + 1.2 * s), bevel=0.05)
    a.bx("Snow", (x - 0.75 * s, y - 0.75 * s, z + 1.2 * s), (x + 0.75 * s, y + 0.75 * s, z + 1.3 * s), bevel=0.05, smooth=True)
    for k, (r, h, zz) in enumerate(((1.1, 1.9, 1.2), (0.85, 1.6, 2.2), (0.6, 1.3, 3.1))):
        a.cone("Fir", r * s, h * s, (x, y, z + zz * s), seg=8, star=0.25, twist=k * 0.3)
    a.cone("Snow", 0.35 * s, 0.5 * s, (x, y, z + 4.1 * s), seg=6)
