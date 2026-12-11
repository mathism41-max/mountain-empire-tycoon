# met_kit.py : bibliotheque commune du kit visuel Mountain Empire Tycoon (Blender 5.3, headless).
# Proprietaire : art-blender-artist. Utilise par build_assets.py et make_kit_sheet.py.
#
# Regles (lecons du banc de test, docs/MCPTestReport.md) :
#  - unites en METRES, origine au sol au centre de l'objet (aucun sommet sous z = 0) ;
#  - UN OBJET PAR MATIERE : le 3D Importer ne garde pas les couleurs Blender. Chaque objet s'appelle
#    MET_<Categorie>_<Nom>_<Variante>_<Cle> ; <Cle> est une entree de PALETTE (sans "_"), lue par
#    tools/blender/apply_palette_studio.luau pour poser Material + Color dans Studio ;
#  - geometrie construite en bmesh (pas d'operateurs de vue) : rotation passee dans la matrice de chaque
#    primitive, aucune transformation d'objet a appliquer ensuite ;
#  - facade (porte) cote +Y Blender = -Z Roblox (LookVector), comme les greybox de BuildingModels.luau.
import bpy, bmesh, math, os, json, random
from mathutils import Matrix, Vector, Euler

STUD = 0.28  # 1 stud Roblox ~ 0,28 m (3D Importer, unite "Metre"/"Compteur"), verifie sur le banc (ecart < 0,1 %)

# cle : (hex, Material Roblox, rugosite, metal, CanCollide par defaut, usage)
PALETTE = {
    "Snow":       ("F4F7FB", "Snow",         0.85, 0.0, False, "neige au soleil : toits, chapeaux de neige"),
    "SnowShade":  ("C9D6EA", "Snow",         0.85, 0.0, False, "neige a l'ombre, congeres"),
    "WoodDark":   ("6B4528", "WoodPlanks",   0.75, 0.0, True,  "bardage de chalet"),
    "WoodLight":  ("8A5A34", "Wood",         0.70, 0.0, True,  "balcons, cadres, mobilier"),
    "Timber":     ("4A3020", "Wood",         0.80, 0.0, True,  "poutres, portes, poteaux sombres"),
    "Bark":       ("4A3222", "Wood",         0.90, 0.0, True,  "troncs, souches, buches"),
    "Stone":      ("8C8C88", "Cobblestone",  0.90, 0.0, True,  "soubassements, cheminees"),
    "Plaster":    ("ECE6DA", "Plaster",      0.90, 0.0, True,  "enduit blanc casse : chapelle, murs crepis"),
    "Concrete":   ("9A9A96", "Concrete",     0.90, 0.0, True,  "socles de pylones et de gares"),
    "Roof":       ("3B3F46", "Slate",        0.80, 0.0, True,  "rives et sous-faces de toit"),
    "Glass":      ("FFB65C", "SmoothPlastic",0.20, 0.0, False, "fenetres eclairees (Neon la nuit)"),
    "GlassDark":  ("2B3A4F", "Glass",        0.10, 0.0, False, "vitrages eteints"),
    "Light":      ("FFB65C", "Neon",         0.30, 0.0, False, "ampoules, bandeaux lumineux"),
    "Steel":      ("8E959C", "Metal",        0.40, 1.0, True,  "pylones, charpentes de gare (gris acier)"),
    "Iron":       ("2A2D33", "Metal",        0.45, 1.0, True,  "fer forge, poulies, quincaillerie"),
    "Rubber":     ("1C1C1E", "Rubber",       0.90, 0.0, True,  "pneus, galets de poulie"),
    "Red":        ("C8282E", "SmoothPlastic",0.45, 0.0, True,  "rouge signaletique : filets, secours, enseignes"),
    "Yellow":     ("F2C230", "SmoothPlastic",0.45, 0.0, True,  "canon a neige, signalisation"),
    "Orange":     ("E8772E", "SmoothPlastic",0.50, 0.0, True,  "filets a neige, carotte"),
    "White":      ("F2F2EE", "SmoothPlastic",0.40, 0.0, False, "pictogrammes, bandes"),
    "Accent":     ("2F6FD6", "SmoothPlastic",0.40, 0.0, False, "couleur de la piste, posee par le code"),
    "PisteGreen": ("2FA84F", "SmoothPlastic",0.40, 0.0, True,  "panneau piste verte"),
    "PisteBlue":  ("2F6FD6", "SmoothPlastic",0.40, 0.0, True,  "panneau piste bleue"),
    "PisteRed":   ("D63A3A", "SmoothPlastic",0.40, 0.0, True,  "panneau piste rouge"),
    "PisteBlack": ("1A1A1A", "SmoothPlastic",0.40, 0.0, True,  "panneau piste noire"),
    "Fabric":     ("C8282E", "Fabric",       0.95, 0.0, False, "toiles rouges : parasols, drapeaux, banderoles"),
    "FabricCream":("EDE3CF", "Fabric",       0.95, 0.0, False, "toiles claires : transats, banderoles"),
    "Fir":        ("1F3B2D", "Grass",        0.90, 0.0, False, "aiguilles de sapin"),
    "Rock":       ("7A7D84", "Rock",         0.90, 0.0, True,  "rochers, falaises proches"),
    "RockFar":    ("4E596B", "SmoothPlastic",0.95, 0.0, False, "roche lointaine (ardoise bleutee, DEC-046)"),
    "SnowFar":    ("DCE6F3", "SmoothPlastic",0.95, 0.0, False, "neige lointaine"),
    # Lot P5 (refonte, DEC-050, Art Bible §29) : plaques d'achat d'Emile et empreintes de guidage
    "Ring":       ("6EE09A", "Neon",         0.30, 0.0, False, "anneau d'etat des plaques d'achat (couleur posee par le code)"),
    "Cage":       ("2A2D33", "Metal",        0.45, 1.0, False, "cage de lanterne (fer, sans collision)"),
    "Glow":       ("6FD0FF", "Neon",         0.30, 0.0, False, "Lueur de la charte : empreintes et fleche de guidage"),
    "Night":      ("1B2A4E", "SmoothPlastic",0.60, 0.0, False, "contour Nuit des empreintes (transparence 0,4 posee par le code)"),
    # Lot P6 (construction encadree, DEC-051) : plaque d'emplacement, plan d'Emile sur pupitre
    "Paper":      ("EDE3CF", "SmoothPlastic",0.90, 0.0, False, "papier creme du plan d'Emile (plaque d'emplacement)"),
    "Pencil":     ("4A4F57", "SmoothPlastic",0.70, 0.0, False, "traits de crayon (graphite) sur le plan d'Emile"),
    # Lot P7 (cinematiques v2, ecart E4) : Emile, Marcel, vieux siege du telesiege d'Emile (1962)
    "Skin":       ("DEB296", "SmoothPlastic",0.55, 0.0, False, "peau des personnages (visage, oreilles, nez)"),
    "Hair":       ("D2CFC8", "SmoothPlastic",0.80, 0.0, False, "cheveux, sourcils et moustache blancs des anciens"),
    "HairGrey":   ("8F8B84", "SmoothPlastic",0.80, 0.0, False, "cheveux gris vus de dos (Emile, Marcel)"),
    "WoolCharcoal":("3A3A40", "Fabric",      0.95, 0.0, False, "laine anthracite : manteau d'Emile, bonnet et pantalon de Marcel"),
    "WoolBrown":  ("6B4528", "Fabric",       0.95, 0.0, False, "gros manteau de laine brun de Marcel"),
    "WoolNavy":   ("2B3A55", "Fabric",       0.95, 0.0, False, "laine bleu marine : bonnet et pantalon d'Emile"),
    "Leather":    ("3B2A20", "Leather",      0.60, 0.0, False, "cuir sombre : bottes, gants, ceinture, boutons, carnet"),
    "PaintFir":   ("3C6B4E", "Wood",         0.75, 0.0, False, "peinture vert sapin des objets d'epoque d'Emile (telesiege 1962)"),
    "Rust":       ("8B4A2B", "CorrodedMetal",0.85, 0.6, False, "fer rouille : pince et suspente du vieux siege"),
    # Lot P8 (construction encadree B6) : les 4 petits endroits
    "SnowPack":   ("EEF3FA", "Snow",         0.85, 0.0, True,  "neige damee SOLIDE : butte de la piste de luge (on marche dessus)"),
    "Wine":       ("5A1A26", "SmoothPlastic",0.25, 0.0, False, "vin chaud dans le chaudron"),
    # Lot P9 (PNJ modelises, 2e test PS5) : visiteurs par archetype (Jacket / Helmet / Beanie / SkiBase recolores par le
    # code, couleur par defaut ci-dessous) et Lea a l'accueil
    "Jacket":     ("2F6FD6", "Fabric",       0.85, 0.0, False, "veste des visiteurs (couleur posee par le code)"),
    "Helmet":     ("F2F2EE", "SmoothPlastic",0.35, 0.0, False, "casque des visiteurs (couleur posee par le code)"),
    "Beanie":     ("C8282E", "Fabric",       0.95, 0.0, False, "bonnet et echarpe tricotes des visiteurs (couleur posee par le code)"),
    "Gear":       ("2B2D33", "Fabric",       0.80, 0.0, False, "pantalon de ski, chaussures, gants, sangles, sac (sombre)"),
    "Lens":       ("2E3F66", "SmoothPlastic",0.10, 0.0, False, "ecran du masque de ski (bleu nuit reflechissant)"),
    "SkiBase":    ("1B2A4E", "SmoothPlastic",0.40, 0.0, False, "skis et fixations (couleur posee par le code)"),
    "DownNight":  ("1B2A4E", "Fabric",       0.75, 0.0, False, "doudoune Nuit de Lea (accueil)"),
    "HairBrown":  ("5B3A29", "SmoothPlastic",0.80, 0.0, False, "cheveux chatains (Lea)"),
    # Lot V1 (paliers visuels DEC-056) : fanions en toile de la version 3 (couleurs des pistes verte et bleue ; rouge = Fabric)
    "FabricBlue": ("2F6FD6", "Fabric",       0.95, 0.0, False, "fanions en toile bleus (version 3)"),
    "FabricGreen":("2FA84F", "Fabric",       0.95, 0.0, False, "fanions en toile verts (version 3)"),
    # Lot GC (grand chalet du sommet, DEC-057) : repere d'origine commun des blocs (2 micro-tetraedres aux coins de la
    # boite 64 x 48 x 48 studs) ; Transparency 1 posee par tools/blender/finish_summit_chalet_studio.luau
    "Anchor":     ("F4F7FB", "SmoothPlastic",0.90, 0.0, False, "repere d'origine invisible du grand chalet (boite commune des blocs)"),
    # Lot VL1 (village, DEC-062) : peinture creme des voitures du petit train
    "Cream":      ("E6DCC3", "SmoothPlastic",0.45, 0.0, True,  "peinture creme des voitures du petit train (village)"),
    # Lot coffres de rarete (DEC-160 point 6, 2026-12-11, tools/blender/model_rarity_chests.py) : peaux des 7 coffres.
    # Noms nouveaux expres : « Obsidian », « Ember », « Gold », « Crystal » existent deja avec d'autres valeurs dans
    # d'autres lots (enregistres par setdefault) ; les reprendre ici changerait leurs exports.
    "WoodGreen":  ("5E9447", "Wood",         0.70, 0.0, False, "coffre Commun : planches peintes en vert"),
    "IronBlue":   ("3E6FB8", "Metal",        0.40, 1.0, False, "coffre Rare : ferrures bleues"),
    "IronViolet": ("8C4FCB", "Metal",        0.40, 1.0, False, "coffre Epique : ferrures violettes"),
    "Gilt":       ("E9B949", "Metal",        0.25, 1.0, False, "coffre Legendaire et Divin : or brillant (cadres, ornements)"),
    "GiltDeep":   ("B8862C", "Metal",        0.35, 1.0, False, "coffre Legendaire : or fonce des panneaux"),
    "Ruby":       ("9B1426", "Glass",        0.10, 0.0, False, "coffre Mythique : laque rouge rubis (Glass opaque, reflets)"),
    "RubyLight":  ("D8343E", "Metal",        0.30, 1.0, False, "coffre Mythique : cadre, nervures et pointes rouge clair"),
    "RubyGlow":   ("FF4A3A", "Neon",         0.30, 0.0, False, "coffre Mythique : rubis et clous lumineux"),
    "Nacre":      ("EEE6F3", "Glass",        0.10, 0.0, False, "coffre Divin : nacre (Glass opaque, reflets ; pas d'irisation sans texture)"),
    "Prism":      ("D9C8F5", "Neon",         0.30, 0.0, False, "coffre Divin : gemme, teinte animee par le code (MET_ColorCycle)"),
    "ObsidianDark":("1B1724","Glass",        0.05, 0.0, False, "coffre Limited : obsidienne noire brillante"),
    "IronNight":  ("2E2B3B", "Metal",        0.35, 1.0, False, "coffre Limited : fer noirci a reflets"),
    "Violet":     ("9A5CFF", "Neon",         0.30, 0.0, False, "coffre Limited : liseres violets, teinte animee par le code"),
    "Amethyst":   ("A77BFF", "Neon",         0.30, 0.0, False, "coffres Epique et Limited : cristal / gemme violette"),
}

# Modeles dont AUCUNE MeshPart ne doit collisionner (les collisions viennent de Parts simples posees par un script de
# finition) : ajoutes a NO_COLLIDE de apply_palette_studio.luau. Rempli par tools/blender/model_summit_chalet.py.
EXTRA_NO_COLLIDE = ["MET_SummitChalet_01_Foundation", "MET_SummitChalet_02_Frame", "MET_SummitChalet_03_Ground"]

def hex_rgb(h):
    """Hex sRGB -> RGB lineaire (couleurs Blender)."""
    out = []
    for i in (0, 2, 4):
        c = int(h[i:i + 2], 16) / 255.0
        out.append(c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4)
    return tuple(out)

_MATS = {}
def material(key):
    if key in _MATS and _MATS[key].name in bpy.data.materials:
        return _MATS[key]
    hx, rbx, rough, metal, _, _ = PALETTE[key]
    m = bpy.data.materials.new("M_" + key)
    try:
        m.use_nodes = True
    except Exception:
        pass
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    col = (*hex_rgb(hx), 1.0)
    bsdf.inputs["Base Color"].default_value = col
    bsdf.inputs["Roughness"].default_value = rough
    bsdf.inputs["Metallic"].default_value = metal
    if key in ("Light", "Glass", "Ring", "Glow"):
        bsdf.inputs["Emission Color"].default_value = col
        bsdf.inputs["Emission Strength"].default_value = 0.6 if key == "Glass" else (1.5 if key in ("Ring", "Glow") else 2.0)
    m.diffuse_color = col
    _MATS[key] = m
    return m

def reset_scene():
    bpy.ops.wm.read_factory_settings(use_empty=True)
    _MATS.clear()
    sc = bpy.context.scene
    sc.unit_settings.system = "METRIC"
    sc.unit_settings.scale_length = 1.0
    return sc

def mat4(loc=(0, 0, 0), rot=(0, 0, 0), scale=(1, 1, 1)):
    return (Matrix.Translation(Vector(loc)) @ Euler(rot, "XYZ").to_matrix().to_4x4()
            @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0)))

R = math.radians

# ---------------------------------------------------------------------------------------------------------
REGISTRY = {}

def asset(aid, lot, family, name, title, budget=2000, footprint_studs=None, collide_all=None,
          origin="au sol, au centre de l'emprise", notes=None, sheet_row=0):
    """Declare un asset. name = MET_<Categorie>_<Nom>_<Variante>."""
    def deco(fn):
        REGISTRY[aid] = dict(aid=aid, lot=lot, family=family, name=name, title=title, budget=budget,
                             footprint_studs=footprint_studs, collide_all=collide_all, origin=origin,
                             notes=notes or [], fn=fn, sheet_row=sheet_row)
        return fn
    return deco

class Asset:
    def __init__(self, name):
        self.name = name
        self.bms = {}
        self.meta = {}  # infos libres ajoutees par le builder (points d'accroche, etc.)
        self.recalc = True
        self.group = None  # lot P7 : piece nommee (lettres seules, ex. "LeftArm") -> MeshPart <nom>_<groupe>_<cle>
        self.keep_normals = set()  # cles dont l'orientation des faces est posee a la main (surfaces ouvertes) : pas de recalcul
        self.uv_scale = {}  # lot V1 : cle -> facteur des UV (2 m / taille reelle d'une image PBR) ; vide = 1 UV = 2 m
        self.sharp = None   # angle (deg) au-dela duquel une arete reste vive ; None = valeur de build_objects  # False : garder l'ordre des faces (surfaces ouvertes : champs de hauteur)

    def bm(self, key):
        if key not in PALETTE:
            raise KeyError("cle de palette inconnue : " + key)
        k = key if not self.group else f"{self.group}_{key}"
        if k not in self.bms:
            self.bms[k] = bmesh.new()
        return self.bms[k]

    # -- finitions d'une piece -------------------------------------------------------------------------
    def _piece(self, bm, verts, smooth, bevel):
        verts = list(verts)
        if bevel and bevel > 0:
            edges = list({e for v in verts for e in v.link_edges})
            res = bmesh.ops.bevel(bm, geom=verts + edges, offset=bevel, offset_type="OFFSET", segments=1,
                                  profile=0.5, affect="EDGES", clamp_overlap=True)
            verts = list({v for f in res.get("faces", []) for v in f.verts} | set(v for v in verts if v.is_valid))
        faces = {f for v in verts if v.is_valid for f in v.link_faces}
        for f in faces:
            f.smooth = smooth
        return verts

    # -- primitives ------------------------------------------------------------------------------------
    def box(self, key, size, loc, rot=(0, 0, 0), bevel=0.0, smooth=False):
        bm = self.bm(key)
        r = bmesh.ops.create_cube(bm, size=1.0, matrix=mat4(loc, rot, size))
        return self._piece(bm, r["verts"], smooth, bevel)

    def cyl(self, key, r, h, loc, rot=(0, 0, 0), seg=12, r2=None, caps=True, smooth=True, base=True,
            scale=(1, 1, 1)):
        """Cylindre / tronc de cone d'axe Z local. base=True : loc = centre de la base."""
        bm = self.bm(key)
        m = mat4(loc, rot) @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
        if base:
            m = m @ Matrix.Translation((0, 0, h / 2))
        rr2 = r if r2 is None else r2
        res = bmesh.ops.create_cone(bm, cap_ends=caps, cap_tris=False, segments=seg, radius1=r,
                                    radius2=max(rr2, 0.001), depth=h, matrix=m)
        verts = res["verts"]
        return self._piece(bm, verts, smooth, 0)

    def cone(self, key, r, h, loc, rot=(0, 0, 0), seg=10, smooth=True, star=0.0, twist=0.0, scale=(1, 1, 1), rtop=0.0):
        """Cone pointu (rtop = 0) ou tronc de cone. star > 0 : bord dentele (un sommet sur deux rentre de star*r)."""
        bm = self.bm(key)
        m = mat4(loc, rot) @ Matrix.Diagonal((scale[0], scale[1], scale[2], 1.0))
        def ring(rad, z):
            out = []
            for i in range(seg):
                a = 2 * math.pi * i / seg + twist
                rr = rad * (1 - star if (star and i % 2) else 1)
                out.append(bm.verts.new(m @ Vector((rr * math.cos(a), rr * math.sin(a), z))))
            return out
        low = ring(r, 0)
        if rtop > 0:
            up = ring(rtop, h)
            for i in range(seg):
                j = (i + 1) % seg
                bm.faces.new((low[i], low[j], up[j], up[i]))
            bm.faces.new(up)
            extra = up
        else:
            apex = bm.verts.new(m @ Vector((0, 0, h)))
            for i in range(seg):
                bm.faces.new((low[i], low[(i + 1) % seg], apex))
            extra = [apex]
        bm.faces.new(list(reversed(low)))
        return self._piece(bm, low + extra, smooth, 0)

    def ico(self, key, r, loc, scale=(1, 1, 1), rot=(0, 0, 0), sub=2, smooth=True):
        bm = self.bm(key)
        res = bmesh.ops.create_icosphere(bm, subdivisions=sub, radius=r, matrix=mat4(loc, rot, scale))
        return self._piece(bm, res["verts"], smooth, 0)

    def uvsphere(self, key, r, loc, scale=(1, 1, 1), rot=(0, 0, 0), seg=12, rings=7, smooth=True):
        bm = self.bm(key)
        res = bmesh.ops.create_uvsphere(bm, u_segments=seg, v_segments=rings, radius=r, matrix=mat4(loc, rot, scale))
        return self._piece(bm, res["verts"], smooth, 0)

    def hull(self, key, pts, smooth=False):
        bm = self.bm(key)
        vs = [bm.verts.new(Vector(p)) for p in pts]
        res = bmesh.ops.convex_hull(bm, input=vs, use_existing_faces=False)
        junk = list({g for g in res["geom_interior"] + res["geom_unused"] if isinstance(g, bmesh.types.BMVert)})
        if junk:
            bmesh.ops.delete(bm, geom=junk, context="VERTS")
        out = [v for v in res["geom"] if isinstance(v, bmesh.types.BMVert) and v.is_valid]
        return self._piece(bm, out, smooth, 0)

    def prism(self, key, profile, depth, loc, rot=(0, 0, 0), bevel=0.0, smooth=False):
        """Profil 2D (x, z) dans le plan XZ local, extrude sur Y local (centre)."""
        bm = self.bm(key)
        m = mat4(loc, rot)
        a = [bm.verts.new(m @ Vector((x, -depth / 2, z))) for x, z in profile]
        b = [bm.verts.new(m @ Vector((x, depth / 2, z))) for x, z in profile]
        n = len(profile)
        bm.faces.new(a)
        bm.faces.new(list(reversed(b)))
        for i in range(n):
            j = (i + 1) % n
            bm.faces.new((a[i], b[i], b[j], a[j]))
        return self._piece(bm, a + b, smooth, bevel)

    def faces(self, key, verts, faces, smooth=False):
        bm = self.bm(key)
        vs = [bm.verts.new(Vector(v)) for v in verts]
        for f in faces:
            bm.faces.new([vs[i] for i in f])
        return self._piece(bm, vs, smooth, 0)

    # -- composants recurrents -------------------------------------------------------------------------
    def gable_roof(self, width, depth, wall_top, pitch_deg, overhang=0.35, thick=0.14, snow=0.16,
                   ridge_axis="X", cx=0.0, cy=0.0, roof_key="Roof", snow_key="Snow", gable_key="WoodLight"):
        """Toit a deux pans enneige. ridge_axis = axe du faitage. Renvoie la hauteur du faitage (neige comprise)."""
        p = R(pitch_deg)
        span = (depth if ridge_axis == "X" else width) / 2 + overhang
        length = (width if ridge_axis == "X" else depth) + 2 * overhang
        slope_len = span / math.cos(p)
        rise = math.tan(p) * (span - overhang)
        ridge_z = wall_top + rise
        for s in (-1, 1):
            # pan : milieu de la sous-face, decale selon la normale du pan (epaisseur vers le haut)
            zc = ridge_z - math.tan(p) * span / 2
            if ridge_axis == "X":
                rot = (-s * p, 0, 0)
                nrm = Vector((0, s * math.sin(p), math.cos(p)))
                base = Vector((cx, cy + s * span / 2, zc))
                self.box(roof_key, (length, slope_len, thick), base + nrm * (thick / 2), rot, bevel=0.02)
                self.box(snow_key, (length - 0.06, slope_len - 0.04, snow), base + nrm * (thick + snow / 2 - 0.01), rot,
                         bevel=0.05, smooth=True)
            else:
                rot = (0, s * p, 0)
                nrm = Vector((s * math.sin(p), 0, math.cos(p)))
                base = Vector((cx + s * span / 2, cy, zc))
                self.box(roof_key, (slope_len, length, thick), base + nrm * (thick / 2), rot, bevel=0.02)
                self.box(snow_key, (slope_len - 0.04, length - 0.06, snow), base + nrm * (thick + snow / 2 - 0.01), rot,
                         bevel=0.05, smooth=True)
        # faitiere de neige arrondie (ferme l'encoche entre les deux pans)
        cap_r = (thick + snow) * 0.95
        if ridge_axis == "X":
            self.cyl(snow_key, cap_r, length - 0.06, (cx - (length - 0.06) / 2, cy, ridge_z + thick * 0.6), rot=(0, R(90), 0), seg=8)
        else:
            self.cyl(snow_key, cap_r, length - 0.06, (cx, cy - (length - 0.06) / 2, ridge_z + thick * 0.6), rot=(R(-90), 0, 0), seg=8)
        # pignons triangulaires
        half = (depth if ridge_axis == "X" else width) / 2
        prof = [(-half, wall_top), (half, wall_top), (0, wall_top + math.tan(p) * half)]
        wl = (width if ridge_axis == "X" else depth) - 0.02
        if ridge_axis == "X":
            # pignon dans le plan YZ : profil (x=y local) -> rotation de 90 deg autour de Z
            self.prism(gable_key, prof, wl, (cx, cy, 0), rot=(0, 0, R(90)))
        else:
            self.prism(gable_key, prof, wl, (cx, cy, 0))
        return ridge_z + thick * 0.6 + cap_r

    def window(self, x, y, z, w, h, facing="+Y", frame="WoodLight", glass="Glass", shutters=None, sill=True):
        """Fenetre sur une facade plane. (x, y) = point de la facade, z = bas de la fenetre."""
        d = 0.06
        if facing in ("+Y", "-Y"):
            s = 1 if facing == "+Y" else -1
            self.box(glass, (w, d, h), (x, y + s * d / 2, z + h / 2))
            self.box(frame, (w + 0.12, 0.05, 0.08), (x, y + s * 0.07, z + h + 0.04))
            self.box(frame, (0.06, 0.05, h), (x, y + s * 0.07, z + h / 2))  # meneau
            if sill:
                self.box(frame, (w + 0.16, 0.16, 0.06), (x, y + s * 0.08, z - 0.03))
                self.box("Snow", (w + 0.1, 0.13, 0.05), (x, y + s * 0.09, z + 0.02), bevel=0.02, smooth=True)
            if shutters:
                for sx in (-1, 1):
                    self.box(shutters, (w * 0.5, 0.04, h + 0.04), (x + sx * (w * 0.75 + 0.05), y + s * 0.05, z + h / 2))
        else:
            s = 1 if facing == "+X" else -1
            self.box(glass, (d, w, h), (x + s * d / 2, y, z + h / 2))
            self.box(frame, (0.05, w + 0.12, 0.08), (x + s * 0.07, y, z + h + 0.04))
            self.box(frame, (0.05, 0.06, h), (x + s * 0.07, y, z + h / 2))
            if sill:
                self.box(frame, (0.16, w + 0.16, 0.06), (x + s * 0.08, y, z - 0.03))
                self.box("Snow", (0.13, w + 0.1, 0.05), (x + s * 0.09, y, z + 0.02), bevel=0.02, smooth=True)
            if shutters:
                for sy in (-1, 1):
                    self.box(shutters, (0.04, w * 0.5, h + 0.04), (x + s * 0.05, y + sy * (w * 0.75 + 0.05), z + h / 2))

    # -- finalisation ----------------------------------------------------------------------------------
    def build_objects(self, collection=None, offset=(0, 0, 0), sharp_angle=40.0, clip_ground=True):
        coll = collection or bpy.context.scene.collection
        objs = []
        for key in sorted(self.bms):
            bm = self.bms[key]
            if clip_ground and any(v.co.z < -1e-4 for v in bm.verts):
                # tout ce qui passe sous le sol est coupe (jamais visible, triangles economises)
                geom = list(bm.verts) + list(bm.edges) + list(bm.faces)
                bmesh.ops.bisect_plane(bm, geom=geom, dist=1e-5, plane_co=(0, 0, 0), plane_no=(0, 0, 1), clear_inner=True)
            bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=1e-5)
            if self.recalc and key not in self.keep_normals:
                bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
            bm.normal_update()
            for e in bm.edges:
                lf = e.link_faces
                if len(lf) == 2 and lf[0].smooth and lf[1].smooth:
                    e.smooth = lf[0].normal.angle(lf[1].normal, 0.0) < R(self.sharp or sharp_angle)
                else:
                    e.smooth = len(lf) == 2 and lf[0].smooth and lf[1].smooth
            uv = bm.loops.layers.uv.verify()
            k2 = self.uv_scale.get(key.rsplit("_", 1)[-1], 1.0) / 2.0
            for f in bm.faces:
                n = f.normal
                ax = max(range(3), key=lambda i: abs(n[i]))
                for loop in f.loops:
                    c = loop.vert.co
                    if ax == 0:
                        loop[uv].uv = (c.y * k2, c.z * k2)
                    elif ax == 1:
                        loop[uv].uv = (c.x * k2, c.z * k2)
                    else:
                        loop[uv].uv = (c.x * k2, c.y * k2)
            oname = f"{self.name}_{key}"
            me = bpy.data.meshes.new(oname)
            bm.to_mesh(me)
            me.materials.append(material(key.rsplit("_", 1)[-1]))
            ob = bpy.data.objects.new(oname, me)
            ob.location = offset
            coll.objects.link(ob)
            objs.append(ob)
        return objs

def tri_count(ob):
    return sum(len(p.vertices) - 2 for p in ob.data.polygons)

def world_bbox(objs):
    mn = Vector((1e18,) * 3); mx = Vector((-1e18,) * 3)
    for ob in objs:
        mw = ob.matrix_world
        for v in ob.data.vertices:
            w = mw @ v.co
            for i in range(3):
                mn[i] = min(mn[i], w[i]); mx[i] = max(mx[i], w[i])
    return mn, mx

# ---------------------------------------------------------------------------------------------------------
# Eclairage d'apercu : soleil chaud + ciel froid (contraste signature de l'Art Bible)
def setup_render(scene, res=(640, 512), samples=16):
    scene.render.engine = "BLENDER_EEVEE"
    try:
        scene.eevee.taa_render_samples = samples
    except Exception:
        pass
    scene.render.resolution_x, scene.render.resolution_y = res
    scene.render.resolution_percentage = 100
    scene.render.image_settings.file_format = "PNG"
    scene.render.film_transparent = False
    try:
        scene.view_settings.view_transform = "Standard"
        scene.view_settings.look = "None"
    except Exception:
        pass
    world = bpy.data.worlds.new("MET_Sky")
    scene.world = world
    try:
        world.use_nodes = True
    except Exception:
        pass
    bg = world.node_tree.nodes.get("Background")
    bg.inputs["Color"].default_value = (*hex_rgb("A9C6EC"), 1.0)
    bg.inputs["Strength"].default_value = 0.9
    sun_d = bpy.data.lights.new("Sun", "SUN")
    sun_d.energy = 3.2
    sun_d.color = hex_rgb("FFE2B8")
    sun_d.angle = R(3)
    sun = bpy.data.objects.new("Sun", sun_d)
    sun.rotation_euler = (R(50), 0, R(-35))
    scene.collection.objects.link(sun)
    return sun

def add_ground(scene, size, z=0.0):
    me = bpy.data.meshes.new("Ground")
    s = size / 2
    me.from_pydata([(-s, -s, z), (s, -s, z), (s, s, z), (-s, s, z)], [], [(0, 1, 2, 3)])
    m = bpy.data.materials.new("M_Ground")
    try:
        m.use_nodes = True
    except Exception:
        pass
    b = m.node_tree.nodes.get("Principled BSDF")
    b.inputs["Base Color"].default_value = (*hex_rgb("E6EDF6"), 1)
    b.inputs["Roughness"].default_value = 0.9
    me.materials.append(m)
    ob = bpy.data.objects.new("Ground", me)
    scene.collection.objects.link(ob)
    return ob

def frame_camera(scene, mn, mx, direction=(0.75, 1.55, 0.7), lens=50, ortho=False, margin=1.15, aspect=1.25):
    c = (mn + mx) / 2
    size = (mx - mn)
    rad = max(size.length / 2, 0.3)
    d = Vector(direction).normalized()
    cam_d = bpy.data.cameras.new("Cam")
    cam_d.lens = lens
    cam_d.clip_start = max(0.01, rad / 200)
    cam_d.clip_end = rad * 50 + 100
    if ortho:
        cam_d.type = "ORTHO"
        cam_d.ortho_scale = rad * 2 * margin * max(1.0, aspect)
        dist = rad * 4
    else:
        fov = 2 * math.atan(18 / lens)  # demi-capteur 36 mm (largeur)
        fov_v = fov / aspect
        dist = rad * margin / math.sin(min(fov, fov_v) / 2)
    cam = bpy.data.objects.new("Cam", cam_d)
    cam.location = c + d * dist
    cam.rotation_euler = (-d).to_track_quat("-Z", "Y").to_euler()
    scene.collection.objects.link(cam)
    scene.camera = cam
    return cam

def render_to(scene, path):
    scene.render.filepath = path
    bpy.ops.render.render(write_still=True)

# ---------------------------------------------------------------------------------------------------------
FAMILY_FIDELITY_LUAU = {"nature": "Hull", "cliffs": "Default", "buildings": "Default", "lift": "Default", "equipment": "Default",
                        "landmarks": "Default", "pads": "Default"}

LOT_TXT = {"P1": "P1 — objets du prototype", "P2": "P2 — ambiance de station", "P3": "P3 — sommets, horizon, falaises (phase 3)",
           "P4": "P4 — idées de l'Art Bible §26, lot A, et compléments de piste (phase 3)",
           "P5": "P5 — refonte : plaques d'achat d'Émile, guidage et couvre-chefs du personnel (DEC-050, Art Bible §29)",
           "P6": "P6 — construction encadrée : plaque d'emplacement au plan d'Émile (DEC-051, Art Bible §29)",
           "P7": "P7 — cinématiques v2 : Émile, Marcel et le vieux siège du télésiège d'Émile (écarts E2 et E4)",
           "P8": "P8 — construction encadrée B6 : les 4 petits endroits (point photo, casiers, luge des enfants, vin chaud)",
           "P9": "P9 — PNJ modélisés : 4 archétypes de visiteurs (skieur, enfant, touriste, expert) et Léa à l'accueil",
           "V1": "V1 — paliers visuels (DEC-056) : versions 2 des petits endroits, du panneau d'accueil et du garage, garage v3, fanions v1 à v3",
           "V10": "V1-0 — contenu V1 (DEC-066) : école de ski, terrain des débutants, bar d'altitude, cabane dans les arbres, "
                  "hôtel (étapes de chantier, boîte commune `_Anchor` ; fiches d'import dans `docs/reports/import-v1-*.md`), "
                  "moniteur et inspecteur du Guide des Neiges",
           "GC": "GC — grand chalet du sommet (DEC-057) : blocs 1 à 3, échafaudage et tas (`tools/blender/model_summit_chalet.py` ; "
                 "taille des blocs = géométrie visible, boîte d'import commune 64 × 48 × 48)"}


def write_catalogue(root, catalog):
    """Index lisible assets/models/CATALOGUE.md a partir de catalog.json (genere, ne pas editer a la main)."""
    NL = chr(10)
    rows = ["# Catalogue du kit visuel (généré par `tools/blender/build_assets.py` et `tools/blender/model_summit_chalet.py`)" + NL,
            "Statut de tous les objets : **généré + exporté + FBX relu dans Blender** ; l'état d'import dans Studio est donné par chaque fiche.",
            "Taille attendue dans Studio = X × Y (hauteur) × Z, en studs (1 stud = 0,28 m). Fiche détaillée : colonne « Fiche ». "
            "Après import : `tools/blender/apply_palette_studio.luau` (matières, couleurs, collisions)." + NL]
    for lt in LOT_TXT:
        items_l = [(k, v) for k, v in catalog.items() if v["lot"] == lt]
        if not items_l:
            continue
        rows.append(f"## {LOT_TXT[lt]} ({len(items_l)} objets)" + NL)
        rows.append("| Objet | Modèle | Triangles / budget | MeshParts | Size Studio (studs) | Fiche | Contrôle |" + NL + "|---|---|---|---|---|---|---|")
        for k, v in items_l:
            dx, dy, dz = v["dims_studs"]
            rows.append(f"| {v['title']} | `{v['name']}` | {v['triangles']} / {v['budget']} | {v['parts']} | "
                        f"{str(dx).replace('.', ',')} × {str(dz).replace('.', ',')} × {str(dy).replace('.', ',')} | "
                        f"[{os.path.basename(v['fiche'])}]({v['fiche'].replace('assets/models/', '')}) | {v['check']} |")
        rows.append("")
    with open(os.path.join(root, "assets", "models", "CATALOGUE.md"), "w", encoding="utf-8") as f:
        f.write(NL.join(rows) + NL)


def write_luau(path):
    """Genere tools/blender/apply_palette_studio.luau a partir de PALETTE et REGISTRY (source unique)."""
    L = ["--!strict",
         "-- apply_palette_studio.luau : GÉNÉRÉ par tools/blender/build_assets.py depuis met_kit.PALETTE (ne pas éditer à la main).",
         "-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.",
         "-- Usage (le propriétaire, dans MET_Sandbox) : sélectionner le ou les Models importés par le 3D Importer, puis coller ce",
         "-- fichier dans la barre de commande de Studio et valider. Chaque MeshPart nommée <Modèle>_<Clé> reçoit Material, Color,",
         "-- Anchored, CanTouch = false, CanCollide et CollisionFidelity. Annulable par Ctrl+Z (un seul pas d'historique).",
         "-- Statut : généré, NON exécuté dans Studio à ce jour.",
         "local Selection = game:GetService(\"Selection\")",
         "local ChangeHistoryService = game:GetService(\"ChangeHistoryService\")",
         "",
         "type Entry = { material: string, color: string, collide: boolean }",
         "local PALETTE: { [string]: Entry } = {"]
    for key, (hx, rbx, _, _, coll, use) in PALETTE.items():
        L.append(f"\t{key} = {{ material = \"{rbx}\", color = \"{hx}\", collide = {'true' if coll else 'false'} }}, -- {use}")
    L.append("}")
    L.append("")
    L.append("-- Modèles sans aucune collision (décor fin, horizon) et fidélité de collision par famille (Box sinon).")
    L.append("local NO_COLLIDE: { [string]: boolean } = {")
    for v in REGISTRY.values():
        if v["collide_all"] is False:
            L.append(f"\t{v['name']} = true,")
    for name in EXTRA_NO_COLLIDE:
        L.append(f"\t{name} = true, -- grand chalet : collisions par Parts simples (finish_summit_chalet_studio.luau)")
    L.append("}")
    L.append("local FIDELITY: { [string]: Enum.CollisionFidelity } = {")
    for v in REGISTRY.values():
        fam = FAMILY_FIDELITY_LUAU.get(v["family"])
        if fam and v["collide_all"] is not False:
            L.append(f"\t{v['name']} = Enum.CollisionFidelity.{fam},")
    L.append("}")
    L += ["",
          "-- Matière lue par son nom (repli SmoothPlastic si une matière n'existe pas dans cette version de Studio).",
          "local function materialOf(name: string): Enum.Material",
          "\tlocal ok, value = pcall(function()",
          "\t\treturn (Enum.Material :: any)[name]",
          "\tend)",
          "\treturn if ok and value then value else Enum.Material.SmoothPlastic",
          "end",
          "",
          "local recording = ChangeHistoryService:TryBeginRecording(\"MET : palette du kit\")",
          "local done, unknown = 0, {} :: { string }",
          "for _, root in Selection:Get() do",
          "\tlocal parts = root:GetDescendants()",
          "\ttable.insert(parts, root)",
          "\tfor _, inst in parts do",
          "\t\tif inst:IsA(\"MeshPart\") then",
          "\t\t\tlocal model, key = string.match(inst.Name, \"^(.+)_(%a+)$\")",
          "\t\t\tlocal entry = if key then PALETTE[key] else nil",
          "\t\t\tif entry and model then",
          "\t\t\t\tinst.Material = materialOf(entry.material)",
          "\t\t\t\tinst.Color = Color3.fromHex(entry.color)",
          "\t\t\t\tinst.Anchored = true",
          "\t\t\t\tinst.CanTouch = false",
          "\t\t\t\tlocal collide = entry.collide and not NO_COLLIDE[model]",
          "\t\t\t\tinst.CanCollide = collide",
          "\t\t\t\tinst.CanQuery = collide",
          "\t\t\t\tif collide then",
          "\t\t\t\t\tinst.CollisionFidelity = FIDELITY[model] or Enum.CollisionFidelity.Box",
          "\t\t\t\tend",
          "\t\t\t\tdone += 1",
          "\t\t\telse",
          "\t\t\t\ttable.insert(unknown, inst:GetFullName())",
          "\t\t\tend",
          "\t\telseif inst:IsA(\"BasePart\") then",
          "\t\t\tinst.Anchored = true",
          "\t\tend",
          "\tend",
          "end",
          "if recording then",
          "\tChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)",
          "end",
          "print(`[MET] Palette appliquée à {done} MeshPart(s) ; sans clé reconnue : {#unknown}`)",
          "for _, name in unknown do",
          "\twarn(`[MET] Clé de palette inconnue : {name}`)",
          "end",
          ""]
    with open(path, "w", encoding="utf-8") as f:
        f.write("\n".join(L))
