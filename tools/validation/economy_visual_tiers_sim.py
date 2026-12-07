"""Paliers visuels achetés objet par objet (DEC-056, DEC-058) : prix, moments, temps pour tout passer en version 3.

Propriétaire : game-economy-designer. Référence : docs/design/PALIERS_VISUELS.md.
Usage : PYTHONPATH=tools/validation py -3 -X utf8 tools/validation/economy_visual_tiers_sim.py [-v]
Python 3 standard, sans dépendance, déterministe.

Modèle (hypothèses écrites, ce n'est PAS un miroir du serveur) :
- Recettes des skieurs : courbe v4 de l'étude de 0 à 25 min (skilltree_xp_sim.V4_EUR, minute par minute), puis
  393 € × (t / 25) ^ i_exp par minute (scénarios prudent, central, rapide de skilltree_xp_sim.SCENARIOS).
  Primes et boosts non comptés (chiffres prudents).
- Les plaques d'apparence n'existent qu'APRÈS le carnet d'Émile (12:41) : le Réveil (43 boutons) est inchangé.
- DEC-058 : les PNJ (visiteurs, Léa et chaque employé) sont réalistes dès leur arrivée ou leur embauche. Ils n'ont
  aucune plaque d'apparence et ne figurent donc plus dans la liste des objets (17 objets, 34 plaques).
- Chaque objet devient disponible quand il existe dans la station (heure du parcours conseillé v4 ou hypothèse).
- Le joueur met une part `share` de ses recettes dans l'apparence (porte-monnaie séparé) et achète la plaque la
  moins chère disponible dès qu'il peut (3 plaques visibles : les versions 2 restantes d'abord, puis les moins
  chères ; il prend la moins chère). Version 3 seulement après la version 2 du même objet.
- Politique « pressé » : 100 % des recettes vont à l'apparence tant qu'il reste une version 2 à acheter, puis 20 %
  (pire cas pour le retard du reste de la progression).

Contrôles :
1. Aucune plaque d'apparence avant le carnet (12:41) : les 10 premières minutes ne bougent pas.
2. Scénario central, part 10 % : toutes les versions 2 avant 40 min ; tout en version 3 entre 1 h 30 et 3 h.
3. Scénario prudent, part 10 % : tout en version 3 avant 6 h. Scénario rapide : pas avant 1 h 15 (1 h 30 avant
   DEC-058 : les 4 plaques PNJ retirées raccourcissent la liste).
4. Retard maximal imposé au reste de la progression (argent détourné / recette par minute) <= 1,5 min à 15, 20,
   25 et 30 min avec la part de 10 %, et <= 4 min avec le joueur « pressé ».
5. Prix : v3 = 10 × v2 pour chaque objet, centimes entiers, v2 < v3 ; somme des v3 <= 12 % des recettes
   cumulées du scénario central à 3 h.
6. Beauté : bonus de 4 points par version (v3 = +8) ; la beauté d'un lieu reste plafonnée à 100 (mêmes
   plafonds de satisfaction qu'aujourd'hui : aucun gain au-delà de ce que le décor donne déjà).
7. XP : au plus +3 niveaux à 3 h (5 % du niveau en cours par plaque, comme une pastille).
"""

from __future__ import annotations

import os
import sys

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)  # au cas où PYTHONPATH n'est pas posé : relire la simulation voisine
import skilltree_xp_sim as SIM  # noqa: E402

VERBOSE = "-v" in sys.argv
CARNET = SIM.CARNET_AT  # 761 s
V3_FACTOR = 10  # 2026-12-07 : 20 -> 10 (créateur : « un peu moins long pour réaliste »)
LOOK_BEAUTY_POINTS = 4  # par version au-dessus de 1, au lieu où se trouve l'objet (plafond du lieu : 100)
PLACE_CAP = 100


def mmss(t: float) -> str:
    t = int(round(t))
    h, rest = divmod(t, 3600)
    m, s = divmod(rest, 60)
    return f"{h} h {m:02d}" if h else f"{m}:{s:02d}"


# ---------------------------------------------------------------------------
# Objets concernés : (identifiant, nom, groupe, disponible à (s), prix v2 en centimes).
# Disponibilité : heures du parcours conseillé v4 (étude §4.3 b) ; « hyp. » = hypothèse.
# ---------------------------------------------------------------------------
OBJECTS = [
    ("Counter", "Guichet d'Émile", "Installation", CARNET, 2500),
    ("WelcomeSign", "Panneau d'accueil", "Installation", CARNET, 2000),
    ("TBar", "Téléski d'Émile", "Remontée", CARNET, 6000),
    ("Cafe", "Vieille buvette", "Bâtiment", CARNET, 5000),
    ("Groomer", "Garage de la dameuse", "Bâtiment", CARNET, 4000),
    ("PhotoSpot", "Point photo", "Petit endroit", 14 * 60 + 1, 3000),
    ("SkiLockers", "Casiers à skis", "Petit endroit", 14 * 60 + 14, 2000),
    ("KidsSledRun", "Piste de luge des enfants", "Petit endroit", 14 * 60 + 36, 4000),
    ("MulledWineStand", "Stand de vin chaud", "Petit endroit", 15 * 60 + 54, 6000),
    ("Chair", "Télésiège d'Émile (après la section 3)", "Remontée", 26 * 60, 15000),  # hyp. (épargne à 25 min)
    ("FirSmall", "Sapins (tous)", "Décor", CARNET, 1000),
    ("Bench", "Bancs (tous)", "Décor", CARNET, 1000),
    ("Bunting", "Fanions (tous)", "Décor", CARNET, 1000),
    ("Lamp", "Lanternes (toutes)", "Décor", CARNET, 1000),
    ("SledWood", "Luges en bois (toutes)", "Décor", CARNET, 1000),
    ("FlagPole", "Mâts et drapeaux (tous)", "Décor", CARNET, 1000),
    ("Deckchair", "Transats et parasols (tous)", "Décor", CARNET, 1000),
]

# Lieux de beauté et objets qui s'y trouvent dans la configuration conseillée (pour le contrôle 6).
# Points de décor : Config/Economy.Beauty.Points ; familles : 8 points chacune.
DECOR_POINTS = {"FirSmall": 11, "Bench": 22, "Lamp": 30, "SledWood": 14, "FlagPole": 35, "Deckchair": 18}
DECOR_FAMILY = {"FirSmall": "V", "Bench": "F", "Lamp": "L", "SledWood": "W", "FlagPole": "K", "Deckchair": "F"}


def income_per_minute(t_min: float, scn: dict) -> float:
    """Recette des skieurs (€/min) pendant la minute qui contient t_min (0 = début)."""
    m = int(t_min)
    if m < 25:
        return SIM.V4_EUR[m]
    return 393.0 * (t_min / 25.0) ** scn["i_exp"]


def run(scn_name: str, share: float, eager: bool = False, horizon_s: int = 8 * 3600):
    scn = SIM.SCENARIOS[scn_name]
    wallet = 0.0  # centimes réservés à l'apparence
    diverted = 0.0  # centimes détournés du reste de la progression
    owned = {oid: 1 for oid, *_ in OBJECTS}
    avail = {oid: at for oid, _, _, at, _ in OBJECTS}
    v2 = {oid: p for oid, _, _, _, p in OBJECTS}
    buys = []  # (t, oid, version, prix)
    diverted_at = {}
    for t in range(0, horizon_s):
        per_s = income_per_minute(t / 60.0, scn) * 100 / 60.0
        if t >= CARNET:
            all_v2 = all(owned[o] >= 2 for o in owned if avail[o] <= t)
            part = 1.0 if (eager and not all_v2) else (0.20 if eager else share)
            wallet += per_s * part
            diverted += per_s * part
        if t in (15 * 60, 20 * 60, 25 * 60, 30 * 60):
            diverted_at[t] = (diverted, income_per_minute(t / 60.0, scn) * 100)
        while True:
            # 3 plaques visibles : les versions 2 d'abord (station d'abord toute en bois), puis les moins chères.
            offers = [
                (owned[o] >= 2, v2[o] * (1 if owned[o] == 1 else V3_FACTOR), o)
                for o in owned
                if avail[o] <= t and t >= CARNET and owned[o] < 3
            ]
            if not offers:
                break
            _, price, o = min(offers)
            if wallet + 1e-9 < price:
                break
            wallet -= price
            owned[o] += 1
            buys.append((t, o, owned[o], price))
        if all(v == 3 for v in owned.values()):
            break
    return buys, owned, diverted_at


def main():
    ok = True
    checks = []

    def check(name, cond, detail=""):
        nonlocal ok
        ok = ok and cond
        checks.append(("OK " if cond else "ÉCHEC ") + name + (f" ({detail})" if detail else ""))

    print("Paliers visuels (DEC-056) : simulation, modèle v4 + scénarios après 25 min\n")
    print(f"Objets et prix (v3 = {V3_FACTOR} × v2) :")
    total_v2 = sum(p for *_, p in OBJECTS)
    for oid, name, grp, at, p in OBJECTS:
        print(f"  {name:<40} {grp:<14} dispo {mmss(at):>6}  v2 {p / 100:>7.2f} €  v3 {p * V3_FACTOR / 100:>8.2f} €")
    print(f"  Total : v2 {total_v2 / 100:.2f} € ; v3 {total_v2 * V3_FACTOR / 100:.2f} € ; "
          f"{len(OBJECTS)} objets, {2 * len(OBJECTS)} plaques\n")

    # Contrôle 5 : prix.
    good_prices = all(p > 0 and p == int(p) and p < p * V3_FACTOR for *_, p in OBJECTS)
    cum3h = sum(income_per_minute(m + 0.5, SIM.SCENARIOS["central"]) for m in range(180)) * 100
    share_v3 = total_v2 * V3_FACTOR / cum3h
    check("5. prix entiers, v2 < v3, somme des v3 <= 12 % des recettes centrales à 3 h",
          good_prices and share_v3 <= 0.12, f"{share_v3 * 100:.1f} % de {cum3h / 100:,.0f} €")

    results = {}
    for scn_name, share, eager in [("central", 0.10, False), ("central", 0.20, False), ("central", 0.10, True),
                                   ("prudent", 0.10, False), ("rapide", 0.10, False)]:
        buys, owned, div = run(scn_name, share, eager)
        label = f"{scn_name}, {'pressé' if eager else f'part {int(share * 100)} %'}"
        first = min(t for t, *_ in buys) if buys else None
        t_v2 = max(t for t, o, v, _ in buys if v == 2) if all(owned[o] >= 2 for o in owned) else None
        t_v3 = buys[-1][0] if all(v == 3 for v in owned.values()) else None
        first_v3 = min((t for t, o, v, _ in buys if v == 3), default=None)
        gaps = [b[0] - a[0] for a, b in zip(buys, buys[1:])]
        gaps_after_v2 = [b[0] - a[0] for a, b in zip(buys, buys[1:]) if t_v2 and a[0] >= t_v2]
        results[label] = (first, t_v2, first_v3, t_v3, div, buys)
        print(f"[{label}] 1re plaque {mmss(first)} ; toutes les v2 {mmss(t_v2) if t_v2 else '—'} ; "
              f"1re v3 {mmss(first_v3) if first_v3 else '—'} ; tout en v3 {mmss(t_v3) if t_v3 else '> 8 h'} ; "
              f"{len(buys)} achats ; écart moyen après les v2 "
              f"{(sum(gaps_after_v2) / len(gaps_after_v2) / 60 if gaps_after_v2 else 0):.1f} min "
              f"(max {(max(gaps_after_v2) / 60 if gaps_after_v2 else 0):.1f})")
        delays = []
        for tt in sorted(div):
            d, rate = div[tt]
            delays.append(d / rate if rate else 0)
            print(f"    à {mmss(tt)} : {d / 100:7.2f} € pris au reste de la progression = {d / rate:4.2f} min de recettes")
        results[label] = results[label] + (max(delays),)
        if VERBOSE:
            for t, o, v, p in buys:
                print(f"      {mmss(t):>7}  {o:<16} v{v}  {p / 100:8.2f} €")
        print()

    # Contrôle 1 : rien avant le carnet.
    check("1. aucune plaque d'apparence avant le carnet (12:41)",
          all(r[0] is not None and r[0] >= CARNET for r in results.values()))
    c10 = results["central, part 10 %"]
    check("2. central 10 % : toutes les v2 avant 40 min", c10[1] is not None and c10[1] <= 40 * 60, mmss(c10[1] or 0))
    check("2. central 10 % : tout en v3 entre 1 h 30 et 3 h",
          c10[3] is not None and 90 * 60 <= c10[3] <= 3 * 3600, mmss(c10[3] or 0))
    p10 = results["prudent, part 10 %"]
    check("3. prudent 10 % : tout en v3 avant 6 h", p10[3] is not None and p10[3] <= 6 * 3600, mmss(p10[3] or 0))
    r10 = results["rapide, part 10 %"]
    check("3. rapide 10 % : tout en v3 pas avant 1 h 15", r10[3] is not None and r10[3] >= 75 * 60, mmss(r10[3] or 0))
    check("4. retard <= 1,5 min (part 10 %)", c10[6] <= 1.5, f"{c10[6]:.2f} min")
    e = results["central, pressé"]
    check("4. retard <= 4 min (joueur pressé)", e[6] <= 4.0, f"{e[6]:.2f} min")

    # Contrôle 6 : beauté (formule GDD §10.3 + bonus de version), exemples.
    def place_beauty(decors, versions):
        pts = sum(DECOR_POINTS[d] for d in decors) + 8 * len({DECOR_FAMILY[d] for d in decors})
        pts += sum(LOOK_BEAUTY_POINTS * (v - 1) for v in versions)
        return min(PLACE_CAP, pts)

    bare_before = place_beauty([], [1])
    bare_after = place_beauty([], [3])
    full_before = place_beauty(["FirSmall", "Bench", "Lamp"], [1, 1, 1, 1])
    full_after = place_beauty(["FirSmall", "Bench", "Lamp"], [3, 3, 3, 3])
    station_gain = round((bare_after - bare_before) / 3 / 10, 2)
    print("Beauté (GDD §10.3, bonus de version 4 points) :")
    print(f"  buvette seule, aucun décor : {bare_before} -> {bare_after} (station +{(bare_after - bare_before) / 3:.1f}, "
          f"terme de satisfaction +{station_gain})")
    print(f"  pied des pistes sapin + banc + lanterne : {full_before} -> {full_after} (plafond {PLACE_CAP})\n")
    check("6. beauté plafonnée à 100, gain d'un lieu nu <= +1 de satisfaction",
          full_after <= PLACE_CAP and station_gain <= 1.0, f"{bare_before}->{bare_after}, {full_before}->{full_after}")

    # Contrôle 7 : XP (5 % du niveau en cours par plaque) -> niveaux en plus.
    n3h = sum(1 for t, *_ in c10[5] if t <= 3 * 3600)
    extra_levels = n3h * SIM.XP["pct_step"]
    check("7. XP : au plus +3 niveaux à 3 h", extra_levels <= 3.0, f"{n3h} plaques × 5 % = {extra_levels:.1f} niveau")

    print("Contrôles :")
    for line in checks:
        print("  " + line)
    print("\nRésultat : " + ("TOUS LES CONTRÔLES PASSENT" if ok else "AU MOINS UN CONTRÔLE ÉCHOUE"))
    return 0 if ok else 1


if __name__ == "__main__":
    sys.exit(main())
