# model_chest_arena.py : ARENE D'OUVERTURE DES COFFRES « grotte de glace » + 7 COFFRES DE RARETE (DEC-133, 2026-12-10).
# Proprietaire : art-blender-artist. Blender 5.3 headless, rien a la main.
# Usage : blender --background --factory-startup --python tools/blender/model_chest_arena.py -- <racine> [--no-render]
# Produit :
#   assets/blender/chest_arena/chest_arena.blend
#   assets/models/chest_arena/arena_cave_a.fbx    -> MET_ChestArena_Cave_A   (grotte, socle hexagonal, arches, halo...)
#   assets/models/chest_arena/arena_plinth_a.fbx  -> MET_ChestArena_Plinth_A (petit socle flottant d'un objet, clone N fois)
#   assets/models/chest_arena/chest_kit_a.fbx     -> MET_ChestArena_ChestKit_A (corps commun + ornements des 7 raretes)
#   planches assets/models/chest_arena/*.png, resume chest_arena_summary.json,
#   tools/blender/finish_arene_coffres_studio.luau, docs/reports/import-arene-coffres-<date>.md
#
# Idees directrices (DEC-133) : camera FIXE face au socle (facade +Y Blender = -Z Roblox) ; tout ce qui est vu est dans le
# cone de la camera ; la grotte est FERMEE (coque a normales vers l'interieur) pour que la lumiere de la carte n'entre pas ;
# les pieces qui prennent la couleur de la rarete sont des Neon separees (`Rarity`), recolorees par le code ; la variante
# Limited (obsidienne) reutilise les MEMES maillages : seule la finition change couleurs et matieres (table LOOKS).
# Coffres : MEME gabarit pour les 7 raretes (corps, couvercle, ferrures, lueur partages = memes MeshId une fois clones),
# ornements par palier dans le meme FBX ; la finition Studio assemble les 7 Models (contrat ChestOpening : Base, Lid,
# Hinge, Glow). Aucun texte, logo ni marque (DEC-050).
import bpy, sys, os, math, json, random
from mathutils import Vector, Matrix

HERE = os.path.dirname(os.path.abspath(__file__))
if HERE not in sys.path:
    sys.path.insert(0, HERE)
import met_kit as K
from met_kit import R
import village_kit as V
import kit_sheet as S

U = V.U
CAT = "chest_arena"
FOLDER = "ChestArena"
ARENA = "MET_ChestArena_Cave_A"
PLINTH = "MET_ChestArena_Plinth_A"
KIT = "MET_ChestArena_ChestKit_A"
GLOW_REST = "16171D"
LID_OPEN_DEG = 105
BUDGET_ARENA = 20000          # V2 (designs du createur, 2026-12-10)
BUDGET_CHEST = 2500

# ---------------------------------------------------------------------------------------------------------
# Cles de matiere (une par MeshPart). Valeurs = look « glace » par defaut ; LOOKS donne glace / obsidienne.
KEYS = {
    "CaveIce": ("7BB1DA", "Glacier", 0.25, 0.0, False, "coque de la grotte de glace (normales vers l'interieur)"),
    "FloorIce": ("A9D2EE", "Ice", 0.10, 0.0, False, "sol de glace polie de l'arene"),
    "DeepIce": ("6FB2E0", "Ice", 0.15, 0.0, False, "arches, colonnes et incrustations de glace profonde"),
    "ClearIce": ("CFF1FF", "Glass", 0.05, 0.0, False, "stalactites, cristaux, eclats flottants (verre translucide)"),
    "PedStone": ("2C3A55", "Slate", 0.80, 0.0, False, "pierre bleu nuit des socles"),
    "PedIce": ("D6F4FF", "Glass", 0.05, 0.0, False, "dalle de glace translucide des socles (la lueur passe dessous)"),
    "Rarity": ("7FE6FF", "Neon", 0.30, 0.0, False, "lueur de la rarete (couleur posee par le code)"),
    "CrystalGlow": ("7FE9FF", "Neon", 0.30, 0.0, False, "cristaux lumineux, sources des lumieres de contre-jour"),
    "Gem": ("46B4FF", "Neon", 0.20, 0.0, False, "gemmes des coffres (couleur par rarete)"),
    "Crystal": ("9EE3FF", "Glass", 0.10, 0.0, False, "cimier de cristaux du coffre Epique"),
    "Gold": ("F2C14E", "Foil", 0.15, 1.0, False, "ornements d'or des coffres"),
    "Ember": ("FF4A26", "Neon", 0.30, 0.0, False, "veines et flammes lumineuses du coffre Mythique"),
    "Aurora": ("F0C85A", "Neon", 0.30, 0.0, False, "aura arc-en-ciel du coffre Divin (teinte animee par le code)"),
    "Obsidian": ("1C1726", "Glass", 0.05, 0.0, False, "eclats d'obsidienne du coffre Limited"),
    "Iris": ("4B2A7A", "Neon", 0.30, 0.0, False, "lisere irise du coffre Limited (teinte animee par le code)"),
    "DaisIce": ("A9D6EF", "Glacier", 0.20, 0.0, False, "gradins de glace du socle central (V2)"),
    "Filet": ("E8B84A", "Foil", 0.15, 1.0, False, "filets d'or du socle central (violet lumineux en obsidienne)"),
    "Rune": ("8FE8FF", "Neon", 0.30, 0.0, False, "runes et cercles lumineux au sol et sur le cadre (pieces plates)"),
    "Vein": ("E6F7FF", "Glass", 0.10, 0.0, False, "fissures de givre (glace) / veines violettes (obsidienne), plates"),
    "Shaft": ("FFF1C9", "Neon", 0.30, 0.0, False, "rayons de lumiere tombant du plafond (tres transparents)"),
    "GoldGlow": ("FFD36A", "Neon", 0.30, 0.0, False, "aretes lumineuses du cadre hexagonal (or / violet en obsidienne)"),
}
S.register_keys(KEYS)


def look(hexc, mat, transp=0.0, refl=0.0):
    return dict(color=hexc, material=mat, transparency=transp, reflectance=refl)


# Arene : look par cle (glace / obsidienne). Les memes MeshParts, recolorees par la finition.
# V2 (designs 01 a 03 du createur) : gradins de glace claire a filets d'or, cadre hexagonal d'or, runes au sol,
# fissures de givre (glace) / veines violettes lumineuses (obsidienne), rayons de lumiere, socles de pierre grise.
ARENA_LOOKS = {
    "Ice": {
        "CaveIce": look("7BB1DA", "Glacier"),
        "FloorIce": look("A9D2EE", "Ice", 0.0, 0.05),
        "DeepIce": look("6FB2E0", "Ice"),
        "ClearIce": look("CFF1FF", "Glass", 0.3),
        "PedStone": look("9AA8B6", "Slate"),
        "PedIce": look("D6F4FF", "Glass", 0.35),
        "Rarity": look("7FE6FF", "Neon"),
        "CrystalGlow": look("7FE9FF", "Neon"),
        "Snow": look("EAF2FB", "Snow"),
        "DaisIce": look("8CC4E8", "Glacier"),
        "Gold": look("E8B84A", "Foil", 0.0, 0.1),
        "Filet": look("E8B84A", "Foil", 0.0, 0.1),
        "Rune": look("8FE8FF", "Neon"),
        "Vein": look("E6F7FF", "Glass", 0.6),
        "Shaft": look("FFF1C9", "Neon", 0.86),
        "GoldGlow": look("FFD36A", "Neon"),
    },
    "Obsidian": {
        "CaveIce": look("1A1622", "Glass", 0.0, 0.1),
        "FloorIce": look("0E0C13", "Glass", 0.0, 0.25),
        "DeepIce": look("241B36", "Glass", 0.0, 0.2),
        "ClearIce": look("3B2A5E", "Glass", 0.25),
        "PedStone": look("16131C", "Basalt"),
        "PedIce": look("2A1E46", "Glass", 0.3),
        "Rarity": look("9B5CFF", "Neon"),
        "CrystalGlow": look("A46BFF", "Neon"),
        "Snow": look("2E2838", "Slate"),
        "DaisIce": look("17131F", "Glass", 0.0, 0.25),
        "Gold": look("C9A04A", "Foil", 0.0, 0.1),
        "Filet": look("9B5CFF", "Neon"),
        "Rune": look("B07CFF", "Neon"),
        "Vein": look("9B5CFF", "Neon"),
        "Shaft": look("B48CFF", "Neon", 0.86),
        "GoldGlow": look("B07CFF", "Neon"),
    },
}

# Coffres V2 (designs 04 a 11 du createur) : meme gabarit pour les 7 (voute haute et creuse, ferrures rivetees,
# plaques d'angle a clou de gemme, moraillon en ecusson, serrure, poignees en anneau, lisere lumineux), ornements
# par palier. Les gravures (montagnes, sapins, volutes) et les fissures sont des pieces PLATES (2 triangles par trait).
SHARED = ["Body", "Lid", "Trim", "LidTrim", "Glow", "Seam", "Stud"]
RARITY_ORDER = ["Common", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Limited"]
RARITY_FR = {"Common": "Commun", "Rare": "Rare", "Epic": "Épique", "Legendary": "Légendaire", "Mythic": "Mythique",
             "Divine": "Divin", "Limited": "Limited"}
# couleur de la rarete (Config/Rarities, Art Bible §47) : lisere, lueur du coffre ouvert, halo, socle
RARITY_HEX = {"Common": "60BA60", "Rare": "4682DC", "Epic": "9650C8", "Legendary": "E2B03C", "Mythic": "E8343F",
              "Divine": "F0C85A", "Limited": "7A4AD0"}
TIER_PARTS = {
    "Common": ["Engrave", "HaspGem"],
    "Rare": ["Engrave", "HaspGem", "RareBase", "RareLid"],
    "Epic": ["Engrave", "Gem", "GemSet", "EpicBase", "EpicLid"],
    "Legendary": ["Engrave", "Gem", "GemSet", "Scroll", "LegLid"],
    "Mythic": ["Gem", "GemSet", "MythBase", "MythVein", "MythLid", "MythLidVein"],
    "Divine": ["Engrave", "Gem", "GemSet", "Scroll", "DivBase", "DivLid", "DivLidAura"],
    "Limited": ["Engrave", "Gem", "GemSet", "LimBase", "LimLid", "LimIris"],
}
LID_GROUPS = {"Lid", "LidTrim", "HaspGem", "RareLid", "EpicLid", "LegLid", "MythLid", "MythLidVein", "DivLid",
              "DivLidAura", "LimLid"}
# teinte animee par le code (un seul script client, Art Bible §47.3 / §55.3) : Rainbow = 7 cles de l'arc-en-ciel dore,
# Chameleon = violet, sarcelle, vert, cuivre
COLOR_CYCLE = {("Divine", "DivLidAura"): "Rainbow", ("Divine", "Gem"): "Rainbow", ("Divine", "Seam"): "Rainbow",
               ("Limited", "LimIris"): "Chameleon", ("Limited", "Gem"): "Chameleon", ("Limited", "Seam"): "Chameleon"}


def _iron(body, trim, stud, extra):
    d = {"Body": body, "Lid": body, "Trim": trim, "LidTrim": trim, "Stud": stud}
    d.update(extra)
    return d


CHEST_LOOKS = {
    "Common": _iron(look("8A5A34", "Wood"), look("3A3D44", "Metal"), look("2A2D33", "Metal"),
                    {"Engrave": look("5A3A20", "Wood"), "HaspGem": look("3CCB6A", "Neon")}),
    "Rare": _iron(look("5E646D", "Metal"), look("2E3238", "Metal"), look("4AA8FF", "Neon"),
                  {"Engrave": look("A3ACB8", "Metal"), "HaspGem": look("4AA8FF", "Neon"),
                   "RareBase": look("2E3238", "Metal"), "RareLid": look("2E3238", "Metal")}),
    "Epic": _iron(look("6A44C0", "Marble", 0.0, 0.1), look("CDEEFF", "Ice"), look("B07CFF", "Neon"),
                  {"Engrave": look("E6F6FF", "Ice"), "Gem": look("B36BFF", "Neon"), "GemSet": look("CDEEFF", "Ice"),
                   "EpicBase": look("9EE3FF", "Glass", 0.1, 0.2), "EpicLid": look("9EE3FF", "Glass", 0.1, 0.2)}),
    "Legendary": _iron(look("D4A238", "Metal"), look("A8761E", "Metal"), look("FFB020", "Neon"),
                       {"Engrave": look("F2C14E", "Foil"), "Gem": look("FFB020", "Neon"), "GemSet": look("F2C14E", "Foil"),
                        "Scroll": look("F2C14E", "Foil"), "LegLid": look("F2C14E", "Foil")}),
    "Mythic": _iron(look("8A2418", "CrackedLava"), look("3A3533", "Metal"), look("FF2D2D", "Neon"),
                    {"Gem": look("FF2D2D", "Neon"), "GemSet": look("3A3533", "Metal"), "MythBase": look("D9A441", "Metal"),
                     "MythVein": look("FF6A1A", "Neon"), "MythLid": look("FF5A2A", "Neon"),
                     "MythLidVein": look("FF6A1A", "Neon")}),
    "Divine": _iron(look("F5F1E8", "SmoothPlastic", 0.0, 0.15), look("EFD488", "Metal"), look("F6DE95", "Foil"),
                    {"Engrave": look("EFD488", "Foil"), "Gem": look("CDB8EE", "Neon"), "GemSet": look("F6DE95", "Foil"),
                     "Scroll": look("EFD488", "Foil"), "DivBase": look("F6DE95", "Foil"), "DivLid": look("F7E7B4", "Foil"),
                     "DivLidAura": look("F0C85A", "Neon")}),
    "Limited": _iron(look("15121E", "Glass", 0.0, 0.3), look("1B1A20", "Metal"), look("DFF3FF", "Neon"),
                     {"Engrave": look("B4C3F0", "SmoothPlastic"), "Gem": look("0F6B6B", "Neon"),
                      "GemSet": look("D9A93A", "Foil"), "LimBase": look("1C1726", "Glass", 0.0, 0.35),
                      "LimLid": look("1C1726", "Glass", 0.0, 0.35), "LimIris": look("4B2A7A", "Neon")}),
}
# lueur interieure (Glow) : PointLight LidLight posee par la finition ; Divin et Limited plus forts (DEC-133 point 4)
LIDLIGHT = {"Common": (1.0, 8), "Rare": (1.5, 9), "Epic": (2.0, 10), "Legendary": (2.5, 12), "Mythic": (3.0, 13),
            "Divine": (4.0, 16), "Limited": (4.0, 16)}

# ---------------------------------------------------------------------------------------------------------
# Disposition de l'arene (studs Blender ; +Y = vers la camera = -Z Roblox)
R0, H0 = 30.0, 22.0            # rayon et hauteur de la grotte
PED_TOP = 1.7                  # dessus du socle hexagonal (le coffre se pose ici)
RING_R, RING_N = 10.0, 10      # cercle des petits socles (rayon propose ; 8 a 12 socles possibles)
PLINTH_Z = 0.0                 # V2 : socles de pierre poses au sol (design 02), l'objet flotte au-dessus
PLINTH_H = 1.9
ITEM_FLOAT = 0.55              # hauteur de l'objet tire au-dessus du dessus du socle (repere ItemSpot)
HALO_C = (0.0, -15.0, 9.9)
CAM_START = ((0.0, 22.5, 11.5), (0.0, 0.0, 3.6), 50)
CAM_ZOOM = ((0.0, RING_R + 6.8, 5.6), (0.0, RING_R, PLINTH_Z + PLINTH_H + 0.9), 34)
CAM_CHEST = ((0.0, 11.0, 7.0), (0.0, 0.0, PED_TOP + 2.2), 45)


def floor_z(r):
    return 0.0 if r <= 22.0 else 0.9 * ((r - 22.0) / 12.0) ** 2


def shell_pt(th, e):
    n = 1 + 0.07 * math.sin(5 * th + 1.3) * math.cos(1.5 * e) + 0.045 * math.sin(11 * th + 2.0 + 3 * e) \
        + 0.025 * math.sin(17 * th + 5 * e)
    rh = R0 * math.cos(e) * n
    z = H0 * math.sin(e) * (1 + 0.05 * math.sin(7 * th + 4 * e))
    return Vector((rh * math.cos(th), rh * math.sin(th), z))


def hull_pts(a, key, pts):
    return a.hull(key, [tuple(p) for p in pts])


def frame_to(base, direction, twist=0.0):
    d = Vector(direction).normalized()
    q = d.to_track_quat("Z", "Y")
    return Matrix.Translation(Vector(base)) @ q.to_matrix().to_4x4() @ Matrix.Rotation(twist, 4, "Z")


def crystal(a, key, base, direction, r, L, tip=0.35, seg=6, taper=0.85, twist=0.0):
    """Cristal hexagonal a pointe (enveloppe convexe : pas de faces internes)."""
    M = frame_to(base, direction, twist)
    pts = []
    for i in range(seg):
        t = 2 * math.pi * i / seg
        pts.append(M @ Vector((r * math.cos(t), r * math.sin(t), 0.0)))
        pts.append(M @ Vector((r * taper * math.cos(t), r * taper * math.sin(t), L * (1 - tip))))
    pts.append(M @ Vector((0, 0, L)))
    return hull_pts(a, key, pts)


def bipyramid(a, key, c, direction, r, h_up, h_down, seg=6, twist=0.0, flat=1.0):
    M = frame_to(c, direction, twist)
    pts = [M @ Vector((r * math.cos(2 * math.pi * i / seg), flat * r * math.sin(2 * math.pi * i / seg), 0.0))
           for i in range(seg)]
    pts += [M @ Vector((0, 0, h_up)), M @ Vector((0, 0, -h_down))]
    return hull_pts(a, key, pts)


def ring_xz(a, key, c, r, w, t, n=16, y=None):
    """Anneau vertical (plan XZ, face vers +Y) fait de n poutres."""
    cx, cy, cz = c
    pts = [Vector((cx + r * math.cos(2 * math.pi * i / n), cy, cz + r * math.sin(2 * math.pi * i / n))) for i in range(n)]
    for i in range(n):
        a.beam(key, tuple(pts[i]), tuple(pts[(i + 1) % n]), t, w)


def hex_prism(a, key, r, z0, z1, rtop=None, twist=0.0):
    return a.cone(key, r, z1 - z0, (0, 0, z0), seg=6, smooth=False, rtop=rtop if rtop else r, twist=twist)


def hex_pts(r, z, twist=0.0):
    return [Vector((r * math.cos(twist + math.pi * i / 3), r * math.sin(twist + math.pi * i / 3), z)) for i in range(6)]


# Runes inventees pour le jeu (traits simples, aucune ecriture reelle ni logo) : (u, v) dans [-1, 1]
GLYPHS = [
    [((0, -1), (0, 1)), ((0, 1), (0.7, 0.4))],
    [((0, -1), (0, 1)), ((0, 0.4), (0.7, -0.1)), ((0, -0.2), (0.7, -0.7))],
    [((-0.6, -1), (0, 1)), ((0, 1), (0.6, -1))],
    [((-0.6, 1), (0, -1)), ((0, -1), (0.6, 1))],
    [((0, -1), (0, 1)), ((-0.6, 0.5), (0.6, -0.5))],
    [((-0.5, 0), (0, 1)), ((0, 1), (0.5, 0)), ((0.5, 0), (0, -1)), ((0, -1), (-0.5, 0))],
    [((-0.5, -1), (-0.5, 1)), ((-0.5, 1), (0.5, 0.3)), ((-0.5, 0.2), (0.5, -0.5))],
    [((0, -1), (0, 1)), ((0, 0.2), (-0.6, 0.8)), ((0, 0.2), (0.6, 0.8))],
    [((-0.6, -1), (-0.6, 1)), ((0.6, -1), (0.6, 1)), ((-0.6, 1), (0.6, -1))],
]


def glyph(a, key, c, tu, tv, nrm, su, sv, w, idx):
    """Rune plate centree en c (tu : largeur, tv : hauteur, nrm : face visible)."""
    c, tu, tv = Vector(c), Vector(tu), Vector(tv)
    for (p, q) in GLYPHS[idx % len(GLYPHS)]:
        ribbon(a, key, [c + tu * (p[0] * su) + tv * (p[1] * sv), c + tu * (q[0] * su) + tv * (q[1] * sv)], w, nrm)


def flat_ring(a, key, r0, r1, n=64, z=0.025):
    for i in range(n):
        t0, t1 = 2 * math.pi * i / n, 2 * math.pi * (i + 1) / n
        S.quad(a, key, [(r0 * math.cos(t0), r0 * math.sin(t0), z), (r1 * math.cos(t0), r1 * math.sin(t0), z),
                        (r1 * math.cos(t1), r1 * math.sin(t1), z), (r0 * math.cos(t1), r0 * math.sin(t1), z)], (0, 0, 1))


# =========================================================================================================
# 1. ARENE
def b_arena(a):
    rng = random.Random(133)
    markers = {}
    # --- coque de la grotte (normales vers l'interieur, surface ouverte en bas) ---
    a.group = "Shell"
    nseg, nring = 40, 11
    verts, faces = [], []
    rows = []
    for j in range(nring):
        e = (math.pi / 2) * 0.95 * j / (nring - 1)
        row = []
        for i in range(nseg):
            th = 2 * math.pi * i / nseg
            row.append(len(verts))
            verts.append(tuple(shell_pt(th, e)))
        rows.append(row)
    top = len(verts)
    verts.append((0.0, 0.0, H0 * 1.02))
    for j in range(nring - 1):
        for i in range(nseg):
            i2 = (i + 1) % nseg
            faces.append((rows[j][i], rows[j + 1][i], rows[j + 1][i2], rows[j][i2]))
    for i in range(nseg):
        faces.append((rows[-1][(i + 1) % nseg], rows[-1][i], top))
    a.faces("CaveIce", verts, faces)
    a.keep_normals.add("Shell_CaveIce")

    # --- sol (disque ouvert, normales vers le haut), legere cuvette contre les parois ---
    a.group = "Floor"
    radii = [1.0, 4.3, 6.4, 8.5, 11.0, 13.0, 16.0, 19.5, 23.0, 27.0, 31.0, 35.5]
    nseg_f = 48
    verts, faces, rows = [(0.0, 0.0, 0.0)], [], []
    for r in radii:
        row = []
        for i in range(nseg_f):
            th = 2 * math.pi * i / nseg_f
            row.append(len(verts))
            verts.append((r * math.cos(th), r * math.sin(th), floor_z(r)))
        rows.append(row)
    for i in range(nseg_f):
        faces.append((0, rows[0][i], rows[0][(i + 1) % nseg_f]))
    for k in range(len(radii) - 1):
        for i in range(nseg_f):
            i2 = (i + 1) % nseg_f
            faces.append((rows[k][i], rows[k + 1][i], rows[k + 1][i2], rows[k][i2]))
    a.faces("FloorIce", verts, faces)
    a.keep_normals.add("Floor_FloorIce")

    # --- socle central V2 (designs 02 et 03) : 3 gradins de glace claire, filets d'or, dalle translucide, escalier ---
    a.group = "Pedestal"
    STEPS = ((6.4, 0.0, 0.5), (5.5, 0.5, 1.0), (4.6, 1.0, 1.42))
    for (r, z0, z1) in STEPS:
        hex_prism(a, "DaisIce", r, z0, z1, rtop=r - 0.08)
    hex_prism(a, "PedIce", 4.3, 1.42, PED_TOP)
    ap = 6.4 * math.cos(R(30))
    for k in range(3):
        a.bx("DaisIce", (-1.5, ap - 0.4, 0.0), (1.5, ap + 1.5 - 0.5 * k, 0.17 * (k + 1)))
    markers["ChestSpot"] = ((0.0, 0.0, PED_TOP), (0.0, 1.0, 0.0))
    markers["PedestalLight"] = ((0.0, 0.0, 1.0), None)
    markers["BurstOrigin"] = ((0.0, 0.0, PED_TOP + 3.0), (0.0, 0.0, 1.0))

    a.group = "Filet"

    def hex_band(r_in, r_out, z, hgt=0.05):
        p0, p1 = hex_pts(r_in, z), hex_pts(r_out, z)
        for i in range(6):
            j = (i + 1) % 6
            q = [p0[i], p0[j], p1[j], p1[i]]
            hull_pts(a, "Filet", q + [v + Vector((0, 0, hgt)) for v in q])
    for (r, z0, z1) in STEPS:
        rt = r - 0.08
        hex_band(rt - 0.22, rt + 0.03, z1 - 0.01)
    hex_band(4.05, 4.36, PED_TOP - 0.01)
    hex_band(6.9, 7.25, 0.0, hgt=0.04)
    for k in range(3):                                                 # chevrons d'or sur les marches
        y, z = ap + 1.5 - 0.5 * k - 0.12, 0.17 * (k + 1) + 0.015
        for s in (-1, 1):
            a.beam("Filet", (s * 0.32, y - 0.22, z), (0.0, y, z), 0.08, 0.03)
    for s in (-1, 1):                                                  # grand chevron au sol devant l'escalier
        a.beam("Filet", (s * 0.8, ap + 2.6, 0.02), (0.0, ap + 2.0, 0.02), 0.16, 0.04)

    # --- lueur de rarete : plaque sous la dalle, incrustations « trait - losange - trait » du 2e gradin ---
    a.group = "PedGlow"
    hex_prism(a, "Rarity", 4.1, 1.37, 1.43)
    for i in range(6):
        th = R(30 + 60 * i)
        n = Vector((math.cos(th), math.sin(th), 0))
        tg = Vector((-math.sin(th), math.cos(th), 0))
        c = n * ((5.5 - 0.04) * math.cos(R(30)) + 0.02) + Vector((0, 0, 0.75))
        if i == 1:      # face avant : l'escalier la cache en partie, losange seul plus haut
            c = c + Vector((0, 0, 0.0))
        for s in (-1, 1):
            a.beam("Rarity", tuple(c + tg * s * 0.45), tuple(c + tg * s * 1.75), 0.07, 0.06)
        bipyramid(a, "Rarity", tuple(c), n, 0.2, 0.06, 0.02, seg=4)

    # --- cercle de runes au sol (pieces PLATES Neon : 2 triangles par trait) ---
    a.group = "Runes"
    for (r0, r1) in ((8.12, 8.2), (8.72, 8.8), (11.2, 11.28), (11.8, 11.88)):
        flat_ring(a, "Rune", r0, r1, n=64)
    gi = 0
    for (rc, n_g) in ((8.46, 54), (11.54, 74)):
        for i in range(n_g):
            th = 2 * math.pi * i / n_g + 0.03
            rad = Vector((math.cos(th), math.sin(th), 0))
            tg = Vector((-math.sin(th), math.cos(th), 0))
            glyph(a, "Rune", rad * rc + Vector((0, 0, 0.03)), tg, rad, (0, 0, 1), 0.12, 0.17, 0.045, i * 7 + gi)
        gi += 3
    for i in range(12):                                                # graduations entre le cadre d'or et le cercle
        th = math.pi * i / 6
        rad = Vector((math.cos(th), math.sin(th), 0))
        ribbon(a, "Rune", [rad * 7.45 + Vector((0, 0, 0.03)), rad * 7.95 + Vector((0, 0, 0.03))], 0.07, (0, 0, 1))
    markers["RingCenter"] = ((0.0, 0.0, PLINTH_Z), None)
    for k in range(RING_N):
        th = math.pi / 2 + 2 * math.pi * k / RING_N        # Slot_01 devant (vers la camera), puis sens trigo vu de dessus
        markers[f"Slot_{k + 1:02d}"] = ((RING_R * math.cos(th), RING_R * math.sin(th), PLINTH_Z), (0.0, 1.0, 0.0))
    markers["WinSlot"] = markers["Slot_01"]

    # --- barres de glace profonde autour du cercle + arches de blocs de glace (Frame, DeepIce) ---
    a.group = "Frame"
    for i in range(12):
        th = math.pi * i / 6 + R(15)
        u = Vector((math.cos(th), math.sin(th), 0))
        a.beam("DeepIce", tuple(u * 12.3 + Vector((0, 0, 0.04))), tuple(u * 14.2 + Vector((0, 0, 0.04))), 0.34, 0.08)
    veins = []

    def arch(c, u, S_, Hh, w, seed):
        rr = random.Random(seed)
        c, u = Vector(c), Vector(u).normalized()
        m = 16
        pts = []
        for i in range(m + 1):
            s = -S_ + 2 * S_ * i / m
            z = Hh * max(0.0, 1 - (s / S_) ** 2) ** 0.62
            pts.append(c + u * s + Vector((0, 0, z)))
        side_ = u.cross(Vector((0, 0, 1)))
        vein = []
        for i in range(m):
            p0, p1 = pts[i], pts[i + 1]
            tdir = (p1 - p0).normalized()
            nrm = side_.cross(tdir).normalized()
            ww = w * rr.uniform(0.8, 1.3)
            chunk = []
            for q, f in ((p0 - tdir * 0.25, 1.0), (p1 + tdir * 0.25, 0.9)):
                for a_ in range(5):
                    ang = 2 * math.pi * a_ / 5 + rr.uniform(-0.4, 0.4)
                    rad = ww * 0.55 * f * rr.uniform(0.75, 1.2)
                    chunk.append(q + side_ * math.cos(ang) * rad + nrm * math.sin(ang) * rad * 1.15)
            hull_pts(a, "DeepIce", chunk)
            mid = (p0 + p1) / 2
            fc = Vector((-mid.x, -mid.y, 0)).normalized()
            fp = (fc - tdir * fc.dot(tdir)).normalized()
            ext = max((q - mid).dot(fp) for q in chunk)
            vein.append(mid + fp * ext * 0.85 + nrm * rr.uniform(-0.25, 0.25) * ww)
            if i % 3 == 1 and 0.15 < i / m < 0.85:
                g_ = a.group
                a.group = "Spikes"
                crystal(a, "ClearIce", (p0 + p1) / 2 - nrm * ww * 0.35, -nrm + Vector((0, 0, -1.5)),
                        rr.uniform(0.18, 0.3), rr.uniform(1.0, 2.2), tip=0.8, seg=5, taper=0.7)
                a.group = g_
        veins.append(vein)
        for s in (-1, 1):
            foot = c + u * s * S_
            for k in range(3):
                d = Vector((rr.uniform(-0.35, 0.35), rr.uniform(-0.35, 0.35), 1.0)) + u * s * 0.25
                crystal(a, "DeepIce", foot + side_ * rr.uniform(-0.8, 0.8) + u * s * rr.uniform(-0.6, 0.6)
                        + Vector((0, 0, floor_z(foot.length) - 0.3)), d, rr.uniform(0.9, 1.4), rr.uniform(3.5, 6.0))
        return pts

    arch((0.0, -17.0, 0.0), (1, 0, 0), 12.5, 17.0, 1.6, 7)
    for sx in (-1, 1):
        th = R(-90 + sx * 60)
        c = (16.0 * math.cos(th), 16.0 * math.sin(th), 0.0)
        arch(c, (-math.sin(th), math.cos(th), 0.0), 8.0, 13.5, 1.3, 11 + sx)

    # --- cadre hexagonal d'or a runes derriere le coffre (design 01 a 03) + anneau de rarete (tourne : HaloCenter) ---
    a.group = "Halo"
    hx, hy, hz = HALO_C

    def hv(r):
        return [Vector((hx + r * math.cos(math.pi / 2 + math.pi * i / 3), hy, hz + r * math.sin(math.pi / 2 + math.pi * i / 3)))
                for i in range(6)]
    po, pn = hv(6.75), hv(6.0)
    for i in range(6):
        j = (i + 1) % 6
        q = [po[i], po[j], pn[j], pn[i]]
        hull_pts(a, "Gold", [v + Vector((0, -0.12, 0)) for v in q] + [v + Vector((0, 0.12, 0)) for v in q])
        a.beam("GoldGlow", tuple(po[i] + Vector((0, 0.1, 0))), tuple(po[j] + Vector((0, 0.1, 0))), 0.12, 0.12)
        a.beam("GoldGlow", tuple(pn[i] + Vector((0, 0.1, 0))), tuple(pn[j] + Vector((0, 0.1, 0))), 0.08, 0.1)
    for i in range(6):
        th = math.pi / 2 + math.pi * i / 3
        d = Vector((math.cos(th), 0, math.sin(th)))
        bipyramid(a, "GoldGlow", tuple(Vector(HALO_C) + d * 7.55), (0, 1, 0), 0.36, 0.14, 0.14, seg=4, twist=th, flat=2.2)
    ring_xz(a, "Rarity", HALO_C, 5.3, 0.14, 0.12, n=24)
    a.group = "HaloRunes"
    for i in range(6):
        j = (i + 1) % 6
        m0, m1 = (po[i] + pn[i]) / 2, (po[j] + pn[j]) / 2
        tu = (m1 - m0).normalized()
        rad = ((m0 + m1) / 2 - Vector(HALO_C)).normalized()
        for k in range(5):
            c = m0 + (m1 - m0) * (0.16 + 0.68 * k / 4) + Vector((0, 0.13, 0))
            glyph(a, "Rune", c, tu, rad, (0, 1, 0), 0.12, 0.2, 0.05, i * 5 + k)
    markers["HaloCenter"] = (HALO_C, (0.0, 1.0, 0.0))
    markers["HaloLight"] = ((hx, hy + 1.5, hz), None)
    markers["Sparkle_Halo"] = (HALO_C, (0.0, 1.0, 0.0))

    # --- stalactites et cristaux des parois (ClearIce, translucides) ---
    a.group = "Spikes"
    n_st = 0
    tries = 0
    while n_st < 46 and tries < 400:
        tries += 1
        th = rng.uniform(0, 2 * math.pi)
        e = R(rng.uniform(30, 78))
        p = shell_pt(th, e) * 0.985
        if p.y > 19:          # derriere la camera : invisible
            continue
        L = rng.uniform(1.6, 5.5) * (1.25 if p.y < -10 else 1.0)
        if p.y > 6 and abs(p.x) < 13:
            L = min(L, max(1.0, p.z - 15.5))
        r = rng.uniform(0.3, 0.75)
        tilt = Vector((-p.x, -p.y, 0)).normalized() * rng.uniform(0.0, 0.25)
        crystal(a, "ClearIce", p + Vector((0, 0, 0.4)), Vector((0, 0, -1)) + tilt, r, L + 0.4, tip=0.75, seg=5,
                taper=0.7, twist=rng.uniform(0, 1))
        n_st += 1
    for k in range(13):
        th = R(-90) + R(rng.uniform(-14, 14)) + 2 * math.pi * k / 13
        r = rng.uniform(24.5, 27.5)
        c = Vector((r * math.cos(th), r * math.sin(th), 0))
        if c.y > 17:
            continue
        out = Vector((math.cos(th), math.sin(th), 0))
        for m in range(rng.randint(3, 5)):
            d = Vector((0, 0, 1)) - out * rng.uniform(0.15, 0.6) + Vector((rng.uniform(-0.3, 0.3), rng.uniform(-0.3, 0.3), 0))
            base = c + Vector((rng.uniform(-1.4, 1.4), rng.uniform(-1.4, 1.4), floor_z(c.length) - 0.3))
            crystal(a, "ClearIce", base, d, rng.uniform(0.5, 1.1), rng.uniform(2.5, 7.0), seg=6)

    # --- cristaux lumineux (sources motivees des contre-jours et des lumieres d'ambiance) ---
    a.group = "Crystals"
    glow_spots = [(-15.0, -13.0), (15.0, -13.0), (-20.0, 4.0), (20.0, 4.0)]
    for k, (x, y) in enumerate(glow_spots):
        c = Vector((x, y, 0))
        out = c.normalized()
        for m in range(4):
            d = Vector((0, 0, 1)) - out * (0.2 + 0.15 * m) + Vector((0.2 * math.sin(m * 2.1), 0.2 * math.cos(m * 1.7), 0))
            base = c + Vector((0.7 * math.cos(m * 1.9), 0.7 * math.sin(m * 1.9), floor_z(c.length) - 0.2))
            crystal(a, "CrystalGlow", base, d, 0.35 + 0.08 * (m % 2), 2.2 + 0.9 * ((m * 5) % 3), seg=6)
        markers[f"CrystalLight_{k + 1}"] = ((x * 0.93, y * 0.93, 5.5), None)
        markers[f"Sound_Crystal_{k + 1}"] = ((x, y, 2.0), None)

    # --- eclats flottants (2 MeshParts : le code les fait monter et descendre en opposition de phase) ---
    for grp, seed in (("FloatA", 1), ("FloatB", 2)):
        a.group = grp
        rr = random.Random(500 + seed)
        k = 0
        guard = 0
        while k < 8 and guard < 200:
            guard += 1
            th = rr.uniform(0, 2 * math.pi)
            r = rr.uniform(14.0, 23.0)
            p = Vector((r * math.cos(th), r * math.sin(th), rr.uniform(6.5, 15.5)))
            if p.y > 9 or (abs(p.x) < 7 and p.y > -20 and p.z < 9):
                continue
            s = rr.uniform(0.45, 1.0)
            d = Vector((rr.uniform(-0.4, 0.4), rr.uniform(-0.4, 0.4), 1.0))
            bipyramid(a, "ClearIce", tuple(p), d, s * 0.7, s * 2.2, s * 1.4, seg=5, twist=rr.uniform(0, 2))
            k += 1

    # --- congeres au pied des parois ---
    a.group = "Drift"
    for k in range(14):
        th = 2 * math.pi * k / 14 + 0.2
        r = rng.uniform(27.0, 29.5)
        c = Vector((r * math.cos(th), r * math.sin(th), floor_z(r) - 0.4))
        if c.y > 20:
            continue
        a.ico("Snow", 1.0, tuple(c), scale=(rng.uniform(2.8, 4.6), rng.uniform(2.2, 3.4), rng.uniform(1.0, 1.7)),
              rot=(0, 0, th), sub=1)

    # --- grappes de cristaux au premier plan (coins bas du cadre de CameraStart, design 03) ---
    a.group = "Spikes"
    for sx in (-1, 1):
        c = Vector((sx * 7.3, 13.6, 0))
        for m in range(5):
            d = Vector((sx * rng.uniform(0.15, 0.5), rng.uniform(-0.1, 0.3), 1.0))
            base = c + Vector((rng.uniform(-1.0, 1.0), rng.uniform(-0.8, 0.8), -0.2))
            crystal(a, "ClearIce", base, d, rng.uniform(0.45, 0.85), rng.uniform(2.0, 4.6), seg=6)

    # --- fissures (pieces PLATES) : sol, parois, arches. Givre blanc en glace, veines violettes en obsidienne ---
    a.group = "Veins"
    for vein in veins:
        ribbon(a, "Vein", vein, 0.12, lambda p0, p1: Vector((-(p0 + p1).x, -(p0 + p1).y, 0.0)))
    n_w = 0
    guard = 0
    while n_w < 14 and guard < 100:
        guard += 1
        th = R(-90) + R(rng.uniform(-100, 100))
        e = rng.uniform(0.12, 0.5)
        pts = []
        for s in range(6):
            pts.append(shell_pt(th, e) * 0.985)
            th += rng.uniform(-0.06, 0.06)
            e += rng.uniform(0.07, 0.15)
        if max(p.y for p in pts) > 17:
            continue
        ribbon(a, "Vein", pts, 0.16, lambda p0, p1: Vector((0, 0, 6)) - (p0 + p1) / 2)
        n_w += 1
    n_f = 0
    guard = 0
    while n_f < 26 and guard < 200:
        guard += 1
        th = rng.uniform(0, 2 * math.pi)
        r = rng.uniform(7.6, 23.0)
        p = Vector((r * math.cos(th), r * math.sin(th), 0))
        if p.y > 17:
            continue
        d = rng.uniform(0, 2 * math.pi)
        pts = [p]
        for s in range(4):
            d += rng.uniform(-0.7, 0.7)
            p = p + Vector((math.cos(d), math.sin(d), 0)) * rng.uniform(0.7, 1.5)
            pts.append(p)
        pts = [Vector((q.x, q.y, floor_z(q.length) + 0.02)) for q in pts]
        ribbon(a, "Vein", pts, rng.uniform(0.06, 0.1), (0, 0, 1))
        n_f += 1

    # --- rayons de lumiere tombant du plafond derriere le coffre (Neon tres transparent, face a la camera) ---
    a.group = "Shafts"
    for (x, y, wt, wb, tilt) in ((-2.3, -3.0, 0.5, 1.8, -0.12), (-0.6, -4.0, 0.7, 2.4, 0.0), (1.2, -3.4, 0.45, 1.6, 0.08),
                                 (2.8, -4.6, 0.35, 1.3, 0.15)):
        zt, zb = 19.5, PED_TOP + 0.3
        xt = x - tilt * (zt - zb)
        S.quad(a, "Shaft", [(xt - wt / 2, y, zt), (xt + wt / 2, y, zt), (x + wb / 2, y, zb), (x - wb / 2, y, zb)], (0, 1, 0))
    markers["ShaftTop"] = ((0.0, -3.8, 19.5), (0.0, 0.0, -1.0))

    # --- reperes : lumieres, cameras, particules et sons (monde vivant, DEC-103) ---
    tgt = Vector((0.0, 0.0, PED_TOP + 2.0))

    def aim(p, t=tgt):
        return (tuple(p), tuple(Vector(t) - Vector(p)))
    markers["KeyLight"] = aim((0.0, 14.0, 17.0))
    markers["RimLight_L"] = aim((-12.0, -12.0, 12.0))
    markers["RimLight_R"] = aim((12.0, -12.0, 12.0))
    markers["FillLight"] = ((0.0, 17.0, 6.0), None)
    for nm, (p, t, fov) in (("CameraStart", CAM_START), ("CameraZoom", CAM_ZOOM), ("CameraChest", CAM_CHEST)):
        markers[nm] = aim(p, t)
    markers["DustEmitter_1"] = ((0.0, -4.0, 14.0), None)
    markers["DustEmitter_2"] = ((0.0, 6.0, 9.0), None)
    for k, p in enumerate(((-8.0, -6.0, 18.0), (8.0, -6.0, 18.0), (0.0, 4.0, 17.0))):
        markers[f"Snow_{k + 1}"] = (p, (0.0, 0.0, -1.0))
    for k, p in enumerate(((-12.0, -4.0, 0.3), (12.0, -4.0, 0.3), (0.0, -14.0, 0.3))):
        markers[f"Mist_{k + 1}"] = (p, None)
    markers["Sound_Ambience"] = ((0.0, 0.0, 6.0), None)
    markers["Sound_Drip_1"] = ((-9.0, -9.0, 15.0), None)
    markers["Sound_Drip_2"] = ((10.0, -5.0, 15.5), None)
    markers["Sound_Wind"] = ((0.0, -26.0, 8.0), None)

    a.group = None
    S.center_box(a)
    cols = V.Cols()
    cols.add("Floor", (-30, -30, -1.0), (30, 30, 0.0))
    cols.add("Pedestal", (-5.5, -4.8, 0.0), (5.5, 4.8, PED_TOP))
    cols.add("Stairs", (-1.5, ap - 0.4, 0.0), (1.5, ap + 1.5, 0.51))
    return dict(markers=markers, cols=cols)


# =========================================================================================================
# 2. SOCLE D'OBJET V2 (design 02) : pierre hexagonale gravee, lisere de rarete, dalle translucide ; l'objet flotte
#    au-dessus (ItemSpot). Un seul modele, clone RING_N fois par le code (meme MeshId), lisere recolore par le code.
def b_plinth(a):
    a.group = "Body"
    hex_prism(a, "PedStone", 1.5, 0.0, 0.22, rtop=1.45)          # pied
    hex_prism(a, "PedStone", 1.22, 0.22, 1.42)                    # fut
    hex_prism(a, "PedStone", 1.45, 1.52, 1.72, rtop=1.5)          # chapiteau
    hex_prism(a, "PedStone", 1.36, 0.22, 0.34)                    # moulure basse
    for i in range(6):                                            # losange grave en relief sur chaque face du fut
        th = R(30 + 60 * i)
        n = Vector((math.cos(th), math.sin(th), 0))
        tg = Vector((-math.sin(th), math.cos(th), 0))
        c = n * (1.22 * math.cos(R(30))) + Vector((0, 0, 0.86))
        up = Vector((0, 0, 1))
        hull_pts(a, "PedStone", [c + up * 0.36, c + tg * 0.26, c - up * 0.36, c - tg * 0.26,
                                 c + n * 0.06 + up * 0.2, c + n * 0.06 + tg * 0.12, c + n * 0.06 - up * 0.2,
                                 c + n * 0.06 - tg * 0.12, c - n * 0.02])
    a.group = "Top"
    hex_prism(a, "PedIce", 1.4, 1.72, PLINTH_H)
    a.group = "Glow"
    hex_prism(a, "Rarity", 1.28, 1.42, 1.52)                      # lisere de rarete entre fut et chapiteau
    hex_prism(a, "Rarity", 1.15, 1.70, 1.735)                     # plaque vue a travers la dalle
    a.group = None
    markers = {"ItemSpot": ((0.0, 0.0, PLINTH_H + ITEM_FLOAT), (0.0, 1.0, 0.0)), "GlowCenter": ((0.0, 0.0, 1.47), None)}
    return dict(markers=markers, cols=V.Cols())


# =========================================================================================================
# 3. KIT DES COFFRES : gabarit commun + ornements par palier
W, D = 4.4, 3.0
Z0, ZT = 0.3, 2.5
GAP, OV, KV = 0.12, 0.08, 0.8   # V2 : voute plus haute (designs 04 a 11), lisere plus visible
RIM, WALL = 0.32, 0.22
RR = D / 2 + OV
ZB = ZT + GAP
YH = -RR
ZTOP = ZB + KV * RR      # sommet de la voute
FY = D / 2 + 0.012       # plan des gravures plates de la face avant
ZH = Z0 + (ZT - Z0) * 0.7   # hauteur des poignees laterales (et racine des cornes du Mythique)
GC = (0.0, D / 2 + 0.07, Z0 + 0.8)   # gemme avant (Epique et plus)


def ell(Rr, k, zb, phi, off=0.0):
    p = Vector((Rr * math.cos(phi), k * Rr * math.sin(phi)))
    n = Vector((k * Rr * math.cos(phi), Rr * math.sin(phi))).normalized()
    q = p + n * off
    return (q.x, zb + q.y)


def ell_n(phi, Rr=RR, k=KV):
    return Vector((0.0, k * Rr * math.cos(phi), Rr * math.sin(phi))).normalized()


def on_vault(phi, x=0.0, lift=0.02):
    y, z = ell(RR, KV, ZB, phi, lift)
    n = ell_n(phi)
    alpha = -math.atan2(n.y, n.z)
    return Matrix.Translation(Vector((x, y, z))) @ Matrix.Rotation(alpha, 4, "X")


def vault_cap(a, key, x0, x1, off=0.0, m=10):
    prof = [ell(RR, KV, ZB, math.pi * i / m, off) for i in range(m + 1)]
    a.prism_x(key, prof, x0, x1)


def arc_band(a, key, x0, x1, off0, off1, n=6, gap=0.012):
    for i in range(n):
        pa = math.pi * i / n + gap
        pb = math.pi * (i + 1) / n - gap
        prof = [ell(RR, KV, ZB, pa, off1), ell(RR, KV, ZB, pb, off1), ell(RR, KV, ZB, pb, off0), ell(RR, KV, ZB, pa, off0)]
        a.prism_x(key, prof, x0, x1)


def strap(a, key, x0, x1, off0, off1, m=8):
    prof = [ell(RR, KV, ZB, math.pi * i / m, off1) for i in range(m + 1)]
    prof += [ell(RR, KV, ZB, math.pi * (m - i) / m, off0) for i in range(m + 1)]
    a.prism_x(key, prof, x0, x1)


def front(x, y, z):
    return Matrix.Translation(Vector((x, y, z))) @ Matrix.Rotation(R(-90), 4, "X")


def side(sx, y, z):
    """Plan XY local pose sur la face laterale (sx = +1 : +X), normale locale +Z -> sx * X."""
    return Matrix.Translation(Vector((sx * (W / 2), y, z))) @ Matrix.Rotation(R(sx * 90), 4, "Y")


def rivet(a, key, M, r=0.07, h=0.06):
    vs = a.cone(key, r, h, (0, 0, 0), seg=4, smooth=False, twist=R(45))
    S.xform(vs, M)


def gem(a, key, c, n, r):
    return bipyramid(a, key, c, n, r, 0.55 * r, 0.1 * r, seg=6, twist=R(30))


def ribbon(a, key, pts, w, nrm):
    """Ruban PLAT (piece « _Light » : gravure, rune, fissure) : 2 triangles par trait, face vers nrm.
    Le groupe qui le recoit ne doit contenir que des pieces plates (normales gardees)."""
    pts = [Vector(p) for p in pts]
    for i in range(len(pts) - 1):
        p0, p1 = pts[i], pts[i + 1]
        if (p1 - p0).length < 1e-4:
            continue
        nv = Vector(nrm(p0, p1) if callable(nrm) else nrm).normalized()
        t = (p1 - p0).normalized()
        s = nv.cross(t).normalized() * (w / 2)
        e = t * (w * 0.35)
        S.quad(a, key, [p0 - e - s, p0 - e + s, p1 + e + s, p1 + e - s], nv)


MOUNT = [(0.0, 0.0), (0.32, 0.42), (0.5, 0.3), (0.86, 0.9), (1.08, 0.58), (1.28, 0.72), (1.7, 0.0)]
SNOWL = [(0.68, 0.56), (0.77, 0.47), (0.86, 0.6), (0.95, 0.5), (1.03, 0.6)]


def engraving(a, key, P, nrm, u0, u1, v0, h, flip=False, firs=()):
    """Chaine de montagnes gravee (contour + ligne de neige) et sapins plats, dans le plan P(u, v) -> point 3D."""
    k = (u1 - u0) / 1.7

    def m(q):
        u, v = q
        if flip:
            u = 1.7 - u
        return P(u0 + u * k, v0 + v * h)
    ribbon(a, key, [m(q) for q in MOUNT], 0.06, nrm)
    ribbon(a, key, [m(q) for q in SNOWL], 0.045, nrm)
    for (u, s) in firs:
        for (w_, hh, dv) in ((0.13, 0.2, 0.0), (0.1, 0.16, 0.12)):
            S.quad(a, key, [P(u - w_ * s, v0 + dv * s), P(u + w_ * s, v0 + dv * s), P(u, v0 + (dv + hh) * s)], nrm)


def scroll(a, key, P, nrm, cu, cv, sgn, r1=0.24):
    pts = []
    for i in range(15):
        tt = i / 14
        ang = (math.pi if sgn < 0 else 0.0) + sgn * tt * 1.25 * 2 * math.pi
        r = 0.05 + r1 * tt
        pts.append(P(cu + r * math.cos(ang), cv + r * math.sin(ang)))
    pts.append(P(sgn * 0.42, cv + 0.02))
    ribbon(a, key, pts, 0.055, nrm)


def b_kit(a):
    e = 0.07
    wood = "WoodLight"
    Pf = lambda u, v: Vector((u, FY, v))
    NF = (0.0, 1.0, 0.0)
    # ---------------- corps commun (planches) ----------------
    a.group = "Body"
    a.bx(wood, (-W / 2 + e, -D / 2 + e, Z0), (W / 2 - e, D / 2 - e, ZT - RIM))
    t = WALL
    a.bx(wood, (-W / 2 + e, D / 2 - e - t, ZT - RIM), (W / 2 - e, D / 2 - e, ZT), grain=(1, 0, 0))
    a.bx(wood, (-W / 2 + e, -D / 2 + e, ZT - RIM), (W / 2 - e, -D / 2 + e + t, ZT), grain=(1, 0, 0))
    a.bx(wood, (-W / 2 + e, -D / 2 + e + t, ZT - RIM), (-W / 2 + e + t, D / 2 - e - t, ZT), grain=(0, 1, 0))
    a.bx(wood, (W / 2 - e - t, -D / 2 + e + t, ZT - RIM), (W / 2 - e, D / 2 - e - t, ZT), grain=(0, 1, 0))
    rows = 3
    h = (ZT - Z0) / rows
    jg = 0.05
    for i in range(rows):
        za = Z0 + i * h + (jg / 2 if i else 0.0)
        zb = Z0 + (i + 1) * h - (jg / 2 if i < rows - 1 else 0.0)
        a.bx(wood, (-W / 2, D / 2 - e, za), (W / 2, D / 2, zb), grain=(1, 0, 0))
        a.bx(wood, (-W / 2, -D / 2, za), (W / 2, -D / 2 + e, zb), grain=(1, 0, 0))
        a.bx(wood, (-W / 2, -D / 2 + e, za), (-W / 2 + e, D / 2 - e, zb), grain=(0, 1, 0))
        a.bx(wood, (W / 2 - e, -D / 2 + e, za), (W / 2, D / 2 - e, zb), grain=(0, 1, 0))
    # ---------------- lueur interieure (lit) + trou de serrure : eteints au repos, rarete a l'ouverture ----------------
    a.group = "Glow"
    i0 = e + t
    a.bx("Light", (-W / 2 + i0, -D / 2 + i0, ZT - RIM), (W / 2 - i0, D / 2 - i0, ZT - RIM + 0.1))
    a.cyl("Light", 0.075, 0.03, (0.0, D / 2 + 0.06, 1.95), rot=(R(-90), 0, 0), seg=6, smooth=False)
    a.bx("Light", (-0.032, D / 2 + 0.06, 1.74), (0.032, D / 2 + 0.085, 1.95))
    # ---------------- lisere lumineux entre caisse et couvercle (couleur de rarete, visible ferme : designs) ----------
    a.group = "Seam"
    s1 = 0.12
    a.bx("Light", (-W / 2 - 0.03, D / 2 - s1, ZT), (W / 2 + 0.03, D / 2 + 0.03, ZB))
    a.bx("Light", (-W / 2 - 0.03, -D / 2 - 0.03, ZT), (W / 2 + 0.03, -D / 2 + s1, ZB))
    a.bx("Light", (-W / 2 - 0.03, -D / 2 + s1, ZT), (-W / 2 + s1, D / 2 - s1, ZB))
    a.bx("Light", (W / 2 - s1, -D / 2 + s1, ZT), (W / 2 + 0.03, D / 2 - s1, ZB))
    # ---------------- couvercle en voute haute et CREUSE (l'interieur se voit a l'ouverture) ----------------
    a.group = "Lid"
    cap = 0.14
    X0, X1 = -W / 2 - OV, W / 2 + OV
    arc_band(a, wood, X0 + cap, X1 - cap, -0.16, 0.0, n=6, gap=0.004)
    for sx in (-1, 1):
        x0, x1 = (X0, X0 + cap) if sx < 0 else (X1 - cap, X1)
        vault_cap(a, wood, x0, x1, off=0.0)
    # ---------------- ferrures du couvercle : 2 sangles rivetees, cerclages des bouts, bord, moraillon en ecusson ------
    a.group = "LidTrim"
    xs = (-1.35, 1.35)
    for x in xs:
        strap(a, "Iron", x - 0.17, x + 0.17, -0.01, 0.07)
        for ph in (0.22, 0.5, 0.78):
            rivet(a, "Iron", on_vault(math.pi * ph, x, 0.07), r=0.065, h=0.05)
    for (x0, x1) in ((X0 - 0.01, X0 + 0.17), (X1 - 0.17, X1 + 0.01)):
        strap(a, "Iron", x0, x1, -0.02, 0.07)
    a.bx("Iron", (X0, RR - 0.03, ZB), (X1, RR + 0.05, ZB + 0.15))
    shield = [(-0.3, ZB + 0.2), (-0.3, ZB - 0.26), (0.0, ZB - 0.5), (0.3, ZB - 0.26), (0.3, ZB + 0.2)]
    a.prism_y("Iron", shield, RR + 0.05, RR + 0.12)
    for x in (-0.19, 0.19):
        rivet(a, "Iron", front(x, RR + 0.12, ZB + 0.1), r=0.05, h=0.04)
    # gemme du moraillon (Commun vert, Rare bleu)
    a.group = "HaspGem"
    gem(a, "Gem", (0.0, RR + 0.12, ZB - 0.17), (0, 1, 0), 0.15)
    # ---------------- ferrures fixes : bandes, cornieres, pieds, plaques d'angle, serrure, charnieres, poignees ------
    a.group = "Trim"
    for z in (Z0, ZT - 0.2):
        hh = 0.18
        a.bx("Iron", (-W / 2 - 0.05, D / 2, z), (W / 2 + 0.05, D / 2 + 0.05, z + hh))
        a.bx("Iron", (-W / 2 - 0.05, -D / 2 - 0.05, z), (W / 2 + 0.05, -D / 2, z + hh))
        a.bx("Iron", (-W / 2 - 0.05, -D / 2, z), (-W / 2, D / 2, z + hh))
        a.bx("Iron", (W / 2, -D / 2, z), (W / 2 + 0.05, D / 2, z + hh))
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * W / 2, sy * D / 2
            a.bx("Iron", (min(x, x - sx * 0.26), min(y, y + sy * 0.05), Z0), (max(x, x - sx * 0.26), max(y, y + sy * 0.05), ZT))
            a.bx("Iron", (min(x, x + sx * 0.05), min(y, y - sy * 0.26), Z0), (max(x, x + sx * 0.05), max(y, y - sy * 0.26), ZT))
            a.bx("Iron", (min(x, x - sx * 0.5), min(y, y - sy * 0.5), 0.0), (max(x, x - sx * 0.5), max(y, y - sy * 0.5), Z0))
        for (z0, z1) in ((Z0 - 0.04, Z0 + 0.46), (ZT - 0.46, ZT)):
            x_in, x_out = sx * (W / 2 - 0.46), sx * (W / 2 + 0.06)
            a.bx("Iron", (min(x_in, x_out), D / 2 + 0.03, z0), (max(x_in, x_out), D / 2 + 0.09, z1))
    for z in (Z0 + 0.09, ZT - 0.1):
        for i in range(7):
            x = -1.62 + i * 0.54
            if abs(x) < 0.35 and z > 1.5:
                continue
            rivet(a, "Iron", front(x, D / 2 + 0.05, z))
        for sx in (-1, 1):
            for y in (-0.9, 0.0, 0.9):
                rivet(a, "Iron", side(sx, y, z) @ Matrix.Translation((0, 0, 0.05)))
    a.bx("Iron", (-0.27, D / 2, 1.6), (0.27, D / 2 + 0.06, ZT - 0.02), bevel=0.02)
    for x in xs:
        a.cyl("Iron", 0.09, 0.5, (x - 0.25, YH, ZB), rot=(0, R(90), 0), seg=8, smooth=True)
        a.bx("Iron", (x - 0.22, -D / 2 - 0.05, ZT - 0.55), (x + 0.22, -D / 2, ZT + 0.02))
        a.bx("Iron", (x - 0.22, YH - 0.02, ZT - 0.02), (x + 0.22, -D / 2, ZB - 0.01))
    for sx in (-1, 1):
        x = sx * (W / 2 + 0.05)
        a.bx("Iron", (min(x, x + sx * 0.06), -0.3, ZH - 0.15), (max(x, x + sx * 0.06), 0.3, ZH + 0.15))
        pts = [Vector((x + sx * 0.09, 0.38 * math.cos(math.pi * i / 4), ZH - 0.38 * math.sin(math.pi * i / 4) - 0.04))
               for i in range(5)]
        for p0, p1 in zip(pts, pts[1:]):
            a.beam("Iron", tuple(p0), tuple(p1), 0.085, 0.085)
    # clous de gemme des plaques d'angle (fer en Commun, gemmes Neon ensuite)
    a.group = "Stud"
    for sx in (-1, 1):
        for zc in (Z0 + 0.21, ZT - 0.23):
            bipyramid(a, "Gem", (sx * (W / 2 - 0.2), D / 2 + 0.09, zc), (0, 1, 0), 0.11, 0.07, 0.01, seg=4)

    # ---------------- gravures plates : montagnes et sapins (face avant et cotes) ----------------
    a.group = "Engrave"
    engraving(a, "Iron", Pf, NF, -1.68, -0.58, 0.62, 0.92, firs=((-1.5, 1.0), (-1.3, 0.8)))
    engraving(a, "Iron", Pf, NF, 0.58, 1.68, 0.62, 0.92, flip=True, firs=((1.42, 0.9),))
    for sx in (-1, 1):
        Ps = (lambda s_: (lambda u, v: Vector((s_ * (W / 2 + 0.012), u, v))))(sx)
        engraving(a, "Iron", Ps, (sx, 0, 0), -1.05, 1.05, 0.62, 0.62, flip=sx > 0, firs=((0.85 * sx, 0.8),))

    # ---------------- gemme avant et sa monture (Epique et plus) ----------------
    a.group = "Gem"
    gem(a, "Gem", GC, (0, 1, 0), 0.33)
    a.group = "GemSet"
    gcv = Vector(GC)
    p0 = [gcv + Vector((0.37 * math.cos(R(60 * i)), 0, 0.37 * math.sin(R(60 * i)))) for i in range(6)]
    p1 = [gcv + Vector((0.5 * math.cos(R(60 * i)), 0, 0.5 * math.sin(R(60 * i)))) for i in range(6)]
    for i in range(6):
        j = (i + 1) % 6
        q = [p0[i], p0[j], p1[j], p1[i]]
        hull_pts(a, "Gold", [Vector((v.x, D / 2, v.z)) for v in q] + [Vector((v.x, D / 2 + 0.09, v.z)) for v in q])

    # ---------------- volutes plates (Legendaire, Divin) ----------------
    a.group = "Scroll"
    for sgn in (-1, 1):
        scroll(a, "Gold", Pf, NF, sgn * 1.12, 1.98, sgn)

    # ---------------- Rare : bande centrale, rivets en plus ----------------
    a.group = "RareBase"
    a.bx("Iron", (-0.17, D / 2, Z0), (0.17, D / 2 + 0.05, 1.62))
    for z in (0.75, 1.2):
        rivet(a, "Iron", front(0.0, D / 2 + 0.05, z))
    for sx in (-1, 1):
        for z in (0.85, 1.35, 1.85):
            rivet(a, "Iron", front(sx * (W / 2 - 0.13), D / 2 + 0.05, z))
    a.group = "RareLid"
    strap(a, "Iron", -0.17, 0.17, -0.01, 0.07)
    for ph in (0.22, 0.5, 0.78):
        rivet(a, "Iron", on_vault(math.pi * ph, 0.0, 0.07), r=0.065, h=0.05)
    for x in (-1.9, -0.85, 0.85, 1.9):
        rivet(a, "Iron", front(x, RR + 0.05, ZB + 0.075), r=0.05, h=0.04)

    # ---------------- Epique : couronne de cristaux de glace, glacons, cristaux aux pieds ----------------
    a.group = "EpicLid"
    for (x, r, L, tilt) in ((0.0, 0.24, 1.15, 0), (-0.45, 0.17, 0.8, -14), (0.45, 0.17, 0.8, 14),
                            (-0.9, 0.15, 0.62, -22), (0.9, 0.15, 0.62, 22), (-1.35, 0.12, 0.45, -30), (1.35, 0.12, 0.45, 30)):
        d = Vector((math.sin(R(tilt)), 0, math.cos(R(tilt))))
        crystal(a, "Crystal", (x, 0.0, ZTOP - 0.12), d, r, L + 0.12, seg=6, twist=R(30))
    for sx in (-1, 1):
        y, z = ell(RR, KV, ZB, R(35), 0.0)
        crystal(a, "Crystal", (sx * (W / 2 + OV - 0.16), y - 0.05, z - 0.1), (sx * 0.6, 0.5, 0.8), 0.12, 0.5, seg=6)
    a.group = "EpicBase"
    for i, x in enumerate((-1.85, -1.4, -0.95, -0.5, 0.5, 0.95, 1.4, 1.85)):
        L = (0.32, 0.2, 0.27, 0.18)[i % 4]
        a.cone("Crystal", 0.06, L, (x, D / 2 + 0.035, ZT - 0.2), rot=(R(180), 0, 0), seg=4, smooth=False)
    for sx in (-1, 1):
        for sy in (-1, 1):
            base = Vector((sx * (W / 2 + 0.02), sy * (D / 2 + 0.02), 0.0))
            crystal(a, "Crystal", base, (sx * 0.5, sy * 0.35, 1.0), 0.14, 0.7, tip=0.5, seg=5)
            crystal(a, "Crystal", base + Vector((-sx * 0.25, 0, 0)), (sx * 0.2, sy * 0.6, 1.0), 0.1, 0.45, tip=0.5, seg=5)

    # ---------------- Legendaire : couronne a 5 fleches, medaillons ----------------
    a.group = "LegLid"
    a.bx("Gold", (-1.75, -0.13, ZTOP - 0.04), (1.75, 0.13, ZTOP + 0.12))
    for (x, hh) in ((-1.4, 0.35), (-0.7, 0.5), (0.0, 0.78), (0.7, 0.5), (1.4, 0.35)):
        a.cone("Gold", 0.12, hh, (x, 0.0, ZTOP + 0.1), seg=4, smooth=False, twist=R(45))
        bipyramid(a, "Gold", (x, 0.0, ZTOP + 0.1 + hh + 0.06), (0, 0, 1), 0.09, 0.1, 0.1, seg=4)

    # ---------------- Mythique : cornes, fissures de lave (plates), flammes ----------------
    a.group = "MythBase"
    for sx in (-1, 1):
        root = Vector((sx * (W / 2 + 0.14), 0.0, ZH))
        cs = []
        for i in range(7):
            tt = i / 6
            cs.append(root + Vector((sx * (0.8 * math.sin(tt * math.pi / 2) - 0.3 * tt ** 3), 0.0, 1.85 * tt ** 1.4)))
        rings = []
        for i, c in enumerate(cs):
            tdir = (cs[min(i + 1, 6)] - cs[max(i - 1, 0)]).normalized()
            Mf = frame_to(c, tdir)
            r = 0.24 * (1 - i / 6) + 0.015
            rings.append([Mf @ Vector((r * math.cos(2 * math.pi * k / 6), r * math.sin(2 * math.pi * k / 6), 0)) for k in range(6)])
        for r0, r1 in zip(rings, rings[1:]):
            hull_pts(a, "Gold", r0 + r1)
    a.group = "MythVein"
    half = [[(0.45, 1.3), (0.8, 1.05), (1.2, 1.28), (1.55, 1.02), (1.95, 1.22)],
            [(0.42, 0.62), (0.7, 0.82), (1.1, 0.6), (1.5, 0.82), (1.95, 0.66)],
            [(0.45, 1.9), (0.9, 1.7), (1.4, 1.95), (1.95, 1.78)],
            [(0.8, 1.05), (0.7, 0.82)], [(1.55, 1.02), (1.5, 0.82)], [(1.2, 1.28), (1.4, 1.95)],
            [(0.45, 1.3), (0.45, 1.9)]]
    for sgn in (-1, 1):
        for path in half:
            ribbon(a, "Ember", [Pf(sgn * u, v) for u, v in path], 0.07, NF)
        Ps = (lambda s_: (lambda u, v: Vector((s_ * (W / 2 + 0.012), u, v))))(sgn)
        for path in ([(-1.1, 0.7), (-0.6, 1.0), (-0.1, 0.75), (0.4, 1.1), (1.1, 0.9)],
                     [(-1.1, 1.55), (-0.5, 1.4), (0.3, 1.6)], [(-0.6, 1.0), (-0.5, 1.4)]):
            ribbon(a, "Ember", [Ps(u, v) for u, v in path], 0.07, (sgn, 0, 0))
    a.group = "MythLid"
    # flamme : base large, langue principale courbee, petite langue laterale (design 11)
    flame = [(-0.26, 0.0), (0.26, 0.0), (0.27, 0.22), (0.2, 0.45), (0.24, 0.66), (0.1, 0.55), (0.06, 0.78),
             (0.12, 1.0), (-0.06, 0.82), (-0.16, 0.6), (-0.2, 0.72), (-0.26, 0.42), (-0.3, 0.2)]
    for (x, hh) in ((-1.4, 0.6), (-0.7, 0.85), (0.0, 1.2), (0.7, 0.85), (1.4, 0.6)):
        prof = [(x + px * 0.95, ZTOP - 0.1 + pz * hh * 1.25) for px, pz in flame]
        a.prism_y("Ember", prof, -0.08, 0.08)
    a.group = "MythLidVein"
    vp = lambda x, ph: Vector((x, *ell(RR, KV, ZB, math.pi * ph, 0.012)))
    vn = lambda p0, p1: ell_n(math.atan2((((p0 + p1) / 2).z - ZB) / KV, ((p0 + p1) / 2).y))
    for path in ([(-1.95, 0.32), (-1.5, 0.5), (-1.1, 0.36), (-0.6, 0.6), (-0.2, 0.45), (0.3, 0.68), (0.8, 0.5),
                  (1.2, 0.62), (1.95, 0.4)],
                 [(-1.9, 0.75), (-1.2, 0.86), (-0.6, 0.6)], [(0.3, 0.68), (0.9, 0.85), (1.6, 0.8)],
                 [(-1.1, 0.36), (-0.8, 0.15), (-0.3, 0.12)], [(0.8, 0.5), (1.1, 0.22), (1.7, 0.15)]):
        dense = []
        for (xa, pa), (xb, pb) in zip(path, path[1:]):
            dense += [vp(xa + (xb - xa) * s / 4, pa + (pb - pa) * s / 4) for s in range(4)]
        dense.append(vp(*path[-1]))
        ribbon(a, "Ember", dense, 0.07, vn)      # densifie : le trait suit la voute au lieu de la traverser

    # ---------------- Divin : rayons d'or blanc autour de la gemme, ailes, etoile, aura ----------------
    a.group = "DivBase"
    for i in range(10):
        th = 2 * math.pi * i / 10 + R(18)
        L = 0.8 if i % 2 == 0 else 0.64
        d = Vector((math.cos(th), 0, math.sin(th)))
        q0 = gcv + d * 0.53 + Vector((0, -0.04, 0))
        q1 = gcv + d * L + Vector((0, -0.04, 0))
        if q1.z < Z0 + 0.2 and d.z < -0.1:
            q1 = q0 + d * ((Z0 + 0.2 - q0.z) / d.z)
        a.beam("Gold", tuple(q0), tuple(q1), 0.07 if i % 2 else 0.1, 0.05)
    a.group = "DivLid"
    for sx in (-1, 1):
        root = Vector((sx * (W / 2 + OV - 0.02), -0.35, ZB + 0.5))
        for i in range(4):
            ang = R(18 + 21 * i)
            L = 1.5 + 0.3 * i
            d = Vector((sx * math.cos(ang), -0.25, math.sin(ang))).normalized()
            nrm = Vector((0, 1, 0))
            side_v = d.cross(nrm).normalized()
            tip = root + d * L
            pts = [root + side_v * 0.12, root - side_v * 0.12, root + d * L * 0.55 + side_v * 0.24,
                   root + d * L * 0.55 - side_v * 0.24, tip]
            pts = pts + [p + Vector((0, 0.07, 0)) for p in pts]
            hull_pts(a, "Gold", pts)
    sc = Vector((0.0, 0.0, ZTOP + 0.62))
    pts = []
    for i in range(12):
        th = math.pi / 2 + math.pi * i / 6
        r = 0.5 if i % 2 == 0 else 0.22
        pts.append(sc + Vector((r * math.cos(th), 0, r * math.sin(th))))
    vv = [tuple(p + Vector((0, 0.06, 0))) for p in pts] + [tuple(p - Vector((0, 0.06, 0))) for p in pts] + \
         [tuple(sc + Vector((0, 0.06, 0))), tuple(sc - Vector((0, 0.06, 0)))]
    ff = []
    for i in range(12):
        j = (i + 1) % 12
        ff.append((24, i, j))
        ff.append((25, 12 + j, 12 + i))
        ff.append((i, 12 + i, 12 + j, j))
    a.faces("Gold", vv, ff)
    a.bx("Gold", (-0.07, -0.07, ZTOP - 0.05), (0.07, 0.07, ZTOP + 0.2))
    a.group = "DivLidAura"
    ring_xz(a, "Aurora", (0.0, -0.16, sc.z), 0.72, 0.07, 0.05, n=12)
    for x0 in (-1.0, 1.0):
        pts = []
        for i in range(6):
            ph = R(14) + (R(166) - R(14)) * i / 5
            y, z = ell(RR, KV, ZB, ph, 0.03)
            pts.append(Vector((x0 + 0.2 * math.sin(i * 1.6), y, z)))
        for p0, p1 in zip(pts, pts[1:]):
            a.beam("Aurora", tuple(p0), tuple(p1), 0.15, 0.05)

    # ---------------- Limited : eclats d'obsidienne, lisere irise ----------------
    a.group = "LimBase"
    rr = random.Random(77)
    for sx in (-1, 1):
        for sy in (-1, 1):
            base = Vector((sx * (W / 2 + 0.05), sy * (D / 2 + 0.05), 0.0))
            for k in range(3):
                d = Vector((sx * rr.uniform(0.3, 0.7), sy * rr.uniform(0.2, 0.5), 1.0))
                crystal(a, "Obsidian", base + Vector((-sx * 0.2 * k, -sy * 0.15 * k, 0)), d, rr.uniform(0.13, 0.2),
                        rr.uniform(0.7, 1.35), tip=0.5, seg=5, twist=rr.uniform(0, 1))
    a.group = "LimLid"
    for (x, hh, tilt) in ((-1.35, 0.5, -24), (-0.7, 0.9, -10), (0.0, 1.3, 4), (0.65, 0.85, 14), (1.3, 0.45, 26)):
        d = Vector((math.sin(R(tilt)), 0.12, math.cos(R(tilt))))
        crystal(a, "Obsidian", (x, 0.0, ZTOP - 0.12), d, 0.16 + 0.05 * hh, hh + 0.12, tip=0.55, seg=5, twist=R(17))
    a.group = "LimIris"
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (W / 2 + 0.05), sy * (D / 2 + 0.05)
            a.bx("Iris", (x - 0.025, y - 0.025, Z0 + 0.18), (x + 0.025, y + 0.025, ZT - 0.2))
    for z in (ZT - 0.2 - 0.04, Z0 + 0.19):
        a.bx("Iris", (-W / 2 - 0.08, D / 2 + 0.05, z), (W / 2 + 0.08, D / 2 + 0.09, z + 0.04))
        for sx in (-1, 1):
            a.bx("Iris", (sx * (W / 2 + 0.05) - 0.02, -D / 2 - 0.08, z), (sx * (W / 2 + 0.05) + 0.02, D / 2 + 0.08, z + 0.04))

    a.group = None
    S.center_box(a)
    markers = {"LidHinge": ((0.0, YH, ZB), None), "GlowCenter": ((0.0, 0.0, ZT - RIM + 0.1), None),
               "BeamOrigin": ((0.0, 0.0, ZT + 0.35), (0.0, 0.0, 1.0)), "Burst": ((0.0, 0.0, ZTOP + 1.2), (0.0, 0.0, 1.0))}
    cols = V.Cols()
    cols.add("Body", (-W / 2 - 0.1, -D / 2 - 0.1, 0.0), (W / 2 + 0.1, D / 2 + 0.1, ZTOP))
    return dict(markers=markers, cols=cols)


SPECS = [
    dict(name=ARENA, builder=b_arena, file="arena_cave_a", budget=BUDGET_ARENA, title="grotte de glace (arène)"),
    dict(name=PLINTH, builder=b_plinth, file="arena_plinth_a", budget=400, title="socle de pierre d'un objet (posé au sol)"),
    dict(name=KIT, builder=b_kit, file="chest_kit_a", budget=None, title="kit des 7 coffres de rareté"),
]


def group_of(objname):
    """'<Modele>_<Groupe>_<Cle>' -> (groupe, cle) ; l'Anchor n'a pas de groupe."""
    base = objname.split(".")[0]
    parts = base.rsplit("_", 2)
    if parts[-1] == "Anchor":
        return (None, "Anchor")
    return (parts[-2], parts[-1])


def chest_objs(kit_objs, rarity):
    keep = set(SHARED) | set(TIER_PARTS[rarity])
    return [o for o in kit_objs if group_of(o.name)[0] in keep]


# =========================================================================================================
# Materiaux d'apercu (approximation des matieres Roblox)
_PM = {}


def pmat(lk, emit=None, pbr_wood=False):
    key = (lk["color"], lk["material"], lk.get("transparency", 0.0), lk.get("reflectance", 0.0), emit, pbr_wood)
    if key in _PM and _PM[key].name in bpy.data.materials:
        return _PM[key]
    if pbr_wood:
        m = V.make_pbr(ROOT, "WoodLight")
        _PM[key] = m
        return m
    hexc, mat = lk["color"], lk["material"]
    transp, refl = lk.get("transparency", 0.0), lk.get("reflectance", 0.0)
    m = bpy.data.materials.new(f"P_{mat}_{hexc}_{int(transp * 100)}")
    m.use_nodes = True
    b = next(n for n in m.node_tree.nodes if n.type == "BSDF_PRINCIPLED")
    col = (*K.hex_rgb(hexc), 1.0)
    b.inputs["Base Color"].default_value = col
    rough = {"Metal": 0.35, "Foil": 0.14, "Glass": 0.04, "Ice": 0.12, "Glacier": 0.3, "Slate": 0.8, "Basalt": 0.7,
             "Snow": 0.9, "Wood": 0.7, "SmoothPlastic": 0.32, "Marble": 0.25, "Neon": 0.3, "CrackedLava": 0.75}.get(mat, 0.5)
    rough = max(0.03, rough - refl * 0.6)
    b.inputs["Roughness"].default_value = rough
    if mat in ("Metal", "Foil"):
        b.inputs["Metallic"].default_value = 0.75   # apercu : le monde sombre de Blender noircit un metal pur
    if mat == "Neon":
        b.inputs["Emission Color"].default_value = col
        b.inputs["Emission Strength"].default_value = emit if emit is not None else 2.2
    if transp > 0:
        b.inputs["Alpha"].default_value = 1.0 - transp
        try:
            m.surface_render_method = "BLENDED"
        except Exception:
            pass
    _PM[key] = m
    return m


def set_mat(o, m):
    if not o.material_slots:
        o.data.materials.append(m)
    o.material_slots[0].link = "OBJECT"
    o.material_slots[0].material = m


def arena_look(objs, lookname, rarity_hex):
    for o in objs:
        g, k = group_of(o.name)
        if k == "Anchor":
            o.hide_render = True
            continue
        lk = dict(ARENA_LOOKS[lookname][k])
        if k == "Rarity":
            lk["color"] = rarity_hex
        set_mat(o, pmat(lk, emit={"Shafts": 0.45, "Runes": 1.8, "Veins": 1.6}.get(g, 2.4)))


def chest_look(objs, rarity):
    for o in objs:
        g, k = group_of(o.name)
        if g == "Glow":
            set_mat(o, pmat(look(RARITY_HEX[rarity], "Neon"), emit=4.0 if rarity in ("Divine", "Limited") else 2.6))
            continue
        if g == "Seam":     # lisere : couleur de la rarete, allume meme ferme (designs du createur)
            set_mat(o, pmat(look(RARITY_HEX[rarity], "Neon"), emit=2.2))
            continue
        lk = CHEST_LOOKS[rarity][g]
        set_mat(o, pmat(lk, pbr_wood=(rarity == "Common" and g in ("Body", "Lid"))))


# =========================================================================================================
# Rendus
def copies(objs, coll, loc=(0, 0, 0), rotz=0.0, lid_deg=0.0, hinge=None):
    out = []
    M = Matrix.Translation(Vector(loc) * U) @ Matrix.Rotation(R(rotz), 4, "Z")
    Mopen = Matrix.Identity(4)
    if hinge is not None and lid_deg:
        h = Vector(hinge) * U
        Mopen = Matrix.Translation(h) @ Matrix.Rotation(R(lid_deg), 4, "X") @ Matrix.Translation(-h)
    for o in objs:
        if group_of(o.name)[1] == "Anchor":
            continue
        cp = o.copy()
        coll.objects.link(cp)
        g = group_of(o.name)[0]
        cp.matrix_world = M @ (Mopen if g in LID_GROUPS else Matrix.Identity(4)) @ o.matrix_world
        cp.hide_render = False
        out.append(cp)
    return out


def item_dummy(coll, c, hexc, s=1.0):
    """Objet tire factice (apercu seulement) : octaedre de la couleur de la rarete."""
    me = bpy.data.meshes.new("ItemDummy")
    v = [(0, 0, 1.1), (0, 0, -0.0), (0.55, 0, 0.55), (-0.55, 0, 0.55), (0, 0.55, 0.55), (0, -0.55, 0.55)]
    f = [(0, 2, 4), (0, 4, 3), (0, 3, 5), (0, 5, 2), (1, 4, 2), (1, 3, 4), (1, 5, 3), (1, 2, 5)]
    me.from_pydata([tuple(Vector(p) * s * 1.6 * U) for p in v], [], f)
    ob = bpy.data.objects.new("ItemDummy", me)
    coll.objects.link(ob)
    ob.location = Vector(c) * U
    ob.rotation_euler = (0, 0, R(30))
    set_mat(ob, pmat(look(hexc, "Neon"), emit=1.3))
    return ob


def add_light(coll, name, kind, pos, target, hexc, watts, spot_deg=50, radius=0.3):
    ld = bpy.data.lights.new(name, kind)
    ld.energy = watts
    ld.color = K.hex_rgb(hexc)
    try:
        ld.shadow_soft_size = radius
    except Exception:
        pass
    try:
        ld.specular_factor = 1.0 if name in ("KeyLight", "Key") else 0.0   # pas de reflet de sphere sur la glace (apercu)
    except Exception:
        pass
    try:
        ld.use_shadow = name in ("KeyLight", "Key")
    except Exception:
        pass
    if kind == "SPOT":
        ld.spot_size = R(spot_deg)
        ld.spot_blend = 0.4
    ob = bpy.data.objects.new(name, ld)
    coll.objects.link(ob)
    ob.location = Vector(pos) * U
    if target is not None:
        d = (Vector(target) - Vector(pos))
        ob.rotation_euler = d.to_track_quat("-Z", "Y").to_euler()
    return ob


# lumieres proposees (reperes de l'arene) : (repere, classe Roblox, couleur glace, couleur obsidienne, Brightness, Range,
# Angle, Shadows, rarete ?) ; « rarete » = la couleur est celle du coffre ouvert (posee par le code)
LIGHTS = [
    ("KeyLight", "SpotLight", "E4F6FF", "F1E6FF", 3.0, 40, 55, True, False),
    ("RimLight_L", "SpotLight", "6FD3FF", "9B5CFF", 4.0, 34, 45, False, False),
    ("RimLight_R", "SpotLight", "9FE8FF", "2BD9C6", 4.0, 34, 45, False, False),
    ("HaloLight", "PointLight", "7FE6FF", "9B5CFF", 3.0, 24, None, False, True),
    ("PedestalLight", "PointLight", "7FE6FF", "9B5CFF", 2.0, 14, None, False, True),
    ("FillLight", "PointLight", "BFE4FF", "6A4C9C", 0.8, 28, None, False, False),
    ("CrystalLight_1", "PointLight", "7FE9FF", "A46BFF", 1.2, 16, None, False, False),
    ("CrystalLight_2", "PointLight", "7FE9FF", "A46BFF", 1.2, 16, None, False, False),
    ("CrystalLight_3", "PointLight", "7FE9FF", "2BD9C6", 1.2, 16, None, False, False),
    ("CrystalLight_4", "PointLight", "7FE9FF", "2BD9C6", 1.2, 16, None, False, False),
]
WATTS = {"KeyLight": 2200, "RimLight_L": 1800, "RimLight_R": 1800, "HaloLight": 700, "PedestalLight": 120,
         "FillLight": 160, "CrystalLight_1": 160, "CrystalLight_2": 160, "CrystalLight_3": 160, "CrystalLight_4": 160}


def setup_eevee(sc, res, samples):
    try:
        sc.render.engine = "BLENDER_EEVEE"
    except TypeError:
        sc.render.engine = "BLENDER_EEVEE_NEXT"
    try:
        sc.eevee.taa_render_samples = samples
    except Exception:
        pass
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    sc.render.image_settings.file_format = "PNG"
    sc.render.film_transparent = False
    try:
        sc.view_settings.view_transform = "Standard"
        sc.view_settings.look = "None"
    except Exception:
        pass


def set_world(sc, hexc, strength):
    w = sc.world or bpy.data.worlds.new("MET_World")
    sc.world = w
    w.use_nodes = True
    bg = next(n for n in w.node_tree.nodes if n.type == "BACKGROUND")
    bg.inputs["Color"].default_value = (*K.hex_rgb(hexc), 1.0)
    bg.inputs["Strength"].default_value = strength


def camera_at(sc, pos, target, vfov):
    for ob in [o for o in sc.objects if o.type == "CAMERA"]:
        bpy.data.objects.remove(ob)
    cd = bpy.data.cameras.new("Cam")
    cd.sensor_fit = "VERTICAL"
    cd.angle_y = R(vfov)
    cd.clip_start = 0.05
    cd.clip_end = 200
    cam = bpy.data.objects.new("Cam", cd)
    sc.collection.objects.link(cam)
    cam.location = Vector(pos) * U
    cam.rotation_euler = (Vector(target) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    sc.camera = cam
    return cam


def render_arena(sc, built, mdir, lookname, rarity, out_name, cams=("CameraStart",), res=(1600, 900), samples=48,
                 lid_deg=LID_OPEN_DEG):
    arena = built[ARENA]
    plinth = built[PLINTH]
    kit = built[KIT]
    for b in built.values():
        for o in b["objs"]:
            o.hide_render = True
    coll = bpy.data.collections.new("ComposeArena")
    sc.collection.children.link(coll)
    made = []
    made += copies(arena["objs"], coll)
    arena_look(made, lookname, RARITY_HEX[rarity])
    # petits socles et objets factices (raretes melangees, l'objet gagne devant)
    mix = ["Legendary", "Common", "Rare", "Epic", "Common", "Mythic", "Rare", "Common", "Epic", "Divine"]
    if lookname == "Obsidian":
        mix[0] = "Limited"
    for k in range(RING_N):
        p, _ = arena["info"]["markers"][f"Slot_{k + 1:02d}"]
        pc = copies(plinth["objs"], coll, loc=p)
        arena_look(pc, lookname, RARITY_HEX[mix[k]])
        made += pc
        made.append(item_dummy(coll, (p[0], p[1], p[2] + PLINTH_H + 0.25), RARITY_HEX[mix[k]], s=0.75))
    # coffre ouvert sur le socle
    hinge = kit["info"]["markers"]["LidHinge"][0]
    cc = copies(chest_objs(kit["objs"], rarity), coll, loc=(0, 0, PED_TOP), lid_deg=lid_deg,
                hinge=hinge)
    chest_look(cc, rarity)
    made += cc
    # avatar de 5 studs (echelle) a cote du socle
    made += V.person(coll, -12.8, 3.0)
    # lumieres
    lights = []
    mk = arena["info"]["markers"]
    for (nm, cls, ice, obs, br, rng_, ang, sh, rar) in LIGHTS:
        if nm == "PedestalLight":   # sans ombre dans Roblox : traverse le socle ; dans Blender, fausse tache
            continue
        p, d = mk[nm]
        hexc = RARITY_HEX[rarity] if rar else (ice if lookname == "Ice" else obs)
        tgt = (Vector(p) + Vector(d)) if d is not None else None
        lights.append(add_light(coll, nm, "SPOT" if cls == "SpotLight" else "POINT", p, tgt, hexc, WATTS[nm],
                                spot_deg=ang or 50))
    set_world(sc, "0B1220" if lookname == "Ice" else "120C1E", 0.35 if lookname == "Ice" else 0.6)
    setup_eevee(sc, res, samples)
    outs = []
    cam_specs = {"CameraStart": CAM_START, "CameraZoom": CAM_ZOOM, "CameraChest": CAM_CHEST}
    for cname in cams:
        p, t, fov = cam_specs[cname]
        camera_at(sc, p, t, fov)
        path = os.path.join(mdir, f"{out_name}_{cname}.png" if len(cams) > 1 else f"{out_name}.png")
        sc.render.filepath = path
        bpy.ops.render.render(write_still=True)
        print(f"RENDER {os.path.basename(path)} {res[0]}x{res[1]}", flush=True)
        outs.append(path)
    for o in made + lights:
        bpy.data.objects.remove(o)
    bpy.data.collections.remove(coll)
    return outs


def render_chests(sc, built, mdir, res=(2200, 640), samples=48):
    """Planche des 7 coffres (Commun a gauche -> Limited), fermes puis ouverts a 105 degres, avatar de 5 studs."""
    kit = built[KIT]
    for b in built.values():
        for o in b["objs"]:
            o.hide_render = True
    hinge = kit["info"]["markers"]["LidHinge"][0]
    step = 7.6
    tiles = []
    for row, lid in (("closed", 0.0), ("open", LID_OPEN_DEG)):
        coll = bpy.data.collections.new("ComposeChests")
        sc.collection.children.link(coll)
        made, lights = [], []
        # la camera regarde vers -Y : +X est a gauche de l'image
        made += V.person(coll, step * 3 + 5.2, 0.0)
        for i, rar in enumerate(RARITY_ORDER):
            x = step * 3 - i * step
            c = copies(chest_objs(kit["objs"], rar), coll, loc=(x, 0.0, 0), lid_deg=lid, hinge=hinge)
            chest_look(c, rar)
            made += c
        me = bpy.data.meshes.new("SheetFloor")
        s_ = 80 * U
        me.from_pydata([(-s_, -s_, 0), (s_, -s_, 0), (s_, s_, 0), (-s_, s_, 0)], [], [(0, 1, 2, 3)])
        fl = bpy.data.objects.new("SheetFloor", me)
        coll.objects.link(fl)
        set_mat(fl, pmat(look("2C3A55", "Slate")))
        made.append(fl)
        lights.append(add_light(coll, "Key", "SPOT", (-6, 34, 24), (0, 0, 2), "FFF4E6", 17000, spot_deg=80, radius=1.5))
        lights.append(add_light(coll, "Rim", "SPOT", (8, -30, 16), (0, 0, 2), "8FD8FF", 14000, spot_deg=80, radius=1.5))
        set_world(sc, "1A2638", 0.9)
        setup_eevee(sc, res, samples)
        camera_at(sc, (2.6, 52.0, 15.0), (2.6, 0.0, 2.4), 21)
        p = os.path.join(mdir, f"_tile_{row}.png")
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        tiles.append(p)
        for o in made + lights:
            bpy.data.objects.remove(o)
        bpy.data.collections.remove(coll)
    path = os.path.join(mdir, "chests_rarity_sheet.png")
    S.save_grid(tiles, 1, path)
    print(f"RENDER chests_rarity_sheet.png {res[0]}x{2 * res[1]}", flush=True)
    return [path] + render_chest_closeups(sc, built, mdir)


def render_chest_closeups(sc, built, mdir, res=(620, 540), samples=32):
    """Gros plans trois-quarts (cadrage des designs 05 a 11) : 7 coffres fermes + Legendaire ouvert, grille 4 x 2."""
    kit = built[KIT]
    hinge = kit["info"]["markers"]["LidHinge"][0]
    tiles = []
    for rar, lid in [(r, 0.0) for r in RARITY_ORDER] + [("Legendary", LID_OPEN_DEG)]:
        coll = bpy.data.collections.new("ComposeClose")
        sc.collection.children.link(coll)
        made = copies(chest_objs(kit["objs"], rar), coll, lid_deg=lid, hinge=hinge)
        chest_look(made, rar)
        me = bpy.data.meshes.new("CloseFloor")
        s_ = 40 * U
        me.from_pydata([(-s_, -s_, 0), (s_, -s_, 0), (s_, s_, 0), (-s_, s_, 0)], [], [(0, 1, 2, 3)])
        fl = bpy.data.objects.new("CloseFloor", me)
        coll.objects.link(fl)
        set_mat(fl, pmat(look("C9CED6", "Slate")))
        made.append(fl)
        lights = [add_light(coll, "Key", "SPOT", (-7, 12, 13), (0, 0, 2), "FFF4E6", 3800, spot_deg=60, radius=1.2),
                  add_light(coll, "Rim", "SPOT", (8, -9, 9), (0, 0, 2.5), "BFE4FF", 3500, spot_deg=60, radius=1.2)]
        if lid:
            lights.append(add_light(coll, "LidGlow", "POINT", (0, 0, ZT + 0.4), None, RARITY_HEX[rar], 260))
        set_world(sc, "B8BEC8", 0.55)
        setup_eevee(sc, res, samples)
        camera_at(sc, (6.2, 9.6, 6.6), (0.15, 0.0, 2.35), 36)
        p = os.path.join(mdir, f"_close_{len(tiles)}.png")
        sc.render.filepath = p
        bpy.ops.render.render(write_still=True)
        tiles.append(p)
        for o in made + lights:
            bpy.data.objects.remove(o)
        bpy.data.collections.remove(coll)
    path = os.path.join(mdir, "chests_closeup_sheet.png")
    S.save_grid(tiles, 4, path)
    print(f"RENDER chests_closeup_sheet.png {4 * res[0]}x{2 * res[1]}", flush=True)
    return [path]


# =========================================================================================================
# Script de finition Studio (genere)
def cf(p, d=None):
    q = V.rb(p)
    if d is None:
        return f"CFrame.new({V.num(q[0])}, {V.num(q[1])}, {V.num(q[2])})"
    dd = V.rb(d)
    return (f"CFrame.lookAt(Vector3.new({V.num(q[0])}, {V.num(q[1])}, {V.num(q[2])}), "
            f"Vector3.new({V.num(q[0] + dd[0])}, {V.num(q[1] + dd[1])}, {V.num(q[2] + dd[2])}))")


def luau_look(lk):
    return (f"{{ color = \"{lk['color']}\", material = \"{lk['material']}\", transparency = {V.num(lk['transparency'], 2)}, "
            f"reflectance = {V.num(lk['reflectance'], 2)} }}")


def write_finish(path, models):
    by = {m["name"]: m for m in models}
    L = ["--!strict",
         f"-- {os.path.basename(path)} : GÉNÉRÉ par tools/blender/model_chest_arena.py (ne pas éditer à la main).",
         "-- Propriétaire : art-blender-artist. Outil d'import, pas du code de jeu : rien ici n'est chargé par le jeu.",
         "-- Arène d'ouverture des coffres « grotte de glace » et 7 coffres de rareté (DEC-133).",
         "-- Usage (Studio Director, MET_Sandbox, mode Édition, APRÈS le « oui » du créateur pour ce lot) :",
         f"--   0. créer ReplicatedStorage.MET_Assets.{FOLDER} s'il n'existe pas ;",
         "--   1. un envoi Open Cloud par FBX (3 envois), insert_asset dans Workspace.MET_ImportStaging, puis FinishImport :"]
    for m in models:
        x, y, z = m["size"]
        L.append(f"--      FinishImport {{ name = \"{m['name']}\", folder = \"{FOLDER}\", x = {V.num(x, 2)}, y = {V.num(y, 2)}, "
                 f"z = {V.num(z, 2)}, parts = {m['parts']} }}")
    L += [f"--   2. sélectionner les 3 Models rangés dans ReplicatedStorage.MET_Assets.{FOLDER} et coller ce fichier dans la",
          "--      barre de commande.",
          "-- Arène : MeshParts ancrées sans collision, look « glace » (matières, couleurs, transparences), attributs",
          "--   MET_Obsidian_* sur chaque pièce (look Limited), Part invisible `Markers` (repères nommés), lumières sous les",
          "--   repères (CREATE_LIGHTS), dossier `Colliders` ; puis copie `<nom>_Obsidian` (mêmes MeshId, look obsidienne).",
          "-- Socle d'objet : même traitement (repère ItemSpot, pièce Neon `Glow`).",
          f"-- Kit des coffres : construit MET_Assets.{FOLDER}.Chests.<Rareté> (Common … Limited) par clonage des pièces",
          "--   du kit (mêmes MeshId) : PrimaryPart `Base`, Attachment `Hinge`, Model `Lid` pivoté sur la charnière, `Glow`",
          "--   Neon éteint + PointLight `LidLight`, `Markers`, `Colliders`, attributs. Le kit reste en place (source).",
          "-- Ne refait rien de ce qui existe déjà. Annulable (Ctrl+Z). Statut : généré, NON exécuté.",
          "local Selection = game:GetService(\"Selection\")",
          "local ChangeHistoryService = game:GetService(\"ChangeHistoryService\")",
          "",
          "local CREATE_LIGHTS = true -- lumières proposées posées sous les repères de l'arène (le code peut les régler)",
          "local MAKE_OBSIDIAN_COPY = true -- copie de l'arène au look obsidienne (coffre Limited)",
          f"local GLOW_REST = Color3.fromHex(\"{GLOW_REST}\")",
          f"local LID_OPEN_DEG = {LID_OPEN_DEG}",
          "",
          "type Look = { color: string, material: string, transparency: number, reflectance: number }",
          "type Box = { name: string, cf: CFrame, size: Vector3 }",
          "",
          "-- Bois du coffre Commun : copies _met Poly Haven CC0 déjà envoyées (rough_wood)"]
    ids = V.TEX["WoodLight"][2]
    L.append(f"local WOOD_MAPS = {{ \"rbxassetid://{ids[0]}\", \"rbxassetid://{ids[1]}\", \"rbxassetid://{ids[2]}\" }}")
    L += ["", "local ARENA_LOOKS: { [string]: { [string]: Look } } = {"]
    for ln, d in ARENA_LOOKS.items():
        L.append(f"\t{ln} = {{")
        for k, lk in d.items():
            L.append(f"\t\t{k} = {luau_look(lk)},")
        L.append("\t},")
    L += ["}", "", "local CHEST_LOOKS: { [string]: { [string]: Look } } = {"]
    for rar in RARITY_ORDER:
        L.append(f"\t{rar} = {{")
        for g, lk in CHEST_LOOKS[rar].items():
            L.append(f"\t\t{g} = {luau_look(lk)},")
        L.append("\t},")
    L += ["}", "", "local CHEST_ORDER = { " + ", ".join(f"\"{r}\"" for r in RARITY_ORDER) + " }",
          "local SHARED = { " + ", ".join(f"\"{g}\"" for g in SHARED) + " }",
          "local TIER_PARTS: { [string]: { string } } = {"]
    for rar in RARITY_ORDER:
        L.append(f"\t{rar} = {{ " + ", ".join(f"\"{g}\"" for g in TIER_PARTS[rar]) + " },")
    L += ["}", "local LID_GROUPS: { [string]: boolean } = {"]
    L += [f"\t{g} = true," for g in sorted(LID_GROUPS)]
    L += ["}", "local RARITY_COLOR: { [string]: string } = {"]
    L += [f"\t{r} = \"{RARITY_HEX[r]}\"," for r in RARITY_ORDER]
    L += ["}", "local LIDLIGHT: { [string]: { number } } = {"]
    L += [f"\t{r} = {{ {LIDLIGHT[r][0]}, {LIDLIGHT[r][1]} }}," for r in RARITY_ORDER]
    L += ["}", "-- pièces dont la teinte est animée par le code (Art Bible §47.3, §55.3)",
          "local COLOR_CYCLE: { [string]: { [string]: string } } = {"]
    cyc = {}
    for (r, g), v in COLOR_CYCLE.items():
        cyc.setdefault(r, {})[g] = v
    for r, d in cyc.items():
        L.append(f"\t{r} = {{ " + ", ".join(f"{g} = \"{v}\"" for g, v in d.items()) + " },")
    L += ["}", "",
          "type LightSpec = { marker: string, class: string, ice: string, obsidian: string, brightness: number, range: number,",
          "\tangle: number?, shadows: boolean, rarity: boolean }",
          "local LIGHTS: { LightSpec } = {"]
    for (nm, cls, ice, obs, br, rng_, ang, sh, rar) in LIGHTS:
        a_ = f", angle = {ang}" if ang else ""
        L.append(f"\t{{ marker = \"{nm}\", class = \"{cls}\", ice = \"{ice}\", obsidian = \"{obs}\", brightness = {br}, "
                 f"range = {rng_}{a_}, shadows = {'true' if sh else 'false'}, rarity = {'true' if rar else 'false'} }},")
    L += ["}", ""]
    am, pm, km = by[ARENA], by[PLINTH], by[KIT]

    def markers_block(m, ind="\t"):
        out = [f"{ind}markers = {{"]
        for nm, (p, d) in m["markers"].items():
            out.append(f"{ind}\t{nm} = {cf(p, d)},")
        out.append(f"{ind}}},")
        return out

    def cols_block(m, ind="\t"):
        out = [f"{ind}colliders = {{"]
        for name, c, s, truss in m["cols"].luau():
            out.append(f"{ind}\t{{ name = \"{name}\", cf = CFrame.new({c}), size = Vector3.new({s[0]:.3f}, {s[1]:.3f}, {s[2]:.3f}) }},")
        out.append(f"{ind}}},")
        return out
    L += [f"local ARENA_NAME = \"{ARENA}\"", f"local PLINTH_NAME = \"{PLINTH}\"", f"local KIT_NAME = \"{KIT}\"", "",
          "local ARENA = {"] + markers_block(am) + cols_block(am) + [
          f"\tattrs = {{ RingRadius = {V.num(RING_R)}, SlotCount = {RING_N}, PlinthHeight = {V.num(PLINTH_H)}, "
          f"CameraStartFov = {CAM_START[2]}, CameraZoomFov = {CAM_ZOOM[2]}, CameraChestFov = {CAM_CHEST[2]} }},", "}",
          "local PLINTH = {"] + markers_block(pm) + ["}", "local KIT = {",
          f"\thinge = {cf(km['markers']['LidHinge'][0])},"] + markers_block(km) + cols_block(km) + ["}", ""]
    groups = {}
    for pn in am["rr"]["parts"]:
        g, k = group_of(pn)
        if g:
            groups.setdefault(g, set()).add(k)
    multi = sorted(g for g, ks in groups.items() if len(ks) > 1)
    L += ["-- groupes de l'arène à plusieurs matières : la pièce s'appelle <Groupe><Clé> (ex. HaloGold, HaloRarity)",
          "local MULTI_KEY: { [string]: boolean } = { " + ", ".join(f"{g} = true" for g in multi) + " }", ""]
    L += LUAU_BODY.split("\n")
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")


LUAU_BODY = r'''local function materialOf(name: string): Enum.Material
	local ok, value = pcall(function()
		return (Enum.Material :: any)[name]
	end)
	return if ok and value then value else Enum.Material.SmoothPlastic
end

local function applyLook(part: BasePart, lk: Look)
	part.Color = Color3.fromHex(lk.color)
	local okMat = pcall(function()
		part.Material = materialOf(lk.material)
	end)
	if not okMat then
		part.Material = Enum.Material.SmoothPlastic -- ex. CrackedLava refusée : repli sûr
	end
	part.Transparency = lk.transparency
	part.Reflectance = lk.reflectance
	if lk.material == "Neon" or lk.material == "Glass" or lk.transparency > 0 then
		part.CastShadow = false
	end
end

local function invisiblePart(name: string, cf: CFrame, size: Vector3, collide: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = collide
	p.CanQuery = collide
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = size
	p.CFrame = cf
	return p
end

local function splitName(part: Instance): (string?, string?)
	local group, key = string.match(part.Name, "_(%a+)_(%a+)$")
	if key == nil then
		key = string.match(part.Name, "_(%a+)$")
	end
	return group, key
end

local function meshesOf(model: Instance): { MeshPart }
	local out: { MeshPart } = {}
	for _, d in model:GetDescendants() do
		if d:IsA("MeshPart") then
			table.insert(out, d)
		end
	end
	return out
end

local function prep(part: MeshPart)
	part.Anchored = true
	part.CanCollide = false
	part.CanTouch = false
	part.CanQuery = false
end

local function addMarkers(model: Model, pivot: CFrame, markers: { [string]: CFrame }): (Part, number)
	local host = invisiblePart("Markers", pivot, Vector3.new(0.2, 0.2, 0.2), false)
	local n = 0
	for nm, c in markers do
		local att = Instance.new("Attachment")
		att.Name = nm
		att.CFrame = c
		att.Parent = host
		n += 1
	end
	host.Parent = model
	return host, n
end

local function addColliders(model: Model, pivot: CFrame, boxes: { Box }): number
	local folder = Instance.new("Folder")
	folder.Name = "Colliders"
	for _, b in boxes do
		invisiblePart(b.name, pivot * b.cf, b.size, true).Parent = folder
	end
	folder.Parent = model
	return #boxes
end

-- Look d'arène (glace / obsidienne) sur un Model déjà fini ; lumières recolorées aussi. Exposé en attribut pour le code.
local function setArenaLook(model: Model, lookName: string)
	for _, part in meshesOf(model) do
		local _, nameKey = splitName(part)
		local attrKey = part:GetAttribute("MET_Key") -- pièces déjà renommées (Shell, Floor…) : la clé est dans l'attribut
		local key = if typeof(attrKey) == "string" then attrKey else nameKey
		local lk = if key then ARENA_LOOKS[lookName][key] else nil
		if lk then
			applyLook(part, lk)
		end
	end
	for _, l in model:GetDescendants() do
		if l:IsA("Light") then
			local c = l:GetAttribute(if lookName == "Obsidian" then "MET_ObsidianColor" else "MET_IceColor")
			if typeof(c) == "string" then
				l.Color = Color3.fromHex(c)
			end
		end
	end
	model:SetAttribute("Look", lookName)
end

local function finishArena(model: Model): string
	local pivot = model:GetPivot()
	local meshes = meshesOf(model)
	for _, part in meshes do
		prep(part)
		local group, key = splitName(part)
		if key == "Anchor" then
			part.Transparency = 1
			part.CastShadow = false
			continue
		end
		if group then
			part:SetAttribute("MET_Group", group)
		end
		if key then
			part:SetAttribute("MET_Key", key)
			local ob = ARENA_LOOKS.Obsidian[key]
			if ob then
				part:SetAttribute("MET_Obsidian_Color", ob.color)
				part:SetAttribute("MET_Obsidian_Material", ob.material)
				part:SetAttribute("MET_Obsidian_Transparency", ob.transparency)
				part:SetAttribute("MET_Obsidian_Reflectance", ob.reflectance)
			end
			if key == "Rarity" then
				part:SetAttribute("MET_RarityColor", true) -- couleur posée par le code
			end
		end
		-- noms pour le code (voir la fiche) : Shell, Floor, PedestalDaisIce, PedestalPedIce, Filet, PedGlow, Runes, Frame,
		-- HaloGold, HaloRarity, HaloRunes, Spikes, Crystals, FloatA, FloatB, Drift, Veins, Shafts
		if group then
			part.Name = if MULTI_KEY[group] then group .. (key or "") else group
		end
	end
	local host, nMarkers = addMarkers(model, pivot, ARENA.markers)
	for k, v in ARENA.attrs do
		host:SetAttribute(k, v)
	end
	local nLights = 0
	if CREATE_LIGHTS then
		for _, ls in LIGHTS do
			local att = host:FindFirstChild(ls.marker)
			if att and att:IsA("Attachment") then
				local l: Light = if ls.class == "SpotLight" then Instance.new("SpotLight") else Instance.new("PointLight")
				l.Name = ls.marker
				l.Brightness = ls.brightness
				l.Shadows = ls.shadows
				l.Color = Color3.fromHex(ls.ice)
				l:SetAttribute("MET_IceColor", ls.ice)
				l:SetAttribute("MET_ObsidianColor", ls.obsidian)
				l:SetAttribute("MET_RarityColor", ls.rarity)
				if l:IsA("SpotLight") then
					l.Range = ls.range
					l.Angle = ls.angle or 45
					l.Face = Enum.NormalId.Front -- l'Attachment regarde la cible (LookVector)
				elseif l:IsA("PointLight") then
					l.Range = ls.range
				end
				l.Parent = att
				nLights += 1
			end
		end
	end
	local nCols = addColliders(model, pivot, ARENA.colliders)
	setArenaLook(model, "Ice")
	model:SetAttribute("MET_AssetName", ARENA_NAME)
	local msg = `{#meshes} MeshParts, {nMarkers} repères, {nLights} lumières, {nCols} Parts de collision, look Ice`
	if MAKE_OBSIDIAN_COPY then
		local parent = model.Parent
		local copyName = ARENA_NAME .. "_Obsidian"
		if parent and parent:FindFirstChild(copyName) == nil then
			local copy = model:Clone()
			copy.Name = copyName
			setArenaLook(copy, "Obsidian")
			copy.Parent = parent
			msg ..= ` ; copie {copyName} (look Obsidian)`
		end
	end
	return msg
end

local function finishPlinth(model: Model): string
	local pivot = model:GetPivot()
	local meshes = meshesOf(model)
	for _, part in meshes do
		prep(part)
		local group, key = splitName(part)
		if key then
			local lk = ARENA_LOOKS.Ice[key]
			if lk then
				applyLook(part, lk)
			end
			local ob = ARENA_LOOKS.Obsidian[key]
			if ob then
				part:SetAttribute("MET_Obsidian_Color", ob.color)
				part:SetAttribute("MET_Obsidian_Material", ob.material)
				part:SetAttribute("MET_Obsidian_Transparency", ob.transparency)
				part:SetAttribute("MET_Obsidian_Reflectance", ob.reflectance)
			end
		end
		if group then
			part.Name = group -- Body, Top, Glow
		end
		if group == "Glow" then
			part.CastShadow = false
			part:SetAttribute("MET_RarityColor", true)
		end
	end
	local _, n = addMarkers(model, pivot, PLINTH.markers)
	model:SetAttribute("MET_AssetName", PLINTH_NAME)
	return `{#meshes} MeshParts, {n} repères`
end

local function buildChest(kit: Model, rarity: string, dest: Folder): string
	local pivot = kit:GetPivot()
	local keep: { [string]: boolean } = {}
	for _, g in SHARED do
		keep[g] = true
	end
	for _, g in TIER_PARTS[rarity] do
		keep[g] = true
	end
	local model = Instance.new("Model")
	model.Name = rarity
	local lid = Instance.new("Model")
	lid.Name = "Lid"
	local base: MeshPart? = nil
	local lidMain: MeshPart? = nil
	local glow: MeshPart? = nil
	local n = 0
	for _, src in meshesOf(kit) do
		local group, key = splitName(src)
		if group == nil or key == "Anchor" or not keep[group] then
			continue
		end
		local part = src:Clone()
		prep(part)
		part.Transparency = 0
		part:SetAttribute("MET_Group", group)
		local lk = CHEST_LOOKS[rarity][group]
		if group == "Glow" then
			part.Material = Enum.Material.Neon
			part.Color = GLOW_REST
			part.CastShadow = false
			part.Name = "Glow"
			glow = part
		elseif group == "Seam" then
			-- liseré entre caisse et couvercle : couleur de la rareté, allumé même fermé (designs du créateur)
			part.Material = Enum.Material.Neon
			part.Color = Color3.fromHex(RARITY_COLOR[rarity])
			part.CastShadow = false
			part.Name = "Seam"
			part:SetAttribute("MET_RarityColor", true)
		elseif lk then
			applyLook(part, lk)
			part.Name = if group == "Body" then "Base" elseif group == "Lid" then "LidShell" else group
		end
		local cyc = COLOR_CYCLE[rarity]
		if cyc and cyc[group] then
			part:SetAttribute("MET_ColorCycle", cyc[group])
		end
		if rarity == "Common" and (group == "Body" or group == "Lid") then
			local ok, err = pcall(function()
				local sa = Instance.new("SurfaceAppearance")
				sa.ColorMap = WOOD_MAPS[1]
				sa.NormalMap = WOOD_MAPS[2]
				sa.RoughnessMap = WOOD_MAPS[3]
				sa.Parent = part
			end)
			if not ok then
				warn(`[MET] SurfaceAppearance refusée ({rarity}.{part.Name}) : {err}`)
			end
		end
		if group == "Body" then
			base = part
		end
		if group == "Lid" then
			lidMain = part
		end
		part.Parent = if LID_GROUPS[group] then lid else model
		n += 1
	end
	if base == nil or lidMain == nil or glow == nil then
		model:Destroy()
		lid:Destroy()
		return `{rarity} : Base, couvercle ou Glow introuvable, coffre non construit`
	end
	local basePart = base :: MeshPart
	local lidPart = lidMain :: MeshPart
	local glowPart = glow :: MeshPart
	model.PrimaryPart = basePart
	basePart.PivotOffset = basePart.CFrame:ToObjectSpace(pivot)
	local hingeWorld = pivot * KIT.hinge
	local hinge = Instance.new("Attachment")
	hinge.Name = "Hinge"
	hinge.Parent = basePart
	hinge.WorldCFrame = hingeWorld
	lid.PrimaryPart = lidPart
	lidPart.PivotOffset = lidPart.CFrame:ToObjectSpace(hingeWorld)
	lid.Parent = model
	local light = Instance.new("PointLight")
	light.Name = "LidLight"
	light.Brightness = 0
	light.Range = LIDLIGHT[rarity][2]
	light.Shadows = false
	light.Color = Color3.fromHex(RARITY_COLOR[rarity])
	light:SetAttribute("MET_OpenBrightness", LIDLIGHT[rarity][1])
	light.Parent = glowPart
	addColliders(model, pivot, KIT.colliders)
	addMarkers(model, pivot, KIT.markers)
	model:SetAttribute("ChestRarity", rarity)
	model:SetAttribute("RarityColor", RARITY_COLOR[rarity])
	model:SetAttribute("MET_AssetName", "MET_ChestArena_Chest_" .. rarity)
	model:SetAttribute("LidOpenDeg", LID_OPEN_DEG)
	model:SetAttribute("ArenaLook", if rarity == "Limited" then "Obsidian" else "Ice")
	model.WorldPivot = pivot
	model.Parent = dest
	return `{rarity} : {n} MeshParts (couvercle {#lid:GetChildren()} pièces)`
end

local function finishKit(kit: Model): string
	for _, part in meshesOf(kit) do
		prep(part)
		local _, key = splitName(part)
		if key == "Anchor" then
			part.Transparency = 1
			part.CastShadow = false
		end
	end
	kit:SetAttribute("MET_AssetName", KIT_NAME)
	kit:SetAttribute("MET_Source", true)
	local parent = kit.Parent
	if parent == nil then
		return "kit sans parent : rien construit"
	end
	local dest = parent:FindFirstChild("Chests")
	if dest == nil then
		local f = Instance.new("Folder")
		f.Name = "Chests"
		f.Parent = parent
		dest = f
	end
	local lines = {}
	for _, rarity in CHEST_ORDER do
		if (dest :: Instance):FindFirstChild(rarity) then
			table.insert(lines, `{rarity} : déjà construit, rien refait`)
		else
			table.insert(lines, buildChest(kit, rarity, dest :: Folder))
		end
	end
	return table.concat(lines, " | ")
end

local recording = ChangeHistoryService:TryBeginRecording("MET : finition de l'arène des coffres")
local done = 0
for _, root in Selection:Get() do
	if not root:IsA("Model") then
		warn(`[MET] Ignoré (pas un Model) : {root:GetFullName()}`)
		continue
	end
	local model = root :: Model
	local stored = model:GetAttribute("MET_AssetName")
	local assetName = if typeof(stored) == "string" then stored else model.Name
	if model:FindFirstChild("Markers") and assetName ~= KIT_NAME then
		warn(`[MET] Déjà fini, rien refait : {model:GetFullName()}`)
		continue
	end
	local msg: string
	if assetName == ARENA_NAME then
		msg = finishArena(model)
	elseif assetName == PLINTH_NAME then
		msg = finishPlinth(model)
	elseif assetName == KIT_NAME then
		msg = finishKit(model)
	else
		warn(`[MET] Ignoré (modèle inconnu) : {model:GetFullName()}`)
		continue
	end
	done += 1
	print(`[MET] {assetName} : {msg}`)
end
if recording then
	ChangeHistoryService:FinishRecording(recording, Enum.FinishRecordingOperation.Commit)
end
print(`[MET] Arène des coffres : {done} modèle(s) finis`)'''


# =========================================================================================================
# Fiche d'import
ARENA_ROLE = {
    "Shell": "`Shell` : coque de la grotte (normales vers l'intérieur : invisible de l'extérieur)",
    "Floor": "`Floor` : sol de glace",
    "Pedestal": "`PedestalDaisIce` / `PedestalPedIce` : 3 gradins de glace claire, escalier avant, dalle translucide",
    "Filet": "`Filet` : filets d'or des gradins, cadre hexagonal au sol, chevrons de l'escalier (violet lumineux en obsidienne)",
    "PedGlow": "`PedGlow` : plaque sous la dalle, incrustations « trait - losange - trait » du 2e gradin (**couleur de rareté**)",
    "Runes": "`Runes` : cercle de runes au sol, 4 cercles, 128 runes, graduations (pièces **plates**, 2 triangles par trait)",
    "Halo": "`HaloGold` (cadre d'or), `HaloGoldGlow` (arêtes et 6 pointes lumineuses), `HaloRarity` (anneau, **couleur de "
            "rareté**) : cadre hexagonal derrière le coffre, tourne autour de `HaloCenter`",
    "HaloRunes": "`HaloRunes` : 30 runes plates sur le cadre (tournent avec le cadre)",
    "Veins": "`Veins` : fissures plates du sol, des parois et des arches (givre blanc en glace, veines violettes en obsidienne)",
    "Shafts": "`Shafts` : 4 rayons de lumière plats derrière le coffre (Neon transparence 0,86, face à la caméra)",
    "Frame": "`Frame` : arches de blocs de glace, pieds de cristaux, 12 barres de glace autour du cercle",
    "Spikes": "`Spikes` : stalactites, cristaux des parois, glaçons des arches (translucides)",
    "Crystals": "`Crystals` : 4 grappes de cristaux lumineux (sources des lumières `CrystalLight_*`)",
    "FloatA": "`FloatA` : 8 éclats flottants (montent et descendent, phase 0)",
    "FloatB": "`FloatB` : 8 éclats flottants (phase opposée)",
    "Drift": "`Drift` : congères au pied des parois",
    "Body": "`Body` : socle de pierre (pied, fût à losanges gravés, chapiteau)", "Top": "`Top` : dalle de glace translucide",
    "Glow": "`Glow` : liseré entre fût et chapiteau + plaque vue à travers la dalle (**couleur de rareté**)",
}
MARKER_DOC = {
    "ChestSpot": "dessus du socle : y poser le pivot du coffre (face avant vers la caméra)",
    "PedestalLight": "PointLight de rareté sous le coffre (sans ombre : traverse le socle)",
    "BurstOrigin": "départ de l'explosion de rayons (LookVector vers le haut)",
    "RingCenter": "centre du cercle des socles, au niveau du bas des socles",
    "WinSlot": "= `Slot_01` : place devant la caméra où la roue s'arrête sur l'objet gagné",
    "HaloCenter": "centre du halo (LookVector vers la caméra) : axe de sa rotation lente",
    "HaloLight": "PointLight de rareté devant le halo",
    "KeyLight": "SpotLight principale (LookVector vers le coffre)",
    "RimLight_L": "contre-jour côté −X (SpotLight, LookVector vers le coffre)",
    "RimLight_R": "contre-jour côté +X (SpotLight, LookVector vers le coffre)",
    "FillLight": "débouchage doux, devant, en hauteur (V2 : reculé pour ne pas brûler le socle de devant)",
    "ShaftTop": "haut des rayons de lumière (le code peut les faire respirer : transparence 0,8 ↔ 0,92)",
    "Sparkle_Halo": "étincelles dorées autour du cadre (ParticleEmitter)",
    "Snow_1": "flocons qui tombent du plafond (ParticleEmitter, LookVector vers le bas)",
    "Snow_2": "flocons (idem)", "Snow_3": "flocons (idem, devant)",
    "Mist_1": "brume rase au sol (ParticleEmitter lent)", "Mist_2": "brume rase (idem)", "Mist_3": "brume rase (idem, fond)",
    "Sound_Ambience": "son d'ambiance de la grotte (souffle grave, en boucle)",
    "Sound_Drip_1": "gouttes d'eau ponctuelles", "Sound_Drip_2": "gouttes d'eau ponctuelles",
    "Sound_Wind": "vent lointain au fond de la grotte",
    "CameraStart": "caméra fixe d'ouverture (LookVector = visée)",
    "CameraZoom": "caméra rapprochée sur l'objet gagné (`WinSlot`)",
    "CameraChest": "caméra rapprochée sur le coffre (ouverture)",
    "DustEmitter_1": "poussière de givre (haut, au-dessus du socle)",
    "DustEmitter_2": "poussière de givre (devant)",
    "ItemSpot": "dessus du petit socle : y poser le pivot de l'objet tiré",
    "GlowCenter": "lueur", "LidHinge": "charnière (axe X)", "BeamOrigin": "rayon de rareté (vers le haut)",
    "Burst": "au-dessus du couvercle : gerbe, étincelles",
}


def lk_txt(lk):
    t = f"{lk['material']} #{lk['color']}"
    if lk["transparency"]:
        t += f", transp. {V.fr(lk['transparency'])}"
    if lk["reflectance"]:
        t += f", refl. {V.fr(lk['reflectance'])}"
    return t


def write_fiche(path, models, chests, renders, blend_rel, anim):
    fr, num = V.fr, V.num
    by = {m["name"]: m for m in models}
    tot = sum(m["rr"]["triangles"] for m in models)
    L = [f"# Import — Arène d'ouverture des coffres « grotte de glace » et 7 coffres de rareté — {V.TODAY}", "",
         "Statut : **généré, exporté, FBX relu dans Blender** (exécuté localement). **Rien n'est importé dans Studio**, "
         "pas vérifié en jeu. Import seulement après le « oui » du créateur pour ce lot (DEC-025).", "",
         "Commande : Studio Director, DEC-133 (arène 3D séparée, grotte de glace, socle hexagonal lumineux, objets en cercle "
         "sur de petits socles, coffres Commun bois → Divin arc-en-ciel, Limited en obsidienne), avec DEC-129 et DEC-130 "
         "(bande qui défile gardée en stock). Ajout validé le 2026-12-10 : mouvements des coffres (JSON + aperçus MP4).", "",
         "**V2 (2026-12-10, soir)** : refaite d'après les 11 designs du créateur "
         "(`assets/references/coffres-arene-2026-12-10/`, 01 à 11) : plus de détails sur les coffres et les arènes, "
         "**coffre Épique violet** (#9650C8, Config/Rarities). Planches **avant (V1) | après (V2) | design** : "
         "`compare_arena_ice.png` (design 02), `compare_arena_obsidian.png` (design 01), `compare_chests.png` (design 04, "
         "en bas). Mêmes caméras qu'en V1. Les JSON de mouvements n'ont pas changé (charnière au même axe) ; seuls les "
         "aperçus MP4 sont refaits.", "",
         "## Fichiers", "",
         "- Scripts (régénérables, rien à la main) : `tools/blender/model_chest_arena.py` (modèles, planches, fiche, "
         "finition) puis `tools/blender/anim_chest_arena.py` (mouvements, aperçus MP4) :",
         "  `blender --background --factory-startup --python tools/blender/model_chest_arena.py -- . [--no-render]`",
         f"- Source : `{blend_rel}`"]
    for m in models:
        L.append(f"- Export : `{m['fbx']}` ({m['fbx_kb']} Ko) → `{m['name']}`")
    for r in renders:
        L.append(f"- Planche : `{r}`")
    L += ["- Finition Studio : `tools/blender/finish_arene_coffres_studio.luau` (généré, non exécuté)",
          "- Mouvements : `assets/animations/coffres/<Rareté>.json` (7 fichiers), `index.json`, aperçus "
          "`assets/animations/coffres/apercu_<rareté>.mp4`", "",
          "## Synthèse (mesurée sur les FBX relus)", "",
          "| Modèle | Rôle | Triangles / budget | MeshParts | Size Studio X × Y × Z (studs) | Centre (X ; Z) |",
          "|---|---|---|---|---|---|"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        b = m["budget"] if m["budget"] else "—"
        L.append(f"| `{m['name']}` | {m['title']} | {m['rr']['triangles']} / {b} | {m['parts']} | {fr(x)} × {fr(y)} × {fr(z)} | "
                 f"{fr(m['centre'][0], 3)} ; {fr(m['centre'][1], 3)} |")
    scene_tris = by[ARENA]["rr"]["triangles"] + RING_N * by[PLINTH]["rr"]["triangles"] + BUDGET_CHEST
    L += ["", f"**Total des 3 FBX : {tot} triangles.** Scène vue : arène + {RING_N} socles (même MeshId) + 1 coffre "
          f"(≤ {BUDGET_CHEST}) = **{scene_tris} triangles au plus, hors objets tirés** (budget proposé pour toute l'arène : "
          f"{BUDGET_ARENA} ; il reste ~{BUDGET_ARENA - scene_tris} triangles pour les {RING_N} objets).", "",
          "Repère : studs, repère du pivot de chaque modèle après `FinishImport` (au sol, au centre, **face avant vers −Z** : "
          "la caméra de l'arène est côté −Z et regarde vers +Z). Dans les planches Blender, la caméra regarde vers −Y : "
          "+X apparaît à gauche de l'image, comme dans Studio vu depuis −Z.", ""]
    m = by[ARENA]
    L += [f"## `{ARENA}` — grotte de glace", "",
          "Grotte fermée (coque 71 × 23 studs, sol utile de 60 studs), **sol à Y = 0**, caméra fixe face au socle. V2 "
          "(designs 01 à 03) : **socle à 3 gradins de glace claire bordés de filets d'or**, dalle translucide sur la lueur "
          "de rareté, incrustations « trait - losange - trait », **escalier de 3 marches** à chevrons d'or, cadre d'or "
          f"hexagonal au sol ; **cercle de runes** (4 cercles, 128 runes inventées, pièces plates) ; cercle de **{RING_N} "
          f"socles de pierre gravée posés au sol à {num(RING_R)} studs** (dessus à {num(PLINTH_Z + PLINTH_H)}, l'objet "
          f"flotte {num(ITEM_FLOAT)} stud au-dessus) ; **cadre hexagonal d'or à runes** derrière le coffre (arêtes et "
          "pointes lumineuses, anneau de rareté) ; 3 arches de blocs de glace ; stalactites, grappes de cristaux (dont 2 "
          "au premier plan) ; 4 grappes lumineuses (sources des contre-jours) ; 16 éclats flottants en 2 pièces ; "
          "congères ; **fissures** plates (givre blanc en glace, **veines violettes lumineuses** en obsidienne) ; 4 "
          "**rayons de lumière** tombant du plafond derrière le coffre.", "",
          "| MeshPart (FBX) | Triangles | Look glace | Look obsidienne (Limited) | Nom après finition et rôle |",
          "|---|---|---|---|---|"]
    for pn in sorted(m["rr"]["parts"]):
        g, k = group_of(pn)
        if k == "Anchor":
            L.append(f"| `{pn}` | {m['rr']['parts'][pn]} | invisible | invisible | repère d'emprise (2 micro-tétraèdres), Transparency 1 |")
            continue
        L.append(f"| `{pn}` | {m['rr']['parts'][pn]} | {lk_txt(ARENA_LOOKS['Ice'][k])} | {lk_txt(ARENA_LOOKS['Obsidian'][k])} | "
                 f"{ARENA_ROLE.get(g, g)} |")
    L += ["", "**Variante Limited** : mêmes MeshParts ; la finition pose sur chaque pièce `MET_Obsidian_Color`, "
          "`MET_Obsidian_Material`, `MET_Obsidian_Transparency`, `MET_Obsidian_Reflectance`, et crée une copie "
          f"`{ARENA}_Obsidian` (attribut `Look` = `Obsidian`) dans le même dossier (`MAKE_OBSIDIAN_COPY`). Le code peut "
          "aussi basculer une seule arène avec ces attributs. Les pièces Neon `Rarity` portent `MET_RarityColor = true` : "
          "couleur posée par le code.", "",
          "Repères (Attachments sous la Part invisible `Markers`, repère du pivot, studs) :", "",
          "| Repère | Position (x ; y ; z) | Orientation | Usage |", "|---|---|---|---|"]
    for nm, (p, d) in m["markers"].items():
        if d is None:
            o = "—"
        else:
            q = Vector(V.rb(d)).normalized()
            o = "LookVector " + V.frv(q, 2)
        use = MARKER_DOC.get(nm, "")
        if nm.startswith("Slot_"):
            use = "petit socle n° " + nm[5:] + " (pivot au bas du socle ; sens trigonométrique vu de dessus, 01 devant)"
        if nm.startswith("CrystalLight_"):
            use = "PointLight d'ambiance au-dessus d'une grappe de cristaux lumineux"
        if nm.startswith("Sound_Crystal_"):
            use = "tintement cristallin discret (son ponctuel) au pied d'une grappe lumineuse"
        L.append(f"| `{nm}` | {V.frv(V.rb(p))} | {o} | {use} |")
    L += ["", f"Attributs de `Markers` : `RingRadius` = {num(RING_R)}, `SlotCount` = {RING_N}, `PlinthHeight` = "
          f"{num(PLINTH_H)}, `CameraStartFov` = {CAM_START[2]}, `CameraZoomFov` = {CAM_ZOOM[2]}, `CameraChestFov` = "
          f"{CAM_CHEST[2]} (FieldOfView vertical de Roblox).",
          f"Rayon proposé du cercle : **{num(RING_R)} studs pour 8 à 12 socles** (à 12 : 5,2 studs d'un centre à l'autre, "
          "socles de 2,8 studs) ; au-delà de 11 studs, le socle de devant sort du cadre de `CameraStart`. Les repères "
          "`Slot_*` donnent la disposition par défaut à 10 ; pour N socles : "
          f"`RingCenter * CFrame.Angles(0, θ, 0) * CFrame.new(0, 0, -{num(RING_R)})`, θ = 2π·i/N, i = 0 devant la caméra.", "",
          "Collisions : dossier `Colliders`, 3 Parts invisibles (`Floor`, `Pedestal`, `Stairs`) au cas où un avatar serait montré ; "
          "aucune MeshPart ne collisionne.", "",
          "### Lumières proposées (créées par la finition sous les repères, `CREATE_LIGHTS = true`)", "",
          "| Repère | Classe | Couleur glace | Couleur obsidienne | Brightness | Range | Angle | Ombres |",
          "|---|---|---|---|---|---|---|---|"]
    for (nm, cls, ice, obs, br, rng_, ang, sh, rar) in LIGHTS:
        ci = "**rareté**" if rar else f"#{ice}"
        co = "**rareté**" if rar else f"#{obs}"
        L.append(f"| `{nm}` | {cls} | {ci} | {co} | {fr(br, 1)} | {rng_} | {ang or '—'} | {'oui' if sh else 'non'} |")
    L += ["", "- Chaque lumière porte `MET_IceColor`, `MET_ObsidianColor`, `MET_RarityColor` (true = couleur posée par le "
          "code). 10 lumières, **une seule avec ombres** (KeyLight). En qualité basse (mobile), le Lead peut couper "
          "`CrystalLight_*` et `FillLight` : les cristaux Neon restent lumineux.",
          "- Ambiance proposée pendant la scène (posée par le code, rétablie à la sortie) : `Lighting.Ambient` #1E2A3A "
          "(obsidienne #1C1426), `Bloom` Intensity 0,6, Size 24, Threshold 1,6 (fait briller les Neon), "
          "`ColorCorrection` Saturation 0,1, Contrast 0,08. La grotte est fermée : le soleil n'y entre pas (Future). "
          "**À vérifier en Studio** : coque `Glacier`, pièces `Glass` translucides et obsidienne `Glass` en qualité basse.",
          "- Placement : loin de la carte (ex. Y = −500 ou X = 20 000), arène ancrée ; avec StreamingEnabled, la cloner "
          "côté client ou `RequestStreamAroundAsync` avant la transition.",
          "- Monde vivant (DEC-103), proposé pour le Lead : `ParticleEmitter` de givre aux repères `DustEmitter_*` (image "
          "`MET_FX_FrostSparkle.png` déjà envoyée, Rate 4, Lifetime 4 à 6 s, Speed 0,3, #DDF4FF / obsidienne #C9B5FF) ; "
          "flocons lents aux repères `Snow_*` (Rate 3) ; brume rase aux repères `Mist_*` (Rate 1, Lifetime 8 s, "
          "transparence 0,85) ; étincelles dorées `Sparkle_Halo` ; `FloatA` / `FloatB` montent et descendent de 0,4 stud "
          "en 3,2 s (Sine, phases opposées) ; le cadre (`HaloGold`, `HaloGoldGlow`, `HaloRarity`, `HaloRunes`) fait un "
          "tour en 20 s autour de `HaloCenter` (accélère pendant la roue) ; `Runes` et `PedGlow` pulsent doucement ; "
          "`Shafts` respirent (transparence 0,8 ↔ 0,92, 4 s). Sons proposés (repères `Sound_*`, aucun son fourni ici) : "
          "ambiance grave en boucle, gouttes, vent lointain, tintements des cristaux. **Option « réduire les "
          "mouvements »** : éclats, cadre et rayons immobiles, poussière et flocons coupés, la caméra coupe au lieu de "
          "zoomer.", ""]
    m = by[PLINTH]
    x, y, z = m["rr"]["size_studio"]
    L += [f"## `{PLINTH}` — socle d'un objet (design 02)", "",
          f"{m['rr']['triangles']} triangles, {m['parts']} MeshParts, {fr(x)} × {fr(y)} × {fr(z)} studs. V2 : **posé au "
          "sol**, pierre grise hexagonale (pied, fût à 6 losanges gravés, chapiteau), **liseré de rareté** entre fût et "
          "chapiteau et plaque de rareté vue à travers la dalle de glace (`Glow`, `MET_RarityColor` : le code recolore "
          "chaque clone). **Un seul modèle cloné N fois** (même MeshId). Repères `ItemSpot` (**l'objet flotte "
          f"{num(ITEM_FLOAT)} stud au-dessus de la dalle**, LookVector vers −Z : pivot de l'objet) et `GlowCenter`. Même "
          "look glace / obsidienne que l'arène (attributs `MET_Obsidian_*`).", "",
          "| MeshPart | Triangles | Nom après finition |", "|---|---|---|"]
    for pn in sorted(m["rr"]["parts"]):
        L.append(f"| `{pn}` | {m['rr']['parts'][pn]} | {ARENA_ROLE.get(group_of(pn)[0], '')} |")
    m = by[KIT]
    L += ["", f"## `{KIT}` — gabarit commun et 7 coffres de rareté", "",
          "**Même gabarit pour les 7** (designs 04 à 11 : même silhouette, mêmes pieds, mêmes ferrures) : caisse 4,4 × "
          "3,0 studs, **voûte haute et creuse** (l'intérieur se voit à l'ouverture), 3,9 studs de haut fermé, 4 à 5,4 "
          "avec les ornements. **7 pièces partagées** : `Body`, `Lid`, `Trim` (bandes, cornières, pieds, plaques d'angle, "
          "serrure, charnières, poignées en anneau, rivets), `LidTrim` (2 sangles rivetées, cerclages des bouts, bord, "
          "moraillon en écusson), `Glow` (lit + trou de serrure, éteints au repos), `Seam` (**liseré de rareté** entre "
          "caisse et couvercle, allumé même fermé comme sur les designs), `Stud` (4 clous de gemme des plaques d'angle). "
          "Ornements partagés entre paliers : `Engrave` (montagnes et sapins gravés, **pièce plate**), `HaspGem` (gemme du "
          "moraillon, Commun et Rare), `Gem` + `GemSet` (gemme avant et sa monture, Épique et plus), `Scroll` (volutes "
          "plates, Légendaire et Divin). Le FBX contient toutes les pièces superposées ; la finition construit "
          f"`MET_Assets.{FOLDER}.Chests.<Rareté>` en **clonant** les pièces utiles (mêmes MeshId) et en posant matière et "
          "couleur par rareté. Crescendo : **matière** (bois → fer → marbre violet et glace → or → pierre de lave "
          "(`CrackedLava`) → nacre et or blanc → obsidienne étoilée), **silhouette** (voûte nue → rivets et bande → "
          "couronne de cristaux et glaçons → couronne à 5 flèches → cornes et flammes → ailes et étoile → éclats), "
          "**lumière** (liseré seul → gemmes → fissures de lave → aura arc-en-ciel → liserés irisés).", "",
          "| Coffre | Triangles / 2 500 | MeshParts | Size Studio X × Y × Z | Pièces en plus du gabarit | Corps ; ferrures ; ornements |",
          "|---|---|---|---|---|---|"]
    for rar in RARITY_ORDER:
        c = chests[rar]
        x, y, z = c["size_studio"]
        lk = CHEST_LOOKS[rar]
        orn = ", ".join(f"`{g}`" for g in TIER_PARTS[rar]) or "—"
        mats = f"{lk_txt(lk['Body'])} ; {lk_txt(lk['Trim'])}"
        extra = [f"{g} {lk_txt(lk[g])}" for g in TIER_PARTS[rar]]
        if extra:
            mats += " ; " + ", ".join(extra)
        if rar == "Common":
            mats += " (+ SurfaceAppearance `rough_wood` déjà envoyée)"
        L.append(f"| **{RARITY_FR[rar]}** (`{rar}`) | {c['tris']} | {c['parts']} | {fr(x)} × {fr(y)} × {fr(z)} | {orn} | {mats} |")
    L += ["", "| MeshPart du kit (FBX) | Triangles | Raretés |", "|---|---|---|"]
    for pn in sorted(m["rr"]["parts"]):
        g, k = group_of(pn)
        if k == "Anchor":
            L.append(f"| `{pn}` | {m['rr']['parts'][pn]} | repère d'emprise, jamais cloné |")
            continue
        users = [r for r in RARITY_ORDER if g in SHARED or g in TIER_PARTS[r]]
        L.append(f"| `{pn}` | {m['rr']['parts'][pn]} | {'les 7' if len(users) == 7 else ', '.join(users)} |")
    L += ["", "### Contrat pour le code (même contrat que `ChestOpening`, OUVERTURE_COFFRE §12)", "",
          f"- Rangement : `ReplicatedStorage.MET_Assets.{FOLDER}.Chests.<Common|Rare|Epic|Legendary|Mythic|Divine|Limited>` ; "
          "attributs `ChestRarity`, `RarityColor` (hex), `MET_AssetName` = `MET_ChestArena_Chest_<Rareté>`, `LidOpenDeg` "
          "(105), `ArenaLook` (`Ice`, ou `Obsidian` pour Limited).",
          "- `PrimaryPart` = `Base` (caisse) ; pivot au sol, au centre, face avant (serrure) vers −Z.",
          "- `Hinge` : Attachment sous `Base`, sur l'axe des charnières (arrière, haut de la caisse) ; `CFrame.Angles(angle, "
          "0, 0)` avec angle **positif** = ouverture.",
          "- `Lid` : Model (`LidShell`, `LidTrim`, `HaspGem` et ornements du couvercle), `PrimaryPart` = `LidShell`, pivot **sur la "
          "charnière**.",
          "- `Seam` (V2) : Neon couleur de la rareté, **allumé même fermé** (designs du créateur), `MET_RarityColor` = true. "
          "Si le Lead veut garder la surprise, il le met à #16171D jusqu'à `LightOn`.",
          f"- `Glow` : Neon éteint #{GLOW_REST} au repos (lit intérieur et trou de serrure) ; PointLight `LidLight` (Brightness 0 ; "
          "valeur d'ouverture dans `MET_OpenBrightness` : 1 en Commun → 4 en Divin et Limited, Range 8 → 16). La couleur "
          "n'apparaît **qu'une fois le couvercle ouvert** (Art Bible §47.1 ; événement `LightOn` des mouvements).",
          "- Teinte animée (attribut `MET_ColorCycle`) : Divin `DivLidAura`, `Gem` et `Seam` = `Rainbow` (7 clés de "
          "l'arc-en-ciel doré, Art Bible §47.2, 4 s par tour) ; Limited `LimIris`, `Gem` et `Seam` = `Chameleon` (violet #4B2A7A, sarcelle "
          "#0F6B6B, vert #1F6B3A, cuivre #7A4A22, 6 à 12 s). Un seul script client pour toutes.",
          "- `Markers` : `LidHinge`, `GlowCenter`, `BeamOrigin`, `Burst` ; `Colliders` : 1 Part `Body`.", ""]
    L += ["## Mouvements des coffres (JSON rejoué par le code)", "",
          "Choix : **pas de squelette, pas de Motor6D, pas d'add-on RBXMonkey** : un coffre n'a que deux corps rigides "
          "(caisse, couvercle sur sa charnière). Des CFrame rejouées par le code (TweenService ou Heartbeat) suffisent, ne "
          "demandent **aucun envoi d'animation** (ni OAuth ni Open Cloud) et gardent les MeshParts ancrées (aucune "
          "physique, aucune soudure). Les aperçus MP4 rejouent exactement les échantillons des JSON (même fonction).", "",
          "Trois clips par rareté, **plus intenses et plus longs avec la rareté** (DEC-133 point 5) :", "",
          "- `land` (une fois) : chute sur le socle, impact (`Impact`), rebond, petit roulis ; le couvercle saute.",
          "- `idle` (**boucle** tant que le joueur n'a pas cliqué) : respiration, puis salve de secousses (5 battements en "
          "Commun → 17 en Divin et Limited), le couvercle claque.",
          "- `open` (une fois) : tension (secousses qui s'accélèrent, `Rattle`), petit tassement, **le couvercle s'ouvre "
          "d'un coup** (`LidBurst`), dépasse puis rebondit sur 105°, la caisse saute et retombe (`Land`) ; `LightOn` = "
          "la lueur prend la couleur ; `Done` = la roue peut commencer.", ""]
    if anim:
        L += ["| Rareté | Intensité | `land` (s) | `idle` boucle (s) | `open` (s) | `LidBurst` / `LightOn` (s) | Aperçu |",
              "|---|---|---|---|---|---|---|"]
        for rar in RARITY_ORDER:
            e = anim["rarities"].get(rar)
            if not e:
                continue
            d, ev = e["durations"], e["openEvents"]
            prev = f"`{e['preview']}`" if e.get("preview") else "—"
            L.append(f"| {RARITY_FR[rar]} | {fr(e['intensity'])} | {fr(d['land'])} | {fr(d['idle'])} | {fr(d['open'])} | "
                     f"{fr(ev['LidBurst'])} / {fr(ev['LightOn'])} | {prev} |")
    L += ["", "Format de `assets/animations/coffres/<Rareté>.json` :", "",
          "- `fps` = 30, `lidOpenDeg` = 105, `units` (rappel), `clips.land|idle|open` : `loop`, `duration` (s), `channels` "
          "(clés par canal : `t`, `v`, `style`, `dir` = `Enum.EasingStyle` / `Enum.EasingDirection` du segment qui "
          "**arrive** sur la clé), `events` (`t`, `name`), `samples` (une ligne par image : `t, px, py, pz, rx, ry, rz, "
          "lid`), `sampleColumns`.",
          "- Canaux : `px, py, pz` = décalage de la caisse en studs dans le repère du pivot du coffre (Y vers le haut) ; "
          "`rx, ry, rz` = degrés ; `lid` = degrés autour de `Hinge` (0 fermé, 105 ouvert). Canal absent = 0.",
          "- Le plus simple et le plus sûr : **interpoler les `samples`** (30 Hz, linéaire entre deux lignes). Les clés "
          "servent si le Lead préfère TweenService.", "",
          "Lecture (esquisse pour le Lead, à adapter) :", "",
          "```lua",
          "-- rest = chest:GetPivot() au repos ; hingeLocal = rest:ToObjectSpace(chest.Base.Hinge.WorldCFrame), lu au repos",
          "local function pose(chest: Model, rest: CFrame, hingeLocal: CFrame, s: { number })",
          "\tlocal body = rest * CFrame.new(s[2], s[3], s[4]) * CFrame.Angles(math.rad(s[5]), math.rad(s[6]), math.rad(s[7]))",
          "\tchest:PivotTo(body) -- le Lid suit (descendant)",
          "\t(chest:FindFirstChild(\"Lid\") :: Model):PivotTo(body * hingeLocal * CFrame.Angles(math.rad(s[8]), 0, 0))",
          "end",
          "```", "",
          "« Réduire les mouvements » : jouer `land` et `open` sans secousses (garder `py` et `lid`, `rx`, `ry`, `rz` à 0) "
          "et remplacer `idle` par la respiration seule (`py`).", ""]
    L += ["## Checklist d'import (Studio Director, DEC-025, après le « oui » du créateur)", "",
          f"1. Créer `ReplicatedStorage.MET_Assets.{FOLDER}` s'il n'existe pas (FinishImport ne crée pas le dossier).",
          "2. Open Cloud `POST /assets/v1/assets` : **un seul envoi par FBX** (type Model, **3 envois**), puis `insert_asset` "
          "dans `Workspace.MET_ImportStaging`. Aucune image nouvelle (SurfaceAppearance du coffre Commun = IDs déjà "
          "envoyés). Les JSON et MP4 ne s'envoient pas (données pour le code, aperçus).",
          "3. `FinishImport` (contrôle ± 2 %) :"]
    for m in models:
        x, y, z = m["rr"]["size_studio"]
        L.append(f"   - `FinishImport {{ name = \"{m['name']}\", folder = \"{FOLDER}\", x = {num(x, 2)}, y = {num(y, 2)}, "
                 f"z = {num(z, 2)}, parts = {m['parts']} }}`")
    L += ["4. Sélectionner les 3 Models, coller `tools/blender/finish_arene_coffres_studio.luau` ; sortie attendue : "
          f"`[MET] {ARENA} : {by[ARENA]['parts']} MeshParts, {len(by[ARENA]['markers'])} repères, 10 lumières, 3 Parts de "
          f"collision, look Ice ; copie {ARENA}_Obsidian (look Obsidian)`, une ligne pour le socle, une ligne pour le kit "
          "(7 coffres construits), puis `3 modèle(s) finis`.",
          "5. Clés hors palette (`CaveIce`, `FloorIce`, `DeepIce`, `ClearIce`, `PedStone`, `PedIce`, `Rarity`, `CrystalGlow`, "
          "`Gem`, `Crystal`, `Gold`, `Ember`, `Aurora`, `Obsidian`, `Iris`, `DaisIce`, `Filet`, `Rune`, `Vein`, `Shaft`, "
          "`GoldGlow`) : ApplyPalette peut afficher « clé inconnue », "
          "sans conséquence (la finition pose matières et couleurs).",
          "6. Contrôle sur une copie posée hors carte (supprimée après) : grotte vue de `CameraStart` (FOV 50), un coffre de "
          "chaque rareté sur `ChestSpot`, couvercle à 105° autour de `Hinge` (vers l'arrière) ; captures en qualité **haute "
          "et basse**, éclairage Realistic, glace et obsidienne : `docs/reports/import-arene-coffres-studio-<date>.jpg`.", ""]
    L += ["## Limites", "",
          "- Rien n'est importé ni vu dans Studio : rendu des matières `Glacier`, `Ice`, `Glass` translucides et de "
          "l'obsidienne en qualité basse, sens d'ouverture et lumières à confirmer au premier essai (point 6).",
          "- Les planches sont des rendus Blender (Eevee) avec des lumières **équivalentes** aux propositions, pas des "
          "captures Roblox ; les objets sur les petits socles sont des octaèdres factices.",
          "- Coque à facettes (40 × 11), arches en blocs de glace à facettes (pas de sculpture) ; aucune texture (matières "
          "Roblox seulement), sauf le bois du coffre Commun. Les détails peints des designs (gravures, runes, fissures, "
          "marbrures) sont des **pièces plates** (2 triangles par trait) ou des matières Roblox (`Marble` de l'Épique, "
          "`CrackedLava` du Mythique, **à vérifier en Studio** : si `CrackedLava` est refusée sur une MeshPart, la "
          "finition retombe sur SmoothPlastic). Le ciel étoilé du Limited et les diamants sertis ne sont pas reproduits "
          "(il faudrait une texture : proposition pour un lot suivant).",
          "- Pièces plates (`Runes`, `HaloRunes`, `Veins`, `Shafts`, `Engrave`, `MythVein`, `MythLidVein`, `Scroll`) : "
          "**une seule face**, visible du côté de la caméra ou de l'extérieur du coffre ; invisibles de dos (normal).",
          "- Épique : violet (#6A44C0 marbre, liseré #9650C8) d'après la demande du créateur (V2) ; le texte de DEC-133 "
          "(« bleu brillant ») est donc dépassé.",
          "- Les designs montrent 9 socles visibles (le 10e est caché derrière le socle central) : les 10 repères `Slot_*` "
          "sont gardés ; `Slot_06` (derrière) peut rester vide.",
          "- Art Bible §47.2 dit que Limited « ne sort jamais d'un coffre » ; DEC-133 prévoit un « coffre Limited » : le "
          "modèle existe, son usage reste à décider (Design).",
          "- Aucun son fourni (seulement des repères `Sound_*`) ; les mouvements sont des données que le Lead rejoue "
          "(rien n'est lu par le jeu aujourd'hui)."]
    os.makedirs(os.path.dirname(path), exist_ok=True)
    with open(path, "w", encoding="utf-8", newline="\n") as f:
        f.write("\n".join(L) + "\n")


# =========================================================================================================
def measure_chests(kit_objs):
    out = {}
    for rar in RARITY_ORDER:
        objs = chest_objs(kit_objs, rar)
        mn, mx = V.bbox_studs(objs)
        out[rar] = dict(tris=sum(K.tri_count(o) for o in objs), parts=len(objs),
                        size_studio=[round(mx.x - mn.x, 2), round(mx.z - mn.z, 2), round(mx.y - mn.y, 2)])
    return out


ROOT = None


def build_all(root, coll_name="MET_chest_arena"):
    global ROOT
    ROOT = root
    sc = K.reset_scene()
    top = bpy.data.collections.new(coll_name)
    sc.collection.children.link(top)
    built = {}
    for s in SPECS:
        b = V.make(s["name"], s["builder"], top)
        b["spec"] = s
        mn, mx = V.bbox_studs(b["objs"])
        b["bbox"] = (mn, mx)
        print(f"BUILT {s['name']} tris={b['tris']} parts={len(b['objs'])} size_studio=({mx.x - mn.x:.2f}, {mx.z - mn.z:.2f}, "
              f"{mx.y - mn.y:.2f}) min=({mn.x:.2f}, {mn.y:.2f}, {mn.z:.2f})", flush=True)
        built[s["name"]] = b
    return sc, built


def main():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    root = os.path.abspath(argv[0] if argv and not argv[0].startswith("--") else os.getcwd())
    do_render = "--no-render" not in argv
    only = [a.split("=", 1)[1] for a in argv if a.startswith("--only=")]
    sc, built = build_all(root)
    mdir = os.path.join(root, "assets", "models", CAT)
    os.makedirs(mdir, exist_ok=True)
    chests = measure_chests(built[KIT]["objs"])
    for rar, d in chests.items():
        print(f"CHEST {rar} tris={d['tris']} parts={d['parts']} size_studio={d['size_studio']}", flush=True)
    for s in SPECS:
        b = built[s["name"]]
        b["fbx_rel"] = f"assets/models/{CAT}/{s['file']}.fbx"
        V.export_fbx(b["objs"], os.path.join(root, b["fbx_rel"]))
    renders = []
    if do_render:
        want = lambda k: not only or k in only
        if want("ice"):
            renders += render_arena(sc, built, mdir, "Ice", "Legendary", "arena_ice",
                                    cams=("CameraStart", "CameraZoom", "CameraChest"))
        if want("obsidian"):
            renders += render_arena(sc, built, mdir, "Obsidian", "Limited", "arena_obsidian")
        if want("chests"):
            renders += render_chests(sc, built, mdir)
    blend_rel = f"assets/blender/{CAT}/{CAT}.blend"
    V.save_blend(os.path.join(root, blend_rel))
    models = []
    for s in SPECS:
        b = built[s["name"]]
        rr = V.reread(os.path.join(root, b["fbx_rel"]))
        cx = (rr["min_studs"][0] + rr["max_studs"][0]) / 2
        cy = (rr["min_studs"][1] + rr["max_studs"][1]) / 2
        ok = (rr["triangles"] == b["tris"] and not rr["below_ground"] and abs(cx) < 0.02 and abs(cy) < 0.02
              and (s["budget"] is None or rr["triangles"] <= s["budget"]))
        print(f"FBX_REREAD {s['name']} tris={rr['triangles']} parts={len(rr['parts'])} size_studio={rr['size_studio']} "
              f"centre=({cx:.3f}, {cy:.3f}) below={rr['below_ground']} ok={ok}", flush=True)
        models.append(dict(name=s["name"], title=s["title"], fbx=b["fbx_rel"], budget=s["budget"],
                           fbx_kb=os.path.getsize(os.path.join(root, b["fbx_rel"])) // 1024, rr=rr, size=rr["size_studio"],
                           parts=len(rr["parts"]), cols=b["info"]["cols"], markers=b["info"]["markers"], ok=ok,
                           centre=(cx, cy)))
    summary = dict(date=V.TODAY, models={m["name"]: dict(tris=m["rr"]["triangles"], parts=m["parts"], size=m["size"],
                                                         kb=m["fbx_kb"], ok=m["ok"]) for m in models},
                   chests=chests, ring=dict(radius=RING_R, count=RING_N, plinth_bottom=PLINTH_Z, plinth_h=PLINTH_H),
                   markers={m["name"]: {k: [round(v, 3) for v in V.rb(p)] for k, (p, _) in m["markers"].items()}
                            for m in models})
    with open(os.path.join(mdir, "chest_arena_summary.json"), "w", encoding="utf-8") as f:
        json.dump(summary, f, indent=1, ensure_ascii=False)
    write_finish(os.path.join(root, "tools", "blender", "finish_arene_coffres_studio.luau"), models)
    anim_p = os.path.join(root, "assets", "animations", "coffres", "index.json")
    anim = json.load(open(anim_p, encoding="utf-8")) if os.path.isfile(anim_p) else None
    rel = lambda p: os.path.relpath(p, root).replace(os.sep, "/")
    all_renders = [rel(os.path.join(mdir, f)) for f in sorted(os.listdir(mdir)) if f.endswith(".png") and not f.startswith("_")]
    write_fiche(os.path.join(root, "docs", "reports", f"import-arene-coffres-{V.TODAY}.md"), models, chests, all_renders,
                blend_rel, anim)
    print(f"ARENA_DONE ok={all(m['ok'] for m in models)} renders={len(renders)}", flush=True)


if __name__ == "__main__":
    main()
