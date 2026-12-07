"""Simulation des 4 petits endroits construits sur un emplacement (B6) : recettes, rentabilité, règle d'achat.

Propriétaire : game-economy-designer. Référence : docs/design/CONSTRUCTION_ENCADREE.md §5.5 (effets en jeu),
docs/design/ETUDE_TYCOONS_ROBLOX.md §4.3 c (clients servis par minute) et §4.4 (valeurs des petits endroits).
Usage (depuis n'importe quel dossier) : py -3 -I -X utf8 tools/validation/economy_small_spots_sim.py [-v]
Python 3 standard. Lit src/shared/Config/EconomyProgression.luau (SmallSpots, SmallSpotShareMax, Upgrades.SmallSpots,
Tree.Caps) avec le lecteur de economy_progression_check.py (lecture seule).

Règle simulée (miroir de la règle proposée au Lead pour Utilities/VisitorRules, §5.5) :
- à chaque client ENCAISSÉ au guichet (simulé ou agrégé), chaque petit endroit construit ajoute sa part (points / 100)
  à un accumulateur ; dès qu'il atteint 1, le client achète (accumulateur - 1) : exactement floor(N × part) achats
  sur N clients, sans hasard ;
- part = min(SmallSpotShareMax, base + 3 points par pastille Common + arbre SmallShare) ;
- recette = arrondi(PriceCents × (1 + arbre SmallPrice) × Fête), ajoutée au paiement du client.

Comparaison « avant / après » : avant = code B6 du commit 1649b8b (petits endroits constructibles, AUCUN effet : 0 €,
jamais rentables) ; après = règle §5.5 avec les valeurs de l'étude (inchangées).

Contrôles :
1. Règle d'achat exacte (floor(N × part)) pour chaque part, y compris quand la part change en cours de route.
2. Rentabilité de chaque petit endroit entre 2 et 30 min (cible « milieu de partie » 10-30 min ; skill d'équilibrage)
   aux débits de l'étude après le carnet (24 clients servis/min de 14 à 18 min, 31/min de 21 à 25 min).
3. Aucun genre n'est meilleur sur les 3 axes (prix, recette, place) qu'un autre genre de la MÊME famille.
4. Les 4 petits endroits ajoutent au plus 25 % au paiement moyen d'un client sans pastille (pas de source dominante).
5. Pastille Common n° 1 rentable en moins de 30 min avec les 4 petits endroits construits.
"""

from __future__ import annotations

import math
import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)  # -I retire le dossier du script : on l'ajoute pour relire le lecteur voisin
import economy_progression_check as PC  # noqa: E402

VERBOSE = "-v" in sys.argv
EPSILON = 1e-9

# Débits de l'étude §4.3 c (clients servis par minute) et paiement moyen sans petit endroit (forfait 5 € + location
# 4 € pour un client sur deux = 7 €, plus le chocolat 2,50 € × part de la buvette 40 % = 1 €) : 8 € par client.
SERVED_EARLY = 24.0  # min 14 à 18 (petits endroits construits entre 14:01 et 15:54)
SERVED_LATE = 31.0  # min 21 à 25
BASE_PAYMENT = 800  # centimes par client encaissé, hors petits endroits
FOOTPRINT = {  # studs, Config/Buildings (greybox, dans la taille max de la famille)
    "PhotoSpot": (12, 10), "SkiLockers": (12, 6), "MulledWineStand": (14, 12), "KidsSledRun": (16, 56)}
FAMILY = {"PhotoSpot": "Shop", "SkiLockers": "Shop", "MulledWineStand": "Shop", "KidsSledRun": "Sled"}


def sales(shares, clients):
    """Accumulateur déterministe : nombre d'achats pour une suite de parts (points) d'un même petit endroit."""
    credit, bought = 0.0, 0
    for i in range(clients):
        credit += min(100, shares[i] if isinstance(shares, list) else shares) / 100
        if credit >= 1 - EPSILON:
            credit -= 1
            bought += 1
    return bought


def main():
    cfg = PC.load_config()
    spots = cfg["SmallSpots"]
    common = next(ln for ln in cfg["Upgrades"]["SmallSpots"]["lines"] if ln["effect"] == "SmallShare")
    results = []

    def chk(label, cond, detail=""):
        results.append(bool(cond))
        print(f" [{'OK' if cond else 'ÉCHEC'}] {label}" + (f" : {detail}" if detail and (VERBOSE or not cond) else ""))

    print(f"Config lue : {os.path.relpath(PC.CONFIG, PC.ROOT)} ; {len(spots)} petits endroits ; part max "
          f"{cfg['SmallSpotShareMax']} ; pastilles Common {len(common['steps'])} × +{common['perStep'][0]} points")

    print("\n=== 1. Règle d'achat déterministe (accumulateur) ===")
    ok1, detail1 = True, []
    for kind, v in spots.items():
        for n in (1, 7, 60, 1000):
            got, want = sales(v["SharePoints"], n), math.floor(n * v["SharePoints"] / 100 + EPSILON)
            if got != want:
                ok1, detail1 = False, detail1 + [f"{kind} n={n} : {got} au lieu de {want}"]
    chk("floor(N × part) achats sur N clients (4 genres, N = 1, 7, 60, 1000)", ok1, "; ".join(detail1))
    varying = [20] * 50 + [23] * 50  # une pastille Common achetée après 50 clients
    got = sales(varying, 100)
    chk("part qui change en route (20 puis 23 points) : 21 achats sur 100 clients", got == 21, f"{got}")

    print("\n=== 2. Rentabilité (avant : aucun effet, jamais rentable ; après : règle §5.5) ===")
    print("| Petit endroit | Prix | Part | Recette | € par client | €/min à 24 | Rentable en | €/min à 31 | Rentable en |")
    print("|---|---|---|---|---|---|---|---|---|")
    payback = {}
    for kind, v in spots.items():
        per_client = v["SharePoints"] / 100 * v["PriceCents"]
        early, late = per_client * SERVED_EARLY, per_client * SERVED_LATE
        payback[kind] = v["Cost"] / early
        print(f"| {kind} | {v['Cost'] / 100:.0f} € | {v['SharePoints']} % | {v['PriceCents'] / 100:.2f} € | "
              f"{per_client / 100:.3f} € | {early / 100:.2f} € | {v['Cost'] / early:.1f} min | {late / 100:.2f} € | "
              f"{v['Cost'] / late:.1f} min |".replace(".", ","))
    chk("chaque petit endroit rentable entre 2 et 30 min à 24 clients/min (avant B6 : jamais)",
        all(2 <= p <= 30 for p in payback.values()), f"{ {k: round(p, 1) for k, p in payback.items()} }")

    print("\n=== 3. Aucun genre dominant dans sa famille (prix, recette, place) ===")
    bad3 = []
    for a in spots:
        for b in spots:
            if a == b or FAMILY[a] != FAMILY[b]:
                continue
            va, vb = spots[a], spots[b]
            ra, rb = va["SharePoints"] * va["PriceCents"], vb["SharePoints"] * vb["PriceCents"]
            sa, sb = math.prod(FOOTPRINT[a]), math.prod(FOOTPRINT[b])
            if va["Cost"] <= vb["Cost"] and ra >= rb and sa <= sb and (va["Cost"], ra, sa) != (vb["Cost"], rb, sb):
                bad3.append(f"{a} domine {b}")
    chk("famille Shop : photo, casiers, vin chaud (et luge seule dans Sled)", not bad3, "; ".join(bad3))
    print("   note : les 3 commerces tiennent ensemble (4 emplacements, plafond 3) : l'ordre d'achat seul change.")

    print("\n=== 4. Poids des petits endroits dans le paiement d'un client ===")
    all_spots = sum(v["SharePoints"] / 100 * v["PriceCents"] for v in spots.values())
    share = all_spots / (BASE_PAYMENT + all_spots)
    chk(f"4 petits endroits sans pastille : +{all_spots / 100:.2f} € par client ({share:.0%} du paiement)", share <= 0.25)
    full = sum(min(cfg["SmallSpotShareMax"], v["SharePoints"] + sum(common["perStep"]) + cfg["Tree"]["Caps"]["SmallShare"])
               / 100 * v["PriceCents"] * (1 + cfg["Tree"]["Caps"]["SmallPrice"]) for v in spots.values())
    print(f"   au maximum (10 pastilles Common, arbre plafonné) : +{full / 100:.2f} € par client, hors Fête")

    print("\n=== 5. Pastilles Common (+3 points à chaque petit endroit construit) ===")
    gain = sum(common["perStep"][0] / 100 * v["PriceCents"] for v in spots.values())  # centimes par client
    rows = []
    for i, price in enumerate(common["steps"], 1):
        rows.append((i, price, price / (gain * SERVED_EARLY), price / (gain * SERVED_LATE)))
    chk(f"pastille 1 ({common['steps'][0] / 100:.0f} €) rentable en {rows[0][2]:.1f} min (< 30) à 24 clients/min",
        rows[0][2] < 30)
    over = [r for r in rows if r[3] > 60]
    print(f"   +{gain / 100:.3f} € par client et par pastille ; à 31 clients/min, pastilles 1 à 10 rentables en "
          + ", ".join(f"{r[3]:.0f}" for r in rows) + " min")
    if over:
        print(f"   observation : pastilles {over[0][0]} à {over[-1][0]} au-delà de 60 min au débit de 25 min "
              "(valeurs de l'étude non modifiées ici ; à revoir avec la simulation de l'alpha)")

    print("\nRésultat :", f"TOUS LES CONTRÔLES PASSENT ({len(results)})" if all(results) else
          f"AU MOINS UN CONTRÔLE ÉCHOUE ({results.count(False)} sur {len(results)})")
    return 0 if all(results) else 1


if __name__ == "__main__":
    sys.exit(main())
