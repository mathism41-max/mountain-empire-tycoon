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
BUDGET_ARENA = 25000
BUDGET_CHEST = 2000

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
}
S.register_keys(KEYS)


def look(hexc, mat, transp=0.0, refl=0.0):
    return dict(color=hexc, material=mat, transparency=transp, reflectance=refl)


# Arene : look par cle (glace / obsidienne). Les memes MeshParts, recolorees par la finition.
ARENA_LOOKS = {
    "Ice": {
        "CaveIce": look("7BB1DA", "Glacier"),
        "FloorIce": look("A9D2EE", "Ice", 0.0, 0.05),
        "DeepIce": look("6FB2E0", "Ice"),
        "ClearIce": look("CFF1FF", "Glass", 0.3),
        "PedStone": look("2C3A55", "Slate"),
        "PedIce": look("D6F4FF", "Glass", 0.35),
        "Rarity": look("7FE6FF", "Neon"),
        "CrystalGlow": look("7FE9FF", "Neon"),
        "Snow": look("EAF2FB", "Snow"),
    },
    "Obsidian": {
        "CaveIce": look("1A1622", "Glass", 0.0, 0.1),
        "FloorIce": look("0E0C13", "Glass", 0.0, 0.25),
        "DeepIce": look("241B36", "Glass", 0.0, 0.2),
        "ClearIce": look("3B2A5E", "Glass", 0.25),
        "PedStone": look("110F15", "Basalt"),
        "PedIce": look("2A1E46", "Glass", 0.3),
        "Rarity": look("9B5CFF", "Neon"),
        "CrystalGlow": look("A46BFF", "Neon"),
        "Snow": look("2E2838", "Slate"),
    },
}

# Coffres : pieces (groupes) de chaque rarete. Partage : Body, Lid, Trim, LidTrim, Glow (les 7) ; Gem (Epique et plus).
SHARED = ["Body", "Lid", "Trim", "LidTrim", "Glow"]
RARITY_ORDER = ["Common", "Rare", "Epic", "Legendary", "Mythic", "Divine", "Limited"]
RARITY_FR = {"Common": "Commun", "Rare": "Rare", "Epic": "Épique", "Legendary": "Légendaire", "Mythic": "Mythique",
             "Divine": "Divin", "Limited": "Limited"}
# couleur de la rarete (Config/Rarities, Art Bible §47) : lueur du coffre ouvert, halo, socle
RARITY_HEX = {"Common": "60BA60", "Rare": "4682DC", "Epic": "9650C8", "Legendary": "E2B03C", "Mythic": "E8343F",
              "Divine": "F0C85A", "Limited": "7A4AD0"}
TIER_PARTS = {
    "Common": [],
    "Rare": ["RareBase", "RareLid"],
    "Epic": ["Gem", "EpicLid"],
    "Legendary": ["Gem", "LegBase", "LegLid"],
    "Mythic": ["Gem", "MythBase", "MythVein", "MythLid"],
    "Divine": ["Gem", "DivBase", "DivLid", "DivLidAura"],
    "Limited": ["Gem", "LimBase", "LimLid", "LimIris"],
}
LID_GROUPS = {"Lid", "LidTrim", "RareLid", "EpicLid", "LegLid", "MythLid", "DivLid", "DivLidAura", "LimLid"}
# teinte animee par le code (un seul script client, Art Bible §47.3 / §55.3) : Rainbow = 7 cles de l'arc-en-ciel dore,
# Chameleon = violet, sarcelle, vert, cuivre
COLOR_CYCLE = {("Divine", "DivLidAura"): "Rainbow", ("Divine", "Gem"): "Rainbow",
               ("Limited", "LimIris"): "Chameleon", ("Limited", "Gem"): "Chameleon"}

CHEST_LOOKS = {
    "Common": {"Body": look("8A5A34", "Wood"), "Lid": look("8A5A34", "Wood"),
               "Trim": look("2A2D33", "Metal"), "LidTrim": look("2A2D33", "Metal")},
    "Rare": {"Body": look("6B7179", "Metal"), "Lid": look("6B7179", "Metal"),
             "Trim": look("2A2D33", "Metal"), "LidTrim": look("2A2D33", "Metal"),
             "RareBase": look("3A3E45", "Metal"), "RareLid": look("3A3E45", "Metal")},
    "Epic": {"Body": look("1E55D6", "SmoothPlastic", 0.0, 0.2), "Lid": look("1E55D6", "SmoothPlastic", 0.0, 0.2),
             "Trim": look("D5DBE3", "Metal"), "LidTrim": look("D5DBE3", "Metal"),
             "Gem": look("46B4FF", "Neon"), "EpicLid": look("9EE3FF", "Glass", 0.1, 0.2)},
    "Legendary": {"Body": look("C9952C", "Metal"), "Lid": look("C9952C", "Metal"),
                  "Trim": look("7A541A", "Metal"), "LidTrim": look("7A541A", "Metal"),
                  "Gem": look("FFF1C2", "Neon"), "LegBase": look("F2C14E", "Foil"), "LegLid": look("F2C14E", "Foil")},
    "Mythic": {"Body": look("7A1020", "SmoothPlastic", 0.0, 0.1), "Lid": look("7A1020", "SmoothPlastic", 0.0, 0.1),
               "Trim": look("2B1B14", "Metal"), "LidTrim": look("2B1B14", "Metal"),
               "Gem": look("FF2D2D", "Neon"), "MythBase": look("B8862B", "Metal"),
               "MythVein": look("FF3A22", "Neon"), "MythLid": look("FF5A2A", "Neon")},
    "Divine": {"Body": look("F5F1E8", "SmoothPlastic", 0.0, 0.1), "Lid": look("F5F1E8", "SmoothPlastic", 0.0, 0.1),
               "Trim": look("EFD488", "Metal"), "LidTrim": look("EFD488", "Metal"),
               "Gem": look("CDB8EE", "Neon"), "DivBase": look("F6DE95", "Foil"),
               "DivLid": look("F7E7B4", "Foil"), "DivLidAura": look("F0C85A", "Neon")},
    "Limited": {"Body": look("131118", "Glass", 0.0, 0.3), "Lid": look("131118", "Glass", 0.0, 0.3),
                "Trim": look("1B1A20", "Metal"), "LidTrim": look("1B1A20", "Metal"),
                "Gem": look("0F6B6B", "Neon"), "LimBase": look("1C1726", "Glass", 0.0, 0.35),
                "LimLid": look("1C1726", "Glass", 0.0, 0.35), "LimIris": look("4B2A7A", "Neon")},
}
# lueur interieure (Glow) : PointLight LidLight posee par la finition ; Divin et Limited plus forts (DEC-133 point 4)
LIDLIGHT = {"Common": (1.0, 8), "Rare": (1.5, 9), "Epic": (2.0, 10), "Legendary": (2.5, 12), "Mythic": (3.0, 13),
            "Divine": (4.0, 16), "Limited": (4.0, 16)}

# ---------------------------------------------------------------------------------------------------------
# Disposition de l'arene (studs Blender ; +Y = vers la camera = -Z Roblox)
R0, H0 = 30.0, 22.0            # rayon et hauteur de la grotte
PED_TOP = 1.7                  # dessus du socle hexagonal (le coffre se pose ici)
RING_R, RING_N = 10.0, 10      # cercle des petits socles (rayon propose ; 8 a 12 socles possibles)
PLINTH_Z = 1.4                 # bas des petits socles flottants (le dessus est a PLINTH_Z + PLINTH_H)
PLINTH_H = 1.25
HALO_C = (0.0, -15.0, 10.5)
CAM_START = ((0.0, 22.5, 11.5), (0.0, 0.0, 3.6), 50)
CAM_ZOOM = ((0.0, RING_R + 5.2, 5.4), (0.0, RING_R, PLINTH_Z + PLINTH_H + 1.0), 40)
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

    # --- socle hexagonal central (pierre bleu nuit, dalle de glace, lueur de rarete dessous et aux aretes) ---
    a.group = "Pedestal"
    hex_prism(a, "PedStone", 6.0, 0.0, 0.6, rtop=5.8)
    hex_prism(a, "PedStone", 5.0, 0.6, 1.3, rtop=4.8)
    hex_prism(a, "PedIce", 4.4, 1.32, PED_TOP)
    # gradins avant (marches) : deux demi-dalles sur la face +Y
    a.bx("PedStone", (-2.2, 5.0, 0.0), (2.2, 6.6, 0.3), bevel=0.05)
    a.group = "PedGlow"
    hex_prism(a, "Rarity", 4.15, 1.26, 1.33)                          # plaque lumineuse sous la glace
    for (r0, r1, z) in ((5.55, 5.8, 0.6), (4.55, 4.8, 1.3)):           # filets lumineux sur les gradins
        p0, p1 = hex_pts(r0, z), hex_pts(r1, z)
        for i in range(6):
            j = (i + 1) % 6
            hull_pts(a, "Rarity", [p0[i], p0[j], p1[j], p1[i],
                                   p0[i] + Vector((0, 0, 0.05)), p0[j] + Vector((0, 0, 0.05)),
                                   p1[j] + Vector((0, 0, 0.05)), p1[i] + Vector((0, 0, 0.05))])
    for p in hex_pts(5.02, 0.0):                                       # aretes verticales lumineuses du 2e gradin
        d = Vector((p.x, p.y, 0)).normalized()
        a.beam("Rarity", tuple(p + d * 0.02 + Vector((0, 0, 0.62))), tuple(p * 0.96 + d * 0.02 + Vector((0, 0, 1.3))),
               0.14, 0.08)
    for i in range(6):                                                 # runes du 1er gradin (6 chevrons)
        th = math.pi / 6 + math.pi * i / 3
        c = Vector((5.3 * math.cos(th), 5.3 * math.sin(th), 0.6))
        t = Vector((-math.sin(th), math.cos(th), 0))
        n = Vector((math.cos(th), math.sin(th), 0))
        for s in (-1, 1):
            a.beam("Rarity", tuple(c + t * s * 0.32 + Vector((0, 0, 0.02))), tuple(c + n * 0.2 + Vector((0, 0, 0.02))),
                   0.08, 0.05)
    markers["ChestSpot"] = ((0.0, 0.0, PED_TOP), (0.0, 1.0, 0.0))
    markers["PedestalLight"] = ((0.0, 0.0, 1.0), None)
    markers["BurstOrigin"] = ((0.0, 0.0, PED_TOP + 3.0), (0.0, 0.0, 1.0))

    # --- anneau lumineux au sol sous le cercle des socles ---
    a.group = "Orbit"
    n = 64
    pts_i = [Vector(((RING_R - 0.3) * math.cos(2 * math.pi * i / n), (RING_R - 0.3) * math.sin(2 * math.pi * i / n), 0.02)) for i in range(n)]
    pts_o = [Vector(((RING_R + 0.3) * math.cos(2 * math.pi * i / n), (RING_R + 0.3) * math.sin(2 * math.pi * i / n), 0.02)) for i in range(n)]
    vv = [tuple(p) for p in pts_i] + [tuple(p) for p in pts_o]
    ff = [(i, n + i, n + (i + 1) % n, (i + 1) % n) for i in range(n)]
    a.faces("Rarity", vv, ff)
    a.keep_normals.add("Orbit_Rarity")
    markers["RingCenter"] = ((0.0, 0.0, PLINTH_Z), None)
    for k in range(RING_N):
        th = math.pi / 2 + 2 * math.pi * k / RING_N        # Slot_01 devant (vers la camera), puis sens trigo vu de dessus
        markers[f"Slot_{k + 1:02d}"] = ((RING_R * math.cos(th), RING_R * math.sin(th), PLINTH_Z), (0.0, 1.0, 0.0))
    markers["WinSlot"] = markers["Slot_01"]

    # --- incrustations de glace profonde au sol + arches + colonnes (Frame, DeepIce) ---
    a.group = "Frame"
    p0, p1 = hex_pts(7.4, 0.0, R(30)), hex_pts(8.0, 0.0, R(30))
    for i in range(6):
        j = (i + 1) % 6
        hull_pts(a, "DeepIce", [p0[i], p0[j], p1[j], p1[i]] + [q + Vector((0, 0, 0.06)) for q in (p0[i], p0[j], p1[j], p1[i])])
    for i in range(12):
        th = math.pi * i / 6 + R(15)
        u = Vector((math.cos(th), math.sin(th), 0))
        a.beam("DeepIce", tuple(u * 8.2 + Vector((0, 0, 0.03))), tuple(u * 10.8 + Vector((0, 0, 0.03))), 0.28, 0.06)

    def arch(c, u, S_, Hh, w, seed):
        rr = random.Random(seed)
        c, u = Vector(c), Vector(u).normalized()
        m = 16
        pts = []
        for i in range(m + 1):
            s = -S_ + 2 * S_ * i / m
            z = Hh * max(0.0, 1 - (s / S_) ** 2) ** 0.62
            pts.append(c + u * s + Vector((0, 0, z)))
        side = u.cross(Vector((0, 0, 1)))
        for i in range(m):
            p0, p1 = pts[i], pts[i + 1]
            tdir = (p1 - p0).normalized()
            nrm = side.cross(tdir).normalized()
            ww = w * rr.uniform(0.8, 1.3)
            chunk = []
            for q, f in ((p0 - tdir * 0.25, 1.0), (p1 + tdir * 0.25, 0.9)):
                for a_ in range(5):
                    ang = 2 * math.pi * a_ / 5 + rr.uniform(-0.4, 0.4)
                    rad = ww * 0.55 * f * rr.uniform(0.75, 1.2)
                    chunk.append(q + side * math.cos(ang) * rad + nrm * math.sin(ang) * rad * 1.15)
            hull_pts(a, "DeepIce", chunk)
            if i % 3 == 1 and 0.15 < i / m < 0.85:
                g_ = a.group
                a.group = "Spikes"
                crystal(a, "ClearIce", (p0 + p1) / 2 - nrm * ww * 0.35, -nrm + Vector((0, 0, -1.5)),
                        rr.uniform(0.18, 0.3), rr.uniform(1.0, 2.2), tip=0.8, seg=5, taper=0.7)
                a.group = g_
        # pieds massifs : grappe de cristaux de glace profonde
        for s in (-1, 1):
            foot = c + u * s * S_
            for k in range(3):
                d = Vector((rr.uniform(-0.35, 0.35), rr.uniform(-0.35, 0.35), 1.0)) + u * s * 0.25
                crystal(a, "DeepIce", foot + side * rr.uniform(-0.8, 0.8) + u * s * rr.uniform(-0.6, 0.6)
                        + Vector((0, 0, floor_z(foot.length) - 0.3)), d, rr.uniform(0.9, 1.4), rr.uniform(3.5, 6.0))
        return pts

    back = arch((0.0, -17.0, 0.0), (1, 0, 0), 12.5, 17.0, 1.6, 7)
    for sx in (-1, 1):
        th = R(-90 + sx * 60)
        c = (16.0 * math.cos(th), 16.0 * math.sin(th), 0.0)
        arch(c, (-math.sin(th), math.cos(th), 0.0), 8.0, 13.5, 1.3, 11 + sx)

    # --- halo hexagonal derriere le coffre (Neon de rarete, tourne lentement : HaloCenter) ---
    a.group = "Halo"
    hx, hy, hz = HALO_C
    hp = [Vector((hx + 6.6 * math.cos(math.pi / 2 + math.pi * i / 3), hy, hz + 6.6 * math.sin(math.pi / 2 + math.pi * i / 3)))
          for i in range(6)]
    for i in range(6):
        a.beam("Rarity", tuple(hp[i]), tuple(hp[(i + 1) % 6]), 0.22, 0.34)
    ring_xz(a, "Rarity", HALO_C, 5.3, 0.14, 0.12, n=24)
    for i in range(6):
        th = math.pi / 2 + math.pi * i / 3
        d = Vector((math.cos(th), 0, math.sin(th)))
        c = Vector(HALO_C) + d * 7.35
        bipyramid(a, "Rarity", tuple(c), (0, 1, 0), 0.32, 0.12, 0.12, seg=4, twist=th, flat=2.2)
    markers["HaloCenter"] = (HALO_C, (0.0, 1.0, 0.0))
    markers["HaloLight"] = ((hx, hy + 1.5, hz), None)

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
    clusters = []
    for k in range(13):
        th = R(-90) + R(rng.uniform(-14, 14)) + 2 * math.pi * k / 13
        r = rng.uniform(24.5, 27.5)
        c = Vector((r * math.cos(th), r * math.sin(th), 0))
        if c.y > 17:
            continue
        clusters.append(c)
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

    # --- reperes : lumieres et cameras ---
    tgt = Vector((0.0, 0.0, PED_TOP + 2.0))

    def aim(p, t=tgt):
        return (tuple(p), tuple(Vector(t) - Vector(p)))
    markers["KeyLight"] = aim((0.0, 14.0, 17.0))
    markers["RimLight_L"] = aim((-12.0, -12.0, 12.0))
    markers["RimLight_R"] = aim((12.0, -12.0, 12.0))
    markers["FillLight"] = ((0.0, 12.0, 2.5), None)
    for nm, (p, t, fov) in (("CameraStart", CAM_START), ("CameraZoom", CAM_ZOOM), ("CameraChest", CAM_CHEST)):
        markers[nm] = aim(p, t)
    markers["DustEmitter_1"] = ((0.0, -4.0, 14.0), None)
    markers["DustEmitter_2"] = ((0.0, 6.0, 9.0), None)

    a.group = None
    S.center_box(a)
    cols = V.Cols()
    cols.add("Floor", (-30, -30, -1.0), (30, 30, 0.0))
    cols.add("Pedestal", (-5.0, -4.4, 0.0), (5.0, 4.4, PED_TOP))
    return dict(markers=markers, cols=cols)


# =========================================================================================================
# 2. PETIT SOCLE FLOTTANT (un objet tire ; clone RING_N fois par le code)
def b_plinth(a):
    a.group = "Body"
    hex_prism(a, "PedStone", 1.2, 0.38, 0.98, rtop=1.28)
    a.group = "Top"
    hex_prism(a, "PedIce", 1.42, 0.98, PLINTH_H)
    a.cone("PedIce", 0.85, 0.38, (0, 0, 0.38), rot=(R(180), 0, 0), seg=6, smooth=False)   # pointe de glace dessous
    a.group = "Glow"
    hex_prism(a, "Rarity", 1.3, 0.95, 1.0)
    p0, p1 = hex_pts(1.21, 0.6), hex_pts(1.27, 0.6)
    for i in range(6):
        j = (i + 1) % 6
        hull_pts(a, "Rarity", [p0[i], p0[j], p1[j], p1[i]] + [q + Vector((0, 0, 0.07)) for q in (p0[i], p0[j], p1[j], p1[i])])
    a.group = None
    markers = {"ItemSpot": ((0.0, 0.0, PLINTH_H), (0.0, 1.0, 0.0)), "GlowCenter": ((0.0, 0.0, 0.98), None)}
    return dict(markers=markers, cols=V.Cols())


# =========================================================================================================
# 3. KIT DES COFFRES : gabarit commun + ornements par palier
W, D = 4.4, 3.0
Z0, ZT = 0.3, 2.5
GAP, OV, KV = 0.07, 0.08, 0.62
RIM, WALL = 0.32, 0.22
RR = D / 2 + OV
ZB = ZT + GAP
YH = -RR
ZTOP = ZB + KV * RR      # sommet de la voute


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


def snowflake(a, key, L, M, w=0.09, t=0.06, twigs=True):
    vs = list(a.cone(key, 0.2 * L, t, (0, 0, 0), seg=6, smooth=False, rtop=0.2 * L))
    for j in range(6):
        th = R(90 + 60 * j)
        u = Vector((math.cos(th), math.sin(th), 0))
        vs += a.beam(key, (0, 0, t / 2), tuple(u * L + Vector((0, 0, t / 2))), w, t)
        if not twigs:
            continue
        base = u * (0.58 * L) + Vector((0, 0, t / 2))
        for s in (-1, 1):
            d = Matrix.Rotation(R(s * 45), 3, "Z") @ u
            vs += a.beam(key, tuple(base), tuple(base + d * 0.3 * L), w * 0.8, t)
    S.xform(vs, M)


def gem(a, key, c, n, r):
    return bipyramid(a, key, c, n, r, 0.55 * r, 0.1 * r, seg=6, twist=R(30))


GEM_FRONT = ((0.0, D / 2 + 0.02, Z0 + 0.8), (0, 1, 0), 0.34)
GEM_SPOTS = [GEM_FRONT,
             ((-(W / 2 - 0.4), D / 2 + 0.05, ZT - 0.11), (0, 1, 0), 0.12),
             ((W / 2 - 0.4, D / 2 + 0.05, ZT - 0.11), (0, 1, 0), 0.12),
             ((-(W / 2 + 0.02), 0.0, Z0 + 1.1), (-1, 0, 0), 0.26),
             ((W / 2 + 0.02, 0.0, Z0 + 1.1), (1, 0, 0), 0.26)]


def b_kit(a):
    e = 0.07
    wood = "WoodLight"
    # ---------------- corps commun ----------------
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
    a.group = "Glow"
    i0 = e + t
    a.bx("Light", (-W / 2 + i0, -D / 2 + i0, ZT - RIM), (W / 2 - i0, D / 2 - i0, ZT - RIM + 0.1))
    s0, s1 = 0.05, 0.16
    a.bx("Light", (-W / 2 + s0, D / 2 - s1, ZT), (W / 2 - s0, D / 2 - s0, ZB))
    a.bx("Light", (-W / 2 + s0, -D / 2 + s0, ZT), (W / 2 - s0, -D / 2 + s1, ZB))
    a.bx("Light", (-W / 2 + s0, -D / 2 + s1, ZT), (-W / 2 + s1, D / 2 - s1, ZB))
    a.bx("Light", (W / 2 - s1, -D / 2 + s1, ZT), (W / 2 - s0, D / 2 - s1, ZB))
    # couvercle en voute
    a.group = "Lid"
    cap = 0.14
    X0, X1 = -W / 2 - OV, W / 2 + OV
    vault_cap(a, wood, X0 + cap, X1 - cap, off=-0.06)
    arc_band(a, wood, X0 + cap, X1 - cap, -0.08, 0.0, n=6)
    for sx in (-1, 1):
        x0, x1 = (X0, X0 + cap) if sx < 0 else (X1 - cap, X1)
        vault_cap(a, wood, x0, x1, off=0.0)
    # ferrures du couvercle
    a.group = "LidTrim"
    xs = (-1.35, 1.35)
    for x in xs:
        strap(a, "Iron", x - 0.16, x + 0.16, -0.01, 0.06)
    a.bx("Iron", (X0, RR - 0.03, ZB), (X1, RR + 0.05, ZB + 0.14))
    a.bx("Iron", (-0.16, RR, ZB - 0.38), (0.16, RR + 0.08, ZB + 0.12))
    a.cyl("Iron", 0.08, 0.34, (-0.17, RR + 0.08, ZB + 0.08), rot=(0, R(90), 0), seg=6)
    # ferrures fixes : bandes, cornieres, pieds, serrure, charnieres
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
            a.bx("Iron", (min(x, x - sx * 0.5), min(y, y - sy * 0.5), 0.0), (max(x, x - sx * 0.5) + 0.0, max(y, y - sy * 0.5), Z0))
    a.bx("Iron", (-0.25, D / 2, ZT - 0.66), (0.25, D / 2 + 0.06, ZT - 0.04), bevel=0.02)
    a.cyl("Iron", 0.075, 0.04, (0, D / 2 + 0.06, ZT - 0.24), rot=(R(-90), 0, 0), seg=8, smooth=False)
    for x in xs:
        a.cyl("Iron", 0.09, 0.5, (x - 0.25, YH, ZB), rot=(0, R(90), 0), seg=8, smooth=True)
        a.bx("Iron", (x - 0.22, -D / 2 - 0.05, ZT - 0.55), (x + 0.22, -D / 2, ZT + 0.02))
        a.bx("Iron", (x - 0.22, YH - 0.02, ZT - 0.02), (x + 0.22, -D / 2, ZB - 0.01))

    # ---------------- gemmes (Epique et plus) ----------------
    a.group = "Gem"
    for c, n, r in GEM_SPOTS:
        gem(a, "Gem", c, n, r)

    # ---------------- Rare : fer riveté, bande du milieu, poignees ----------------
    a.group = "RareBase"
    zm = Z0 + (ZT - Z0) * 0.45
    for (z, hh) in ((zm, 0.16),):
        a.bx("Iron", (-W / 2 - 0.05, D / 2, z), (W / 2 + 0.05, D / 2 + 0.05, z + hh))
        a.bx("Iron", (-W / 2 - 0.05, -D / 2 - 0.05, z), (W / 2 + 0.05, -D / 2, z + hh))
        a.bx("Iron", (-W / 2 - 0.05, -D / 2, z), (-W / 2, D / 2, z + hh))
        a.bx("Iron", (W / 2, -D / 2, z), (W / 2 + 0.05, D / 2, z + hh))
    a.bx("Iron", (-0.17, D / 2, Z0), (0.17, D / 2 + 0.05, ZT - 0.66))
    for z in (Z0 + 0.09, zm + 0.08, ZT - 0.11):
        for i in range(9):
            x = -W / 2 + 0.38 + i * (W - 0.76) / 8
            if abs(x) < 0.3 and z > zm + 0.1:
                continue
            rivet(a, "Iron", front(x, D / 2 + 0.05, z))
    for sx in (-1, 1):
        x = sx * (W / 2 + 0.05)
        zh = Z0 + (ZT - Z0) * 0.7
        a.bx("Iron", (min(x, x + sx * 0.06), -0.34, zh - 0.16), (max(x, x + sx * 0.06), 0.34, zh + 0.16))
        pts = [Vector((x + sx * 0.08, 0.42 * math.cos(math.pi * i / 6), zh - 0.42 * math.sin(math.pi * i / 6) - 0.05))
               for i in range(7)]
        for p0, p1 in zip(pts, pts[1:]):
            a.beam("Iron", tuple(p0), tuple(p1), 0.09, 0.09)
        for y in (-0.22, 0.22):
            rivet(a, "Iron", side(sx, y, zh) @ Matrix.Translation((0, 0, 0.06)))
    a.group = "RareLid"
    strap(a, "Iron", -0.17, 0.17, -0.01, 0.06)
    for x in (-1.35, 0.0, 1.35):
        for k in range(1, 6):
            rivet(a, "Iron", on_vault(math.pi * k / 6, x, 0.06), r=0.06, h=0.05)

    # ---------------- Epique : cimier de cristaux bleus ----------------
    a.group = "EpicLid"
    for (x, r, L, tilt) in ((0.0, 0.26, 1.05, 0), (-0.55, 0.18, 0.68, -18), (0.55, 0.18, 0.68, 18),
                            (-1.05, 0.13, 0.45, -30), (1.05, 0.13, 0.45, 30)):
        d = Vector((math.sin(R(tilt)), 0, math.cos(R(tilt))))
        crystal(a, "Crystal", (x, 0.0, ZTOP - 0.12), d, r, L + 0.12, seg=6, twist=R(30))
    for sx in (-1, 1):
        y, z = ell(RR, KV, ZB, R(35), 0.0)
        crystal(a, "Crystal", (sx * (W / 2 + OV - 0.16), y - 0.05, z - 0.1), (sx * 0.6, 0.5, 0.8), 0.12, 0.5, seg=6)

    # ---------------- Legendaire : pieds boules, volutes, medaillons, couronne ----------------
    a.group = "LegBase"
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.uvsphere("Gold", 0.3, (sx * (W / 2 - 0.2), sy * (D / 2 - 0.2), 0.3), seg=6, rings=4)
    for sx in (-1, 1):
        cx, cz = sx * 0.98, Z0 + 0.8
        pts = []
        for i in range(13):
            tt = i / 12
            ang = (R(180) if sx < 0 else 0.0) + sx * tt * 1.25 * 2 * math.pi
            r = 0.08 + 0.36 * tt
            pts.append(Vector((cx + r * math.cos(ang), D / 2 + 0.04, cz + r * math.sin(ang))))
        for p0, p1 in zip(pts, pts[1:]):
            a.beam("Gold", tuple(p0), tuple(p1), 0.06, 0.07)
        a.beam("Gold", tuple(pts[-1]), (sx * 0.38, D / 2 + 0.04, Z0 + 0.8), 0.06, 0.07)
        snowflake(a, "Gold", 0.5, side(sx, 0.0, Z0 + 1.1) @ Matrix.Translation((0, 0, 0.02)), twigs=False)
    a.group = "LegLid"
    a.bx("Gold", (-1.75, -0.13, ZTOP - 0.04), (1.75, 0.13, ZTOP + 0.12))
    for (x, hh) in ((-1.4, 0.35), (-0.7, 0.5), (0.0, 0.78), (0.7, 0.5), (1.4, 0.35)):
        a.cone("Gold", 0.12, hh, (x, 0.0, ZTOP + 0.1), seg=4, smooth=False, twist=R(45))
        bipyramid(a, "Gold", (x, 0.0, ZTOP + 0.1 + hh + 0.06), (0, 0, 1), 0.09, 0.1, 0.1, seg=4)
    for sx in (-1, 1):
        y, z = ell(RR, KV, ZB, R(12), 0.04)
        a.bx("Gold", (sx * (W / 2 + OV) - 0.3 * (sx > 0) - 0.0, y - 0.3, ZB), (sx * (W / 2 + OV) + 0.3 * (sx < 0), y + 0.06, ZB + 0.3))

    # ---------------- Mythique : cornes, pointes, veines et flammes lumineuses ----------------
    a.group = "MythBase"
    for sx in (-1, 1):
        for sy in (-1, 1):
            root = Vector((sx * (W / 2 + 0.12), sy * (D / 2 - 0.3), ZT - 0.45))
            rings = []
            for i in range(5):
                tt = i / 4
                c = root + Vector((sx * 0.5 * math.sin(tt * math.pi / 2) - sx * 0.12 * tt ** 3, sy * 0.08 * tt,
                                   1.05 * tt))
                r = 0.17 * (1 - tt) + 0.015
                rings.append([c + Vector((r * math.cos(2 * math.pi * k / 6), r * math.sin(2 * math.pi * k / 6), 0))
                              for k in range(6)])
            for r0, r1 in zip(rings, rings[1:]):
                hull_pts(a, "Gold", r0 + r1)
            a.cone("Gold", 0.2, 0.32, (sx * (W / 2 - 0.2), sy * (D / 2 - 0.2), 0.32), rot=(R(180), 0, 0), seg=4,
                   smooth=False, twist=R(45))
    a.group = "MythVein"
    gx, gz = 0.0, Z0 + 0.8
    for path in (((0.3, 0.1), (0.75, 0.38), (1.0, 0.22), (1.45, 0.62), (1.85, 0.5)),
                 ((-0.3, 0.05), (-0.7, 0.35), (-1.05, 0.2), (-1.5, 0.55), (-1.9, 0.42)),
                 ((0.25, -0.2), (0.6, -0.42), (1.15, -0.3), (1.6, -0.52)),
                 ((-0.25, -0.2), (-0.65, -0.45), (-1.2, -0.33), (-1.62, -0.5))):
        pts = [Vector((gx + px, D / 2 + 0.03, gz + pz)) for px, pz in path]
        for p0, p1 in zip(pts, pts[1:]):
            a.beam("Ember", tuple(p0), tuple(p1), 0.07, 0.04)
    for sx in (-1, 1):
        pts = [Vector((sx * (W / 2 + 0.03), y, z)) for y, z in ((-0.9, 0.5), (-0.4, 0.95), (0.1, 0.8), (0.5, 1.4), (0.9, 1.25))]
        for p0, p1 in zip(pts, pts[1:]):
            a.beam("Ember", tuple(p0), tuple(p1), 0.07, 0.04)
    a.group = "MythLid"
    flame = [(-0.24, 0.0), (0.24, 0.0), (0.2, 0.28), (0.3, 0.52), (0.12, 0.62), (0.16, 1.0), (-0.02, 0.72),
             (-0.16, 0.82), (-0.12, 0.5), (-0.26, 0.3)]
    for (x, hh) in ((-1.4, 0.55), (-0.7, 0.8), (0.0, 1.1), (0.7, 0.8), (1.4, 0.55)):
        prof = [(x + px * (0.9 + 0.3 * hh), ZTOP - 0.08 + pz * hh * 1.15) for px, pz in flame]
        a.prism_y("Ember", prof, -0.08, 0.08)

    # ---------------- Divin : rayons d'or blanc, ailes, etoile, aura ----------------
    a.group = "DivBase"
    gc = Vector(GEM_FRONT[0])
    for i in range(10):
        th = 2 * math.pi * i / 10 + R(18)
        L = 0.95 if i % 2 == 0 else 0.7
        d = Vector((math.cos(th), 0, math.sin(th)))
        p0 = gc + d * 0.42 + Vector((0, 0.02, 0))
        p1 = gc + d * L + Vector((0, 0.02, 0))
        if p1.z < Z0 + 0.05 and d.z < -0.1:
            p1 = p0 + d * ((Z0 + 0.05 - p0.z) / d.z)
        a.beam("Gold", tuple(p0), tuple(p1), 0.07 if i % 2 else 0.1, 0.05)
    for sx in (-1, 1):
        c = Vector((sx * (W / 2 + 0.03), 0.0, Z0 + 1.1))
        for i in range(6):
            th = 2 * math.pi * i / 6 + R(30)
            d = Vector((0, math.cos(th), math.sin(th)))
            a.beam("Gold", tuple(c + d * 0.32), tuple(c + d * (0.62 if i % 2 == 0 else 0.48)), 0.07, 0.05)
        for sy in (-1, 1):
            a.uvsphere("Gold", 0.28, (sx * (W / 2 - 0.2), sy * (D / 2 - 0.2), 0.28), seg=6, rings=4)
    a.group = "DivLid"
    for sx in (-1, 1):
        root = Vector((sx * (W / 2 + OV - 0.02), -0.35, ZB + 0.42))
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
    for x in (-0.9, 0.9):
        crystal(a, "Obsidian", (x, D / 2 + 0.1, 0.0), (0.0, 0.5, 1.0), 0.14, 0.7, tip=0.5, seg=5)
    a.group = "LimLid"
    for (x, hh, tilt) in ((-1.35, 0.5, -24), (-0.7, 0.9, -10), (0.0, 1.3, 4), (0.65, 0.85, 14), (1.3, 0.45, 26)):
        d = Vector((math.sin(R(tilt)), 0.12, math.cos(R(tilt))))
        crystal(a, "Obsidian", (x, 0.0, ZTOP - 0.12), d, 0.16 + 0.05 * hh, hh + 0.12, tip=0.55, seg=5, twist=R(17))
    a.group = "LimIris"
    for sx in (-1, 1):
        for sy in (-1, 1):
            x, y = sx * (W / 2 + 0.05), sy * (D / 2 + 0.05)
            a.bx("Iris", (x - 0.025, y - 0.025, Z0 + 0.18), (x + 0.025, y + 0.025, ZT - 0.2))
    for z in (ZT - 0.2 - 0.04,):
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
    dict(name=PLINTH, builder=b_plinth, file="arena_plinth_a", budget=400, title="petit socle flottant d'un objet"),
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
             "Snow": 0.9, "Wood": 0.7, "SmoothPlastic": 0.32, "Marble": 0.25, "Neon": 0.3}.get(mat, 0.5)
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
        set_mat(o, pmat(lk, emit=1.4 if g == "Orbit" else 2.4))


def chest_look(objs, rarity):
    for o in objs:
        g, k = group_of(o.name)
        if g == "Glow":
            set_mat(o, pmat(look(RARITY_HEX[rarity], "Neon"), emit=4.0 if rarity in ("Divine", "Limited") else 2.6))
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
        ld.specular_factor = 1.0 if kind == "SPOT" else 0.0   # pas de reflet de sphere sur la glace (apercu)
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
        made.append(item_dummy(coll, (p[0], p[1], p[2] + PLINTH_H + 0.05), RARITY_HEX[mix[k]], s=0.75))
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
        lights.append(add_light(coll, "Key", "SPOT", (-6, 34, 24), (0, 0, 2), "FFF4E6", 26000, spot_deg=80, radius=1.5))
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
	part.Material = materialOf(lk.material)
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
		local _, key = splitName(part)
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
		-- noms pour le code : Shell, Floor, Pedestal<Clé>, PedGlow, Orbit, Halo, Frame, Spikes, Crystals, FloatA, FloatB, Drift
		if group then
			part.Name = if group == "Pedestal" then group .. (key or "") else group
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
    "Pedestal": "`Pedestal<Clé>` : socle hexagonal (pierre, dalle de glace translucide)",
    "PedGlow": "`PedGlow` : plaque sous la glace, filets des gradins, arêtes et runes (**couleur de rareté**)",
    "Orbit": "`Orbit` : anneau lumineux au sol sous le cercle des socles (**couleur de rareté**)",
    "Halo": "`Halo` : hexagone, cercle et 6 pointes derrière le coffre (**couleur de rareté**, tourne autour de `HaloCenter`)",
    "Frame": "`Frame` : arches, pieds de cristaux, incrustations du sol (glace profonde)",
    "Spikes": "`Spikes` : stalactites, cristaux des parois, glaçons des arches (translucides)",
    "Crystals": "`Crystals` : 4 grappes de cristaux lumineux (sources des lumières `CrystalLight_*`)",
    "FloatA": "`FloatA` : 8 éclats flottants (montent et descendent, phase 0)",
    "FloatB": "`FloatB` : 8 éclats flottants (phase opposée)",
    "Drift": "`Drift` : congères au pied des parois",
    "Body": "`Body` : corps du socle (pierre)", "Top": "`Top` : dalle de glace et pointe dessous",
    "Glow": "`Glow` : plaque sous la glace et filet (**couleur de rareté**)",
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
    "FillLight": "débouchage doux, devant, bas",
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
          "Grotte fermée (coque 71 × 23 studs, sol utile de 60 studs), **sol à Y = 0**, caméra fixe face au socle. Socle "
          "hexagonal à 3 gradins (pierre bleu nuit, dalle de glace translucide, lueur de rareté dessous et aux arêtes), "
          f"cercle de **{RING_N} petits socles flottants à {num(RING_R)} studs** du centre (bas à {num(PLINTH_Z)} stud, dessus "
          f"à {num(PLINTH_Z + PLINTH_H)}), anneau lumineux au sol sous le cercle, **halo hexagonal** derrière le coffre, "
          "3 arches de glace à facettes, stalactites et grappes de cristaux translucides, 4 grappes de cristaux lumineux "
          "(sources motivées des contre-jours), 16 éclats flottants en 2 pièces animables, congères.", "",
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
        L.append(f"| `{nm}` | {V.frv(V.rb(p))} | {o} | {use} |")
    L += ["", f"Attributs de `Markers` : `RingRadius` = {num(RING_R)}, `SlotCount` = {RING_N}, `PlinthHeight` = "
          f"{num(PLINTH_H)}, `CameraStartFov` = {CAM_START[2]}, `CameraZoomFov` = {CAM_ZOOM[2]}, `CameraChestFov` = "
          f"{CAM_CHEST[2]} (FieldOfView vertical de Roblox).",
          f"Rayon proposé du cercle : **{num(RING_R)} studs pour 8 à 12 socles** (à 12 : 5,2 studs d'un centre à l'autre, "
          "socles de 2,8 studs) ; au-delà de 11 studs, le socle de devant sort du cadre de `CameraStart`. Les repères "
          "`Slot_*` donnent la disposition par défaut à 10 ; pour N socles : "
          f"`RingCenter * CFrame.Angles(0, θ, 0) * CFrame.new(0, 0, -{num(RING_R)})`, θ = 2π·i/N, i = 0 devant la caméra.", "",
          "Collisions : dossier `Colliders`, 2 Parts invisibles (`Floor`, `Pedestal`) au cas où un avatar serait montré ; "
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
          "`FloatA` / `FloatB` montent et descendent de 0,4 stud en 3,2 s (Sine, phases opposées) ; `Halo` fait un tour "
          "en 20 s autour de `HaloCenter` (accélère pendant la roue) ; `Orbit` et `PedGlow` pulsent doucement. **Option "
          "« réduire les mouvements »** : éclats et halo immobiles, poussière coupée, la caméra coupe au lieu de zoomer.", ""]
    m = by[PLINTH]
    x, y, z = m["rr"]["size_studio"]
    L += [f"## `{PLINTH}` — petit socle flottant d'un objet", "",
          f"{m['rr']['triangles']} triangles, {m['parts']} MeshParts, {fr(x)} × {fr(y)} × {fr(z)} studs. Hexagone de pierre, "
          "dalle de glace translucide, lueur de rareté dessous (`Glow`, `MET_RarityColor`), pointe de glace dessous (il "
          "flotte). **Un seul modèle cloné N fois** par le code (même MeshId). Repères `ItemSpot` (dessus, LookVector vers "
          "−Z : pivot de l'objet) et `GlowCenter`. Même look glace / obsidienne que l'arène (attributs `MET_Obsidian_*`).", "",
          "| MeshPart | Triangles | Nom après finition |", "|---|---|---|"]
    for pn in sorted(m["rr"]["parts"]):
        L.append(f"| `{pn}` | {m['rr']['parts'][pn]} | {ARENA_ROLE.get(group_of(pn)[0], '')} |")
    m = by[KIT]
    L += ["", f"## `{KIT}` — gabarit commun et 7 coffres de rareté", "",
          "**Même gabarit pour les 7** (caisse 4,4 × 3,0 studs, couvercle en voûte, 3,4 studs de haut fermé, 4 à 5 avec les "
          "ornements) : 5 pièces partagées (`Body`, `Lid`, `Trim`, `LidTrim`, `Glow`) + les ornements du palier (gemmes "
          "`Gem` partagées d'Épique à Limited). Le FBX contient toutes les pièces superposées ; la finition construit "
          f"`MET_Assets.{FOLDER}.Chests.<Rareté>` en **clonant** les pièces utiles (mêmes MeshId) et en posant matière et "
          "couleur par rareté. Crescendo à trois indices : **matière** (bois → fer riveté → laque bleue et cristaux → or → "
          "laque rouge et braise → nacre et or blanc → obsidienne), **silhouette** (voûte nue → poignées → cimier de "
          "cristaux → couronne → cornes et flammes → ailes, étoile et halo → éclats) et **lumière** (aucune → gemmes Neon → "
          "veines → aura arc-en-ciel → liseré irisé).", "",
          "| Coffre | Triangles / 2 000 | MeshParts | Size Studio X × Y × Z | Pièces en plus du gabarit | Corps ; ferrures ; ornements |",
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
          "- `Lid` : Model (`LidShell`, `LidTrim` et ornements du couvercle), `PrimaryPart` = `LidShell`, pivot **sur la "
          "charnière**.",
          f"- `Glow` : Neon éteint #{GLOW_REST} au repos (lit et fente lumineuse) ; PointLight `LidLight` (Brightness 0 ; "
          "valeur d'ouverture dans `MET_OpenBrightness` : 1 en Commun → 4 en Divin et Limited, Range 8 → 16). La couleur "
          "n'apparaît **qu'une fois le couvercle ouvert** (Art Bible §47.1 ; événement `LightOn` des mouvements).",
          "- Teinte animée (attribut `MET_ColorCycle`) : Divin `DivLidAura` et `Gem` = `Rainbow` (7 clés de l'arc-en-ciel "
          "doré, Art Bible §47.2, 4 s par tour) ; Limited `LimIris` et `Gem` = `Chameleon` (violet #4B2A7A, sarcelle "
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
          f"`[MET] {ARENA} : {by[ARENA]['parts']} MeshParts, {len(by[ARENA]['markers'])} repères, 10 lumières, 2 Parts de "
          f"collision, look Ice ; copie {ARENA}_Obsidian (look Obsidian)`, une ligne pour le socle, une ligne pour le kit "
          "(7 coffres construits), puis `3 modèle(s) finis`.",
          "5. Clés hors palette (`CaveIce`, `FloorIce`, `DeepIce`, `ClearIce`, `PedStone`, `PedIce`, `Rarity`, `CrystalGlow`, "
          "`Gem`, `Crystal`, `Gold`, `Ember`, `Aurora`, `Obsidian`, `Iris`) : ApplyPalette peut afficher « clé inconnue », "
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
          "Roblox seulement), sauf le bois du coffre Commun.",
          "- **Écart à signaler** : DEC-133 décrit le coffre Épique « bleu brillant » (fait ainsi) alors que la couleur de "
          "la rareté Épique est violette (`Config/Rarities`, #9650C8) : lueur, halo et socle prennent le violet, le coffre "
          "reste bleu. À trancher par le créateur si besoin.",
          "- Art Bible §47.2 dit que Limited « ne sort jamais d'un coffre » ; DEC-133 prévoit un « coffre Limited » : le "
          "modèle existe, son usage reste à décider (Design).",
          "- Aucun son ; les mouvements sont des données que le Lead rejoue (rien n'est lu par le jeu aujourd'hui)."]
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
