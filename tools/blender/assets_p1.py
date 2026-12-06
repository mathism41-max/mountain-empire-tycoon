# assets_p1.py : lot P1, objets du prototype D3 (location, cafe, teleski, sapins, banc, lampadaire,
# signaletique de piste, caisse a forfaits). Proprietaire : art-blender-artist.
# Emprises : src/shared/Config/Buildings.luau (studs) converties en metres (x 0,28).
import math, random
from met_kit import asset, R, STUD

FT = lambda s: s * STUD  # studs -> metres

def snow_drift(a, x, y, sx, sy, h=0.28, key="SnowShade"):
    a.box(key, (sx, sy, h), (x, y, h / 2), bevel=min(0.1, h / 3), smooth=True)

def ski_icon(a, x, y, z, s=1.0, key="White", facing=1):
    for ang in (-28, 28):
        a.box(key, (0.05 * s, 0.02, 0.38 * s), (x, y + facing * 0.012, z), rot=(0, R(ang), 0))

def lantern_wall(a, x, y, z, facing=1):
    a.box("Iron", (0.04, 0.26, 0.04), (x, y + facing * 0.13, z + 0.26))
    a.box("Light", (0.14, 0.14, 0.2), (x, y + facing * 0.26, z + 0.1))
    a.cone("Iron", 0.12, 0.1, (x, y + facing * 0.26, z + 0.2), seg=4, twist=R(45), smooth=False)

# =========================================================================================================
# LOCATION DE SKIS
@asset("rental_l1", "P1", "buildings", "MET_Building_Rental_L1", "Location de skis, niveau 1",
       budget=10000, footprint_studs=(20, 14),
       notes=["Petit chalet de location : soubassement en pierre, bardage sombre, toit enneigé à 38°, vitrine éclairée, "
              "enseigne rouge à pictogramme skis (aucun texte, aucune marque).",
              "Hauteur réelle ≈ 4,5 m (≈ 16 studs) au lieu des 13 studs de la greybox : proposer `height = 16` au Lead Luau."])
def rental_l1(a):
    W, D, cy = 4.8, 3.0, -0.15
    y1 = cy + D / 2
    a.box("Stone", (W + 0.2, D + 0.2, 0.35), (0, cy, 0.175), bevel=0.03)
    a.box("WoodDark", (W, D, 2.45), (0, cy, 0.35 + 1.225))
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("Timber", (0.16, 0.16, 2.45), (sx * W / 2, cy + sy * D / 2, 1.575))
    a.box("Timber", (W + 0.04, 0.1, 0.14), (0, y1 + 0.05, 2.73))
    for z in (0.75, 1.3, 1.85, 2.4):  # lisses horizontales du bardage
        a.box("Timber", (W + 0.02, D + 0.02, 0.035), (0, cy, z))
    ridge = a.gable_roof(W, D, 2.8, 38, overhang=0.3, cy=cy)
    # porte, marche, poignee
    a.box("Timber", (1.0, 0.08, 1.95), (-1.3, y1 + 0.04, 0.35 + 0.975), bevel=0.01)
    a.box("WoodLight", (1.16, 0.07, 0.08), (-1.3, y1 + 0.06, 2.34))
    a.box("Iron", (0.04, 0.06, 0.18), (-0.95, y1 + 0.1, 1.3))
    a.box("Stone", (1.3, 0.4, 0.15), (-1.3, y1 + 0.2, 0.075), bevel=0.02)
    # vitrine + enseigne
    a.window(0.7, y1, 0.95, 1.7, 1.15, "+Y")
    a.box("Red", (1.9, 0.08, 0.4), (0.7, y1 + 0.06, 2.5), bevel=0.015)
    ski_icon(a, 0.7, y1 + 0.1, 2.5, s=0.9)
    lantern_wall(a, -0.62, y1, 1.85)
    # fenetres laterales a volets
    for sx in (-1, 1):
        a.window(sx * W / 2, cy, 1.1, 0.8, 0.9, "+X" if sx > 0 else "-X", shutters="WoodLight")
    # cheminee
    top = ridge + 0.35
    a.box("Stone", (0.45, 0.45, top - 2.4), (-1.5, cy - 0.6, 2.4 + (top - 2.4) / 2), bevel=0.02)
    a.box("Snow", (0.52, 0.52, 0.1), (-1.5, cy - 0.6, top + 0.04), bevel=0.04, smooth=True)
    # skis appuyes contre la facade
    for i, key in enumerate(("Red", "PisteBlue", "Yellow")):
        a.box(key, (0.08, 0.025, 1.6), (1.85 + i * 0.2, y1 + 0.26, 0.8), rot=(R(8), 0, R(4 - 4 * i)))
    # congeres
    snow_drift(a, 0, cy - D / 2 - 0.15, W + 0.3, 0.4)
    snow_drift(a, -W / 2 - 0.12, cy, 0.35, D)
    snow_drift(a, W / 2 + 0.12, cy, 0.35, D)

@asset("rental_l2", "P1", "buildings", "MET_Building_Rental_L2", "Location de skis, niveau 2",
       budget=10000, footprint_studs=(20, 14),
       notes=["Même emprise que le niveau 1, silhouette plus haute : pignon tourné vers l'avant, balcon ouvragé, "
              "grande vitrine, enseigne en drapeau, râtelier de skis, deux lanternes.",
              "Hauteur ≈ 5,6 m (≈ 20 studs) : la montée de niveau se lit de loin."])
def rental_l2(a):
    W, D, cy = 5.0, 2.8, -0.2
    y1 = cy + D / 2  # 1.2
    a.box("Stone", (W + 0.2, D + 0.2, 0.3), (0, cy, 0.15), bevel=0.03)
    a.box("Stone", (W, D, 0.9), (0, cy, 0.3 + 0.45))           # soubassement de pierre haut
    a.box("WoodDark", (W - 0.04, D - 0.04, 1.9), (0, cy, 1.2 + 0.95))
    a.box("Timber", (W + 0.06, D + 0.06, 0.12), (0, cy, 1.2))
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("Timber", (0.18, 0.18, 1.9), (sx * W / 2, cy + sy * D / 2, 2.15))
    ridge = a.gable_roof(W, D, 3.1, 36, overhang=0.15, ridge_axis="Y", cy=cy)
    # balcon sur le pignon avant
    a.box("WoodLight", (3.2, 0.55, 0.1), (0, y1 + 0.27, 3.05), bevel=0.01)
    for i in range(14):
        x = -1.5 + i * (3.0 / 13)
        a.box("WoodLight", (0.12, 0.04, 0.75), (x, y1 + 0.52, 3.45), bevel=0.01)
    a.box("WoodLight", (3.2, 0.08, 0.08), (0, y1 + 0.52, 3.86))
    a.box("Snow", (3.2, 0.12, 0.06), (0, y1 + 0.52, 3.92), bevel=0.02, smooth=True)
    for sx in (-1, 1):
        a.box("Timber", (0.1, 0.1, 0.5), (sx * 1.55, y1 + 0.45, 2.82), rot=(R(-40), 0, 0))  # consoles
    a.window(0, y1, 3.25, 1.4, 0.9, "+Y", sill=False)
    # rez-de-chaussee : porte, vitrine, auvent
    a.box("Timber", (1.0, 0.08, 1.95), (-1.55, y1 + 0.04, 0.3 + 0.975), bevel=0.01)
    a.box("Iron", (0.04, 0.06, 0.18), (-1.2, y1 + 0.1, 1.25))
    a.box("Stone", (1.3, 0.45, 0.15), (-1.55, y1 + 0.22, 0.075), bevel=0.02)
    a.window(0.75, y1, 0.85, 2.2, 1.3, "+Y")
    for i, key in enumerate(("Red", "PisteBlue", "Yellow", "White")):  # skis exposes en vitrine
        a.box(key, (0.07, 0.02, 1.0), (0.05 + i * 0.45, y1 - 0.06, 1.45), rot=(0, R(-6), 0))
    a.box("Red", (2.6, 0.08, 0.36), (0.75, y1 + 0.06, 2.45), bevel=0.015)
    ski_icon(a, 0.75, y1 + 0.1, 2.45, s=0.8)
    # enseigne en drapeau
    a.box("Iron", (0.04, 0.7, 0.04), (-2.35, y1 + 0.35, 2.75))
    a.box("Red", (0.06, 0.55, 0.55), (-2.35, y1 + 0.42, 2.42), bevel=0.02)
    for s in (-1, 1):
        a.box("White", (0.02, 0.05, 0.34), (-2.35 + s * 0.035, y1 + 0.42, 2.42), rot=(R(25), 0, 0))
        a.box("White", (0.02, 0.05, 0.34), (-2.35 + s * 0.035, y1 + 0.42, 2.42), rot=(R(-25), 0, 0))
    lantern_wall(a, -0.85, y1, 1.85)
    lantern_wall(a, 2.25, y1, 1.85)
    for sx in (-1, 1):
        a.window(sx * W / 2, cy, 1.45, 0.75, 0.9, "+X" if sx > 0 else "-X", shutters="Red")
    # cheminee
    top = ridge + 0.3
    a.box("Stone", (0.5, 0.5, top - 3.0), (1.3, cy - 0.7, 3.0 + (top - 3.0) / 2), bevel=0.02)
    a.box("Snow", (0.58, 0.58, 0.1), (1.3, cy - 0.7, top + 0.04), bevel=0.04, smooth=True)
    # ratelier exterieur
    a.box("WoodLight", (1.1, 0.08, 0.08), (2.05, y1 + 0.55, 0.9))
    for sx in (-1, 1):
        a.box("WoodLight", (0.08, 0.08, 0.95), (2.05 + sx * 0.5, y1 + 0.55, 0.475))
    for i, key in enumerate(("PisteGreen", "Red", "PisteBlue", "Yellow", "PisteBlack")):
        a.box(key, (0.07, 0.025, 1.55), (1.65 + i * 0.2, y1 + 0.47, 0.78), rot=(R(-6), 0, 0))
    snow_drift(a, 0, cy - D / 2 - 0.15, W + 0.3, 0.4)
    snow_drift(a, -W / 2 - 0.13, cy, 0.3, D)
    snow_drift(a, W / 2 + 0.13, cy - 0.3, 0.3, D - 0.6)

# =========================================================================================================
# CAFE
def cup_icon(a, x, y, z, s=1.0):
    a.box("White", (0.2 * s, 0.03, 0.2 * s), (x - 0.02 * s, y + 0.02, z))
    a.box("White", (0.07 * s, 0.03, 0.12 * s), (x + 0.13 * s, y + 0.02, z + 0.01 * s))
    a.box("White", (0.3 * s, 0.03, 0.03 * s), (x, y + 0.02, z - 0.12 * s))

@asset("cafe_l1", "P1", "buildings", "MET_Building_Cafe_L1", "Café, niveau 1",
       budget=10000, footprint_studs=(24, 16),
       notes=["Buvette d'altitude : comptoir de service ouvert sous un auvent rouge, table haute en tonneau, poêle (tuyau en fer).",
              "Hauteur ≈ 4,4 m (≈ 16 studs) au lieu des 14 studs de la greybox."])
def cafe_l1(a):
    W, D, cy = 5.2, 2.8, -0.6
    y1 = cy + D / 2  # 0.8
    a.box("Stone", (W + 0.2, D + 0.2, 0.3), (0, cy, 0.15), bevel=0.03)
    a.box("WoodLight", (W, D, 2.4), (0, cy, 0.3 + 1.2))
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("Timber", (0.16, 0.16, 2.4), (sx * W / 2, cy + sy * D / 2, 1.5))
    ridge = a.gable_roof(W, D, 2.7, 32, overhang=0.24, cy=cy, gable_key="WoodDark")
    # guichet de service
    a.box("Glass", (2.4, 0.05, 1.0), (0.6, y1 + 0.02, 1.6))  # guichet ouvert, interieur chaud
    for x in (-0.6, 1.8):
        a.box("WoodLight", (0.1, 0.07, 1.06), (0.6 + (x - 0.6), y1 + 0.04, 1.6))
    a.box("WoodLight", (2.5, 0.07, 0.08), (0.6, y1 + 0.04, 2.12))
    a.box("WoodLight", (2.7, 0.45, 0.08), (0.6, y1 + 0.2, 1.08), bevel=0.01)  # comptoir
    a.box("Timber", (2.7, 0.1, 0.12), (0.6, y1 + 0.42, 1.0))
    a.box("Fabric", (2.9, 0.75, 0.05), (0.6, y1 + 0.37, 2.28), rot=(R(-18), 0, 0))  # auvent
    for i in range(7):
        a.box("FabricCream", (0.2, 0.03, 0.14), (0.6 - 1.2 + i * 0.4, y1 + 0.74, 2.1))
    # porte
    a.box("Timber", (0.95, 0.08, 1.95), (-1.75, y1 + 0.04, 0.3 + 0.975), bevel=0.01)
    a.box("Stone", (1.2, 0.4, 0.15), (-1.75, y1 + 0.2, 0.075), bevel=0.02)
    lantern_wall(a, -1.1, y1, 1.8)
    # enseigne en drapeau (tasse blanche des deux cotes)
    ex = W / 2 - 0.05
    a.box("Iron", (0.04, 0.75, 0.04), (ex, y1 + 0.36, 2.45))
    a.box("Timber", (0.06, 0.6, 0.5), (ex, y1 + 0.45, 2.12), bevel=0.02)
    for s in (-1, 1):
        xx = ex + s * 0.035
        a.box("White", (0.02, 0.2, 0.2), (xx, y1 + 0.43, 2.13))
        a.box("White", (0.02, 0.06, 0.11), (xx, y1 + 0.57, 2.14))
        a.box("White", (0.02, 0.3, 0.03), (xx, y1 + 0.45, 2.01))
    for sx in (-1, 1):
        a.window(sx * W / 2, cy, 1.0, 0.8, 0.95, "+X" if sx > 0 else "-X", shutters="Red")
    # poele : tuyau
    a.cyl("Iron", 0.09, ridge - 1.6 + 0.6, (1.6, cy - 0.7, 1.6), seg=8)
    a.cyl("Iron", 0.16, 0.08, (1.6, cy - 0.7, ridge + 0.6), seg=8)
    # table haute tonneau
    a.cyl("Timber", 0.3, 1.0, (-2.75, y1 + 0.55, 0), seg=12)
    a.cyl("Iron", 0.31, 0.05, (-2.75, y1 + 0.55, 0.25), seg=12)
    a.cyl("Iron", 0.31, 0.05, (-2.75, y1 + 0.55, 0.75), seg=12)
    a.cyl("Snow", 0.27, 0.05, (-2.75, y1 + 0.55, 1.0), seg=12)
    snow_drift(a, 0, cy - D / 2 - 0.15, W + 0.3, 0.4)
    snow_drift(a, W / 2 + 0.13, cy, 0.3, D)

@asset("cafe_l2", "P1", "buildings", "MET_Building_Cafe_L2", "Café, niveau 2",
       budget=10000, footprint_studs=(24, 16),
       notes=["Même emprise : salle fermée à grandes baies éclairées, lucarne-pignon sur l'entrée, terrasse en bois "
              "avec deux tables, guirlande lumineuse, cheminée en pierre."])
def cafe_l2(a):
    W, D, cy = 6.2, 2.4, -0.7
    y1 = cy + D / 2  # 0.5
    a.box("Stone", (W + 0.2, D + 0.2, 0.3), (0, cy, 0.15), bevel=0.03)
    a.box("Stone", (W, D, 0.6), (0, cy, 0.6))
    a.box("WoodDark", (W - 0.04, D - 0.04, 2.0), (0, cy, 0.9 + 1.0))
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("Timber", (0.18, 0.18, 2.0), (sx * W / 2, cy + sy * D / 2, 1.9))
    ridge = a.gable_roof(W, D, 2.9, 33, overhang=0.25, cy=cy)
    # pignon d'entree en avancee (porte des consoles)
    a.box("WoodDark", (1.9, 1.0, 0.5), (0, y1 - 0.2, 2.75))
    a.gable_roof(1.9, 1.0, 3.0, 35, overhang=0.18, ridge_axis="Y", cx=0, cy=y1 - 0.2)
    for sx in (-1, 1):
        a.box("Timber", (0.1, 0.1, 0.45), (sx * 0.85, y1 + 0.15, 2.4), rot=(R(-35), 0, 0))
    # baies + porte
    a.box("Timber", (1.1, 0.08, 2.0), (0, y1 + 0.04, 0.3 + 1.0), bevel=0.01)
    a.box("Glass", (0.5, 0.03, 0.9), (0, y1 + 0.085, 1.65))
    for sx in (-1, 1):
        a.window(sx * 1.85, y1, 1.0, 1.8, 1.3, "+Y")
    a.box("Timber", (1.4, 0.08, 0.42), (0, y1 + 0.34, 2.75), bevel=0.02)
    cup_icon(a, 0, y1 + 0.38, 2.75, s=0.9)
    # guirlande sous l'avant-toit
    for i in range(11):
        x = -2.9 + i * 0.58
        a.uvsphere("Light", 0.05, (x, y1 + 0.38, 2.68 - 0.08 * math.sin(math.pi * (i % 4) / 3)), seg=6, rings=4)
    a.box("Iron", (5.9, 0.015, 0.015), (0, y1 + 0.38, 2.72))
    # terrasse
    TY0, TY1 = y1, 2.2
    a.box("WoodLight", (W, TY1 - TY0, 0.18), (0, (TY0 + TY1) / 2, 0.09), bevel=0.02)
    for sx in (-1, 1):
        a.box("WoodLight", (0.08, TY1 - TY0, 0.06), (sx * (W / 2 - 0.05), (TY0 + TY1) / 2, 0.95))
        for k in range(3):
            a.box("WoodLight", (0.08, 0.08, 0.8), (sx * (W / 2 - 0.05), TY0 + 0.2 + k * 0.7, 0.55))
    for tx in (-2.0, 2.0):
        a.cyl("WoodLight", 0.42, 0.06, (tx, 1.5, 0.92), seg=12)
        a.cyl("Iron", 0.04, 0.74, (tx, 1.5, 0.18), seg=6)
        a.cyl("Iron", 0.22, 0.03, (tx, 1.5, 0.18), seg=8)
        for s in (-1, 1):
            a.box("WoodLight", (0.42, 0.38, 0.06), (tx + s * 0.75, 1.5, 0.62))
            a.box("Timber", (0.05, 0.36, 0.44), (tx + s * 0.75, 1.5, 0.4))
        a.cyl("White", 0.06, 0.1, (tx + 0.1, 1.45, 0.95), seg=8)  # tasse
    a.cyl("Snow", 0.3, 0.06, (-2.0, 1.5, 0.98), seg=10, r2=0.18)
    # cheminee
    top = ridge + 0.3
    a.box("Stone", (0.55, 0.55, top - 2.6), (-2.0, cy - 0.5, 2.6 + (top - 2.6) / 2), bevel=0.02)
    a.box("Snow", (0.62, 0.62, 0.1), (-2.0, cy - 0.5, top + 0.04), bevel=0.04, smooth=True)
    for sx in (-1, 1):
        a.window(sx * W / 2, cy, 1.15, 0.8, 1.0, "+X" if sx > 0 else "-X", shutters="Red")
    snow_drift(a, 0, cy - D / 2 - 0.12, W + 0.2, 0.3)

# =========================================================================================================
# CAISSE A FORFAITS
@asset("ticket_booth", "P1", "buildings", "MET_Building_TicketBooth_A", "Caisse à forfaits",
       budget=4000,
       notes=["Kiosque de vente des forfaits, à poser près de la gare aval. Emprise proposée : 10 × 8 studs (à ajouter "
              "dans `Config/Buildings` si le Game & Economy le retient ; aujourd'hui le forfait est payé à la gare).",
              "Pictogramme « ticket » blanc sur enseigne rouge, sans texte."])
def ticket_booth(a):
    W, D = 2.4, 1.9
    a.box("Stone", (W + 0.1, D + 0.1, 0.25), (0, 0, 0.125), bevel=0.02)
    a.box("WoodDark", (W, D, 2.2), (0, 0, 0.25 + 1.1))
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("Timber", (0.14, 0.14, 2.2), (sx * W / 2, sy * D / 2, 1.35))
    ridge = a.gable_roof(W, D, 2.45, 35, overhang=0.3)
    y1 = D / 2
    a.box("Glass", (1.4, 0.04, 0.85), (0, y1 - 0.02, 1.55))
    a.box("WoodLight", (1.6, 0.06, 0.08), (0, y1 + 0.04, 2.02))
    a.box("WoodLight", (0.06, 0.06, 0.85), (0, y1 + 0.04, 1.55))
    a.box("WoodLight", (1.7, 0.4, 0.07), (0, y1 + 0.2, 1.1), bevel=0.01)
    a.box("Red", (1.9, 0.07, 0.36), (0, y1 + 0.06, 2.3), bevel=0.015)
    a.box("White", (0.5, 0.03, 0.22), (0, y1 + 0.1, 2.3))
    for s in (-1, 1):
        a.cyl("Red", 0.05, 0.04, (s * 0.25, y1 + 0.1, 2.3), rot=(R(-90), 0, 0), seg=8)
    a.box("White", (0.5, 0.04, 0.7), (-0.95, y1 + 0.03, 1.55))  # tableau des prix
    for k in range(4):
        a.box("PisteBlue", (0.36, 0.045, 0.04), (-0.95, y1 + 0.035, 1.75 - k * 0.14))
    lantern_wall(a, 0.95, y1, 1.6)
    a.box("Timber", (0.8, 0.08, 1.9), (W / 2 + 0.04, 0, 0.25 + 0.95), rot=(0, 0, R(90)))
    snow_drift(a, 0, -D / 2 - 0.12, W, 0.3)

# =========================================================================================================
# TELESKI
CABLE_Z = 5.5     # hauteur du cable au-dessus du sol (gares et pylones)
CABLE_HALF = 1.4  # demi-ecartement des deux brins (poulie de 2,8 m)

def bullwheel(a, z):
    # poulie a rayons (ajouree, moins massive vue de dessus)
    a.cyl("Steel", CABLE_HALF + 0.05, 0.16, (0, 0, z - 0.08), seg=24, caps=False)
    a.cyl("Steel", CABLE_HALF - 0.08, 0.16, (0, 0, z - 0.08), seg=24, caps=False)
    a.cyl("Rubber", CABLE_HALF + 0.08, 0.06, (0, 0, z - 0.03), seg=24, caps=False)
    for k in range(6):
        a.box("Steel", (2 * CABLE_HALF - 0.1, 0.1, 0.08), (0, 0, z - 0.02), rot=(0, 0, math.pi * k / 6))
    a.cyl("Iron", 0.32, 0.4, (0, 0, z - 0.2), seg=10)

def lift_meta(a, kind):
    a.meta["cable_z_m"] = f"{CABLE_Z} m au-dessus du sol (≈ {CABLE_Z / STUD:.1f} studs) ; brins à X = ±{CABLE_HALF} m (±{CABLE_HALF / STUD:.1f} studs)"
    a.meta["axe"] = "la ligne part vers +Y Blender (= −Z Roblox, LookVector du Model) ; brin montant à X = +1,4 m"
    a.meta["poulie"] = f"centre de la poulie à l'origine (X = 0, Y = 0), {kind}"

@asset("lift_station_bottom", "P1", "lift", "MET_Lift_StationBottom_A", "Téléski, gare aval (motrice)",
       budget=10000, origin="au sol, sous le centre de la poulie motrice",
       notes=["Gare motrice : colonne acier, poulie horizontale de 2,8 m, carter moteur rouge, cabane du perchman vitrée, "
              "tapis d'embarquement sous le brin montant, barrières.",
              "Le câble et les perches restent gérés par le code (pas de physique) ; seules les perches sont des modèles séparés."])
def lift_station_bottom(a):
    lift_meta(a, "gare aval")
    a.box("Concrete", (1.6, 1.6, 0.4), (0, 0, 0.2), bevel=0.03)
    a.box("Steel", (0.5, 0.5, CABLE_Z - 0.4), (0, 0, 0.4 + (CABLE_Z - 0.4) / 2 - 0.15))
    for s in (-1, 1):  # jambes de force
        a.box("Steel", (0.2, 0.2, 3.6), (0, s * 1.15, 1.75), rot=(R(s * 22), 0, 0))
        a.box("Concrete", (0.5, 0.5, 0.25), (0, s * 1.75, 0.12))
    bullwheel(a, CABLE_Z)
    a.box("Red", (1.4, 1.2, 0.9), (0, -0.3, CABLE_Z + 0.55), bevel=0.05)
    a.box("Snow", (1.42, 1.22, 0.1), (0, -0.3, CABLE_Z + 1.04), bevel=0.04, smooth=True)
    a.box("Iron", (0.3, 0.9, 0.3), (0.85, -0.3, CABLE_Z + 0.4))
    # cabane du perchman
    hx, hy = 3.3, -0.6
    a.box("Concrete", (2.2, 2.0, 0.2), (hx, hy, 0.1))
    a.box("WoodDark", (2.0, 1.8, 2.3), (hx, hy, 0.2 + 1.15))
    a.box("Glass", (1.6, 0.04, 0.9), (hx, hy + 0.9, 1.6))
    a.box("Glass", (0.04, 1.4, 0.9), (hx - 1.0, hy, 1.6))
    a.box("WoodLight", (1.8, 0.1, 0.06), (hx, hy + 0.93, 1.12))
    a.box("WoodLight", (0.1, 1.6, 0.06), (hx - 1.03, hy, 1.12))
    a.box("Timber", (0.06, 0.85, 1.9), (hx + 1.0, hy - 0.2, 0.2 + 0.95))
    a.gable_roof(2.0, 1.8, 2.5, 30, overhang=0.25, cx=hx, cy=hy)
    # tapis d'embarquement + barrieres
    a.box("Rubber", (1.1, 3.2, 0.06), (CABLE_HALF, 1.3, 0.03))
    for s in (-1, 1):
        x = CABLE_HALF + s * 0.75
        for k in range(3):
            a.cyl("Steel", 0.03, 1.0, (x, 0.0 + k * 1.2, 0), seg=6)
        a.cyl("Steel", 0.03, 2.4, (x, 0.0, 1.0), rot=(R(-90), 0, 0), seg=6)
    a.box("PisteBlue", (0.5, 0.04, 0.5), (CABLE_HALF + 0.75, 2.45, 1.5))
    a.box("White", (0.06, 0.05, 0.3), (CABLE_HALF + 0.75, 2.48, 1.5))
    a.box("White", (0.25, 0.05, 0.05), (CABLE_HALF + 0.75, 2.48, 1.63))
    a.cyl("Steel", 0.03, 1.25, (CABLE_HALF + 0.75, 2.42, 0), seg=6)
    snow_drift(a, hx, hy - 1.05, 2.2, 0.35)

@asset("lift_station_top", "P1", "lift", "MET_Lift_StationTop_A", "Téléski, gare amont (retour et tension)",
       budget=10000, origin="au sol, sous le centre de la poulie de retour",
       notes=["Gare de retour : poulie, chariot de tension et contrepoids en béton en arrière (+Y), petite guérite, "
              "aire de lâcher avec panneau."])
def lift_station_top(a):
    lift_meta(a, "gare amont")
    a.box("Concrete", (1.4, 1.4, 0.35), (0, 0, 0.175), bevel=0.03)
    a.box("Steel", (0.45, 0.45, CABLE_Z - 0.35), (0, 0, 0.35 + (CABLE_Z - 0.35) / 2 - 0.15))
    bullwheel(a, CABLE_Z)
    # poutre de tension vers l'arriere et contrepoids
    a.box("Steel", (0.3, 3.2, 0.3), (0, 1.6, CABLE_Z + 0.3))
    a.box("Steel", (0.25, 0.25, CABLE_Z + 0.3), (0, 3.1, (CABLE_Z + 0.3) / 2))
    a.box("Concrete", (1.0, 1.0, 0.3), (0, 3.1, 0.15))
    a.box("Concrete", (0.8, 0.8, 1.2), (0, 2.4, 2.4), bevel=0.03)
    a.cyl("Iron", 0.02, CABLE_Z + 0.3 - 3.0, (0, 2.4, 3.0), seg=6)
    a.box("Red", (0.9, 0.9, 0.5), (0, 0.1, CABLE_Z + 0.4), bevel=0.04)
    a.box("Snow", (0.92, 0.92, 0.08), (0, 0.1, CABLE_Z + 0.68), bevel=0.03, smooth=True)
    # guerite
    gx, gy = -2.6, 0.5
    a.box("WoodDark", (1.4, 1.4, 2.2), (gx, gy, 1.1))
    a.box("Glass", (0.9, 0.04, 0.7), (gx, gy - 0.7, 1.5))
    a.box("Glass", (0.04, 0.9, 0.7), (gx + 0.7, gy, 1.5))
    a.gable_roof(1.4, 1.4, 2.2, 32, overhang=0.2, cx=gx, cy=gy)
    # aire de lacher : panneau
    a.cyl("Steel", 0.04, 1.9, (CABLE_HALF + 0.9, -1.2, 0), seg=6)
    a.box("Red", (0.6, 0.04, 0.45), (CABLE_HALF + 0.9, -1.22, 1.75))
    a.box("White", (0.4, 0.05, 0.08), (CABLE_HALF + 0.9, -1.25, 1.75))
    snow_drift(a, 0, 3.7, 1.6, 0.4)

@asset("lift_pylon", "P1", "lift", "MET_Lift_Pylon_A", "Téléski, pylône",
       budget=1500, origin="au sol, au centre du fût",
       notes=["Fût tubulaire gris acier, traverse avec trains de galets aux deux brins, échelle, plaque numérotée blanche, socle béton.",
              "Pylônes posés par le code tous les ~40 m (`Lift.PylonSpacing`) : un seul MeshPart réutilisé par matière."])
def lift_pylon(a):
    a.meta["cable_z_m"] = f"{CABLE_Z} m (le câble passe sous les galets) ; brins à X = ±{CABLE_HALF} m ; traverse dans l'axe X, ligne selon Y"
    a.box("Concrete", (0.9, 0.9, 0.3), (0, 0, 0.15), bevel=0.03)
    a.cyl("Steel", 0.2, CABLE_Z + 0.45 - 0.3, (0, 0, 0.3), seg=12, r2=0.16)
    a.box("Steel", (2 * CABLE_HALF + 0.5, 0.22, 0.26), (0, 0, CABLE_Z + 0.4), bevel=0.02)
    a.box("Snow", (2 * CABLE_HALF + 0.5, 0.2, 0.07), (0, 0, CABLE_Z + 0.55), bevel=0.03, smooth=True)
    for s in (-1, 1):
        x = s * CABLE_HALF
        a.box("Steel", (0.08, 0.9, 0.1), (x, 0, CABLE_Z + 0.12))
        a.box("Steel", (0.06, 0.06, 0.2), (x, 0, CABLE_Z + 0.27))
        for yy in (-0.3, 0.3):
            a.cyl("Rubber", 0.11, 0.06, (x - 0.03, yy, CABLE_Z + 0.11), rot=(0, R(90), 0), seg=10)
    for k in range(14):  # echelle
        a.box("Iron", (0.3, 0.03, 0.03), (0, -0.26, 0.9 + k * 0.32))
    for s in (-1, 1):
        a.box("Iron", (0.03, 0.03, 4.4), (s * 0.15, -0.26, 3.0))
        a.box("Iron", (0.03, 0.08, 0.03), (s * 0.15, -0.21, 1.0))
        a.box("Iron", (0.03, 0.08, 0.03), (s * 0.15, -0.21, 5.0))
    a.box("White", (0.3, 0.03, 0.3), (0, 0.2, 2.6))
    a.box("PisteBlack", (0.06, 0.035, 0.18), (0, 0.205, 2.6))

def tbar(a, extended):
    top = CABLE_Z
    a.box("Iron", (0.08, 0.16, 0.14), (0, 0, top - 0.07))            # pince
    a.cyl("Red", 0.16, 0.36, (-0.18, 0, top - 0.34), rot=(0, R(90), 0), seg=12)  # enrouleur
    a.box("Iron", (0.04, 0.04, 0.2), (0, 0, top - 0.24))
    stem_top = 1.75 if extended else top - 1.3
    rope_top = top - 0.5
    a.cyl("Iron", 0.015, rope_top - stem_top, (0, 0, stem_top), seg=6)
    bar_z = stem_top - 1.0
    a.cyl("Steel", 0.025, 1.0, (0, 0, bar_z), seg=8)
    a.cyl("Steel", 0.03, 1.0, (-0.5, 0, bar_z), rot=(0, R(90), 0), seg=8)
    for s in (-1, 1):
        a.cyl("Rubber", 0.045, 0.12, (s * 0.5 - (0.12 if s > 0 else 0), 0, bar_z), rot=(0, R(90), 0), seg=8)
    a.meta["accroche"] = f"point d'accroche au câble = haut du modèle (pince), à {top} m au-dessus du sol en position de service"
    a.meta["barre"] = f"barre en T à {bar_z:.2f} m du sol" + (" (skieur tracté)" if extended else " (perche repliée, retour à vide)")

@asset("lift_tbar_extended", "P1", "lift", "MET_Lift_TBar_Extended", "Téléski, perche (archet) déployée",
       budget=800, origin="modèle positionné comme en service : pince à 5,5 m, barre à 0,75 m du sol", collide_all=False,
       notes=["Version tractant un skieur (brin montant). Le code déplace le Model le long du câble ; aucune physique.",
              "Pas de texte ni de logo sur l'enrouleur."])
def lift_tbar_extended(a):
    tbar(a, True)

@asset("lift_tbar_retracted", "P1", "lift", "MET_Lift_TBar_Retracted", "Téléski, perche (archet) repliée",
       budget=600, origin="modèle positionné comme en service : pince à 5,5 m", collide_all=False,
       notes=["Version de retour à vide (brin descendant) ou en attente au départ."])
def lift_tbar_retracted(a):
    tbar(a, False)

# =========================================================================================================
# SAPINS
def fir(a, h, tiers, seed, snow=True, rmul=0.29, lean=0.0):
    rnd = random.Random(seed)
    trunk_h = h * 0.16
    a.cyl("Bark", h * 0.035, trunk_h + h * 0.2, (0, 0, 0), seg=8, r2=h * 0.02)
    z0 = trunk_h
    span = h - trunk_h
    step = span / (tiers + 0.6)
    for i in range(tiers):
        t = i / max(1, tiers - 1)
        r = h * rmul * (1 - 0.72 * t) * rnd.uniform(0.93, 1.05)
        th = step * 1.9 if i < tiers - 1 else span - i * step
        zb = z0 + i * step
        tw = rnd.uniform(0, math.pi)
        a.cone("Fir", r, th, (lean * zb, 0, zb), seg=12, star=0.22, twist=tw)
        if snow and i < tiers - 1:
            # manchon de neige sur la partie visible de l'etage (sous la jupe de l'etage suivant)
            z_a, z_b = th * 0.18, min(th * 0.9, step + 0.08)
            ra, rb = r * (1 - z_a / th), r * (1 - z_b / th)
            a.cone("Snow", ra, z_b - z_a, (lean * zb, 0, zb + z_a + 0.045), seg=12, star=0.22, twist=tw, rtop=rb)
        elif snow:
            a.cone("Snow", r * 0.42, th * 0.42 + 0.05, (lean * zb, 0, zb + th * 0.58 + 0.02), seg=12, star=0.22, twist=tw)

FIR_NOTE = ("Silhouette en couronnes dentelées (bord en étoile), neige sur chaque étage. La couronne déborde de "
            "l'emprise de 6 × 6 studs : sans gêne (le jeu teste l'emprise du tronc), mais on peut proposer 8 × 8 au Lead Luau.")

@asset("fir_s", "P1", "vegetation", "MET_Tree_Fir_S", "Sapin, petit (3 m)", budget=1000, footprint_studs=None,
       collide_all=None, origin="au sol, au pied du tronc", notes=[FIR_NOTE])
def fir_s(a):
    fir(a, 3.0, 4, 11)

@asset("fir_m", "P1", "vegetation", "MET_Tree_Fir_M", "Sapin, moyen (5 m, référence du jeu)", budget=1200,
       origin="au sol, au pied du tronc", notes=[FIR_NOTE, "Hauteur 5 m ≈ 18 studs : identique à la greybox."])
def fir_m(a):
    fir(a, 5.0, 5, 23)

@asset("fir_l", "P1", "vegetation", "MET_Tree_Fir_L", "Sapin, grand (8 m)", budget=1500,
       origin="au sol, au pied du tronc", notes=[FIR_NOTE])
def fir_l(a):
    fir(a, 8.0, 7, 37, rmul=0.26)

# =========================================================================================================
# MOBILIER
@asset("bench", "P1", "decor", "MET_Decor_Bench_A", "Banc alpin", budget=1200, footprint_studs=(6, 3),
       notes=["Remplace le banc de test (un objet par matière cette fois). Assise à 0,45 m (≈ 1,6 stud)."])
def bench(a):
    L, SH, D = 1.56, 0.45, 0.44
    for i in range(4):
        y = -D / 2 + 0.05 + i * 0.112
        a.box("WoodLight", (L, 0.095, 0.035), (0, y, SH - 0.0175), bevel=0.008)
    for i, z in enumerate((0.6, 0.74)):
        a.box("WoodLight", (L, 0.1, 0.03), (0, -D / 2 - 0.02 - (z - 0.6) * 0.15, z), rot=(R(75), 0, 0), bevel=0.008)
    for x in (-L / 2 + 0.12, L / 2 - 0.12):
        a.box("Iron", (0.04, 0.04, SH - 0.035), (x, D / 2 - 0.05, (SH - 0.035) / 2))
        a.box("Iron", (0.04, 0.04, 0.82), (x, -D / 2 + 0.0, 0.41), rot=(R(-8), 0, 0))
        a.box("Iron", (0.035, D + 0.02, 0.035), (x, 0, SH - 0.055))
        a.box("Iron", (0.05, D + 0.12, 0.02), (x, -0.02, 0.01))
        a.box("Iron", (0.04, 0.42, 0.035), (x, 0.0, 0.64))  # accoudoir
    a.box("Snow", (0.5, 0.3, 0.05), (0.45, -0.02, SH + 0.02), bevel=0.02, smooth=True)
    a.box("Snow", (L - 0.1, 0.09, 0.05), (0, -D / 2 - 0.04, 0.8), bevel=0.02, smooth=True)

@asset("lamp", "P1", "decor", "MET_Decor_Lamp_A", "Lampadaire alpin", budget=1200, footprint_studs=(2, 2),
       notes=["Lanterne en fer forgé à vitres chaudes (`Light` = Neon), petit toit enneigé. Hauteur 3,36 m = 12 studs (greybox).",
              "Ajouter une PointLight (Range ≈ 16 studs, couleur #FFB65C) dans la pièce `_Light` à l'import (le FBX ne porte pas de lumière)."])
def lamp(a):
    a.cyl("Iron", 0.22, 0.12, (0, 0, 0), seg=12, r2=0.18)
    a.cyl("Iron", 0.12, 0.3, (0, 0, 0.12), seg=10, r2=0.07)
    a.cyl("Iron", 0.055, 2.5, (0, 0, 0.42), seg=10, r2=0.045)
    a.cyl("Iron", 0.08, 0.06, (0, 0, 1.2), seg=10)
    a.cyl("Iron", 0.07, 0.06, (0, 0, 2.86), seg=10)
    a.box("Iron", (0.2, 0.2, 0.04), (0, 0, 2.94))
    a.box("Light", (0.2, 0.2, 0.3), (0, 0, 3.11))
    for sx in (-1, 1):
        for sy in (-1, 1):
            a.box("Iron", (0.03, 0.03, 0.3), (sx * 0.1, sy * 0.1, 3.11))
    a.cone("Iron", 0.21, 0.16, (0, 0, 3.26), seg=4, twist=R(45), smooth=False)
    a.cone("Snow", 0.16, 0.1, (0, 0, 3.3), seg=8)

# =========================================================================================================
# SIGNALETIQUE DE PISTE (couleur + symbole : accessibilite daltonisme)
SYMBOLS = {"green": ("PisteGreen", "cercle"), "blue": ("PisteBlue", "carré"),
           "red": ("PisteRed", "triangle"), "black": ("PisteBlack", "losange")}

def piste_sign(a, color):
    key, sym = SYMBOLS[color]
    a.cyl("Steel", 0.035, 1.92, (0, 0, 0), seg=8)
    a.box(key, (0.56, 0.04, 0.56), (0, 0.04, 1.6), bevel=0.02)
    a.box("Snow", (0.58, 0.08, 0.05), (0, 0.04, 1.9), bevel=0.02, smooth=True)
    for s in (-1, 1):
        y = 0.04 + s * 0.022
        if sym == "cercle":
            a.cyl("White", 0.17, 0.01, (0, y, 1.6), rot=(R(-90 * s), 0, 0), seg=16)
        elif sym == "carré":
            a.box("White", (0.3, 0.01, 0.3), (0, y + s * 0.005, 1.6))
        elif sym == "triangle":
            a.prism("White", [(-0.18, -0.13), (0.18, -0.13), (0, 0.19)], 0.01, (0, y + s * 0.005, 1.6))
        else:
            a.box("White", (0.25, 0.01, 0.25), (0, y + s * 0.005, 1.6), rot=(0, R(45), 0))
    a.meta["symbole"] = f"{sym} blanc sur fond {color} (les deux faces)"

for _c, _t in (("green", "verte"), ("blue", "bleue"), ("red", "rouge"), ("black", "noire")):
    def _mk(c):
        return lambda a: piste_sign(a, c)
    asset(f"sign_piste_{_c}", "P1", "signage", f"MET_Sign_Piste_{_c.capitalize()}", f"Panneau de piste {_t} ({SYMBOLS[_c][1]})",
          budget=600, origin="au sol, au pied du poteau",
          notes=["Couleur ET symbole (vert = cercle, bleu = carré, rouge = triangle, noir = losange) pour les joueurs daltoniens ; "
                 "même code dans l'interface et la carte (à transmettre à la skill UI/UX).",
                 "Panneau orienté face à +Y Blender (−Z Roblox), symbole sur les deux faces."])(_mk(_c))

@asset("piste_marker", "P1", "signage", "MET_Sign_Marker_A", "Jalon de piste", budget=300, collide_all=False,
       origin="au sol, au pied du jalon",
       notes=["La pièce `_Accent` prend la couleur de la piste **par le code** (MeshPart.Color = couleur de `Economy.Slope.Colors`) : "
              "un seul mesh pour les 4 couleurs.",
              "À poser tous les 15 à 25 studs sur les deux bords du ruban de piste."])
def piste_marker(a):
    a.cyl("Accent", 0.03, 1.15, (0, 0, 0), seg=8)
    a.cyl("White", 0.031, 0.12, (0, 0, 1.15), seg=8)
    a.cyl("Accent", 0.03, 0.35, (0, 0, 1.27), seg=8)
    a.cyl("Accent", 0.13, 0.03, (0, 0.025, 1.5), rot=(R(-90), 0, 0), seg=14)
    a.cyl("White", 0.07, 0.035, (0, 0.04, 1.5), rot=(R(-90), 0, 0), seg=12)
    a.cone("Snow", 0.045, 0.05, (0, 0, 1.62), seg=8)

@asset("piste_pennant", "P1", "signage", "MET_Sign_Pennant_A", "Fanion de piste", budget=300, collide_all=False,
       origin="au sol, au pied de la hampe",
       notes=["Fanion triangulaire légèrement ondulé ; `_Accent` coloré par le code comme le jalon.",
              "Sert aussi d'aperçu des points de tracé (départ, arrivée) pendant la pose de piste (DEC-018)."])
def piste_pennant(a):
    a.cyl("White", 0.02, 1.5, (0, 0, 0), seg=8)
    a.uvsphere("White", 0.03, (0, 0, 1.51), seg=8, rings=4)
    verts, faces = [], []
    n, t = 4, 0.008
    for i in range(n + 1):
        u = i / n
        x = 0.02 + u * 0.48
        yv = 0.035 * math.sin(u * math.pi * 1.5)
        hh = 0.16 * (1 - u) + 0.006
        zc = 1.4
        verts += [(x, yv, zc - hh), (x, yv, zc + hh), (x, yv + t, zc + hh), (x, yv + t, zc - hh)]
    for i in range(n):
        b0, b1 = 4 * i, 4 * i + 4
        for k in range(4):
            faces.append((b0 + k, b1 + k, b1 + (k + 1) % 4, b0 + (k + 1) % 4))
    faces.append((0, 1, 2, 3))
    faces.append((4 * n + 3, 4 * n + 2, 4 * n + 1, 4 * n))
    a.faces("Accent", verts, faces, smooth=True)
